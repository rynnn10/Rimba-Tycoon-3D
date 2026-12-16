# Update terakhir: Kamis, 17/12/2026 00:04 WIB
# Menu, HUD, kontrol sentuh, popup. Aturan di game.gd, tampilan 3D di world.gd.
extends Node

const World := preload("res://world.gd")
const Screens := preload("res://screens.gd")
const Social := preload("res://social.gd")
const Mabar := preload("res://mabar.gd")
const Lokasi := preload("res://lokasi.gd")
const Lapor := preload("res://lapor.gd")
const Hias := preload("res://hias.gd")
const Panduan := preload("res://panduan.gd")
const BASE_FONT := preload("res://font/fredoka.ttf")
const UPDATED := "Kamis, 17/12/2026 00:13 WIB"  # diisi otomatis oleh rilis.py
const INK := Color("f8fafc")
const DIM := Color("a5b4cf")
const GOLD := Color("ffd166")
const CARD := Color(1, 1, 1, 0.07)
const PANEL := Color("2b2f6e")
const KINDS := {"soft": Color("3b4a72"), "main": Color("10b981"), "gold": Color("f59e0b"), "red": Color("f43f5e"),
	"blue": Color("3b82f6"), "violet": Color("8b5cf6")}
const STICK := 90.0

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
# sentuhan: index jari -> "stick" / "cam" / "chop" / "jump"
var touches := {}
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var stick_base: Panel
var stick_knob: Panel
var chop_btn: Panel
var jump_btn: Panel
var dash_btn: Panel
var lokasi: Node
var skill_btn: Panel
var flash: ColorRect
var hud_hearts: Label
var skill_label: Label
var hud_time: Label
var hud_score: Label
var hud_goal: Label
var hud_combo: Label
var hud_power: Label
var hud_bag: Label
var hp_bar: ProgressBar
var goal_bar: ProgressBar
var radar: Control
var profile := {}
var mode := "babak"
var mabar: Node
var racing := false  # babak ini lomba mabar
var found_host := ""  # IP room yang ditemukan di Wi-Fi
var board_label: Label
var radar_y := 104.0
var map_id := 0  # peta petualangan yang sedang dijelajahi
var fps_label: Label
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
	theme = _make_theme()
	profile = Meta.load_from(Sfx.opt.profile)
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
	mabar.failed.connect(_toast)
	mabar.started.connect(_race)
	mabar.found.connect(func(ip, host_name):
		found_host = ip
		_toast("Room %s ditemukan, tekan Gabung" % host_name)
		_mabar_changed())
	lokasi = Lokasi.new()
	add_child(lokasi)
	var crash := Lapor.read(int(Sfx.opt.crash_seen))  # baca sebelum jejak baru ditulis
	if not crash.is_empty():
		Sfx.set_opt("crash_seen", crash.at)
		Sfx.set_opt("crash", crash.text)
		Social.report(self)
	_orient()
	_fps_overlay()
	_graphics()
	Update.message.connect(_toast)
	show_menu()
	Update.check()
	if OS.get_cmdline_user_args().is_empty():  # alat foto/uji tidak perlu intro
		_intro()
	Social.sync_profile(self)
	var gift := Meta.daily(profile, Screens.today())
	if gift > 0:
		save_profile()
		_toast("Bonus harian: +%d koin" % gift)


# Landscape mengikuti kemiringan HP walau rotasi otomatis dimatikan.
# Godot hanya memasang "userLandscape" (patuh kunci rotasi), jadi diganti ke sensorLandscape.
func _orient() -> void:
	if Engine.has_singleton("AndroidRuntime"):
		Engine.get_singleton("AndroidRuntime").getActivity().setRequestedOrientation(6)


# Animasi pembuka: huruf judul melompat satu-satu.
func _intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var back := ColorRect.new()
	back.theme = theme
	back.color = Color("1b1f4b")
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
	_label(column, "Tebang. Lawan. Bertualang.", 22, true, DIM)
	var close := func():
		if not is_instance_valid(back) or back.has_meta("tutup"):
			return
		back.set_meta("tutup", true)
		var tw := back.create_tween()
		tw.tween_property(back, "modulate:a", 0.0, 0.35)
		tw.tween_callback(layer.queue_free)
	back.gui_input.connect(func(e):
		if e is InputEventMouseButton or e is InputEventScreenTouch:
			close.call())
	get_tree().create_timer(3.0).timeout.connect(close)


# ---------- performa ----------

# Memori yang dipakai aplikasi (MB). Di Android dibaca dari sistem.
static func memory_mb() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f and not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return int(line.to_int() / 1024)
	return int(OS.get_static_memory_usage() / 1048576.0)


func _fps_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	fps_label = _label(layer, "", 16, false, Color.WHITE)
	fps_label.add_theme_constant_override("outline_size", 6)
	fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fps_label.offset_top = -28
	fps_label.offset_left = 10
	fps_label.add_theme_font_size_override("font_size", 14)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func():
		fps_label.visible = Sfx.opt.meter or Sfx.opt.fps
		if fps_label.visible:
			var text := "FPS %d  ·  %s" % [Engine.get_frames_per_second(), "%d ms" % ping if ping >= 0 else "offline"]
			if Sfx.opt.fps:
				text += "  ·  RAM %d MB  ·  grafis %d MB  ·  musuh %d" % [memory_mb(),
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, game.s.enemies.size() if game else 0]
			fps_label.text = text
		# HP kewalahan: turunkan grafis sendiri
		slow = slow + 0.5 if playing and not overlay and Engine.get_frames_per_second() < 30 else 0.0
		if slow >= 5.0 and not Sfx.opt.lite:
			Sfx.set_opt("lite", true)
			_graphics()
			_toast("Grafis hemat dinyalakan agar tidak patah-patah"))
	add_child(timer)


