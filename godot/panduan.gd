# Update terakhir: Minggu, 27/12/2026 01:58 WIB
# Popup "Cara main": penjelasan bergambar 3D untuk karakter, senjata, sumber daya, musuh, dan item.
extends RefCounted

const Screens := preload("res://screens.gd")
const Barang := preload("res://barang.gd")

const Fx := preload("res://fx.gd")
const Hias := preload("res://hias.gd")
# Daftar fitur versi terbaru: satu sumber untuk Info Game, Cara main, dan video rilis.
static func news() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://baru.json"))
	return data if data is Dictionary else {"versi": "", "tanggal": "", "fitur": []}


static func news_lines() -> Array:
	return news().fitur.map(func(f): return "%s: %s." % [f.judul, f.sesudah])


const INFO_TABS := ["Tentang", "Mode", "Perlengkapan", "Markas & Hadiah", "Teman & Progres", "Tanya Jawab", "Yang Baru"]


# Semua isi Info Game: [nomor tab, judul, baris]. Bahasa pemain, angkanya diambil dari tabel game.
static func info_cards() -> Array:
	var out := [
		[0, "Tujuan", ["Jadi penebang terhebat: tebang pohon, tambang batu, kalahkan MUSUH, lalu bangun Markasmu.",
			"Alurnya: main, kumpulkan hasil, bangun dan tingkatkan di Markas, lalu tantang bos yang lebih kuat."]],
		[0, "Versi", ["Versi %s, diperbarui %s." % [news().versi, news().tanggal], "Versi baru bisa dicek di Pengaturan, Cek versi terbaru."]]]
	var names := {"babak": "Babak Tebang", "buru": "Perburuan Bos", "jelajah": "Cari Sumber Daya", "teka": "Teka-teki Rimba", "ekspedisi": "Ekspedisi",
		"gua": "Gua Rahasia", "bertahan": "Bertahan", "raya": "World Boss", "desa": "Desa Rimba", "mabar": "Mabar",
		"kilat": "Tantangan Kilat", "rantai": "Rantai Bos", "api": "Jaga Api Unggun"}
	for id in Data.MODE_INFO:
		out.append([1, names.get(id, id.capitalize()), Data.MODE_INFO[id]])
	out.append_array([
		[1, "Mabar Wi-Fi", ["Semua HP di Wi-Fi atau hotspot yang sama. Satu orang Buat room, yang lain Cari room di Wi-Fi ini.", "MUSUH dan bos dipakai bersama."]],
		[1, "Mabar Online", ["Lewat internet memakai kode room 6 angka.", "Butuh sinyal yang stabil. Tiap pemain punya pohon dan MUSUH-nya sendiri."]],
		[2, "Karakter dan pasif", Data.CHARS.map(func(c): return "%s: %s" % [c.name, Data.PERKS[c.perk]])],
		[2, "Senjata", ["Tiap karakter hanya bisa memakai jenis senjata tertentu. Lihat Bekal, Senjata & jurus.", "Tempa senjata sampai +5 (damage +5% per tingkat) dengan taring, bara, emas, dan kristal.", "Beberapa karakter punya jurus sendiri tanpa senjata."]],
		[2, "Upgrade", ["Dibeli di Toko dengan koin: serangan, nyawa, sepatu, tas, jurus, dan Pickaxe untuk menambang."]],
		[2, "Pohon Skill", ["Naik level memberi poin. Pakai di Bekal, Pohon Skill."] + Data.SKILLS.values().map(func(s): return "%s: %s" % [s[1], s[2]])],
		[2, "Preset", ["Simpan 3 susunan karakter, senjata, peliharaan, dan jimat lalu pakai lagi sekali ketuk.", "Tombol Label memberi nama: Tebang, Bos, Jelajah, atau Gua."]],
		[2, "Ringkasan Kekuatan", ["Bekal, Ringkasan kekuatan: SERANG, laju tebang, kritis, nyawa, lari, JURUS, dan muatan tas beserta asal angkanya."]],
		[2, "Jimat dan Altar", ["Bangun Altar di Markas untuk meracik dan memasang jimat.", "Naikkan Altar untuk jimat lebih kuat dan slot tambahan."]],
		[2, "Pet", ["Bangun Kandang di Markas lalu ajak satu peliharaan."] + Data.PETS.values().map(func(x): return "%s: %s" % [x.name, x.info])],
		[2, "Masakan Dapur", ["Masak satu bekal untuk permainan berikutnya."] + Data.MEALS.values().map(func(x): return "%s: %s" % [x.name, x.info])],
		[2, "Bengkel", ["Buat barang dari bahan, termasuk taring bos."] + Data.RECIPES.values().map(func(x): return "%s: %s. Bahan: %s." % [x.name, x.info, Screens._cost_text(x.cost)])],
		[3, "Pos Penebang", ["Mengumpulkan koin, kayu, dan bara walau game ditutup, paling lama %d jam." % Data.POS_HOURS, "Ambil dengan tombol Kumpulkan."]],
		[3, "Kebun", ["Tanam, tunggu beberapa jam, lalu Panen."]],
		[3, "Misi", ["Harian berganti tiap pukul 00:00, mingguan tiap Senin, misi panjang terus bertambah.", "Tombol Main di tiap misi membawa ke mode yang cocok."]],
		[3, "Login 7 Hari", ["Ambil satu hadiah tiap hari. Hari ke-7 hadiah utamanya."]],
		[3, "Ambil semua", ["Strip di bawah halaman utama mengambil Login, Misi, Pos, dan Kebun sekaligus."]],
		[3, "Gelar, Bingkai, Aura", ["Hanya tampilan. Coba dulu dengan tombol Lihat, lalu Pakai."]],
		[3, "Hiasan Markas", ["Obor dan patung mempercantik Markas. Tidak menambah kekuatan."]],
		[4, "Teman", ["Isi nama di Profil dulu. Di Teman, ketik kode teman lalu Kirim permintaan; temanmu menekan Terima.", "Ketuk teman untuk melihat profilnya."]],
		[4, "Lobi Mabar", ["Siap: tandai kamu sudah siap. Kick: host mengeluarkan pemain. CHAT: kirim pesan cepat.", "Room tanpa pemain lain hangus sendiri; host bisa menekan Perpanjang.", "Bila host keluar atau putus, pemain tertua jadi host dan room lanjut (Wi-Fi maupun Online). Misi bersama: host memilih Ekspedisi atau Gua."]],
		[4, "Simpan dan lanjutkan", ["Keluar di tengah permainan? Buka MAIN, pilih mode yang sama, lalu Lanjutkan.", "Cadangan: Edit Profil, tombol Cadangan. Catat kode pemulihan 16 karakter dan jangan bagikan."]],
		[4, "Tampilan dan kontrol", ["Tombol Tampilan: suara, GRAFIS, FPS, cuaca, dan siang-malam.", "Pengaturan, Atur tombol: geser tombol main. Atur halaman utama: pindah, perbesar, atau sembunyikan bagian menu, termasuk jam.", "Layar berponi: tombol otomatis menjauhi poni."]],
		[5, "Apa arti Saran SERANG?", ["Angka serangan yang disarankan untuk mode itu. Kurang pun boleh mencoba, hanya lebih susah."]],
		[5, "Cara dapat kristal dan taring?", ["Kristal: tambang di Cari Sumber Daya, Gua Rahasia, misi mingguan, dan Login.", "Taring: kalahkan bos (bos yang mengamuk memberi dua), Gua, World Boss, dan misi mingguan."]],
		[5, "Kenapa tidak bisa menambang?", ["Butuh Pickaxe dari Toko. Kalau tas penuh, jual di TOKO atau panggil Kurir Burung."]],
		[5, "MUSUH tidak mempan atau tidak terdorong?", ["Bos dan golem tidak terdorong. Bos yang dijaga anak buah atau punya fase harus dihadapi sampai fasenya lewat."]],
		[5, "Bagaimana melawan bos mengamuk?", ["Perhatikan tanda merah di lantai, menyingkir atau HINDAR.", "Di World Boss, lingkar emas berarti titik lemah: pukul saat itu, kerusakannya 2 kali."]],
		[5, "Sinyal putus di tengah mabar?", ["Game mencoba menyambung lagi. Hasil yang sudah kamu kumpulkan tetap milikmu."]],
		[6, "Versi %s" % news().versi, news_lines()]])
	return out


