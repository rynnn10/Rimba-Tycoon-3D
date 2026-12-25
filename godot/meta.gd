# Update terakhir: Jumat, 25/12/2026 18:39 WIB
# Profil pemain di luar babak: koin, barang, upgrade, karakter, misi, rekor. Murni data.
class_name Meta
extends RefCounted


static func fresh() -> Dictionary:
	return {"ver": 1, "gua": {}, "kit": {}, "asah": 0, "taring": 0, "xp": 0, "skills": {}, "coins": 0, "wood": 0, "coal": 0, "gold": 0, "kristal": 0, "up": {}, "owned": [0], "char": 0, "arms": [0], "weapon": 0,
		"stats": {}, "claimed": {}, "daily": "", "board": [], "adv": {"solved": [], "at": 0, "seen": [0]}, "exp": {},
		"friends": [], "motto": "", "city": "", "province": "", "code": "", "key": "", "hunt": 0,
		"camp": {}, "meal": "", "charms": [], "slots": [], "pos_at": 0, "task": {}, "pet": "", "mined": {}, "seen": {}, "tutor": false, "garden": {}, "raya": {}, "forge": {}, "title": "", "mastery": {}, "rank": {},
		"weekly": {}, "cos": [], "wear": {}, "decor": [], "presets": {}, "login": {}, "pins": [],
		"rush": {}, "api": {}, "kilat": {}}


# Lengkapi simpanan lama dengan kunci yang belum ada.
static func load_from(saved: Dictionary) -> Dictionary:
	var p := fresh()
	for k in p:
		if saved.has(k):
			p[k] = saved[k].duplicate(true) if saved[k] is Dictionary or saved[k] is Array else saved[k]
	p.owned = p.owned.map(func(x): return int(x))
	p.arms = p.arms.map(func(x): return int(x))
	p.char = int(p.char)
	p.weapon = int(p.weapon)
	p.hunt = int(p.hunt)
	p.pos_at = int(p.pos_at)
	p.taring = int(p.taring)
	p.asah = int(p.asah)
	p.kit = p.kit.duplicate() if p.kit is Dictionary else {}
	p.gua = p.gua.duplicate() if p.gua is Dictionary else {}
	p.rush = p.rush if p.rush is Dictionary else {}
	p.api = p.api if p.api is Dictionary else {}
	p.kilat = p.kilat if p.kilat is Dictionary else {}
	p.raya = p.raya.duplicate() if p.raya is Dictionary else {}
	p.forge = p.forge.duplicate() if p.forge is Dictionary else {}
	p.mastery = p.mastery.duplicate() if p.mastery is Dictionary else {}
	p.rank = p.rank.duplicate() if p.rank is Dictionary else {}
	p.title = str(p.title)
	p.weekly = p.weekly if p.weekly is Dictionary and p.weekly.get("got") is Dictionary else {}
	p.cos = p.cos.filter(func(x): return Data.COSMETICS.has(x)) if p.cos is Array else []
	p.wear = p.wear if p.wear is Dictionary else {}
	p.presets = p.presets if p.presets is Dictionary else {}
	p.login = p.login if p.login is Dictionary else {}
	p.pins = p.pins.filter(func(x): return x is String) if p.pins is Array else []
	p.decor = p.decor.filter(func(x): return Data.DECOR.has(x)) if p.decor is Array else []
	p.garden = p.garden.duplicate() if p.garden is Dictionary and Data.CROPS.has(p.garden.get("crop")) else {}
	p.skills = p.skills.duplicate() if p.skills is Dictionary else {}
	if saved.has("xp"):
		p.xp = int(p.xp)
	else:  # pemain lama: EXP awal dari statistik yang sudah ada
		p.xp = mini(int(p.stats.get("fall", 0)) * 2 + int(p.stats.get("kills", 0)) * 5 + int(p.stats.get("bosses", 0)) * 55, xp_for(Data.LEVEL_MAX - 1))
	p.exp = p.exp.duplicate(true) if p.exp is Dictionary else {}
	p.adv = {"solved": p.adv.get("solved", []).map(func(x): return int(x)), "at": int(p.adv.get("at", 0)), "seen": p.adv.get("seen", [0]).map(func(x): return int(x))}
	return p


# ---------- level akun dan skill ----------

static func xp_for(n: int) -> int:  # EXP total untuk naik n kali
	return 50 * n * (n + 1)


static func level_of(p: Dictionary) -> int:
	var lv := 1
	while lv < Data.LEVEL_MAX and int(p.get("xp", 0)) >= xp_for(lv):
		lv += 1
	return lv


# Kabar naik level. Ditahan selama masih di arena / layar hasil (busy) supaya tidak menutupi hadiah.
# known baru dimajukan pemanggil kalau teks keluar, jadi beberapa level sekaligus tidak hilang dan tidak dobel.
static func level_news(known: int, now: int, busy: bool) -> String:
	if busy or known <= 0 or now <= known:
		return ""
	return "Naik ke level %d! +%d poin skill" % [now, now - known]


# [persen kerusakan, persen sisa] untuk layar hasil; jumlahnya selalu 100.
static func raya_percent(part: float) -> Array:
	var done := clampi(int(floorf(part * 100.0 + 0.0001)), 0, 100)
	return [done, 100 - done]


static func gain_xp(p: Dictionary, n: int) -> void:
	var before := level_of(p)
	p.xp = int(p.get("xp", 0)) + maxi(n, 0)
	for lv in range(before + 1, level_of(p) + 1):
		p.coins += Data.LEVEL_COIN * lv


static func skill(p: Dictionary, id: String) -> int:
	return clampi(int(p.get("skills", {}).get(id, 0)), 0, Data.SKILL_MAX)


static func points(p: Dictionary) -> int:
	var used := 0
	for id in Data.SKILLS:
		used += skill(p, id)
	return level_of(p) - 1 - used


static func learn(p: Dictionary, id: String) -> bool:
	if not Data.SKILLS.has(id) or points(p) < 1 or skill(p, id) >= Data.SKILL_MAX:
		return false
	p.skills[id] = skill(p, id) + 1
	return true


static func reset_skills(p: Dictionary) -> bool:
	if p.coins < Data.SKILL_RESET or p.skills.is_empty():
		return false
	p.coins -= Data.SKILL_RESET
	p.skills = {}
	return true


# Kemajuan satu ekspedisi (dibuat bila belum ada): zona terakhir, titik simpan, tamat, zona yang pernah dikunjungi, status tiap zona.
static func expedition(p: Dictionary, id: int) -> Dictionary:
	var key := str(id)
	if not p.exp.get(key) is Dictionary:
		p.exp[key] = {}
	# simpanan setengah rusak: kunci yang hilang diisi, bukan membuat game macet
	p.exp[key].merge({"zone": 0, "ckpt": 0, "done": false, "seen": [0], "zones": {}})
	return p.exp[key]


static func expedition_open(p: Dictionary, id: int) -> bool:
	var need: int = Data.EXPEDITIONS[id].need
	return need < 0 or bool(expedition(p, need).done)


static func zone_state(p: Dictionary, id: int, zone: int) -> Dictionary:
	var zones: Dictionary = expedition(p, id).zones
	if not zones.has(str(zone)):
		zones[str(zone)] = {}
	return zones[str(zone)]


static func level(p: Dictionary, key: String) -> int:
	return int(p.up.get(key, 0))


static func axe_damage(p: Dictionary) -> float:
	var forged := forge_level(p, forge_key(p))
	return (1.0 + 0.4 * level(p, "axe")) * gear(p).damage * (1.0 + Data.FORGE_STEP * forged)