# Jeda jaringan. Tamu mabar Wi-Fi: ke host. Selain itu: waktu menyambung ke 1.1.1.1 (tanpa mengirim data).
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
	var lite: bool = Sfx.opt.lite
	world.sun.shadow_enabled = not lite
	world.leaves.emitting = not lite
	world.environment.glow_enabled = not lite
	get_viewport().scaling_3d_scale = 0.7 if lite else 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_orient()
	elif what == NOTIFICATION_APPLICATION_PAUSED and playing:
		keep()  # Android bisa mematikan aplikasi di latar belakang
		if not overlay:
			show_pause()


# Sekali: mundur satu langkah. Dua kali dalam 2 detik: tanya mau keluar.
func _back() -> void:
	var now := Time.get_ticks_msec()
	var twice := now - last_back < 2000
	last_back = now
	if Update.is_open():
		Update.close()
	elif overlay and overlay.has_meta("keluar"):  # kembali = "Tidak"
		_stay()
	elif twice and not (game and game.s.over):  # layar hasil jangan sampai tertimpa
		_ask_quit()
	elif overlay:
		if playing or not (game and game.s.over):
			close_popup()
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
	if playing and not racing:
		keep()
		_label(v, "Permainan bisa dilanjutkan dari menu MAIN.", 18, true, DIM)
	_button(v, "Ya, keluar", get_tree().quit, "x", "red")
	_button(v, "Tidak", _stay, "play", "main")


func _stay() -> void:
	close_popup()
	if playing:
		show_pause()  # jangan langsung lanjut, beri waktu bersiap


# ---------- permainan ----------

# how "tualang": level = nomor peta; carry = keadaan yang dibawa dari peta sebelumnya.
func start(level: int, how := "babak", carry := {}, seed_value := 0) -> void:
	close_popup()
	save_wait = 3.0
	racing = how == "babak" and seed_value != 0
	mode = how
	game = Game.new()
	game.setup(level, seed_value, profile, how)
	if how == "tualang":
		map_id = level
		profile.adv.at = level
		if not level in profile.adv.seen:
			profile.adv.seen.append(level)
		save_profile()
	menu_spin = false
	world.set_hero(profile.char, profile.weapon)
	world.set_theme(game.s.theme)
	world.reset()
	if carry.has("from"):
		game.s.hearts = clampi(carry.hearts, 1, game.s.max_hearts)
		game.s.rage = carry.rage
		var at := game.entry(carry.from)
		world.player.position = Vector3(at.x, 0, at.y)
	world.sync(game.s)
	touches.clear()
	stick = Vector2.ZERO
	pending = {}
	playing = true
	_hud()
	if how == "tualang":
		_toast("%s  ·  %s" % [Data.MAPS[level].name, "sudah selesai" if game.s.puzzle.solved else Puzzle.HINTS[game.s.puzzle.type]])
	elif how == "buru":
		_toast("%s  ·  habisi anak buah, lalu bosnya" % Data.HUNTS[level].name)
	elif how == "jelajah":
		_toast("Bebas mencari. Tombol TOKO untuk belanja")
	else:
		_toast("Mode Bertahan" if how == "bertahan" else "Babak %d  ·  %s" % [level, Data.THEMES[game.s.theme].name])


func _race(seed_value: int, level: int) -> void:
	start(level, "babak", {}, seed_value)
	_toast("Lomba dimulai! Skor tertinggi menang")


# Perbarui lobi atau papan hasil bila sedang tampil.
func _mabar_changed() -> void:
	if overlay and overlay.has_meta("lobi"):
		if overlay.get_meta("lobi") != Social.lobby_key(self):
			Social.lobby(self)
	elif overlay and overlay.has_meta("juara"):
		overlay.get_meta("juara").text = _ranking_text()


func _ranking_text() -> String:
	var lines: Array[String] = []
	var list: Array = mabar.ranking()
	for i in list.size():
		lines.append("%d. %s  %d%s" % [i + 1, list[i].name, list[i].score, "" if list[i].done else "  (masih main)"])
	return "\n".join(lines)


# Masukkan isi kantong perjalanan ke gudang (sekali saja).
func _bank_trip() -> void:
	if game and mode in ["tualang", "jelajah"]:
		Meta.bank(profile, game.s, 0, Screens.today())
		for k in game.s.bag:
			game.s.bag[k] = 0
		game.s.kills = 0
		game.s.bosses = 0
		save_profile()
		keep()  # kantong sudah masuk gudang, simpanan lanjutan ikut diperbarui


func _travel(to: int) -> void:
	var carry := {"from": map_id, "hearts": game.s.hearts, "rage": game.s.rage}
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
		"tualang":
			return map_id
		"buru":
			return game.s.hunt.map
		"jelajah":
			return game.s.theme
	return game.s.level


func keep() -> void:
	if not game or not playing or racing or game.s.over:
		return
	var f := FileAccess.open(save_path(mode), FileAccess.WRITE)
	if f:
		f.store_var({"v": Update.version(), "arg": level_arg(), "at": world.pos2(), "yaw": world.yaw, "game": game.snapshot()})


