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


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	news = Buku.news()
	for path in [Sfx.CONFIG, "user://telemetri.json", "user://lanjut_jelajah.save"]:
		keep[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	ProjectSettings.set_setting("application/config/version", news.versi)  # footer menampilkan versi yang akan dirilis
	Update.auto_tutorial = false
	load("res://social.gd").URL = ""  # tidak mengirim data apa pun
	for key in ["sfx", "music", "meter"]:
		Sfx.opt[key] = true
	Sfx.opt.mute = false
	Sfx.opt.menu = {}
	m = load("res://main.tscn").instantiate()
	add_child(m)
	_strip()
	_card("%d hal baru" % news.fitur.size())
	await wait(0.5)
	await _prepare()
	await wait(2.0)
	var fade := card.create_tween()
	fade.tween_property(card, "modulate:a", 0.0, 0.4)
	await fade.finished
	card.visible = false
	var done := []
	var at := 0
	for f in news.fitur:
		at += 1
		_say("  %d/%d  %s  " % [at, news.fitur.size(), f.judul], f.sesudah)
		var start := Engine.get_process_frames()
		await call("_seg_" + f.id)
		var used := (Engine.get_process_frames() - start) / FPS
		if used < float(f.durasi):
			await wait(float(f.durasi) - used)
		done.append({"id": f.id, "detik": snappedf(maxf(used, float(f.durasi)), 0.1)})
		print("segmen ", f.id, " ", done.back().detik, " dtk")
	_say("", "")
	_card("Yang baru di versi ini")
	await wait(2.5)
	var out := FileAccess.open("res://build/video_segmen.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"versi": news.versi, "segmen": done}))
	out.close()
	for path: String in keep:
		if keep[path] == null:
			DirAccess.remove_absolute(path)
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(keep[path])
			file.close()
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
	Sfx.opt.stars = {"1": 3, "2": 3, "3": 2}
	Sfx.opt.unlocked = 5


func _prepare() -> void:
	await wait(3.0)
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
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	card_box.add_child(grid)
	for f in news.fitur:
		var item := _line(grid, "  " + f.judul + "  ", 21, Color("f8fafc"))
		item.custom_minimum_size = Vector2(440, 40)
		item.add_theme_stylebox_override("normal", _plate(Color("26306e")))
	card.visible = true
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.4).from(0.0)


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
	var top := CanvasLayer.new()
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
	_say("", "")


func _buttons(text: String) -> Array:
	return m.find_children("*", "Button", true, false).filter(func(b): return b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion())


# Ketukan jari terlihat, lalu tombol ditekan sungguhan.
func _tap(text: String, after := 1.0, index := 0) -> void:
	var found := _buttons(text)
	if found.size() <= index:
		push_error("tombol tidak ada: " + text)
		return
	var b: Button = found[index]
	var dot := Panel.new()
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(1, 1, 1, 0.35)
	ring.border_color = Color("ffd66b")
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(30)
	dot.add_theme_stylebox_override("panel", ring)
	dot.size = Vector2(60, 60)
	dot.position = b.get_global_rect().get_center() - dot.size / 2
	dot.pivot_offset = dot.size / 2
	var layer := CanvasLayer.new()
	layer.layer = 29
	add_child(layer)
	layer.add_child(dot)
	var tw := dot.create_tween()
	tw.tween_property(dot, "scale", Vector2.ONE * 0.6, 0.2).from(Vector2.ONE * 1.4)
	tw.tween_property(dot, "modulate:a", 0.0, 0.25)
	tw.tween_callback(layer.queue_free)
	await wait(0.25)
	if is_instance_valid(b):
		b.pressed.emit()
	await wait(after)


func _slide(to: int, seconds := 1.2, which := 0) -> void:
	var lists: Array = m.overlay.find_children("*", "ScrollContainer", true, false)
	if lists.size() > which:
		lists[which].create_tween().tween_property(lists[which], "scroll_vertical", to, seconds).set_trans(Tween.TRANS_SINE)
	await wait(seconds + 0.3)


func _seg_kapital() -> void:
	Buku.foe_move = "auto"
	Buku.open(m, 5)
	await wait(2.0)
	m.close_popup()
	await wait(0.3)
	await _tap("Tampilan", 1.0)
	await _slide(260, 0.8)
	await wait(0.6)
	m.close_popup()
	await wait(0.4)


func _seg_bos() -> void:
	Buku.open(m, 5)
	await wait(0.8)
	await _tap("Bos " + Data.THEMES[0].name, 0.5)
	await _tap("Serang !", 3.0)
	await _slide(400, 1.2, 1)
	await wait(0.8)
	m.close_popup()
	await wait(0.4)


func _seg_barang() -> void:
	Layar.shop(m)
	await wait(3.0)
	m.close_popup()
	await wait(0.3)
	await _tap("MARKAS", 1.0)
	await _slide(140, 0.8)
	await wait(1.5)
	m.close_popup()
	await wait(0.4)


func _seg_cari() -> void:
	Buku.info(m)
	await wait(1.8)
	var search: LineEdit = m.overlay.find_children("*", "LineEdit", true, false)[0]
	for n in range(1, 7):
		search.text = "taring".left(n)
		search.text_changed.emit(search.text)
		await wait(0.12)
	await wait(1.5)
	await _slide(300, 1.0)
	await _tap("×", 1.2)
	m.close_popup()
	await wait(0.4)


func _seg_mode() -> void:
	var unlocked: int = Sfx.opt.unlocked
	Sfx.opt.unlocked = 2  # pemain baru: penanda pemula tampil
	Layar.play_menu(m)
	await wait(2.5)
	await _slide(330, 1.2)
	m.close_popup()
	Sfx.opt.unlocked = unlocked
	await wait(0.3)


func _seg_tampilan() -> void:
	await _tap("Tampilan", 1.0)
	var sliders: Array = m.overlay.find_children("*", "HSlider", true, false)
	for s in sliders:
		var tw: Tween = s.create_tween()
		tw.tween_property(s, "value", 0.3, 0.6)
		tw.tween_property(s, "value", 0.8, 0.6)
		await wait(1.3)
	m.close_popup()
	await wait(0.3)


func _seg_kekuatan() -> void:
	Layar.stats(m)
	await wait(1.5)
	await _tap("Tingkatkan", 2.5, 4)  # baris Lari: digulir ke Sepatu di Toko
	m.close_popup()
	await wait(0.3)


func _seg_karakter() -> void:
	Layar.characters(m)
	await wait(3.0)
	m.close_popup()
	await wait(0.3)


func _seg_jaringan() -> void:
	await wait(1.8)  # lencana ping di sudut kiri bawah
	m.Social.lobby(m)
	await wait(2.0)
	m.close_popup()
	await wait(0.3)
	m.show_test_data()
	await wait(2.5)
	m.close_popup()
	await wait(0.3)