# Yang ditempa: nomor senjata, atau "c<karakter>" untuk Asah Jurus milik karakter tanpa senjata.
static func forge_key(p: Dictionary) -> Variant:
	var hero := int(p.char)
	return "c%d" % hero if Data.CHARS[hero].has("power") else usable(hero, int(p.weapon))


static func forge_level(p: Dictionary, key: Variant) -> int:
	return clampi(int(p.get("forge", {}).get(str(key), 0)), 0, Data.FORGE.size())


# Tempa hanya senjata atau karakter yang dimiliki; bahan diambil hanya bila cukup semua.
static func temper(p: Dictionary, key: Variant) -> bool:
	var at := forge_level(p, key)
	var mine: bool = int(str(key).substr(1)) in p.owned if key is String else owns_weapon(p, key)
	if at >= Data.FORGE.size() or not mine or not pay(p, Data.FORGE[at]):
		return false
	p.forge[str(key)] = at + 1
	return true


static func mastery_level(p: Dictionary, hero: int) -> int:
	var done := int(p.get("mastery", {}).get(str(hero), 0))
	return Data.MASTERY.filter(func(need): return done >= need).size()


# Aksi nyata menambah penguasaan karakter yang dipakai; tiap tingkat baru dibayar sekali.
static func train(p: Dictionary, s: Dictionary) -> void:
	if s.mode in ["latih", "ajar"]:
		return
	var total: int = int(s.get("felled", 0)) + int(s.get("kills", 0)) + int(s.get("bosses", 0))
	var gain: int = maxi(total - int(s.get("mastered", 0)), 0)
	s.mastered = total
	s.mastery_gain = int(s.get("mastery_gain", 0)) + gain
	var hero := int(p.char)
	var before := mastery_level(p, hero)
	p.mastery[str(hero)] = int(p.mastery.get(str(hero), 0)) + gain
	for level in range(before, mastery_level(p, hero)):
		p.coins += Data.MASTERY_COINS[level]
		s.mastery_up = level + 1


const RANKS := "CBAS"


# Peringkat Gaya, murni dari cara bermain. Mengembalikan [huruf, tips].
static func grade(s: Dictionary, won: bool) -> Array:
	var hits: int = s.get("taken", 0)
	var dodges: int = s.get("perfects", 0)
	var fast := false
	match s.mode:
		"babak", "kilat": fast = won and float(s.time) >= 15.0 or (s.mode == "kilat" and won and hits <= 1)
		"api": fast = int(s.fire.wave) >= 8
		_: fast = won and float(s.elapsed) <= 150.0
	var points := (40 if won else 0) + (30 if hits == 0 else 20 if hits <= 2 else 10 if hits <= 5 else 0) \
		+ (20 if dodges >= 5 else 12 if dodges >= 2 else 6 if dodges >= 1 else 0) + (10 if int(s.get("fevers", 0)) > 0 else 0) + (10 if fast else 0)
	var letter := "S" if points >= 85 else "A" if points >= 65 else "B" if points >= 45 else "C"
	var tip := "Sempurna! Pertahankan."
	if letter != "S":
		tip = "Selesaikan targetnya dulu untuk nilai tinggi" if not won \
			else "Kurangi kena pukul: mundur saat tanda !" if hits > 2 \
			else "Pakai HINDAR saat aba-aba ! untuk kejar S" if dodges < 5 \
			else "Picu Demam Rimba untuk kejar S"
	return [letter, tip]


# Satu kalimat sebab kalah untuk layar hasil ("" bila menang). Angka diambil dari sesi itu sendiri.
static func diagnosis(s: Dictionary) -> String:
	var struck := "kena pukul %d×" % int(s.get("taken", 0))
	var boss: Array = s.get("enemies", []).filter(func(f): return f.kind == "bos")
	var left := ceili(clampf(boss[0].hp / maxf(boss[0].max, 1.0), 0.0, 1.0) * 100.0) if not boss.is_empty() else 0
	match s.get("mode", ""):
		"babak":
			var short: int = Game.target_for(s.level) - s.felled
			if Game.stars_for(s.felled, s.score, s.level) > 0 and s.hearts > 0:
				return ""
			return "Kurang %d pohon lagi · %s" % [short, struck] if short > 0 else "Target pohon cukup, tapi %s" % struck
		"raya":
			return "" if s.raya.won else "Bos sisa %d%% · coba Tempa / Asah atau makan Sup Jamur dulu" % raya_percent(s.raya.part)[1]
		"buru", "gua", "ekspedisi", "rantai":
			var won: bool = s.hunt.won if s.mode == "buru" else (s.rush.won if s.mode == "rantai" else s.get("cleared", false))
			if won and s.hearts > 0:
				return ""
			return "Bos sisa %d%% · coba Tempa / Asah atau makan Sup Jamur dulu" % left if left > 0 else "Belum sampai bos · %s" % struck
		"api":
			return "Api padam di gelombang %d · pasang menara lebih awal" % s.fire.wave if s.fire.hp <= 0.0 else "Pingsan di gelombang %d · %s" % [s.fire.wave, struck]
		"kilat":
			return "" if s.hearts > 0 else "Tantangan belum tuntas · %s" % struck
	return ""


# Isi papan rekor: waktu Rantai Bos sebagai MM:SS (server menyimpan detik bulat), Jaga Api sebagai gelombang.
static func board_text(by: String, value: int) -> String:
	if by.begins_with("chain"):
		return "%02d:%02d" % [value / 60, value % 60]
	return "Gelombang %d" % value if by == "fire" else str(value)


static func board_value(p: Dictionary, by: String, stage: int) -> int:
	match by:
		"hunt": return int(p.hunt)
		"kills": return int(p.stats.get("kills", 0))
		"chain0": return int(p.rush.get("best0", 0))
		"chain1": return int(p.rush.get("best1", 0))
		"fire": return int(p.api.get("best", 0))
	return best(p)


# Pengingat ringan di Persiapan Bos ("" bila tidak ada yang perlu diingatkan).
static func build_hint(p: Dictionary, mode: String) -> String:
	var hard: bool = (mode == "buru" and int(p.hunt) >= 3) or (mode == "raya" and raya_open(p) >= 1)
	if hard and forge_level(p, forge_key(p)) == 0:
		return "Senjata / jurus masih +0 untuk lawan sekuat ini"
	if slot_count(p) > 0 and p.slots.is_empty():
		return "Slot Jimat masih kosong"
	if str(p.meal) == "" and camp_level(p, "dapur") > 0:
		return "Belum makan bekal dari Dapur"
	return ""


const BADGES := ["Penyelamat", "Pembantu Api", "Pemicu Reaksi", "Pemukul Terberat", "Penebang Cepat"]


# Satu lencana per pemain, urut sesuai daftar. jasa = [membangunkan, bangun Api, reaksi, kerusakan, pohon].
static func mvp(seats: Array) -> Array:
	var out := seats.map(func(_x): return "")
	for kind in BADGES.size():
		var best := -1
		for i in seats.size():
			var n: int = seats[i].get("jasa", [0, 0, 0, 0, 0])[kind]
			if out[i] == "" and n > 0 and (best < 0 or n > seats[best].jasa[kind]):
				best = i
		if best >= 0:
			out[best] = BADGES[kind]
	return out.map(func(x): return x if x != "" else "Rekan Setia")


static func rank_save(p: Dictionary, how: String, letter: String) -> String:
	if RANKS.find(letter) > RANKS.find(str(p.rank.get(how, " "))) or not p.rank.has(how):
		p.rank[how] = letter
	return p.rank[how]


# Tingkat World Boss tertinggi yang boleh dipilih.
static func raya_open(p: Dictionary) -> int:
	if float(p.raya.get("best", 0.0)) < 1.0:
		return 0
	return clampi(int(p.raya.get("tier", 0)) + 1, 1, Data.RAYA_TIERS.size() - 1)