# Kosong bila tidak ada, atau dibuat versi lain.
func saved(how: String) -> Dictionary:
	var f := FileAccess.open(save_path(how), FileAccess.READ)
	var data = f.get_var() if f else null
	return data if data is Dictionary and data.get("v") == Update.version() else {}


func forget(how: String) -> void:
	DirAccess.remove_absolute(save_path(how))


# Kartu mode: tawarkan melanjutkan bila ada simpanan, kalau tidak langsung jalan.
func enter(how: String, fresh: Callable) -> void:
	var data := saved(how)
	if data.is_empty():
		fresh.call()
		return
	var s: Dictionary = data.game.s
	var where := {"babak": "Babak %d" % s.level, "bertahan": "Bertahan %d detik" % int(s.elapsed),
		"tualang": Data.MAPS[data.arg if how == "tualang" else 0].name, "buru": Data.HUNTS[data.arg if how == "buru" else 0].name,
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
	start(data.arg, how)
	if not game.resume(data.game):
		forget(how)
		_toast("Simpanan lama tidak bisa dibuka, mulai baru")
		return
	game.apply_gear(profile)
	game.s.hearts = clampi(game.s.hearts, 1, game.s.max_hearts)
	world.reset()
	world.set_theme(game.s.theme)
	world.player.position = Vector3(data.at.x, 0, data.at.y)
	world.yaw = data.yaw
	game.s.safe = maxf(game.s.safe, 2.0)  # waktu bersiap
	world.sync(game.s)
	_toast("Permainan dilanjutkan")


func save_profile() -> void:
	Sfx.set_opt("profile", profile.duplicate(true))


func _process(delta: float) -> void:
	_ping()
	save_wait -= delta
	if save_wait <= 0.0:
		save_wait = 3.0
		Lapor.mark("%s%s" % ["mode " + mode if playing else "layar", "" if not overlay else " (popup %s)" % last_popup], memory_mb())
		keep()
	if menu_spin:
		world.yaw += delta * 0.15
		world.move(Vector2.ZERO, delta, 1.0)
	if not playing or overlay or Update.is_open():
		return
	var input := stick
	if input == Vector2.ZERO:
		input = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	world.move(input, delta, game.s.speed * (1.5 if game.s.boots > 0.0 else 1.0))
	if Input.is_physical_key_pressed(KEY_SPACE):
		_jump()
	cooldown -= delta
	if Input.is_physical_key_pressed(KEY_Q):
		_skill()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_dash()
	var attacking: bool = Input.is_physical_key_pressed(KEY_E) or "chop" in touches.values()
	if cooldown <= 0.0 and attacking:
		_swing()  # tahan tombol = menebang terus
	_aim(delta, attacking and input == Vector2.ZERO)
	if not pending.is_empty():
		pending.wait -= delta
		if pending.wait <= 0.0:
			_react(game.apply(pending.action))
			pending = {}
	_react(game.apply({"t": "tick", "dt": delta, "at": world.pos2(), "air": world.airborne()}))
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, game.s.over)
	world.sync(game.s)
	world.sync_ghosts(mabar.others() if racing else [])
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
	for group in [[["attack", game.s.enemies]], [["use", pieces]], [["chop", game.s.trees], ["mine", game.s.ores]]]:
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


func _dash() -> void:
	if game.apply({"t": "dash"}).is_empty():
		return
	world.dash(stick)
	Sfx.play("jump", 0.6, 1.5)
	Sfx.vibrate(20)


