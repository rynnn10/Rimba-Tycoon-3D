extends Node
# Update terakhir: Minggu, 27/12/2026 01:58 WIB
# Video fitur tiap rilis. Daftar segmen = baru.json; tiap "id" wajib punya fungsi _seg_<id> di bawah.
#   python alat/video.py
# Hasilnya ../VIDEO-FITUR.mp4 (ditimpa tiap update), ikut diunggah rilis.py bersama APK.

const FPS := 30.0

var m
var caption: Label
var header: Label
var card: ColorRect
var card_box: VBoxContainer
var keep := {}  # simpanan pemain dikembalikan sesudah merekam
var news: Dictionary
var Layar = load("res://screens.gd")
var Buku = load("res://panduan.gd")
var top: CanvasLayer
var veil: ColorRect  # pindah adegan lewat hitam, tanpa teks yang bertumpuk
var lines: Array = []  # subtitle yang tampil di segmen berjalan, untuk laporan


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	news = Buku.news()
	for path in [Sfx.CONFIG, "user://telemetri.json", "user://lanjut_jelajah.save", "user://telemetri.json.bak"]:
		keep[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	ProjectSettings.set_setting("application/config/version", news.versi)  # footer menampilkan versi yang akan dirilis
	Update.auto_tutorial = false
	load("res://social.gd").URL = ""  # tidak mengirim data apa pun
	for key in ["sfx", "music", "meter"]:
		Sfx.opt[key] = true
	Sfx.opt.mute = false
	Sfx.opt.menu = {}
	Sfx.opt.music_vol = 0.25  # efek ketukan dan popup tetap terdengar di atas musik
	Sfx.opt.sfx_vol = 1.0
	m = load("res://main.tscn").instantiate()
	add_child(m)
	_strip()
	_card("%d hal baru" % news.fitur.size())
	await _prepare()
	await _dip(func(): card.visible = false)
	var done := []
	var at := 0
	for f in news.fitur:
		at += 1
		_say("  %d/%d  %s  " % [at, news.fitur.size(), f.judul], f.sesudah)
		var start := Engine.get_process_frames()
		lines = [f.sesudah]
		await call("_seg_" + f.id)
		var used := (Engine.get_process_frames() - start) / FPS
		if used < float(f.durasi):
			await wait(float(f.durasi) - used)
		done.append({"id": f.id, "judul": f.judul, "mulai": snappedf(start / FPS, 0.1), "detik": snappedf(maxf(used, float(f.durasi)), 0.1), "teks": lines})
		print("segmen ", f.id, " ", done.back().detik, " dtk")
	_lift(false)
	_say("", "")
	var akhir := Engine.get_process_frames() / FPS
	await _dip(_card.bind("Yang baru di versi ini"))
	await wait(2.5)
	var out := FileAccess.open("res://build/video_segmen.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"versi": news.versi, "segmen": done, "outro": snappedf(akhir, 0.1)}))
	out.close()
	for path: String in keep:
		if keep[path] == null:
			DirAccess.remove_absolute(path)
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(keep[path])
			file.close()
	DirAccess.remove_absolute("user://catatan_video.json")
	get_tree().quit()


# Data contoh yang terisi, supaya rekor, hasil Pos, dan Kebun benar-benar terlihat.
func _data() -> void:
	var now := int(Time.get_unix_time_from_system())
	m.profile = Meta.load_from({"key": "0123456789abcdef", "code": "CONTOH", "coins": 5000, "wood": 500, "coal": 200, "gold": 40, "kristal": 12, "taring": 4,
		"camp": {"pos": 3, "dapur": 2, "bengkel": 2, "altar": 1, "kandang": 1, "kebun": 1}, "pos_at": now - 9 * 3600, "up": {"axe": 2, "bag": 1},
		"garden": {"crop": Data.CROPS.keys()[0], "at": now - 100 * 3600}, "hunt": 3, "province": "Jawa Barat", "pins": ["gua"], "xp": 999999, "tutor": true,
		"board": [{"score": 4200, "label": "Babak 3", "date": ""}, {"score": 1800, "label": "Bertahan 95 dtk", "date": ""}],
		"raya": {"best": 0.62}, "stats": {"wood": 1240}})
	m.known_level = 99
	m.note_file = "user://catatan_video.json"
	while Meta.serang(m.profile) < 18 and m.profile.up.axe < 10:  # saran hijau dan jingga sama-sama tampil
		m.profile.up.axe += 1
	m.profile.login = {"day": Layar.day(), "next": 1}
	m.profile.presets = {"0": {"tag": "Tani", "char": 0, "weapon": 0, "pet": "", "slots": []}, "1": {"tag": "Bos", "char": 0, "weapon": 1, "pet": "", "slots": []}}
	m.profile.arms = [0, 1]
	Sfx.opt.stars = {"1": 3, "2": 3, "3": 2}
	Sfx.opt.unlocked = 5


func _prepare() -> void:
	await wait(3.0)
	var t := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + 7 * 3600)  # footer: waktu rekam WIB
	m.updated = ", %02d/%02d/%d %02d:%02d WIB" % [t.day, t.month, t.year, t.hour, t.minute]
	_data()
	m.start(1, "jelajah")  # membuat satu permainan tersimpan untuk label "Lanjutkan"
	await wait(0.3)
	m.show_menu()
	_data()
	m.close_popup()
	m.show_menu()


# Kartu judul: logo, lencana versi, lalu daftar fitur dua kolom.
func _card(note: String) -> void:
	for old in card_box.get_children():
		old.free()
	_line(card_box, "RIMBA TYCOON", 68, Color("ffd66b"))
	var badge := _line(card_box, "  v%s  " % news.versi, 26, Color("052e16"))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("normal", _plate(Color("4ade80")))
	_line(card_box, note, 24, Color("e2e8f0"))
	var grid := HFlowContainer.new()  # baris terakhir yang ganjil tetap di tengah
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.custom_minimum_size.x = 1220
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	card_box.add_child(grid)
	for f in news.fitur:
		var item := _line(grid, "  " + f.judul + "  ", 21, Color("f8fafc"))
		item.custom_minimum_size = Vector2(390, 40)
		item.add_theme_stylebox_override("normal", _plate(Color("26306e")))
	card.visible = true
	card.modulate.a = 1.0


func _line(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _plate(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(10)
	return s


func _say(title: String, text: String) -> void:
	header.text = title
	caption.text = text
	header.visible = title != ""
	caption.visible = text != ""


func _strip() -> void:
	top = CanvasLayer.new()
	top.layer = 30
	add_child(top)
	card = ColorRect.new()
	card.color = Color("141a46")
	card.size = Vector2(1280, 720)
	top.add_child(card)
	card_box = VBoxContainer.new()
	card_box.size = Vector2(1280, 720)
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_box.add_theme_constant_override("separation", 16)
	card.add_child(card_box)
	var back := _plate(Color(0, 0, 0, 0.82))
	header = Label.new()
	header.position = Vector2(8, 690)
	header.add_theme_font_size_override("font_size", 17)
	header.add_theme_color_override("font_color", Color("7dd3fc"))
	header.add_theme_stylebox_override("normal", back)
	caption = Label.new()
	caption.position = Vector2(340, 684)
	caption.size = Vector2(932, 34)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 21)
	caption.add_theme_color_override("font_color", Color("ffd66b"))
	caption.add_theme_stylebox_override("normal", back)
	top.add_child(header)
	top.add_child(caption)
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.size = Vector2(1280, 720)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(veil)
	_say("", "")


func _dip(change: Callable) -> void:
	await veil.create_tween().tween_property(veil, "color:a", 1.0, 0.1).finished
	change.call()
	await veil.create_tween().tween_property(veil, "color:a", 0.0, 0.1).finished


# Ganti subtitle saja ("" = bar disembunyikan).
func _sub(text: String) -> void:
	caption.text = text
	caption.visible = text != ""
	if text != "":
		lines.append(text)


# Di halaman utama: tampilan game dinaikkan sedikit supaya footer tidak tertutup bar subtitle.
func _lift(on: bool) -> void:
	var k := 690.0 / 720.0 if on else 1.0
	var fit := Transform2D(0.0, Vector2(k, k), 0.0, Vector2(640.0 * (1.0 - k), 0.0))
	get_viewport().global_canvas_transform = fit
	top.transform = fit.affine_inverse()


func _buttons(text: String) -> Array:
	return m.find_children("*", "Button", true, false).filter(func(b): return b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion())


# Ketukan jari terlihat, lalu tombol ditekan sungguhan.
func _tap(text: String, after := 1.0, index := 0) -> void:
	var found := _buttons(text)
	if found.size() <= index:
		push_error("tombol tidak ada: " + text)
		return
	var b: Button = found[index]
	_ripple(b.get_global_rect().get_center())
	await wait(0.25)
	if is_instance_valid(b):
		b.pressed.emit()
	await wait(after)


func _ripple(at: Vector2) -> void:
	var dot := Panel.new()
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(1, 1, 1, 0.35)
	ring.border_color = Color("ffd66b")
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(30)
	dot.add_theme_stylebox_override("panel", ring)
	dot.size = Vector2(60, 60)
	dot.position = get_viewport().global_canvas_transform * at - dot.size / 2
	dot.pivot_offset = dot.size / 2
	var layer := CanvasLayer.new()
	layer.layer = 29
	add_child(layer)
	layer.add_child(dot)
	var tw := dot.create_tween()
	tw.tween_property(dot, "scale", Vector2.ONE * 0.6, 0.2).from(Vector2.ONE * 1.4)
	tw.tween_property(dot, "modulate:a", 0.0, 0.25)
	tw.tween_callback(layer.queue_free)


func _slide(to: int, seconds := 1.2, which := 0) -> void:
	var lists: Array = m.overlay.find_children("*", "ScrollContainer", true, false)
	if lists.size() > which:
		lists[which].create_tween().tween_property(lists[which], "scroll_vertical", to, seconds).set_trans(Tween.TRANS_SINE)
	await wait(seconds + 0.3)


func _seg_latihbos() -> void:
	m.start(0, "desa")
	await wait(2.0)
	Layar.folk(m, Data.DESA.filter(func(d): return d.id == "bos")[0])
	await wait(1.5)
	await _tap("Latihan bos 60 detik", 1.0)
	for f in m.game.s.enemies:
		f.wake = 0.0
		f.special = 0.3
	await wait(7.0)
	m.game.s.time = 0.3
	await wait(2.5)
	await _tap("Kembali", 0.8)
	m.close_popup()
	m.show_menu()


func _seg_pengingat() -> void:
	_lift(true)  # pesan kecil tidak boleh tertutup bar subtitle
	_sub("")
	await _tap("Tampilan", 0.5)
	var scroll: ScrollContainer = m.overlay.find_children("*", "ScrollContainer", true, false)[0]
	_sub("Grup PENGINGAT tanpa tombol uji")
	await _slide(int(m.notif_box.get_parent().get_parent().position.y), 0.6)
	await wait(0.6)
	m.Pengingat.simulate = true
	_ripple(m.notif_box.get_global_rect().get_center() + Vector2(m.notif_box.size.x / 2 - 40, 0))
	await wait(0.25)
	m.notif_box.button_pressed = true
	m._permission_result(m.Pengingat.IZIN, false)
	await wait(0.2)
	scroll.ensure_control_visible(m.notif_warn)
	_sub("Simulasi izin ditolak: muncul tombol ke Pengaturan HP")
	await wait(2.0)
	await _tap("Buka Pengaturan Notifikasi HP", 0.2)
	_sub("Di HP membuka Pengaturan; di PC hanya pesan ini")
	await wait(1.8)
	m.Pengingat.simulate = false
	m._refresh_reminder()
	_sub("Simulasi sudah diizinkan: peringatan hilang sendiri")
	await wait(1.6)
	_sub("")
	await _close()


func _seg_mspolos() -> void:
	m.show_menu()
	_lift(true)
	await wait(0.6)
	_ripple(m.fps_label.get_global_rect().position + Vector2(90, 10))
	_sub("FPS dan ms satu teks polos, tanpa kotak warna")


func _seg_pitababak() -> void:
	m.profile = Meta.load_from({"key": "0123456789abcdef", "tutor": true, "up": {"pickaxe": 1}, "login": {"day": Layar.day(), "next": 1}})
	Sfx.opt.unlocked = 12
	m.show_menu()
	_lift(true)
	_sub("Pita saran kini ringkas dan tidak menimpa Gudang")
	await wait(1.2)
	var pill: Button = m.root.find_child("Saran", true, false)
	_ripple(pill.get_global_rect().get_center())


func _seg_ringkas() -> void:
	Sfx.opt.unlocked = 1
	_lift(false)
	_sub("Pemain baru: tiga mode utama menonjol")
	Layar.play_menu(m)
	await wait(1.8)
	_sub("Kelompok lain dibuka dengan satu ketuk")
	await _tap("Petualangan & Tantangan  (5 mode)  ▾", 0.6)
	await _slide(330, 1.0)
	await wait(0.8)
	_sub("")
	await _close()
	Sfx.opt.unlocked = 5
	_data()


func _seg_keluar() -> void:
	m.start(0, "gua")
	await wait(1.5)
	_sub("Gua Rahasia: buka jeda lalu Menu utama")
	m.show_pause()
	await wait(1.0)
	await _tap("Menu utama\nSesi ini tidak bisa dilanjutkan", 0.4)
	_sub("Ditanya dulu, karena sesi ini tidak tersimpan")
	await wait(2.0)
	await _tap("Batal", 0.6)
	_sub("")
	m.show_menu()


func _seg_ujiperforma() -> void:
	m.show_menu()
	m.show_test_data()
	_sub("Data uji HP: tombol Uji Performa")
	await wait(1.0)
	await _tap("Uji Performa (10 dtk)", 0.2)
	_sub("Mengukur halaman utama 10 detik (angka rekaman PC, bukan HP)")
	await wait(10.3)
	_sub("Hasil dan saran GRAFIS; Terapkan bila setuju")
	await wait(1.8)
	await _tap("Terapkan", 0.8)
	_sub("")


func _close(pause := 0.3) -> void:
	m.close_popup()
	await wait(pause)


func _seg_tata() -> void:
	m.show_menu()
	await wait(4.0)


func _seg_saklar() -> void:
	await _tap("Tampilan", 1.0)
	var boxes: Array = m.overlay.find_children("*", "CheckButton", true, false)
	for i in [1, 2]:
		boxes[i].button_pressed = false
		await wait(0.6)
		boxes[i].button_pressed = true
		await wait(0.6)
	await _slide(330, 1.0)
	await wait(0.8)
	await _close()


func _seg_mode() -> void:
	Layar.play_menu(m)
	await wait(2.5)
	await _close()
	var keep_profile: Dictionary = m.profile
	var keep_unlocked: int = Sfx.opt.unlocked
	var keep_stars: Dictionary = Sfx.opt.stars
	m.profile = Meta.load_from({})  # akun baru: penanda pemula tampil
	Sfx.opt.unlocked = 1
	Sfx.opt.stars = {}
	Layar.play_menu(m)
	await wait(2.0)
	await _slide(330, 1.0)
	m.profile = keep_profile
	Sfx.opt.unlocked = keep_unlocked
	Sfx.opt.stars = keep_stars
	await _close()


func _seg_taring() -> void:
	Buku.info(m)
	await wait(0.8)
	var search: LineEdit = m.overlay.find_children("*", "LineEdit", true, false)[0]
	for n in range(1, 7):
		search.text = "taring".left(n)
		search.text_changed.emit(search.text)
		await wait(0.12)
	await wait(1.0)
	for r in m.overlay.find_children("*", "RichTextLabel", true, false):
		if "Jimat Taring" in r.get_parsed_text():
			var list: Node = r
			while not list is ScrollContainer:
				list = list.get_parent()
			list.ensure_control_visible(r)
			break
	await wait(3.0)
	await _close()


func _seg_musuh() -> void:
	Buku.foe_move = "auto"
	Buku.open(m, 5)
	await wait(0.8)
	await _tap("Bos " + Data.THEMES[0].name, 1.2)
	await _tap("Serang !", 1.5)
	await _slide(600, 1.2, 1)
	await wait(1.0)
	await _close()


func _seg_jaka() -> void:
	var i: int = Data.CHARS.size() - 1
	m.profile.coins = 18000
	Layar.characters(m, i)
	_sub("Karakter premium di layar Karakter: 15000 koin")
	await wait(2.6)
	await _tap("Beli 15000 koin", 1.6)
	_sub("Dibeli: keris, +1 nyawa, lari dan koin lebih tinggi")
	await wait(2.0)
	await _close()


func _seg_jurusnaga() -> void:
	m.profile.char = Data.CHARS.size() - 1
	if not Data.CHARS.size() - 1 in m.profile.owned:
		m.profile.owned.append(Data.CHARS.size() - 1)
	await _mode("bertahan", 1)
	for k in 4:
		var e: Dictionary = m.game.spawn_foe("pendekar", m.world.pos2() + Vector2.from_angle(k * 1.6) * 2.4)
		e.hp = 60.0
		e.wake = 30.0
	_sub("Serang: tebasan keris")
	await _hit(5, 0.6)
	m.game.s.rage = Game.RAGE
	m._skill()
	_sub("Jurus Tusuk Naga: musuh sekitar terkena dan kaget")
	await wait(3.0)
	_sub("")


func _seg_karakter() -> void:
	Layar.characters(m)
	await wait(1.0)
	await _tap("Terkunci", 1.0)
	await _tap("Urut: Bawaan", 1.0)
	await _tap("Semua", 0.6)
	Layar.characters(m, 3)
	await wait(1.8)
	await _slide(300, 0.8)
	await _close()
	Layar.weapons(m, 4)
	await wait(2.0)
	await _close()


func _seg_kekuatan() -> void:
	Layar.stats(m)
	await wait(1.5)
	await _tap("Tingkatkan", 2.5, 4)  # baris Lari: Sepatu di Toko
	await _close(0.2)
	await _close()


func _seg_markas() -> void:
	m.show_menu()
	await wait(2.5)
	await _tap("MARKAS", 1.5)
	await _slide(260, 1.2)
	await _close()


func _seg_preset() -> void:
	Layar.hunts(m)
	await wait(2.0)
	await _tap("Preset 2 Bos", 2.0)
	await wait(1.0)
	await _close(0.2)
	await _close()


func _seg_catatan() -> void:
	m.show_notes()
	await wait(3.0)
	await _close()


func _seg_datauji() -> void:
	m.show_test_data()
	await wait(1.5)
	await _tap("Hapus data uji", 1.5)
	await _tap("Ya, hapus", 2.0)
	await _close(0.2)
	await _close()


func _seg_undangan() -> void:
	var clip := DisplayServer.clipboard_get()
	m.Social.lobby(m)
	await wait(1.0)
	await _tap("Buat room Wi-Fi / hotspot", 0.0)
	for l in m.overlay.find_children("*", "Label", true, false):  # video ini publik: alamat jaringan asli disamarkan
		if "IP:" in l.text:
			l.text = "Teman gabung dengan IP: 192.168.x.x"
	await wait(1.5)
	await _tap("Salin Undangan", 2.0)
	DisplayServer.clipboard_set(clip)
	await _tap("Keluar room", 0.8)
	await _close()


# ---------- v5.18.0 ----------

func _mode(how: String, arg: int) -> void:
	_lift(false)
	m.profile.hunt = 4
	m.start(arg, how)
	await wait(0.2)
	m.game.s.safe = 99.0


func _hit(times: int, gap := 0.45) -> void:
	for i in times:
		m._swing()
		await wait(gap)


func _drag(from: Vector2, by: Vector2) -> void:
	_ripple(from)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	m.overlay.gui_input.emit(press)
	for i in 30:
		var move := InputEventMouseMotion.new()
		move.relative = by / 30.0
		m.overlay.gui_input.emit(move)
		await wait(1.0 / 30.0)
	var up: InputEventMouseButton = press.duplicate()
	up.pressed = false
	m.overlay.gui_input.emit(up)


func _seg_aturhud() -> void:
	Sfx.opt.hud = {}
	await _mode("babak", 1)
	m.show_layout()
	await wait(1.2)
	_sub("Ketuk lalu seret: Peta Kecil pindah ke kiri")
	await _drag(m.hud_rect("peta").get_center(), Vector2(-260, 40))
	await wait(0.4)
	_sub("Kecilkan dua kali")
	await _tap("Kecilkan", 0.4)
	await _tap("Kecilkan", 0.8)
	_sub("Pratinjau Lawan Bos: bilah nyawa bos ikut diatur")
	await _tap("Pratinjau: Standar", 1.0)
	await _drag(m.hud_rect("bos").get_center(), Vector2(0, 60))
	await wait(0.8)
	_sub("Kembalikan bawaan, lalu Selesai")
	await _tap("Kembalikan bawaan", 1.0)
	await _tap("Selesai", 1.0)
	m.close_popup()
	m.playing = true
	_sub("")


func _seg_rantai() -> void:
	await _mode("rantai", 0)
	m.game.s.rush.rest = 0.1
	_sub("Bos pertama datang dari tema acak")
	await wait(1.4)
	for f in m.game.s.enemies:
		f.pos = m.world.pos2() + Vector2(0, -2.2)
		f.hp = minf(f.hp, 24.0)
	await _hit(4, 0.6)
	for f in m.game.s.enemies:
		f.hp = 1.0
	await _hit(2, 0.6)
	_sub("Jeda antar bos: pilih satu dari tiga berkah")
	await wait(2.6)
	if m.overlay and m.overlay.has_meta("wajib"):
		var pick: Button = m.overlay.find_children("*", "Button", true, false)[0]
		_ripple(pick.get_global_rect().get_center())
		await wait(0.3)
		pick.pressed.emit()
	_sub("Berkah terpasang, bos berikutnya menyusul")
	await wait(3.0)
	_sub("")


func _seg_apiunggun() -> void:
	await _mode("api", 0)
	m.game.s.fire.wood = 40
	m.game.s.fire.coal = 20
	m.game.s.fire.next = 999.0
	m.world.player.position = Vector3(4.5, 0, 0.6)
	_sub("Berdiri di tapak: tombol Bangun muncul (bahan contoh)")
	await wait(2.0)
	await _tap(m.build_btn.text, 1.2)
	m.world.player.position = Vector3(0, 0, 4.8)
	_sub("Pagar Duri menghambat, Menara Panah menembak")
	await wait(0.8)
	await _tap(m.build_btn.text, 1.0)
	m.game.s.fire.next = 0.1
	await wait(5.0)
	m.world.player.position = Vector3(15, 0, 13)
	_sub("Jauh dari api: panah di tepi layar menunjuk arahnya")
	await wait(3.0)
	_sub("")


func _seg_demam() -> void:
	await _mode("bertahan", 1)
	var at: Vector2 = m.world.pos2()
	m.game.s.props = [{"id": 901, "kind": "tong", "pos": at + Vector2(2.1, -1.4), "fuse": -1.0}, {"id": 902, "kind": "jamur", "pos": at + Vector2(-3.5, -1.0), "fuse": -1.0}]
	for i in 6:
		m.game.spawn_foe("kroco", at + Vector2(3.6 + cos(i), -2.6 + sin(i))).wake = 1.6
	_sub("Tong merah: sekali pukul, meledak sesaat kemudian")
	await wait(1.2)
	await _hit(1, 2.0)
	m.game.s.fever = 8.0
	m._react([{"e": "demam"}])
	_sub("Demam Rimba (dinyalakan untuk contoh): aura emas")
	for i in 5:
		m.game.spawn_foe("kroco", at + Vector2.from_angle(i * 1.3) * 3.0).wake = 0.0
	await _hit(7, 0.6)
	_sub("")


func _seg_elit() -> void:
	await _mode("bertahan", 1)
	var e: Dictionary = m.game.spawn_foe("golem", m.world.pos2() + Vector2(3.4, -2.6))
	m.game._make_elite(e)
	e.wake = 3.0  # diam dulu supaya terlihat jelas
	e.hp = 60.0
	_sub("Musuh elit: lebih besar, bercincin ungu dan emas")
	await wait(2.0)
	await _hit(6, 0.6)
	_sub("Kalahkan untuk koin dan peluang kristal")
	await wait(1.0)
	_sub("")


func _seg_kilat() -> void:
	m.show_menu()
	Layar.play_menu(m)
	await wait(0.6)
	_sub("Kartu BARU di Mau main apa?")
	await _slide(300, 0.8)
	await wait(1.0)
	m.close_popup()
	await _mode("kilat", 0)
	_sub("Hujan Meteor: hindari lingkaran, koin 1,5x")
	for i in 3:
		m.game.s.kilat.traps.append({"pos": m.world.pos2() + Vector2(i * 3.0 - 3.0, -2.0), "t": 1.4 + i * 0.4})
	await wait(4.5)
	_sub("")


func _seg_hasil() -> void:
	m.game.s.total = 640.0
	m.game.s.perfects = 3
	m.game.s.fevers = 1
	m.game.s.time = 0.2
	_sub("Waktu, kerusakan, Hindar Sempurna, dan Demam (contoh)")
	await wait(4.0)
	_sub("Main Lagi mengulang sekali ketuk")
	await _tap("Main Lagi", 1.6)
	_sub("")
	m.show_menu()


# ---------- v5.18.1 ----------

func _seg_demamtebang() -> void:
	await _mode("babak", 5)
	# satu pohon contoh di lapangan kosong supaya pemain tidak tertutup daun
	var at: Vector2 = m.world.pos2()
	var tree: Dictionary = m.game.s.trees[0]
	m.game.s.trees = [tree]
	tree.pos = at + Vector2(1.6, -1.2)
	tree.hp = 400.0
	tree.max = 400.0
	await wait(0.1)
	m.world.trees[tree.id].position = Vector3(tree.pos.x, 0, tree.pos.y)
	await wait(0.5)
	_sub("Tanpa Demam: batang pohon berkurang biasa")
	await _hit(3, 0.7)
	m.game.s.fever = 8.0
	m._react([{"e": "demam"}])
	_sub("Demam Rimba (dinyalakan untuk contoh): tebang lebih kuat 25%")
	await _hit(5, 0.7)
	_sub("")


func _seg_statraya() -> void:
	await _mode("raya", 0)
	m.game.s.total = 320.0
	m.game.s.raya.dmg = 320.0
	m.game.s.perfects = 2
	m.game.s.time = 0.2
	_sub("Hasil World Boss dengan kartu statistik (angka contoh)")
	await wait(2.5)
	_sub("Main Lagi langsung mengulang pertarungan")
	await _tap("Main Lagi", 2.2)
	_sub("")
	m.show_menu()


# ---------- v5.19.0 ----------

func _seats(on: bool) -> void:
	var mb = m.mabar
	mb.seats.clear()
	mb.net.backend = "lan" if on else ""
	if not on:
		return
	mb.net.hosting = true
	mb.net.id = "a"
	mb.net.code = "123456"
	mb.host_id = "a"
	for i in 4:
		var id: String = "abcd"[i]
		mb.seats[id] = {"name": ["Riyan", "Penebang Panjang Umur", "Sari", "Budi"][i], "char": i, "weapon": 0, "code": "CONTOH%d" % i, "motto": "Tebang dulu" if i < 3 else "", "watch": i == 3, "ready": i == 2, "order": i, "since": 0}


func _seg_lobiutuh() -> void:
	_lift(false)
	m.show_menu()
	_seats(true)
	load("res://social.gd").lobby(m)
	_sub("Room 4 pemain (contoh): semua muat, tombol di bawah")
	await wait(1.0)
	await _tap("Salin IP", 1.2)
	await _slide(400, 1.0)
	_sub("Daftar bisa digulir, tombol utama tetap terlihat")
	await wait(0.8)
	await _slide(0, 1.0)
	await _tap("Salin Undangan", 1.2)
	_sub("")
	m.close_popup()
	_seats(false)


func _seg_fpsbaris() -> void:
	Sfx.opt.fps = true
	Sfx.opt.hud = {}
	await _mode("babak", 3)
	_lift(true)
	_sub("Info FPS dan RAM satu baris di pojok bawah")
	_ripple(m.fps_label.get_global_rect().get_center())
	await _hit(5, 0.8)
	_sub("")
	Sfx.opt.fps = false
	_lift(false)


func _seg_golemutuh() -> void:
	await _mode("bertahan", 1)
	var e: Dictionary = m.game.spawn_foe("akar", m.world.pos2() + Vector2(2.6, -2.2))
	e.wake = 99.0
	e.hp = e.max
	_sub("Golem Akar dipukul bertubi-tubi: bentuknya tetap")
	await wait(0.8)
	for i in 30:
		m.world.foe_hit(e.id)
		e.hp = maxf(e.hp - e.max / 33.0, 1.0)
		await wait(0.09)
	_sub("Hampir mati tetap utuh, lalu tumbang")
	await wait(1.0)
	e.wake = 0.0
	e.hp = 1.0
	await _hit(3, 0.5)
	_sub("")


func _seg_demambar() -> void:
	await _mode("bertahan", 1)
	m.game.s.combo = 5
	m.game.s.combo_left = 60.0
	_sub("Combo x5 ditahan 4 detik: bar kiri atas terisi (contoh)")
	await _hit(8, 0.6)
	_sub("Demam Rimba aktif: bar menghitung mundur")
	await _hit(4, 0.8)
	m.game.s.fever = 0.0
	m.game.s.combo = 0
	m.game.s.hold = 0.0
	m.game.s.streak = 1
	_sub("Satu Hindar Sempurna: tanda 1/2 GESIT (contoh)")
	await _hit(3, 0.6)
	_sub("")


func _seg_apiplus() -> void:
	await _mode("api", 0)
	m.game.s.fire.wood = 40
	m.game.s.fire.coal = 4
	m.game.s.fire.next = 999.0
	m.world.player.position = Vector3(4.5, 0, 0.8)
	_sub("Dekat tapak: cincin jangkauan dan biaya (bahan contoh)")
	await wait(2.5)
	await _tap(m.build_btn.text, 1.0)
	_sub("Hijau bahan cukup, jingga kurang")
	await wait(1.8)
	m.game.s.fire.wave = 4
	m.game.s.fire.next = 0.1
	await wait(0.4)
	m.game.s.fire.next = 999.0
	m.world.player.position = Vector3(0, 0, 3.0)
	for f in m.game.s.enemies:
		if f.get("mini", false):
			f.pos = Vector2(2.2, -1.5)
			f.wake = 99.0
			f.hp = 40.0
	_sub("Gelombang 5: BOS MINI datang membawa bahan")
	await wait(2.2)
	await _hit(3, 0.6)
	m.game.s.fire.hp = 25.0
	_sub("Api di bawah 30%: peringatan dan tepi merah (contoh)")
	await wait(2.0)
	_sub("")


func _seg_rantaiplus() -> void:
	await _mode("rantai", 0)
	m.game.s.rush.buffs = ["serang", "kritis"]
	m.game.s.rush.rest = 0.1
	_sub("Strip bos di atas, ikon berkah aktif (contoh)")
	await wait(2.5)
	for f in m.game.s.enemies:
		f.pos = m.world.pos2() + Vector2(0, -2.2)
		f.hp = 1.0
	await _hit(2, 0.6)
	await wait(1.8)
	_sub("Pilih Cepat: lanjut tanpa menunggu")
	await _tap("Pilih Cepat (acak)", 2.5)
	_sub("")


func _seg_kilatkartu() -> void:
	_lift(false)
	m.show_menu()
	m.profile.kilat = {"day": Layar.today()}
	Layar.play_menu(m)
	await wait(0.6)
	await _slide(300, 0.8)
	_sub("Kartu Kilat: aturan, status bonus, waktu ganti")
	await wait(3.0)
	_sub("")
	m.close_popup()


func _seg_gelarmaju() -> void:
	m.profile.api = {"best": 6}
	m.show_menu()
	Layar.cosmetics(m)
	await wait(0.8)
	_sub("Gelar terkunci punya bar kemajuan (contoh 6/10)")
	await _slide(1400, 2.0)
	await wait(1.2)
	_sub("Menuju Mode membuka tempat mengejarnya")
	await _tap("Menuju Mode", 1.6, _buttons("Menuju Mode").size() - 1)
	_sub("")
	m.close_popup()


func _seg_presethud() -> void:
	Sfx.opt.hud = {}
	await _mode("babak", 1)
	m.show_layout()
	await wait(1.0)
	_sub("Jempol Dekat: tombol aksi besar di sudut")
	await _tap("Jempol Dekat", 1.8)
	_sub("Kisi bantu: bagian menempel ke garis")
	var check: CheckButton = m.overlay.find_children("*", "CheckButton", true, false)[1]
	_ripple(check.get_global_rect().get_center())
	check.button_pressed = true
	await wait(0.5)
	await _drag(m.hud_rect("peta").get_center(), Vector2(-200, 80))
	await wait(1.0)
	_sub("")
	Sfx.opt.hud = {}
	m._layout_done()
	await wait(0.4)
	m.close_popup()
	m.show_menu()


# ---------- v5.20.0 ----------

func _seg_tingkatraya() -> void:
	_lift(false)
	m.show_menu()
	m.profile.raya = {"best": 1.0, "fast": 34.0}
	Layar.raya(m)
	await wait(0.8)
	_sub("Menang di Biasa membuka Keras (profil contoh)")
	await wait(1.8)
	_sub("Keras: nyawa bos x3, hadiah x1,5")
	var hard: Button = m.overlay.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Keras"))[0]
	_ripple(hard.get_global_rect().get_center())
	await wait(0.6)
	_lift(true)
	hard.pressed.emit()
	await wait(2.0)
	await _hit(6, 0.7)
	_sub("")


func _seg_tempa() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"char": 0, "weapon": 0, "arms": [0, 1], "taring": 20, "coal": 200, "gold": 60, "kristal": 12, "forge": {}}, true)
	Layar.weapons(m)
	await wait(1.0)
	_sub("Senjata bisa ditempa: damage +5% per tingkat (bahan contoh)")
	await wait(1.2)
	await _tap("Tempa +1", 1.4)
	_sub("Bahan terpakai, tingkat tersimpan per senjata")
	await _tap("Tempa +2", 1.4)
	await _tap("Tempa +3", 1.6)
	_sub("")
	m.close_popup()


