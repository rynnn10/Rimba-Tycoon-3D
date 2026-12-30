# Update terakhir: Rabu, 30/12/2026 13:05 WIB
# Menu, HUD, kontrol sentuh, popup. Aturan di game.gd, tampilan 3D di world.gd.
extends Node

const World := preload("res://world.gd")
const Screens := preload("res://screens.gd")
const Social := preload("res://social.gd")
const Link := preload("res://link.gd")
const Mabar := preload("res://mabar.gd")
const Lokasi := preload("res://lokasi.gd")
const Lapor := preload("res://lapor.gd")
const Pengingat := preload("res://pengingat.gd")
const Live := preload("res://live.gd")
const Donasi := preload("res://donasi.gd")
const Hias := preload("res://hias.gd")
const Panduan := preload("res://panduan.gd")
const BASE_FONT := preload("res://font/fredoka.ttf")
const UPDATED := "Rabu, 30/12/2026 14:23 WIB"  # diisi otomatis oleh rilis.py
const INK := Color("f8fafc")
const DIM := Color("a5b4cf")
const GOLD := Color("ffd166")
const CARD := Color(1, 1, 1, 0.07)
const PANEL := Color("2b2f6e")
const KINDS := {"soft": Color("3b4a72"), "main": Color("10b981"), "gold": Color("f59e0b"), "red": Color("f43f5e"),
	"blue": Color("3b82f6"), "violet": Color("8b5cf6")}
const STICK := 90.0
# Tombol aksi: [titik tengah dari sudut kanan bawah, jari-jari]. Pemain bisa menggeser dan memperbesar.
const BUTTONS := {"chop": [Vector2(-130, -130), 90.0, "main", "swords", "SERANG"], "skill": [Vector2(-110, -300), 66.0, "gold", "flame", "JURUS"],
	"dash": [Vector2(-300, -232), 60.0, "blue", "footprints", "HINDAR"], "jump": [Vector2(-305, -86), 58.0, "violet", "chevrons-up", "LOMPAT"]}

var world: World
var game: Game
var theme: Theme
var bold: Font
var root: Control
var overlay: Control
var report := {"name": "", "kind": "Bug", "text": "", "image": null}
var playing := false
var cooldown := 0.0
var pending := {}  # tebasan yang menunggu ayunan mengenai pohon
var menu_spin := false
var mods: Array = []  # tantangan yang dipilih untuk Babak / Perburuan
var lifting := 0.0  # lamanya menahan SERANG di dekat teman yang pingsan
var shop_arrow: Control
var guide_arrow: Control  # penunjuk tombol saat tutorial
var menu_refs := {}  # label dan lencana menu utama, disegarkan _sync_menu
var menu_groups := {}  # kunci bagian menu -> wadah yang bisa digeser, diperbesar, dan disembunyikan
var menu_edit := false  # sedang mengatur halaman utama
var popup_stack: Array = []  # popup di bawah yang sedang terbuka (disembunyikan), supaya menutup kembali ke popup asalnya
var press_call := Callable()  # aksi tombol yang sedang ditekan: popup yang lahir darinya menumpuk di atas popup asal
# sentuhan: index jari -> "stick" / "cam" / "chop" / "jump"
var touches := {}
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var stick_base: Control
var stick_knob: Control
var chop_btn: Control
var jump_btn: Control
var dash_btn: Control
var lokasi: Node
var skill_btn: Control
var flash: ColorRect
var hud_hearts: Label
var skill_label: Label
var hud_time: Label
var hud_score: Label
var hud_goal: Label
var hud_combo: Label
var hud_power: Label
var hud_bag: Control
var hud_attack: Label
var fog: ColorRect
var look := {}  # profil yang dipakai permainan ini (bisa karakter yang sedang dicoba)
var trial := {}  # {"char", "weapon", "back"} saat mode latihan
var sabotage_at := -10000
var lifts := 0  # jasa sesi ini untuk lencana MVP Tim
var deeds_built := 0
var hp_bar: ProgressBar
var goal_bar: ProgressBar
var boss_bar: ProgressBar
var boss_title: Label
var radar: Control
var profile := {}
var mode := "babak"
var mabar: Node
var racing := false  # babak ini lomba mabar
var team_run := ""  # misi bersama yang sedang jalan ("ekspedisi" / "gua"); tetap terisi saat pindah zona / ruang
var team_seed := 0
var live_mode := false  # saklar BIASA | LIVE di menu utama (selalu mulai BIASA; tidak disimpan)
var live: Node  # penghubung LIVE: hanya ada selama saklar LIVE menyala
var live_run := false  # ronde yang sedang jalan adalah sesi LIVE (dikunci saat ronde mulai)
var real_profile := {}  # profil asli selama sesi LIVE; sesi memakai salinan yang dibuang sesudahnya
var live_fx_on := true  # saklar Efek LIVE di menu Jeda
var live_store := {"url": "", "user": "", "best": {}, "feed": true}
var live_stats := {"who": {}, "fx": {}}  # hanya di memori, hilang saat ronde berikutnya
var live_feed: Array = []
var live_panel: Control
var live_rows: Array = []
var online_run := false  # lomba lewat internet: angka dari HP teman tidak bisa dipercaya
var found_host := ""  # IP room yang ditemukan di Wi-Fi
var found_hosts := {}  # ip -> nama host, semua room yang ketemu selama mencari
var searching := false  # layar Mabar sedang menampilkan animasi cari room
var puzzle_btn: Button  # buka lagi info teka-teki
var bubble_btn: CanvasLayer  # balon foto bug
const SIGN_AT := Vector2(-2.9, -1.6)  # letak papan petunjuk (sama dengan World._make_sign)
var known_level := 0  # level terakhir yang sudah dirayakan
var sim_tick := 0.0
var sim_quiet := 0.0  # tamu: lama tidak ada kabar musuh dari host
var crop_cancel := Callable()  # terisi selama layar pilih area foto bug terbuka
var info_seen := {}  # jenis teka-teki yang infonya sudah terbuka otomatis (per sesi)
var watching := false  # sedang menonton lomba mabar (bukan bermain)
var follow := ""  # id pemain yang diikuti penonton
var board_label: Label
var radar_y := 104.0
var map_id := 0  # peta petualangan yang sedang dijelajahi
var requests: Array = []  # permintaan berteman yang menunggu jawabanku
var inbox_wait := 20.0
var exp_id := 0  # ekspedisi yang sedang dijalani
var fps_label: Label
var weak_bar: ProgressBar
var ping := -1  # jeda jaringan (ms), -1 = offline
var probe: StreamPeerTCP
var probe_at := -10000
var slow := 0.0  # lama FPS rendah
var menu_touch := {}  # jari yang menggeser peta menu
var last_back := -10000  # waktu tombol kembali terakhir (ms)
var save_wait := 0.0  # jeda simpan otomatis (detik)
var last_popup := "menu"  # untuk jejak bila aplikasi tertutup sendiri
var big_popup := false


func _ready() -> void:
	get_tree().quit_on_go_back = false
	get_tree().on_request_permissions_result.connect(_permission_result)
	theme = _make_theme()
	profile = Meta.load_from(Sfx.opt.profile)
	known_level = Meta.level_of(profile)
	world = World.new()
	add_child(world)
	if profile.code == "" or profile.key == "":
		if profile.code == "":
			profile.code = Social.new_code()
		profile.key = Crypto.new().generate_random_bytes(8).hex_encode()  # rahasia: bukti profil ini milik kita
		save_profile()
	mabar = Mabar.new()
	mabar.name = "Mabar"  # nama simpul harus sama di semua HP (RPC)
	add_child(mabar)
	mabar.changed.connect(_mabar_changed)
	mabar.sabotaged.connect(_sabotaged)
	mabar.sim.connect(_sim)
	mabar.lifted.connect(func():
		if playing and game:
			_react(game.apply({"t": "lift"})))
	mabar.notice.connect(_toast)
	mabar.said.connect(func(id, text):
		Sfx.play("chat")
		if racing and world.ghosts.has(id):
			world.chat_bubble(world.ghosts[id], text))
	mabar.took_over.connect(func():
		if racing and game and game.s.sync and game.s.puppet:
			game.take_over()
			sim_quiet = 0.0)
	mabar.failed.connect(func(text):
		_toast(text)
		if watching:
			show_menu())
	mabar.joined.connect(func(who, back):
		Sfx.play("win", 1.0, 1.4)
		Hias.celebrate(self, "%s %s room" % [who, "kembali ke" if back else "bergabung ke"], Color("4ade80"))
		_mabar_changed())
	mabar.left.connect(func(who):
		Sfx.play("lose", 1.0, 1.3)
		_toast("%s keluar dari room. Dia bisa gabung lagi selama masih ada pemain" % who)
		_mabar_changed())
	mabar.late.connect(_late_popup)
	mabar.started.connect(_race)
	mabar.found.connect(func(ip, host_name):
		found_host = ip
		if not found_hosts.has(ip):
			Sfx.play("win", 1.0, 1.5)
			_toast("Room %s ditemukan" % host_name)
		found_hosts[ip] = host_name
		_mabar_changed())
	lokasi = Lokasi.new()
	add_child(lokasi)
	var crash := Lapor.read(int(Sfx.opt.crash_seen))  # baca sebelum jejak baru ditulis
	if not crash.is_empty():
		Sfx.set_opt("crash_seen", crash.at)
		Sfx.set_opt("crash", crash.text)
		Social.report(self)
	_fps_overlay()
	_graphics()
	_orient()
	_shape()
	get_window().size_changed.connect(_shape)
	Update.message.connect(_toast)
	show_menu()
	if Sfx.restored:
		_toast("Simpanan utama rusak: dipulihkan dari cadangan")
	Update.check()
	check_link.call_deferred()
	if OS.get_cmdline_user_args().is_empty():  # alat foto/uji tidak perlu intro
		if not profile.tutor and profile.stats.is_empty():  # pemain baru: langsung tutorial
			start(1, "ajar")
		_intro()
	Social.pull(self, func(): Social.sync_profile(self))
	var gift := Meta.daily(profile, Screens.today())
	if gift > 0:
		save_profile()
		_toast("Bonus harian: +%d koin" % gift)


# ---------- potret / lanskap ----------
const POPUP_WIDTH := 900.0  # potret: popup disusun selebar ini lalu dikecilkan ke layar


# Hanya mengunci arah game ini (1 potret, 11 ikut bawaan APK); setelan rotasi otomatis HP tidak disentuh.
func _orient() -> void:
	if Engine.has_singleton("AndroidRuntime"):
		Engine.get_singleton("AndroidRuntime").getActivity().setRequestedOrientation(1 if Sfx.opt.potret else 11)


var curtain: CanvasLayer  # tirai peralihan potret/lanskap


# Tirai gelap dengan gambar HP; tata letak dibangun ulang di baliknya.
func _curtain(tall: bool) -> void:
	if is_instance_valid(curtain):
		return
	curtain = CanvasLayer.new()
	curtain.layer = 20
	add_child(curtain)
	var back := ColorRect.new()
	back.color = Color("141a46")
	_cover(back)
	curtain.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(center)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(220, 220)
	center.add_child(holder)
	var phone := Panel.new()
	var body := _flat(Color("26306b"), 22)
	body.border_color = GOLD
	body.set_border_width_all(7)
	phone.add_theme_stylebox_override("panel", body)
	phone.size = Vector2(104, 190)
	phone.position = Vector2(58, 15)
	phone.pivot_offset = phone.size / 2
	phone.rotation = PI / 2 if tall else 0.0  # mulai dari arah lama
	holder.add_child(phone)
	curtain.set_meta("hp", phone)
	curtain.set_meta("arah", 0.0 if tall else PI / 2)


# Putar gambar HP lalu buka tirai. Menunggu dua bingkai: membangun ulang layar membuat bingkai panjang yang melompati animasi.
func _curtain_open() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(curtain) or curtain.has_meta("buka"):
		return
	curtain.set_meta("buka", true)
	var back: Control = curtain.get_child(0)
	var move := back.create_tween().set_ignore_time_scale()
	move.tween_property(curtain.get_meta("hp"), "rotation", curtain.get_meta("arah"), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(back, "modulate:a", 0.0, 0.3)
	move.tween_callback(curtain.queue_free)


func _tall() -> bool:
	var view := get_viewport().get_visible_rect().size
	return view.y > view.x


# Dipanggil tiap ukuran jendela berubah: tata letak mengikuti bentuk layar (HP, web, jendela PC).
func _shape() -> void:
	var window := DisplayServer.window_get_size()
	var tall := window.y > window.x
	var wanted := Vector2i(800, 1280) if tall else Vector2i(1280, 720)
	if get_window().content_scale_size == wanted:
		return
	get_window().content_scale_size = wanted
	if root:  # bukan saat baru dibuka
		_curtain(tall)
	world.camera.fov = 72.0 if tall else 58.0
	if tall != bool(Sfx.opt.tegak):  # letak tombol atur-sendiri disimpan terpisah untuk tiap arah
		for key in ["hud", "menu"]:
			var other: Dictionary = Sfx.opt[key + "2"]
			Sfx.set_opt(key + "2", Sfx.opt[key])
			Sfx.set_opt(key, other)
		Sfx.set_opt("tegak", tall)
	_graphics()
	if playing:
		_hud()
	elif root:
		var reopen := overlay != null
		show_menu()
		if reopen:
			show_settings()
	_curtain_open()


# Potret: popup disusun di bidang yang lebih lebar dari layar, lalu dikecilkan. need = lebar yang diperlukan isinya.
func _popup_scale(need := POPUP_WIDTH) -> float:
	return minf(1.0, get_viewport().get_visible_rect().size.x / maxf(need, POPUP_WIDTH)) if _tall() else 1.0


func _canvas(need := POPUP_WIDTH) -> Vector2:
	return get_viewport().get_visible_rect().size / _popup_scale(need)


func _popup_shape(layer: CanvasLayer, box: Control, need := POPUP_WIDTH) -> void:
	var k := _popup_scale(need)
	var base: Transform2D = box.get_meta("dasar")
	layer.transform = base.scaled_local(Vector2.ONE * k)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if k < 1.0 else Control.PRESET_FULL_RECT)
	if k < 1.0:
		box.size = _canvas(need)


# Animasi pembuka: huruf judul melompat satu-satu.
func _intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var back := Hias.Night.new()
	back.theme = theme
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(center)
	var column := _box(center, true, 6)
	Screens.preview(self, column, profile.char, profile.weapon, Vector2(360, 330), true)
	var word := _box(column, false, 2)
	word.alignment = BoxContainer.ALIGNMENT_CENTER
	var i := 0
	for letter in "RIMBA TYCOON":
		var l := _label(word, letter, 72, true, GOLD if i < 5 else Color("6ee7b7"))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size.x = 24 if letter == " " else 0
		l.add_theme_color_override("font_outline_color", Color("3b1d0f"))
		l.add_theme_constant_override("outline_size", 18)
		l.modulate.a = 0.0
		var tw := l.create_tween()
		tw.tween_interval(0.15 + i * 0.07)
		tw.tween_callback(func():
			l.pivot_offset = l.size / 2
			Sfx.play("tap", 0.5, 0.9 + l.get_index() * 0.05))
		tw.tween_property(l, "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(l, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	_label(column, "Tebang. Lawan. Bertualang.", 22, true, INK)
	var load_bar := ProgressBar.new()  # bar muat ramping dengan tips pemula
	load_bar.custom_minimum_size = Vector2(420, 10)
	load_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	load_bar.show_percentage = false
	column.add_child(load_bar)
	load_bar.create_tween().tween_property(load_bar, "value", 100.0, 2.9).from(0.0)
	var tips := ["Tekan HINDAR tepat sebelum pukulan: JURUS terisi.", "Ketuk bintang di kartu mode untuk menyematkannya.",
		"Pos Penebang tetap bekerja walau game ditutup.", "Butuh Pickaxe sebelum bisa menambang.", "Ambil hadiah Login tiap hari."]
	var tip := _label(column, "Tips: " + tips[randi() % tips.size()], 17, true, Color("fde68a"))
	tip.add_theme_constant_override("outline_size", 8)
	tip.add_theme_color_override("font_outline_color", Color("10172f"))
	var close := func():
		if not is_instance_valid(back) or back.has_meta("tutup"):
			return
		back.set_meta("tutup", true)
		var tw := back.create_tween()
		tw.tween_property(back, "modulate:a", 0.0, 0.35)
		word.create_tween().tween_property(word, "modulate:a", 0.0, 0.15)
		tip.create_tween().tween_property(tip, "modulate:a", 0.0, 0.15)
		tw.tween_callback(layer.queue_free)
	back.gui_input.connect(func(e):
		if e is InputEventMouseButton or e is InputEventScreenTouch:
			close.call())
	get_tree().create_timer(3.0).timeout.connect(close)


# ---------- performa ----------

# Memori yang dipakai aplikasi (MB). Di Android dibaca dari sistem.
static var _mem := [-10000, 0]  # [waktu baca (ms), MB]


# Memori aplikasi. Di Android dibaca dari sistem: /proc dan penghitung Godot kosong di versi rilis.
static func memory_mb() -> int:
	if Time.get_ticks_msec() - _mem[0] < 3000:
		return _mem[1]
	var mb := 0
	if OS.get_name() == "Android":
		var debug = JavaClassWrapper.wrap("android.os.Debug")
		if debug:
			mb = int(debug.getPss()) / 1024
	if mb <= 0:
		mb = int(OS.get_static_memory_usage() / 1048576.0)
	_mem = [Time.get_ticks_msec(), mb]
	return mb


func _fps_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0  # di bawah HUD (lapisan 1) dan popup
	add_child(layer)
	fps_label = _label(layer, "", 16, false, Color.WHITE)
	fps_label.add_theme_constant_override("outline_size", 9)
	fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fps_label.offset_top = -28
	fps_label.offset_left = 10
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.autowrap_mode = TextServer.AUTOWRAP_OFF  # satu baris; lebarnya mengikuti teks
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func():
		fps_label.visible = hud_edit or ((Sfx.opt.meter or Sfx.opt.fps) and (hud_cfg("fps")[3] if playing else (menu_edit or _menu_cfg("info")[3])))
		if fps_label.visible:
			var text := "FPS %d  ·  %s" % [Engine.get_frames_per_second(), net_label() + " " + Meta.ping_level(ping) if mabar.in_room() else Meta.frame_level(Engine.get_frames_per_second())]
			if Sfx.opt.fps:
				text += "  ·  RAM %d MB  ·  GRAFIS %d MB  ·  MUSUH %d" % [memory_mb(),
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, game.s.enemies.size() if game else 0]
			fps_label.text = text
			if playing or hud_edit:  # teks memanjang: dijepit lagi ke dalam layar
				_place_meter(false)
			if not playing and not menu_edit and not Sfx.opt.menu.has("info") and menu_groups.has("versi"):
				_place_meter(true)
		_migration_note()
		# lewat 00:00 saat di menu: hadiah dan saran hari baru langsung tampil
		if not playing and not overlay and not menu_edit and menu_day > 0 and menu_day != Screens.day():
			show_menu()
		# HP kewalahan: turunkan grafis sendiri
		slow = slow + 0.5 if playing and not overlay and Engine.get_frames_per_second() < Sfx.fps_floor(Sfx.fps_cap(Sfx.opt)) else 0.0
		if slow >= 4.0 and Sfx.opt.gfx == 0 and Sfx.opt.step < Sfx.SCALES.size() - 1:
			slow = 0.0  # tingkat berikutnya dinilai dari awal
			Sfx.set_opt("step", Sfx.opt.step + 1)
			Sfx.set_opt("lite", Sfx.opt.step >= 2)
			_graphics()
			_toast("GRAFIS diturunkan agar tetap lancar"))
	add_child(timer)


var migrate_label: Label
var migrate_from := 0


# Host Wi-Fi hilang: keterangan menenangkan dengan hitungan detik selama mencari penggantinya.
func _migration_note() -> void:
	if not is_instance_valid(mabar) or not mabar.migrating:
		if is_instance_valid(migrate_label):
			migrate_label.get_parent().queue_free()
		migrate_label = null
		return
	if not is_instance_valid(migrate_label):
		var layer := CanvasLayer.new()
		layer.layer = 15
		add_child(layer)
		migrate_label = _label(layer, "", 24, true, GOLD)
		migrate_label.add_theme_constant_override("outline_size", 12)
		migrate_label.add_theme_color_override("font_outline_color", Color.BLACK)
		migrate_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		migrate_label.offset_top = 120
		migrate_label.offset_bottom = 160
		migrate_from = Time.get_ticks_msec()
	migrate_label.text = "Menghubungkan ke host baru... %d dtk" % ((Time.get_ticks_msec() - migrate_from) / 1000)


# Jeda jaringan. Tamu mabar Wi-Fi: ke host. Selain itu: waktu menyambung ke 1.1.1.1 (tanpa mengirim data).
func net_label() -> String:
	return "Online" if mabar.net.backend == "online" else "Wi-Fi"


