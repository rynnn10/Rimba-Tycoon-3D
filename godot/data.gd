# Update terakhir: Minggu, 27/12/2026 01:58 WIB
# Semua angka dan daftar game. Ubah keseimbangan permainan di sini.
class_name Data
extends RefCounted

# hp, speed, points, lalu perilaku khusus
const FOES := {
	"kroco": {"name": "Kerangka", "hp": 2.0, "speed": 2.4, "points": 20},
	"pencuri": {"name": "Pencuri", "hp": 2.0, "speed": 3.9, "points": 30},
	"pendekar": {"name": "Pendekar", "hp": 4.0, "speed": 1.9, "points": 50},
	"lebah": {"name": "Lebah", "hp": 1.0, "speed": 4.3, "points": 15, "flies": true},
	"zombie": {"name": "Zombie", "hp": 6.0, "speed": 1.3, "points": 60},
	"hantu": {"name": "Hantu", "hp": 3.0, "speed": 2.1, "points": 60, "blink": true},
	"vampir": {"name": "Vampir", "hp": 5.0, "speed": 2.8, "points": 80, "drain": true},
	"penyihir": {"name": "Penyihir", "hp": 3.0, "speed": 1.6, "points": 70, "ranged": true},
	"kelelawar": {"name": "Kelelawar", "hp": 2.0, "speed": 3.6, "points": 40, "flies": true, "drain": true},
	"salju": {"name": "Boneka Salju", "hp": 4.0, "speed": 1.2, "points": 70, "ranged": true},
	"kaktus": {"name": "Kaktus Hidup", "hp": 5.0, "speed": 2.0, "points": 60},
	"golem": {"name": "Golem Batu", "hp": 10.0, "speed": 1.1, "points": 120},
	"akar": {"name": "Golem Akar", "hp": 18.0, "speed": 0.9, "points": 200, "heavy": true},  # kebal pental, jurus Hentakan Bumi tiap 8 detik
	"kera": {"name": "Kera Penjarah", "hp": 3.0, "speed": 4.2, "points": 60, "ranged": true, "orbit": true},  # berputar di sekitar pemain, melempar kelapa
	"tameng": {"name": "Tameng Rimba", "hp": 8.0, "speed": 1.8, "points": 100, "shield": true},  # perisai depan: tahan 60% sampai dipecah
	"dukun": {"name": "Dukun Kabut", "hp": 4.0, "speed": 1.7, "points": 90, "support": true},  # menyembuhkan musuh lain, tidak memukul
	"bos": {"name": "BOS", "hp": 14.0, "speed": 1.7, "points": 300},
}

# tiap tema dipakai 3 babak; urutan "foes" = urutan musuh terbuka
const THEMES := [
	{"name": "Hutan", "foes": ["kroco", "pencuri", "lebah", "pendekar", "kera", "akar"], "boss": "summon",
		"ground": ["35702c", "4c9338", "7cb342"], "sky": ["2563eb", "f7b77a"]},
	{"name": "Kuburan", "foes": ["zombie", "kroco", "hantu", "vampir"], "boss": "drain",
		"ground": ["2b2f3a", "454b52", "5f6b5a"], "sky": ["1e1b4b", "7c6f9b"]},
	{"name": "Bajak Laut", "foes": ["pencuri", "penyihir", "pendekar", "lebah", "kera"], "boss": "volley",
		"ground": ["c2a163", "d9bd7f", "ead39c"], "sky": ["0369a1", "bae6fd"]},
	{"name": "Pasar", "foes": ["zombie", "lebah", "penyihir", "vampir"], "boss": "summon",
		"ground": ["7a6a58", "978675", "b3a291"], "sky": ["b45309", "fde68a"]},
	{"name": "Salju", "foes": ["salju", "kroco", "pendekar", "kelelawar"], "boss": "volley",
		"ground": ["c9d8ea", "e2ecf7", "ffffff"], "sky": ["1d4ed8", "dbeafe"]},
	{"name": "Gurun", "foes": ["kaktus", "pencuri", "golem", "lebah"], "boss": "summon",
		"ground": ["b7652f", "d8883f", "e9a85c"], "sky": ["7c2d12", "fdba74"]},
	{"name": "Gua", "foes": ["kelelawar", "golem", "penyihir", "hantu", "akar"], "boss": "drain",
		"ground": ["1f2233", "333a52", "49506b"], "sky": ["0b1020", "3b3f6b"]},
]

