# Update terakhir: Senin, 28/12/2026 12:03 WIB
# Popup di luar babak: toko, misi, karakter, rekor. `m` = main.gd (pembantu tombol/label ada di sana).
extends RefCounted

const Hias := preload("res://hias.gd")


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
			var label: String = "%s 8 detik" % Meta.gold_name(p).capitalize() if key == "kapak" else item[0]
			var made := int(p.kit.get(key, 0))  # buatan Bengkel dipakai dulu, gratis
			var buy: Button = m._button(kit, "%s\n%s" % [label, "Stok %d" % made if made > 0 else "%d koin" % item[1]], func():
				if int(p.kit.get(key, 0)) > 0:
					p.kit[key] = int(p.kit[key]) - 1
				elif p.coins >= item[1]:
					p.coins -= item[1]
				else:
					return
				m.save_profile()
				m._react(m.game.use_supply(key))
				shop(m), "", "blue")
			buy.disabled = made == 0 and p.coins < item[1]
	m._label(list, "Jual hasil hutan", 22, false, m.GOLD)
	var sell: BoxContainer = m._box(list, false)
	var bonus: float = Data.CHARS[p.char].get("sell", 1.0)
	for good in Data.GOODS:
		var card: VBoxContainer = m._card(sell, m.CARD)
		m.Panduan.thing(m, card, m.Panduan.good(m, good), Vector2(200, 120)).scale *= 1.45
		m._label(card, Data.GOODS[good], 21, true, m.GOLD)
		m._label(card, "Stok %d  ·  %d koin" % [p[good], Data.PRICES[good]], 16, true, m.DIM)
		var total := int(p[good] * Data.PRICES[good] * bonus)
		var b: Button = m._button(card, "Jual +%d" % total, func():
			var got := Meta.sell(p, good)
			if got > 0:
				Sfx.play("win", 0.7)
				m._toast("Terjual, +%d koin" % got)
			m.save_profile()
			shop(m), "", "gold")
		b.disabled = p[good] == 0
	m._label(list, "Upgrade", 22, false, m.GOLD)
	for key in Data.UPGRADES:
		var info: Dictionary = Data.UPGRADES[key]
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		row.get_parent().get_parent().set_meta("target", key)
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


static func skills(m) -> void:
	var p: Dictionary = m.profile
	var lv := Meta.level_of(p)
	var v: VBoxContainer = m.popup("Pohon Skill  ·  %d koin" % p.coins, 1000)
	m.overlay.set_meta("redo", skills.bind(m))
	var top: BoxContainer = m._box(m._card(v, m.CARD), true, 4)
	var last := lv >= Data.LEVEL_MAX
	m._label(top, "Level %d  ·  %s  ·  poin skill: %d" % [lv, "level tertinggi" if last else "EXP %d/%d" % [p.xp, Meta.xp_for(lv)], Meta.points(p)], 22, true, m.GOLD)
	var gauge: ProgressBar = m._progress(top, Color("a78bfa"), 16)
	gauge.max_value = 1.0
	gauge.value = 1.0 if last else float(p.xp - Meta.xp_for(lv - 1)) / (Meta.xp_for(lv) - Meta.xp_for(lv - 1))
	var list: VBoxContainer = m._scroll(v, 400)
	var columns: BoxContainer = m._box(list, false, 10)
	for branch in Data.BRANCHES:
		var column: VBoxContainer = m._box(columns, true, 8)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m._label(column, Data.BRANCHES[branch][0], 24, true, Color(Data.BRANCHES[branch][1]))
		for id in Data.SKILLS:
			if Data.SKILLS[id][0] != branch:
				continue
			var card: VBoxContainer = m._box(m._card(column, m.CARD), true, 3)
			card.get_parent().get_parent().set_meta("target", id)
			var have := Meta.skill(p, id)
			m._label(card, "%s  %s" % [Data.SKILLS[id][1], "●".repeat(have) + "○".repeat(Data.SKILL_MAX - have)], 19)
			m._label(card, Data.SKILLS[id][2], 16, true, m.DIM)
			var learn: Button = m._button(card, "Penuh" if have >= Data.SKILL_MAX else "Pelajari (1 poin)", func():
				if Meta.learn(p, id):
					Sfx.play("power")
					m.save_profile()
				skills(m), "", "main")
			learn.disabled = have >= Data.SKILL_MAX or Meta.points(p) < 1
	var reset: Button = m._button(v, "Reset skill (%d koin)" % Data.SKILL_RESET, func():
		if Meta.reset_skills(p):
			m.save_profile()
		skills(m), "refresh-cw")
	reset.disabled = p.coins < Data.SKILL_RESET or p.skills.is_empty()


static func missions(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan Misi  ·  %d koin" % p.coins, 1000)
	var head: BoxContainer = m._box(v, false)
	var left: Label = m._label(head, Meta.reset_text(int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().bias) * 60), 17, true, m.DIM)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = m._scroll(v, 440)
	m._label(list, "Misi harian (ganti tiap hari)", 22, false, m.GOLD)
	for task in Meta.tasks(p, today()):
		var line: BoxContainer = m._box(m._card(list, m.CARD), false)
		var words: VBoxContainer = m._box(line, true, 4)
		var have := mini(int(p.task.got.get(task[0], 0)), task[2])
		m._label(words, "%s %d×  ·  %d/%d" % [task[1], task[2], have, task[2]], 20, false)
		words.add_child(Hias.costs({"coins": task[3]}))
		var gauge: ProgressBar = m._progress(words, Color("38bdf8"), 14)
		gauge.max_value = task[2]
		gauge.value = have
		var take: Button = m._button(line, "Diambil" if task[0] in p.task.done else "Ambil", func():
			if Meta.claim_task(p, task) > 0:
				m.note("Misi harian selesai: %s" % task[1])
				Sfx.play("win")
			m.save_profile()
			missions(m), "", "gold")
		_go_button(m, line, task[0])
		take.disabled = task[0] in p.task.done or have < task[2]
		take.size_flags_horizontal = Control.SIZE_SHRINK_END
		take.custom_minimum_size.x = 170
	m._label(list, "Misi mingguan (ganti tiap Senin)", 22, false, m.GOLD)
	for quest in Meta.weekly(p, week()):
		var line: BoxContainer = m._box(m._card(list, m.CARD), false)
		var words: VBoxContainer = m._box(line, true, 4)
		var have := mini(int(p.weekly.got.get(quest[0], 0)), quest[2])
		m._label(words, "%s %d×  ·  %d/%d" % [quest[1], quest[2], have, quest[2]], 20, false)
		words.add_child(Hias.costs(quest[3]))
		var gauge: ProgressBar = m._progress(words, Color("c084fc"), 14)
		gauge.max_value = quest[2]
		gauge.value = have
		var take: Button = m._button(line, "Diambil" if quest[0] in p.weekly.done else "Ambil", func():
			if Meta.claim_weekly(p, quest):
				m.note("Misi mingguan selesai: %s" % quest[1])
				Sfx.play("win")
			m.save_profile()
			missions(m), "", "gold")
		_go_button(m, line, quest[0])
		take.disabled = not Meta.weekly_ready(p, quest)
		take.size_flags_horizontal = Control.SIZE_SHRINK_END
		take.custom_minimum_size.x = 170
	m._label(list, "Misi panjang", 22, false, m.GOLD)
	for mission in Data.MISSIONS:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		var tier := Meta.tier(p, mission[0])
		var done: bool = tier >= mission[3].size()
		var goal: int = mission[3][mini(tier, mission[3].size() - 1)]
		var info: VBoxContainer = m._box(row, true, 4)
		m._label(info, "%s  ·  %d/%d" % [mission[1], mini(int(p.stats.get(mission[2], 0)), goal), goal], 20, false)
		if not done:
			info.add_child(Hias.costs({"coins": mission[4][tier]}))
		var bar: ProgressBar = m._progress(info, m.GOLD, 14)
		bar.max_value = goal
		bar.value = p.stats.get(mission[2], 0)
		var claim: Button = m._button(row, "Tamat" if done else "Ambil", func():
			if Meta.claim(p, mission) > 0:
				m.note("Misi panjang: %s" % mission[1])
				Sfx.play("win")
			m.save_profile()
			missions(m), "", "gold")
		if not done:
			_go_button(m, row, mission[2])
		claim.disabled = not Meta.can_claim(p, mission)
		claim.size_flags_horizontal = Control.SIZE_SHRINK_END
		claim.custom_minimum_size.x = 170
	var spacer := Control.new()  # baris terakhir tidak terpotong tepi bawah
	spacer.custom_minimum_size.y = 40
	list.add_child(spacer)


# Pintasan ke mode yang cocok untuk misi itu.
static func _go_button(m, row: Node, key: String) -> void:
	if m.playing:
		return
	var mode := Meta.mission_mode(key)
	var open := {"buru": hunts, "jelajah": areas, "ekspedisi": expeditions}
	var go: Button = m._button(row, "Main", func():
		m.close_popup()
		if mode == "markas":
			camp(m)
		elif open.has(mode):
			m.enter(mode, open[mode].bind(m))
		else:
			m.enter("babak", m.show_levels), "play", "blue")
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.custom_minimum_size.x = 120


# Tokoh bergerak di dalam jendela kecil: diam, lalu memperagakan serangan.
# Panggung 3D kecil: lampu dan kamera siap, tinggal tambah benda.
# Wajah karakter bulat berbingkai emas (kartu profil, daftar teman).
static func face(m, parent: Node, who: int, weapon := 0, size := 80.0) -> Control:
	var ring := PanelContainer.new()
	var style: StyleBoxFlat = m._flat(Color("7dd3fc"), int(size / 2) + 4)
	style.set_border_width_all(4)
	style.border_color = Hias.GOLD
	ring.add_theme_stylebox_override("panel", style)
	ring.clip_contents = true
	parent.add_child(ring)
	var view: SubViewport = stage(m, ring, Vector2(size, size))
	var hero: Node3D = m.World.build_hero(who, weapon)
	view.add_child(hero)
	var idle: String = m.World.RIGS[Data.CHARS[who].rig].idle
	var anim: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
	anim.play(idle)
	var camera: Camera3D = view.find_children("*", "Camera3D", false, false)[0]
	var head := 1.9 if Data.CHARS[who].rig == "kaykit" else 1.6
	camera.look_at_from_position(Vector3(0, head, 3.0), Vector3(0, head - 0.2, 0))
	return ring


static func stage(m, parent: Node, size: Vector2) -> SubViewport:
	var box := SubViewportContainer.new()
	box.custom_minimum_size = size
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	# MSAA di HP membocorkan memori (godot#126228)
	view.msaa_3d = Viewport.MSAA_DISABLED if Sfx.low() or OS.has_feature("mobile") or OS.has_feature("web") else Viewport.MSAA_2X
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
	return view


static func preview(m, parent: Node, char_i: int, weapon_i: int, size: Vector2, cheer := false) -> void:
	var view := stage(m, parent, size)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 1.25
	floor_mesh.bottom_radius = 1.4
	floor_mesh.height = 0.2
	var stage: MeshInstance3D = m.World._mesh(floor_mesh, Color("3f8f4a") if cheer else Color("7c8cff"), 0.0 if cheer else 0.25)
	stage.position.y = -0.1
	view.add_child(stage)
	if cheer:  # layar pembuka: alas rumput dan batu, dengan bayangan di bawah kaki
		for i in 9:
			var turn := TAU * i / 9.0
			var stone: MeshInstance3D = m.World._ball(0.13 if i % 2 else 0.18, Color("9ca3af") if i % 2 else Color("2f7d3a"))
			stone.position = Vector3(cos(turn) * 1.22, 0.0, sin(turn) * 1.22)
			stone.scale.y = 0.6
			view.add_child(stone)
		var shade: MeshInstance3D = m.World._cyl(0.55, 0.55, 0.01, Color(0, 0, 0, 0.35))
		shade.position.y = 0.01
		view.add_child(shade)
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
			var rest := anim.create_tween()  # ikut mati bersama tokohnya
			rest.tween_interval(1.0)
			rest.tween_callback(func(): anim.animation_finished.emit(name))
	anim.animation_finished.connect(func(_n): play.call())
	play.call()
	var turn := hero.create_tween().set_loops()
	turn.tween_property(hero, "rotation:y", 0.6, 2.4).set_trans(Tween.TRANS_SINE)
	turn.tween_property(hero, "rotation:y", -0.6, 2.4).set_trans(Tween.TRANS_SINE)


