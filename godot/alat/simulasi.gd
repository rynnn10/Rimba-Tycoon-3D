extends SceneTree
# Update terakhir: Sabtu, 19/12/2026 01:30 WIB
# Simulasi keseimbangan: bot memainkan game.gd tanpa tampilan. Tidak membaca atau menulis simpanan pemain.
#   godot --headless --path . --script alat/simulasi.gd              (bot lama dan pintar, tabel markdown)
#   godot --headless --path . --script alat/simulasi.gd -- ekonomi   (hasil koin/bahan dan harga)
# ponytail: bot pintar pun hanya aturan sederhana tanpa mencari jalan; hasilnya perkiraan, bukan uji pemain.

const RUNS := 8
const DT := 0.1
var Game = load("res://game.gd")
var Meta = load("res://meta.gd")
var Data = load("res://data.gd")

var PROFILE := {"up": {"axe": 2, "hearts": 1, "speed": 1, "pickaxe": 2}}  # pemain "biasa", sama untuk kedua bot
var JOBS := [["babak", 1, 60.0], ["babak", 5, 60.0], ["buru", 0, 240.0], ["buru", 3, 240.0], ["jelajah", 0, 180.0],
	["bertahan", 1, 300.0], ["raya", 0, 180.0], ["ekspedisi", 0, 900.0], ["gua", 0, 600.0]]


func _initialize() -> void:
	var economy := "ekonomi" in OS.get_cmdline_user_args()
	if not economy:
		print("| Mode | Bot | Tingkat penyelesaian | Waktu | Nyawa tersisa | Objective gagal |")
		print("|---|---|---|---|---|---|")
	for job in JOBS:
		for smart in [false, true]:
			var sum := {"coins": 0.0, "wood": 0.0, "coal": 0.0, "xp": 0.0, "win": 0, "time": 0.0, "hearts": 0.0}
			var fails := {}
			for n in RUNS:
				var r := play(job[0], job[1], job[2], smart, n + 1)
				for k in sum:
					sum[k] += r[k]
				if r.why != "":
					fails[r.why] = fails.get(r.why, 0) + 1
			var title := "%s %d" % [job[0], job[1]]
			var bot := "pintar" if smart else "lama"
			var why := ", ".join(fails.keys().map(func(k): return "%s %d×" % [k, fails[k]]))
			if economy:
				print("%-12s %-6s | koin %4.0f  kayu %4.0f  bara %3.0f  exp %4.0f" % [title, bot, sum.coins / RUNS, sum.wood / RUNS, sum.coal / RUNS, sum.xp / RUNS])
			else:
				print("| %s | %s | %d/%d | %.0f dtk | %.1f | %s |" % [title, bot, sum.win, RUNS, sum.time / RUNS, sum.hearts / RUNS, why if why != "" else "-"])
	if economy:
		prices()
	quit()


func play(mode: String, level: int, limit: float, smart: bool, seed_value: int) -> Dictionary:
	var profile: Dictionary = Meta.load_from(PROFILE.duplicate(true))
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 7919
	var carry := {}
	var t := 0.0
	var total := {"coins": 0, "wood": 0, "coal": 0, "xp": 0}
	var stars := 0
	var fainted := false
	var g
	while true:
		g = Game.new()
		var look: Dictionary = profile.duplicate(true)
		look.merge(carry, true)
		g.setup(level, seed_value, look, mode)
		if carry.has("hearts"):
			g.s.hearts = carry.hearts
			g.s.rage = carry.rage
		var at := Vector2(0, g.s.half.y - 7.0 if mode in ["ekspedisi", "gua"] else 0.0)
		var bot := {"wait": 0.0, "air": 0.0}
		var portal = null
		while t < limit and not g.s.over and portal == null:
			t += DT
			bot.wait -= DT
			bot.air -= DT
			at = _smart(g, at, bot) if smart else _old(g, at, bot, dice)
			for e in g.apply({"t": "tick", "dt": DT, "at": at, "air": bot.air > 0.0}):
				if e.e == "over":
					stars = e.stars
					fainted = e.fainted
				elif e.e == "portal":
					portal = e.to
		var before: int = profile.coins
		var xp_before := int(profile.xp)
		Meta.bank(profile, g.s, stars, "x")
		total.coins += profile.coins - before
		total.xp += int(profile.xp) - xp_before
		total.wood += g.s.bag.wood
		total.coal += g.s.bag.coal
		if portal == null:
			break
		carry = {"from": g.s.zone, "zone": portal, "hearts": g.s.hearts, "rage": g.s.rage, "buff": g.s.buff} if mode == "ekspedisi" \
			else {"room": portal, "gua_seed": g.s.gua.seed, "gua_t": g.s.gua.t + g.s.elapsed, "hearts": g.s.hearts, "rage": g.s.rage}
	var won: bool = stars > 0
	if mode == "raya":
		won = g.s.raya.won
	elif mode in ["ekspedisi", "gua"]:
		won = g.s.cleared
	elif mode in ["jelajah", "bertahan"]:  # tidak ada kata menang: dihitung bila bertahan sampai batas uji
		won = not fainted and not g.s.over
	var why := ""
	if not won:
		if fainted or g.s.hearts <= 0:
			why = "pingsan"
		elif mode == "babak":
			why = "pohon %d/%d" % [g.s.felled, Game.target_for(g.s.level)]
		elif mode == "ekspedisi":
			why = "macet di zona %d" % (g.s.zone + 1)
		elif mode == "gua":
			why = "macet di ruang %s" % g.s.gua.type
		else:
			why = "waktu habis"
	total.merge({"win": int(won), "time": t, "hearts": maxi(g.s.hearts, 0), "why": why})
	return total