func _swing() -> void:
	var at := world.pos2()
	var found := _target()
	var kind: String = found[0] if found.size() else ""
	var target: Dictionary = found[1] if found.size() else {}
	cooldown = game.s.wait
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
	var radius := 9.0 if game.s.jurus in ["akar", "gempa"] else Game.SKILL_REACH
	var at := world.pos2()
	var hit: Array = game.s.enemies.filter(func(f): return at.distance_to(f.pos) <= radius).map(func(f): return f.pos)
	world.spin(Color(game.s.tracer) if special else Color("fbbf24"), radius, game.s.jurus, hit)
	_banner(Meta.jurus_name(profile) + "!", Color(game.s.tracer) if special else GOLD)
	cooldown = 0.8
	pending = {}
	_react(game.apply({"t": "skill", "at": at}))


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
	if world.jump():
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
				world.damage_text(ev.pos, "-%d" % Data.num(ev.dmg), Color.WHITE)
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
				_solved()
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
			"item":
				Sfx.play("power")
				world.popup_text(world.pos2(), Meta.gold_name(profile) if ev.type == "kapak" else Data.ITEMS[ev.type][1], Data.ITEMS[ev.type][0].lightened(0.3))
				if ev.type == "bom":
					world.ring(world.pos2(), 12.0, Color("f97316"))
					world.shake = 0.9
					_flash(Color(1.0, 0.6, 0.2, 0.5))
			"mine":
				Sfx.play("hit", 0.7, 1.6)
				world.hit_solid(ev.id, Color("e5e7eb"))
			"ore":
				Sfx.play("power", 0.8, 1.3)
				world.burst(ev.pos, Color(Data.ORES[ev.type].color), 34)
				var got: String = "Peti terbuka!" if ev.type == "peti" else "+%d %s" % [ev.amount, "emas" if ev.type == "emas" else "batu bara"]
				world.popup_text(ev.pos, got, Color("fde68a"))
			"need_pickaxe":
				Sfx.play("lose", 0.5)
				_toast("Butuh Pickaxe! Beli di Toko.")
			"coin":
				Sfx.play("combo", 0.5, 1.8)
			"chest":
				_toast("Peti harta muncul!")
			"shoot":
				Sfx.play("jump", 0.5, 1.7)
			"blink":
				world.burst(ev.pos, Color("c4b5fd"), 20)
			"hit":
				Sfx.play("hit")
				Sfx.vibrate(250)
				world.popup_text(world.pos2(), "-5 DETIK", Color("ff6b6b"))
			"log":
				_toast("Awas batang! Lompati.")
			"spawn":
				for f in game.s.enemies:
					if f.id == ev.id:
						world.burst(f.pos, Color("8b6b4a"), 20, 0.1)
			"strike":
				world.strike(ev.pos, ev.to, ev.kind == "bos")
			"windup":
				Sfx.play("tap", 0.7, 0.6)
			"foe_hit":
				Sfx.play("hit", 0.8, randf_range(1.1, 1.3))
				Sfx.vibrate(30)
				world.foe_hit(ev.id)
			"kill":
				Sfx.play("fall", 0.7, 1.4)
				Sfx.play("combo", 0.8, 0.9 + ev.combo * 0.12)
				Sfx.vibrate(200 if ev.boss else 60)
				world.kill(ev.id, ev.pos, ev.points, ev.combo, ev.boss)
				_hit_stop(0.25 if ev.boss else 0.05)
				if ev.boss:
					_toast("BOS TUMBANG!")
			"hurt":
				Sfx.play("hit", 1.0, 0.7)
				Sfx.vibrate(250)
				world.hurt()
				_flash(Color(0.9, 0.05, 0.05, 0.45))
			"skill":
				Sfx.play("power", 1.0, 0.7)
				Sfx.vibrate(150)
				_flash(Color(1.0, 0.85, 0.3, 0.4))
			"wave":
				_toast("Gelombang %d dari %d" % [ev.n, Data.HUNT_WAVES])
			"boss":
				Sfx.play("lose", 1.0, 0.6)
				_toast("BOS DATANG!")
				_flash(Color(0.5, 0.1, 0.8, 0.45))
			"over":
				_finish(ev.stars, ev.fainted)


func _flash(color: Color) -> void:
	if not is_instance_valid(flash):
		return
	flash.color = color
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.4)


func _finish(stars: int, fainted: bool) -> void:
	playing = false
	touches.clear()
	pending = {}
	if not racing:
		forget(mode)  # sudah selesai: tidak ada yang dilanjutkan
	world.celebrate(stars > 0 or (mode in ["bertahan", "jelajah"] and not fainted))
	var finished := game
	await get_tree().create_timer(1.3).timeout  # beri waktu animasi menang/pingsan
	if game != finished or playing:
		return
	if fainted and not racing and not game.s.revived and profile.coins >= Data.REVIVE_COST:
		var v := popup("Kamu pingsan", 700, false)
		_label(v, "Hidup lagi dengan 3 nyawa? Koinmu: %d" % profile.coins, 22)
		_button(v, "Hidup lagi (%d koin)" % Data.REVIVE_COST, _revive, "refresh-cw", "gold")
		_button(v, "Selesai", _results.bind(stars, fainted), "x")
		return
	_results(stars, fainted)


func _revive() -> void:
	if not game.revive():
		return
	profile.coins -= Data.REVIVE_COST
	save_profile()
	close_popup()
	world.reset_pose()
	playing = true


func _results(stars: int, fainted: bool) -> void:
	if mode == "buru":
		_hunt_results(stars)
		return
	if mode == "jelajah":
		var got := "Dibawa pulang: %d koin, %d kayu, %d batu bara, %d emas, %d kristal" % [game.s.bag.coins, game.s.bag.wood, game.s.bag.coal, game.s.bag.gold, game.s.bag.kristal]
		var area: int = game.s.theme
		_bank_trip()
		var end := popup("Kamu pingsan", 760, false)
		_label(end, got, 22, true, GOLD)
		_button(end, "Jelajah lagi", start.bind(area, "jelajah"), "refresh-cw", "main")
		_button(end, "Menu", show_menu, "arrow-left")
		return
	if mode == "tualang":
		_bank_trip()
		var box := popup("Kamu pingsan", 700, false)
		_label(box, "Coba lagi dari %s. Peta yang sudah selesai tetap tersimpan." % Data.MAPS[map_id].name, 22)
		_button(box, "Coba lagi", start.bind(map_id, "tualang"), "refresh-cw", "main")
		_button(box, "Menu", show_menu, "arrow-left")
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
	var v := popup(title, 820, false)
	if not endless:
		_label(v, "★".repeat(stars) + "☆".repeat(3 - stars), 72, true, GOLD)
	_label(v, "Skor %d%s" % [game.s.score, "  ·  peringkat #%d" % rank if rank > 0 else ""], 30)
	_label(v, "Pohon %d%s  ·  Musuh kalah %d" % [game.s.felled, "" if endless else " dari target %d" % Game.target_for(level), game.s.kills], 22, true, DIM)
	_label(v, "Dapat: %d koin, %d kayu, %d batu bara, %d emas" % [int(game.s.bag.coins) + stars * 20, game.s.bag.wood, game.s.bag.coal, game.s.bag.gold], 22, true, GOLD)
	if racing:
		mabar.report(world.pos2(), world.player.rotation.y, game.s.score, game.s.hearts, true)
		var table := _label(v, _ranking_text(), 24)
		overlay.set_meta("juara", table)
		for seat in mabar.others():
			if not Social.is_friend(self, seat.code):
				_button(v, "+ Teman: %s" % seat.name, Social.add_friend.bind(self, seat), "user", "violet")
		var again := _box(v, false)
		_button(again, "Menu", show_menu, "arrow-left")
		_button(again, "Kembali ke lobi", func():
			show_menu()
			Social.lobby(self), "play", "main")
		return
	var row := _box(v, false)
	_button(row, "Menu", show_menu, "arrow-left")
	_button(row, "Toko", Screens.shop.bind(self))
	_button(row, "Ulangi", start.bind(level, mode), "refresh-cw")
	if stars > 0:
		_button(row, "Babak %d" % (level + 1), start.bind(level + 1), "play", "main")