# ---------- v5.20.1 ----------

func _seg_latarpenuh() -> void:
	_lift(false)
	m.show_menu()
	m.safe_test = Transform2D(0.0, Vector2(0.9, 0.9), 0.0, Vector2(64, 36))
	await wait(0.6)
	_sub("Simulasi area aman HP: popup mengecil, latar tetap penuh")
	await _tap("BEKAL", 1.6)
	m.close_popup()
	await wait(0.6)
	Layar.play_menu(m)
	await wait(0.8)
	await _slide(400, 1.2)
	_sub("")
	m.close_popup()
	m.safe_test = Transform2D.IDENTITY


func _seg_tempakurang() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"char": 0, "weapon": 0, "arms": [0, 1], "taring": 9, "coal": 7, "gold": 1, "kristal": 2, "forge": {}}, true)
	Layar.weapons(m)
	await wait(1.0)
	_sub("Bahan kurang: tombol menulis jumlahnya (profil contoh)")
	await wait(1.6)
	m.profile.merge({"coal": 60, "gold": 20}, true)
	Layar.weapons(m)
	_sub("Bahan cukup: tombol Tempa aktif")
	await wait(1.0)
	await _tap("Tempa +1", 1.8)
	_sub("")
	m.close_popup()


# ---------- v5.21.0 ----------