# Serangan yang dipakai: senjata terpilih, atau jurus bawaan bagi karakter tanpa senjata.
static func gear(p: Dictionary) -> Dictionary:
	var hero: Dictionary = Data.CHARS[int(p.char)]
	return hero.power if hero.has("power") else Data.WEAPONS[usable(int(p.char), int(p.weapon))]


static func can_use(char_i: int, weapon: int) -> bool:
	return Data.WEAPONS[weapon].kind in Data.CHARS[char_i].get("uses", [])


# Senjata yang benar-benar dipegang: pilihan pemain bila cocok, kalau tidak senjata bawaan.
static func usable(char_i: int, weapon: int) -> int:
	return weapon if can_use(char_i, weapon) else int(Data.CHARS[char_i].get("start", weapon))


static func owns_weapon(p: Dictionary, i: int) -> bool:
	return i in p.arms or i == int(Data.CHARS[p.char].get("start", -1))


# Beli (bila belum punya) lalu pakai.
static func pick_weapon(p: Dictionary, i: int) -> bool:
	if not can_use(p.char, i):
		return false
	if not owns_weapon(p, i):
		if p.coins < Data.WEAPONS[i].price:
			return false
		p.coins -= Data.WEAPONS[i].price
		p.arms.append(i)
	p.weapon = i
	return true


static func price(p: Dictionary, key: String) -> int:
	var full: int = Data.UPGRADES[key].base * (level(p, key) + 1)
	return int(full * 0.7) if key == "axe" and int(p.get("asah", 0)) > 0 else full


static func upgrade(p: Dictionary, key: String) -> bool:
	if level(p, key) >= Data.UPGRADES[key].max or p.coins < price(p, key):
		return false
	p.coins -= price(p, key)
	if key == "axe" and int(p.get("asah", 0)) > 0:
		p.asah -= 1  # batu asah terpakai
	p.up[key] = level(p, key) + 1
	return true


static func sell(p: Dictionary, good: String) -> int:
	var bonus: float = Data.CHARS[p.char].get("sell", 1.0)
	var got := int(p[good] * Data.PRICES[good] * bonus)
	if good == "wood":
		count(p, "sell_wood", int(p.wood))
	p[good] = 0
	p.coins += got
	return got


# Beli (bila belum punya) lalu pakai.
static func pick_char(p: Dictionary, i: int) -> bool:
	if not i in p.owned:
		if p.coins < Data.CHARS[i].price:
			return false
		p.coins -= Data.CHARS[i].price
		p.owned.append(i)
	p.char = i
	return true


static func tier(p: Dictionary, id: String) -> int:
	return int(p.claimed.get(id, 0))


static func can_claim(p: Dictionary, m: Array) -> bool:
	var t := tier(p, m[0])
	return t < m[3].size() and int(p.stats.get(m[2], 0)) >= m[3][t]


static func claim(p: Dictionary, m: Array) -> int:
	if not can_claim(p, m):
		return 0
	var reward: int = m[4][tier(p, m[0])]
	p.claimed[m[0]] = tier(p, m[0]) + 1
	p.coins += reward
	gain_xp(p, 60)
	return reward


static func daily(p: Dictionary, today: String) -> int:
	if p.daily == today:
		return 0
	p.daily = today
	p.coins += Data.DAILY
	return Data.DAILY


# ---------- Markas Rimba ----------

# Biaya: kunci sama dengan isi gudang ("wood", "coal", "gold", "kristal", "coins").
static func can_pay(p: Dictionary, cost: Dictionary) -> bool:
	return cost.keys().all(func(k): return int(p[k]) >= cost[k])


static func pay(p: Dictionary, cost: Dictionary) -> bool:
	if not can_pay(p, cost):
		return false
	for k in cost:
		p[k] -= cost[k]
	return true


static func camp_level(p: Dictionary, key: String) -> int:
	return int(p.camp.get(key, 0))


static func camp_cost(p: Dictionary, key: String) -> Dictionary:
	var out := {}
	for k in Data.CAMP[key].cost:
		out[k] = Data.CAMP[key].cost[k] * (camp_level(p, key) + 1)
	return out


static func build(p: Dictionary, key: String, now: int) -> bool:
	if camp_level(p, key) >= Data.CAMP[key].max:
		return false
	var cost := camp_cost(p, key)
	if not can_pay(p, cost):
		return false
	if key == "pos":
		collect(p, now)  # hasil lama dihitung dengan level lama
		p.pos_at = now
	pay(p, cost)
	p.camp[key] = camp_level(p, key) + 1
	if key == "pos":
		p.stats["pos"] = 1
	return true


# Hadiah tutorial: Pos Penebang level 1 tanpa bayar.
static func gift_pos(p: Dictionary, now: int) -> void:
	if camp_level(p, "pos") == 0:
		p.camp["pos"] = 1
		p.pos_at = now
		p.stats["pos"] = 1


static func pick_pet(p: Dictionary, id: String) -> bool:
	if id != "" and camp_level(p, "kandang") < Data.PETS[id].need:
		return false
	p.pet = id
	return true


# Bestiary: hitung musuh yang dikalahkan per jenis (bos dibedakan per tema).
static func see(p: Dictionary, kind: String) -> void:
	p.seen[kind] = int(p.seen.get(kind, 0)) + 1


# Sisa tambang daerah Cari Sumber Daya, supaya keluar-masuk tidak mengisinya lagi.
static func remember_mine(p: Dictionary, s: Dictionary, now: int) -> void:
	var left: Array = s.ores.filter(func(o): return o.type != "peti" and not o.has("until")).map(func(o): return o.type)
	var chests: int = int(s.chests) + s.ores.filter(func(o): return o.type == "peti").size()
	if left.size() >= Data.JELAJAH_ORES.size() and chests >= Data.CHESTS:
		return  # belum ada yang diambil
	var key := str(s.theme)
	var old: Dictionary = p.mined.get(key, {})
	var at: int = old.at if not old.is_empty() and now - int(old.at) < Data.MINED_WAIT else now
	p.mined[key] = {"at": at, "ores": left, "chests": chests}


static func pos_pending(p: Dictionary, now: int) -> int:
	var hours := clampf((now - int(p.pos_at)) / 3600.0, 0.0, Data.POS_HOURS)
	return int(hours * Data.POS_RATE * camp_level(p, "pos"))


# Hasil para pekerja Pos sejak terakhir dikumpulkan (dibatasi sama seperti koin).
static func pos_goods(p: Dictionary, now: int) -> Dictionary:
	var hours := clampf((now - int(p.pos_at)) / 3600.0, 0.0, Data.POS_HOURS)
	var out := {}
	for k in Data.WORKER:
		out[k] = int(hours * Data.WORKER[k] * camp_level(p, "pos"))
	return out


static func collect(p: Dictionary, now: int) -> int:
	var got := pos_pending(p, now)
	if got > 0:
		var goods := pos_goods(p, now)
		for k in goods:
			p[k] += goods[k]
		p.coins += got
		p.pos_at = now
	return got


