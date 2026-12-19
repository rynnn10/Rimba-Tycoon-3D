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
var card_text: Label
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
	for key in ["sfx", "music"]:
		Sfx.opt[key] = true
	Sfx.opt.mute = false
	Sfx.opt.menu = {}
	m = load("res://main.tscn").instantiate()
	add_child(m)
	_strip()
	_card("Rimba Tycoon v%s\n\n%d hal baru\n\n%s" % [news.versi, news.fitur.size(), "  ·  ".join(news.fitur.map(func(f): return f.judul))])
	await wait(0.5)
	await _prepare()
	await wait(2.0)
	card.visible = false
	var done := []
	var at := 0
	for f in news.fitur:
		at += 1
		header.text = "  %d/%d  %s  " % [at, news.fitur.size(), f.judul]
		caption.text = f.sesudah
		var start := Engine.get_process_frames()
		await call("_seg_" + f.id)
		var used := (Engine.get_process_frames() - start) / FPS
		if used < float(f.durasi):
			await wait(float(f.durasi) - used)
		done.append({"id": f.id, "detik": snappedf(maxf(used, float(f.durasi)), 0.1)})
		print("segmen ", f.id, " ", done.back().detik, " dtk")
	header.text = ""
	caption.text = ""
	_card("Rimba Tycoon v%s\n\n%s" % [news.versi, "\n".join(news.fitur.map(func(f): return "• " + f.judul))])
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


func _card(text: String) -> void:
	card.visible = true
	card_text.text = text


func _strip() -> void:
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	card = ColorRect.new()
	card.color = Color("141a46")
	card.size = Vector2(1280, 720)
	top.add_child(card)
	card_text = Label.new()
	card_text.position = Vector2(100, 0)
	card_text.size = Vector2(1080, 720)
	card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text.add_theme_font_size_override("font_size", 30)
	card_text.add_theme_color_override("font_color", Color("ffd66b"))
	card.add_child(card_text)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.82)
	back.set_corner_radius_all(10)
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


func _seg_pembuka() -> void:
	m._intro()
	await wait(3.6)


func _seg_menu() -> void:
	await wait(1.5)
	var touch := InputEventMouseButton.new()
	touch.pressed = true
	m.menu_groups["jam"].get_child(0).gui_input.emit(touch)
	await wait(2.5)


func _seg_popup() -> void:
	await _tap("BEKAL", 1.2)
	await _tap("Karakter\n%d tokoh, sebagian punya jurus sendiri" % Data.CHARS.size(), 1.2)
	m.back_popup()
	await wait(0.9)
	m.back_popup()
	await wait(0.8)


func _seg_tampilan() -> void:
	await _tap("Tampilan", 1.5)
	await _slide(900, 2.0)
	m.close_popup()
	await wait(0.4)


func _seg_markas() -> void:
	await _tap("MARKAS", 2.0)
	await _tap("Kumpulkan Semua", 1.2)
	await _tap("Buka / Kelola", 1.0)
	await _slide(420, 1.5)
	m.close_popup()
	await wait(0.4)


func _seg_info() -> void:
	Buku.info(m)
	await wait(1.2)
	await _tap("Mode", 0.8)
	await _slide(600, 1.5)
	await _tap("Yang Baru", 1.5)
	var search: LineEdit = m.overlay.find_children("*", "LineEdit", true, false)[0]
	search.text = "taring"
	search.text_changed.emit("taring")
	await wait(1.8)
	m.close_popup()
	await wait(0.4)


func _seg_musuh() -> void:
	Buku.foe_move = "auto"
	Buku.open(m, 5)
	await wait(1.5)
	await _tap("Jalan", 1.2)
	await _tap("Serang !", 2.0)
	await _tap("Bos " + Data.THEMES[0].name, 0.3) if not _buttons("Bos " + Data.THEMES[0].name).is_empty() else null
	await wait(1.8)
	await _tap(Data.FOES.golem.name, 0.5)
	await _tap("Otomatis", 0.2)
	var window: Array = m.overlay.find_children("*", "SubViewportContainer", true, false)
	for i in 30:  # geser jari memutar musuh
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.relative = Vector2(9, 0)
		if not window.is_empty() and is_instance_valid(window.back()):
			window.back().gui_input.emit(drag)
		await wait(0.04)
	await wait(1.5)
	m.close_popup()
	await wait(0.4)


func _seg_kekuatan() -> void:
	Layar.stats(m)
	await wait(3.0)
	await _tap("Tingkatkan", 1.2)
	m.back_popup()
	await wait(0.5)
	m.close_popup()


func _seg_mode() -> void:
	Layar.play_menu(m)
	await wait(2.0)
	await _tap("☆", 1.8)
	await _slide(400, 1.5)
	m.close_popup()
	await wait(0.4)