func _press(prefix: String, after := 1.2) -> void:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text.begins_with(prefix) and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			await _tap(b.text, after)
			return
	push_error("tombol tidak ada: " + prefix)


# Arena tenang: tanpa gelombang, peti, atau pohon kuno sendiri, supaya yang dibicarakan terlihat.
func _arena(how := "buru", arg := 0) -> void:
	m.profile.merge({"char": 0, "weapon": 0, "arms": [0, 1], "forge": {}}, true)
	await _mode(how, arg)
	var s: Dictionary = m.game.s
	s.enemies.clear()
	if s.has("hunt"):
		s.hunt.rest = 999.0
	s.safe = 999.0
	s.wave_wait = 999.0
	s.curse_wait = 999.0
	s.old_wait = 999.0


func _musuh(kind: String, offset: Vector2, hp := 0.0) -> Dictionary:
	var e: Dictionary = m.game.spawn_foe(kind, m.world.pos2() + offset)
	e.wake = 0.0
	if hp > 0.0:
		e.hp = hp
		e.max = hp
	return e


func _dekati(to: Vector2, seconds := 1.0) -> void:
	m.world.player.create_tween().tween_property(m.world.player, "position", Vector3(to.x, 0, to.y), seconds)
	await wait(seconds + 0.1)


func _seg_bersih() -> void:
	m.show_menu()
	_lift(true)
	_sub("Pita Babak di bawah Gudang sudah hilang")
	await wait(2.4)
	_sub("Pengingat tetap lewat lencana merah")
	_lift(false)
	await _tap("BEKAL", 2.0)
	m.close_popup()
	await wait(0.8)


