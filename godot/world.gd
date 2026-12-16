# Update terakhir: Rabu, 16/12/2026 16:10 WIB
# Tampilan 3D: arena, pemain, musuh, pohon, efek. Keadaan dibaca dari Game.s; aturan ada di game.gd.
extends Node3D

const SPEED := 6.2
const GRAVITY := 22.0
const TREE_MODELS := ["tree_default", "tree_oak", "tree_fat", "tree_pineRoundC", "tree_pineTallB_detailed"]
const ITEM_LOOK := {"kapak": [Color("ffd166"), "KAPAK EMAS"], "sepatu": [Color("38bdf8"), "SEPATU KILAT"], "jam": [Color("4ade80"), "+10 DETIK"], "hati": [Color("fb7185"), "+1 NYAWA"]}
const FOE_MODELS := {"kroco": ["Skeleton_Minion", 0.85], "pencuri": ["Skeleton_Rogue", 0.85], "pendekar": ["Skeleton_Warrior", 1.05], "bos": ["Skeleton_Mage", 1.9]}
const SWINGS := ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "1H_Melee_Attack_Slice_Diagonal"]
const LOOPS := ["Idle", "Running_A", "Jump_Idle", "Idle_Combat", "Walking_D_Skeletons", "2H_Melee_Attack_Spinning"]

var player: Node3D
var body: Node3D
var anim: AnimationPlayer
var camera: Camera3D
var leaves: CPUParticles3D
var dust: CPUParticles3D
var yaw := 0.0  # diputar dengan menggeser layar
var height := 0.0
var fall_speed := 0.0
var busy := 0.0  # sisa animasi serang
var shake := 0.0
var velocity := Vector2.ZERO
var swing_count := 0
var trees := {}  # id -> Node3D
var items := {}
var logs := {}
var foes := {}


static func model(name: String, scale_ := 1.0) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % name).instantiate()
	n.scale = Vector3.ONE * scale_
	return n


static func _paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


# Ambil AnimationPlayer sebuah karakter dan jadikan gerak diamnya berulang.
func _animator(node: Node3D) -> AnimationPlayer:
	var a: AnimationPlayer = node.find_children("*", "AnimationPlayer", true, false)[0]
	for loop in LOOPS:
		if a.has_animation(loop):
			a.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	return a


func _ready() -> void:
	_sky()
	_ground()
	_decorate()

	player = Node3D.new()
	add_child(player)
	body = model("Barbarian", 0.95)
	player.add_child(body)
	for part in ["1H_Axe_Offhand", "Barbarian_Round_Shield", "1H_Axe", "Mug"]:
		var n := body.find_child(part, true, false)
		if n:
			n.visible = false
	anim = _animator(body)
	anim.play("Idle")

	dust = _particles(Color(0.82, 0.74, 0.55), 12, 0.14)
	dust.lifetime = 0.45
	dust.initial_velocity_max = 1.2
	dust.gravity = Vector3(0, 0.5, 0)
	dust.emitting = false
	player.add_child(dust)

	leaves = _particles(Color("d9f99d"), 60, 0.12)
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(16, 0.5, 16)
	leaves.direction = Vector3(1, -0.4, 0.3)
	leaves.initial_velocity_min = 0.4
	leaves.initial_velocity_max = 1.2
	leaves.gravity = Vector3(0, -0.25, 0)
	add_child(leaves)

	camera = Camera3D.new()
	camera.fov = 58
	add_child(camera)
	_follow(1.0)


func _sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2563eb")
	sky_mat.sky_horizon_color = Color("f7b77a")
	sky_mat.ground_horizon_color = Color("f7b77a")
	sky_mat.ground_bottom_color = Color("3f6b4a")
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky_mat
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8cfc0")
	e.ambient_light_energy = 0.32
	e.fog_enabled = true
	e.fog_light_color = Color("9fc4dd")
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_hdr_threshold = 1.2
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color("ffe6c0")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var ramp := Gradient.new()
	ramp.set_color(0, Color("35702c"))
	ramp.set_color(1, Color("7cb342"))
	ramp.add_point(0.55, Color("4c9338"))
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.color_ramp = ramp
	texture.seamless = true
	var green := StandardMaterial3D.new()
	green.albedo_texture = texture
	green.uv1_triplanar = true
	green.uv1_scale = Vector3.ONE * 0.05
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = Game.ARENA + 40
	disc.bottom_radius = Game.ARENA + 40
	disc.height = 1.0
	disc.material = green
	ground.mesh = disc
	ground.position.y = -0.5
	add_child(ground)


