# Update terakhir: Minggu, 20/12/2026 16:41 WIB
# Bentuk 3D tiap item: siluetnya beda, bukan cuma warnanya. Model CC0 KayKit, sisanya dirakit.
extends RefCounted


# ---------- senjata musuh ----------
# Dirakit sendiri: gelap, bergerigi, berkarat. Pegangan di titik nol, bilah ke arah +Y.
const FOE_ARMS := {"kroco": "pedang_gerigi", "pencuri": "belati_kait", "pendekar": "kapak_tanduk", "penyihir": "tongkat_retak", "tameng": "pedang_gerigi", "dukun": "tongkat_retak", "bos": "kapak_duri"}
const IRON := Color("3f3f46")  # besi gelap kusam
const RUST := Color("7c4a24")  # baja berkarat
const BONE := Color("cfc4a4")  # tulang kotor
const BLOOD := Color("7f1d1d")  # aksen merah tua
const HEX := Color("7e22ce")  # ungu gelap


static func foe_weapon(kind: String) -> Node3D:
	var root := Node3D.new()
	var trim := []  # bahan yang menyala saat musuh memberi aba-aba
	var put := func(mesh: PrimitiveMesh, color: Color, at: Vector3, turn := Vector3.ZERO, glow := 0.0):
		var mat := _mat(color, glow, 0.35 if color in [IRON, RUST] else 0.0)
		mat.roughness = 0.75
		mesh.material = mat
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = at
		node.rotation_degrees = turn
		root.add_child(node)
		if color in [BLOOD, HEX]:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 0.35
			trim.append(mat)
	var box := func(w: float, h: float, d: float) -> PrimitiveMesh:
		var m := BoxMesh.new()
		m.size = Vector3(w, h, d)
		return m
	var spike := func(r: float, h: float) -> PrimitiveMesh:
		var m := CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = r
		m.height = h
		m.radial_segments = 4
		return m
	var rod := func(r: float, h: float) -> PrimitiveMesh:
		var m := CylinderMesh.new()
		m.top_radius = r
		m.bottom_radius = r * 1.15
		m.height = h
		m.radial_segments = 6
		return m
	match str(FOE_ARMS.get(kind, "")):
		"pedang_gerigi":
			put.call(rod.call(0.05, 0.34), BONE, Vector3(0, -0.02, 0))
			put.call(box.call(0.36, 0.08, 0.1), BONE, Vector3(0, 0.18, 0))
			put.call(box.call(0.15, 0.82, 0.04), IRON, Vector3(0, 0.62, 0))
			for i in 4:  # gerigi satu sisi
				put.call(spike.call(0.07, 0.17), IRON, Vector3(0.13, 0.34 + i * 0.19, 0), Vector3(0, 0, -62))
			put.call(spike.call(0.1, 0.28), BLOOD, Vector3(0, 1.17, 0))
		"belati_kait":
			put.call(rod.call(0.045, 0.24), BONE, Vector3(0, -0.02, 0))
			put.call(box.call(0.2, 0.05, 0.08), RUST, Vector3(0, 0.12, 0))
			put.call(box.call(0.13, 0.3, 0.04), RUST, Vector3(0, 0.29, 0))
			put.call(box.call(0.11, 0.24, 0.035), RUST, Vector3(0.07, 0.5, 0), Vector3(0, 0, -34))
			put.call(spike.call(0.075, 0.22), BLOOD, Vector3(0.2, 0.63, 0), Vector3(0, 0, -68))
			put.call(spike.call(0.05, 0.14), RUST, Vector3(-0.1, 0.34, 0), Vector3(0, 0, 118))
		"kapak_tanduk":
			put.call(rod.call(0.055, 1.15), Color("3f2a1a"), Vector3(0, 0.4, 0))
			put.call(box.call(0.56, 0.3, 0.08), RUST, Vector3(0.1, 0.86, 0))
			put.call(box.call(0.07, 0.46, 0.06), IRON, Vector3(0.4, 0.86, 0))
			for side in [-1.0, 1.0]:
				put.call(spike.call(0.09, 0.34), BONE, Vector3(0.36, 0.86 + side * 0.3, 0), Vector3(0, 0, 0 if side > 0 else 180))
			put.call(spike.call(0.1, 0.34), BLOOD, Vector3(-0.3, 0.86, 0), Vector3(0, 0, 90))
			put.call(spike.call(0.07, 0.24), IRON, Vector3(0, 1.12, 0))
		"tongkat_retak":
			put.call(rod.call(0.05, 0.62), Color("2e1f14"), Vector3(0, 0.1, 0))
			put.call(rod.call(0.045, 0.5), Color("2e1f14"), Vector3(0.07, 0.62, 0), Vector3(0, 0, -17))
			put.call(rod.call(0.035, 0.36), Color("2e1f14"), Vector3(0.05, 0.98, 0), Vector3(0, 0, 24))
			for piece in [[Vector3(-0.07, 1.27, 0), 0.11, 0.34, -14.0], [Vector3(0.11, 1.22, 0.04), 0.075, 0.24, 30.0]]:  # kristal terbelah
				put.call(spike.call(piece[1], piece[2]), HEX, piece[0], Vector3(0, 0, piece[3]))
				put.call(spike.call(piece[1], piece[2] * 0.6), HEX, piece[0] - Vector3(0, piece[2] * 0.75, 0), Vector3(0, 0, piece[3] + 180.0))
			put.call(spike.call(0.04, 0.16), BLOOD, Vector3(-0.14, 0.95, 0), Vector3(0, 0, 70))
		"kapak_duri":
			put.call(rod.call(0.07, 1.4), Color("27201c"), Vector3(0, 0.5, 0))
			for side in [-1.0, 1.0]:
				put.call(box.call(0.42, 0.46, 0.09), IRON, Vector3(side * 0.27, 1.08, 0))
				put.call(box.call(0.07, 0.6, 0.07), BLOOD, Vector3(side * 0.5, 1.08, 0))
				for k in [-1.0, 0.0, 1.0]:
					put.call(spike.call(0.08, 0.26), IRON, Vector3(side * 0.64, 1.08 + k * 0.23, 0), Vector3(0, 0, -90.0 * side))
			put.call(spike.call(0.1, 0.4), BLOOD, Vector3(0, 1.5, 0))
	root.set_meta("trim", trim)
	return root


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


