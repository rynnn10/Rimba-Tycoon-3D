# Update terakhir: Minggu, 20/12/2026 18:34 WIB
# Efek 3D: peluru, tebasan, tanda bahaya, dan animasi jurus tiap karakter. `w` = world.gd.
extends RefCounted

const SHOTS := {"salju": "e0f2fe", "penyihir": "d946ef", "bos": "fb7185", "kera": "a16207"}


static func _trail(color: Color, amount: int, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 0.35
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.6
	p.spread = 180.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	return p


# Peluru musuh: inti terang, selubung tembus pandang, ekor, dan bayangan di tanah.
static func shot(w, kind: String) -> Node3D:
	var color := Color(SHOTS.get(kind, "d946ef"))
	var root := Node3D.new()
	root.add_child(w._ball(0.18, Color.WHITE, 3.0))
	root.add_child(w._ball(0.34, Color(color, 0.55), 2.5))
	root.add_child(_trail(color, 18, 0.14))
	var shade := CylinderMesh.new()
	shade.top_radius = 0.35
	shade.bottom_radius = 0.35
	shade.height = 0.02
	var under: MeshInstance3D = w._mesh(shade, Color(0, 0, 0, 0.35))
	under.position.y = -1.07
	root.add_child(under)
	return root


# Tembakan pemain: anak panah untuk busur, bola tenaga berekor untuk sihir dan jurus.
static func bolt(w, arrow: bool, color: Color) -> Node3D:
	var root := Node3D.new()
	if arrow:
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.035
		shaft.bottom_radius = 0.035
		shaft.height = 1.0
		var stick: MeshInstance3D = w._mesh(shaft, Color("a16207"))
		stick.rotation.x = PI / 2
		root.add_child(stick)
		var head := CylinderMesh.new()
		head.top_radius = 0.0
		head.bottom_radius = 0.12
		head.height = 0.28
		var tip: MeshInstance3D = w._mesh(head, Color("e5e7eb"), 1.0)
		tip.rotation.x = PI / 2
		tip.position.z = 0.6
		root.add_child(tip)
		root.add_child(_trail(Color(1, 1, 1), 10, 0.05))
	else:
		root.add_child(w._ball(0.14, Color.WHITE, 3.0))
		root.add_child(w._ball(0.26, Color(color, 0.6), 3.0))
		root.add_child(_trail(color, 16, 0.11))
	return root


# Tiga garis cakaran melengkung yang membesar lalu hilang.
static func slash(w, at: Vector2, to: Vector2, color: Color) -> void:
	var key := "tebas:" + color.to_html()
	var root: Node3D = w.take(key)
	var fresh := root == null
	if fresh:
		root = Node3D.new()
		w.add_child(root)
	var dir := (to - at).normalized()
	root.position = Vector3(at.x + dir.x * 0.9, 1.0, at.y + dir.y * 0.9)
	root.rotation.y = atan2(dir.x, dir.y)
	for lane in 3 if fresh else 0:
		for i in 7:
			var a := -0.9 + i * 0.3
			var box := BoxMesh.new()
			box.size = Vector3(0.34, 0.09 - absf(a) * 0.05, 0.06)
			var piece: MeshInstance3D = w._mesh(box, Color(color, 0.9), 2.5)
			piece.position = Vector3(sin(a) * 1.1, (lane - 1) * 0.28 - a * 0.35, cos(a) * 0.7)
			piece.rotation = Vector3(0, a, -0.45)
			root.add_child(piece)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 1.35, 0.16).from(Vector3.ONE * 0.5)
	tw.tween_interval(0.05)
	tw.tween_callback(w.give.bind(key, root))


static func _prism(w, radius: float, height: float, color: Color, glow := 0.6) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	return w._mesh(mesh, color, glow)


# Benda jurus yang muncul lalu menghilang sendiri sesudah `life` detik.
static func _spawn(w, node: Node3D, at: Vector3, life: float) -> Tween:
	node.position = at
	w.add_child(node)
	var tw := node.create_tween()
	w.get_tree().create_timer(life).timeout.connect(node.queue_free)
	return tw


