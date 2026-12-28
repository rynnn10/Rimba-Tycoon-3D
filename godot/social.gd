# Update terakhir: Senin, 28/12/2026 16:53 WIB
# Profil, teman, dan lobi mabar. `m` = main.gd.
extends RefCounted

const Screens := preload("res://screens.gd")
const Link := preload("res://link.gd")
const Hias := preload("res://hias.gd")


# Alamat server Apps Script (server_gas.txt tidak ikut git). Kosong = fitur server mati.
static var URL := FileAccess.get_file_as_string("res://server_gas.txt").strip_edges()


const LOGIN_URL := "https://rynnn10.github.io/rimba-tycoon-rilis/login/?game=rimba"


# Panggil server; `done` menerima Dictionary (berisi "error" bila gagal).
const PHOTO := "user://foto_google"

static func ask(m, params: Dictionary, done: Callable, wait := 25.0) -> void:
	var http := HTTPRequest.new()
	http.timeout = wait
	m.add_child(http)
	http.request_completed.connect(func(result, status, _headers, body):
		http.queue_free()
		var data = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
		done.call(data if data is Dictionary else {"error": "Server tidak bisa dihubungi"}))
	var query := []
	for k in params:
		query.append("%s=%s" % [k, str(params[k]).uri_encode()])
	if http.request(URL + "?" + "&".join(query)) != OK:
		http.queue_free()
		done.call({"error": "Server tidak bisa dihubungi"})


# Kirim profil ke server. Hanya sesudah pemain mengisi nama (tanda setuju).
static func sync_profile(m, retry := true, then := Callable()) -> void:
	if URL == "" or Sfx.opt.name == "" or m.live_run:  # sesi LIVE tidak mengirim profil ke papan rekor
		if then.is_valid():
			then.call()
		return
	var p: Dictionary = m.profile
	ask(m, {"action": "save", "key": p.key, "code": p.code, "name": my_name(), "motto": p.motto, "city": p.city,
		"province": p.province, "best": Meta.best(p), "char": Data.CHARS[p.char].name, "coins": p.coins, "stage": Sfx.opt.unlocked, "maps": p.adv.solved.size(), "hunt": p.hunt,
		"kills": int(p.stats.get("kills", 0)), "chain0": int(p.rush.get("best0", 0)), "chain1": int(p.rush.get("best1", 0)), "fire": int(p.api.get("best", 0)), "bosses": int(p.stats.get("bosses", 0)), "version": Update.version(), "ci": p.char, "stars": Meta.mastery_level(p, p.char), "level": Meta.level_of(p), "title": Meta.title_of(p)},
		func(data):
			if data.get("error") == "code_taken" and retry:  # kode teman kebetulan sama dengan orang lain
				p.code = new_code()
				m.save_profile()
				sync_profile(m, false, then)
				return
			if data.has("ok"):
				backup(m)
			if then.is_valid():
				then.call())


# Cadangan progres di server. Kuncinya (kode pemulihan) tidak ikut di dalam isi.
# Satu akun di banyak perangkat: Sfx.opt.sync = {"at": cap waktu server, "mark": sidik isi} dari sinkron terakhir.
static func _data(m) -> Dictionary:
	var profile: Dictionary = m.profile.duplicate(true)
	profile.erase("key")
	return {"profile": profile, "name": Sfx.opt.name, "unlocked": Sfx.opt.unlocked, "stars": Sfx.opt.stars.duplicate(true), "best": Sfx.opt.best.duplicate(true)}


static func backup(m, done := Callable()) -> void:
	if URL == "" or Sfx.opt.name == "":
		if done.is_valid():
			done.call({"error": "Isi nama di Profil dulu"})
		return
	var data := _data(m)
	ask(m, {"action": "backup", "key": m.profile.key, "base": str(Sfx.opt.sync.get("at", "")), "data": Meta.pack(data)}, func(answer):
		if answer.has("ok") and answer.has("updated"):
			Sfx.set_opt("sync", {"at": str(answer.updated), "mark": Meta.sync_mark(data)})
		if done.is_valid():
			done.call(answer)
		if str(answer.get("error", "")) == "conflict":  # perangkat lain menyimpan lebih baru
			pull(m))


# Ambil perubahan dari perangkat lain. `then` selalu dipanggil.
static func pull(m, then := Callable()) -> void:
	var finish := func():
		if then.is_valid():
			then.call()
	if URL == "" or Sfx.opt.name == "" or m.live_run or m.has_meta("sinkron"):
		finish.call()
		return
	m.set_meta("sinkron", true)
	var key: String = m.profile.key
	var local := Meta.sync_mark(_data(m))  # dicatat sekarang, sebelum hadiah harian mengubahnya
	var last := str(Sfx.opt.sync.get("mark", ""))
	ask(m, {"action": "restore", "key": key, "since": str(Sfx.opt.sync.get("at", ""))}, func(answer):
		m.remove_meta("sinkron")
		var data := Meta.unpack(str(answer.get("data", "")))
		if not data.is_empty() and key == m.profile.key and not m.playing and not m.live_run:
			data.profile.erase("key")
			var updated := str(answer.get("updated", ""))
			match Meta.sync_decide(Meta.sync_mark(data), local, last):
				"diam":
					Sfx.set_opt("sync", {"at": updated, "mark": local})
				"ambil":
					var end := cloud(m, true, "Mengambil progres dari perangkat lain...")
					adopt(m, data, key, updated)
					end.call(true, "Progres diperbarui")
				"tanya":
					conflict_popup(m, data, key, updated)
		finish.call())


# Pakai isi cadangan sebagai progres perangkat ini.
static func adopt(m, data: Dictionary, key: String, updated: String) -> void:
	if key != m.profile.key:  # ganti akun: simpanan "Lanjutkan" akun sebelumnya ikut dibuang
		_drop_runs()
	var p := Meta.load_from(data.profile)
	p.key = key
	m.profile = p
	for k in ["name", "unlocked", "stars", "best"]:
		Sfx.set_opt(k, data[k])
	m.save_profile()
	Sfx.set_opt("sync", {"at": updated, "mark": Meta.sync_mark(_data(m))})
	m.close_popup()
	m.show_menu()


static func _drop_runs() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("lanjut_"):
			DirAccess.remove_absolute("user://" + f)


