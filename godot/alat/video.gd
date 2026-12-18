extends Node
# Update terakhir: Jumat, 18/12/2026 21:00 WIB
# Video pendek fitur baru tiap rilis (bahan diskusi dengan developer lain). Ganti isi _adegan() tiap rilis, lalu:
#   python alat/video.py
# Hasilnya riwayat/berikut.mp4, ikut diunggah rilis.py bersama APK.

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
	await _say("Rimba Tycoon: yang baru di versi 5.6.0", 3.0)
	Layar.play_menu(m)
	await _say("Tiap mode punya tombol i: tujuan, cara main, dan hadiahnya")
	Layar.mode_info(m, "ekspedisi", "Ekspedisi")
	await _say("Contoh: penjelasan Ekspedisi dalam bahasa sehari-hari", 4.5)
	m.close_popup()
	m.start(0, "jelajah")
	await wait(2.0)
	m.show_pause()
	await _say("Di layar jeda sekarang ada Pengaturan")
	m.show_settings()
	await _say("Suara, grafis, dan letak tombol bisa diubah tanpa keluar permainan", 4.0)
	m.close_popup()
	m.playing = false
	m.show_menu()
	Layar.camp(m)
	await _say("Pekerja Markas sekarang mengerjakan kayu, masakan, dan paron, bukan rumahnya", 5.0)
	var list: ScrollContainer = m.overlay.find_children("*", "ScrollContainer", true, false)[0]
	create_tween().tween_property(list, "scroll_vertical", 260, 1.2)
	await _say("Daftar digulir ke bawah, lalu sebuah tombol ditekan...", 2.0)
	Layar.camp(m)
	await _say("...posisinya tetap, tidak melompat ke atas lagi", 3.5)
	m.close_popup()
	load("res://social.gd").friends(m, false)
	await _say("Teman yang sudah berteman tidak perlu konfirmasi lagi", 3.5)
	load("res://social.gd").lobby(m)
	await _say("Mabar online: buat room, temanmu gabung dengan kode 6 angka", 5.0)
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