# Jalan mendekat; bila sudah dalam jangkauan, lakukan aksinya.
func _go(g, at: Vector2, bot: Dictionary, goal: Vector2, act := {}, near := 1.4) -> Vector2:
	if at.distance_to(goal) > near:
		return g.fit(at + (goal - at).normalized() * g.move_speed() * DT, 0.0)
	if not act.is_empty() and bot.wait <= 0.0:
		act.at = at
		g.apply(act)
		bot.wait = g.s.wait
	return at


# Bot lama: sasaran terdekat, pukul, kadang menghindar. Tidak kenal teka-teki, NPC, atau lompat.
func _old(g, at: Vector2, bot: Dictionary, dice: RandomNumberGenerator) -> Vector2:
	var s: Dictionary = g.s
	var best: Array = []
	var near := INF
	for group in [["attack", s.enemies, 1.0], ["chop", s.trees, 1.6], ["mine", s.ores, 2.0]]:
		if s.mode in ["buru", "raya"] and group[0] != "attack" and not s.enemies.is_empty():
			continue
		for thing in group[1]:
			var d: float = at.distance_to(thing.pos) * group[2]
			if d < near:
				near = d
				best = [group[0], thing]
	if not best.is_empty():
		at = _go(g, at, bot, best[1].pos, {"t": best[0], "id": best[1].get("id", 0)})
	elif s.has("portals"):
		for gate in s.portals:
			if gate.open and gate.get("fwd", true):
				at = _go(g, at, bot, gate.pos, {}, 0.5)
				break
	if s.rage >= Game.RAGE:
		g.apply({"t": "skill", "at": at})
	if s.dash <= 0.0 and s.enemies.any(func(f): return g._about_to_hit(f, at)) and dice.randf() < 0.2:
		g.apply({"t": "dash", "at": at})
	return at


# Arah menjauhi bahaya di lantai (ZERO = aman). Cincin gelombang dijawab dengan lompat.
func _danger(g, at: Vector2, bot: Dictionary) -> Vector2:
	for foe in g.s.enemies:
		var cast: Dictionary = foe.cast
		if cast.is_empty():
			continue
		if cast.type == "gelombang":
			if cast.left <= 0.0 and absf(at.distance_to(cast.from) - cast.radius) < 2.0:
				bot.air = 0.5
		elif g._in_cast(cast, at):
			var from: Vector2 = cast.from
			if cast.type == "terjang":
				from = Geometry2D.get_closest_point_to_segment(at, cast.from, cast.to)
			else:
				for spot in cast.get("spots", []):
					if spot.distance_to(at) < 2.5:
						from = spot
			return (at - from).normalized() if at.distance_to(from) > 0.1 else Vector2.RIGHT
	for shot in g.s.shots:  # peluru yang mengarah ke saya: geser menyamping
		var gap: Vector2 = at - shot.pos
		if gap.length() < 3.5 and gap.normalized().dot(shot.vel.normalized()) > 0.85:
			return shot.vel.normalized().orthogonal()
	if g.s.has("gua"):
		for trap in g.s.gua.traps:  # duri lantai yang segera muncul
			if trap.t < 0.5 and trap.pos.distance_to(at) < 1.9:
				return (at - trap.pos).normalized() if at.distance_to(trap.pos) > 0.1 else Vector2.DOWN
	return Vector2.ZERO