func _hunt_results(stars: int) -> void:
	var i: int = game.s.hunt.map
	var won: bool = game.s.hunt.won and stars > 0
	Meta.bank(profile, game.s, stars, Screens.today())
	var bonus := 0
	if won:  # hadiah penuh hanya untuk kemenangan pertama
		bonus = (100 + 40 * i) / (1 if i >= profile.hunt else 4)
		profile.coins += bonus
		profile.hunt = maxi(profile.hunt, i + 1)
	save_profile()
	Social.sync_profile(self)
	Sfx.play("win" if won else "lose")
	var v := popup("%s tumbang!" % Data.HUNTS[i].boss if won else "Kamu pingsan", 820, false)
	if won:
		_label(v, "★".repeat(stars) + "☆".repeat(3 - stars), 64, true, GOLD)
	_label(v, "Musuh kalah %d  ·  hadiah %d koin" % [game.s.kills, bonus + int(game.s.bag.coins)], 24, true, GOLD)
	var row := _box(v, false)
	_button(row, "Menu", show_menu, "arrow-left")
	_button(row, "Ulangi", start.bind(i, "buru"), "refresh-cw")
	if won and i + 1 < Data.HUNTS.size():
		_button(row, "Map berikutnya", start.bind(i + 1, "buru"), "play", "main")
	elif won:
		_label(v, "Semua bos sudah kalah. Peta baru menyusul!", 20, true, DIM)


func show_pause() -> void:
	if not playing:
		return
	touches.clear()
	stick = Vector2.ZERO
	var v := popup("Jeda", 760, false)
	_button(v, "Lanjut", close_popup, "play", "main")
	if not racing:
		var again: int = game.s.level
		if mode == "tualang":
			again = map_id
		elif mode == "buru":
			again = game.s.hunt.map
		elif mode == "jelajah":
			again = game.s.theme
		_button(v, "Ulangi", start.bind(again, mode), "refresh-cw")
	if mode == "tualang":
		_button(v, "Peta dunia", func():
			_bank_trip()
			show_menu()
			Screens.atlas(self), "flag", "blue")
	_button(v, "Menu utama", show_menu, "arrow-left")
	if mode == "tualang" and not game.s.puzzle.solved:
		_label(v, "Teka-teki: " + Puzzle.HINTS[game.s.puzzle.type], 18, true, GOLD)
	_label(v, "Keluar sekarang pun bisa dilanjutkan dari menu MAIN.", 16, true, DIM)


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
	return root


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
	racing = false
	playing = false
	get_tree().call_group("pesan", "queue_free")  # pesan dari permainan tidak menimpa menu
	menu_spin = true
	game = null
	world.set_hero(profile.char, profile.weapon)
	var level: int = Sfx.opt.unlocked
	world.set_theme(Data.theme_of(level))
	world.reset()
	var demo := Game.new()
	demo.setup(level, 11)
	var kinds: Array = Data.THEMES[demo.s.theme].foes
	for spot in [Vector2(4, 1), Vector2(6, -3), Vector2(2.5, -5)]:
		demo.spawn_foe(kinds[int(spot.x) % kinds.size()], spot).wake = 0.0
	world.sync(demo.s)
	_screen()
	var v := _panel(0, 1, 500)
	var logo := _label(v, "RIMBA TYCOON", 46, true, GOLD)
	logo.add_theme_color_override("font_outline_color", Color("7c2d12"))
	logo.add_theme_constant_override("outline_size", 12)
	_label(v, "%d koin  ·  %d kayu  ·  %d bara  ·  %d emas" % [profile.coins, profile.wood, profile.coal, profile.gold], 17, true, DIM)
	var big := _button(v, "MAIN", Screens.play_menu.bind(self), "play", "main")
	big.custom_minimum_size.y = 96
	big.add_theme_font_size_override("font_size", 40)
	var claimable := Data.MISSIONS.filter(func(x): return Meta.can_claim(profile, x)).size()
	_button(v, "Bekal", _menu_gear, "cart", "gold")
	_button(v, "Sosial", _menu_social, "user", "red")
	_button(v, "Prestasi (%d)" % claimable if claimable else "Prestasi", _menu_awards, "trophy", "violet")
	var chip := _panel(2, 0, 250)
	_button(chip, "%s\nEdit profil" % Social.my_name(), Social.profile.bind(self), "user", "violet")
	var row := _box(v, false)
	_button(row, "Pengaturan", show_settings, "settings")
	_small(row, "share-2", Update.share_app)
	_small(row, "volume-x" if Sfx.opt.mute else "volume-2", show_sound)
	_label(v, "v%s · %s\n© 2026 Riyan. Hak cipta dilindungi." % [Update.version(), UPDATED], 14, true, DIM)
	world.tidy()


