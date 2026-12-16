# Update terakhir: Rabu, 16/12/2026 20:00 WIB
# Profil, teman, dan lobi mabar. `m` = main.gd.
extends RefCounted

const Screens := preload("res://screens.gd")


# Alamat server Apps Script (server_gas.txt tidak ikut git). Kosong = fitur server mati.
static var URL := FileAccess.get_file_as_string("res://server_gas.txt").strip_edges()


# Panggil server; `done` menerima Dictionary (berisi "error" bila gagal).
static func ask(m, params: Dictionary, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = 25.0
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
static func sync_profile(m, retry := true) -> void:
	if URL == "" or Sfx.opt.name == "":
		return
	var p: Dictionary = m.profile
	ask(m, {"action": "save", "key": p.key, "code": p.code, "name": my_name(), "motto": p.motto, "city": p.city,
		"char": Data.CHARS[p.char].name, "coins": p.coins, "stage": Sfx.opt.unlocked, "maps": p.adv.solved.size(), "hunt": p.hunt,
		"kills": int(p.stats.get("kills", 0)), "bosses": int(p.stats.get("bosses", 0)), "version": Update.version()},
		func(data):
			if data.get("error") == "code_taken" and retry:  # kode teman kebetulan sama dengan orang lain
				p.code = new_code()
				m.save_profile()
				sync_profile(m, false))


static func add_by_code(m, code: String) -> void:
	code = code.strip_edges().to_upper()
	if code.length() != 6 or code == m.profile.code:
		m._toast("Isi 6 huruf kode teman (bukan kodemu)")
		return
	m._toast("Mencari %s..." % code)
	ask(m, {"action": "find", "code": code}, func(data):
		if data.has("error"):
			m._toast(str(data.error))
			return
		var seat: Dictionary = m.mabar.clean(data)  # data dari server dibatasi dulu
		seat.code = code
		add_friend(m, seat)
		friends(m))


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
	var v: VBoxContainer = m.popup("Profil", 1040)
	var row: BoxContainer = m._box(v, false, 18)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Screens.preview(m, left, p.char, p.weapon, Vector2(280, 240), true)
	m._label(left, "Kode teman: " + p.code, 22, true, m.GOLD)
	var best := 0
	for r in p.board:
		best = maxi(best, int(r.score))
	m._label(left, "Babak selesai %d  ·  Musuh %d  ·  Bos %d\nPeta %d/%d  ·  Skor terbaik %d" % [p.stats.get("stages", 0), p.stats.get("kills", 0),
		p.stats.get("bosses", 0), p.adv.solved.size(), Data.MAPS.size(), best], 17, true, m.DIM)
	var form: BoxContainer = m._box(row, true, 4)
	var name_edit := _field(m, form, "Nama", Sfx.opt.name, 14)
	var motto := _field(m, form, "Semboyan", p.motto, 40)
	var city := _field(m, form, "Kota asal", p.city, 30)
	var keep := func():
		Sfx.set_opt("name", name_edit.text.strip_edges())
		p.motto = motto.text.strip_edges()
		p.city = city.text.strip_edges()
		m.save_profile()
	m._button(form, "Simpan profil", func():
		keep.call()
		sync_profile(m)
		m.show_menu()
		m._toast("Profil tersimpan"), "user", "main")
	if URL != "":
		m._label(form, "Dengan menyimpan, nama, semboyan, kota, dan statistik dikirim ke server pembuat game.", 14, true, m.DIM)
	var more: BoxContainer = m._box(form, false)
	m._button(more, "Ganti karakter", func():
		keep.call()
		Screens.characters(m), "", "blue")
	m._button(more, "Teman (%d)" % p.friends.size(), func():
		keep.call()
		friends(m), "", "violet")


static func add_friend(m, seat: Dictionary) -> void:
	var p: Dictionary = m.profile
	if seat.code == "" or seat.code == p.code:
		return
	p.friends = p.friends.filter(func(f): return f.code != seat.code)
	p.friends.push_front({"code": seat.code, "name": seat.name, "char": seat.char, "motto": seat.motto, "last": Screens.today()})
	m.save_profile()
	m._toast("%s ditambahkan jadi teman" % seat.name)


static func is_friend(m, code: String) -> bool:
	return m.profile.friends.any(func(f): return f.code == code)


static func invite(m) -> void:
	var text := "Ayo mabar Rimba Tycoon! Unduh: https://github.com/%s/releases/latest/download/RimbaTycoon.apk" % m.Update.REPO
	var net: Node = m.mabar.net
	if net.backend == "online" and net.code != "":
		text += "\nKode room: %s (menu Mabar, Gabung online)" % net.code
	OS.shell_open("https://wa.me/?text=" + text.uri_encode())


static func friends(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Teman  ·  %d" % p.friends.size(), 960)
	m._label(v, "Kode temanmu: " + p.code, 22, true, m.GOLD)
	if URL != "":
		var find: BoxContainer = m._box(v, false)
		var input := LineEdit.new()
		input.placeholder_text = "Kode teman (6 huruf)"
		input.max_length = 6
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		find.add_child(input)
		var go: Button = m._button(find, "Tambah", func(): add_by_code(m, input.text), "search", "gold")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size.x = 200
	var list: VBoxContainer = m._scroll(v, 320)
	if p.friends.is_empty():
		m._label(list, "Belum ada teman. Masukkan kodenya, atau main Mabar lalu tekan \"+ Teman\".", 20)
	for f in p.friends:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		m._label(row, "%s  (%s)\n%s" % [f.name, f.code, f.motto if f.motto != "" else "terakhir main " + f.last], 19, false)
		var remove: Button = m._button(row, "Hapus", func():
			p.friends.erase(f)
			m.save_profile()
			friends(m), "x", "red")
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		remove.custom_minimum_size.x = 160
	m._button(v, "Undang teman lewat WhatsApp", invite.bind(m), "share-2", "main")


static func lobby_key(m) -> String:
	var mabar: Node = m.mabar
	return str([mabar.busy(), mabar.in_room(), mabar.net.code, m.found_host, mabar.seats.keys(),
		mabar.seats.values().map(func(s): return [s.name, s.char, s.motto])])


static func lobby(m) -> void:
	var mabar: Node = m.mabar
	var net: Node = mabar.net
	var v: VBoxContainer = m.popup("Mabar  ·  Lomba Tebang", 1040)
	m.overlay.set_meta("lobi", lobby_key(m))
	if not mabar.busy():
		m._label(v, "Semua pemain main babak yang sama serentak, saling terlihat, skor tertinggi menang. Maksimal 4 orang.", 19, true, m.DIM)
		var make: BoxContainer = m._box(v, false)
		m._button(make, "Buat room Wi-Fi / hotspot", func():
			mabar.host(false, me(m))
			lobby(m), "", "main")
		if Fire.HOST != "":  # online hanya bila server.txt ikut dibangun
			m._button(make, "Buat room online", func():
				mabar.host(true, me(m))
				lobby(m), "", "blue")
		var join: BoxContainer = m._box(v, false)
		var target := LineEdit.new()
		target.placeholder_text = "IP host, atau tekan Cari room" if Fire.HOST == "" else "Kode room 6 angka, atau IP host (Wi-Fi)"
		target.text = m.found_host
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join.add_child(target)
		var go: Button = m._button(join, "Gabung", func():
			var text := target.text.strip_edges()
			if text == "" or (Fire.HOST == "" and not "." in text):
				m._toast("Isi dulu IP host")
				return
			mabar.join(not "." in text, text, me(m))
			lobby(m), "", "gold")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size.x = 200
		m._button(v, "Cari room di Wi-Fi ini", func(): net.search_lan(), "search")
		return
	var info := "Menghubungkan..."
	if mabar.in_room():
		if net.hosting:
			info = "Kode room: %s" % net.code if net.backend == "online" else "Teman gabung dengan IP: %s" % ", ".join(net.local_ips())
		else:
			info = "Sudah masuk. Tunggu host menekan Mulai."
	m._label(v, info, 26, true, m.GOLD)
	for id in mabar.seats:
		var seat: Dictionary = mabar.seats[id]
		var row: BoxContainer = m._box(m._card(v, m.CARD), false)
		m._label(row, "%s%s  ·  %s\n%s" % [seat.name, "  (kamu)" if id == net.id else "", Data.CHARS[seat.char].name, seat.motto], 19, false)
		if id != net.id and not is_friend(m, seat.code):
			var add: Button = m._button(row, "+ Teman", func():
				add_friend(m, seat)
				lobby(m), "", "violet")
			add.size_flags_horizontal = Control.SIZE_SHRINK_END
			add.custom_minimum_size.x = 170
	var buttons: BoxContainer = m._box(v, false)
	if net.hosting and mabar.in_room():
		var level: int = Sfx.opt.unlocked
		var start: Button = m._button(buttons, "Mulai lomba (babak %d)" % level, mabar.start.bind(level), "play", "main")
		start.disabled = mabar.seats.size() < 2
	m._button(buttons, "Undang", invite.bind(m), "share-2", "blue")
	m._button(buttons, "Keluar room", func():
		mabar.leave()
		lobby(m), "x", "red")
