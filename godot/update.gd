# Update terakhir: Jumat, 25/12/2026 18:39 WIB
extends Node
const Hias := preload("res://hias.gd")
# Update dari GitHub Releases (repo publik berisi APK) dan "Bagikan aplikasi".

const REPO := "rynnn10/rimba-tycoon-rilis"
const APK_MIME := "application/vnd.android.package-archive"
const FILE := "user://update/update.apk"
const VIDEO := "res://media/cara-update.ogv"

signal message(text: String)  # untuk pemeriksaan manual dan bagikan

var http: HTTPRequest  # unduhan APK yang sedang jalan
var found := {}
var layer: CanvasLayer
var title_label: Label
var info: Label
var bar: ProgressBar
var yes: Button
var no: Button
var checking := false
var ready_to_install := false
var tutorial: CanvasLayer
var auto_tutorial := true  # alat/tutorial.gd mematikannya


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in 3:
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false


# Daftar rilis (terbaru dulu) -> info update bila ada yang lebih baru dan membawa APK dari repo kita; selain itu {}.
# Catatan SEMUA versi yang terlewat digabung jadi satu.
static func pick(releases, current: String) -> Dictionary:
	if not releases is Array:
		return {}
	var out := {}
	var notes := PackedStringArray()
	for release in releases:
		if not release is Dictionary or release.get("draft", false) or release.get("prerelease", false) or not newer(str(release.get("tag_name", "")), current):
			continue
		var version_ := str(release.tag_name).trim_prefix("v")
		notes.append("Versi %s\n- %s" % [version_, "\n- ".join(str(release.get("body", "")).strip_edges().split("; "))])
		if not out.is_empty() and not newer(version_, out.version):
			continue
		for a in release.get("assets", []):
			var url := str(a.get("browser_download_url", ""))
			if str(a.get("name", "")).ends_with(".apk") and url.begins_with("https://github.com/%s/releases/download/" % REPO):
				var digest = a.get("digest")
				out = {"version": version_, "url": url, "size": int(a.get("size", 0)), "sha": str(digest).trim_prefix("sha256:") if digest else ""}
	if not out.is_empty():
		out.notes = "\n\n".join(notes)
	return out


func check(manual := false) -> void:
	if OS.has_feature("web") or play_store():  # web: muat ulang; Play: diperbarui Play Store
		return
	if checking or layer:
		return
	checking = true
	if manual:
		message.emit("Memeriksa versi terbaru...")
	var req := HTTPRequest.new()
	req.timeout = 15
	add_child(req)
	req.request_completed.connect(func(result, code, _headers, body):
		checking = false
		req.queue_free()
		var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code == 200
		var u := pick(JSON.parse_string(body.get_string_from_utf8()), version()) if ok else {}
		if not u.is_empty():
			_offer(u)
		elif manual:
			message.emit("Sudah versi terbaru (v%s)." % version() if ok or code == 404 else "Tidak bisa memeriksa. Cek internet."))
	req.request("https://api.github.com/repos/%s/releases?per_page=40" % REPO, ["Accept: application/vnd.github+json", "User-Agent: rimba-tycoon"])