func _ping() -> void:
	var now := Time.get_ticks_msec()
	if mabar.net.backend == "lan" and not mabar.net.hosting and mabar.in_room():
		var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if peer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			ping = int(peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
		return
	if probe:
		probe.poll()
		var state := probe.get_status()
		if state == StreamPeerTCP.STATUS_CONNECTED:
			ping = now - probe_at
		elif state == StreamPeerTCP.STATUS_ERROR or now - probe_at > 3000:
			ping = -1
		else:
			return
		probe.disconnect_from_host()
		probe = null
	elif now - probe_at > 5000:
		probe_at = now
		probe = StreamPeerTCP.new()
		if probe.connect_to_host("1.1.1.1", 443) != OK:
			probe = null
			ping = -1


func _graphics() -> void:
	var lite: bool = Sfx.low()
	var normal: bool = Sfx.opt.gfx == 2  # Normal: ada bayangan, tanpa pendar, resolusi 3D 85%
	Engine.max_fps = Sfx.fps_cap(Sfx.opt)
	world.sky_mode = Sfx.opt.sky
	world.shake_on = Sfx.opt.shake
	# Tiap irisan bayangan menggambar ulang seluruh adegan: Tinggi 2 irisan (dulu 4, 3/4 segitiga hanya bayangan), lainnya 1.
	world.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Sfx.opt.gfx == 3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	world.sun.directional_shadow_max_distance = 45.0 if Sfx.opt.gfx == 3 else 34.0
	world.sun.shadow_enabled = not lite
	world.leaves.emitting = not lite
	world.lite = lite or not Sfx.opt.weather
	if world.weather:
		world.weather.visible = not world.lite
	var step: int = Sfx.opt.step if Sfx.opt.gfx == 0 else 0
	world.environment.glow_enabled = not lite and not normal and step == 0
	var wanted: float = Sfx.SCALES[step] if step > 0 else (0.7 if lite else (0.85 if normal else 1.0))
	var tall: int = Sfx.AUTO_HEIGHTS[step] if Sfx.opt.gfx == 0 and not lite else Sfx.HEIGHTS["hemat" if lite else ("normal" if normal else "tinggi")]
	var window := DisplayServer.window_get_size()
	get_viewport().scaling_3d_scale = Sfx.scale_3d(wanted, tall, mini(window.x, window.y))
	get_viewport().mesh_lod_threshold = 4.0 if lite else 2.0  # yang jauh digambar lebih sederhana


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready() and not playing and profile.has("key"):
		Social.pull(self)  # perangkat lain mungkin sudah menyimpan lebih baru
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if not Pengingat.blocked():
			Pengingat.schedule(profile, Sfx.opt.notif)
		_refresh_reminder()
		check_link.call_deferred()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		Pengingat.schedule(profile, Sfx.opt.notif)  # aplikasi ke latar belakang: pasang jadwal terbaru
		if not playing:
			return
		keep()  # Android bisa mematikan aplikasi di latar belakang
		if not overlay:
			show_pause()


# Sekali: mundur satu langkah. Dua kali dalam 2 detik: tanya mau keluar.
func _back() -> void:
	var now := Time.get_ticks_msec()
	var twice := now - last_back < 2000
	last_back = now
	if crop_cancel.is_valid():  # layar pilih area foto bug: kembali = Batal
		crop_cancel.call()
	elif Update.is_open():
		Update.close()
	elif overlay and overlay.has_meta("tata"):
		_layout_done()
	elif overlay and overlay.has_meta("keluar"):  # kembali = "Tidak"
		_stay()
	elif twice and not (game and game.s.over):  # layar hasil jangan sampai tertimpa
		_ask_quit()
	elif overlay and overlay.has_meta("wajib"):  # harus dipilih dulu
		return
	elif overlay:
		if not popup_stack.is_empty() or playing or not (game and game.s.over):
			back_popup()
	elif playing:
		show_pause()
	elif game:
		show_menu()
	else:
		_toast("Tekan kembali sekali lagi untuk keluar")


func _ask_quit() -> void:
	touches.clear()
	stick = Vector2.ZERO
	get_tree().call_group("pesan", "queue_free")  # jangan menutupi tombol
	var v := popup("Keluar dari game?", 640, false)
	overlay.set_meta("keluar", true)
	if _unsaved():
		_label(v, "Sesi ini tidak bisa dilanjutkan; kemajuannya hilang.", 18, true, Color("fda4af"))
	elif playing:
		keep()
		_label(v, "Permainan bisa dilanjutkan dari menu MAIN.", 18, true, DIM)
	_button(v, "Ya, keluar", get_tree().quit, "x", "red")
	_button(v, "Tidak", _stay, "play", "main")


# Gua Rahasia, World Boss, dan Mabar hilang begitu ditinggalkan.
func _unsaved() -> bool:
	return playing and game != null and not game.s.over and (racing or live_run or mode in ["gua", "raya", "rantai", "api", "kilat"])


func _leave() -> void:
	if not _unsaved():
		show_menu()
		return
	var v := popup("Keluar dari sesi ini?", 640)
	_label(v, "Sesi ini tidak bisa dilanjutkan; kemajuannya hilang.", 20, true, Color("fda4af"))
	var choice := _footer()
	_button(choice, "Batal", back_popup, "play", "main")
	_button(choice, "Ya, ke menu", show_menu, "arrow-left", "red")


func _stay() -> void:
	close_popup()
	if playing:
		show_pause()  # jangan langsung lanjut, beri waktu bersiap


# ---------- permainan ----------

# how "tualang": level = nomor peta; carry = keadaan yang dibawa dari peta sebelumnya.
func start(level: int, how := "babak", carry := {}, seed_value := 0) -> void:
	close_popup()
	_log_session()
	save_wait = 3.0
	if team_run != "" and how != team_run:
		team_run = ""
	_live_end()
	live_run = live_mode and how in Game.LIVE_MODES and seed_value == 0 and team_run == "" and not carry.has("resume")
	if live_run:  # profil asli aman di real_profile; ronde ini bekerja di salinan
		real_profile = profile
		profile = profile.duplicate(true)
		live_stats = {"who": {}, "fx": {}}
		live_feed.clear()
		live_fx_on = true
	if team_run != "" and seed_value == 0:  # pindah zona / ruang dalam misi bersama
		seed_value = team_seed + 977 * int(carry.get("room", carry.get("zone", 0)))
	racing = (how in ["babak", "buru", "api"] and seed_value != 0) or team_run != ""
	online_run = racing and mabar.net.backend == "online"
	lifting = 0.0
	mode = how
	game = Game.new()
	look = profile.duplicate(true)
	if live_run:
		look.meal = ""  # bekal tidak terpakai di sesi LIVE
	if how == "latih":
		trial = carry
		look.char = carry.char
		look.weapon = carry.weapon
		look.meal = ""
		look.spar = carry.get("spar", false)
	elif carry.has("from"):
		look.meal = carry.meal
	elif carry.has("resume"):
		look.meal = ""  # bekal ikut dari simpanan, bekal baru jangan terbuang
	elif profile.meal != "" and not how in ["ajar", "desa"] and not ("polos" in mods and how in ["babak", "buru"]):
		profile.meal = ""
		save_profile()
	look.watch = bool(carry.get("watch", false))
	watching = false
	if how == "ekspedisi":
		look.zone = int(carry.get("zone", Meta.expedition(profile, level).zone))
		look.buff = bool(carry.get("buff", false))
	if how == "gua":
		look.room = int(carry.get("room", 0))
		look.gua_seed = int(carry.get("seed", randi()))
		look.gua_t = float(carry.get("t", 0.0))
		look.gaya = carry.get("gaya", [0, 0, 0])
		look.buffs = carry.get("buffs", [])
	look.now = int(Time.get_unix_time_from_system())
	look.mods = mods.filter(func(id): return how in Data.CHALLENGES[id].modes) if not (racing or live_run) else []
	look.coop = mabar.seats.size() if racing and mabar.coop else 0
	Meta.tasks(profile, Screens.today())
	game.setup(level, seed_value, look, how)
	game.s.live = live_run
	if racing:
		mabar.mine.area = _area()
	sim_tick = 0.0
	sim_quiet = 0.0
	lifts = 0
	deeds_built = 0
	if racing and mabar.shared_foes():  # musuh dipegang host
		game.s.sync = true
		game.s.puppet = not mabar.net.hosting
		if game.s.spectator and mabar.net.hosting:
			game.s.wave_wait = 4.0
	world.glide = 0.15 if racing and mabar.net.backend == "online" else 0.5
	if how == "tualang":
		map_id = level
		profile.adv.at = level
		if not level in profile.adv.seen:
			profile.adv.seen.append(level)
		save_profile()
	if how == "ekspedisi":
		exp_id = level
		var progress := Meta.expedition(profile, level)
		progress.zone = game.s.zone
		if not game.s.zone in progress.seen:
			progress.seen.append(game.s.zone)
		save_profile()
	menu_spin = false
	Sfx.boss_music(how == "raya")
	world.raid = how == "raya"
	world.set_hero(look.char, look.weapon)
	world.set_aura(Meta.worn(profile, "aura"))
	Meta.weekly(profile, Screens.week())
	sample = {"version": str(ProjectSettings.get_setting("application/config/version")),
		"gfx": "%s/%d" % [["otomatis", "hemat", "normal", "tinggi"][clampi(Sfx.opt.gfx, 0, 3)], Sfx.fps_cap(Sfx.opt)],
		"account": Meta.level_of(profile), "mode": how, "level": level, "frames": 0, "sum": 0.0, "low": INF, "ram": 0.0, "from": Time.get_ticks_msec()}
	world.set_theme(game.s.theme, game.s.half)
	world.reset()
	if carry.has("from"):
		game.s.hearts = clampi(carry.hearts, 1, game.s.max_hearts)
		game.s.rage = carry.rage
		var at := game.entry(carry.from)
		world.player.position = Vector3(at.x, 0, at.y)
	elif how in ["ekspedisi", "gua"]:
		var at := game.entry(-1)
		world.player.position = Vector3(at.x, 0, at.y)
	if how == "desa":
		world.show_desa()
		folk_near = ""
	world.sync(game.s)
	touches.clear()
	stick = Vector2.ZERO
	pending = {}
	playing = true
	_hud()
	if how == "gua":
		var room: Array = Data.GUA_ROOMS[game.s.gua.type]
		_toast("%s  ·  %s" % [room[0], room[1]])
	elif how == "ekspedisi":
		var zone: Dictionary = Data.EXPEDITIONS[level].zones[game.s.zone]
		_toast("%s  ·  %s" % [zone.name, zone.story])
	elif how == "tualang":
		_toast("%s  ·  %s" % [Data.MAPS[level].name, "sudah selesai" if game.s.puzzle.solved else Puzzle.HINTS[game.s.puzzle.type]])
	elif how == "buru":
		_toast("%s  ·  habisi anak buah, lalu bosnya" % Data.HUNTS[level].name)
	elif how == "jelajah":
		_toast("Bebas mencari. Tombol TOKO untuk belanja")
	elif how == "rantai":
		_toast("%s  ·  bos pertama datang" % Data.RUSH[level].name)
	elif how == "api":
		_toast("Tebang dan tambang, lalu bangun di tapak sekitar api")
	elif how == "kilat":
		_toast("%s  ·  %s" % [Data.KILAT[level][0], Data.KILAT[level][1]])
	elif how == "raya":
		_toast("%s  ·  3 menit, kurangi nyawanya sebanyak mungkin" % Data.raya_name(game.s.theme))
	elif how == "desa":
		_toast("Desa Rimba  ·  dekati warga untuk bicara")
	elif how == "latih":
		_toast("Latihan bos: HINDAR tepat saat diserang, lalu pukul titik lemahnya" if game.s.has("spar") else "Latihan 30 detik: coba serang, jurus, dan hindar")
	elif how == "ajar":
		_tutor_hint(0)
	else:
		_toast("Mode Bertahan" if how == "bertahan" else "Babak %d  ·  %s" % [level, Data.THEMES[game.s.theme].name])


# Masuk room saat lomba sedang berjalan: jadi penonton sekarang, atau ikut di ronde berikutnya.
func check_link() -> void:
	var room := Link.take()
	if not room.is_empty():
		open_link(room)


var pending_link := {}  # undangan yang menunggu nama diisi atau tutorial selesai


# Undangan Mabar dari tautan. Setiap langkah yang bisa membuang permainan ditanya dulu.
func open_link(room: Dictionary, asked := false) -> void:
	pending_link = room
	if room.t == "online" and Fire.HOST == "":
		pending_link = {}
		_toast("Versi ini tidak punya server online")
		return
	if str(room.v) != "" and Update.newer(room.v, Update.version()):
		_toast("Room dibuat dengan versi lebih baru (v%s): update dulu bila tidak tersambung" % room.v)
	if not asked and playing and game and not game.s.over:
		var tutor := mode == "ajar"
		var ask := popup("Undangan Mabar", 760, false)
		_label(ask, ("Kamu belum selesai tutorial. Masuk room %s sekarang?" if tutor else "Keluar dari permainan ini untuk masuk ke room %s?") % Link.title(room), 22)
		var row := _box(ask, false)
		_button(row, "Selesaikan tutorial dulu" if tutor else "Tetap main", func():
			if not tutor:
				pending_link = {}
			close_popup(), "arrow-left")
		var go := _button(row, "Masuk room sekarang", func():
			if tutor:
				profile.tutor = true
				save_profile()
			elif not racing:
				keep()
			show_menu()
			open_link(room, true), "play", "main")
		go.name = "Masuk"
		return
	if Sfx.opt.name == "":
		var who := popup("Isi nama dulu", 640, false)
		_label(who, "Temanmu perlu tahu siapa yang masuk. Sesudah ini langsung ke room %s." % Link.title(room), 20)
		var field := LineEdit.new()
		field.name = "Nama"
		field.max_length = 14
		field.placeholder_text = "Nama kamu"
		who.add_child(field)
		_button(who, "Simpan dan gabung", func():
			if field.text.strip_edges() == "":
				_toast("Isi namamu dulu")
				return
			Sfx.set_opt("name", field.text.strip_edges())
			Social.sync_profile(self)
			open_link(room, true), "play", "main")
		return
	pending_link = {}
	if playing:
		show_menu()
	Social.join_room(self, room)


func _late_popup(level: int, seed_value: int) -> void:
	if playing:
		return
	var v := popup("Lomba sedang berjalan", 760, false)
	var eye := TextureRect.new()
	eye.texture = load("res://icons/eye.svg")
	eye.custom_minimum_size = Vector2(0, 90)
	eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eye.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eye.modulate = Color("7dd3fc")
	v.add_child(eye)
	_label(v, "Pemain lain sedang bertanding. Mau menonton dulu, atau ikut bermain di ronde berikutnya?", 22)
	_button(v, "Jadi penonton", func(): _watch_start(level, seed_value), "eye", "main")
	_button(v, "Ikut ronde berikutnya", func():
		close_popup()
		Social.lobby(self), "play", "gold")


# Penonton: dunia yang sama (benih sama), kamera mengikuti satu pemain. Tidak ada musuh, tidak bisa bergerak.
func _watch_start(level: int, seed_value: int) -> void:
	mabar.set_watch(true)
	watching = true
	follow = ""
	start(level, mabar.how(), {"watch": true}, seed_value)
	watching = true  # start() mereset; dinyalakan lagi sesudah dunia dibuat
	world.player.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.add_to_group("tonton")
	add_child(layer)
	var bar := _box(layer, false, 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_top = -86
	bar.offset_bottom = -20
	bar.offset_left = -330
	bar.offset_right = 330
	var tag := TextureRect.new()
	tag.texture = load("res://icons/eye.svg")
	tag.custom_minimum_size = Vector2(52, 52)
	tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tag.modulate = Color("7dd3fc")
	bar.add_child(tag)
	_button(bar, "Pemain berikutnya", _watch_next, "arrow-left", "blue")
	_button(bar, "Keluar", func():
		mabar.set_watch(false)
		show_menu()
		Social.lobby(self), "x", "red")
	_toast("Mode penonton: kamu melihat teman bermain")


func _watch_next() -> void:
	var ids: Array = mabar.others().map(func(x): return x.id)
	if ids.is_empty():
		return
	follow = ids[(ids.find(follow) + 1) % ids.size()]
	Sfx.play("tap", 1.0, 1.3)


# Tiap frame saat menonton: ikuti pemain, gambar yang lain, dan keluar sendiri bila lomba selesai.
func _watch_step(delta: float) -> void:
	var list: Array = mabar.others()
	var target := {}
	for seat in list:
		if seat.id == follow:
			target = seat
	if target.is_empty() and not list.is_empty():
		target = list[0]
		follow = target.id
	if not target.is_empty():
		world.player.position = world.player.position.lerp(Vector3(target.x, 0, target.y), minf(delta * 6.0, 1.0))
	world.move(Vector2.ZERO, delta, 0.0)
	world.player.visible = false
	world.sync(game.s)
	world.sync_ghosts(list)
	_refresh_hud()
	if not mabar.live():
		watching = false
		Sfx.play("win")
		show_menu()
		Social.lobby(self)
		_toast("Lomba selesai")


func _race(seed_value: int, level: int) -> void:
	team_run = mabar.plan
	team_seed = seed_value
	var carry := {}
	if team_run == "gua":
		carry.seed = seed_value  # semua pemain masuk gua yang sama
	if team_run == "ekspedisi":
		level = clampi(level, 0, Data.EXPEDITIONS.size() - 1)
	start(level, mabar.how(), carry, seed_value)
	_toast("Misi bersama! Teman hanya terlihat di zona / ruang yang sama. Teman pingsan: dekati, tahan SERANG" if team_run != "" else "Jaga api bersama! Bahan dipakai berdua. Teman pingsan: dekati, tahan SERANG" if mabar.api else ("Kalahkan bos bersama! Teman pingsan: berdiri di dekatnya, tahan SERANG" if mabar.coop else "Lomba dimulai! Skor tertinggi menang"))


# Perbarui lobi atau papan hasil bila sedang tampil.
func _mabar_changed() -> void:
	if overlay and overlay.has_meta("lobi"):
		if overlay.get_meta("lobi") != Social.lobby_key(self):
			Social.lobby(self)
	elif overlay and overlay.has_meta("tim"):
		_team_fill(overlay.get_meta("tim"))
		if overlay.has_meta("juara"):
			overlay.get_meta("juara").text = _ranking_text()


# Papan kecil misi bersama: nyawa tiap teman dan apakah satu area dengan saya.
func _team_text() -> String:
	var lines: Array[String] = []
	for seat in mabar.others():
		lines.append("%s  ♥%d  %s" % [seat.name, seat.hearts, "di sini" if int(seat.get("area", -1)) == _area() else "area lain"])
	return "\n".join(lines)


func _ranking_text() -> String:
	var lines: Array[String] = []
	var list: Array = mabar.ranking()
	for i in list.size():
		lines.append("%d. %s  %d%s" % [i + 1, list[i].name, list[i].score, "" if list[i].done else "  (masih main)"])
	return "\n".join(lines)


# Jasa saya di sesi ini, dikirim ke teman: [membangunkan, pasang/upgrade Api, reaksi, kerusakan, pohon].
func _deeds() -> Array:
	var reactions := 0
	for n in (game.s.get("reaksi_cnt", {}) as Dictionary).values():
		reactions += int(n)
	return [lifts, deeds_built, reactions, int(game.s.get("total", 0.0)), int(game.s.felled)]


# Lencana jasa tiap pemain, plus tombol berteman. Disegarkan saat kabar teman masuk.
func _team_card(v: Node) -> void:
	var card := _card(v, CARD)
	card.add_theme_constant_override("separation", 6)
	card.name = "Tim"
	overlay.set_meta("tim", card)
	_team_fill(card)


func _team_fill(card: Node) -> void:
	for old in card.get_children():
		card.remove_child(old)
		old.queue_free()
	_label(card, "MVP Tim", 16, true, GOLD)
	var badges := Meta.mvp(mabar.seats.values().filter(func(x): return not x.watch))
	var i := 0
	for seat in mabar.seats.values().filter(func(x): return not x.watch):
		var row := _box(card, false, 8)
		var who: Label = _label(row, "%s  ·  %s" % [seat.name, badges[i]], 16, false, INK)
		who.autowrap_mode = TextServer.AUTOWRAP_OFF  # satu baris: kartu tim tidak membengkak
		who.clip_text = true
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if seat.code != profile.code and not Social.is_friend(self, seat.code):
			var add := _button(row, "+ Teman", Social.add_by_code.bind(self, seat.code), "user", "violet")
			add.size_flags_horizontal = Control.SIZE_SHRINK_END
			add.custom_minimum_size.y = 44
			add.add_theme_font_size_override("font_size", 15)
		i += 1


# Masukkan isi kantong perjalanan ke gudang (sekali saja).
func _bank_trip() -> void:
	if game and mode in ["tualang", "jelajah", "ekspedisi", "gua"]:
		Meta.bank(profile, game.s, 0, Screens.today())
		for k in game.s.bag:
			game.s.bag[k] = 0
		game.s.kills = 0
		game.s.bosses = 0
		game.s.mastered = game.s.felled  # musuh dan bos sudah di-nol-kan, pohon tidak
		save_profile()
		keep()  # kantong sudah masuk gudang, simpanan lanjutan ikut diperbarui


# Status zona (teka-teki, misi NPC, ruang rahasia) disimpan ke profil supaya tidak hilang saat pindah zona.
func _zone_save() -> void:
	if mode != "ekspedisi" or not game:
		return
	var st := Meta.zone_state(profile, exp_id, game.s.zone)
	if game.s.has("puzzle"):
		st.solved = game.s.puzzle.solved
	if game.s.has("npc"):
		st.quest = {"state": game.s.npc.state, "got": game.s.npc.got}
	if game.s.secret:
		st.secret = true
	save_profile()


func _travel_zone(to: int) -> void:
	_zone_save()
	var carry := {"from": game.s.zone, "zone": to, "hearts": game.s.hearts, "rage": game.s.rage, "meal": game.s.meal, "buff": game.s.buff}
	_bank_trip()
	Sfx.play("power", 1.0, 1.4)
	start(exp_id, "ekspedisi", carry)
	_flash(Color(0.6, 0.8, 1.0, 0.9))


func _gua_enter(next: Dictionary, diff: int) -> void:
	start(diff, "gua", next)
	_flash(Color(0.6, 0.8, 1.0, 0.9))


func _travel(to: int) -> void:
	if mode == "ekspedisi":
		_travel_zone(to)
		return
	if mode == "gua":  # ruang berikutnya
		var next := {"room": to, "seed": game.s.gua.seed, "t": game.s.gua.t + game.s.elapsed, "hearts": game.s.hearts, "rage": game.s.rage, "meal": game.s.meal, "from": to - 1}
		var diff: int = game.s.gua.diff
		next.buffs = game.s.gua.buffs.duplicate()
		next.gaya = [game.s.taken, game.s.perfects, game.s.fevers]  # peringkat dinilai dari seluruh gua
		_bank_trip()
		Sfx.play("power", 1.0, 1.4)
		if to >= 1 and to <= 3:  # sesudah ruang 1, 2, 3: pilih berkah dulu
			playing = false
			Screens.gua_buff(self, next, diff)
			return
		_gua_enter(next, diff)
		return
	var carry := {"from": map_id, "hearts": game.s.hearts, "rage": game.s.rage, "meal": game.s.meal}
	_bank_trip()
	Sfx.play("power", 1.0, 1.4)
	start(to, "tualang", carry)
	_flash(Color(0.6, 0.8, 1.0, 0.9))


# Toko keliling (mode Cari Sumber Daya): permainan berhenti selama popup terbuka.
func _field_shop() -> void:
	if not playing:
		return
	touches.clear()
	stick = Vector2.ZERO
	_bank_trip()
	Screens.shop(self)


func _solved() -> void:
	if not map_id in profile.adv.solved:
		profile.adv.solved.append(map_id)
	save_profile()
	Sfx.play("win")
	_flash(Color(0.4, 1.0, 0.6, 0.45))
	var done: bool = profile.adv.solved.size() >= Data.MAPS.size()
	_toast("PETUALANGAN TAMAT! Kamu juara rimba!" if done else "Terpecahkan! +%d koin, portal terbuka" % Data.MAP_REWARD)


# ---------- lanjutkan permainan yang terputus ----------

static func save_path(how: String) -> String:
	return "user://lanjut_%s.save" % how


func level_arg() -> int:
	match mode:
		"raya":
			return game.s.raya.tier
		"tualang":
			return map_id
		"ekspedisi":
			return exp_id
		"gua":
			return game.s.gua.diff
		"buru":
			return game.s.hunt.map
		"jelajah":
			return game.s.theme
		"rantai":
			return game.s.rush.v
		"kilat":
			return game.s.kilat.kind
	return game.s.level


func keep() -> void:
	if not game or not playing or racing or live_run or game.s.over or mode in ["latih", "ajar", "gua", "desa", "raya", "rantai", "api", "kilat"]:  # tidak bisa dilanjutkan
		return
	var f := FileAccess.open(save_path(mode), FileAccess.WRITE)
	if f:
		f.store_var({"v": Update.version(), "fmt": Game.SAVE_FMT, "arg": level_arg(), "at": world.pos2(), "yaw": world.yaw, "game": game.snapshot()})


# Kosong bila tidak ada, atau bentuk simpanannya sudah lama.
func saved(how: String) -> Dictionary:
	var f := FileAccess.open(save_path(how), FileAccess.READ)
	var data = f.get_var() if f else null
	if not data is Dictionary:
		return {}
	# simpanan tetap dipakai sesudah update selama bentuknya sama (lihat Game.SAVE_FMT)
	var fmt: int = data.get("fmt", 1 if str(data.get("v")).begins_with("5.") else 0)
	return data if fmt == Game.SAVE_FMT and data.get("game") is Dictionary else {}


func forget(how: String) -> void:
	if live_run:  # simpanan Mode Biasa tidak disentuh
		return
	DirAccess.remove_absolute(save_path(how))


# Kartu mode: tawarkan melanjutkan bila ada simpanan, kalau tidak langsung jalan.
func enter(how: String, fresh: Callable) -> void:
	if live_mode and how in Game.LIVE_MODES:  # sesi LIVE tidak bisa dilanjutkan dan tidak menyentuh simpanan
		fresh.call()
		return
	var data := saved(how)
	if data.is_empty():
		fresh.call()
		return
	var s: Dictionary = data.game.s
	var where := {"babak": "Babak %d" % s.level, "bertahan": "Bertahan %d detik" % int(s.elapsed),
		"tualang": Data.MAPS[data.arg if how == "tualang" else 0].name, "ekspedisi": Data.EXPEDITIONS[data.arg if how == "ekspedisi" else 0].name, "buru": Data.HUNTS[data.arg if how == "buru" else 0].name,
		"jelajah": Data.THEMES[s.theme].name}[how] as String
	var v := popup("Lanjutkan permainan?", 700)
	_label(v, "%s\nNyawa %d/%d  ·  skor %d%s" % [where, s.hearts, s.max_hearts, s.score, "  ·  sisa %d detik" % int(s.time) if how == "babak" else ""], 24)
	_button(v, "Lanjutkan", resume.bind(how), "play", "main")
	_button(v, "Mulai baru", func():
		forget(how)
		close_popup()
		fresh.call(), "refresh-cw")


func resume(how: String) -> void:
	var data := saved(how)
	if data.is_empty():
		return
	start(data.arg, how, {"resume": true})
	if not game.resume(data.game):
		forget(how)
		_toast("Simpanan lama tidak bisa dibuka, mulai baru")
		return
	game.apply_gear(profile)
	game.s.hearts = clampi(game.s.hearts, 1, game.s.max_hearts)
	world.reset()
	world.set_theme(game.s.theme, game.s.get("half", Vector2(Game.ARENA, Game.ARENA)))
	world.player.position = Vector3(data.at.x, 0, data.at.y)
	world.yaw = data.yaw
	game.s.safe = maxf(game.s.safe, 2.0)  # waktu bersiap
	world.sync(game.s)
	_toast("Permainan dilanjutkan")


func _announce_level() -> void:
	var lv := Meta.level_of(profile)
	var news := Meta.level_news(known_level, lv, game != null)  # selama di arena: tunggu sampai di menu
	if news != "":
		Sfx.play("win", 1.0, 1.3)
		Hias.celebrate(self, news, Color("a78bfa"))
		note("Naik ke level %d" % lv)
	if news != "" or known_level == 0:
		known_level = lv


func save_profile() -> void:
	if live_run:  # satu pintu: sesi LIVE tidak pernah menulis profil
		return
	_announce_level()
	Sfx.set_opt("profile", profile.duplicate(true))
	_sync_menu.call_deferred()


func _process(delta: float) -> void:
	if overlay and overlay.has_meta("kotak"):  # tiap frame: isi popup boleh berubah kapan saja, murah dihitung
		_fit_popup(overlay)
	_ping()
	if overlay and overlay.has_meta("hangus") and is_instance_valid(overlay.get_meta("hangus")) and mabar.expiry >= 0.0:
		overlay.get_meta("hangus").text = Social.expiry_text(mabar.expiry)
	if playing:
		_sample(delta)
		_listen(delta)
	inbox_wait -= delta
	if inbox_wait <= 0.0:
		inbox_wait = 60.0
		if not playing:
			Social.poll(self)
	var tense: bool = playing and game != null and (game.s.enemies.any(func(f): return f.kind == "bos") or (mode == "babak" and game.s.time <= 10.0))
	var fever: bool = playing and game != null and game.s.fever > 0.0 and Sfx.opt.shake
	Sfx.music.pitch_scale = 1.15 if fever else (1.12 if tense else 1.0)  # musik dipercepat saat genting
	save_wait -= delta
	if save_wait <= 0.0:
		save_wait = 3.0
		Lapor.mark("%s%s" % ["mode " + mode if playing else "layar", "" if not overlay else " (popup %s)" % last_popup], memory_mb())
		if memory_mb() > 1200 and not Sfx.low():  # pengaman: jangan sampai dimatikan Android
			Sfx.set_opt("gfx", 1)
			_graphics()
			_toast("Memori HP menipis: mode ringan dinyalakan")
		keep()
		_sync_menu()
	if menu_spin:
		world.yaw += delta * 0.15
		world.move(Vector2.ZERO, delta, 1.0)
	_share_foes(delta)
	if not playing or overlay or Update.is_open():
		return
	var input := stick
	if input == Vector2.ZERO:
		input = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if watching:
		_watch_step(delta)
		return
	var down: bool = game.s.down > 0.0
	world.move(input, delta, 0.0 if game.s.stuck > 0.0 or down else game.move_speed())
	if Input.is_physical_key_pressed(KEY_SPACE):
		_jump()
	cooldown -= delta
	if Input.is_physical_key_pressed(KEY_Q):
		_skill()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_dash()
	var attacking: bool = Input.is_physical_key_pressed(KEY_E) or "chop" in touches.values()
	if cooldown <= 0.0 and attacking and not down:
		_swing()  # tahan tombol = menebang terus
	_aim(delta, attacking and input == Vector2.ZERO)
	if not pending.is_empty():
		pending.wait -= delta
		if pending.wait <= 0.0:
			_react(game.apply(pending.action))
			pending = {}
	if live_run and live_fx_on and not game.s.over:
		var gift: Dictionary = live.take(false) if live else {}
		if not gift.is_empty():
			_live_apply(gift)
	_react(game.apply({"t": "tick", "dt": delta, "at": world.pos2(), "air": world.airborne()}))
	_puzzle_near()
	if mode == "desa":
		_folk_near()
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, game.s.over, game.s.dealt, _deeds())
		if mabar.coop:
			_coop(delta, attacking)
	world.sync(game.s)
	world.sync_ghosts(_here(mabar.others()) if racing else [])
	_refresh_hud()


# Musuh didahulukan; kalau tidak ada yang dekat, benda teka-teki, lalu pohon / batu terdekat.
# Mengembalikan [aksi, benda]; kosong bila tidak ada yang terjangkau.
func _target() -> Array:
	var at := world.pos2()
	var target := {}
	var kind := ""
	var pieces: Array = []
	if game.s.has("puzzle") and not game.s.puzzle.solved:
		pieces = game.s.puzzle.objects
	var tongs: Array = game.s.props.filter(func(p): return p.kind == "tong" and p.fuse < 0.0)
	for group in [[["attack", game.s.enemies], ["attack", tongs]], [["use", pieces]], [["chop", game.s.trees], ["mine", game.s.ores]]]:
		for list in group:
			for x in list[1]:
				if at.distance_to(x.pos) <= game.s.reach and (target.is_empty() or at.distance_to(x.pos) < at.distance_to(target.pos)):
					target = x
					kind = list[0]
		if not target.is_empty():
			return [kind, target]
	return []


# Cincin di sasaran (merah musuh, kuning pohon/batu, biru teka-teki), dan bantu kamera saat menyerang diam.
func _aim(delta: float, steady: bool) -> void:
	var found := _target()
	if found.is_empty():
		world.aim(Vector2.ZERO, 0.0, Color.WHITE)
		return
	var kind: String = found[0]
	var target: Dictionary = found[1]
	world.aim(target.pos, 0.9 if kind in ["attack", "use"] else Game.solid_radius(target) + 0.15,
		Color("ef4444") if kind == "attack" else (Color("38bdf8") if kind == "use" else Color("fbbf24")))
	if Sfx.opt.assist and steady and kind == "attack" and not "cam" in touches.values():
		var d: Vector2 = target.pos - world.pos2()
		if d.length() > 0.5:
			world.yaw = lerp_angle(world.yaw, atan2(-d.x, -d.y), minf(delta * 1.6, 1.0))


# Nomor zona / ruang tempat saya berada (misi bersama): teman hanya terlihat dan dihitung bila satu area.
func _area() -> int:
	if mode == "ekspedisi":
		return int(game.s.zone)
	if mode == "gua":
		return int(game.s.gua.room)
	return -1


func _here(list: Array) -> Array:
	return list if team_run == "" else list.filter(func(seat): return int(seat.get("area", -1)) == _area())


# Co-op: bos dihitung bersama, teman pingsan bisa dibangunkan.
func _coop(delta: float, holding: bool) -> void:
	var everyone: Array = mabar.others()
	var allies: Array = _here(everyone)
	var dmg := 0.0
	var near := {}
	for seat in allies:
		dmg += seat.dmg
		if seat.hearts <= 0 and world.pos2().distance_to(Vector2(seat.x, seat.y)) < 2.5:
			near = seat
	_react(game.apply({"t": "allies", "dmg": dmg, "at": world.pos2()}))
	lifting = lifting + delta if holding and not near.is_empty() and game.s.down <= 0.0 else 0.0
	if lifting >= 3.0:
		lifting = -2.0  # jeda supaya tidak terkirim berulang
		mabar.lift(near.id)
		lifts += 1
		_toast("%s dibangunkan!" % near.name)
	if game.s.down > 0.0 and not everyone.is_empty() and everyone.all(func(x): return x.hearts <= 0):
		_react(game.apply({"t": "wipe"}))


func _dash() -> void:
	var events := game.apply({"t": "dash", "at": world.pos2()})
	if events.is_empty():
		return
	world.dash(stick)
	Sfx.play("hindar", 0.8)
	Sfx.vibrate(20)
	_count("dash")
	_react(events)


# Hitungan misi harian (latihan tidak dihitung).
const TELEMETRY_FILE := "user://telemetri.json"
var sample := {}  # sesi main yang sedang diukur
var sample_wait := 0.0


# Sekali per detik selama bermain.
func _sample(delta: float) -> void:
	sample_wait -= delta
	if sample.is_empty() or sample_wait > 0.0 or not game:
		return
	sample_wait = 1.0
	if Time.get_ticks_msec() - sample.from > 3000:  # detik awal masih memuat
		var fps := Engine.get_frames_per_second()
		sample.frames += 1
		sample.sum += fps
		sample.low = minf(sample.low, fps)
	sample.ram = maxf(sample.ram, float(memory_mb()))


# Simpan ringkasan sesi di HP (50 terakhir). Tidak pernah dikirim sendiri.
func _log_session() -> void:
	if not sample.is_empty() and game and game.s.elapsed >= 1.0:
		var rows := telemetry_rows()
		rows.append(Meta.telemetry_row(sample, game.s))
		var file := FileAccess.open(TELEMETRY_FILE, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(rows.slice(-50)))
	sample = {}


func telemetry_rows() -> Array:
	var rows = JSON.parse_string(FileAccess.get_file_as_string(TELEMETRY_FILE)) if FileAccess.file_exists(TELEMETRY_FILE) else null
	return rows if rows is Array else []


func copy_telemetry(as_csv: bool) -> void:
	_log_session()
	var rows := telemetry_rows()
	if rows.is_empty():
		_toast("Belum ada data: mainkan satu sesi dulu")
		return
	DisplayServer.clipboard_set(Meta.telemetry_csv(rows) if as_csv else JSON.stringify(Meta.tidy(rows), "  "))
	_toast("%d sesi disalin. Tempel di catatan atau chat." % rows.size())


func _count(stat: String) -> void:
	if mode != "latih":
		Meta.count(profile, stat)


# Meronta saat kaki dibekukan lawan.
func _struggle() -> void:
	if game.s.stuck > 0.0 and not game.apply({"t": "struggle"}).is_empty():
		Sfx.play("hit", 0.5, 1.8)


# Musuh bersama: host menjalankan dan menyiarkan, tamu mengirim pukulannya.
func _share_foes(delta: float) -> void:
	if not racing or not game or not game.s.sync:
		return
	var host: bool = not game.s.puppet
	if host:
		game.targets = mabar.others().filter(func(x): return x.hearts > 0 and not x.done).map(func(x): return Vector2(x.x, x.y))
		# saya menjeda, pingsan, atau sudah selesai: musuh tetap jalan untuk yang lain
		if mabar.live() and (not playing or overlay or Update.is_open() or game.s.over or game.s.down > 0.0):
			game.host_foes(delta, world.pos2())
			if game:
				world.sync(game.s)
	else:
		sim_quiet = 0.0 if mabar.migrating else sim_quiet + delta
		if sim_quiet > (10.0 if mabar.net.backend == "online" else 3.0) and playing and (mabar.live_now or not mabar.busy()):  # host diam atau hilang: musuh dijalankan sendiri
			game.s.sync = false
			game.s.puppet = false
			game.outbox.clear()
			game.s.enemies.clear()
			_toast("Host tidak mengirim kabar: MUSUH dijalankan sendiri")
			return
	sim_tick += delta
	var every := 0.1
	if mabar.net.backend == "online":  # internet: lebih jarang, dan tamu menunggu antrean kosong
		every = 0.35
		if not host and mabar.net.writer and mabar.net.writer.queue.size() >= 3:
			return
	if sim_tick < every or (not host and game.outbox.is_empty()):
		return
	sim_tick = 0.0
	var msg := {"ev": game.outbox.duplicate()}
	game.outbox.clear()
	if host:
		msg.foes = game.foes_packet()
		if game.s.mode == "buru":
			msg.hunt = [game.s.hunt.wave, game.s.hunt.boss, game.s.hunt.won]
		if game.s.mode == "api":
			msg.fire = game.fire_packet()
			msg.supply = game.supply_packet()
	mabar.send_sim(msg)


func _sim(from: String, msg: Dictionary) -> void:
	if not racing or not game or not game.s.sync:
		return
	sim_quiet = 0.0
	var events: Array = game.net_apply(msg, from, mabar.net.id, world.pos2(), world.airborne())
	if playing:
		_react(events)


# Desa: mendekati warga membuka obrolannya, sekali sampai menjauh lagi.
var folk_near := ""


var chatter := 3.0


func _folk_near() -> void:
	chatter -= get_process_delta_time()
	if chatter <= 0.0:
		chatter = 4.0
		var talker: Dictionary = Data.DESA[randi() % Data.DESA.size()]
		var node: Node = world.get_node_or_null("desa/" + talker.id)
		if node and not overlay:
			world.chat_bubble(node, Data.BALON[talker.id].pick_random())
	for who in Data.DESA:
		var away: float = world.pos2().distance_to(who.pos)
		if away < 2.2 and folk_near != who.id and not overlay:
			folk_near = who.id
			Screens.folk(self, who)
		elif away > 3.2 and folk_near == who.id:
			folk_near = ""


# Mendekati papan petunjuk atau benda teka-teki: info teka-teki terbuka sendiri (sekali per jenis per sesi).
func _puzzle_near() -> void:
	var active: bool = game.s.has("puzzle") and not game.s.puzzle.solved and mode != "ajar"
	if is_instance_valid(puzzle_btn):  # tombol INFO hanya di dekat papan petunjuk
		puzzle_btn.visible = active and world.pos2().distance_to(SIGN_AT) < 2.6
	if not active:
		return
	var type: String = game.s.puzzle.type
	if info_seen.has(type) or overlay or game.s.elapsed < 2.0:
		return
	var at := world.pos2()
	var near := at.distance_to(SIGN_AT) < 2.2  # papan petunjuk
	for o in game.s.puzzle.objects:
		near = near or at.distance_to(o.pos) < 2.6
	if near:
		info_seen[type] = true
		Screens.puzzle_info(self, type)


# Mabar: combo x5 atau jurus mengirim gangguan ke lawan teratas (paling cepat tiap 8 detik).
func _send_sabotage() -> void:
	if racing and not mabar.coop and Time.get_ticks_msec() - sabotage_at > 8000:
		sabotage_at = Time.get_ticks_msec()
		var who: String = mabar.sabotage()
		if who != "":
			_toast("Gangguan dikirim ke %s!" % who)


func _sabotaged(kind: String) -> void:
	if playing and racing:
		_react(game.apply({"t": "sabotage", "kind": kind, "at": world.pos2()}))


func _trader(roll: int) -> void:
	touches.clear()
	stick = Vector2.ZERO
	var deal := Meta.deal(profile, roll)
	var v := popup("Pedagang Misterius", 640)
	_label(v, "Barang hari ini, setengah harga:", 20, true, DIM)
	_label(v, "%s\n%d koin  (koinmu %d)" % [deal.label, deal.price, profile.coins], 28, true, GOLD)
	var buy := _button(v, "Beli", func():
		if not Meta.take_deal(profile, deal):
			return
		Sfx.play("win")
		save_profile()
		close_popup()
		if deal.has("supply"):
			_react(game.use_supply(deal.supply))
		else:
			game.apply_gear(profile)
		game.s.trader = {}, "cart", "gold")
	buy.disabled = profile.coins < deal.price
	_button(v, "Tidak, terima kasih", close_popup, "x")


func _swing() -> void:
	var at := world.pos2()
	var found := _target()
	var kind: String = found[0] if found.size() else ""
	var target: Dictionary = found[1] if found.size() else {}
	cooldown = game.s.wait
	var heavy: bool = kind == "attack" and game.next_heavy()
	var sound := Sfx.swing_name(Data.CHARS[look.char], Data.WEAPONS[Meta.usable(look.char, look.weapon)].kind)
	Sfx.play(sound, 1.0 if heavy else 0.7, 0.65 if heavy else 1.0)
	world.heavy_swing = heavy
	if target.is_empty():
		world.swing(at + Vector2(sin(world.player.rotation.y), cos(world.player.rotation.y)))
		return
	world.swing(target.pos)
	if game.s.reach > 3.5:  # serangan jarak jauh: tampakkan tembakannya
		world.tracer(target.pos, Color("fbbf24") if game.s.golden > 0.0 else Color(game.s.tracer))
	pending = {"action": {"t": kind, "id": target.id, "at": at}, "wait": minf(0.18, game.s.wait * 0.5)}


func _skill() -> void:
	if game.s.rage < Game.RAGE:
		return
	var special: bool = game.s.jurus != "putar"
	var radius := 9.0 if game.s.jurus in Game.WIDE_SKILLS else Game.SKILL_REACH
	var at := world.pos2()
	var hit: Array = game.s.enemies.filter(func(f): return at.distance_to(f.pos) <= radius).map(func(f): return f.pos)
	world.spin(Color(game.s.tracer) if special else Color("fbbf24"), radius, game.s.jurus, hit)
	_banner(Meta.jurus_name(look) + "!", Color(game.s.tracer) if special else GOLD)
	_count("jurus")
	_send_sabotage()
	Sfx.play("jurus_" + game.s.jurus)
	cooldown = 0.8
	pending = {}
	_react(game.apply({"t": "skill", "at": at}))


var heard := {}  # keadaan sebelumnya: jurus penuh, beku, di udara, detak
var beat_in := 0.0


func _listen(delta: float) -> void:
	if not game or not world:
		return
	var full: bool = game.s.rage >= Game.RAGE
	var stuck: bool = game.s.stuck > 0.0
	var air: bool = world.height > 0.0
	if full and not heard.get("full", true):
		Sfx.play("jurus_penuh")
	if not stuck and heard.get("stuck", false):
		Sfx.play("cair")
	if not air and heard.get("air", false):
		Sfx.play("mendarat", 0.7)
	heard = {"full": full, "stuck": stuck, "air": air}
	beat_in -= delta
	if beat_in <= 0.0 and game.s.hearts > 0 and game.s.hearts <= 2 and not mode in ["desa", "latih", "ajar"]:
		beat_in = 1.0
		Sfx.play("jantung", 0.8)


# Nama jurus melintas besar di tengah layar.
func _banner(text: String, color: Color) -> void:
	var l := _label(root, text.to_upper(), 46, true, color)
	l.add_theme_constant_override("outline_size", 14)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 215
	l.pivot_offset = Vector2(root.size.x / 2, 30)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# Berhenti sekejap saat pukulan telak, supaya terasa berbobot.
func _hit_stop(seconds: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _jump() -> void:
	if game.s.stuck <= 0.0 and world.jump():
		Sfx.play("jump", 0.5)


func _react(events: Array) -> void:
	for ev in events:
		if ev.e == "portal":  # pindah peta: kejadian lain dari peta lama diabaikan
			_travel(ev.to)
			return
		if ev.has("dmg"):
			if ev.e == "hurt":
				world.damage_text(world.pos2(), "-%d ♥" % ev.dmg, Color("ef4444"))
			else:
				if ev.get("weak", false):  # titik lemah: angka emas besar, percikan, hentakan singkat
					world.popup_text(ev.pos, "-%d  2x!" % Data.num(ev.dmg), Color("ffd66b"), 3.4, 72)
					world.burst(ev.pos, Color("ffd66b"), 20)
					Sfx.play("lemah")
					_hit_stop(0.04)
				else:
					world.damage_text(ev.pos, "-%d" % Data.num(ev.dmg), Color.WHITE)
		if ev.get("es", false) or (ev.e == "reaksi" and ev.mine):
			_count("reaksi")
		if ev.get("es", false):
			Sfx.play("tahan", 1.0, 1.6)
			world.popup_text(ev.pos, "PECAH!", Color("a5f3fc"), 3.6, 64)
			world.burst(ev.pos, Color("a5f3fc"), 24)
		match ev.e:
			"use":
				Sfx.play("tap", 1.0, 0.8 + ev.id * 0.12)
				Sfx.vibrate(30)
			"wrong":
				Sfx.play("lose", 0.7)
				_toast("Salah urutan, ulangi dari awal")
			"key":
				Sfx.play("power", 1.0, 1.5)
				world.popup_text(ev.pos, "KUNCI %d/3" % ev.count, Color("fde047"))
			"solved":
				if mode == "ekspedisi":
					_zone_save()
					Sfx.play("win")
					_flash(Color(0.4, 1.0, 0.6, 0.45))
					_toast("Terpecahkan! +%d koin, gerbang terbuka" % Data.MAP_REWARD)
				else:
					_solved()
			"camp":
				Sfx.play("power", 1.0, 1.2)
				_flash(Color(1.0, 0.7, 0.3, 0.35))
				world.popup_text(ev.pos, "+%d NYAWA" % Data.CAMP_HEAL, Color("fb7185"))
				var progress := Meta.expedition(profile, exp_id)
				progress.ckpt = game.s.zone
				save_profile()
				_toast("Api unggun hangat. Titik simpan tersimpan di sini")
			"npc":
				Sfx.play("tap", 0.8, 1.4)
				Screens.npc(self)
			"quest":
				_zone_save()
				if ev.state == 2:
					Sfx.play("win")
					_toast("Misi selesai! +%d koin%s%s" % [int(ev.reward.get("coins", 0)), "  ·  peti muncul" if ev.reward.get("chest", 0) > 0 else "", "  ·  serangan +20%" if ev.reward.get("buff", false) else ""])
				elif ev.has("ready"):
					_toast("Belum cukup. Selesaikan dulu permintaannya")
				else:
					Sfx.play("tap", 1.0, 1.4)
					_toast("Misi diterima")
			"chop":
				Sfx.play("chop", 1.0, randf_range(0.9, 1.15))
				Sfx.vibrate(20)
				world.hit_solid(ev.id, Color("b7793f"))
			"fall":
				Sfx.play("fall", 0.8)
				if ev.combo > 1:
					Sfx.play("combo", 0.8, 0.9 + ev.combo * 0.12)
				Sfx.vibrate(45)
				world.topple(ev.id, ev.points, ev.combo, ev.wood)
				_count("fall")
				if ev.full:
					_bag_full()
				if ev.combo == Game.COMBO_MAX:
					_send_sabotage()
			"item":
				Sfx.play("barang_" + (ev.type if ev.type in ["kapak", "bom"] else "lain"))
				world.popup_text(world.pos2(), Meta.gold_name(look) if ev.type == "kapak" else Data.ITEMS[ev.type][1], Data.ITEMS[ev.type][0].lightened(0.3))
				if ev.type == "bom":
					world.ring(world.pos2(), 12.0, Color("f97316"))
					world.shake = 0.9
					_flash(Color(1.0, 0.6, 0.2, 0.5))
			"mine":
				Sfx.play("tambang")
				world.hit_solid(ev.id, Color("e5e7eb"))
			"ore":
				Sfx.play("power", 0.8, 1.3)
				world.burst(ev.pos, Color(Data.ORES[ev.type].color), 34)
				if ev.secret:
					_zone_save()
				var got: String = "Peti terbuka!" if ev.type == "peti" else "+%d %s" % [ev.amount, {"emas": "emas", "batu_bara": "batu bara", "kristal": "kristal", "retak": "kristal (ruang rahasia!)"}[ev.type]]
				_count("ore")
				world.popup_text(ev.pos, got, Color("fde68a"))
				if mode == "jelajah":  # sisa tambang diingat
					Meta.remember_mine(profile, game.s, int(Time.get_unix_time_from_system()))
					save_profile()
			"need_pickaxe":
				Sfx.play("lose", 0.5)
				_toast("Butuh Pickaxe! Beli di Toko.")
			"coin":
				Sfx.play("koin", 0.7)
			"chest":
				Sfx.play("peti")
				_toast("Peti harta muncul!")
			"shoot":
				Sfx.play("tembak", 0.7)
			"blink":
				Sfx.play("kedip", 0.7)
				world.burst(ev.pos, Color("c4b5fd"), 20)
			"hit":
				Sfx.play("hit")
				Sfx.vibrate(250)
				world.popup_text(world.pos2(), "-5 DETIK", Color("ff6b6b"))
			"log":
				Sfx.play("awas", 0.8)
				_toast("Awas batang! Lompati.")
			"spawn":
				Sfx.play("muncul", 0.6)
				for f in game.s.enemies:
					if f.id == ev.id:
						world.burst(f.pos, Color("8b6b4a"), 20, 0.1)
			"strike":
				Sfx.play("hentak" if ev.kind == "golem" else "swing_kapak", 1.0 if ev.kind == "golem" else 0.5)
				world.strike(ev.pos, ev.to, ev.kind == "bos")
			"windup":
				Sfx.play("awas", 0.6)
			"rage":
				Sfx.play("mengamuk")
				Sfx.vibrate(350)
				_toast("BOS MENGAMUK!")
				_flash(Color(0.8, 0.05, 0.02, 0.45))
			"gone_foe":  # ditumbangkan pemain lain
				world.kill(ev.id, ev.pos, 0, 0, false)
			"foe_hit":
				var struck: Array = game.s.enemies.filter(func(f): return f.id == ev.id)
				Sfx.play(Sfx.hit_name(struck[0].kind if struck.size() else "kroco"))
				Sfx.vibrate(30)
				world.foe_hit(ev.id)
				if ev.get("tangkis", false):
					Sfx.play("tahan", 0.8)
					world.popup_text(ev.pos, "TANGKIS!", Color("93c5fd"), 3.0, 52)
				if ev.get("pecah", false):
					Sfx.play("tahan", 1.0, 0.6)
					world.popup_text(ev.pos, "PERISAI PECAH!", Color("fde047"), 3.4, 52)
					world.burst(ev.pos, Color("93c5fd"), 24)
				if ev.get("sapu", false):
					_sweep_hit()
			"tabib":
				Sfx.play("pulih", 0.6, 0.8)
				world.beam(ev.from, ev.to)
			"kutuk":
				Sfx.play("lose", 0.8, 0.8)
				world.ring(ev.pos, 5.0, Color("c084fc"))
				_toast("PETI TERKUTUK!  Kalahkan ketiganya dalam %d detik" % int(Data.CURSE_TIME))
			"kutuk_menang":
				Sfx.play("win")
				world.burst(ev.pos, Color("fde047"), 40)
				_toast("Kutukan patah!  Koin, kristal, dan mungkin Senjata Emas")
			"kutuk_gagal":
				Sfx.play("hilang", 0.7)
				_toast("Waktu habis: hadiah kutukan hilang")
			"pohon_kuno":
				Sfx.play("power", 0.8, 0.7)
				_toast("Pohon Kuno tumbuh: kayu banyak dan satu barang")
			"peti_datang":
				_toast("Peti suplai jatuh di tepi arena!")
			"suplai":
				Sfx.play("koin")
				world.popup_text(world.pos2(), "+%d %s" % [ev.value, "kayu" if ev.kind == "peti_kayu" else "bara"], Color("86efac"), 3.0, 56)
			"kirim":
				Sfx.play("gelombang", 1.0, 1.2)
				world.popup_text(world.pos2(), "+%d kayu  +%d bara" % [ev.wood, ev.coal], Color("86efac"), 3.0, 56)
			"kill":
				Sfx.play("mati_bos" if ev.boss else "mati")
				Sfx.play("combo", 0.6, 0.9 + ev.combo * 0.12)
				Sfx.vibrate(200 if ev.boss else 60)
				world.kill(ev.id, ev.pos, ev.points, ev.combo, ev.boss)
				_count("kill")
				if ev.kind in ["tameng", "dukun"]:
					_count("taktis")
				if not mode in ["latih", "ajar"]:
					Meta.see(profile, ev.kind)
				if ev.boss:
					_count("boss")
				if ev.combo == Game.COMBO_MAX:
					_send_sabotage()
				_hit_stop(0.25 if ev.boss else (0.08 if ev.get("elite", false) else 0.05))
				if ev.boss:
					_toast("BOS TUMBANG!  Dapat taring")
			"hurt":
				Sfx.play("terluka")
				Sfx.vibrate(250)
				world.hurt()
				_flash(Color(0.9, 0.05, 0.05, 0.45))
			"skill":
				Sfx.play("power", 1.0, 0.7)
				Sfx.vibrate(150)
				_flash(Color(1.0, 0.85, 0.3, 0.4))
			"perfect":
				Sfx.play("gesit")
				world.popup_text(world.pos2(), "GESIT!", Color("5eead4"), 3.0, 70)
				_count("perfect")
			"full":
				Sfx.play("penuh")
				_bag_full()
			"block":
				Sfx.play("tahan")
				world.popup_text(world.pos2(), "DITAHAN!", Color("93c5fd"), 3.0, 60)
			"bird":
				Sfx.play("power", 0.8, 1.8)
				_toast("Kurir Burung datang 20 detik! Dekati untuk setor isi tas")
			"courier":
				_bank_trip()
				Sfx.play("win")
				world.popup_text(world.pos2(), "TERSETOR!", Color("bae6fd"), 3.0, 60)
			"bite":
				Sfx.play("hit", 0.6, 1.4)
				world.burst(ev.pos, Color("cbd5e1"), 8)
			"down":
				Sfx.play("lose")
				world.celebrate(false)
				_toast("Kamu pingsan! Tunggu teman membangunkanmu")
			"lift":
				Sfx.play("power")
				world.reset_pose()
				_toast("Kamu dibangunkan!")
			"step":
				_tutor_hint(ev.n)
			"regen":
				Sfx.play("pulih", 0.7)
				world.popup_text(world.pos2(), "+1 ♥", Color("fb7185"))
			"cast":
				Sfx.play("cast_" + ev.type)
				_toast({"terjang": "Bos mau menerjang!", "meteor": "Hujan meteor!", "gelombang": "Gelombang! Tekan LOMPAT", "duri": "Hentakan Bumi! HINDAR atau LOMPAT"}[ev.type])
			"steal":
				world.popup_text(ev.pos, "TAS DICURI! -%d" % ev.amount, Color("fbbf24"))
				Sfx.play("curi")
			"impact":
				Sfx.play("hentak")
				Sfx.vibrate(120)
				world.impact(ev.type, ev.spots)
			"event":
				Sfx.play("power", 1.0, 1.6)
				_toast({"pohon": "Pohon Emas muncul! 15 detik", "meteor": "Kristal Meteor jatuh! 15 detik", "pedagang": "Pedagang Misterius datang"}[ev.kind])
			"gone":
				Sfx.play("hilang", 0.7)
				world.burst(ev.pos, Color("fde047"), 24)
			"trader":
				Sfx.play("pedagang")
				_trader(ev.roll)
			"sabotage":
				Sfx.play("lose", 0.8, 1.3)
				_toast({"musuh": "Lawan mengirim MUSUH!", "kabut": "Kabut dari lawan!", "beku": "Kakimu beku! Ketuk SERANG atau LOMPAT"}[ev.kind])
			"live":
				Sfx.play("bintang", 1.0, 1.5)
			"demam":
				Sfx.play("power", 1.0, 1.6)
				Sfx.vibrate(200)
				_toast("DEMAM RIMBA!  Serangan, lari, dan tebang naik")
				_flash(Color(1.0, 0.8, 0.2, 0.45))
			"sumbu":
				Sfx.play("awas", 0.8, 1.6)
				world.ring(ev.pos, 3.5, Color("f97316"))
			"ledak":
				Sfx.play("barang_bom")
				world.burst(ev.pos, Color("f97316"), 46)
				world.ring(ev.pos, 3.5, Color("fde047"))
				world.shake = maxf(world.shake, 0.6)
				_hit_stop(0.07)
			"berkah":
				Sfx.play("win")
				playing = false
				touches.clear()
				stick = Vector2.ZERO
				Screens.rush_buff(self)
			"reaksi":
				if ev.kind == "uap":
					Sfx.play("desis")
					world.ring(ev.pos, Data.STEAM_R, Color("fed7aa"))
					world.burst(ev.pos, Color("fff7ed"), 28)
					world.burst(ev.pos, Color("fdba74"), 12)
					world.popup_text(ev.pos, "UAP!", Color("fed7aa"), 2.4, 64)
				else:
					Sfx.play("mati", 1.0, 0.6)
					world.ring(ev.pos, Data.BLAST_R, Color("fb923c"))
					world.burst(ev.pos, Color("f97316"), 30)
					world.popup_text(ev.pos, "MELEDAK!", Color("fb923c"), 1.6, 64)
				Sfx.vibrate(80)
			"kabar":
				var seat: Dictionary = mabar.seats.get(ev.by if ev.by != "" else mabar.host_id, {})
				var who: String = seat.get("name", "Teman")
				if ev.act == "bangun":
					_toast("%s bangun %s Lv %d" % [who, Data.FIRE_BUILD[game.s.fire.pads[ev.i].type][0], ev.lv])
				elif ev.act == "kirim":
					_toast("%s tekan Kirim Sekarang" % who)
				else:
					_toast("%s ambil peti %s" % [who, "kayu" if ev.kind == "peti_kayu" else "bara"])
			"panah":
				Sfx.play("tembak", 0.4, 1.3)
				world.arrow(ev.from, ev.to)
			"bangun":
				var pad: Dictionary = game.s.fire.pads[ev.i]
				Sfx.play("power", 1.0, 1.1)
				world.ring(pad.pos, 2.0, Color("4ade80"))
				world.popup_text(pad.pos, "%s Lv %d" % [Data.FIRE_BUILD[pad.type][0], pad.lv], Color("86efac"))
			"kurang":
				Sfx.play("lose", 0.5)
				_toast("Bahan sesi belum cukup. Tebang pohon dan tambang batu bara.")
			"bos_mini":
				Sfx.play("awas")
				_toast("BOS MINI datang dari utara: kalahkan untuk kayu, bara, dan api pulih")
			"gelombang_api":
				Sfx.play("gelombang")
				_toast("Gelombang %d datang dari empat arah" % ev.n)
			"weak":
				Sfx.play("power", 1.0, 1.8)
				_toast("TITIK LEMAH! Pukul sekarang")  # menggantikan pita jurus yang sudah lewat
			"phase":
				Sfx.play("fase")
				_toast("Fase %d: %s" % [ev.n, "lantai berduri menyala!" if ev.n == 2 else "anak buah datang!"])
				_flash(Color(0.8, 0.1, 0.2, 0.4))
			"wave":
				Sfx.play("gelombang")
				_toast("Gelombang %d dari %d" % [ev.n, Data.HUNT_WAVES])
			"boss":
				Sfx.play("lose", 1.0, 0.6)
				_toast("BOS DATANG!")
				_flash(Color(0.5, 0.1, 0.8, 0.45))
			"over":
				sample.end = ev
				_finish(ev.stars, ev.fainted)


# Pukulan ke-3: hentian sekejap dan angka emas sudah cukup terbaca tanpa tombol baru.
func _sweep_hit() -> void:
	Sfx.vibrate(70)
	_hit_stop(0.05)


func _bag_full() -> void:
	world.popup_text(world.pos2(), "TAS PENUH!", Color("fb923c"), 3.2, 66)
	_toast("Tas penuh! Jual di TOKO")


# ---------- tutorial ----------

func _tutor_hint(step: int) -> void:
	_toast(["Tahan SERANG di dekat pohon. Tebang 2 pohon.", "MUSUH datang! Serang keduanya.",
		"Bos! Saat lingkaran merah muncul, tekan HINDAR.", "Hebat! JURUS penuh, tekan sekarang."][step])


# Tombol yang sedang ditunjuk tutorial ("" = tidak ada).
func _tutor_key() -> String:
	return ["chop", "chop", "dash", "skill"][int(game.s.step)] if mode == "ajar" else ""


func _tutor_done(skipped := false) -> void:
	Engine.time_scale = 1.0
	profile.tutor = true
	if not skipped:
		Meta.gift_pos(profile, int(Time.get_unix_time_from_system()))
	save_profile()
	show_menu()
	if not pending_link.is_empty():
		open_link(pending_link)
		return
	if not skipped:
		var v := popup("Tutorial selesai!", 640)
		_label(v, "Hadiah: Pos Penebang Lv 1 gratis. Pos menghasilkan koin walau game ditutup.", 21)
		_button(v, "Lihat Markas", Screens.camp.bind(self), "hammer", "main")


func _flash(color: Color) -> void:
	if not is_instance_valid(flash) or not Sfx.opt.shake:
		return
	flash.color = color
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.4)


func _finish(stars: int, fainted: bool) -> void:
	playing = false
	touches.clear()
	pending = {}
	_log_session()
	if live_run:
		world.celebrate(stars > 0 or (mode == "bertahan" and not fainted))
		var done_run := game
		await get_tree().create_timer(1.3).timeout
		if game != done_run or playing:
			return
		_live_results(stars, fainted)
		return
	if mode == "ajar":
		world.celebrate(true)
		Sfx.play("win")
		await get_tree().create_timer(1.3).timeout
		_tutor_done()
		return
	if not racing:
		forget(mode)  # sudah selesai: tidak ada yang dilanjutkan
	save_profile()
	world.celebrate(stars > 0 or (mode in ["bertahan", "jelajah"] and not fainted))
	var finished := game
	await get_tree().create_timer(1.3).timeout  # beri waktu animasi menang/pingsan
	if game != finished or playing:
		return
	if fainted and not racing and not mode in ["rantai", "api", "kilat"] and not game.s.revived and (not Update.play_store() or profile.coins >= Data.REVIVE_COST):
		var v := popup("Kamu pingsan", 700, false)
		_label(v, "Hidup lagi? Koin: 3 nyawa (koinmu %d). Dukung: +1 hati." % profile.coins, 22)
		var choice := _footer()
		_button(choice, "Selesai", _results.bind(stars, fainted), "x")
		if profile.coins >= Data.REVIVE_COST:
			_button(choice, "Hidup lagi (%d koin)" % Data.REVIVE_COST, _revive, "refresh-cw", "gold")
		if not Update.play_store():
			_button(choice, "Dukung +1 Hati", Donasi.popup.bind(self, true), "heart")
		return
	_results(stars, fainted)


func _expedition_results() -> void:
	var progress := Meta.expedition(profile, exp_id)
	var ex: Dictionary = Data.EXPEDITIONS[exp_id]
	var cleared: bool = game.s.cleared
	_zone_save()
	var reward: int = int(ex.reward) / 4 if racing else int(ex.reward)  # bersama: seperempat, tidak membuka ekspedisi berikutnya
	if cleared:
		Meta.count(profile, "trip")
		profile.coins += reward
		if not racing:
			progress.done = true
			progress.zone = 0
			progress.ckpt = 0
		Sfx.play("win")
	var carried := "Dibawa pulang: %d koin, %d kayu, %d batu bara, %d emas, %d kristal" % [game.s.bag.coins, game.s.bag.wood, game.s.bag.coal, game.s.bag.gold, game.s.bag.kristal]
	_bank_trip()
	save_profile()
	var c := _result_box("Ekspedisi %s tamat!" % ex.name if cleared else "Kamu pingsan")
	if cleared:
		_label(c[1], "Hadiah tamat: %d koin. %s" % [reward, "Bersama: tidak membuka ekspedisi berikutnya." if racing else ("Ekspedisi berikutnya terbuka." if exp_id + 1 < Data.EXPEDITIONS.size() else "Semua ekspedisi selesai!")], 20, true, GOLD)
		_label(c[1], carried, 18, true, DIM)
	else:
		_label(c[1], "Kemajuan zona tetap tersimpan." if racing else "Coba lagi dari kemah terakhir (%s). Kemajuan zona tetap tersimpan." % ex.zones[progress.ckpt].name, 18)
	_stat_card(c)
	if racing:
		_team_finish(c)
		return
	var row := _footer()
	_button(row, "Menu", show_menu, "arrow-left")
	if cleared:
		_button(row, "Pilih ekspedisi", Screens.expeditions.bind(self), "flag", "main")
	else:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
		_button(row, "Coba lagi dari kemah", start.bind(exp_id, "ekspedisi", {"zone": progress.ckpt}), "refresh-cw", "main")


# Penutup layar hasil misi bersama: lencana tim, lalu kembali ke lobi.
func _team_finish(c: Array) -> void:
	mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, true, game.s.dealt, _deeds())
	_team_card(c[0])
	var row := _footer()
	_button(row, "Menu", show_menu, "arrow-left")
	_button(row, "Kembali ke lobi", func():
		show_menu()
		Social.lobby(self), "play", "main")


