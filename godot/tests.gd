# Update terakhir: Rabu, 16/12/2026 16:00 WIB
# godot --headless --path . --script tests.gd
extends SceneTree

var fail := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fail += 1
		print("GAGAL ", what)


func new_game(level := 1) -> Game:
	var g := Game.new()
	g.setup(level, 7)
	return g


func fell(g: Game) -> Array:
	var tree: Dictionary = g.s.trees[0]
	var out := []
	for i in tree.max:
		out = g.apply({"t": "chop", "id": tree.id, "at": tree.pos})
		if not out.is_empty() and out[0].e == "fall":
			break
	return out


func _init() -> void:
	var up = load("res://update.gd")
	var rel := func(v: String): return {"tag_name": "v" + v, "body": "a%s => b; c" % v,
		"assets": [{"name": "x.apk", "size": 1, "browser_download_url": "https://github.com/%s/releases/download/v%s/x.apk" % [up.REPO, v]}]}
	var u: Dictionary = up.pick([rel.call("3.2.0"), rel.call("3.1.0"), rel.call("3.0.0")], "3.0.0")
	check(u.version == "3.2.0" and "Versi 3.1.0" in u.notes and not "Versi 3.0.0" in u.notes, "update gabungan")
	check(up.pick([rel.call("3.0.0")], "3.0.0").is_empty() and up.pick({"message": "limit"}, "1.0.0").is_empty(), "tanpa update")

	var g := new_game()
	check(g.s.trees.size() == Game.TREES, "jumlah pohon")
	var tree: Dictionary = g.s.trees[0]
	check(g.apply({"t": "chop", "id": tree.id, "at": tree.pos + Vector2(10, 0)}).is_empty() and tree.hp == tree.max, "terlalu jauh ditolak")
	check(g.apply({"t": "chop", "id": -1, "at": Vector2.ZERO}).is_empty() and g.apply({"t": "x"}).is_empty(), "aksi tidak sah")

	var first := fell(g)
	check(first[0].e == "fall" and g.s.felled == 1 and g.s.score == first[0].points and g.s.combo == 1, "tumbang")
	check(g.s.trees.size() == Game.TREES, "pohon tumbuh lagi")
	fell(g)
	check(g.s.combo == 2, "combo naik")
	g.apply({"t": "tick", "dt": 2.5, "at": Vector2(99, 99)})
	fell(g)
	check(g.s.combo == 1, "combo reset")

	g.s.items = [{"id": 999, "type": "kapak", "pos": Vector2(50, 50)}]
	g.apply({"t": "tick", "dt": 0.1, "at": Vector2(50, 50)})
	check(g.s.golden > 7.0 and g.s.items.is_empty(), "ambil kapak emas")
	var big: Dictionary = g.s.trees[0]
	check(g.apply({"t": "chop", "id": big.id, "at": big.pos})[0].e == "fall", "kapak emas sekali tebang")
	g.s.items = [{"id": 998, "type": "jam", "pos": Vector2(50, 50)}]
	var before: float = g.s.time
	g.apply({"t": "tick", "dt": 0.1, "at": Vector2(50, 50)})
	check(g.s.time > before + 9.0, "jam +10")

	var h := new_game(3)
	h.s.logs = [{"id": 1, "pos": Vector2.ZERO, "vel": Vector2.ZERO}]
	h.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO, "air": true})
	check(h.s.time > 59.0, "lompat menghindari batang")
	h.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(h.s.time < 55.0 and h.s.safe > 0.0, "kena batang -5 detik")

	var e := new_game()
	var last := e.apply({"t": "tick", "dt": 100.0, "at": Vector2(99, 99)})
	check(e.s.over and last.back().e == "over" and last.back().stars == 0, "waktu habis")
	check(e.apply({"t": "tick", "dt": 1.0, "at": Vector2.ZERO}).is_empty(), "sesudah selesai diam")
	check(Game.stars_for(5, 9999, 1) == 0 and Game.stars_for(6, 100, 1) == 1 and Game.stars_for(6, 540, 1) == 2 and Game.stars_for(6, 900, 1) == 3, "bintang")

	var f := new_game()
	var foe := f.spawn_foe("kroco", Vector2(1, 0))
	foe.wake = 0.0
	var ev := f.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(ev.any(func(x): return x.e == "windup") and f.s.hearts == Game.HEARTS, "aba-aba dulu")
	f.apply({"t": "tick", "dt": 1.0, "at": Vector2.ZERO, "air": true})
	check(f.s.hearts == Game.HEARTS, "lompat menghindari pukulan")
	foe.cool = 0.0
	f.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	f.apply({"t": "tick", "dt": 1.0, "at": Vector2.ZERO})
	check(f.s.hearts == Game.HEARTS - 1, "kena pukul")
	foe.pos = Vector2(1, 0)
	check(f.apply({"t": "attack", "at": Vector2.ZERO})[0].e == "foe_hit" and foe.pos.x > 2.0, "pukulan mendorong")
	foe.pos = Vector2(1, 0)
	var dead := f.apply({"t": "attack", "at": Vector2.ZERO})
	check(dead[0].e == "kill" and f.s.kills == 1 and f.s.enemies.is_empty() and f.s.score == 20 and f.s.rage == 20.0, "musuh kalah")
	check(f.apply({"t": "skill", "at": Vector2.ZERO}).is_empty(), "jurus belum penuh")
	f.s.rage = Game.RAGE
	f.spawn_foe("pendekar", Vector2(3, 0))
	var felled: int = f.s.felled
	f.s.trees[0].pos = Vector2(0, 3)
	f.apply({"t": "skill", "at": Vector2.ZERO})
	check(f.s.enemies.is_empty() and f.s.felled > felled and f.s.rage == 0.0, "jurus")
	f.s.hearts = 0
	var end := f.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(f.s.over and end.back().stars == 0 and end.back().fainted, "nyawa habis")
	var boss := new_game(3)
	boss.apply({"t": "tick", "dt": 25.0, "at": Vector2.ZERO})
	boss.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(boss.s.enemies.any(func(x): return x.kind == "bos"), "bos muncul")

	print("GAGAL: ", fail)
	quit(1 if fail else 0)
