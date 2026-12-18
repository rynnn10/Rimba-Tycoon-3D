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
	await _say("Rimba Tycoon 5.9.0", 2.0)
	m.profile.xp = 999999
	m.known_level = 30
	m.profile.cos = ["emas", "salju", "penjelajah"]
	m.show_menu()
	await _say("Siap Diambil: semua hadiah sekali ketuk", 3.0)
	Layar.login(m)
	await _say("Login 7 hari", 3.0)
	m.close_popup()
	Layar.presets(m)
	await _say("Preset: 3 susunan perlengkapan", 3.0)
	m.close_popup()
	Layar.play_menu(m)
	await _say("Saran kekuatan di kartu mode", 3.0)
	m.close_popup()
	Layar.camp(m)
	await _say("Markas: tab Bangunan dan Hiasan", 3.0)
	m.close_popup()
	Layar.cosmetics(m)
	await _say("Gelar: saringan dan pratinjau", 3.0)
	m.close_popup()
	Layar.missions(m)
	await _say("Papan Misi: hitung mundur dan tombol Main", 3.0)
	m.close_popup()
	m.start(0, "desa")
	await _say("Desa: boneka latihan dan papan World Boss", 4.0)
	m.start(2, "buru")
	m.game.spawn_foe("bos", Vector2(0, -3))
	await _say("Bos lebih beragam, suara pertempuran baru", 4.0)
	m.mabar.host(false, m.Social.me(m))
	m.show_menu()
	m.Social.lobby(m)
	await _say("Room kosong hangus sendiri. Ada Siap, Kick, dan Chat", 4.5)
	m.mabar.leave()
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