# Hadiah World Boss sesuai porsi nyawa yang dikurangi. Penuh sekali sehari; sesudahnya hanya seperempat koin.
static func raya_reward(p: Dictionary, part: float, today: String, theme: int, time := 0.0, tier := 0) -> Dictionary:
	part = clampf(part, 0.0, 1.0)
	var full: bool = p.raya.get("day", "") != today
	var bonus: float = Data.RAYA_TIERS[tier].reward
	var got := {"coins": int(Data.RAYA_REWARD.coins * bonus * part * (1.0 if full else 0.25)), "taring": 0, "kristal": 0, "full": full}
	if full and part >= 0.1:  # percobaan yang gagal total tidak menghabiskan jatah hari ini
		got.taring = int(Data.RAYA_REWARD.taring * bonus * part)
		got.kristal = int(Data.RAYA_REWARD.kristal * bonus * part)
		p.raya.day = today
	for k in ["coins", "taring", "kristal"]:
		p[k] += got[k]
	if tier == 0:  # persen dan rekor lama tetap milik tingkat Biasa
		p.raya.best = maxf(float(p.raya.get("best", 0.0)), part)
	var key := "fast" if tier == 0 else "fast%d" % tier
	var fast := float(p.raya.get(key, 0.0))
	got.record = part >= 1.0 and time > 0.0 and (fast <= 0.0 or time < fast)
	if got.record:
		p.raya[key] = time
	if part >= 1.0:
		p.raya.tier = maxi(int(p.raya.get("tier", 0)), tier)
		p.title = "Penakluk %s" % Data.THEMES[theme].name
	return got


static func plant(p: Dictionary, id: String, now: int) -> bool:
	if not p.garden.is_empty() or camp_level(p, "kebun") < Data.CROPS[id].need or not pay(p, Data.CROPS[id].cost):
		return false
	p.garden = {"crop": id, "at": now}
	return true


# Detik sampai panen; 0 = siap, -1 = tidak ada tanaman.
static func garden_left(p: Dictionary, now: int) -> int:
	if p.garden.is_empty():
		return -1
	return maxi(int(p.garden.at) + int(Data.CROPS[p.garden.crop].hours) * 3600 - now, 0)


static func harvest(p: Dictionary, now: int) -> Dictionary:
	if garden_left(p, now) != 0:
		return {}
	var gain: Dictionary = Data.CROPS[p.garden.crop].gain
	for k in gain:
		if Data.RECIPES.has(k):  # ramuan masuk stok bekal
			p.kit[k] = int(p.kit.get(k, 0)) + gain[k]
		else:
			p[k] += gain[k]
	p.garden = {}
	return gain


static func cook(p: Dictionary, meal: String) -> bool:
	if p.meal != "" or camp_level(p, "dapur") < Data.MEALS[meal].need or not pay(p, Data.MEALS[meal].cost):
		return false
	p.meal = meal
	return true


static func slot_count(p: Dictionary) -> int:
	var altar := camp_level(p, "altar")
	return 0 if altar == 0 else (1 if altar < 3 else 2)


# Buat jimat (sekali), lalu pasang atau lepas. Mengembalikan false bila tidak bisa.
static func toggle_charm(p: Dictionary, id: String) -> bool:
	if slot_count(p) == 0:
		return false
	if not id in p.charms:
		if Data.CHARMS[id].get("forge", false) or not pay(p, Data.CHARMS[id].cost):
			return false
		p.charms.append(id)
	if id in p.slots:
		p.slots.erase(id)
		return true
	p.slots.append(id)
	while p.slots.size() > slot_count(p):
		p.slots.pop_front()
	return true


# ---------- Gua Rahasia ----------

static func gua_open(p: Dictionary) -> bool:
	return expedition(p, 0).done


# Tamat: catat dan beri hadiah. Mengembalikan koinnya.
static func gua_clear(p: Dictionary, diff: int, seconds: int) -> int:
	p.gua.cleared = int(p.gua.get("cleared", 0)) + 1
	var best := int(p.gua.get("best%d" % diff, 0))
	p.gua["best%d" % diff] = seconds if best == 0 else mini(best, seconds)
	var coins := int(Data.GUA_COIN * Data.GUA_REWARD[diff])
	p.coins += coins
	p.kristal = int(p.kristal) + 2 + diff * 2
	p.taring = int(p.taring) + diff
	return coins


# ---------- Bengkel ----------

static func can_craft(p: Dictionary, id: String) -> bool:
	var r: Dictionary = Data.RECIPES[id]
	return camp_level(p, "bengkel") >= r.need and can_pay(p, r.cost) and not (id == "taring" and "taring" in p.charms)


# Bayar dan tambah dalam satu langkah, jadi tidak bisa dobel atau gratis.
static func craft(p: Dictionary, id: String) -> bool:
	if not can_craft(p, id):
		return false
	pay(p, Data.RECIPES[id].cost)
	match id:
		"asah":
			p.asah = int(p.asah) + 1
		"taring":
			p.charms.append("taring")
		_:
			p.kit[id] = int(p.kit.get(id, 0)) + 1
	return true


static func markas_levels(p: Dictionary) -> Dictionary:
	var out := {}
	for key in Data.CAMP:
		out[key] = camp_level(p, key)
	return out


# ---------- misi harian ----------

# Tiga misi hari ini (sama sepanjang hari); hitungan diulang saat tanggal berganti.
static func tasks(p: Dictionary, today: String) -> Array:
	if p.task.get("date", "") != today:
		var pool := range(Data.TASKS.size())
		var picked := []
		var seed_value := absi(today.hash())
		for i in 3:
			picked.append(pool.pop_at((seed_value + i * 7919) % pool.size()))
		p.task = {"date": today, "ids": picked, "got": {}, "done": []}
	return p.task.ids.map(func(i): return Data.TASKS[i])


static func count(p: Dictionary, stat: String, n := 1) -> void:
	if stat == "perfect":  # juga untuk prestasi (tidak diulang tiap hari)
		p.stats[stat] = int(p.stats.get(stat, 0)) + n
	if p.task.has("got"):
		p.task.got[stat] = int(p.task.got.get(stat, 0)) + n
	if p.weekly.has("got"):
		p.weekly.got[stat] = int(p.weekly.got.get(stat, 0)) + n


# ---------- misi mingguan ----------

# Nomor minggu yang berganti tiap Senin 00:00; `local` = detik unix waktu setempat (1 Jan 1970 hari Kamis).
static func week_of(local: int) -> int:
	return (local / 86400 + 3) / 7


# Sisa waktu sampai misi harian (tengah malam) dan mingguan (Senin) berganti. `local` = detik waktu lokal.
static func reset_text(local: int) -> String:
	var day := 86400 - local % 86400
	var week := 604800 - (local + 3 * 86400) % 604800
	return "Harian ganti %d jam %d menit lagi  ·  Mingguan %d hari %d jam lagi" % [day / 3600, day % 3600 / 60, week / 86400, week % 86400 / 3600]


# Tiga misi minggu ini. Hanya maju: jam HP yang dimundurkan tidak mengulang minggu.
# Jam yang DIMAJUKAN tidak bisa dicegah tanpa server.
static func weekly(p: Dictionary, week: int) -> Array:
	if week > int(p.weekly.get("week", -1)):
		var pool := range(Data.WEEKLY.size())
		var picked := []
		var seed_value := absi(str(week).hash())
		for i in 3:
			picked.append(pool.pop_at((seed_value + i * 7919) % pool.size()))
		p.weekly = {"week": week, "ids": picked, "got": {}, "done": []}
	return p.weekly.ids.map(func(i): return Data.WEEKLY[int(i)])


static func weekly_ready(p: Dictionary, t: Array) -> bool:
	return not t[0] in p.weekly.done and int(p.weekly.got.get(t[0], 0)) >= t[2]


static func claim_weekly(p: Dictionary, t: Array) -> bool:
	if not weekly_ready(p, t):
		return false
	p.weekly.done.append(t[0])
	for k in t[3]:
		p[k] = int(p[k]) + int(t[3][k])
	gain_xp(p, 120)
	return true


# ---------- kosmetik (hanya tampilan) ----------

static func earned(p: Dictionary, need: String) -> bool:
	match need:
		"level":
			return level_of(p) >= 30
		"raya":
			return float(p.raya.get("best", 0.0)) >= 1.0 or str(p.title).begins_with("Penakluk")
		"eksp":
			return bool(p.exp.get("2", p.exp.get(2, {})).get("done", false))
		"gua":
			return int(p.gua.get("best2", 0)) > 0
		"rantai":
			return int(p.rush.get("best1", 0)) > 0
		"api":
			return int(p.api.get("best", 0)) >= 10
	return false