# Petualangan: peta saling bersebelahan di grid. Indeks 0 = awal.
const MAPS := [
	{"name": "Desa Hutan", "theme": 0, "puzzle": "urutan", "at": Vector2i(0, 2)},
	{"name": "Kuburan Tua", "theme": 1, "puzzle": "tuas", "at": Vector2i(1, 2)},
	{"name": "Rimba Dalam", "theme": 0, "puzzle": "kunci", "at": Vector2i(2, 2)},
	{"name": "Pantai Karam", "theme": 2, "puzzle": "balok", "at": Vector2i(2, 1)},
	{"name": "Pasar Hantu", "theme": 3, "puzzle": "angka", "at": Vector2i(1, 1)},
	{"name": "Padang Gurun", "theme": 5, "puzzle": "tuas", "at": Vector2i(0, 1)},
	{"name": "Puncak Salju", "theme": 4, "puzzle": "balok", "at": Vector2i(0, 0)},
	{"name": "Gua Kristal", "theme": 6, "puzzle": "urutan", "at": Vector2i(1, 0)},
	{"name": "Benteng Akhir", "theme": 6, "puzzle": "angka", "at": Vector2i(2, 0), "boss": true},
]
# Ekspedisi: rantai zona panjang bergaya RPG. Tiap zona satu persegi panjang (half = setengah lebar, setengah panjang).
# type: gerbang (kalahkan `quota` musuh dulu), cabang/jalur (pilih jalan), teka (selesaikan teka-teki), kemah (api unggun + titik simpan), bos.
# next: [zona tujuan, nama gerbang, (biaya kayu untuk jembatan)]. Tambah ekspedisi baru cukup dengan menambah satu blok di sini.
# npc: {quest "kayu" (serahkan `need` kayu) atau "bunuh" (kalahkan `need` musuh `foe`), reward {coins, chest, buff}}.
const EXPEDITIONS := [
	{"name": "Rimba Terlarang", "need": -1, "level": 3, "reward": 400, "zones": [
		{"name": "Tepi Gerbang", "type": "gerbang", "theme": 0, "trees": 14, "ores": ["batu_bara", "emas"], "foes": ["kroco", "kera"], "quota": 4,
			"npc": {"quest": "kayu", "need": 10, "say": "Gerobakku rusak. Bawakan aku 10 kayu, nanti kuberi hadiah!", "reward": {"coins": 80, "chest": 1}},
			"story": "Kabut menggantung di mulut rimba. Seorang penebang melambai dari kejauhan.", "next": [[1, "Ke Lembah Akar"]]},
		{"name": "Lembah Akar", "type": "cabang", "theme": 0, "trees": 10, "ores": ["batu_bara"], "foes": ["pendekar", "akar"],
			"story": "Akar-akar raksasa menyilang jalan. Ada dua jalur di depan.", "next": [[2, "Jalur Atas (peti)"], [3, "Jalur Bawah (jembatan 5 kayu)", 5]]},
		{"name": "Jalur Atas", "type": "jalur", "theme": 0, "trees": 8, "ores": ["emas", "retak"], "chests": 3, "lvl": 2, "foes": ["pendekar", "kera", "akar"],
			"story": "Banyak MUSUH berjaga, tapi peti-peti berkilau di antara pepohonan.", "next": [[4, "Ke Kuil Lumut"]]},
		{"name": "Jalur Bawah", "type": "jalur", "theme": 0, "trees": 26, "ores": ["batu_bara", "batu_bara", "batu_bara", "batu_bara"], "foes": ["lebah", "kroco"],
			"story": "Jalur aman di tepi sungai. Kayu dan batu bara berlimpah.", "next": [[4, "Ke Kuil Lumut"]]},
		{"name": "Kuil Lumut", "type": "teka", "puzzle": "urutan", "theme": 0, "trees": 4, "ores": [], "foes": ["kroco", "lebah"],
			"story": "Kuil tua berlumut. Cahaya kristalnya bergerak seperti bernapas.", "next": [[5, "Ke Kemah Sunyi"]]},
		{"name": "Kemah Sunyi", "type": "kemah", "theme": 0, "trees": 4, "ores": ["retak"], "half": Vector2(15, 24),
			"npc": {"quest": "bunuh", "foe": "kera", "need": 3, "say": "Kera-kera mencuri tasku! Kalahkan 3 Kera Penjarah.", "reward": {"coins": 60, "buff": true}},
			"story": "Sisa perkemahan penambang. Api unggunnya masih hangat.", "next": [[6, "Ke Jantung Rimba"]]},
		{"name": "Jantung Rimba", "type": "bos", "theme": 0, "trees": 6, "ores": [], "half": Vector2(22, 30), "foes": ["kroco", "pendekar"],
			"story": "Suara geraman dari balik kabut. Raja Rimba menunggu.", "next": []}]},
	{"name": "Makam Sunyi", "need": 0, "level": 6, "reward": 700, "zones": [
		{"name": "Gerbang Makam", "type": "gerbang", "theme": 1, "trees": 8, "ores": ["batu_bara", "emas"], "foes": ["zombie", "kroco"], "quota": 5,
			"npc": {"quest": "kayu", "need": 8, "say": "Peti matiku butuh peti kayu. Bawakan 8 kayu.", "reward": {"coins": 100, "chest": 1}},
			"story": "Nisan miring menyambutmu. Angin membawa bisikan.", "next": [[1, "Ke Lorong Tulang"]]},
		{"name": "Lorong Tulang", "type": "cabang", "theme": 1, "trees": 6, "ores": ["batu_bara"], "foes": ["hantu", "zombie"],
			"story": "Lorong bercabang. Kiri ramai penjaga, kanan perlu jembatan kayu.", "next": [[2, "Jalur Atas (peti)"], [3, "Jalur Bawah (jembatan 6 kayu)", 6]]},
		{"name": "Jalur Atas", "type": "jalur", "theme": 1, "trees": 6, "ores": ["emas", "retak"], "chests": 3, "lvl": 2, "foes": ["vampir", "hantu"],
			"story": "Para penjaga makam bangkit.", "next": [[4, "Ke Ruang Tuas"]]},
		{"name": "Jalur Bawah", "type": "jalur", "theme": 1, "trees": 20, "ores": ["batu_bara", "batu_bara", "batu_bara"], "foes": ["kroco", "zombie"],
			"story": "Jalur sunyi di bawah makam.", "next": [[4, "Ke Ruang Tuas"]]},
		{"name": "Ruang Tuas", "type": "teka", "puzzle": "tuas", "theme": 1, "trees": 3, "ores": [], "foes": ["hantu", "kroco"],
			"story": "Lima tuas batu, semuanya harus menyala.", "next": [[5, "Ke Kemah Lilin"]]},
		{"name": "Kemah Lilin", "type": "kemah", "theme": 1, "trees": 3, "ores": ["retak"], "half": Vector2(15, 24),
			"npc": {"quest": "bunuh", "foe": "zombie", "need": 3, "say": "Zombie mengganggu tidurku. Kalahkan 3 zombie.", "reward": {"coins": 90, "buff": true}},
			"story": "Lilin-lilin menyala sendiri. Tempat beristirahat yang aneh tapi aman.", "next": [[6, "Ke Takhta Malam"]]},
		{"name": "Takhta Malam", "type": "bos", "theme": 1, "trees": 4, "ores": [], "half": Vector2(22, 30), "foes": ["zombie", "vampir"],
			"story": "Sang bangsawan malam bangkit dari takhtanya.", "next": []}]},
	{"name": "Gurun Kutukan", "need": 1, "level": 9, "reward": 1000, "zones": [
		{"name": "Oasis Layu", "type": "gerbang", "theme": 5, "trees": 8, "ores": ["emas", "batu_bara"], "foes": ["kaktus", "pencuri"], "quota": 5,
			"npc": {"quest": "bunuh", "foe": "kaktus", "need": 3, "say": "Kaktus liar menutup sumur. Kalahkan 3 kaktus.", "reward": {"coins": 120, "chest": 1}},
			"story": "Oasis yang kering. Pasir bergerak sendiri di kejauhan.", "next": [[1, "Ke Persimpangan Pasir"]]},
		{"name": "Persimpangan Pasir", "type": "cabang", "theme": 5, "trees": 6, "ores": ["emas"], "foes": ["golem", "kaktus"],
			"story": "Dua jalan di antara bukit pasir.", "next": [[2, "Jalur Atas (peti)"], [3, "Jalur Bawah (jembatan 6 kayu)", 6]]},
		{"name": "Jalur Atas", "type": "jalur", "theme": 5, "trees": 4, "ores": ["emas", "retak"], "chests": 3, "lvl": 2, "foes": ["golem", "pencuri"],
			"story": "Golem batu berjaga di antara harta.", "next": [[4, "Ke Reruntuhan"]]},
		{"name": "Jalur Bawah", "type": "jalur", "theme": 5, "trees": 18, "ores": ["emas", "batu_bara", "batu_bara"], "foes": ["lebah", "kaktus"],
			"story": "Jalur teduh dekat tebing.", "next": [[4, "Ke Reruntuhan"]]},
		{"name": "Reruntuhan", "type": "teka", "puzzle": "angka", "theme": 5, "trees": 3, "ores": [], "foes": ["pencuri", "kaktus"],
			"story": "Batu-batu berangka. Urutkan dari yang terkecil.", "next": [[5, "Ke Kemah Oasis"]]},
		{"name": "Kemah Oasis", "type": "kemah", "theme": 5, "trees": 3, "ores": ["retak"], "half": Vector2(15, 24),
			"npc": {"quest": "kayu", "need": 8, "say": "Dingin malam di gurun. Bawakan 8 kayu untuk api.", "reward": {"coins": 120, "buff": true}},
			"story": "Api unggun di bawah bintang. Saatnya bersiap.", "next": [[6, "Ke Piramida"]]},
		{"name": "Piramida Duri", "type": "bos", "theme": 5, "trees": 4, "ores": [], "half": Vector2(22, 30), "foes": ["golem", "kaktus"],
			"story": "Firaun duri terbangun. Ini ujung perjalanan.", "next": []}]},
]
# Kedalaman tiap zona dari zona 0 (jalan terpendek lewat `next`), untuk menggambar Peta Jalur.
static func exp_depths(id: int) -> Array:
	var zones: Array = EXPEDITIONS[id].zones
	var depth := []
	depth.resize(zones.size())
	depth.fill(-1)
	depth[0] = 0
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		for n in zones[i].next:
			if depth[int(n[0])] < 0:
				depth[int(n[0])] = depth[i] + 1
				queue.append(int(n[0]))
	return depth


const EXP_HALF := Vector2(18, 40)  # ukuran zona bawaan
const EXP_BUFF := 1.2  # serangan x1.2 dari hadiah NPC, sampai ekspedisi tamat
const CAMP_HEAL := 2  # nyawa dipulihkan api unggun
const PORTAL_AT := {Vector2i(0, -1): Vector2(0, -19), Vector2i(0, 1): Vector2(0, 19), Vector2i(1, 0): Vector2(19, 0), Vector2i(-1, 0): Vector2(-19, 0)}
const MAP_REWARD := 120


