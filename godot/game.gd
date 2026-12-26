# Update terakhir: Minggu, 27/12/2026 01:58 WIB
# Aturan "Rimba Rush": seluruh keadaan satu Dictionary `s`, semua perubahan lewat apply(). Tanpa node.
class_name Game
extends RefCounted

const TIME := 60.0
const TREES := 20
const ORE_COUNT := 4
const ARENA := 22.0  # jari-jari arena
const REACH := 2.6  # jarak serang
const PICK := 1.4  # jarak ambil power-up dan koin
const COMBO_WINDOW := 2.0
const COMBO_MAX := 5
const LOG_FROM := 3  # babak mulai ada batang menggelinding
const HEARTS := 5
const RAGE := 100.0  # penuh = JURUS bisa dipakai
const SKILL_REACH := 5.5
const WINDUP := 0.6  # aba-aba sebelum pukulan musuh kena
const MAX_COINS := 40
const DASH_WAIT := 1.2  # jeda antar hindar (detik)
const DASH_SAFE := 0.45  # kebal selama meluncur
const PERFECT := 0.35  # hindar sempurna: sisa aba-aba maksimal (detik)
const EVENT_EVERY := 90.0
const RAGE_HASTE := 0.75  # bos mengamuk: ancang-ancang lebih singkat
const CAST_TIME := {"terjang": 0.9, "meteor": 1.2, "gelombang": 0.9, "duri": 1.0}
const WIDE_SKILLS := ["akar", "gempa", "jerat", "seismik", "keris"]  # jurus berjangkauan luas
const THORN_R := 1.6  # lingkaran duri Golem Akar
const CHARGE := 9.0  # panjang terjangan
const METEOR_R := 1.8
const WAVE_SPEED := 9.0
const WAVE_MAX := 10.0

var s := {}
var rng := RandomNumberGenerator.new()
var boss_rng := RandomNumberGenerator.new()  # pengikut dan tempat bos: waktu bos bergeser antar pemain, jadi dipisah dari gelombang biasa
var spawn_rng := RandomNumberGenerator.new()  # khusus munculnya musuh: di lomba mabar benihnya sama di semua HP, tidak terganggu pukulan dan drop


static func target_for(level: int) -> int:
	return 12 if level == 5 else 6 + 2 * (level - 1)  # babak 5 dilunakkan: 14 jadi 12


static func stars_for(felled: int, score: int, level: int) -> int:
	var t := target_for(level)
	if felled < t:
		return 0
	return 3 if score >= t * 150 else (2 if score >= t * 90 else 1)


# mode "babak" (60 detik), "bertahan" (sampai nyawa habis), "tualang" (teka-teki, level = nomor peta),
# "buru" (level = nomor peta Perburuan Bos), "jelajah" (bebas cari sumber daya, level = nomor tema)
func setup(level: int, seed_value := 0, profile := {}, mode := "babak") -> void:
	if seed_value:
		rng.seed = seed_value
		spawn_rng.seed = seed_value * 31 + 7
		boss_rng.seed = seed_value * 17 + 3
	else:
		rng.randomize()
		spawn_rng.randomize()
		boss_rng.randomize()
	var p := Meta.load_from(profile)
	s = {"mode": mode, "level": level, "theme": Data.theme_of(level), "time": TIME, "elapsed": 0.0, "score": 0, "felled": 0, "combo": 0, "combo_left": 0.0,
		"trees": [], "ores": [], "items": [], "logs": [], "enemies": [], "coins": [], "shots": [],
		"dash": 0.0, "golden": 0.0, "boots": 0.0, "safe": 0.0, "magnet": 0.0, "shield": 0.0, "frozen": 0.0, "double": 0.0,
		"item_wait": 6.0, "log_wait": 5.0, "wave_wait": 3.0, "chest_wait": 18.0, "boss_wait": 60.0, "boss_done": false,
		"meal": p.meal, "mods": profile.get("mods", []).duplicate(), "guard": 0.0, "pet": "", "bite": 0.0, "bird": {}, "bird_wait": Data.COURIER_WAIT,
		"step": 0, "coop": int(profile.get("coop", 0)), "dealt": 0.0, "ally_dmg": 0.0, "down": 0.0, "regen_wait": 0.0, "event_wait": EVENT_EVERY, "trader": {}, "chests": Data.CHESTS, "stuck": 0.0, "fog": 0.0,
		"rage": 0.0, "kills": 0, "bosses": 0, "revived": false, "next_id": 1, "over": false,
		"bag": {"wood": 0, "coal": 0, "gold": 0, "kristal": 0, "coins": 0}, "half": Vector2(ARENA, ARENA), "shared": seed_value != 0, "spectator": bool(profile.get("watch", false)), "sync": false, "puppet": false, "away": false,
		"buff": bool(profile.get("buff", false)), "secret": false, "zone_kills": {}, "foes": [], "cleared": false, "quota": 0,
		"fever": 0.0, "hold": 0.0, "streak": 0, "fevers": 0, "perfects": 0, "props": [], "prop_wait": 12.0,
		"swing": 0, "swing_left": 0.0, "taken": 0, "curse": {}, "curse_wait": 35.0, "old_wait": 20.0, "jurus_forge": 1.0, "reaksi_cnt": {"meledak": 0, "pecah": 0, "uap": 0}, "live": false, "live_n": 0}
	if "polos" in s.mods:
		p.meal = ""
		p.slots = []
		p.pet = ""
		s.meal = ""
		s.item_wait = INF
	apply_gear(p)
	s.hearts = s.max_hearts
	if "pacu" in s.mods:
		s.time -= 15.0
	var trees := TREES
	var ores: Array = ["batu_bara", "emas", "batu_bara", "emas"]
	if mode == "tualang":
		_setup_map(level, p)
	elif mode == "gua":
		var room := _setup_room(level, profile)
		trees = room.trees
		ores = room.ores
	elif mode == "ekspedisi":
		var zone := _setup_zone(level, int(profile.get("zone", 0)), p)
		trees = zone.trees
		ores = zone.ores
	elif mode == "buru":
		s.level = level + 1
		s.theme = Data.HUNTS[level].theme
		s.hunt = {"map": level, "wave": 0, "rest": 1.5, "boss": false, "won": false}
		s.log_wait = INF
		trees = 8
		ores = []
	elif mode == "jelajah":
		s.level = 1
		s.theme = level
		s.log_wait = INF
		trees = 24
		ores = Data.JELAJAH_ORES
		var mine: Dictionary = p.mined.get(str(level), {})
		if not mine.is_empty() and int(profile.get("now", 0)) - int(mine.at) < Data.MINED_WAIT:
			ores = mine.ores
			s.chests = int(mine.chests)
	elif mode == "raya":
		s.theme = Data.raya_theme(int(profile.get("now", 0)))
		s.level = 5
		s.half = Vector2(14, 14)
		s.time = Data.RAYA_TIME
		s.wave_wait = INF
		s.log_wait = INF
		s.item_wait = INF
		s.chest_wait = INF
		trees = 0
		ores = []
		var giant := spawn_foe("bos", Vector2(0, -7))
		var tier := clampi(level, 0, Data.RAYA_TIERS.size() - 1)
		giant.hp = Data.RAYA_HP * Data.RAYA_TIERS[tier].hp
		giant.max = giant.hp
		s.raya = {"phase": 1, "part": 0.0, "traps": [], "won": false, "casting": false, "dmg": 0.0, "weak": 0, "dodge": 0, "tier": tier}
	elif mode == "desa":  # tempat aman: hanya warga
		s.level = 1
		s.theme = 0
		s.half = Vector2(12, 12)
		s.time = INF
		s.wave_wait = INF
		s.log_wait = INF
		s.item_wait = INF
		s.chest_wait = INF
		trees = 0
		ores = []
	elif mode == "latih" and profile.get("spar", false):  # latihan bos di desa: tanpa risiko, tanpa hadiah
		s.level = 1
		s.theme = 0
		s.time = 60.0
		s.log_wait = INF
		s.item_wait = INF
		s.chest_wait = INF
		trees = 0
		ores = []
		var teacher := spawn_foe("bos", Vector2(0, -6))
		teacher.hp = 9999.0
		teacher.max = 9999.0
		s.spar = {"casting": false, "weak": 0, "dodge": 0, "hits": 0}
	elif mode == "rantai":  # level = 0 (Biasa) atau 1 (Raja)
		s.level = 5
		s.half = Vector2(16, 16)
		s.time = INF
		s.wave_wait = INF
		s.log_wait = INF
		s.chest_wait = INF
		trees = 6
		ores = []
		var themes: Array = range(Data.THEMES.size())
		for i in range(themes.size() - 1, 0, -1):
			var j := boss_rng.randi() % (i + 1)
			var held: int = themes[i]
			themes[i] = themes[j]
			themes[j] = held
		var v := clampi(level, 0, Data.RUSH.size() - 1)
		s.theme = themes[0]
		s.rush = {"v": v, "i": 0, "themes": themes.slice(0, Data.RUSH[v].n), "rest": 2.0, "buffs": [], "ask": false, "alive": false, "won": false}
	elif mode == "api":
		s.level = 1
		s.theme = 0
		s.half = Vector2(17, 17)
		s.time = INF
		s.wave_wait = INF
		s.log_wait = INF
		s.chest_wait = INF
		trees = 18
		ores = ["batu_bara", "batu_bara", "batu_bara", "batu_bara"]
		var pads := []
		for row in Data.FIRE_PADS:
			pads.append({"type": row[0], "pos": row[1], "lv": 0, "cool": 0.0})
		s.fire = {"hp": 100.0, "wave": 0, "next": 12.0, "wood": 0, "coal": 0, "pads": pads, "beat": 0.0, "heal": 0.0, "paid": 0}
	elif mode == "kilat":  # level = jenis tantangan
		var kind := posmod(level, Data.KILAT.size())
		s.level = 3
		s.theme = kind * 2 % Data.THEMES.size()
		s.time = Data.KILAT_TIME
		s.log_wait = INF
		s.kilat = {"kind": kind, "next": 3.0, "traps": []}
		if kind == 0:
			s.coin_mult *= 1.5
		elif kind == 1:
			s.speed *= 1.3
	elif mode == "latih":  # coba karakter: satu pohon dan satu boneka
		s.level = 1
		s.time = 30.0
		s.log_wait = INF
		s.item_wait = INF
		s.chest_wait = INF
		trees = 0
		ores = []
		s.trees.append({"id": _id(), "pos": Vector2(3.0, -3.0), "size": 1, "hp": 3.0, "max": 3.0, "rare": false, "kind": 0})
		var dummy := spawn_foe("kroco", Vector2(-3.0, -3.0))
		dummy.hp = 9999.0
		dummy.max = 9999.0
		dummy.wake = 0.0
		dummy.dummy = true
	if s.spectator:  # penonton: tidak ada waktu habis, tidak ada musuh
		s.time = INF
		s.wave_wait = INF
	if mode == "ajar":  # tutorial: dua pohon di depan pemain
		s.time = INF
		s.log_wait = INF
		s.item_wait = INF
		s.chest_wait = INF
		trees = 0
		ores = []
		for x in [-2.2, 2.2]:
			s.trees.append({"id": _id(), "pos": Vector2(x, -3.0), "size": 1, "hp": 3.0, "max": 3.0, "rare": false, "kind": 1})
	for i in trees:
		_spawn_tree(Vector2.ZERO)
	for type in ores:
		_spawn_ore(Vector2.ZERO, type)


# Kekuatan dari profil: dipakai saat mulai dan sesudah belanja di toko keliling.
func apply_gear(p: Dictionary) -> void:
	var hero: Dictionary = Data.CHARS[p.char]
	var gear := Meta.gear(p)
	s.max_hearts = HEARTS + Meta.level(p, "hearts") + int(hero.get("hearts", 0))
	s.damage = Meta.axe_damage(p) * (Data.EXP_BUFF if s.buff else 1.0)
	s.reach = float(gear.reach)
	s.wait = float(gear.wait)
	s.jurus_forge = 1.0 + Data.FORGE_STEP * Meta.forge_level(p, "c%d" % int(p.char)) if hero.has("power") else 1.0
	s.element = str({"sihir": "beku", "busur": "bakar"}.get(str(gear.get("kind", "")), ""))  # unsur Sapuan Berat
	if Meta.mastery_level(p, int(p.char)) >= Data.MASTERY.size():
		s.damage *= Data.MASTERY_BONUS  # jurus ikut naik karena dihitung dari s.damage
	s.tracer = str(gear.get("color", "93c5fd"))
	s.jurus = str(gear.get("jurus", "putar"))
	s.pick = Meta.level(p, "pickaxe")
	s.speed = (1.0 + 0.06 * Meta.level(p, "boots")) * float(hero.get("speed", 1.0))
	s.rage_mult = (1.0 + 0.2 * Meta.level(p, "jurus")) * float(hero.get("rage", 1.0))
	s.coin_mult = float(hero.get("coin", 1.0)) * (1.0 + Meta.mod_bonus(s.mods))
	s.perk = str(hero.get("perk", ""))
	if s.perk == "jauh" and s.reach > 3.5:
		s.reach *= 1.25
	s.pet = p.pet if p.pet != "" and Meta.camp_level(p, "kandang") >= Data.PETS[p.pet].need else ""
	s.bag_max = Data.BAG + Data.BAG_UP * Meta.level(p, "bag") + (15 if s.perk == "tambang" else 0)
	var altar := Meta.camp_level(p, "altar")
	var dapur := Meta.camp_level(p, "dapur")
	s.crit = 0.08 + 0.03 * altar if "kritis" in p.slots else 0.0
	s.magnet_reach = 3.0 + altar if "magnet" in p.slots else 0.0
	if "tebang" in p.slots:
		s.wait *= 1.0 - (0.08 + 0.02 * altar)
	# pohon skill
	s.sk = {}
	for id in Data.SKILLS:
		s.sk[id] = Meta.skill(p, id)
	s.damage *= 1.0 + 0.04 * s.sk.kuat
	s.speed *= 1.0 + 0.03 * s.sk.lari
	s.crit += 0.02 * s.sk.kritis
	s.rage_mult *= 1.0 + 0.06 * s.sk.semangat
	s.bag_max += 5 * s.sk.tas
	s.boss_mult = 1.15 if "taring" in p.slots else 1.0
	s.regen = 34.0 - 4.0 * dapur if s.meal == "sup" else 0.0  # detik per 1 nyawa
	if s.meal == "kopi":
		s.rage_mult *= 1.25 + 0.05 * (dapur - 2)


# Ringkasan kekuatan susunan sekarang: [nama, angka, sumber]. Angkanya dari apply_gear, jadi sama dengan di permainan.
static func build_stats(profile: Dictionary) -> Array:
	var g := Game.new()
	g.setup(1, 1, profile, "babak")
	var p := Meta.load_from(profile)
	var s: Dictionary = g.s
	var hero: Dictionary = Data.CHARS[p.char]
	var gear := Meta.gear(p)
	var src := func(parts: Array) -> String:
		var used := parts.filter(func(x): return x[0]).map(func(x): return x[1])
		return "dasar" if used.is_empty() else " · ".join(used)
	var lv := func(k): return Meta.level(p, k)
	var sk := func(k): return int(s.sk[k])
	return [
		["SERANG", str(Data.num(s.damage)), src.call([[true, str(gear.name)], [lv.call("axe") > 0, "Upgrade Serangan Lv %d" % lv.call("axe")], [sk.call("kuat") > 0, "Lengan Kuat %d" % sk.call("kuat")], [Meta.mastery_level(p, int(p.char)) >= Data.MASTERY.size(), "Penguasaan ★5 +%d%%" % roundi((Data.MASTERY_BONUS - 1.0) * 100)], [Meta.forge_level(p, Meta.forge_key(p)) > 0, "%s +%d (+%d%%)" % ["Asah Jurus" if hero.has("power") else "Tempa Senjata", Meta.forge_level(p, Meta.forge_key(p)), roundi(Data.FORGE_STEP * Meta.forge_level(p, Meta.forge_key(p)) * 100)]]])],
		["Laju tebang", Meta.koma(s.wait) + " dtk", src.call([[true, str(gear.name)], ["tebang" in p.slots, "Jimat Tebang"]])],
		["Kritis", "%d%%" % roundi(s.crit * 100), src.call([["kritis" in p.slots, "Jimat Kritis"], [sk.call("kritis") > 0, "Mata Elang %d" % sk.call("kritis")]])],
		["Nyawa", str(s.max_hearts), src.call([[true, "dasar"], [lv.call("hearts") > 0, "Upgrade Nyawa +%d" % lv.call("hearts")], [int(hero.get("hearts", 0)) != 0, "%s %+d" % [hero.name, int(hero.get("hearts", 0))]]])],
		["Lari", "%d%%" % roundi(s.speed * 100), src.call([[lv.call("boots") > 0, "Upgrade Sepatu Lv %d" % lv.call("boots")], [float(hero.get("speed", 1.0)) != 1.0, str(hero.name)], [sk.call("lari") > 0, "Langkah Ringan %d" % sk.call("lari")]])],
		["Isi JURUS", "%d%%" % roundi(s.rage_mult * 100), src.call([[lv.call("jurus") > 0, "Upgrade Jurus Lv %d" % lv.call("jurus")], [float(hero.get("rage", 1.0)) != 1.0, str(hero.name)], [sk.call("semangat") > 0, "Semangat %d" % sk.call("semangat")], [s.meal == "kopi", "Kopi"]])],
		["Muatan tas", str(s.bag_max), src.call([[true, "dasar"], [lv.call("bag") > 0, "Upgrade Tas +%d" % (Data.BAG_UP * lv.call("bag"))], [s.perk == "tambang", "%s +15" % hero.name], [sk.call("tas") > 0, "Tas Lebar +%d" % (5 * sk.call("tas"))]])]]


