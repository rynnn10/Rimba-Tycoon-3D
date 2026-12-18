extends SceneTree
# Update terakhir: Jumat, 18/12/2026 21:40 WIB
# Simulasi ekonomi: bot memainkan game.gd tanpa tampilan, lalu hasilnya dibandingkan dengan harga.
#   godot --headless --path . --script alat/simulasi.gd
# ponytail: bot sederhana (dekati sasaran terdekat, pukul, kadang menghindar). Angkanya perkiraan kasar,
# bukan pengganti uji pemain sungguhan. Ekspedisi dan Gua Rahasia tidak disimulasikan.

const RUNS := 6
var Game = load("res://game.gd")
var Meta = load("res://meta.gd")
var Data = load("res://data.gd")

# [nama, peluang menghindar saat akan kena, profil]
var PLAYERS := [
	["pemula", 0.2, {}],
	["biasa", 0.55, {"up": {"axe": 2, "hearts": 1, "speed": 1}}],
	["mahir", 0.9, {"up": {"axe": 5, "hearts": 3, "speed": 3}}],
]


func _initialize() -> void:
	for who in PLAYERS:
		for job in [["babak", 1, 60.0], ["babak", 5, 60.0], ["buru", 0, 240.0], ["buru", 3, 240.0], ["jelajah", 0, 180.0], ["bertahan", 1, 300.0], ["raya", 0, 180.0]]:
			var sum := {"coins": 0.0, "wood": 0.0, "coal": 0.0, "xp": 0.0, "win": 0, "time": 0.0, "part": 0.0}
			for n in RUNS:
				var r := play(job[0], job[1], job[2], who, n + 1)
				for k in sum:
					sum[k] += r[k]
			print("%-6s %-8s %d | koin %4.0f  kayu %4.0f  bara %3.0f  exp %4.0f  menang %d/%d  lama %3.0f dtk  bos %3.0f%%" % [who[0], job[0], job[1],
				sum.coins / RUNS, sum.wood / RUNS, sum.coal / RUNS, sum.xp / RUNS, sum.win, RUNS, sum.time / RUNS, 100.0 * sum.part / RUNS])
	prices()
	quit()


func play(mode: String, level: int, limit: float, who: Array, seed_value: int) -> Dictionary:
	var g = Game.new()
	var p: Dictionary = Meta.load_from(who[2])
	g.setup(level, seed_value, p, mode)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 7919
	var at := Vector2.ZERO
	var wait := 0.0
	var stars := 0
	var t := 0.0
	var dt := 0.1
	while t < limit and not g.s.over:
		t += dt
		wait -= dt
		var goal := _target(g.s, at)
		if not goal.is_empty():
			var to: Vector2 = goal[1].pos - at
			if to.length() > 1.4:
				at += to.normalized() * g.move_speed() * dt
			elif wait <= 0.0:
				g.apply({"t": goal[0], "id": goal[1].get("id", 0), "at": at})
				wait = g.s.wait
		if g.s.rage >= Game.RAGE:
			g.apply({"t": "skill", "at": at})
		if g.s.dash <= 0.0 and g.s.enemies.any(func(f): return g._about_to_hit(f, at)) and dice.randf() < who[1] * 0.35:
			g.apply({"t": "dash", "at": at})
		for e in g.apply({"t": "tick", "dt": dt, "at": at}):
			if e.e == "over":
				stars = e.stars
	var won: bool = stars > 0 and mode != "jelajah"
	var before: int = p.coins
	var xp_before: int = int(p.get("xp", 0))
	var part := 0.0
	if mode == "raya":
		var boss: Array = g.s.enemies.filter(func(f): return f.kind == "bos")
		part = 1.0 if g.s.raya.won else (1.0 - boss[0].hp / boss[0].max if not boss.is_empty() else 0.0)
		Meta.raya_reward(p, part, "x", g.s.theme)
	Meta.bank(p, g.s, stars, "x")
	if mode == "buru" and won:
		p.coins += 100 + 40 * level
	return {"coins": p.coins - before, "wood": g.s.bag.wood, "coal": g.s.bag.coal, "xp": int(p.get("xp", 0)) - xp_before,
		"win": int(won), "time": t, "part": part}


# Sasaran terdekat: musuh yang dekat lebih dulu, lalu barang, lalu pohon / tambang.
func _target(s: Dictionary, at: Vector2) -> Array:
	var best: Array = []
	var near := INF
	for group in [["attack", s.enemies, 1.0], ["chop", s.trees, 1.6], ["mine", s.ores, 2.0]]:
		for thing in group[1]:
			var d: float = at.distance_to(thing.pos) * group[2]
			if s.mode in ["buru", "raya"] and group[0] != "attack" and not s.enemies.is_empty():
				continue
			if d < near:
				near = d
				best = [group[0], thing]
	return best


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