# World Boss: satu bos raksasa, berganti tiap minggu (mengikuti tema).
# Rantai Bos (Boss Rush): bos beruntun beda tema, pilih berkah di antaranya.
const RUSH := [{"name": "Rantai Biasa", "n": 3, "coins": 200, "kristal": 1}, {"name": "Rantai Raja", "n": 5, "coins": 400, "kristal": 3}]
const RUSH_NEED := 3  # terbuka sesudah sekian peta Perburuan Bos
const RUSH_BUFFS := {"serang": ["Serangan +25%", "swords"], "nyawa": ["Nyawa +2", "heart"], "jurus": ["JURUS terisi 30% lebih cepat", "flame"],
	"cepat": ["Lari +15%", "play"], "perisai": ["Perisai awal tiap bos (8 detik)", "lock"],
	"pulih": ["Pulih Tempur: +1 nyawa tiap bos tumbang", "heart"], "kritis": ["Bara Kritis: +10% peluang kritis", "swords"]}
const RUSH_ART := {"serang": "pedang", "nyawa": "obat", "jurus": "kapak", "cepat": "jejak", "perisai": "gembok", "pulih": "leaf", "kritis": "kill"}  # ikon strip berkah di HUD

# Jaga Api Unggun: empat tapak pertahanan di sekeliling api. Biaya per tingkat = [kayu, batu bara] sesi.
const FIRE_PADS := [["pagar", Vector2(0, 4.5)], ["menara", Vector2(4.5, 0)], ["lentera", Vector2(0, -4.5)], ["menara", Vector2(-4.5, 0)]]
const FIRE_BUILD := {"pagar": ["Pagar Duri", [[6, 0], [10, 0], [14, 0]]], "menara": ["Menara Panah", [[8, 3], [12, 5], [16, 8]]], "lentera": ["Lentera Suci", [[0, 5], [0, 8], [0, 11]]]}
const FIRE_REPAIR := 5  # kayu untuk memulihkan api 15% (tapak sudah tingkat 3)
const FIRE_WAVE := 20.0
const FIRE_MINI := {"every": 5, "wood": 12, "coal": 6, "coins": 60, "hp": 15.0}  # bos mini tiap 5 gelombang
const FIRE_SUPPLY := {"peti_kayu": 10, "peti_bara": 6}  # peti di tepi arena pada gelombang 4, 7, 10, ...
const SWEEP := 1.4  # pukulan ke-3 beruntun (Sapuan Berat)
const MASTERY_BONUS := 1.05  # penguasaan bintang 5: serang dan jurus karakter itu +5%
const BLAST := 4.0  # reaksi MELEDAK! (Bakar + Akar): kerusakan area
const BLAST_R := 3.0


# MELEDAK! mengikuti level: +10% tiap tingkat sesudah 1, paling banyak dua kali (40 sampai 80 di layar).
static func blast(level: int) -> float:
	return BLAST * (1.0 + 0.1 * clampi(level - 1, 0, 10))


# Perburuan peta 4 (indeks 3) sedikit dilunakkan: satu musuh lebih sedikit per gelombang, nyawa bos -15%.
const HUNT_EASE := {3: {"count": 1, "boss": 0.85}}
const BURN_TIME := 4.0
const CHILL_TIME := 2.5  # Beku: MUSUH biasa diam selama ini
const STEAM := 1.5  # reaksi UAP! (Bakar + Beku): kerusakan area kecil
const STEAM_R := 2.5
const STEAM_TIME := 2.5  # gerak dan ancang-ancang MUSUH melambat
const STEAM_SLOW := 0.5
const FIRE_ALLY_HP := 0.35  # Jaga Api bersama: nyawa gelombang +35% per teman
const SHIELD_CUT := 0.4  # sisa kerusakan yang menembus perisai depan
const CURSE_TIME := 15.0  # Peti Terkutuk
const OLD_TREE_HP := 12.0  # Pohon Kuno
# Penguasaan karakter: aksi (pohon tumbang + musuh kalah + bos kalah) untuk naik tingkat, dan koin sekali ambil per tingkat.
const MASTERY := [50, 150, 350, 700, 1200]
const MASTERY_COINS := [50, 80, 120, 160, 250]
const FIRE_LOW := 30.0  # di bawah ini api diperingatkan
const FIRE_BONUS := {6: 150, 11: 400}  # gelombang yang dimulai -> koin (bertahan 5 dan 10 gelombang)

# Tantangan Kilat: berganti tiap hari menurut tanggal HP.
const KILAT := [["Hujan Meteor", "Lingkaran bahaya jatuh acak, koin 1,5x", "koin 1,5x"], ["Mode Cepat", "Kamu dan MUSUH 30% lebih cepat", "serba 30% cepat"], ["Raja Kecil", "MUSUH sedikit tapi besar dan tebal", "MUSUH tebal"]]
const KILAT_TIME := 90.0
const KILAT_COINS := 100  # bonus menang, sekali sehari
const KILAT_KRISTAL := 1

const FEVER_TIME := 8.0  # Demam Rimba
const RAYA_HP := 220.0
const RAYA_TIME := 180.0
const RAYA_LEVEL := 10
# Tingkat World Boss: pengali nyawa bos dan hadiah. Tingkat berikutnya terbuka sesudah menang di bawahnya.
const RAYA_TIERS := [{"name": "Biasa", "hp": 1.0, "reward": 1.0}, {"name": "Keras", "hp": 2.5, "reward": 1.5}, {"name": "Mimpi Buruk", "hp": 4.0, "reward": 2.0}]
# Tempa Senjata +1..+5: tiap tingkat +5% damage untuk senjata itu.
const FORGE_STEP := 0.05
const FORGE := [{"taring": 2, "coal": 20, "gold": 4}, {"taring": 3, "coal": 35, "gold": 8, "kristal": 1}, {"taring": 5, "coal": 50, "gold": 12, "kristal": 2},
	{"taring": 7, "coal": 70, "gold": 18, "kristal": 3}, {"taring": 10, "coal": 100, "gold": 25, "kristal": 5}]
const RAYA_OPEN := 2.5  # detik titik lemah terbuka sesudah bos mengeluarkan jurus
const RAYA_WEAK := 2.0  # pengali kerusakan saat terbuka


# Satu-satunya sumber nama World Boss (HUD, bilah nyawa, hasil, popup).
static func raya_name(theme: int) -> String:
	return "Raja %s" % THEMES[theme].name
const RAYA_REWARD := {"coins": 300, "taring": 6, "kristal": 4}


static func raya_theme(now: int) -> int:
	return (now / 604800) % THEMES.size()