# Kemajuan menuju satu syarat kosmetik: [sekarang, target].
static func progress(p: Dictionary, need: String) -> Array:
	match need:
		"level":
			return [mini(level_of(p), 30), 30]
		"raya":
			return [100 if earned(p, need) else int(float(p.raya.get("best", 0.0)) * 100.0), 100]
		"api":
			return [mini(int(p.api.get("best", 0)), 10), 10]
	return [1 if earned(p, need) else 0, 1]


# Catat kosmetik yang syaratnya sudah terpenuhi (berlaku surut untuk pemain lama). Mengembalikan yang baru.
static func unlock_cosmetics(p: Dictionary) -> Array:
	var fresh_ones := []
	for id in Data.COSMETICS:
		if not id in p.cos and earned(p, Data.COSMETICS[id].need):
			p.cos.append(id)
			fresh_ones.append(id)
	return fresh_ones


static func wear(p: Dictionary, id: String) -> bool:
	if not id in p.cos:
		return false
	var kind: String = Data.COSMETICS[id].kind
	p.wear[kind] = "" if p.wear.get(kind, "") == id else id
	return true


static func worn(p: Dictionary, kind: String) -> Dictionary:
	var id := str(p.wear.get(kind, ""))
	return Data.COSMETICS[id] if id in p.cos and Data.COSMETICS.has(id) else {}


static func title_of(p: Dictionary) -> String:
	return str(worn(p, "title").get("name", p.title))


# ---------- penanda di layar ----------

# Waktu per bingkai (bukan jaringan).
static func frame_level(fps: float) -> String:
	return "%d ms/frame" % roundi(1000.0 / maxf(fps, 1.0))


# Jeda jaringan (ms). Di bawah 0 = putus.
static func ping_level(ms: int) -> String:
	return "putus" if ms < 0 else "%d ms" % ms


# Ringkasan "Uji Performa": FPS rata-rata, FPS 1% terendah, preset yang disarankan (1 Hemat, 2 Normal, 3 Tinggi).
static func perf_report(times_ms: Array) -> Dictionary:
	if times_ms.is_empty():
		return {"avg": 0, "low": 0, "gfx": 1}
	var sorted := times_ms.duplicate()
	sorted.sort()
	var total := 0.0
	for t in sorted:
		total += t
	var worst: Array = sorted.slice(sorted.size() - maxi(1, sorted.size() / 100))
	var slow := 0.0
	for t in worst:
		slow += t
	var avg := roundi(1000.0 * sorted.size() / maxf(total, 1.0))
	var low := roundi(1000.0 * worst.size() / maxf(slow, 1.0))
	return {"avg": avg, "low": low, "gfx": 1 if avg < 30 or low < 15 else (2 if avg < 50 or low < 30 else 3)}


# Pemain baru: daftar mode diringkas.
static func newcomer(p: Dictionary, unlocked: int) -> bool:
	return level_of(p) < 5 and unlocked <= 3


# "kamu X" pada saran SERANG: hijau bercentang bila cukup, jingga bila kurang.
static func suggest_mine(need: int, mine: int) -> Array:
	return ["kamu %d ✓" % mine, "4ade80"] if mine >= need else ["kamu %d" % mine, "fb923c"]


# Urutan saran untuk pemain baru (belum Lv 5 atau belum menamatkan Babak 3); 0 = tanpa penanda.
static func beginner_step(level: int, unlocked: int, mode: String, stars := {}) -> int:
	var tamat3 := unlocked >= 4 or ["1", "2", "3"].all(func(k): return int(stars.get(k, 0)) > 0)
	if level >= 5 and tamat3:
		return 0
	return ["babak", "buru", "jelajah"].find(mode) + 1


# Jam HP pernah dimajukan lalu dikembalikan: waktu mulai di masa depan ditarik ke sekarang,
# supaya Pos dan Kebun tidak macet menunggu jam "masa depan" itu.
static func fix_clock(p: Dictionary, now: int) -> void:
	p.pos_at = mini(int(p.pos_at), now)
	if not p.garden.is_empty():
		p.garden.at = mini(int(p.garden.at), now)


# Notifikasi yang masih di depan: [id, waktu (detik unix), judul, pesan].
static func reminders(p: Dictionary, now: int) -> Array:
	var out := []
	var full := int(p.pos_at) + Data.POS_HOURS * 3600
	if camp_level(p, "pos") > 0 and full > now:
		out.append([1, full, "Pos Penebang penuh", "Hasil %d jam siap dikumpulkan." % Data.POS_HOURS])
	if garden_left(p, now) > 0:
		out.append([2, now + garden_left(p, now), "Kebun Rimba siap panen", Data.CROPS[p.garden.crop].name + " sudah bisa dipanen."])
	return out


# Catatan Rimba: terbaru di atas, paling banyak 20.
static func add_note(rows: Array, text: String, stamp: String) -> Array:
	return ([[stamp, text]] + rows).slice(0, 20)


# Urutan kartu di layar Karakter / Senjata. filter: semua, punya, kunci. Urut naik harga, turun untuk angka lain.
static func pick_list(items: Array, owned: Array, shown: Array, filter: String, sort: String) -> Array:
	var out := shown.filter(func(i): return filter == "semua" or (i in owned) == (filter == "punya"))
	if sort != "":
		var value := func(i) -> float:
			var it: Dictionary = items[i]
			return float(it.get(sort, {"hearts": 0.0, "speed": 1.0, "rage": 1.0}.get(sort, 0.0)))
		out.sort_custom(func(a, b):
			var x: float = value.call(a)
			var y: float = value.call(b)
			if x == y:
				return a < b
			return x < y if sort in ["price", "wait"] else x > y)
	return out


# Selisih terhadap yang dipakai: [" +1", warna] atau ["", ""] bila sama. better = 1 bila lebih besar lebih baik.
static func diff_text(value: float, used: float, better := 1, unit := "") -> Array:
	var d := value - used
	if is_zero_approx(d):
		return ["", ""]
	return ["%s%s%s" % ["+" if d > 0 else "-", koma(absf(d), 0 if absf(d - roundf(d)) < 0.001 else 2), unit], "4ade80" if d * better > 0 else "f87171"]


# ---------- mode, hiasan, data uji ----------

static func mode_lock(p: Dictionary, id: String) -> String:
	if id == "gua" and not gua_open(p):
		return "Tamatkan Ekspedisi %s" % Data.EXPEDITIONS[0].name
	if id == "raya" and level_of(p) < Data.RAYA_LEVEL:
		return "Capai level %d" % Data.RAYA_LEVEL
	if id == "rantai" and p.hunt < Data.RUSH_NEED:
		return "Tamatkan %d peta Perburuan Bos" % Data.RUSH_NEED
	return ""


# Hasil Rantai Bos yang tamat. Mengembalikan true bila waktu tercepat baru.
static func rush_clear(p: Dictionary, v: int, seconds: int) -> bool:
	var best := int(p.rush.get("best%d" % v, 0))
	var record := best == 0 or seconds < best
	p.rush["best%d" % v] = seconds if record else best
	p.coins += Data.RUSH[v].coins
	p.kristal = int(p.kristal) + Data.RUSH[v].kristal
	return record


# Gelombang tertinggi Jaga Api Unggun (yang berhasil dilewati).
static func fire_record(p: Dictionary, waves: int) -> bool:
	if waves <= int(p.api.get("best", 0)):
		return false
	p.api["best"] = waves
	return true