func _seg_asah() -> void:
	_lift(false)
	var togar: int = Data.CHARS.map(func(c): return c.name).find("Togar")
	var pawana: int = Data.CHARS.map(func(c): return c.name).find("Pawana")
	m.show_menu()
	m.profile.merge({"owned": range(Data.CHARS.size()), "char": togar, "taring": 1, "coal": 9, "gold": 2, "kristal": 6, "forge": {}}, true)
	Layar.characters(m, togar)
	_sub("Togar: bahan kurang, tombol menulis jumlahnya (contoh)")
	await wait(2.2)
	m.profile.merge({"taring": 20, "coal": 200, "gold": 60}, true)
	Layar.characters(m, togar)
	_sub("Bahan cukup: Asah Jurus, damage +5% per tingkat")
	await _press("Asah Jurus +1", 1.6)
	Layar.characters(m, pawana)
	_sub("Pawana juga bisa diasah sampai +5")
	await wait(0.8)
	await _press("Asah Jurus +1", 1.6)
	m.close_popup()


func _seg_sapuan() -> void:
	await _arena()
	var e := _musuh("golem", Vector2(1.8, -0.6), 300.0)
	_sub("Pukulan 1 dan 2 biasa")
	await _hit(2, 0.55)
	_sub("Pukulan ke-3: Sapuan Berat, +40% dan mendorong")
	await _hit(1, 1.2)
	for i in 2:
		e.pos = m.world.pos2() + Vector2(1.8, -0.6)
		await _hit(3, 0.55)
		await wait(0.5)