func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var scatter := func(name: String, count: int, inner: float, outer: float, size: float):
		for i in count:
			var n := model(name, size * rng.randf_range(0.8, 1.25))
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(inner, outer)
			n.position = Vector3(p.x, 0, p.y)
			n.rotation.y = rng.randf() * TAU
			add_child(n)
	# pagar hutan, tebing, dan gunung di luar arena
	for i in 64:
		var n := model(["tree_pineTallB_detailed", "tree_pineRoundC", "tree_oak"][i % 3], rng.randf_range(3.6, 5.5))
		var p := Vector2.from_angle(TAU * i / 64.0) * (Game.ARENA + rng.randf_range(2.0, 7.0))
		n.position = Vector3(p.x, 0, p.y)
		add_child(n)
	for i in 22:
		var n := model("rock_largeA" if i % 2 else "rock_tallC", rng.randf_range(9.0, 17.0))
		var p := Vector2.from_angle(TAU * i / 22.0) * (Game.ARENA + rng.randf_range(14.0, 22.0))
		n.position = Vector3(p.x, -1.0, p.y)
		n.rotation.y = rng.randf() * TAU
		add_child(n)
	scatter.call("rock_largeA", 8, Game.ARENA + 1.0, Game.ARENA + 4.0, 2.5)
	scatter.call("log_stack", 4, Game.ARENA + 1.0, Game.ARENA + 2.0, 2.5)
	scatter.call("grass", 130, 1.0, Game.ARENA, 2.0)
	scatter.call("grass_large", 70, 1.0, Game.ARENA, 2.0)
	scatter.call("flower_redA", 22, 1.0, Game.ARENA, 2.2)
	scatter.call("flower_yellowB", 22, 1.0, Game.ARENA, 2.2)
	scatter.call("flower_purpleC", 16, 1.0, Game.ARENA, 2.2)
	scatter.call("plant_bush", 24, 1.0, Game.ARENA, 2.0)
	scatter.call("mushroom_redGroup", 10, 1.0, Game.ARENA, 2.0)
	scatter.call("rock_smallB", 16, 1.0, Game.ARENA, 1.6)


func _particles(color: Color, amount: int, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size, size * 0.4, size)
	box.material = _paint(color, 0.25)
	p.mesh = box
	p.amount = amount
	p.spread = 180.0
	p.angle_max = 180.0
	return p