static func info(m, tab := 0) -> void:
	var v: VBoxContainer = m.popup("Info Game · " + INFO_TABS[tab], 1120)
	var heading: Label = m.overlay.get_meta("pita")
	var tabs: BoxContainer = m._box(v, false, 6)
	for i in INFO_TABS.size():
		var b: Button = m._button(tabs, INFO_TABS[i], info.bind(m, i), "", "gold" if i == tab else "soft")
		b.add_theme_font_size_override("font_size", 15)
	var row: BoxContainer = m._box(v, false, 6)
	var search := LineEdit.new()
	search.placeholder_text = "Cari topik, misalnya: taring, pet, room"
	search.custom_minimum_size.y = 48
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(search)
	var wipe: Button = m._button(row, "×", func():
		search.text = ""
		search.text_changed.emit(""), "", "red")
	wipe.size_flags_horizontal = Control.SIZE_SHRINK_END
	wipe.custom_minimum_size = Vector2(56, 48)
	var list: VBoxContainer = m._scroll(v, 420)
	var fill := func(query: String) -> void:
		var q := query.strip_edges()
		for old in list.get_children():
			old.queue_free()
		var found := find_cards(info_cards(), tab, q)
		heading.text = "Info Game · " + (INFO_TABS[tab] if q == "" else "Hasil cari: \"%s\" (%d topik)" % [q, found.size()])
		wipe.visible = q != ""
		for i in tabs.get_child_count():  # selama mencari tidak ada tab yang menyala
			tabs.get_child(i).theme_type_variation = "Button_gold" if i == tab and q == "" else ""
		if q == "" and tab == 0:
			_about(m, list)
		for card in found:
			if q == "":
				section(m, list, card[1], card[2])
			else:
				_hit(m, list, card[1], card[2], q)
		if found.is_empty():
			m._label(list, "Tidak ada topik yang cocok.", 19)
	search.text_changed.connect(fill)
	fill.call("")