# Tombol "i" di kartu mode: [tujuan, cara main..., hadiah]. Bahasa sehari-hari.
const MODE_INFO := {
	"babak": ["Tebang pohon sebanyak target sebelum waktu 60 detik habis.",
		"Dekati pohon lalu tekan SERANG. MUSUH datang bergelombang, lawan atau hindari.", "Tiap babak ketiga ada bos. Menang membuka babak berikutnya.",
		"Hadiah: koin dan 1 sampai 3 bintang."],
	"buru": ["Kalahkan bos di tiap peta.", "Habisi 3 gelombang anak buah, sesudah itu bos muncul.",
		"Lihat tanda di lantai: itu tempat serangan bos akan jatuh. Menyingkir, lompat, atau HINDAR.", "Hadiah penuh hanya untuk kemenangan pertama tiap peta."],
	"jelajah": ["Kumpulkan harta sesukamu, tanpa batas waktu.", "Tebang dan tambang kayu, batu bara, emas, kristal, dan peti.",
		"Tombol TOKO untuk menjual dan beli bekal. Kurir Burung membawa isi tas ke gudang.", "Hadiah: semua yang kamu kumpulkan jadi milikmu."],
	"teka": ["Jelajahi 9 peta yang tersambung portal.", "Tiap peta punya teka-teki: kristal berurutan, tuas, batu angka, dorong peti, atau cari kunci.",
		"Dekati papan petunjuk lalu tekan INFO kalau bingung.", "Teka-teki selesai membuka portal ke peta sebelah."],
	"ekspedisi": ["Perjalanan panjang 7 zona sampai bertemu bos.", "Kalahkan penjaga supaya gerbang hijau terbuka. Di persimpangan, pilih jalurmu.",
		"Di kemah, dekati api unggun untuk pulih dan menyimpan titik lanjut.", "Hadiah: koin besar saat tamat. Tamat pertama membuka Gua Rahasia."],
	"gua": ["Lewati 5 ruang berurutan, susunannya acak.", "Ruang penjaga, lorong berduri (lompati durinya), ruang sandi, ruang harta, lalu bos.",
		"Pingsan berarti mengulang dari ruang pertama. Terbuka sesudah satu Ekspedisi tamat.", "Hadiah: koin, kristal, dan taring. Tingkat sulit memberi lebih banyak."],
	"bertahan": ["Hidup selama mungkin.", "MUSUH makin banyak, dan bos datang tiap 60 detik.", "Tebang pohon dan ambil barang untuk membantu bertahan.",
		"Hadiah: koin dan rekor waktu bertahan."],
	"mabar": ["Main bareng teman, sampai 4 orang.", "Satu orang membuat room, yang lain bergabung lewat Wi-Fi yang sama atau kode room.",
		"Lomba Tebang: skor tertinggi menang. Lawan Bos Bersama: bangunkan teman yang pingsan.", "Hadiah: koin dari permainanmu sendiri."],
	"raya": ["Kurangi nyawa bos raksasa sebanyak mungkin dalam 3 menit.", "Tiga fase: jurus biasa, lalu lantai berduri, lalu anak buah datang. Sesudah jurus, lingkar emas menyala: pukul saat itu, kerusakannya 2 kali.",
		"Terbuka di level 10. Bosnya berganti tiap minggu.", "Hadiah sesuai nyawa bos yang dikurangi, penuh sekali sehari. Menumbangkan memberi gelar. Menang membuka tingkat Keras (nyawa x2,5, hadiah x1,5), lalu Mimpi Buruk (nyawa x4, hadiah x2)."],
	"kilat": ["Bertahan 90 detik dengan aturan yang berganti tiap hari.", "Hujan Meteor, Mode Cepat, atau Raja Kecil, bergiliran menurut tanggal.", "Selalu terbuka.",
		"Bonus menang 100 koin dan 1 kristal, sekali sehari."],
	"rantai": ["Kalahkan bos beruntun: 3 bos (Biasa) atau 5 bos (Raja, yang terakhir mengamuk).", "Di antara bos pilih 1 dari 3 berkah. Waktu totalmu dihitung.", "Terbuka sesudah 3 peta Perburuan Bos. Tidak bisa dilanjutkan.",
		"Hadiah: 200 koin 1 kristal (Biasa), 400 koin 3 kristal (Raja), dan taring."],
	"api": ["Jaga Api Unggun Suci dari gelombang MUSUH yang datang dari empat arah.", "Tebang dan tambang untuk kayu dan batu bara, lalu bangun Pagar Duri, Menara Panah, dan Lentera Suci di tapak sekitar api. Mulai gelombang 3, MUSUH bergaris oranye mengincar api. Di sela gelombang, Kirim Sekarang memberi bonus bahan.", "Selalu terbuka. Kalah bila api padam atau nyawamu habis.",
		"Hadiah: koin dari MUSUH; bonus 150 koin (5 gelombang) dan 400 koin (10 gelombang)."],
	"desa": ["Tempat aman untuk jalan-jalan.", "Dekati Pedagang (toko), Pandai Besi (Bengkel di Markas), atau Tetua Desa (papan misi).",
		"Tidak ada MUSUH dan tidak ada batas waktu.", "Keluar lewat tombol jeda."],
}


# Desa Rimba: warga yang bisa didatangi. "screen" = layar lama yang dibuka.
# ---------- login 7 hari (hari ke-1 sampai 7) ----------
const LOGIN := [{"coins": 50}, {"wood": 30}, {"coal": 10}, {"coins": 100}, {"kristal": 2}, {"taring": 1}, {"kristal": 3, "obat": 1}]
const LOGIN_NAMES := {"coins": "koin", "wood": "kayu", "coal": "bara", "kristal": "kristal", "taring": "taring", "obat": "Ramuan Obat"}
# Saran SERANG (angka di layar) per mode. Hanya saran, tidak mengunci apa pun.
const SUGGEST := {"babak": 14, "buru": 20, "ekspedisi": 24, "gua": 28, "raya": 40}
# Berkah Gua Rahasia: dipilih sesudah ruang 1, 2, dan 3; berlaku sampai keluar gua.
const GUA_BUFFS := {"serang": ["Serangan +25%", "swords"], "nyawa": ["Nyawa +2", "heart"], "jurus": ["JURUS terisi 30% lebih cepat", "flame"],
	"cepat": ["Lari +15%", "play"], "koin": ["Koin jatuh 2x", "coins"]}

const DESA := [
	{"id": "toko", "name": "Pedagang", "pos": Vector2(-5.5, 0), "icon": "kantung", "char": 2, "screen": "shop", "open": "Buka toko", "say": "Kayu, bara, emas: semua saya beli. Mau lihat-lihat?"},
	{"id": "tempa", "name": "Pandai Besi", "pos": Vector2(5.5, 0), "icon": "palu", "char": 3, "screen": "camp", "open": "Ke Bengkel di Markas", "say": "Bawa bahannya, biar saya tempa. Tungkuku ada di Markasmu."},
	{"id": "misi", "name": "Tetua Desa", "pos": Vector2(0, -8), "icon": "gulungan", "char": 1, "screen": "missions", "open": "Lihat papan misi", "say": "Hutan selalu butuh pertolongan. Ada tugas untukmu hari ini."},
	{"id": "latih", "name": "Boneka Latihan", "pos": Vector2(-4, -5), "icon": "pedang", "char": 7, "screen": "latih", "open": "Latihan 30 detik", "say": "Pukul boneka ini untuk mencoba serang, jurus, dan hindar."},
	{"id": "bos", "name": "Pelatih Bos", "pos": Vector2(-2.6, 1.8), "icon": "mahkota", "char": 5, "screen": "bos", "open_air": true, "open": "Latihan bos 60 detik", "say": "Latih Hindar Sempurna dan titik lemah di sini. Tidak bisa pingsan."},
	{"id": "papan", "name": "Papan World Boss", "pos": Vector2(4, -5), "icon": "mahkota", "char": 4, "screen": "raya", "open": "Lihat bos minggu ini", "say": "Pengintai menempel kabar bos minggu ini di sini."},
]


# Peta tetangga: id -> arah dari peta `map`.
static func neighbors(map: int) -> Dictionary:
	var out := {}
	for i in MAPS.size():
		var d: Vector2i = MAPS[i].at - MAPS[map].at
		if absi(d.x) + absi(d.y) == 1:
			out[i] = d
	return out

const ITEMS := {
	"kapak": [Color("ffd166"), "KAPAK EMAS"], "sepatu": [Color("38bdf8"), "SEPATU KILAT"], "jam": [Color("4ade80"), "+10 DETIK"],
	"hati": [Color("fb7185"), "+1 NYAWA"], "magnet": [Color("f97316"), "MAGNET"], "perisai": [Color("818cf8"), "PERISAI"],
	"beku": [Color("a5f3fc"), "BEKUKAN"], "bom": [Color("475569"), "BOM"], "ganda": [Color("facc15"), "KOIN x2"],
}

