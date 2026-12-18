# Update terakhir: Jumat, 18/12/2026 21:26 WIB
# Popup "Cara main": penjelasan bergambar 3D untuk karakter, senjata, sumber daya, musuh, dan item.
extends RefCounted

const Screens := preload("res://screens.gd")
const Barang := preload("res://barang.gd")

const Fx := preload("res://fx.gd")
const TABS := ["Dasar", "Karakter", "Senjata", "Jurus", "Sumber daya", "Musuh", "Item"]
# Putaran senjata dan jurus karakter: [jenis animasi, keterangan, angka]
const SPINS := [["Kapak", "Bilah kapak menyapu semua di sekitar."], ["Pedang", "Tebasan pedang berputar."], ["Belati", "Pusaran belati."],
	["Tongkat", "Lingkaran tenaga sihir."], ["Panah", "Panah berputar ke segala arah."]]
const JURUS_NOTES := {"akar": "Duri akar tumbuh dan mengikat musuh 3 detik. Jangkauan 9.", "koin": "Hujan koin: melukai dan menjatuhkan koin. Jangkauan 5.5.",
	"auman": "Gelombang suara: musuh kaget 2 detik, nyawa pulih 2. Jangkauan 5.5.", "isap": "Menyedot darah: pulih 1 nyawa per musuh, paling banyak 3. Jangkauan 5.5.",
	"arwah": "Arwah pelindung: kebal 8 detik. Jangkauan 5.5.", "gempa": "Batu menyembul berlapis. Jangkauan 9.",
	"jerat": "Akar menjerat semua musuh 3,5 detik dan melukai mereka pelan-pelan, plus 2-3 koin. Jangkauan 9.",
	"seismik": "Musuh terpental dan semua batu serta tambang di sekitar langsung pecah. Jangkauan 9."}
const RULES := [["Cara mengisi", ["JURUS terisi dari pohon tumbang, batu pecah, dan musuh kalah.", "Hindar Sempurna langsung mengisi 20%.", "Saat penuh, tekan tombol JURUS."]]]


# Panggung kecil untuk memperagakan jurus: menyediakan yang dipakai fx.gd.
class Show extends Node3D:
	var World: GDScript
	var shake := 0.0

	func pos2() -> Vector2:
		return Vector2.ZERO

	func _ball(radius: float, color: Color, glow := 0.0) -> MeshInstance3D:
		return World._ball(radius, color, glow)

	func _mesh(mesh: PrimitiveMesh, color: Color, glow := 0.0) -> MeshInstance3D:
		return World._mesh(mesh, color, glow)

	func ring(at: Vector2, radius: float, color: Color) -> void:
		World.ring_on(self, at, radius, color)

	func burst(at: Vector2, color: Color, amount := 16, up := 1.0) -> void:
		World.burst_on(self, at, color, amount, up)


# Animasi jurus diputar berulang, dilihat dari atas.
static func demo(m, parent: Node, kind: String, color: Color, char_i: int, weapon_i: int) -> void:
	var view: SubViewport = Screens.stage(m, parent, Vector2(560, 300))
	var camera: Camera3D = view.find_children("*", "Camera3D", false, false)[0]
	camera.look_at_from_position(Vector3(0, 7.0, 7.6), Vector3(0, 0.6, 0))
	var stage := Show.new()
	stage.World = m.World
	view.add_child(stage)
	var hero: Node3D = m.World.build_hero(char_i, weapon_i)
	stage.add_child(hero)
	var anim: AnimationPlayer = hero.find_children("*", "AnimationPlayer", true, false)[0]
	var rig: Dictionary = m.World.RIGS[Data.CHARS[char_i].rig]
	var play := func():
		if anim.has_animation(rig.spin):
			anim.play(rig.spin, 0.15)
		var radius := 5.0
		stage.ring(Vector2.ZERO, radius, color)
		Fx.jurus(stage, kind, color, radius, [Vector2(3.5, -1.5), Vector2(-3.0, 2.0)])
	var loop := Timer.new()
	loop.wait_time = 2.4
	loop.autostart = true
	loop.timeout.connect(play)
	stage.add_child(loop)
	play.call()