# Emas batangan dan gugus kristal bersisi tajam: tiap bidang menangkap cahaya sendiri (bukan warna rata).
static func ore(kind: String) -> Node3D:
	var root := Node3D.new()
	if kind == "gold":
		var shades := [Color("f59e0b"), Color("fbbf24"), Color("fde047")]
		var spots := [Vector3(-0.42, 0, 0), Vector3(0.42, 0, 0.08), Vector3(0, 0.34, 0.04)]
		for i in 3:
			_facet(root, _rod(0.5, 0.34, 0.34), 4, shades[i], spots[i], Vector3(0, PI / 4, 0), Vector3(1.15, 1.0, 0.7))
	else:
		var shades := [Color("22d3ee"), Color("0891b2"), Color("67e8f9"), Color("0e7490")]
		var parts := [[Vector3(0, 0, 0), 0.0, 1.0], [Vector3(-0.34, -0.1, 0.06), 0.45, 0.68], [Vector3(0.36, -0.12, 0.02), -0.5, 0.74], [Vector3(0.08, -0.2, 0.28), -0.15, 0.5]]
		for i in parts.size():
			var turn := Vector3(0, 0, parts[i][1])
			var up := Basis.from_euler(turn) * Vector3.UP
			var k: float = parts[i][2]
			_facet(root, _rod(0.2 * k, 0.7 * k), 6, shades[i], parts[i][0] + up * 0.3 * k, turn)
			_facet(root, _rod(0.2 * k, 0.3 * k, 0.0), 6, shades[(i + 2) % 4], parts[i][0] + up * 0.8 * k, turn)
	return root


# Silinder bersegi sedikit dengan normal per bidang (tidak dihaluskan).
static func _facet(root: Node3D, shape: CylinderMesh, sides: int, color: Color, at: Vector3, turn := Vector3.ZERO, size := Vector3.ONE) -> void:
	shape.radial_segments = sides
	shape.rings = 0
	var st := SurfaceTool.new()
	st.create_from(shape, 0)
	st.deindex()
	st.set_smooth_group(-1)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := _mat(color, 0.25, 0.45)
	mat.roughness = 0.3
	node.material_override = mat
	node.position = at
	node.rotation = turn
	node.scale = size
	root.add_child(node)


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
