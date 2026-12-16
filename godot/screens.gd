# Update terakhir: Rabu, 16/12/2026 18:15 WIB
# Popup di luar babak: toko, misi, karakter, rekor. `m` = main.gd (pembantu tombol/label ada di sana).
extends RefCounted


static func today() -> String:
	return Time.get_date_string_from_system()


static func shop(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Toko Desa  ·  %d koin" % p.coins, 1040)
	var list: VBoxContainer = m._scroll(v, 500)
	m._label(list, "Jual hasil hutan", 22, false, m.GOLD)
	var sell: BoxContainer = m._box(list, false)
	var bonus: float = Data.CHARS[p.char].get("sell", 1.0)
	for good in Data.GOODS:
		var b: Button = m._button(sell, "%s %d\njual %d koin" % [Data.GOODS[good], p[good], int(p[good] * Data.PRICES[good] * bonus)], func():
			if Meta.sell(p, good) > 0:
				Sfx.play("win", 0.7)
			m.save_profile()
			shop(m))
		b.disabled = p[good] == 0
	m._label(list, "Upgrade", 22, false, m.GOLD)
	for key in Data.UPGRADES:
		var info: Dictionary = Data.UPGRADES[key]
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		var now := Meta.level(p, key)
		var note: String = info.info
		if key == "axe":
			note = "Damage %d" % Data.num(Meta.axe_damage(p))
			if now < info.max:
				note += ", jadi %d" % Data.num(Meta.axe_damage(p) + 0.4)
		m._label(row, "%s  (%d/%d)\n%s" % [info.name, now, info.max, note], 19, false)
		var buy: Button = m._button(row, "Penuh" if now >= info.max else "Beli %d" % Meta.price(p, key), func():
			if Meta.upgrade(p, key):
				Sfx.play("power")
			m.save_profile()
			shop(m), "", "main")
		buy.disabled = now >= info.max or p.coins < Meta.price(p, key)
		buy.size_flags_horizontal = Control.SIZE_SHRINK_END
		buy.custom_minimum_size.x = 170


static func missions(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan Misi  ·  %d koin" % p.coins, 1000)
	var list: VBoxContainer = m._scroll(v, 500)
	for mission in Data.MISSIONS:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		var tier := Meta.tier(p, mission[0])
		var done: bool = tier >= mission[3].size()
		var goal: int = mission[3][mini(tier, mission[3].size() - 1)]
		var info: VBoxContainer = m._box(row, true, 4)
		m._label(info, "%s  ·  %d/%d" % [mission[1], mini(int(p.stats.get(mission[2], 0)), goal), goal], 20, false)
		var bar: ProgressBar = m._progress(info, m.GOLD, 14)
		bar.max_value = goal
		bar.value = p.stats.get(mission[2], 0)
		var claim: Button = m._button(row, "Tamat" if done else "Ambil %d" % mission[4][tier], func():
			if Meta.claim(p, mission) > 0:
				Sfx.play("win")
			m.save_profile()
			missions(m), "", "gold")
		claim.disabled = not Meta.can_claim(p, mission)
		claim.size_flags_horizontal = Control.SIZE_SHRINK_END
		claim.custom_minimum_size.x = 170


# Tokoh bergerak di dalam jendela kecil: diam, lalu memperagakan serangan.
static func preview(m, parent: Node, char_i: int, weapon_i: int, size: Vector2, cheer := false) -> void:
	var box := SubViewportContainer.new()
	box.custom_minimum_size = size
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	box.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab4ff")
	env.environment.ambient_light_energy = 0.6
	view.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 30, 0)
	view.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 40
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.0, 6.0), Vector3(0, 1.0, 0))
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 1.25
	floor_mesh.bottom_radius = 1.4
	floor_mesh.height = 0.2
	var stage: MeshInstance3D = m.World._mesh(floor_mesh, Color("7c8cff"), 0.25)
	stage.position.y = -0.1
	view.add_child(stage)
	var hero: Node3D = m.World.build_hero(char_i, weapon_i)
	view.add_child(hero)
	var anim: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	var rig: Dictionary = m.World.RIGS[Data.CHARS[char_i].rig]
	anim.get_animation(rig.idle).loop_mode = Animation.LOOP_LINEAR
	var moves: Array = m.World.swings_of(char_i, weapon_i).duplicate()
	moves.append_array([rig.spin, rig.win])
	if cheer:
		moves = [rig.win]
	moves = moves.filter(func(a): return anim.has_animation(a))
	var order := []
	for move in moves:
		order.append_array([rig.idle, move])
	var step := [0]
	var play := func():
		var name: String = order[step[0] % order.size()]
		step[0] += 1
		anim.play(name, 0.15)
		if name == rig.idle:  # animasi diam berulang: beri jeda lalu lanjut
			anim.get_tree().create_timer(1.0).timeout.connect(func():
				if is_instance_valid(anim):
					anim.animation_finished.emit(name))
	anim.animation_finished.connect(func(_n): play.call())
	play.call()
	var turn := hero.create_tween().set_loops()
	turn.tween_property(hero, "rotation:y", 0.6, 2.4).set_trans(Tween.TRANS_SINE)
	turn.tween_property(hero, "rotation:y", -0.6, 2.4).set_trans(Tween.TRANS_SINE)