func _gua_results() -> void:
	var diff: int = game.s.gua.diff
	var cleared: bool = game.s.cleared
	var seconds := int(game.s.gua.t + game.s.elapsed)
	_bank_trip()
	var coins := 0
	if cleared and racing:  # bersama: seperempat koin, tanpa kristal, taring, atau rekor waktu
		coins = int(Data.GUA_COIN * Data.GUA_REWARD[diff]) / 4
		profile.coins += coins
	elif cleared:
		coins = Meta.gua_clear(profile, diff, seconds)
	if cleared:
		Meta.count(profile, "trip")
	save_profile()
	Sfx.play("win" if cleared else "lose")
	var c := _result_box("Gua Rahasia ditaklukkan!" if cleared else "Kamu pingsan")
	_label(c[1], ("Tingkat %s  ·  %d detik  ·  hadiah %d koin" % [Data.GUA_LEVELS[diff], seconds, coins] if racing else "Tingkat %s  ·  %d detik  ·  hadiah %d koin, %d kristal, %d taring" % [Data.GUA_LEVELS[diff], seconds, coins, 2 + diff * 2, diff]) if cleared
		else ("Sampai ruang %d dari 5." if racing else "Sampai ruang %d dari 5. Hasil yang sudah dikumpulkan tetap milikmu.") % (game.s.gua.room + 1), 20, true, GOLD)
	_stat_card(c)
	if racing:
		_team_finish(c)
		return
	var row := _footer()
	_button(row, "Menu", show_menu, "arrow-left")
	if not cleared:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
	_button(row, "Masuk lagi", start.bind(diff, "gua"), "refresh-cw", "main")


func _revive() -> void:
	if not game.revive():
		return
	profile.coins -= Data.REVIVE_COST
	save_profile()
	close_popup()
	world.reset_pose()
	playing = true


func _donation_revive() -> void:
	if not game.revive(1):
		return
	close_popup()
	world.reset_pose()
	playing = true


