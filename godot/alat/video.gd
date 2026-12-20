extends Node
# Update terakhir: Sabtu, 19/12/2026 08:30 WIB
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


func _seg_langkah() -> void:
	m.profile.pos_at = int(Time.get_unix_time_from_system()) - 9 * 3600
	m.show_menu()
	await wait(1.5)
	await _tap("▶  Pos Penebang penuh: kumpulkan", 1.5)
	await _tap("Kumpulkan Semua", 1.5)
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