# Layar pilih: preview besar di kiri, daftar di kanan.
static func _picker(m, title: String, chosen: int, list: Array, owned: Array, used: int, open: Callable, take: Callable, char_i: int, weapon_i: int, lines: Array) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("%s  ·  %d koin" % [title, p.coins], 1120)
	var row: BoxContainer = m._box(v, false, 14)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.get_parent().custom_minimum_size.x = 360
	var item: Dictionary = list[chosen]
	preview(m, left, char_i, weapon_i, Vector2(330, 250))
	m._label(left, item.name, 26, true, m.GOLD)
	m._label(left, item.info, 18, true, m.DIM)
	for line in lines:
		var stat: BoxContainer = m._box(left, false, 8)
		var name: Label = m._label(stat, line[0], 16, false)
		name.size_flags_horizontal = Control.SIZE_FILL
		name.custom_minimum_size.x = 90
		var bar: ProgressBar = m._progress(stat, line[2], 14)
		bar.value = line[1] * 100.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := "Dipakai" if chosen == used else ("Pakai" if chosen in owned else "Beli %d koin" % item.price)
	var button: Button = m._button(left, label, func():
		if take.call(chosen):
			Sfx.play("power")
			m.save_profile()
			m.show_menu()
			open.call(chosen), "", "main")
	button.disabled = chosen == used or (not chosen in owned and p.coins < item.price)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	m._scroll(row, 450).add_child(grid)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in list.size():
		var state := "dipakai" if i == used else ("punya" if i in owned else "%d" % list[i].price)
		var b: Button = m._button(grid, "%s\n%s" % [list[i].name.replace(" (klasik)", "*").replace(" ", "\n", ), state], open.bind(i), "",
			"gold" if i == chosen else ("main" if i == used else "soft"))
		b.custom_minimum_size.y = 108
		b.add_theme_font_size_override("font_size", 18)


static func characters(m, chosen := -1) -> void:
	var p: Dictionary = m.profile
	chosen = p.char if chosen < 0 else chosen
	var c: Dictionary = Data.CHARS[chosen]
	_picker(m, "Karakter", chosen, Data.CHARS, p.owned, p.char,
		func(i): characters(m, i), func(i): return Meta.pick_char(p, i), chosen, p.weapon,
		[["Nyawa", (Game.HEARTS + c.get("hearts", 0)) / 8.0, Color("f43f5e")],
		["Lari", c.get("speed", 1.0) / 1.2, Color("38bdf8")],
		["Jurus", c.get("rage", 1.0) / 1.5, Color("a78bfa")]])


static func weapons(m, chosen := -1) -> void:
	var p: Dictionary = m.profile
	chosen = p.weapon if chosen < 0 else chosen
	var w: Dictionary = Data.WEAPONS[chosen]
	_picker(m, "Senjata", chosen, Data.WEAPONS, p.arms, p.weapon,
		func(i): weapons(m, i), func(i): return Meta.pick_weapon(p, i), p.char, chosen,
		[["Damage", w.damage / 2.0, Color("f43f5e")],
		["Cepat", 0.2 / w.wait, Color("facc15")],
		["Jangkauan", w.reach / 6.5, Color("38bdf8")]])


static func records(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan rekor", 900)
	var list: VBoxContainer = m._scroll(v, 480)
	if p.board.is_empty():
		m._label(list, "Belum ada rekor. Main satu babak dulu.", 20)
	for i in p.board.size():
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		m._label(row, "#%d   %s" % [i + 1, p.board[i].label], 21, false, m.GOLD if i < 3 else m.INK)
		m._label(row, "%d" % p.board[i].score, 24, true)
		m._label(row, p.board[i].date, 16, true, m.DIM)
