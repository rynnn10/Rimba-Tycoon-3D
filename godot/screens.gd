# Update terakhir: Rabu, 16/12/2026 20:00 WIB
# Popup di luar babak: toko, misi, karakter, rekor. `m` = main.gd (pembantu tombol/label ada di sana).
extends RefCounted


static func today() -> String:
	return Time.get_date_string_from_system()


static func shop(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Toko Desa  ·  %d koin" % p.coins, 1040)
	var list: VBoxContainer = m._scroll(v, 500)
	if m.playing and m.mode == "jelajah":
		m._label(list, "Bekal perjalanan (langsung dipakai)", 22, false, m.GOLD)
		var kit: BoxContainer = m._box(list, false)
		for key in Data.SUPPLIES:
			var item: Array = Data.SUPPLIES[key]
			var buy: Button = m._button(kit, "%s\n%d koin" % item, func():
				if p.coins < item[1]:
					return
				p.coins -= item[1]
				m.save_profile()
				m._react(m.game.use_supply(key))
				shop(m), "", "blue")
			buy.disabled = p.coins < item[1]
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
				if m.playing:  # beli di tengah jalan: langsung terasa
					m.game.apply_gear(p)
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
static func _picker(m, title: String, chosen: int, list: Array, owned: Array, used: int, open: Callable, take: Callable, char_i: int, weapon_i: int, lines: Array, note := "") -> void:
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
	if note != "":
		m._label(left, note, 16, true, Color("fda4af"))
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
		var state: String = "dipakai" if i == used else ("punya" if i in owned else "%d" % list[i].price)
		var b: Button = m._button(grid, "%s\n%s" % [list[i].name.replace(" ", "\n"), state], open.bind(i), "",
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
		["Jangkauan", w.reach / 6.5, Color("38bdf8")]],
		"%s memakai jurus sendiri, senjata tidak dipakai." % Data.CHARS[p.char].name if Data.CHARS[p.char].has("power") else "")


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


# Peta dunia petualangan: bisa digeser dan diperbesar.
class Atlas extends Control:
	const CELL := Vector2(280, 190)
	const NODE := Vector2(230, 120)
	var m
	var offset := Vector2.ZERO
	var zoom := 1.0
	var fingers := {}
	var moved := 0.0

	func centre(i: int) -> Vector2:
		return (size / 2 + offset + (Vector2(Data.MAPS[i].at) - Vector2(1, 1)) * CELL * zoom)

	func _draw() -> void:
		var adv: Dictionary = m.profile.adv
		var font := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color("123b4a"))
		for i in Data.MAPS.size():
			for to in Data.neighbors(i):
				if to > i:
					var open: bool = i in adv.solved or to in adv.solved
					draw_line(centre(i), centre(to), Color("fde68a") if open else Color(1, 1, 1, 0.18), 10.0 * zoom, true)
		for i in Data.MAPS.size():
			var map: Dictionary = Data.MAPS[i]
			var box := Rect2(centre(i) - NODE * zoom / 2, NODE * zoom)
			var known: bool = i in adv.seen
			var style := StyleBoxFlat.new()
			style.bg_color = Color(Data.THEMES[map.theme].ground[1]).darkened(0.25) if known else Color("334155")
			style.set_corner_radius_all(int(28 * zoom))
			style.set_border_width_all(int(maxf(6 * zoom, 2)))
			style.border_color = Color("4ade80") if i in adv.solved else (Color("ffd166") if i == adv.at else Color("1a1033"))
			style.shadow_color = Color(0, 0, 0, 0.4)
			style.shadow_size = 8
			draw_style_box(style, box)
			var lines := [map.name if known else "???", "selesai" if i in adv.solved else ("kamu di sini" if i == adv.at else ("belum selesai" if known else "belum dijelajahi"))]
			for n in 2:
				var text_size := int((26 if n == 0 else 18) * zoom)
				var at := Vector2(box.position.x, centre(i).y + (-6 if n == 0 else 30) * zoom)
				draw_string_outline(font, at, lines[n], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, text_size, 8, Color("1a1033"))
				draw_string(font, at, lines[n], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, text_size, Color.WHITE)

	func _gui_input(event: InputEvent) -> void:
		var factor := 1.0
		if event is InputEventScreenTouch:
			if event.pressed:
				if fingers.is_empty():
					moved = 0.0
				fingers[event.index] = event.position
			else:
				fingers.erase(event.index)
				if fingers.is_empty() and moved < 14.0:
					_tap(event.position)
		elif event is InputEventScreenDrag and fingers.has(event.index):
			moved += event.relative.length()
			if fingers.size() == 1:
				offset += event.relative
			else:
				for i in fingers:
					if i != event.index:
						factor = fingers[i].distance_to(event.position) / maxf(fingers[i].distance_to(fingers[event.index]), 1.0)
			fingers[event.index] = event.position
		elif event is InputEventMouseButton and event.pressed:
			factor = 1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1.0)
		zoom = clampf(zoom * factor, 0.45, 1.8)
		offset = offset.limit_length(600.0 * zoom)
		queue_redraw()

	func _tap(at: Vector2) -> void:
		for i in Data.MAPS.size():
			if i in m.profile.adv.seen and Rect2(centre(i) - NODE * zoom / 2, NODE * zoom).has_point(at):
				Sfx.play("tap")
				m.start(i, "tualang")
				return