static func conflict_popup(m, data: Dictionary, key: String, updated: String) -> void:
	var v: VBoxContainer = m.popup("Progres berbeda", 760, false)
	var other: Dictionary = Meta.load_from(data.profile)
	m._label(v, "Akun ini juga dimainkan di perangkat lain. Pilih progres yang dipakai; yang tidak dipilih hilang.", 19, true, m.DIM)
	m._label(v, "Server: Lv %d, %d koin, Babak %d" % [Meta.level_of(other), other.coins, data.unlocked], 22, true, m.GOLD)
	m._label(v, "Perangkat ini: Lv %d, %d koin, Babak %d" % [Meta.level_of(m.profile), m.profile.coins, Sfx.opt.unlocked], 22, true, m.INK)
	var row: HFlowContainer = m._footer()
	m._button(row, "Pakai server", func():
		var end := cloud(m, true, "Memulihkan cadangan...")
		adopt(m, data, key, updated)
		end.call(true, "Progres dipulihkan"), "", "gold")
	m._button(row, "Pakai perangkat ini", func():
		m.close_popup()
		Sfx.set_opt("sync", {"at": updated, "mark": ""})
		var end := cloud(m, false, "Menyimpan cadangan...")
		backup(m, func(answer): end.call(answer.has("ok"), "Tersimpan di server" if answer.has("ok") else str(answer.error))), "", "blue")


# Layar animasi menyimpan / memulihkan. Hasilnya dipanggil sekali: (berhasil, teks).
static func cloud(m, down: bool, title: String) -> Callable:
	var layer := CanvasLayer.new()
	layer.layer = 30
	m.add_child(layer)
	var dim := ColorRect.new()
	dim.theme = m.theme
	dim.color = Color(0.02, 0.03, 0.09, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)  # menahan sentuhan selama proses
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var box: BoxContainer = m._box(center, true, 8)
	var art := Hias.Cloud.new()
	art.down = down
	box.add_child(art)
	var text: Label = m._label(box, title, 26, true, m.GOLD)
	text.custom_minimum_size.x = 620
	var born := Time.get_ticks_msec()
	return func(ok: bool, why: String):
		if not is_instance_valid(layer):
			return
		var wait := _sisa(born)
		m.get_tree().create_timer(wait).timeout.connect(func():
			if not is_instance_valid(layer):
				return
			art.state = "ok" if ok else "gagal"
			text.text = why
			Sfx.play("win" if ok else "lose", 0.6)
			m.get_tree().create_timer(1.3).timeout.connect(layer.queue_free))


static func _sisa(born: int) -> float:  # animasi panah tampil paling sedikit 1,2 detik
	return maxf(1.2 - (Time.get_ticks_msec() - born) / 1000.0, 0.01)


# Ganti progres di perangkat ini dengan cadangan milik kode pemulihan itu (= masuk ke akun itu).
static func restore(m, code: String, done: Callable) -> void:
	var key := code.replace("-", "").replace(" ", "").to_lower()
	if URL == "" or key.length() != 16 or not key.is_valid_hex_number():
		done.call({"error": "Kode pemulihan berisi 16 huruf/angka"})
		return
	var end := cloud(m, true, "Memulihkan cadangan...")
	ask(m, {"action": "restore", "key": key}, func(answer):
		var data := Meta.unpack(str(answer.get("data", "")))
		if answer.has("error") or data.is_empty():
			var why := str(answer.get("error", "Cadangan rusak, progres di perangkat ini tidak diubah"))
			end.call(false, why)
			done.call({"error": why})
			return
		data.profile.erase("key")
		adopt(m, data, key, str(answer.get("updated", "")))
		end.call(true, "Progres dipulihkan")
		done.call({"ok": true}))


# Keluar akun: simpan dulu ke server, baru perangkat ini jadi tamu (profil kosong, tidak dikirim ke server).
static func logout(m) -> void:
	var end := cloud(m, false, "Menyimpan cadangan sebelum keluar...")
	backup(m, func(answer):
		if not answer.has("ok"):
			var why := str(answer.get("error", ""))
			end.call(false, "Progres lebih baru ada di server, coba lagi" if why == "conflict" else "Belum keluar: " + why)
			return
		become_guest(m)
		end.call(true, "Tersimpan. Sekarang mode tamu"))


static func become_guest(m) -> void:
	Sfx.set_opt("akun", {"key": m.profile.key, "name": Sfx.opt.name})
	_drop_runs()
	var p := Meta.load_from({})
	p.code = new_code()
	p.key = Crypto.new().generate_random_bytes(8).hex_encode()
	p.tutor = true
	m.profile = p
	for pair in [["name", ""], ["unlocked", 1], ["stars", {}], ["best", {}], ["sync", {}]]:
		Sfx.set_opt(pair[0], pair[1])
	m.save_profile()
	m.close_popup()
	m.show_menu()


# Masuk dengan Google lewat halaman di browser; kode 8 huruf dari sana ditukar di sini.
# Bagian ini hanya muncul bila server sudah diberi Client ID Google.
static func _google(m, box: VBoxContainer) -> void:
	if URL == "":
		return
	ask(m, {"action": "gconfig"}, func(answer):
		if not is_instance_valid(box) or str(answer.get("client", "")) == "":
			return
		google_check(m, func():
			if is_instance_valid(box):
				_google_box(m, box)))


static func google_linked(m) -> bool:
	return Sfx.opt.google.get("key", "") == m.profile.key


# Tanyakan ke server apakah akun ini tertaut Google (akun yang tertaut sebelum versi ini belum tercatat di HP).
static func google_check(m, then: Callable) -> void:
	if URL == "" or Sfx.opt.name == "":
		then.call()
		return
	var key: String = m.profile.key
	ask(m, {"action": "glinked", "game": "rimba", "key": key}, func(answer):
		if answer.has("linked") and key == m.profile.key and answer.linked != google_linked(m):
			DirAccess.remove_absolute(PHOTO)
			Sfx.set_opt("google", {"key": key} if answer.linked else {})
		then.call())


static func unlink(m) -> void:
	var end := cloud(m, false, "Memutus akun Google...")
	ask(m, {"action": "gunlink", "game": "rimba", "key": m.profile.key}, func(answer):
		if not answer.has("ok"):
			end.call(false, "GAGAL: " + str(answer.get("error", "belum terputus")))
			return
		Sfx.set_opt("google", {})
		DirAccess.remove_absolute(PHOTO)
		m.close_popup()
		m.show_menu()
		backup_popup(m)
		end.call(true, "Akun Google diputus"))