# Semburan sekali jalan: serpihan kayu, tulang, percikan.
func burst(at: Vector2, color: Color, amount := 16, up := 1.0) -> void:
	var p := _particles(color, amount, 0.22)
	p.position = Vector3(at.x, up, at.y)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.7
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.direction = Vector3.UP
	p.spread = 70.0
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func ring(at: Vector2, radius: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.material = _paint(color, 2.0)
	mesh.mesh = torus
	mesh.position = Vector3(at.x, 0.4, at.y)
	add_child(mesh)
	var tw := mesh.create_tween()
	tw.tween_property(mesh, "scale", Vector3(radius, 1.0, radius), 0.35).from(Vector3(0.3, 1.0, 0.3)).set_ease(Tween.EASE_OUT)
	tw.tween_callback(mesh.queue_free)


func pos2() -> Vector2:
	return Vector2(player.position.x, player.position.z)


func airborne() -> bool:
	return height > 0.5


func reset() -> void:
	player.position = Vector3.ZERO
	velocity = Vector2.ZERO
	height = 0.0
	fall_speed = 0.0
	busy = 0.0
	yaw = 0.0
	anim.play("Idle")
	sync({"trees": [], "items": [], "logs": [], "enemies": []})  # buang sisa babak sebelumnya


func jump() -> bool:
	if height > 0.0:
		return false
	fall_speed = 8.0
	anim.play("Jump_Idle", 0.1)
	burst(pos2(), Color(0.82, 0.74, 0.55), 8, 0.1)
	return true


func face(at: Vector2) -> void:
	var d := at - pos2()
	player.rotation.y = atan2(d.x, d.y)


func swing(at: Vector2) -> void:
	busy = 0.42
	face(at)
	swing_count += 1
	anim.stop()
	anim.play(SWINGS[swing_count % SWINGS.size()], 0.05, 2.5)


func spin() -> void:
	busy = 0.8
	anim.stop()
	anim.play("2H_Melee_Attack_Spinning", 0.05, 1.8)
	ring(pos2(), Game.SKILL_REACH, Color("fbbf24"))
	get_tree().create_timer(0.15).timeout.connect(func(): ring(pos2(), Game.SKILL_REACH * 0.7, Color("fde68a")))
	burst(pos2(), Color("fbbf24"), 40)
	shake = 0.6


func hurt() -> void:
	busy = 0.3
	anim.stop()
	anim.play("Hit_A", 0.05, 1.5)
	burst(pos2(), Color("ef4444"), 14)
	shake = 0.45


func celebrate(won: bool) -> void:
	dust.emitting = false
	height = 0.0
	player.position.y = 0.0
	player.rotation.y = yaw  # menghadap kamera
	anim.play("Cheer" if won else "Death_A", 0.15)


# input: arah joystick/keyboard relatif layar, panjang 0..1
func move(input: Vector2, delta: float, boosted: bool) -> void:
	busy -= delta
	fall_speed -= GRAVITY * delta
	height = maxf(height + fall_speed * delta, 0.0)
	if height == 0.0:
		fall_speed = 0.0
	var dir := input.rotated(-yaw).limit_length(1.0)
	velocity = velocity.lerp(dir * SPEED * (1.5 if boosted else 1.0), minf(delta * 12.0, 1.0))
	var p := pos2() + velocity * delta
	for t in trees.values():
		var c := Vector2(t.position.x, t.position.z)
		if height < 0.5 and p.distance_to(c) < 0.9:
			p = c + (p - c).normalized() * 0.9
	p = p.limit_length(Game.ARENA)
	player.position = Vector3(p.x, height, p.y)
	var moving := dir.length() > 0.1
	if moving and busy <= 0.0:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.y), minf(delta * 14.0, 1.0))
	body.rotation.x = lerpf(body.rotation.x, 0.16 if moving else 0.0, minf(delta * 8.0, 1.0))  # condong saat lari
	dust.emitting = moving and height == 0.0
	if busy <= 0.0 and height == 0.0:
		var want := "Running_A" if moving else "Idle"
		if anim.current_animation != want:
			anim.play(want, 0.15, 1.35 if boosted and moving else 1.0)
	_follow(delta * 7.0, delta)


func _follow(weight: float, delta := 0.0) -> void:
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var flat := Vector3(player.position.x, 0, player.position.z)
	var want := flat + back * 9.0 + Vector3(0, 6.2, 0)
	camera.position = camera.position.lerp(want, minf(weight, 1.0))
	camera.look_at(flat + Vector3(0, 1.3, 0) - back * 2.0)
	shake = maxf(shake - delta * 1.6, 0.0)
	camera.h_offset = randf_range(-shake, shake) * 0.5
	camera.v_offset = randf_range(-shake, shake) * 0.5
	leaves.position = flat + Vector3(0, 7, 0)