static func atlas(m) -> void:
	var v: VBoxContainer = m.popup("Petualangan  ·  %d/%d peta" % [m.profile.adv.solved.size(), Data.MAPS.size()], 1180)
	var map := Atlas.new()
	map.m = m
	map.custom_minimum_size.y = minf(470, m.get_viewport().get_visible_rect().size.y - 230)
	map.clip_contents = true
	v.add_child(map)
	# mulai dengan peta posisi sekarang di tengah
	map.offset = -(Vector2(Data.MAPS[m.profile.adv.at].at) - Vector2(1, 1)) * Atlas.CELL * 0.6
	m._label(v, "Geser dan cubit untuk melihat peta. Ketuk peta yang sudah dijelajahi untuk masuk.", 17, true, m.DIM)


# Perburuan Bos: daftar peta, terbuka berurutan.
static func hunts(m) -> void:
	var cleared: int = m.profile.hunt
	var v: VBoxContainer = m.popup("Perburuan Bos  ·  %d/%d" % [mini(cleared, Data.HUNTS.size()), Data.HUNTS.size()], 1080)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	m._scroll(v, 480).add_child(g)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Data.HUNTS.size():
		var h: Dictionary = Data.HUNTS[i]
		var b: Button = m._button(g, "%d. %s\n%s" % [i + 1, h.name, "Bos: " + h.boss if i <= cleared else "terkunci"], m.start.bind(i, "buru"),
			"" if i <= cleared else "lock", "main" if i < cleared else ("gold" if i == cleared else "soft"))
		b.disabled = i > cleared
		b.custom_minimum_size.y = 96


# Cari Sumber Daya: pilih daerah, bebas tanpa batas waktu.
static func areas(m) -> void:
	var v: VBoxContainer = m.popup("Cari Sumber Daya", 900)
	m._label(v, "Bebas tanpa batas waktu. Kumpulkan kayu, batu bara, emas, kristal. Toko keliling ada di tombol TOKO.", 19, true, m.DIM)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for i in Data.THEMES.size():
		var b: Button = m._button(g, Data.THEMES[i].name, m.start.bind(i, "jelajah"), "", "main")
		b.custom_minimum_size.y = 84


# Menu utama dikelompokkan: tiap kelompok punya popup sendiri.
static func category(m, title: String, items: Array) -> void:
	var v: VBoxContainer = m.popup(title, 860)
	for item in items:  # [judul, keterangan, ikon, warna, aksi]
		var b: Button = m._button(v, "%s\n%s" % [item[0], item[1]], item[4], item[2], item[3])
		b.custom_minimum_size.y = 74
		b.add_theme_font_size_override("font_size", 19)