func _seg_tameng() -> void:
	await _arena()
	var e := _musuh("tameng", Vector2(2.0, 0.0), 120.0)
	e.wake = 1.0
	_sub("Tameng Rimba: perisai depan menahan 60%")
	await wait(1.4)
	await _hit(2, 0.6)
	_sub("Sapuan Berat memecahkan perisainya")
	await _hit(1, 1.6)
	_sub("Tanpa perisai, kerusakan masuk penuh")
	for i in 2:
		e.pos = m.world.pos2() + Vector2(2.0, 0.0)
		await _hit(3, 0.55)


func _seg_dukun() -> void:
	await _arena()
	var friend := _musuh("golem", Vector2(2.4, -0.4), 80.0)
	friend.hp = 30.0
	friend.stun = 30.0
	var healer := _musuh("dukun", Vector2(-4.5, -3.5), 40.0)
	healer.spell = 1.2
	_sub("Dukun Kabut menyembuhkan teman (garis hijau-ungu)")
	await wait(2.6)
	healer.spell = 0.2
	await wait(1.2)
	_sub("Serbu dukunnya lebih dulu")
	healer.stun = 30.0
	await _dekati(healer.pos + Vector2(1.6, 0.4), 1.2)
	await _hit(6, 0.55)


func _seg_pengincar() -> void:
	await _mode("api", 0)
	m.game.s.safe = 999.0
	m.game.s.fire.wave = 3
	m.game.s.fire.next = 0.1
	await wait(0.3)
	m.game.s.fire.next = 999.0
	var near: Array = []
	for f in m.game.s.enemies:
		if f.get("raider", false):
			f.pos = f.pos.limit_length(9.0)
			near.append(f)
		else:
			f.wake = 99.0
	_sub("Garis oranye: pengincar menyerbu api, bukan kamu")
	await wait(3.6)
	if near.size():
		_sub("Sekali pukul, ia berbalik melawanmu")
		near[0].hp = 60.0
		near[0].max = 60.0
		near[0].stun = 20.0
		await _dekati(near[0].pos + Vector2(1.4, 0.6), 1.0)
		await _hit(4, 0.6)
	await wait(1.0)


func _seg_kirim() -> void:
	await _mode("api", 0)
	m.game.s.fire.next = 14.0
	_sub("Jeda gelombang: ada tombol Kirim Sekarang")
	await wait(2.6)
	await _press("Kirim Sekarang", 0.8)
	_sub("Gelombang datang lebih cepat, bonus kayu dan bara")
	await wait(3.6)


func _seg_kutuk() -> void:
	await _arena()
	var spot: Vector2 = m.world.pos2() + Vector2(4.0, -1.0)
	m.game.s.props.append({"id": 900, "kind": "kutuk", "pos": spot, "fuse": -1.0})
	_sub("Peti Terkutuk: dekati untuk membukanya")
	await wait(1.4)
	await _dekati(spot + Vector2(-1.2, 0.4), 1.2)
	_sub("Kalahkan 3 MUSUH (1 elit) dalam 15 detik")
	for f in m.game.s.enemies:
		f.stun = 20.0
		f.hp = 3.0
	await wait(1.2)
	for i in 8:
		if m.game.s.enemies.is_empty():
			break
		await _dekati(m.game.s.enemies[0].pos + Vector2(-1.3, 0.2), 0.4)
		await _hit(2, 0.45)
	_sub("Kutukan patah: koin dan kristal")
	await wait(2.4)


func _seg_kuno() -> void:
	await _arena("babak", 2)
	var spot: Vector2 = m.world.pos2() + Vector2(2.2, -0.8)
	m.game.s.trees.assign(m.game.s.trees.filter(func(t): return t.pos.distance_to(spot) > 8.0))
	m.game.s.trees.append({"id": 901, "pos": spot, "size": 2, "hp": Data.OLD_TREE_HP, "max": Data.OLD_TREE_HP, "rare": false, "kind": 0, "old": true})
	_sub("Pohon Kuno: lebih besar dan lebih keras")
	await wait(1.8)
	for i in 16:
		if not m.game.s.trees.any(func(t): return t.has("old")):
			break
		await _hit(1, 0.45)
	_sub("Tumbang: 12 kayu dan satu barang")
	await wait(2.6)


func _seg_peringkat() -> void:
	await _arena()
	_musuh("kroco", Vector2(1.6, 0.0), 1.0)
	await wait(0.8)
	await _hit(1, 0.8)
	var s: Dictionary = m.game.s
	s.hunt.won = true
	s.perfects = 3
	s.fevers = 1
	s.taken = 3
	s.over = true
	_sub("Layar hasil: stempel Peringkat Gaya")
	m._finish(3, false)
	await wait(3.0)
	_sub("Satu tips untuk mengejar S (angka contoh)")
	await wait(2.2)
	await _press("Main Lagi", 1.0)


func _seg_kuasai() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"char": 0, "mastery": {"0": 699, "3": 180, "8": 60}}, true)
	Layar.characters(m, 0)
	_sub("Bintang penguasaan per karakter (contoh)")
	await wait(1.8)
	m.close_popup()
	await _arena()
	_musuh("kroco", Vector2(1.6, 0.0), 1.0)
	await wait(0.8)
	await _hit(1, 0.8)
	m.game.s.hunt.won = true
	m.game.s.over = true
	m._finish(3, false)
	_sub("Naik bintang: hadiah koin sekali")
	await wait(4.0)
	m.show_menu()

# ---------- v5.22.0 ----------

func _seg_apiberdua() -> void:
	_lift(false)
	m.show_menu()
	var mb = m.mabar
	mb.net.backend = "lan"
	mb.net.hosting = true
	mb.net.id = "a"
	mb.host_id = "a"
	for row in [["a", "Penebang", 0], ["b", "Rani", 1]]:
		mb.seats[row[0]] = mb.clean({"name": row[1], "char": row[2], "api": true, "ready": true, "hearts": 5})
	load("res://social.gd").lobby(m)
	_sub("Lobi Wi-Fi: tombol Jaga Api (teman disimulasikan)")
	await wait(2.6)
	m.close_popup()
	mb.net.backend = ""  # tanpa jaringan sungguhan: kursi teman digerakkan video ini
	mb.net.hosting = false
	mb.coop = true
	mb.api = true
	m.start(0, "api", {}, 77)
	m.game.s.safe = 999.0
	m.game.s.fire.wood = 40
	m.game.s.fire.coal = 16
	m.game.s.fire.next = 999.0
	var pad: Vector2 = m.game.s.fire.pads[0].pos
	var mate: Dictionary = mb.seats.b
	mate.x = -pad.x
	mate.y = -pad.y + 4.0
	_sub("Satu persediaan bahan untuk berdua")
	var walk := create_tween()
	walk.tween_property(m.world.player, "position", Vector3(pad.x, 0, pad.y), 1.4)
	walk.parallel().tween_method(func(v: float): mate.x = v, mate.x, pad.x + 2.2, 1.8)
	walk.parallel().tween_method(func(v: float): mate.y = v, mate.y, pad.y + 0.6, 1.8)
	await wait(2.0)
	m._build_near()
	await wait(1.6)
	_sub("Api dan tapak dijaga bersama")
	m.game.s.fire.next = 0.1
	await wait(1.0)
	m.game.s.fire.next = 999.0
	for f in m.game.s.enemies:
		f.wake = 0.0
		f.pos = f.pos.limit_length(9.0)
	await wait(1.0)
	await _hit(5, 0.55)
	mb.seats.clear()
	mb.coop = false
	mb.api = false


func _seg_reaksi() -> void:
	await _arena()
	m.profile.merge({"owned": range(Data.CHARS.size()), "char": Data.CHARS.map(func(c): return c.name).find("Pawana")}, true)
	await _arena_tetap()
	var at: Vector2 = m.world.pos2()
	var a := _musuh("golem", Vector2(2.2, 0.0), 300.0)
	var b := _musuh("golem", Vector2(2.6, 1.6), 300.0)
	a.stun = 30.0
	b.stun = 30.0
	m.game.s.props.append({"id": 902, "kind": "tong", "pos": at + Vector2(1.6, -1.2), "fuse": -1.0})
	_sub("Tong meledak: MUSUH jadi BAKAR")
	await wait(1.0)
	await _hit(1, 1.6)
	_sub("Kena JURUS Akar: MELEDAK!")
	m.game.s.rage = Game.RAGE
	m._skill()
	await wait(2.6)
	_sub("Jam beku: MUSUH jadi BEKU")
	for f in [a, b]:
		f.hp = 300.0
		f.root = 0.0
		f.dot = 0.0
		f.pos = m.world.pos2() + Vector2(-1.4 if f == a else -1.8, 0.0 if f == a else 1.0)
	m._react(m.game._use_item("beku"))
	a.chill = 4.0
	await wait(1.2)
	_sub("Sapuan Berat pada yang beku: PECAH!")
	await _hit(2, 0.5)
	a.pos = m.world.pos2() + Vector2(-1.4, 0.0)
	await _hit(1, 0.8)
	await wait(1.2)


# Kursi teman disimulasikan: tanpa jaringan sungguhan.
func _kursi(backend: String, hosting: bool) -> void:
	var mb = m.mabar
	mb.seats.clear()
	mb.net.backend = backend
	mb.net.hosting = hosting
	mb.net.code = "482913"
	mb.net.set_process(false)  # tanpa soket sungguhan
	mb.net.id = "a" if hosting else "b"
	mb.host_id = "a"
	for row in [["a", "Penebang", 0], ["b", "Rani", 1]]:
		mb.seats[row[0]] = mb.clean({"name": row[1], "char": row[2], "api": backend == "lan", "ready": true, "hearts": 5})