func _results(stars: int, fainted: bool) -> void:
	if mode == "latih":
		var done := popup("Latihan selesai", 640, false)
		if game.s.has("spar"):
			_label(done, "Hindar Sempurna %d  ·  pukulan titik lemah %d  ·  kena serang %d" % [game.s.spar.dodge, game.s.spar.weak, game.s.spar.hits], 22, true, GOLD)
		var row_latih := _footer()
		_button(row_latih, "Kembali", _end_trial, "arrow-left")
		_button(row_latih, "Coba lagi", start.bind(0, "latih", trial), "refresh-cw", "main")
		return
	if mode == "buru":
		_hunt_results(stars)
		return
	if mode == "raya":
		_raya_results()
		return
	if mode == "jelajah":
		var got := "Dibawa pulang: %d koin, %d kayu, %d batu bara, %d emas, %d kristal" % [game.s.bag.coins, game.s.bag.wood, game.s.bag.coal, game.s.bag.gold, game.s.bag.kristal]
		var area: int = game.s.theme
		_bank_trip()
		var end := popup("Kamu pingsan", 760, false)
		_label(end, got, 22, true, GOLD)
		var row_jelajah := _footer()
		_button(row_jelajah, "Menu", show_menu, "arrow-left")
		_button(row_jelajah, "Jelajah lagi", start.bind(area, "jelajah"), "refresh-cw", "main")
		return
	if mode == "ekspedisi":
		_expedition_results()
		return
	if mode == "gua":
		_gua_results()
		return
	if mode in ["rantai", "api", "kilat"]:
		_new_results(fainted)
		return
	if mode == "tualang":
		_bank_trip()
		var box := popup("Kamu pingsan", 700, false)
		_label(box, "Coba lagi dari %s. Peta yang sudah selesai tetap tersimpan." % Data.MAPS[map_id].name, 22)
		var row_tualang := _footer()
		_button(row_tualang, "Menu", show_menu, "arrow-left")
		_button(row_tualang, "Coba lagi", start.bind(map_id, "tualang"), "refresh-cw", "main")
		return
	var level: int = game.s.level
	var endless := mode == "bertahan"
	var rank := Meta.bank(profile, game.s, stars, Screens.today())
	save_profile()
	Social.sync_profile.call_deferred(self)
	if not endless:
		var key := str(level)
		var best: Dictionary = Sfx.opt.best.duplicate()
		best[key] = maxi(game.s.score, int(best.get(key, 0)))
		Sfx.set_opt("best", best)
		var saved: Dictionary = Sfx.opt.stars.duplicate()
		saved[key] = maxi(stars, int(saved.get(key, 0)))
		Sfx.set_opt("stars", saved)
		if stars > 0:
			Sfx.set_opt("unlocked", maxi(Sfx.opt.unlocked, level + 1))
	Sfx.play("win" if stars > 0 or endless else "lose")

	var title := "Bertahan %d detik" % int(game.s.elapsed) if endless else ("Babak %d selesai" % level if stars > 0 else ("Kamu pingsan" if fainted else "Waktu habis"))
	var c := _result_box(title)
	if not endless:
		_label(c[0], "★".repeat(stars) + "☆".repeat(3 - stars), 56, true, GOLD)
	_label(c[0], "Skor %d%s" % [game.s.score, "  ·  peringkat #%d" % rank if rank > 0 else ""], 28)
	_label(c[1], "Pohon %d%s  ·  MUSUH kalah %d" % [game.s.felled, "" if endless else " dari target %d" % Game.target_for(level), game.s.kills], 20, true, DIM)
	_stat_card(c)
	_label(c[1], "Dapat: %d koin, %d kayu, %d batu bara, %d emas" % [int(game.s.bag.coins) + stars * 20, game.s.bag.wood, game.s.bag.coal, game.s.bag.gold], 20, true, GOLD)
	_label(c[1], "+%d EXP  ·  Level %d" % [game.s.get("xp_gain", 0), Meta.level_of(profile)], 18, true, Color("a78bfa"))
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, true, game.s.dealt, _deeds())
		var table := _label(c[1], _ranking_text(), 22)
		overlay.set_meta("juara", table)
		_team_card(c[0])
		var again := _footer()
		_button(again, "Menu", show_menu, "arrow-left")
		_button(again, "Kembali ke lobi", func():
			show_menu()
			Social.lobby(self), "play", "main")
		return
	var row := _footer()
	_button(row, "Kembali", show_menu, "arrow-left")
	_button(row, "Toko", Screens.shop.bind(self))
	if stars <= 0 and not endless:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
	_button(row, "Main Lagi", start.bind(level, mode), "refresh-cw")
	if stars > 0:
		_button(row, "Babak Berikutnya (%d)" % (level + 1), start.bind(level + 1), "play", "main")


# Bingkai layar hasil: dua kolom. [kiri: nilai dan kemajuan, kanan: angka dan hadiah]
func _result_box(title: String) -> Array:
	var v := popup(title, 890, false)  # di bawah 900: tinggi popup mengikuti isi
	var row := _box(v, false, 14)
	row.name = "Kolom"
	var out := [_box(row, true, 8), _box(row, true, 8)]
	for side in out:
		side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


# Pintas dari layar kalah: Bekal menumpuk di atas hasil, ditutup kembali ke hasil.
func _upgrade() -> void:
	Screens.characters(self, profile.char)


func _hunt_results(stars: int) -> void:
	var i: int = game.s.hunt.map
	var won: bool = game.s.hunt.won and (stars > 0 or racing)
	var taring := int(game.s.get("taring", 0))
	Meta.bank(profile, game.s, stars, Screens.today())
	var bonus := 0
	if won:  # hadiah penuh hanya untuk kemenangan pertama
		bonus = int((100 + 40 * i) / (1 if i >= profile.hunt and not online_run else 4) * (1.0 + Meta.mod_bonus(game.s.mods)))
		profile.coins += bonus
		if not online_run:  # bos online tidak membuka peta: damage teman tidak bisa diperiksa
			profile.hunt = maxi(profile.hunt, i + 1)
	save_profile()
	Social.sync_profile(self)
	Sfx.play("fanfare_bos" if won else "lose")
	var c := _result_box("%s tumbang!" % Data.HUNTS[i].boss if won else "Kamu pingsan")
	if won:
		note("%s tumbang" % Data.HUNTS[i].boss + (", dapat %d taring" % taring if taring > 0 else ""))
		_label(c[0], "★".repeat(stars) + "☆".repeat(3 - stars), 56, true, GOLD)
	_label(c[1], "MUSUH kalah %d  ·  hadiah %d koin" % [game.s.kills, bonus + int(game.s.bag.coins)], 22, true, GOLD)
	_stat_card(c)
	if won and i + 1 >= Data.HUNTS.size():
		_label(c[1], "Semua bos sudah kalah. Peta baru menyusul!", 18, true, DIM)
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, true, game.s.dealt, _deeds())
		_team_card(c[0])
	var row := _footer()
	_button(row, "Kembali", show_menu, "arrow-left")
	if racing:
		_button(row, "Kembali ke lobi", func():
			show_menu()
			Social.lobby(self), "play", "main")
		return
	if not won:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
	_button(row, "Main Lagi", start.bind(i, "buru"), "refresh-cw")
	if won and i + 1 < Data.HUNTS.size():
		_button(row, "Bos Berikutnya", start.bind(i + 1, "buru"), "play", "main")


func _raya_results() -> void:
	var theme: int = game.s.theme
	Sfx.fade_boss()
	Meta.bank(profile, game.s, 0, Screens.today())
	var tier: int = game.s.raya.tier
	var got := Meta.raya_reward(profile, game.s.raya.part, Screens.today(), theme, game.s.elapsed, tier)
	save_profile()
	var won: bool = game.s.raya.won
	Sfx.play("fanfare_raya" if won else "lose")
	var c := _result_box("%s tumbang!" % Data.raya_name(theme) if won else "Waktu habis" if game.s.hearts > 0 else "Kamu pingsan")
	var percent := Meta.raya_percent(game.s.raya.part)
	_label(c[0], "Tingkat %s" % Data.RAYA_TIERS[tier].name, 18, true, INK)
	_label(c[0], "%d%% kerusakan (sisa %d%%)" % percent, 36, true, GOLD)
	note("World Boss: %d koin, %d taring, %d kristal" % [got.coins, got.taring, got.kristal])
	_label(c[1], "Hadiah: %d koin, %d taring, %d kristal%s" % [got.coins, got.taring, got.kristal, "" if got.full else "  (jatah penuh hari ini sudah diambil)"], 20, true, INK)
	_label(c[1], "Titik lemah %d" % game.s.raya.weak, 18, true, INK)
	if got.record:
		_label(c[1], "Rekor waktu tercepat baru!", 22, true, Color("5eead4"))
	if won:
		_label(c[1], "Gelar baru: %s" % profile.title, 22, true, Color("c084fc"))
	_stat_card(c)
	var row := _footer()
	_button(row, "Kembali", show_menu, "arrow-left")
	if not won:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
	_button(row, "Main Lagi", start.bind(tier, "raya"), "refresh-cw", "main")


# Kartu ringkas yang sama di semua layar hasil.
func _stat_card(c: Array) -> void:
	var s := game.s
	if int(s.get("mastery_up", 0)) > 0:
		_label(c[0], "Penguasaan %s naik ke ★%d  ·  +%d koin" % [Data.CHARS[profile.char].name, s.mastery_up, Data.MASTERY_COINS[s.mastery_up - 1]], 18, true, Color("c084fc"))
	if mode in ["babak", "buru", "ekspedisi", "gua", "rantai", "api", "kilat"]:
		_rank_stamp(c[0])
	var why := Meta.diagnosis(s)
	if why != "" and not racing:  # hasil tim: tanpa Tingkatkan, jadi tanpa diagnosis (ruang untuk kartu tim)
		_label(c[0], why, 18, true, Color("fca5a5")).name = "Diagnosis"
	var grid := GridContainer.new()
	grid.name = "Angka"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c[1].add_child(grid)
	for part in [["Waktu", "%d dtk" % int(s.elapsed)], ["Kerusakan", str(Data.num(float(s.get("total", 0.0))))],
			["Hindar Sempurna", str(s.perfects)], ["Demam Rimba", "%dx" % s.fevers]]:
		var cell := _card(grid, CARD)
		cell.add_theme_constant_override("separation", 0)
		_label(cell, part[0], 14, true, DIM)
		_label(cell, part[1], 22, true, GOLD)
	_progress_card(c[0], c[1])


# Kemajuan penguasaan karakter yang dipakai, dan reaksi unsur sesi ini.
func _progress_card(v: Node, side: Node) -> void:
	var s := game.s
	var gain := int(s.get("mastery_gain", 0))
	if gain > 0:
		var level := Meta.mastery_level(profile, profile.char)
		var done := int(profile.mastery.get(str(profile.char), 0))
		var box := _box(_card(v, CARD), false, 12)
		var words := _label(box, "+%d Penguasaan %s  %s%s" % [gain, Data.CHARS[profile.char].name, "★".repeat(level), "☆".repeat(5 - level)], 16, false, Color("fde047") if s.get("mastery_up", 0) > 0 else INK)
		words.name = "Kuasai"
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(130, 20)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		var low: int = 0 if level == 0 else Data.MASTERY[level - 1]
		bar.max_value = 1.0 if level >= Data.MASTERY.size() else float(Data.MASTERY[level] - low)
		bar.value = bar.max_value if level >= Data.MASTERY.size() else float(done - low)
		box.add_child(bar)
		if s.get("mastery_up", 0) > 0:
			Sfx.play("power", 1.0, 1.3)
			words.create_tween().tween_property(words, "modulate:a", 1.0, 0.8).from(0.2).set_trans(Tween.TRANS_ELASTIC)
	var counts: Dictionary = s.get("reaksi_cnt", {})
	var parts: Array = [["meledak", "MELEDAK!"], ["pecah", "PECAH!"], ["uap", "UAP!"]].filter(func(x): return int(counts.get(x[0], 0)) > 0).map(func(x): return "%s x%d" % [x[1], counts[x[0]]])
	if not parts.is_empty():
		_label(side, "Reaksi Unsur: %s" % "  ·  ".join(parts), 18, true, Color("fb923c")).name = "Reaksi"


func _rank_stamp(v: Node) -> void:
	var s := game.s
	var won: bool = s.hearts > 0
	match mode:
		"babak": won = won and Game.stars_for(s.felled, s.score, s.level) > 0
		"buru": won = won and s.hunt.won
		"ekspedisi", "gua": won = won and s.cleared
		"rantai": won = won and s.rush.won
		"api": won = s.fire.wave > 5
	var got := Meta.grade(s, won)
	if got[0] in ["S", "A"]:
		_count("gaya")
	var best := Meta.rank_save(profile, mode, got[0])
	save_profile()
	var row := _box(_card(v, CARD), false, 16)
	var color: Color = {"S": Color("fde047"), "A": Color("4ade80"), "B": Color("38bdf8"), "C": Color("cbd5e1")}[got[0]]
	var stamp := _label(row, got[0], 52, true, color)
	stamp.name = "Stempel"
	stamp.size_flags_horizontal = Control.SIZE_FILL
	stamp.custom_minimum_size.x = 70
	stamp.pivot_offset = Vector2(35, 36)
	var tw := stamp.create_tween()
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 2.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var words := _label(row, "Peringkat Gaya %s  ·  terbaik %s\n%s" % [got[0], best, got[1]], 18, false, INK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# Hasil Rantai Bos, Jaga Api Unggun, dan Tantangan Kilat.
func _new_results(fainted: bool) -> void:
	var s: Dictionary = game.s
	var how := mode
	var arg := level_arg()
	Meta.bank(profile, s, 0, Screens.today())
	var title := ""
	var lines: Array = []
	var record := false
	var won := false
	match how:
		"rantai":
			won = s.rush.won and s.hearts > 0
			title = "Rantai tamat!" if won else "Kamu pingsan"
			lines.append("Bos tumbang %d dari %d" % [s.rush.i, s.rush.themes.size()])
			if won:
				record = Meta.rush_clear(profile, arg, int(s.elapsed))
				lines.append("Hadiah: %d koin, %d kristal, plus taring bos" % [Data.RUSH[arg].coins, Data.RUSH[arg].kristal])
		"api":
			var survived: int = maxi(s.fire.wave - 1, 0)
			won = survived >= 5
			title = "Api Unggun padam" if s.fire.hp <= 0.0 else "Kamu pingsan"
			record = Meta.fire_record(profile, survived)
			lines.append("Bertahan %d gelombang  ·  bonus %d koin" % [survived, s.fire.paid])
		"kilat":
			won = not fainted and s.hearts > 0
			title = "Tantangan selesai!" if won else "Kamu pingsan"
			lines.append("%s  ·  skor %d  ·  MUSUH kalah %d" % [Data.KILAT[arg][0], s.score, s.kills])
			if won:
				lines.append("Bonus harian: %d koin, %d kristal" % [Data.KILAT_COINS, Data.KILAT_KRISTAL] if Meta.kilat_win(profile, Screens.today()) else "Bonus harian sudah diambil hari ini")
	var gained := Meta.unlock_cosmetics(profile)
	save_profile()
	Sfx.play("win" if won else "lose")
	var c := _result_box(title)
	for line in lines:
		_label(c[1], line, 20, true, GOLD)
	if record:
		_label(c[0], "REKOR BARU!", 28, true, Color("5eead4"))
	for id in gained:
		_label(c[1], "Hadiah tampilan baru: %s" % Data.COSMETICS[id].name, 18, true, Color("c084fc"))
	_stat_card(c)
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, true, game.s.dealt, _deeds())
		_team_card(c[0])
	var row := _footer()
	_button(row, "Kembali", show_menu, "arrow-left")
	if racing:
		_button(row, "Kembali ke lobi", func():
			show_menu()
			Social.lobby(self), "play", "main")
		return
	if not won:
		_button(row, "Tingkatkan", _upgrade, "hammer", "gold")
	_button(row, "Main Lagi", start.bind(arg, how), "refresh-cw", "main")


func show_pause() -> void:
	if not playing:
		return
	touches.clear()
	stick = Vector2.ZERO
	var items := [["Lanjut", "Kembali bermain", "play", "main", close_popup]]
	if mode == "ajar":
		items.append(["Lewati tutorial", "Langsung ke menu utama", "arrow-left", "gold", _tutor_done.bind(true)])
	elif mode == "latih":
		items.append(["Selesai latihan", "Kembali ke pilihan karakter", "arrow-left", "gold", _end_trial])
	elif not racing and mode != "desa":
		items.append(["Ulangi", "Mulai dari awal", "refresh-cw", "gold", start.bind(level_arg(), mode)])
	if mode == "tualang":
		items.append(["Peta dunia", "Pindah ke peta lain", "flag", "blue", func():
			_bank_trip()
			show_menu()
			Screens.atlas(self)])
	if mode in ["tualang", "ekspedisi", "gua"] and game.s.has("puzzle") and not game.s.puzzle.solved:
		items.append(["Info teka-teki", "Cara menyelesaikan teka-teki di sini", "info", "blue", Screens.puzzle_info.bind(self, game.s.puzzle.type)])
	if mode == "ekspedisi" and not racing:
		items.append(["Ekspedisi", "Pilih ekspedisi lain", "flag", "blue", func():
			_zone_save()
			_bank_trip()
			show_menu()
			Screens.expeditions(self)])
	if racing and not mabar.room().is_empty():  # teman yang terlambat bisa menyusul
		items.append(["Bagikan Link", "Undang teman menyusul sebagai penonton atau ronde berikutnya", "share-2", "main", func(): Update.share_text(Social.room_message(self))])
		items.append(["Salin Undangan", "Tautan, kode, dan catatan jaringan", "share-2", "blue", func():
			DisplayServer.clipboard_set(Social.room_message(self))
			_toast("Undangan disalin")])
	if live_run:
		items.append(["Efek LIVE: %s" % ("nyala" if live_fx_on else "mati"), "Ronde tetap tercatat sebagai LIVE", "video", "violet", func():
			live_fx_on = not live_fx_on
			show_pause()])
		items.append(["Tes Efek", "Coba tiap efek tanpa server", "flame", "violet", show_live_test])
	items.append(["Pengaturan", "Suara, GRAFIS, tombol, cara main", "settings", "blue", show_settings])
	items.append(["Menu utama", "Sesi ini tidak bisa dilanjutkan" if _unsaved() else "Permainan bisa dilanjutkan dari MAIN", "arrow-left", "red", _leave])
	var v := Screens.category(self, "Jeda", items)
	if mode == "tualang" and not game.s.puzzle.solved:
		_label(v, "Teka-teki: " + Puzzle.HINTS[game.s.puzzle.type], 18, true, GOLD)


func _end_trial() -> void:
	var back: Callable = trial.back
	show_menu()
	back.call()


# ---------- layar ----------

func _screen() -> Control:
	close_popup()
	if root:
		root.get_parent().queue_free()
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.theme = theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	_fit(layer)
	_fit(fps_label.get_parent())
	return root


var safe_test := Transform2D()  # hanya untuk skrip uji: meniru geseran poni di PC


# Geseran aman-poni. SEMUA lapisan yang posisinya dicocokkan dengan HUD harus lewat sini,
# termasuk layar atur tombol dan atur halaman utama; kalau tidak, kotak sentuhnya meleset di HP berponi.
func _fit(layer: CanvasLayer) -> void:
	layer.transform = safe_test
	Update.cut = safe_edge.x + safe_edge.y
	if OS.has_feature("mobile"):
		layer.transform = Sfx.safe_fit(get_viewport().get_visible_rect().size, DisplayServer.window_get_size(),
			Rect2(DisplayServer.get_display_safe_area()), DisplayServer.screen_get_size())
		var edge := _edges(layer.transform)
		Update.cut = edge.x + edge.y


# Latar gelap popup. Lapisannya dikecilkan ke area aman HP, jadi latar dilebarkan ke semua sisi.
func _cover(dim: Control) -> void:
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.offset_left = -400
	dim.offset_top = -400
	dim.offset_right = 400
	dim.offset_bottom = 400


# Panel menempel di sisi layar. h/v: 0 awal, 1 tengah, 2 akhir.
func _panel(h: int, v: int, width: float) -> VBoxContainer:
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, 16)
	root.add_child(holder)
	var p := PanelContainer.new()
	if playing:
		p.theme_type_variation = "Hud"
	p.custom_minimum_size.x = width
	p.size_flags_horizontal = [Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END][h]
	p.size_flags_vertical = [Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END][v]
	holder.add_child(p)
	return _box(p) as VBoxContainer


func show_menu() -> void:
	_bank_trip()
	keep()
	save_profile()
	_live_end()  # sesudah dua baris di atas (keduanya masih dijaga): profil asli kembali
	racing = false
	team_run = ""
	playing = false
	watching = false
	Sfx.boss_music(false)
	get_tree().call_group("tonton", "queue_free")
	Engine.time_scale = 1.0
	get_tree().call_group("pesan", "queue_free")  # pesan dari permainan tidak menimpa menu
	menu_spin = true
	_log_session()
	game = null
	_announce_level.call_deferred()
	world.set_hero(profile.char, profile.weapon)
	var owned_before: int = profile.cos.size()
	Meta.unlock_cosmetics(profile)
	if profile.cos.size() > owned_before:
		note("Gelar atau hiasan baru terbuka (%d)" % (profile.cos.size() - owned_before))
	world.set_aura(Meta.worn(profile, "aura"))
	var level: int = Sfx.opt.unlocked
	world.set_theme(Data.theme_of(level))
	world.reset()
	var demo := Game.new()
	demo.setup(level, 11)
	var kinds: Array = Data.THEMES[demo.s.theme].foes.filter(func(k): return k != "hantu")  # di latar menu hantu tampak seperti bola polos
	for spot in [Vector2(4, 1), Vector2(6, -3), Vector2(2.5, -5)]:
		demo.spawn_foe(kinds[int(spot.x) % kinds.size()], spot).wake = 0.0
	world.sync(demo.s)
	for node in world.trees.values() + world.ores.values() + world.foes.values():  # menu: tidak ada yang dipukul, papan nyawa tidak perlu
		if node.has_meta("bar"):
			node.get_meta("bar").visible = false
	if world.sun.shadow_enabled:  # bayangan matahari sudah cukup; bercak di kaki dilepas di menu
		for node in world.trees.values() + world.ores.values() + world.foes.values():
			for spot in node.get_children():
				if spot is MeshInstance3D and spot.mesh == World._blob_mesh:
					spot.visible = false
	world.show_markas(Meta.markas_levels(profile))
	Meta.fix_clock(profile, int(Time.get_unix_time_from_system()))
	menu_day = Screens.day()
	_screen()
	var view := root.get_viewport_rect().size
	menu_refs = {}
	menu_groups = {}
	_in_group("atur", _corner_button.bind(20, 154, "Pengaturan", show_settings, "settings"))
	_in_group("suara", _corner_button.bind(182, 132, "Tampilan", show_sound, "tampilan"))
	_in_group("bagi", _corner_button.bind(322, 118, "Bagikan", Update.share_app, "share-2"))
	if not Update.play_store():
		_in_group("donasi", _corner_button.bind(448, 118, "Donasi", Donasi.popup.bind(self), "heart"))
	_in_group("gudang", _menu_stock.bind(view))
	_in_group("profil", _menu_card.bind(view))
	_in_group("judul", _menu_logo)
	_in_group("papan", _menu_board.bind(view))
	_in_group("main", _menu_play.bind(view))
	_in_group("live", _menu_live.bind(view))
	_in_group("jam", _menu_clock.bind(view))
	var parts := Meta.ready_parts(profile, Screens.today(), Screens.week(), Screens.day(), int(Time.get_unix_time_from_system()))
	var ready := 0
	for part in parts:
		ready += part[2]
	if ready >= 2 or Meta.login_state(profile, Screens.day()).ready:
		if _tall():
			var strip := _button(root, "Ambil semua", Screens.claim_all.bind(self), "", "gold")
			menu_refs.strip = strip
			Hias.shine(strip)
			strip.add_theme_font_size_override("font_size", 19)
			strip.custom_minimum_size.y = 0
			strip.position = Vector2(16, view.y - 348)
			strip.size = Vector2(220, 44)
			Hias.badge(strip, str(maxi(ready, 1)))
		else:
			var strip := _button(root, "", Screens.claim_all.bind(self), "", "gold")
			menu_refs.strip = strip
			Hias.shine(strip)
			strip.position = Vector2(view.x / 2.0 - 260, view.y - 104)
			strip.size = Vector2(520, 56)
			var inside := HBoxContainer.new()
			inside.alignment = BoxContainer.ALIGNMENT_CENTER
			inside.add_theme_constant_override("separation", 8)
			inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			strip.add_child(inside)
			var lead := _label(inside, "Ambil semua:", 19, false, INK)
			lead.autowrap_mode = TextServer.AUTOWRAP_OFF
			lead.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			for part in parts:
				var pill := Hias.chip(part[0], part[1] if part[2] == 1 else "%s %d" % [part[1], part[2]])
				pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				inside.add_child(pill)
	_in_group("versi", func():
		var date := updated.get_slice(", ", 1).replace(" WIB", "")
		var foot := _label(root, "v%s  ·  %s  ·  © 2026 Riyan" % [Update.version(), date], 14, true, INK)
		foot.autowrap_mode = TextServer.AUTOWRAP_OFF
		foot.add_theme_constant_override("outline_size", 9)
		foot.add_theme_font_size_override("font_size", 15)
		foot.add_theme_color_override("font_outline_color", Color.BLACK)
		var back := _flat(Color(0.03, 0.04, 0.12, 0.66), 10)
		back.set_content_margin_all(1)
		back.content_margin_left = 12
		back.content_margin_right = 12
		foot.add_theme_stylebox_override("normal", back)
		foot.size = foot.get_minimum_size()
		foot.position = Vector2(view.x / 2 - foot.size.x / 2, view.y - foot.size.y - 4))
	_place_meter(true)
	_sync_menu()
	_menu_settle.call_deferred()
	world.tidy()


# Jam, hari, dan tanggal setempat. Ketuk: sapaan dan sisa waktu reset misi harian.
func _menu_clock(view: Vector2) -> void:
	var card := PanelContainer.new()
	var style := _flat(Color(0.17, 0.11, 0.05, 0.8), 18)
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", style)
	card.position = Vector2(view.x - 262, 204)
	card.custom_minimum_size = Vector2(250, 62)
	root.add_child(card)
	var row := _box(card, false, 10)
	var icon := Hias.DayIcon.new()
	icon.custom_minimum_size = Vector2(46, 46)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var words := _box(row, true, -2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var time := _box(words, false, 1)
	time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parts := []
	for i in 3:
		var l := _label(time, "", 24, false, GOLD if i < 2 else INK)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		l.add_theme_font_override("font", bold)
		parts.append(l)
	parts[1].text = ":"
	var date := _label(words, "", 15, false, INK)
	date.autowrap_mode = TextServer.AUTOWRAP_OFF
	var now := func() -> Dictionary:
		return Meta.local_time(int(Time.get_unix_time_from_system()), Time.get_time_zone_from_system().bias, str(profile.province))
	var tick := func() -> void:
		var d: Dictionary = now.call()
		parts[0].text = "%02d" % d.hour
		parts[1].modulate.a = 1.0 if d.second % 2 == 0 else 0.25
		parts[2].text = "%02d  %s" % [d.minute, d.zona]
		date.text = Meta.date_text(d)
		icon.part = Meta.day_part(d.hour)
		icon.queue_redraw()
	tick.call()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(tick)
	card.add_child(timer)
	card.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			var phone := Time.get_time_dict_from_system()  # misi harian mengikuti jam HP
			var left: int = 86400 - (phone.hour * 3600 + phone.minute * 60 + phone.second)
			Sfx.play("tap")
			_toast("Selamat %s, %s! Misi harian baru dalam %d jam %d menit" % [Meta.day_part(now.call().hour), Social.my_name(), left / 3600, left % 3600 / 60]))


# Bagian halaman utama yang bisa diatur pemain: kunci -> [nama, boleh disembunyikan].
const MENU_PARTS := {"jam": ["Jam & tanggal", true], "atur": ["Pengaturan", false], "suara": ["Tampilan", true], "bagi": ["Bagikan", true], "info": ["Info FPS", true], "gudang": ["Gudang", true],
	"profil": ["Kartu profil", true], "judul": ["Judul", true], "papan": ["Papan tombol", true], "main": ["MAIN", false], "live": ["Saklar BIASA | LIVE", true], "donasi": ["Donasi", true], "versi": ["Versi", true]}


# [geser x, geser y, besar, tampil] sebuah bagian; bawaan bila belum pernah diatur.
func _menu_cfg(key: String) -> Array:
	if key == "info" and not Sfx.opt.menu.has("info"):
		return _meter_home()
	if key == "jam" and not Sfx.opt.menu.has("jam"):
		return _clock_home()
	return Sfx.opt.menu.get(key, [0.0, 0.0, 1.0, true])


# Jam bawaan turun mengikuti tinggi kartu profil (lebih tinggi bila ada gelar atau bingkai).
func _clock_home() -> Array:
	var down := 0.0
	var card = menu_groups.get("profil")  # tanpa tipe: bisa sudah dibuang
	if is_instance_valid(card) and card.has_meta("bounds") and _menu_cfg("profil")[3]:
		down = maxf(_menu_rect("profil").end.y + 8.0 - 204.0, 0.0)
	return [0.0, down, 1.0, not _tall()]