# Ringkasan isi game, angkanya diambil dari data.gd.
static func counts() -> Array:
	var modes := 0
	for group in Data.MODE_GROUPS:
		modes += group[1].size()
	return [["flag", "%d kartu mode" % modes], ["sosial", "%d karakter" % Data.CHARS.size()], ["pedang", "%d senjata" % Data.WEAPONS.size()],
		["kill", "%d MUSUH" % (Data.FOES.size() - 1)], ["mahkota", "%d bos" % Data.THEMES.size()]]


static func _about(m, list: VBoxContainer) -> void:
	var card: VBoxContainer = m._card(list, m.CARD)
	m._label(card, "Isi game", 22, false, m.GOLD)
	card.add_child(Hias.chips(counts().map(func(c): return [c[0] if c[0] != "flag" else "trophy", c[1]])))
	var go: BoxContainer = m._box(card, false, 10)
	m._button(go, "Cara main", open.bind(m), "book-open", "main")
	m._button(go, "Daftar mode", info.bind(m, 1), "play", "blue")
	m._button(go, "Yang Baru", info.bind(m, INFO_TABS.size() - 1), "info", "gold")


# Teks BBCode dengan kata yang dicari disorot kuning (tanpa membedakan huruf besar kecil).
static func mark(text: String, query: String) -> String:
	var out := ""
	var at := 0
	var low := text.to_lower()
	var q := query.to_lower()
	while q != "":
		var found := low.find(q, at)
		if found < 0:
			break
		out += _plain(text.substr(at, found - at)) + "[bgcolor=#fde047][color=#1e1b4b]" + _plain(text.substr(found, q.length())) + "[/color][/bgcolor]"
		at = found + q.length()
	return out + _plain(text.substr(at))


