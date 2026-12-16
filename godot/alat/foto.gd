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
	Screens.characters(m)
	await _shot("karakter")
	m.start(1, "bertahan")
	m.profile.char = 1
	m.world.set_hero(1)
	await get_tree().create_timer(0.5).timeout
	await _shot("klasik")
	m.world.set_hero(5)
	await _shot("pemburu")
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