# [nama, gambar, baris keterangan] untuk tiap jurus.
static func skills(m) -> Array:
	var out := []
	for spin in SPINS:
		var kind: String = spin[0].to_lower()
		var weapon_kind: String = {"tongkat": "sihir", "panah": "busur"}.get(kind, kind)
		var char_i := 0
		for i in Data.CHARS.size():
			if weapon_kind in Data.CHARS[i].get("uses", []):
				char_i = i
				break
		var weapon_i := 0
		for i in Data.WEAPONS.size():
			if Data.WEAPONS[i].kind == weapon_kind:
				weapon_i = i
				break
		out.append(["Putaran " + spin[0], ["putar", Color("fbbf24"), char_i, weapon_i],
			[spin[1], "Jangkauan 5.5  ·  damage 4 + 2 kali seranganmu", "Untuk karakter bersenjata jenis ini."]])
	for i in Data.CHARS.size():
		var c: Dictionary = Data.CHARS[i]
		if c.has("power"):
			out.append([c.power.jurus_name, [c.power.jurus, Color(c.power.color), i, 0], [JURUS_NOTES[c.power.jurus], "Milik: " + c.name]])
	return out

const BASICS := [
	["Tujuan", ["Tebang pohon, tambang batu, dan kalahkan musuh.", "Mode babak: capai target pohon dalam 60 detik tanpa pingsan untuk membuka babak berikutnya."]],
	["Tombol", ["Joystick kiri: jalan. Geser layar kanan: putar kamera.", "SERANG: otomatis memilih musuh, lalu benda teka-teki, lalu pohon atau batu.", "HINDAR: meluncur dan kebal sebentar. LOMPAT: lewati batang, peluru, dan gelombang bos.", "Hindar Sempurna: tekan HINDAR tepat sebelum pukulan di lingkaran merah, JURUS +20%.", "JURUS: terisi dari pohon dan musuh.", "Ketuk peta kecil untuk memperbesar.", "PC: WASD, E serang, Q jurus, Spasi lompat, Shift hindar."]],
	["Tanda di layar", ["Cincin merah: sasaran musuh. Kuning: pohon atau batu. Biru: teka-teki.", "Tanda ! di atas musuh: mau memukul, menghindarlah.", "Combo: serang terus tanpa jeda 2 detik, pengali sampai x5."]],
	["Markas dan ekonomi", ["Markas: bangun Pos Penebang (koin saat game ditutup), Dapur (bekal), dan Altar (jimat).", "Cari Sumber Daya: tas terbatas dan tambang habis tidak tumbuh lagi.", "Tiap 90 detik bisa muncul Pohon Emas, Kristal Meteor, atau Pedagang."]],
	["Mode", ["Babak Tebang: 60 detik per babak, bos tiap babak kelipatan 3.", "Perburuan Bos: 3 gelombang anak buah lalu bos; menang membuka peta berikutnya.", "Cari Sumber Daya: bebas tanpa batas waktu, ada toko keliling.", "Teka-teki Rimba: peta tersambung lewat portal.", "Bertahan: tanpa batas waktu, bos tiap 60 detik.", "Mabar: lomba skor bersama teman."]],
	["Kalau terputus", ["Keluar tidak sengaja? Buka MAIN, pilih mode yang sama, lalu Lanjutkan.", "Progres bisa dicadangkan di Edit profil, tombol Cadangan."]],
]
const FOE_NOTES := {"kroco": "Pasukan dasar, lemah.", "pencuri": "Lari cepat.", "pendekar": "Lambat tapi tahan.", "lebah": "Terbang, pelurunya tidak bisa dilompati.",
	"zombie": "Sangat tahan, lambat.", "hantu": "Berpindah tiba-tiba.", "vampir": "Pukulannya memulihkan dirinya.", "penyihir": "Menembak dari jauh.",
	"kelelawar": "Terbang dan menghisap darah.", "salju": "Melempar bola salju.", "kaktus": "Berduri dan tahan.", "golem": "Paling tahan.", "akar": "Kebal terdorong. Tiap 8 detik menghentak: lingkaran merah di bawah kakimu, HINDAR atau LOMPAT. Jatuhkan kayu dan batu bara.", "kera": "Berputar di sekitarmu dan melempar kelapa. Yang kena bisa kehilangan koin di tas. Paling mudah dikalahkan dari jauh atau dengan jerat akar.", "bos": "Punya jurus sesuai tema: memanggil anak buah, menghisap darah, atau tembakan beruntun."}
