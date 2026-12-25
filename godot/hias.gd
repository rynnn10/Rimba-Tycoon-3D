# Update terakhir: Jumat, 25/12/2026 18:39 WIB
# Gambar 2D buatan sendiri: hiasan tombol, animasi menunggu, dan peta kecil.
extends RefCounted

const GOLD := Color("ffd166")
const BRONZE := Color("8a5a1b")
const INK := Color("101a3a")


# Satu gambar kecil untuk semua bentuk HUD: lingkaran, cincin, garis, dan segitiga jadi satu kelompok gambar
# (draw call), bukan satu per bentuk seperti draw_circle / draw_arc / draw_colored_polygon.
static var _atlas: ImageTexture


static func atlas() -> ImageTexture:
	if not _atlas:
		var img := Image.create(128, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(32.0 - Vector2(x + 0.5 - 32.0, y + 0.5 - 32.0).length(), 0.0, 1.0)))
		img.fill_rect(Rect2i(72, 8, 48, 48), Color.WHITE)
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


static func dot(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect_region(atlas(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), Rect2(0, 0, 64, 64), color)


static func tri(on: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for i in points.size():
		colors.append(color)
		uvs.append(Vector2(0.75, 0.5))
	on.draw_primitive(points, colors, uvs, atlas())


# Pita bertepi halus dari a-b (tepi luar) ke c-d (tepi dalam).
static func _strip(on: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	on.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([color, color, color, color]),
		PackedVector2Array([Vector2(0.0, 0.5), Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5)]), atlas())


static func stroke(on: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var side := (b - a).normalized().orthogonal() * (width / 2.0 + 0.5)
	_strip(on, a + side, b + side, b - side, a - side, color)


static func arc(on: CanvasItem, c: Vector2, radius: float, from: float, to: float, segments: int, color: Color, width: float) -> void:
	var half := width / 2.0 + 0.5
	for i in segments:
		var a := Vector2.from_angle(lerpf(from, to, float(i) / segments))
		var b := Vector2.from_angle(lerpf(from, to, float(i + 1) / segments))
		_strip(on, c + a * (radius + half), c + b * (radius + half), c + b * (radius - half), c + a * (radius - half), color)


static func _diamond(on: CanvasItem, at: Vector2, r: float, fill := GOLD) -> void:
	var pts := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	tri(on, pts, fill)
	for i in 4:
		stroke(on, pts[i], pts[(i + 1) % 4], BRONZE, 2.0)


# Papan kayu berpaku untuk menu utama.
static func wood(radius := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("8b5a2b")
	s.border_color = Color("4a2c12")
	s.set_border_width_all(5)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.set_content_margin_all(12)
	return s


# Lencana merah di sudut tombol.
# Perayaan singkat di tengah layar: kartu membal masuk, percikan warna, lalu memudar. Untuk hasil tindakan penting.
static func celebrate(m, text: String, color := GOLD) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	m.add_child(layer)
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	var card := PanelContainer.new()
	var style := wood(24)
	style.border_color = color
	style.set_border_width_all(5)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(card)
	var words := Label.new()
	words.text = text
	words.add_theme_font_size_override("font_size", 28)
	words.add_theme_color_override("font_color", color.lightened(0.55))
	words.add_theme_color_override("font_outline_color", Color("101a3a"))
	words.add_theme_constant_override("outline_size", 8)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(words)
	card.resized.connect(func(): card.pivot_offset = card.size / 2)
	card.scale = Vector2(0.2, 0.2)
	var burst := CPUParticles2D.new()
	burst.position = m.get_viewport().get_visible_rect().size / 2
	burst.amount = 42
	burst.lifetime = 1.2
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.spread = 180.0
	burst.initial_velocity_min = 220.0
	burst.initial_velocity_max = 520.0
	burst.gravity = Vector2(0, 520)
	burst.scale_amount_min = 5.0
	burst.scale_amount_max = 11.0
	burst.angular_velocity_min = -360.0
	burst.angular_velocity_max = 360.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([color.lightened(0.3), color, Color(color, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	burst.color_ramp = fade
	layer.add_child(burst)
	burst.emitting = true
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(card, "scale", Vector2(1.15, 1.15), 0.3)
	tw.parallel().tween_property(card, "modulate:a", 0.0, 0.3)
	tw.tween_callback(layer.queue_free)


static func badge(on: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var red := StyleBoxFlat.new()
	red.bg_color = Color("ef4444")
	red.border_color = Color.WHITE
	red.set_border_width_all(2)
	red.set_corner_radius_all(16)
	l.add_theme_stylebox_override("normal", red)
	l.add_theme_font_size_override("font_size", 18)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.position = Vector2(-22, -10)
	l.size = Vector2(32, 32)
	l.visible = text != "" and text != "0"
	on.add_child(l)
	return l


# Ikon berwarna (assets/ui): koin, kayu, batu bara, emas, kristal, tas, musuh, dan menu.
static var _art := {}  # disimpan: gambar yang dipakai _draw tidak boleh ikut dibuang


static func art(name: String) -> Texture2D:
	if not _art.has(name):
		_art[name] = load("res://assets/ui/%s.png" % name)
	return _art[name]


static func icon(key: String, size := 28.0) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = art(key)
	pic.custom_minimum_size = Vector2(size, size)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if key == "coal":  # batu bara gelap: diberi alas terang supaya terbaca di latar biru tua
		var glow := Control.new()
		glow.name = "Alas"
		glow.show_behind_parent = true
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		glow.draw.connect(func():
			var r := minf(glow.size.x, glow.size.y) * 0.5
			glow.draw_circle(glow.size / 2, r, Color(0.8, 0.85, 1.0, 0.28))
			glow.draw_circle(glow.size / 2, r * 0.78, Color(0.9, 0.93, 1.0, 0.4)))
		pic.add_child(glow)
	return pic


# Pil kecil [ikon] teks.
static func chip(key: String, text: String, color := Color("f8fafc"), size := 16) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.06, 0.18, 0.75)
	back.set_corner_radius_all(14)
	back.content_margin_left = 6
	back.content_margin_right = 10
	pill.add_theme_stylebox_override("panel", back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	row.add_child(icon(key, size + 10))
	var words := Label.new()
	words.text = text
	words.add_theme_font_size_override("font_size", size)
	words.add_theme_color_override("font_color", color)
	row.add_child(words)
	return pill


static func chips(items: Array) -> HFlowContainer:  # [[ikon, teks, warna opsional]]
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item in items:
		flow.add_child(chip(item[0], item[1], item[2] if item.size() > 2 else Color("f8fafc")))
	return flow


# Biaya atau hadiah berikon. Dengan profil: hijau bila cukup, jingga "kurang N" bila tidak.
static func costs(cost: Dictionary, p := {}) -> HFlowContainer:
	if p.is_empty():
		return chips(cost.keys().map(func(k): return [k, str(cost[k])]))
	return chips(Meta.cost_state(p, cost).map(func(c): return [c.key, str(c.need) if c.ok else "%d (kurang %d)" % [c.need, c.short], Color("bbf7d0") if c.ok else Color("fdba74")]))


# Saklar terang: hijau = nyala (tombol di kanan), abu = mati (di kiri). Digambar di atas CheckButton.
class Switch extends Control:
	var on := false
	var knob := 0.0

	func _init(start: bool) -> void:
		on = start
		knob = 1.0 if start else 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(64, 32)

	func flip(value: bool) -> void:
		on = value
		var tw := create_tween()
		tw.tween_method(func(v: float):
			knob = v
			queue_redraw(), knob, 1.0 if value else 0.0, 0.12)

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(16)
		box.bg_color = Color("374151").lerp(Color("10b981"), knob)
		box.border_color = Color("6b7280").lerp(Color("bbf7d0"), knob)
		box.set_border_width_all(2)
		draw_style_box(box, Rect2(0, 0, 64, 32))
		var at := Vector2(16.0 + 32.0 * knob, 16)
		draw_circle(at + Vector2(0, 2), 12.0, Color(0, 0, 0, 0.35))
		draw_circle(at, 12.0, Color("d1d5db").lerp(Color.WHITE, knob))


# Panah kecil di bawah daftar selama masih ada isi di bawahnya.
static func more_below(scroll: ScrollContainer) -> void:
	var cue := Control.new()
	cue.name = "Lanjut"
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue.visible = false
	cue.draw.connect(func():
		var c := Vector2(cue.size.x - 20, cue.size.y - 14)  # di tepi kanan supaya tidak menutupi tulisan
		cue.draw_circle(c, 13.0, Color(0.05, 0.07, 0.2, 0.85))
		cue.draw_polyline([c + Vector2(-7, -3), c + Vector2(0, 4), c + Vector2(7, -3)], Color("fde047"), 3.0, true))
	scroll.add_child(cue, false, Node.INTERNAL_MODE_BACK)
	var timer := Timer.new()
	timer.wait_time = 0.3
	timer.autostart = true
	timer.timeout.connect(func():
		var bar := scroll.get_v_scroll_bar()
		cue.visible = bar.max_value - bar.page - bar.value > 8.0
		if cue.visible:
			cue.top_level = true
			cue.global_position = scroll.global_position
			cue.size = scroll.size
			cue.queue_redraw())
	cue.add_child(timer)


# Bingkai emas berdenyut sekitar 1,8 detik di sekeliling kartu tujuan.
static func spotlight(card: Control) -> void:
	var frame := Panel.new()
	frame.name = "Sorot"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(1.0, 0.85, 0.3, 0.14)
	edge.border_color = Color("fde047")
	edge.set_border_width_all(5)
	edge.set_corner_radius_all(16)
	edge.shadow_color = Color(1.0, 0.8, 0.2, 0.55)
	edge.shadow_size = 10
	frame.add_theme_stylebox_override("panel", edge)
	card.add_child(frame)
	var tw := frame.create_tween()
	for i in 3:
		tw.tween_property(frame, "modulate:a", 0.35, 0.3)
		tw.tween_property(frame, "modulate:a", 1.0, 0.3)
	tw.tween_callback(frame.queue_free)


# ---------- animasi popup (satu untuk semua) ----------

static var instant := false  # tangkapan layar dan tes: langsung ke keadaan akhir


static func enter(overlay: Control, dim: Control, panel: Control) -> void:
	overlay.set_meta("panel", panel)
	if instant:
		return
	panel.resized.connect(func(): panel.pivot_offset = panel.size / 2)
	var fade := overlay.create_tween().set_parallel()
	fade.tween_property(dim, "modulate:a", 1.0, 0.16).from(0.0)
	fade.tween_property(panel, "modulate:a", 1.0, 0.18).from(0.0)
	var grow := panel.create_tween()
	grow.tween_property(panel, "scale", Vector2.ONE * 1.03, 0.17).from(Vector2.ONE * 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	grow.tween_property(panel, "scale", Vector2.ONE, 0.08)


# Popup sudah dilepas dari logika; ini hanya memudarkannya. Ketukan ditelan supaya tidak menekan dua kali.
static func leave(overlay: Control) -> void:
	var layer := overlay.get_parent() as CanvasLayer
	if instant or not overlay.is_inside_tree() or (layer and not layer.visible):
		overlay.queue_free()
		return
	if layer:
		layer.layer = 6  # di atas popup asal yang muncul lagi
	overlay.set_meta("pergi", true)
	var stop := Control.new()
	stop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(stop)
	var tw := overlay.create_tween().set_parallel()
	tw.tween_property(overlay, "modulate:a", 0.0, 0.15)
	var panel: Control = overlay.get_meta("panel", null)
	if panel:
		panel.pivot_offset = panel.size / 2
		tw.tween_property(panel, "scale", Vector2.ONE * 0.92, 0.15)
	tw.chain().tween_callback(overlay.queue_free)


# Baris pertama daftar muncul bergantian (paling banyak 8).
static func stagger(overlay: Control) -> void:
	if instant or not is_instance_valid(overlay):
		return
	var lists := overlay.find_children("*", "ScrollContainer", true, false).filter(func(s): return s.name != &"Badan")
	if lists.is_empty() or lists[0].get_child_count() == 0:
		return
	var items: Array = lists[0].get_child(0).get_children()
	if items.size() == 1:
		items = items[0].get_children()
	var at := 0
	for item in items.slice(0, 8):
		if item is Control:
			item.modulate.a = 0.0
			var tw: Tween = item.create_tween()
			tw.tween_interval(0.08 + at * 0.025)
			tw.tween_property(item, "modulate:a", 1.0, 0.14)
			at += 1


# Tombol utama: kilau yang melintas.
static func shine(on: Control) -> void:
	var gleam := Shine.new()
	gleam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gleam.offset_left = 8
	gleam.offset_right = -8
	gleam.offset_top = 6
	gleam.offset_bottom = -8
	on.add_child(gleam)


# Sorot atas lembut pada panel popup.
static func gloss(panel: Control) -> void:
	var w := panel.size.x
	var top := PackedVector2Array([Vector2(16, 5), Vector2(w - 16, 5), Vector2(w - 16, 74), Vector2(16, 74)])
	panel.draw_polygon(top, PackedColorArray([Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))


# Memudarkan popup berlapisan sendiri (pembaruan) lalu membuangnya.
static func fade_free(layer: CanvasLayer) -> void:
	if instant:
		layer.queue_free()
		return
	var tw := layer.create_tween().set_parallel()
	for child in layer.get_children():
		if child is Control:
			tw.tween_property(child, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(layer.queue_free)


# Latar layar pembuka: langit senja, pepohonan berlapis, cahaya di belakang tokoh, kunang-kunang.
class Night extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sky := [[0.0, Color("141a46")], [0.45, Color("43306b")], [0.7, Color("b4556a")], [0.86, Color("f59e5b")], [1.0, Color("5b3a4a")]]
		for i in sky.size() - 1:
			var a: float = sky[i][0] * h
			var b: float = sky[i + 1][0] * h
			draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(w, a), Vector2(w, b), Vector2(0, b)]), PackedColorArray([sky[i][1], sky[i][1], sky[i + 1][1], sky[i + 1][1]]))
		for i in 5:  # cahaya halo
			draw_circle(Vector2(w / 2, h * 0.3), h * (0.3 - i * 0.04), Color(1.0, 0.86, 0.55, 0.035))
		for layer in [[0.74, 46.0, 66.0, Color("3a2c58")], [0.84, 70.0, 100.0, Color("22264a")], [0.95, 96.0, 140.0, Color("10172f")]]:
			var x := -20.0
			var i := 0
			while x < w + 40:
				var tall: float = layer[2] * (0.7 + 0.45 * absf(sin(i * 2.7 + layer[0] * 10.0)))
				var base: float = h * layer[0]
				draw_colored_polygon(PackedVector2Array([Vector2(x - layer[1] * 0.6, base), Vector2(x, base - tall), Vector2(x + layer[1] * 0.6, base)]), layer[3])
				x += layer[1]
				i += 1
			draw_rect(Rect2(0, h * layer[0] - 1, w, h), layer[3])
		for i in 26:  # kunang-kunang dan daun melayang
			var x := fposmod(i * 197.0 + t * (8.0 + i % 5 * 3.0), w)
			var y := h * (0.3 + 0.6 * fposmod(i * 0.173, 1.0)) + sin(t * 1.3 + i) * 14.0
			if i % 4 == 0:
				draw_circle(Vector2(x, fposmod(y + t * 22.0, h)), 3.5, Color(0.45, 0.8, 0.4, 0.5))
			else:
				var glow := 0.35 + 0.5 * absf(sin(t * 2.0 + i * 1.7))
				draw_circle(Vector2(x, y), 6.0, Color(1.0, 0.93, 0.5, glow * 0.18))
				draw_circle(Vector2(x, y), 2.2, Color(1.0, 0.95, 0.6, glow))


# Ikon jam: matahari terbit, matahari, senja, atau bulan berbintang.
class DayIcon extends Control:
	var part := "siang"

	func _draw() -> void:
		var c := size / 2
		var r := size.y * 0.24
		if part == "malam":
			draw_circle(c, r * 1.25, Color("fde68a"))
			draw_circle(c + Vector2(r * 0.6, -r * 0.4), r * 1.1, Color("2b2350"))
			for at in [Vector2(0.82, 0.2), Vector2(0.86, 0.78), Vector2(0.14, 0.16)]:
				draw_circle(size * at, 2.0, Color.WHITE)
			return
		var color := Color("fbbf24") if part == "siang" else (Color("fdba74") if part == "pagi" else Color("fb7a3c"))
		var mid := c if part == "siang" else c + Vector2(0, r * 0.7)
		for i in 8:
			var dir := Vector2.from_angle(TAU * i / 8.0)
			if part == "siang" or dir.y < 0.1:
				draw_line(mid + dir * r * 1.45, mid + dir * r * 1.95, color, 3.0, true)
		draw_circle(mid, r, color)
		if part != "siang":
			draw_rect(Rect2(0, mid.y + 1, size.x, size.y - mid.y), Color("2b2350"))
			draw_line(Vector2(3, mid.y + 1), Vector2(size.x - 3, mid.y + 1), color, 3.0, true)


# Kilau miring yang melintas pelan di atas sebuah kartu.
class Shine extends Control:
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(delta: float) -> void:
		t = fmod(t + delta, 2.4)
		queue_redraw()

	func _draw() -> void:
		var x := -80.0 + (size.x + 160.0) * t / 1.4
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 34, 0), Vector2(x - 6, size.y), Vector2(x - 40, size.y)]), Color(1, 1, 1, 0.16))


# Kerangka abu-abu berkilau selagi data diambil.
class Skeleton extends Control:
	var t := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var tone := func(x: float) -> Color: return Color(1, 1, 1, 0.1 + 0.14 * maxf(0.0, 1.0 - absf(x - fposmod(t * 0.7, 1.4)) * 4.0))
		draw_circle(Vector2(52, 52), 44.0, tone.call(0.05))
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(8)
		for i in 3:  # nama, gelar, semboyan
			box.bg_color = tone.call(0.3 + i * 0.05)
			draw_style_box(box, Rect2(112, 14 + i * 30, size.x * [0.42, 0.28, 0.55][i], 20))
		for i in 4:  # empat angka statistik
			var w := (size.x - 30.0) / 4.0
			box.bg_color = tone.call(i * 0.25)
			draw_style_box(box, Rect2(i * (w + 10.0), 110, w, 34))


# Papan nama bersayap emas (bar atas dan pesan).
static func ribbon(on: Control, wings := true) -> void:
	var w := on.size.x
	var h := on.size.y
	var cut := minf(h * 0.45, 22.0)
	var shape := PackedVector2Array([Vector2(cut, 0), Vector2(w - cut, 0), Vector2(w, h / 2), Vector2(w - cut, h), Vector2(cut, h), Vector2(0, h / 2)])
	if wings:
		for side in [-1.0, 1.0]:
			var edge := 0.0 if side < 0 else w
			for i in 3:  # bulu sayap bertingkat
				var y := h * (0.12 + i * 0.22)
				var feather := PackedVector2Array([Vector2(edge, y), Vector2(edge + side * (36.0 - i * 8.0), y - 8.0), Vector2(edge + side * (14.0 - i * 2.0), y + 9.0), Vector2(edge, y + 12.0)])
				tri(on, feather, GOLD.darkened(i * 0.14))
	tri(on, PackedVector2Array([shape[0], shape[1], shape[2], shape[5]]), Color(INK, 0.9))
	tri(on, PackedVector2Array([shape[5], shape[2], shape[3], shape[4]]), Color(INK, 0.9))
	var inner := PackedVector2Array()
	for p in shape:
		inner.append(p.lerp(Vector2(w / 2, h / 2), 0.04))
	for i in shape.size():
		stroke(on, shape[i], shape[(i + 1) % shape.size()], GOLD, 3.0)
		stroke(on, inner[i], inner[(i + 1) % inner.size()], Color(BRONZE, 0.9), 1.5)
	_diamond(on, Vector2(w / 2, 0), 7.0, Color("5eead4"))
	_diamond(on, Vector2(w / 2, h), 5.0)


# Tombol bulat berbingkai emas: warna di tengah, ikon, dan tulisan di bawahnya.
class Medal extends Control:
	var color := Color("3b82f6")
	var icon: Texture2D
	var text := ""
	var ornate := true  # false = joystick

	static func make(radius: float, tint: Color, icon_name: String, words: String, font: Font) -> Medal:
		var m := Medal.new()
		m.size = Vector2.ONE * radius * 2
		m.color = tint
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.pivot_offset = m.size / 2
		if icon_name != "":
			m.icon = load("res://icons/%s.svg" % icon_name)
		var l := Label.new()
		l.text = words
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", int(clampf(radius * 0.27, 14, 25)))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 7)
		l.add_theme_constant_override("line_spacing", -5)
		l.position = Vector2(0, 0)
		l.size = Vector2(radius * 2, radius * 1.82)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(l)
		m.text = words
		return m

	func _draw() -> void:
		var c := size / 2
		var r := c.x
		load("res://hias.gd").dot(self, c + Vector2(0, 6), r, Color(0, 0, 0, 0.35))
		load("res://hias.gd").dot(self, c, r, BRONZE)
		load("res://hias.gd").dot(self, c, r - 2.0, GOLD)
		load("res://hias.gd").dot(self, c, r - 7.0, INK)
		load("res://hias.gd").dot(self, c, r - 10.0, color.darkened(0.45))
		load("res://hias.gd").dot(self, c + Vector2(0, -r * 0.06), r * 0.72, color)
		load("res://hias.gd").dot(self, c + Vector2(0, -r * 0.34), r * 0.4, Color(1, 1, 1, 0.13))
		load("res://hias.gd").arc(self, c, r - 12.0, 0, TAU, 48, Color(1, 1, 1, 0.35), 1.5)
		for i in 4:
			load("res://hias.gd")._diamond(self, c + Vector2.from_angle(i * PI / 2) * (r - 3.0), maxf(r * 0.1, 6.0))
		if icon:
			var side := r * 0.9
			var box := Rect2(c - Vector2(side / 2, side * 0.72), Vector2.ONE * side)
			draw_texture_rect(icon, Rect2(box.position + Vector2(0, 3), box.size), false, Color(0, 0, 0, 0.5))
			draw_texture_rect(icon, box, false, Color("fff7e0"))


# Joystick: cincin berukir dengan empat panah.
class Stick extends Control:
	var knob := false

	func _draw() -> void:
		var c := size / 2
		var r := c.x
		var glow := Color("5eead4")
		if knob:
			load("res://hias.gd").dot(self, c + Vector2(0, 4), r, Color(0, 0, 0, 0.35))
			load("res://hias.gd").dot(self, c, r, Color("1b2b55"))
			load("res://hias.gd").arc(self, c, r - 3.0, 0, TAU, 40, glow, 3.0)
			load("res://hias.gd").dot(self, c, r * 0.55, Color(glow, 0.45))
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2)
				load("res://hias.gd").tri(self, PackedVector2Array([c + d * r * 0.75, c + d * r * 0.45 + d.orthogonal() * 8.0, c + d * r * 0.45 - d.orthogonal() * 8.0]), Color.WHITE)
			return
		load("res://hias.gd").dot(self, c, r, Color(0.06, 0.1, 0.22, 0.45))
		load("res://hias.gd").arc(self, c, r, 0, TAU, 64, Color("cbd5e1", 0.75), 7.0)
		load("res://hias.gd").arc(self, c, r - 10.0, 0, TAU, 64, Color(glow, 0.6), 2.0)
		load("res://hias.gd").arc(self, c, r * 0.62, 0, TAU, 48, Color(glow, 0.3), 2.0)
		for i in 24:
			var d := Vector2.from_angle(i * TAU / 24.0)
			load("res://hias.gd").stroke(self, c + d * (r - 22.0), c + d * (r - (14.0 if i % 3 else 10.0)), Color(1, 1, 1, 0.3), 2.0)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2)
			load("res://hias.gd").tri(self, PackedVector2Array([c + d * (r + 3.0), c + d * (r - 17.0) + d.orthogonal() * 11.0, c + d * (r - 17.0) - d.orthogonal() * 11.0]), glow)


# Baris isi kantong: ikon kecil tiap hasil.
class Stock extends Control:
	var values: Array = []  # [jenis, teks]

	func _draw() -> void:
		var font := get_theme_default_font()
		var total := 0.0
		for v in values:
			total += 26.0 + font.get_string_size(v[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0
		var x := (size.x - total) / 2
		var y := size.y / 2
		for v in values:
			draw_texture_rect(load("res://hias.gd").art(v[0]), Rect2(x - 1, y - 11, 22, 22), false)
			draw_string(font, Vector2(x + 22, y + 6), v[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f1f5f9"))
			x += 26.0 + font.get_string_size(v[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0


# Hiasan tombol: kilau kaca di atas, dua titik cahaya, dan daun kecil di sudut.
static func decorate(b: Button) -> void:
	var w := b.size.x
	var h := b.size.y
	if w < 40.0:
		return
	var dim := 0.35 if b.disabled else 1.0
	# kilap atas: heksagon pipih (dua primitif) menggantikan kotak bulat supaya satu kelompok gambar
	var tall := minf(h * 0.16, 14)
	var cut := tall / 2.0
	var shine := Color(1, 1, 1, 0.16 * dim)
	tri(b, PackedVector2Array([Vector2(12, 6 + cut), Vector2(12 + cut, 6), Vector2(w - 12 - cut, 6), Vector2(w - 12, 6 + cut)]), shine)
	tri(b, PackedVector2Array([Vector2(12, 6 + cut), Vector2(w - 12, 6 + cut), Vector2(w - 12 - cut, 6 + tall), Vector2(12 + cut, 6 + tall)]), shine)
	dot(b, Vector2(18, 11), 2.6, Color(1, 1, 1, 0.75 * dim))
	dot(b, Vector2(26, 9), 1.5, Color(1, 1, 1, 0.55 * dim))
	if w < 150.0:
		return
	var at := Vector2(w - 24, h - 20)
	for side in [-1.0, 1.0]:
		var leaf := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			leaf.append(Vector2(t * 16.0, sin(t * PI) * 5.0 * side).rotated(-0.9 + side * 0.55) + at)
		for i in range(1, 8):
			tri(b, PackedVector2Array([leaf[0], leaf[i], leaf[i + 1]]), Color(1, 1, 1, 0.22 * dim))


# Animasi menunggu. kind "lokasi" = radar mencari, "rekor" = podium juara.
# Pencarian room Wi-Fi: gelombang membesar, sapuan radar berputar, dan titik hijau untuk tiap room yang ketemu.
class WifiScan extends Control:
	var hosts := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 230)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var c := size / 2
		var reach := minf(size.x, size.y) / 2 - 6.0
		draw_circle(c, reach, Color(0.05, 0.1, 0.25, 0.65))
		for k in 3:
			draw_arc(c, reach * k / 3.0 + 6.0, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.22), 2.0, true)
		for i in 3:  # gelombang keluar dari HP
			var p := fposmod(t * 0.55 + i / 3.0, 1.0)
			draw_arc(c, 12.0 + p * (reach - 12.0), 0, TAU, 48, Color(0.35, 0.85, 1.0, 0.9 * (1.0 - p)), 4.0, true)
		var sweep := t * 2.4
		for k in 14:  # ekor sapuan memudar
			var a0 := sweep - k * 0.07
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0) * reach, c + Vector2.from_angle(a0 - 0.07) * reach]), Color(0.3, 1.0, 0.6, 0.30 * (1.0 - k / 14.0)))
		draw_line(c, c + Vector2.from_angle(sweep) * reach, Color("4ade80"), 3.0, true)
		for i in hosts:  # room yang ketemu
			var spot := c + Vector2.from_angle(i * 2.4 + 0.6) * (reach * (0.45 + 0.1 * (i % 3)))
			draw_circle(spot, 9.0 + sin(t * 6.0 + i) * 2.5, Color(0.3, 1.0, 0.5, 0.35))
			draw_circle(spot, 6.0, Color("4ade80"))
			draw_circle(spot, 2.5, Color.WHITE)
		draw_circle(c, 15.0, GOLD)  # kita
		draw_circle(c, 9.0, Color("101a3a"))
		draw_arc(c, 5.0, PI * 1.2, PI * 1.8, 8, GOLD, 2.0)


# Animasi cadangan: awan dengan panah naik (menyimpan) atau turun (memulihkan), lalu centang atau silang.
class Cloud extends Control:
	var down := false
	var state := ""  # "" sedang jalan, "ok", "gagal"
	var t := 0.0
	var done_t := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 190)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		if state != "":
			done_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x / 2, 62 + sin(t * 3.0) * 4.0)
		var white := Color("e0f2fe")
		for ball in [Vector3(-46, 10, 28), Vector3(-12, -10, 40), Vector3(30, -2, 32), Vector3(52, 16, 22)]:
			draw_circle(c + Vector2(ball.x, ball.y), ball.z, white)
		draw_rect(Rect2(c + Vector2(-46, 10), Vector2(98, 28)), white)
		if state == "":
			for i in 3:  # panah berurutan: ke awan atau ke perangkat
				var p := fposmod(t * 0.9 + i / 3.0, 1.0)
				var at := Vector2(size.x / 2, lerpf(178.0, 82.0, 1.0 - p if down else p))
				var way := 1.0 if down else -1.0
				var col := Color(0.29, 0.87, 0.5, sin(p * PI))
				draw_line(at - Vector2(0, 14 * way), at + Vector2(0, 10 * way), col, 9.0, true)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-15, 4 * way), at + Vector2(15, 4 * way), at + Vector2(0, 22 * way)]), col)
			return
		var mid := Vector2(size.x / 2, 146)
		var r := 32.0 * clampf(done_t * 5.0, 0.0, 1.0)
		draw_circle(mid, r, Color("22c55e") if state == "ok" else Color("f43f5e"))
		if state == "ok":
			draw_polyline(PackedVector2Array([mid + Vector2(-15, 1), mid + Vector2(-4, 12), mid + Vector2(16, -11)]), Color.WHITE, 8.0, true)
		else:
			draw_line(mid + Vector2(-11, -11), mid + Vector2(11, 11), Color.WHITE, 8.0, true)
			draw_line(mid + Vector2(11, -11), mid + Vector2(-11, 11), Color.WHITE, 8.0, true)