static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")


static func _hit(m, list: Node, title: String, lines: Array, query: String) -> void:
	var card: VBoxContainer = m._card(list, m.CARD)
	for i in lines.size() + 1:
		var words := RichTextLabel.new()
		words.bbcode_enabled = true
		words.fit_content = true
		words.scroll_active = false
		words.mouse_filter = Control.MOUSE_FILTER_PASS
		words.add_theme_font_size_override("normal_font_size", 22 if i == 0 else 18)
		words.add_theme_color_override("default_color", m.GOLD if i == 0 else m.INK)
		words.text = mark(title, query) if i == 0 else "•  " + mark(lines[i - 1], query)
		card.add_child(words)


# Tanpa kata cari: isi tab itu. Dengan kata cari: semua tab yang cocok.
static func find_cards(cards: Array, tab: int, query: String) -> Array:
	var q := query.strip_edges().to_lower()
	return cards.filter(func(c): return c[0] == tab if q == "" else q in (c[1] + " " + " ".join(c[2])).to_lower())


const TABS := ["Dasar", "Karakter", "Senjata", "Jurus", "Sumber daya", "MUSUH", "Item"]
# Putaran senjata dan jurus karakter: [jenis animasi, keterangan, angka]
const SPINS := [["Kapak", "Bilah kapak menyapu semua di sekitar."], ["Pedang", "Tebasan pedang berputar."], ["Belati", "Pusaran belati."],
	["Tongkat", "Lingkaran tenaga sihir."], ["Panah", "Panah berputar ke segala arah."]]
const JURUS_NOTES := {"akar": "Duri akar tumbuh dan mengikat MUSUH 3 detik. Jangkauan 9.", "koin": "Hujan koin: melukai dan menjatuhkan koin. Jangkauan 5.5.",
	"auman": "Gelombang suara: MUSUH kaget 2 detik, nyawa pulih 2. Jangkauan 5.5.", "isap": "Menyedot darah: pulih 1 nyawa per MUSUH, paling banyak 3. Jangkauan 5.5.",
	"arwah": "Arwah pelindung: kebal 8 detik. Jangkauan 5.5.", "gempa": "Batu menyembul berlapis. Jangkauan 9.",
	"jerat": "Akar menjerat semua MUSUH 3,5 detik dan melukai mereka pelan-pelan, plus 2-3 koin. Jangkauan 9.",
	"seismik": "MUSUH terpental dan semua batu serta tambang di sekitar langsung pecah. Jangkauan 9.",
	"keris": "Tiga tusukan keris: MUSUH di sekitar terluka berat dan kaget 2,5 detik, kamu kebal 3 detik. Jangkauan 9."}