# Bonus Tantangan Kilat: sekali sehari. Mengembalikan true bila diberikan.
static func kilat_win(p: Dictionary, today: String) -> bool:
	if str(p.kilat.get("day", "")) == today:
		return false
	p.kilat["day"] = today
	p.coins += Data.KILAT_COINS
	p.kristal = int(p.kristal) + Data.KILAT_KRISTAL
	return true


static func buy_decor(p: Dictionary, id: String) -> bool:
	if id in p.decor or not can_pay(p, Data.DECOR[id].cost):
		return false
	pay(p, Data.DECOR[id].cost)
	p.decor.append(id)
	return true


const TELEMETRY := ["mode", "account_level", "stage_index", "attack_power", "remaining_hp", "session_duration", "outcome", "damage_dealt", "boss_hp_pct", "fps_min", "fps_average", "ram_peak", "game_version", "gfx_preset"]


# Satu baris data uji. Nyawa, serangan, dan lama main diambil dari keadaan TERAKHIR game (bukan cuplikan
# tiap detik): dulu pingsan tercatat masih punya nyawa dan waktu jeda ikut terhitung.
static func telemetry_row(sample: Dictionary, s: Dictionary) -> Dictionary:
	var seen: bool = sample.frames > 0
	var boss: Array = s.get("enemies", []).filter(func(f): return f.kind == "bos")
	return {"game_version": sample.get("version"), "gfx_preset": sample.get("gfx"), "mode": sample.mode, "account_level": sample.get("account"), "stage_index": sample.level, "outcome": outcome(sample.get("end", {}), s),
		"damage_dealt": roundi(float(s.get("total", 0.0))),
		# bertahan: hanya bos yang masih hidup saat sesi berakhir
		"boss_hp_pct": ceili(boss[0].hp / boss[0].max * 100.0) if boss.size() else (0 if int(s.get("bosses", 0)) > 0 and sample.mode != "bertahan" else null),
		"attack_power": snappedf(float(s.damage), 0.01), "remaining_hp": maxi(int(s.hearts), 0),
		"session_duration": int(s.elapsed), "fps_min": int(sample.low) if seen else null,
		"fps_average": snappedf(sample.sum / sample.frames, 0.1) if seen else null, "ram_peak": int(sample.ram) if sample.ram > 0.0 else null}


# Hasil sesi: menang, pingsan, waktu_habis, atau keluar (belum tamat saat ditinggalkan).
static func outcome(end: Dictionary, s: Dictionary) -> String:
	if end.get("fainted", false) or int(s.get("hearts", 1)) <= 0:
		return "pingsan"
	if end.is_empty():
		return "keluar"
	return "menang" if int(end.get("stars", 0)) > 0 else "waktu_habis"


# Angka bulat tanpa ".0", pecahan dua angka. Baris lama ("level") dipindah ke stage_index.
static func tidy(rows: Array) -> Array:
	return rows.map(func(row):
		var out := {}
		for k in TELEMETRY:
			var v = row.get(k, row.get("level") if k == "stage_index" else null)
			if k == "damage_dealt" and v != null:
				v = roundi(float(v))  # baris lama pecahan ikut dibulatkan
			elif v is float:
				v = int(v) if v == floorf(v) else snappedf(v, 0.01)
			out[k] = v
		return out)


# Angka lencana menu: besar sekali cukup ditulis "9+".
static func badge_text(n: int) -> String:
	return "9+" if n > 9 else str(n)


# Angka yang tidak tersedia dibiarkan kosong (null), tidak dikarang.
# ---------- preset (karakter, senjata, peliharaan, jimat) ----------

const PRESET_TAGS := ["", "Tebang", "Bos", "Jelajah", "Gua"]


static func next_tag(p: Dictionary, i: int) -> void:
	var kept: Dictionary = p.presets.get(str(i), {})
	if not kept.is_empty():
		kept.tag = PRESET_TAGS[(PRESET_TAGS.find(kept.get("tag", "")) + 1) % PRESET_TAGS.size()]


static func save_preset(p: Dictionary, i: int) -> void:
	var tag: String = p.presets.get(str(i), {}).get("tag", "")
	p.presets[str(i)] = {"tag": tag, "char": int(p.char), "weapon": int(p.weapon), "pet": str(p.pet), "slots": p.slots.duplicate()}


# Hanya yang masih dimiliki yang dipakai.
static func apply_preset(p: Dictionary, i: int) -> bool:
	var set_: Dictionary = p.presets.get(str(i), {})
	if set_.is_empty() or not int(set_.char) in p.owned:
		return false
	p.char = int(set_.char)
	if int(set_.weapon) in p.arms:
		p.weapon = int(set_.weapon)
	p.pet = str(set_.pet)
	p.slots = set_.slots.filter(func(x): return x in p.charms)
	return true


# ---------- login 7 hari ----------

# `day` = nomor hari lokal. Jam dimundurkan tidak memberi hadiah; urutan ulang bila terlewat lebih dari 1 hari.
static func login_state(p: Dictionary, day: int) -> Dictionary:
	var last := int(p.login.get("day", 0))
	var at := int(p.login.get("next", 0)) % Data.LOGIN.size()
	if day <= last:
		return {"ready": false, "at": at}
	return {"ready": true, "at": 0 if day - last > 2 else at}


static func login_text(reward: Dictionary) -> String:
	return " + ".join(reward.keys().map(func(k): return "%d %s" % [reward[k], Data.LOGIN_NAMES[k]]))


static func claim_login(p: Dictionary, day: int) -> String:
	var state := login_state(p, day)
	if not state.ready:
		return ""
	var reward: Dictionary = Data.LOGIN[state.at]
	for k in reward:
		if k == "obat":
			p.kit[k] = int(p.kit.get(k, 0)) + reward[k]
		else:
			p[k] = int(p[k]) + reward[k]
	p.login = {"day": day, "next": state.at + 1}
	return login_text(reward)


# ---------- "Siap Diambil" ----------

# Yang bisa diambil, per jenis: [ikon, nama, jumlah].
static func ready_parts(p: Dictionary, today: String, week: int, day: int, now := 0) -> Array:
	weekly(p, week)
	var out := []
	if login_state(p, day).ready:
		out.append(["kantung", "Login", 1])
	var misi: int = notices(p, today, 0).prestasi
	if misi > 0:
		out.append(["gulungan", "Misi", misi])
	var pos := camp_level(p, "pos")
	if pos > 0 and now > 0 and pos_pending(p, now) >= Data.POS_RATE * pos:
		out.append(["coins", "Pos", 1])
	if now > 0 and garden_left(p, now) == 0:
		out.append(["bibit", "Kebun", 1])
	return out


static func ready_count(p: Dictionary, today: String, week: int, day: int, now := 0) -> int:
	var n := 0
	for part in ready_parts(p, today, week, day, now):
		n += part[2]
	return n


static func prestasi_badge(p: Dictionary, today: String, day: int) -> int:
	return notices(p, today, 0).prestasi + (1 if login_state(p, day).ready else 0)


# Berapa hari dari 7 yang sudah diambil pada putaran ini.
static func login_progress(p: Dictionary, day: int) -> int:
	var state := login_state(p, day)
	return state.at if state.ready else int(p.login.get("next", 0))


# Cukup atau kurang, per bahan.
static func cost_state(p: Dictionary, cost: Dictionary) -> Array:
	return cost.keys().map(func(k): return {"key": k, "need": int(cost[k]), "ok": int(p[k]) >= int(cost[k]), "short": maxi(int(cost[k]) - int(p[k]), 0)})


# Mode yang paling cocok untuk mengerjakan sebuah misi (kunci misi atau statistiknya).
static func mission_mode(key: String) -> String:
	if key in ["boss", "bos", "bosses", "kill", "kills", "musuh"]:
		return "buru"
	if key in ["sell_wood", "ore", "gold", "emas", "coal", "bara"]:
		return "jelajah"
	if key in ["trip"]:
		return "ekspedisi"
	if key in ["pos", "markas"]:
		return "markas"
	return "babak"