func _label(parent: Node3D, text: String, y: float, color: Color, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position.y = y
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.01
	l.font_size = size
	l.outline_size = 16
	l.modulate = color
	parent.add_child(l)
	return l


# Samakan node dengan keadaan permainan.
func sync(s: Dictionary) -> void:
	_match(trees, s.trees, _make_tree)
	_match(items, s.items, _make_item)
	_match(logs, s.logs, _make_log)
	_match(foes, s.enemies, _make_foe)
	for t in s.trees:
		var bar: Label3D = trees[t.id].get_meta("bar")
		bar.visible = t.hp < t.max
		bar.text = "●".repeat(t.hp) + "○".repeat(t.max - t.hp)
	# pohon di antara kamera dan pemain merunduk supaya tidak menutupi
	var back := Vector2(sin(yaw), cos(yaw))
	for tree in trees.values():
		var d: Vector2 = Vector2(tree.position.x, tree.position.z) - pos2()
		var along := d.dot(back)
		var blocking := along > 1.5 and along < 10.0 and absf(d.cross(back)) < 3.5
		tree.scale.y = lerpf(tree.scale.y, 0.3 if blocking else 1.0, 0.2)
	for l in s.logs:
		logs[l.id].position = Vector3(l.pos.x, 0, l.pos.y)
		logs[l.id].get_child(0).rotation.z -= l.vel.x * 0.02
	for f in s.enemies:
		_pose_foe(f)
	for item in items.values():
		item.get_child(0).rotation.y += 0.04
		item.get_child(0).position.y = 0.9 + sin(Time.get_ticks_msec() * 0.004) * 0.2


func _match(nodes: Dictionary, list: Array, make: Callable) -> void:
	var keep := {}
	for entry in list:
		keep[entry.id] = true
		if not nodes.has(entry.id):
			nodes[entry.id] = make.call(entry)
			add_child(nodes[entry.id])
	for id in nodes.keys():
		if not keep.has(id):
			nodes[id].queue_free()
			nodes.erase(id)


func _make_foe(f: Dictionary) -> Node3D:
	var look: Array = FOE_MODELS[f.kind]
	var root := Node3D.new()
	root.position = Vector3(f.pos.x, 0, f.pos.y)
	var shape := model(look[0], look[1])
	root.add_child(shape)
	var a := _animator(shape)
	root.set_meta("anim", a)
	root.set_meta("state", "wake")
	a.play("Spawn_Ground_Skeletons", 0.0, a.get_animation("Spawn_Ground_Skeletons").length / 1.2)
	root.set_meta("bar", _label(root, "", 2.9 * look[1], Color("f87171"), 48 if f.kind != "bos" else 72))
	var warn := _label(root, "!", 2.9 * look[1] + 0.6, Color("fde047"), 160)
	warn.visible = false
	root.set_meta("warn", warn)
	return root


func _pose_foe(f: Dictionary) -> void:
	var node: Node3D = foes[f.id]
	var target := Vector3(f.pos.x, 0, f.pos.y)
	node.position = node.position.lerp(target, 0.5)
	var to: Vector2 = pos2() - f.pos
	if f.wake <= 0.0:
		node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.y), 0.2)
	var state: String = "wake" if f.wake > 0.0 else ("stun" if f.stun > 0.0 else ("windup" if f.windup > 0.0 else ("run" if f.moving else "idle")))
	node.get_meta("warn").visible = state == "windup"
	var bar: Label3D = node.get_meta("bar")
	bar.visible = f.hp < f.max or f.kind == "bos"
	bar.text = ("BOS  %d/%d" % [f.hp, f.max]) if f.kind == "bos" else "●".repeat(f.hp) + "○".repeat(f.max - f.hp)
	if state == node.get_meta("state"):
		return
	var a: AnimationPlayer = node.get_meta("anim")
	if state == "idle" and node.get_meta("state") == "windup":
		return  # biarkan pukulan selesai
	node.set_meta("state", state)
	match state:
		"stun": a.play("Hit_A", 0.05, 1.6)
		"windup": a.play("1H_Melee_Attack_Chop", 0.05, a.get_animation("1H_Melee_Attack_Chop").length / (Game.WINDUP + 0.15))
		"run": a.play("Walking_D_Skeletons" if f.kind == "kroco" else "Running_A", 0.15)
		"idle": a.play("Idle_Combat", 0.2)


func foe_hit(id: int) -> void:
	if not foes.has(id):
		return
	var shape: Node3D = foes[id].get_child(0)
	var size := shape.scale
	burst(Vector2(foes[id].position.x, foes[id].position.z), Color("f8fafc"), 12)
	var tw := shape.create_tween()
	tw.tween_property(shape, "scale", size * Vector3(1.3, 0.75, 1.3), 0.06)
	tw.tween_property(shape, "scale", size, 0.12).set_trans(Tween.TRANS_BACK)
	shake = maxf(shake, 0.18)


