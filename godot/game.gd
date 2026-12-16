# Update terakhir: Rabu, 16/12/2026 16:00 WIB
# Aturan "Rimba Rush": seluruh keadaan satu Dictionary `s`, semua perubahan lewat apply(). Tanpa node.
class_name Game
extends RefCounted

const TIME := 60.0
const TREES := 22
const ARENA := 22.0  # jari-jari arena
const REACH := 2.6  # jarak tebang
const PICK := 1.4  # jarak ambil power-up
const COMBO_WINDOW := 2.0
const COMBO_MAX := 5
const LOG_FROM := 3  # babak mulai ada batang menggelinding
const ITEMS := ["kapak", "sepatu", "jam", "hati"]
const HEARTS := 5
const RAGE := 100.0  # penuh = JURUS bisa dipakai
const SKILL_REACH := 5.5
const WINDUP := 0.6  # aba-aba sebelum pukulan musuh kena
const FOES := {
	"kroco": {"hp": 2, "speed": 2.4, "points": 20},
	"pencuri": {"hp": 2, "speed": 3.9, "points": 30},
	"pendekar": {"hp": 4, "speed": 1.9, "points": 50},
	"bos": {"hp": 14, "speed": 1.7, "points": 300},
}

var s := {}
var rng := RandomNumberGenerator.new()


static func target_for(level: int) -> int:
	return 6 + 2 * (level - 1)


static func stars_for(felled: int, score: int, level: int) -> int:
	var t := target_for(level)
	if felled < t:
		return 0
	return 3 if score >= t * 150 else (2 if score >= t * 90 else 1)


func setup(level: int, seed_value := 0) -> void:
	if seed_value:
		rng.seed = seed_value
	else:
		rng.randomize()
	s = {"level": level, "time": TIME, "score": 0, "felled": 0, "combo": 0, "combo_left": 0.0, "trees": [], "items": [], "logs": [],
		"golden": 0.0, "boots": 0.0, "safe": 0.0, "item_wait": 6.0, "log_wait": 5.0, "next_id": 1, "over": false,
		"enemies": [], "wave_wait": 3.0, "boss_done": false, "hearts": HEARTS, "rage": 0.0, "kills": 0}
	for i in TREES:
		_spawn_tree(Vector2.ZERO)


# aksi: {"t": "tick", "dt", "at": Vector2, "air": bool}, {"t": "chop", "id", "at"},
# {"t": "attack", "at"} (pukul semua musuh dekat), {"t": "skill", "at"} (JURUS putaran).
# Mengembalikan daftar kejadian (untuk suara/efek); daftar kosong bila tidak terjadi apa-apa.
func apply(a: Dictionary) -> Array:
	if s.over:
		return []
	match a.get("t"):
		"tick":
			return _tick(float(a.dt), a.at, bool(a.get("air", false)))
		"chop":
			return _chop(int(a.id), a.at)
		"attack":
			return _attack(a.at)
		"skill":
			return _skill(a.at)
	return []


func _chop(id: int, at: Vector2) -> Array:
	for tree in s.trees:
		if tree.id != id:
			continue
		if at.distance_to(tree.pos) > REACH:
			return []
		_keep_combo()  # tiap ayunan yang kena menjaga combo
		tree.hp = 0 if s.golden > 0.0 else tree.hp - 1
		if tree.hp > 0:
			return [{"e": "chop", "id": id}]
		return [_fell(tree, at)]
	return []


func _fell(tree: Dictionary, at: Vector2) -> Dictionary:
	var points := _score(tree.max * 10 * (3 if tree.rare else 1))
	s.felled += 1
	s.rage = minf(s.rage + 12.0, RAGE)
	s.trees.erase(tree)
	_spawn_tree(at)
	return {"e": "fall", "id": tree.id, "pos": tree.pos, "points": points, "combo": s.combo}


func _keep_combo() -> void:
	if s.combo_left <= 0.0:
		s.combo = 0
	s.combo_left = COMBO_WINDOW


