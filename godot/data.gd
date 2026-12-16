# Update terakhir: Rabu, 16/12/2026 18:40 WIB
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
	"bos": {"name": "BOS", "hp": 14.0, "speed": 1.7, "points": 300},
}

# tiap tema dipakai 3 babak; urutan "foes" = urutan musuh terbuka
const THEMES := [
	{"name": "Hutan", "foes": ["kroco", "pencuri", "lebah", "pendekar"], "boss": "summon",
		"ground": ["35702c", "4c9338", "7cb342"], "sky": ["2563eb", "f7b77a"]},
	{"name": "Kuburan", "foes": ["zombie", "kroco", "hantu", "vampir"], "boss": "drain",
		"ground": ["2b2f3a", "454b52", "5f6b5a"], "sky": ["1e1b4b", "7c6f9b"]},
	{"name": "Bajak Laut", "foes": ["pencuri", "penyihir", "pendekar", "lebah"], "boss": "volley",
		"ground": ["c2a163", "d9bd7f", "ead39c"], "sky": ["0369a1", "bae6fd"]},
	{"name": "Pasar", "foes": ["zombie", "lebah", "penyihir", "vampir"], "boss": "summon",
		"ground": ["7a6a58", "978675", "b3a291"], "sky": ["b45309", "fde68a"]},
	{"name": "Salju", "foes": ["salju", "kroco", "pendekar", "kelelawar"], "boss": "volley",
		"ground": ["c9d8ea", "e2ecf7", "ffffff"], "sky": ["1d4ed8", "dbeafe"]},
	{"name": "Gurun", "foes": ["kaktus", "pencuri", "golem", "lebah"], "boss": "summon",
		"ground": ["b7652f", "d8883f", "e9a85c"], "sky": ["7c2d12", "fdba74"]},
	{"name": "Gua", "foes": ["kelelawar", "golem", "penyihir", "hantu"], "boss": "drain",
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
const PORTAL_AT := {Vector2i(0, -1): Vector2(0, -19), Vector2i(0, 1): Vector2(0, 19), Vector2i(1, 0): Vector2(19, 0), Vector2i(-1, 0): Vector2(-19, 0)}
const MAP_REWARD := 120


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

const ORES := {"emas": {"hp": 4.0, "color": "facc15"}, "batu_bara": {"hp": 3.0, "color": "374151"}, "peti": {"hp": 2.0, "color": "b45309"}}
const PRICES := {"wood": 2, "coal": 6, "gold": 15}
const GOODS := {"wood": "Kayu", "coal": "Batu bara", "gold": "Emas"}
const REVIVE_COST := 100

# harga naik: base * (level sekarang + 1)
const UPGRADES := {
	"axe": {"name": "Kapak", "info": "Serangan lebih kuat", "max": 5, "base": 80},
	"pickaxe": {"name": "Pickaxe", "info": "Wajib untuk menambang; tiap level hasil dan kuatnya naik", "max": 4, "base": 60},
	"hearts": {"name": "Nyawa maksimum", "info": "+1 nyawa", "max": 3, "base": 200},
	"boots": {"name": "Sepatu", "info": "Lari lebih cepat", "max": 4, "base": 100},
	"jurus": {"name": "Tenaga jurus", "info": "JURUS lebih cepat penuh", "max": 4, "base": 120},
}

# rig "mini" = karakter versi lama (2.3.0), "kaykit" = karakter baru
const CHARS := [
	{"name": "Penebang", "model": "Barbarian", "rig": "kaykit", "price": 0, "info": "Seimbang"},
	{"name": "Penjaga Hutan (klasik)", "model": "old/chars/character", "rig": "mini", "price": 150, "info": "Koin +20%", "coin": 1.2},
	{"name": "Karyawan Toko (klasik)", "model": "old/chars/char-employee", "rig": "mini", "price": 300, "info": "Harga jual +25%", "sell": 1.25},
	{"name": "Ksatria", "model": "Knight", "rig": "kaykit", "price": 600, "info": "+1 nyawa", "hearts": 1},
	{"name": "Penyihir", "model": "Mage", "rig": "kaykit", "price": 900, "info": "Jurus +30%", "rage": 1.3},
	{"name": "Pemburu", "model": "Rogue_Hooded", "rig": "kaykit", "price": 1200, "info": "Lari +10%", "speed": 1.1},
	{"name": "Pengembara", "model": "Rogue", "rig": "kaykit", "price": 1500, "info": "Lari +8%, koin +15%", "speed": 1.08, "coin": 1.15},
	{"name": "Kerangka Insaf", "model": "Skeleton_Warrior", "rig": "kaykit", "price": 2000, "info": "+2 nyawa", "hearts": 2},
	{"name": "Zombie Jinak", "model": "old/chars/char-zombie", "rig": "mini", "price": 800, "info": "+1 nyawa, koin +10%", "hearts": 1, "coin": 1.1},
	{"name": "Vampir Tobat", "model": "old/chars/char-vampire", "rig": "mini", "price": 1800, "info": "Jurus +50%", "rage": 1.5},
]

# [id, judul, statistik, target bertingkat, hadiah koin per tingkat]
const MISSIONS := [
	["kayu", "Kumpulkan kayu", "wood", [50, 250, 1000], [60, 200, 600]],
	["emas", "Tambang emas", "gold", [10, 60, 250], [80, 250, 700]],
	["bara", "Tambang batu bara", "coal", [15, 80, 300], [60, 180, 500]],
	["musuh", "Kalahkan musuh", "kills", [30, 200, 1000], [80, 300, 900]],
	["bos", "Kalahkan bos", "bosses", [1, 5, 20], [150, 500, 1500]],
	["babak", "Selesaikan babak", "stages", [3, 12, 40], [100, 400, 1200]],
]

const DAILY := 50

# damage = pengali kekuatan kapak; reach = jarak serang; wait = jeda antar ayunan (detik).
# swing: "2h" ayunan dua tangan, "1h" satu tangan, "cast" sihir/tembak.
const WEAPONS := [
	{"name": "Kapak Penebang", "model": "weapons/axe_2handed.gltf", "damage": 1.0, "reach": 2.6, "wait": 0.40, "swing": "2h", "price": 0, "info": "Andalan penebang"},
	{"name": "Kapak Klasik", "model": "old/tools/kapak.glb", "damage": 1.1, "reach": 2.5, "wait": 0.38, "swing": "1h", "price": 100, "info": "Kapak dari versi lama"},
	{"name": "Kapak Lincah", "model": "weapons/axe_1handed.gltf", "damage": 0.8, "reach": 2.5, "wait": 0.28, "swing": "1h", "price": 150, "info": "Ringan dan cepat"},
	{"name": "Belati Kilat", "model": "weapons/dagger.gltf", "damage": 0.6, "reach": 2.3, "wait": 0.20, "swing": "1h", "price": 250, "info": "Paling cepat"},
	{"name": "Pedang Ksatria", "model": "weapons/sword_1handed.gltf", "damage": 1.3, "reach": 2.8, "wait": 0.36, "swing": "1h", "price": 400, "info": "Seimbang dan kuat"},
	{"name": "Bilah Tulang", "model": "weapons/Skeleton_Blade.gltf", "damage": 1.4, "reach": 2.7, "wait": 0.34, "swing": "1h", "price": 550, "info": "Rampasan kerangka"},
	{"name": "Kapak Tulang", "model": "weapons/Skeleton_Axe.gltf", "damage": 1.6, "reach": 2.7, "wait": 0.42, "swing": "2h", "price": 700, "info": "Tebasan berat"},
	{"name": "Pedang Raksasa", "model": "weapons/sword_2handed.gltf", "damage": 2.0, "reach": 3.2, "wait": 0.58, "swing": "2h", "price": 900, "info": "Lambat tapi dahsyat"},
	{"name": "Tongkat Sihir", "model": "weapons/staff.gltf", "damage": 1.2, "reach": 4.2, "wait": 0.50, "swing": "cast", "price": 1200, "info": "Jangkauan jauh"},
	{"name": "Busur Silang", "model": "weapons/crossbow_2handed.gltf", "damage": 1.0, "reach": 6.5, "wait": 0.60, "swing": "cast", "price": 1600, "info": "Serang dari sangat jauh"},
]


# Angka nyawa dan damage di layar (dikali 10 supaya bulat). Aturan tetap memakai nilai asli.
static func num(v: float) -> int:
	return roundi(maxf(v, 0.0) * 10.0)


static func theme_of(level: int) -> int:
	return ((level - 1) / 3) % THEMES.size()