func _lepas() -> void:
	m.mabar.net.set_process(true)
	m.mabar.net.code = ""
	var mb = m.mabar
	mb.seats.clear()
	mb.net.backend = ""
	mb.net.hosting = false
	mb.coop = false
	mb.api = false


func _seg_undang() -> void:
	_lift(false)
	m.show_menu()
	_kursi("lan", true)
	load("res://social.gd").lobby(m)
	_sub("Host lobi Wi-Fi: Bagikan Link dan Salin Undangan")
	await wait(2.2)
	await _press("Salin Undangan", 2.0)
	m.close_popup()
	_kursi("online", false)
	load("res://social.gd").lobby(m)
	_sub("Tamu di room online juga bisa mengajak (simulasi)")
	await wait(1.6)
	await _press("Salin Undangan", 1.8)
	m.close_popup()
	_lepas()


func _seg_tempel() -> void:
	_lift(false)
	m.show_menu()
	_lepas()
	var link = load("res://link.gd")
	DisplayServer.clipboard_set(link.message("Rani", {"t": "lan", "ip": "127.0.0.1", "p": 7777, "m": "api"}, news.versi, "https://github.com/rynnn10/rimba-tycoon-rilis/releases/latest"))
	load("res://social.gd").lobby(m)
	_sub("Salin pesan teman, lalu tekan Tempel & Gabung")
	await wait(2.6)
	await _press("Tempel", 0.4)
	_sub("Game membaca undangan dan menyambung ke room")
	await wait(3.0)
	m.mabar.leave()
	m.close_popup()
	_lepas()


func _seg_bukatautan() -> void:
	await _arena_tetap()
	_sub("Simulasi: tautan undangan diketuk saat sedang main")
	await _hit(2, 0.6)
	m.open_link({"t": "lan", "ip": "127.0.0.1", "p": 7777, "m": "api", "v": news.versi})
	await wait(2.6)
	_sub("Ditanya dulu sebelum keluar, lalu masuk ke room")
	await _press("Masuk", 3.0)
	m.mabar.leave()
	m.close_popup()
	_lepas()


func _seg_uap() -> void:
	await _arena()
	m.profile.merge({"owned": range(Data.CHARS.size()), "char": Data.CHARS.map(func(c): return c.name).find("Pawana")}, true)
	await _arena_tetap()
	var at: Vector2 = m.world.pos2()
	var a := _musuh("golem", Vector2(2.2, 0.0), 300.0)
	var b := _musuh("golem", Vector2(2.6, 1.6), 300.0)
	a.stun = 30.0
	b.stun = 30.0
	m.game.s.props.append({"id": 902, "kind": "tong", "pos": at + Vector2(1.6, -1.2), "fuse": -1.0})
	_sub("Tong meledak: MUSUH jadi BAKAR")
	await wait(0.6)
	await _hit(1, 1.5)
	_sub("Jam beku pada yang terbakar: UAP! dan melambat")
	m._react(m.game._use_item("beku"))
	await wait(2.6)
	_sub("Kena JURUS Akar sesudah dibakar: MELEDAK!")
	m.game.s.frozen = 0.0
	for f in [a, b]:
		f.hp = 300.0
		f.burn = 4.0
		f.steam = 0.0
	m.game.s.rage = Game.RAGE
	m._skill()
	await wait(2.0)
	_sub("Sapuan Berat pada yang beku: PECAH!")
	for f in [a, b]:
		f.hp = 300.0
		f.root = 0.0
		f.burn = 0.0
		f.chill = 5.0
		f.pos = m.world.pos2() + Vector2(-1.4 if f == a else -1.8, 0.0 if f == a else 1.0)
	await _hit(3, 0.5)
	await wait(0.6)


func _seg_petiberdua() -> void:
	_lift(false)
	m.show_menu()
	var mb = m.mabar
	_kursi("", false)
	mb.net.id = "a"
	mb.coop = true
	mb.api = true
	m.start(0, "api", {}, 77)
	m.game.s.safe = 999.0
	m.game.s.fire.wave = 4
	m.game.s.fire.next = 999.0
	var crate := {"id": 903, "kind": "peti_kayu", "pos": m.world.pos2() + Vector2(3.0, 1.5), "fuse": -1.0}
	m.game.s.props.append(crate)
	var pad: Vector2 = m.game.s.fire.pads[0].pos
	var mate: Dictionary = mb.seats.b
	mate.x = pad.x + 2.2
	mate.y = pad.y + 0.6
	_sub("Peti suplai kini muncul juga saat berdua (simulasi)")
	await wait(1.4)
	await _dekati(crate.pos, 1.6)
	await wait(1.2)
	_sub("Teman membangun: ada kabar di layar (simulasi)")
	m.game.s.fire.pads[0].lv = 1
	m._react([{"e": "bangun", "i": 0}, {"e": "kabar", "act": "bangun", "by": "b", "i": 0, "lv": 1}])
	await wait(2.8)
	_sub("Teman menekan Kirim Sekarang")
	m._react([{"e": "kabar", "act": "kirim", "by": "b"}])
	m.game.s.fire.next = 0.1
	await wait(1.0)
	m.game.s.fire.next = 999.0
	await wait(1.8)
	_lepas()


func _seg_rapor() -> void:
	await _arena()
	m.profile.merge({"mastery": {"0": 190}, "hunt": 0}, true)
	m.start(0, "buru")
	await wait(0.4)
	m.game.s.mastery_gain = 24
	m.game.s.mastery_up = 2
	m.profile.mastery = {"0": 214}
	m.game.s.reaksi_cnt = {"meledak": 3, "pecah": 2, "uap": 1}
	m.game.s.hunt.won = true
	m.game.s.over = true
	m._finish(3, false)
	_sub("Hasil: Penguasaan, bintang naik, dan Reaksi Unsur")
	await wait(4.2)
	_sub("Menang: langsung ke Bos Berikutnya")
	await _press("Bos Berikutnya", 2.4)
	m.close_popup()


func _seg_asalkuat() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"char": 0, "weapon": 0, "mastery": {}, "forge": {}}, true)
	var key = Meta.forge_key(m.profile)
	Layar.stats(m)
	_sub("Kekuatanmu: angka susunan yang sedang dipakai")
	await wait(2.0)
	m.close_popup()
	m.profile.forge = {str(key): 3}
	Layar.stats(m)
	_sub("Sesudah Tempa +3: persennya tertulis")
	await wait(2.4)
	m.close_popup()
	m.profile.mastery = {"0": 1200}
	Layar.stats(m)
	_sub("Penguasaan bintang 5 juga tertulis persennya")
	await wait(2.4)
	m.close_popup()


func _seg_misibaru() -> void:
	_lift(false)
	m.show_menu()
	m.profile.task = {"date": Layar.today(), "ids": [], "got": {"reaksi": 3}, "done": []}
	for i in Data.TASKS.size():
		if Data.TASKS[i][0] in ["reaksi", "taktis", "gaya"]:
			m.profile.task.ids.append(i)
	Layar.missions(m)
	_sub("Misi harian: reaksi, MUSUH khusus, Peringkat Gaya")
	await wait(2.0)
	await _press("Ambil", 1.6)
	var list: Array = m.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion())
	if not list.is_empty():
		_sub("Misi mingguan juga bertambah")
		var tw: Tween = list.back().create_tween()
		tw.tween_property(list.back(), "scroll_vertical", 520, 1.6)
		tw.tween_interval(0.8)
		tw.tween_property(list.back(), "scroll_vertical", 80, 1.4)
	await wait(3.6)
	m.close_popup()


func _seg_apionline() -> void:
	_lift(false)
	m.show_menu()
	var mb = m.mabar
	_kursi("online", true)
	for seat in mb.seats.values():
		seat.daring = true
	load("res://social.gd").lobby(m)
	_sub("Room online: tombol Jaga Api menyala (simulasi)")
	await wait(3.0)
	m.close_popup()
	mb.net.backend = ""
	mb.net.hosting = false
	mb.coop = true
	mb.api = true
	m.start(0, "api", {}, 77)
	m.game.s.safe = 999.0
	m.game.s.fire.wood = 40
	m.game.s.fire.coal = 16
	m.game.s.fire.next = 999.0
	var pad: Vector2 = m.game.s.fire.pads[0].pos
	var mate: Dictionary = mb.seats.b
	mate.x = pad.x + 2.2
	mate.y = pad.y + 0.6
	_sub("Api dan bahan dijaga bersama teman (simulasi)")
	await _dekati(pad, 1.4)
	m._build_near()
	await wait(0.8)
	m.game.s.fire.next = 0.1
	await wait(1.0)
	m.game.s.fire.next = 999.0
	for f in m.game.s.enemies:
		f.wake = 0.0
		f.pos = f.pos.limit_length(9.0)
	await wait(0.8)
	await _hit(5, 0.55)
	_lepas()


func _seg_tautanweb() -> void:
	_lift(false)
	m.show_menu()
	var text: String = load("res://link.gd").message("Rani", {"t": "online", "k": "482913", "m": "api"}, news.versi, "")
	var v: VBoxContainer = m.popup("Pesan undangan", 900)
	var body: Label = m._label(v, "", 22)
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.visible_ratio = 0.0
	_sub("Isi pesan Salin Undangan: ada tautan https")
	body.create_tween().tween_property(body, "visible_ratio", 1.0, 3.0)
	await wait(4.4)
	var ok: Button = m._button(v, "Salin Undangan", func():
		DisplayServer.clipboard_set(text)
		m._toast("Undangan disalin, tempel di WhatsApp"), "", "gold")
	await wait(0.3)
	await _press(ok.text, 1.8)
	m.close_popup()