# Tempat bawaan info FPS/ms di menu. Disimpan sebagai geseran dari (22, 74) supaya tata letak yang pernah diatur pemain tetap di tempatnya.
func _meter_home() -> Array:
	var view := get_viewport().get_visible_rect().size
	if view.y > view.x:  # potret: pojok kiri bawah, tersembunyi (nyalakan dari Atur halaman utama)
		return [-12.0, view.y - 98.0, 1.0, false]
	var width := fps_label.get_theme_font("font").get_string_size(fps_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var bottom := 132.0 if menu_refs.has("strip") and is_instance_valid(menu_refs.strip) else 54.0
	return [roundf((view.x - width) / 2.0) - 22.0, view.y - bottom - 74.0, 1.0, true]


# Catatan Rimba: berkas tersendiri, simpanan pemain tidak disentuh.
var note_file := "user://catatan.json"
var menu_day := 0
var updated := UPDATED  # alat/video.gd mengisinya dengan waktu rekam
var notif_box: CheckButton
var build_btn: Button  # Jaga Api Unggun: muncul di dekat tapak
var send_btn: Button  # Jaga Api Unggun: panggil gelombang di sela jeda
var edge: Control  # panah tepi layar dan kilau Demam Rimba
var toko_parts: Array = []
var demam_bar: Control  # kemajuan menuju Demam Rimba
var fire_warned := false
var hud_snap := false  # kisi bantu di editor HUD
var notif_warn: VBoxContainer  # peringatan "diblokir" + pintas Pengaturan HP
var notif_state: Label
var notif_denied := false  # izin baru saja ditolak (saklar sudah dikembalikan mati)


func notes() -> Array:
	var rows = JSON.parse_string(FileAccess.get_file_as_string(note_file)) if FileAccess.file_exists(note_file) else null
	return rows if rows is Array else []


func note(text: String) -> void:
	var t := Time.get_datetime_dict_from_system()
	var rows := Meta.add_note(notes(), text, "%02d/%02d %02d:%02d" % [t.day, t.month, t.hour, t.minute])  # dibaca dulu: membuka untuk tulis mengosongkan berkas
	var file := FileAccess.open(note_file, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(rows))


func show_notes() -> void:
	var v := popup("Catatan Rimba", 900)
	var list := _scroll(v, 420)
	var rows := notes()
	if rows.is_empty():
		_label(list, "Belum ada catatan. Kumpulkan Pos, panen Kebun, kalahkan bos, atau ambil hadiah.", 19, true, DIM)
	for row in rows:
		var line := _box(_card(list, CARD), false, 12)
		var when := _label(line, str(row[0]), 16, false, DIM)
		when.autowrap_mode = TextServer.AUTOWRAP_OFF
		when.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_label(line, str(row[1]), 18, false)


# Bangun satu bagian ke dalam wadahnya sendiri (supaya mudah digeser dan diperbesar).
func _in_group(key: String, build: Callable) -> void:
	var real := root
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.visible = false  # baru tampil sesudah ukurannya diketahui (_menu_settle)
	real.add_child(wrap)
	root = wrap
	build.call()
	root = real
	menu_groups[key] = wrap


# Satu frame sesudah dibangun: ukur tiap wadah, lalu terapkan pengaturan pemain.
func _menu_settle() -> void:
	await get_tree().process_frame
	for key in menu_groups:
		var wrap = menu_groups[key]  # tanpa tipe: menu bisa dibangun ulang sebelum frame ini selesai
		if not is_instance_valid(wrap):
			continue
		var box := Rect2()
		var first := true
		for child in wrap.get_children():
			if child is Control:
				var r := Rect2(child.position, child.size.max(child.get_combined_minimum_size()) * child.scale)
				box = r if first else box.merge(r)
				first = false
		wrap.set_meta("bounds", box)
		wrap.pivot_offset = box.get_center()
		_menu_apply(key)
	if menu_groups.has("jam"):
		_menu_apply("jam")  # butuh ukuran kartu profil, yang dibangun sesudahnya


func _menu_apply(key: String) -> void:
	if key == "info":
		_place_meter(not playing)
		return
	var wrap = menu_groups.get(key)
	if not is_instance_valid(wrap):
		return
	var cfg := _menu_cfg(key)
	wrap.position = Vector2(cfg[0], cfg[1])
	wrap.scale = Vector2.ONE * cfg[2]
	wrap.visible = cfg[3] or menu_edit
	wrap.modulate.a = 1.0 if cfg[3] else 0.3


# Kotak sebuah bagian di layar (untuk memilihnya di mode atur).
func _menu_rect(key: String) -> Rect2:
	if key == "info":
		return Rect2(fps_label.position, Vector2(430, 24) * fps_label.scale)
	var wrap: Control = menu_groups[key]
	var box: Rect2 = wrap.get_meta("bounds", Rect2())
	var pivot := wrap.pivot_offset
	return Rect2(wrap.position + pivot + (box.position - pivot) * wrap.scale.x, box.size * wrap.scale.x)


# Info FPS/RAM: di menu di bawah tombol kiri atas (bisa diatur), saat main di kiri bawah.
func _place_meter(top: bool) -> void:
	if top:
		var cfg := _menu_cfg("info")
		fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		fps_label.position = Vector2(22 + cfg[0], 74 + cfg[1])
		fps_label.size = Vector2(560, 22)
		fps_label.scale = Vector2.ONE * cfg[2]
	elif playing or hud_edit:
		var cfg := hud_cfg("fps")
		var view := get_viewport().get_visible_rect().size
		fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		fps_label.size = fps_label.get_minimum_size()
		fps_label.scale = Vector2.ONE * cfg[2]
		fps_label.position = (Vector2(10, view.y - 28) + Vector2(cfg[0], cfg[1])).clamp(Vector2.ZERO, (view - fps_label.size * cfg[2]).max(Vector2.ZERO))
	else:
		fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		fps_label.offset_left = 10
		fps_label.offset_top = -28
		fps_label.offset_bottom = 0
		fps_label.scale = Vector2.ONE


func _corner_button(x: float, width: float, text: String, call: Callable, icon: String) -> void:
	var view := get_viewport().get_visible_rect().size
	var tall := view.y > view.x
	var b := _button(root, "" if tall else text, call, icon)
	b.name = text
	b.position = Vector2(x, 18)
	b.size = Vector2(width, 50)
	b.add_theme_font_size_override("font_size", 18)
	if tall:  # potret: ikon saja, kotak 2x2 di kanan kartu profil
		var slot: int = maxi([20, 182, 322, 448].find(int(x)), 0)
		b.tooltip_text = text
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.position = Vector2(view.x - 138 + 66 * (slot % 2), 16 + 62 * (slot / 2))
		b.size = Vector2(58, 54)
	var wood := Hias.wood(12)
	wood.set_border_width_all(3)
	wood.set_content_margin_all(8)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, wood)


# Mode atur halaman utama: ketuk sebuah bagian, seret untuk memindah, besarkan, atau sembunyikan.
func show_menu_editor() -> void:
	menu_edit = true
	show_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	if not menu_edit:
		return
	var view := root.get_viewport_rect().size
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	overlay = Control.new()
	overlay.theme = theme
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.tree_exited.connect(layer.queue_free)
	layer.add_child(overlay)
	_fit(layer)
	var picked := ["judul"]
	var held := [false]
	var box := _art(overlay, Vector2.ZERO, Vector2.ZERO, func(c: Control):
		for key in MENU_PARTS:
			c.draw_rect(_menu_rect(key), Color(1, 1, 1, 0.4), false, 2.0)
		c.draw_rect(_menu_rect(picked[0]).grow(6.0), GOLD, false, 6.0))
	var pulse := box.create_tween().set_loops()
	pulse.tween_property(box, "modulate:a", 0.45, 0.45)
	pulse.tween_property(box, "modulate:a", 1.0, 0.45)
	var panel := PanelContainer.new()
	var back := _flat(Color(0.05, 0.08, 0.2, 0.94), 18)
	back.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", back)
	panel.position = Vector2(view.x / 2 - 190, view.y * 0.34)
	panel.custom_minimum_size.x = 380
	overlay.add_child(panel)
	var inner := _box(panel, true, 8)
	_label(inner, "Ketuk bagian lalu seret untuk memindah. Bingkai emas = yang dipilih.", 16)
	var name_label := _label(inner, "", 22, true, GOLD)
	var show_check := CheckButton.new()
	show_check.text = "Tampilkan"
	inner.add_child(show_check)
	var change := func(dx: float, dy: float, grow: float, show_it) -> void:
		var cfg := _menu_cfg(picked[0])
		var table: Dictionary = Sfx.opt.menu
		table[picked[0]] = [cfg[0] + dx, cfg[1] + dy, clampf(cfg[2] + grow, 0.5, 1.5), cfg[3] if show_it == null else show_it]
		Sfx.opt.menu = table
		_menu_apply(picked[0])
		if not _menu_rect(picked[0]).intersects(Rect2(Vector2.ZERO, view).grow(-30.0)):  # jangan sampai hilang dari layar
			table[picked[0]] = [cfg[0], cfg[1], cfg[2], cfg[3]]
			_menu_apply(picked[0])
		box.queue_redraw()
	var refresh := func() -> void:
		var cfg := _menu_cfg(picked[0])
		name_label.text = "%s  (%d%%)" % [MENU_PARTS[picked[0]][0], roundi(cfg[2] * 100.0)]
		show_check.set_pressed_no_signal(cfg[3])
		show_check.disabled = not MENU_PARTS[picked[0]][1]
		box.queue_redraw()
	show_check.toggled.connect(func(on):
		change.call(0.0, 0.0, 0.0, on)
		Sfx.set_opt("menu", Sfx.opt.menu))
	var sizes := _box(inner, false)
	for step in [["Kecilkan", -0.1], ["Besarkan", 0.1]]:
		_button(sizes, step[0], func():
			change.call(0.0, 0.0, step[1], null)
			Sfx.set_opt("menu", Sfx.opt.menu)
			refresh.call(), "", "blue")
	_button(inner, "Pindahkan panel ini", func(): panel.position.y = view.y * 0.62 if panel.position.y < view.y * 0.5 else view.y * 0.1, "refresh-cw")
	_button(inner, "Kembalikan bawaan", func():
		Sfx.set_opt("menu", {})
		for key in MENU_PARTS:
			_menu_apply(key)
		refresh.call(), "refresh-cw")
	_button(inner, "Selesai", func():
		menu_edit = false
		show_menu(), "check", "main")
	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			held[0] = false
			if event.pressed and not panel.get_global_rect().has_point(event.position):
				var best := ""
				for key in MENU_PARTS:  # bagian terkecil yang terkena menang
					var r := _menu_rect(key)
					if r.has_point(event.position) and (best == "" or r.get_area() < _menu_rect(best).get_area()):
						best = key
				if best != "":
					picked[0] = best
					held[0] = true
					refresh.call()
			elif not event.pressed:
				Sfx.set_opt("menu", Sfx.opt.menu)
		elif event is InputEventMouseMotion and held[0]:
			change.call(event.relative.x, event.relative.y, 0.0, null))
	refresh.call()