# Belanja di toko keliling (koinnya diurus layar).
func use_supply(kind: String) -> Array:
	if kind == "obat":
		s.hearts = mini(s.hearts + 2, s.max_hearts)
		return []
	return _use_item(kind)


func _setup_map(map: int, p: Dictionary) -> void:
	var info: Dictionary = Data.MAPS[map]
	var adv: Dictionary = p.adv
	var solved: Array = adv.solved.map(func(x): return int(x))
	s.map = map
	s.level = 1 + solved.size()  # makin banyak peta selesai, makin keras
	s.theme = info.theme
	s.log_wait = INF
	s.puzzle = Puzzle.make(info.puzzle, rng)
	s.puzzle.solved = map in solved
	if s.puzzle.solved:
		for o in s.puzzle.objects:
			o.on = true
		s.puzzle.show = 0.0
		s.boss_done = true
	s.portals = []
	var around := Data.neighbors(map)
	for to in around:
		s.portals.append({"id": to, "pos": Data.PORTAL_AT[around[to]], "open": s.puzzle.solved or to in solved, "label": Data.MAPS[to].name})


# Satu zona Ekspedisi: ukuran, isi, gerbang, NPC, dan api unggun menurut Data.EXPEDITIONS. Mengembalikan jumlah pohon dan daftar tambang.
func _setup_zone(id: int, zi: int, p: Dictionary) -> Dictionary:
	var ex: Dictionary = Data.EXPEDITIONS[id]
	var z: Dictionary = ex.zones[zi]
	var st: Dictionary = Meta.zone_state(p, id, zi)
	s.exp = id
	s.zone = zi
	s.half = z.get("half", Data.EXP_HALF)
	s.theme = z.theme
	s.level = int(ex.level) + zi / 2 + int(z.get("lvl", 0))  # makin dalam makin keras
	s.log_wait = INF
	s.foes = z.get("foes", Data.THEMES[z.theme].foes)
	s.quota = int(z.get("quota", 0))
	var solved: bool = bool(st.get("solved", false))
	if z.has("puzzle"):
		s.puzzle = Puzzle.make(z.puzzle, rng)
		s.puzzle.solved = solved
		if solved:
			for o in s.puzzle.objects:
				o.on = true
			s.puzzle.show = 0.0
	if z.type == "kemah":
		s.wave_wait = INF  # tempat aman
		s.camp = {"id": 1, "pos": Vector2(0, 0), "used": false}
	if z.has("npc"):
		var q: Dictionary = st.get("quest", {})
		s.npc = {"id": 1, "pos": Vector2(-5, 6) if z.type == "kemah" else Vector2(-5, s.half.y * 0.55), "def": z.npc, "state": int(q.get("state", 0)), "got": int(q.get("got", 0)), "met": false}
	s.portals = _zone_gates(id, zi)
	_refresh_gates()
	var ores: Array = z.get("ores", []).duplicate()
	if bool(st.get("secret", false)):
		ores.erase("retak")  # sudah dibuka
	for i in int(z.get("chests", 0)):
		ores.append("peti")
	return {"trees": int(z.get("trees", 12)), "ores": ores}


# Urutan ruang satu perjalanan: empat ruang diacak dari benih, bos terakhir.
static func gua_order(seed_value: int) -> Array:
	var gen := RandomNumberGenerator.new()
	gen.seed = seed_value
	var rooms := ["gelombang", "jebakan", "teka", "harta"]
	for i in range(rooms.size() - 1, 0, -1):
		var j := gen.randi() % (i + 1)
		var held: String = rooms[i]
		rooms[i] = rooms[j]
		rooms[j] = held
	return rooms + ["bos"]


# Satu ruang gua. `level` = tingkat kesulitan; nomor ruang dan benih dibawa dari ruang sebelumnya.
func _setup_room(level: int, carry: Dictionary) -> Dictionary:
	var diff := clampi(level, 0, Data.GUA_HARD.size() - 1)
	var at := clampi(int(carry.get("room", 0)), 0, 4)
	var seed_value := int(carry.get("gua_seed", rng.randi()))
	var type: String = gua_order(seed_value)[at]
	var style: Array = carry.get("gaya", [0, 0, 0])
	s.taken = int(style[0])
	s.perfects = int(style[1])
	s.fevers = int(style[2])
	s.half = Vector2(13, 18)
	s.theme = 6
	s.level = 3 + diff * 3
	s.log_wait = INF
	s.wave_wait = INF
	s.coin_mult *= Data.GUA_REWARD[diff]
	s.gua = {"diff": diff, "room": at, "seed": seed_value, "type": type, "waves": 0, "traps": [], "t": float(carry.get("gua_t", 0.0)), "buffs": carry.get("buffs", [])}
	for buff in s.gua.buffs:  # berkah yang dipilih di antara ruang
		match buff:
			"serang": s.damage *= 1.25
			"nyawa":
				s.max_hearts += 2
				s.hearts = s.max_hearts
			"jurus": s.rage_mult *= 1.3
			"cepat": s.speed *= 1.15
			"koin": s.coin_mult *= 2.0
	s.portals = [] if type == "bos" else [{"id": at + 1, "pos": Vector2(0, -s.half.y + 3.0), "open": false, "label": "Ruang %d/5" % (at + 2), "cost": 0, "fwd": true, "hint": ""}]
	var ores: Array = []
	match type:
		"gelombang":
			s.gua.waves = 2
		"jebakan":
			for row in 4:
				for i in 6:
					s.gua.traps.append({"pos": Vector2(-10.0 + i * 4.0 + (row % 2) * 2.0 - 1.0, 9.0 - row * 5.0), "t": 1.2 + row * 0.75})
			ores = ["peti"]
		"teka":
			s.puzzle = Puzzle.make(["urutan", "tuas", "angka"][seed_value % 3], rng)
		"harta":
			ores = ["peti", "peti", "peti", "kristal", "kristal", "emas", "emas"]
		"bos":
			var boss := spawn_foe("bos", Vector2(0, -7))
			boss.theme = seed_value % Data.THEMES.size()
			_toughen(boss)
	_refresh_room()
	return {"trees": 4, "ores": ores}


func _toughen(foe: Dictionary) -> void:
	foe.hp *= Data.GUA_HARD[s.gua.diff] * (1.0 + 0.75 * maxi(s.coop - 1, 0))  # misi bersama: bos lebih tebal, nyawanya dibagi
	foe.max = foe.hp


func room_clear() -> bool:
	match s.gua.type:
		"gelombang":
			return s.gua.waves == 0 and s.enemies.is_empty()
		"teka":
			return s.puzzle.solved
	return true


func _refresh_room() -> void:
	for gate in s.portals:
		gate.open = room_clear()
		gate.hint = "" if gate.open else str(Data.GUA_ROOMS[s.gua.type][1])


func _room_waves(at: Vector2) -> Array:
	var out := []
	if s.gua.type != "gelombang" or s.gua.waves == 0 or not s.enemies.is_empty():
		return out
	s.gua.waves -= 1
	var kinds := _wave_kinds()
	for i in int(round(3 * Data.GUA_HARD[s.gua.diff])):
		var foe := spawn_foe(_tactic(kinds[spawn_rng.randi() % kinds.size()], true), _foe_spot(at))
		_toughen(foe)
		out.append({"e": "spawn", "id": foe.id})
	return out


# Lantai duri: tiap petak berkedip merah sesaat sebelum menusuk. Lompat atau menyingkir.
func _traps(list: Array, dt: float, at: Vector2, air: bool) -> Array:
	var struck: Array = []
	for trap in list:
		trap.t -= dt
		if trap.t <= 0.0:
			trap.t += Data.TRAP_PERIOD
			struck.append(trap.pos)
	if struck.is_empty():
		return []
	var out := [{"e": "impact", "type": "duri", "spots": struck}]
	if not air and struck.any(func(p): return p.distance_to(at) < THORN_R):
		var hit := _hurt_player(1)
		if not hit.is_empty():
			out.append(hit)
	return out


# Gerbang ke zona berikutnya ada di ujung utara, gerbang kembali ke zona sebelumnya di ujung selatan.
func _zone_gates(id: int, zi: int) -> Array:
	var zones: Array = Data.EXPEDITIONS[id].zones
	var hh: float = s.half.y
	var out := []
	var nexts: Array = zones[zi].next
	for i in nexts.size():
		var n: Array = nexts[i]
		out.append({"id": int(n[0]), "pos": Vector2((i - (nexts.size() - 1) / 2.0) * 12.0, -hh + 3.0), "open": false, "label": str(n[1]), "cost": int(n[2]) if n.size() > 2 else 0, "fwd": true, "hint": ""})
	var backs := []
	for j in zones.size():
		if zones[j].next.any(func(n): return int(n[0]) == zi):
			backs.append(j)
	for i in backs.size():
		out.append({"id": backs[i], "pos": Vector2((i - (backs.size() - 1) / 2.0) * 12.0, hh - 3.0), "open": true, "label": "Kembali: " + zones[backs[i]].name, "cost": 0, "fwd": false, "hint": ""})
	return out


func zone_kills() -> int:
	var total := 0
	for k in s.zone_kills:
		total += int(s.zone_kills[k])
	return total


# Gerbang maju terbuka sesudah syaratnya terpenuhi: kuota musuh, teka-teki, kayu untuk jembatan.
func _refresh_gates() -> void:
	var type: String = Data.EXPEDITIONS[s.exp].zones[s.zone].type
	var need := ""
	if type == "gerbang" and zone_kills() < s.quota:
		need = "kalahkan %d MUSUH lagi" % (s.quota - zone_kills())
	elif type == "teka" and not s.puzzle.solved:
		need = "selesaikan teka-teki"
	for gate in s.portals:
		gate.hint = ""
		gate.open = true
		if gate.fwd:
			if need != "":
				gate.open = false
				gate.hint = need
			elif s.bag.wood < gate.cost:
				gate.open = false
				gate.hint = "butuh %d kayu untuk jembatan" % gate.cost


# Titik masuk di peta baru: sedikit di depan portal menuju peta asal.
func entry(from_map: int) -> Vector2:
	for gate in s.get("portals", []):
		if gate.id == from_map:
			return gate.pos * 0.82
	if s.mode in ["ekspedisi", "gua"]:
		return Vector2(0, s.half.y - 7.0)  # ujung selatan zona, di luar jangkauan gerbang kembali (3 m dari tepi)
	return Vector2.ZERO


# NPC: terima misi, lalu serahkan bila syaratnya terpenuhi. Mengembalikan kejadian "quest".
func _talk() -> Array:
	var npc: Dictionary = s.get("npc", {})
	if npc.is_empty() or npc.state >= 2:
		return []
	var def: Dictionary = npc.def
	if npc.state == 0:
		npc.state = 1
		return [{"e": "quest", "state": 1}]
	var done: bool = s.bag.wood >= def.need if def.quest == "kayu" else npc.got >= def.need
	if not done:
		return [{"e": "quest", "state": 1, "ready": false}]
	if def.quest == "kayu":
		s.bag.wood -= int(def.need)
	npc.state = 2
	var reward: Dictionary = def.reward
	s.bag.coins += int(reward.get("coins", 0))
	if reward.get("chest", 0) > 0:
		_spawn_ore(npc.pos, "peti")
	if reward.get("buff", false) and not s.buff:
		s.buff = true
		s.damage *= Data.EXP_BUFF
	return [{"e": "quest", "state": 2, "reward": reward}]


# Api unggun memulihkan nyawa sekali dan menjadi titik simpan; NPC menyapa dari dekat.
func _camp_npc(at: Vector2) -> Array:
	var out := []
	var camp: Dictionary = s.get("camp", {})
	if not camp.is_empty() and not camp.used and at.distance_to(camp.pos) < 2.6:
		camp.used = true
		s.hearts = mini(s.hearts + Data.CAMP_HEAL, s.max_hearts)
		out.append({"e": "camp", "pos": camp.pos})
	var npc: Dictionary = s.get("npc", {})
	if not npc.is_empty():
		var d: float = at.distance_to(npc.pos)
		if d < 2.4 and not npc.met:
			npc.met = true
			out.append({"e": "npc"})
		elif d > 4.0:
			npc.met = false
	return out


# aksi: {"t": "tick", "dt", "at": Vector2, "air": bool}, {"t": "chop", "id", "at"},
# {"t": "mine", "id", "at"}, {"t": "attack", "at"} (pukul semua musuh dekat), {"t": "skill", "at"}.
# Mengembalikan daftar kejadian (untuk suara/efek); daftar kosong bila tidak terjadi apa-apa.
func apply(a: Dictionary) -> Array:
	if s.over:
		return []
	if a.get("t") == "allies":  # co-op: total kerusakan bos dari pemain lain
		s.ally_dmg = maxf(float(a.dmg), 0.0)
		return _share_boss(a.at)
	if a.get("t") == "wipe":  # co-op: semua pingsan
		s.over = true
		return [{"e": "over", "stars": 0, "fainted": true}]
	if a.get("t") == "lift":  # dibangunkan teman
		if s.down <= 0.0:
			return []
		s.down = 0.0
		s.hearts = mini(2, s.max_hearts)
		s.safe = 2.5
		return [{"e": "lift"}]
	if a.get("t") == "live":  # efek penonton TikTok LIVE (hanya sesi LIVE; lihat _live)
		return _live(a)
	if s.down > 0.0 and a.get("t") != "tick":
		return []
	match a.get("t"):
		"tick":
			return _tick(float(a.dt), a.at, bool(a.get("air", false)))
		"chop":
			return _chop(int(a.id), a.at)
		"mine":
			return _mine(int(a.id), a.at)
		"attack":
			return _attack(a.at)
		"skill":
			return _skill(a.at)
		"use":
			return _use(int(a.id), a.at)
		"talk":
			return _talk()
		"bangun":
			return _build(int(a.i), a.at)
		"berkah":
			return _blessing(str(a.id))
		"kirim":
			return _send_wave()
		"dash":
			if s.dash > 0.0 or s.stuck > 0.0:
				return []
			s.dash = DASH_WAIT
			for foe in s.enemies:
				if foe.has("face"):
					foe.blind = 0.9
			s.safe = maxf(s.safe, DASH_SAFE)
			var at: Vector2 = a.get("at", Vector2.INF)
			if s.enemies.any(func(f): return _about_to_hit(f, at)):
				s.rage = minf(s.rage + RAGE * 0.2, RAGE)
				if s.mode == "raya":
					s.raya.dodge += 1
				if s.has("spar"):
					s.spar.dodge += 1
				s.perfects += 1
				s.streak += 1
				var out := [{"e": "dash"}, {"e": "perfect"}]
				if s.streak >= 2:
					out.append_array(_start_fever())
				if s.mode == "ajar" and s.step == 2:
					out.append_array(_tutor_step(3))
				return out
			s.streak = 0
			return [{"e": "dash"}]
		"sabotage":  # gangguan dari lawan mabar
			return _sabotage(str(a.kind), a.at)
		"struggle":  # meronta supaya kaki lepas
			if s.stuck <= 0.0:
				return []
			s.stuck = maf(s.stuck - 0.5)
			return [{"e": "struggle"}]
	return []