const ITEM_NOTES := {"kapak": "Senjatamu berubah emas 8 detik: pohon dan musuh biasa tumbang sekali pukul.", "sepatu": "Lari lebih cepat 8 detik.",
	"jam": "Tambah waktu 10 detik (mode babak).", "hati": "Pulih 1 nyawa.", "magnet": "Koin tertarik mendekat 8 detik.", "perisai": "Kebal 8 detik.",
	"beku": "Musuh membeku 5 detik.", "bom": "Melukai semua musuh.", "ganda": "Koin dua kali lipat 10 detik."}


# Kartu berjudul berisi butir-butir: dipakai juga untuk popup lain yang penuh teks.
static func section(m, list: Node, title: String, lines: Array) -> void:
	var card: VBoxContainer = m._card(list, m.CARD)
	m._label(card, title, 22, false, m.GOLD)
	for line in lines:
		m._label(card, "•  " + line, 18, false)


# Benda 3D berputar di jendela kecil.
static func thing(m, parent: Node, node: Node3D, size: Vector2, spin := true) -> void:
	var view: SubViewport = Screens.stage(m, parent, size)
	view.add_child(node)
	var box := Barang.bounds(node)
	var holder := Node3D.new()
	view.add_child(holder)
	node.reparent(holder, false)
	var fit := 2.6 / maxf(box.get_longest_axis_size(), 0.1)
	holder.scale = Vector3.ONE * fit
	node.position -= box.get_center()
	holder.position.y = 1.0
	if not spin:  # menghadap depan agak serong: serangan terlihat jelas
		holder.rotation.y = 0.45
		return
	var turn := holder.create_tween().set_loops()
	turn.tween_property(holder, "rotation:y", TAU, 5.0).from(0.0)


static func foe_model(m, kind: String, theme := 0) -> Node3D:
	var look: Array = m.World.BOSSES[theme] if kind == "bos" else m.World.FOE_MODELS[kind]
	if look[0] == "":
		return m.world._make_critter(look[2], 1.0)
	var shape: Node3D = m.World.model(look[0])
	m.World.tint(shape, look[0])
	if look[2] == "skel":
		m.World.arm_foe(shape, kind)
	return shape


static func good(m, kind: String) -> Node3D:
	match kind:
		"wood":
			return m.World.model("log_stack")
		"peti":
			return m.World.model("old/pirate/chest")
		"pohon":
			return m.World.model("tree_oak")
	var color := {"coal": Color("52525b"), "gold": Color("facc15"), "kristal": Color("22d3ee")}[kind] as Color
	var rock: Node3D = m.World.model("old/chars/rock-b" if kind == "coal" else "old/chars/rock-a")
	for part in rock.find_children("*", "MeshInstance3D", true, false):
		part.material_override = m.World._paint(color, 0.0 if kind == "coal" else 0.5)
	return rock