class Busy extends Control:
	var kind := "lokasi"
	var t := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 110)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		if kind == "rekor":
			for i in 3:
				var tall := 34.0 + absf(sin(t * 4.0 + i * 1.1)) * 44.0
				var x := c.x - 66 + i * 46
				draw_rect(Rect2(x, size.y - 14 - tall, 36, tall), [Color("cbd5e1"), Color("ffd166"), Color("d97706")][i])
				draw_circle(Vector2(x + 18, size.y - 24 - tall), 7.0, Color.WHITE)
			return
		for i in 3:  # gelombang yang melebar
			var p := fposmod(t * 0.7 + i / 3.0, 1.0)
			draw_arc(c, 8.0 + p * 46.0, 0, TAU, 40, Color(0.35, 0.85, 1.0, 1.0 - p), 3.0, true)
		draw_line(c, c + Vector2.from_angle(t * 3.5) * 52.0, Color("4ade80"), 3.0, true)
		if kind == "profil":  # kepala orang di tengah radar
			draw_circle(c + Vector2(0, -8), 11.0, Color("fde68a"))
			draw_circle(c + Vector2(0, 14), 17.0, Color("4ade80"))
			return
		var pin := c + Vector2(0, -8 - absf(sin(t * 3.0)) * 10.0)
		draw_circle(pin, 11.0, Color("f43f5e"))
		draw_colored_polygon(PackedVector2Array([pin + Vector2(-9, 6), pin + Vector2(9, 6), pin + Vector2(0, 22)]), Color("f43f5e"))
		draw_circle(pin, 4.0, Color.WHITE)