func _seg_ledakbesar() -> void:
	await _arena()
	m.profile.merge({"owned": range(Data.CHARS.size()), "char": Data.CHARS.map(func(c): return c.name).find("Pawana")}, true)
	for level in [1, 11]:
		await _arena_tetap()
		m.game.s.level = level
		var a := _musuh("golem", Vector2(2.2, 0.0), 300.0)
		var b := _musuh("golem", Vector2(2.6, 1.6), 300.0)
		for f in [a, b]:
			f.stun = 30.0
			f.burn = 4.0
		_sub("Level %d: MELEDAK! bernilai %d" % [level, roundi(Data.blast(level) * 10)])
		await wait(0.8)
		m.game.s.rage = Game.RAGE
		m._skill()
		await wait(2.6)


func _seg_seimbang() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"raya": {"best": 1.0, "fast": 34.0}, "xp": 999999}, true)
	Layar.raya(m)
	_sub("World Boss: Keras x2,5 dan Mimpi Buruk x4")
	await wait(3.4)
	m.close_popup()
	m.start(5)
	await wait(0.3)
	m.game.s.safe = 99.0
	_sub("Babak 5: target pohon jadi 12")
	await wait(1.0)
	await _hit(4, 0.5)


func _seg_rekorbaru() -> void:
	_lift(false)
	m.show_menu()
	for row in [["chain0", "Rantai Biasa", [["Rani", 96], ["Penebang", 118], ["Budi", 140]]], ["fire", "Jaga Api", [["Budi", 21], ["Rani", 17], ["Penebang", 12]]]]:
		Layar.records(m, "all", row[0])
		await wait(0.2)
		var list: Node = m.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion()).back().get_child(0)
		for child in list.get_children():
			child.queue_free()
		_sub("Papan %s (data contoh)" % row[1])
		for i in row[2].size():
			Layar._rank_row(m, list, i + 1, row[2][i][0], row[2][i][1], "", i == 1, row[0])
			await wait(0.5)
		await wait(1.6)
		m.close_popup()


func _arena_tetap() -> void:
	await _mode("buru", 0)
	var s: Dictionary = m.game.s
	s.enemies.clear()
	s.hunt.rest = 999.0
	s.safe = 999.0
	s.wave_wait = 999.0
	s.curse_wait = 999.0
	s.old_wait = 999.0


func _seg_bintang5() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"char": 0, "mastery": {"0": 1200}}, true)
	Layar.characters(m, 0)
	_sub("Penguasaan bintang 5: serang dan jurus +5%")
	await wait(3.0)
	m.close_popup()
	await _arena_tetap()
	_musuh("golem", Vector2(1.8, -0.4), 300.0).stun = 30.0
	_sub("Bonusnya ikut terhitung saat bertarung")
	await wait(0.6)
	await _hit(4, 0.6)
	m.show_menu()


func _seg_hasilutuh() -> void:
	_lift(false)
	m.profile.merge({"char": 0, "weapon": 0, "forge": {}, "mastery": {"0": 40}}, true)
	m.start(1)
	await wait(0.4)
	var s: Dictionary = m.game.s
	s.felled = 3
	s.taken = 4
	s.hearts = 2
	s.mastery_gain = 6
	s.time = 0.0
	s.over = true
	m._finish(0, false)
	_sub("Waktu habis: judul, nilai, angka, dan tombol utuh di layar")
	await wait(2.0)
	_sorot("Angka")
	await wait(2.2)
	_sub("Sebab kalah ditulis, lengkap dengan pintas Tingkatkan")
	_sorot("Diagnosis")
	await wait(2.0)
	await _press("Tingkatkan", 2.6)
	_sub("Ditutup, layar hasil kembali")
	m.back_popup()
	await wait(2.0)
	m.close_popup()


func _seg_popupmuat() -> void:
	_lift(false)
	m.show_menu()
	for job in [["Markas: judul tetap, isi digulir", Layar.camp.bind(m)], ["Cara main: sama, di layar pendek juga utuh", Buku.open.bind(m, 0)], ["Info Game: judul dan tombol x selalu terjangkau", Buku.info.bind(m, 0)]]:
		job[1].call()
		_sub(job[0])
		await wait(0.9)
		var lists: Array = m.overlay.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.get_v_scroll_bar().max_value > x.get_v_scroll_bar().page + 8.0)
		if not lists.is_empty():
			lists.back().create_tween().tween_property(lists.back(), "scroll_vertical", 420, 2.4).set_trans(Tween.TRANS_SINE)
		await wait(3.0)
		m.close_popup()


func _seg_rekorrapi() -> void:
	_lift(false)
	m.show_menu()
	m.profile.merge({"rush": {"best0": 118, "best1": 0}, "mastery": {"0": 214}, "char": 0}, true)
	for row in [["chain0", "Rantai Biasa: waktu menit:detik (data contoh)", [["Rani", 96], ["Penebang", 118], ["Budi", 140]]], ["fire", "Jaga Api: gelombang (data contoh)", [["Budi", 21], ["Rani", 17], ["Penebang", 12]]]]:
		Layar.records(m, "all", row[0])
		await wait(0.2)
		var list: Node = m.overlay.find_children("*", "ScrollContainer", true, false).back().get_child(0)
		for child in list.get_children():
			child.queue_free()
		_sub(row[1])
		for i in row[2].size():
			Layar._rank_row(m, list, i + 1, row[2][i][0], row[2][i][1], "", i == 1, row[0])
			await wait(0.6)
		var bar: BoxContainer = m._box(m._footer(), false, 8)
		Layar.face(m, bar, 0, 0, 48.0)
		var mine: Label = m._label(bar, "Peringkatmu: #2  ·  Penebang ★★", 18, false, m.GOLD)
		mine.custom_minimum_size.x = 420
		await wait(2.4)
		m.close_popup()


func _seg_potretrekor() -> void:
	_lift(false)
	m.show_menu()
	for row in [["best", "Skor terbaik: potret dan bintang tiap pemain (data contoh)", [["Rani", 5200, 2, 4], ["Penebang", 4100, 0, 2], ["Budi", 3050, 5, 1], ["Pemain lama", 900, -1, 0]]], ["fire", "Jaga Api: sama; yang belum memperbarui tanpa potret (data contoh)", [["Budi", 21, 5, 3], ["Rani", 17, 2, 5], ["Penebang", 12, 0, 2], ["Pemain lama", 9, -1, 0]]]]:
		Layar.records(m, "all", row[0])
		await wait(0.2)
		var list: Node = m.overlay.find_children("*", "ScrollContainer", true, false).back().get_child(0)
		for child in list.get_children():
			child.queue_free()
		_sub(row[1])
		for i in row[2].size():
			var p: Array = row[2][i]
			Layar._rank_row(m, list, i + 1, p[0], p[1], "", i == 1, row[0], p[2], p[3])
			await wait(0.6)
		await wait(1.6)
		m.close_popup()


func _seg_mvptim() -> void:
	_lift(false)
	var mb = m.mabar
	_kursi("lan", true)
	mb.seats.a.jasa = [0, 2, 1, 300, 4]
	mb.seats.b.jasa = [2, 0, 3, 900, 2]
	mb.mine = mb.seats.a.duplicate()  # seperti room sungguhan: kursi saya sudah lengkap
	mb.coop = true
	mb.api = true
	m.start(0, "api", {}, 91)
	await wait(0.3)
	m.racing = true
	m.lifts = 0
	m.deeds_built = 3
	var s: Dictionary = m.game.s
	s.fire.wave = 7
	s.fire.hp = 0.0
	s.reaksi_cnt = {"meledak": 1, "pecah": 0, "uap": 0}
	s.over = true
	m.playing = false
	m._results(0, false)
	_sub("Hasil Mabar: satu lencana jasa tiap pemain (simulasi)")
	await wait(1.6)
	_sorot("Tim")
	await wait(2.0)
	_sorot("Angka")
	await wait(2.0)
	_sub("Tombol + Teman ada di baris pemain")
	for b in _buttons("+ Teman"):
		load("res://hias.gd").spotlight(b)
		await wait(1.4)
	await wait(0.6)
	m.racing = false
	m.close_popup()
	_lepas()


func _seg_retak() -> void:
	await _arena()
	await _arena_tetap()
	var guard := _musuh("tameng", Vector2(1.8, 0.0), 120.0)
	guard.stun = 30.0
	guard.shield = true
	guard.face = Vector2.LEFT
	var healer := _musuh("dukun", Vector2(3.6, 1.8), 60.0)
	healer.stun = 30.0
	_sub("Tameng Rimba di depan, Dukun Kabut di belakang")
	await wait(2.0)
	m.world.beam(healer.pos, guard.pos)
	_sub("Garis sembuh Dukun lebih terang")
	await wait(1.8)
	guard.shield = false
	_sub("Perisai pecah: serpihan emas dan cincin retak")
	await wait(1.6)
	guard.burn = 4.0
	var other := _musuh("golem", Vector2(2.4, -1.4), 200.0)
	other.stun = 30.0
	other.chill = 4.0
	_sub("Tulisan BAKAR dan BEKU lebih besar")
	await wait(3.0)


func _seg_modelive() -> void:
	m.show_menu()
	_lift(false)
	m.live_store.url = "ws://192.168.1.5:8080"
	m.live_store.user = "penebang_rimba"
	_sub("Menu utama: saklar BIASA | LIVE di atas MAIN")
	for b in m.find_children("Live", "Button", true, false):
		load("res://hias.gd").spotlight(b)
	await wait(2.4)
	m._live_switch(true)
	_sub("Pengaturan LIVE: alamat, kode pairing, username (simulasi)")
	await wait(2.8)
	m.close_popup()
	m.start(1, "bertahan")
	await wait(0.4)
	m.game.s.safe = 99.0
	_sub("Ronde LIVE: gift, like, dan komentar jadi efek (penonton simulasi)")
	var fans := [["Mawar", "senjata_emas", "Ayu", 5, 60], ["Like", "perisai", "Budi", 1, 0], ["Komentar", "kera_penjarah", "Cici", 1, 0], ["Roket", "musuh_elit", "Dedi", 1, 1500]]
	for i in fans.size():
		var row: Array = fans[i]
		m.live.push({"v": 1, "id": "video-%d" % i, "type": "gift" if row[4] > 0 else ("like" if i == 1 else "comment"), "user": row[2], "gift": row[0], "count": row[3], "coins": row[4], "effect": row[1], "params": {"dur": 8}})
		await _hit(2, 0.6)
	_sub("Kabar LIVE dan pendukung teratas di layar; profil biasa tidak berubah")
	await _hit(4, 0.6)
	m.show_menu()
	m._live_switch(false)
	await wait(0.5)