const RULES := [["Cara mengisi", ["JURUS terisi dari pohon tumbang, batu pecah, dan MUSUH kalah.", "Hindar Sempurna langsung mengisi 20%.", "Saat penuh, tekan tombol JURUS."]]]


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
	["Reaksi unsur", ["BAKAR dari tong, bom, atau Sapuan Berat busur. BEKU dari jam beku atau Sapuan Berat tongkat sihir. AKAR dari jurus Akar.", "BAKAR + AKAR: MELEDAK! melukai MUSUH sekitar (40 sampai 80 menurut level).", "BAKAR + BEKU: UAP! kabut panas, MUSUH sekitar melambat 2,5 detik.", "Hantam MUSUH BEKU dengan Sapuan Berat atau JURUS: PECAH! kerusakan dobel."]],
	["Link undangan Mabar", ["Di lobi (host atau tamu) dan menu Jeda: Bagikan Link atau Salin Undangan. Tautannya bisa diketuk di WhatsApp.", "Teman: salin pesannya, buka Sosial, Mabar, tekan Tempel & Gabung. Kode 6 angka juga bisa.", "Teman yang belum punya game mengunduh APK dari tautan di pesan."]],
	["Jaga Api bersama", ["Di lobi Mabar (Wi-Fi atau online): tombol Jaga Api, 2 sampai 4 pemain.", "Kayu dan bara satu persediaan, api dan tapak dipakai bersama.", "Peti suplai muncul di gelombang 4, 7, 10: bagi tugas menjaga api dan mengambil peti.", "Teman pingsan: berdiri di dekatnya, tahan SERANG."]],
	["Sapuan Berat dan MUSUH taktis", ["Pukulan ke-3 beruntun: kerusakan +40%, mendorong, dan memecahkan perisai.", "Tameng Rimba: HINDAR lalu pukul dari samping, atau pecahkan perisainya.", "Dukun Kabut: serbu lebih dulu, ia menyembuhkan teman-temannya."]],
	["Arena dan peringkat", ["Peti Terkutuk: kalahkan 3 MUSUH dalam 15 detik untuk hadiah besar.", "Pohon Kuno: 12 kayu dan satu barang.", "Layar hasil memberi Peringkat Gaya S sampai C dari caramu bermain."]],
	["Asah Jurus dan Penguasaan", ["Karakter tanpa senjata diasah sampai +5 di Bekal, Karakter (biaya sama dengan Tempa).", "Tiap karakter punya Penguasaan bintang 1 sampai 5 dari pohon dan MUSUH; tiap naik memberi koin sekali.", "Bintang 5: serang dan jurus karakter itu +5%."]],
	["Tujuan", ["Tebang pohon, tambang batu, dan kalahkan MUSUH.", "Mode babak: capai target pohon dalam 60 detik tanpa pingsan untuk membuka babak berikutnya."]],
	["Tombol", ["Joystick kiri: jalan. Geser layar kanan: putar kamera.", "SERANG: otomatis memilih MUSUH, lalu benda teka-teki, lalu pohon atau batu.", "HINDAR: meluncur dan kebal sebentar. LOMPAT: lewati batang, peluru, dan gelombang bos.", "Hindar Sempurna: tekan HINDAR tepat sebelum pukulan di lingkaran merah, JURUS +20%.", "JURUS: terisi dari pohon dan MUSUH.", "Ketuk peta kecil untuk memperbesar.", "PC: WASD, E serang, Q jurus, Spasi lompat, Shift hindar."]],
	["Tanda di layar", ["Cincin merah: sasaran MUSUH. Kuning: pohon atau batu. Biru: teka-teki.", "Tanda ! di atas MUSUH: mau memukul, menghindarlah.", "Combo: serang terus tanpa jeda 2 detik, pengali sampai x5.", "Demam Rimba: tahan combo x5 4 detik atau 2 Hindar Sempurna; bar di bawah SERANG menunjukkan kemajuannya."]],
	["Markas dan ekonomi", ["Markas: bangun Pos Penebang (koin saat game ditutup), Dapur (bekal), dan Altar (jimat).", "Cari Sumber Daya: tas terbatas dan tambang habis tidak tumbuh lagi.", "Tiap 90 detik bisa muncul Pohon Emas, Kristal Meteor, atau Pedagang."]],
	["Mode", ["Babak Tebang: 60 detik per babak, bos tiap babak kelipatan 3.", "Perburuan Bos: 3 gelombang anak buah lalu bos; menang membuka peta berikutnya.", "Cari Sumber Daya: bebas tanpa batas waktu, ada toko keliling.", "Teka-teki Rimba: peta tersambung lewat portal.", "Bertahan: tanpa batas waktu, bos tiap 60 detik.", "Rantai Bos: 3 atau 5 bos beruntun dengan berkah. Jaga Api Unggun: bangun pertahanan, bos mini tiap 5 gelombang. Tantangan Kilat: 90 detik, berganti tiap hari.", "Mabar: lomba skor bersama teman."]],
	["Fitur lain", ["Berkah Gua: sesudah ruang 1 sampai 3 pilih satu kekuatan tambahan.", "World Boss: tiga fase; pukul saat lingkar emas menyala. Menang membuka tingkat Keras lalu Mimpi Buruk.",
		"Bekal: Preset dan Ringkasan kekuatan. MAIN: ketuk bintang untuk menyematkan mode favorit.", "Login 7 Hari ada di Prestasi. Lobi Mabar: Siap, CHAT, dan room hangus otomatis.",
		"Tombol Tampilan di kiri atas: suara, GRAFIS, cuaca, siang-malam.", "Penjelasan lengkap: Pengaturan, Info Game."]],
	["Kalau terputus", ["Keluar tidak sengaja? Buka MAIN, pilih mode yang sama, lalu Lanjutkan.", "Progres bisa dicadangkan di Edit profil, tombol Cadangan."]],
]
const FOE_NOTES := {"tameng": "Perisai depannya menahan 60% pukulan.", "dukun": "Menyembuhkan MUSUH lain tiap 6 detik; tidak memukul.", "kroco": "Pasukan dasar, lemah.", "pencuri": "Lari cepat.", "pendekar": "Lambat tapi tahan.", "lebah": "Terbang, pelurunya tidak bisa dilompati.",
	"zombie": "Sangat tahan, lambat.", "hantu": "Berpindah tiba-tiba.", "vampir": "Pukulannya memulihkan dirinya.", "penyihir": "Menembak dari jauh.",
	"kelelawar": "Terbang dan menghisap darah.", "salju": "Melempar bola salju.", "kaktus": "Berduri dan tahan.", "golem": "Paling tahan.", "akar": "Kebal terdorong. Tiap 8 detik menghentak: lingkaran merah di bawah kakimu, HINDAR atau LOMPAT. Jatuhkan kayu dan batu bara.", "kera": "Berputar di sekitarmu dan melempar kelapa. Yang kena bisa kehilangan koin di tas. Paling mudah dikalahkan dari jauh atau dengan jerat akar.", "bos": "Punya jurus sesuai tema: memanggil anak buah, menghisap darah, atau tembakan beruntun."}