static func _google_box(m, box: VBoxContainer) -> void:  # juga dipakai video fitur (tanpa server)
		var guest: bool = Sfx.opt.name == ""
		var linked := google_linked(m)
		var gname := str(Sfx.opt.google.get("name", "")) if linked else ""
		m._label(box, "Akun Google: " + ("TERTAUT ✓" + ("  ·  " + gname if gname != "" else "") if linked else "belum tertaut"), 20, true, Color("4ade80") if linked else m.GOLD)
		m._button(box, "Ganti akun Google / ambil foto" if linked else "Masuk dengan Google", func(): OS.shell_open(LOGIN_URL), "check" if linked else "", "blue")
		if linked:
			_twice(m, box, "Putuskan akun Google", "Akun game tetap ada. Tekan lagi", unlink.bind(m), "red")
		m._label(box, "Nama dan foto Google jadi bawaan profil. Nama terlihat pemain lain; keduanya bisa diganti di Profil.", 14, true, m.DIM)
		var row: BoxContainer = m._box(box, false)
		var input := LineEdit.new()
		input.placeholder_text = "Kode 8 huruf dari halaman Google"
		input.max_length = 8
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(input)
		var status: Label = m._label(box, "Progres tamu di perangkat ini diganti bila akun Google sudah punya progres." if guest else "Menghubungkan akun ini ke Google, atau masuk ke akun yang sudah terhubung.", 15, true, m.DIM)
		m._button(row, "Pakai kode", func(): claim(m, input.text, func(why):
			if is_instance_valid(status):
				status.text = why), "", "main")


static func claim(m, code: String, say: Callable, end := Callable()) -> void:
	say.call("Memeriksa kode...")
	if not end.is_valid():
		end = cloud(m, true, "Masuk ke akun Google...")
	var params := {"action": "claim", "game": "rimba", "code": code.strip_edges().to_upper()}
	if Sfx.opt.name != "":
		params.key = m.profile.key
	ask(m, params, func(answer):
		var gname := str(answer.get("gname", "")).strip_edges().left(14).strip_edges()
		if answer.has("error"):
			if not params.has("key") and gname != "":  # tamu dengan akun Google baru: akun dibuat bernama Google
				Sfx.set_opt("name", gname)
				claim(m, code, say, end)
				return
			say.call(str(answer.error))
			end.call(false, "GAGAL: " + str(answer.error))
			return
		var key := str(answer.get("key", ""))
		_keep_google(m, m.profile.key if key == "" else key, gname, str(answer.get("gpic", "")))
		if answer.has("linked") or key == m.profile.key:
			say.call("Akun Google terhubung")
			sync_profile(m)
			m.close_popup()
			backup_popup(m)  # dibuka ulang: statusnya sekarang TERTAUT
			end.call(true, "BERHASIL: akun Google tertaut")
			return
		var enter := func(): restore(m, key, func(result):
			if result.has("error"):
				say.call(str(result.error))
			end.call(not result.has("error"), "GAGAL: " + str(result.error) if result.has("error") else "BERHASIL: masuk ke akun Google"))
		if Sfx.opt.name == "":
			enter.call()
			return
		backup(m, func(saved):  # akun yang sekarang disimpan dulu, lalu bisa "Masuk lagi" lewat kodenya
			if not saved.has("ok"):
				say.call("Belum pindah: progres akun ini belum tersimpan")
				end.call(false, "GAGAL: progres akun ini belum tersimpan")
				return
			say.call("Akun sebelumnya tersimpan. Kodenya: " + m.profile.key.to_upper())
			Sfx.set_opt("akun", {"key": m.profile.key, "name": Sfx.opt.name})
			enter.call()))


# Nama & foto Google, hanya di perangkat ini. Terikat ke kunci akun: ganti akun atau jadi tamu = tidak dipakai.
static func _keep_google(m, key: String, gname: String, url: String) -> void:
	if gname == "" and url == "":
		return
	Sfx.set_opt("google", {"key": key, "name": gname, "on": Sfx.opt.google.get("on", true)})
	if not url.begins_with("https://") or not url.contains(".googleusercontent.com/"):
		return
	var http := HTTPRequest.new()
	m.add_child(http)
	http.request_completed.connect(func(result, status, _headers, body):
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or status != 200 or body.size() > 500000:
			return
		var file := FileAccess.open(PHOTO, FileAccess.WRITE)
		file.store_buffer(body)
		file.close()
		if is_instance_valid(m.menu_refs.get("photo")):
			m.menu_refs.photo.texture = photo(m))
	http.request(url.replace("=s96-c", "=s192-c"))


static func photo(m) -> Texture2D:  # null = pakai wajah karakter
	var g: Dictionary = Sfx.opt.google
	if not g.get("on", false) or g.get("key", "") != m.profile.key:
		return null
	var bytes := FileAccess.get_file_as_bytes(PHOTO)
	if bytes.size() < 4:
		return null
	var img := Image.new()
	var bad: int = img.load_png_from_buffer(bytes) if bytes[0] == 0x89 else img.load_jpg_from_buffer(bytes)
	return null if bad else ImageTexture.create_from_image(img)