# Simpanan untuk melanjutkan permainan yang terputus.
# Naikkan bila bentuk "s" berubah (kunci baru di musuh dsb.): simpanan "Lanjutkan" lama jadi dibuang.
const SAVE_FMT := 1
const NEW_KEYS := ["fever", "hold", "streak", "fevers", "perfects", "props", "prop_wait", "swing", "swing_left", "taken", "curse", "curse_wait", "old_wait", "jurus_forge", "reaksi_cnt", "live", "live_n"]


func snapshot() -> Dictionary:
	return {"s": s.duplicate(true), "rng": rng.state, "spawn": spawn_rng.state, "boss": boss_rng.state}


# Ditolak bila bentuknya tidak cocok dengan permainan yang baru disiapkan (mode beda, simpanan lama).
func resume(data: Dictionary) -> bool:
	var saved = data.get("s")
	if not saved is Dictionary or saved.get("mode") != s.mode:
		return false
	var full: Dictionary = saved.duplicate(true)
	for key in NEW_KEYS:  # kunci tambahan v5.18: simpanan lama diberi nilai awal, tidak dibuang
		if not full.has(key):
			full[key] = s[key]
	if not full.has_all(s.keys()) or full.over:
		return false
	s = full
	rng.state = int(data.get("rng", 0))
	spawn_rng.state = int(data.get("spawn", spawn_rng.state))
	boss_rng.state = int(data.get("boss", boss_rng.state))
	return true


# Sekali per babak, sesudah nyawa habis (bayar atau dukungan diurus layar).
func revive(hearts := 3) -> bool:
	if not s.over or s.hearts > 0 or s.revived:
		return false
	s.over = false
	s.revived = true
	s.hearts = hearts
	s.shield = 3.0
	s.time = maxf(s.time, 15.0)
	return true


func _use(i: int, at: Vector2) -> Array:
	if not s.has("puzzle") or i < 0 or i >= s.puzzle.objects.size() or at.distance_to(s.puzzle.objects[i].pos) > s.reach:
		return []
	return _after_puzzle(Puzzle.use(s.puzzle, i, at))


func _after_puzzle(events: Array) -> Array:
	if events.any(func(x): return x.e == "solved"):
		for gate in s.portals:
			gate.open = true
		s.bag.coins += Data.MAP_REWARD  # langsung masuk kantong: tidak hilang saat pindah peta
		s.score += 500
	return events


func _chop(id: int, at: Vector2) -> Array:
	for tree in s.trees:
		if tree.id != id:
			continue
		if at.distance_to(tree.pos) > s.reach:
			return []
		_keep_combo()  # tiap ayunan yang kena menjaga combo
		var dealt: float = tree.hp if s.golden > 0.0 else _crit(s.damage * (1.2 if s.perk == "tebang" else 1.0) * (1.0 + 0.06 * s.sk.kapak)) * _luck(0.05 * s.sk.tepat) * (1.25 if s.fever > 0.0 else 1.0)
		tree.hp -= dealt
		if tree.hp > 0.0:
			return [{"e": "chop", "id": id, "pos": tree.pos, "dmg": dealt}]
		var fell := _fell(tree, at)
		fell.dmg = dealt
		return [fell] + _keys(fell)
	return []


func _fell(tree: Dictionary, at: Vector2) -> Dictionary:
	var points := _score(int(tree.max) * 10 * (3 if tree.rare else 1))
	var wood: int = int(Data.OLD_TREE_HP) if tree.has("old") else (tree.size + 1) * (3 if tree.rare else 1)
	if s.perk == "tebang" and rng.randf() < 0.2:
		wood *= 2
	wood *= int(_luck(0.08 * s.sk.rezeki))
	s.felled += 1
	var full := wood > bag_room()
	wood = mini(wood, bag_room())
	s.bag.wood += wood
	if s.perk == "flora" and rng.randf() < 0.25 and bag_room() > 0:
		s.bag.wood += 1
	_add_rage(12.0)
	s.trees.erase(tree)
	if tree.has("until"):  # pohon emas: hadiah berlimpah, tidak tumbuh lagi
		_drop_coins(tree.pos, 10, 4)
		s.bag.kristal += mini(3, bag_room())
	elif tree.has("old"):  # pohon kuno: satu barang tertinggal, tidak tumbuh lagi
		var drop: Array = ["magnet", "kapak"] + (["jam"] if s.mode == "babak" else [])
		s.items.append({"id": _id(), "type": drop[rng.randi() % drop.size()], "pos": tree.pos})
	elif not s.mode in ["latih", "ajar"]:
		_spawn_tree(at)
	var found := false
	if s.has("puzzle") and s.puzzle.type == "kunci" and not s.puzzle.solved:
		if rng.randf() < 0.3 or s.felled >= (s.puzzle.step + 1) * 4:  # pasti ketemu tiap 4 pohon
			found = true
	if tree.rare or rng.randf() < 0.18:
		_drop_coins(tree.pos, 2 if tree.rare else 1, 3)
	return {"e": "fall", "id": tree.id, "pos": tree.pos, "points": points, "combo": s.combo, "wood": wood, "key": found, "full": full}


func _keys(fell: Dictionary) -> Array:
	if not fell.key:
		return []
	s.puzzle.step += 1
	s.puzzle.solved = s.puzzle.step >= 3
	var out := [{"e": "key", "pos": fell.pos, "count": s.puzzle.step}]
	if s.puzzle.solved:
		out.append({"e": "solved"})
	return _after_puzzle(out)


func _mine(id: int, at: Vector2) -> Array:
	for ore in s.ores:
		if ore.id != id:
			continue
		if at.distance_to(ore.pos) > s.reach:
			return []
		var chest: bool = ore.type == "peti"
		if ore.type == "retak" and s.pick < 2 and s.perk != "tambang":
			return [{"e": "need_pickaxe", "retak": true}]  # Pintu Retak: butuh beliung Lv 2 atau Togar
		if not chest and s.pick < 1:
			return [{"e": "need_pickaxe"}]
		if not chest and bag_room() <= 0:
			return [{"e": "full"}]
		_keep_combo()
		var dealt: float = ore.hp if s.golden > 0.0 else (s.damage if chest else 1.0 + 0.5 * (s.pick - 1))
		if s.perk == "tambang" and s.golden <= 0.0:
			dealt *= 1.3
		if s.fever > 0.0:
			dealt *= 1.25
		ore.hp -= dealt
		if ore.hp > 0.0:
			return [{"e": "mine", "id": id, "pos": ore.pos, "dmg": dealt}]
		var broke := _break(ore, at)
		broke.dmg = dealt
		return [broke]
	return []


func _break(ore: Dictionary, at: Vector2) -> Dictionary:
	s.ores.erase(ore)
	var amount := 0
	var points := _score(40)
	if ore.type == "peti":
		amount = rng.randi_range(3, 5)
		_drop_coins(ore.pos, amount, 4)
	elif ore.type == "retak":  # ruang rahasia: 3 kristal dan koin, tidak tumbuh lagi
		amount = 3
		s.bag.kristal += 3
		_drop_coins(ore.pos, 6, 5)
		s.secret = true
	else:
		amount = mini(1 + (maxi(s.pick, 1) - 1) / 2, bag_room())
		if ore.has("until"):  # kristal meteor
			amount = mini(8, bag_room())
			_drop_coins(ore.pos, 8, 4)
		s.bag[{"emas": "gold", "batu_bara": "coal", "kristal": "kristal"}[ore.type]] += amount
		if s.perk == "flora" and rng.randf() < 0.25 and bag_room() > 0:
			s.bag.kristal += 1
		if _luck(0.05 * s.sk.bijih) > 1.0 and bag_room() > 0:
			s.bag.kristal += 1
		if s.mode != "jelajah" and not ore.has("until"):  # di Cari Sumber Daya tambang habis tidak tumbuh lagi
			_spawn_ore(at, ore.type)
	_add_rage(10.0)
	return {"e": "ore", "id": ore.id, "type": ore.type, "pos": ore.pos, "amount": amount, "points": points, "combo": s.combo, "secret": ore.type == "retak"}


# Sisa muatan tas. Hanya Cari Sumber Daya yang dibatasi.
func bag_room() -> int:
	if s.mode != "jelajah":
		return 1000000
	return maxi(s.bag_max - int(s.bag.wood + s.bag.coal + s.bag.gold + s.bag.kristal), 0)


# 2 bila beruntung. Tanpa skill tidak mengundi, supaya urutan acak tidak berubah.
func _luck(chance: float) -> float:
	return 2.0 if chance > 0.0 and rng.randf() < chance else 1.0


func _crit(damage: float) -> float:
	return damage * 2.0 if s.crit > 0.0 and rng.randf() < s.crit else damage


func _keep_combo() -> void:
	if s.combo_left <= 0.0:
		s.combo = 0
	s.combo_left = COMBO_WINDOW


# Poin untuk pohon, batu, atau musuh, dikali combo yang baru naik.
func _score(base: int) -> int:
	s.combo = mini(s.combo + 1, COMBO_MAX)
	var points := base * int(s.combo)
	s.score += points
	return points


func _add_rage(v: float) -> void:
	if s.perk == "flora" and s.theme == 0:
		v *= 1.15
	s.rage = minf(s.rage + v * s.rage_mult, RAGE)


func _drop_coins(from: Vector2, count: int, value: int) -> void:
	for i in count:
		if s.coins.size() >= MAX_COINS:
			s.bag.coins += value  # lantai penuh: langsung masuk kantong
			continue
		var spot := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 1.6)
		s.coins.append({"id": _id(), "pos": fit(spot, 0.0), "value": value})


func _attack(at: Vector2) -> Array:
	var out := []
	var wide := 0.5 if next_heavy() and s.reach <= 3.5 else 0.0  # sapuan berat jarak dekat sedikit lebih lebar
	var near: Array = s.enemies.filter(func(f): return at.distance_to(f.pos) <= s.reach + wide)
	var heavy := not near.is_empty() and _swing_step()
	if heavy and s.reach > 3.5:  # tembakan berdaya menembus: satu musuh lagi di belakang jangkauan
		var behind: Array = s.enemies.filter(func(f): return not f in near and at.distance_to(f.pos) <= s.reach + 3.0)
		behind.sort_custom(func(a, b): return at.distance_to(a.pos) < at.distance_to(b.pos))
		near = near + behind.slice(0, 1)
	for foe in near:
		_keep_combo()
		var damage: float = _crit(s.damage) * (1.2 if s.fever > 0.0 else 1.0) * (Data.SWEEP if heavy else 1.0)
		if s.golden > 0.0:
			damage = 4.0 if foe.kind == "bos" else 99.0
		var hit := _hurt_foe(foe, damage, at, false, heavy or s.jurus == "seismik")
		if heavy:
			hit.sapu = true
			if foe.hp > 0.0 and foe in s.enemies and not _heavy(foe) and not s.puppet:
				foe.pos = fit(foe.pos + (foe.pos - at).normalized() * 1.3, 0.0)
				hit.pos = foe.pos
		out.append(hit)
		if heavy and s.element != "":
			out.append_array(_element(foe, s.element))
		if s.perk == "jurus":
			_add_rage(2.0)
	for prop in s.props:
		if prop.kind == "tong" and prop.fuse < 0.0 and at.distance_to(prop.pos) <= s.reach:
			prop.fuse = 0.4
			out.append({"e": "sumbu", "id": prop.id, "pos": prop.pos})
	return out


# Kombo: pukulan yang kena MUSUH dihitung 1, 2, 3; jeda lebih dari ~0,9 dtk mengulang dari 1.
func next_heavy() -> bool:
	return s.swing_left > 0.0 and s.swing == 2


func _swing_step() -> bool:
	if s.swing_left <= 0.0:
		s.swing = 0
	s.swing = int(s.swing) % 3 + 1
	s.swing_left = s.wait + 0.9
	return s.swing == 3


func _skill(at: Vector2) -> Array:
	var sent := outbox.size()
	if s.rage < RAGE:
		return []
	s.safe = maxf(s.safe, 1.0)
	_keep_combo()
	var out := [{"e": "skill"}]
	var reach := 9.0 if s.jurus in WIDE_SKILLS else SKILL_REACH
	var base: float = s.damage / s.jurus_forge  # Asah Jurus dikalikan ke seluruh kerusakan jurus, bukan hanya bagian SERANG
	var power: float = {"akar": 2.0 + base * 1.5, "auman": 3.0 + base, "gempa": 3.0 + base, "jerat": 1.0 + base, "seismik": 3.0 + base, "keris": 5.0 + base * 2.5}.get(s.jurus, 4.0 + base * 2.0) * s.jurus_forge
	var stun: float = {"akar": 3.0, "auman": 2.0, "jerat": 3.5, "keris": 2.5}.get(s.jurus, 0.0)
	var struck := 0
	for foe in s.enemies.duplicate():
		if at.distance_to(foe.pos) <= reach:
			struck += 1
			out.append(_hurt_foe(foe, power * (1.2 if s.fever > 0.0 else 1.0), at, false, true))
			if stun > 0.0 and foe.hp > 0.0:
				foe.stun = stun
				if s.jurus == "jerat":
					foe.dot = stun  # terikat akar: nyawa terus berkurang
				if s.jurus in ["akar", "jerat"]:
					out.append_array(_element(foe, "akar"))
					foe.root = stun
			elif s.jurus == "seismik" and foe.hp > 0.0 and not _heavy(foe):
				foe.pos = fit((foe.pos + (foe.pos - at).normalized() * 3.0), 0.0)  # terpental
	for tree in s.trees.duplicate():
		if at.distance_to(tree.pos) <= SKILL_REACH:
			var fell := _fell(tree, at)
			out.append(fell)
			out.append_array(_keys(fell))
	match s.jurus:
		"koin":
			_drop_coins(at, 8, 2)
		"auman":
			s.hearts = mini(s.hearts + 2, s.max_hearts)
		"isap":
			s.hearts = mini(s.hearts + mini(struck, 3), s.max_hearts)
		"arwah":
			s.shield = 8.0
		"keris":
			s.shield = 3.0
		"jerat":
			_drop_coins(at, 2 + rng.randi() % 2, 2)
		"seismik":  # semua batu dan tambang di sekitar pecah
			for ore in s.ores.duplicate():
				if at.distance_to(ore.pos) <= reach:
					out.append(_break(ore, at))
	if s.puppet:  # pingsan, ikatan akar, dan pentalan juga dikabarkan ke host
		for note in outbox.slice(sent):
			if stun > 0.0 or s.jurus == "seismik":
				note.stun = stun
				note.dot = stun if s.jurus == "jerat" else 0.0
				note.push = s.jurus == "seismik"
	s.shots.clear()
	s.rage = 0.0  # pohon dan musuh yang kena jurus tidak langsung mengisinya lagi
	return out


func _heavy(foe: Dictionary) -> bool:
	return foe.kind == "bos" or Data.FOES[foe.kind].get("heavy", false)


# Unsur di MUSUH: Bakar + Akar = MELEDAK!, Bakar + Beku = UAP!; Beku juga pecah dihantam berat (lihat _hurt_foe).
func _element(foe: Dictionary, kind: String) -> Array:
	if not foe in s.enemies or not kind in ["bakar", "beku", "akar"]:
		return []
	if s.puppet:  # tamu: host yang memegang keadaan MUSUH
		outbox.append({"k": "el", "id": foe.id, "el": kind})
		return []
	if (kind == "bakar" and float(foe.get("root", 0.0)) > 0.0) or (kind == "akar" and float(foe.get("burn", 0.0)) > 0.0):
		foe.burn = 0.0
		foe.root = 0.0
		return _react_area("meledak", foe.pos, Data.BLAST_R, Data.blast(s.level), 0.0)
	if (kind == "bakar" and float(foe.get("chill", 0.0)) > 0.0) or (kind == "beku" and float(foe.get("burn", 0.0)) > 0.0):
		foe.burn = 0.0
		foe.chill = 0.0
		return _react_area("uap", foe.pos, Data.STEAM_R, Data.STEAM, Data.STEAM_TIME)
	match kind:
		"bakar": foe.burn = Data.BURN_TIME
		"beku": foe.chill = Data.CHILL_TIME
		"akar": foe.root = 3.0
	return []