# Layar pilih: preview besar di kiri, daftar di kanan.
const PICK_FILTERS := [["semua", "Semua"], ["punya", "Dimiliki"], ["kunci", "Terkunci"]]
const CHAR_SORTS := [["", "Bawaan"], ["price", "Harga"], ["hearts", "Nyawa"], ["speed", "Lari"], ["rage", "Jurus"]]
const WEAPON_SORTS := [["", "Bawaan"], ["price", "Harga"], ["damage", "Damage"], ["wait", "Cepat"], ["reach", "Jangkauan"]]
static var pick_filter := "semua"
static var pick_sort := ""


static func _picker(m, title: String, chosen: int, list: Array, owned: Array, used: int, open: Callable, take: Callable, char_i: int, weapon_i: int, lines: Array, shown: Array) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("%s  ·  %d koin" % [title, p.coins], 1120)
	var row: BoxContainer = m._box(v, false, 14)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.get_parent().custom_minimum_size.x = 360
	var item: Dictionary = list[chosen]
	preview(m, left, char_i, weapon_i, Vector2(330, 110 if list == Data.WEAPONS else (110 if item.has("power") else 150)))
	m._label(left, item.name, 26, true, m.GOLD)
	var packed: bool = list == Data.CHARS and item.has("power")  # ada tombol Asah: teks dipadatkan supaya muat
	if packed:
		left.add_theme_constant_override("separation", 3)
	m._label(left, item.info, 13 if packed else 16, true, m.DIM).custom_minimum_size.y = 0 if packed else 48
	if item.has("perk"):
		m._label(left, Data.PERKS[item.perk], 13 if packed else 15, true, Color("5eead4"))
	for line in lines:
		var stat: BoxContainer = m._box(left, false, 8)
		var name: Label = m._label(stat, line[0], 16, false)
		name.size_flags_horizontal = Control.SIZE_FILL
		name.custom_minimum_size.x = 90
		var bar: ProgressBar = m._progress(stat, line[2], 14)
		bar.value = line[1] * 100.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if line.size() > 3:
			var value: Label = m._label(stat, line[3], 16, false, m.GOLD)
			value.size_flags_horizontal = Control.SIZE_FILL
			value.autowrap_mode = TextServer.AUTOWRAP_OFF
			value.custom_minimum_size.x = 92
		if line.size() > 4 and line[4][0] != "":  # selisih terhadap yang sedang dipakai
			var diff: Label = m._label(stat, line[4][0], 15, false, Color(line[4][1]))
			diff.size_flags_horizontal = Control.SIZE_FILL
			diff.autowrap_mode = TextServer.AUTOWRAP_OFF
	var asah: bool = list == Data.CHARS and item.has("power")
	var key: Variant = "c%d" % chosen if asah else chosen
	var forging: bool = (list == Data.WEAPONS or asah) and chosen in owned
	var at_forge := Meta.forge_level(p, key) if forging else 0
	var smith_name := "Asah Jurus" if asah else "Tempa"
	if list == Data.CHARS:
		var level := Meta.mastery_level(p, chosen)
		var done_actions := int(p.mastery.get(str(chosen), 0))
		m._label(left, "%s%s  ·  %s%s" % ["★".repeat(level), "☆".repeat(5 - level),
			"+%d%% serang" % roundi((Data.MASTERY_BONUS - 1.0) * 100) if level >= 5 else "%d/%d aksi" % [done_actions, Data.MASTERY[level]],
			"  ·  Asah +%d" % at_forge if asah and chosen in owned else ""], 15, true, Color("c084fc"))
	var done := at_forge >= Data.FORGE.size()
	if forging and not asah:
		m._label(left, "%s +%d (damage +%d%%)%s" % [smith_name, at_forge, roundi(at_forge * Data.FORGE_STEP * 100), "  ·  MAKSIMAL" if done else "\nBahan: " + _cost_text(Data.FORGE[at_forge])], 15, true, m.GOLD)
	var actions: BoxContainer = m._box(left, false, 8)
	if not m.playing:
		m._button(actions, "Coba", m.start.bind(0, "latih", {"char": char_i, "weapon": weapon_i, "back": open.bind(chosen)}), "play", "blue")
	if forging and not done and not m.playing:
		var lack := {}
		for k in Data.FORGE[at_forge]:
			if p[k] < Data.FORGE[at_forge][k]:
				lack[k] = Data.FORGE[at_forge][k] - p[k]
		var smith: Button = m._button(left, "%s +%d%s" % [smith_name, at_forge + 1, "\nKurang " + _cost_text(lack) if not lack.is_empty() else ("\n" + _cost_text(Data.FORGE[at_forge]) if asah else "")], func():
			if Meta.temper(p, key):
				Sfx.play("power")
				m.save_profile()
				open.call(chosen), "", "gold")
		smith.disabled = not lack.is_empty()
		smith.add_theme_font_size_override("font_size", 17)
	if chosen != used:
		var button: Button = m._button(actions, "Gunakan" if chosen in owned else "Beli %d koin" % item.price, func():
			if take.call(chosen):
				Sfx.play("power")
				m.save_profile()
				m.show_menu()
				open.call(chosen), "", "main")
		button.disabled = not chosen in owned and p.coins < item.price
	m._label(v, "Centang = dipakai  ·  Biru = dimiliki  ·  Gembok = belum dibeli", 15, true, m.DIM)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var side: VBoxContainer = m._box(row, true, 8)
	var bar: BoxContainer = m._box(side, false, 6)
	for f in PICK_FILTERS:
		var chip: Button = m._button(bar, f[1], func():
			pick_filter = f[0]
			open.call(chosen), "", "gold" if pick_filter == f[0] else "soft")
		chip.custom_minimum_size.y = 44
		chip.add_theme_font_size_override("font_size", 16)
	var sorts: Array = CHAR_SORTS if list == Data.CHARS else WEAPON_SORTS
	var at := maxi(sorts.map(func(x): return x[0]).find(pick_sort), 0)
	var order: Button = m._button(bar, "Urut: %s" % sorts[at][1], func():
		pick_sort = sorts[(at + 1) % sorts.size()][0]
		open.call(chosen), "", "blue")
	order.custom_minimum_size.y = 44
	order.add_theme_font_size_override("font_size", 16)
	m._scroll(side, 370).add_child(grid)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var listed := Meta.pick_list(list, owned, shown, pick_filter, pick_sort)
	if listed.is_empty():
		m._label(grid, "Tidak ada di saringan ini.", 18)
	for i in listed:
		var has: bool = i in owned
		var text: String = list[i].name.replace(" ", "\n")
		if list == Data.CHARS and Meta.mastery_level(p, i) > 0:
			text += "\n★%d" % Meta.mastery_level(p, i)
		var b: Button = m._button(grid, text if has else "%s\n%d koin" % [text, list[i].price], open.bind(i), "check" if i == used else "",
			"gold" if i == chosen else ("main" if i == used else ("blue" if has else "soft")))
		b.custom_minimum_size.y = 108
		b.add_theme_font_size_override("font_size", 18)
		var frame := Panel.new()  # bingkai: hijau = dipakai, biru = dimiliki, abu = terkunci
		var edge: StyleBoxFlat = m._flat(Color.TRANSPARENT, 14)
		edge.set_border_width_all(4 if i == used else (2 if has else 3))
		edge.border_color = Color("4ade80") if i == used else (Color("7dd3fc") if has else Color("64748b"))
		frame.add_theme_stylebox_override("panel", edge)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(frame)
		if not has:
			var lock := Hias.icon("gembok", 34)
			lock.name = "Gembok"
			lock.position = Vector2(8, 6)
			b.add_child(lock)


static func characters(m, chosen := -1) -> void:
	var p: Dictionary = m.profile
	chosen = p.char if chosen < 0 else chosen
	var c: Dictionary = Data.CHARS[chosen]
	var hearts := int(c.get("hearts", 0))
	var speed: float = c.get("speed", 1.0)
	var rage: float = c.get("rage", 1.0)
	var u: Dictionary = Data.CHARS[p.char]
	_picker(m, "Karakter", chosen, Data.CHARS, p.owned, p.char,
		func(i): characters(m, i), func(i): return Meta.pick_char(p, i), chosen, p.weapon,
		[["Nyawa", (Game.HEARTS + hearts) / 8.0, Color("f43f5e"), "%d" % (Game.HEARTS + hearts), Meta.diff_text(Game.HEARTS + hearts, Game.HEARTS + int(u.get("hearts", 0)))],
		["Lari", speed / 1.2, Color("38bdf8"), "%d%%" % roundi(speed * 100), Meta.diff_text(roundf(speed * 100), roundf(u.get("speed", 1.0) * 100), 1, "%")],
		["JURUS", rage / 1.5, Color("a78bfa"), "%d%%" % roundi(rage * 100), Meta.diff_text(roundf(rage * 100), roundf(u.get("rage", 1.0) * 100), 1, "%")]], range(Data.CHARS.size()))


# "110% (+10)": dibandingkan karakter dasar.
static func _percent(v: float) -> String:
	var extra := roundi(v * 100.0) - 100
	return "%d%%%s" % [100 + extra, " (%+d)" % extra if extra else ""]


static func weapons(m, chosen := -1) -> void:
	var p: Dictionary = m.profile
	var hero: Dictionary = Data.CHARS[p.char]
	if hero.has("power"):
		_skill_card(m)
		return
	var shown := range(Data.WEAPONS.size()).filter(func(i): return Meta.can_use(p.char, i))
	var used := Meta.usable(p.char, p.weapon)
	chosen = used if not chosen in shown else chosen
	var w: Dictionary = Data.WEAPONS[chosen]
	var u: Dictionary = Data.WEAPONS[used]
	_picker(m, "Senjata " + hero.name, chosen, Data.WEAPONS, p.arms + [hero.start], used,
		func(i): weapons(m, i), func(i): return Meta.pick_weapon(p, i), p.char, chosen,
		[["Damage", w.damage / 2.0, Color("f43f5e"), "%d%%" % roundi(w.damage * 100), Meta.diff_text(roundf(w.damage * 100), roundf(u.damage * 100), 1, "%")],
		["Cepat", 0.2 / w.wait, Color("facc15"), Meta.koma(w.wait) + " dtk", Meta.diff_text(w.wait, u.wait, -1, " dtk")],
		["Jangkauan", w.reach / 6.5, Color("38bdf8"), Meta.koma(w.reach, 1), Meta.diff_text(w.reach, u.reach)]], shown)


# Karakter berjurus tidak memakai senjata: tampilkan kemampuannya.
static func _skill_card(m) -> void:
	var p: Dictionary = m.profile
	var hero: Dictionary = Data.CHARS[p.char]
	var v: VBoxContainer = m.popup("Jurus " + hero.name, 900)
	var row: BoxContainer = m._box(v, false, 14)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	preview(m, left, p.char, p.weapon, Vector2(320, 280))
	var right: VBoxContainer = m._box(row, true, 8)
	m._label(right, hero.power.jurus_name, 34, true, Color(hero.power.color))
	m._label(right, hero.info, 20, true)
	m._label(right, "Damage %d  ·  jangkauan %s  ·  jeda %s dtk" % [Data.num(Meta.axe_damage(p)), Meta.koma(hero.power.reach, 1), Meta.koma(hero.power.wait)], 18, true, m.DIM)
	m._label(right, "Karakter ini tidak memakai senjata. Asah Jurus +%d (maksimal +5) di layar Karakter; Toko juga menambah Serangan." % Meta.forge_level(p, Meta.forge_key(p)), 17, true, m.DIM)
	m._button(right, "Asah Jurus", characters.bind(m, p.char), "hammer", "main")
	m._button(right, "Buka Toko", shop.bind(m), "cart", "gold")
	m._button(right, "Ganti karakter", characters.bind(m), "user", "blue")


const BOARDS := [["best", "Skor terbaik"], ["hunt", "Peta bos"], ["kills", "MUSUH kalah"], ["chain0", "Rantai Biasa"], ["chain1", "Rantai Raja"], ["fire", "Jaga Api"]]


# Markas Rimba: bangun fasilitas dari hasil hutan.
static func _cost_text(cost: Dictionary) -> String:
	var names := {"taring": "taring", "coins": "koin", "wood": "kayu", "coal": "bara", "gold": "emas", "kristal": "kristal"}
	return ", ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], names[k]]))