const BAHAN := {"tulang": "Tulang", "daging": "Daging", "hantu": "Gaib", "serangga": "Serangga", "batu": "Batu", "kayu": "Kayu", "salju": "Salju", "bos": "Bos"}
# [pola serang, cara melawan, jarahan]
const FOE_CARDS := {"tameng": ["Maju di balik perisai lalu memukul", "HINDAR lalu tebas dari samping; Sapuan Berat, JURUS, tong, atau Togar memecahkan perisai", "Koin"],
	"dukun": ["Menjaga jarak, menyembuhkan teman (garis cahaya)", "Serbu dia lebih dulu", "Koin"], "kroco": ["Mendekat lalu memukul", "Pukul mundur saat tanda !", "Koin"], "pencuri": ["Lari cepat lalu menusuk", "Tunggu ia datang, jangan dikejar", "Koin"],
	"pendekar": ["Tebasan berat", "HINDAR saat tanda !, lalu balas", "Koin"], "lebah": ["Menembak sambil terbang", "Peluru tidak bisa dilompati: bergerak ke samping", "Koin"],
	"zombie": ["Pukulan lambat", "Pukul lalu mundur, ulangi", "Koin"], "hantu": ["Berpindah mendadak", "Jangan diam di satu tempat", "Koin"],
	"vampir": ["Memukul dan memulihkan diri", "Habisi cepat, jangan kena pukul", "Koin"], "penyihir": ["Menembak dari jauh", "Dekati sambil zig-zag", "Koin"],
	"kelelawar": ["Menukik dan menggigit", "HINDAR saat ia turun", "Koin"], "salju": ["Melempar bola salju", "Lompati atau geser", "Koin"],
	"kaktus": ["Menyembur duri", "Menjauh saat ia mengembang", "Koin"], "golem": ["Hentakan dua tangan", "Keluar dari lingkaran merah; tidak terdorong", "Koin"],
	"akar": ["Menghentak di bawah kakimu", "HINDAR atau LOMPAT", "Koin, kayu, batu bara"], "kera": ["Melempar kelapa sambil berputar", "Jerat akar atau serang jarak jauh", "Koin; bisa mencuri isi tas"],
	"bos": ["Jurus sesuai peta", "Baca tanda di lantai, pukul sesudah jurus", "Koin banyak dan taring"]}