const ORES := {"kristal": {"hp": 6.0, "color": "22d3ee"}, "emas": {"hp": 4.0, "color": "facc15"}, "batu_bara": {"hp": 3.0, "color": "374151"}, "peti": {"hp": 2.0, "color": "b45309"}, "retak": {"hp": 9.0, "color": "78716c"}}
const PRICES := {"wood": 2, "coal": 6, "gold": 15, "kristal": 30}
const GOODS := {"wood": "Kayu", "coal": "Batu bara", "gold": "Emas", "kristal": "Kristal"}
# Toko keliling di mode Cari Sumber Daya: [nama, harga koin]
const SUPPLIES := {"obat": ["Obat +2 nyawa", 60], "perisai": ["Perisai 8 detik", 80], "kapak": ["Kapak Emas 8 detik", 120], "bom": ["Bom area", 140]}

# Perburuan Bos. Tambah peta baru cukup dengan menambah satu baris di sini.
const HUNTS := [
	{"name": "Gerbang Rimba", "theme": 0, "boss": "Raja Kerangka"},
	{"name": "Makam Sunyi", "theme": 1, "boss": "Bangsawan Vampir"},
	{"name": "Teluk Perompak", "theme": 2, "boss": "Kapten Tengkorak"},
	{"name": "Pasar Terbengkalai", "theme": 3, "boss": "Mandor Zombie"},
	{"name": "Lembah Beku", "theme": 4, "boss": "Raksasa Salju"},
	{"name": "Oasis Berduri", "theme": 5, "boss": "Kaktus Agung"},
	{"name": "Terowongan Batu", "theme": 6, "boss": "Golem Purba"},
	{"name": "Rimba Terlarang", "theme": 0, "boss": "Raja Rimba"},
	{"name": "Kuburan Berdarah", "theme": 1, "boss": "Ratu Malam"},
	{"name": "Benteng Es", "theme": 4, "boss": "Penguasa Badai"},
	{"name": "Gurun Kutukan", "theme": 5, "boss": "Firaun Duri"},
	{"name": "Jantung Gunung", "theme": 6, "boss": "Titan Kristal"},
]
const HUNT_WAVES := 3
const JELAJAH_ORES := ["batu_bara", "batu_bara", "batu_bara", "emas", "emas", "emas", "kristal", "kristal"]
const BAG := 40  # muatan hasil di Cari Sumber Daya
const BAG_UP := 20
const CHESTS := 3  # peti harta per perjalanan Cari Sumber Daya
# Jurus khas bos menurut tema: terjang, meteor, gelombang
const BOSS_CAST := ["terjang", "meteor", "meteor", "terjang", "gelombang", "gelombang", "gelombang"]

# ---------- Markas Rimba ----------
# Pohon skill: id = [cabang, nama, keterangan per level]. Tiap skill maksimal SKILL_MAX level, 1 poin per level.
# Resep Bengkel: need = level bangunan, show = bentuk pratinjau 3D.
const RECIPES := {
	"obat": {"name": "Ramuan Obat", "info": "pulih 2 nyawa (stok untuk Cari Sumber Daya)", "need": 1, "show": "hati", "cost": {"wood": 30, "coal": 5}},
	"perisai": {"name": "Ramuan Perisai", "info": "kebal 8 detik (stok untuk Cari Sumber Daya)", "need": 1, "show": "perisai", "cost": {"wood": 20, "gold": 4}},
	"asah": {"name": "Batu Asah", "info": "Upgrade Serangan berikutnya 30% lebih murah", "need": 1, "show": "coal", "cost": {"coal": 25, "gold": 6, "taring": 1}},
	"bom": {"name": "Bom Racikan", "info": "bom area (stok untuk Cari Sumber Daya)", "need": 2, "show": "bom", "cost": {"coal": 20, "kristal": 1}},
	"kapak": {"name": "Minyak Kapak Emas", "info": "kapak emas 8 detik (stok untuk Cari Sumber Daya)", "need": 2, "show": "tenaga", "cost": {"gold": 8, "kristal": 2}},
	"taring": {"name": "Jimat Taring", "info": "jimat permanen, serangan ke bos +15% (pasang di Altar)", "need": 3, "show": "kristal", "cost": {"taring": 6, "gold": 15, "kristal": 4}},
}

# Gua Rahasia: 4 ruang acak lalu ruang bos. Angka per tingkat: nyawa/jumlah musuh, lalu hadiah.
const GUA_LEVELS := ["Mudah", "Normal", "Sulit"]
const GUA_HARD := [1.0, 1.4, 1.8]
const GUA_REWARD := [1.0, 1.5, 2.0]
const GUA_COIN := 300  # hadiah tamat, dikali GUA_REWARD
const GUA_ROOMS := {"gelombang": ["Ruang Penjaga", "kalahkan semua MUSUH"], "jebakan": ["Lorong Berduri", "lompat saat lantai merah"],
	"teka": ["Ruang Sandi", "pecahkan teka-teki"], "harta": ["Ruang Harta", "buka peti, lalu lanjut"], "bos": ["Sarang Penunggu", "kalahkan bosnya"]}
const TRAP_PERIOD := 3.0
const TRAP_WARN := 1.0

const BRANCHES := {"tebang": ["Tebang", "4ade80"], "tarung": ["Tarung", "f87171"], "jelajah": ["Jelajah", "38bdf8"]}
const SKILLS := {
	"kapak": ["tebang", "Kapak Tajam", "+6% kerusakan ke pohon"],
	"rezeki": ["tebang", "Rezeki Kayu", "8% peluang kayu dobel"],
	"tepat": ["tebang", "Tebasan Tepat", "5% peluang tebang kritis"],
	"kuat": ["tarung", "Lengan Kuat", "+4% serangan"],
	"kritis": ["tarung", "Mata Elang", "+2% serangan kritis"],
	"semangat": ["tarung", "Semangat", "JURUS terisi 6% lebih cepat"],
	"lari": ["jelajah", "Langkah Ringan", "+3% kecepatan lari"],
	"tas": ["jelajah", "Tas Lebar", "+5 muatan di Cari Sumber Daya"],
	"bijih": ["jelajah", "Mata Tambang", "5% peluang kristal dari tambang"],
}
const SKILL_MAX := 3
const LEVEL_MAX := 30
const LEVEL_COIN := 50  # hadiah naik level: 50 x level baru
const SKILL_RESET := 300