func _menu_gear() -> void:
	Screens.category(self, "Bekal", [
		["Toko", "Jual hasil, beli upgrade", "cart", "gold", Screens.shop.bind(self)],
		["Karakter", "%d tokoh, sebagian punya jurus sendiri" % Data.CHARS.size(), "user", "blue", Screens.characters.bind(self)],
		["Senjata & jurus", "Sesuai karakter yang dipakai", "swords", "red", Screens.weapons.bind(self)]])


func _menu_social() -> void:
	Screens.category(self, "Sosial", [
		["Undang teman", "Kirim tautan unduh ke WhatsApp atau medsos", "share-2", "gold", Social.invite.bind(self)],
		["Mabar", "Lomba skor bareng teman", "swords", "red", Social.lobby.bind(self)],
		["Teman", "Daftar dan tambah teman", "user", "blue", Social.friends.bind(self)],
		["Profil", "Nama, semboyan, kode teman", "user", "violet", Social.profile.bind(self)]])


func _menu_awards() -> void:
	Screens.category(self, "Prestasi", [
		["Misi", "Ambil hadiah koin", "book-open", "violet", Screens.missions.bind(self)],
		["Rekor", "Bandingkan dengan teman dan semua pemain", "trophy", "gold", Screens.records.bind(self)]])