# Poin untuk pohon tumbang atau musuh kalah, dikali combo yang baru naik.
func _score(base: int) -> int:
	s.combo = mini(s.combo + 1, COMBO_MAX)
	var points := base * int(s.combo)
	s.score += points
	return points


func _attack(at: Vector2) -> Array:
	var out := []
	for foe in s.enemies.duplicate():
		if at.distance_to(foe.pos) <= REACH:
			_keep_combo()
			out.append(_hurt_foe(foe, 99 if s.golden > 0.0 and foe.kind != "bos" else (4 if s.golden > 0.0 else 1), at))
	return out


func _skill(at: Vector2) -> Array:
	if s.rage < RAGE:
		return []
	s.rage = 0.0
	s.safe = maxf(s.safe, 1.0)
	_keep_combo()
	var out := [{"e": "skill"}]
	for foe in s.enemies.duplicate():
		if at.distance_to(foe.pos) <= SKILL_REACH:
			out.append(_hurt_foe(foe, 6, at))
	for tree in s.trees.duplicate():
		if at.distance_to(tree.pos) <= SKILL_REACH:
			out.append(_fell(tree, at))
	s.rage = 0.0  # pohon dan musuh yang kena jurus tidak langsung mengisinya lagi
	return out


func _hurt_foe(foe: Dictionary, damage: int, from: Vector2) -> Dictionary:
	foe.hp -= damage
	if foe.hp > 0:
		foe.stun = 0.4
		foe.windup = 0.0
		if foe.kind != "bos":  # bos tidak terdorong
			foe.pos = (foe.pos + (foe.pos - from).normalized() * 1.2).limit_length(ARENA)
		return {"e": "foe_hit", "id": foe.id, "pos": foe.pos}
	s.enemies.erase(foe)
	s.kills += 1
	s.rage = minf(s.rage + 20.0, RAGE)
	var points := _score(FOES[foe.kind].points)
	return {"e": "kill", "id": foe.id, "pos": foe.pos, "points": points, "combo": s.combo, "boss": foe.kind == "bos"}


func spawn_foe(kind: String, at: Vector2) -> Dictionary:
	var hp: int = FOES[kind].hp + (s.level if kind == "bos" else 0)
	var foe := {"id": _id(), "kind": kind, "pos": at, "hp": hp, "max": hp, "windup": 0.0, "cool": 0.0, "stun": 0.0, "wake": 1.2, "moving": false}
	s.enemies.append(foe)
	return foe


func _foes(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	s.wave_wait -= dt
	if s.wave_wait <= 0.0:
		s.wave_wait = 8.0
		var room: int = mini(2 + s.level, 8) - s.enemies.size()
		var kinds := ["kroco"]
		if s.level >= 2:
			kinds.append("pencuri")
		if s.level >= 4:
			kinds.append("pendekar")
		for i in mini(1 + (s.level + 1) / 2, room):
			var foe := spawn_foe(kinds[rng.randi() % kinds.size()], _foe_spot(at))
			out.append({"e": "spawn", "id": foe.id})
	if s.level % 3 == 0 and not s.boss_done and s.time <= TIME - 20.0:
		s.boss_done = true
		spawn_foe("bos", _foe_spot(at))
		out.append({"e": "boss"})

	for foe in s.enemies:
		foe.moving = false
		foe.cool = maf(foe.cool - dt)
		if foe.wake > 0.0:
			foe.wake -= dt
			continue
		if foe.stun > 0.0:
			foe.stun -= dt
			continue
		var reach := 2.4 if foe.kind == "bos" else 1.5
		if foe.windup > 0.0:
			foe.windup -= dt
			if foe.windup <= 0.0:
				foe.cool = 1.4
				if not air and s.safe <= 0.0 and at.distance_to(foe.pos) <= reach + 0.5:
					s.safe = 1.2
					s.combo = 0
					s.hearts -= 2 if foe.kind == "bos" else 1
					out.append({"e": "hurt"})
			continue
		var away: float = at.distance_to(foe.pos)
		if away <= reach:
			if foe.cool <= 0.0:
				foe.windup = WINDUP
				out.append({"e": "windup", "id": foe.id})
			continue
		foe.moving = true
		foe.pos = foe.pos.move_toward(at, minf(FOES[foe.kind].speed * dt, away - reach * 0.8))
		for other in s.enemies:  # jangan menumpuk
			var d: float = foe.pos.distance_to(other.pos)
			if other.id != foe.id and d < 1.1 and d > 0.001:
				foe.pos += (foe.pos - other.pos) / d * (1.1 - d) * 0.5
	return out


func _foe_spot(player: Vector2) -> Vector2:
	var spot := Vector2.ZERO
	for attempt in 30:
		spot = player + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 12.0)
		if spot.length() < ARENA:
			break
	return spot.limit_length(ARENA - 0.5)