const CAMP := {
	"pos": {"name": "Pos Penebang", "info": "Menghasilkan koin walau game ditutup (maksimal 8 jam).", "max": 10, "cost": {"wood": 30, "coal": 8, "coins": 120}},
	"dapur": {"name": "Dapur Rimba", "info": "Masak bekal untuk permainan berikutnya.", "max": 5, "cost": {"wood": 60, "coal": 12, "coins": 200}},
	"kandang": {"name": "Kandang Rimba", "info": "Rumah pet pendamping. Tiap level membuka satu pet.", "max": 3, "cost": {"wood": 50, "coal": 10, "coins": 250}},
	"bengkel": {"name": "Bengkel", "info": "Membuat ramuan, batu asah, dan Jimat Taring. Tiap level membuka resep.", "max": 3, "cost": {"wood": 80, "coal": 20, "coins": 300}},
	"kebun": {"name": "Kebun Rimba", "info": "Tanam bibit, panen sesudah beberapa jam. Tiap level membuka bibit.", "max": 3, "cost": {"wood": 40, "coins": 150}},
	"altar": {"name": "Altar Relik", "info": "Membuka jimat permanen. Level 3 memberi 2 slot.", "max": 5, "cost": {"gold": 10, "kristal": 3, "coins": 300}},
}
const POS_RATE := 12  # koin per jam per level
const POS_HOURS := 8
# Pekerja Pos (per jam per level), dikumpulkan bersama koin.
const WORKER := {"wood": 2.0, "coal": 0.5}
const CROPS := {
	"kayu": {"name": "Bibit Pohon", "need": 1, "hours": 2, "cost": {"coins": 40}, "gain": {"wood": 30}},
	"bara": {"name": "Pohon Arang", "need": 2, "hours": 4, "cost": {"coins": 60, "wood": 10}, "gain": {"coal": 14}},
	"obat": {"name": "Tanaman Obat", "need": 3, "hours": 6, "cost": {"coins": 120}, "gain": {"obat": 1}},
}
const MEALS := {
	"sup": {"name": "Sup Jamur", "info": "Pulih 1 nyawa berkala", "need": 1, "cost": {"wood": 15, "coins": 40}},
	"kopi": {"name": "Kopi Rimba", "info": "JURUS lebih cepat penuh", "need": 2, "cost": {"wood": 25, "coins": 60}},
}
const CHARMS := {
	"magnet": {"name": "Jimat Magnet", "info": "Koin di dekatmu selalu tertarik", "cost": {"gold": 15, "kristal": 2}},
	"kritis": {"name": "Jimat Kritis", "info": "Kadang serangan 2 kali lipat", "cost": {"gold": 25, "kristal": 6}},
	"taring": {"name": "Jimat Taring", "info": "Serangan ke bos +15%", "forge": true, "cost": {"taring": 6, "gold": 15, "kristal": 4}},  # dibuat di Bengkel
	"tebang": {"name": "Jimat Tebang Cepat", "info": "Ayunan lebih cepat", "cost": {"gold": 20, "kristal": 4}},
}
# Misi harian: [id, judul, target, hadiah]. Tiap hari dipilih 3.
const TASKS := [
	["dash", "Pakai HINDAR", 10, 60], ["perfect", "Hindar Sempurna", 3, 100], ["jurus", "Pakai JURUS", 3, 70],
	["boss", "Kalahkan bos", 1, 150], ["kill", "Kalahkan MUSUH", 25, 80], ["fall", "Tebang pohon", 40, 80],
	["sell_wood", "Jual kayu di toko", 20, 60], ["ore", "Tambang batu atau peti", 8, 80],
	["reaksi", "Picu Reaksi Unsur", 3, 90], ["taktis", "Kalahkan Tameng Rimba / Dukun Kabut", 3, 90], ["gaya", "Raih Peringkat Gaya A atau S", 1, 100],
]
# Pengelompokan layar "Mau main apa?" (hanya tampilan, syarat buka tidak berubah).
const MODE_GROUPS := [
	["Utama", ["babak", "buru", "jelajah"]],
	["Petualangan & Tantangan", ["kilat", "rantai", "api", "ekspedisi", "teka", "gua", "bertahan", "raya"]],
	["Sosial & Santai", ["desa", "mabar"]],
]
# Misi mingguan: [id, judul, target, hadiah]. Tiap Senin dipilih 3. Semua bisa diselesaikan tanpa internet.
const WEEKLY := [
	["stage", "Menangkan babak atau perburuan", 8, {"coins": 500, "kristal": 5, "taring": 1}],
	["boss", "Kalahkan bos", 5, {"coins": 600, "kristal": 6, "taring": 2}],
	["kill", "Kalahkan MUSUH", 150, {"coins": 450, "kristal": 5, "taring": 1}],
	["fall", "Tebang pohon", 200, {"coins": 450, "kristal": 4, "taring": 1}],
	["ore", "Tambang batu atau peti", 40, {"coins": 400, "kristal": 6, "taring": 1}],
	["trip", "Tamatkan Ekspedisi atau Gua Rahasia", 1, {"coins": 700, "kristal": 8, "taring": 2}],
	["reaksi", "Picu Reaksi Unsur", 20, {"coins": 500, "kristal": 6, "taring": 1}],
	["taktis", "Kalahkan Tameng Rimba / Dukun Kabut", 15, {"coins": 550, "kristal": 5, "taring": 2}],
	["gaya", "Raih Peringkat Gaya A atau S", 5, {"coins": 600, "kristal": 6, "taring": 1}],
]
# Gelar, aura, bingkai: hanya tampilan, tidak menambah kekuatan. "need" diperiksa di Meta.earned.
const COSMETICS := {
	"penjelajah": {"kind": "title", "name": "Penjelajah Rimba", "need": "level"},
	"emas": {"kind": "frame", "name": "Bingkai Emas", "need": "level", "color": Color("fde047")},
	"salju": {"kind": "aura", "name": "Aura Salju", "need": "raya", "color": Color("7dd3fc")},
	"relik": {"kind": "title", "name": "Pemburu Relik", "need": "eksp"},
	"daun": {"kind": "frame", "name": "Bingkai Daun", "need": "eksp", "color": Color("4ade80")},
	"penjaga": {"kind": "title", "name": "Penjaga Rimba", "need": "gua"},
	"ungu": {"kind": "aura", "name": "Aura Relik", "need": "gua", "color": Color("c084fc")},
	"rantai": {"kind": "title", "name": "Pemutus Rantai", "need": "rantai"},
	"bara": {"kind": "frame", "name": "Bingkai Bara", "need": "api", "color": Color("fb923c")},
}
const NEEDS := {"level": "Capai level 30", "raya": "Tumbangkan World Boss", "eksp": "Tamatkan Ekspedisi ke-3", "gua": "Tamatkan Gua Rahasia tingkat Sulit", "rantai": "Tamatkan Rantai Raja", "api": "Bertahan 10 gelombang di Jaga Api Unggun"}
# Hiasan Markas: tempat menumpahkan bahan berlebih, tanpa keuntungan permainan.
const DECOR := {
	"obor": {"name": "Obor Rimba", "info": "Dua obor menyala di depan Markas.", "cost": {"wood": 400, "gold": 30}},
	"patung": {"name": "Patung Raja Rimba", "info": "Patung emas di belakang Markas.", "cost": {"wood": 600, "gold": 80, "taring": 10}},
}
# ---------- masa berlaku room mabar ----------
const ROOM_IDLE := 180.0  # detik host boleh menunggu sendirian di lobi
const ROOM_AFTER := 60.0  # sesudah ronde, bila tinggal 1 pemain
const ROOM_BEAT := 15.0  # jeda detak host online
const ROOM_DEAD := 90.0  # tanpa detak selama ini = room hangus
const ROOM_WARN := [30, 10]  # peringatan di sisa detik ini
const ROOM_GONE := "Room sudah hangus atau host sudah keluar."
const QUICK_CHAT := ["Sini!", "Tolong!", "Mantap!", "Tunggu!", "Hati-hati!", "GG!"]


# Sisa waktu room. -1 = tidak dihitung (cukup pemain atau lomba berjalan); 0 = hangus.
static func room_timer(left: float, players: int, after_round: bool, live: bool, dt: float) -> float:
	if players >= 2 or live:
		return -1.0
	if left < 0.0:
		return ROOM_AFTER if after_round else ROOM_IDLE
	return maxf(left - dt, 0.0)


# Waktu server (milidetik), jadi jam HP yang salah tidak berpengaruh.
static func beat_dead(last_ms: float, now_ms: float) -> bool:
	return now_ms - last_ms > ROOM_DEAD * 1000.0


# Celetukan warga Desa (balon di atas kepala).
const BALON := {"bos": ["Berani lawan bos?", "Hindari, lalu balas"], "toko": ["Harga bagus hari ini!", "Kayu kering laku keras"], "tempa": ["Tungku sudah panas", "Kapakmu perlu diasah?"],
	"misi": ["Hutan memanggil", "Sudah ambil hadiahmu?"], "latih": ["Pukul aku!", "Latihan dulu"], "papan": ["Bos sudah terlihat!", "Siapkan diri"]}


const REVIVE_COST := 200