static func claim_all(p: Dictionary, today: String, week: int, day: int, now := 0) -> int:
	var n := 1 if claim_login(p, day) != "" else 0
	if now > 0:
		var pos := camp_level(p, "pos")
		if pos > 0 and pos_pending(p, now) >= Data.POS_RATE * pos and collect(p, now) > 0:
			n += 1
		if garden_left(p, now) == 0 and not harvest(p, now).is_empty():
			n += 1
	for t in weekly(p, week):
		n += 1 if claim_weekly(p, t) else 0
	for t in tasks(p, today):
		n += 1 if claim_task(p, t) > 0 else 0
	for m in Data.MISSIONS:
		n += 1 if claim(p, m) > 0 else 0
	return n


# Angka SERANG yang tampil di layar, untuk dibandingkan dengan saran mode.
static func serang(p: Dictionary) -> int:
	return Data.num(axe_damage(p) * (1.0 + 0.04 * skill(p, "kuat")))


static func telemetry_csv(rows: Array) -> String:
	var lines := [",".join(TELEMETRY)]
	for row in tidy(rows):
		lines.append(",".join(TELEMETRY.map(func(k): return "" if row[k] == null else ("%.2f" % row[k] if row[k] is float else str(row[k])))))
	return "\n".join(lines) + "\n"


static func claim_task(p: Dictionary, t: Array) -> int:
	if t[0] in p.task.done or int(p.task.got.get(t[0], 0)) < t[2]:
		return 0
	p.task.done.append(t[0])
	p.coins += t[3]
	gain_xp(p, 40)
	return t[3]


# ---------- tawaran pedagang misterius (setengah harga) ----------

static func deal(p: Dictionary, roll: int) -> Dictionary:
	var open: Array = Data.UPGRADES.keys().filter(func(k): return level(p, k) < Data.UPGRADES[k].max)
	var supplies := Data.SUPPLIES.keys()
	if roll % 2 == 0 and not open.is_empty():
		var key: String = open[roll / 2 % open.size()]
		return {"up": key, "label": "%s level %d" % [Data.UPGRADES[key].name, level(p, key) + 1], "price": price(p, key) / 2}
	var id: String = supplies[roll / 2 % supplies.size()]
	return {"supply": id, "label": Data.SUPPLIES[id][0], "price": Data.SUPPLIES[id][1] / 2}


static func take_deal(p: Dictionary, d: Dictionary) -> bool:
	if p.coins < d.price:
		return false
	p.coins -= d.price
	if d.has("up"):
		p.up[d.up] = level(p, d.up) + 1
	return true


# Nama power-up emas dan jurus putaran mengikuti senjata yang dipegang.
static func gold_name_of(char_i: int, weapon: int) -> String:
	if Data.CHARS[char_i].has("power"):
		return "TENAGA EMAS"
	return {"kapak": "KAPAK EMAS", "pedang": "PEDANG EMAS", "belati": "BELATI EMAS", "sihir": "TONGKAT EMAS", "busur": "BUSUR EMAS"}[Data.WEAPONS[usable(char_i, weapon)].kind]


static func gold_name(p: Dictionary) -> String:
	return gold_name_of(int(p.char), int(p.weapon))


static func jurus_name(p: Dictionary) -> String:
	var hero: Dictionary = Data.CHARS[int(p.char)]
	if hero.has("power"):
		return hero.power.jurus_name
	return "Putaran " + {"kapak": "Kapak", "pedang": "Pedang", "belati": "Belati", "sihir": "Tongkat", "busur": "Panah"}[Data.WEAPONS[usable(int(p.char), int(p.weapon))].kind]


# Sidik isi cadangan (urutan kunci tidak berpengaruh): untuk tahu apakah perangkat ini punya perubahan.
static func sync_mark(data: Dictionary) -> String:
	return JSON.stringify(data, "", true).md5_text()


# Server punya cadangan yang belum dilihat perangkat ini: "ambil" diam-diam, atau "tanya" bila di sini juga berubah.
static func sync_decide(server_mark: String, local_mark: String, last_mark: String) -> String:
	if server_mark == local_mark:
		return "diam"
	return "ambil" if local_mark == last_mark else "tanya"


# Cadangan progres <-> teks padat untuk server.
static func pack(data: Dictionary) -> String:
	return Marshalls.raw_to_base64(var_to_bytes(data).compress(FileAccess.COMPRESSION_GZIP))


# Kosong bila rusak atau bentuknya tidak cocok, supaya simpanan di HP tidak ikut rusak.
static func unpack(text: String) -> Dictionary:
	if not text.begins_with("H4sI"):
		return {}
	var bytes := Marshalls.base64_to_raw(text).decompress_dynamic(1 << 20, FileAccess.COMPRESSION_GZIP)
	var data = bytes_to_var(bytes) if bytes.size() > 0 else null  # tanpa objek, hanya data
	if not data is Dictionary:
		return {}
	var shape := {"profile": {}, "name": "", "unlocked": 1, "stars": {}, "best": {}}
	for k in shape:
		if typeof(data.get(k)) != typeof(shape[k]):
			return {}
	var blank := fresh()
	for k in data.profile:
		if blank.has(k) and typeof(data.profile[k]) != typeof(blank[k]):
			return {}
	var p := load_from(data.profile)
	if p.char < 0 or p.char >= Data.CHARS.size() or p.weapon < 0 or p.weapon >= Data.WEAPONS.size():
		return {}
	return data


# Skor terbaik yang pernah tercatat.
static func best(p: Dictionary) -> int:
	return int(p.board[0].score) if not p.board.is_empty() else 0


# ---------- angka, jam, dan tanggal ----------

static func koma(x: float, digits := 2) -> String:
	return ("%.*f" % [digits, x]).replace(".", ",")


const DAY_NAMES := ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"]
const MONTH_NAMES := ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]
const WITA := ["Bali", "Nusa Tenggara Barat", "Nusa Tenggara Timur", "Kalimantan Selatan", "Kalimantan Timur", "Kalimantan Utara",
	"Sulawesi Utara", "Sulawesi Tengah", "Sulawesi Selatan", "Sulawesi Tenggara", "Sulawesi Barat", "Gorontalo"]
const WIT := ["Maluku", "Maluku Utara", "Papua", "Papua Barat", "Papua Selatan", "Papua Tengah", "Papua Pegunungan", "Papua Barat Daya"]


# Beda waktu (menit) sebuah provinsi Indonesia; 0 = provinsi belum diisi atau tidak dikenal.
static func zone_of(province: String) -> int:
	if province == "":
		return 0
	if province in WITA:
		return 480
	return 540 if province in WIT else 420


static func zone_label(offset: int) -> String:
	if offset in [420, 480, 540]:
		return {420: "WIB", 480: "WITA", 540: "WIT"}[offset]
	var rest := absi(offset) % 60
	return "UTC%s%d%s" % ["+" if offset >= 0 else "-", absi(offset) / 60, ":%02d" % rest if rest else ""]


# Jam setempat: provinsi di Profil bila diisi, kalau tidak zona waktu HP.
static func local_time(unix: int, bias: int, province := "") -> Dictionary:
	var offset := zone_of(province) if zone_of(province) else bias
	var d := Time.get_datetime_dict_from_unix_time(unix + offset * 60)
	d.zona = zone_label(offset)
	return d


static func date_text(d: Dictionary) -> String:
	return "%s, %d %s %d" % [DAY_NAMES[d.weekday], d.day, MONTH_NAMES[d.month - 1], d.year]