func _offer(u: Dictionary) -> void:
	found = u
	ready_to_install = false
	layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("141c38")
	style.set_corner_radius_all(28)
	style.set_border_width_all(3)
	style.border_color = Color("ffd66b")
	style.set_content_margin_all(28)
	var look = get_tree().current_scene.get("theme")  # warna mengikuti tema aplikasi
	if look:
		panel.theme = look
	else:
		panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size.x = 680
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	Hias.enter(center, dim, panel)
	title_label = _text(v, "Versi baru tersedia", 36)
	title_label.add_theme_color_override("font_color", Color("ffd66b"))
	_text(v, "v%s  ke  v%s" % [version(), u.version], 24)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = clampf(get_viewport().get_visible_rect().size.y - cut - 520.0, 40.0, 230.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 18
	v.add_child(scroll)
	var notes := _text(scroll, u.notes, 19)
	notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(v, "Pengaturan tetap ada. Jangan uninstall.", 18)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 28
	bar.visible = false
	v.add_child(bar)
	info = _text(v, "", 20)
	_choice(v, "Lihat bedanya (sebelum dan sesudah)", show_changes.bind(u.version))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	no = _choice(row, "Nanti", close)
	yes = _choice(row, "Update sekarang", _accept)
	yes.theme_type_variation = "Button_main"
	var how := _choice(row, "Cara update", show_tutorial)
	row.move_child(how, 0)
	if auto_tutorial:
		show_tutorial()


# Versi yang punya gambar sebelum/sesudah di halaman rilisnya.
static func has_changes(v: String) -> bool:
	return not newer("3.1.0", v)


# Gambar sebelum dan sesudah suatu versi, diunduh saat diminta.
func show_changes(v: String) -> void:
	var top := CanvasLayer.new()
	top.layer = 11
	add_child(top)
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.05, 0.96)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	var look = get_tree().current_scene.get("theme")
	if look:
		box.theme = look
	dim.add_child(box)
	Hias.enter(dim, dim, box)
	_text(box, "Yang berubah di v%s" % v, 28).add_theme_color_override("font_color", Color("ffd66b"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 18
	box.add_child(scroll)
	var wait_text := _text(scroll, "Mengunduh gambar...", 22)
	wait_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice(box, "Tutup", Hias.fade_free.bind(top))
	var http := HTTPRequest.new()
	http.timeout = 30.0
	top.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h, body: PackedByteArray):
		var picture := Image.new()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200 or picture.load_jpg_from_buffer(body) != OK:
			wait_text.text = "Gambar tidak bisa dibuka. Periksa internet."
			return
		wait_text.queue_free()
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(picture)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var width := scroll.size.x - 12
		t.custom_minimum_size = Vector2(width, width * picture.get_height() / picture.get_width())
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		scroll.add_child(t))
	http.request("https://github.com/%s/releases/download/v%s/sebelum-sesudah.jpg" % [REPO, v])


# Video singkat cara update; muncul sendiri saat ada versi baru.
func show_tutorial() -> void:
	if is_instance_valid(tutorial):
		return
	tutorial = CanvasLayer.new()
	tutorial.layer = 11
	add_child(tutorial)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var look = get_tree().current_scene.get("theme")
	if look:
		dim.theme = look
	tutorial.add_child(dim)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	dim.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text(v, "Cara update aplikasi", 30)
	var video := VideoStreamPlayer.new()
	video.stream = load(VIDEO)
	video.expand = true
	video.loop = true
	video.volume_db = -80.0  # backsound game tetap jalan
	video.custom_minimum_size = Vector2(960, 540)
	video.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(video)
	var ok := _choice(v, "Mengerti", close_tutorial)
	ok.custom_minimum_size = Vector2(360, 64)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	video.play()


func close_tutorial() -> void:
	if is_instance_valid(tutorial):
		tutorial.queue_free()
	tutorial = null