# Peta kecil: dilihat agak miring supaya terasa 3D, atas = arah hadap kamera. Ketuk untuk memperbesar.
class Radar extends Control:
	const TILT := 0.8
	var m
	var large := false

	func toggle() -> void:
		large = not large
		var view := get_viewport_rect().size
		size = Vector2.ONE * (460.0 if large else 150.0)
		position = (view - size) / 2 if large else Vector2(view.x - 166, m.radar_y)

	# Zona Ekspedisi panjang: peta berpusat di pemain dan hanya memperlihatkan VIEW meter di sekitarnya.
	const VIEW := 24.0

	func rect() -> bool:
		return m.game.s.half.x != m.game.s.half.y

	func near(at: Vector2) -> bool:
		return not rect() or at.distance_to(m.world.pos2()) < VIEW

	func spot(at: Vector2) -> Vector2:
		var rel: Vector2 = (at - m.world.pos2()).limit_length(VIEW) if rect() else at
		var p: Vector2 = rel.rotated(m.world.yaw) * (size.x / 2 / (VIEW if rect() else Game.ARENA))
		return size / 2 + Vector2(p.x, p.y * TILT)

	# Peta Jalur: simpul zona Ekspedisi menurut kedalamannya. Zona yang belum dikunjungi tampil "???".
	func _route(s: Dictionary) -> void:
		var font := get_theme_default_font()
		var ex: Dictionary = Data.EXPEDITIONS[s.exp]
		var seen: Array = Meta.expedition(m.profile, s.exp).seen
		var depth: Array = Data.exp_depths(s.exp)
		var columns: int = depth.max() + 1
		var rows := {}
		for i in depth.size():
			if not rows.has(depth[i]):
				rows[depth[i]] = []
			rows[depth[i]].append(i)
		draw_rect(Rect2(Vector2.ZERO, size), Color("0f172a", 0.92))
		draw_rect(Rect2(Vector2.ZERO, size), GOLD, false, 3.0)
		draw_string(font, Vector2(0, 34), ex.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, GOLD)
		var at := {}
		for d in columns:
			var list: Array = rows.get(d, [])
			for j in list.size():
				at[list[j]] = Vector2(size.x * (d + 0.5) / columns, size.y * 0.52 + (j - (list.size() - 1) / 2.0) * 120.0)
		for i in depth.size():
			for n in ex.zones[i].next:
				var open: bool = i in seen or int(n[0]) in seen
				draw_line(at[i], at[int(n[0])], GOLD if open else Color(1, 1, 1, 0.2), 4.0, true)
		for i in depth.size():
			var known: bool = i in seen
			var here: bool = i == s.zone
			var color := Color("4ade80") if known else Color("475569")
			load("res://hias.gd").dot(self, at[i], 17.0, Color("0f172a"))
			load("res://hias.gd").dot(self, at[i], 14.0, color)
			var type: String = ex.zones[i].type
			if type == "bos" and known:
				load("res://hias.gd").dot(self, at[i], 6.0, Color("a855f7"))
			elif type == "kemah" and known:
				load("res://hias.gd").dot(self, at[i], 6.0, Color("fb923c"))
			if here:
				load("res://hias.gd").arc(self, at[i], 22.0 + sin(Time.get_ticks_msec() * 0.008) * 2.0, 0, TAU, 28, GOLD, 4.0)
			var label: String = ex.zones[i].name if known else "???"
			draw_string_outline(font, at[i] + Vector2(-48, 38), label, HORIZONTAL_ALIGNMENT_CENTER, 96.0, 14, 6, Color.BLACK)
			draw_string(font, at[i] + Vector2(-48, 38), label, HORIZONTAL_ALIGNMENT_CENTER, 96.0, 14, Color.WHITE)
		draw_string(font, Vector2(0, size.y - 14), "kamu di sini: lingkaran emas  ·  ketuk untuk menutup", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(1, 1, 1, 0.7))

	func disc(at: Vector2, radius: float, color: Color) -> void:
		draw_set_transform(at, 0.0, Vector2(1, TILT))
		load("res://hias.gd").dot(self, Vector2.ZERO, radius, color)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		if not m.game:
			return
		var s: Dictionary = m.game.s
		if large and s.mode == "ekspedisi":
			_route(s)
			return
		var c := size / 2
		var r := c.x
		var k := 2.2 if large else 1.0
		var ground: Array = Data.THEMES[s.theme].ground
		load("res://hias.gd").dot(self, c, r + 9.0, Color(INK, 0.85))  # bingkai kompas
		load("res://hias.gd").arc(self, c, r + 9.0, 0, TAU, 64, GOLD, 3.0)
		load("res://hias.gd").arc(self, c, r + 2.0, 0, TAU, 64, Color(BRONZE, 0.9), 2.0)
		disc(c + Vector2(0, 9 * k), r, Color(0, 0, 0, 0.45))  # bayangan dan tebing pulau
		disc(c + Vector2(0, 5 * k), r, Color(ground[0]).darkened(0.45))
		disc(c, r, Color(ground[0]))
		disc(c, r * 0.72, Color(ground[1]))
		disc(c, r * 0.4, Color(ground[2]).darkened(0.1))
		draw_set_transform(c, 0.0, Vector2(1, TILT))
		load("res://hias.gd").arc(self, Vector2.ZERO, r, 0, TAU, 64, GOLD, 3.0)
		draw_set_transform(Vector2.ZERO)
		for tree in s.trees:
			if not near(tree.pos):
				continue
			var p := spot(tree.pos)
			var h: float = (7.0 + tree.size * 2.0) * k * 0.7
			disc(p + Vector2(2, 1) * k, 4.0 * k * 0.7, Color(0, 0, 0, 0.35))
			var leaf := GOLD if tree.rare else Color("166534")
			load("res://hias.gd").tri(self, PackedVector2Array([p + Vector2(-h * 0.55, 0), p + Vector2(0, -h), p + Vector2(h * 0.55, 0)]), leaf)
			load("res://hias.gd").tri(self, PackedVector2Array([p + Vector2(-h * 0.55, 0), p + Vector2(0, -h), p]), leaf.lightened(0.25))
		for ore in s.ores:
			if not near(ore.pos):
				continue
			var p := spot(ore.pos)
			if ore.type == "peti":  # peti harta: kotak kuning
				var half := Vector2(6, 4) * k * 0.8
				draw_rect(Rect2(p - half, half * 2), Color("b45309"))
				draw_rect(Rect2(p - half, half * 2), GOLD, false, 2.0)
				draw_line(p + Vector2(-half.x, -1), p + Vector2(half.x, -1), GOLD, 2.0)
				continue
			var d := 5.0 * k * 0.7
			var color := Color(Data.ORES[ore.type].color)
			load("res://hias.gd").tri(self, PackedVector2Array([p + Vector2(0, -d * 1.6), p + Vector2(d, -d * 0.4), p + Vector2(0, d * 0.5), p + Vector2(-d, -d * 0.4)]), color.lightened(0.2))
			for e in [[Vector2(0, -1.6), Vector2(1, -0.4)], [Vector2(1, -0.4), Vector2(0, 0.5)], [Vector2(0, 0.5), Vector2(-1, -0.4)], [Vector2(-1, -0.4), Vector2(0, -1.6)]]:
				load("res://hias.gd").stroke(self, p + e[0] * d, p + e[1] * d, Color.BLACK, 1.0)
		for item in s.items:
			var p := spot(item.pos)
			disc(p, 5.0 * k * 0.7, Color.WHITE)
			disc(p, 3.2 * k * 0.7, Data.ITEMS[item.type][0])
		for gate in s.get("portals", []):
			load("res://hias.gd").arc(self, spot(gate.pos), 6.0 * k * 0.8, 0, TAU, 16, Color("4ade80") if gate.open else Color("f43f5e"), 3.0)
		for o in s.get("puzzle", {}).get("objects", []):
			var q := spot(o.pos)
			load("res://hias.gd")._diamond(self, q + Vector2(0, -4), 6.0 * k * 0.8, Color("38bdf8"))
		for foe in s.enemies:
			var p := spot(foe.pos)
			var big := 1.9 if foe.kind == "bos" else 1.0
			disc(p + Vector2(0, 2), 4.0 * big * k * 0.8, Color(0, 0, 0, 0.4))
			load("res://hias.gd").dot(self, p + Vector2(0, -3 * k), 4.6 * big * k * 0.7, Color.WHITE)
			load("res://hias.gd").dot(self, p + Vector2(0, -3 * k), 3.4 * big * k * 0.7, Color("a855f7") if foe.kind == "bos" else Color("ef4444"))
		if not s.trader.is_empty():
			load("res://hias.gd")._diamond(self, spot(s.trader.pos), 8.0 * k * 0.8, Color("f97316"))
		if not s.get("bird", {}).is_empty():
			load("res://hias.gd")._diamond(self, spot(s.bird.pos), 8.0 * k * 0.8, Color("f8fafc"))
		var me := spot(m.world.pos2())
		var angle: float = m.world.player.rotation.y
		var ahead := Vector2(sin(angle), cos(angle)).rotated(m.world.yaw)
		var tip := 11.0 * k * 0.7
		disc(me + Vector2(0, 2), 6.0 * k * 0.7, Color(0, 0, 0, 0.4))
		load("res://hias.gd").tri(self, PackedVector2Array([me + ahead * tip, me + ahead.rotated(2.5) * tip * 0.75, me - ahead * tip * 0.25, me + ahead.rotated(-2.5) * tip * 0.75]), Color.WHITE)
		var font := get_theme_default_font()
		var letters := ["U", "T", "S", "B"]
		for i in 4:  # mata angin ikut berputar dengan kamera
			var d := Vector2.from_angle(-PI / 2 + i * PI / 2 + m.world.yaw)
			var at := c + d * (r + 9.0)
			load("res://hias.gd").dot(self, at, 10.0, Color("b91c1c") if i == 0 else INK)
			load("res://hias.gd").arc(self, at, 10.0, 0, TAU, 20, GOLD, 2.0)
			draw_string(font, at + Vector2(-5, 5), letters[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		if large:
			var x := 4.0
			for part in [["kamu", Color.WHITE], ["MUSUH", Color("ef4444")], ["pohon", Color("4ade80")], ["tambang", Color("facc15")], ["teka-teki", Color("38bdf8")]]:
				load("res://hias.gd").dot(self, Vector2(x + 6, size.y + 30), 6.0, part[1])
				draw_string_outline(font, Vector2(x + 16, size.y + 36), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 8, Color.BLACK)
				draw_string(font, Vector2(x + 16, size.y + 36), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
				x += 100.0