static func photo_box(parent: Node, texture: Texture2D, size := 0.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


# Hapus akun: semua data di server hilang, perangkat ini jadi tamu.
static func delete_account(m) -> void:
	var end := cloud(m, false, "Menghapus akun dari server...")
	ask(m, {"action": "delete", "key": m.profile.key}, func(answer):
		if not answer.has("ok"):
			end.call(false, str(answer.get("error", "Akun belum terhapus")))
			return
		become_guest(m)
		Sfx.set_opt("akun", {})
		end.call(true, "Akun dihapus"))


# Tombol yang harus ditekan dua kali.
static func _twice(m, parent: Node, text: String, sure: String, action: Callable, kind: String) -> Button:
	var armed := [false]
	var b: Button = m._button(parent, text, func(): pass, "", kind)
	b.pressed.connect(func():
		if armed[0]:
			action.call()
			return
		armed[0] = true
		b.text = sure)
	return b


static func backup_popup(m) -> void:
	var v: VBoxContainer = m.popup("Akun & cadangan", 900)
	if Sfx.opt.name == "":
		m._label(v, "Mode tamu: progres hanya ada di perangkat ini. Isi nama di Profil untuk membuat akun.", 18, true, m.GOLD)
		if not Sfx.opt.akun.is_empty():
			var row: BoxContainer = m._box(v, false)
			_twice(m, row, "Masuk lagi: %s" % Sfx.opt.akun.name, "Progres tamu hilang. Tekan lagi", func():
				restore(m, Sfx.opt.akun.key, func(_a): pass), "main")
			_twice(m, row, "Lupakan akun itu", "Sudah catat kodenya? Tekan lagi", func():
				Sfx.set_opt("akun", {})
				m.close_popup()
				backup_popup(m), "red")
	else:
		var code := "-".join(range(4).map(func(i): return m.profile.key.substr(i * 4, 4).to_upper()))
		m._label(v, "Kode akunmu (kode pemulihan)", 18, true, m.DIM)
		m._label(v, code, 34, true, m.GOLD)
		m._label(v, "Masukkan kode ini di HP lain atau di versi web untuk memakai akun yang sama. RAHASIAKAN.", 16, true, Color("fda4af"))
		var row: BoxContainer = m._box(v, false)
		m._button(row, "Salin kode", func():
			DisplayServer.clipboard_set(code)
			m._toast("Kode disalin"), "", "blue")
		m._button(row, "Cadangkan sekarang", func():
			var end := cloud(m, false, "Menyimpan cadangan...")
			backup(m, func(answer):
				end.call(answer.has("ok"), "Tersimpan di server" if answer.has("ok") else ("Ada progres lebih baru di server" if str(answer.error) == "conflict" else str(answer.error)))), "", "main")
		_twice(m, row, "Keluar akun", "Jadi mode tamu. Tekan lagi", logout.bind(m), "red")
	_google(m, m._box(v, true))
	m._label(v, "Masuk dengan kode akun lain:", 18, true)
	var input := LineEdit.new()
	input.placeholder_text = "XXXX-XXXX-XXXX-XXXX"
	input.max_length = 19
	v.add_child(input)
	var status: Label
	_twice(m, v, "Pulihkan", "Progres di perangkat ini akan diganti. Tekan lagi", func():
		restore(m, input.text, func(answer):
			if answer.has("error"):
				if is_instance_valid(status):
					status.text = str(answer.error)
				return
			sync_profile(m)), "gold")
	status = m._label(v, "Cadangan terkirim otomatis, dan progres dari perangkat lain diambil saat game dibuka.", 15, true, m.DIM)
	if Sfx.opt.name != "" and URL != "":
		_twice(m, v, "Hapus akun", "Hapus PERMANEN dari server, tidak bisa dibatalkan. Tekan lagi", delete_account.bind(m), "red")


# Papan peringkat: kirim dulu angka terbaru, baru ambil daftarnya.
static func leaderboard(m, who: String, by: String, done: Callable) -> void:
	if URL == "":
		done.call({"error": "Server belum disiapkan"})
		return
	var p: Dictionary = m.profile
	var params := {"action": "top", "by": by, "me": p.code}
	if who == "friends":
		params.codes = ",".join(p.friends.map(func(f): return f.code) + [p.code])
	sync_profile(m, true, func(): ask(m, params, done))


# Aplikasi tertutup sendiri: kirim sebabnya supaya bisa diperbaiki (hanya bila sudah mengisi nama).
static func report(m) -> void:
	if URL == "" or Sfx.opt.name == "" or Sfx.opt.crash == "":
		return
	ask(m, {"action": "crash", "key": m.profile.key, "version": Update.version(), "hp": OS.get_model_name(), "report": str(Sfx.opt.crash).left(1200)}, func(_answer): pass)


# Pilih provinsi lalu kabupaten / kota dari daftar (cadangan bila GPS gagal).
static func regions(m, province := "") -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://wilayah.json"))
	var v: VBoxContainer = m.popup("Pilih provinsi" if province == "" else province, 1100)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	m._scroll(v, 480).add_child(g)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name: String in (all.keys() if province == "" else all[province]):
		var b: Button = m._button(g, name, func():
			if province == "":
				regions(m, name)
			else:
				m.profile.province = province
				m.profile.city = name
				m.save_profile()
				profile(m))
		b.add_theme_font_size_override("font_size", 17)
		b.clip_text = true
	m._button(v, "Kembali", profile.bind(m) if province == "" else regions.bind(m), "arrow-left")


# Kirim permintaan berteman. Teman baru masuk daftar sesudah pemilik kode menerimanya (konfirmasi).
static func add_by_code(m, code: String) -> void:
	code = code.strip_edges().to_upper()
	if code.length() != 6 or code == m.profile.code:
		m._toast("Isi 6 huruf kode teman (bukan kodemu)")
		return
	if is_friend(m, code):
		m._toast("Sudah berteman")
		return
	if Sfx.opt.name == "":
		m._toast("Isi nama di Profil dulu, supaya temanmu bisa melihat dan menemukanmu")
		return
	m._toast("Mengirim permintaan ke %s..." % code)
	sync_profile(m, true, func():  # pastikan kita terdaftar di server sebelum meminta
		ask(m, {"action": "request", "key": m.profile.key, "code": m.profile.code, "to": code}, func(data):
			if data.has("error"):
				m._toast(str(data.error) + (" (pemilik kode harus mengisi nama di Profil dulu)" if data.error == "Kode teman tidak ditemukan" else ""))
				return
			Sfx.play("win", 1.0, 1.3)
			Hias.celebrate(m, "Permintaan terkirim ke %s\nMenunggu konfirmasi" % data.name, Color("7dd3fc"))))


# Cek kotak masuk: teman yang menerima permintaanku masuk daftar, permintaan baru menunggu jawabanku.
static func poll(m, then := Callable()) -> void:
	if URL == "" or Sfx.opt.name == "":
		return
	ask(m, {"action": "inbox", "key": m.profile.key, "code": m.profile.code}, func(data):
		if data.has("error"):
			return
		for c in data.get("accepted", []):
			var seat: Dictionary = card_seat(m, c)
			add_friend(m, seat, true)
			Sfx.play("win", 1.0, 1.4)
			Hias.celebrate(m, "%s menerima\npertemananmu!" % seat.name, Color("f472b6"))
		var before: int = m.requests.size()
		m.requests = data.get("requests", [])
		m._sync_menu()
		if m.requests.size() > before:
			Sfx.play("tap", 1.0, 1.5)
			m._toast("%s ingin berteman denganmu" % m.requests[0].name)
		if then.is_valid():
			then.call())


static func card_seat(m, card: Dictionary) -> Dictionary:
	var seat: Dictionary = m.mabar.clean(card)  # data dari server dibatasi dulu
	seat.code = str(card.get("code", "")).left(8)
	return seat


# Jawab permintaan berteman.
static func answer(m, card: Dictionary, yes: bool) -> void:
	ask(m, {"action": "answer", "key": m.profile.key, "code": m.profile.code, "from": card.code, "yes": "1" if yes else "0"}, func(_data): pass)
	m.requests = m.requests.filter(func(r): return r.code != card.code)
	m._sync_menu()
	if yes:
		var seat: Dictionary = card_seat(m, card)
		add_friend(m, seat, true)
		Sfx.play("win", 1.0, 1.2)
		Hias.celebrate(m, "Kamu dan %s\nsekarang berteman!" % seat.name, Color("4ade80"))
	else:
		Sfx.play("tap", 0.8, 0.8)
		m._toast("Permintaan dari %s ditolak" % card.name)
	friends(m, false)


static func new_code() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # tanpa huruf yang mirip
	var out := ""
	for i in 6:
		out += letters[randi() % letters.length()]
	return out


static func my_name() -> String:
	return Sfx.opt.name if Sfx.opt.name != "" else "Penebang"


static func me(m) -> Dictionary:
	var p: Dictionary = m.profile
	return {"name": my_name(), "char": p.char, "weapon": p.weapon, "code": p.code, "motto": p.motto}


static func _field(m, parent: Node, title: String, text: String, limit: int) -> LineEdit:
	m._label(parent, title, 16, false, m.DIM)
	var e := LineEdit.new()
	e.text = text
	e.max_length = limit
	e.custom_minimum_size.y = 46
	parent.add_child(e)
	return e


static func profile(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Profil" + ("  ·  " + Meta.title_of(p) if Meta.title_of(p) != "" else ""), 1100)
	var row: BoxContainer = m._box(v, false, 18)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Screens.preview(m, left, p.char, p.weapon, Vector2(300, 220), true)
	m._label(left, "Kode teman: " + p.code, 22, true, m.GOLD)
	# statistik sebagai tabel dua kolom supaya rapi
	var table := GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("h_separation", 24)
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(table)
	for line in [["Babak selesai", p.stats.get("stages", 0)], ["MUSUH kalah", p.stats.get("kills", 0)], ["Bos tumbang", p.stats.get("bosses", 0)],
			["Koin", p.coins], ["Kayu · bara", "%d · %d" % [p.wood, p.coal]], ["Emas · kristal", "%d · %d" % [p.gold, p.kristal]],
			["Peta bos", "%d/%d" % [p.hunt, Data.HUNTS.size()]], ["Teka-teki", "%d/%d" % [p.adv.solved.size(), Data.MAPS.size()]], ["Skor terbaik", Meta.best(p)]]:
		for i in 2:
			var cell: Label = m._label(table, str(line[i]), 17, false, m.DIM if i == 0 else m.INK)
			cell.autowrap_mode = TextServer.AUTOWRAP_OFF
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	var form: BoxContainer = m._box(row, true, 6)
	var first: BoxContainer = m._box(form, false)
	var name_edit := _field(m, m._box(first, true, 2), "Nama", Sfx.opt.name, 14)
	var motto := _field(m, m._box(first, true, 2), "Semboyan", p.motto, 40)
	var second: BoxContainer = m._box(form, false)
	var province := _field(m, m._box(second, true, 2), "Provinsi", p.province, 30)
	var city := _field(m, m._box(second, true, 2), "Kota / kabupaten", p.city, 40)
	var where: BoxContainer = m._box(form, false)
	var locate: Button = m._button(where, "Pakai lokasiku sekarang", func(): pass, "search", "gold")
	var note: Label = m._label(form, "", 15, true, Color("fda4af"))
	note.visible = false
	var busy := Hias.Busy.new()
	busy.visible = false
	form.add_child(busy)
	var filled := func(found_province: String, found_city: String, problem: String):
		if not is_instance_valid(note):
			return
		locate.disabled = false
		busy.visible = false
		locate.text = "Pakai lokasiku sekarang"
		note.visible = problem != ""
		note.text = problem
		if problem == "":
			province.text = found_province
			city.text = found_city
			m._toast("Lokasi ditemukan, tekan Simpan")
	for old in m.lokasi.done.get_connections():  # popup lama tidak ikut mendengar
		m.lokasi.done.disconnect(old.callable)
	m.lokasi.done.connect(filled)
	locate.pressed.connect(func():
		locate.disabled = true
		locate.text = "Mencari lokasi..."
		note.visible = false
		busy.visible = true
		m.lokasi.ask())
	var keep := func():
		Sfx.set_opt("name", name_edit.text.strip_edges())
		p.motto = motto.text.strip_edges()
		p.province = province.text.strip_edges()
		p.city = city.text.strip_edges()
		m.save_profile()
	m._button(where, "Pilih dari daftar", func():
		keep.call()
		regions(m), "flag", "blue")
	m._button(form, "Simpan profil", func():
		keep.call()
		sync_profile(m)
		m.show_menu()
		m._toast("Profil tersimpan"), "user", "main")
	var google: Dictionary = Sfx.opt.google
	if google_linked(m) and (photo(m) or str(google.get("name", "")) != ""):
		var mine: BoxContainer = m._box(form, false)
		if photo(m):
			photo_box(mine, photo(m), 58)
		if str(google.get("name", "")) != "":
			m._button(mine, "Pakai nama Google", func(): name_edit.text = google.name, "user", "blue")
		m._button(mine, "Pakai wajah karakter" if google.get("on", false) else "Pakai foto Google", func():
			google.on = not google.get("on", false)
			Sfx.set_opt("google", google)
			keep.call()
			m.show_menu()
			profile(m), "", "blue")
	var more: BoxContainer = m._box(form, false)
	m._button(more, "Ganti karakter", func():
		keep.call()
		Screens.characters(m), "", "blue")
	m._button(more, "Teman (%d)" % p.friends.size(), func():
		keep.call()
		friends(m), "", "violet")
	m._button(more, "Gelar", func():
		keep.call()
		Screens.cosmetics(m), "trophy", "violet")
	if URL != "":
		var account: Button = m._button(more, "Akun", func():
			keep.call()
			backup_popup(m), "", "gold")
		var mark := func():
			if is_instance_valid(account):
				account.text = "Akun · Google ✓" if google_linked(m) else "Akun · belum Google"
		mark.call()
		google_check(m, mark)
	if URL != "":
		m._label(form, "Menyimpan = nama, semboyan, provinsi, kota, statistik, cadangan progres, dan laporan bila aplikasi tertutup sendiri dikirim ke server pembuat game. Koordinat tidak dikirim.", 13, true, m.DIM)


static func add_friend(m, seat: Dictionary, confirmed := true) -> void:
	var p: Dictionary = m.profile
	if seat.code == "" or seat.code == p.code:
		return
	p.friends = p.friends.filter(func(f): return f.code != seat.code)
	p.friends.push_front({"code": seat.code, "name": seat.name, "char": seat.char, "motto": seat.motto, "last": Screens.today(), "ok": confirmed})
	m.save_profile()


static func is_friend(m, code: String) -> bool:
	return m.profile.friends.any(func(f): return f.code == code)


# Pesan undangan room yang sedang saya ikuti ("" bila tidak di room).
static func room_message(m) -> String:
	var room: Dictionary = m.mabar.room()
	return "" if room.is_empty() else Link.message(my_name(), room, Update.version(), Update.latest_url())


static func invite(m) -> void:
	if room_message(m) != "":
		Update.share_text(room_message(m))
		return
	var text := "Ayo main Rimba Tycoon bareng aku! Ketuk tautan ini, APK terbaru langsung terunduh:\n%s\nKode temanku: %s" % [Update.latest_url(), m.profile.code]
	Update.share_text(text)


# Daftar teman. Nama, karakter, dan semboyan diambil lagi dari server tiap popup dibuka supaya selalu sama dengan profil mereka.
static func friends(m, refresh := true) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Teman  ·  %d" % p.friends.size(), 960)
	var mine: BoxContainer = m._box(v, false)
	var code_label: Label = m._label(mine, "Kode temanmu: " + p.code, 22, true, m.GOLD)
	code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var copy: Button = m._button(mine, "Salin", func():
		DisplayServer.clipboard_set(p.code)
		m._toast("Kode %s disalin" % p.code), "", "blue")
	copy.size_flags_horizontal = Control.SIZE_SHRINK_END
	copy.custom_minimum_size.x = 160
	m._button(v, "Undang teman (WhatsApp, medsos)", invite.bind(m), "share-2", "blue")
	if URL != "":
		var find: BoxContainer = m._box(v, false)
		var input := LineEdit.new()
		input.placeholder_text = "Kode teman (6 huruf)"
		input.max_length = 6
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		find.add_child(input)
		var go: Button = m._button(find, "Kirim permintaan", func(): add_by_code(m, input.text), "send", "gold")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size.x = 260
	m._label(v, "Permintaan masuk (%d)" % m.requests.size(), 20, true, Color("f472b6") if not m.requests.is_empty() else m.DIM)
	var list: VBoxContainer = m._scroll(v, 300)
	var faces := 0
	for r in m.requests:
		var row: BoxContainer = m._box(m._card(list, Color("4c1d95")), false)
		faces += 1
		if faces <= 6:
			Screens.face(m, row, clampi(int(r.get("char", 0)), 0, Data.CHARS.size() - 1), 0, 64.0)
		var words: Label = m._label(row, "%s  (%s)\n%s" % [r.name, r.code, "Ingin berteman denganmu"], 19, false)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var yes: Button = m._button(row, "Terima", answer.bind(m, r, true), "check", "main")
		yes.size_flags_horizontal = Control.SIZE_SHRINK_END
		yes.custom_minimum_size.x = 150
		var no: Button = m._button(row, "Tolak", answer.bind(m, r, false), "x", "red")
		no.size_flags_horizontal = Control.SIZE_SHRINK_END
		no.custom_minimum_size.x = 140
	if p.friends.is_empty() and m.requests.is_empty():
		m._label(list, "Belum ada teman. Masukkan kodenya, atau main Mabar lalu tekan \"+ Teman\".", 20)
	for f in p.friends:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		faces += 1
		if faces <= 6:
			Screens.face(m, row, clampi(int(f.char), 0, Data.CHARS.size() - 1), 0, 64.0)
		var words: Label = m._label(row, "%s  (%s)\n%s" % [f.name, f.code, f.motto if f.motto != "" else "terakhir main " + f.last], 19, false)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if URL != "":
			var see: Button = m._button(row, "Lihat", view_friend.bind(m, f), "user", "violet")
			see.size_flags_horizontal = Control.SIZE_SHRINK_END
			see.custom_minimum_size.x = 140
		var remove: Button = m._button(row, "Hapus", func():
			p.friends.erase(f)
			m.save_profile()
			friends(m, false), "x", "red")
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		remove.custom_minimum_size.x = 140
	if refresh:
		_refresh_friends(m)


# Profil seorang teman, diambil dari server tiap dibuka.
static func view_friend(m, f: Dictionary) -> void:
	var v: VBoxContainer = m.popup("Profil %s" % f.name, 900)
	var row: BoxContainer = m._box(v, false, 18)
	Screens.face(m, row, clampi(int(f.char), 0, Data.CHARS.size() - 1), 0, 120.0)
	var words: VBoxContainer = m._box(row, true, 4)
	m._label(words, "%s  ·  %s" % [f.name, f.code], 26, false, m.GOLD)
	m._label(words, Data.CHARS[clampi(int(f.char), 0, Data.CHARS.size() - 1)].name, 18, false)
	if f.motto != "":
		m._label(words, "\"%s\"" % f.motto, 18, false, m.DIM)
	view_token += 1
	var token := view_token
	var kept: Dictionary = f.get("seen", {})  # hasil terakhir yang berhasil diambil
	var wait := VBoxContainer.new()
	wait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(wait)
	var spin := Hias.Busy.new()
	spin.kind = "profil"
	wait.add_child(spin)
	var state: Label = m._label(wait, "Memperbarui data" if not kept.is_empty() else "Mengambil profil", 18, true, m.DIM)
	var base := state.text
	var dots := Timer.new()
	dots.wait_time = 0.35
	dots.autostart = true
	state.add_child(dots)
	var step := [0]
	dots.timeout.connect(func():
		step[0] = (step[0] + 1) % 4
		state.text = base + ".".repeat(step[0]))
	var box: VBoxContainer = m._box(v, true, 6)
	if kept.is_empty():
		box.add_child(Hias.Skeleton.new())
	else:
		_show_lines(m, box, kept.lines)
	ask(m, {"action": "find", "code": f.code}, func(data):
		if not Meta.still_wanted(token, view_token) or not is_instance_valid(box):
			return  # popup sudah ditutup atau pindah ke teman lain
		dots.stop()
		spin.queue_free()
		if data.has("error"):
			state.text = "Gagal mengambil profil. Periksa koneksi internet." if str(data.error) == OFFLINE else str(data.error)
			if not kept.is_empty():
				state.text += "\nMenampilkan data %s." % Time.get_datetime_string_from_unix_time(int(kept.at) + int(Time.get_time_zone_from_system().bias) * 60, true).left(16)
			else:
				for old in box.get_children():
					old.queue_free()
			m._button(wait, "Coba lagi", func(): view_friend(m, f), "refresh-cw", "gold")
			return
		var lines: Array = Meta.friend_lines(data)
		state.text = "" if not lines.is_empty() else "Temanmu belum memperbarui game, jadi angkanya belum ada"
		f.seen = {"lines": lines, "at": int(Time.get_unix_time_from_system())}
		m.save_profile()
		for old in box.get_children():
			old.queue_free()
		_show_lines(m, box, lines)
		box.create_tween().tween_property(box, "modulate:a", 1.0, 0.35).from(0.0), 9.0)


const OFFLINE := "Server tidak bisa dihubungi"
static var view_token := 0  # hanya jawaban untuk layar terakhir yang dipakai


static func _show_lines(m, box: Node, lines: Array) -> void:
	for line in lines:
		m._label(box, line, 20, true)


static func _refresh_friends(m) -> void:
	if URL == "":
		return
	var codes := []
	for f in m.profile.friends:
		codes.append(f.code)
	var open := func() -> bool: return is_instance_valid(m.overlay) and str(m.overlay.get_meta("judul", "")).begins_with("Teman")
	poll(m, func(): if open.call(): friends(m, false))
	if codes.is_empty():
		return
	ask(m, {"action": "lookup", "codes": ",".join(codes)}, func(data):
		var known: Dictionary = data.get("friends", {})
		var changed := false
		for f in m.profile.friends:
			if known.has(f.code):
				var now: Dictionary = m.mabar.clean(known[f.code])
				if now.name != f.name or now.char != int(f.char) or now.motto != f.motto:
					f.name = now.name
					f.char = now.char
					f.motto = now.motto
					changed = true
		if changed:
			m.save_profile()
			if open.call():
				friends(m, false))


static func lobby_key(m) -> String:
	var mabar: Node = m.mabar
	return str([mabar.busy(), mabar.in_room(), mabar.net.code, m.found_host, m.searching, m.found_hosts.keys(), mabar.seats.keys(), mabar.expiry >= 0.0,
		mabar.seats.values().map(func(s): return [s.name, s.char, s.motto, s.ready])])


static func expiry_text(left: float) -> String:
	var sec := ceili(maxf(left, 0.0))
	return "Room hangus dalam %02d:%02d jika belum ada pemain lain" % [sec / 60, sec % 60]


# Ada yang belum siap: tanya dulu.
static func _start(m, level: int, together: bool, team := "") -> void:
	var waiting: Array = m.mabar.unready()
	if waiting.is_empty():
		m.mabar.start(level, together, false, team)
		return
	var v: VBoxContainer = m.popup("Belum semua siap", 700)
	m._label(v, "Belum siap: %s. Tetap mulai?" % ", ".join(waiting), 22)
	var row: BoxContainer = m._box(v, false)
	m._button(row, "Tunggu dulu", func(): lobby(m), "arrow-left")
	m._button(row, "Mulai saja", func():
		m.mabar.start(level, together, false, team), "play", "main")


# Pilih misi bersama: Ekspedisi yang sudah terbuka untuk host, atau Gua Rahasia tiga tingkat.
static func team_pick(m) -> void:
	var v: VBoxContainer = m.popup("Misi bersama", 760)
	m._label(v, "Semua main di dunia yang sama dan saling melihat di zona atau ruang yang sama. Bos dibagi, teman pingsan bisa dibangunkan. Hadiah seperempat dan tidak membuka ekspedisi berikutnya.", 18, true, m.DIM)
	var page: VBoxContainer = m._scroll(v, 360)
	m._label(page, "Ekspedisi", 20, false, m.GOLD)
	for i in Data.EXPEDITIONS.size():
		if Meta.expedition_open(m.profile, i):
			m._button(page, Data.EXPEDITIONS[i].name, _start.bind(m, i, true, "ekspedisi"), "flag", "blue")
	m._label(page, "Gua Rahasia", 20, false, m.GOLD)
	for i in Data.GUA_LEVELS.size():
		m._button(page, "Gua %s" % Data.GUA_LEVELS[i], _start.bind(m, i, true, "gua"), "swords", "red")


# Layar cari room: radar beranimasi, room yang ketemu muncul sebagai tombol Gabung.
static func _scan(m, v: VBoxContainer) -> void:
	var scan := Hias.WifiScan.new()
	scan.hosts = m.found_hosts.size()
	v.add_child(scan)
	m._label(v, "Mencari room di Wi-Fi atau hotspot ini..." if m.found_hosts.is_empty() else "Ketemu %d room!" % m.found_hosts.size(), 24, true, m.GOLD)
	for ip in m.found_hosts:
		var join: Button = m._button(v, "Gabung ke room %s  (%s)" % [m.found_hosts[ip], ip], func():
			m.searching = false
			m.mabar.join(false, ip, me(m))
			lobby(m), "play", "main")
		join.pivot_offset = Vector2(400, 29)
		join.create_tween().tween_property(join, "scale", Vector2.ONE, 0.35).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m._button(v, "Berhenti mencari", func():
		m.searching = false
		m.mabar.net.stop()
		lobby(m), "x", "red")


# Gabung dari tautan atau teks tempelan. false = bukan undangan yang dikenal.
static func join_room(m, room: Dictionary) -> void:
	m.searching = false
	m.mabar.leave()
	if room.t == "online":
		m.mabar.join(true, room.k, me(m))
	else:
		m.mabar.join(false, room.ip, me(m), room.p)
	lobby(m)


# Papan klip hanya dibaca saat tombol ini ditekan.
static func paste_join(m) -> void:
	var room := Link.parse(DisplayServer.clipboard_get())
	if room.is_empty():
		m._toast("Belum ada undangan di papan klip. Salin pesan undangan atau kode 6 angka dulu.")
	elif room.t == "online" and Fire.HOST == "":
		m._toast("Versi ini tidak punya server online")
	else:
		join_room(m, room)


static func lobby(m) -> void:
	var mabar: Node = m.mabar
	var net: Node = mabar.net
	var v: VBoxContainer = m.popup("Mabar", 1040)
	m.overlay.set_meta("lobi", lobby_key(m))
	var head: BoxContainer = m._box(v, false, 8)  # tetap di atas: jaringan dan hitung mundur room
	var signal_row: BoxContainer = m._box(head, false, 8)
	signal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var label: Label = m._label(signal_row, "Jaringan:", 16, false, m.DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var timer := Timer.new()  # angka jaringan ikut teksnya, tanpa kotak atau warna sendiri
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func(): label.text = "Jaringan: %s  ·  %s" % [m.net_label(), Meta.ping_level(m.ping)])
	label.add_child(timer)
	label.text = "Jaringan: %s  ·  %s" % [m.net_label(), Meta.ping_level(m.ping)]
	if net.hosting and mabar.in_room() and mabar.expiry >= 0.0:
		var left: Label = m._label(head, expiry_text(mabar.expiry), 18, true, Color("fda4af"))
		m.overlay.set_meta("hangus", left)
		var more: Button = m._button(head, "Perpanjang", func():
			if mabar.extend():
				left.text = expiry_text(mabar.expiry), "", "gold")
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.custom_minimum_size.x = 180
	var page: VBoxContainer = m._scroll(v, 420)  # isi bergulir; tombol utama di bawahnya selalu terlihat
	if m.searching and not mabar.busy():
		_scan(m, page)
		return
	if not mabar.busy():
		m._label(page, "Lomba Tebang (skor tertinggi menang) atau Lawan Bos Bersama (kalahkan satu bos berdua sampai berempat). Maksimal 4 orang.", 19, true, m.DIM)
		var make: BoxContainer = m._box(page, false)
		var web := OS.has_feature("web")  # browser tidak bisa jaringan Wi-Fi langsung
		if not web:
			m._button(make, "Buat room Wi-Fi / hotspot", func():
				mabar.host(false, me(m))
				lobby(m), "", "main")
		if Fire.HOST != "":  # online hanya bila server.txt ikut dibangun
			m._button(make, "Buat room online", func():
				mabar.host(true, me(m))
				lobby(m), "", "blue")
			m._label(page, "Online: host keluar atau putus, pemain tertua jadi host dan room lanjut. Jaga Api: MUSUH sama (internet lancar); mode lain MUSUH tiap pemain sendiri.\nLawan Bos online: hadiah menang seperempat dan tidak membuka peta baru.", 16, true, m.DIM)
		var paste: Button = m._button(page, "Tempel & Gabung", paste_join.bind(m), "share-2", "gold")
		paste.name = "Tempel"
		var join: BoxContainer = m._box(page, false)
		var target := LineEdit.new()
		target.placeholder_text = "Kode room 6 angka" if web else "IP host, atau tekan Cari room" if Fire.HOST == "" else "Kode room 6 angka, atau IP host (Wi-Fi)"
		target.text = m.found_host
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join.add_child(target)
		var go: Button = m._button(join, "Gabung", func():
			var text := target.text.replace(" ", "").strip_edges()  # kode ditempel dengan spasi tetap diterima
			if text == "" or (Fire.HOST == "" and not "." in text):
				m._toast("Isi dulu IP host")
				return
			m.searching = false
			mabar.join(not "." in text, text, me(m))
			lobby(m), "", "gold")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size.x = 200
		if not web:
			m._button(page, "Cari room di Wi-Fi ini", func():
				m.searching = true
				m.found_hosts.clear()
				m.found_host = ""
				net.search_lan()
				lobby(m), "search")
		return
	var info := "Menghubungkan..."
	var ips := []
	if mabar.in_room():
		if net.hosting:
			info = "Kode room: %s" % net.code
			if net.backend != "online":
				ips = Meta.sort_ips(Array(net.local_ips()))
				info = "Teman gabung dengan IP: %s" % (ips[0] if ips.size() else "-")
				if ips.size() > 1:
					info += "\nLainnya: %s" % ", ".join(ips.slice(1).map(func(x): return x + (" (virtual?)" if x.begins_with("172.") else "")))
		else:
			info = "Sudah masuk. Tunggu host menekan Mulai."
	if not mabar.in_room():
		page.add_child(Hias.WifiScan.new())  # sedang menyambung
	m._label(page, info, 22, true, m.GOLD)
	if mabar.in_room():  # host dan tamu sama-sama bisa mengundang
		var copy: BoxContainer = m._box(page, false)
		var room: Dictionary = mabar.room()
		if net.hosting and not room.is_empty():
			var plain: String = room.ip if room.t == "lan" else room.k
			m._button(copy, "Salin IP" if room.t == "lan" else "Salin kode", func():
				DisplayServer.clipboard_set(plain)
				m._toast("%s disalin" % plain), "", "blue")
		var send: Button = m._button(copy, "Bagikan Link", func(): Update.share_text(room_message(m)), "share-2", "blue")
		send.disabled = room.is_empty()
		var keep: Button = m._button(copy, "Salin Undangan", func():
			DisplayServer.clipboard_set(room_message(m))
			m._toast("Undangan disalin, tempel di WhatsApp"), "", "main")
		keep.disabled = room.is_empty()
	var grid := GridContainer.new()  # empat kursi 2x2
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	var ready: Array = []  # tombol Siap tamu pindah ke bawah
	for id in mabar.seats:
		var seat: Dictionary = mabar.seats[id]
		var inner: BoxContainer = m._card(grid, m.CARD)
		var top_row: BoxContainer = m._box(inner, false, 8)
		if seat.watch:
			var eye := TextureRect.new()
			eye.texture = load("res://icons/eye.svg")
			eye.custom_minimum_size = Vector2(32, 32)
			eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			eye.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			eye.modulate = Color("7dd3fc")
			top_row.add_child(eye)
		var state: String = "PENONTON" if seat.watch else ("HOST" if id == mabar.host_id else ("Siap" if seat.ready else "Belum siap"))
		var words: Label = m._label(top_row, "%s%s" % [Meta.seat_label(seat.name, Data.CHARS[seat.char].name, id == net.id, state), "\n" + seat.motto if seat.motto != "" else ""], 17, false)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == net.id and not net.hosting and not seat.watch:
			ready.append(seat)
		var row: BoxContainer = m._box(inner, false, 8)
		row.alignment = BoxContainer.ALIGNMENT_END
		if net.hosting and id != net.id:
			var out: Button = m._button(row, "Kick", func():
				mabar.kick(id)
				lobby(m), "x", "red")
			out.custom_minimum_size.x = 130
		if id != net.id and not is_friend(m, seat.code):
			var add: Button = m._button(row, "+ Teman", func():
				add_by_code(m, seat.code), "", "violet")
			add.custom_minimum_size.x = 150
		if row.get_child_count() == 0:
			row.queue_free()
	for i in maxi(mabar.net.MAX_PLAYERS - mabar.seats.size(), 0):
		var empty: Label = m._label(m._card(grid, Color(0.09, 0.1, 0.26)), "Kursi %d  ·  Menunggu pemain..." % (mabar.seats.size() + i + 1), 16, true, m.DIM)
		empty.custom_minimum_size.y = 26
	var buttons: BoxContainer = m._box(v, false)
	for seat in ready:
		m._button(buttons, "Batal siap" if seat.ready else "Siap", func():
			Sfx.play("siap")
			mabar.set_ready(not seat.ready)
			lobby(m), "", "gold" if seat.ready else "main")
	if net.hosting and mabar.in_room():
		var level: int = Sfx.opt.unlocked
		var start: Button = m._button(buttons, "Mulai lomba (babak %d)" % level, _start.bind(m, level, false), "play", "main")
		start.disabled = mabar.seats.size() < 2
		var map: int = mini(m.profile.hunt, Data.HUNTS.size() - 1)
		var raid: Button = m._button(buttons, "Lawan Bos: %s" % Data.HUNTS[map].boss, _start.bind(m, map, true), "swords", "red")
		raid.disabled = mabar.seats.size() < 2
		var camp: Button = m._button(buttons, "Jaga Api", func():
			m.mabar.start(0, true, true), "flame", "gold")
		camp.disabled = not mabar.can_fire()
		camp.name = "JagaApi"
		var team: Button = m._button(buttons, "Misi bersama", team_pick.bind(m), "flag", "blue")
		team.disabled = not mabar.can_team()
		team.name = "Misi"
	m._button(buttons, "Keluar room", func():
		mabar.leave()
		lobby(m), "x", "red")