func _tick(dt: float, at: Vector2, air: bool) -> Array:
	var out := []
	for k in ["combo_left", "golden", "boots", "safe"]:
		s[k] = maf(s[k] - dt)
	if s.combo_left <= 0.0:
		s.combo = 0

	s.item_wait -= dt
	if s.item_wait <= 0.0:
		s.item_wait = 8.0
		if s.items.size() < 2:
			s.items.append({"id": _id(), "type": ITEMS[rng.randi() % ITEMS.size()], "pos": _free_spot(at)})
	for item in s.items.duplicate():
		if at.distance_to(item.pos) <= PICK:
			s.items.erase(item)
			match item.type:
				"kapak": s.golden = 8.0
				"sepatu": s.boots = 8.0
				"jam": s.time += 10.0
				"hati": s.hearts = mini(s.hearts + 1, HEARTS)
			out.append({"e": "item", "type": item.type})

	if s.level >= LOG_FROM:
		s.log_wait -= dt
		if s.log_wait <= 0.0:
			s.log_wait = maf(6.0 - 0.5 * (s.level - LOG_FROM) - 2.0) + 2.0
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			# mengarah ke posisi pemain saat diluncurkan
			s.logs.append({"id": _id(), "pos": Vector2(-side * ARENA, at.y), "vel": Vector2(side * (7.0 + s.level * 0.4), 0)})
			out.append({"e": "log"})
	for log_ in s.logs.duplicate():
		log_.pos += log_.vel * dt
		if absf(log_.pos.x) > ARENA + 2.0:
			s.logs.erase(log_)
		elif not air and s.safe <= 0.0 and absf(log_.pos.x - at.x) < 0.9 and absf(log_.pos.y - at.y) < 1.8:
			s.safe = 2.0
			s.combo = 0
			s.time = maf(s.time - 5.0)
			out.append({"e": "hit"})

	out.append_array(_foes(dt, at, air))

	s.time = maf(s.time - dt)
	if s.time <= 0.0 or s.hearts <= 0:
		s.over = true
		var fainted: bool = s.hearts <= 0
		out.append({"e": "over", "stars": 0 if fainted else stars_for(s.felled, s.score, s.level), "fainted": fainted})
	return out


static func maf(v: float) -> float:
	return maxf(v, 0.0)


func _id() -> int:
	s.next_id += 1
	return s.next_id


func _spawn_tree(player: Vector2) -> void:
	var size := rng.randi() % 3  # kecil, sedang, besar
	var rare := rng.randf() < 0.08
	s.trees.append({"id": _id(), "pos": _free_spot(player), "size": size, "hp": size + 2, "max": size + 2, "rare": rare,
		"kind": rng.randi() % 5})


# Titik acak di arena yang tidak menimpa pohon lain dan tidak muncul tepat di pemain.
func _free_spot(player: Vector2) -> Vector2:
	var spot := Vector2.ZERO
	for attempt in 60:
		spot = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (ARENA - 1.0)
		if spot.distance_to(player) < 4.0:
			continue
		if s.trees.all(func(t): return t.pos.distance_to(spot) > 3.2):
			break
	return spot