# harga naik: base * (level sekarang + 1)
const UPGRADES := {
	"axe": {"name": "Serangan", "info": "Serangan lebih kuat", "max": 5, "base": 240},
	"pickaxe": {"name": "Pickaxe", "info": "Wajib untuk menambang; tiap level hasil dan kuatnya naik", "max": 4, "base": 180},
	"hearts": {"name": "Nyawa maksimum", "info": "+1 nyawa", "max": 3, "base": 600},
	"boots": {"name": "Sepatu", "info": "Lari lebih cepat", "max": 4, "base": 300},
	"bag": {"name": "Tas", "info": "Muat hasil lebih banyak di Cari Sumber Daya", "max": 4, "base": 240},
	"jurus": {"name": "Tenaga JURUS", "info": "JURUS lebih cepat penuh", "max": 4, "base": 360},
}

# "rupa" = badan buatan Blender (assets/models/rupa_*.glb) yang dipasang di rangka "model".
# "uses" = jenis senjata yang bisa dipakai; "start" = senjata bawaan gratis.
# "power" = karakter tanpa senjata: punya serangan dan jurus sendiri.
const CHARS := [
	{"name": "Penebang", "perk": "tebang", "uses": ["kapak"], "start": 0, "model": "Barbarian", "rig": "kaykit", "rupa": "penebang", "price": 0, "info": "Seimbang. Jurus: Putaran Kapak"},
	{"name": "Penjaga Hutan", "perk": "jauh", "model": "Barbarian", "rig": "kaykit", "rupa": "penjaga", "swings": ["Spellcast_Shoot"], "spin": "Spellcast_Raise", "price": 450, "info": "Koin +20%. Panah Daun jarak jauh. Jurus: Akar Hutan (MUSUH terikat)", "coin": 1.2,
		"power": {"damage": 0.9, "reach": 5.5, "wait": 0.45, "color": "4ade80", "jurus": "akar", "jurus_name": "Akar Hutan"}},
	{"name": "Karyawan Toko", "perk": "beban", "model": "Barbarian", "rig": "kaykit", "rupa": "karyawan", "swings": ["Throw"], "spin": "Spellcast_Raise", "price": 900, "info": "Harga jual +25%. Lempar Barang. Jurus: Hujan Koin", "sell": 1.25,
		"power": {"damage": 1.0, "reach": 4.0, "wait": 0.40, "color": "facc15", "jurus": "koin", "jurus_name": "Hujan Koin"}},
	{"name": "Ksatria", "perk": "perisai", "uses": ["pedang", "kapak"], "start": 4, "model": "Knight", "rig": "kaykit", "rupa": "ksatria", "spin": "2H_Melee_Attack_Spin", "price": 1800, "info": "+1 nyawa. Jurus: Putaran Kapak", "hearts": 1},
	{"name": "Penyihir", "perk": "jurus", "uses": ["sihir", "belati"], "start": 8, "model": "Mage", "rig": "kaykit", "rupa": "penyihir", "spin": "Spellcast_Long", "price": 2700, "info": "Jurus +30% cepat penuh", "rage": 1.3},
	{"name": "Pemburu", "perk": "jauh", "uses": ["busur", "belati"], "start": 3, "model": "Rogue_Hooded", "rig": "kaykit", "rupa": "pemburu", "price": 3600, "info": "Lari +10%", "speed": 1.1},
	{"name": "Pengembara", "perk": "beban", "uses": ["belati", "kapak"], "start": 2, "model": "Rogue", "rig": "kaykit", "rupa": "pengembara", "spin": "Dualwield_Melee_Attack_Slice", "price": 4500, "info": "Lari +8%, koin +15%", "speed": 1.08, "coin": 1.15},
	{"name": "Kerangka Insaf", "perk": "perisai", "uses": ["pedang", "kapak"], "start": 5, "model": "Skeleton_Warrior", "rig": "kaykit", "rupa": "kerangka_insaf", "price": 6000, "info": "+2 nyawa", "hearts": 2},
	{"name": "Zombie Jinak", "perk": "perisai", "model": "Barbarian", "rig": "kaykit", "rupa": "zombie", "swings": ["Dualwield_Melee_Attack_Slice"], "spin": "Cheer", "price": 2400, "info": "+1 nyawa. Cakar. Jurus: Auman (pulih +2)", "hearts": 1, "coin": 1.1,
		"power": {"damage": 1.3, "reach": 2.5, "wait": 0.40, "color": "84cc16", "jurus": "auman", "jurus_name": "Auman"}},
	{"name": "Vampir Tobat", "perk": "jurus", "model": "Barbarian", "rig": "kaykit", "rupa": "vampir", "swings": ["Spellcast_Shoot"], "spin": "Spellcast_Raise", "price": 5400, "info": "Gigitan Bayangan. Jurus: Isap Darah (nyawa pulih)", "rage": 1.2,
		"power": {"damage": 1.1, "reach": 3.6, "wait": 0.38, "color": "f43f5e", "jurus": "isap", "jurus_name": "Isap Darah"}},
	{"name": "Hantu Baik", "perk": "beban", "model": "Barbarian", "rig": "kaykit", "rupa": "hantu", "swings": ["Spellcast_Shoot"], "spin": "Spellcast_Long", "price": 4200, "info": "Bola Arwah. Jurus: Tabir Arwah (kebal 8 detik)", "speed": 1.05,
		"power": {"damage": 0.9, "reach": 4.8, "wait": 0.42, "color": "a5f3fc", "jurus": "arwah", "jurus_name": "Tabir Arwah"}},
	{"name": "Tengkorak Gembul", "perk": "tebang", "model": "Barbarian", "rig": "kaykit", "rupa": "tengkorak", "swings": ["Throw"], "spin": "Jump_Full_Short", "price": 3300, "info": "Lempar Tulang. Jurus: Gempa (area luas)", "hearts": 1,
		"power": {"damage": 1.2, "reach": 3.8, "wait": 0.46, "color": "f1f5f9", "jurus": "gempa", "jurus_name": "Gempa"}},
	{"name": "Kerangka Lincah", "perk": "jauh", "uses": ["belati", "busur"], "start": 3, "model": "Skeleton_Rogue", "rig": "kaykit", "rupa": "kerangka_lincah", "price": 4800, "info": "Lari +15%", "speed": 1.15},
	{"name": "Tulang Penyihir", "perk": "jurus", "uses": ["sihir", "belati"], "start": 8, "model": "Skeleton_Mage", "rig": "kaykit", "rupa": "tulang_penyihir", "spin": "Spellcast_Long", "price": 6600, "info": "Jurus +40% cepat penuh", "rage": 1.4},
	{"name": "Kerangka Cilik", "perk": "tebang", "uses": ["kapak", "belati"], "start": 2, "model": "Skeleton_Minion", "rig": "kaykit", "rupa": "kerangka_cilik", "price": 1500, "info": "Koin +10%", "coin": 1.1},
	{"name": "Pawana", "perk": "flora", "tool": "tongkat", "model": "Mage", "rig": "kaykit", "rupa": "pawana", "swings": ["Spellcast_Shoot"], "spin": "Spellcast_Raise", "start": 8, "price": 3900,
		"info": "Dukun Rimba. Tongkat Alam melontarkan daun. Jurus: Akar Penjerat (MUSUH terikat 3,5 detik)", "speed": 1.05, "rage": 1.15,
		"power": {"damage": 1.2, "reach": 4.5, "wait": 0.45, "color": "4ade80", "jurus": "jerat", "jurus_name": "Akar Penjerat"}},
	{"name": "Togar", "perk": "tambang", "tool": "beliung", "model": "Rogue", "rig": "kaykit", "rupa": "togar", "swings": ["1H_Melee_Attack_Chop"], "spin": "2H_Melee_Attack_Chop", "start": 6, "price": 4200,
		"info": "Penambang Ulung. Beliung Baja berat dan melingkar. Jurus: Hantaman Seismik (MUSUH terpental, tambang pecah)", "hearts": 1, "speed": 0.95,
		"power": {"damage": 1.8, "reach": 2.8, "wait": 0.62, "color": "fbbf24", "jurus": "seismik", "jurus_name": "Hantaman Seismik"}},
	# Model dari E:/NGODING/PROJECT BLENDER/jaka. "clip" = [detik cabut keris, detik sarungkan] yang dilewati saat menyerang.
	{"name": "Jaka Pendekar", "perk": "perisai", "model": "Jaka", "rig": "kaykit", "price": 15000,
		"swings": ["Tebas_Keris", "Tebas_Miring_Keris"], "spin": "Jurus_Keris", "clip": [1.65, 1.55],
		"info": "PREMIUM. Keris cepat. +1 nyawa. Jurus: Tusuk Naga (luas, MUSUH kaget, kebal 3 detik)", "hearts": 1, "speed": 1.08, "coin": 1.15, "rage": 1.2,
		"power": {"damage": 1.6, "reach": 3.0, "wait": 0.34, "color": "fbbf24", "jurus": "keris", "jurus_name": "Jurus Tusuk Naga"}},
]