static func _side_button(m, row: Node, text: String, action: Callable, on: bool, kind := "main") -> void:
	var b: Button = m._button(row, text, action, "", kind)
	b.disabled = not on
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(190, 56)


static func _note_take(m, coins: int, gain: Dictionary) -> void:
	if coins > 0:
		m.note("Pos Penebang dikumpulkan: %d koin" % coins)
	if not gain.is_empty():
		m.note("Panen Kebun: %s" % ", ".join(gain.keys().map(func(k): return "%d %s" % [gain[k], Data.LOGIN_NAMES.get(k, k)])))


# Persiapan sebelum melawan bos: ganti preset sekali ketuk, lihat bekal yang ikut, dan hadiahnya.
const PREP_REWARD := {"buru": "koin dan taring bos, membuka peta berikutnya", "ekspedisi": "koin dan bahan tiap zona, membuka Gua Rahasia",
	"gua": "koin, kristal, dan taring", "raya": "koin, taring, dan kristal sesuai nyawa bos yang berkurang"}


static func prep(m, v: Node, mode: String, again: Callable) -> void:
	var p: Dictionary = m.profile
	var box: VBoxContainer = m._box(m._card(v, Color(0.09, 0.1, 0.26)), true, 4)
	box.name = "Persiapan"
	var row: BoxContainer = m._box(box, false, 8)
	for i in 3:
		var kept: Dictionary = p.presets.get(str(i), {})
		var tag: String = kept.get("tag", "")
		var used: bool = not kept.is_empty() and int(kept.char) == p.char and int(kept.weapon) == p.weapon and str(kept.pet) == p.pet
		var b: Button = m._button(row, "Preset %d%s" % [i + 1, " (kosong)" if kept.is_empty() else (" " + tag if tag != "" else "")], func():
			if Meta.apply_preset(p, i):
				Sfx.play("power")
				m.save_profile()
				again.call(), "", "gold" if used else "soft")
		b.disabled = kept.is_empty()
		b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", 16)
	var carry := ["SERANG %d" % Meta.serang(p), "Bekal: %s" % (Data.MEALS[p.meal].name if p.meal != "" else "tidak ada"),
		"Jimat: %s" % (", ".join(p.slots.map(func(c): return Data.CHARMS[c].name)) if not p.slots.is_empty() else "tidak ada"),
		"Pet: %s" % (Data.PETS[p.pet].name if p.pet != "" else "tidak ada")]
	m._label(box, "  ·  ".join(carry), 15, true, m.INK)
	m._label(box, "Hadiah: " + PREP_REWARD[mode], 15, true, m.GOLD)
	var missing := Meta.build_hint(p, mode)
	if missing != "":
		var warn: BoxContainer = m._box(box, false, 8)
		warn.name = "Ingat"
		m._label(warn, missing, 15, false, Color("fdba74"))
		var go: Array = [["Bekal", func(): characters(m, p.char)]]
		if Meta.slot_count(p) > 0 and p.slots.is_empty():
			go.append(["Altar", camp.bind(m)])
		for pair in go:
			var b: Button = m._button(warn, pair[0], pair[1], "", "blue")
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.custom_minimum_size = Vector2(96, 44)


# Tombol di baris aksi kartu Markas: lebar rata, cukup tinggi untuk jari.
static func _wide(m, row: Node, text: String, action: Callable, on: bool, kind := "main") -> Button:
	var b: Button = m._button(row, text, action, "", kind)
	b.disabled = not on
	b.custom_minimum_size.y = 56
	return b


static func week() -> int:
	return Meta.week_of(int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().bias) * 60)


# Gelar, aura, bingkai: pasang atau lepas.
static func cosmetics(m) -> void:
	var p: Dictionary = m.profile
	Meta.unlock_cosmetics(p)
	var v: VBoxContainer = m.popup("Gelar & Kosmetik", 900)
	var look := {}  # yang dipakai, ditimpa oleh yang sedang dicoba
	for kind in ["title", "frame", "aura"]:
		var id: String = cos_try.get(kind, p.wear.get(kind, ""))
		look[kind] = Data.COSMETICS.get(id, {})
	var frame: Dictionary = look.frame
	var preview := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = m.CARD
	box.set_corner_radius_all(14)
	box.set_content_margin_all(10)
	box.set_border_width_all(5 if not frame.is_empty() else 1)
	box.border_color = frame.color if not frame.is_empty() else m.DIM
	preview.add_theme_stylebox_override("panel", box)
	v.add_child(preview)
	var aura: Dictionary = look.aura
	var scene: BoxContainer = m._box(preview, false, 14)
	var view := stage(m, scene, Vector2(190, 150))
	var hero: Node3D = m.World.build_hero(int(p.char), 0)
	view.add_child(hero)
	var idle: String = m.World.RIGS[Data.CHARS[int(p.char)].rig].idle
	var anim: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	anim.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
	anim.play(idle)
	if not aura.is_empty():
		var ring := TorusMesh.new()
		ring.inner_radius = 0.62
		ring.outer_radius = 0.8
		var glow: MeshInstance3D = m.World._mesh(ring, Color(aura.color, 0.85), 0.8)
		glow.scale.y = 0.2
		glow.position.y = 0.06
		view.add_child(glow)
	var tell: VBoxContainer = m._box(scene, true, 4)
	tell.alignment = BoxContainer.ALIGNMENT_CENTER
	m._label(tell, Sfx.opt.name if Sfx.opt.name != "" else "Penebang", 24, false)
	m._label(tell, look.title.get("name", p.title) if not look.title.is_empty() or p.title != "" else "tanpa gelar", 19, false, Color("f5d0fe"))
	m._label(tell, "Bingkai: %s\nAura: %s" % [frame.get("name", "tidak ada"), aura.get("name", "tidak ada")], 16, false, aura.get("color", m.DIM))
	var kinds := ["", "title", "frame", "aura"]
	_tabs(m, v, ["Semua", "Gelar", "Bingkai", "Aura"], kinds.find(cos_tab), func(i):
		cos_tab = kinds[i]
		cosmetics(m))
	var list: VBoxContainer = m._scroll(v, 280)
	m._label(list, "Hanya tampilan: tidak menambah kekuatan.", 17, true, m.DIM)
	for id in Data.COSMETICS.keys().filter(func(k): return cos_tab == "" or Data.COSMETICS[k].kind == cos_tab):
		var item: Dictionary = Data.COSMETICS[id]
		var line: BoxContainer = m._box(m._card(list, m.CARD), false)
		var owned: bool = id in p.cos
		var on: bool = p.wear.get(item.kind, "") == id
		line.add_child(Hias.icon({"title": "gulungan", "aura": "altar", "frame": "mahkota"}[item.kind], 40))
		var step := Meta.progress(p, item.need)
		var tell_more: VBoxContainer = m._box(line, true, 4)
		tell_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m._label(tell_more, "%s\n%s" % [item.name, ("Dipakai" if on else "Sudah dimiliki") if owned else "Terkunci: %s  (%d/%d)" % [Data.NEEDS[item.need], step[0], step[1]]], 19, false,
			item.get("color", m.INK) if owned else Color("dbe1ff"))
		if not owned:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 8
			bar.max_value = step[1]
			bar.value = step[0]
			tell_more.add_child(bar)
			var goal: Callable = {"rantai": rush.bind(m), "api": m.start.bind(0, "api"), "raya": raya.bind(m), "gua": gua.bind(m),
				"eksp": expeditions.bind(m), "level": play_menu.bind(m)}[item.need]
			_side_button(m, line, "Menuju Mode", goal, true)
		_side_button(m, line, "Lihat", func():
			cos_try[item.kind] = id
			cosmetics(m), true, "soft")
		_side_button(m, line, "Lepas" if on else "Pakai", func():
			if Meta.wear(p, id):
				cos_try.erase(item.kind)
				Sfx.play("power")
			m.save_profile()
			m.world.set_aura(Meta.worn(p, "aura"))
			cosmetics(m), owned, "blue" if on else "gold")


const CAMP_ICON := {"pos": "kapak", "dapur": "masak", "kandang": "jejak", "bengkel": "bengkel", "kebun": "bibit", "altar": "altar"}
static var camp_tab := 0
static var cos_tab := ""
static var cos_try := {}  # kosmetik yang sedang dicoba di pratinjau


static func _tabs(m, v: Node, names: Array, active: int, pick: Callable) -> void:
	var row: BoxContainer = m._box(v, false)
	for i in names.size():
		m._button(row, names[i], pick.bind(i), "", "main" if i == active else "soft")


static var camp_open := ""  # bangunan yang daftar isinya sedang dibuka


static func _inline(m, row: Node, text: String) -> void:
	var l: Label = m._label(row, text, 16, false, m.GOLD)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


# Hasil Markas yang sudah bisa diambil: Pos minimal satu jam, Kebun siap panen.
static func camp_ready(p: Dictionary, now: int) -> Array:
	var out := []
	var pos := Meta.camp_level(p, "pos")
	if pos > 0 and Meta.pos_pending(p, now) >= Data.POS_RATE * pos:
		out.append("Pos")
	if Meta.camp_level(p, "kebun") > 0 and Meta.garden_left(p, now) == 0:
		out.append("Kebun")
	return out


