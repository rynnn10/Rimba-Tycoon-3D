# Update terakhir: Rabu, 16/12/2026 23:00 WIB
# Gambar 2D buatan sendiri: hiasan tombol, animasi menunggu, dan peta kecil.
extends RefCounted

const GOLD := Color("ffd166")


# Hiasan tombol: kilau kaca di atas, dua titik cahaya, dan daun kecil di sudut.
static func decorate(b: Button) -> void:
	var w := b.size.x
	var h := b.size.y
	if w < 40.0:
		return
	var dim := 0.35 if b.disabled else 1.0
	var gloss := StyleBoxFlat.new()
	gloss.bg_color = Color(1, 1, 1, 0.16 * dim)
	gloss.set_corner_radius_all(int(minf(h * 0.12, 12)))
	b.draw_style_box(gloss, Rect2(12, 6, w - 24, minf(h * 0.16, 14)))
	b.draw_circle(Vector2(18, 11), 2.6, Color(1, 1, 1, 0.75 * dim))
	b.draw_circle(Vector2(26, 9), 1.5, Color(1, 1, 1, 0.55 * dim))
	if w < 150.0:
		return
	var at := Vector2(w - 24, h - 20)
	for side in [-1.0, 1.0]:
		var leaf := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			leaf.append(Vector2(t * 16.0, sin(t * PI) * 5.0 * side).rotated(-0.9 + side * 0.55) + at)
		b.draw_colored_polygon(leaf, Color(1, 1, 1, 0.22 * dim))


# Animasi menunggu. kind "lokasi" = radar mencari, "rekor" = podium juara.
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

	func spot(at: Vector2) -> Vector2:
		var p: Vector2 = at.rotated(m.world.yaw) * (size.x / 2 / Game.ARENA)
		return size / 2 + Vector2(p.x, p.y * TILT)

	func disc(at: Vector2, radius: float, color: Color) -> void:
		draw_set_transform(at, 0.0, Vector2(1, TILT))
		draw_circle(Vector2.ZERO, radius, color)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		if not m.game:
			return
		var s: Dictionary = m.game.s
		var c := size / 2
		var r := c.x
		var k := 2.2 if large else 1.0
		var ground: Array = Data.THEMES[s.theme].ground
		disc(c + Vector2(0, 9 * k), r, Color(0, 0, 0, 0.45))  # bayangan dan tebing pulau
		disc(c + Vector2(0, 5 * k), r, Color(ground[0]).darkened(0.45))
		disc(c, r, Color(ground[0]))
		disc(c, r * 0.72, Color(ground[1]))
		disc(c, r * 0.4, Color(ground[2]).darkened(0.1))
		draw_set_transform(c, 0.0, Vector2(1, TILT))
		draw_arc(Vector2.ZERO, r, 0, TAU, 64, GOLD, 3.0, true)
		draw_set_transform(Vector2.ZERO)
		for tree in s.trees:
			var p := spot(tree.pos)
			var h: float = (7.0 + tree.size * 2.0) * k * 0.7
			disc(p + Vector2(2, 1) * k, 4.0 * k * 0.7, Color(0, 0, 0, 0.35))
			var leaf := GOLD if tree.rare else Color("166534")
			draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.55, 0), p + Vector2(0, -h), p + Vector2(h * 0.55, 0)]), leaf)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.55, 0), p + Vector2(0, -h), p]), leaf.lightened(0.25))
		for ore in s.ores:
			var p := spot(ore.pos)
			var d := 5.0 * k * 0.7
			var color := Color(Data.ORES[ore.type].color)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d * 1.6), p + Vector2(d, -d * 0.4), p + Vector2(0, d * 0.5), p + Vector2(-d, -d * 0.4)]), color.lightened(0.2))
			draw_polyline(PackedVector2Array([p + Vector2(0, -d * 1.6), p + Vector2(d, -d * 0.4), p + Vector2(0, d * 0.5), p + Vector2(-d, -d * 0.4), p + Vector2(0, -d * 1.6)]), Color.BLACK, 1.0, true)
		for item in s.items:
			var p := spot(item.pos)
			disc(p, 5.0 * k * 0.7, Color.WHITE)
			disc(p, 3.2 * k * 0.7, Data.ITEMS[item.type][0])
		for gate in s.get("portals", []):
			draw_arc(spot(gate.pos), 6.0 * k * 0.8, 0, TAU, 16, Color("4ade80") if gate.open else Color("f43f5e"), 3.0, true)
		for o in s.get("puzzle", {}).get("objects", []):
			draw_rect(Rect2(spot(o.pos) - Vector2(3, 6) * k * 0.7, Vector2(6, 6) * k * 0.7), Color("e879f9"))
		for foe in s.enemies:
			var p := spot(foe.pos)
			var big := 1.9 if foe.kind == "bos" else 1.0
			disc(p + Vector2(0, 2), 4.0 * big * k * 0.8, Color(0, 0, 0, 0.4))
			draw_circle(p + Vector2(0, -3 * k), 4.6 * big * k * 0.7, Color.WHITE)
			draw_circle(p + Vector2(0, -3 * k), 3.4 * big * k * 0.7, Color("a855f7") if foe.kind == "bos" else Color("ef4444"))
		var me := spot(m.world.pos2())
		var angle: float = m.world.player.rotation.y
		var ahead := Vector2(sin(angle), cos(angle)).rotated(m.world.yaw)
		var tip := 11.0 * k * 0.7
		disc(me + Vector2(0, 2), 6.0 * k * 0.7, Color(0, 0, 0, 0.4))
		draw_colored_polygon(PackedVector2Array([me + ahead * tip, me + ahead.rotated(2.5) * tip * 0.75, me - ahead * tip * 0.25, me + ahead.rotated(-2.5) * tip * 0.75]), Color.WHITE)
		var font := get_theme_default_font()
		var north := spot(Vector2(0, -Game.ARENA * 0.9))
		draw_string_outline(font, north + Vector2(-6, 6), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color.BLACK)
		draw_string(font, north + Vector2(-6, 6), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if large:
			var x := 4.0
			for part in [["kamu", Color.WHITE], ["musuh", Color("ef4444")], ["pohon", Color("4ade80")], ["tambang", Color("facc15")], ["item", Color("38bdf8")]]:
				draw_circle(Vector2(x + 6, size.y + 18), 6.0, part[1])
				draw_string_outline(font, Vector2(x + 16, size.y + 24), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 8, Color.BLACK)
				draw_string(font, Vector2(x + 16, size.y + 24), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
				x += 92.0