# Semua musuh biasa lalu bos tiap peta: [kunci, nama, jenis, tema].
static func foe_list() -> Array:
	var out := []
	for kind in Data.FOES:
		if kind != "bos":
			out.append([kind, Data.FOES[kind].name, kind, 0])
	for theme in Data.THEMES.size():
		out.append(["bos%d" % theme, "Bos " + Data.THEMES[theme].name, "bos", theme])
	return out


static var foe_move := "auto"  # pratinjau musuh: auto, diam, jalan, serang


static func foe_view(m, parent: Node, entry: Array) -> void:
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(holder)
	var stage_box := VBoxContainer.new()
	holder.add_child(stage_box)
	var draw := func() -> void:
		for old in stage_box.get_children():
			old.queue_free()
		var shape: Node3D = foe_model(m, entry[2], entry[3])
		var spin: Node3D = thing(m, stage_box, shape, Vector2(420, 215), false)
		spin.scale *= 1.3  # panggung pendek: model diperbesar supaya tetap jelas
		Screens._animate_preview(m, stage_box, shape, entry, foe_move)
		var window: Control = stage_box.get_child(stage_box.get_child_count() - 1)
		window.mouse_filter = Control.MOUSE_FILTER_STOP  # geser jari memutar musuh
		window.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and is_instance_valid(spin):
				spin.rotation.y += e.relative.x * 0.012)
	var moves: BoxContainer = m._box(holder, false, 8)
	var buttons := []
	for move in [["auto", "Otomatis"], ["diam", "Diam"], ["jalan", "Jalan"], ["serang", "Serang !"]]:
		var b := Button.new()
		b.text = move[1]
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.theme_type_variation = "Button_main" if foe_move == move[0] else &""
		moves.add_child(b)
		buttons.append(b)
		b.pressed.connect(func():
			foe_move = move[0]
			Sfx.play("tap")
			for i in buttons.size():
				buttons[i].theme_type_variation = "Button_main" if buttons[i] == b else &""
			draw.call())
	draw.call()
	var f: Dictionary = Data.FOES[entry[2]]
	var card: Array = FOE_CARDS[entry[2]]
	var bahan: String = "Bahan: " + BAHAN.get(Sfx.MATERIAL.get(entry[2], "daging"), "Daging")
	if entry[2] == "bos":
		bahan = "Tipe: Bos · " + BOS_BAHAN[entry[3]]
	var badges := Hias.chips([["kill", bahan], ["kapak", "Nyawa %d" % Data.num(f.hp)], ["jejak", "Kecepatan %s" % Meta.koma(f.speed, 1)]])
	holder.add_child(badges)
	section(m, holder, entry[1], ([] if entry[2] == "bos" else [FOE_NOTES[entry[2]]]) + ["Serangan: " + card[0], "Cara melawan: " + card[1], "Jarahan: " + card[2]])


# Bahan tubuh bos tiap tema (urutan Data.THEMES).
const BOS_BAHAN := ["Tulang", "Daging", "Tulang", "Daging", "Salju", "Kayu", "Batu"]