# Musuh kalah: node dipisah dari daftar supaya animasi matinya selesai.
func kill(id: int, at: Vector2, points: int, combo: int, boss: bool) -> void:
	burst(at, Color("e2e8f0"), 60 if boss else 24)
	ring(at, 6.0 if boss else 2.0, Color("c084fc") if boss else Color("f8fafc"))
	shake = 0.9 if boss else 0.3
	popup_text(at, "+%d%s" % [points, "  x%d" % combo if combo > 1 else ""], Color("fca5a5"))
	if not foes.has(id):
		return
	var node: Node3D = foes[id]
	foes.erase(id)
	node.get_meta("bar").visible = false
	node.get_meta("warn").visible = false
	node.get_meta("anim").play("Death_C_Skeletons", 0.05, 1.5)
	get_tree().create_timer(1.6).timeout.connect(node.queue_free)


func _make_tree(t: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(t.pos.x, 0, t.pos.y)
	var size: float = 2.2 + t.size * 0.55
	var shape := model("tree_detailed_fall" if t.rare else TREE_MODELS[t.kind], size)
	root.add_child(shape)
	if t.rare:
		_label(root, "★ x3", size * 1.6 + 0.6, Color("ffd166"), 40).no_depth_test = false
	root.set_meta("bar", _label(root, "", 1.6, Color("ff6b6b")))
	shape.scale = Vector3.ONE * 0.1
	shape.create_tween().tween_property(shape, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK)
	return root


func shake_tree(id: int) -> void:
	if not trees.has(id):
		return
	var t: Node3D = trees[id]
	burst(Vector2(t.position.x, t.position.z), Color("b7793f"), 14)
	burst(Vector2(t.position.x, t.position.z), Color("4ade80"), 10, 3.5)
	var tw := t.create_tween()
	for angle in [0.12, -0.08, 0.04, 0.0]:
		tw.tween_property(t, "rotation:z", angle, 0.05)


# Pohon roboh: node lama dipisah dari daftar supaya animasinya selesai.
func topple(id: int, points: int, combo: int) -> void:
	if not trees.has(id):
		return
	var t: Node3D = trees[id]
	trees.erase(id)
	var at := Vector2(t.position.x, t.position.z)
	var away := at - pos2()
	var axis := Vector3(away.y, 0, -away.x).normalized()
	var tw := t.create_tween()
	tw.tween_method(func(a: float): t.basis = Basis(axis, a), 0.0, PI / 2, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		burst(at + away.normalized() * 2.0, Color("4ade80"), 30, 0.4)
		shake = maxf(shake, 0.25))
	tw.tween_interval(0.25)
	tw.tween_callback(t.queue_free)
	burst(at, Color("b7793f"), 22)
	popup_text(at, "+%d%s" % [points, "  x%d" % combo if combo > 1 else ""], Color("ffd166"))
	var stump := model("stump_round", 2.0)
	stump.position = Vector3(at.x, 0, at.y)
	add_child(stump)
	get_tree().create_timer(4.0).timeout.connect(stump.queue_free)


func popup_text(at: Vector2, text: String, color: Color) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(at.x, 2.5, at.y)
	add_child(holder)
	_label(holder, text, 0, color, 90)
	var tw := holder.create_tween()
	tw.tween_property(holder, "position:y", 4.5, 0.9)
	tw.tween_callback(holder.queue_free)


func _make_item(item: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(item.pos.x, 0, item.pos.y)
	var look: Array = ITEM_LOOK[item.type]
	var gem := MeshInstance3D.new()
	var mesh: PrimitiveMesh = SphereMesh.new() if item.type == "hati" else BoxMesh.new()
	if mesh is SphereMesh:
		mesh.radius = 0.45
		mesh.height = 0.9
	else:
		mesh.size = Vector3.ONE * 0.7
	mesh.material = _paint(look[0], 1.4)
	gem.mesh = mesh
	gem.position.y = 0.9
	gem.rotation = Vector3(0.6, 0, 0.6)
	root.add_child(gem)
	_label(root, look[1], 1.9, look[0], 48)
	return root


func _make_log(_entry: Dictionary) -> Node3D:
	var root := Node3D.new()
	var spin_node := Node3D.new()  # berputar pada porosnya
	spin_node.position.y = 0.6
	root.add_child(spin_node)
	var mesh := model("log_large", 3.0)
	mesh.position.y = -0.6
	mesh.rotation.y = PI / 2  # panjang batang melintang arah gelinding
	spin_node.add_child(mesh)
	return root