func _text(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _choice(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 62
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)
	return b


var cut := 0.0  # bar atas + bawah HP, diisi main.gd


func is_open() -> bool:
	return layer != null


func close() -> void:
	if http:
		return  # sedang mengunduh
	if layer:
		Hias.fade_free(layer)
		layer = null


func _accept() -> void:
	if ready_to_install:
		_install()
		return
	DirAccess.make_dir_recursive_absolute("user://update")
	http = HTTPRequest.new()
	http.download_file = FILE
	add_child(http)
	http.request_completed.connect(_downloaded)
	if http.request(found.url) != OK:
		_failed("Tidak bisa memulai unduhan.")
		return
	yes.disabled = true
	no.visible = false
	bar.visible = true
	title_label.text = "Mengunduh pembaruan"


func _process(_d: float) -> void:
	if http:
		var got := http.get_downloaded_bytes()
		bar.value = 100.0 * got / maxi(found.size, 1)
		info.text = "%.1f dari %.1f MB" % [got / 1048576.0, found.size / 1048576.0]


func _downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	http.queue_free()
	http = null
	var f := FileAccess.open(FILE, FileAccess.READ)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or f == null or (found.size > 0 and f.get_length() != found.size):
		_failed("Unduhan terputus.")
		return
	f.close()
	if found.sha != "" and FileAccess.get_sha256(FILE) != found.sha:
		_failed("Berkas unduhan rusak.")
		return
	ready_to_install = true
	bar.value = 100
	title_label.text = "Siap dipasang"
	yes.text = "Pasang"
	yes.disabled = false
	no.visible = true
	_install()


func _failed(why: String) -> void:
	if http:
		http.queue_free()
		http = null
	title_label.text = "Gagal"
	info.text = why
	yes.text = "Coba lagi"
	yes.disabled = false
	no.visible = true
	bar.visible = false


# ---------- bagian khusus Android ----------

func _activity():
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime").getActivity()


func _uri(activity, user_path: String):
	var JFile = JavaClassWrapper.wrap("java.io.File")
	var Provider = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	return Provider.getUriForFile(activity, activity.getPackageName() + ".fileprovider", JFile.File(ProjectSettings.globalize_path(user_path)))


func _java_error() -> String:
	var e = JavaClassWrapper.get_exception()
	return "" if e == null else str(e.toString())


func _install() -> void:
	var activity = _activity()
	if activity == null:
		info.text = "Pemasangan hanya bisa di HP."
		return
	var Intent = JavaClassWrapper.wrap("android.content.Intent")
	var intent = Intent.Intent()
	if not activity.getPackageManager().canRequestPackageInstalls():
		var Uri = JavaClassWrapper.wrap("android.net.Uri")
		intent.setAction("android.settings.MANAGE_UNKNOWN_APP_SOURCES")
		intent.setData(Uri.parse("package:" + activity.getPackageName()))
		info.text = "Aktifkan \"Izinkan dari sumber ini\", kembali ke sini, lalu tekan Pasang."
	else:
		intent.setAction("android.intent.action.VIEW")
		intent.setDataAndType(_uri(activity, FILE), APK_MIME)
		intent.addFlags(1 | 0x10000000)  # izin baca URI, task baru
		info.text = "Ketuk Pasang pada jendela Android."
	activity.startActivity(intent)
	var error := _java_error()
	if error != "":
		info.text = "Gagal membuka pemasang: " + error.left(120)


# Lembar "Bagikan" Android lewat Intent biasa (bukan ShareCompat dari androidx, yang tidak bisa dipanggil dari sini).
# Isi: teks, dan/atau berkas (lewat FileProvider). package kosong = semua aplikasi. Mengembalikan pesan galat, "" bila berhasil.
func _send(activity, mime: String, text: String, title: String, file := "", package := "") -> String:
	var Intent = JavaClassWrapper.wrap("android.content.Intent")
	if Intent == null:
		return "Intent tidak tersedia"
	var intent = Intent.Intent()
	intent.setAction("android.intent.action.SEND")
	intent.setType(mime)
	if text != "":
		intent.putExtra("android.intent.extra.TEXT", text)
	if file != "":
		intent.putExtra("android.intent.extra.STREAM", _uri(activity, file))
		intent.addFlags(1)  # izin baca berkas
	if package != "":
		intent.setPackage(package)
		if package.begins_with("com.whatsapp") and mime.begins_with("image"):
			intent.putExtra("jid", aduan_wa() + "@s.whatsapp.net")  # langsung ke nomor aduan
	var error := _java_error()
	if error != "":
		return error
	if package == "":
		var chooser = Intent.createChooser(intent, title)
		error = _java_error()
		if error == "":
			activity.startActivity(chooser)
			error = _java_error()
		if error == "":
			return ""
	activity.startActivity(intent)  # pemilih Android sendiri
	return _java_error()


# Salin APK yang terpasang (aslinya bernama base.apk) dengan nama game, lalu buka lembar "Bagikan" Android.
# Bila berkasnya gagal dikirim, yang dibagikan tautan unduhnya.
func share_app() -> void:
	if play_store():
		share_text("Ayo main Rimba Tycoon: " + PLAY_URL)
		return
	if OS.has_feature("web"):
		share_text("Ayo main Rimba Tycoon di browser: " + WEB_URL)
		return
	var activity = _activity()
	if activity == null:
		message.emit("Bagikan hanya bisa di aplikasi HP.")
		return
	DirAccess.make_dir_recursive_absolute("user://bagikan")
	for old in DirAccess.get_files_at("user://bagikan"):
		DirAccess.remove_absolute("user://bagikan/" + old)
	var copy := "user://bagikan/RimbaTycoon-v%s.apk" % version()
	# DirAccess Godot tidak bisa membuka folder aplikasi, jadi disalin lewat Java (Android 8+).
	var JFile = JavaClassWrapper.wrap("java.io.File")
	var Files = JavaClassWrapper.wrap("java.nio.file.Files")
	var Output = JavaClassWrapper.wrap("java.io.FileOutputStream")
	var out = Output.FileOutputStream(JFile.File(ProjectSettings.globalize_path(copy)))
	Files.copy(JFile.File(str(activity.getPackageCodePath())).toPath(), out)
	var failed := _java_error()
	out.close()
	if failed == "" and FileAccess.file_exists(copy):
		failed = _send(activity, APK_MIME, "", "Bagikan Rimba Tycoon", copy)
		if failed == "":
			return
	share_text("Ayo main Rimba Tycoon! Unduh APK terbaru:\n" + latest_url())  # ponytail: cadangan, tautan saja
	message.emit("Berkas APK gagal dikirim, tautan unduh dibagikan. " + failed.left(100))


const PLAY_URL := "https://play.google.com/store/apps/details?id=com.rimba.tycoon"


static func play_store() -> bool:  # build untuk Google Play: tanpa donasi dan update sendiri
	return OS.has_feature("playstore")


const WEB_URL := "https://rynnn10.github.io/rimba-tycoon-rilis/play/"


static func latest_url() -> String:
	return "https://github.com/%s/releases/latest/download/RimbaTycoon.apk" % REPO


# Bagikan teks ke aplikasi apa saja (WhatsApp, Telegram, Facebook, ...).
func share_text(text: String) -> void:
	var activity = _activity()
	if activity == null:
		DisplayServer.clipboard_set(text)
		message.emit("Undangan disalin, tempel di medsosmu")
		return
	var error := _send(activity, "text/plain", text, "Undang teman")
	if error != "":
		DisplayServer.clipboard_set(text)  # terakhir: salin supaya bisa ditempel sendiri
		OS.shell_open("https://wa.me/?text=" + text.uri_encode())
		message.emit("Lembar bagikan gagal (%s). Teks disalin." % error.left(80))


# Nomor aduan ada di aduan.txt (ikut APK, tidak ikut git karena repo kode publik).
static func aduan_wa() -> String:
	return FileAccess.get_file_as_string("res://aduan.txt").strip_edges()


# Pengaduan dikirim lewat WhatsApp pemain: teks saja via tautan, dengan gambar via lembar berbagi.
func send_complaint(text: String, image_path: String) -> void:
	var activity = _activity()
	var ADUAN_WA := aduan_wa()
	if image_path == "" or activity == null:
		OS.shell_open("https://wa.me/%s?text=%s" % [ADUAN_WA, text.uri_encode()])
		return
	var error := ""
	for package in ["com.whatsapp", "com.whatsapp.w4b", ""]:  # WhatsApp dulu, terakhir semua aplikasi
		error = _send(activity, "image/jpeg", text, "Kirim aduan ke WhatsApp %s" % ADUAN_WA, image_path, package)
		if error == "":
			return
	message.emit("Gagal mengirim: " + error.left(160))
