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
	await _say("Rimba Tycoon 5.7.0: World Boss yang lebih seru", 3.0)
	m.profile.xp = 999999
	m.profile.raya = {"best": 0.62, "fast": 141.0}
	Layar.raya(m)
	await _say("Rekor tercepat sekarang dicatat di sini")
	m.close_popup()
	m.start(0, "raya")
	var bos := {}
	while bos.is_empty():
		await wait(0.2)
		m.game.s.safe = 99.0
		for musuh in m.game.s.enemies:
			if musuh.kind == "bos":
				bos = musuh
	m.world.player.position = Vector3(bos.pos.x, 0, bos.pos.y + 3.0)
	await _say("Musik khusus World Boss diputar selama pertarungan", 4.0)
	await _say("Sesudah bos mengeluarkan jurus, lingkar emas menyala...", 2.0)
	for i in 50:
		bos.open = 2.0
		m.game.s.safe = 99.0
		if i % 6 == 0:
			m._react(m.game.apply({"t": "attack", "at": m.world.pos2()}))
		if i == 10:
			caption.text = "...itu titik lemahnya: pukulan jadi 2 kali"
			m.world.popup_text(m.world.pos2(), "TITIK LEMAH!", Color("ffd66b"), 2.4, 60)
		await wait(0.1)
	m.game.s.raya.dodge = 3
	bos.hp = bos.max * 0.3
	await wait(0.3)
	m.game.s.time = 0.05
	await _say("Di akhir ada ringkasan: kerusakan, titik lemah, Hindar Sempurna, dan waktu", 5.0)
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