func _hud() -> void:
	_screen()
	flash = ColorRect.new()
	flash.color = Color(0, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(flash)
	var top := _panel(1, 0, 640)
	var line := _box(top, false, 24)
	hud_time = _label(line, "", 26)
	hud_score = _label(line, "", 26, true, GOLD)
	hud_goal = _label(line, "", 19)
	hud_bag = _label(top, "", 14, true, DIM)
	var left := _panel(0, 0, 210)
	hud_hearts = _label(left, "", 19, true, Color("fecdd3"))
	hp_bar = _progress(left, KINDS.red, 14)
	hud_combo = _label(left, "", 16, true, GOLD)
	var side := _panel(2, 0, 70)
	_small(side, "pause", show_pause)
	if mode == "jelajah":
		_button(side, "TOKO", _field_shop, "cart", "gold")
	goal_bar = _progress(top, GOLD, 8)
	goal_bar.visible = mode == "babak"
	hud_power = _label(top, "", 14, true, Color("7dd3fc"))
	var view := root.get_viewport_rect().size
	board_label = _label(root, "", 20, false, GOLD)
	board_label.position = Vector2(20, 185)
	board_label.size = Vector2(260, 120)
	radar_y = 104.0 if mode != "jelajah" else 190.0
	radar = Hias.Radar.new()
	radar.m = self
	radar.position = Vector2(view.x - 166, radar_y)
	radar.size = Vector2(150, 150)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(radar)
	chop_btn = _round(Vector2(view.x - 130, view.y - 130), 90, KINDS.main, "SERANG")
	skill_btn = _round(Vector2(view.x - 110, view.y - 300), 62, KINDS.gold, "JURUS")
	skill_label = skill_btn.get_child(1)
	jump_btn = _round(Vector2(view.x - 300, view.y - 90), 62, KINDS.soft, "LOMPAT")
	dash_btn = _round(Vector2(view.x - 300, view.y - 232), 58, KINDS.blue, "HINDAR")
	skill_btn.draw.connect(_draw_rage)
	stick_base = _round(Vector2(170, view.y - 170), STICK, Color(1, 1, 1, 0.14), "")
	stick_knob = _round(Vector2(170, view.y - 170), 40, Color(1, 1, 1, 0.5), "")
	_refresh_hud()


func _refresh_hud() -> void:
	var s := game.s
	var endless := mode == "bertahan"
	var roaming := mode == "tualang"
	var clock: float = s.time if mode == "babak" else s.elapsed
	hud_time.text = "⏱ %d" % ceili(clock)
	hud_time.add_theme_color_override("font_color", Color("ff6b6b") if s.time < 10 else INK)
	hud_score.text = str(s.score)
	hud_goal.text = "Pohon %d" % s.felled if endless else "Pohon %d/%d" % [s.felled, Game.target_for(s.level)]
	if roaming:
		var solved: bool = s.puzzle.solved
		hud_goal.text = "Cari portal hijau" if solved else ("Kunci %d/3" % s.puzzle.step if s.puzzle.type == "kunci" else "Teka-teki")
	var title: String = Data.MAPS[map_id].name if roaming else ("Bertahan" if endless else "Babak %d" % s.level)
	hud_bag.text = "Koin %d  ·  Kayu %d  ·  Bara %d  ·  Emas %d" % [s.bag.coins, s.bag.wood, s.bag.coal, s.bag.gold]
	var boss_text := ""
	for foe in s.enemies:  # nyawa bos di HUD: label di atas kepalanya bisa tertutup panel
		if foe.kind == "bos":
			boss_text = "BOS %d/%d" % [Data.num(foe.hp), Data.num(foe.max)]
	if mode == "buru":
		title = Data.HUNTS[s.hunt.map].name
		hud_goal.text = boss_text if boss_text != "" else "Gelombang %d/%d" % [s.hunt.wave, Data.HUNT_WAVES]
		hud_bag.text = "Sisa musuh %d  ·  %s" % [s.enemies.size(), hud_bag.text]
	elif mode == "jelajah":
		title = Data.THEMES[s.theme].name
		hud_goal.text = "Cari harta"
		hud_bag.text += "  ·  Kristal %d" % s.bag.kristal
	elif boss_text != "":
		hud_goal.text = boss_text
	hud_combo.text = "COMBO x%d" % s.combo if s.combo > 1 else title
	var power: Array[String] = []
	for part in [["golden", Meta.gold_name(profile).capitalize()], ["boots", "Sepatu Kilat"], ["magnet", "Magnet"], ["shield", "Perisai"], ["frozen", "Beku"], ["double", "Koin x2"]]:
		if s[part[0]] > 0:
			power.append("%s %d" % [part[1], ceili(s[part[0]])])
	hud_hearts.text = "♥ %d/%d" % [maxi(s.hearts, 0), s.max_hearts]
	hud_combo.text += "\nSerang %d" % Data.num(s.damage)
	hp_bar.max_value = s.max_hearts
	hp_bar.value = s.hearts
	goal_bar.max_value = Game.target_for(s.level)
	goal_bar.value = s.felled
	var full: bool = s.rage >= Game.RAGE
	skill_label.text = "JURUS!" if full else "JURUS\n%d%%" % int(s.rage)
	skill_btn.modulate = Color.WHITE if full else Color(1, 1, 1, 0.45)
	skill_btn.pivot_offset = skill_btn.size / 2
	skill_btn.scale = Vector2.ONE * (1.0 + (sin(Time.get_ticks_msec() * 0.008) * 0.08 if full else 0.0))
	if roaming and not s.puzzle.solved and s.elapsed < 15.0:  # sesudahnya ada di menu jeda
		power.push_front(Puzzle.HINTS[s.puzzle.type])
	board_label.text = _ranking_text().replace("  (masih main)", "") if racing else ""
	hud_power.text = "  ·  ".join(power)
	hud_power.visible = not power.is_empty()
	dash_btn.modulate.a = 0.4 if s.dash > 0.0 else 1.0
	radar.queue_redraw()
	skill_btn.queue_redraw()


# Cincin pengisian di tombol JURUS.
func _draw_rage() -> void:
	if not game:
		return
	var c := skill_btn.size / 2
	skill_btn.draw_arc(c, c.x + 7, -PI / 2, -PI / 2 + TAU * game.s.rage / Game.RAGE, 48, GOLD, 7.0, true)


func _round(center: Vector2, radius: float, color: Color, text: String) -> Panel:
	var p := Panel.new()
	p.size = Vector2.ONE * radius * 2
	p.position = center - p.size / 2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _flat(Color(color, minf(color.a, 0.9)), int(radius))
	style.corner_detail = 16
	style.set_border_width_all(4)
	style.border_color = Color(1, 1, 1, 0.45 if text != "" else 0.25)
	if text != "":
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 10
		style.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", style)
	p.pivot_offset = p.size / 2
	root.add_child(p)
	if text != "":
		var shine := Panel.new()  # kilau di separuh atas
		shine.size = Vector2(radius * 1.3, radius * 0.7)
		shine.position = Vector2(radius * 0.35, radius * 0.16)
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine.add_theme_stylebox_override("panel", _flat(Color(1, 1, 1, 0.14), int(radius * 0.35)))
		p.add_child(shine)
	if text != "":
		var l := _label(p, text, 26 if radius > 70 else 18)
		l.add_theme_font_override("font", bold)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("outline_size", 6)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return p


func _inside(p: Panel, at: Vector2) -> bool:
	return at.distance_to(p.position + p.size / 2) <= p.size.x / 2 + 12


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
	if event is InputEventScreenTouch:
		var buttons := {"chop": chop_btn, "jump": jump_btn, "dash": dash_btn}
		if not event.pressed:
			if buttons.has(touches.get(event.index)):
				_bounce(buttons[touches[event.index]], 1.0)
			if touches.get(event.index) == "stick":
				stick = Vector2.ZERO
				stick_base.position = Vector2(170, root.size.y - 170) - stick_base.size / 2
				stick_knob.position = Vector2(170, root.size.y - 170) - stick_knob.size / 2
			touches.erase(event.index)
		elif Rect2(radar.position, radar.size).has_point(event.position):
			touches[event.index] = "map"
			radar.toggle()
		elif _inside(chop_btn, event.position):
			touches[event.index] = "chop"
			_bounce(chop_btn, 0.88)
		elif _inside(dash_btn, event.position):
			touches[event.index] = "dash"
			_bounce(dash_btn, 0.88)
			_dash()
		elif _inside(skill_btn, event.position):
			touches[event.index] = "skill"
			_skill()
		elif _inside(jump_btn, event.position):
			touches[event.index] = "jump"
			_bounce(jump_btn, 0.88)
			_jump()
		elif event.position.x < root.size.x * 0.45:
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


# Menu: geser satu jari untuk menjelajah peta, cubit dua jari (atau roda tetikus) untuk zoom.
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
			world.pan = (world.pan - (event.relative * 0.025 * world.zoom).rotated(-world.yaw)).limit_length(18.0)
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
	b.button_down.connect(_bounce.bind(b, 0.94))
	b.button_up.connect(_bounce.bind(b, 1.0))
	b.draw.connect(Hias.decorate.bind(b))
	b.pressed.connect(func():
		Sfx.play("tap")
		action.call())
	var up := parent  # di dalam daftar gulir, sentuhan diteruskan agar bisa digeser
	while up:
		if up is ScrollContainer:
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		up = up.get_parent()
	parent.add_child(b)
	return b


func _bounce(node: Control, to: float) -> void:
	node.pivot_offset = node.size / 2
	node.create_tween().tween_property(node, "scale", Vector2.ONE * to, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	return _box(p) as VBoxContainer


func popup(title: String, width := 760.0, closable := true) -> VBoxContainer:
	var fresh := overlay == null  # popup yang digambar ulang (mis. sesudah beli) tidak dianimasikan lagi
	close_popup()
	last_popup = title
	big_popup = width >= 900.0  # popup berisi banyak: ukurannya selalu sama, tidak berubah saat diklik
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	overlay = Control.new()
	overlay.theme = theme
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.tree_exited.connect(layer.queue_free)
	layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.09, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	var view := get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(minf(1120.0 if big_popup else width, view.x - 24), view.y - 40 if big_popup else 0.0)
	center.add_child(panel)
	var v := _box(panel, true, 12)
	if fresh:
		panel.resized.connect(func(): panel.pivot_offset = panel.size / 2)
		var tw := overlay.create_tween().set_parallel()
		tw.tween_property(overlay, "modulate:a", 1.0, 0.15).from(0.0)
		tw.tween_property(panel, "scale", Vector2.ONE, 0.28).from(Vector2.ONE * 0.82).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var head := _box(v, false)
	var left := Control.new()  # penyeimbang tombol tutup supaya judul di tengah
	left.custom_minimum_size.x = 64
	head.add_child(left)
	var ribbon := PanelContainer.new()  # pita judul
	var style := _key(Color("ff8a3d"))
	ribbon.add_theme_stylebox_override("panel", style)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ribbon)
	var heading := _label(ribbon, title, 32, true, Color.WHITE)
	heading.add_theme_constant_override("outline_size", 12)
	if closable:
		_small(head, "x", close_popup).theme_type_variation = "Button_red"
	else:
		head.add_child(left.duplicate())
	return v as VBoxContainer


func _scroll(parent: Node, height: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = minf(height, 240.0 if big_popup else get_viewport().get_visible_rect().size.y - 240)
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
	parent.add_child(s)
	return _box(s) as VBoxContainer


func close_popup() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


# Pesan singkat di bawah layar.
func _toast(text: String) -> void:
	for old in get_tree().get_nodes_in_group("pesan"):  # satu pesan saja, supaya tidak bertumpuk
		old.remove_from_group("pesan")
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 8
	layer.add_to_group("pesan")
	add_child(layer)
	var holder := CenterContainer.new()
	if playing and not overlay:  # di bawah panel atas, tidak menutupi pemain
		holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		holder.offset_top = 165
		holder.offset_bottom = 215
	else:
		holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		holder.offset_top = -62
		holder.offset_bottom = -8
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	var l := PanelContainer.new()  # pil pesan
	var pill := _flat(Color(PANEL, 0.92), 28)
	pill.content_margin_left = 26
	pill.content_margin_right = 26
	pill.set_border_width_all(2)
	pill.border_color = Color(GOLD, 0.7)
	l.add_theme_stylebox_override("panel", pill)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(l)
	var words := _label(l, text, 19, true, GOLD)
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_theme_font_override("font", bold)
	var tw := l.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(layer.queue_free)


# ---------- babak & pengaturan ----------

func show_levels() -> void:
	var v := popup("Babak Tebang", 900)
	var next: int = Sfx.opt.unlocked
	_button(v, "Lanjut babak %d  (%s)" % [next, Data.THEMES[Data.theme_of(next)].name], start.bind(next), "play", "main")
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
			start.bind(level), "" if open else "lock")
		b.disabled = not open
		b.custom_minimum_size.y = 110


func show_settings() -> void:
	var v := popup("Pengaturan", 860)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	_button(g, "Suara & tampilan", show_sound, "volume-2")
	_button(g, "Cara main", Panduan.open.bind(self), "book-open")
	_button(g, "Pengaduan: bug, kritik, saran", _open_complaint, "flag", "gold")
	_button(g, "Bagikan game (APK)", Update.share_app, "share-2")
	_button(g, "Riwayat versi (v%s)" % Update.version(), show_history, "book-open")
	_button(g, "Cek versi terbaru", func(): Update.check(true), "refresh-cw")
	_button(g, "Video cara update", Update.show_tutorial, "video")
	_button(g, "Kredit aset", show_credits, "info")


func show_sound() -> void:
	var v := popup("Suara & tampilan", 700)
	for part in [["mute", "Senyapkan semua"], ["music", "Musik latar"], ["sfx", "Efek suara"], ["vibe", "Getar"],
			["lite", "Grafis hemat (kalau patah-patah)"], ["assist", "Bantu kamera saat menyerang"], ["meter", "Tampilkan FPS dan jaringan (ms)"], ["fps", "Tampilkan juga pemakaian RAM"]]:
		var c := CheckButton.new()
		c.text = part[1]
		c.button_pressed = Sfx.opt[part[0]]
		c.toggled.connect(func(on):
			Sfx.set_opt(part[0], on)
			_graphics())
		v.add_child(c)
	for part in [["music_vol", "Volume musik"], ["sfx_vol", "Volume efek"]]:
		var line := _box(v, false)
		_label(line, part[1], 17, false, DIM)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Sfx.opt[part[0]]
		s.custom_minimum_size = Vector2(300, 36)
		s.value_changed.connect(func(x): Sfx.set_opt(part[0], x))
		s.drag_ended.connect(func(_changed): Sfx.play("chop"))
		line.add_child(s)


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
