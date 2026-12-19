extends Node
# Pembuat ikon aplikasi dari model game sendiri.
#   godot --path . alat/ikon.tscn -- <folder-keluaran>
# Hasil: ikon_A.png, ikon_B.png, ikon_C.png (1024) dan lembar.png (512, 192, 96, 48, dan potongan bulat).

const W := 1024

var World = load("res://world.gd")
var Barang = load("res://barang.gd")


class Backdrop extends Control:
	var kind := "A"

	func _draw() -> void:
		var top := Color("065f46") if kind != "B" else Color("14532d")
		var low := Color("fbbf24") if kind != "B" else Color("052e16")
		draw_polygon([Vector2.ZERO, Vector2(1024, 0), Vector2(1024, 1024), Vector2(0, 1024)], [top, top, low, low])
		if kind == "C":  # sisi kanan gelap ungu-merah
			draw_polygon([Vector2(620, 0), Vector2(1024, 0), Vector2(1024, 1024), Vector2(400, 1024)], [Color("2e1065"), Color("2e1065"), Color("7f1d1d"), Color("7f1d1d")])
			draw_line(Vector2(620, 0), Vector2(400, 1024), Color("fde047"), 14.0, true)
		for i in 26:  # pancaran lembut di belakang kepala
			draw_circle(Vector2(512 if kind != "C" else 330, 430), 520.0 - i * 18.0, Color(1.0, 0.93, 0.6, 0.022))
		for row in [[760.0, 0.35, 9], [900.0, 0.6, 7]]:  # siluet cemara
			for i in row[2]:
				var x: float = i * 1024.0 / (row[2] - 1) + (37 if i % 2 else -23)
				var h: float = 250.0 + (i * 53 % 110)
				for tier in 3:
					var y: float = row[0] - tier * h * 0.24
					draw_colored_polygon([Vector2(x - 105 + tier * 24, y), Vector2(x, y - h * 0.5), Vector2(x + 105 - tier * 24, y)], Color(0.01, 0.16, 0.11, row[1]))
				draw_rect(Rect2(x - 14, row[0], 28, 1024 - row[0]), Color(0.01, 0.16, 0.11, row[1]))


class Shield extends Control:
	func _draw() -> void:
		var shape := PackedVector2Array([Vector2(512, 150), Vector2(830, 250), Vector2(800, 620), Vector2(512, 870), Vector2(224, 620), Vector2(194, 250)])
		draw_colored_polygon(shape, Color("f59e0b"))
		var inner := PackedVector2Array()
		for p in shape:
			inner.append((p - Vector2(512, 500)) * 0.89 + Vector2(512, 500))
		draw_colored_polygon(inner, Color("7c4a24"))
		var core := PackedVector2Array()
		for p in shape:
			core.append((p - Vector2(512, 500)) * 0.76 + Vector2(512, 500))
		draw_colored_polygon(core, Color("fde68a"))
		shape.append(shape[0])
		draw_polyline(shape, Color("3b1d0f"), 16.0, true)


# Garis tepi gelap tipis + pendar kuning hangat di luar siluet.
func _outline(node: CanvasItem) -> void:
	var code := Shader.new()
	code.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near = 0.0;
	float far = 0.0;
	for (int i = 0; i < 24; i++) {
		float a = float(i) * 0.261799;
		near = max(near, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * 0.012).a);
		far = max(far, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * 0.026).a);
	}
	vec4 back = mix(vec4(1.0, 0.85, 0.35, far * 0.75), vec4(0.14, 0.07, 0.03, 1.0), near);
	COLOR = mix(back, vec4(c.rgb, 1.0), c.a);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	node.material = mat