const ITEM_NOTES := {"kapak": "Senjatamu berubah emas 8 detik: pohon dan MUSUH biasa tumbang sekali pukul.", "sepatu": "Lari lebih cepat 8 detik.",
	"jam": "Tambah waktu 10 detik (mode babak).", "hati": "Pulih 1 nyawa.", "magnet": "Koin tertarik mendekat 8 detik.", "perisai": "Kebal 8 detik.",
	"beku": "MUSUH membeku 5 detik.", "bom": "Melukai semua MUSUH.", "ganda": "Koin dua kali lipat 10 detik."}


# Kartu berjudul berisi butir-butir: dipakai juga untuk popup lain yang penuh teks.
static func section(m, list: Node, title: String, lines: Array) -> void:
	var card: VBoxContainer = m._card(list, m.CARD)
	m._label(card, title, 22, false, m.GOLD)
	for line in lines:
		m._label(card, "•  " + line, 18, false)


# Benda 3D berputar di jendela kecil.
static func thing(m, parent: Node, node: Node3D, size: Vector2, spin := true) -> Node3D:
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
		return holder
	var turn := holder.create_tween().set_loops()
	turn.tween_property(holder, "rotation:y", TAU, 5.0).from(0.0)
	return holder


static func foe_model(m, kind: String, theme := 0) -> Node3D:
	var look: Array = m.World.BOSSES[theme] if kind == "bos" else m.World.FOE_MODELS[kind]
	if look[0] == "":
		return m.world._make_critter(look[2], 1.0)
	var shape: Node3D = m.World.model(look[0])
	m.World.tint(shape, look[0])
	if look[2] == "skel":
		m.World.arm_foe(shape, kind)
	if kind == "tameng":
		shape.add_child(m.World.shield_shape())
	return shape


static func good(m, kind: String) -> Node3D:
	match kind:
		"wood":
			return m.World.model("log_stack")
		"peti":
			return m.World.model("old/pirate/chest")
		"pohon":
			return m.World.model("tree_oak")
	if kind in ["gold", "kristal"]:
		return Barang.ore(kind)
	var rock: Node3D = m.World.model("old/chars/rock-b")
	for part in rock.find_children("*", "MeshInstance3D", true, false):
		part.material_override = m.World._paint(Color("71717a"))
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
					[w.info, "Damage %d%%  ·  jangkauan %s  ·  jeda %s dtk" % [roundi(w.damage * 100), Meta.koma(w.reach, 1), Meta.koma(w.wait)], "Harga %d koin" % w.price, "Dipegang oleh: %s" % ", ".join(users)]])
		3:
			out = skills(m)
		4:
			out = [["Kayu", good.bind(m, "wood"), ["Dari menebang pohon. Pohon berkilau memberi 3 kali lipat.", "Harga jual %d koin" % Data.PRICES.wood]],
				["Batu bara", good.bind(m, "coal"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.coal]],
				["Emas", good.bind(m, "gold"), ["Ditambang, wajib punya Pickaxe.", "Harga jual %d koin" % Data.PRICES.gold]],
				["Kristal", good.bind(m, "kristal"), ["Hanya di mode Cari Sumber Daya.", "Harga jual %d koin" % Data.PRICES.kristal]],
				["Peti harta", good.bind(m, "peti"), ["Cukup dipukul, tidak perlu Pickaxe.", "Berisi banyak koin."]]]
		5:
			for foe in foe_list():
				out.append([foe[1], foe, []])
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
		section(m, list, "Baru di versi " + news().versi, news_lines())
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
		if tab == 5:
			foe_view(m, right, entry[1])
			for n in buttons.size():
				buttons[n].theme_type_variation = "Button_main" if n == pick else &""
			var space := Control.new()  # jarak supaya baris terakhir tidak menempel tepi
			space.custom_minimum_size.y = 26
			right.add_child(space)
			(func():
				if is_instance_valid(left) and is_instance_valid(buttons[pick]):
					left.get_parent().ensure_control_visible(buttons[pick])).call_deferred()
			return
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