func _picture(parent: Node, icon: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Hias.art(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2.ONE * size
	t.size = Vector2.ONE * size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


# Papan kayu di tengah atas: isi gudang, tombol + membuka Toko.
func _menu_stock(view: Vector2) -> void:
	var board := PanelContainer.new()
	var style := Hias.wood(18)
	style.set_content_margin_all(8)
	board.add_theme_stylebox_override("panel", style)
	root.add_child(board)
	var row := _box(board, false, 6)
	var pill := _flat(Color("4a2c12"), 16)
	pill.content_margin_left = 4
	pill.content_margin_right = 10
	for key in ["coins", "wood", "coal", "gold", "kristal"]:
		var holder := PanelContainer.new()
		holder.add_theme_stylebox_override("panel", pill)
		if view.y > view.x:
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(holder)
		var inside := _box(holder, false, 4)
		_picture(inside, key, 34)
		var number := _label(inside, "", 20, false, INK)
		number.autowrap_mode = TextServer.AUTOWRAP_OFF
		number.custom_minimum_size.x = 40
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		menu_refs[key] = number
	var more := _button(row, "+", Screens.shop.bind(self), "", "gold")
	more.add_theme_font_size_override("font_size", 30)
	more.custom_minimum_size = Vector2(46, 40)
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	# di tengah celah antara tombol kiri dan kartu profil
	var left := 450.0 if Update.play_store() else 574.0  # sesudah tombol Donasi
	var right := view.x - 278.0  # sebelum kartu profil
	if view.y > view.x:  # potret: satu baris penuh di bawah tombol atas
		left = 16.0
		right = view.x - 16.0
		board.custom_minimum_size.x = right - left
	var place := func():
		var k := minf(1.0, (right - left) / maxf(board.size.x, 1.0))  # layar 16:9: dikecilkan supaya muat
		board.scale = Vector2(k, k)
		board.position = Vector2((left + right - board.size.x * k) / 2, 160 if view.y > view.x else 16)
	board.resized.connect(place)
	place.call()


# Kartu profil di kanan atas: wajah karakter, nama, babak, Edit Profil.
func _menu_card(view: Vector2) -> void:
	var board := PanelContainer.new()
	var style := Hias.wood(20)
	style.border_color = Color("c98a2e")
	board.add_theme_stylebox_override("panel", style)
	board.position = Vector2(16, 16) if _tall() else Vector2(view.x - 270, 16)
	board.size = Vector2(view.x - 32 - 132 if _tall() else 250.0, 10)
	if _tall():
		board.custom_minimum_size.y = 116
	root.add_child(board)
	var v := _box(board, true, 8)
	var row := _box(v, false, 10)
	var avatar := Screens.face(self, row, profile.char, profile.weapon, 76.0)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_refs.photo = Social.photo_box(avatar, Social.photo(self))  # foto Google menutupi wajah karakter
	menu_refs.star = _label(avatar, "", 17, true, GOLD)  # bintang penguasaan di sudut wajah
	menu_refs.star.size_flags_vertical = Control.SIZE_SHRINK_END
	menu_refs.star.add_theme_constant_override("outline_size", 6)
	var words := _box(row, true, 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_refs.name = _label(words, "", 24, false, INK)
	menu_refs.name.autowrap_mode = TextServer.AUTOWRAP_OFF
	menu_refs.name.clip_text = true
	menu_refs.stage = _label(words, "", 16, false, GOLD)
	menu_refs.stage.autowrap_mode = TextServer.AUTOWRAP_OFF
	menu_refs.stage.clip_text = true
	var framed := Meta.worn(profile, "frame")
	if not framed.is_empty():
		style.border_color = framed.color
		style.set_border_width_all(5)
	if Meta.title_of(profile) != "":
		var rank := _label(words, Meta.title_of(profile), 15, false, Color("f5d0fe"))
		rank.autowrap_mode = TextServer.AUTOWRAP_OFF
		rank.clip_text = true
	menu_refs.xp = _progress(words, Color("a78bfa"), 10)
	menu_refs.xp.max_value = 1.0
	menu_refs.xp.step = 0.0
	board.name = "KartuProfil"
	if not _tall():
		menu_refs.chips = _box(v, false, 6)
		var edit := _button(v, "Edit Profil", Social.profile.bind(self), "user", "violet")
		edit.custom_minimum_size.y = 46
		edit.add_theme_font_size_override("font_size", 20)
		return
	board.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			Sfx.play("tap")
			Social.profile(self))
	for part in board.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _menu_logo() -> void:
	var down := Vector2(get_viewport().get_visible_rect().size.x / 2.0 - 166.0, 130) if _tall() else Vector2.ZERO
	for leaf in [[Vector2(2, 108), -0.9], [Vector2(228, 112), 0.9], [Vector2(4, 184), -1.7], [Vector2(232, 186), 1.7]]:
		var t := _picture(root, "leaf", 74)
		t.position = leaf[0] + down
		t.pivot_offset = Vector2(37, 37)
		t.rotation = leaf[1]
	for line in [["RIMBA", 118.0, 32.0], ["TYCOON", 172.0, 32.0]]:  # sama lebar dan rata tengah, sejajar dengan pita
		var l := _label(root, line[0], 62, false, GOLD)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_font_override("font", bold)
		l.add_theme_color_override("font_outline_color", Color("7c2d12"))
		l.add_theme_constant_override("outline_size", 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(268, 70)
		l.position = Vector2(line[2], line[1] - 8) + down
	var tag := _art(root, Vector2(32, 250) + down, Vector2(268, 30), Hias.ribbon.bind(false))
	var words := _text(tag, Vector2.ZERO, Vector2(268, 30), 15, Color("fde68a"))
	words.text = "PETUALANGAN & TYCOON RIMBA"


# Empat tombol lebar di papan kayu kiri.
func _menu_board(view: Vector2) -> void:
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", Hias.wood(22))
	var tall := view.y > view.x
	board.position = Vector2(16, view.y - 150) if tall else Vector2(22, 298)
	board.size = Vector2(view.x - 32 if tall else 266.0, 10)
	root.add_child(board)
	var v := _box(board, not tall, 10)
	for item in [["MARKAS", Screens.camp.bind(self), "markas", "blue", "markas"], ["BEKAL", _menu_gear, "bag", "gold", "bekal"],
			["SOSIAL", _menu_social, "sosial", "red", "sosial"], ["PRESTASI", _menu_awards, "trophy", "violet", "prestasi"]]:
		var b := _button(v, item[0], item[1], "", item[3])
		Hias.shine(b)
		b.icon = Hias.art(item[2])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 46)
		b.custom_minimum_size.y = 92.0 if tall else minf(64.0, (view.y - 438) / 4.0)
		b.add_theme_font_size_override("font_size", 20 if tall else 26)
		if tall:
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		if item[4] != "":
			menu_refs["badge_" + item[4]] = Hias.badge(b, "")


func _menu_play(view: Vector2) -> void:
	var big := _button(root, "", Screens.play_menu.bind(self), "", "main")
	Hias.shine(big)
	var frame := _key(KINDS.main)
	frame.border_color = GOLD
	frame.set_border_width_all(7)
	frame.border_width_bottom = 12
	frame.set_corner_radius_all(24)
	for state in ["normal", "hover", "pressed"]:
		big.add_theme_stylebox_override(state, frame)
	var tall := view.y > view.x
	var at := Vector2(16, view.y - 290) if tall else Vector2(view.x - 326, view.y - 150)
	big.position = at
	big.size = Vector2(view.x - 32 if tall else 300.0, 112)
	var mid := (big.size.x - 300.0) / 2.0  # isi tombol tetap di tengah saat tombolnya lebar
	_icon(big, "play", Vector2(24 + mid, 26), 58, Color("fef9c3"))
	var word := _text(big, Vector2(88 + mid, 8), Vector2(200, 92), 68, Color("fef9c3"))
	word.text = "MAIN"
	word.add_theme_color_override("font_outline_color", Color("14532d"))
	word.add_theme_constant_override("outline_size", 14)
	var tag := _art(root, at + Vector2(36 + mid, 100), Vector2(228, 30), Hias.ribbon.bind(false))
	_art(tag, Vector2(14, 3), Vector2(200, 24), func(c: Control): c.draw_style_box(_flat(Color(0.03, 0.05, 0.12, 0.85), 8), Rect2(Vector2.ZERO, c.size)))
	var start_text: Label = _text(tag, Vector2.ZERO, Vector2(228, 30), 17, Color("fff27a"))
	start_text.text = "MULAI PETUALANGAN"
	start_text.add_theme_color_override("font_outline_color", Color("101a3a"))
	start_text.add_theme_constant_override("outline_size", 9)


# ---------- Mode LIVE: saklar, pengaturan, hasil ----------
const LIVE_NAMES := {"bertahan": "Bertahan", "api": "Jaga Api Unggun", "buru": "Perburuan Bos"}
const LIVE_FX_NAMES := {"jurus_10": "JURUS +10%", "nyawa": "Nyawa pulih", "senjata_emas": "Senjata Emas", "bom_perisai": "Bom + Perisai", "demam_rimba": "Demam Rimba",
	"musuh_elit": "MUSUH elit", "magnet": "Magnet", "perisai": "Perisai", "kera_penjarah": "Kera Penjarah", "jam_beku": "Jam beku"}
const LIVE_DOT := {"mati": Color("94a3b8"), "menghubungkan": Color("fbbf24"), "terhubung": Color("4ade80"), "putus": Color("f87171")}


func _menu_live(view: Vector2) -> void:
	var tall := view.y > view.x
	var x := view.x - 326.0
	var y := view.y - 212.0
	if tall:
		x = view.x - 238.0
		y = view.y - 346.0
	var state: String = live.state if live else "mati"
	var line := _label(root, "", 15, false, DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.position = Vector2(x - 68 if tall else x + 4, y - 24)
	line.size = Vector2(290 if tall else 296, 22)
	if live_mode:
		line.text = "● %s%s" % [Live.STATES[state], "  ·  " + str(live.error) if live and live.error != "" else ""]
		line.add_theme_color_override("font_color", LIVE_DOT[state])
		line.add_theme_constant_override("outline_size", 6)
		line.add_theme_color_override("font_outline_color", Color.BLACK)
	var plain := _button(root, "BIASA", _live_switch.bind(false), "", "soft" if live_mode else "main")
	var feed := _button(root, "LIVE", _live_switch.bind(true), "video", "red" if live_mode else "soft")
	var gear := _button(root, "", show_live, "settings", "soft")
	gear.disabled = not live_mode
	plain.name = "Biasa"
	feed.name = "Live"
	gear.name = "AturLive"
	for part in [[plain, 0.0, 80.0 if tall else 112.0], [feed, 84.0 if tall else 118.0, 88.0 if tall else 112.0], [gear, 176.0 if tall else 236.0, 46.0 if tall else 64.0]]:
		if tall:
			part[0].add_theme_font_size_override("font_size", 16)
			part[0].custom_minimum_size.y = 0
		part[0].position = Vector2(x + part[1], y)
		part[0].size = Vector2(part[2], 40 if tall else 50)


func _live_sync() -> void:
	if playing:
		_live_board()
		return
	var wrap = menu_groups.get("live")
	if not is_instance_valid(wrap):
		return
	for old in wrap.get_children():
		wrap.remove_child(old)
		old.queue_free()
	var real := root
	root = wrap
	_menu_live(real.get_viewport_rect().size)
	root = real
	var box := Rect2()
	var first := true
	for child in wrap.get_children():
		if child is Control:
			var r := Rect2(child.position, child.size.max(child.get_combined_minimum_size()) * child.scale)
			box = r if first else box.merge(r)
			first = false
	wrap.set_meta("bounds", box)
	wrap.pivot_offset = box.get_center()


# Hanya di menu utama; ronde yang berjalan tidak bisa berganti sisi.
func _live_switch(on: bool) -> void:
	if playing or on == live_mode:
		return
	Sfx.play("sakelar")
	if not on:
		_live_off()
		return
	live_mode = true
	live_store = Live.load_store()
	live = Live.new()
	live.name = "Live"
	live.changed.connect(_live_sync)
	add_child(live)
	_live_sync()
	show_live()


# Kembali ke BIASA: sambungan ditutup, antrean kosong, tidak ada node yang tersisa.
func _live_off() -> void:
	live_mode = false
	if live:
		live.stop()
		live.queue_free()
		live = null
	live_feed.clear()
	live_stats = {"who": {}, "fx": {}}
	if overlay and last_popup.begins_with("live"):
		close_popup()
	_live_sync()


func _live_end() -> void:
	live_run = false
	if not real_profile.is_empty():
		profile = real_profile
		real_profile = {}


# Kartu mode yang belum didukung LIVE: tawarkan pindah ke BIASA.
func live_ask(title: String) -> void:
	var v := popup("Hanya Mode Biasa", 640)
	last_popup = "live_ask"
	_label(v, "%s belum tersedia di Mode LIVE (yang ada: Bertahan, Jaga Api Unggun, Perburuan Bos). Beralih ke BIASA?" % title, 20)
	var row := _footer()
	_button(row, "Batal", close_popup, "x")
	_button(row, "Beralih ke BIASA", func():
		close_popup()
		_live_switch(false), "play", "main")


func show_live() -> void:
	if not live_mode or not live:
		return
	var v := popup("Pengaturan LIVE", 840)
	last_popup = "live"
	var list := _scroll(v, 360)
	_label(list, "Hubungkan ke live-server di laptop (lihat live-server/README.md). Alamat dan username tersimpan; kode pairing hanya di layar ini.", 17, true, DIM)
	if OS.has_feature("web"):
		_label(list, "Versi web: browser menolak ws:// ke IP lain. Pakai wss://, atau ws://localhost di laptop server.", 15, true, GOLD)
	var fields := {}
	for row in [["url", "Alamat server (ws://IP:8080 atau wss://...)", live_store.url], ["code", "Kode pairing (dari layar server)", live.code], ["user", "Username TikTok (tanpa @)", live_store.user]]:
		_label(list, row[1], 15, false, DIM)
		var edit := LineEdit.new()
		edit.name = row[0]
		edit.text = str(row[2])
		edit.max_length = 200 if row[0] == "url" else 40
		edit.custom_minimum_size.y = 46
		list.add_child(edit)
		fields[row[0]] = edit
	var status := _label(list, "", 18, true, GOLD)
	var refresh := func():
		status.text = "Status: %s%s" % [Live.STATES[live.state], "  ·  " + str(live.error) if live.error != "" else ""]
	refresh.call()
	live.changed.connect(refresh)
	status.tree_exiting.connect(func():
		if live and live.changed.is_connected(refresh):
			live.changed.disconnect(refresh))
	_label(list, "Saran saat siaran: GRAFIS Hemat dan 30 FPS (Pengaturan > Tampilan). Tidak diubah otomatis.", 16, true, DIM)
	var row := _footer()
	_button(row, "Hubungkan", func():
		live_store.url = fields.url.text.strip_edges()
		live_store.user = fields.user.text.strip_edges().trim_prefix("@")
		Live.save_store(live_store)
		live.start(live_store.url, fields.code.text, live_store.user)
		_live_sync(), "play", "main")
	_button(row, "Putuskan", func():
		live.stop()
		_live_sync(), "x", "red")
	_button(row, "Tes Efek", show_live_test, "flame", "violet")


func show_live_test() -> void:
	if not live:
		return
	var v := popup("Tes Efek", 760)
	last_popup = "live_test"
	var list := _scroll(v, 380)
	_label(list, "Mencoba efek tanpa server. Efek masuk antrean yang sama dengan penonton asli dan jalan saat ronde LIVE sedang bermain.", 17, true, DIM)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	list.add_child(grid)
	for fx in Game.LIVE_FX:
		var b := _button(grid, LIVE_FX_NAMES[fx], func():
			live.push({"v": 1, "id": "tes-%d" % Time.get_ticks_msec(), "type": "gift", "user": "Tes", "gift": "Tes", "count": 1, "coins": 0, "effect": fx, "params": {"dur": 8}})
			_toast("%s masuk antrean%s" % [LIVE_FX_NAMES[fx], "" if live_run else " (jalan saat ronde LIVE)"]), "", "soft")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 52


# Satu efek penonton masuk ke aturan; ditunda bila batas MUSUH penuh.
func _live_apply(item: Dictionary) -> void:
	var out := game.apply({"t": "live", "fx": item.effect, "user": item.user, "dur": item.dur, "at": world.pos2()})
	if out.any(func(e): return e.e == "live_wait"):
		live.hold(item)
		return
	for i in int(item.n) - 1:  # JURUS yang digabung
		game.apply({"t": "live", "fx": item.effect, "user": item.user, "dur": item.dur, "at": world.pos2()})
	_react(out)
	var who: String = item.user if item.user != "" else "Penonton"
	if live_stats.who.has(who) or live_stats.who.size() < 200:
		live_stats.who[who] = int(live_stats.who.get(who, 0)) + maxi(int(item.coins), 1)
	live_stats.fx[item.effect] = int(live_stats.fx.get(item.effect, 0)) + 1
	var what: String = {"gift": "%s x%d" % [item.gift, item.count], "like": "Like", "follow": "Follow", "comment": "Komentar"}[item.type]
	live_feed.push_front("%s · %s · %s" % [who.left(12), what.left(18), LIVE_FX_NAMES[item.effect]])
	if live_feed.size() > 3:
		live_feed.pop_back()
	_live_board()


# Papan Kabar LIVE di HUD: baris atas status dan 3 pendukung teratas, tiga baris kabar terbaru.
func _live_board() -> void:
	if live_rows.is_empty() or not is_instance_valid(live_rows[0]):
		return
	var state: String = live.state if live else "mati"
	var top: Array = live_stats.who.keys()
	top.sort_custom(func(a, b): return live_stats.who[a] > live_stats.who[b])
	var line := "● %s" % Live.STATES[state]
	if not live_fx_on:
		line += " · jeda"
	if not top.is_empty():
		line += "  ·  " + " ".join(top.slice(0, 3).map(func(n): return "%s %d" % [str(n).left(7), live_stats.who[n]]))
	live_rows[0].text = line
	live_rows[0].add_theme_color_override("font_color", LIVE_DOT[state])
	for i in 3:
		live_rows[i + 1].text = live_feed[i] if i < live_feed.size() else ""


func _live_results(stars: int, fainted: bool) -> void:
	var s: Dictionary = game.s
	var how := mode
	var before := int(live_store.best.get(how, 0))
	var record: bool = int(s.score) > before
	if record:
		live_store.best[how] = int(s.score)
		Live.save_store(live_store)
	Sfx.play("win" if (stars > 0 or how == "bertahan") and not fainted else "lose")
	var v := popup("Sesi LIVE selesai", 780, false)
	last_popup = "live_hasil"
	_label(v, "%s  ·  skor %d%s" % [LIVE_NAMES[how], s.score, "  ·  REKOR LIVE BARU" if record else "  ·  rekor LIVE %d" % before], 24, true, GOLD)
	_label(v, "Lama %d detik  ·  MUSUH kalah %d  ·  efek penonton %d" % [int(s.elapsed), s.kills, s.live_n], 19, true, INK)
	var top: Array = live_stats.who.keys()
	top.sort_custom(func(a, b): return live_stats.who[a] > live_stats.who[b])
	_label(v, "Pendukung teratas", 18, false, DIM)
	for i in 3:
		_label(v, "%d. %s  ·  %d" % [i + 1, str(top[i]), live_stats.who[top[i]]] if i < top.size() else "%d. -" % (i + 1), 20, false)
	var fx_top: Array = live_stats.fx.keys()
	fx_top.sort_custom(func(a, b): return live_stats.fx[a] > live_stats.fx[b])
	_label(v, "Efek terbanyak: %s" % ("%s (%d×)" % [LIVE_FX_NAMES[fx_top[0]], live_stats.fx[fx_top[0]]] if not fx_top.is_empty() else "belum ada"), 19, true, INK)
	_label(v, "Sesi LIVE: progres biasa tidak berubah", 19, true, Color("5eead4"))
	var row := _footer()
	_button(row, "Menu", show_menu, "arrow-left")
	_button(row, "Main lagi", start.bind(level_arg(), how), "refresh-cw", "main")


# Segarkan angka, nama, dan lencana menu (sesudah belanja, ambil hadiah, atau seiring waktu).
func _sync_menu() -> void:
	if playing or not menu_refs.has("name") or not is_instance_valid(menu_refs.name):
		return
	for key in ["coins", "wood", "coal", "gold", "kristal"]:
		menu_refs[key].text = str(profile[key])
	var mastered := Meta.mastery_level(profile, profile.char)
	menu_refs.name.text = Social.my_name()
	if is_instance_valid(menu_refs.get("photo")):
		menu_refs.photo.texture = Social.photo(self)
	menu_refs.stage.text = "Lv %d  ·  Babak %d" % [Meta.level_of(profile), Sfx.opt.unlocked]
	menu_refs.star.text = "★%d" % mastered if mastered > 0 else ""
	var lv := Meta.level_of(profile)
	menu_refs.xp.value = 1.0 if lv >= Data.LEVEL_MAX else float(profile.xp - Meta.xp_for(lv - 1)) / (Meta.xp_for(lv) - Meta.xp_for(lv - 1))
	var chips = menu_refs.get("chips")  # hanya kartu lanskap
	if is_instance_valid(chips):
		for old in chips.get_children():
			old.queue_free()
		for chip in [["Teman %d" % profile.friends.size(), Color("38bdf8")], ["Rekor %d" % Meta.best(profile), Color("facc15")]]:
			var badge := PanelContainer.new()
			var tint := StyleBoxFlat.new()
			tint.bg_color = Color(chip[1], 0.22)
			tint.border_color = chip[1]
			tint.set_border_width_all(2)
			tint.set_corner_radius_all(12)
			tint.content_margin_left = 8
			tint.content_margin_right = 8
			tint.content_margin_top = 1
			tint.content_margin_bottom = 1
			badge.add_theme_stylebox_override("panel", tint)
			badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # dua lencana sama lebar, penuh selebar kartu
			var text := _label(badge, chip[0], 15, true, chip[1])
			text.autowrap_mode = TextServer.AUTOWRAP_OFF
			chips.add_child(badge)
	Meta.weekly(profile, Screens.week())  # lencana tidak memakai misi minggu lalu
	var login_due := Meta.prestasi_badge(profile, Screens.today(), Screens.day())
	var counts := Meta.notices(profile, Screens.today(), int(Time.get_unix_time_from_system()))
	counts.prestasi = login_due
	counts.sosial = requests.size()
	counts.bekal += Meta.points(profile)
	for key in counts:
		var badge: Label = menu_refs["badge_" + key]
		badge.text = Meta.badge_text(counts[key])
		badge.visible = counts[key] > 0


func _menu_gear() -> void:
	Screens.category(self, "Bekal", [
		["Toko", "Jual hasil, beli upgrade", "cart", "gold", Screens.shop.bind(self), Meta.notices(profile, Screens.today(), 0).bekal],
		["Karakter", "%d tokoh, sebagian punya jurus sendiri" % Data.CHARS.size(), "user", "blue", Screens.characters.bind(self)],
		["Senjata & jurus", "Sesuai karakter yang dipakai", "swords", "red", Screens.weapons.bind(self)],
		["Preset", "Simpan 3 susunan karakter, senjata, peliharaan, jimat", "check", "soft", Screens.presets.bind(self)],
		["Ringkasan kekuatan", "SERANG, nyawa, tas, dan asal angkanya", "swords", "gold", Screens.stats.bind(self)],
		["Pohon Skill", "Level %d, poin tersisa %d" % [Meta.level_of(profile), Meta.points(profile)], "book-open", "violet", Screens.skills.bind(self), Meta.points(profile)]], _menu_gear)


func _menu_social() -> void:
	Screens.category(self, "Sosial", [
		["Mabar", "Lomba skor bareng teman", "swords", "red", Social.lobby.bind(self)],
		["Teman", "Tambah teman, konfirmasi, undang lewat medsos", "user", "blue", Social.friends.bind(self), requests.size()],
		["Profil", "Nama, semboyan, kode teman", "user", "violet", Social.profile.bind(self)]], _menu_social)


func _menu_awards() -> void:
	Screens.category(self, "Prestasi", [
		["Misi", "Ambil hadiah koin", "book-open", "violet", Screens.missions.bind(self), Meta.notices(profile, Screens.today(), 0).prestasi],
		["Login 7 hari", "Hadiah harian berurutan", "check", "gold", Screens.login.bind(self), 1 if Meta.login_state(profile, Screens.day()).ready else 0],
		["Koleksi", "MUSUH dan bos yang pernah dikalahkan", "swords", "red", Screens.bestiary.bind(self)],
		["Pet", "Pet yang kamu punya dan pakai", "eye", "gold", Screens.pets.bind(self)],
		["Rekor", "Bandingkan dengan teman dan semua pemain", "trophy", "gold", Screens.records.bind(self)],
		["Catatan Rimba", "Yang terjadi belakangan ini", "book-open", "blue", show_notes]], _menu_awards)


# Kotak tak terlihat dengan gambar sendiri.
func _art(parent: Node, at: Vector2, area: Vector2, painter := Callable()) -> Control:
	var c := Control.new()
	c.position = at
	c.size = area
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if painter.is_valid():
		c.draw.connect(painter.bind(c))
	parent.add_child(c)
	return c


func _text(parent: Node, at: Vector2, area: Vector2, size: int, color := INK) -> Label:
	var l := _label(parent, "", size, true, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", bold)
	l.add_theme_constant_override("outline_size", 7)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = at
	l.size = area
	return l


func _icon(parent: Node, icon: String, at: Vector2, size: float, color := GOLD) -> void:
	var picture := TextureRect.new()
	picture.texture = load("res://icons/%s.svg" % icon)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = at
	picture.size = Vector2.ONE * size
	picture.modulate = color
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)


func _plate(radius: int) -> StyleBoxFlat:
	var s := _flat(Color(0.05, 0.08, 0.19, 0.85), radius)
	s.set_border_width_all(2)
	s.border_color = Color(GOLD, 0.9)
	return s


# Bagian HUD yang bisa diatur: [nama, boleh disembunyikan].
const HUD_PARTS := {"live": ["Kabar LIVE", true], "stick": ["Joystick", false], "chop": ["SERANG", false], "pause": ["Jeda", false], "skill": ["JURUS", true], "dash": ["HINDAR", true],
	"jump": ["LOMPAT", true], "nyawa": ["Nyawa & SERANG", true], "pita": ["Pita Tujuan & Skor", true], "bos": ["Bilah Nyawa Bos", true], "peta": ["Peta Kecil", true],
	"fps": ["Info FPS & RAM", true], "pesan": ["Pesan Pita", true], "toko": ["TOKO / CHAT / INFO", true]}
const HUD_CONTEXTS := ["Standar", "Lawan Bos", "Mabar & Toko"]
const HUD_GRID := 40
# Preset "Jempol Dekat": tombol aksi lebih besar dan rapat ke sudut, info atas diringkas.
const HUD_THUMB := {"chop": [5.0, 5.0, 1.2, true], "skill": [10.0, -25.0, 1.2, true], "dash": [0.0, -13.0, 1.2, true], "jump": [0.0, -4.0, 1.2, true],
	"stick": [0.0, 0.0, 1.1, true], "nyawa": [0.0, 0.0, 0.85, true], "pita": [0.0, 0.0, 0.85, true], "peta": [0.0, 0.0, 0.85, true]}


# Sepasang bagian yang saling menutupi lebih dari seperempat bagian terkecil; [] bila aman.
func hud_clash(keys: Array) -> Array:
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a := hud_rect(keys[i])
			var b := hud_rect(keys[j])
			if BUTTONS.has(keys[i]) and BUTTONS.has(keys[j]):  # tombol bulat: cukup jaraknya
				if a.get_center().distance_to(b.get_center()) < (a.size.x + b.size.x) * 0.42:
					return [keys[i], keys[j]]
			elif hud_cfg(keys[i])[3] and hud_cfg(keys[j])[3] and a.intersection(b).get_area() > 0.25 * minf(a.get_area(), b.get_area()):
				return [keys[i], keys[j]]
	return []
var hud_groups := {}  # kunci -> wadah bagian HUD (tombol bulat dan joystick tidak pakai wadah)
var hud_edit := false


# [geser x, geser y, besar, tampil] dari posisi bawaan. Simpanan lama 4 tombol [x, y, besar] dibaca apa adanya.
func hud_cfg(key: String) -> Array:
	var saved: Array = Sfx.opt.hud.get(key, [])
	if saved.size() == 3 and BUTTONS.has(key):
		var base: Vector2 = BUTTONS[key][0]
		return [saved[0] - base.x, saved[1] - base.y, clampf(saved[2], 0.5, 1.5), true]
	if saved.size() != 4:
		return [0.0, 0.0, 1.0, true]
	return [float(saved[0]), float(saved[1]), clampf(saved[2], 0.5, 1.5), bool(saved[3]) or not HUD_PARTS[key][1]]


func stick_home() -> Vector2:
	var view := root.get_viewport_rect().size
	var cfg := hud_cfg("stick")
	var r: float = 107.0 * cfg[2]
	return (Vector2(170, view.y - 170) + Vector2(cfg[0], cfg[1])).clamp(Vector2.ONE * r, view - Vector2.ONE * r)


func _group_bounds(wrap: Control) -> Rect2:
	var box := Rect2()
	var first := true
	for child in wrap.get_children():
		if child is Control and child.name != "panel_chat":
			var r := Rect2(child.position, child.size)
			box = r if first else box.merge(r)
			first = false
	return box


# Terapkan pengaturan pemain ke satu bagian; bagian tidak pernah keluar layar.
func _hud_apply(key: String) -> void:
	var cfg := hud_cfg(key)
	var shown: bool = cfg[3] or hud_edit or mode == "ajar"
	if BUTTONS.has(key):
		var button: Control = {"chop": chop_btn, "skill": skill_btn, "dash": dash_btn, "jump": jump_btn}[key]
		var spot := hud_spot(key)
		button.pivot_offset = button.size / 2
		button.position = spot[0] - button.size / 2
		if hud_edit:  # di editor ukurannya diperbesar saja; dibangun ulang saat selesai
			button.scale = Vector2.ONE * (spot[1] * 2.0 / button.size.x)
		button.visible = shown
		button.self_modulate.a = 1.0 if cfg[3] else 0.35
	elif key == "stick":
		var home := stick_home()
		for part in [stick_base, stick_knob]:
			part.pivot_offset = part.size / 2
			part.scale = Vector2.ONE * cfg[2]
			part.position = home - part.size / 2
	elif key == "fps":
		_place_meter(false)
		if hud_edit:
			fps_label.visible = true
			fps_label.modulate.a = 1.0 if cfg[3] else 0.35
			if fps_label.text == "":
				fps_label.text = "FPS 60  ·  16 ms/frame"
		else:
			fps_label.modulate.a = 1.0
			fps_label.visible = cfg[3] and (Sfx.opt.meter or Sfx.opt.fps)
	elif hud_groups.has(key) and is_instance_valid(hud_groups[key]):
		var wrap: Control = hud_groups[key]
		var box: Rect2 = wrap.get_meta("bounds")
		var view := root.get_viewport_rect().size
		wrap.pivot_offset = box.get_center()
		wrap.scale = Vector2.ONE * cfg[2]
		var half: Vector2 = box.size * cfg[2] / 2.0
		var centre: Vector2 = (box.get_center() + Vector2(cfg[0], cfg[1])).clamp(half, (view - half).max(half))
		wrap.position = centre - box.get_center()
		wrap.visible = shown and (key != "live" or live_run or hud_edit)
		wrap.modulate.a = 1.0 if cfg[3] else 0.35


# Kotak sebuah bagian di layar, untuk dipilih di editor.
func hud_rect(key: String) -> Rect2:
	if BUTTONS.has(key):
		var spot := hud_spot(key)
		return Rect2(spot[0] - Vector2.ONE * spot[1], Vector2.ONE * spot[1] * 2.0)
	if key == "stick":
		var r: float = 107.0 * hud_cfg(key)[2]
		return Rect2(stick_home() - Vector2.ONE * r, Vector2.ONE * r * 2.0)
	if key == "fps":
		return Rect2(fps_label.position, fps_label.size * fps_label.scale)
	if key == "pesan":
		var cfg := hud_cfg(key)
		var size: Vector2 = Vector2(430, 50) * cfg[2]
		var centre := (Vector2(root.get_viewport_rect().size.x / 2, 190) + Vector2(cfg[0], cfg[1])).clamp(size / 2, root.get_viewport_rect().size - size / 2)
		return Rect2(centre - size / 2, size)
	var wrap: Control = hud_groups[key]
	var box: Rect2 = wrap.get_meta("bounds")
	var pivot := wrap.pivot_offset
	return Rect2(wrap.position + pivot + (box.position - pivot) * wrap.scale.x, box.size * wrap.scale.x)


func hud_spot(key: String) -> Array:
	var base: Array = BUTTONS[key]
	var view := get_viewport().get_visible_rect().size
	var cfg := hud_cfg(key)
	var radius: float = base[1] * cfg[2]
	var at: Vector2 = (view + base[0] + Vector2(cfg[0], cfg[1])).clamp(Vector2.ONE * radius, view - Vector2.ONE * radius)
	return [at, radius, float(cfg[2])]


func medal(key: String, parent: Node) -> Control:
	var spot := hud_spot(key)
	var base: Array = BUTTONS[key]
	var m := Hias.Medal.make(spot[1], KINDS[base[2]], base[3], base[4], bold)
	m.position = spot[0] - m.size / 2
	parent.add_child(m)
	return m


func _hud() -> void:
	_screen()
	_place_meter(false)
	var view := root.get_viewport_rect().size
	fog = ColorRect.new()  # kabut gangguan dari lawan mabar
	fog.color = Color(0.82, 0.86, 0.92, 0.0)
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fog)
	flash = ColorRect.new()  # kilat layar saat terpukul / jurus
	flash.color = Color(0, 0, 0, 0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	# kiri atas: hati, batang nyawa, nama daerah / combo, kekuatan serang
	var frame := _art(root, Vector2(56, 24), Vector2(190, 34), func(c: Control): c.draw_style_box(_plate(10), Rect2(Vector2.ZERO, c.size)))
	hp_bar = _progress(frame, KINDS.red, 26)
	hp_bar.position = Vector2(12, 4)
	hp_bar.size = Vector2(174, 26)
	hud_hearts = _text(frame, Vector2(12, 0), Vector2(174, 34), 19)
	var heart := Hias.Medal.make(34, KINDS.red, "heart", "", bold)
	heart.position = Vector2(12, 8)
	root.add_child(heart)
	var from := root.get_child_count()
	var badge := _art(root, Vector2(66, 62), Vector2(168, 30), func(c: Control): c.draw_style_box(_plate(8), Rect2(Vector2.ZERO, c.size)))
	hud_combo = _text(badge, Vector2(4, 0), Vector2(160, 30), 17, GOLD)
	_icon(root, "swords", Vector2(72, 98), 20, Color("e2e8f0"))
	hud_attack = _text(root, Vector2(96, 96), Vector2(140, 24), 15)
	demam_bar = _art(root, Vector2(12, 124), Vector2(200, 20), _draw_demam)
	var nyawa_parts: Array = [frame, heart] + root.get_children().slice(from - 1).filter(func(n): return n != heart)

	# tengah atas: pita bersayap berisi waktu, skor, dan tujuan; di bawahnya isi kantong
	var wide := minf(560.0, view.x - 560.0)
	var left_x := (view.x - wide) / 2
	var banner := _art(root, Vector2(left_x, 14), Vector2(wide, 46), Hias.ribbon)
	_icon(banner, "timer", Vector2(26, 11), 24, Color("e2e8f0"))
	hud_time = _text(banner, Vector2(52, 0), Vector2(wide * 0.22, 46), 24)
	var coin_x := wide * 0.36
	_picture(banner, "coins", 28).position = Vector2(coin_x - 2, 9)
	hud_score = _text(banner, Vector2(coin_x + 26, 0), Vector2(wide * 0.24, 46), 26, GOLD)
	hud_goal = _text(banner, Vector2(wide * 0.67, 0), Vector2(wide * 0.31, 46), 18, Color("fde68a"))
	for x in [wide * 0.32, wide * 0.655]:
		_art(banner, Vector2(x, 8), Vector2(2, 30), func(c: Control): c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(GOLD, 0.6)))
	var strip := _art(root, Vector2(left_x + 20, 62), Vector2(wide - 40, 28), func(c: Control): c.draw_style_box(_plate(9), Rect2(Vector2.ZERO, c.size)))
	var stock := Hias.Stock.new()
	stock.size = strip.size
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(stock)
	hud_bag = stock
	goal_bar = _progress(root, GOLD, 8)
	goal_bar.position = Vector2(left_x + 40, 94)
	goal_bar.size = Vector2(wide - 80, 8)
	goal_bar.visible = mode == "babak"
	boss_bar = _progress(root, GOLD, 22)  # nyawa bos di atas layar
	boss_bar.position = Vector2(left_x + 40, 140)
	boss_bar.size = Vector2(wide - 80, 22)
	boss_bar.step = 0.0
	boss_bar.visible = false
	boss_title = _text(boss_bar, Vector2.ZERO, boss_bar.size, 16, Color("fff7ed"))
	weak_bar = _progress(boss_bar, Color("ffd66b"), 6)  # hitung mundur titik lemah
	weak_bar.position = Vector2(0, 23)
	weak_bar.size = Vector2(boss_bar.size.x, 6)
	weak_bar.max_value = Data.RAYA_OPEN
	weak_bar.step = 0.0
	weak_bar.visible = false
	hud_power = _text(root, Vector2(left_x, 104), Vector2(wide, 24), 14, Color("7dd3fc"))

	# kanan atas: TOKO dan jeda
	var pause := Button.new()
	pause.position = Vector2(view.x - 80, 16)
	pause.size = Vector2(64, 64)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		pause.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pause.pressed.connect(func():
		Sfx.play("tap")
		show_pause())
	pause.add_child(Hias.Medal.make(32, KINDS.blue, "pause", "", bold))
	root.add_child(pause)
	if true:  # selalu dibuat: editor HUD perlu pratinjaunya
		var shop := _button(root, "TOKO", _field_shop, "cart", "gold")
		var style := _key(Color("f97316"))
		style.border_color = GOLD
		style.set_border_width_all(4)
		style.border_width_bottom = 8
		for state in ["normal", "hover", "pressed"]:
			shop.add_theme_stylebox_override(state, style)
		shop.position = Vector2(view.x - 248, 20)
		shop.size = Vector2(154, 56)
		shop_arrow = _pointer(Vector2(view.x - 171, 86), PI)
		shop.visible = mode == "jelajah"
		toko_parts = [shop, shop_arrow]

	if true:  # quick-chat mabar: enam pesan siap pakai, tanpa menghentikan permainan
		var panel := GridContainer.new()
		panel.columns = 2
		panel.visible = false
		var chat := _button(root, "CHAT", func(): panel.visible = not panel.visible, "", "blue")
		chat.visible = racing
		panel.name = "panel_chat"
		toko_parts.append_array([chat, panel])
		chat.position = Vector2(view.x - 248, 20)
		chat.size = Vector2(154, 56)
		root.add_child(panel)
		panel.position = Vector2(view.x - 520, 90)
		for i in Data.QUICK_CHAT.size():
			var line := _button(panel, Data.QUICK_CHAT[i], func():
				panel.visible = false
				if mabar.say(i):
					world.chat_bubble(world.player, Data.QUICK_CHAT[i]), "", "soft")
			line.custom_minimum_size = Vector2(170, 56)

	board_label = _label(root, "", 20, false, GOLD)
	board_label.position = Vector2(20, 185)
	board_label.size = Vector2(260, 120)
	radar_y = 104.0
	radar = Hias.Radar.new()
	radar.m = self
	radar.position = Vector2(view.x - 166, radar_y)
	radar.size = Vector2(150, 150)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(radar)
	puzzle_btn = _button(root, "INFO", func():
		if game and game.s.has("puzzle"):
			Screens.puzzle_info(self, game.s.puzzle.type), "info", "blue")
	puzzle_btn.position = Vector2(view.x - 232, 22)  # di kiri tombol jeda, tidak menimpa peta dan tombol aksi
	puzzle_btn.size = Vector2(140, 54)
	puzzle_btn.visible = false
	build_btn = _button(root, "", _build_near, "hammer", "gold")
	build_btn.position = Vector2(view.x / 2 - 190, view.y - (440 if view.y > view.x else 150))
	build_btn.size = Vector2(380, 62)
	build_btn.visible = false
	send_btn = _button(root, "", func(): _react(game.apply({"t": "kirim"})), "swords", "blue")
	send_btn.position = Vector2(view.x / 2 - 150, view.y - (512 if view.y > view.x else 222))
	send_btn.size = Vector2(300, 58)
	send_btn.visible = false
	edge = _art(root, Vector2.ZERO, view, _draw_edge)
	chop_btn = medal("chop", root)
	skill_btn = medal("skill", root)
	skill_label = skill_btn.get_child(0)
	jump_btn = medal("jump", root)
	dash_btn = medal("dash", root)
	skill_btn.draw.connect(_draw_rage.bind(skill_btn))
	guide_arrow = _pointer(Vector2.ZERO, 0.0)
	stick_base = Hias.Stick.new()
	stick_base.size = Vector2.ONE * 214
	stick_knob = Hias.Stick.new()
	stick_knob.knob = true
	stick_knob.size = Vector2.ONE * 84
	for part in [stick_base, stick_knob]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(part)
	live_panel = _art(root, Vector2(16, 176), Vector2(310, 104), func(c: Control): c.draw_style_box(_plate(10), Rect2(Vector2.ZERO, c.size)))
	live_rows = []
	for i in 4:
		var row: Label = _text(live_panel, Vector2(10, 4 + 24 * i), Vector2(292, 22), 15, GOLD if i == 0 else INK)
		row.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.clip_text = true
		live_rows.append(row)
	hud_groups = {}
	for group in [["live", [live_panel]], ["nyawa", nyawa_parts], ["pita", [banner, strip, goal_bar, hud_power]], ["bos", [boss_bar]], ["peta", [radar]],
			["pause", [pause]], ["toko", toko_parts + [puzzle_btn]]]:
		var wrap := Control.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(wrap)
		for node in group[1]:
			node.reparent(wrap, false)
		wrap.set_meta("bounds", _group_bounds(wrap))
		hud_groups[group[0]] = wrap
	_refresh_hud()
	for key in HUD_PARTS:
		_hud_apply(key)
	if hud_edit or not live_run:
		for i in 4:
			live_rows[i].text = ["● Terhubung  ·  Ayu 120 Budi 50", "Ayu · Mawar x5 · Senjata Emas", "Budi · Like · Magnet", "Cici · Follow · Perisai"][i] if hud_edit else ""
	else:
		_live_board()


# Editor HUD: semua bagian bisa dipilih, digeser, diubah ukuran, dan disembunyikan (cara pakai sama dengan Atur halaman utama).
func show_layout() -> void:
	close_popup()
	if not playing:  # dari menu: bangun HUD contoh sebagai latar
		mode = "babak"
		look = profile.duplicate(true)
		game = Game.new()
		game.setup(1, 1, profile, mode)
		_hud()
	hud_edit = true
	get_tree().call_group("pesan", "queue_free")
	var view := root.size
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	overlay = Control.new()
	overlay.theme = theme
	overlay.set_meta("tata", true)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.tree_exited.connect(layer.queue_free)
	layer.add_child(overlay)
	_fit(layer)
	var picked := ["chop"]
	var held := [false]
	var context := [0]
	var undo: Array = []
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.12, 0.35)
	_cover(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	var usable := func(key: String) -> bool:
		return (key != "bos" or context[0] == 1) and (key != "toko" or context[0] == 2)
	var box := _art(overlay, Vector2.ZERO, Vector2.ZERO, func(c: Control):
		if hud_snap:
			for x in range(0, int(view.x), HUD_GRID):
				c.draw_line(Vector2(x, 0), Vector2(x, view.y), Color(1, 1, 1, 0.08))
			for y in range(0, int(view.y), HUD_GRID):
				c.draw_line(Vector2(0, y), Vector2(view.x, y), Color(1, 1, 1, 0.08))
		if usable.call("pesan"):
			var r := hud_rect("pesan")
			c.draw_rect(r, Color(0.1, 0.12, 0.3, 0.8 if hud_cfg("pesan")[3] else 0.3))
			c.draw_string(bold, r.position + Vector2(0, r.size.y * 0.66), "Contoh pesan pertempuran", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(18 * hud_cfg("pesan")[2]), GOLD)
		for key in HUD_PARTS:
			if usable.call(key):
				c.draw_rect(hud_rect(key), Color(1, 1, 1, 0.4), false, 2.0)
		c.draw_rect(hud_rect(picked[0]).grow(6.0), GOLD, false, 6.0))
	var pulse := box.create_tween().set_loops()
	pulse.tween_property(box, "modulate:a", 0.45, 0.45)
	pulse.tween_property(box, "modulate:a", 1.0, 0.45)
	var sample_world := func() -> void:  # isi contoh menurut pratinjau yang dipilih
		for key in HUD_PARTS:
			_hud_apply(key)
		boss_bar.visible = context[0] == 1
		boss_bar.max_value = 100.0
		boss_bar.value = 70.0
		boss_title.text = "Bos contoh  700/1000"
		toko_parts[0].visible = context[0] == 2  # TOKO, CHAT, dan INFO berbagi satu tempat
		puzzle_btn.visible = false
		build_btn.visible = false
		send_btn.visible = false
		box.queue_redraw()
	var panel := PanelContainer.new()
	var back := _flat(Color(0.05, 0.08, 0.2, 0.94), 18)
	back.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", back)
	panel.position = Vector2(view.x / 2 - 210, view.y * 0.2)
	panel.custom_minimum_size.x = 420
	overlay.add_child(panel)
	var inner := _box(panel, true, 6)
	_label(inner, "Ketuk bagian lalu seret untuk memindah. Bingkai emas = yang dipilih.", 15)
	var name_label := _label(inner, "", 22, true, GOLD)
	var show_check := CheckButton.new()
	show_check.text = "Tampilkan"
	inner.add_child(show_check)
	var clash := _label(inner, "", 14, true, Color("fda4af"))
	var refresh := func() -> void:
		var cfg := hud_cfg(picked[0])
		name_label.text = "%s  (%d%%)" % [HUD_PARTS[picked[0]][0], roundi(cfg[2] * 100.0)]
		show_check.set_pressed_no_signal(cfg[3])
		show_check.disabled = not HUD_PARTS[picked[0]][1]
		sample_world.call()
		var over := hud_clash(HUD_PARTS.keys().filter(usable))
		clash.text = "Tumpang-tindih: %s dan %s" % [HUD_PARTS[over[0]][0], HUD_PARTS[over[1]][0]] if over.size() else ""
		clash.visible = over.size() > 0
	var remember := func() -> void:
		undo.clear()
		undo.append(Sfx.opt.hud.duplicate(true))
	var change := func(dx: float, dy: float, grow: float, show_it) -> void:
		var key: String = picked[0]
		var cfg := hud_cfg(key)
		var table: Dictionary = Sfx.opt.hud.duplicate(true)
		table[key] = [cfg[0] + dx, cfg[1] + dy, clampf(cfg[2] + grow, 0.5, 1.5), cfg[3] if show_it == null else show_it]
		Sfx.opt.hud = table
		sample_world.call()
		var r := hud_rect(key)  # geseran disimpan sebatas yang benar-benar terlihat
		var want: Vector2 = r.position.clamp(Vector2.ZERO, (view - r.size).max(Vector2.ZERO))
		if want != r.position:
			table[key][0] += want.x - r.position.x
			table[key][1] += want.y - r.position.y
			sample_world.call()
	show_check.toggled.connect(func(on):
		remember.call()
		change.call(0.0, 0.0, 0.0, on)
		Sfx.set_opt("hud", Sfx.opt.hud))
	var sizes := _box(inner, false)
	for step in [["Kecilkan", -0.1], ["Besarkan", 0.1]]:
		_button(sizes, step[0], func():
			remember.call()
			change.call(0.0, 0.0, step[1], null)
			Sfx.set_opt("hud", Sfx.opt.hud)
			refresh.call(), "", "blue")
	var view_button: Button = _button(inner, "Pratinjau: Standar", func(): pass, "", "violet")
	view_button.pressed.connect(func():
		context[0] = (context[0] + 1) % HUD_CONTEXTS.size()
		view_button.text = "Pratinjau: " + HUD_CONTEXTS[context[0]]
		if not usable.call(picked[0]):
			picked[0] = "chop"
		refresh.call())
	var tools := _box(inner, false)
	_button(tools, "Pindahkan panel", func(): panel.position.y = view.y * 0.5 if panel.position.y < view.y * 0.3 else view.y * 0.02, "refresh-cw")
	_button(tools, "Undo", func():
		if not undo.is_empty():
			Sfx.set_opt("hud", undo.pop_back())
			refresh.call(), "arrow-left")
	var presets := _box(inner, false)
	_button(presets, "Kembalikan bawaan", func():
		remember.call()
		Sfx.set_opt("hud", {})
		refresh.call(), "refresh-cw")
	_button(presets, "Jempol Dekat", func():
		remember.call()
		Sfx.set_opt("hud", HUD_THUMB.duplicate(true))
		refresh.call(), "", "gold")
	var snap_check := CheckButton.new()
	snap_check.text = "Kisi bantu"
	snap_check.button_pressed = hud_snap
	snap_check.toggled.connect(func(on):
		hud_snap = on
		box.queue_redraw())
	inner.add_child(snap_check)
	_button(inner, "Selesai", _layout_done, "check", "main")
	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			held[0] = false
			if event.pressed and not panel.get_global_rect().has_point(event.position):
				var best := ""
				for key in HUD_PARTS:  # bagian terkecil yang terkena menang
					if usable.call(key) and hud_rect(key).has_point(event.position) and (best == "" or hud_rect(key).get_area() < hud_rect(best).get_area()):
						best = key
				if best != "":
					picked[0] = best
					held[0] = true
					remember.call()
					refresh.call()
			elif not event.pressed:
				if hud_snap:  # pojok kiri atas bagian menempel ke garis kisi terdekat
					var corner := hud_rect(picked[0]).position
					var step: Vector2 = corner.snapped(Vector2.ONE * HUD_GRID) - corner
					change.call(step.x, step.y, 0.0, null)
				Sfx.set_opt("hud", Sfx.opt.hud)
				refresh.call()
		elif event is InputEventMouseMotion and held[0]:
			change.call(event.relative.x, event.relative.y, 0.0, null))
	refresh.call()


func _layout_done() -> void:
	hud_edit = false
	close_popup()
	Sfx.set_opt("hud", Sfx.opt.hud)
	if playing:
		_hud()  # bangun ulang: cincin JURUS dan kotak sentuh langsung sinkron
		show_pause()
	else:
		game = null
		show_menu()
		show_settings()


# Panah kuning berkedip; spin 0 = menunjuk ke bawah, PI = ke atas.
func _pointer(at: Vector2, spin: float) -> Control:
	var arrow := _art(root, at, Vector2.ZERO, func(c: Control):
		c.draw_colored_polygon(PackedVector2Array([Vector2(-22, -14), Vector2(22, -14), Vector2(0, 18)]), GOLD)
		c.draw_rect(Rect2(-9, -38, 18, 24), GOLD))
	arrow.rotation = spin
	arrow.visible = false
	return arrow


func _refresh_hud() -> void:
	var s := game.s
	var endless := mode == "bertahan"
	var roaming := mode == "tualang"
	var expo := mode == "ekspedisi"
	var clock: float = s.time if mode in ["babak", "latih", "raya", "kilat"] else s.elapsed
	hud_time.text = str(ceili(clock))
	hud_time.add_theme_color_override("font_color", Color("ff6b6b") if s.time < 10 else INK)
	hud_score.text = str(s.score)
	hud_goal.text = "Pohon %d" % s.felled if endless else "Pohon %d/%d" % [s.felled, Game.target_for(s.level)]
	if roaming:
		var solved: bool = s.puzzle.solved
		hud_goal.text = "Cari portal hijau" if solved else ("Kunci %d/3" % s.puzzle.step if s.puzzle.type == "kunci" else "Teka-teki")
	var title: String = Data.MAPS[map_id].name if roaming else ("Bertahan" if endless else "Babak %d" % s.level)
	if mode == "gua":
		title = "%s %d/5" % [Data.GUA_ROOMS[s.gua.type][0], s.gua.room + 1]
		if s.gua.type == "gelombang" and not game.room_clear():
			hud_goal.text = "MUSUH %d" % s.enemies.size()
		elif s.gua.type == "teka" and not s.puzzle.solved:
			hud_goal.text = "Teka-teki"
		else:
			hud_goal.text = "Lawan bos" if s.gua.type == "bos" else "Cari gerbang hijau"
	if expo:
		var zone: Dictionary = Data.EXPEDITIONS[exp_id].zones[s.zone]
		title = "%s %d/%d" % [zone.name, s.zone + 1, Data.EXPEDITIONS[exp_id].zones.size()]
		if zone.type == "bos":
			hud_goal.text = "Kalahkan bos"
		elif s.has("puzzle") and not s.puzzle.solved:
			hud_goal.text = "Kunci %d/3" % s.puzzle.step if s.puzzle.type == "kunci" else "Teka-teki"
		elif zone.type == "gerbang" and game.zone_kills() < s.quota:
			hud_goal.text = "MUSUH %d/%d" % [game.zone_kills(), s.quota]
		elif zone.type == "kemah":
			hud_goal.text = "Istirahat"
		else:
			hud_goal.text = "Cari gerbang hijau"
	var stock := [["coins", str(s.bag.coins)], ["wood", str(s.bag.wood)], ["coal", str(s.bag.coal)], ["gold", str(s.bag.gold)]]
	var boss: Dictionary = {}
	for foe in s.enemies:  # nyawa bos di HUD: label di atas kepalanya bisa tertutup panel
		if foe.kind == "bos":
			boss = foe
	boss_bar.visible = not boss.is_empty()
	if not boss.is_empty():
		var angry: bool = boss.get("rage", false)
		boss_bar.max_value = boss.max
		boss_bar.value = boss.hp
		boss_bar.add_theme_stylebox_override("fill", _bar_style(Color("dc2626") if angry else Color("d97706")))
		var who: String = Data.HUNTS[s.hunt.map].boss if mode == "buru" else Data.raya_name(boss.theme) if mode == "raya" else "Bos %s" % Data.THEMES[boss.theme].name
		boss_bar.position.y = 108.0 if mode == "raya" else 140.0  # World Boss: dipadatkan supaya wajah Raja tidak tertutup
		hud_power.visible = mode != "raya"
		var open: float = boss.get("open", 0.0)
		weak_bar.visible = open > 0.0
		weak_bar.value = open
		boss_title.text = who if s.has("spar") else "%s%s%s  %d/%d" % [who, "  ·  Fase %d" % s.raya.phase if mode == "raya" else "", "  ·  MENGAMUK" if angry else "", Data.num(boss.hp), Data.num(boss.max)]
	if mode == "buru":
		title = Data.HUNTS[s.hunt.map].name
		hud_goal.text = "Lawan bos" if not boss.is_empty() else "Gelombang %d/%d" % [s.hunt.wave, Data.HUNT_WAVES]
		stock.push_front(["kill", "Sisa %d" % s.enemies.size()])
	elif mode == "jelajah":
		title = Data.THEMES[s.theme].name
		hud_goal.text = "Cari harta"
		stock.append(["kristal", str(s.bag.kristal)])
		var carried: int = s.bag_max - game.bag_room()
		stock.append(["bag", "%d/%d" % [carried, s.bag_max]])
	elif mode == "latih":
		title = "Latihan"
		hud_goal.text = "Coba bebas"
	elif not boss.is_empty():
		hud_goal.text = "Lawan bos"
	if mode == "rantai":
		title = Data.RUSH[s.rush.v].name
		hud_goal.text = "Bos %d/%d" % [mini(s.rush.i + 1, s.rush.themes.size()), s.rush.themes.size()]
		goal_bar.visible = true
		goal_bar.max_value = s.rush.themes.size()
		goal_bar.value = s.rush.i
		stock = [["coins", str(s.bag.coins)]] + s.rush.buffs.map(func(b): return [Data.RUSH_ART[b], ""])
	elif mode == "kilat":
		title = Data.KILAT[s.kilat.kind][0]
		hud_goal.text = "Bertahan!"
	elif mode == "api":
		title = "Api Unggun"
		hud_goal.text = "Gelombang %d" % s.fire.wave if s.fire.wave > 0 else "Siap %d" % ceili(s.fire.next)
		stock = [["coins", str(s.bag.coins)], ["wood", str(s.fire.wood)], ["coal", str(s.fire.coal)]]
		if boss.is_empty():  # tanpa bos, bilah atas menunjukkan nyawa api
			boss_bar.visible = true
			boss_bar.max_value = 100.0
			boss_bar.value = s.fire.hp
			boss_bar.position.y = 140.0
			boss_bar.add_theme_stylebox_override("fill", _bar_style(Color("ea580c")))
			boss_title.text = "Api Unggun Suci  %d%%" % ceili(s.fire.hp)
			weak_bar.visible = false
	if mode == "ajar":
		title = "Tutorial"
		hud_goal.text = "Langkah %d/4" % (s.step + 1)
		hud_time.text = "-"
	if mode == "raya":
		title = Data.raya_name(s.theme)
		hud_goal.text = "Fase %d/3" % s.raya.phase
	if mode == "desa":
		title = "Desa Rimba"
		hud_goal.text = "Temui warga"
		hud_time.text = "-"
		stock = [["coins", str(profile.coins)], ["wood", str(profile.wood)], ["coal", str(profile.coal)], ["gold", str(profile.gold)]]
	var blink := int(Time.get_ticks_msec() / 300) % 2 == 0
	if is_instance_valid(shop_arrow):
		shop_arrow.visible = blink and mode == "jelajah" and game.bag_room() <= 0
	var key := _tutor_key()
	guide_arrow.visible = key != ""
	if key != "":
		var spot := hud_spot(key)
		guide_arrow.position = spot[0] - Vector2(0, spot[1] + 30.0 - sin(Time.get_ticks_msec() * 0.008) * 8.0)
	if mode == "ajar":  # waktu diperlambat saat bos memberi aba-aba
		var warned: bool = s.step == 2 and s.enemies.any(func(f): return f.windup > 0.0)
		Engine.time_scale = 0.35 if warned else 1.0
	hud_bag.values = stock
	hud_bag.queue_redraw()
	hud_combo.text = "COMBO x%d" % s.combo if s.combo > 1 else title
	fog.color.a = minf(s.fog, 1.0) * 0.72
	var power: Array[String] = []
	for part in [["fever", "DEMAM RIMBA"], ["golden", Meta.gold_name(look).capitalize()], ["boots", "Sepatu Kilat"], ["magnet", "Magnet"], ["shield", "Perisai"], ["frozen", "Beku"], ["double", "Koin x2"], ["stuck", "Kaki beku"]]:
		if s[part[0]] > 0:
			power.append("%s %d" % [part[1], ceili(s[part[0]])])
	hud_hearts.text = "%d / %d" % [maxi(s.hearts, 0), s.max_hearts]
	hud_attack.text = "SERANG %d" % Data.num(s.damage)
	hp_bar.max_value = s.max_hearts
	hp_bar.value = s.hearts
	goal_bar.max_value = Game.target_for(s.level)
	goal_bar.value = s.felled
	var full: bool = s.rage >= Game.RAGE
	skill_label.text = "JURUS!" if full else "JURUS %d%%" % int(s.rage)
	skill_btn.modulate = Color.WHITE if full else Color(1, 1, 1, 0.45)
	skill_btn.pivot_offset = skill_btn.size / 2
	skill_btn.scale = Vector2.ONE * (1.0 + (sin(Time.get_ticks_msec() * 0.008) * 0.08 if full else 0.0))
	if (roaming or expo) and s.has("puzzle") and not s.puzzle.solved and s.elapsed < 15.0:  # sesudahnya ada di menu jeda
		power.push_front(Puzzle.HINTS[s.puzzle.type])
	board_label.text = _team_text() if team_run != "" else (_ranking_text().replace("  (masih main)", "") if racing else "")
	hud_power.text = "  ·  ".join(power)
	hud_power.visible = not power.is_empty()
	dash_btn.modulate.a = 0.4 if s.dash > 0.0 else 1.0
	var near := _near_pad()
	build_btn.visible = near >= 0
	send_btn.visible = mode == "api" and s.enemies.is_empty() and s.fire.next > 3.0 and not s.over
	if send_btn.visible:
		send_btn.text = "Kirim Sekarang (%d dtk)" % ceili(s.fire.next)
	if near >= 0:
		var pad: Dictionary = s.fire.pads[near]
		var cost: Array = [Data.FIRE_REPAIR, 0] if pad.lv >= 3 else Data.FIRE_BUILD[pad.type][1][pad.lv]
		build_btn.text = "%s %s  (%d kayu%s)" % ["Pulihkan api" if pad.lv >= 3 else ("Bangun" if pad.lv == 0 else "Naikkan"), "" if pad.lv >= 3 else Data.FIRE_BUILD[pad.type][0], cost[0], ", %d bara" % cost[1] if cost[1] else ""]
	edge.queue_redraw()
	demam_bar.queue_redraw()
	if near >= 0:
		var pad: Dictionary = s.fire.pads[near]
		var cost: Array = [Data.FIRE_REPAIR, 0] if pad.lv >= 3 else Data.FIRE_BUILD[pad.type][1][pad.lv]
		world.show_pad(pad, "Lv %d  ·  %d kayu  %d bara" % [pad.lv, cost[0], cost[1]], s.fire.wood >= cost[0] and s.fire.coal >= cost[1])
	else:
		world.show_pad({})
	if s.has("fire"):
		if s.fire.hp >= Data.FIRE_LOW:
			fire_warned = false
		elif s.fire.hp > 0.0 and not fire_warned:
			fire_warned = true
			Sfx.play("awas", 1.0, 0.7)
			_toast("Api Unggun sekarat! Cepat kembali")
	radar.queue_redraw()
	skill_btn.queue_redraw()


# Bar tipis: combo x5 ditahan, 1/2 GESIT, atau sisa Demam Rimba.
func _draw_demam(c: Control) -> void:
	if not game:
		return
	var s := game.s
	var part := 0.0
	var text := ""
	if s.fever > 0.0:
		part = s.fever / Data.FEVER_TIME
		text = "DEMAM %d" % ceili(s.fever)
	elif s.hold > 0.0:
		part = s.hold / 4.0
		text = "COMBO x5"
	elif s.streak == 1:
		part = 0.5
		text = "1/2 GESIT"
	elif hud_edit:
		part = 0.5
		text = "DEMAM"
	else:
		return
	c.draw_rect(Rect2(0, 6, 96, 8), Color(0, 0, 0, 0.55))
	c.draw_rect(Rect2(0, 6, 96.0 * clampf(part, 0.0, 1.0), 8), Color("fde047") if s.fever > 0.0 else Color("fb923c"))
	c.draw_string_outline(bold, Vector2(102, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color.BLACK)
	c.draw_string(bold, Vector2(102, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fde68a"))


# Nomor tapak pertahanan yang terjangkau, -1 bila tidak ada.
func _near_pad() -> int:
	if game and game.s.has("fire"):
		for i in game.s.fire.pads.size():
			if world.pos2().distance_to(game.s.fire.pads[i].pos) <= 2.5:
				return i
	return -1


func _build_near() -> void:
	var i := _near_pad()
	if i >= 0:
		var events: Array = game.apply({"t": "bangun", "i": i, "at": world.pos2()})
		if game.s.puppet or events.any(func(e): return e.e == "bangun"):
			deeds_built += 1  # ponytail: tamu dihitung saat menekan; host bisa saja menolak bila bahan kurang
		_react(events)


# Panah tipis di pinggir layar menuju hal penting di luar kamera, plus kilau emas Demam Rimba.
func _draw_edge(c: Control) -> void:
	if not game or not playing:
		return
	var s := game.s
	if s.fever > 0.0 and Sfx.opt.shake:
		var glow := 0.16 + 0.06 * sin(Time.get_ticks_msec() * 0.01)
		for i in 3:
			c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-6.0 - i * 12.0), Color(1.0, 0.82, 0.2, glow / (i + 1)), false, 12.0)
	if s.has("fire") and s.fire.hp < Data.FIRE_LOW and s.fire.hp > 0.0 and Sfx.opt.shake:
		var pulse := 0.2 + 0.12 * sin(Time.get_ticks_msec() * 0.008)
		for i in 3:
			c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-6.0 - i * 12.0), Color(1.0, 0.15, 0.1, pulse / (i + 1)), false, 12.0)
	var marks: Array = []
	for foe in s.enemies:
		if foe.kind == "bos":
			marks.append([foe.pos, Color("f87171")])
	if not s.get("bird", {}).is_empty():
		marks.append([s.bird.pos, Color("bae6fd")])
	if not s.get("trader", {}).is_empty():
		marks.append([s.trader.pos, Color("fde047")])
	if s.has("fire"):
		marks.append([Vector2.ZERO, Color("fb923c")])
	var camera: Camera3D = world.camera
	var inner := Rect2(Vector2.ZERO, c.size).grow(-46.0)
	for mark in marks:
		var spot := Vector3(mark[0].x, 1.0, mark[0].y)
		var behind := camera.is_position_behind(spot)
		var at := camera.unproject_position(spot)
		if not behind and Rect2(Vector2.ZERO, c.size).has_point(at):
			continue
		var dir := (at - c.size / 2) * (-1.0 if behind else 1.0)
		dir = dir.normalized()
		var reach := minf(absf(inner.size.x / 2 / dir.x) if dir.x else INF, absf(inner.size.y / 2 / dir.y) if dir.y else INF)
		var tip := c.size / 2 + dir * reach
		var side := dir.orthogonal() * 13.0
		c.draw_colored_polygon(PackedVector2Array([tip + dir * 18.0, tip - dir * 8.0 + side, tip - dir * 8.0 - side]), mark[1])


