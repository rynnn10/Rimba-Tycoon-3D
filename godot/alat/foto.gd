# Update terakhir: Rabu, 16/12/2026 15:50 WIB
# Cek tampilan: godot --path . alat/foto.tscn -- <folder-hasil>
extends Node

var m


func _ready() -> void:
	Sfx.opt.mute = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await _shot("menu")
	m.start(3)
	await get_tree().create_timer(3.8).timeout
	var at: Vector2 = m.world.pos2()
	for spot in [["kroco", Vector2(-2.5, -1)], ["pendekar", Vector2(2, -2.5)], ["bos", Vector2(-1, -6)]]:
		var foe: Dictionary = m.game.spawn_foe(spot[0], at + spot[1])
		foe.wake = 0.0
	m.game.s.rage = 100.0
	await get_tree().create_timer(0.7).timeout
	await _shot("main")
	m._skill()
	await get_tree().create_timer(0.2).timeout
	await _shot("jurus")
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