func _react_area(kind: String, at: Vector2, radius: float, damage: float, slow: float) -> Array:
	var mine := hitter == ""
	if mine:
		s.reaksi_cnt[kind] += 1
	if s.sync:  # tamu ikut melihat (dan menghitung bila pemicunya dia)
		outbox.append({"k": "reaksi", "kind": kind, "pos": at, "by": hitter})
	var out := [{"e": "reaksi", "kind": kind, "pos": at, "mine": mine}]
	for other in s.enemies.duplicate():
		if other.pos.distance_to(at) <= radius:
			if slow > 0.0:
				other.steam = slow
			out.append(_hurt_foe(other, damage, at, false, false))
	return out


# Serangan api (tong, bom, panah api): pada MUSUH beku unsurnya lebih dulu supaya jadi UAP!, bukan PECAH!.
func _fire_hit(foe: Dictionary, damage: float, from: Vector2, breaker: bool) -> Array:
	if float(foe.get("chill", 0.0)) > 0.0:
		var out := _element(foe, "bakar")
		if foe in s.enemies:
			out.append(_hurt_foe(foe, damage, from, false, breaker))
		return out
	var hit := [_hurt_foe(foe, damage, from, false, breaker)]
	hit.append_array(_element(foe, "bakar"))
	return hit


# Hantaman berat pada MUSUH beku: kerusakan dobel, sekali per pembekuan.
func _hurt_foe(foe: Dictionary, damage: float, from: Vector2, quiet := false, breaker := false) -> Dictionary:
	var shatter: bool = breaker and not quiet and hitter == "" and (float(foe.get("chill", 0.0)) > 0.0 or (s.frozen > 0.0 and not foe.get("shattered", false)))
	if shatter:
		foe.chill = 0.0
		foe.shattered = true
		damage *= 2.0
		s.reaksi_cnt.pecah += 1
	var queued := outbox.size()
	var hit := _wound(foe, damage, from, quiet, breaker)
	if shatter:
		hit.es = true
		if s.puppet and outbox.size() > queued:
			outbox[queued].es = true
	return hit


func _wound(foe: Dictionary, damage: float, from: Vector2, quiet: bool, breaker: bool) -> Dictionary:
	var blocked := false
	var broke := false
	if not quiet:
		foe.erase("raider")  # pengincar api berbalik ke pemain begitu dipukul
	if foe.get("shield", false) and not quiet:
		if breaker:
			foe.shield = false
			broke = true
		elif hitter == "" and (from - foe.pos).normalized().dot(foe.face) > 0.35:  # pukulan tamu sudah dipotong di HP-nya
			damage *= Data.SHIELD_CUT
			blocked = true
	if foe.kind == "bos" and hitter == "":  # Jimat Taring milik saya (pukulan tamu sudah dikali di HP-nya)
		damage *= float(s.get("boss_mult", 1.0))
	var weak := false
	if (s.mode == "raya" or s.has("spar")) and foe.kind == "bos" and float(foe.get("open", 0.0)) > 0.0:  # titik lemah terbuka
		weak = true
		damage *= Data.RAYA_WEAK
		if s.has("spar"):
			s.spar.weak += 1
		else:
			s.raya.weak += 1
	if s.mode == "raya" and foe.kind == "bos":
		s.raya.dmg += clampf(damage, 0.0, foe.hp)
	s.total = float(s.get("total", 0.0)) + clampf(damage, 0.0, maxf(foe.hp, 0.0))  # untuk data uji
	if s.puppet:  # tamu: kirim pukulan ke host; kematian menunggu kabar host
		outbox.append({"k": "hit", "id": foe.id, "dmg": damage, "at": from, "break": broke})
		foe.hp = maxf(foe.hp - damage, 0.01)
		return {"e": "foe_hit", "id": foe.id, "pos": foe.pos, "dmg": damage, "tangkis": blocked, "pecah": broke}
	if s.mode == "ajar" and foe.kind == "bos" and s.step < 3:
		damage = 0.0  # tutorial: bos baru bisa kalah sesudah dihindari
	if s.coop > 1 and foe.kind == "bos":
		var before: float = foe.hp
		foe.hp -= damage
		s.dealt += before - maxf(foe.hp, 0.0)
		foe.hp += damage
	foe.hp -= damage
	if foe.hp > 0.0:
		if not quiet:  # racun akar tidak mengganggu ikatannya
			foe.stun = 0.4
			foe.windup = 0.0
			if not _heavy(foe):  # bos dan golem tidak terdorong
				foe.pos = fit((foe.pos + (foe.pos - from).normalized() * 1.2), 0.0)
		return {"e": "foe_hit", "id": foe.id, "pos": foe.pos, "dmg": damage, "weak": weak, "tangkis": blocked, "pecah": broke}
	s.enemies.erase(foe)
	if s.sync:
		var by: String = hitter if not quiet else str(foe.get("by", ""))
		outbox.append({"k": "kill", "id": foe.id, "by": by})
		if by != "":
			if foe.kind == "bos" and s.coop > 1:  # co-op: taring untuk semua
				_fang(foe)
			return {"e": "gone_foe", "id": foe.id, "pos": foe.pos}
	return _reward(foe, damage)


# Taring bos: bahan Bengkel. Bos yang sempat mengamuk memberi dua.
func _fang(foe: Dictionary) -> void:
	s.taring = int(s.get("taring", 0)) + (2 if foe.get("rage", false) else 1)


# Hadiah menumbangkan musuh: skor, koin, jarahan, rage.
func _reward(foe: Dictionary, damage: float) -> Dictionary:
	s.kills += 1
	s.zone_kills[foe.kind] = int(s.zone_kills.get(foe.kind, 0)) + 1
	var npc: Dictionary = s.get("npc", {})
	if not npc.is_empty() and npc.state == 1 and npc.def.quest == "bunuh" and npc.def.foe == foe.kind:
		npc.got += 1
	var boss: bool = foe.kind == "bos"
	if boss:
		_fang(foe)
		s.bosses += 1
		if s.mode in ["ekspedisi", "gua"]:
			s.cleared = true  # bos terakhir kalah: perjalanan tamat
			for i in 3:
				_spawn_ore(foe.pos, "peti")
		_drop_coins(foe.pos, 10, 10)
		if "keras" in s.mods and rng.randf() < 0.5:
			s.bag.kristal += 1
	elif foe.kind == "akar":  # jarahan: kayu 3-5, bara 1, kadang kristal
		s.bag.wood += mini(rng.randi_range(3, 5), bag_room())
		s.bag.coal += mini(1, bag_room())
		if rng.randf() < 0.3:
			s.bag.kristal += mini(1, bag_room())
	elif foe.kind == "kera":  # jarahan: koin 2-4, kadang buah penyembuh
		_drop_coins(foe.pos, rng.randi_range(2, 4), 2)
		if rng.randf() < 0.15:
			s.hearts = mini(s.hearts + 1, s.max_hearts)
	else:
		_drop_coins(foe.pos, 1, maxi(int(Data.FOES[foe.kind].points) / 30, 1))
	if foe.get("live_elite", false):  # MUSUH elit dari penonton LIVE: kalah = nyawa pulih penuh
		s.hearts = s.max_hearts
	if foe.get("elite", false):
		_drop_coins(foe.pos, 8, 5)
		if rng.randf() < 0.3:
			s.bag.kristal += mini(1, bag_room())
		if rng.randf() < 0.3:
			s.golden = 6.0
	if foe.get("mini", false) and s.has("fire"):  # bahan langsung ke persediaan sesi, api ikut pulih
		s.fire.wood += Data.FIRE_MINI.wood
		s.fire.coal += Data.FIRE_MINI.coal
		s.bag.coins += Data.FIRE_MINI.coins
		s.fire.hp = minf(s.fire.hp + Data.FIRE_MINI.hp, 100.0)
	_add_rage(20.0)
	var points := _score(Data.FOES[foe.kind].points)
	return {"e": "kill", "kind": "bos%d" % foe.theme if boss else foe.kind, "dmg": damage, "id": foe.id, "pos": foe.pos, "points": points, "combo": s.combo, "boss": boss, "elite": foe.get("elite", false)}


# ---------- mabar: host memegang musuh ----------
# sync = lomba dengan musuh bersama; puppet = saya tamu (musuh datang dari host); away = saya tidak bisa disasar.
var outbox: Array = []  # kejadian yang harus dikirim ke HP lain (diambil main.gd)
var hitter := ""  # id tamu yang pukulannya sedang diterapkan host; kosong = saya sendiri
var targets: Array = []  # posisi pemain lain yang masih hidup (diisi main.gd di host)


# Sasaran musuh: pemain hidup terdekat. INF bila tidak ada.
func _aim_at(foe: Dictionary, at: Vector2) -> Vector2:
	if not s.sync:
		return at
	var best := Vector2.INF if s.away or s.hearts <= 0 or s.spectator else at
	for spot in targets:
		if best == Vector2.INF or foe.pos.distance_to(spot) < foe.pos.distance_to(best):
			best = spot
	return best


# Tebasan musuh mendarat: tiap HP menghitung lukanya sendiri.
func _strike(foe: Dictionary, at: Vector2, air: bool) -> Array:
	var info: Dictionary = Data.FOES[foe.kind]
	var boss: bool = foe.kind == "bos"
	var out := []
	if (not air or info.get("flies", false)) and at.distance_to(foe.pos) <= (2.4 if boss else 1.5) + 0.5:
		var hit := _hurt_player((3 if "keras" in s.mods else 2) if boss else 1)
		if not hit.is_empty():
			out.append(hit)
			if not s.puppet and (info.get("drain", false) or (boss and Data.THEMES[foe.theme].boss == "drain")):
				foe.hp = minf(foe.hp + (4.0 if boss else 1.0), foe.max)
	out.append({"e": "strike", "pos": foe.pos, "to": at, "kind": foe.kind})  # tebasan terlihat walau meleset
	return out


# Host tetap menjalankan musuh walau ia sendiri menjeda, pingsan, atau sudah selesai.
func host_foes(dt: float, at: Vector2) -> void:
	s.away = true
	s.elapsed += dt
	if s.mode == "babak":
		s.time = maf(s.time - dt)
	s.frozen = maf(s.frozen - dt)
	_foes(dt, at, false)
	s.shots.clear()  # peluru sudah dikabarkan ke tamu; di sini tidak ada yang menggerakkannya
	s.away = false


func foes_packet() -> Array:
	return s.enemies.map(func(f): return [f.id, f.kind, f.pos, f.hp, f.max, f.windup, f.stun, f.wake, f.moving, f.theme, f.get("rage", false), f.get("shield", false), f.get("face", Vector2.ZERO), f.get("raider", false), elements(f)])


# Unsur yang menempel, sebagai bit: 1 Bakar, 2 Beku, 4 Akar.
static func elements(f: Dictionary) -> int:
	return (1 if float(f.get("burn", 0.0)) > 0.0 else 0) | (2 if float(f.get("chill", 0.0)) > 0.0 else 0) | (4 if float(f.get("root", 0.0)) > 0.0 else 0) | (8 if float(f.get("steam", 0.0)) > 0.0 else 0)


func fire_packet() -> Array:
	var f: Dictionary = s.fire
	return [f.hp, f.wave, f.next, f.wood, f.coal, f.paid, f.pads.map(func(p): return p.lv)]


# Peti suplai di arena, untuk tamu (bidang terpisah: tamu versi lama mengabaikannya).
func supply_packet() -> Array:
	return s.props.filter(func(p): return Data.FIRE_SUPPLY.has(p.kind)).map(func(p): return [p.id, p.kind, p.pos])


func _take_supply(list: Array) -> Array:
	var old: Array = s.props.filter(func(p): return Data.FIRE_SUPPLY.has(p.kind)).map(func(p): return p.id)
	var gone: Array = s.fire.get("got", [])
	s.props = s.props.filter(func(p): return not Data.FIRE_SUPPLY.has(p.kind))
	var out := []
	for row in list.slice(0, 6):
		if row is Array and row.size() == 3 and Data.FIRE_SUPPLY.has(row[1]) and not int(row[0]) in gone:
			s.props.append({"id": int(row[0]), "kind": row[1], "pos": _clean_spot(row[2], Vector2.ZERO), "fuse": -1.0})
			if not int(row[0]) in old:
				out.append({"e": "peti_datang"})
	return out


# Tamu: keadaan api dan tapak mengikuti host.
func _take_fire(row: Array) -> Array:
	var f: Dictionary = s.fire
	var out := []
	f.hp = clampf(float(row[0]), 0.0, 100.0)
	if int(row[1]) > f.wave:
		f.wave = int(row[1])
		out.append({"e": "gelombang_api", "n": f.wave})
	f.next = clampf(float(row[2]), 0.0, Data.FIRE_WAVE)
	f.wood = maxi(int(row[3]), 0)
	f.coal = maxi(int(row[4]), 0)
	var paid := clampi(int(row[5]), 0, 100000)
	if paid > f.paid:  # bonus gelombang: tiap pemain dapat
		s.bag.coins += paid - f.paid
		out.append({"e": "coin", "value": paid - f.paid})
		f.paid = paid
	if row[6] is Array:
		for i in mini(row[6].size(), f.pads.size()):
			var lv := clampi(int(row[6][i]), 0, 3)
			if lv > f.pads[i].lv:
				out.append({"e": "bangun", "i": i})
			f.pads[i].lv = lv
	return out


