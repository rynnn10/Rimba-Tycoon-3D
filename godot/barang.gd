# Update terakhir: Kamis, 17/12/2026 13:23 WIB
# Bentuk 3D tiap item: siluetnya beda, bukan cuma warnanya. Model CC0 KayKit, sisanya dirakit.
extends RefCounted


static func _mat(color: Color, glow := 0.25, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.4
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func _put(root: Node3D, mesh: PrimitiveMesh, color: Color, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	mesh.material = _mat(color)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = at
	n.rotation = turn
	n.scale = size
	root.add_child(n)
	return n


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _rod(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	return c


# Kotak pembatas seluruh mesh, relatif terhadap `node`.
static func bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for part in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		var at := Transform3D.IDENTITY
		var walk: Node = part
		while walk != node:
			at = walk.transform * at
			walk = walk.get_parent()
		var piece: AABB = at * part.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	return box


# Bungkus benda: sisi terpanjang = `size`, titik tengahnya di nol.
static func fit(node: Node3D, size: float) -> Node3D:
	var box := bounds(node)
	var holder := Node3D.new()
	holder.add_child(node)
	var k := size / maxf(box.get_longest_axis_size(), 0.01)
	node.scale *= k
	node.position -= box.get_center() * k
	return holder


static func _asset(file: String, size: float) -> Node3D:
	return fit(load("res://assets/items/" + file).instantiate(), size)


static var _coin_mat: StandardMaterial3D


# Koin emas HD: dua muka bergambar bintang (koin_hd.png, 512 px, bermipmap) dan tepi emas berkilap.
static func coin(size := 0.7) -> Node3D:
	if _coin_mat == null:
		var image: Image = load("res://assets/items/koin_hd.png").get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		var tex := ImageTexture.create_from_image(image)
		_coin_mat = StandardMaterial3D.new()
		_coin_mat.albedo_texture = tex
		_coin_mat.emission_enabled = true
		_coin_mat.emission_texture = tex
		_coin_mat.emission_energy_multiplier = 0.35
		_coin_mat.metallic = 0.5
		_coin_mat.roughness = 0.35
		_coin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_coin_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_coin_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var holder := Node3D.new()
	var edge := CylinderMesh.new()
	edge.top_radius = 0.5
	edge.bottom_radius = 0.5
	edge.height = 0.09
	edge.radial_segments = 48
	edge.cap_top = false
	edge.cap_bottom = false
	var rim := MeshInstance3D.new()
	rim.mesh = edge
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("e8a91c")
	gold.metallic = 0.9
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color("b45309")
	gold.emission_energy_multiplier = 0.25
	rim.material_override = gold
	rim.rotation.x = PI / 2
	holder.add_child(rim)
	for side in [1.0, -1.0]:
		var face := MeshInstance3D.new()
		face.mesh = QuadMesh.new()
		face.material_override = _coin_mat
		face.position.z = side * 0.046
		face.rotation.y = 0.0 if side > 0.0 else PI
		holder.add_child(face)
	return fit(holder, size)


# Item di arena, di toko, dan di panduan. Senjata emas dibuat oleh pemanggil.
static func make(type: String) -> Node3D:
	match type:  # model jadi: langsung dikembalikan
		"perisai":
			return _asset("shield_round_color.gltf", 1.1)
		"obat":
			return _asset("bottle_A_labeled_green.glb", 1.1)
		"ganda":
			return _asset("coin_stack_medium.glb", 1.0)
		"koin":
			return coin()
	var root := Node3D.new()  # sisanya dirakit
	match type:
		"hati":
			var red := Color("fb3b5c")
			_put(root, _ball(0.3), red, Vector3(-0.22, 0.2, 0))
			_put(root, _ball(0.3), red, Vector3(0.22, 0.2, 0))
			_put(root, _rod(0.02, 0.6, 0.47), red, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 1, 0.62))
		"bom":
			_put(root, _ball(0.42), Color("1f2937"))
			_put(root, _rod(0.14, 0.2), Color("9ca3af"), Vector3(0, 0.46, 0))
			_put(root, _rod(0.035, 0.28), Color("d6a25c"), Vector3(0.08, 0.66, 0), Vector3(0, 0, -0.6))
			_put(root, _ball(0.11), Color("fbbf24"), Vector3(0.17, 0.79, 0))
		"jam":
			var up := Vector3(PI / 2, 0, 0)
			_put(root, _rod(0.5, 0.16), Color("22c55e"), Vector3.ZERO, up)
			_put(root, _rod(0.4, 0.2), Color("f8fafc"), Vector3.ZERO, up)
			for z in [0.12, -0.12]:
				_put(root, _box(0.07, 0.3, 0.02), Color("111827"), Vector3(0, 0.13, z))
				_put(root, _box(0.22, 0.07, 0.02), Color("111827"), Vector3(0.09, 0, z))
			for side in [-1.0, 1.0]:
				_put(root, _ball(0.15), Color("facc15"), Vector3(side * 0.32, 0.5, 0))
				_put(root, _rod(0.05, 0.2), Color("facc15"), Vector3(side * 0.3, -0.5, 0), Vector3(0, 0, side * 0.5))
		"magnet":
			var red := Color("ef4444")
			for side in [-1.0, 1.0]:
				_put(root, _box(0.24, 0.5, 0.24), red, Vector3(side * 0.3, 0.1, 0))
				_put(root, _box(0.25, 0.22, 0.25), Color("e5e7eb"), Vector3(side * 0.3, 0.46, 0))
			for i in 7:  # lengkung bawah huruf U
				var a := PI + PI * i / 6.0
				_put(root, _box(0.2, 0.24, 0.24), red, Vector3(cos(a) * 0.3, -0.15 + sin(a) * 0.3, 0), Vector3(0, 0, a + PI / 2))
		"beku":
			var ice := Color("a5f3fc")
			for i in 3:
				var a := PI * i / 3.0
				_put(root, _box(1.1, 0.1, 0.1), ice, Vector3.ZERO, Vector3(0, 0, a))
				for side in [-1.0, 1.0]:
					var tip: Vector3 = Vector3(cos(a), sin(a), 0) * 0.36 * side
					for fork in [-0.8, 0.8]:
						_put(root, _box(0.24, 0.07, 0.07), ice, tip, Vector3(0, 0, a + fork + (0.0 if side > 0 else PI)))
		"sepatu":
			var blue := Color("38bdf8")
			_put(root, _box(0.34, 0.55, 0.36), blue, Vector3(-0.12, 0.14, 0))
			_put(root, _box(0.72, 0.28, 0.38), blue, Vector3(0.07, -0.22, 0))
			_put(root, _ball(0.19), blue, Vector3(0.42, -0.22, 0))
			_put(root, _box(0.86, 0.09, 0.42), Color("1e3a8a"), Vector3(0.12, -0.4, 0))
			_put(root, _box(0.4, 0.1, 0.4), Color("f8fafc"), Vector3(-0.12, 0.43, 0))
			for i in 3:  # sayap kecil
				_put(root, _box(0.34 - i * 0.07, 0.07, 0.05), Color("f8fafc"), Vector3(-0.42 + i * 0.03, 0.22 - i * 0.11, 0.2), Vector3(0, 0, -0.5))
		_:  # tenaga emas: bola bersinar berduri
			var gold := Color("ffd166")
			_put(root, _ball(0.3), gold)
			for dir: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var spike := _put(root, _rod(0.13, 0.36, 0.0), gold, dir * 0.44)
				if absf(dir.y) < 0.5:
					spike.rotation = Vector3(dir.z * PI / 2, 0, -dir.x * PI / 2)
				elif dir.y < 0:
					spike.rotation.x = PI
	return root
