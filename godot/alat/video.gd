extends Node
# Update terakhir: Jumat, 18/12/2026 21:00 WIB
# Video pendek fitur baru tiap rilis (bahan diskusi dengan developer lain). Ganti isi _adegan() tiap rilis, lalu:
#   python alat/video.py
# Hasilnya ../VIDEO-FITUR.mp4 (ditimpa tiap update), ikut diunggah rilis.py bersama APK.

var m
var caption: Label
var keep := {}  # simpanan pemain dikembalikan sesudah merekam
var Layar = load("res://screens.gd")


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(text: String, s := 3.5) -> void:
	caption.text = text
	await wait(s)


func _ready() -> void:
	for path in [Sfx.CONFIG, "user://lanjut_jelajah.save"]:
		keep[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	Update.auto_tutorial = false
	load("res://social.gd").URL = ""  # tidak mengirim data apa pun
	m = load("res://main.tscn").instantiate()
	add_child(m)
	_strip()
	await wait(3.5)  # layar pembuka selesai dulu
	m.profile = Meta.load_from({"key": "0123456789abcdef", "code": "CONTOH", "coins": 5000, "wood": 500, "coal": 200, "gold": 40,
		"camp": {"pos": 3, "dapur": 2, "bengkel": 2, "altar": 1, "kandang": 1},
		"friends": [{"code": "AAAAAA", "name": "Sari", "char": 1, "motto": "Ayo tebang!", "last": "18/12", "ok": true}]})
	await _adegan()
	for path: String in keep:
		if keep[path] == null:
			DirAccess.remove_absolute(path)
		else:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_buffer(keep[path])
			f.close()
	get_tree().quit()


func _adegan() -> void:
	await _say("Rimba Tycoon 5.7.2: lebih ringan dan mabar lebih jelas", 3.0)
	m.profile.xp = 999999
	m.known_level = 30
	m.start(3, "bertahan")
	await wait(2.0)
	for i in 16:
		m.game.spawn_foe(Data.THEMES[m.game.s.theme].foes[i % 3], m.world.pos2() + Vector2.from_angle(i * 0.4) * 7.0).wake = 0.0
	m.game.s.safe = 99.0
	await _say("Preset Normal: bayangan musuh dimatikan supaya ramai tidak berat", 4.0)
	m.show_menu()
	load("res://social.gd").lobby(m)
	await _say("Mabar: bila host tidak menjawab 20 detik, muncul pesan", 4.0)
	m.close_popup()


func _strip() -> void:
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.85)
	strip.position = Vector2(0, 652)
	strip.size = Vector2(1280, 68)
	top.add_child(strip)
	caption = Label.new()
	caption.size = Vector2(1280, 68)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 26)
	caption.add_theme_color_override("font_color", Color("ffd66b"))
	strip.add_child(caption)