# Benda teka-teki yang harus dipukul sekarang ({} = tidak ada / tunggu).
func _puzzle_move(puzzle: Dictionary) -> Dictionary:
	match puzzle.type:
		"urutan":
			return {} if puzzle.show > 0.0 else puzzle.objects[int(puzzle.seq[puzzle.step])]
		"angka":
			var left: Array = puzzle.objects.filter(func(o): return not o.on)
			left.sort_custom(func(a, b): return a.v < b.v)
			return left[0] if not left.is_empty() else {}
		"tuas":  # coba semua gabungan pukulan (2^5), pukul salah satu yang termasuk jawabannya
			for mask in range(1, 32):
				var state: Array = puzzle.objects.map(func(o): return o.on)
				for i in 5:
					if mask & (1 << i):
						for k in [i, (i + 1) % 5, (i + 4) % 5]:
							state[k] = not state[k]
				if state.all(func(x): return x):
					for i in 5:
						if mask & (1 << i):
							return puzzle.objects[i]
	return {}


func _closest(list: Array, at: Vector2) -> Dictionary:
	var best := {}
	for thing in list:
		if best.is_empty() or at.distance_squared_to(thing.pos) < at.distance_squared_to(best.pos):
			best = thing
	return best


func _smart(g, at: Vector2, bot: Dictionary) -> Vector2:
	var s: Dictionary = g.s
	if s.dash <= 0.0 and s.enemies.any(func(f): return g._about_to_hit(f, at)):
		g.apply({"t": "dash", "at": at})
	if s.rage >= Game.RAGE and s.enemies.any(func(f): return f.pos.distance_to(at) < 5.0):
		g.apply({"t": "skill", "at": at})
	var away := _danger(g, at, bot)
	if away != Vector2.ZERO:
		return g.fit(at + away * g.move_speed() * DT, 0.0)
	var foe := _closest(s.enemies, at)
	var reach: float = 3.0 if s.mode == "babak" else 7.0
	if not foe.is_empty() and (s.mode in ["buru", "raya", "bertahan", "gua"] or foe.pos.distance_to(at) < reach):
		return _go(g, at, bot, foe.pos, {"t": "attack"})
	var tree := _closest(s.trees, at)
	if s.mode == "babak" and not tree.is_empty():  # objective: tumbangkan pohon
		return _go(g, at, bot, tree.pos, {"t": "chop", "id": tree.id})
	if s.has("puzzle") and not s.puzzle.solved:
		if s.puzzle.type == "kunci":
			return at if tree.is_empty() else _go(g, at, bot, tree.pos, {"t": "chop", "id": tree.id})
		var thing := _puzzle_move(s.puzzle)
		return at if thing.is_empty() else _go(g, at, bot, thing.pos, {"t": "use", "id": thing.id})
	if s.mode == "ekspedisi" and Data.EXPEDITIONS[s.exp].zones[s.zone].type in ["gerbang", "bos"] and not foe.is_empty():
		return _go(g, at, bot, foe.pos, {"t": "attack"})  # kuota penjaga / bos
	var npc: Dictionary = s.get("npc", {})
	if not npc.is_empty() and npc.state == 0:
		return _go(g, at, bot, npc.pos, {"t": "talk"})
	var camp: Dictionary = s.get("camp", {})
	if not camp.is_empty() and not camp.used and s.hearts < s.max_hearts:
		return _go(g, at, bot, camp.pos, {}, 1.0)
	if s.has("portals"):
		for gate in s.portals:
			if gate.open and gate.get("fwd", true) and s.bag.wood >= gate.get("cost", 0):
				return _go(g, at, bot, gate.pos, {}, 0.5)
	# mengumpulkan: peti / batu / kristal, lalu pohon
	var ore := _closest(s.ores.filter(func(o): return o.type == "peti" or (o.type != "retak" and s.pick >= 1 and g.bag_room() > 0)), at)
	if not ore.is_empty() and (tree.is_empty() or at.distance_to(ore.pos) < at.distance_to(tree.pos) + 6.0):
		return _go(g, at, bot, ore.pos, {"t": "mine", "id": ore.id})
	if not tree.is_empty():
		return _go(g, at, bot, tree.pos, {"t": "chop", "id": tree.id})
	if not foe.is_empty():
		return _go(g, at, bot, foe.pos, {"t": "attack"})
	return at


func prices() -> void:
	var chars: Array = Data.CHARS.map(func(c): return int(c.get("price", 0))).filter(func(v): return v > 0)
	var weapons: Array = Data.WEAPONS.map(func(w): return int(w.get("price", 0))).filter(func(v): return v > 0)
	print("HARGA karakter %d..%d (total %d), senjata %d..%d (total %d)" % [chars.min(), chars.max(), _sum(chars), weapons.min(), weapons.max(), _sum(weapons)])
	for key in Data.CAMP:
		var c: Dictionary = Data.CAMP[key]
		if c.has("cost"):
			print("MARKAS %s: dasar %s, sampai level %d" % [key, c.cost, c.max])


func _sum(list: Array) -> int:
	var total := 0
	for v in list:
		total += v
	return total