# Cincin pengisian di tombol JURUS.
func _draw_rage(button: Control) -> void:  # gambar di tombol pengirim sinyal, bukan skill_btn terbaru
	if not game:
		return
	var c := button.size / 2
	button.draw_arc(c, c.x + 7, -PI / 2, -PI / 2 + TAU * game.s.rage / Game.RAGE, 48, GOLD, 7.0, true)


func _inside(p: Control, at: Vector2) -> bool:
	return p.visible and at.distance_to(p.position + p.size / 2) <= p.size.x / 2 + 12


# Multi-sentuh ditangani sendiri: Button biasa hanya mengikuti jari pertama.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_back()
		return
	if not game and not overlay:
		_menu_map(event)
		return
	if not playing or overlay:
		return
	if root.get_parent() is CanvasLayer:  # sentuhan disamakan dengan tombol yang digeser dari poni
		event = event.xformed_by(root.get_parent().transform.affine_inverse())
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_SPACE]:
		_struggle()
	if event is InputEventScreenTouch:
		var buttons := {"chop": chop_btn, "jump": jump_btn, "dash": dash_btn}
		if not event.pressed:
			if buttons.has(touches.get(event.index)):
				_bounce(buttons[touches[event.index]], Vector2.ONE)
			if touches.get(event.index) == "stick":
				stick = Vector2.ZERO
				stick_base.position = stick_home() - stick_base.size / 2
				stick_knob.position = stick_home() - stick_knob.size / 2
			touches.erase(event.index)
		elif radar.large or (radar.is_visible_in_tree() and (radar.get_global_transform() * Rect2(Vector2.ZERO, radar.size)).has_point(event.position)):
			touches[event.index] = "map"
			radar.toggle()
			if radar.large:  # peta besar memakai posisinya sendiri, bukan tata letak kecilnya
				hud_groups.peta.position = Vector2.ZERO
				hud_groups.peta.scale = Vector2.ONE
			else:
				_hud_apply("peta")
		elif _inside(chop_btn, event.position):
			touches[event.index] = "chop"
			_bounce(chop_btn, Vector2.ONE * 0.88)
			_struggle()
		elif _inside(dash_btn, event.position):
			touches[event.index] = "dash"
			_bounce(dash_btn, Vector2.ONE * 0.88)
			_dash()
		elif _inside(skill_btn, event.position):
			touches[event.index] = "skill"
			_skill()
		elif _inside(jump_btn, event.position):
			touches[event.index] = "jump"
			_bounce(jump_btn, Vector2.ONE * 0.88)
			_struggle()
			_jump()
		elif event.position.distance_to(stick_home()) < 170.0 or (event.position.x < root.size.x * 0.45 if stick_home().x < root.size.x / 2 else event.position.x > root.size.x * 0.55):
			touches[event.index] = "stick"
			stick_from = event.position
			stick_base.position = stick_from - stick_base.size / 2
			stick_knob.position = stick_from - stick_knob.size / 2
		else:
			touches[event.index] = "cam"
	elif event is InputEventScreenDrag:
		match touches.get(event.index):
			"stick":
				var d: Vector2 = (event.position - stick_from).limit_length(STICK)
				stick = d / STICK
				stick_knob.position = stick_from + d - stick_knob.size / 2
			"cam":
				world.yaw -= event.relative.x * 0.006


# Menu: geser satu jari untuk memutar pandangan, cubit dua jari (atau roda tetikus) untuk zoom.
func _menu_map(event: InputEvent) -> void:
	var zoom := 1.0
	if event is InputEventScreenTouch:
		if event.pressed:
			menu_touch[event.index] = event.position
		else:
			menu_touch.erase(event.index)
	elif event is InputEventScreenDrag and menu_touch.has(event.index):
		if menu_touch.size() == 1:
			menu_spin = false
			world.yaw -= event.relative.x * 0.006  # geser kiri/kanan = putar pandangan
		else:
			var other: Vector2
			for i in menu_touch:
				if i != event.index:
					other = menu_touch[i]
			zoom = other.distance_to(menu_touch[event.index]) / maxf(other.distance_to(event.position), 1.0)
		menu_touch[event.index] = event.position
	elif event is InputEventMouseButton and event.pressed:
		zoom = 0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1.0)
	world.zoom = clampf(world.zoom * zoom, 0.55, 2.6)
	world.move(Vector2.ZERO, get_process_delta_time(), 1.0)


# ---------- popup dasar ----------

func _weight(w: int) -> Font:  # Fredoka: paling tebal 700
	var f := FontVariation.new()
	f.base_font = BASE_FONT
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	f.fallbacks = [ThemeDB.fallback_font]
	return f


func _make_theme() -> Theme:
	bold = _weight(700)
	var t := Theme.new()
	t.default_font = _weight(600)
	t.default_font_size = 22
	for kind in KINDS:
		var type: String = "Button" if kind == "soft" else "Button_" + kind
		if kind != "soft":
			t.set_type_variation(type, "Button")
		var c: Color = KINDS[kind]
		t.set_stylebox("normal", type, _key(c))
		t.set_stylebox("hover", type, _key(c.lightened(0.1)))
		t.set_stylebox("pressed", type, _key(c.darkened(0.1), true))
		t.set_stylebox("hover_pressed", type, _key(c.darkened(0.1), true))
		t.set_stylebox("disabled", type, _key(Color(c.lerp(Color("1e293b"), 0.75), 0.85), true))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", Color.WHITE)
		t.set_color(state, "CheckButton", INK)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.4))
	t.set_color("font_outline_color", "Button", Color("1a1033"))
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_outline_color", "Label", Color("1a1033"))
	t.set_constant("outline_size", "Label", 4)

	var panel := _flat(Color(PANEL, 0.97), 36)
	panel.set_content_margin_all(20)
	panel.set_border_width_all(6)
	panel.border_color = Color("7c8cff")
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 22
	panel.shadow_offset = Vector2(0, 8)
	t.set_stylebox("panel", "PanelContainer", panel)
	# panel layar permainan: lebih tipis dan tembus pandang
	t.set_type_variation("Hud", "PanelContainer")
	var hud := panel.duplicate()
	hud.bg_color = Color(PANEL, 0.62)
	hud.set_corner_radius_all(22)
	hud.set_content_margin_all(10)
	hud.set_border_width_all(3)
	hud.border_color = Color(1, 1, 1, 0.5)
	hud.shadow_size = 8
	t.set_stylebox("panel", "Hud", hud)

	for type in ["LineEdit", "TextEdit"]:
		var field := _flat(Color("0b1020"), 16)
		field.set_border_width_all(1)
		field.border_color = Color(1, 1, 1, 0.14)
		t.set_stylebox("normal", type, field)
		t.set_color("font_color", type, INK)
		t.set_color("font_placeholder_color", type, DIM)
	t.set_stylebox("background", "ProgressBar", _bar_style(Color(0, 0, 0, 0.45)))
	t.set_stylebox("fill", "ProgressBar", _bar_style(KINDS.main))
	var grabber := _flat(Color(1, 1, 1, 0.3), 4)
	grabber.set_content_margin_all(3)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grabber)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t


# Tombol bergaya tuts arcade: bibir gelap di bawah, amblas saat ditekan.
func _key(c: Color, down := false) -> StyleBoxFlat:
	var s := _flat(c, 24)
	s.border_color = Color("1a1033")  # garis tinta ala kartun
	s.set_border_width_all(3)
	s.border_width_bottom = 4 if down else 9
	s.content_margin_top = 13 if down else 9
	s.content_margin_bottom = 9 if down else 13
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 2 if down else 6
	s.shadow_offset = Vector2(0, 1 if down else 4)
	return s


func _bar_style(c: Color) -> StyleBoxFlat:
	var s := _flat(c, 8)
	s.set_content_margin_all(0)
	return s