# Daftar isi tiap tab: [nama, pembuat_gambar, keterangan baris-baris]
static func entries(m, tab: int) -> Array:
	var out := []
	match tab:
		1:
			for i in Data.CHARS.size():
				var c: Dictionary = Data.CHARS[i]
				var attack := "Jurus: %s (tanpa senjata)" % c.power.jurus_name if c.has("power") else "Senjata: %s" % ", ".join(c.uses)
				out.append([c.name, i, [c.info, Data.PERKS[c.perk], attack, "Nyawa %d  ·  lari %d%%  ·  jurus %d%%" % [Game.HEARTS + c.get("hearts", 0), roundi(c.get("speed", 1.0) * 100), roundi(c.get("rage", 1.0) * 100)], "Harga %d koin" % c.price]])
		2:
			for w in Data.WEAPONS:
				var users := Data.CHARS.filter(func(c): return w.kind in c.get("uses", [])).map(func(c): return c.name)
				out.append([w.name, func(): return load("res://assets/%s" % w.model).instantiate(),
					[w.info, "Damage %d%%  ·  jangkauan %.1f  ·  jeda %.2f dtk" % [roundi(w.damage * 100), w.reach, w.wait], "Harga %d koin" % w.price, "Dipegang oleh: %s" % ", ".join(users)]])
		3:
			out = skills(m)
		4:
			out = [["Kayu", good.bind(m, "wood"), ["Dari menebang pohon. Pohon berkilau memberi 3 kali lipat.", "Harga jual %d koin" % Data.PRICES.wood]],
				["Batu bara", good.bind(m, "coal"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.coal]],
				["Emas", good.bind(m, "gold"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.gold]],
				["Kristal", good.bind(m, "kristal"), ["Hanya di mode Cari Sumber Daya.", "Harga jual %d koin" % Data.PRICES.kristal]],
				["Peti harta", good.bind(m, "peti"), ["Cukup dipukul, tidak perlu Pickaxe.", "Berisi banyak koin."]]]
		5:
			for kind in Data.FOES:
				var f: Dictionary = Data.FOES[kind]
				out.append([f.name, foe_model.bind(m, kind),
					[FOE_NOTES[kind], "Nyawa %d  ·  kecepatan %.1f  ·  %d poin" % [Data.num(f.hp), f.speed, f.points]]])
		6:
			for type in Data.ITEMS:
				var label: String = Meta.gold_name(m.profile) if type == "kapak" else Data.ITEMS[type][1]
				out.append([label.capitalize(), Barang.make.bind("tenaga" if type == "kapak" else type),
						[ITEM_NOTES[type], "Muncul acak di arena. Injak untuk memakai."]])
	return out


static func open(m, tab := 0, chosen := 0) -> void:
	var v: VBoxContainer = m.popup("Cara main · " + TABS[tab], 1120)
	var tabs: BoxContainer = m._box(v, false, 6)
	for i in TABS.size():
		var b: Button = m._button(tabs, TABS[i], open.bind(m, i), "", "gold" if i == tab else "soft")
		b.add_theme_font_size_override("font_size", 16)
	if tab == 0:
		var list: VBoxContainer = m._scroll(v, 440)
		for part in BASICS:
			section(m, list, part[0], part[1])
		return
	var all := entries(m, tab)
	var row: BoxContainer = m._box(v, false, 14)
	var left: VBoxContainer = m._scroll(row, 420)
	left.get_parent().custom_minimum_size.x = 340
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var right: VBoxContainer = m._scroll(row, 420)
	var buttons: Array = []
	# Hanya isi kanan yang diganti, supaya daftar di kiri tidak melompat kembali ke atas.
	var show := func(pick: int) -> void:
		for old in right.get_children():
			old.queue_free()
		var entry: Array = all[pick]
		if tab == 1:
			Screens.preview(m, right, entry[1], m.profile.weapon, Vector2(330, 250))
		elif tab == 3:
			demo(m, right, entry[1][0], entry[1][1], entry[1][2], entry[1][3])
		else:
			thing(m, right, entry[1].call(), Vector2(330, 250))
		section(m, right, entry[0], entry[2])
		if tab == 3:
			for part in RULES:
				section(m, right, part[0], part[1])
		for n in buttons.size():
			buttons[n].theme_type_variation = "Button_main" if n == pick else &""
	for i in all.size():
		var b: Button = m._button(left, all[i][0], show.bind(i))
		b.add_theme_font_size_override("font_size", 19)
		buttons.append(b)
	show.call(clampi(chosen, 0, all.size() - 1))