# Pesan dari HP lain. Isinya tidak dipercaya: jenis dikenal dan angkanya dibatasi.
func net_apply(msg: Dictionary, from: String, me: String, at: Vector2, air: bool) -> Array:
	var out := []
	var events = msg.get("ev", [])
	if not events is Array:
		return out
	for ev in events.slice(0, 40):
		if not ev is Dictionary:
			continue
		var id := int(ev.get("id", -1))
		var found: Array = s.enemies.filter(func(f): return f.id == id)
		var foe: Dictionary = found[0] if not found.is_empty() else {}
		if not s.puppet:  # host: pukulan tamu
			if ev.get("k") == "freeze":  # tamu memakai jam beku: semua musuh berhenti
				s.frozen = 5.0
				continue
			if s.has("fire") and ev.get("k") in ["bahan", "bangun", "kirim", "peti"]:
				hitter = from
				match ev.k:
					"peti":
						for prop in s.props.duplicate():
							if prop.id == int(ev.get("id", -1)) and Data.FIRE_SUPPLY.has(prop.kind):
								s.props.erase(prop)
								s.fire["wood" if prop.kind == "peti_kayu" else "coal"] += Data.FIRE_SUPPLY[prop.kind]
								_news("peti", {"kind": prop.kind})
								out.append({"e": "kabar", "act": "peti", "by": from, "kind": prop.kind})
					"bahan":
						s.fire.wood += clampi(int(ev.get("wood", 0)), 0, 200)
						s.fire.coal += clampi(int(ev.get("coal", 0)), 0, 200)
					"bangun":
						var i := int(ev.get("i", -1))
						if i >= 0 and i < s.fire.pads.size():
							var done := _build(i, s.fire.pads[i].pos, int(ev.get("lv", -1)))
							if not done.is_empty() and done[0].e == "bangun":
								out.append_array(done)
								out.append({"e": "kabar", "act": "bangun", "by": from, "i": i, "lv": s.fire.pads[i].lv})
					"kirim":
						var waiting: float = s.fire.next
						_send_wave()
						if s.fire.next != waiting:
							out.append({"e": "kabar", "act": "kirim", "by": from})
				hitter = ""
				continue
			if ev.get("k") == "el" and not foe.is_empty():
				hitter = from
				out.append_array(_element(foe, str(ev.get("el", ""))))
				hitter = ""
				continue
			if ev.get("k") != "hit" or foe.is_empty():
				continue
			var from_at := _clean_spot(ev.get("at"), foe.pos + Vector2.RIGHT)
			hitter = from
			var damage := clampf(float(ev.get("dmg", 0.0)), 0.0, 200.0)
			if ev.get("break", false):
				foe.shield = false
			if ev.get("es", false):
				foe.chill = 0.0
				foe.shattered = true
			if damage > 0.0:
				out.append(_hurt_foe(foe, damage, from_at))
			if ev.has("stun") and foe in s.enemies:  # sesudah luka: pingsan biasa tidak menimpa pingsan jurus
				foe.stun = clampf(float(ev.stun), 0.0, 5.0)
				foe.dot = clampf(float(ev.get("dot", 0.0)), 0.0, 5.0)
				foe.by = from
				if ev.get("push", false) and not _heavy(foe):
					foe.pos = fit(foe.pos + (foe.pos - from_at).normalized() * 3.0, 0.0)
			hitter = ""
			continue
		match ev.get("k"):
			"reaksi":
				var kind := str(ev.get("kind", ""))
				if s.reaksi_cnt.has(kind):
					var mine: bool = str(ev.get("by")) == me
					if mine:
						s.reaksi_cnt[kind] += 1
					out.append({"e": "reaksi", "kind": kind, "pos": _clean_spot(ev.get("pos"), at), "mine": mine})
			"kabar":
				var i := int(ev.get("i", 0))
				if str(ev.get("by")) != me and s.has("fire") and str(ev.get("act")) in ["bangun", "kirim", "peti"] and i >= 0 and i < s.fire.pads.size():
					out.append({"e": "kabar", "act": str(ev.act), "by": str(ev.get("by")), "i": i, "lv": clampi(int(ev.get("lv", 0)), 0, 3), "kind": str(ev.get("kind", ""))})
			"kill":
				if foe.is_empty():
					continue
				s.enemies.erase(foe)
				if str(ev.get("by")) != me and foe.kind == "bos" and s.coop > 1:
					_fang(foe)
				out.append(_reward(foe, float(foe.hp)) if str(ev.get("by")) == me else {"e": "gone_foe", "id": id, "pos": foe.pos})
			"strike":
				if not foe.is_empty():
					out.append_array(_strike(foe, at, air))
			"shoot":
				var dir := _clean_spot(ev.get("dir"), Vector2.ZERO)
				if s.shots.size() < 40:
					_shoot(_clean_spot(ev.get("from"), Vector2.ZERO), dir.normalized(), str(ev.get("kind", "")))
					out.append({"e": "shoot"})
			"cast":
				var cast = ev.get("cast")
				if foe.is_empty() or not cast is Dictionary or not CAST_TIME.has(cast.get("type")):
					continue
				var spots: Array = []
				if cast.get("spots") is Array:
					for p in cast.spots.slice(0, 12):
						spots.append(_clean_spot(p, Vector2.ZERO))
				foe.cast = {"type": cast.type, "left": clampf(float(cast.get("left", CAST_TIME[cast.type])), 0.2, CAST_TIME[cast.type]), "from": _clean_spot(cast.get("from"), foe.pos), "radius": 0.0, "hit": false,
					"to": _clean_spot(cast.get("to"), foe.pos), "spots": spots if not spots.is_empty() else [foe.pos]}
				var again = cast.get("again")
				if cast.type == "terjang" and again is Array and not again.is_empty():
					foe.cast.again = [_clean_spot(again[0], foe.pos)]
				elif cast.type == "gelombang" and again is int:
					foe.cast.again = clampi(again, 0, 2)
				out.append({"e": "cast", "id": id, "type": cast.type})
	if s.puppet and msg.get("foes") is Array:
		out.append_array(_take_foes(msg.foes))
		if s.has("fire") and msg.get("fire") is Array and msg.fire.size() == 7:
			out.append_array(_take_fire(msg.fire))
		if s.has("fire") and msg.get("supply") is Array:
			out.append_array(_take_supply(msg.supply))
		if s.mode == "buru" and msg.get("hunt") is Array and msg.hunt.size() == 3:
			if int(msg.hunt[0]) > s.hunt.wave:
				s.hunt.wave = int(msg.hunt[0])
				out.append({"e": "wave", "n": s.hunt.wave})
			s.hunt.boss = bool(msg.hunt[1])
			s.hunt.won = bool(msg.hunt[2])
	return out


func _clean_spot(v, other: Vector2) -> Vector2:
	return v.clamp(Vector2(-60, -60), Vector2(60, 60)) if v is Vector2 and v.is_finite() else other


# Host keluar dan saya penggantinya: musuh terakhir yang saya terima sekarang saya yang gerakkan.
func take_over() -> void:
	s.puppet = false
	for foe in s.enemies:
		s.next_id = maxi(s.next_id, foe.id)
	s.wave_wait = maxf(s.wave_wait, 6.0)
	if s.enemies.any(func(f): return f.kind == "bos") or (s.mode == "babak" and s.time <= TIME - 20.0):
		s.boss_done = true  # bos babak ini sudah pernah muncul di host lama


# Tamu: samakan daftar musuh dengan milik host.
func _take_foes(list: Array) -> Array:
	var out := []
	var old := {}
	for foe in s.enemies:
		old[foe.id] = foe
	var now: Array = []
	for row in list.slice(0, 30):
		if not row is Array or row.size() < 10 or not Data.FOES.has(row[1]):
			continue
		var id := int(row[0])
		var foe: Dictionary = old.get(id, {})
		if foe.is_empty():
			foe = {"id": id, "kind": row[1], "pos": _clean_spot(row[2], Vector2.ZERO), "cool": 0.0, "trick": 4.0, "cast": {}, "special": 5.0,
				"theme": clampi(int(row[9]), 0, Data.THEMES.size() - 1)}
			out.append({"e": "boss"} if row[1] == "bos" else {"e": "spawn", "id": id})
		foe.pos = _clean_spot(row[2], foe.pos)
		foe.hp = float(row[3])
		foe.max = maxf(float(row[4]), 0.1)
		foe.windup = float(row[5])
		foe.stun = float(row[6])
		foe.wake = float(row[7])
		foe.moving = bool(row[8])
		if row.size() > 10 and bool(row[10]) and not foe.get("rage", false):
			foe.rage = true
			out.append({"e": "rage", "id": id})
		if row.size() > 12 and Data.FOES[row[1]].get("shield", false):
			foe.shield = bool(row[11])
			foe.face = _clean_spot(row[12], Vector2.DOWN)
		if row.size() > 14:
			foe.raider = bool(row[13])
			var bits := int(row[14])
			foe.burn = 1.0 if bits & 1 else 0.0
			foe.chill = 0.5 if bits & 2 else 0.0
			foe.root = 1.0 if bits & 4 else 0.0
			foe.steam = 0.5 if bits & 8 else 0.0
		now.append(foe)
	s.enemies = now
	return out


func spawn_foe(kind: String, at: Vector2) -> Dictionary:
	var hp: float = Data.FOES[kind].hp + (s.level if kind == "bos" else 0)
	var foe := {"id": _id(), "kind": kind, "pos": at, "hp": hp, "max": hp, "windup": 0.0, "cool": 0.0, "stun": 0.0, "wake": 1.2,
		"moving": false, "trick": 4.0, "theme": s.theme, "cast": {}, "special": 5.0}
	if Data.FOES[kind].get("shield", false):
		foe.shield = true
		foe.face = (-at).normalized() if at != Vector2.ZERO else Vector2.DOWN
	if Data.FOES[kind].get("support", false):
		foe.spell = 4.0
	s.enemies.append(foe)
	return foe


# Sesekali ganti anak buah biasa dengan musuh taktis (hanya di mode menengah ke atas).
func _tactic(kind: String, on: bool) -> String:
	if not on or spawn_rng.randf() >= 0.18:
		return kind
	var special := "tameng" if spawn_rng.randf() < 0.6 else "dukun"
	return special if s.enemies.filter(func(f): return f.kind == special).size() < (1 if special == "dukun" else 2) else kind


func _wave_kinds() -> Array:
	if s.mode == "bertahan":
		var all: Array = Data.FOES.keys()
		for special in ["bos", "tameng", "dukun"]:
			all.erase(special)
		return all.slice(0, mini(2 + int(s.elapsed) / 20, all.size()))
	var list: Array = Data.THEMES[s.theme].foes
	if s.mode == "buru":
		return list.slice(0, mini(2 + s.hunt.wave + s.hunt.map / 4, list.size()))
	if s.mode == "jelajah":
		return list.slice(0, mini(2 + int(s.elapsed) / 45, list.size()))
	if s.mode == "tualang":
		return list.slice(0, mini(1 + s.level / 2, list.size()))
	if s.mode == "ekspedisi":
		return s.foes
	# babak pertama di tema baru mulai dari 1-2 jenis, lalu bertambah
	return list.slice(0, mini(1 + (s.level - 1) % 3 + mini(s.theme, 1), list.size()))