func _akun_contoh() -> void:  # akun buatan untuk adegan akun; tidak ada data yang dikirim
	m.show_menu()
	_lift(false)
	Sfx.set_opt("name", "Rani")
	m.profile.coins = 4200


func _seg_masukgoogle() -> void:
	_akun_contoh()
	m.Social.backup_popup(m)
	var box = m.overlay.find_children("*", "VBoxContainer", true, false)
	var at: VBoxContainer = VBoxContainer.new()
	var title = box.filter(func(b): return b.get_children().any(func(c): return c is LineEdit))[0]
	title.add_child(at)
	title.move_child(at, 4)
	m.Social._google_box(m, at)
	_sub("Masuk dengan Google ada di Akun & cadangan (contoh)")
	for b in _buttons("Masuk dengan Google"):
		load("res://hias.gd").spotlight(b)
	await wait(3.2)
	var field = at.find_children("*", "LineEdit", true, false)[0]
	_sub("Pilih akun di browser, lalu ketik kode 8 huruf (simulasi)")
	for i in "K7MQ4TZP".length():
		field.text = "K7MQ4TZP".left(i + 1)
		await wait(0.2)
	await wait(1.2)
	var end = m.Social.cloud(m, true, "Memulihkan cadangan...")
	await wait(1.4)
	end.call(true, "Progres dipulihkan")
	await wait(1.6)
	m.close_popup()
	await wait(0.4)


func _seg_hapusakun() -> void:
	_akun_contoh()
	m.Social.URL = "http://127.0.0.1:9/x"  # alamat mati di komputer ini: tombol server tampil, tidak ada data terkirim
	m.Social.backup_popup(m)
	m.Social.URL = ""
	_sub("Hapus akun ada paling bawah, ditekan dua kali")
	var scroll = m.overlay.find_children("*", "ScrollContainer", true, false)[0]
	create_tween().tween_property(scroll, "scroll_vertical", 600, 1.2)
	await wait(1.8)
	for b in _buttons("Hapus akun"):
		load("res://hias.gd").spotlight(b)
		await wait(1.4)
		b.pressed.emit()
	_sub("Peringatan dulu: penghapusan tidak bisa dibatalkan")
	await wait(2.6)
	m.close_popup()
	await wait(0.4)


func _seg_akunbanyak() -> void:
	_akun_contoh()
	m.Social.backup_popup(m)
	_sub("Satu akun: masukkan kode ini di HP lain atau di web (contoh)")
	await wait(2.6)
	var end = m.Social.cloud(m, true, "Mengambil progres dari perangkat lain...")
	_sub("Game dibuka: progres dari perangkat lain diambil (simulasi server)")
	await wait(1.8)
	end.call(true, "Progres diperbarui")
	await wait(1.6)
	var other = m.profile.duplicate(true)
	other.coins = 6100
	m.Social.conflict_popup(m, {"profile": other, "unlocked": 7}, m.profile.key, "contoh")
	_sub("Bila dua-duanya berubah, kamu yang memilih (simulasi)")
	await wait(3.2)
	m.close_popup()
	await wait(0.4)


func _seg_animasicadangan() -> void:
	_akun_contoh()
	var up = m.Social.cloud(m, false, "Menyimpan cadangan...")
	_sub("Menyimpan: panah naik ke awan (simulasi server)")
	await wait(2.2)
	up.call(true, "Tersimpan di server")
	await wait(1.7)
	var down = m.Social.cloud(m, true, "Memulihkan cadangan...")
	_sub("Memulihkan: panah turun ke perangkat, lalu centang")
	await wait(2.2)
	down.call(true, "Progres dipulihkan")
	await wait(1.8)


func _seg_keluarakun() -> void:
	_akun_contoh()
	m.Social.backup_popup(m)
	_sub("Tombol Keluar akun di Akun & cadangan (ditekan dua kali)")
	for b in _buttons("Keluar akun"):
		load("res://hias.gd").spotlight(b)
	await wait(2.4)
	var end = m.Social.cloud(m, false, "Menyimpan cadangan sebelum keluar...")
	_sub("Disimpan dulu ke server, baru keluar (simulasi)")
	await wait(1.6)
	m.Social.become_guest(m)
	end.call(true, "Tersimpan. Sekarang mode tamu")
	await wait(1.8)
	m.Social.backup_popup(m)
	_sub("Mode tamu: profil baru. Tombol Masuk lagi tersedia")
	await wait(2.6)
	m.close_popup()
	await wait(0.4)


func _seg_versiweb() -> void:
	m.show_menu()
	_lift(false)
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://alat/web_shot.jpg")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.size = Vector2(1280, 720)
	pic.pivot_offset = Vector2(640, 360)
	layer.add_child(pic)
	_sub("Tangkapan layar versi web di Chrome: tanpa pasang apa pun")
	pic.create_tween().tween_property(pic, "scale", Vector2(1.12, 1.12), 7.5)
	await wait(3.8)
	_sub("Alamat: rynnn10.github.io/rimba-tycoon-rilis/play")
	await wait(4.0)
	layer.queue_free()


func _seg_posisidonasi() -> void:
	m.show_menu()
	_lift(false)
	_sub("Donasi kini di samping Bagikan, desainnya sama")
	await wait(2.0)
	for b in _buttons("Donasi"):
		load("res://hias.gd").spotlight(b)
	await wait(1.6)
	await _tap("Donasi", 1.6)
	m.close_popup()
	await wait(0.4)


func _seg_donasi() -> void:
	m.show_menu()
	_lift(false)
	_sub("Menu utama: tombol Donasi")
	await wait(1.2)  # menu dibangun ulang sesaat sesudah tampil
	await _tap("Donasi", 2.6)
	_sub("QR dan link Saweria; tombol Dukung dan Salin Link")
	await _tap("Salin Link", 2.0)
	m.close_popup()
	await wait(0.6)


func _seg_pindahhost() -> void:
	_lift(false)
	var mb = m.mabar
	_kursi("online", false)  # saya Rani (tamu), host Penebang
	mb.seats.c = mb.clean({"name": "Budi", "char": 2, "ready": true, "hearts": 5, "order": 2})
	mb.seats.a.order = 0
	mb.seats.b.order = 1
	mb.mine = mb.seats.b.duplicate()
	m.Social.lobby(m)
	_sub("Room online: Penebang host, Rani dan Budi tamu (simulasi)")
	await wait(2.4)
	mb.notice.emit("Host online putus, memilih host baru...")
	_sub("Host putus: pemain tertua, Rani, diminta jadi host (simulasi)")
	await wait(2.4)
	mb.seats.erase("a")
	mb.host_id = "b"
	mb.net.hosting = true
	mb.net.id = "b"
	mb.notice.emit("Sekarang kamu jadi host")
	mb.changed.emit()
	await wait(0.3)
	_sub("Room lanjut tanpa tutup: kamu host, tombol Mulai muncul")
	for b in _buttons("Mulai lomba"):
		load("res://hias.gd").spotlight(b)
	await wait(2.6)
	m.close_popup()
	_lepas()


func _seg_misibersama() -> void:
	_lift(false)
	var mb = m.mabar
	_kursi("lan", true)
	for id in mb.seats:
		mb.seats[id].tim = true
	mb.mine = mb.seats.a.duplicate()
	m.profile.hunt = 4
	m.Social.lobby(m)
	_sub("Lobi host: tombol Misi bersama (simulasi room)")
	for b in _buttons("Misi bersama"):
		load("res://hias.gd").spotlight(b)
	await wait(2.2)
	m.Social.team_pick(m)
	_sub("Pilih Ekspedisi atau Gua Rahasia untuk dimainkan bersama")
	await wait(2.4)
	mb.plan = "gua"
	mb.coop = true
	m.team_run = "gua"
	m.team_seed = 55
	m.start(1, "gua", {"seed": 55}, 55)
	await wait(0.3)
	m.game.s.safe = 99.0
	mb.seats.b.merge({"x": 2.5, "y": 1.5, "area": m._area(), "hearts": 5}, true)
	_sub("Gua bersama: teman terlihat di ruang yang sama (simulasi)")
	var buddy = m.create_tween()
	buddy.tween_method(func(v: float): mb.seats.b.x = v, 2.5, -2.0, 2.4)
	await _dekati(m.world.pos2() + Vector2(1.5, -1.0), 1.2)
	await _hit(3)
	mb.plan = "ekspedisi"
	m.team_run = "ekspedisi"
	m.start(0, "ekspedisi", {}, 55)
	await wait(0.3)
	m.game.s.safe = 99.0
	mb.seats.b.merge({"area": 3}, true)
	_sub("Ekspedisi bersama: teman di zona lain tidak terlihat, tampil di papan kecil")
	await _dekati(m.world.pos2() + Vector2(-1.5, -2.0), 1.4)
	await _hit(3)
	await wait(0.6)
	m.racing = false
	m.team_run = ""
	m.show_menu()
	_lepas()


# Bingkai emas berdenyut pada bagian layar hasil yang sedang dibahas.
func _sorot(nama: String) -> void:
	var found: Node = m.overlay.find_child(nama, true, false)
	if found:
		load("res://hias.gd").spotlight(found)