static func camp(m) -> void:
	var p: Dictionary = m.profile
	var now := int(Time.get_unix_time_from_system())
	var v: VBoxContainer = m.popup("Markas Rimba  ·  %d koin" % p.coins, 1120)
	var store := Hias.chips(["coins", "wood", "coal", "gold", "kristal", "taring"].map(func(k): return [k, str(p[k])]))
	store.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(store)
	_tabs(m, v, ["Bangunan", "Hiasan"], camp_tab, func(i):
		camp_tab = i
		camp(m))
	var ready := camp_ready(p, now)
	if camp_tab == 0 and not ready.is_empty():  # bar tetap di atas daftar: tidak perlu mencari tombol kecil
		var strip: BoxContainer = m._box(m._card(v, Color("7c4a12")), false, 14)
		m._label(strip, "%s siap diambil" % " & ".join(ready), 21, false, m.GOLD)
		var all := _wide(m, strip, "Kumpulkan Semua", func():
			var at := int(Time.get_unix_time_from_system())
			_note_take(m, Meta.collect(p, at), Meta.harvest(p, at))
			Sfx.play("win")
			m.save_profile()
			camp(m), true, "gold")
		all.custom_minimum_size.x = 320
		all.size_flags_horizontal = Control.SIZE_SHRINK_END
	var list: VBoxContainer = m._scroll(v, 250)
	var diorama: Node3D = m.World.make_markas(Meta.markas_levels(p), p.decor)
	var view: SubViewport = stage(m, list, Vector2(900, 96))  # pratinjau markas: tumbuh sesuai level bangunan
	var holder := Node3D.new()
	view.add_child(holder)
	holder.add_child(diorama)
	holder.scale = Vector3.ONE * 1.25
	holder.position = Vector3(0, 0.45, 0)
	holder.rotation.x = 0.25
	var sway := holder.create_tween().set_loops()
	sway.tween_property(holder, "rotation:y", 0.25, 3.0).from(-0.25).set_trans(Tween.TRANS_SINE)
	sway.tween_property(holder, "rotation:y", -0.25, 3.0).set_trans(Tween.TRANS_SINE)
	for key in (Data.CAMP if camp_tab == 0 else {}):
		var info: Dictionary = Data.CAMP[key]
		var level := Meta.camp_level(p, key)
		var card: VBoxContainer = m._card(list, m.CARD)
		var row: BoxContainer = m._box(card, false, 14)
		var maxed: bool = level >= info.max
		var picture := PanelContainer.new()
		var tile: StyleBoxFlat = m._flat(Color(0.75, 0.82, 1.0, 0.2), 16)
		tile.set_content_margin_all(6)
		picture.add_theme_stylebox_override("panel", tile)
		picture.add_child(Hias.icon(CAMP_ICON[key], 56))
		picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(picture)
		var about: VBoxContainer = m._box(row, true, 4)
		m._label(about, "%s  (Lv %d/%d)" % [info.name, level, info.max], 21, false)
		var rank: ProgressBar = m._progress(about, m.GOLD if maxed else Color("4ade80"), 10)
		rank.max_value = info.max
		rank.value = level
		if key != "pos" or level == 0:  # Pos sudah dijelaskan oleh baris hasilnya
			m._label(about, info.info, 16, false, m.DIM)
		var waiting := 0
		var full := false
		if key == "pos" and level > 0:
			waiting = Meta.pos_pending(p, now)
			var goods := Meta.pos_goods(p, now)
			var hours := clampf((now - int(p.pos_at)) / 3600.0, 0.0, Data.POS_HOURS)
			full = hours >= Data.POS_HOURS
			var rate: BoxContainer = m._box(about, false, 8)
			_inline(m, rate, "Hasil per jam:")
			rate.add_child(Hias.costs({"coins": Data.POS_RATE * level, "wood": int(Data.WORKER.wood * level), "coal": str(Data.WORKER.coal * level).trim_suffix(".0").replace(".", ",")}))
			var store_bar: ProgressBar = m._progress(about, m.GOLD if full else Color("38bdf8"), 12)
			store_bar.max_value = Data.POS_HOURS
			store_bar.value = hours
			var got: BoxContainer = m._box(about, false, 8)
			_inline(m, got, "Terkumpul (penuh %d/%d jam):" % [Data.POS_HOURS, Data.POS_HOURS] if full else "Terkumpul (%d/%d jam):" % [int(hours), Data.POS_HOURS])
			got.add_child(Hias.costs({"coins": waiting, "wood": goods.wood, "coal": goods.coal}))
		var left := Meta.garden_left(p, now) if key == "kebun" and level > 0 else -1
		if left >= 0:
			var crop: Dictionary = Data.CROPS[p.garden.crop]
			m._label(about, "%s: %s" % [crop.name, "siap dipanen" if left == 0 else "panen %d jam %d menit lagi" % [left / 3600, ceili(left % 3600 / 60.0)]], 18, false, m.GOLD)
		if maxed:
			m._label(about, "Sudah penuh", 16, false, m.GOLD)
		else:
			var price: BoxContainer = m._box(about, false, 8)
			_inline(m, price, "Biaya %s:" % ("bangun" if level == 0 else "naik"))
			price.add_child(Hias.costs(Meta.camp_cost(p, key), p))
		# baris tombol sendiri: aksi bangunan di kiri, Naikkan di kanan
		var acts: BoxContainer = m._box(card, false, 16)
		if key == "pos" and level > 0:
			var take := _wide(m, acts, "Kumpulkan" + ("  ·  PENUH" if full else ""), func():
				var got := Meta.collect(p, int(Time.get_unix_time_from_system()))
				if got > 0:
					_note_take(m, got, {})
					Sfx.play("win")
				m.save_profile()
				camp(m), waiting > 0, "gold")
			if waiting >= Data.POS_RATE * level:  # sama dengan lencana di menu
				Hias.badge(take, "1")
				take.create_tween().set_loops().tween_property(take, "modulate", Color.WHITE, 1.1).from(Color(1.35, 1.25, 0.9))
		elif left == 0:
			var reap := _wide(m, acts, "Panen", func():
				var gain := Meta.harvest(p, int(Time.get_unix_time_from_system()))
				if not gain.is_empty():
					_note_take(m, 0, gain)
					Sfx.play("win")
				m.save_profile()
				camp(m), true, "gold")
			Hias.badge(reap, "1")
		elif level > 0 and left < 0:
			_wide(m, acts, "Tutup" if camp_open == key else ("Tanam" if key == "kebun" else "Buka / Kelola"), func():
				camp_open = "" if camp_open == key else key
				camp(m), true, "blue")
		_wide(m, acts, "Penuh" if maxed else ("Bangun" if level == 0 else "Naikkan"), func():
			if Meta.build(p, key, int(Time.get_unix_time_from_system())):
				Sfx.play("power")
			m.save_profile()
			camp(m), not maxed and Meta.can_pay(p, Meta.camp_cost(p, key)))
		if level == 0 or camp_open != key or left >= 0:
			continue
		if key == "kandang":
			for id in Data.PETS:
				var animal: Dictionary = Data.PETS[id]
				var line: BoxContainer = m._box(card, false)
				var open: bool = level >= animal.need
				m._label(line, "%s: %s%s" % [animal.name, animal.info, "" if open else "  (butuh Lv %d)" % animal.need], 17, false, m.GOLD)
				_side_button(m, line, "Lepas" if p.pet == id else "Ajak", func():
					if Meta.pick_pet(p, "" if p.pet == id else id):
						Sfx.play("power")
					m.save_profile()
					camp(m), open, "blue" if p.pet == id else "gold")
		elif key == "kebun":
			for id in Data.CROPS:
				var crop: Dictionary = Data.CROPS[id]
				var line: BoxContainer = m._box(card, false)
				var need: String = "" if level >= crop.need else "  (butuh Lv %d)" % crop.need
				var words: VBoxContainer = m._box(line, true, 3)
				m._label(words, "%s: panen dalam %d jam%s" % [crop.name, crop.hours, need], 17, false, m.GOLD)
				var trade: BoxContainer = m._box(words, false, 6)
				trade.add_child(Hias.costs(crop.cost, p))
				trade.add_child(Hias.costs({"obat": 1} if id == "obat" else crop.gain))
				_side_button(m, line, "Tanam", func():
					if Meta.plant(p, id, int(Time.get_unix_time_from_system())):
						Sfx.play("power")
						camp_open = ""
					m.save_profile()
					camp(m), level >= crop.need and Meta.can_pay(p, crop.cost), "gold")
		elif key == "dapur":
			for id in Data.MEALS:
				var meal: Dictionary = Data.MEALS[id]
				var line: BoxContainer = m._box(card, false)
				var need: String = "" if level >= meal.need else "  (butuh Lv %d)" % meal.need
				var words: VBoxContainer = m._box(line, true, 3)
				m._label(words, "%s: %s%s" % [meal.name, meal.info, need], 17, false, m.GOLD)
				words.add_child(Hias.costs(meal.cost, p))
				_side_button(m, line, "Siap dipakai" if p.meal == id else "Masak", func():
					if Meta.cook(p, id):
						Sfx.play("power")
					m.save_profile()
					camp(m), p.meal == "" and level >= meal.need and Meta.can_pay(p, meal.cost), "gold")
		elif key == "bengkel":
			for id in Data.RECIPES:
				var r: Dictionary = Data.RECIPES[id]
				var line: BoxContainer = m._box(card, false)
				var owned: bool = id == "taring" and "taring" in p.charms
				var have := "" if id == "taring" else "  (punya %d)" % (p.asah if id == "asah" else int(p.kit.get(id, 0)))
				var need: String = "" if level >= r.need else "  (butuh Lv %d)" % r.need
				var words: VBoxContainer = m._box(line, true, 3)
				m._label(words, "%s: %s%s%s%s" % [r.name, r.info, have, need, "  ·  Sudah dibuat" if owned else ""], 17, false, m.GOLD)
				if not owned:
					words.add_child(Hias.costs(r.cost, p))
				_side_button(m, line, "Dibuat" if owned else "Buat", forge.bind(m, id), Meta.can_craft(p, id), "gold")
		else:
			m._label(card, "Slot jimat: %d" % Meta.slot_count(p), 17, false, m.DIM)
			for id in Data.CHARMS:
				var charm: Dictionary = Data.CHARMS[id]
				var line: BoxContainer = m._box(card, false)
				var owned: bool = id in p.charms
				var forged: bool = charm.get("forge", false)
				var words: VBoxContainer = m._box(line, true, 3)
				m._label(words, "%s: %s%s" % [charm.name, charm.info, "  ·  Sudah dibuat" if owned else ("  ·  Dibuat di Bengkel" if forged else "")], 17, false, m.GOLD)
				if not owned and not forged:
					words.add_child(Hias.costs(charm.cost, p))
				_side_button(m, line, "Lepas" if id in p.slots else ("Pasang" if owned else "Racik"), func():
					if Meta.toggle_charm(p, id):
						Sfx.play("power")
					m.save_profile()
					camp(m), owned or (not forged and Meta.can_pay(p, charm.cost)), "blue" if id in p.slots else "gold")


# Konfirmasi sebelum membuat: pratinjau 3D, bahan, lalu Buat.

	if camp_tab == 0:
		return
	var deco: VBoxContainer = m._card(list, m.CARD)
	m._label(deco, "Hiasan Markas", 20, false, m.GOLD)
	for id in Data.DECOR:
		var item: Dictionary = Data.DECOR[id]
		var line: BoxContainer = m._box(deco, false)
		var owned: bool = id in p.decor
		line.add_child(Hias.icon("api" if id == "obor" else "mahkota", 48))
		var words: VBoxContainer = m._box(line, true, 3)
		m._label(words, "%s: %s%s" % [item.name, item.info, "  ·  Sudah berdiri" if owned else ""], 17, false, m.GOLD)
		if not owned:
			words.add_child(Hias.costs(item.cost, p))
		_side_button(m, line, "Terpasang" if owned else "Bangun", func():
			if Meta.buy_decor(p, id):
				Sfx.play("win")
			m.save_profile()
			camp(m), not owned and Meta.can_pay(p, item.cost), "gold")

static func forge(m, id: String) -> void:
	var p: Dictionary = m.profile
	var r: Dictionary = Data.RECIPES[id]
	var v: VBoxContainer = m.popup("Buat %s?" % r.name, 620)
	var shape: Node3D = m.Panduan.good(m, r.show) if r.show in ["coal", "kristal"] else m.World.Barang.make(r.show)
	m.Panduan.thing(m, v, shape, Vector2(220, 150))
	m._label(v, r.info, 19)
	var need_chips := Hias.costs(r.cost, p)
	need_chips.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(need_chips)
	var make: Button = m._button(v, "Buat", func():
		if Meta.craft(p, id):
			Sfx.play("power")
			Hias.celebrate(m, "%s jadi!" % r.name, Color("fbbf24"))
			m.save_profile()
		camp(m), "hammer", "gold")
	make.disabled = not Meta.can_craft(p, id)
	m._button(v, "Batal", camp.bind(m), "arrow-left")


# Pilih Tantangan sebelum Babak / Perburuan (paling banyak 2), lalu mulai.
static func challenges(m, how: String, level: int) -> void:
	m.mods = m.mods.filter(func(id): return how in Data.CHALLENGES[id].modes)
	var v: VBoxContainer = m.popup("Babak %d" % level if how == "babak" else Data.HUNTS[level].name, 820)
	m._label(v, "Tantangan (boleh tidak dipilih, paling banyak %d)" % Data.MAX_CHALLENGES, 19, true, m.DIM)
	for id in Data.CHALLENGES:
		var c: Dictionary = Data.CHALLENGES[id]
		if not how in c.modes:
			continue
		var on: bool = id in m.mods
		var b: Button = m._button(v, "%s\n%s" % [c.name, c.info], func():
			if on:
				m.mods.erase(id)
			elif m.mods.size() < Data.MAX_CHALLENGES:
				m.mods.append(id)
			challenges(m, how, level), "check" if on else "", "red" if on else "soft")
		b.custom_minimum_size.y = 80
		b.add_theme_font_size_override("font_size", 18)
	var bonus := roundi(Meta.mod_bonus(m.mods) * 100)
	m._button(v, "Mulai" if bonus == 0 else "Mulai  (koin +%d%%)" % bonus, m.start.bind(level, how), "play", "main")


# Koleksi: musuh dan bos yang pernah dikalahkan.
static func bestiary(m) -> void:
	var p: Dictionary = m.profile
	var all := []  # [kunci, nama, jenis, tema]
	for kind in Data.FOES:
		if kind != "bos":
			all.append([kind, Data.FOES[kind].name, kind, 0])
	for theme in Data.THEMES.size():
		all.append(["bos%d" % theme, "Bos " + Data.THEMES[theme].name, "bos", theme])
	var found: int = all.filter(func(x): return p.seen.has(x[0])).size()
	var v: VBoxContainer = m.popup("Koleksi MUSUH  ·  %d/%d" % [found, all.size()], 1000)
	var row: BoxContainer = m._box(v, false, 14)
	# kisi tanpa gulir: semua musuh terlihat sekaligus, jadi daftar tidak mungkin bergeser sendiri
	var left := GridContainer.new()
	left.columns = 3
	left.add_theme_constant_override("h_separation", 6)
	left.add_theme_constant_override("v_separation", 6)
	row.add_child(left)
	var right: VBoxContainer = m._box(row, true)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var picks := []
	var show := func(pick: int) -> void:
		for old in right.get_children():
			old.queue_free()
		for i in picks.size():
			picks[i].modulate = Color("ffd166") if i == pick else Color.WHITE
		var entry: Array = all[pick]
		var known: bool = p.seen.has(entry[0])
		var shape: Node3D = m.Panduan.foe_model(m, entry[2], entry[3])
		m.Panduan.thing(m, right, shape, Vector2(400, 300), false)
		_animate_preview(m, right, shape, entry)
		if not known:  # belum pernah dikalahkan: hanya bayangan
			var shade: StandardMaterial3D = m.World._paint(Color(0.02, 0.03, 0.08))
			for part in shape.find_children("*", "MeshInstance3D", true, false):
				part.material_override = shade
				part.material_overlay = null
		m._label(right, entry[1] if known else "???", 28, true, m.GOLD)
		m._label(right, "Dikalahkan %d kali" % p.seen[entry[0]] if known else "Belum pernah dikalahkan", 19, true, m.DIM)
	for i in all.size():
		var pick_button: Button = m._button(left, all[i][1] if p.seen.has(all[i][0]) else "???", show.bind(i))
		pick_button.add_theme_font_size_override("font_size", 16)
		pick_button.custom_minimum_size = Vector2(180, 50)
		pick_button.clip_text = true
		picks.append(pick_button)
	show.call(0)