# Model 3D di atas latar tembus pandang, dipotret kamera sendiri.
func _shot(models: Array, eye: Vector3, at: Vector3, fov := 34.0) -> TextureRect:
	var view := SubViewport.new()
	view.size = Vector2i(W, W)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff1d6")
	env.environment.ambient_light_energy = 0.75
	view.add_child(env)
	for light in [[Vector3(-30, 35, 0), Color("fff0c8"), 1.1], [Vector3(-15, -140, 0), Color("ffd257"), 1.4]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		view.add_child(sun)
	for model in models:
		view.add_child(model)
	var camera := Camera3D.new()
	camera.fov = fov
	view.add_child(camera)
	camera.look_at_from_position(eye, at)
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	picture.size = Vector2(W, W)
	_outline(picture)
	return picture


func _hero(anim_name: String, at_time: float, turn: float) -> Node3D:
	var hero: Node3D = World.build_hero(0, 0)
	hero.rotation.y = turn
	for hand in hero.find_children("*", "BoneAttachment3D", true, false):
		if "hand" in hand.bone_name.to_lower():
			hand.visible = false  # kapak ikon dipasang terpisah supaya jelas
	var shadow := hero.find_child("bayangan", true, false)
	if shadow:
		shadow.visible = false
	var players := hero.find_children("*", "AnimationPlayer", true, false)
	var anim: AnimationPlayer = players[0]
	var play := func():
		anim.play(anim_name if anim.has_animation(anim_name) else anim.get_animation_list()[0])
		anim.seek(at_time, true)
		anim.pause()
	play.call_deferred()
	return hero


# Kapak besar berbilah perak bergagang cokelat; `lean` miring, `flip` membalik bilahnya.
func _axe(length: float, at: Vector3, lean: float, flip := false) -> Node3D:
	var axe: Node3D = load("res://assets/%s" % load("res://data.gd").WEAPONS[0].model).instantiate()
	var around: AABB = Barang.bounds(axe)
	var pivot := Node3D.new()
	pivot.add_child(axe)
	axe.position = -around.get_center()
	pivot.scale = Vector3.ONE * (length / around.get_longest_axis_size())
	pivot.rotation = Vector3(0, PI if flip else 0.0, lean)
	pivot.position = at
	return pivot


func _coin(at: Vector2, size: float) -> TextureRect:
	var coin := TextureRect.new()
	coin.texture = load("res://assets/items/koin_hd.png")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.size = Vector2(size, size)
	coin.position = at
	return coin


func _compose(kind: String) -> Image:
	var page := SubViewport.new()
	page.size = Vector2i(W, W)
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(page)
	var sky := Backdrop.new()
	sky.kind = kind
	sky.size = Vector2(W, W)
	page.add_child(sky)
	match kind:
		"A":
			page.add_child(_shot([_hero("Idle", 0.2, 0.12)], Vector3(-0.12, 1.85, 4.4), Vector3(-0.12, 1.6, 0)))
			page.add_child(_shot([_axe(1.3, Vector3(-0.86, 1.2, 0.7), 0.3, true)], Vector3(0, 1.62, 3.9), Vector3(0, 1.62, 0)))
			page.add_child(_coin(Vector2(640, 640), 215))
		"B":
			page.add_child(_shot([_axe(2.9, Vector3(0, 1.0, 0), -0.72), _axe(2.9, Vector3(0, 1.0, -0.1), -0.72, true)], Vector3(0, 1.0, 6.0), Vector3(0, 1.0, 0)))
			page.add_child(Shield.new())
			var tree: Node3D = World.model("tree_oak")
			var box: AABB = Barang.bounds(tree)
			tree.scale = Vector3.ONE * (1.55 / box.size.y)
			tree.position.y = -box.position.y * tree.scale.y + 0.25
			page.add_child(_shot([tree], Vector3(0, 1.25, 4.9), Vector3(0, 1.0, 0)))
			page.add_child(_coin(Vector2(400, 690), 225))
		"C":
			var foe: Node3D = World.model("Skeleton_Warrior")
			World.tint(foe, "Skeleton_Warrior")
			foe.position = Vector3(0.72, 0, 0)
			foe.rotation.y = -0.35
			var anim: AnimationPlayer = foe.find_children("*", "AnimationPlayer", true, false)[0]
			(func():
				anim.play("Idle")
				anim.seek(0.2, true)
				anim.pause()).call_deferred()
			page.add_child(_shot([foe], Vector3(0.0, 1.9, 4.5), Vector3(0.0, 1.62, 0)))
			var hero := _hero("Idle", 0.2, 0.35)
			hero.position.x = -0.72
			page.add_child(_shot([hero], Vector3(0.0, 1.9, 4.5), Vector3(0.0, 1.62, 0)))
			page.add_child(_shot([_axe(0.85, Vector3(-0.08, 0.95, 0.8), -0.6)], Vector3(0, 1.62, 4.5), Vector3(0, 1.62, 0)))
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := page.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _ready() -> void:
	get_tree().create_timer(50.0).timeout.connect(get_tree().quit.bind(1))
	var out: String = OS.get_cmdline_user_args()[0]
	var sheet := Image.create(1400, 3 * 540, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("1f2937"))
	var row := 0
	for kind in ["A", "B", "C"]:
		var image := await _compose(kind)
		image.save_png("%s/ikon_%s.png" % [out, kind])
		var x := 14
		for size in [512, 192, 96, 48]:
			var small: Image = image.duplicate()
			small.resize(size, size, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(small, Rect2i(0, 0, size, size), Vector2i(x, row * 540 + 14))
			x += size + 24
		# potongan bulat seperti di layar utama Android (108 dp dengan 72 dp terlihat)
		for size in [288, 96]:
			var round: Image = image.duplicate()
			round.resize(size, size, Image.INTERPOLATE_LANCZOS)
			for px in size:
				for py in size:
					if Vector2(px - size / 2.0, py - size / 2.0).length() > size * 0.42:
						round.set_pixel(px, py, Color(0, 0, 0, 0))
			sheet.blend_rect(round, Rect2i(0, 0, size, size), Vector2i(560 if size == 288 else 880, row * 540 + 234))
		row += 1
	sheet.save_png("%s/lembar.png" % out)
	print("ikon selesai")
	get_tree().quit()
