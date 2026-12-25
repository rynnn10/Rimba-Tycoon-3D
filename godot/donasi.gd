# Update terakhir: Jumat, 25/12/2026 11:13 WIB
# Dukungan pengembang lewat Saweria (sama seperti Momo Games): tombol di menu dan "Dukung +1 Hati" saat pingsan.
# Game tidak bisa memeriksa pembayaran: hati diberikan setelah halaman dukungan dibuka, sekali per ronde.
extends RefCounted

const URL := "https://saweria.co/rynnnn10"
const SHAPE := [" XX XX ", "XXXXXXX", "XXXXXXX", " XXXXX ", "  XXX  ", "   X   "]
# QR versi 2-L (25x25, maks 32 huruf), mask 0. Disalin dari Momo Games (qr.gd).
const N := 25
const DATA := 34
const EC := 10


class Heart extends Control:  # hati piksel berdenyut, hati-hati kecil beterbangan
	var still := false  # GRAFIS Hemat
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(not still)

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		var beat := 1.0 + 0.12 * maxf(sin(t * 5.0), 0.0)
		var px := floorf(minf(size.x / 7.0, size.y / 6.0) * 0.55)
		if not still:
			for i in 9:
				var f := fmod(t * 0.35 + i * 0.137, 1.0)
				_heart(Vector2(fmod(i * 67.0 + 23.0, maxf(size.x, 1.0)), size.y * (1.0 - f)), 2.0 + i % 3, Color(1, 0.55, 0.65, 0.8 * (1.0 - f)))
		_heart(size / 2.0, px * beat, Color("ff4d6d"))

	func _heart(at: Vector2, px: float, col: Color) -> void:
		var o := at - Vector2(7, 6) * px / 2.0
		for y in 6:
			for x in 7:
				if SHAPE[y][x] == "X":
					draw_rect(Rect2(o + Vector2(x, y) * px, Vector2(px, px)), col.lightened(0.45) if y == 1 and x == 1 else col)


# revive = dibuka dari layar pingsan. opened = halaman Saweria sudah dibuka.
static func popup(m, revive := false, opened := false) -> void:
	var v: VBoxContainer = m.popup("Dukung Developer", 640)
	var h := Heart.new()
	h.still = m.get_node("/root/Sfx").opt.gfx == 1
	h.custom_minimum_size.y = 84
	v.add_child(h)
	m._label(v, "Terima kasih." if opened else "Dukung pengembangan game Rimba Tycoon", 22)
	var qr := TextureRect.new()
	qr.texture = ImageTexture.create_from_image(image(URL, 4))
	qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr.custom_minimum_size.y = 190
	v.add_child(qr)
	m._label(v, "saweria.co/rynnnn10", 17, true, m.DIM)
	if revive:
		m._label(v, "Bonus +1 hati, sekali per ronde.", 17, true, m.GOLD)
	var row: HFlowContainer = m._footer()
	if revive and opened:
		m._button(row, "Lanjut Main +1 Hati", m._donation_revive, "heart", "gold")
	m._button(row, "Dukung", func():
		OS.shell_open(URL)
		popup(m, revive, true), "heart", "soft" if revive and opened else "gold")
	m._button(row, "Salin Link", func():
		DisplayServer.clipboard_set(URL)
		m._toast("Link Saweria disalin"), "share-2", "soft")


static func _mul(a: int, b: int) -> int:  # perkalian GF(256), polinom 0x11d
	var r := 0
	for i in 8:
		if b & 1:
			r ^= a
		b >>= 1
		a <<= 1
		if a & 0x100:
			a ^= 0x11d
	return r


static func codewords(text: String) -> PackedByteArray:  # data + Reed-Solomon
	var raw := text.to_utf8_buffer().slice(0, 32)
	var bits: Array = [0, 1, 0, 0]  # mode byte
	var put := func(v: int, n: int):
		for i in range(n - 1, -1, -1):
			bits.append((v >> i) & 1)
	put.call(raw.size(), 8)
	for c in raw:
		put.call(c, 8)
	put.call(0, mini(4, DATA * 8 - bits.size()))
	while bits.size() % 8:
		bits.append(0)
	var out := PackedByteArray()
	for i in range(0, bits.size(), 8):
		var v := 0
		for k in 8:
			v = v << 1 | bits[i + k]
		out.append(v)
	for i in DATA - out.size():
		out.append(0xec if i % 2 == 0 else 0x11)
	var gen: Array = [1]  # polinom pembangkit
	var root := 1
	for i in EC:
		var next: Array = gen + [0]
		for j in gen.size():
			next[j + 1] ^= _mul(gen[j], root)
		gen = next
		root = _mul(root, 2)
	var rem: Array = []
	rem.resize(EC)
	rem.fill(0)
	for c in out:
		var f: int = c ^ rem[0]
		rem.pop_front()
		rem.append(0)
		for j in EC:
			rem[j] ^= _mul(gen[j + 1], f)
	out.append_array(PackedByteArray(rem))
	return out


static func matrix(text: String) -> Array:  # N baris berisi 0/1
	var m: Array = []
	for y in N:
		var row: Array = []
		row.resize(N)
		row.fill(-1)  # -1 = tempat data
		m.append(row)
	for at in [Vector2i(0, 0), Vector2i(N - 7, 0), Vector2i(0, N - 7)]:  # pola pencari + pemisah
		for y in range(-1, 8):
			for x in range(-1, 8):
				var p: Vector2i = at + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < N and p.y < N:
					var d := maxi(absi(x - 3), absi(y - 3))
					m[p.y][p.x] = int(d != 2 and d != 4)
	for y in range(-2, 3):  # pola penyelaras
		for x in range(-2, 3):
			m[18 + y][18 + x] = int(maxi(absi(x), absi(y)) != 1)
	for i in range(8, N - 8):  # pola waktu
		m[6][i] = int(i % 2 == 0)
		m[i][6] = int(i % 2 == 0)
	var fmt := 0x77C4  # tingkat L, mask 0
	var a := [[8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5], [8, 7], [8, 8], [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8]]
	for i in 15:
		var bit := (fmt >> i) & 1
		m[a[i][1]][a[i][0]] = bit
		if i < 8:
			m[8][N - 1 - i] = bit
		else:
			m[N - 15 + i][8] = bit
	m[N - 8][8] = 1  # modul gelap
	var cw := codewords(text)
	var k := 0
	var up := true
	var x := N - 1
	while x > 0:
		if x == 6:
			x -= 1
		for i in N:
			var y := N - 1 - i if up else i
			for dx in 2:
				if m[y][x - dx] == -1:
					var bit := (cw[k / 8] >> (7 - k % 8)) & 1 if k / 8 < cw.size() else 0
					m[y][x - dx] = bit ^ int((x - dx + y) % 2 == 0)
					k += 1
		up = not up
		x -= 2
	return m


static func image(text: String, scale := 6) -> Image:
	var m := matrix(text)
	var img := Image.create((N + 8) * scale, (N + 8) * scale, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in N:
		for x in N:
			if m[y][x] == 1:
				img.fill_rect(Rect2i((x + 4) * scale, (y + 4) * scale, scale, scale), Color.BLACK)
	return img