# Semua pet dan hewan: [jenis model, nama, peran, keterangan]
const ANIMALS := [
	["tupai", "Tupai Lincah", "Pet", ""], ["serigala", "Serigala Hutan", "Pet", ""], ["burung", "Burung Hantu", "Pet", ""],
	["kurir", "Burung Kurir", "Pengantar", "Datang berkala di Cari Sumber Daya: setor barang di sini tanpa pulang."],
	["bee", "Lebah", "MUSUH", ""], ["bat", "Kelelawar", "MUSUH", ""], ["ape", "Kera Penjarah", "MUSUH", ""],
]


static func animals(m, first := 0) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Pet & Hewan  ·  %d" % ANIMALS.size(), 1000)
	var row: BoxContainer = m._box(v, false, 14)
	var left: VBoxContainer = m._box(row, true, 6)
	var right: VBoxContainer = m._box(row, true)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var picks := []
	var show := func(pick: int) -> void:
		for old in right.get_children():
			old.queue_free()
		for i in picks.size():
			picks[i].modulate = Color("ffd166") if i == pick else Color.WHITE
		var entry: Array = ANIMALS[pick]
		var shape: Node3D = m.world.critter_model(entry[0])
		m.Panduan.thing(m, right, shape, Vector2(420, 300))
		var alive := shape.create_tween().set_loops()
		alive.tween_method(func(t): m.world.animate_critter(shape, t, false), 0.0, 600.0, 600.0)
		m._label(right, entry[1], 28, true, m.GOLD)
		var note: String = entry[3]
		if entry[2] == "Pet":
			var pet: Dictionary = Data.PETS[entry[0]]
			var state := "sedang menemanimu" if p.pet == entry[0] else ("bisa diajak di Kandang" if Meta.camp_level(p, "kandang") >= pet.need else "butuh Kandang Lv %d" % pet.need)
			note = "%s. Kamu: %s." % [pet.info, state]
		elif entry[2] == "MUSUH":
			note = "Dikalahkan %d kali." % p.seen.get({"bee": "lebah", "bat": "kelelawar", "ape": "kera"}[entry[0]], 0)
		var line: Label = m._label(right, "%s  ·  %s" % [entry[2], note], 19, true, m.DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in ANIMALS.size():
		var pick_button: Button = m._button(left, ANIMALS[i][1], show.bind(i))
		pick_button.add_theme_font_size_override("font_size", 16)
		pick_button.custom_minimum_size = Vector2(220, 44)
		picks.append(pick_button)
	show.call(first)


# Info teka-teki: gambar 3D benda yang dipukul, langkah-langkah, dan tips. Terbuka saat mendekat atau dari menu jeda.
static func puzzle_info(m, type: String) -> void:
	var info: Dictionary = Puzzle.INFO[type]
	m.touches.clear()
	m.stick = Vector2.ZERO
	var v: VBoxContainer = m.popup("Teka-teki: %s" % info.title, 900)
	var row: BoxContainer = m._box(v, false, 16)
	var piece: Node3D
	if type == "kunci":
		piece = m.World.model("tree_oak")
	else:
		piece = m.world._make_prop({"id": 0, "pos": Vector2.ZERO, "v": 2, "on": true}, type)
		piece.position = Vector3.ZERO
	var left: VBoxContainer = m._box(row, true)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.Panduan.thing(m, left, piece, Vector2(280, 280))
	var right: VBoxContainer = m._box(row, true, 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m._label(right, "Cara menyelesaikan", 22, false, m.GOLD)
	for i in info.steps.size():
		var line: Label = m._label(right, "%d. %s" % [i + 1, info.steps[i]], 20, false)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tip: Label = m._label(right, "Tips: " + info.tip, 19, false, Color("7dd3fc"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m._button(v, "Mengerti", m.close_popup, "check", "main")


# Efek jurus di pratinjau: gelombang tanah, duri, lemparan, bola sihir, hisapan, pengikut.
static func _attack_fx(m, view: Node, kind: String) -> void:
	var front := Vector3(sin(0.45), 0, cos(0.45))
	var spawn := func(mesh: Mesh, color: Color, from: Vector3, to: Vector3, grow := 1.0, time := 0.6, flat := 1.0):
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var mat: StandardMaterial3D = m.World._paint(color, 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		node.material_override = mat
		node.position = from
		node.scale.y = flat
		view.add_child(node)
		var tw := node.create_tween().set_parallel()
		tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(node, "position", to, time)
		tw.tween_property(node, "scale", Vector3(grow, grow * flat, grow), time)
		tw.chain().tween_callback(node.queue_free)
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	var needle := SphereMesh.new()
	needle.radius = 0.04
	needle.height = 0.3
	var from := Vector3(0, 1.1, 0) + front * 0.6
	var away := from + front * 2.2
	# hentakan: gelombang pipih di tanah, serpihan terlempar, debu tipis
	var slam := func(wave: Color, bits: Color) -> void:
		for i in 2:
			spawn.call(ring, wave, Vector3(0, 0.08 + i * 0.03, 0), Vector3(0, 0.08, 0), 3.6 - i * 1.2, 0.6 + i * 0.2, 0.15)
		var shard := BoxMesh.new()
		shard.size = Vector3(0.12, 0.09, 0.1)
		for i in 12:
			var dir := Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0))
			spawn.call(shard, bits, dir * 0.5 + Vector3(0, 0.1, 0), dir * (1.3 + (i % 3) * 0.3) + Vector3(0, 0.3 + (i % 4) * 0.22, 0), 0.4, 0.65)
		for i in 6:
			var dir := Vector3(cos(i * TAU / 6.0 + 0.4), 0, sin(i * TAU / 6.0 + 0.4))
			spawn.call(ball, Color(0.8, 0.74, 0.65, 0.35), dir * 0.7 + Vector3(0, 0.15, 0), dir * 1.6 + Vector3(0, 0.45, 0), 3.0, 0.8)
	match kind:
		"golem":
			slam.call(Color("d6d3d1"), Color("78716c"))
		"akar", "root":
			slam.call(Color("84cc16"), Color("713f12"))
		"kaktus", "cactus":
			for i in 14:
				var out := Vector3(cos(i * TAU / 14.0), sin(i * 1.7) * 0.4, sin(i * TAU / 14.0))
				spawn.call(needle, Color("fef3c7"), Vector3(0, 1.0, 0) + out * 0.5, Vector3(0, 1.0, 0) + out * 2.4)
		"salju", "snow":
			spawn.call(ball, Color("f8fafc"), from, away, 2.0)
		"kera", "ape":
			spawn.call(ball, Color("92400e"), from + Vector3(0, 0.4, 0), away, 1.6)
		"lebah", "bee":
			spawn.call(needle, Color("facc15"), from, away + Vector3(0, -0.4, 0), 1.8, 0.35)
		"penyihir", "volley":
			for i in (5 if kind == "volley" else 1):
				var side := Vector3(front.z, 0, -front.x) * (i - (2 if kind == "volley" else 0)) * 0.6
				spawn.call(ball, Color("c084fc"), from, away + side, 1.7, 0.7)
		"kelelawar", "bat":
			for i in 3:
				spawn.call(ring, Color("f43f5e"), from, away, 0.6 + i * 0.6, 0.45 + i * 0.18)
		"hantu", "vampir", "drain":  # hisapan: bola mengalir ke badan
			for i in 9:
				var out := Vector3(cos(i * TAU / 9.0) * 2.0, 0.3 + (i % 3) * 0.7, sin(i * TAU / 9.0))
				spawn.call(ball, Color("e879f9"), out, Vector3(0, 1.1, 0), 0.2, 0.8)
		"summon", "zombie":  # hentakan memanggil: tanah retak, percikan naik
			slam.call(Color("bef264"), Color("57534e"))
			for i in 10:
				var out := Vector3(cos(i * TAU / 10.0), 0, sin(i * TAU / 10.0)) * 1.4
				spawn.call(needle, Color("d9f99d"), out, out + Vector3(0, 1.1 + (i % 3) * 0.3, 0), 0.7, 0.8)
		_:  # tebasan senjata: busur putih
			spawn.call(ring, Color("f8fafc"), from, from + front * 0.5, 2.0, 0.3)


# Pratinjau hidup: makhluk rakitan berjalan lalu diam bergantian (napas, kedip, ayunan); model berkerangka memutar animasinya.
static func _animate_preview(m, holder: Node, shape: Node3D, entry: Array, move := "auto") -> void:
	var window: Node = holder.get_child(holder.get_child_count() - 1)
	var view: Node = window.get_child(0)
	var warn := Label3D.new()  # tanda aba-aba seperti di permainan
	warn.text = "!"
	warn.font_size = 120
	warn.outline_size = 24
	warn.modulate = Color("fde047")
	warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn.position = Vector3(1.3, 2.3, 0)
	warn.visible = false
	view.add_child(warn)
	var effects := Node3D.new()  # efek jurus butuh induk 3D
	view.add_child(effects)
	var warning := func(on: bool) -> void:
		if is_instance_valid(warn):
			warn.visible = on
		for mat in shape.get_meta("trim", []):
			mat.emission_energy_multiplier = 2.2 if on else 0.35
	if shape.has_meta("crit"):
		var tw := shape.create_tween().set_loops()  # terikat ke bentuknya: ikut mati saat pratinjau diganti
		var fx := {"hit": false}
		tw.tween_method(func(v: float):
			var t := fposmod(v, 4.0)
			if move == "serang":
				t = 1.6 + fposmod(v, 2.4)
			elif move != "auto":
				t = 0.0 if move == "jalan" else 1.2
			m.world.animate_critter(shape, v, t < 1.0)
			warning.call(t >= 1.6 and t < 3.2)
			if t >= 1.6:  # jurus andalan
				var k := (t - 1.6) / 2.4
				m.world.attack_critter(shape, k)
				if k > 0.66 and not fx.hit and is_instance_valid(shape.get_parent()):
					var colors := {"golem": "a8a29e", "root": "65a30d", "cactus": "fef3c7", "snow": "ffffff", "ape": "fbbf24", "bat": "f43f5e", "bee": "facc15"}
					m.World.burst_on(effects, Vector2.ZERO, Color(colors.get(shape.get_meta("crit").kind, "ffffff")), 22, 0.6)
					_attack_fx(m, effects, shape.get_meta("crit").kind)
					Sfx.play("hit_batu", 0.5)
				fx.hit = k > 0.66
			else:
				fx.hit = false, 0.0, 12.0, 12.0)
		return
	var players := shape.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var anim: AnimationPlayer = players[0]
	var look: Array = m.World.BOSSES[entry[3]] if entry[2] == "bos" else m.World.FOE_MODELS[entry[2]]
	var names: Dictionary = m.World.SKEL if look[2] == "skel" else m.World.MINI
	var special: String = {"pendekar": "2H_Melee_Attack_Spinning", "penyihir": "Spellcast_Shoot", "pencuri": "1H_Melee_Attack_Stab",
		"zombie": "Dualwield_Melee_Attack_Slice", "hantu": "Spellcast_Shoot", "vampir": "Spellcast_Shoot", "bos": "2H_Melee_Attack_Spinning"}.get(entry[2], names.windup)
	if not anim.has_animation(special):
		special = names.windup
	var seq: Array = {"diam": [names.idle], "jalan": [names.run], "serang": [special]}.get(move, [names.idle, special, special, names.run, special])
	var step := {"i": 0}
	var play := func():
		if not is_instance_valid(anim):
			return
		var label: String = seq[step.i % seq.size()]
		step.i += 1
		if anim.has_animation(label):
			anim.get_animation(label).loop_mode = Animation.LOOP_LINEAR if label in [names.idle, names.run] else Animation.LOOP_NONE
			anim.play(label, 0.15)
			anim.seek(0.0)
			warning.call(label == special)
			if label == special:  # efek jurus keluar di tengah ayunan
				var fx: String = Data.THEMES[entry[3]].boss if entry[2] == "bos" else entry[2]
				anim.create_tween().tween_callback(_attack_fx.bind(m, effects, fx)).set_delay(0.45)
	var tw := anim.create_tween().set_loops()
	tw.tween_callback(play)
	tw.tween_interval(2.2)


static func records(m, who := "me", by := "best") -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan rekor", 960)
	var tabs: BoxContainer = m._box(v, false)
	for tab in [["me", "Saya"], ["friends", "Teman"], ["all", "Semua pemain"]]:
		m._button(tabs, tab[1], records.bind(m, tab[0], by), "", "gold" if tab[0] == who else "soft")
	if who != "me":
		var kinds := GridContainer.new()  # enam papan: dua baris tiga, tidak melebar ke samping
		kinds.name = "Papan"
		kinds.columns = 3
		kinds.add_theme_constant_override("h_separation", 8)
		kinds.add_theme_constant_override("v_separation", 8)
		kinds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(kinds)
		for kind in BOARDS:
			m._button(kinds, kind[1], records.bind(m, who, kind[0]), "", "blue" if kind[0] == by else "soft").custom_minimum_size.y = 46
	var list: VBoxContainer = m._scroll(v, 360)
	if who == "me":
		if p.board.is_empty():
			m._label(list, "Belum ada rekor. Main satu babak dulu.", 20)
		for i in p.board.size():
			_rank_row(m, list, i + 1, p.board[i].label, p.board[i].score, p.board[i].date, false)
		return
	var busy := Hias.Busy.new()
	busy.kind = "rekor"
	list.add_child(busy)
	var status: Label = m._label(list, "Mengambil data dari server...", 20)
	m.Social.leaderboard(m, who, by, func(data):
		if not is_instance_valid(status):  # popup sudah ditutup atau diganti
			return
		busy.queue_free()
		if data.has("error"):
			status.text = str(data.error)
			return
		var rows = data.get("rows", [])
		if not rows is Array or rows.is_empty():
			status.text = "Belum ada data." if who == "all" else "Belum ada teman di server. Tambah lewat kode teman."
			return
		var place := int(data.get("rank", 0))
		status.text = "Peringkatmu: #%d" % place if place > 0 else "Isi nama di Profil supaya ikut peringkat."
		for i in rows.size():
			if rows[i] is Dictionary:
				_rank_row(m, list, i + 1, str(rows[i].get("name", "")).left(14), int(rows[i].get("value", 0)), str(rows[i].get("province", "")).left(30), bool(rows[i].get("me", false)), by, int(rows[i].get("char", -1)), int(rows[i].get("stars", 0)))
		if place > 0:  # baris sendiri tersemat di bawah daftar
			var mine: int = Meta.board_value(p, by, Sfx.opt.unlocked)
			status.text = "Peringkatmu: #%d  ·  %s  ·  %s %s" % [place, Meta.board_text(by, mine), Data.CHARS[p.char].name, "★".repeat(Meta.mastery_level(p, p.char))]
			status.name = "Sendiri"
			list.remove_child(status)
			var foot: HFlowContainer = m._footer()
			var bar: BoxContainer = m._box(foot, false, 8)
			face(m, bar, p.char, p.weapon, 48.0)
			status.custom_minimum_size.x = 420
			bar.add_child(status))


static func _rank_row(m, list: Node, rank: int, name: String, value: int, note: String, mine: bool, by := "", who := -1, stars := 0) -> void:
	var row: BoxContainer = m._box(m._card(list, Color("8b5cf6", 0.45) if mine else m.CARD), false)
	if who >= 0:  # potret; pemain yang belum mengirim data karakter tampil tanpa potret
		face(m, row, mini(who, Data.CHARS.size() - 1), 0, 48.0)
	m._label(row, "#%d   %s %s" % [rank, name, "★".repeat(clampi(stars, 0, 5))], 21, false, m.GOLD if rank <= 3 else m.INK)
	m._label(row, Meta.board_text(by, value), 24, true)
	m._label(row, note, 16, true, m.DIM)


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
	prep(m, v, "buru", hunts.bind(m))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	m._scroll(v, 480).add_child(g)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Data.HUNTS.size():
		var h: Dictionary = Data.HUNTS[i]
		var b: Button = m._button(g, "%d. %s\n%s" % [i + 1, h.name, "Bos: " + h.boss if i <= cleared else "terkunci"], challenges.bind(m, "buru", i),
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


# Tombol MAIN: semua mode, tiap kartu bergambar dan bergerak.
static func play_menu(m) -> void:
	var v: VBoxContainer = m.popup("Mau main apa?", 1120)
	var list: VBoxContainer = m._scroll(v, 500)
	var cards := [
		["babak", "Babak Tebang", "Babak %d terbuka" % Sfx.opt.unlocked, "main", m.enter.bind("babak", m.show_levels), "babak"],
		["buru", "Perburuan Bos", "%d peta" % Data.HUNTS.size(), "red", m.enter.bind("buru", hunts.bind(m)), "buru"],
		["jelajah", "Cari Sumber Daya", "Bebas + toko", "gold", m.enter.bind("jelajah", areas.bind(m)), "jelajah"],
		["teka", "Teka-teki Rimba", "%d peta portal" % Data.MAPS.size(), "blue", m.enter.bind("tualang", atlas.bind(m)), "tualang"],
		["ekspedisi", "Ekspedisi", "%d perjalanan RPG" % Data.EXPEDITIONS.size(), "gold", m.enter.bind("ekspedisi", expeditions.bind(m)), "ekspedisi"],
		["gua", "Gua Rahasia", "Ruang acak + bos", "violet", gua.bind(m)],
		["bertahan", "Bertahan", "Tanpa batas waktu", "violet", m.enter.bind("bertahan", m.start.bind(1, "bertahan")), "bertahan"],
		["kilat", "Tantangan Kilat", "%s · %s" % [Data.KILAT[day() % Data.KILAT.size()][0], Data.KILAT[day() % Data.KILAT.size()][2]], "gold", m.start.bind(day() % Data.KILAT.size(), "kilat")],
		["rantai", "Rantai Bos", "3 atau 5 bos beruntun", "red", rush.bind(m)],
		["api", "Jaga Api Unggun", "Tebang, bangun, bertahan", "gold", m.start.bind(0, "api")],
		["mabar", "Mabar", "Lomba bareng teman", "red", m.Social.lobby.bind(m)],
		["raya", "World Boss", "Bos minggu ini", "red", raya.bind(m)],
		["desa", "Desa Rimba", "Jalan-jalan, temui warga", "gold", m.start.bind(0, "desa")]]
	if m.live_mode:  # kartu di luar tiga mode LIVE tetap terlihat, ketukannya menawarkan beralih ke BIASA
		for card in cards:
			if not card[0] in Game.LIVE_MODES:
				card[4] = m.live_ask.bind(card[1])
	var shown := 0
	var pins: Array = m.profile.pins
	var groups := [["★ Favorit", pins]]
	for group in Data.MODE_GROUPS:
		groups.append([group[0], group[1].filter(func(id): return not id in pins)])
	for group in groups:
		if group[1].is_empty():
			continue
		var folded: bool = group[0] not in ["Utama", "★ Favorit"] and Meta.newcomer(m.profile, Sfx.opt.unlocked)
		var head: Button = null
		if folded:  # pemain baru: tiga mode utama menonjol, sisanya satu ketuk
			head = m._button(list, "%s  (%d mode)  ▾" % [group[0], group[1].size()], func(): pass, "", "soft")  # aksinya disambung sesudah grid ada
		else:
			m._label(list, group[0], 22, false, m.GOLD)
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 12)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.visible = not folded
		if head:
			head.pressed.connect(func(): g.visible = not g.visible)
		list.add_child(g)
		for id in group[1]:
			for card in cards:
				if card[0] == id:
					_mode_card(m, g, card, shown)
					shown += 1


# Ikon, warna, dan tempat menaikkan tiap angka.
const STAT_LOOK := {"SERANG": ["swords", "f87171", "shop", "axe"], "Laju tebang": ["timer", "fbbf24", "weapons", ""], "Kritis": ["eye", "c084fc", "skills", "kritis"],
	"Nyawa": ["heart", "fb7185", "shop", "hearts"], "Lari": ["footprints", "4ade80", "shop", "boots"], "Isi JURUS": ["flame", "fb923c", "shop", "jurus"], "Muatan tas": ["cart", "38bdf8", "shop", "bag"]}


# Buka layar tujuan, gulir ke kartu yang dimaksud, lalu kilatkan.
static func improve(m, row: String) -> void:
	var look: Array = STAT_LOOK[row]
	{"shop": shop, "weapons": weapons, "skills": skills}[look[2]].call(m)
	if look[3] == "":
		return
	var box: Control = m.overlay
	for i in 3:  # tinggi daftar baru diketahui sesudah beberapa frame
		await m.get_tree().process_frame
	if not is_instance_valid(box):
		return
	for card in box.find_children("*", "Control", true, false):
		if card.get_meta("target", "") == look[3]:
			var list: Node = card.get_parent()
			while list and not list is ScrollContainer:
				list = list.get_parent()
			if list:
				list.scroll_vertical = int(card.global_position.y - list.global_position.y + list.scroll_vertical - 12)
			Hias.spotlight(card)
			return


# Ringkasan kekuatan susunan yang sedang dipakai (angkanya sama dengan di permainan).
static func stats(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Kekuatanmu  ·  %s" % Data.CHARS[p.char].name, 940)
	var list: VBoxContainer = m._scroll(v, 500)
	for row in Game.build_stats(p):
		var look: Array = STAT_LOOK[row[0]]
		var card: VBoxContainer = m._card(list, Color(0.09, 0.1, 0.26))
		var box: StyleBoxFlat = card.get_parent().get_theme_stylebox("panel")
		box.set_content_margin_all(7)
		var line: BoxContainer = m._box(card, false, 12)
		var picture := TextureRect.new()
		picture.texture = load("res://icons/%s.svg" % look[0])
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(34, 34)
		picture.self_modulate = Color(look[1])
		line.add_child(picture)
		for cell in [[row[0], 20, m.INK, 140], [row[1], 24, m.GOLD, 110]]:
			var text: Label = m._label(line, cell[0], cell[1], false, cell[2])
			text.custom_minimum_size.x = cell[3]
			text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		m._label(line, row[2], 16, false, m.DIM)
		var go: Button = m._button(line, "Tingkatkan", improve.bind(m, row[0]), "", "blue")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size = Vector2(150, 48)
		go.add_theme_font_size_override("font_size", 17)
	m._label(list, "Tantangan, berkah Gua, dan hadiah NPC Ekspedisi belum dihitung.", 15, true, m.DIM)


# Gua Rahasia: pilih tingkat kesulitan. Terbuka sesudah Ekspedisi pertama tamat.
static func gua(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Gua Rahasia  ·  tamat %d kali" % int(p.gua.get("cleared", 0)), 820)
	var open := Meta.gua_open(p)
	prep(m, v, "gua", gua.bind(m))
	m._label(v, "Lima ruang berurutan, susunannya acak tiap kali: penjaga, lorong berduri, ruang sandi, ruang harta, lalu bos. Pingsan berarti mengulang dari ruang pertama." if open else "Terkunci. Tamatkan Ekspedisi %s dulu." % Data.EXPEDITIONS[0].name, 19)
	for i in Data.GUA_LEVELS.size():
		var best := int(p.gua.get("best%d" % i, 0))
		var note := "%d koin, %d kristal, %d taring" % [int(Data.GUA_COIN * Data.GUA_REWARD[i]), 2 + i * 2, i]
		var go: Button = m._button(v, "%s  ·  hadiah tamat %s%s" % [Data.GUA_LEVELS[i], note, "  ·  tercepat %d dtk" % best if best > 0 else ""], m.start.bind(i, "gua"), "lock" if not open else "swords", ["main", "gold", "red"][i])
		go.disabled = not open
		go.custom_minimum_size.y = 76


# Ekspedisi: perjalanan berzona panjang (gerbang, persimpangan, teka-teki, kemah, bos). Mulai dari awal atau dari kemah terakhir.
static func expeditions(m) -> void:
	var done := 0
	for i in Data.EXPEDITIONS.size():
		done += 1 if Meta.expedition(m.profile, i).done else 0
	var v: VBoxContainer = m.popup("Ekspedisi  ·  %d/%d tamat" % [done, Data.EXPEDITIONS.size()], 1000)
	prep(m, v, "ekspedisi", expeditions.bind(m))
	for i in Data.EXPEDITIONS.size():
		var ex: Dictionary = Data.EXPEDITIONS[i]
		var progress := Meta.expedition(m.profile, i)
		var open := Meta.expedition_open(m.profile, i)
		var info := "Selesaikan %s dulu" % Data.EXPEDITIONS[ex.need].name if not open else ("Tamat  ·  ulangi dari awal" if progress.done else "%d dari %d zona dijelajahi" % [progress.seen.size(), ex.zones.size()])
		var row: BoxContainer = m._box(v, false)
		var begin: Button = m._button(row, "%d. %s\n%s" % [i + 1, ex.name, info], m.start.bind(i, "ekspedisi", {"zone": 0}), "lock" if not open else "", "main" if open and not progress.done else ("gold" if open else "soft"))
		begin.disabled = not open
		begin.custom_minimum_size.y = 86
		begin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if open and progress.ckpt > 0 and not progress.done:
			var camp: Button = m._button(row, "Lanjut dari kemah\n%s" % ex.zones[progress.ckpt].name, m.start.bind(i, "ekspedisi", {"zone": progress.ckpt}), "flag", "blue")
			camp.custom_minimum_size.y = 86
			camp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m._label(v, "Tiap ekspedisi: kalahkan penjaga gerbang, pilih jalur, pecahkan teka-teki, istirahat di kemah, lalu lawan bos.", 17, true, m.DIM)


# Bicara dengan penduduk di zona Ekspedisi: terima misi atau serahkan hasilnya.
static func npc(m) -> void:
	var npc: Dictionary = m.game.s.npc
	var def: Dictionary = npc.def
	m.touches.clear()
	m.stick = Vector2.ZERO
	var v: VBoxContainer = m.popup("Penduduk", 700)
	m._label(v, def.say, 22)
	var have: int = m.game.s.bag.wood if def.quest == "kayu" else npc.got
	var ready: bool = have >= def.need
	var reward: Dictionary = def.reward
	m._label(v, "%s: %d/%d" % ["Kayu di tas" if def.quest == "kayu" else "Dikalahkan", mini(have, def.need), def.need], 20, true, m.GOLD)
	m._label(v, "Hadiah: %d koin%s%s" % [int(reward.get("coins", 0)), ", peti harta" if reward.get("chest", 0) > 0 else "", ", serangan +20%" if reward.get("buff", false) else ""], 18, true, m.DIM)
	if npc.state == 2:
		m._label(v, "Terima kasih, kawan!", 22, true, m.GOLD)
	else:
		var go: Button = m._button(v, "Terima misi" if npc.state == 0 else "Serahkan", func():
			m.close_popup()
			m._react(m.game.apply({"t": "talk"})), "check", "main")
		go.disabled = npc.state == 1 and not ready
	m._button(v, "Nanti", m.close_popup, "x")


# Warga desa: satu kalimat, lalu membuka layar yang sudah ada.
static func folk(m, who: Dictionary) -> void:
	m.touches.clear()
	m.stick = Vector2.ZERO
	var v: VBoxContainer = m.popup(who.name, 700)
	m._label(v, who.say, 22)
	m._button(v, who.open, _folk_open.bind(m, who.screen), "check", "main")
	m._button(v, "Nanti", m.close_popup, "x")


static func _folk_open(m, screen: String) -> void:
	m.close_popup()
	match screen:
		"latih": m.start(0, "latih", {"char": m.profile.char, "weapon": m.profile.weapon, "back": m.start.bind(0, "desa")})
		"bos": m.start(0, "latih", {"char": m.profile.char, "weapon": m.profile.weapon, "spar": true, "back": m.start.bind(0, "desa")})
		"raya": raya(m)
		"shop": shop(m)
		"camp": camp(m)
		"missions": missions(m)


static func day() -> int:
	return int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400.0)


const LOGIN_ICON := {"coins": "coins", "wood": "wood", "coal": "coal", "kristal": "kristal", "taring": "taring", "obat": "obat"}


static func login(m) -> void:
	var p: Dictionary = m.profile
	var state := Meta.login_state(p, day())
	var done := Meta.login_progress(p, day())
	var v: VBoxContainer = m.popup("Login 7 Hari", 820)
	var head: BoxContainer = m._box(v, false)
	var count: Label = m._label(head, "%d/7 hari" % done, 20, false, m.GOLD)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	var bar: ProgressBar = m._progress(head, m.GOLD, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = 7
	bar.value = done
	var clock: Label = m._label(head, _until_midnight(), 17, false, m.DIM)
	clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	var tick := Timer.new()
	tick.autostart = true
	clock.add_child(tick)
	tick.timeout.connect(func(): clock.text = _until_midnight())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	var cards := []
	for i in Data.LOGIN.size():
		cards.append(_day_card(m, grid if i < 6 else v, i, "done" if i < done else ("today" if i == done and state.ready else "later")))
	_side_button(m, v, "Ambil" if state.ready else "Besok lagi", func(): _claim_login(m, cards[state.at], v), state.ready, "gold")
	var button: Button = v.get_child(v.get_child_count() - 1)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 62
	for i in cards.size():  # masuk bergiliran
		var card: Control = cards[i]
		card.modulate.a = 0.0
		var pop := card.create_tween()
		pop.tween_interval(i * 0.04)
		pop.tween_property(card, "modulate:a", 1.0, 0.12)
		pop.parallel().tween_property(card, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _until_midnight() -> String:
	var local := int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().bias) * 60
	var left := 86400 - local % 86400
	return "Reset %02d:%02d:%02d" % [left / 3600, left % 3600 / 60, left % 60]


static func _day_card(m, parent: Node, i: int, status: String) -> Control:
	var reward: Dictionary = Data.LOGIN[i]
	var grand := i == 6
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(16)
	style.set_content_margin_all(8)
	style.bg_color = {"done": Color("1f2350"), "today": Color("7c4a12"), "later": Color("2a2f6b")}[status]
	if grand and status != "done":
		style.bg_color = Color("6b3fa0") if status == "later" else Color("8a5a10")
	style.set_border_width_all(4 if status == "today" or grand else 2)
	style.border_color = Hias.GOLD if status == "today" or grand else Color("4b53a8")
	if status == "today":
		style.shadow_color = Color(1.0, 0.82, 0.3, 0.55)
		style.shadow_size = 12
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 96 if grand else 108
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var title := "HARI INI" if status == "today" else ("Selesai" if status == "done" else "Hari %d" % (i + 1))
	if grand:
		title = "HADIAH UTAMA  ·  " + title
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(top)
	if status != "today":
		top.add_child(Hias.icon("centang" if status == "done" else "gembok", 22))
	var words: Label = m._label(top, title, 17, true, Color("bbf7d0") if status == "done" else (Color("fde047") if status == "today" or grand else m.INK))
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	var goods := HBoxContainer.new()
	goods.alignment = BoxContainer.ALIGNMENT_CENTER
	goods.add_theme_constant_override("separation", 16)
	box.add_child(goods)
	for key in reward:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 6)
		goods.add_child(one)
		one.add_child(Hias.icon(LOGIN_ICON[key], 52 if grand else 46))
		var amount: Label = m._label(one, "x%d" % reward[key], 26, false, m.INK)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	if status == "done":
		box.modulate = Color(0.65, 0.65, 0.7)
	if status == "today" or (grand and status != "done"):
		card.add_child(Hias.Shine.new())
	card.resized.connect(func(): card.pivot_offset = card.size / 2)
	if status == "today":  # denyut halus
		var pulse := card.create_tween().set_loops()
		pulse.tween_interval(0.5)
		pulse.tween_property(card, "scale", Vector2.ONE * 1.04, 0.45).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
		card.set_meta("pulse", pulse)
	return card


# Klaim langsung dicatat (tidak bisa dobel); layar digambar ulang sesudah animasinya.
static func _claim_login(m, card: Control, v: VBoxContainer) -> void:
	var p: Dictionary = m.profile
	var got := Meta.claim_login(p, day())
	if got == "":
		return
	m.note("Hadiah Login: %s" % got)
	m.save_profile()
	var button: Button = v.get_child(v.get_child_count() - 1)
	button.disabled = true
	if card.has_meta("pulse"):
		card.get_meta("pulse").kill()
	Sfx.play("fanfare_bos")
	Sfx.play("koin")
	var bounce := card.create_tween()
	bounce.tween_property(card, "scale", Vector2(1.15, 0.85), 0.08)
	bounce.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Hias.celebrate(m, "Dapat " + got, Hias.GOLD)
	bounce.tween_interval(1.4)
	bounce.tween_callback(func(): login(m))


static func claim_all(m) -> void:
	var n := Meta.claim_all(m.profile, today(), week(), day(), int(Time.get_unix_time_from_system()))
	Sfx.play("peti")
	m.save_profile()
	m.note("%d hadiah diambil sekaligus" % n)
	m.show_menu()
	m._toast("%d hadiah diambil" % n)


static func presets(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Preset", 860)
	for i in 3:
		var kept: Dictionary = p.presets.get(str(i), {})
		var line: BoxContainer = m._box(m._card(v, m.CARD), false)
		var text := "kosong"
		if not kept.is_empty():
			var hero: Dictionary = Data.CHARS[int(kept.char)]
			text = "%s  ·  %s  ·  %d jimat" % [hero.name, hero.power.jurus_name if hero.has("power") else Data.WEAPONS[int(kept.weapon)].name, kept.slots.size()]
		if not kept.is_empty():
			face(m, line, int(kept.char), 0, 72.0)
		var about: VBoxContainer = m._box(line, true, 3)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tag: String = kept.get("tag", "")
		m._label(about, "Preset %d%s" % [i + 1, "  ·  " + tag if tag != "" else ""], 20, false, m.GOLD if tag != "" else m.INK)
		m._label(about, text, 16, false, m.DIM)
		if not kept.is_empty():
			var gear: Array = [["pedang", Data.CHARS[int(kept.char)].power.jurus_name if Data.CHARS[int(kept.char)].has("power") else Data.WEAPONS[int(kept.weapon)].name]]
			if str(kept.pet) != "":
				gear.append(["jejak", Data.PETS[kept.pet].name])
			for charm in kept.slots:
				gear.append(["altar", Data.CHARMS[charm].name])
			about.add_child(Hias.chips(gear))
			_side_button(m, line, "Label", func():
				Meta.next_tag(p, i)
				m.save_profile()
				presets(m), true, "soft")
		_side_button(m, line, "Simpan", func():
			if kept.is_empty():
				_store_preset(m, i)
				return
			var sure: VBoxContainer = m.popup("Timpa Preset %d?" % (i + 1), 620)
			m._label(sure, "Isi lama diganti dengan perlengkapan yang dipakai sekarang.", 20)
			m._button(sure, "Ya, timpa", _store_preset.bind(m, i), "check", "gold")
			m._button(sure, "Batal", presets.bind(m), "arrow-left"), true, "blue")
		_side_button(m, line, "Pakai", func():
			if Meta.apply_preset(p, i):
				Sfx.play("power")
				m.save_profile()
				m.show_menu()
				m._toast("Preset %d dipakai" % (i + 1)), not kept.is_empty(), "gold")


static func _store_preset(m, i: int) -> void:
	Meta.save_preset(m.profile, i)
	Sfx.play("siap")
	m.save_profile()
	presets(m)


static func gua_buff(m, next: Dictionary, diff: int) -> void:
	var v: VBoxContainer = m.popup("Pilih berkah gua", 760, false)
	m.overlay.set_meta("wajib", true)
	var pool: Array = Data.GUA_BUFFS.keys().filter(func(k): return not k in next.buffs)
	pool.shuffle()
	for id in pool.slice(0, 3):
		m._button(v, Data.GUA_BUFFS[id][0], func():
			Sfx.play("pulih")
			next.buffs.append(id)
			if id == "nyawa":
				next.hearts += 2
			m.close_popup()
			m._gua_enter(next, diff), Data.GUA_BUFFS[id][1], "violet")


const NEW_MODES := ["kilat", "rantai", "api"]


static func rush(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Rantai Bos", 820)
	m._label(v, "Bos beruntun, pilih 1 dari 3 berkah di antaranya. Tidak bisa dilanjutkan setelah keluar.", 19)
	var lock := Meta.mode_lock(p, "rantai")
	for i in Data.RUSH.size():
		var row: Dictionary = Data.RUSH[i]
		var best := int(p.rush.get("best%d" % i, 0))
		var go: Button = m._button(v, "%s: %d bos  ·  %d koin, %d kristal%s" % [row.name, row.n, row.coins, row.kristal, "  ·  tercepat %d dtk" % best if best else ""], m.start.bind(i, "rantai"), "swords" if lock == "" else "lock", "red")
		go.disabled = lock != ""
	if lock != "":
		m._label(v, "Terkunci: " + lock, 18, true, m.GOLD)


# Berkah di antara bos: terpilih sendiri sesudah 5 detik.
static func rush_buff(m) -> void:
	var v: VBoxContainer = m.popup("Pilih berkah", 760, false)
	m.overlay.set_meta("wajib", true)
	var pool: Array = Data.RUSH_BUFFS.keys().filter(func(k): return not k in m.game.s.rush.buffs)
	pool.shuffle()
	var picks: Array = pool.slice(0, 3)
	var take := func(id: String):
		m.close_popup()
		m.playing = true
		m._react(m.game.apply({"t": "berkah", "id": id}))
	for id in picks:
		m._button(v, Data.RUSH_BUFFS[id][0], take.bind(id), Data.RUSH_BUFFS[id][1], "violet")
	m._button(v, "Pilih Cepat (acak)", take.bind(picks[0]), "play", "main")
	var count: Label = m._label(v, "Bos berikutnya: 5", 20, true, m.GOLD)
	var timer := Timer.new()
	timer.autostart = true
	var left := [5]
	timer.timeout.connect(func():
		left[0] -= 1
		count.text = "Bos berikutnya: %d" % left[0]
		if left[0] <= 0:
			take.call(picks[0]))
	count.add_child(timer)


# World Boss: bos minggu ini.
static func raya(m) -> void:
	var p: Dictionary = m.profile
	var theme := Data.raya_theme(int(Time.get_unix_time_from_system()))
	var open := Meta.level_of(p) >= Data.RAYA_LEVEL
	var v: VBoxContainer = m.popup("World Boss  ·  " + Data.raya_name(theme), 820)
	prep(m, v, "raya", raya.bind(m))
	m._label(v, "Satu bos raksasa, batas %d menit, tiga fase. Berganti tiap minggu." % int(Data.RAYA_TIME / 60), 19)
	m._label(v, "Hadiah sesuai nyawa bos yang kamu kurangi, sampai %d koin, %d taring, %d kristal. Penuh sekali sehari%s." % [Data.RAYA_REWARD.coins, Data.RAYA_REWARD.taring, Data.RAYA_REWARD.kristal,
		"" if p.raya.get("day", "") != today() else " (jatah hari ini sudah diambil)"], 18, true, m.GOLD)
	var fast := int(p.raya.get("fast", 0.0))
	m._label(v, "Terbaik: %d%% nyawa bos%s" % [int(float(p.raya.get("best", 0.0)) * 100), "  ·  tercepat %d detik" % fast if fast > 0 else ""], 18, true, m.DIM)
	if not open:
		var locked: Button = m._button(v, "Terbuka di level %d (kamu level %d)" % [Data.RAYA_LEVEL, Meta.level_of(p)], m.start.bind(0, "raya"), "lock", "red")
		locked.disabled = true
		locked.custom_minimum_size.y = 72
		return
	var row_t: BoxContainer = m._box(v, false, 8)
	for i in Data.RAYA_TIERS.size():
		var t: Dictionary = Data.RAYA_TIERS[i]
		var free: bool = i <= Meta.raya_open(p)
		var best := int(p.raya.get("fast%d" % i, 0.0)) if i > 0 else 0
		var text := "%s\nNyawa x%s  ·  hadiah x%s" % [t.name, Meta.koma(t.hp, 1), Meta.koma(t.reward, 1)] if free else "%s\nMenang di %s dulu" % [t.name, Data.RAYA_TIERS[i - 1].name]
		var go: Button = m._button(row_t, text + ("\nTercepat %d dtk" % best if best > 0 else ""), m.start.bind(i, "raya"), "swords" if free else "lock", ["main", "gold", "red"][i])
		go.disabled = not free
		go.custom_minimum_size.y = 96
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.add_theme_font_size_override("font_size", 17)


# Penjelasan satu mode: tujuan, cara main, hadiah.
static func mode_info(m, key: String, title: String) -> void:
	var v: VBoxContainer = m.popup("Tentang " + title, 900)
	var list: VBoxContainer = m._scroll(v, 420)
	var lines: Array = Data.MODE_INFO[key]
	m.Panduan.section(m, list, "Tujuan", [lines[0]])
	m.Panduan.section(m, list, "Cara main", lines.slice(1, lines.size() - 1))
	m.Panduan.section(m, list, "Hadiah dan catatan", [lines[-1]])


static func _mode_card(m, parent: Node, card: Array, index: int) -> void:
	var b: Button = m._button(parent, "", card[4], "", card[3])
	b.custom_minimum_size = Vector2(0, 236)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = 8
	clip.offset_right = -8
	clip.offset_top = 8
	clip.offset_bottom = -76
	b.add_child(clip)
	var picture := TextureRect.new()
	picture.texture = load("res://icons/mode/%s.jpg" % card[0])
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.add_child(picture)
	picture.material = _vivid()
	# gerak pelan mendekat dan bergeser, bergantian antar kartu
	picture.resized.connect(func(): picture.pivot_offset = picture.size * Vector2(0.3 + 0.4 * (index % 2), 0.5))
	var tw := picture.create_tween().set_loops()
	tw.tween_property(picture, "scale", Vector2.ONE * 1.25, 3.0 + index * 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(picture, "scale", Vector2.ONE, 3.0 + index * 0.3).set_trans(Tween.TRANS_SINE)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -74
	words.offset_bottom = -8
	var band := Panel.new()  # pita gelap di balik baris rekor supaya terbaca di kartu terang
	var shade: StyleBoxFlat = m._flat(Color(0.03, 0.04, 0.12, 0.58), 8)
	band.add_theme_stylebox_override("panel", shade)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_left = 10
	band.offset_right = -10
	band.offset_top = -33
	band.offset_bottom = -8
	b.add_child(band)
	b.add_child(words)
	m._label(words, card[1], 24)
	var live_off: bool = m.live_mode and not card[0] in Game.LIVE_MODES
	var waiting: bool = card.size() > 5 and not m.saved(card[5]).is_empty() and not m.live_mode
	var lock := Meta.mode_lock(m.profile, card[0])
	var best := Meta.mode_best(m.profile, card[0], Sfx.opt.stars)
	var note: Label = m._label(words, "Terkunci: " + lock if lock != "" else (best if best != "" else card[2]), 16, true, m.GOLD if best != "" or lock != "" else m.INK)
	note.autowrap_mode = TextServer.AUTOWRAP_OFF
	note.clip_text = true
	if live_off:
		b.modulate = Color(1, 1, 1, 0.55)
		_mode_tag(b, "Hanya Mode Biasa", Color("fda4af"), Vector2(14, 96))
	var tag := "▶ Lanjutkan" if waiting and lock == "" else ("Target berikutnya" if lock != "" and card[0] in m.profile.pins else "")
	if tag != "":
		_mode_tag(b, tag, Color("bbf7d0") if waiting else Color("fde68a"), Vector2(14, 14))
	var need: int = Data.SUGGEST.get(card[0], 0)
	if need > 0 and lock == "" and (card[0] != "babak" or Sfx.opt.unlocked >= 4):
		var mine := Meta.serang(m.profile)
		var first := _mode_tag(b, "Saran SERANG %d" % need, Color("f8fafc"), Vector2(14, 128))
		var said := Meta.suggest_mine(need, mine)
		_mode_tag(b, said[0], Color(said[1]), Vector2(18 + first.get_combined_minimum_size().x, 128))
	if card[0] == "kilat":
		var done := str(m.profile.kilat.get("day", "")) == today()
		var t := Time.get_datetime_dict_from_system()
		var left: int = 24 * 60 - int(t.hour) * 60 - int(t.minute)
		_mode_tag(b, "%s  ·  ganti %dj %02dm" % ["SELESAI HARI INI" if done else "BONUS SIAP", left / 60, left % 60], Color("86efac") if done else Color("fde047"), Vector2(14, 14))
	elif card[0] in NEW_MODES and tag == "" and best == "":
		_mode_tag(b, "BARU", Color("fde047"), Vector2(14, 14))
	var step := Meta.beginner_step(Meta.level_of(m.profile), Sfx.opt.unlocked, card[0], Sfx.opt.stars)
	if step > 0:
		var after := 14.0
		if tag != "":  # di samping "Lanjutkan", bukan menumpuk di bawahnya
			after = 122.0 if waiting else 176.0
		_mode_tag(b, "Pemula %d" % step, Color("a5f3fc"), Vector2(after, 14))
	var info: Button = m._button(b, "", mode_info.bind(m, card[0], card[1]), "info", "blue")
	info.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	info.offset_left = -58
	info.offset_right = -10
	info.offset_top = 10
	info.offset_bottom = 54
	var pinned: bool = card[0] in m.profile.pins
	var pin: Button = m._button(b, "★" if pinned else "☆", func():
		Meta.toggle_pin(m.profile, card[0])
		Sfx.play("bintang")
		m.save_profile()
		play_menu(m), "", "gold" if pinned else "soft")
	pin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pin.offset_left = -112
	pin.offset_right = -64
	pin.offset_top = 10
	pin.offset_bottom = 54
	for button in [info, pin]:  # lingkaran gelap berbingkai supaya terlihat di kartu gelap maupun terang
		var disc: StyleBoxFlat = m._flat(Color(0.02, 0.03, 0.1, 0.8), 24)
		disc.set_border_width_all(2)
		disc.border_color = Color("fde047") if button == pin and pinned else Color(1, 1, 1, 0.75)
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, disc)


# Gambar kartu mode: kontras dan warna diperkuat supaya tema tidak tertutup kabut.
static var _vivid_mat: ShaderMaterial


static func _vivid() -> ShaderMaterial:
	if not _vivid_mat:
		var code := Shader.new()
		code.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV) * COLOR; float g = dot(c.rgb, vec3(0.3,0.59,0.11)); c.rgb = mix(vec3(g), c.rgb, 1.18); c.rgb = (c.rgb - 0.5) * 1.08 + 0.55; COLOR = c; }"
		_vivid_mat = ShaderMaterial.new()
		_vivid_mat.shader = code
	return _vivid_mat


# Label kecil di atas gambar kartu mode.
static func _mode_tag(b: Button, text: String, color: Color, at: Vector2) -> Label:
	var chip := Label.new()  # Label biasa: ukurannya pas sepanjang teks
	chip.text = " %s " % text
	chip.add_theme_font_size_override("font_size", 14)
	chip.add_theme_color_override("font_color", color)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.08, 0.05, 0.85)
	back.set_corner_radius_all(8)
	chip.add_theme_stylebox_override("normal", back)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.position = at
	b.add_child(chip)
	return chip


# Menu utama dikelompokkan: tiap kelompok punya popup sendiri.
# `redo` menggambar ulang popup ini saat kita kembali ke sini (angka lencananya bisa sudah berubah).
static func category(m, title: String, items: Array, redo := Callable()) -> VBoxContainer:
	var v: VBoxContainer = m.popup(title, 860)
	if redo.is_valid():
		m.overlay.set_meta("redo", redo)
	for item in items:  # [judul, keterangan, ikon, warna, aksi, lencana (opsional)]
		var b: Button = m._button(v, "%s\n%s" % [item[0], item[1]], item[4], item[2], item[3])
		b.custom_minimum_size.y = 74
		b.add_theme_font_size_override("font_size", 19)
		if item.size() > 5:
			Hias.badge(b, str(item[5]))
	return v