func _progress(parent: Node, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("fill", _bar_style(color))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar


func _flat(c: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	return s


func _label(parent: Node, text: String, size := 21, center := true, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= 26:
		l.add_theme_font_override("font", bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, action: Callable, icon := "", kind := "soft") -> Button:
	var b := Button.new()
	b.text = text
	if kind != "soft":
		b.theme_type_variation = "Button_" + kind
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icon != "":
		b.icon = load("res://icons/%s.svg" % icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 28)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# membal saat disentuh
	b.button_down.connect(_bounce.bind(b, Vector2(0.98, 0.91)))  # gepeng sedikit saat ditekan
	b.button_up.connect(_bounce.bind(b, Vector2.ONE))
	b.draw.connect(Hias.decorate.bind(b))
	b.pressed.connect(func():
		Sfx.play("tap")
		press_call = action
		action.call()
		press_call = Callable())
	var up := parent  # di dalam daftar gulir, sentuhan diteruskan agar bisa digeser
	while up:
		if up is ScrollContainer:
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		up = up.get_parent()
	parent.add_child(b)
	return b


func _bounce(node: Control, to: Vector2) -> void:
	node.pivot_offset = node.size / 2
	node.create_tween().tween_property(node, "scale", to, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _small(parent: Node, icon: String, action: Callable) -> Button:
	var b := _button(parent, "", action, icon)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 64
	return b


func _box(parent: Node, vertical := true, gap := 10) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	return b


func _card(parent: Node, color: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var s := _flat(color, 16)
	s.set_content_margin_all(14)
	s.set_border_width_all(2)
	s.border_color = Color(1, 1, 1, 0.08)
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	return _box(p) as VBoxContainer


func popup(title: String, width := 760.0, closable := true) -> VBoxContainer:
	if not overlay:
		Sfx.play("buka", 0.6)
	# Dibuka dari tombol di dalam popup lain (judul pokok beda): popup lama disimpan, bukan dibuang.
	# Judul yang hanya beda angka ("Toko Desa · 50 koin") berarti digambar ulang.
	var base := title.get_slice("·", 0).strip_edges()
	if overlay and press_call.is_valid() and base != last_popup.get_slice("·", 0).strip_edges():
		var again := popup_stack.find_custom(func(o): return is_instance_valid(o) and str(o.get_meta("judul", "")).get_slice("·", 0).strip_edges() == base)
		if again >= 0:  # kembali ke jenis popup yang sudah ada di bawah: tumpukan dipotong, tidak menumpuk terus
			for old in popup_stack.slice(again):
				if is_instance_valid(old):
					old.queue_free()
			popup_stack.resize(again)
		else:
			popup_stack.append(overlay)
			overlay.get_parent().visible = false
			overlay = null
	var fresh := overlay == null and not quiet  # popup yang digambar ulang (mis. sesudah beli) tidak dianimasikan lagi
	var redrawn := overlay != null
	var tall := 0.0  # digambar ulang: pakai tinggi lama dulu supaya tidak berkedip satu frame
	if redrawn and overlay.has_meta("badan"):
		tall = overlay.get_meta("badan").get_parent().custom_minimum_size.y
	_drop_top()
	last_popup = title
	get_tree().call_group("pesan_atas", "queue_free")  # pesan permainan tidak menimpa judul popup
	big_popup = width >= 900.0  # popup berisi banyak: ukurannya selalu sama, tidak berubah saat diklik
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	overlay = Control.new()
	overlay.theme = theme
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.tree_exited.connect(layer.queue_free)
	overlay.set_meta("judul", title)
	layer.add_child(overlay)
	_fit(layer)
	overlay.set_meta("dasar", layer.transform)
	_popup_shape(layer, overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.09, 0.72)
	_cover(dim)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.draw.connect(Hias.gloss.bind(panel))
	panel.custom_minimum_size.x = minf(1120.0 if big_popup else width, _canvas().x - 2 * EDGE)
	center.add_child(panel)
	# Tiga bagian: kepala tetap, badan bisa digulir, kaki (tombol aksi) tetap. Tingginya diatur _fit_popup.
	var frame := _box(panel, true, 12)
	if fresh:
		Hias.enter(overlay, dim, panel)
		Hias.stagger.call_deferred(overlay)
	else:
		overlay.set_meta("panel", panel)
	var head := _box(frame, false)
	var mid := ScrollContainer.new()
	mid.name = "Badan"
	mid.custom_minimum_size.y = tall
	mid.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.scroll_deadzone = 18
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(mid)
	var v := _box(mid, true, 12)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Hias.more_below(mid)
	var foot := HFlowContainer.new()
	foot.name = "Kaki"
	foot.add_theme_constant_override("h_separation", 10)
	foot.add_theme_constant_override("v_separation", 8)
	foot.visible = false
	frame.add_child(foot)
	overlay.set_meta("badan", v)
	overlay.set_meta("kaki", foot)
	overlay.set_meta("kotak", panel)
	overlay.set_meta("besar", big_popup)
	var left := Control.new()  # penyeimbang tombol tutup supaya judul di tengah
	left.custom_minimum_size.x = 64
	head.add_child(left)
	var ribbon := PanelContainer.new()  # pita judul
	var style := _key(Color("ff8a3d"))
	ribbon.add_theme_stylebox_override("panel", style)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ribbon)
	var heading := _label(ribbon, title, 32, true, Color.WHITE)
	overlay.set_meta("pita", heading)
	heading.add_theme_constant_override("outline_size", 12)
	if closable:
		_small(head, "x", back_popup).theme_type_variation = "Button_red"
	else:
		head.add_child(left.duplicate())
	if redrawn and not Hias.instant:  # angka di judul berubah: kilat halus
		ribbon.create_tween().tween_property(ribbon, "modulate", Color.WHITE, 0.35).from(Color(1.6, 1.5, 1.1))
	if scroll_keep.has(_scroll_key(overlay)):
		_restore_scroll.call_deferred(overlay)
	return v as VBoxContainer


# Kaki popup teratas: tombol aksi utama di sini selalu terlihat, tidak ikut tergulir.
func _footer() -> HFlowContainer:
	var foot: HFlowContainer = overlay.get_meta("kaki")
	foot.visible = true
	return foot


const EDGE := 14.0  # jarak aman minimum popup dari tepi area aman
var safe_edge := Vector2.ZERO  # hanya untuk skrip uji: bar atas / bawah tiruan (satuan layar game)


# Sisa jarak atas (x) dan bawah (y) dalam koordinat lapisan popup. Kiri-kanan sudah diurus _fit.
func _edges(t: Transform2D) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var cut := safe_edge
	if OS.has_feature("mobile"):
		var k := view.y / maxf(DisplayServer.window_get_size().y, 1.0)
		var safe := DisplayServer.get_display_safe_area()
		cut = Vector2(maxi(safe.position.y, 0), maxi(DisplayServer.screen_get_size().y - safe.end.y, 0)) * k
	var s := t.get_scale().y
	return Vector2(maxf(cut.x - t.origin.y, 0.0), maxf(cut.y - (view.y * (1.0 - s) - t.origin.y), 0.0)) / s + Vector2(EDGE, EDGE)


# Tinggi badan = tinggi isinya, paling banyak sisa area aman sesudah kepala dan kaki.
func _fit_popup(box: Control) -> void:
	if not is_instance_valid(box) or not box.is_inside_tree() or box.is_queued_for_deletion():
		return
	var v: Control = box.get_meta("badan")
	var mid: ScrollContainer = v.get_parent()
	var frame: Control = mid.get_parent()
	var panel: Control = box.get_meta("kotak")
	var center: Control = panel.get_parent()
	var layer: CanvasLayer = box.get_parent()
	var need := panel.get_combined_minimum_size().x + 2 * EDGE
	_popup_shape(layer, box, need)
	var k := _popup_scale(need)
	var edge := _edges(box.get_meta("dasar")) / k
	var view := _canvas(need)
	center.offset_top = edge.x
	center.offset_bottom = -edge.y
	var chrome: float = panel.get_theme_stylebox("panel").get_minimum_size().y
	var room := view.y - edge.x - edge.y - chrome
	# kepala + kaki dihitung sendiri: ukuran minimum frame tersimpan basi sesaat sesudah badan diubah
	var other := 0.0
	for part: Control in frame.get_children():
		if part != mid and part.visible:
			other += part.get_combined_minimum_size().y + frame.get_theme_constant("separation")
	var limit := maxf(room - other, 0.0)
	mid.custom_minimum_size.y = limit if box.get_meta("besar") else minf(v.get_combined_minimum_size().y, limit)


func _scroll(parent: Node, height: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = minf(height, 240.0 if big_popup else _canvas().y - 240)
	if big_popup:  # isi daftar memenuhi sisa tinggi popup
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var above := parent
		while above and above != overlay:
			if above is Control:
				above.size_flags_vertical = Control.SIZE_EXPAND_FILL
			above = above.get_parent()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = 18
	var thumb := _flat(Color(GOLD, 0.85), 4)  # penanda "masih ada di bawah": muncul sendiri hanya bila bisa digulir
	thumb.content_margin_left = 4
	thumb.content_margin_right = 4
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		s.get_v_scroll_bar().add_theme_stylebox_override(state, thumb)
	s.get_v_scroll_bar().add_theme_stylebox_override("scroll", _flat(Color(0, 0, 0, 0.35), 4))
	parent.add_child(s)
	Hias.more_below(s)
	return _box(s) as VBoxContainer


# Tutup semua popup.
func close_popup() -> void:
	_drop_top(true)
	for old in popup_stack:
		if is_instance_valid(old):
			old.queue_free()
	popup_stack.clear()
	scroll_keep.clear()  # ditutup semua: dibuka lagi mulai dari atas


# Posisi gulir tiap popup, supaya menggambar ulang sesudah tombol ditekan tidak melompat ke atas.
var scroll_keep := {}


# Judul tanpa angka: "Toko Desa · 50 koin" dan "· 40 koin" popup yang sama, tab yang beda tidak.
static func _scroll_key(box: Control) -> String:
	var key := str(box.get_meta("judul", ""))
	for digit in "0123456789":
		key = key.replace(digit, "")
	return key


func _remember_scroll(box: Control) -> void:
	scroll_keep[_scroll_key(box)] = box.find_children("*", "ScrollContainer", true, false).map(func(s): return s.scroll_vertical)


func _restore_scroll(box: Control) -> void:
	await get_tree().process_frame  # isi daftar baru punya tinggi sesudah satu frame
	if not is_instance_valid(box):
		return
	var kept: Array = scroll_keep.get(_scroll_key(box), [])
	var lists := box.find_children("*", "ScrollContainer", true, false)
	for i in mini(kept.size(), lists.size()):
		lists[i].scroll_vertical = kept[i]


var quiet := false  # popup asal digambar ulang saat kembali: tanpa animasi buka


func _drop_top(animate := false) -> void:
	if overlay:
		_remember_scroll(overlay)
		if animate:
			Sfx.play("tutup", 0.6)
			Hias.leave(overlay)
		else:
			overlay.queue_free()
		overlay = null


# Tutup popup teratas dan tampilkan lagi popup tempat ia dibuka (bila ada).
func back_popup() -> void:
	_drop_top(true)
	while not popup_stack.is_empty():
		var before: Control = popup_stack.pop_back()
		if is_instance_valid(before):
			var redo = before.get_meta("redo", Callable())
			if redo is Callable and redo.is_valid():  # popup menu: gambar ulang supaya angka lencananya terbaru
				_remember_scroll(before)
				before.queue_free()
				quiet = true
				redo.call()
				quiet = false
				return
			overlay = before
			overlay.get_parent().visible = true
			last_popup = str(overlay.get_meta("judul", ""))
			return


# Pesan singkat di bawah layar.
func _toast(text: String) -> void:
	for old in get_tree().get_nodes_in_group("pesan"):  # satu pesan saja, supaya tidak bertumpuk
		old.remove_from_group("pesan")
		old.queue_free()
	if playing and not overlay and not hud_cfg("pesan")[3]:
		return
	var layer := CanvasLayer.new()
	layer.layer = 8
	layer.add_to_group("pesan")
	add_child(layer)
	var holder := CenterContainer.new()
	if playing and not overlay and mode in ["buru", "raya", "desa"]:  # bawah tengah: wajah bos dan nama warga tetap terlihat
		holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		layer.add_to_group("pesan_atas")
		holder.offset_top = -140
		holder.offset_bottom = -90
	elif playing and not overlay:  # di bawah panel atas, tidak menutupi pemain
		holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		layer.add_to_group("pesan_atas")
		holder.offset_top = 165
		holder.offset_bottom = 215
	else:
		holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		var lift := 108.0 if not overlay and not playing else 0.0  # di menu: di atas strip "Ambil semua"
		var low := 26.0 if overlay else 8.0  # di popup: jangan mepet tepi bawah
		holder.offset_top = -54 - low - lift
		holder.offset_bottom = -low - lift
	if playing and not overlay:
		var cfg := hud_cfg("pesan")
		holder.offset_left += cfg[0]
		holder.offset_right += cfg[0]
		holder.offset_top += cfg[1]
		holder.offset_bottom += cfg[1]
		holder.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x / 2, 25)
		holder.scale = Vector2.ONE * cfg[2]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	var l := PanelContainer.new()  # pesan di pita emas, membal masuk
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 40
	pad.content_margin_right = 40
	pad.content_margin_top = 9
	pad.content_margin_bottom = 9
	l.add_theme_stylebox_override("panel", pad)
	l.draw.connect(Hias.ribbon.bind(l))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(l)
	var words := _label(l, text, 19, true, GOLD)
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_theme_font_override("font", bold)
	l.resized.connect(func(): l.pivot_offset = l.size / 2)
	var pop := l.create_tween().set_parallel()
	pop.tween_property(l, "scale", Vector2.ONE, 0.3).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(l, "modulate:a", 1.0, 0.15).from(0.0)
	var tw := l.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(layer.queue_free)


# ---------- babak & pengaturan ----------

func show_levels() -> void:
	var v := popup("Babak Tebang", 900)
	var next: int = Sfx.opt.unlocked
	_button(v, "Lanjut babak %d  (%s)" % [next, Data.THEMES[Data.theme_of(next)].name], Screens.challenges.bind(self, "babak", next), "play", "main")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_scroll(v, 350).add_child(g)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for level in range(1, maxi(Sfx.opt.unlocked, 8) + 1):
		var key := str(level)
		var stars := int(Sfx.opt.stars.get(key, 0))
		var open: bool = level <= Sfx.opt.unlocked
		var b := _button(g, "Babak %d\n%s\n%d" % [level, "★".repeat(stars) + "☆".repeat(3 - stars), int(Sfx.opt.best.get(key, 0))] if open else "Babak %d\nterkunci" % level,
			Screens.challenges.bind(self, "babak", level), "" if open else "lock")
		b.disabled = not open
		b.custom_minimum_size.y = 110


func show_settings() -> void:
	var v := popup("Pengaturan", 860)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	_button(g, "Cara main", Panduan.open.bind(self), "book-open")
	_button(g, "Info Game", Panduan.info.bind(self), "info", "blue")
	if playing:  # dibuka dari jeda: yang mengganggu permainan tidak ditampilkan
		_button(g, "Suara & Tampilan", show_sound, "tampilan")
	else:
		_button(g, "Ulang tutorial", func():
			close_popup()
			start(1, "ajar"), "play")
	_button(g, "Atur HUD & tombol", show_layout, "settings")
	if not playing:
		_button(g, "Atur halaman utama", show_menu_editor, "settings")
	_button(g, "Pengaduan: bug, kritik, saran", _open_complaint, "flag", "gold")
	_button(g, "Data uji HP (%d/50 sesi)" % telemetry_rows().size(), show_test_data, "info")
	_button(g, "Riwayat versi (v%s)" % Update.version(), show_history, "book-open")
	if not playing and not OS.has_feature("web") and not Update.play_store():
		_button(g, "Cek versi terbaru", func(): Update.check(true), "refresh-cw")
	if not OS.has_feature("web") and not Update.play_store():
		_button(g, "Video cara update", Update.show_tutorial, "video")
	_button(g, "Kredit aset", show_credits, "info")
	if g.get_child_count() % 2 == 1:  # tombol terakhir yang sendirian melebar selebar dua kolom
		var last := g.get_child(-1)
		g.remove_child(last)
		v.add_child(last)


# Ringkasan rekaman uji di HP. Tidak ada yang dikirim sendiri.
func show_test_data() -> void:
	var v := popup("Data uji HP", 900)
	var list := _scroll(v, 420)
	var rows := telemetry_rows()
	var card := _card(list, CARD)
	_label(card, "Sesi terekam: %d/50" % rows.size(), 22, false, GOLD)
	var lows := rows.map(func(r): return r.get("fps_min")).filter(func(x): return x != null)
	var peaks := rows.map(func(r): return r.get("ram_peak")).filter(func(x): return x != null)
	_label(card, "FPS terendah terakhir: %s  ·  RAM puncak terakhir: %s" % [
		str(int(lows.back())) if not lows.is_empty() else "belum ada", "%d MB" % int(peaks.back()) if not peaks.is_empty() else "belum ada"], 18, false)
	var copy := _box(card, false, 10)
	for b in [_button(copy, "Salin CSV", copy_telemetry.bind(true), "info", "main"), _button(copy, "Salin JSON", copy_telemetry.bind(false), "info", "blue"),
			_button(copy, "Hapus data uji", _confirm_wipe, "x", "red")]:
		b.disabled = rows.is_empty()
	if rows.is_empty():
		_label(card, "Belum ada sesi terekam.", 16, false, Color("fda4af"))
	_label(card, "Disimpan hanya di HP, tanpa nama/lokasi, tidak dikirim otomatis.", 16, false, DIM)
	if not playing:
		_button(card, "Uji Performa (10 dtk)", _perf_test, "timer", "violet")
	Panduan.section(self, list, "Langkah uji", ["Nyalakan Tampilkan FPS dan jaringan di Suara & Tampilan.",
		"Mainkan Babak 5, Perburuan peta 4, dan Ekspedisi zona 1, masing-masing beberapa kali.",
		"Catat bila terasa patah-patah, panas, atau tombol sulit ditekan.", "Kembali ke sini, salin CSV, lalu tempel ke pesan."])


# Ukur halaman utama beberapa detik, lalu sarankan preset GRAFIS. Tidak mengubah apa pun tanpa "Terapkan".
func _perf_test(seconds := 10.0) -> void:
	close_popup()
	_toast("Mengukur halaman utama %d detik, jangan disentuh..." % int(seconds))
	var times: Array = []
	var draws := 0.0
	var ram := 0.0
	var last := Time.get_ticks_usec()
	var from := last
	while Time.get_ticks_usec() - from < seconds * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		ram = maxf(ram, float(memory_mb()))
	if playing or overlay:  # pemain sudah pindah layar
		return
	var r := Meta.perf_report(times)
	var v := popup("Hasil uji performa", 760)
	_label(v, "FPS rata-rata %d  ·  1%% terendah %d  ·  %s" % [r.avg, r.low, Meta.frame_level(r.avg)], 22, true, GOLD)
	_label(v, "Draw call puncak %d  ·  RAM puncak %d MB" % [int(draws), int(ram)], 18, true, DIM)
	var names := ["Otomatis", "Hemat", "Normal", "Tinggi"]
	_label(v, "Saran GRAFIS: %s (sekarang %s)" % [names[r.gfx], names[Sfx.opt.gfx]], 22, true, INK)
	_button(v, "Terapkan", func():
		Sfx.set_opt("gfx", r.gfx)
		_graphics()
		close_popup()
		_toast("GRAFIS: " + names[r.gfx]), "check", "main")


func _confirm_wipe() -> void:
	var v := popup("Hapus data uji?", 620)
	_label(v, "Semua rekaman sesi di HP ini dibuang. Simpanan permainan tidak berubah.", 20)
	_button(v, "Ya, hapus", func():
		DirAccess.remove_absolute(TELEMETRY_FILE)
		back_popup()
		show_test_data(), "check", "red")
	_button(v, "Batal", back_popup, "arrow-left")


const GFX_NOTES := ["Mulai dari tampilan penuh, lalu turun bertahap bila FPS di bawah target.", "Paling ringan: untuk HP lama atau cepat panas.",
	"Seimbang antara cantik dan hemat.", "Paling cantik: bayangan lebih halus. Untuk HP kencang."]


func _group_card(list: Node, title: String, hint: String) -> VBoxContainer:
	var card := _card(list, CARD)
	_label(card, title, 22, false, GOLD)
	_label(card, hint, 15, false, DIM)
	return card


func _toggles(box: Node, parts: Array) -> void:
	for part in parts:
		var c := CheckButton.new()
		c.text = part[1]
		var clear := Image.create(68, 32, false, Image.FORMAT_RGBA8)  # ikon bawaan disembunyikan, diganti saklar terang
		var blank := ImageTexture.create_from_image(clear)
		for state in ["checked", "unchecked", "checked_disabled", "unchecked_disabled", "checked_mirrored", "unchecked_mirrored"]:
			c.add_theme_icon_override(state, blank)
		var knob := Hias.Switch.new(Sfx.opt[part[0]])
		knob.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		knob.offset_left = -70
		knob.offset_right = -6
		knob.offset_top = -16
		knob.offset_bottom = 16
		c.add_child(knob)
		c.custom_minimum_size.y = 40
		c.toggled.connect(knob.flip)
		c.button_pressed = Sfx.opt[part[0]]
		if part[0] == "notif":  # sesudah nilai awal: membuka layar tidak meminta izin lagi
			notif_box = c
			c.toggled.connect(_notif_toggled)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.toggled.connect(func(on):
			Sfx.set_opt(part[0], on)
			Sfx.play("sakelar")
			_graphics())
		box.add_child(c)


func _choice(box: Node, title: String, names: Array, picked: int, choose: Callable) -> void:
	var line := _box(box, false)
	_label(line, title, 18, false, INK)
	var list := OptionButton.new()
	for name in names:
		list.add_item(name)
	list.selected = picked
	list.custom_minimum_size = Vector2(380, 52)
	list.item_selected.connect(choose)
	line.add_child(list)


func _notif_toggled(on: bool) -> void:
	# izin notifikasi baru ada sejak Android 13; di bawah itu memintanya selalu dijawab "ditolak"
	if on and OS.has_feature("android") and OS.get_version().get_slice(".", 0).to_int() >= 13:
		OS.request_permission(Pengingat.IZIN)
	Pengingat.schedule(profile, on)
	_refresh_reminder()


func _permission_result(permission: String, granted: bool) -> void:
	if permission != Pengingat.IZIN or granted:
		return
	if is_instance_valid(notif_box):
		notif_box.button_pressed = false
	Sfx.set_opt("notif", false)
	Pengingat.schedule(profile, false)
	notif_denied = true
	_refresh_reminder()
	_toast("Izin notifikasi ditolak — aktifkan di Pengaturan HP jika perlu.")


func _open_notif_settings() -> void:
	if not Pengingat.open_settings():
		_toast("Hanya tersedia di HP Android.")


# Status di grup PENGINGAT; dipanggil lagi saat pemain kembali dari Pengaturan HP.
func _refresh_reminder() -> void:
	if not is_instance_valid(notif_warn):
		return
	var blocked := Pengingat.blocked()
	notif_warn.visible = blocked and (Sfx.opt.notif or notif_denied)
	notif_state.visible = not blocked and (Sfx.opt.notif or notif_denied)
	notif_state.text = "Status: aktif." if Sfx.opt.notif else "Izin sudah diberikan. Nyalakan saklarnya."


func show_sound() -> void:
	var v := popup("Suara & Tampilan", 900)
	var list := _scroll(v, 520)
	var sound := _group_card(list, "SUARA", "Musik, efek, dan getar.")
	_toggles(sound, [["mute", "Senyapkan semua"], ["music", "Musik latar"], ["sfx", "Efek suara"], ["vibe", "Getar"]])
	for part in [["music_vol", "Volume musik"], ["sfx_vol", "Volume efek"]]:
		var line := _box(sound, false)
		_label(line, part[1], 18, false, INK)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Sfx.opt[part[0]]
		s.custom_minimum_size = Vector2(320, 40)
		var track := _flat(Color(0, 0, 0, 0.45), 6)
		track.set_content_margin_all(5)
		var filled := _flat(GOLD, 6)
		filled.set_content_margin_all(5)
		s.add_theme_stylebox_override("slider", track)
		for state in ["grabber_area", "grabber_area_highlight"]:
			s.add_theme_stylebox_override(state, filled)
		var percent := Label.new()
		percent.text = "%d%%" % roundi(s.value * 100.0)
		percent.custom_minimum_size.x = 60
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.add_theme_color_override("font_color", GOLD)
		s.value_changed.connect(func(x):
			Sfx.set_opt(part[0], x)
			percent.text = "%d%%" % roundi(x * 100.0))
		s.drag_ended.connect(func(_changed): Sfx.play("chop"))
		line.add_child(s)
		line.add_child(percent)
	var remind := _group_card(list, "PENGINGAT", "Pengingat lokal · tanpa internet")
	_toggles(remind, [["notif", "Notifikasi Pos penuh & Kebun siap"]])
	_label(remind, "Pos penuh (8 jam) & Kebun matang. Android 13+ meminta izin notifikasi.", 15, true, DIM)
	_label(remind, "Sesudah HP dinyalakan ulang, buka game sekali supaya jadwal terpasang lagi.", 15, true, DIM)
	_label(remind, "Tidak muncul saat game ditutup? Matikan hemat baterai / izinkan autostart (Infinix, Xiaomi, Oppo, Vivo).", 15, true, DIM)
	notif_state = _label(remind, "", 16, true, Color("4ade80"))
	notif_warn = _box(remind, true, 6)
	_label(notif_warn, "Notifikasi game ini diblokir oleh HP.", 17, true, Color("fda4af"))
	_button(notif_warn, "Buka Pengaturan Notifikasi HP", _open_notif_settings, "settings", "blue")
	_refresh_reminder()
	var screen := _group_card(list, "GRAFIS & LAYAR", "Atur agar game lancar di HP-mu.")
	var note := Label.new()
	_choice(screen, "GRAFIS", ["Otomatis", "Hemat", "Normal", "Tinggi"], Sfx.opt.gfx, func(i):
		Sfx.set_opt("gfx", i)
		Sfx.set_opt("lite", false)  # memilih lagi = mencoba dari grafis penuh
		Sfx.set_opt("step", 0)
		note.text = GFX_NOTES[i]
		_graphics())
	note.text = GFX_NOTES[Sfx.opt.gfx]
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Color("7dd3fc"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.add_child(note)
	if OS.has_feature("mobile") and not playing:
		_choice(screen, "Orientasi", ["Lanskap", "Potret"], 1 if Sfx.opt.potret else 0, func(i):
			if Sfx.opt.potret == (i == 1):
				return
			Sfx.set_opt("potret", i == 1)
			_curtain(i == 1)
			var back: Control = curtain.get_child(0)
			back.create_tween().tween_property(back, "modulate:a", 1.0, 0.15).from(0.0)
			get_tree().create_timer(0.16).timeout.connect(_orient)  # HP baru diputar sesudah tirai menutup
			get_tree().create_timer(1.5).timeout.connect(_curtain_open))  # cadangan bila ukuran layar tidak berubah
		_label(screen, "Potret hanya untuk game ini. Rotasi otomatis HP tidak diubah.", 15, false, Color("7dd3fc"))
	_choice(screen, "Batas FPS", ["30", "60", "90", "120"], Sfx.CAPS.find(Sfx.fps_cap(Sfx.opt)), func(i):
		Sfx.set_opt("cap", Sfx.CAPS[i])
		_graphics())
	var hint := _label(screen, "30 = adem dan hemat baterai. 90/120 hanya terasa di layar yang mendukung, lebih boros.", 15, false, Color("7dd3fc"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toggles(screen, [["shake", "Guncangan layar & kilat"], ["assist", "Bantu kamera saat menyerang"],
		["meter", "Tampilkan FPS dan jaringan (ms)"], ["fps", "Tampilkan juga pemakaian RAM"]])
	var mood := _group_card(list, "SUASANA DUNIA", "Cuaca dan waktu di dalam permainan.")
	_toggles(mood, [["weather", "Efek cuaca (kabut, hujan, salju, pasir)"]])
	_choice(mood, "Siang-malam", ["Ikut jam HP", "Bergulir (4 menit)", "Selalu siang"], Sfx.opt.sky, func(i):
		Sfx.set_opt("sky", i)
		world.night_now = -1.0  # pakai pilihan baru sekarang juga
		world.sky_wait = 0.0
		_graphics())


func show_credits() -> void:
	var v := popup("Kredit aset", 900)
	var list := _scroll(v, 420)
	Panduan.section(self, list, "Rimba Tycoon", ["© 2026 Riyan. Hak cipta dilindungi."])
	for part in FileAccess.get_file_as_string("res://assets/CREDITS.md").split("\n## "):
		var lines := Array(part.split("\n")).map(func(l): return l.strip_edges().trim_prefix("# ").trim_prefix("- ")).filter(func(l): return l != "")
		if lines.size() > 1:
			Panduan.section(self, list, lines[0], lines.slice(1))


# ---------- riwayat: sebelum -> sesudah tiap versi ----------

func show_history() -> void:
	var v := popup("Riwayat versi", 1100)
	var list := _scroll(v, 520)
	for entry in FileAccess.get_file_as_string("res://CHANGELOG.md").split("\n## ").slice(1):
		var lines: PackedStringArray = entry.strip_edges().split("\n")
		var card := _card(list, CARD)
		_label(card, "Versi " + lines[0], 24, false, GOLD)
		var number: String = lines[0].get_slice(" ", 0)
		if Update.has_changes(number):
			_button(card, "Lihat gambar sebelum dan sesudah", Update.show_changes.bind(number), "search")
		var head := _box(card, false, 12)
		_label(head, "Sebelum", 17, true, Color("ff8a80"))
		_label(head, "Sesudah", 17, true, Color("69f0ae"))
		for line in lines.slice(1):
			var text := line.trim_prefix("- ").strip_edges()
			if text == "":
				continue
			if not " => " in text:
				_label(card, "• " + text, 18, false)
				continue
			var row := _box(card, false, 12)
			for side in [[text.get_slice(" => ", 0), Color(0.55, 0.15, 0.15, 0.35)], [text.get_slice(" => ", 1), Color(0.05, 0.5, 0.3, 0.35)]]:
				var cell := _card(row, side[1])
				cell.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
				_label(cell, side[0], 17, false)


# ---------- pengaduan ----------

# Layar game difoto dulu (tanpa popup), supaya bisa dilampirkan.
func _open_complaint() -> void:
	close_popup()
	await RenderingServer.frame_post_draw
	report.screen = get_viewport().get_texture().get_image()
	if report.name == "":
		report.name = Sfx.opt.name
	show_complaint()


# Balon mengambang: buka layar yang bermasalah (menu, popup, atau saat main), lalu ketuk untuk memotretnya.
func _bug_bubble() -> void:
	close_popup()
	if is_instance_valid(bubble_btn):
		return
	bubble_btn = CanvasLayer.new()
	bubble_btn.layer = 16
	add_child(bubble_btn)
	var ball := _button(bubble_btn, "FOTO BUG", func(): pass, "search", "gold")
	ball.size = Vector2(170, 64)
	ball.position = Vector2(get_viewport().get_visible_rect().size.x / 2 - 85, 8)
	var drag := {"moved": 0.0}
	ball.button_down.connect(func(): drag.moved = 0.0)
	ball.gui_input.connect(func(e: InputEvent):
		if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask != 0 and not DisplayServer.is_touchscreen_available()):
			drag.moved += e.relative.length()
			ball.position += e.relative)
	ball.pressed.connect(func():
		if drag.moved > 14.0:  # digeser, bukan diketuk
			return
		bubble_btn.visible = false
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		bubble_btn.queue_free()
		_crop_shot(shot))
	_toast("Buka layar yang bermasalah, lalu ketuk FOTO BUG (balon bisa digeser)")


# Pilih bagian gambar dengan menyeret kotak, atau pakai seluruh layar.
func _crop_shot(shot: Image) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 17
	add_child(layer)
	var was_paused := get_tree().paused
	get_tree().paused = not racing
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport().get_visible_rect().size
	var photo := TextureRect.new()
	photo.theme = theme
	photo.texture = ImageTexture.create_from_image(shot)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_SCALE
	photo.size = view
	layer.add_child(photo)
	var area := ReferenceRect.new()
	area.editor_only = false
	area.border_color = Color("f43f5e")
	area.border_width = 5.0
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.visible = false
	photo.add_child(area)
	var from := {"at": Vector2.ZERO}
	photo.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			from.at = e.position
			area.visible = false
		elif e is InputEventMouseMotion and e.button_mask != 0:
			var box := Rect2(from.at, Vector2.ZERO).expand(e.position).intersection(Rect2(Vector2.ZERO, view))
			area.position = box.position
			area.size = box.size
			area.visible = box.size.x > 20 and box.size.y > 20)
	var bar := _box(photo, false, 10)
	bar.position = Vector2(view.x / 2 - 330, view.y - 76)
	bar.custom_minimum_size = Vector2(660, 60)
	var finish := func(picked: Image):
		crop_cancel = Callable()
		get_tree().paused = was_paused
		layer.queue_free()
		if playing:
			show_pause()
		if picked:
			report.image = picked
			report.screen = picked
		if report.name == "":
			report.name = Sfx.opt.name
		show_complaint()
	crop_cancel = finish.bind(null)
	_button(bar, "Pakai kotak", func():
		var scale_ := Vector2(shot.get_size()) / view
		var box := Rect2i(Rect2(area.position * scale_, area.size * scale_))
		finish.call(shot.get_region(box) if area.visible else shot), "check", "main")
	_button(bar, "Seluruh layar", func(): finish.call(shot), "video")
	_button(bar, "Batal", func(): finish.call(null), "x")
	var hint := _label(photo, "Seret jari untuk menandai bagian yang bermasalah", 22, true, Color.WHITE)
	hint.add_theme_constant_override("outline_size", 10)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.position = Vector2(0, 10)
	hint.size = Vector2(view.x, 30)


func show_complaint(note := "") -> void:
	var v := popup("Pengaduan", 900)
	var list := _scroll(v, 460)
	_label(list, "Nama (wajib diisi)", 15, false, DIM)
	var name_edit := LineEdit.new()
	name_edit.text = report.name
	name_edit.max_length = 30
	name_edit.custom_minimum_size.y = 46
	name_edit.text_changed.connect(func(x): report.name = x)
	list.add_child(name_edit)
	var kinds := _box(list, false)
	for kind in ["Bug", "Kritik", "Saran"]:
		_button(kinds, kind, func():
			report.kind = kind
			show_complaint(), "", "main" if report.kind == kind else "soft")
	var text := TextEdit.new()
	text.placeholder_text = "Tulis aduanmu di sini..."
	text.text = report.text
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.custom_minimum_size.y = 130
	text.text_changed.connect(func(): report.text = text.text)
	list.add_child(text)
	var attach := _box(list, false)
	_button(attach, "Pilih gambar", _pick_image, "search")
	_button(attach, "Pakai screenshot game", func():
		report.image = report.get("screen")
		show_complaint(), "video")
	_button(list, "Balon foto bug (potret layar lain)", _bug_bubble, "search", "gold")
	if report.image:
		var preview := TextureRect.new()
		preview.texture = ImageTexture.create_from_image(report.image)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.y = 180
		list.add_child(preview)
		_button(list, "Hapus gambar", func():
			report.image = null
			show_complaint(), "x")
	_label(v, note, 17, true, Color("ff8a80"))
	_button(v, "Kirim lewat WhatsApp", _send_complaint, "share-2", "main")


func _send_complaint() -> void:
	if report.name.strip_edges() == "":
		show_complaint("Nama wajib diisi.")
		return
	if report.text.strip_edges() == "" and report.image == null:
		show_complaint("Isi aduan atau lampirkan gambar.")
		return
	Sfx.set_opt("name", report.name.strip_edges())
	var body := "PENGADUAN RIMBA TYCOON v%s\nNama: %s\nJenis: %s\n\n%s" % [Update.version(), report.name.strip_edges(), report.kind, report.text.strip_edges()]
	var path := ""
	if report.image:
		DirAccess.make_dir_recursive_absolute("user://aduan")
		path = "user://aduan/aduan.jpg"
		var img: Image = report.image.duplicate()
		if img.get_width() > 1600:
			img.resize(1600, img.get_height() * 1600 / img.get_width())
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(path, 0.85)
	if Sfx.opt.crash != "":
		body += "\n\n[Laporan tertutup sendiri]\n" + str(Sfx.opt.crash).left(500)
	Update.send_complaint(body, path)


func _pick_image() -> void:
	DisplayServer.file_dialog_show("Pilih gambar", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Gambar;image/png,image/jpeg,image/webp"]),
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if not ok or paths.is_empty():
				return
			var data := FileAccess.get_file_as_bytes(paths[0])
			var img := Image.new()
			var result := ERR_FILE_CANT_READ
			if data.size() > 12:
				if data[0] == 0x89:
					result = img.load_png_from_buffer(data)
				elif data[0] == 0xFF:
					result = img.load_jpg_from_buffer(data)
				else:
					result = img.load_webp_from_buffer(data)
			if result == OK:
				report.image = img
			show_complaint.call_deferred("" if result == OK else "Gambar tidak bisa dibuka. Pakai screenshot game saja."))
