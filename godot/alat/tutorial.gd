extends Node
# Update terakhir: Rabu, 16/12/2026 15:50 WIB
# Video "cara update aplikasi" yang diputar di dalam game (media/cara-update.ogv). Dari folder proyek:
#   godot --path . --write-movie media/cara-update.ogv --fixed-fps 30 --resolution 1280x720 alat/tutorial.tscn
#   (jangan encode .ogv lewat ffmpeg: rusak saat diputar Godot)
#   ffmpeg -y -i media/cara-update.ogv -c:v libx264 -crf 24 -pix_fmt yuv420p -c:a aac -movflags +faststart build/cara-update.mp4
# Jendela update-nya asli (update.gd); jendela Android hanya gambar contoh.

var theme: Theme  # dipakai update.gd untuk warna jendela
var m
var top: CanvasLayer
var caption: Label
var finger: Panel
var android: Control


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	Update.auto_tutorial = false
	Sfx.opt.mute = false
	Sfx.opt.music = true
	Sfx.apply_music()
	m = load("res://main.tscn").instantiate()
	add_child(m)
	theme = m.theme
	await wait(0.2)
	_overlay()

	var card := _android("Cara update Rimba Tycoon", "Cukup 1 menit.\nData dan pengaturan tidak hilang.", [])
	await wait(3.0)
	card.queue_free()

	_say("1.  Buka game. Kalau ada versi baru, jendela ini muncul sendiri.")
	Update._offer({"version": "3.1.0", "notes": "Perbaikan dan fitur baru.", "url": "", "size": 38000000, "sha": ""})
	await wait(2.5)
	_say("1.  Ketuk  \"Update sekarang\".")
	await _tap(Update.yes)

	_say("2.  Tunggu unduhan selesai. Pakai internet yang stabil.")
	Update.yes.disabled = true
	Update.no.visible = false
	Update.bar.visible = true
	Update.title_label.text = "Mengunduh pembaruan"
	var tw := create_tween()
	tw.tween_method(func(v: float):
		Update.bar.value = v
		Update.info.text = "%.1f dari 36,2 MB" % (v * 0.362), 0.0, 100.0, 3.5)
	await tw.finished
	await wait(0.5)
	Update.close()

	_say("3.  Hanya pertama kali: nyalakan \"Izinkan dari sumber ini\".")
	card = _android("Instal aplikasi tidak dikenal", "Rimba Tycoon\n\nIzinkan dari sumber ini", ["MATI"])
	await wait(2.0)
	var toggle: Button = card.get_meta("buttons")[0]
	await _tap(toggle)
	toggle.text = "NYALA"
	toggle.theme_type_variation = "Button_main"
	await wait(1.2)
	_say("3.  Lalu tekan tombol kembali, dan ketuk  \"Pasang\".")
	await wait(3.0)
	card.queue_free()

	_say("4.  Ketuk  \"Update\"  atau  \"Pasang\"  pada jendela Android.")
	card = _android("Rimba Tycoon", "Apakah Anda ingin menginstal update untuk aplikasi ini?", ["Batal", "Update"])
	await wait(2.0)
	await _tap(card.get_meta("buttons")[1])
	card.queue_free()

	_say("Kalau Play Protect memperingatkan: ketuk \"Detail\", lalu \"Tetap instal\".")
	card = _android("Play Protect", "Aplikasi belum dikenal Play Protect.\n(Karena dipasang di luar Play Store.)", ["Detail", "Tetap instal"])
	await wait(2.0)
	await _tap(card.get_meta("buttons")[1])
	card.queue_free()

	_say("5.  Selesai! Ketuk  \"Buka\"  dan main lagi. Jangan uninstall.")
	card = _android("Rimba Tycoon", "Aplikasi terinstal.", ["Selesai", "Buka"])
	await wait(2.0)
	await _tap(card.get_meta("buttons")[1])
	card.queue_free()
	await wait(1.5)
	get_tree().quit()


func _overlay() -> void:
	top = CanvasLayer.new()
	top.layer = 20
	add_child(top)
	android = Control.new()
	android.theme = theme
	android.set_anchors_preset(Control.PRESET_FULL_RECT)
	android.size = Vector2(1280, 720)
	top.add_child(android)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.85)
	strip.position = Vector2(0, 640)
	strip.size = Vector2(1280, 80)
	top.add_child(strip)
	caption = Label.new()
	caption.size = Vector2(1280, 80)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_color", Color("ffd66b"))
	strip.add_child(caption)
	finger = Panel.new()
	var dot := StyleBoxFlat.new()
	dot.bg_color = Color(1, 1, 1, 0.75)
	dot.set_corner_radius_all(40)
	dot.set_border_width_all(6)
	dot.border_color = Color("ff9800")
	finger.add_theme_stylebox_override("panel", dot)
	finger.size = Vector2(64, 64)
	finger.pivot_offset = Vector2(32, 32)
	finger.position = Vector2(1100, 580)
	finger.visible = false
	top.add_child(finger)


func _say(text: String) -> void:
	caption.text = text


# Gambar contoh jendela Android di tengah layar.
func _android(title: String, text: String, buttons: Array) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.1, 0.94)
	dim.size = Vector2(1280, 720)
	android.add_child(dim)
	var panel := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("f4f5f7")
	box.set_corner_radius_all(30)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(300, 150)
	panel.size = Vector2(680, 400)
	dim.add_child(panel)
	for part in [[title, 34, 30, 60], [text, 26, 110, 160]]:
		var l := Label.new()
		l.text = part[0]
		l.position = Vector2(40, part[2])
		l.size = Vector2(600, part[3])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", part[1])
		l.add_theme_color_override("font_color", Color("1c2533"))
		panel.add_child(l)
	var note := Label.new()
	note.text = "contoh tampilan"
	note.position = Vector2(540, 372)
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Color("8a93a6"))
	if not buttons.is_empty():
		panel.add_child(note)
	var made := []
	for k in buttons.size():
		var b := Button.new()
		b.text = buttons[k]
		b.theme_type_variation = "Button_main" if k == buttons.size() - 1 and buttons.size() > 1 else "Button_gold"
		b.size = Vector2(270, 66)
		b.position = Vector2(340 - buttons.size() * 145 + k * 290 + 10, 305)
		b.add_theme_font_size_override("font_size", 26)
		panel.add_child(b)
		made.append(b)
	dim.set_meta("buttons", made)
	return dim


# Jari datang ke tombol lalu mengetuk.
func _tap(target: Control) -> void:
	await get_tree().process_frame
	finger.visible = true
	var tw := create_tween()
	tw.tween_property(finger, "position", target.global_position + target.size / 2 - Vector2(32, 32), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(finger, "scale", Vector2(0.6, 0.6), 0.15)
	tw.tween_callback(Sfx.play.bind("click"))
	tw.tween_property(finger, "scale", Vector2.ONE, 0.15)
	tw.tween_interval(0.5)
	await tw.finished
	finger.visible = false
