# Update terakhir: Rabu, 16/12/2026 23:00 WIB
# Popup "Cara main": penjelasan bergambar 3D untuk karakter, senjata, sumber daya, musuh, dan item.
extends RefCounted

const Screens := preload("res://screens.gd")

const TABS := ["Dasar", "Karakter", "Senjata", "Sumber daya", "Musuh", "Item"]
const BASICS := [
	["Tujuan", ["Tebang pohon, tambang batu, dan kalahkan musuh.", "Mode babak: capai target pohon dalam 60 detik tanpa pingsan untuk membuka babak berikutnya."]],
	["Tombol", ["Joystick kiri: jalan. Geser layar kanan: putar kamera.", "SERANG: otomatis memilih musuh, lalu benda teka-teki, lalu pohon atau batu.", "HINDAR: meluncur dan kebal sebentar. LOMPAT: lewati batang dan peluru.", "JURUS: terisi dari pohon dan musuh.", "Ketuk peta kecil untuk memperbesar.", "PC: WASD, E serang, Q jurus, Spasi lompat, Shift hindar."]],
	["Tanda di layar", ["Cincin merah: sasaran musuh. Kuning: pohon atau batu. Biru: teka-teki.", "Tanda ! di atas musuh: mau memukul, menghindarlah.", "Combo: serang terus tanpa jeda 2 detik, pengali sampai x5."]],
	["Mode", ["Babak Tebang: 60 detik per babak, bos tiap babak kelipatan 3.", "Perburuan Bos: 3 gelombang anak buah lalu bos; menang membuka peta berikutnya.", "Cari Sumber Daya: bebas tanpa batas waktu, ada toko keliling.", "Teka-teki Rimba: peta tersambung lewat portal.", "Bertahan: tanpa batas waktu, bos tiap 60 detik.", "Mabar: lomba skor bersama teman."]],
	["Kalau terputus", ["Keluar tidak sengaja? Buka MAIN, pilih mode yang sama, lalu Lanjutkan.", "Progres bisa dicadangkan di Edit profil, tombol Cadangan."]],
]
const FOE_NOTES := {"kroco": "Pasukan dasar, lemah.", "pencuri": "Lari cepat.", "pendekar": "Lambat tapi tahan.", "lebah": "Terbang, pelurunya tidak bisa dilompati.",
	"zombie": "Sangat tahan, lambat.", "hantu": "Berpindah tiba-tiba.", "vampir": "Pukulannya memulihkan dirinya.", "penyihir": "Menembak dari jauh.",
	"kelelawar": "Terbang dan menghisap darah.", "salju": "Melempar bola salju.", "kaktus": "Berduri dan tahan.", "golem": "Paling tahan.", "bos": "Punya jurus sesuai tema: memanggil anak buah, menghisap darah, atau tembakan beruntun."}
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
static func thing(m, parent: Node, node: Node3D, size: Vector2) -> void:
	var view: SubViewport = Screens.stage(m, parent, size)
	view.add_child(node)
	# samakan besar semua benda: tinggi atau lebar terbesar = 2 satuan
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
	var holder := Node3D.new()
	view.add_child(holder)
	node.reparent(holder, false)
	var fit := 2.6 / maxf(box.get_longest_axis_size(), 0.1)
	holder.scale = Vector3.ONE * fit
	node.position -= box.get_center()
	holder.position.y = 1.0
	var turn := holder.create_tween().set_loops()
	turn.tween_property(holder, "rotation:y", TAU, 5.0).from(0.0)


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
				out.append([c.name, i, [c.info, attack, "Nyawa %d  ·  lari %d%%  ·  jurus %d%%" % [Game.HEARTS + c.get("hearts", 0), roundi(c.get("speed", 1.0) * 100), roundi(c.get("rage", 1.0) * 100)], "Harga %d koin" % c.price]])
		2:
			for w in Data.WEAPONS:
				var users := Data.CHARS.filter(func(c): return w.kind in c.get("uses", [])).map(func(c): return c.name)
				out.append([w.name, func(): return load("res://assets/%s" % w.model).instantiate(),
					[w.info, "Damage %d%%  ·  jangkauan %.1f  ·  jeda %.2f dtk" % [roundi(w.damage * 100), w.reach, w.wait], "Harga %d koin" % w.price, "Dipegang oleh: %s" % ", ".join(users)]])
		3:
			out = [["Kayu", good.bind(m, "wood"), ["Dari menebang pohon. Pohon berkilau memberi 3 kali lipat.", "Harga jual %d koin" % Data.PRICES.wood]],
				["Batu bara", good.bind(m, "coal"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.coal]],
				["Emas", good.bind(m, "gold"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.gold]],
				["Kristal", good.bind(m, "kristal"), ["Hanya di mode Cari Sumber Daya.", "Harga jual %d koin" % Data.PRICES.kristal]],
				["Peti harta", good.bind(m, "peti"), ["Cukup dipukul, tidak perlu Pickaxe.", "Berisi banyak koin."]]]
		4:
			for kind in Data.FOES:
				var f: Dictionary = Data.FOES[kind]
				var look: Array = m.World.BOSSES[0] if kind == "bos" else m.World.FOE_MODELS[kind]
				out.append([f.name, m.world._make_critter.bind(look[2], 1.0) if look[0] == "" else m.World.model.bind(look[0]),
					[FOE_NOTES[kind], "Nyawa %d  ·  kecepatan %.1f  ·  %d poin" % [Data.num(f.hp), f.speed, f.points]]])
		5:
			for type in Data.ITEMS:
				var label: String = Meta.gold_name(m.profile) if type == "kapak" else Data.ITEMS[type][1]
				out.append([label.capitalize(), func():
					var gem := SphereMesh.new()
					return m.World._mesh(gem, Data.ITEMS[type][0], 1.0), [ITEM_NOTES[type], "Muncul acak di arena. Injak untuk memakai."]])
	return out


static func open(m, tab := 0, chosen := 0) -> void:
	var v: VBoxContainer = m.popup("Cara main", 1120)
	var tabs: BoxContainer = m._box(v, false, 6)
	for i in TABS.size():
		var b: Button = m._button(tabs, TABS[i], open.bind(m, i), "", "gold" if i == tab else "soft")
		b.add_theme_font_size_override("font_size", 17)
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
	for i in all.size():
		var b: Button = m._button(left, all[i][0], open.bind(m, tab, i), "", "main" if i == chosen else "soft")
		b.add_theme_font_size_override("font_size", 19)
	var right: VBoxContainer = m._scroll(row, 420)
	var entry: Array = all[chosen]
	if tab == 1:
		Screens.preview(m, right, entry[1], m.profile.weapon, Vector2(330, 250))
	else:
		thing(m, right, entry[1].call(), Vector2(330, 250))
	section(m, right, entry[0], entry[2])