func _foes(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	if s.puppet and s.mode == "api" and (s.bag.wood > 0 or s.bag.coal > 0):  # hasil tebang tamu masuk persediaan bersama
		outbox.append({"k": "bahan", "wood": int(s.bag.wood), "coal": int(s.bag.coal)})
		s.bag.wood = 0
		s.bag.coal = 0
	if s.puppet:  # tamu: hanya jurus bos yang dihitung di sini (lukanya milik saya)
		for foe in s.enemies:
			if not foe.cast.is_empty():
				out.append_array(_casting(foe, dt, at, air))
		return out
	if s.has("spar"):
		for foe in s.enemies:
			if foe.kind == "bos":
				out.append_array(_window(s.spar, foe, dt))
				if foe.open > 0.0:  # latihan: selama TITIK LEMAH bos tidak menyerang sama sekali
					foe.windup = 0.0
					foe.cool = maxf(float(foe.get("cool", 0.0)), foe.open)
		return out + _move_foes(dt, at, air)
	if s.mode == "latih" or (s.spectator and not s.sync):  # penonton tidak melawan musuh
		return out
	if s.mode == "ajar":
		return _move_foes(dt, at, air)
	if s.mode == "gua":
		out.append_array(_room_waves(at))
		return out + _move_foes(dt, at, air)
	if s.mode == "rantai":
		out.append_array(_rush(dt, at))
		return out + _move_foes(dt, at, air)
	if s.mode == "api":
		out.append_array(_fire(dt, at))
		return out + _move_foes(dt, at, air)
	var survive: bool = s.mode == "bertahan"
	var roaming: bool = s.mode in ["tualang", "ekspedisi"]
	var hardness: int = 1 + int(s.elapsed) / 30 if survive else s.level
	if s.mode == "buru":
		out.append_array(_hunt_waves(dt, at))
		return out + _move_foes(dt, at, air)
	if s.mode == "jelajah":
		hardness = 1 + int(s.elapsed) / 60
		s.level = hardness
	if s.frozen <= 0.0:
		s.wave_wait -= dt
	if s.wave_wait <= 0.0:
		s.wave_wait = 12.0 if roaming or s.mode == "jelajah" else maxf(8.0 - (s.elapsed / 30.0 if survive else 0.0), 3.5)
		var king: bool = s.has("kilat") and s.kilat.kind == 2
		var room: int = mini(2 + (hardness / 2 if roaming else hardness), 5 if s.mode == "jelajah" else 9) - s.enemies.size()
		var kinds := _wave_kinds()
		for i in mini(1 if king else 1 + (hardness + 1) / 2, room):
			var kind: String = _tactic(kinds[spawn_rng.randi() % kinds.size()], (survive and s.elapsed >= 120.0) or s.mode == "ekspedisi")
			var foe := spawn_foe(kind, _foe_spot(at))
			if king:
				_make_elite(foe)
			elif survive:
				_maybe_elite(foe)
			out.append({"e": "spawn", "id": foe.id})
	var boss_now := false
	if survive:
		s.boss_wait -= dt
		if s.boss_wait <= 0.0:
			s.boss_wait = 60.0
			s.theme = (s.theme + 1) % Data.THEMES.size()  # bos bergiliran gayanya
			boss_now = true
	elif roaming:
		var boss_map: bool = Data.EXPEDITIONS[s.exp].zones[s.zone].type == "bos" if s.mode == "ekspedisi" else Data.MAPS[s.map].get("boss", false)
		if boss_map and not s.boss_done and s.elapsed > 4.0:
			s.boss_done = true
			boss_now = true
	elif s.mode == "babak" and s.level % 3 == 0 and not s.boss_done and s.time <= TIME - 20.0:
		s.boss_done = true
		boss_now = true
	if boss_now:
		var boss := spawn_foe("bos", _foe_spot(at, boss_rng))
		if s.mode == "ekspedisi" and s.coop > 1:  # misi bersama: bos lebih tebal, nyawanya dibagi (_share_boss)
			boss.hp *= 1.0 + 0.75 * (s.coop - 1)
			boss.max = boss.hp
		out.append({"e": "boss"})
	return out + _move_foes(dt, at, air)


# Perburuan: habisi tiap gelombang anak buah, lalu bos muncul bersama pengawalnya.
func _hunt_waves(dt: float, at: Vector2) -> Array:
	var out := []
	var h: Dictionary = s.hunt
	if h.boss or not s.enemies.is_empty():
		return out
	h.rest -= dt
	if h.rest > 0.0:
		return out
	h.rest = 2.0
	var kinds := _wave_kinds()
	var ease: Dictionary = Data.HUNT_EASE.get(h.map, {"count": 0, "boss": 1.0})
	var count := mini(3 + h.wave + h.map / 3, 8) - int(ease.count)
	if h.wave >= Data.HUNT_WAVES:
		h.boss = true
		var boss := spawn_foe("bos", _foe_spot(at))
		boss.hp *= (1.0 + 0.15 * h.map) * (1.0 + 0.75 * maxi(s.coop - 1, 0)) * float(ease.boss)
		boss.max = boss.hp
		count = mini(2 + h.map / 3, 5)
		out.append({"e": "boss"})
	else:
		h.wave += 1
		out.append({"e": "wave", "n": h.wave})
	for i in count:
		var foe := spawn_foe(_tactic(kinds[spawn_rng.randi() % kinds.size()], h.map >= 3), _foe_spot(at))
		if h.map >= 3:
			_maybe_elite(foe)
		out.append({"e": "spawn", "id": foe.id})
	if h.boss and s.coop > 1:
		out.append_array(_share_boss(at))
	return out


func _start_fever() -> Array:
	s.streak = 0
	s.hold = 0.0
	if s.fever > 0.0 or s.mode in ["ajar", "latih", "desa", "raya"]:  # World Boss: angka lama tidak diubah
		return []
	s.fever = Data.FEVER_TIME
	s.fevers += 1
	return [{"e": "demam"}]


func _make_elite(foe: Dictionary) -> void:
	foe.elite = true
	foe.hp *= 3.0
	foe.max = foe.hp


func _maybe_elite(foe: Dictionary) -> void:
	if not s.shared and rng.randf() < 0.06 and not s.enemies.any(func(f): return f.get("elite", false)):
		_make_elite(foe)


# Rantai Bos: satu bos, lalu pilih berkah, lalu bos berikutnya.
func _rush(dt: float, at: Vector2) -> Array:
	var r: Dictionary = s.rush
	if r.ask or r.won:
		return []
	if r.alive:
		if s.enemies.any(func(f): return f.kind == "bos"):
			return []
		r.alive = false
		r.i += 1
		if "pulih" in r.buffs:
			s.hearts = mini(s.hearts + 1, s.max_hearts)
		if r.i >= r.themes.size():
			r.won = true
			return []
		r.ask = true
		r.rest = 1.5
		return [{"e": "berkah"}]
	r.rest -= dt
	if r.rest > 0.0:
		return []
	s.theme = r.themes[r.i]
	var boss := spawn_foe("bos", _foe_spot(at, boss_rng))
	boss.hp = 45.0 + 20.0 * r.i
	boss.max = boss.hp
	if r.v == 1 and r.i == r.themes.size() - 1:
		boss.rage = true
	r.alive = true
	if "perisai" in r.buffs:
		s.shield = 8.0
	var out := [{"e": "boss"}]
	if rng.randf() < 0.35:
		var minion := spawn_foe(Data.THEMES[s.theme].foes[0] if r.i == 0 else "tameng", _foe_spot(at))
		if r.i == 0:
			_make_elite(minion)
		out.append({"e": "spawn", "id": minion.id})
	return out


func _blessing(id: String) -> Array:
	if not s.has("rush") or not s.rush.ask or not Data.RUSH_BUFFS.has(id):
		return []
	s.rush.ask = false
	s.rush.buffs.append(id)
	match id:
		"serang": s.damage *= 1.25
		"nyawa":
			s.max_hearts += 2
			s.hearts = mini(s.hearts + 2, s.max_hearts)
		"jurus": s.rage_mult *= 1.3
		"cepat": s.speed *= 1.15
		"kritis": s.crit += 0.1
	return [{"e": "pulih"}]


# Jaga Api Unggun: gelombang dari empat arah, menara dan pagar bekerja sendiri.
func _fire(dt: float, at: Vector2) -> Array:
	var f: Dictionary = s.fire
	var out := []
	f.wood += int(s.bag.wood)  # sumber daya sesi: tidak masuk gudang
	f.coal += int(s.bag.coal)
	s.bag.wood = 0
	s.bag.coal = 0
	f.next -= dt
	if f.next <= 0.0:
		f.next = Data.FIRE_WAVE
		f.wave += 1
		if Data.FIRE_BONUS.has(f.wave):
			s.bag.coins += Data.FIRE_BONUS[f.wave]
			f.paid += Data.FIRE_BONUS[f.wave]
			out.append({"e": "coin", "value": Data.FIRE_BONUS[f.wave]})
		var kinds: Array = Data.THEMES[f.wave / 3 % Data.THEMES.size()].foes
		for i in mini(3 + f.wave, 16 - s.enemies.size()):
			var from := Vector2.from_angle(PI / 2 * (i % 4)) * 15.5 + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			var raider: bool = f.wave >= 3 and i < 1 + f.wave / 4  # pengincar api: cepat, langsung ke api
			var foe := spawn_foe(["kera", "kelelawar"][i % 2] if raider else _tactic(kinds[spawn_rng.randi() % mini(2 + f.wave / 2, kinds.size())], f.wave >= 3), fit(from, 0.5))
			if raider:
				foe.raider = true
			foe.hp *= (1.0 + 0.12 * (f.wave - 1)) * (1.0 + Data.FIRE_ALLY_HP * maxi(s.coop - 1, 0))
			foe.max = foe.hp
			out.append({"e": "spawn", "id": foe.id})
		out.append({"e": "gelombang_api", "n": f.wave})
		if f.wave >= 4 and f.wave % 3 == 1:
			var kind := "peti_kayu" if f.wave % 2 == 0 else "peti_bara"
			s.props.append({"id": _id(), "kind": kind, "pos": fit(Vector2.from_angle(rng.randf() * TAU) * 12.0, 0.5), "fuse": -1.0})
			out.append({"e": "peti_datang"})
		if f.wave % Data.FIRE_MINI.every == 0:  # bos mini: dari utara, di luar jatah 16
			var mini := spawn_foe("golem", fit(Vector2(0, -15.5), 0.5))
			_make_elite(mini)
			mini.hp *= 1.0 + 0.2 * f.wave
			mini.max = mini.hp
			mini.mini = true
			out.append({"e": "spawn", "id": mini.id})
			out.append({"e": "bos_mini"})
	f.beat += dt
	var spike: bool = f.beat >= 1.0
	if spike:
		f.beat = 0.0
	for pad in f.pads:
		if pad.lv == 0:
			continue
		match pad.type:
			"pagar":
				if spike:
					for foe in s.enemies.duplicate():
						if foe.pos.length() < 6.5:
							out.append(_hurt_foe(foe, 0.5 * pad.lv, foe.pos, true))
			"menara":
				pad.cool = maf(pad.cool - dt)
				if pad.cool <= 0.0:
					for foe in s.enemies:
						if foe.wake <= 0.0 and foe.pos.distance_to(pad.pos) < 11.0:
							pad.cool = 1.5 - 0.25 * pad.lv
							out.append({"e": "panah", "from": pad.pos, "to": foe.pos})
							out.append(_hurt_foe(foe, 0.8 + 0.6 * pad.lv, pad.pos, true))
							break
			"lentera":
				if s.enemies.is_empty():
					f.hp = minf(f.hp + 1.0 * pad.lv * dt, 100.0)
					f.heal += dt
					if f.heal >= 6.0:
						f.heal = 0.0
						if s.hearts > 0 and s.hearts < s.max_hearts:
							s.hearts += 1
							out.append({"e": "regen"})
	return out


# Musuh yang jauh dari pemain berjalan ke api lalu menggerogotinya.
func _siege(foe: Dictionary, dt: float) -> void:
	var d: float = foe.pos.length()
	var slow := 1.0
	for pad in s.fire.pads:
		if pad.type == "pagar" and pad.lv > 0 and d < 6.5:
			slow = 1.0 - 0.2 * pad.lv
	foe.moving = d > 2.2
	if foe.moving:
		foe.pos = foe.pos.move_toward(Vector2.ZERO, Data.FOES[foe.kind].speed * slow * dt)
	else:
		s.fire.hp = maf(s.fire.hp - dt * (4.0 if foe.kind == "bos" else 0.9))


# Jaga Api Unggun: panggil gelombang berikut lebih cepat, bonus menurut sisa jeda.
func _send_wave() -> Array:
	if not s.has("fire") or s.fire.next <= 3.0 or not s.enemies.is_empty():
		return []
	if s.puppet:  # tamu: host yang memanggil
		outbox.append({"k": "kirim"})
		return []
	var wood := ceili(s.fire.next / 3.0)
	var coal := int(s.fire.next / 6.0)
	s.fire.wood += wood
	s.fire.coal += coal
	s.fire.next = 0.0
	_news("kirim", {})
	if hitter != "":  # tamu yang menekan: host cukup diberi tahu lewat kabar
		return []
	return [{"e": "kirim", "wood": wood, "coal": coal}]


# Jaga Api bersama: beri tahu semua HP siapa memakai persediaan.
func _news(act: String, more: Dictionary) -> void:
	if s.sync and not s.puppet:
		outbox.append(more.merged({"k": "kabar", "act": act, "by": hitter}))


# seen = tingkat tapak yang dilihat pengirim; -1 = tidak dikirim.
func _build(i: int, at: Vector2, seen := -1) -> Array:
	if not s.has("fire") or i < 0 or i >= s.fire.pads.size():
		return []
	var f: Dictionary = s.fire
	var pad: Dictionary = f.pads[i]
	if at.distance_to(pad.pos) > 2.5:
		return []
	if s.puppet:  # tamu: bahan bersama dipegang host
		outbox.append({"k": "bangun", "i": i, "lv": pad.lv})
		return []
	# dua pemain menekan tapak yang sama hampir bersamaan: hanya yang pertama dibayar
	if s.sync and ((seen >= 0 and seen != pad.lv) or (pad.get("by", hitter) != hitter and s.elapsed - float(pad.get("built", -9.0)) < 1.5)):
		return []
	if pad.lv >= 3:  # sudah penuh: pakai kayu untuk memulihkan api
		if f.wood < Data.FIRE_REPAIR or f.hp >= 100.0:
			return [{"e": "kurang"}]
		f.wood -= Data.FIRE_REPAIR
		f.hp = minf(f.hp + 15.0, 100.0)
		return _built(i)
	var cost: Array = Data.FIRE_BUILD[pad.type][1][pad.lv]
	if f.wood < cost[0] or f.coal < cost[1]:
		return [{"e": "kurang"}]
	f.wood -= cost[0]
	f.coal -= cost[1]
	pad.lv += 1
	return _built(i)


func _built(i: int) -> Array:
	var pad: Dictionary = s.fire.pads[i]
	pad.by = hitter
	pad.built = s.elapsed
	_news("bangun", {"i": i, "lv": pad.lv})
	return [{"e": "bangun", "i": i}]


# Tong peledak, jamur pulih, dan hujan meteor.
func _extras(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	if s.has("kilat") and s.kilat.kind == 0:
		s.kilat.next -= dt
		if s.kilat.next <= 0.0:
			s.kilat.next = 2.2
			s.kilat.traps.append({"pos": fit(at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 4.0), 0.5), "t": 1.3})
		out.append_array(_traps(s.kilat.traps, dt, at, air))
	if s.mode in ["buru", "bertahan", "ekspedisi", "rantai"] and not s.shared:
		s.prop_wait -= dt
		if s.prop_wait <= 0.0:
			s.prop_wait = 18.0
			if s.props.size() < 2:
				s.props.append({"id": _id(), "kind": "tong" if rng.randf() < 0.65 else "jamur", "pos": _free_spot(at), "fuse": -1.0})
	if s.mode in ["buru", "bertahan", "ekspedisi", "rantai"] and not s.shared:
		s.curse_wait -= dt
		if s.curse_wait <= 0.0:
			s.curse_wait = 70.0
			if s.curse.is_empty() and not s.props.any(func(p): return p.kind == "kutuk"):
				s.props.append({"id": _id(), "kind": "kutuk", "pos": _free_spot(at), "fuse": -1.0})
	if not s.curse.is_empty():
		out.append_array(_curse(dt))
	for prop in s.props.duplicate():
		if prop.kind == "kutuk":
			if s.curse.is_empty() and at.distance_to(prop.pos) <= 1.6:
				s.props.erase(prop)
				out.append_array(_open_curse(prop.pos))
		elif Data.FIRE_SUPPLY.has(prop.kind):
			if at.distance_to(prop.pos) <= PICK + 0.4 and s.hearts > 0:
				s.props.erase(prop)
				if s.puppet:  # tamu: host yang menambah persediaan (peti hanya bisa diambil sekali)
					s.fire.got = s.fire.get("got", []) + [prop.id]
					outbox.append({"k": "peti", "id": prop.id})
				else:
					s.fire["wood" if prop.kind == "peti_kayu" else "coal"] += Data.FIRE_SUPPLY[prop.kind]
					_news("peti", {"kind": prop.kind})
				out.append({"e": "suplai", "kind": prop.kind, "value": Data.FIRE_SUPPLY[prop.kind]})
		elif prop.kind == "jamur":
			if at.distance_to(prop.pos) <= PICK and s.hearts < s.max_hearts and s.hearts > 0:
				s.hearts += 1
				s.props.erase(prop)
				out.append({"e": "regen"})
		elif prop.fuse >= 0.0:
			prop.fuse -= dt
			if prop.fuse <= 0.0:  # ledakan hanya melukai MUSUH
				s.props.erase(prop)
				out.append({"e": "ledak", "pos": prop.pos})
				for foe in s.enemies.duplicate():
					if foe.pos.distance_to(prop.pos) <= 3.5:
						out.append_array(_fire_hit(foe, 5.0 + s.level, prop.pos, true))
	if s.mode in ["babak", "jelajah", "ekspedisi"] and not s.shared:
		s.old_wait -= dt
		if s.old_wait <= 0.0:
			s.old_wait = 75.0
			if not s.trees.any(func(t): return t.has("old")):
				s.trees.append({"id": _id(), "pos": _free_spot(at), "size": 2, "hp": Data.OLD_TREE_HP, "max": Data.OLD_TREE_HP, "rare": false, "kind": rng.randi() % 5, "old": true})
				out.append({"e": "pohon_kuno"})
	return out


# Peti Terkutuk: tiga musuh cepat (satu elit); kalahkan semua dalam 15 detik untuk hadiah besar.
func _open_curse(spot: Vector2) -> Array:
	var out := [{"e": "kutuk", "pos": spot}]
	var kinds := ["pencuri", "lebah", "kelelawar"]
	for i in 3:
		var foe := spawn_foe(kinds[i], fit(spot + Vector2.from_angle(TAU * i / 3.0) * 2.5, 0.5))
		foe.curse = true
		foe.wake = 0.8
		if i == 0:
			_make_elite(foe)
		out.append({"e": "spawn", "id": foe.id})
	s.curse = {"t": Data.CURSE_TIME, "pos": spot}
	return out


func _curse(dt: float) -> Array:
	s.curse.t -= dt
	if not s.enemies.any(func(f): return f.get("curse", false)):
		var spot: Vector2 = s.curse.pos
		s.curse = {}
		_drop_coins(spot, 12, 5)
		s.bag.kristal += mini(rng.randi_range(1, 2), bag_room())
		if rng.randf() < 0.5:
			s.golden = 8.0
		return [{"e": "kutuk_menang", "pos": spot}]
	if s.curse.t <= 0.0:
		s.curse = {}
		for foe in s.enemies:
			foe.erase("curse")
		return [{"e": "kutuk_gagal"}]
	return []


# Co-op: nyawa bos = maksimum dikurangi kerusakan semua pemain.
func _share_boss(at: Vector2) -> Array:
	for foe in s.enemies.duplicate():
		if foe.kind != "bos" or s.coop <= 1 or s.sync:  # musuh bersama: nyawa bos sudah milik host
			continue
		foe.hp = minf(foe.hp, foe.max - s.dealt - s.ally_dmg)
		if foe.hp <= 0.0:
			return [_hurt_foe(foe, 0.0, at)]
	return []


func _move_foes(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	for foe in s.enemies.duplicate():
		foe.moving = false
		foe.cool = maf(foe.cool - dt)
		if foe.get("dot", 0.0) > 0.0:  # terikat akar: tiap 0,5 detik 0,2 kerusakan
			foe.dot -= dt
			foe.dot_t = float(foe.get("dot_t", 0.5)) - dt
			if foe.dot_t <= 0.0:
				foe.dot_t = 0.5
				out.append(_hurt_foe(foe, 0.2, foe.pos, true))
				if not foe in s.enemies:
					continue
		if float(foe.get("steam", 0.0)) > 0.0:
			foe.steam -= dt
		if float(foe.get("root", 0.0)) > 0.0:
			foe.root -= dt
		if float(foe.get("burn", 0.0)) > 0.0:  # terbakar: tiap 0,5 detik 0,2 kerusakan
			foe.burn -= dt
			foe.burn_t = float(foe.get("burn_t", 0.5)) - dt
			if foe.burn_t <= 0.0:
				foe.burn_t = 0.5
				out.append(_hurt_foe(foe, 0.2, foe.pos, true))
				if not foe in s.enemies:
					continue
		# fase kedua: nyawa bos di bawah separuh (sekali saja)
		if foe.kind == "bos" and s.mode != "ajar" and not foe.get("rage", false) and foe.hp < foe.max * 0.5:
			foe.rage = true
			foe.special = minf(foe.special, 1.5)
			out.append({"e": "rage", "id": foe.id})
		if foe.wake > 0.0:
			foe.wake -= dt
			continue
		if s.frozen > 0.0 or foe.has("dummy"):
			continue
		if float(foe.get("chill", 0.0)) > 0.0:
			foe.chill -= dt
			if not _heavy(foe):
				continue
		if not foe.cast.is_empty():  # jurus bos tetap jalan walau dipukul
			out.append_array(_casting(foe, dt, at, air))
			continue
		if (foe.kind == "bos" and s.mode != "ajar") or foe.kind == "akar":
			foe.special -= dt
			var mark := _aim_at(foe, at)
			if foe.special <= 0.0 and mark != Vector2.INF and mark.distance_to(foe.pos) < 12.0 and foe.windup <= 0.0:
				out.append_array(_start_cast(foe, mark))
				continue
		if foe.stun > 0.0:
			foe.stun -= dt
			continue
		if foe.get("raider", false) and s.fire.pads.any(func(p): return p.type == "pagar" and p.lv > 0) and foe.pos.length() < 6.5:
			foe.erase("raider")  # tersangkut Pagar Duri
		var aim := _aim_at(foe, at)  # co-op: pemain hidup terdekat
		if s.has("fire") and (foe.get("raider", false) or aim == Vector2.INF or aim.distance_to(foe.pos) > 4.0 or (s.down > 0.0 and not s.sync)):
			_siege(foe, dt * _pace(foe))
			continue
		if foe.has("face") and aim != Vector2.INF:  # berbalik pelan: sesudah HINDAR ada celah dari samping atau belakang
			foe.blind = maf(float(foe.get("blind", 0.0)) - dt)
			if foe.blind <= 0.0:
				foe.face = foe.face.rotated(clampf(foe.face.angle_to(aim - foe.pos), -1.8 * dt, 1.8 * dt))
		if aim != Vector2.INF:
			if Data.FOES[foe.kind].get("support", false):
				out.append_array(_support(foe, dt * _pace(foe), aim))
				continue
			out.append_array(_act(foe, dt * _pace(foe), aim, at, air))
	return out


# Dukun Kabut: menjaga jarak, tiap 6 detik menyembuhkan musuh terluka terdekat.
func _support(foe: Dictionary, dt: float, aim: Vector2) -> Array:
	var d: float = foe.pos.distance_to(aim)
	if d < 5.0 or d > 8.0:
		var step: Vector2 = (foe.pos - aim).normalized() if d < 5.0 else (aim - foe.pos).normalized()
		foe.pos = fit(foe.pos + step * Data.FOES[foe.kind].speed * dt, 0.0)
		foe.moving = true
	foe.spell = float(foe.get("spell", 4.0)) - dt
	if foe.spell > 0.0:
		return []
	var hurt: Array = s.enemies.filter(func(f): return f != foe and f.kind != "bos" and f.hp < f.max and f.pos.distance_to(foe.pos) <= 8.0)
	if hurt.is_empty():
		return []
	hurt.sort_custom(func(a, b): return a.pos.distance_to(foe.pos) < b.pos.distance_to(foe.pos))
	foe.spell = 6.0
	hurt[0].hp = minf(hurt[0].hp + maxf(1.5, hurt[0].max * 0.2), hurt[0].max)
	return [{"e": "tabib", "from": foe.pos, "to": hurt[0].pos}]


# `aim` = pemain yang dikejar, `at` = posisi saya (luka hanya dihitung untuk saya).
# Terkena UAP!: gerak dan ancang-ancang setengah kecepatan.
func _pace(foe: Dictionary) -> float:
	return Data.STEAM_SLOW if float(foe.get("steam", 0.0)) > 0.0 else 1.0


func _act(foe: Dictionary, dt: float, aim: Vector2, at: Vector2, air: bool) -> Array:
	var info: Dictionary = Data.FOES[foe.kind]
	var boss: bool = foe.kind == "bos"
	var trick: String = Data.THEMES[foe.theme].boss if boss else ""
	var out := []
	foe.trick -= dt
	if foe.trick <= 0.0:
		foe.trick = 6.0 if boss else 3.5
		if info.get("blink", false):  # hantu berpindah dekat pemain
			foe.pos = fit((aim + Vector2.from_angle(boss_rng.randf() * TAU) * 3.5), 0.0)
			out.append({"e": "blink", "pos": foe.pos})
		elif trick == "summon" and s.enemies.size() < 10 and not s.has("spar"):
			for i in 2:
				var minion := spawn_foe("kroco", fit((foe.pos + Vector2.from_angle(boss_rng.randf() * TAU) * 2.0), 0.0))
				out.append({"e": "spawn", "id": minion.id})
		elif trick == "volley":
			for angle in [-0.35, 0.0, 0.35]:
				_shoot(foe.pos, (aim - foe.pos).normalized().rotated(angle), foe.kind)

	var reach := 2.4 if boss else 1.5
	var ranged: bool = info.get("ranged", false)
	var orbit: bool = info.get("orbit", false)
	if ranged:
		reach = 5.5 if orbit else 8.0
	if foe.windup > 0.0:
		foe.windup -= dt
		if foe.windup <= 0.0:
			foe.cool = 2.4 if ranged else 1.4
			if ranged:
				_shoot(foe.pos, (aim - foe.pos).normalized(), foe.kind)
				out.append({"e": "shoot"})
			else:
				if s.sync:
					outbox.append({"k": "strike", "id": foe.id})
				out.append_array(_strike(foe, at, air))
		return out
	var away: float = aim.distance_to(foe.pos)
	if away <= reach:
		if orbit:  # mengitari pemain pada jarak sekitar 5
			var turn: float = (1.0 if foe.id % 2 == 0 else -1.0) * info.speed * dt / maxf(away, 1.0)
			foe.pos = fit((aim + (foe.pos - aim).rotated(turn).normalized() * lerpf(away, 5.0, minf(2.0 * dt, 1.0))), 0.5)
			foe.moving = true
		if foe.cool <= 0.0:
			foe.windup = WINDUP
			out.append({"e": "windup", "id": foe.id})
		return out
	foe.moving = true
	foe.pos = foe.pos.move_toward(aim, minf(info.speed * (1.3 if "keras" in s.mods else 1.0) * dt, away - reach * 0.8))
	if not info.get("flies", false) and not info.get("blink", false):
		foe.pos = _avoid(foe.pos, aim)
	for other in s.enemies:  # jangan menumpuk
		var d: float = foe.pos.distance_to(other.pos)
		if other.id != foe.id and d < 1.1 and d > 0.001:
			foe.pos += (foe.pos - other.pos) / d * (1.1 - d) * 0.5
	return out


# World Boss: di bawah 2/3 nyawa lantai berduri menyala; di bawah 1/3 duri bertambah dan anak buah datang.
func _raya(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	var boss: Dictionary = {}
	for foe in s.enemies:
		if foe.kind == "bos":
			boss = foe
	var left: float = 0.0 if boss.is_empty() else boss.hp / boss.max
	s.raya.part = 1.0 - left
	s.raya.won = boss.is_empty()
	if not boss.is_empty():
		out.append_array(_window(s.raya, boss, dt))
	var phase := 1 + int(left < 2.0 / 3.0) + int(left < 1.0 / 3.0)
	while not boss.is_empty() and s.raya.phase < phase:
		s.raya.phase += 1
		var ring: int = s.raya.phase
		for i in 6:
			s.raya.traps.append({"pos": Vector2.from_angle(TAU * i / 6.0 + ring) * (3.5 * ring - 2.0), "t": 1.5 + i * 0.3})
		if s.raya.phase == 3:
			var kinds: Array = Data.THEMES[s.theme].foes
			for i in 3:
				var minion := spawn_foe(kinds[spawn_rng.randi() % kinds.size()], fit(boss.pos + Vector2.from_angle(TAU * i / 3.0) * 3.0, 0.5))
				out.append({"e": "spawn", "id": minion.id})
		out.append({"e": "phase", "n": s.raya.phase})
	out.append_array(_traps(s.raya.traps, dt, at, air))
	return out


# Jurus bos baru selesai: titik lemah terbuka sebentar.
func _window(state: Dictionary, boss: Dictionary, dt: float) -> Array:
	var out := []
	boss.open = maf(float(boss.get("open", 0.0)) - dt)
	if state.casting and boss.cast.is_empty():
		boss.open = Data.RAYA_OPEN
		out.append({"e": "weak", "id": boss.id})
	state.casting = not boss.cast.is_empty()
	boss.special = maxf(float(boss.special), float(boss.open))  # tidak ada jurus baru selama terbuka
	return out


func _start_cast(foe: Dictionary, at: Vector2) -> Array:
	var type: String = "duri" if foe.kind == "akar" else Data.BOSS_CAST[foe.theme]
	var angry: bool = foe.get("rage", false)
	foe.special = 5.0 if angry else 8.0
	foe.cast = {"type": type, "left": CAST_TIME[type] * (RAGE_HASTE if angry else 1.0), "from": foe.pos, "radius": 0.0, "hit": false}
	var out := [{"e": "cast", "id": foe.id, "type": type}]
	if type == "duri":  # Hentakan Bumi: duri muncul tepat di bawah kaki pemain
		foe.cast.spots = [at]
	elif type == "terjang":
		var dir: Vector2 = (at - foe.pos).normalized()
		foe.cast.to = fit((foe.pos + dir * CHARGE), 0.5)
		if angry:  # seruduk bolak-balik: tujuan kedua sudah ditentukan supaya sama di semua HP
			foe.cast.again = [fit(foe.cast.to + (at - foe.cast.to).normalized() * CHARGE, 0.5)]
	elif type == "meteor":
		var spots := [at]
		for i in 2 + boss_rng.randi() % 3:
			spots.append(fit((at + Vector2.from_angle(boss_rng.randf() * TAU) * boss_rng.randf_range(2.0, 5.0)), 0.0))
		if angry:  # cincin meteor mengelilingi: harus keluar lewat celahnya
			for i in 4:
				spots.append(fit(at + Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * 3.4, 0.0))
		foe.cast.spots = spots
		if s.enemies.size() < 8:
			for i in 2:
				var minion := spawn_foe("kroco", fit((foe.pos + Vector2.from_angle(boss_rng.randf() * TAU) * 2.0), 0.0))
				out.append({"e": "spawn", "id": minion.id})
	if angry and type == "gelombang":
		foe.cast.again = 1
	if s.sync:
		outbox.append({"k": "cast", "id": foe.id, "cast": foe.cast.duplicate(true)})
	return out


# Apakah titik `at` ada di daerah bahaya jurus ini.
static func _in_cast(cast: Dictionary, at: Vector2) -> bool:
	match cast.type:
		"terjang":
			return Geometry2D.get_closest_point_to_segment(at, cast.from, cast.to).distance_to(at) < 1.5
		"meteor":
			return cast.spots.any(func(p): return p.distance_to(at) < METEOR_R)
		"duri":
			return cast.spots[0].distance_to(at) < THORN_R
	return at.distance_to(cast.from) < WAVE_MAX


# Pukulan atau jurus yang akan mendarat sebentar lagi di `at`.
func _about_to_hit(foe: Dictionary, at: Vector2) -> bool:
	if not foe.cast.is_empty():
		if foe.cast.type == "gelombang":
			var gap: float = at.distance_to(foe.cast.from) - foe.cast.radius
			return foe.cast.left <= 0.0 and gap > 0.0 and gap < WAVE_SPEED * PERFECT
		return foe.cast.left > 0.0 and foe.cast.left <= PERFECT and _in_cast(foe.cast, at)
	if foe.windup <= 0.0 or foe.windup > PERFECT or Data.FOES[foe.kind].get("ranged", false):
		return false
	return at.distance_to(foe.pos) <= (2.4 if foe.kind == "bos" else 1.5) + 0.5


func _casting(foe: Dictionary, dt: float, at: Vector2, air: bool) -> Array:
	var cast: Dictionary = foe.cast
	cast.left -= dt
	if cast.left > 0.0:
		return []
	var out := []
	var struck := false
	if cast.type == "gelombang":  # cincin melebar: hanya bisa dilompati
		cast.radius += WAVE_SPEED * dt
		struck = not cast.hit and not air and absf(at.distance_to(cast.from) - cast.radius) < 0.6
		if cast.radius > WAVE_MAX:
			if int(cast.get("again", 0)) > 0:  # cincin kedua
				cast.again = int(cast.again) - 1
				cast.radius = 0.0
				cast.left = 0.5
				cast.hit = false
			else:
				foe.cast = {}
	else:
		struck = _in_cast(cast, at) and not (air and cast.type in ["terjang", "duri"])
		if cast.type == "terjang":
			foe.pos = cast.to
		out.append({"e": "impact", "type": cast.type, "spots": cast.get("spots", [foe.pos])})
		foe.cast = {}
		if cast.type == "terjang" and not cast.get("again", []).is_empty():
			foe.cast = {"type": "terjang", "left": CAST_TIME.terjang * RAGE_HASTE, "from": cast.to, "to": cast.again[0], "radius": 0.0, "hit": false}
	if struck:
		cast.hit = true
		var hit := _hurt_player(3 if "keras" in s.mods else 2)
		if not hit.is_empty():
			out.append(hit)
	return out


# Jari-jari benda padat: tidak bisa ditembus pemain maupun musuh.
static func solid_radius(o: Dictionary) -> float:
	return 1.15 + float(o.get("size", 1)) * 0.15


# Geser keluar dari pohon/batu, menyamping ke arah tujuan supaya tidak tersangkut.
func _avoid(pos: Vector2, goal: Vector2) -> Vector2:
	for solid in s.trees + s.ores:
		var r := solid_radius(solid)
		var d: float = pos.distance_to(solid.pos)
		if d < r and d > 0.001:
			var out: Vector2 = (pos - solid.pos) / d
			var side := out.orthogonal()
			if side.dot(goal - pos) < 0.0:
				side = -side
			pos = solid.pos + (out * r + side * 0.12).normalized() * r
	return pos


func _shoot(from: Vector2, dir: Vector2, kind := "") -> void:
	s.shots.append({"id": _id(), "pos": from, "vel": dir * (10.5 if kind == "kera" else 7.5), "life": 3.0, "kind": kind})
	if s.sync and not s.puppet:
		outbox.append({"k": "shoot", "from": from, "dir": dir, "kind": kind})


# Kosong bila pemain sedang kebal.
func _hurt_player(amount: int) -> Dictionary:
	if s.safe > 0.0 or s.shield > 0.0 or s.down > 0.0 or s.away:
		return {}
	s.safe = 1.2
	if s.perk == "perisai" and s.guard <= 0.0:
		s.guard = Data.GUARD_WAIT
		return {"e": "block"}
	s.combo = 0
	s.streak = 0
	s.taken += 1
	s.hearts -= amount
	if s.has("spar"):
		s.spar.hits += 1
	if s.mode == "ajar" or s.has("spar"):
		s.hearts = maxi(s.hearts, 1)
	return {"e": "hurt", "dmg": amount}


func _foe_spot(player: Vector2, gen := spawn_rng) -> Vector2:
	if s.shared:  # lomba mabar: tempat muncul dari benih bersama (selalu 2 undian), bukan relatif ke pemain, jadi sama di semua HP
		var drawn := _random_spot(1.5, gen)
		if drawn.distance_to(player) < 7.0:  # jangan muncul di atas kepala pemain
			drawn = player + ((drawn - player).normalized() if drawn != player else Vector2.RIGHT) * 7.0
		return fit(drawn, 0.5)
	var spot := Vector2.ZERO
	for attempt in 30:
		spot = player + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 12.0)
		if fit(spot, 0.0) == spot:
			break
	return fit(spot, 0.5)


func _use_item(type: String, at := Vector2.INF) -> Array:
	var out := [{"e": "item", "type": type}]
	match type:
		"kapak": s.golden = 8.0
		"sepatu": s.boots = 8.0
		"jam": s.time += 10.0
		"hati": s.hearts = mini(s.hearts + 1, s.max_hearts)
		"magnet": s.magnet = 8.0
		"perisai": s.shield = 8.0
		"beku":
			s.frozen = 5.0
			if s.puppet:
				outbox.append({"k": "freeze"})
			for foe in s.enemies.duplicate():
				if float(foe.get("burn", 0.0)) > 0.0:
					out.append_array(_element(foe, "beku"))
		"ganda": s.double = 10.0
		"bom":
			s.shots.clear()
			for foe in s.enemies.duplicate():
				out.append_array(_fire_hit(foe, 6.0, foe.pos + Vector2.RIGHT, false))
			for ore in s.ores.duplicate():  # bom juga memecahkan Pintu Retak di dekatnya
				if ore.type == "retak" and ore.pos.distance_to(at) < 8.0:
					out.append(_break(ore, at))
	return out


# ---------- Mode LIVE: efek dari penonton ----------
# Hanya sesi dengan s.live (diputuskan main saat ronde mulai). Efek tetap, tanpa undian; angka dijepit.
const LIVE_FX := ["jurus_10", "nyawa", "senjata_emas", "bom_perisai", "demam_rimba", "musuh_elit", "magnet", "perisai", "kera_penjarah", "jam_beku"]
const LIVE_MODES := ["bertahan", "api", "buru"]
const LIVE_FOES_MAX := 3  # MUSUH LIVE yang hidup bersamaan
const LIVE_FOES_ALL := 15  # total MUSUH: lebih dari ini efek MUSUH menunggu


func _live(a: Dictionary) -> Array:
	var fx := str(a.get("fx", ""))
	if not s.live or not s.mode in LIVE_MODES or int(s.coop) > 1 or s.puppet or not fx in LIVE_FX:
		return []
	if s.down > 0.0:
		return [{"e": "live_wait", "fx": fx}]
	var at: Vector2 = a.get("at", Vector2.ZERO)
	var user := str(a.get("user", "")).left(20)
	var dur := clampf(float(a.get("dur", 8.0)), 1.0, 15.0)
	if fx in ["musuh_elit", "kera_penjarah"]:
		if s.enemies.filter(func(f): return f.get("live", false)).size() >= LIVE_FOES_MAX or s.enemies.size() >= LIVE_FOES_ALL:
			return [{"e": "live_wait", "fx": fx}]
		var foe := spawn_foe("pendekar" if fx == "musuh_elit" else "kera", fit(at + Vector2.from_angle(s.live_n * 2.4) * 9.0, 0.5))
		foe.live = true
		foe.nick = user
		if fx == "musuh_elit":
			_make_elite(foe)
			foe.live_elite = true
		s.live_n += 1
		return [{"e": "live", "fx": fx, "user": user}, {"e": "spawn", "id": foe.id}]
	var out := [{"e": "live", "fx": fx, "user": user}]
	match fx:
		"jurus_10":
			s.rage = minf(s.rage + RAGE * 0.1, RAGE)
		"nyawa":
			if s.mode == "api" and s.has("fire"):
				s.fire.hp = minf(s.fire.hp + 5.0, 100.0)
			else:
				s.hearts = mini(s.hearts + 1, s.max_hearts)
		"senjata_emas":
			s.golden = maxf(s.golden, dur)
			out.append({"e": "item", "type": "kapak"})
		"bom_perisai":
			out.append_array(_use_item("bom", at))
			out.append_array(_use_item("perisai", at))
		"demam_rimba":
			out.append_array(_start_fever())
			s.fever = maxf(s.fever, dur)
			s.rage = RAGE
		"magnet", "perisai":
			out.append_array(_use_item(fx, at))
		"jam_beku":
			out.append_array(_use_item("beku", at))
	s.live_n += 1
	return out


func _sabotage(kind: String, at: Vector2) -> Array:
	match kind:
		"musuh":
			for i in 2:
				spawn_foe("kroco", fit((at + Vector2.from_angle(boss_rng.randf() * TAU) * 3.0), 0.0))
		"kabut":
			s.fog = 4.0
		"beku":
			s.stuck = 4.0
		_:
			return []
	return [{"e": "sabotage", "kind": kind}]


# Tiap 90 detik di Cari Sumber Daya dan Bertahan: pohon emas, kristal meteor, atau pedagang.
func _events(dt: float, at: Vector2) -> Array:
	var out := []
	for list in [s.trees, s.ores]:
		for o in list.duplicate():
			if o.has("until") and s.elapsed > o.until:
				list.erase(o)
				out.append({"e": "gone", "pos": o.pos})
	if not s.trader.is_empty():
		s.trader.left -= dt
		var d: float = at.distance_to(s.trader.pos)
		if s.trader.left <= 0.0:
			s.trader = {}
		elif d < 2.0 and not s.trader.met:
			s.trader.met = true
			out.append({"e": "trader", "roll": s.trader.roll})
		elif d > 3.5:
			s.trader.met = false
	s.event_wait -= dt
	if s.event_wait > 0.0:
		return out
	s.event_wait = EVENT_EVERY
	var kind: String = ["pohon", "meteor", "pedagang"][rng.randi() % 3]
	if kind == "meteor" and s.pick < 1:
		kind = "pohon"
	match kind:
		"pohon":
			s.trees.append({"id": _id(), "pos": _free_spot(at), "size": 2, "hp": 5.0, "max": 5.0, "rare": true, "kind": 0, "until": s.elapsed + 15.0})
		"meteor":
			_spawn_ore(at, "kristal")
			s.ores[-1].until = s.elapsed + 15.0
		"pedagang":
			s.trader = {"id": _id(), "pos": _random_spot(4.0), "left": 25.0, "roll": rng.randi() % 1000, "met": false}
	out.append({"e": "event", "kind": kind})
	return out


func _tick(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	if s.mode == "desa":  # tidak ada yang berjalan di desa
		s.elapsed += dt
		return out
	if s.down > 0.0 and s.has("hunt") and s.hunt.boss and not s.enemies.any(func(f): return f.kind == "bos"):
		s.down = 0.0  # teman menumbangkan bos: ikut menang
		s.hearts = 1
	if s.down > 0.0:  # pingsan di co-op: menunggu dibangunkan
		s.down -= dt
		if s.down > 0.0:
			return []
		s.over = true
		return [{"e": "over", "stars": 0, "fainted": true}]
	for k in ["combo_left", "dash", "golden", "boots", "safe", "magnet", "shield", "frozen", "double", "stuck", "fog", "guard", "bite", "swing_left"]:
		s[k] = maf(s[k] - dt)
	if s.combo_left <= 0.0:
		s.combo = 0
	if s.fever > 0.0:
		s.fever = maf(s.fever - dt)
	elif s.combo >= COMBO_MAX:
		s.hold += dt
		if s.hold >= 4.0:
			out.append_array(_start_fever())
	else:
		s.hold = 0.0
	if s.regen > 0.0:
		s.regen_wait += dt
		if s.regen_wait >= s.regen:
			s.regen_wait = 0.0
			if s.hearts > 0 and s.hearts < s.max_hearts:
				s.hearts += 1
				out.append({"e": "regen"})
	if s.mode in ["jelajah", "bertahan"]:
		out.append_array(_events(dt, at))
	if s.mode == "jelajah":
		out.append_array(_courier(dt, at))
	if s.pet == "serigala" and s.bite <= 0.0:
		out.append_array(_bite(at))

	s.item_wait -= dt
	if s.item_wait <= 0.0:
		s.item_wait = 7.0
		if s.items.size() < 2:
			var kinds: Array = Data.ITEMS.keys()
			if s.mode != "babak":
				kinds.erase("jam")
			s.items.append({"id": _id(), "type": kinds[rng.randi() % kinds.size()], "pos": _free_spot(at)})
	for item in s.items.duplicate():
		if at.distance_to(item.pos) <= PICK:
			s.items.erase(item)
			out.append_array(_use_item(item.type, at))

	for coin in s.coins.duplicate():
		var d: float = at.distance_to(coin.pos)
		if (s.magnet > 0.0 and d < 10.0) or d < maxf(s.magnet_reach, 4.0 if s.pet == "tupai" else 0.0):
			coin.pos = coin.pos.move_toward(at, 14.0 * dt)
			d = at.distance_to(coin.pos)
		if d <= PICK:
			s.coins.erase(coin)
			var got := int(ceil(coin.value * s.coin_mult * (2.0 if s.double > 0.0 else 1.0)))
			s.bag.coins += got
			out.append({"e": "coin", "value": got})

	s.chest_wait -= dt
	if s.chest_wait <= 0.0:
		s.chest_wait = 22.0
		if not s.ores.any(func(o): return o.type == "peti") and (s.mode != "jelajah" or s.chests > 0):
			s.chests -= 1
			_spawn_ore(at, "peti")
			out.append({"e": "chest"})

	for shot in s.shots.duplicate():
		shot.pos += shot.vel * dt
		shot.life -= dt
		if shot.pos.distance_to(at) < 0.8 and not air:
			s.shots.erase(shot)
			var hit := _hurt_player(1)
			if not hit.is_empty():
				out.append(hit)
				if shot.get("kind", "") == "kera" and hit.e == "hurt" and s.bag.coins > 0 and rng.randf() < 0.5:  # Curi Tas
					var loot: int = mini(3, s.bag.coins)
					s.bag.coins -= loot
					_drop_coins(at, 1, loot)
					out.append({"e": "steal", "pos": at, "amount": loot})
		elif shot.life <= 0.0:
			s.shots.erase(shot)

	if s.level >= LOG_FROM or (s.mode == "bertahan" and s.elapsed > 30.0):
		s.log_wait -= dt
		if s.log_wait <= 0.0:
			s.log_wait = maf(6.0 - 0.3 * maf(s.level - LOG_FROM) - 2.0) + 2.0
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			# mengarah ke posisi pemain saat diluncurkan
			s.logs.append({"id": _id(), "pos": Vector2(-side * ARENA, at.y), "vel": Vector2(side * (7.0 + minf(s.level, 12) * 0.4), 0)})
			out.append({"e": "log"})
	for log_ in s.logs.duplicate():
		log_.pos += log_.vel * dt
		if absf(log_.pos.x) > ARENA + 2.0:
			s.logs.erase(log_)
		elif not air and s.safe <= 0.0 and s.shield <= 0.0 and absf(log_.pos.x - at.x) < 0.9 and absf(log_.pos.y - at.y) < 1.8:
			s.safe = 2.0
			s.combo = 0
			if s.mode == "bertahan":
				s.hearts -= 1
			else:
				s.time = maf(s.time - 5.0)
			out.append({"e": "hit"})

	var haste: float = 1.3 if s.has("kilat") and s.kilat.kind == 1 else 1.0
	out.append_array(_foes(dt * haste, at, air))
	out.append_array(_extras(dt, at, air))

	if s.has("puzzle"):
		s.puzzle.show = maf(s.puzzle.show - dt)
	if s.has("portals"):
		if s.mode == "gua":
			out.append_array(_traps(s.gua.traps, dt, at, air))
			_refresh_room()
		if s.mode == "ekspedisi":
			_refresh_gates()
			out.append_array(_camp_npc(at))
		for gate in s.portals:
			if gate.open and at.distance_to(gate.pos) < 1.6:
				if gate.get("cost", 0) > 0:
					s.bag.wood -= gate.cost  # kayu dipakai untuk jembatan
				out.append({"e": "portal", "to": gate.id})
				break

	s.elapsed += dt
	if s.mode == "ajar":
		out.append_array(_tutor(at))
		return out
	if s.mode in ["babak", "latih", "kilat"]:
		s.time = maf(s.time - dt)
	if s.mode == "buru" and s.hunt.boss and not s.enemies.any(func(f): return f.kind == "bos"):
		s.hunt.won = true
	if s.mode == "raya":
		s.time = maf(s.time - dt)
		out.append_array(_raya(dt, at, air))
	var won: bool = (s.mode == "buru" and s.hunt.won and s.hearts > 0) or (s.cleared and s.hearts > 0) or (s.mode == "raya" and s.raya.won and s.hearts > 0) \
		or (s.has("rush") and s.rush.won and s.hearts > 0) or (s.has("kilat") and s.time <= 0.0 and s.hearts > 0)
	if s.coop > 1 and s.hearts <= 0 and not won:
		s.hearts = 0
		s.down = Data.DOWN_TIME
		out.append({"e": "down"})
		return out
	if won or s.time <= 0.0 or s.hearts <= 0 or (s.has("fire") and s.fire.hp <= 0.0):
		s.over = true
		var fainted: bool = s.hearts <= 0
		var stars := 0
		if won:
			stars = 3 if s.hearts >= s.max_hearts * 0.8 else (2 if s.hearts >= s.max_hearts * 0.4 else 1)
		elif not fainted and s.mode == "babak":
			stars = stars_for(s.felled, s.score, s.level)
		out.append({"e": "over", "stars": stars, "fainted": fainted})
	return out


func move_speed() -> float:
	var full: bool = s.perk == "beban" and bag_room() <= 0
	return s.speed * (1.5 if s.boots > 0.0 else 1.0) * (1.15 if full else 1.0) * (1.15 if s.fever > 0.0 else 1.0)


# Kurir Burung: datang tiap 2 menit, tas yang dibawanya pulang masuk gudang.
func _courier(dt: float, at: Vector2) -> Array:
	if not s.bird.is_empty():
		s.bird.left -= dt
		if s.bird.left <= 0.0:
			s.bird = {}
		elif at.distance_to(s.bird.pos) < 1.8 and s.bag.wood + s.bag.coal + s.bag.gold + s.bag.kristal > 0:
			s.bird = {}
			return [{"e": "courier"}]
		return []
	s.bird_wait -= dt
	if s.bird_wait > 0.0:
		return []
	s.bird_wait = Data.COURIER_WAIT
	s.bird = {"pos": fit((at + Vector2.from_angle(rng.randf() * TAU) * 6.0), 1.0), "left": Data.COURIER_STAY}
	return [{"e": "bird"}]


# Serigala menggigit musuh terdekat yang ada dalam jangkauan pemain (yang dilingkari merah).
func _bite(at: Vector2) -> Array:
	var target := {}
	for foe in s.enemies:
		var d: float = at.distance_to(foe.pos)
		if d <= s.reach and not foe.has("dummy") and foe.wake <= 0.0 and (target.is_empty() or d < at.distance_to(target.pos)):
			target = foe
	if target.is_empty():
		return []
	s.bite = Data.BITE_WAIT
	if target.hp <= 1.0 or target.kind == "bos":
		return [{"e": "bite", "pos": target.pos}, _hurt_foe(target, 1.0, at)]
	target.hp -= 1.0  # tanpa mendorong atau membatalkan aba-aba
	return [{"e": "bite", "pos": target.pos}, {"e": "foe_hit", "id": target.id, "pos": target.pos, "dmg": 1.0}]


# ---------- tutorial: tebang, serang, hindar sempurna, jurus ----------

func _tutor(at: Vector2) -> Array:
	match int(s.step):
		0:
			if s.felled >= 2:
				return _tutor_step(1, at)
		1:
			if s.enemies.is_empty():
				return _tutor_step(2, at)
		3:
			if s.enemies.is_empty():
				s.over = true
				return [{"e": "over", "stars": 0, "fainted": false}]
			s.rage = RAGE  # kalau jurus meleset, boleh coba lagi
	return []


func _tutor_step(n: int, at := Vector2.ZERO) -> Array:
	s.step = n
	match n:
		1:
			for x in [-3.0, 3.0]:
				spawn_foe("kroco", fit((at + Vector2(x, -4.0)), 0.0))
		2:
			var boss := spawn_foe("bos", fit((at + Vector2(0, -6.0)), 0.0))
			boss.hp = 6.0
			boss.max = 6.0
		3:
			s.rage = RAGE
			for foe in s.enemies:
				foe.hp = 1.0
				foe.stun = INF
				foe.windup = 0.0
	return [{"e": "step", "n": n}]


static func maf(v: float) -> float:
	return maxf(v, 0.0)


func _id() -> int:
	s.next_id += 1
	return s.next_id


func _spawn_tree(player: Vector2) -> void:
	var size := rng.randi() % 3  # kecil, sedang, besar
	var rare := rng.randf() < 0.08
	s.trees.append({"id": _id(), "pos": _free_spot(player), "size": size, "hp": float(size + 2), "max": float(size + 2), "rare": rare,
		"kind": rng.randi() % 5})


func _spawn_ore(player: Vector2, type: String) -> void:
	var hp: float = Data.ORES[type].hp
	s.ores.append({"id": _id(), "type": type, "pos": _free_spot(player), "hp": hp, "max": hp})


# Menjepit titik ke dalam arena (bulat bila half.x == half.y, selain itu persegi panjang), `pad` = jarak dari tepi.
static func clamp_in(half: Vector2, p: Vector2, pad := 0.0) -> Vector2:
	if half.x == half.y:
		return p.limit_length(half.x - pad)
	return Vector2(clampf(p.x, -half.x + pad, half.x - pad), clampf(p.y, -half.y + pad, half.y - pad))


func fit(p: Vector2, pad := 0.0) -> Vector2:
	return clamp_in(s.half, p, pad)


# Titik acak di dalam arena, sedikit dari tepi.
func _random_spot(pad: float, gen := rng) -> Vector2:
	var h: Vector2 = s.half
	if h.x == h.y:
		return Vector2.from_angle(gen.randf() * TAU) * sqrt(gen.randf()) * (h.x - pad)
	return Vector2(gen.randf_range(-h.x + pad, h.x - pad), gen.randf_range(-h.y + pad, h.y - pad))


# Titik acak di arena yang tidak menimpa pohon/batu lain dan tidak muncul tepat di pemain.
func _free_spot(player: Vector2) -> Vector2:
	var spot := Vector2.ZERO
	for attempt in 60:
		spot = _random_spot(1.0)
		if spot.distance_to(player) < 4.0 or (s.has("fire") and spot.length() < 9.0):
			continue
		if s.has("portals") and ((s.has("puzzle") and spot.length() < 9.0) or s.portals.any(func(x): return x.pos.distance_to(spot) < 5.0)
				or s.get("camp", {}).get("pos", Vector2.INF).distance_to(spot) < 4.0 or s.get("npc", {}).get("pos", Vector2.INF).distance_to(spot) < 4.0):
			continue
		if s.trees.all(func(t): return t.pos.distance_to(spot) > 3.0) and s.ores.all(func(o): return o.pos.distance_to(spot) > 3.0):
			break
	return spot