# Animasi khas tiap jurus. `foes` = letak musuh yang kena.
static func jurus(w, kind: String, color: Color, radius: float, foes: Array) -> void:
	var me: Vector2 = w.pos2()
	var here := Vector3(me.x, 0, me.y)
	match kind:
		"akar", "jerat":  # duri akar tumbuh dari tanah, melilit musuh
			var spots: Array = foes.duplicate()
			for i in 18:
				spots.append(me + Vector2.from_angle(i * TAU / 18.0) * randf_range(3.0, radius))
			for i in spots.size():
				var root := _prism(w, 0.35, 2.2, Color("65a30d") if i % 2 else Color("78350f"))
				root.rotation = Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
				var tw := _spawn(w, root, Vector3(spots[i].x, -1.2, spots[i].y), 1.6)
				tw.tween_property(root, "position:y", 0.9, 0.25).set_delay(randf() * 0.2).set_trans(Tween.TRANS_BACK)
				tw.tween_interval(0.8)
				tw.tween_property(root, "position:y", -1.2, 0.3)
		"koin":  # hujan koin emas dari langit
			for i in 60:
				var disc := CylinderMesh.new()
				disc.top_radius = 0.28
				disc.bottom_radius = 0.28
				disc.height = 0.08
				var coin: MeshInstance3D = w._mesh(disc, Color("fbbf24"), 1.2)
				coin.rotation = Vector3(PI / 2, randf() * TAU, 0)
				var at := me + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
				var tw := _spawn(w, coin, Vector3(at.x, randf_range(6.0, 11.0), at.y), 1.5)
				tw.tween_property(coin, "position:y", 0.2, randf_range(0.5, 0.9)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.parallel().tween_property(coin, "rotation:z", 8.0, 0.9)
		"auman":  # gelombang suara bertubi-tubi dan hati yang naik
			for i in 4:
				w.get_tree().create_timer(i * 0.13).timeout.connect(func(): w.ring(me, radius * (0.5 + i * 0.2), color))
			for i in 8:
				var heart := Label3D.new()
				heart.text = "♥"
				heart.font_size = 72
				heart.outline_size = 12
				heart.modulate = Color("fb7185")
				heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				var at := me + Vector2.from_angle(i * TAU / 8.0) * 1.4
				var tw := _spawn(w, heart, Vector3(at.x, 0.5, at.y), 1.2)
				tw.tween_property(heart, "position:y", 3.5, 1.1).set_delay(i * 0.04)
		"isap":  # darah tersedot dari musuh ke pemain
			var sources: Array = foes if foes.size() else range(8).map(func(i): return me + Vector2.from_angle(i * TAU / 8.0) * radius)
			for from in sources:
				for i in 6:
					var drop := bolt(w, false, Color("f43f5e"))
					var tw := _spawn(w, drop, Vector3(from.x, 1.2, from.y), 1.2)
					tw.tween_property(drop, "position", here + Vector3(0, 1.3, 0), 0.5).set_delay(i * 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
					tw.tween_callback(drop.hide)
		"arwah":  # arwah berputar mengelilingi kubah pelindung
			var orbit := Node3D.new()
			for i in 6:
				var ghost := Node3D.new()
				ghost.add_child(w._ball(0.3, Color(0.85, 0.97, 1.0, 0.75), 2.0))
				for side in [-1.0, 1.0]:
					var eye: MeshInstance3D = w._ball(0.06, Color("0f172a"))
					eye.position = Vector3(side * 0.1, 0.06, 0.27)
					ghost.add_child(eye)
				ghost.add_child(_trail(color, 14, 0.12))
				ghost.position = Vector3(sin(i * TAU / 6) * 2.4, 1.2 + sin(i) * 0.4, cos(i * TAU / 6) * 2.4)
				ghost.rotation.y = i * TAU / 6
				orbit.add_child(ghost)
			var tw := _spawn(w, orbit, here, 1.8)
			tw.tween_property(orbit, "rotation:y", TAU * 2.0, 1.8)
		"gempa", "seismik":  # batu menyembul berlapis dari dalam ke luar
			for ring_i in 4:
				for i in 6 + ring_i * 4:
					var at := me + Vector2.from_angle(i * TAU / (6 + ring_i * 4)) * (1.6 + ring_i * radius / 4.5)
					var rock := _prism(w, 0.55, 1.5, Color("a8a29e") if i % 2 else Color("78716c"), 0.0)
					var tw := _spawn(w, rock, Vector3(at.x, -1.0, at.y), 1.4)
					tw.tween_property(rock, "position:y", 0.6, 0.12).set_delay(ring_i * 0.12)
					tw.tween_interval(0.5)
					tw.tween_property(rock, "position:y", -1.0, 0.35)
					w.get_tree().create_timer(ring_i * 0.12).timeout.connect(func(): w.burst(at, Color("d6d3d1"), 6, 0.2))
			w.shake = 1.2
		_:  # putaran senjata: bilah cahaya berputar menyapu sekitar
			var wheel := Node3D.new()
			for i in 3:
				for j in 9:
					var box := BoxMesh.new()
					box.size = Vector3(0.5, 0.06, 1.0 - j * 0.09)
					var blade: MeshInstance3D = w._mesh(box, Color(color.lightened(0.3), 1.0 - j * 0.1), 2.5)
					var a := i * TAU / 3 - j * 0.14
					blade.position = Vector3(sin(a), 0, cos(a)) * radius * 0.6
					blade.rotation.y = a + PI / 2
					wheel.add_child(blade)
			var tw := _spawn(w, wheel, here + Vector3(0, 1.1, 0), 0.75)
			tw.tween_property(wheel, "rotation:y", TAU * 2.5, 0.75)