# Efek pasif karakter
const PERKS := {
	"tebang": "Pasif: tebang 20% lebih cepat, 20% peluang kayu ganda",
	"perisai": "Pasif: menahan 1 pukulan tiap 20 detik",
	"jurus": "Pasif: tiap serangan kena mengisi JURUS 2% lebih",
	"jauh": "Pasif: tembakan jarak jauh 25% lebih jauh",
	"beban": "Pasif: lari 15% lebih cepat saat tas penuh",
	"flora": "Pasif Berkah Flora: 25% peluang +1 kayu saat tebang dan +1 kristal saat tambang pecah, JURUS 15% lebih cepat di hutan",
	"tambang": "Pasif Insting Tambang: tambang 30% lebih kuat, tas +15",
}
const GUARD_WAIT := 20.0

# Tantangan sebelum Babak / Perburuan: makin berat, hadiah makin besar. "modes" = tempat berlaku.
const CHALLENGES := {
	"keras": {"name": "Mode Keras", "info": "MUSUH 30% lebih cepat, pukulan bos +1. Koin +50%, bos bisa menjatuhkan kristal", "bonus": 0.5, "modes": ["babak", "buru"]},
	"polos": {"name": "Tanpa Bekal", "info": "Tanpa masakan, jimat, pet, dan item di tanah. Koin +35%", "bonus": 0.35, "modes": ["babak", "buru"]},
	"pacu": {"name": "Pacu Waktu", "info": "Waktu berkurang 15 detik. Koin +40%", "bonus": 0.4, "modes": ["babak"]},
}
const MAX_CHALLENGES := 2

# Pet pendamping: "need" = level Kandang Rimba
const PETS := {
	"tupai": {"name": "Tupai Lincah", "info": "Memungut koin di sekitarmu", "need": 1},
	"serigala": {"name": "Serigala Hutan", "info": "Menggigit MUSUH terdekat dalam jangkauanmu", "need": 2},
	"burung": {"name": "Burung Hantu", "info": "Menunjuk peti harta terdekat di Cari Sumber Daya", "need": 3},
}
const BITE_WAIT := 2.0
const COURIER_WAIT := 120.0  # Kurir Burung di Cari Sumber Daya
const COURIER_STAY := 20.0
const MINED_WAIT := 600  # detik sampai tambang daerah penuh lagi
const DOWN_TIME := 20.0  # co-op: waktu menunggu dibangunkan

# [id, judul, statistik, target bertingkat, hadiah koin per tingkat]
const MISSIONS := [
	["kayu", "Kumpulkan kayu", "wood", [50, 250, 1000], [60, 200, 600]],
	["emas", "Tambang emas", "gold", [10, 60, 250], [80, 250, 700]],
	["bara", "Tambang batu bara", "coal", [15, 80, 300], [60, 180, 500]],
	["musuh", "Kalahkan MUSUH", "kills", [30, 200, 1000], [80, 300, 900]],
	["bos", "Kalahkan bos", "bosses", [1, 5, 20], [150, 500, 1500]],
	["babak", "Selesaikan babak", "stages", [3, 12, 40], [100, 400, 1200]],
	["awal", "Pemula: selesaikan babak", "stages", [1, 2, 3], [60, 80, 120]],
	["markas", "Pemula: bangun Pos Penebang", "pos", [1], [100]],
	["hindar", "Hindar Sempurna", "perfect", [25, 100], [200, 600]],
	["kristal", "Kumpulkan kristal", "kristal", [50, 200], [300, 900]],
]

const DAILY := 50

# damage = pengali kekuatan kapak; reach = jarak serang; wait = jeda antar ayunan (detik).
# swing: "2h" ayunan dua tangan, "1h" satu tangan, "cast" sihir/tembak.
const WEAPONS := [
	{"name": "Kapak Penebang", "kind": "kapak", "model": "weapons/axe_2handed.gltf", "damage": 1.0, "reach": 2.6, "wait": 0.40, "swing": "2h", "price": 0, "info": "Andalan penebang"},
	{"name": "Kapak Klasik", "kind": "kapak", "model": "old/tools/kapak.glb", "damage": 1.1, "reach": 2.5, "wait": 0.38, "swing": "1h", "price": 300, "info": "Kapak dari versi lama"},
	{"name": "Kapak Lincah", "kind": "kapak", "model": "weapons/axe_1handed.gltf", "damage": 0.8, "reach": 2.5, "wait": 0.28, "swing": "1h", "price": 450, "info": "Ringan dan cepat"},
	{"name": "Belati Kilat", "kind": "belati", "model": "weapons/dagger.gltf", "damage": 0.6, "reach": 2.3, "wait": 0.20, "swing": "1h", "price": 750, "info": "Paling cepat"},
	{"name": "Pedang Ksatria", "kind": "pedang", "model": "weapons/sword_1handed.gltf", "damage": 1.3, "reach": 2.8, "wait": 0.36, "swing": "1h", "price": 1200, "info": "Seimbang dan kuat"},
	{"name": "Bilah Tulang", "kind": "pedang", "model": "weapons/Skeleton_Blade.gltf", "damage": 1.4, "reach": 2.7, "wait": 0.34, "swing": "1h", "price": 1650, "info": "Rampasan kerangka"},
	{"name": "Kapak Tulang", "kind": "kapak", "model": "weapons/Skeleton_Axe.gltf", "damage": 1.6, "reach": 2.7, "wait": 0.42, "swing": "2h", "price": 2100, "info": "Tebasan berat"},
	{"name": "Pedang Raksasa", "kind": "pedang", "model": "weapons/sword_2handed.gltf", "damage": 2.0, "reach": 3.2, "wait": 0.58, "swing": "2h", "price": 2700, "info": "Lambat tapi dahsyat"},
	{"name": "Tongkat Sihir", "kind": "sihir", "model": "weapons/staff.gltf", "damage": 1.2, "reach": 4.2, "wait": 0.50, "swing": "cast", "price": 3600, "info": "Jangkauan jauh"},
	{"name": "Busur Silang", "kind": "busur", "model": "weapons/crossbow_2handed.gltf", "damage": 1.0, "reach": 6.5, "wait": 0.60, "swing": "cast", "price": 4800, "info": "Serang dari sangat jauh"},
]


# Angka nyawa dan damage di layar (dikali 10 supaya bulat). Aturan tetap memakai nilai asli.
static func num(v: float) -> int:
	return roundi(maxf(v, 0.0) * 10.0)


static func theme_of(level: int) -> int:
	return ((level - 1) / 3) % THEMES.size()
