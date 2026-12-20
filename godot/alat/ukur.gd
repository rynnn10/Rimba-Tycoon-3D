extends Node
# Update terakhir: Sabtu, 19/12/2026 00:10 WIB
# Ukur beban tiap layar di PC (BUKAN ukuran HP): godot --disable-vsync --path . alat/ukur.tscn [-- hemat]
# Mencetak waktu frame, draw call, objek digambar, jumlah node, dan memori.

var m
var Layar = load("res://screens.gd")


func jeda(t: float) -> void:
	await get_tree().create_timer(t).timeout


func ukur(nama: String) -> void:
	await jeda(1.5)
	var frames := 0
	var worst := 0.0
	var draws := 0.0
	var things := 0.0
	var last := Time.get_ticks_usec()
	var start := last
	while Time.get_ticks_usec() - start < 3_000_000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		frames += 1
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		things += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var ms: float = (last - start) / 1000.0 / frames
	print("UKUR | %s | %.0f | %.1f | %.0f | %.0f | %.0f | %d | %.0f | %.0f | %d |" % [nama, 1000.0 / ms, ms, worst, draws / frames, things / frames,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])


func _ready() -> void:
	Sfx.opt.mute = true
	Sfx.opt.gfx = 1 if "hemat" in OS.get_cmdline_user_args() else 2
	load("res://social.gd").URL = ""
	var keep := FileAccess.get_file_as_bytes(Sfx.CONFIG)
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await jeda(3.5)
	m._graphics()
	m.world.weld_on = not "tanpa-gabung" in OS.get_cmdline_user_args()
	if "tanpa-bayang" in OS.get_cmdline_user_args():
		m.world.sun.shadow_enabled = false
	m.profile = Meta.load_from({"key": "0123456789abcdef", "xp": 999999, "coins": 5000, "camp": {"pos": 3, "dapur": 2, "bengkel": 2, "altar": 1, "kandang": 1}})
	m.known_level = 30
	print("UKUR | layar | FPS | ms rata | ms terburuk | draw call | objek | node | RAM MB | VRAM MB | yatim |")
	m.show_menu()
	await ukur("menu")
	Layar.play_menu(m)
	await ukur("mau main apa")
	m.close_popup()
	Layar.camp(m)
	await ukur("markas")
	m.close_popup()
	for job in [["babak", 4], ["bertahan", 3], ["raya", 0], ["desa", 0], ["api", 0]]:
		m.start(job[1], job[0])
		await jeda(2.0)
		m.game.s.safe = 99.0
		var at: Vector2 = m.world.pos2()
		if job[0] == "api":
			m.game.s.fire.next = 999.0
			for i in 4:
				m.game.s.fire.pads[i].lv = 2
		if job[0] in ["bertahan", "api"]:
			var kinds: Array = Data.THEMES[m.game.s.theme].foes
			for i in 20:
				m.game.spawn_foe(kinds[i % kinds.size()], at + Vector2.from_angle(i) * 7.0).wake = 0.0
		await ukur(job[0] if not job[0] in ["bertahan", "api"] else job[0] + " + 20 musuh")
		if job[0] == "bertahan":  # bagian CPU: aturan dan penyamaan tampilan, per panggilan
			for part in [["world.sync", func(): m.world.sync(m.game.s)], ["_refresh_hud", func(): m._refresh_hud()],
					["game tick", func(): m.game.apply({"t": "tick", "dt": 0.016, "at": m.world.pos2()})]]:
				var from := Time.get_ticks_usec()
				for n in 100:
					part[1].call()
				print("UKUR CPU | %s | %.2f ms" % [part[0], (Time.get_ticks_usec() - from) / 100000.0])
		m.show_menu()
	if not keep.is_empty():
		FileAccess.open(Sfx.CONFIG, FileAccess.WRITE).store_buffer(keep)
	get_tree().quit()