static func day_part(hour: int) -> String:
	if hour >= 5 and hour < 11:
		return "pagi"
	if hour >= 11 and hour < 15:
		return "siang"
	return "sore" if hour >= 15 and hour < 18 else "malam"


static func toggle_pin(p: Dictionary, id: String) -> void:
	if id in p.pins:
		p.pins.erase(id)
	else:
		p.pins.append(id)


# Catatan terbaik untuk kartu mode. "" = belum ada (kartu memakai keterangan biasa).
static func mode_best(p: Dictionary, id: String, stars: Dictionary) -> String:
	match id:
		"babak":
			var total := 0
			for k in stars:
				total += int(stars[k])
			return "★ %d  ·  skor terbaik %d" % [total, best(p)] if total > 0 else ""
		"buru":
			return "Bos kalah: %d/%d peta" % [p.hunt, Data.HUNTS.size()] if p.hunt > 0 else ""
		"jelajah":
			var wood := int(p.stats.get("wood", 0))
			return "Sudah membawa pulang %d kayu" % wood if wood > 0 else ""
		"teka":
			return "Selesai %d/%d peta" % [p.adv.solved.size(), Data.MAPS.size()] if not p.adv.solved.is_empty() else ""
		"ekspedisi":
			var done: int = p.exp.values().filter(func(e): return e.get("done", false)).size()
			return "Tamat %d/%d perjalanan" % [done, Data.EXPEDITIONS.size()] if done > 0 else ""
		"gua":
			var cleared := int(p.gua.get("cleared", 0))
			return "Tamat %d kali" % cleared if cleared > 0 else ""
		"bertahan":
			for row in p.board:  # sudah urut skor tertinggi
				if str(row.label).begins_with("Bertahan"):
					return "Terbaik: skor %d" % int(row.score)
		"rantai":
			var rows: Array = []
			for v in Data.RUSH.size():
				if int(p.rush.get("best%d" % v, 0)) > 0:
					rows.append("%s %d dtk" % [Data.RUSH[v].name.get_slice(" ", 1), int(p.rush["best%d" % v])])
			return "  ·  ".join(rows)
		"api":
			return "Terbaik: %d gelombang" % int(p.api.best) if int(p.api.get("best", 0)) > 0 else ""
		"raya":
			var fast := float(p.raya.get("fast", 0.0))
			var part := float(p.raya.get("best", 0.0))
			if fast > 0.0:
				return "Tercepat %d dtk" % int(fast)
			return "Terbaik %d%% nyawa bos" % roundi(part * 100) if part > 0.0 else ""
	return ""


# Angka lencana merah: hal yang bisa dilakukan sekarang di balik tiap tombol.
static func notices(p: Dictionary, today: String, now: int) -> Dictionary:
	var misi := Data.MISSIONS.filter(func(m): return can_claim(p, m)).size()
	misi += tasks(p, today).filter(func(t): return not t[0] in p.task.done and int(p.task.got.get(t[0], 0)) >= t[2]).size()
	if p.weekly.has("done"):
		misi += p.weekly.ids.filter(func(i): return weekly_ready(p, Data.WEEKLY[int(i)])).size()
	var bekal: int = Data.UPGRADES.keys().filter(func(k): return level(p, k) < Data.UPGRADES[k].max and p.coins >= price(p, k)).size()
	var pos := camp_level(p, "pos")  # Pos dianggap siap bila sudah terkumpul minimal satu jam
	return {"prestasi": misi, "bekal": bekal, "markas": (1 if pos > 0 and pos_pending(p, now) >= Data.POS_RATE * pos else 0) + (1 if now > 0 and garden_left(p, now) == 0 else 0)}


static func mod_bonus(mods: Array) -> float:
	var total := 0.0
	for id in mods:
		total += Data.CHALLENGES[id].bonus
	return total


# Masukkan hasil satu babak. Mengembalikan peringkat di papan rekor (0 = tidak masuk).
static func bank(p: Dictionary, s: Dictionary, stars: int, today: String) -> int:
	var bonus := int(stars * 20 * (1.0 + mod_bonus(s.get("mods", []))))
	train(p, s)
	for k in Data.GOODS:
		p[k] += int(s.bag.get(k, 0))
		p.stats[k] = int(p.stats.get(k, 0)) + int(s.bag.get(k, 0))
	p.coins += int(s.bag.coins) + bonus
	p.taring = int(p.get("taring", 0)) + int(s.get("taring", 0))
	s.taring = 0
	p.stats["kills"] = int(p.stats.get("kills", 0)) + int(s.kills)
	p.stats["bosses"] = int(p.stats.get("bosses", 0)) + int(s.bosses)
	if not s.mode in ["latih", "ajar"]:
		# pohon dan bos tidak di-nol-kan tiap setor perjalanan, jadi yang sudah dihitung dicatat
		var held: int = int(s.felled) * 2 + int(s.bosses) * 55
		var got: int = held - int(s.get("xp_done", 0)) + int(s.kills) * 5 + int(s.bag.get("coal", 0) + s.bag.get("gold", 0) + s.bag.get("kristal", 0)) * 2 + stars * 10
		s.xp_done = held
		s.xp_gain = got
		gain_xp(p, got)
	p.stats["stages"] = int(p.stats.get("stages", 0)) + (1 if stars > 0 else 0)
	if stars > 0 and p.weekly.has("got"):
		p.weekly.got["stage"] = int(p.weekly.got.get("stage", 0)) + 1
	if s.score <= 0 or not s.mode in ["babak", "bertahan"]:
		return 0
	var row := {"score": int(s.score), "label": "Bertahan %d dtk" % int(s.elapsed) if s.mode == "bertahan" else "Babak %d" % s.level, "date": today}
	p.board.append(row)
	p.board.sort_custom(func(a, b): return a.score > b.score)
	p.board = p.board.slice(0, 10)
	return p.board.find(row) + 1


# Baris angka profil dari jawaban server; kosong bila server belum punya angkanya.
static func friend_lines(d: Dictionary) -> Array:
	if int(d.get("level", 0)) < 1:
		return []
	var lines := ["Level %d%s" % [int(d.level), "  ·  " + str(d.title).left(30) if str(d.get("title", "")) != "" else ""],
		"Babak terbuka %d  ·  peta bos %d  ·  teka-teki selesai %d" % [int(d.get("stage", 1)), int(d.get("hunt", 0)), int(d.get("maps", 0))],
		"Skor terbaik %d  ·  MUSUH kalah %d  ·  bos kalah %d" % [int(d.get("best", 0)), int(d.get("kills", 0)), int(d.get("bosses", 0))]]
	var extra: Array = [str(d.get("province", "")).left(30), "diperbarui " + str(d.updated).left(10) if str(d.get("updated", "")) != "" else ""].filter(func(x): return x != "")
	if not extra.is_empty():
		lines.append("  ·  ".join(extra))
	return lines


# Jawaban server hanya dipakai bila masih untuk layar yang sedang dibuka.
static func still_wanted(token: int, current: int) -> bool:
	return token == current


# Nama karakter hanya ditulis bila berbeda dari nama pemain.
static func seat_label(player: String, hero: String, mine: bool, state: String) -> String:
	var parts := [player + ("  (kamu)" if mine else "")]
	if hero != player:
		parts.append(hero)
	if state != "":
		parts.append(state)
	return "  ·  ".join(parts)


# Alamat Wi-Fi rumah (192.168) lebih dulu; 172.x biasanya jaringan bayangan.
static func sort_ips(list: Array) -> Array:
	var rank := func(ip: String) -> int: return 0 if ip.begins_with("192.168.") else (1 if ip.begins_with("10.") else 2)
	var out := list.duplicate()
	out.sort_custom(func(a, b): return rank.call(a) < rank.call(b) or (rank.call(a) == rank.call(b) and a < b))
	return out
