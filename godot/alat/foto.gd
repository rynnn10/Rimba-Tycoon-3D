# Update terakhir: Rabu, 16/12/2026 17:00 WIB
# Cek tampilan: godot --path . alat/foto.tscn -- <folder-hasil>
extends Node

const Screens := preload("res://screens.gd")

var m


func _ready() -> void:
	Sfx.opt.mute = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await _shot("menu")
	m.profile = Meta.load_from({"coins": 900, "wood": 40, "gold": 5, "up": {"pickaxe": 1}, "stats": {"kills": 40}})
	m.show_menu()
	await _shot("menu")
	for level in [3, 4, 7, 10]:
		m.start(level)
		await get_tree().create_timer(3.8).timeout
		var at: Vector2 = m.world.pos2()
		var kinds: Array = Data.THEMES[m.game.s.theme].foes
		for i in 4:
			m.game.spawn_foe(kinds[i], at + Vector2(-5 + i * 3.2, -3.5)).wake = 0.0
		m.game.spawn_foe("bos", at + Vector2(0, -9)).wake = 0.0
		m.game.s.ores[0].pos = at + Vector2(-4, 1)
		m.game.s.ores[1].pos = at + Vector2(4, 1)
		m.game.s.rage = 100.0
		await get_tree().create_timer(0.5).timeout
		await _shot("tema%d" % level)
	Screens.shop(m)
	await _shot("toko")
	Screens.missions(m)
	await _shot("misi")
	m.show_menu()
	Screens.characters(m, 1)
	await get_tree().create_timer(0.8).timeout
	await _shot("karakter")
	Screens.weapons(m, 7)
	await get_tree().create_timer(2.0).timeout
	await _shot("senjata")
	for pair in [[0, 0], [1, 1], [2, 4], [8, 8]]:
		m.profile.char = pair[0]
		m.profile.weapon = pair[1]
		m.start(1)
		await get_tree().create_timer(0.6).timeout
		m.game.s.trees[0].pos = m.world.pos2() + Vector2(2, -1)
		m.game.spawn_foe("zombie", m.world.pos2() + Vector2(-2.5, -1)).wake = 0.0
		await get_tree().create_timer(0.5).timeout
		await _shot("pegang%d" % pair[0])
	m.show_menu()
	m._intro()
	await get_tree().create_timer(1.8).timeout
	await _shot("intro")
	await get_tree().create_timer(2.0).timeout
	m.start(1)
	m.show_settings()
	await _shot("setelan")
	m.show_history()
	await _shot("riwayat")
	m.close_popup()
	m.game.s.time = 0.05
	await get_tree().create_timer(0.5).timeout
	await _shot("hasil")
	get_tree().quit()


func _shot(name: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))
