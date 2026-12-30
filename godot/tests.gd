# Update terakhir: Rabu, 30/12/2026 00:56 WIB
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


func _tik(g, detik: float, at: Vector2) -> Array:
	var out := []
	for i in int(detik / 0.1):
		out.append_array(g.apply({"t": "tick", "dt": 0.1, "at": at, "air": true}))
	return out


func _uji_524() -> void:
	var N = load("res://net.gd")
	var room := {"t": "room", "sim": {"n": 1, "ev": [{"k": "kill"}], "foes": []}}
	var next: Dictionary = N.merge(room, {"t": "room", "sim": {"n": 2, "ev": [{"k": "boss"}], "foes": [1]}})
	check(next.sim.n == 2 and next.sim.ev.size() == 2 and next.sim.foes == [1], "online: kejadian yang belum terkirim disambung")
	check(N.merge(next, {"t": "room"}).sim.ev.size() == 2, "online: daftar room biasa tidak menghapus musuh")
	var note: Dictionary = N.merge(next, {"t": "bangkit", "to": "b"})
	check(note.t == "room" and note.notes.size() == 1 and N.merge(note, {"t": "room"}).notes.size() == 1, "online: pesan bangkit tidak menimpa")
	check(Data.blast(1) == Data.BLAST and is_equal_approx(Data.blast(6), 6.0) and Data.blast(99) == 8.0, "MELEDAK mengikuti level")
	check(Game.target_for(4) == 12 and Game.target_for(5) == 12 and Game.target_for(6) == 16, "babak 5 dilunakkan")
	check(Data.RAYA_TIERS[1].hp == 2.5 and Data.RAYA_TIERS[2].hp == 4.0 and Data.HUNT_EASE.has(3), "World Boss dan peta 4")

	var pingsan := Game.new()
	pingsan.setup(0, 9, {"coop": 2}, "api")
	pingsan.s.down = 5.0
	pingsan.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(is_equal_approx(pingsan.s.down, 4.9), "pingsan di Jaga Api berdua menunggu dibangunkan")

	# Jaga Api online: host dan tamu lewat bentuk pesan yang sama dengan yang lewat internet
	var host := Game.new()
	host.setup(0, 9, {"coop": 2}, "api")
	host.s.sync = true
	var guest := Game.new()
	guest.setup(0, 9, {"coop": 2}, "api")
	guest.s.sync = true
	guest.s.puppet = true
	host.spawn_foe("kroco", Vector2(3, 3))
	var sent: Dictionary = N.unpack(N.pack(N.merge({}, {"t": "room", "sim": N.wire({"n": 1, "ev": [], "foes": host.foes_packet(), "fire": host.fire_packet(), "supply": [[7, "peti_kayu", Vector2(5, -5)]]})})))
	guest.net_apply(N.unwire(sent.sim), "h", "b", Vector2.ZERO, false)
	check(guest.s.enemies.size() == 1 and guest.s.enemies[0].pos.is_equal_approx(Vector2(3, 3)) and guest.s.props.any(func(p): return p.id == 7 and p.pos == Vector2(5, -5)), "online: posisi musuh dan peti selamat lewat JSON")


func _uji_523() -> void:
	var M = load("res://meta.gd")
	var L = load("res://link.gd")
	for mode in ["", "tebang", "bos", "api"]:
		for room in [{"t": "online", "k": "012345", "m": mode}, {"t": "lan", "ip": "192.168.1.5", "p": 7777, "m": mode}]:
			for url in [L.web(room, "5.23.0"), L.app(room, "5.23.0")]:
				var got: Dictionary = L.parse("Ayo main!\n%s\nsampai jumpa" % url)
				check(got.get("t") == room.t and got.get("m") == mode and got.get("k", got.get("ip")) == room.get("k", room.get("ip")) and got.v == "5.23.0", "tautan %s %s" % [room.t, mode])
			var text: String = L.message("Ani", room, "5.23.0", "https://x/apk")
			check(L.parse(text).get("t") == room.t, "pesan undangan bisa ditempel (%s %s)" % [room.t, mode])
	check(L.parse(" 123 456 ").get("k") == "123456" and L.parse("192.168.0.9").get("ip") == "192.168.0.9", "tempel kode polos berspasi dan IP")
	for bad in ["", "12345", "1234567", "-12345", "halo", "rimbatycoon://join?t=online&k=12345", "rimbatycoon://join?t=online&k=12345a", "rimbatycoon://join?t=x&k=123456",
			"rimbatycoon://join?t=lan&ip=999.1.1.1", "rimbatycoon://join?t=lan&ip=1.2.3.4&p=80", "rimbatycoon://join?t=lan&ip=1.2.3.4&p=70000", "rimbatycoon://join?t=online&k=123456&m=hapus",
			"rimbatycoon://join?t=online&k=123456&k=999999", "rimbatycoon://join?t=online&k=123456;end", "https://jahat.example/join?t=online&k=123456", "rimbatycoon://join?" + "a".repeat(3000)]:
		check(L.parse(bad).is_empty(), "tautan rusak ditolak: " + bad.left(60))
	check(L.take().is_empty(), "di PC tidak ada tautan masuk")

	var w := Game.new()
	w.setup(1, 0, {}, "buru")
	w.s.enemies.clear()
	var a: Dictionary = w.spawn_foe("golem", Vector2(2, 0))
	var near: Dictionary = w.spawn_foe("golem", Vector2(3, 0))
	var boss: Dictionary = w.spawn_foe("bos", Vector2(2.5, 1))
	w._element(a, "bakar")
	var before: float = near.hp
	var steam: Array = w._element(a, "beku")
	check(steam[0].kind == "uap" and is_equal_approx(before - near.hp, Data.STEAM) and near.steam > 0.0 and boss.steam > 0.0 and w._pace(boss) == Data.STEAM_SLOW and w.s.reaksi_cnt.uap == 1, "UAP: bakar + beku, melambat, tercatat, bos aman")
	w._element(near, "beku")
	var hit: Array = w._fire_hit(near, 1.0, Vector2.ZERO, true)
	check(hit[0].get("kind") == "uap" and not hit.any(func(e): return e.get("es", false)), "api pada yang beku jadi UAP, bukan PECAH")
	for i in 40:
		w.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})

	# Jaga Api bersama: peti suplai, kabar, dan balapan tapak
	var host := Game.new()
	host.setup(0, 77, {"coop": 2}, "api")
	host.s.sync = true
	var guest := Game.new()
	guest.setup(0, 77, {"coop": 2}, "api")
	guest.s.sync = true
	guest.s.puppet = true
	host.s.props.append({"id": 900, "kind": "peti_kayu", "pos": Vector2(9, 9), "fuse": -1.0})
	guest.net_apply({"foes": [], "supply": host.supply_packet()}, "h", "t2", Vector2.ZERO, false)
	check(guest.s.props.any(func(p): return p.id == 900), "peti suplai sampai ke tamu")
	guest.apply({"t": "tick", "dt": 0.1, "at": Vector2(9, 9)})
	var wood: int = host.s.fire.wood
	var seen: Array = host.net_apply({"ev": guest.outbox.duplicate()}, "t2", "h", Vector2.ZERO, false)
	host.net_apply({"ev": guest.outbox.duplicate()}, "t2", "h", Vector2.ZERO, false)
	check(host.s.fire.wood == wood + Data.FIRE_SUPPLY.peti_kayu and seen.any(func(e): return e.e == "kabar" and e.act == "peti"), "peti tamu dihitung sekali dan diberitakan")
	guest.net_apply({"foes": [], "supply": []}, "h", "t2", Vector2.ZERO, false)
	check(not guest.s.props.any(func(p): return p.id == 900), "peti hilang di tamu")
	var pad: Vector2 = host.s.fire.pads[0].pos
	host.s.fire.wood = 500
	host.s.fire.coal = 500
	host.apply({"t": "bangun", "i": 0, "at": pad})
	host.net_apply({"ev": [{"k": "bangun", "i": 0, "lv": 0}]}, "t2", "h", Vector2.ZERO, false)
	host.net_apply({"ev": [{"k": "bangun", "i": 0, "lv": 1}]}, "t2", "h", Vector2.ZERO, false)
	check(host.s.fire.pads[0].lv == 1, "tapak yang sama tidak dibayar dua kali")
	host.s.elapsed += 2.0
	var told: Array = host.net_apply({"ev": [{"k": "bangun", "i": 0, "lv": 1}]}, "t2", "h", Vector2.ZERO, false)
	check(host.s.fire.pads[0].lv == 2 and told.any(func(e): return e.e == "kabar" and e.by == "t2"), "sesudah jeda teman boleh menaikkan, host diberi tahu")
	var heard: Array = guest.net_apply({"ev": host.outbox.duplicate()}, "h", "t2", pad, false)
	check(heard.any(func(e): return e.e == "kabar" and e.act == "bangun" and e.by == ""), "tamu mendengar host membangun")

	var train := {"mode": "buru", "felled": 3, "kills": 4}
	M.train(M.load_from({}), train)
	check(train.mastery_gain == 7, "penguasaan sesi dicatat untuk layar hasil")
	var p: Dictionary = M.load_from({"task": {"date": "2026-12-20", "ids": [0, 1, 2], "got": {}, "done": []}})
	check(M.tasks(p, "2026-12-20").size() == 3 and Data.TASKS[0][0] == "dash" and Data.WEEKLY[5][0] == "trip", "misi lama tetap di nomor yang sama")
	var old := Game.new()
	old.setup(1, 0, {}, "buru")
	var snap: Dictionary = old.snapshot()
	snap.erase("reaksi_cnt")
	var back := Game.new()
	back.setup(1, 0, {}, "buru")
	check(back.resume(snap) and back.s.reaksi_cnt.uap == 0, "simpanan v5.22 tetap bisa dilanjutkan")


func _uji_522() -> void:
	var w := Game.new()
	w.setup(1, 0, {}, "buru")
	w.s.enemies.clear()
	var a: Dictionary = w.spawn_foe("golem", Vector2(2, 0))
	var b: Dictionary = w.spawn_foe("golem", Vector2(3.5, 0))
	w._element(a, "bakar")
	check(a.burn > 0.0 and Game.elements(a) == 1, "unsur: bakar menempel")
	var before: float = b.hp
	var boom: Array = w._element(a, "akar")
	check(boom[0].e == "reaksi" and b.hp < before and a.burn == 0.0, "unsur: bakar + akar meledak ke sekitar")
	w._element(b, "beku")
	before = b.hp
	var hit: Dictionary = w._hurt_foe(b, 1.0, Vector2.ZERO, false, true)
	check(hit.get("es", false) and is_equal_approx(before - b.hp, 2.0) and b.chill == 0.0, "unsur: beku pecah dobel sekali")
	var plain := Game.new()
	plain.setup(1, 0, {}, "buru")
	var star := Game.new()
	star.setup(1, 0, {"mastery": {"0": Data.MASTERY[-1]}}, "buru")
	check(is_equal_approx(star.s.damage, plain.s.damage * Data.MASTERY_BONUS), "penguasaan 5: serang +5%")

	# Jaga Api bersama: host pegang api, tamu kirim bahan dan perintah bangun
	var host := Game.new()
	host.setup(0, 77, {"coop": 2}, "api")
	host.s.sync = true
	var guest := Game.new()
	guest.setup(0, 77, {"coop": 2}, "api")
	guest.s.sync = true
	guest.s.puppet = true
	guest.s.bag.wood = 40
	guest.s.bag.coal = 10
	var pad: Vector2 = guest.s.fire.pads[0].pos
	guest.apply({"t": "tick", "dt": 0.1, "at": pad})
	guest.apply({"t": "bangun", "i": 0, "at": pad})
	host.net_apply({"ev": guest.outbox.duplicate()}, "t2", "h", Vector2.ZERO, false)
	check(host.s.fire.pads[0].lv == 1 and guest.s.bag.wood == 0, "api bersama: bahan dan bangun tamu sampai ke host")
	host.s.fire.hp = 61.0
	host.s.fire.wave = 3
	var got: Array = guest.net_apply({"foes": [], "fire": host.fire_packet()}, "h", "t2", pad, false)
	check(guest.s.fire.hp == 61.0 and guest.s.fire.pads[0].lv == 1 and got.any(func(e): return e.e == "gelombang_api"), "api bersama: tamu mengikuti host")
	var room = load("res://mabar.gd")
	check(room.clean({"api": true}).api and not room.clean({}).api, "api bersama: versi lama terdeteksi")


func _uji_521() -> void:
	var M = load("res://meta.gd")
	# Asah Jurus
	var skill: Array = range(Data.CHARS.size()).filter(func(i): return Data.CHARS[i].has("power"))
	check(skill.size() == 9, "9 karakter berjurus")
	var p: Dictionary = M.fresh()
	for hero in skill:
		p.owned.append(hero)
		p.char = hero
		for k in ["taring", "coal", "gold", "kristal"]:
			p[k] = 0
		var base: float = M.axe_damage(p)
		check(M.forge_level(p, M.forge_key(p)) == 0 and not M.temper(p, M.forge_key(p)), "asah tanpa bahan ditolak %d" % hero)
		for k in ["taring", "coal", "gold", "kristal"]:
			p[k] = 1000
		for i in 5:
			M.temper(p, M.forge_key(p))
		check(not M.temper(p, M.forge_key(p)) and is_equal_approx(M.axe_damage(p), base * 1.25), "asah +5 = +25%% karakter %d" % hero)
	check(M.load_from(p).forge == p.forge, "asah tersimpan")
	var h = Game.new()
	h.setup(1, 3, p)
	check(is_equal_approx(h.s.jurus_forge, 1.25), "asah ikut ke jurus")

	# kombo 3 pukulan
	var g = Game.new()
	g.setup(1, 5)
	g.s.enemies.clear()
	g.s.trees.clear()
	var a: Dictionary = g.spawn_foe("golem", Vector2(1, 0))
	a.hp = 500.0
	a.max = 500.0
	var dmg: Array = []
	var sweep: Array = []
	for i in 4:
		a.pos = Vector2(1, 0)
		var hit: Dictionary = g.apply({"t": "attack", "at": Vector2.ZERO})[0]
		dmg.append(hit.dmg)
		sweep.append(hit.get("sapu", false))
	check(sweep == [false, false, true, false] and is_equal_approx(dmg[2], dmg[0] * Data.SWEEP), "pukulan ke-3 +40%")
	g.apply({"t": "attack", "at": Vector2.ZERO})
	_tik(g, 3.0, Vector2(9, 9))
	a.pos = Vector2(1, 0)
	g.s.safe = 9.0
	check(not g.apply({"t": "attack", "at": Vector2.ZERO})[0].get("sapu", false) and g.s.swing == 1, "jeda mengulang kombo")
	g.s.swing = 2
	g.s.swing_left = 1.0
	a.pos = Vector2(1, 0)
	g.apply({"t": "attack", "at": Vector2.ZERO})
	check(a.pos.x > 2.2 or g._heavy(a), "sapuan mendorong musuh biasa")

	# Tameng Rimba
	g.s.enemies.clear()
	var t: Dictionary = g.spawn_foe("tameng", Vector2(1, 0))
	t.hp = 100.0
	t.max = 100.0
	t.face = Vector2.LEFT
	var front: Dictionary = g._hurt_foe(t, 10.0, Vector2.ZERO)
	check(front.tangkis and is_equal_approx(t.hp, 96.0), "perisai menahan 60% dari depan")
	t.pos = Vector2(1, 0)
	check(not g._hurt_foe(t, 10.0, Vector2(2, 0)).tangkis and is_equal_approx(t.hp, 86.0), "dari belakang tembus")
	t.pos = Vector2(1, 0)
	check(g._hurt_foe(t, 10.0, Vector2.ZERO, false, true).pecah and not t.shield and is_equal_approx(t.hp, 76.0), "Sapuan Berat memecahkan perisai")

	# Dukun Kabut
	g.s.enemies.clear()
	var healer: Dictionary = g.spawn_foe("dukun", Vector2(6, 0))
	var friend: Dictionary = g.spawn_foe("golem", Vector2(7, 0))
	healer.wake = 0.0
	healer.spell = 0.1
	friend.hp = 2.0
	var beam: Array = g._support(healer, 0.2, Vector2.ZERO)
	check(beam.size() == 1 and beam[0].e == "tabib" and friend.hp > 2.0, "dukun menyembuhkan musuh terdekat")
	g.s.enemies.erase(healer)
	var before: float = friend.hp
	g.s.safe = 99.0
	_tik(g, 2.0, Vector2(-9, -9))
	check(friend.hp == before, "penyembuhan berhenti saat dukun kalah")

	# Peti Terkutuk, Pohon Kuno, Kirim Sekarang
	var r = Game.new()
	r.setup(0, 4, {}, "buru")
	r.s.enemies.clear()
	r._open_curse(Vector2(3, 3))
	check(r.s.enemies.size() == 3 and r.s.enemies.any(func(f): return f.get("elite", false)), "peti terkutuk: 3 musuh, 1 elit")
	r.s.enemies.clear()
	check(r._curse(0.1)[0].e == "kutuk_menang" and r.s.curse.is_empty() and r.s.bag.kristal >= 1, "kutukan dipatahkan memberi hadiah")
	r._open_curse(Vector2(3, 3))
	r.s.curse.t = 0.05
	check(r._curse(0.1)[0].e == "kutuk_gagal" and r.s.curse.is_empty(), "kutukan lewat waktu")
	var w = Game.new()
	w.setup(1)
	w.s.old_wait = 0.0
	w._extras(0.1, Vector2.ZERO, false)
	var old: Array = w.s.trees.filter(func(x): return x.has("old"))
	check(old.size() == 1 and old[0].hp == Data.OLD_TREE_HP, "pohon kuno tumbuh")
	var items: int = w.s.items.size()
	w._fell(old[0], Vector2.ZERO)
	check(w.s.bag.wood >= 12 and w.s.items.size() == items + 1, "pohon kuno: kayu banyak dan barang")
	var api = Game.new()
	api.setup(0, 4, {}, "api")
	api.s.fire.next = 12.0
	check(api.apply({"t": "kirim"})[0] == {"e": "kirim", "wood": 4, "coal": 2} and api.s.fire.next == 0.0, "Kirim Sekarang memberi bonus")
	api.s.fire.wave = 3
	api.s.fire.next = 0.0
	api._fire(0.1, Vector2.ZERO)
	check(api.s.enemies.any(func(f): return f.get("raider", false)) and api.s.props.size() == 1, "gelombang 4: pengincar api dan peti suplai")

	# Penguasaan dan Peringkat Gaya
	var m: Dictionary = M.fresh()
	M.train(m, {"mode": "babak", "felled": 30, "kills": 19, "bosses": 1})
	check(M.mastery_level(m, 0) == 1 and m.coins == 50, "penguasaan tingkat 1")
	var run := {"mode": "babak", "felled": 30, "kills": 19, "bosses": 1, "mastered": 50}
	M.train(m, run)
	check(m.coins == 50 and M.load_from(m).mastery == m.mastery and M.load_from({}).mastery == {}, "tidak dibayar dua kali; simpanan lama kosong")
	var good := {"mode": "babak", "taken": 0, "perfects": 6, "fevers": 1, "time": 30.0}
	var bad := {"mode": "babak", "taken": 9, "perfects": 0, "fevers": 0, "time": 0.0}
	check(M.grade(good, true)[0] == "S" and M.grade(bad, false)[0] == "C" and M.grade(bad, false)[1] != "", "peringkat S dan C")
	check(M.rank_save(m, "babak", "A") == "A" and M.rank_save(m, "babak", "C") == "A" and M.rank_save(m, "babak", "S") == "S", "rekor peringkat hanya naik")


func _uji_520() -> void:
	var M = load("res://meta.gd")
	var p: Dictionary = M.fresh()
	check(M.raya_open(p) == 0, "tingkat World Boss awal hanya Biasa")
	M.raya_reward(p, 1.0, "a", 0, 40.0)
	check(M.raya_open(p) == 1 and p.raya.fast == 40.0, "menang Biasa membuka Keras")
	var got: Dictionary = M.raya_reward(p, 1.0, "b", 0, 90.0, 1)
	check(got.taring == 9 and got.coins == 450 and p.raya.fast == 40.0 and p.raya.fast1 == 90.0 and M.raya_open(p) == 2, "Keras: hadiah x1,5, rekor terpisah")
	M.raya_reward(p, 0.5, "c", 0, 180.0, 2)
	check(p.raya.best == 1.0 and M.raya_open(p) == 2, "kalah di Mimpi Buruk tidak mengubah rekor")
	var g = Game.new()
	g.setup(2, 3, {}, "raya")
	check(g.s.raya.tier == 2 and g.s.enemies[0].max == Data.RAYA_HP * 4.0, "Mimpi Buruk: nyawa bos x4")
	var w: Dictionary = M.fresh()
	var base: float = M.axe_damage(w)
	check(not M.temper(w, 0), "tempa tanpa bahan ditolak")
	for k in ["taring", "coal", "gold", "kristal"]:
		w[k] = 1000
	for i in 5:
		M.temper(w, 0)
	check(not M.temper(w, 0) and M.forge_level(w, 0) == 5 and is_equal_approx(M.axe_damage(w), base * 1.25), "tempa maksimal +5 = +25%")
	check(w.taring == 1000 - 27 and w.kristal == 1000 - 11, "bahan tempa terpakai")
	check(not M.temper(w, 7) and M.load_from(w).forge == w.forge and M.load_from({}).forge == {}, "tempa tersimpan; simpanan lama mulai +0")


func _uji_519() -> void:
	var Meta19 = load("res://meta.gd")
	var r = Game.new()
	r.setup(0, 3, {}, "rantai")
	r.s.rush.ask = true
	var crit: float = r.s.crit
	r.apply({"t": "berkah", "id": "kritis"})
	check(is_equal_approx(r.s.crit, crit + 0.1), "berkah Bara Kritis menaikkan peluang kritis")
	r.s.rush.ask = true
	r.apply({"t": "berkah", "id": "pulih"})
	r.s.rush.rest = 0.0
	r.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	r.s.hearts = 2
	r.s.enemies.clear()
	r.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(r.s.hearts == 3, "berkah Pulih Tempur: +1 nyawa saat bos tumbang")
	var f = Game.new()
	f.setup(0, 3, {}, "api")
	f.s.fire.wave = 4
	f.s.fire.next = 0.0
	f.s.safe = 99.0
	var events: Array = f.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 2)})
	var mini: Array = f.s.enemies.filter(func(x): return x.get("mini", false))
	check(mini.size() == 1 and events.any(func(e): return e.e == "bos_mini"), "api: bos mini di gelombang 5")
	f.s.fire.hp = 50.0
	var wood: int = f.s.fire.wood
	f._reward(mini[0], 1.0)
	check(f.s.fire.wood == wood + Data.FIRE_MINI.wood and f.s.fire.hp == 65.0, "api: bos mini memberi bahan dan memulihkan api")
	check(Meta19.progress({"api": {"best": 7}}, "api") == [7, 10], "progres gelar api 7/10")
	var head: String = ",".join(Meta19.TELEMETRY)
	check(head.ends_with("game_version,gfx_preset"), "data uji punya versi dan preset grafis")
	var old: Array = Meta19.tidy([{"mode": "babak", "level": 3}])
	check(old[0].game_version == null and old[0].stage_index == 3, "baris data uji lama tetap terbaca")


func _uji_518() -> void:
	# Demam Rimba juga menaikkan tebang
	var hasil := []
	for demam in [0.0, 8.0]:
		var t = Game.new()
		t.setup(1, 5, {}, "babak")
		t.rng.seed = 7
		t.s.fever = demam
		var pohon: Dictionary = t.s.trees[0]
		pohon.hp = 999.0
		hasil.append(t.apply({"t": "chop", "id": pohon.id, "at": pohon.pos})[0].dmg)
	check(is_equal_approx(hasil[1], hasil[0] * 1.25), "demam: tebang +25%% (%s)" % str(hasil))
	var Meta13 = load("res://meta.gd")
	# Rantai Bos: bos, berkah, bos berikutnya, tamat
	var r = Game.new()
	r.setup(0, 3, {}, "rantai")
	r.s.hearts = 99
	r.s.max_hearts = 99
	var minta := 0
	for n in 3:
		_tik(r, 3.0, Vector2.ZERO)
		var bos: Array = r.s.enemies.filter(func(f): return f.kind == "bos")
		check(bos.size() == 1, "rantai: bos ke-%d muncul" % (n + 1))
		r.s.hearts = 99
		for foe in r.s.enemies.duplicate():
			r._hurt_foe(foe, 9999.0, Vector2.ZERO)
		var ev := _tik(r, 0.2, Vector2.ZERO)
		if ev.any(func(e): return e.e == "berkah"):
			minta += 1
			var serang: float = r.s.damage
			r.apply({"t": "berkah", "id": "serang"})
			check(r.s.damage > serang, "rantai: berkah berlaku")
	check(minta == 2 and r.s.rush.won and r.s.over, "rantai: tamat sesudah bos terakhir")
	var raja = Game.new()
	raja.setup(1, 3, {}, "rantai")
	raja.s.rush.i = 4
	raja.s.rush.rest = 0.0
	_tik(raja, 0.2, Vector2.ZERO)
	check(raja.s.enemies.filter(func(f): return f.kind == "bos")[0].rage, "rantai raja: bos terakhir mengamuk")
	# Jaga Api Unggun
	var a = Game.new()
	a.setup(0, 5, {}, "api")
	var pad: Vector2 = a.s.fire.pads[1].pos
	check(a.apply({"t": "bangun", "i": 1, "at": pad})[0].e == "kurang", "api: tanpa bahan tidak terbangun")
	a.s.bag.wood = 60
	a.s.bag.coal = 30
	a.s.fire.next = 99.0
	_tik(a, 0.1, pad)
	check(a.s.fire.wood == 60 and a.s.bag.wood == 0, "api: bahan sesi tidak masuk gudang")
	a.apply({"t": "bangun", "i": 1, "at": pad})
	a.apply({"t": "bangun", "i": 0, "at": a.s.fire.pads[0].pos})
	check(a.s.fire.pads[1].lv == 1 and a.s.fire.pads[0].lv == 1 and a.s.fire.wood == 46, "api: menara dan pagar terbangun")
	var f: Dictionary = a.spawn_foe("golem", Vector2(8, 0))
	f.wake = 0.0
	var ev := _tik(a, 2.0, Vector2(-15, -15))
	check(ev.any(func(e): return e.e == "panah") and f.hp < f.max and f.pos.x < 8.0, "api: menara menembak, musuh berjalan ke api")
	f.pos = Vector2(1.0, 0.0)
	f.hp = 9999.0
	a.s.fire.hp = 0.5
	_tik(a, 1.5, Vector2(-15, -15))
	check(a.s.over and a.s.fire.hp <= 0.0, "api: padam berarti kalah")
	# Demam Rimba
	var d = Game.new()
	d.setup(1, 7, {}, "babak")
	d.s.combo = Game.COMBO_MAX
	for i in 45:
		d.s.combo_left = 1.0
		d.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO, "air": true})
	check(d.s.fever > 0.0 and d.move_speed() > d.s.speed, "demam: combo x5 ditahan 4 detik")
	_tik(d, 9.0, Vector2.ZERO)
	check(d.s.fever == 0.0 and is_equal_approx(d.move_speed(), d.s.speed), "demam: habis bersih")
	for i in 2:
		var m: Dictionary = d.spawn_foe("kroco", Vector2(1, 0))
		m.windup = 0.2
		d.s.dash = 0.0
		d.apply({"t": "dash", "at": Vector2.ZERO})
	check(d.s.fever > 0.0, "demam: dua Hindar Sempurna beruntun")
	var w = Game.new()
	w.setup(0, 7, {}, "raya")
	check(w._start_fever().is_empty(), "demam: tidak di World Boss")
	# tong peledak
	var t = Game.new()
	t.setup(1, 9, {}, "bertahan")
	t.s.safe = 99.0
	var korban: Dictionary = t.spawn_foe("golem", Vector2(3, 0))
	korban.wake = 9.0
	t.s.props.append({"id": 999, "kind": "tong", "pos": Vector2(2, 0), "fuse": -1.0})
	t.apply({"t": "attack", "at": Vector2(2, 2)})
	var nyawa: int = t.s.hearts
	t.s.safe = 0.0
	var boom := _tik(t, 0.6, Vector2(2, 0))
	check(boom.any(func(e): return e.e == "ledak") and korban.hp < korban.max and t.s.hearts == nyawa and t.s.props.is_empty(), "tong meledak melukai musuh, bukan pemain")
	# simpanan lama tanpa kunci baru tetap bisa dilanjutkan
	var lama: Dictionary = t.snapshot()
	for key in Game.NEW_KEYS:
		lama.s.erase(key)
	var lanjut = Game.new()
	lanjut.setup(1, 9, {}, "bertahan")
	check(lanjut.resume(lama) and lanjut.s.fever == 0.0, "simpanan lama tetap bisa dilanjutkan")
	# Tantangan Kilat
	for kind in 3:
		var k = Game.new()
		k.setup(kind, 11, {}, "kilat")
		k.s.hearts = 500
		k.s.max_hearts = 500
		_tik(k, 12.0, Vector2.ZERO)
		if kind == 2:
			check(k.s.enemies.all(func(x): return x.get("elite", false)) and not k.s.enemies.is_empty(), "kilat: Raja Kecil")
		k.s.time = 0.05
		_tik(k, 0.2, Vector2.ZERO)
		check(k.s.over, "kilat %d selesai saat waktu habis" % kind)
	var p: Dictionary = Meta13.fresh()
	check(Meta13.kilat_win(p, "a") and not Meta13.kilat_win(p, "a") and p.coins == Data.KILAT_COINS, "kilat: bonus sekali sehari")
	check(Meta13.mode_lock(p, "rantai") != "" and Meta13.rush_clear(p, 1, 200) and not Meta13.rush_clear(p, 1, 300) and Meta13.earned(p, "rantai"), "rantai: kunci, rekor, gelar")
	check(Meta13.fire_record(p, 10) and Meta13.earned(p, "api") and Meta13.load_from(p).api.best == 10, "api: rekor gelombang tersimpan")
	var csv: Array = Meta13.tidy([{"mode": "tualang", "damage_dealt": 26.16}])
	check(csv[0].damage_dealt == 26, "data uji: kerusakan selalu bulat")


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
	check(dead[0].e == "kill" and f.s.kills == 1 and f.s.enemies.is_empty() and f.s.score == 20 and f.s.rage == 20.0 and f.s.coins.size() > 0, "musuh kalah, koin jatuh")
	check(f.apply({"t": "skill", "at": Vector2.ZERO}).is_empty(), "jurus belum penuh")
	f.s.rage = Game.RAGE
	f.spawn_foe("pendekar", Vector2(3, 0))
	var felled: int = f.s.felled
	f.s.trees[0].pos = Vector2(0, 3)
	f.apply({"t": "skill", "at": Vector2.ZERO})
	check(f.s.enemies.is_empty() and f.s.felled > felled and f.s.rage == 0.0, "jurus")
	f.s.hearts = 0
	check(not f.revive(), "belum selesai tidak bisa dihidupkan")
	var end := f.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(f.s.over and end.back().stars == 0 and end.back().fainted, "nyawa habis")
	check(f.revive() and f.s.hearts == 3 and not f.s.over, "hidup lagi")
	f.s.over = true
	f.s.hearts = 0
	check(not f.revive(), "hidup lagi hanya sekali")
	f.s.revived = false
	f.s.over = true
	f.s.hearts = 0
	check(f.revive(1) and f.s.hearts == 1 and not f.revive(1), "dukungan: +1 hati, sekali per ronde")
	var dona = load("res://donasi.gd")
	check(dona.URL.length() <= 32 and dona.matrix(dona.URL).size() == dona.N, "dukungan: link Saweria muat di QR")
	var boss := new_game(3)
	boss.apply({"t": "tick", "dt": 25.0, "at": Vector2.ZERO})
	boss.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(boss.s.enemies.any(func(x): return x.kind == "bos"), "bos muncul")

	# tambang, peti, power-up baru, musuh jarak jauh
	var m := new_game()
	var rock: Dictionary = m.s.ores[0]
	check(m.apply({"t": "mine", "id": rock.id, "at": rock.pos})[0].e == "need_pickaxe", "tanpa pickaxe")
	m.s.pick = 1
	var mined := []
	for i in 6:
		mined = m.apply({"t": "mine", "id": rock.id, "at": rock.pos})
		if not mined.is_empty() and mined[0].e == "ore":
			break
	check(mined[0].e == "ore" and m.s.bag.gold + m.s.bag.coal == 1 and m.s.ores.size() == Game.ORE_COUNT, "menambang")
	m.s.coins = [{"id": 1, "pos": Vector2(40, 40), "value": 5}]
	m.s.magnet = 5.0
	m.s.double = 5.0
	m.apply({"t": "tick", "dt": 0.5, "at": Vector2(40, 45)})
	check(m.s.bag.coins == 10 and m.s.coins.is_empty(), "magnet dan koin ganda")
	m.s.items = [{"id": 2, "type": "perisai", "pos": Vector2(40, 40)}]
	m.apply({"t": "tick", "dt": 0.1, "at": Vector2(40, 40)})
	check(m._hurt_player(1).is_empty(), "perisai")
	m.s.shield = 0.0
	m.s.shots = [{"id": 3, "pos": Vector2(40, 40), "vel": Vector2.ZERO, "life": 2.0}]
	m.apply({"t": "tick", "dt": 0.1, "at": Vector2(40, 40)})
	check(m.s.hearts == Game.HEARTS - 1 and m.s.shots.is_empty(), "kena tembakan")
	var witch := m.spawn_foe("penyihir", Vector2(46, 40))
	witch.wake = 0.0
	m.apply({"t": "tick", "dt": 0.1, "at": Vector2(40, 40)})
	m.apply({"t": "tick", "dt": 0.7, "at": Vector2(40, 40)})
	check(not m.s.shots.is_empty(), "penyihir menembak")
	m.s.frozen = 3.0
	var where: Vector2 = witch.pos
	m.apply({"t": "tick", "dt": 1.0, "at": Vector2(10, 10)})
	check(witch.pos == where, "beku")

	var endless := Game.new()
	endless.setup(1, 7, {}, "bertahan")
	endless.apply({"t": "tick", "dt": 61.0, "at": Vector2.ZERO})
	check(not endless.s.over and endless.s.time == Game.TIME and endless.s.enemies.any(func(x): return x.kind == "bos"), "mode bertahan")
	check(Data.theme_of(1) == 0 and Data.theme_of(4) == 1 and Data.theme_of(22) == 0, "tema babak")

	# profil: jual, upgrade, karakter, misi, rekor
	var p := Meta.load_from({"coins": 220, "wood": 10})
	check(Meta.sell(p, "wood") == 20 and p.coins == 240 and p.wood == 0, "jual")
	check(Meta.upgrade(p, "pickaxe") and p.coins == 60 and Meta.level(p, "pickaxe") == 1, "beli pickaxe")
	check(not Meta.upgrade(p, "hearts") and p.coins == 60, "koin kurang")
	check(not Meta.pick_char(p, 3) and p.char == 0, "karakter mahal ditolak")
	p.coins = 2100
	check(Meta.pick_char(p, 3) and p.coins == 300 and Meta.pick_char(p, 0) and p.coins == 300, "beli karakter sekali")
	var strong := Game.new()
	strong.setup(1, 7, {"char": 3, "up": {"axe": 5, "hearts": 2}})
	check(strong.s.max_hearts == Game.HEARTS + 3 and strong.s.damage == 3.0, "upgrade terpakai")
	p.stats = {"kills": 35}
	check(Meta.claim(p, Data.MISSIONS[3]) == 80 and Meta.claim(p, Data.MISSIONS[3]) == 0, "klaim misi sekali")
	check(Meta.daily(p, "2026-12-16") == Data.DAILY and Meta.daily(p, "2026-12-16") == 0, "bonus harian")
	var run := Game.new()
	run.setup(2, 7)
	run.s.score = 500
	run.s.bag.wood = 4
	run.s.bag.coins = 9
	p.coins = 0
	check(Meta.bank(p, run.s, 2, "2026-12-16") == 1 and p.coins == 49 and p.wood == 4 and p.stats.stages == 1 and p.board[0].label == "Babak 2", "simpan hasil")

	var d := new_game()
	var dmg_tree: Dictionary = d.s.trees[0]
	var hit: Array = d.apply({"t": "chop", "id": dmg_tree.id, "at": dmg_tree.pos})
	check(is_equal_approx(hit[0].dmg, 1.2) and Data.num(hit[0].dmg) == 12 and Data.num(1.4) == 14, "angka damage (pasif tebang)")

	var w := Meta.load_from({"coins": 3000, "char": 3, "owned": [0, 3]})
	check(not Meta.pick_weapon(w, 9) and Meta.pick_weapon(w, 7) and w.coins == 300 and Meta.axe_damage(w) == 2.0, "beli senjata")
	var armed := Game.new()
	armed.setup(1, 7, w)
	check(armed.s.reach == 3.2 and armed.s.damage == 2.0, "senjata terpakai")
	var wall := new_game()
	var post: Dictionary = wall.s.trees[0]
	var pushed := wall._avoid(post.pos + Vector2(0.2, 0), post.pos + Vector2(-5, 0))
	check(pushed.distance_to(post.pos) >= Game.solid_radius(post) - 0.01, "musuh tidak menembus pohon")

	# teka-teki: tiap jenis bisa diselesaikan
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var order := Puzzle.make("urutan", dice)
	check(Puzzle.use(order, (order.seq[0] + 1) % 4, Vector2.ZERO).back().e == "wrong" and order.step == 0, "urutan salah diulang")
	for n in order.seq:
		Puzzle.use(order, n, Vector2.ZERO)
	check(order.solved, "urutan selesai")
	var lever := Puzzle.make("tuas", dice)
	for mask in 32:
		var copy: Dictionary = lever.duplicate(true)
		for i in 5:
			if mask & (1 << i) and not copy.solved:
				Puzzle.use(copy, i, Vector2.ZERO)
		if copy.solved:
			lever = copy
			break
	check(lever.solved, "tuas bisa diselesaikan")
	var numbers := Puzzle.make("angka", dice)
	for n in numbers.seq:
		for o in numbers.objects:
			if o.v == n:
				Puzzle.use(numbers, o.id, Vector2.ZERO)
	check(numbers.solved, "angka selesai")
	var crates := Puzzle.make("balok", dice)
	# peti 0: (-4,2) ke (-4,-4); peti 1: (4,2) ke (4,-4); peti 2: (-4,4) ke (0,4)
	for push in [[0, Vector2(0, 2)], [0, Vector2(0, 2)], [0, Vector2(0, 2)], [1, Vector2(0, 2)], [1, Vector2(0, 2)], [1, Vector2(0, 2)], [2, Vector2(-2, 0)], [2, Vector2(-2, 0)]]:
		Puzzle.use(crates, push[0], crates.objects[push[0]].pos + push[1])
	check(crates.solved, "balok selesai")

	var trip := Game.new()
	trip.setup(0, 5, {}, "tualang")
	check(trip.s.portals.size() == 2 and not trip.s.portals[0].open and trip.s.time == Game.TIME, "peta awal, portal terkunci")
	for n in trip.s.puzzle.seq:
		trip.apply({"t": "use", "id": n, "at": trip.s.puzzle.objects[n].pos})
	check(trip.s.puzzle.solved and trip.s.portals.all(func(x): return x.open) and trip.s.bag.coins == Data.MAP_REWARD, "peta selesai, portal terbuka")
	var gate: Dictionary = trip.s.portals[0]
	check(trip.apply({"t": "tick", "dt": 0.1, "at": gate.pos}).any(func(x): return x.e == "portal" and x.to == gate.id), "lewat portal")
	var hunt := Game.new()
	hunt.setup(2, 5, {}, "tualang")
	for i in 14:
		if not hunt.s.puzzle.solved:
			var t: Dictionary = hunt.s.trees[0]
			t.hp = 0.1
			hunt.apply({"t": "chop", "id": t.id, "at": t.pos})
	check(hunt.s.puzzle.solved, "kunci ditemukan")
	var back := Game.new()
	back.setup(1, 5, {"adv": {"solved": [0], "at": 1, "seen": [0, 1]}}, "tualang")
	check(back.s.portals.any(func(x): return x.id == 0 and x.open) and back.s.level == 2 and back.entry(0) != Vector2.ZERO, "portal pulang terbuka")

	var Mabar = load("res://mabar.gd")
	var seat: Dictionary = Mabar.clean({"name": "x".repeat(99), "char": 999, "weapon": -5, "x": 1e9, "score": -3})
	check(seat.name.length() == 14 and seat.char == Data.CHARS.size() - 1 and seat.weapon == 0 and seat.x == 30.0 and seat.score == 0, "data jaringan dibatasi")
	var twin_a := Game.new()
	var twin_b := Game.new()
	twin_a.setup(1, 99)
	twin_b.setup(1, 99)
	check(twin_a.s.trees.map(func(x): return x.pos) == twin_b.s.trees.map(func(x): return x.pos), "benih sama, peta sama")

	check(Data.HUNTS.size() >= 10 and Data.HUNTS.all(func(h): return h.theme < Data.THEMES.size() and h.boss != ""), "daftar perburuan sah")
	var hunter := Game.new()
	hunter.setup(2, 5, {}, "buru")
	var waves := 0
	for i in 400:
		for happen in hunter.apply({"t": "tick", "dt": 0.25, "at": Vector2.ZERO}):
			waves += 1 if happen.e == "wave" else 0
		hunter.s.hearts = hunter.s.max_hearts
		for target_foe in hunter.s.enemies.duplicate():
			hunter._hurt_foe(target_foe, 999.0, Vector2.ZERO)
		if hunter.s.over:
			break
	check(waves == Data.HUNT_WAVES and hunter.s.hunt.won and hunter.s.over, "perburuan: gelombang lalu bos")

	var free := Game.new()
	free.setup(5, 5, {}, "jelajah")
	check(free.s.ores.any(func(o): return o.type == "kristal") and free.s.theme == 5, "jelajah punya kristal")
	for i in 40:
		free.apply({"t": "tick", "dt": 2.0, "at": Vector2.ZERO})
		free.s.hearts = free.s.max_hearts
	check(not free.s.over and free.s.enemies.size() <= 5, "jelajah tanpa batas waktu, musuh dibatasi")
	free.s.hearts = 1
	free.use_supply("obat")
	check(free.s.hearts == 3, "obat memulihkan 2 nyawa")

	for i in Data.CHARS.size():
		if not Data.CHARS[i].has("power"):
			continue
		var solo_hero := Game.new()
		solo_hero.setup(1, 5, {"char": i, "weapon": 7})
		var far: float = float(Data.CHARS[i].power.reach)
		check(is_equal_approx(solo_hero.s.reach, far * (1.25 if Data.CHARS[i].perk == "jauh" and far > 3.5 else 1.0)), "senjata diabaikan " + Data.CHARS[i].name)
		solo_hero.s.enemies.clear()
		solo_hero.spawn_foe("golem", Vector2(2, 0))
		solo_hero.s.hearts = 1
		solo_hero.s.rage = Game.RAGE
		var hp: float = solo_hero.s.enemies[0].hp
		solo_hero.apply({"t": "skill", "at": Vector2.ZERO})
		check(solo_hero.s.enemies.is_empty() or solo_hero.s.enemies[0].hp < hp, "jurus melukai " + Data.CHARS[i].name)

	var stash := Meta.load_from({})
	var haul := Game.new()
	haul.setup(0, 5, stash, "jelajah")
	haul.s.bag.kristal = 3
	Meta.bank(stash, haul.s, 0, "x")
	check(stash.kristal == 3 and stash.board.is_empty(), "kristal masuk gudang")

	for i in Data.CHARS.size():
		var c: Dictionary = Data.CHARS[i]
		check(c.has("power") or (Meta.can_use(i, c.start) and range(Data.WEAPONS.size()).filter(func(k): return Meta.can_use(i, k)).size() >= 2), "senjata cocok " + c.name)
	var mage := Meta.load_from({"coins": 5000, "char": 4, "weapon": 7})
	check(Meta.usable(4, 7) == 8 and Meta.gear(mage).swing == "cast" and not Meta.pick_weapon(mage, 7) and mage.coins == 5000, "penyihir tidak memakai pedang raksasa")

	var dodger := new_game()
	check(dodger.apply({"t": "dash"})[0].e == "dash" and dodger.s.safe >= Game.DASH_SAFE, "hindar memberi kebal")
	check(dodger._hurt_player(1).is_empty() and dodger.apply({"t": "dash"}).is_empty(), "kebal saat meluncur, ada jeda")
	for i in 30:
		dodger.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(not dodger.apply({"t": "dash"}).is_empty(), "hindar siap lagi")

	var kept := Meta.load_from({"coins": 77, "char": 3, "owned": [0, 3]})
	var copy := Meta.unpack(Meta.pack({"profile": kept, "name": "A", "unlocked": 4, "stars": {"1": 3}, "best": {}}))
	check(copy.unlocked == 4 and Meta.load_from(copy.profile) == kept, "cadangan utuh setelah dipulihkan")
	kept.coins = "banyak"
	check(Meta.unpack(Meta.pack({"profile": kept, "name": "A", "unlocked": 1, "stars": {}, "best": {}})).is_empty() and Meta.unpack("bukan cadangan").is_empty(), "cadangan rusak ditolak")

	var swordsman := Meta.load_from({"char": 3, "weapon": 4})
	check(Meta.gold_name(swordsman) == "PEDANG EMAS" and Meta.jurus_name(swordsman) == "Putaran Pedang", "nama emas ikut senjata")
	var keeper := Meta.load_from({"char": 1})
	check(Meta.gold_name(keeper) == "TENAGA EMAS" and Meta.jurus_name(keeper) == "Akar Hutan", "nama emas karakter berjurus")

	var live := new_game()
	live.s.trees[0].hp = 0.5
	live.s.score = 321
	var box: Dictionary = bytes_to_var(var_to_bytes(live.snapshot()))
	var resumed := new_game()
	check(resumed.resume(box) and resumed.s.score == 321 and resumed.s.trees[0].hp == 0.5 and resumed.rng.state == live.rng.state, "lanjutkan permainan")
	var other := Game.new()
	other.setup(0, 1, {}, "buru")
	check(not other.resume(box) and not resumed.resume({"s": {"mode": "babak"}}), "simpanan tidak cocok ditolak")

	var archer := new_game()
	archer._shoot(Vector2.ZERO, Vector2.RIGHT, "salju")
	check(archer.s.shots[-1].kind == "salju", "peluru membawa jenis penembak")

	check(Data.CHARS[1].price == 450 and Data.WEAPONS[1].price == 300 and Data.UPGRADES.axe.base == 240 and Data.REVIVE_COST == 200, "harga baru")

	var trip_v11 := Game.new()
	trip_v11.setup(0, 3, {"up": {"pickaxe": 1}}, "jelajah")
	var vein_v11: Dictionary = trip_v11.s.ores[0]
	var veins_v11: int = trip_v11.s.ores.size()
	for i in 20:
		trip_v11.apply({"t": "mine", "id": vein_v11.id, "at": vein_v11.pos})
	check(trip_v11.s.ores.size() == veins_v11 - 1, "tambang jelajah tidak tumbuh lagi")
	trip_v11.s.bag.wood = trip_v11.s.bag_max
	var next_v11: Dictionary = trip_v11.s.ores[0]
	check(trip_v11.s.bag_max == 40 and trip_v11.apply({"t": "mine", "id": next_v11.id, "at": next_v11.pos}) == [{"e": "full"}], "tas penuh menolak hasil")

	var dodge_v11 := new_game()
	var brute_v11 := dodge_v11.spawn_foe("kroco", Vector2(1, 0))
	brute_v11.wake = 0.0
	brute_v11.windup = 0.2
	var got_v11 := dodge_v11.apply({"t": "dash", "at": Vector2.ZERO})
	check(got_v11.size() == 2 and got_v11[1].e == "perfect" and dodge_v11.s.rage == 20.0, "hindar sempurna")
	dodge_v11.s.dash = 0.0
	brute_v11.windup = 0.55
	check(dodge_v11.apply({"t": "dash", "at": Vector2.ZERO}).size() == 1, "hindar terlalu awal")

	for theme in [0, 1, 4]:
		var arena_v11 := Game.new()
		arena_v11.setup(1, 5)
		arena_v11.s.theme = theme
		var boss_v11 := arena_v11.spawn_foe("bos", Vector2(4, 0))
		boss_v11.wake = 0.0
		boss_v11.special = 0.0
		var hurt_v11 := false
		for i in 60:
			for hit_v11 in arena_v11._move_foes(0.05, Vector2.ZERO, false):
				hurt_v11 = hurt_v11 or hit_v11.e == "hurt"
		check(hurt_v11, "jurus bos " + Data.BOSS_CAST[theme])
	var jumper_v11 := new_game()
	jumper_v11.s.theme = 4
	var giant_v11 := jumper_v11.spawn_foe("bos", Vector2(4, 0))
	giant_v11.wake = 0.0
	giant_v11.special = 0.0
	var safe_air := true
	for i in 60:
		for air_v11 in jumper_v11._move_foes(0.05, Vector2.ZERO, true):
			safe_air = safe_air and air_v11.e != "hurt"
	check(safe_air, "gelombang bisa dilompati")

	var fair_v11 := Game.new()
	fair_v11.setup(0, 9, {}, "bertahan")
	fair_v11.s.event_wait = 0.0
	var news_v11 := fair_v11._events(0.1, Vector2.ZERO)
	check(news_v11.size() == 1 and news_v11[0].e == "event", "peristiwa acak muncul")

	var owner_v11 := Meta.load_from({"coins": 5000, "wood": 500, "coal": 100, "gold": 100, "kristal": 30})
	check(Meta.build(owner_v11, "pos", 1000) and Meta.pos_pending(owner_v11, 1000 + 7200) == 24 and Meta.pos_pending(owner_v11, 1000 + 999999) == 96, "pos penebang")
	check(not Meta.cook(owner_v11, "sup") and Meta.build(owner_v11, "dapur", 1000) and Meta.cook(owner_v11, "sup") and not Meta.cook(owner_v11, "sup"), "dapur")
	check(not Meta.toggle_charm(owner_v11, "magnet") and Meta.build(owner_v11, "altar", 1000) and Meta.toggle_charm(owner_v11, "magnet") and Meta.toggle_charm(owner_v11, "kritis") and owner_v11.slots == ["kritis"], "altar satu slot")
	var fed_v11 := Game.new()
	fed_v11.setup(1, 4, owner_v11)
	check(fed_v11.s.regen == 30.0 and fed_v11.s.crit > 0.0, "bekal dan jimat terpakai")

	var chores_v11 := Meta.load_from({})
	var today_v11 := Meta.tasks(chores_v11, "2026-12-17")
	check(today_v11.size() == 3 and Meta.claim_task(chores_v11, today_v11[0]) == 0, "misi harian belum selesai")
	Meta.count(chores_v11, today_v11[0][0], today_v11[0][2])
	check(Meta.claim_task(chores_v11, today_v11[0]) == today_v11[0][3] and Meta.claim_task(chores_v11, today_v11[0]) == 0, "klaim misi harian sekali")

	var rival_v11 := new_game()
	rival_v11.apply({"t": "sabotage", "kind": "beku", "at": Vector2.ZERO})
	for i in 8:
		rival_v11.apply({"t": "struggle"})
	check(rival_v11.s.stuck == 0.0, "lepas dari beku")

	# ---------- v3.12.0 ----------
	var base := {"camp": {"kandang": 3}}
	var make := func(extra: Dictionary, how: String, lv := 1) -> Game:
		var made := Game.new()
		made.setup(lv, 5, base.merged(extra, true), how)
		return made
	var k: Game = make.call({}, "babak")
	k.s.perk = "perisai"
	k.s.safe = 0.0
	check(k._hurt_player(1).e == "block" and k.s.hearts == k.s.max_hearts, "pasif perisai menahan")
	k.s.safe = 0.0
	check(k._hurt_player(1).e == "hurt", "perisai pasif perlu waktu")
	check(make.call({"char": 5}, "babak").s.reach > Data.WEAPONS[3].reach * 1.2 if Data.WEAPONS[3].reach > 3.5 else true, "pasif jauh")
	var hard: Game = make.call({"mods": ["keras", "pacu"]}, "babak")
	check(hard.s.time == Game.TIME - 15.0 and hard.s.coin_mult > 1.8, "tantangan menambah koin dan memangkas waktu")
	var plain: Game = make.call({"mods": ["polos"], "meal": "kopi", "pet": "tupai"}, "babak")
	check(plain.s.meal == "" and plain.s.pet == "" and plain.s.item_wait == INF, "tanpa bekal")
	var profile_m := Meta.load_from({"coins": 1000, "wood": 100, "coal": 100})
	check(not Meta.pick_pet(profile_m, "serigala"), "pet butuh kandang")
	check(Meta.build(profile_m, "kandang", 0) and Meta.pick_pet(profile_m, "tupai"), "kandang membuka pet")
	Meta.gift_pos(profile_m, 10)
	check(Meta.camp_level(profile_m, "pos") == 1 and profile_m.stats.pos == 1, "pos gratis")
	var wolf: Game = make.call({"pet": "serigala"}, "babak")
	var prey := wolf.spawn_foe("golem", Vector2(1, 0))
	prey.wake = 0.0
	wolf.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(prey.hp == prey.max - 1.0, "serigala menggigit")
	var roam: Game = make.call({}, "jelajah", 0)
	roam.s.ores.pop_back()
	roam.s.ores.pop_back()
	Meta.remember_mine(profile_m, roam.s, 1000)
	var refill: Game = make.call({"mined": profile_m.mined, "now": 1100}, "jelajah", 0)
	check(refill.s.ores.size() == Data.JELAJAH_ORES.size() - 2, "tambang belum tumbuh")
	var later: Game = make.call({"mined": profile_m.mined, "now": 1000 + Data.MINED_WAIT}, "jelajah", 0)
	check(later.s.ores.size() == Data.JELAJAH_ORES.size(), "tambang penuh lagi")
	roam.s.bird_wait = 0.0
	roam.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	roam.s.bag.wood = 5
	var sent: Array = roam.apply({"t": "tick", "dt": 0.05, "at": roam.s.bird.pos})
	check(sent.any(func(x): return x.e == "courier"), "kurir burung")
	var co: Game = make.call({"coop": 3}, "buru", 0)
	co.s.hunt.wave = Data.HUNT_WAVES
	co.s.hunt.rest = 0.0
	co.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	var lord: Dictionary = co.s.enemies.filter(func(f): return f.kind == "bos")[0]
	check(is_equal_approx(lord.max, (Data.FOES.bos.hp + 1) * 2.5), "bos co-op lebih kuat")
	co.apply({"t": "allies", "dmg": 5.0, "at": Vector2.ZERO})
	check(is_equal_approx(lord.hp, lord.max - 5.0), "kerusakan teman dihitung")
	co.s.safe = 0.0
	co.s.hearts = 0
	co.apply({"t": "tick", "dt": 0.05, "at": Vector2(20, 0)})
	check(co.s.down > 0.0 and not co.s.over, "pingsan menunggu teman")
	check(co.apply({"t": "lift"})[0].e == "lift" and co.s.hearts == 2, "dibangunkan")
	var done_co: Array = co.apply({"t": "allies", "dmg": 999.0, "at": Vector2.ZERO})
	check(done_co.size() == 1 and done_co[0].e == "kill", "bos kalah bersama")

	var co2: Game = make.call({"coop": 2}, "buru", 0)
	co2.s.hunt.wave = Data.HUNT_WAVES
	co2.s.hunt.rest = 0.0
	co2.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	co2.s.safe = 0.0
	co2.s.hearts = 0
	co2.apply({"t": "tick", "dt": 0.05, "at": Vector2(20, 0)})
	co2.apply({"t": "allies", "dmg": 999.0, "at": Vector2.ZERO})
	var won_down: Array = co2.apply({"t": "tick", "dt": 0.05, "at": Vector2(20, 0)})
	check(won_down.any(func(x): return x.e == "over" and x.stars > 0), "yang pingsan ikut menang")

	var tut: Game = make.call({}, "ajar")
	for oak in tut.s.trees.duplicate():
		tut._fell(oak, oak.pos)
	tut.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(tut.s.step == 1 and tut.s.enemies.size() == 2, "tutorial: musuh")
	tut.s.enemies.clear()
	tut.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	var chief: Dictionary = tut.s.enemies[0]
	tut._hurt_foe(chief, 99.0, Vector2.ZERO)
	check(tut.s.step == 2 and chief.hp == 6.0, "tutorial: bos kebal sampai dihindari")
	chief.pos = Vector2(1, 0)
	chief.windup = 0.2
	tut.apply({"t": "dash", "at": Vector2.ZERO})
	check(tut.s.step == 3 and tut.s.rage == Game.RAGE, "tutorial: hindar sempurna membuka jurus")
	tut.apply({"t": "skill", "at": Vector2.ZERO})
	var ended: Array = tut.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(ended.any(func(x): return x.e == "over"), "tutorial selesai")

	# ---------- v3.13.0: lencana ----------
	var nb := Meta.load_from({})
	var quiet := Meta.notices(nb, "2026-12-17", 100)
	check(quiet.prestasi == 0 and quiet.bekal == 0 and quiet.markas == 0, "lencana kosong di awal")
	nb.stats.stages = 3
	nb.coins = 100000
	nb.camp.pos = 1
	nb.pos_at = 100
	var busy_n := Meta.notices(nb, "2026-12-17", 100 + 3600)
	check(busy_n.prestasi >= 2 and busy_n.bekal == Data.UPGRADES.size() and busy_n.markas == 1, "lencana terisi")
	var before_claim: int = busy_n.prestasi
	for mission in Data.MISSIONS:
		if Meta.claim(nb, mission) > 0:
			break
	check(Meta.notices(nb, "2026-12-17", 100).prestasi <= before_claim, "lencana turun sesudah diambil")

	# ---------- v3.14.0: Pawana, Togar, Golem Akar, Kera Penjarah ----------
	var pawana: Game = make.call({"char": 15}, "babak")
	check(pawana.s.perk == "flora" and pawana.s.jurus == "jerat" and pawana.s.max_hearts == Game.HEARTS and is_equal_approx(pawana.s.damage * 0, 0.0), "pawana: pasif dan jurus")
	pawana.s.rage = 0.0
	pawana.s.theme = 0
	pawana._add_rage(10.0)
	var rage_forest: float = pawana.s.rage
	pawana.s.rage = 0.0
	pawana.s.theme = 1
	pawana._add_rage(10.0)
	check(is_equal_approx(rage_forest, pawana.s.rage * 1.15), "pawana: JURUS 15% lebih cepat di hutan")
	var snare: Game = make.call({"char": 15}, "babak")
	var bound := snare.spawn_foe("pendekar", Vector2(3, 0))
	bound.wake = 0.0
	snare.s.rage = Game.RAGE
	var before_hp: float = bound.hp
	snare.apply({"t": "skill", "at": Vector2.ZERO})
	var hp_after_skill: float = bound.hp
	check(bound.stun >= 3.0 and bound.dot > 3.0, "jerat mengikat musuh")
	for i in 20:
		snare.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 0)})
	check(bound.hp < hp_after_skill and hp_after_skill < before_hp, "jerat melukai sedikit demi sedikit")
	var lucky: Game = make.call({"char": 15}, "babak")
	var wood_total := 0
	for i in 40:
		var oak: Dictionary = lucky.s.trees[0]
		oak.hp = 0.0
		wood_total += lucky._fell(oak, Vector2.ZERO).wood
	check(lucky.s.bag.wood > wood_total, "flora kadang memberi kayu tambahan")

	var togar: Game = make.call({"char": 16}, "babak")
	var plain_hero: Game = make.call({"char": 0}, "babak")
	check(togar.s.bag_max == plain_hero.s.bag_max + 15 and togar.s.max_hearts == plain_hero.s.max_hearts + 1, "togar: tas +15 dan nyawa +1")
	check(togar.s.perk == "tambang" and togar.s.jurus == "seismik" and is_equal_approx(togar.s.damage, 1.8), "togar: pasif dan jurus")
	var pit: Game = make.call({"char": 16, "up": {"pickaxe": 1}}, "babak")
	pit.s.pick = 1
	var boulder: Dictionary = pit.s.ores[0]
	boulder.pos = Vector2(1, 0)
	var boulder_hp: float = boulder.hp
	pit.apply({"t": "mine", "id": boulder.id, "at": Vector2.ZERO})
	check(is_equal_approx(boulder_hp - boulder.hp, 1.3), "togar: tambang 30% lebih kuat")
	var quake: Game = make.call({"char": 16}, "babak")
	var boulders_before: int = quake.s.ores.size()
	var thrown := quake.spawn_foe("kroco", Vector2(2, 0))
	var giant := quake.spawn_foe("akar", Vector2(0, 3))
	thrown.wake = 0.0
	giant.wake = 0.0
	quake.s.rage = Game.RAGE
	for o in quake.s.ores:
		o.pos = Vector2(1, 1)
	var quake_events: Array = quake.apply({"t": "skill", "at": Vector2.ZERO})
	check(quake_events.any(func(e): return e.get("e") == "ore"), "seismik memecah tambang")
	check(thrown.hp <= 0.0 or thrown.pos.x > 3.5, "seismik memental musuh")
	check(is_equal_approx(giant.pos.y, 3.0), "golem akar kebal pental")

	var stomp: Game = make.call({}, "buru")
	var root_golem := stomp.spawn_foe("akar", Vector2(5, 0))
	root_golem.wake = 0.0
	root_golem.special = 0.0
	stomp.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(root_golem.cast.get("type") == "duri", "golem akar menghentak tiap 8 detik")
	var hearts_before: int = stomp.s.hearts
	for i in 25:
		stomp.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	check(stomp.s.hearts == hearts_before - 2, "hentakan bumi mengenai yang diam")
	var jumper: Game = make.call({}, "buru")
	var root_two := jumper.spawn_foe("akar", Vector2(5, 0))
	root_two.wake = 0.0
	root_two.special = 0.0
	jumper.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	for i in 25:
		jumper.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO, "air": true})
	check(jumper.s.hearts == jumper.s.max_hearts, "lompat menghindari hentakan bumi")
	var loot: Game = make.call({}, "buru")
	var dead_golem := loot.spawn_foe("akar", Vector2(1, 0))
	loot._hurt_foe(dead_golem, 99.0, Vector2.ZERO)
	check(loot.s.bag.wood >= 3 and loot.s.bag.coal == 1, "golem akar menjatuhkan kayu dan bara")

	var monkey: Game = make.call({}, "buru")
	var thief := monkey.spawn_foe("kera", Vector2(5, 0))
	thief.wake = 0.0
	for i in 80:
		monkey.apply({"t": "tick", "dt": 0.05, "at": Vector2.ZERO})
	var gap: float = thief.pos.length()
	check(gap > 3.0 and gap < 6.5, "kera berputar menjaga jarak")
	monkey.s.shots.clear()
	monkey.s.bag.coins = 10
	var stolen := false
	for i in 60:
		monkey.s.safe = 0.0
		monkey.s.shots = [{"id": 900 + i, "pos": Vector2(0.3, 0), "vel": Vector2.ZERO, "life": 1.0, "kind": "kera"}]
		if monkey.apply({"t": "tick", "dt": 0.01, "at": Vector2.ZERO}).any(func(e): return e.get("e") == "steal"):
			stolen = true
			break
	check(stolen and monkey.s.bag.coins < 10 and monkey.s.coins.size() > 0, "curi tas menjatuhkan koin")
	var bounty: Game = make.call({}, "buru")
	var dead_monkey := bounty.spawn_foe("kera", Vector2(1, 0))
	bounty._hurt_foe(dead_monkey, 99.0, Vector2.ZERO)
	check(bounty.s.coins.size() >= 2, "kera menjatuhkan koin")

	# ---------- v3.14.1: koin HD ----------
	var disc: Node3D = load("res://barang.gd").coin(0.65)
	check(disc.find_children("*", "MeshInstance3D", true, false).size() == 3, "koin HD: tepi dan dua muka")
	disc.free()

	# ---------- v4.0.0: Ekspedisi ----------
	var ek_round_game := new_game()
	check(ek_round_game.s.half == Vector2(Game.ARENA, Game.ARENA) and ek_round_game.fit(Vector2(50, 0)) == Vector2(Game.ARENA, 0), "arena bulat tetap bulat")
	check(Game.clamp_in(Vector2(18, 40), Vector2(30, -50), 1.0) == Vector2(17, -39) and Game.clamp_in(Vector2(18, 40), Vector2(3, 5)) == Vector2(3, 5), "arena persegi panjang menjepit per sumbu")
	for ex in Data.EXPEDITIONS:
		var ek_depth := Data.exp_depths(Data.EXPEDITIONS.find(ex))
		check(ex.zones.size() >= 5 and ex.zones[-1].type == "bos" and ex.zones[-1].next.is_empty() and ek_depth.all(func(d): return d >= 0), "ekspedisi %s: zona terakhir bos, semua terjangkau" % ex.name)
		check(ex.zones.any(func(z): return z.type == "kemah") and ex.zones.find(ex.zones.filter(func(z): return z.type == "kemah")[0]) < ex.zones.size() - 1, "ekspedisi %s: ada kemah sebelum bos" % ex.name)
		check(ex.zones.all(func(z): return z.theme < Data.THEMES.size() and z.next.all(func(n): return int(n[0]) < ex.zones.size() and int(n[0]) > ex.zones.find(z))), "ekspedisi %s: tujuan gerbang sah" % ex.name)
		check(ex.zones.all(func(z): return not z.has("puzzle") or z.puzzle in Puzzle.HINTS), "ekspedisi %s: teka-teki dikenal" % ex.name)
	var ek_zone := func(zone_id: int, extra := {}, exp_id := 0) -> Game:
		var made := Game.new()
		var prof := {"zone": zone_id}
		prof.merge(extra)
		made.setup(exp_id, 5, prof, "ekspedisi")
		return made
	var ek_gate_zone: Game = ek_zone.call(0)
	check(ek_gate_zone.s.half == Data.EXP_HALF and ek_gate_zone.s.portals.size() == 1 and not ek_gate_zone.s.portals[0].open and ek_gate_zone.s.portals[0].hint != "", "zona gerbang: terkunci sampai kuota")
	for i in 4:
		ek_gate_zone._hurt_foe(ek_gate_zone.spawn_foe("kroco", Vector2.ZERO), 99.0, Vector2.ZERO)
	ek_gate_zone._refresh_gates()
	check(ek_gate_zone.s.portals[0].open, "kuota terpenuhi, gerbang terbuka")
	check(ek_gate_zone.apply({"t": "tick", "dt": 0.1, "at": ek_gate_zone.s.portals[0].pos}).any(func(x): return x.e == "portal" and x.to == 1), "lewat gerbang ke zona berikutnya")
	check(ek_gate_zone.entry(1) != Vector2.ZERO and ek_gate_zone.entry(-1) == Vector2(0, Data.EXP_HALF.y - 7.0), "titik masuk zona")
	# misi kayu
	var ek_quest: Game = ek_zone.call(0)
	check(ek_quest.apply({"t": "talk"})[0].state == 1 and ek_quest.s.npc.state == 1, "NPC: terima misi")
	ek_quest.s.bag.wood = 3
	check(ek_quest.apply({"t": "talk"})[0].has("ready") and ek_quest.s.npc.state == 1, "NPC: kayu kurang, belum selesai")
	ek_quest.s.bag.wood = 12
	var ek_paid := ek_quest.apply({"t": "talk"})
	check(ek_paid[0].state == 2 and ek_quest.s.bag.wood == 2 and ek_quest.s.bag.coins == 80 and ek_quest.s.ores.any(func(o): return o.type == "peti"), "NPC: kayu diserahkan, hadiah diterima")
	check(ek_quest.apply({"t": "talk"}).is_empty() and ek_quest.s.bag.coins == 80, "NPC: hadiah tidak ganda")
	# misi bunuh + ek_camp (zona kemah)
	var ek_camp: Game = ek_zone.call(5)
	ek_camp.apply({"t": "talk"})
	var ek_power := float(ek_camp.s.damage)
	for i in 3:
		ek_camp._hurt_foe(ek_camp.spawn_foe("kera", Vector2(20, 20)), 99.0, Vector2.ZERO)
	var ek_buffed := ek_camp.apply({"t": "talk"})
	check(ek_buffed[0].state == 2 and ek_camp.s.buff and absf(ek_camp.s.damage - ek_power * Data.EXP_BUFF) < 0.001, "NPC: misi bunuh memberi buff serangan")
	ek_camp.s.hearts = 1
	var ek_fired := ek_camp.apply({"t": "tick", "dt": 0.1, "at": ek_camp.s.camp.pos})
	check(ek_fired.any(func(x): return x.e == "camp") and ek_camp.s.hearts == 1 + Data.CAMP_HEAL, "api unggun memulihkan nyawa")
	check(not ek_camp.apply({"t": "tick", "dt": 0.1, "at": ek_camp.s.camp.pos}).any(func(x): return x.e == "camp"), "api unggun hanya sekali")
	check(ek_camp.s.enemies.is_empty() and ek_camp.s.wave_wait == INF, "kemah aman dari gelombang musuh")
	# cabang dan jembatan kayu
	var ek_fork: Game = ek_zone.call(1)
	check(ek_fork.s.portals.size() == 3 and ek_fork.s.portals[0].open and not ek_fork.s.portals[1].open and ek_fork.s.portals[1].cost == 5, "cabang: jalur atas bebas, jembatan perlu kayu")
	ek_fork.s.bag.wood = 6
	ek_fork._refresh_gates()
	check(ek_fork.s.portals[1].open and ek_fork.apply({"t": "tick", "dt": 0.1, "at": ek_fork.s.portals[1].pos}).any(func(x): return x.e == "portal" and x.to == 3) and ek_fork.s.bag.wood == 1, "jembatan memakai 5 kayu")
	# teka-teki membuka gerbang
	var ek_temple: Game = ek_zone.call(4)
	check(not ek_temple.s.portals[0].open, "kuil: gerbang terkunci")
	for n in ek_temple.s.puzzle.seq:
		ek_temple.apply({"t": "use", "id": n, "at": ek_temple.s.puzzle.objects[n].pos})
	ek_temple._refresh_gates()
	check(ek_temple.s.puzzle.solved and ek_temple.s.portals[0].open, "kuil: teka-teki selesai membuka gerbang")
	var ek_solved_again: Game = ek_zone.call(4, {"exp": {"0": {"zone": 4, "ckpt": 0, "done": false, "seen": [0], "zones": {"4": {"solved": true}}}}})
	check(ek_solved_again.s.puzzle.solved and ek_solved_again.s.portals[0].open, "teka-teki yang sudah selesai tersimpan")
	# Pintu Retak
	var ek_secret: Game = ek_zone.call(2)
	var ek_crack: Dictionary = ek_secret.s.ores.filter(func(o): return o.type == "retak")[0]
	ek_secret.s.pick = 0
	check(ek_secret.apply({"t": "mine", "id": ek_crack.id, "at": ek_crack.pos})[0].e == "need_pickaxe", "Pintu Retak: tanpa beliung ditolak")
	ek_secret.s.pick = 1
	check(ek_secret.apply({"t": "mine", "id": ek_crack.id, "at": ek_crack.pos})[0].e == "need_pickaxe", "Pintu Retak: beliung Lv 1 ditolak")
	ek_secret.s.pick = 2
	var ek_opened := []
	for i in 12:
		ek_opened = ek_secret.apply({"t": "mine", "id": ek_crack.id, "at": ek_crack.pos})
		if ek_opened[0].e == "ore":
			break
	check(ek_opened[0].e == "ore" and ek_opened[0].secret and ek_secret.s.bag.kristal == 3 and ek_secret.s.secret, "Pintu Retak: beliung Lv 2 membuka ruang rahasia")
	var ek_miner: Game = ek_zone.call(2)
	ek_miner.s.pick = 1
	ek_miner.s.perk = "tambang"
	var ek_miner_crack: Dictionary = ek_miner.s.ores.filter(func(o): return o.type == "retak")[0]
	check(ek_miner.apply({"t": "mine", "id": ek_miner_crack.id, "at": ek_miner_crack.pos})[0].e == "mine", "Pintu Retak: pasif tambang (Togar) boleh")
	var ek_bombed: Game = ek_zone.call(2)
	ek_bombed._use_item("bom", ek_bombed.s.ores.filter(func(o): return o.type == "retak")[0].pos)
	check(not ek_bombed.s.ores.any(func(o): return o.type == "retak") and ek_bombed.s.bag.kristal == 3, "Pintu Retak: bom memecahkannya")
	var ek_opened_before: Game = ek_zone.call(2, {"exp": {"0": {"zone": 2, "ckpt": 0, "done": false, "seen": [0], "zones": {"2": {"secret": true}}}}})
	check(not ek_opened_before.s.ores.any(func(o): return o.type == "retak"), "ruang rahasia yang sudah dibuka tidak muncul lagi")
	# bos terakhir menamatkan ekspedisi
	var ek_finale: Game = ek_zone.call(6)
	for i in 40:
		ek_finale.s.hearts = ek_finale.s.max_hearts
		ek_finale.apply({"t": "tick", "dt": 0.5, "at": Vector2.ZERO})
		if ek_finale.s.enemies.any(func(f): return f.kind == "bos"):
			break
	var ek_final_boss: Dictionary = ek_finale.s.enemies.filter(func(f): return f.kind == "bos")[0]
	ek_finale._hurt_foe(ek_final_boss, 999.0, Vector2.ZERO)
	var ek_ended := ek_finale.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(ek_finale.s.cleared and ek_finale.s.over and ek_ended.any(func(x): return x.e == "over" and not x.fainted), "bos kalah: ekspedisi tamat")
	check(ek_finale.s.ores.filter(func(o): return o.type == "peti").size() >= 3, "bos menjatuhkan peti harta")
	# profil
	var ek_fresh := Meta.load_from({})
	check(ek_fresh.exp.is_empty() and Meta.expedition(ek_fresh, 0).zone == 0 and not Meta.expedition_open(ek_fresh, 1) and Meta.expedition_open(ek_fresh, 0), "profil lama tanpa ekspedisi tetap termuat")
	Meta.expedition(ek_fresh, 0).done = true
	check(Meta.expedition_open(ek_fresh, 1) and not Meta.expedition_open(ek_fresh, 2), "menamatkan ekspedisi membuka berikutnya")
	check(trip.s.portals.all(func(x): return x.label == Data.MAPS[x.id].name), "portal Teka-teki Rimba tetap berlabel nama peta")

	# ---------- v4.1.0: mabar sama di semua HP ----------
	var race_a := Game.new()
	var race_b := Game.new()
	race_a.setup(3, 4242, {}, "babak")
	race_b.setup(3, 4242, {}, "babak")
	var spots_a := []
	var spots_b := []
	for i in 120:  # pemain A diam di tengah dan menebang (memakai undian acak biasa), B berjalan jauh dan tidak menebang
		race_a.apply({"t": "tick", "dt": 0.5, "at": Vector2.ZERO})
		race_b.apply({"t": "tick", "dt": 0.5, "at": Vector2(9, -9)})
		if i % 7 == 0:
			race_a.rng.randf()
			race_a.rng.randf()
		for foe_a in race_a.s.enemies:
			spots_a.append(foe_a.kind)
		for foe_b in race_b.s.enemies:
			spots_b.append(foe_b.kind)
		race_a.s.hearts = 5
		race_b.s.hearts = 5
		race_a.s.enemies.clear()  # kalahkan semuanya supaya gelombang tetap sama
		race_b.s.enemies.clear()
	spots_a = spots_a.filter(func(k): return k != "bos")  # waktu bos bisa bergeser karena denda waktu tiap pemain
	spots_b = spots_b.filter(func(k): return k != "bos")
	check(spots_a.size() > 10 and spots_a.slice(0, 9) == spots_b.slice(0, 9), "lomba mabar: urutan jenis musuh sama walau pemain beda")
	var watcher := Game.new()
	watcher.setup(3, 4242, {"watch": true}, "babak")
	for i in 40:
		watcher.apply({"t": "tick", "dt": 0.5, "at": Vector2.ZERO})
	check(watcher.s.enemies.is_empty() and watcher.s.time == INF and not watcher.s.over, "penonton: tanpa musuh dan tanpa batas waktu")
	var Mabar2 = load("res://mabar.gd")
	check(Mabar2.clean({"watch": true}).watch and not Mabar2.clean({}).watch, "kursi penonton dikenali")

	var Pz = load("res://puzzle.gd")
	for kind in ["urutan", "tuas", "angka", "balok", "kunci"]:
		var inf: Dictionary = Pz.INFO.get(kind, {})
		check(Pz.HINTS.has(kind) and inf.has("title") and inf.has("sign") and inf.get("steps", []).size() >= 3 and inf.has("tip"), "info teka-teki lengkap: " + kind)

	check(load("res://world.gd").WEATHER.size() == load("res://data.gd").THEMES.size(), "tiap tema punya cuaca")

	# musuh bersama mabar: host memegang, tamu mengikuti
	var G = load("res://game.gd")
	var host = G.new()
	host.setup(3, 77, {}, "babak")
	host.s.sync = true
	var guest = G.new()
	guest.setup(3, 77, {}, "babak")
	guest.s.sync = true
	guest.s.puppet = true
	for i in 40:
		guest.apply({"t": "tick", "dt": 0.5, "at": Vector2.ZERO})
	check(guest.s.enemies.is_empty(), "mabar: tamu tidak memunculkan musuh sendiri")
	var mf: Dictionary = host.spawn_foe("golem", Vector2(3, 0))
	mf.wake = 0.0
	guest.net_apply({"ev": [], "foes": host.foes_packet()}, "h", "g1", Vector2.ZERO, false)
	check(guest.s.enemies.size() == 1 and guest.s.enemies[0].id == mf.id and guest.s.enemies[0].pos == mf.pos, "mabar: potret host sampai di tamu")
	guest._hurt_foe(guest.s.enemies[0], 99.0, Vector2.ZERO)
	check(guest.s.enemies.size() == 1 and guest.outbox.size() == 1 and guest.s.kills == 0, "mabar: pukulan tamu dikirim, belum dapat hadiah")
	var seen: Array = host.net_apply({"ev": guest.outbox}, "g1", "h", Vector2.ZERO, false)
	check(host.s.enemies.is_empty() and host.s.kills == 0 and seen.any(func(e): return e.e == "gone_foe"), "mabar: host menerapkan pukulan tamu tanpa mengambil hadiah")
	var got: Array = guest.net_apply({"ev": host.outbox, "foes": host.foes_packet()}, "h", "g1", Vector2.ZERO, false)
	check(guest.s.kills == 1 and guest.s.enemies.is_empty() and got.any(func(e): return e.e == "kill"), "mabar: hadiah untuk pemukul terakhir")
	host.targets = [Vector2(10, 0)]
	check(host._aim_at({"pos": Vector2(9, 0)}, Vector2.ZERO) == Vector2(10, 0) and host._aim_at({"pos": Vector2(1, 0)}, Vector2.ZERO) == Vector2.ZERO, "mabar: musuh mengejar pemain terdekat")
	host.s.away = true
	check(host._hurt_player(1).is_empty() and host._aim_at({"pos": Vector2(1, 0)}, Vector2.ZERO) == Vector2(10, 0), "mabar: host yang jeda tidak disasar")
	host.s.away = false
	guest.net_apply({"ev": [{"k": "shoot", "from": Vector2(INF, 0), "dir": "x"}, 5], "foes": [[1, "naga"], "rusak"]}, "h", "g1", Vector2.ZERO, false)
	check(guest.s.enemies.is_empty(), "mabar: data rusak diabaikan")
	var sf: Dictionary = host.spawn_foe("golem", Vector2(3, 0))
	host.net_apply({"ev": [{"k": "hit", "id": sf.id, "dmg": 0.5, "stun": 3.5, "dot": 3.5, "at": Vector2.ZERO}, {"k": "freeze"}]}, "g1", "h", Vector2.ZERO, false)
	check(sf.stun == 3.5 and sf.dot == 3.5 and host.s.frozen == 5.0, "mabar: pingsan jurus dan jam beku tamu sampai ke host")
	var solo = G.new()
	solo.setup(3, 0, {}, "babak")
	check(solo._aim_at({"pos": Vector2.ZERO}, Vector2(2, 2)) == Vector2(2, 2) and not solo.s.sync, "solo tidak berubah")

	# simpanan aman: file rusak memakai cadangan
	var Sfx_ = load("res://sfx.gd")
	var path := "user://uji_simpan.cfg"
	for extra in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + extra)
	var kotak := ConfigFile.new()
	kotak.set_value("opt", "profile", {"coins": 7})
	Sfx_.write_cfg(path, kotak)
	kotak.set_value("opt", "profile", {"coins": 9})
	Sfx_.write_cfg(path, kotak)
	check(Sfx_.read_cfg(path)[0].get_value("opt", "profile").coins == 9 and not Sfx_.read_cfg(path)[1], "simpan: baca file utama")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("[opt]\nprofile={\"coins\": ")
	broken.close()
	var got_cfg: Array = Sfx_.read_cfg(path)
	check(got_cfg[1] and got_cfg[0].get_value("opt", "profile").coins == 7, "simpan: file rusak memakai cadangan")
	Sfx_.write_cfg(path, got_cfg[0])
	check(Sfx_.read_cfg(path + "")[0].get_value("opt", "profile").coins == 7, "simpan: file rusak tidak menimpa cadangan")
	for extra in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + extra)
	check(load("res://meta.gd").load_from({"coins": 5}).ver == 1, "simpan lama tanpa versi tetap terbaca")

	# level akun dan pohon skill
	var Mt = load("res://meta.gd")
	var lama_: Dictionary = Mt.load_from({"stats": {"fall": 50, "kills": 20, "bosses": 1}})
	check(lama_.xp == 255 and Mt.level_of(lama_) == 2 and lama_.skills.is_empty(), "level: pemain lama dapat EXP dari statistik")
	var baru_: Dictionary = Mt.fresh()
	check(Mt.level_of(baru_) == 1 and not Mt.learn(baru_, "kuat"), "level: tanpa poin tidak bisa belajar")
	Mt.gain_xp(baru_, 300)
	check(Mt.level_of(baru_) == 3 and Mt.points(baru_) == 2 and baru_.coins == 50 * 2 + 50 * 3, "level: naik dua tingkat dapat koin dan poin")
	check(Mt.learn(baru_, "kuat") and Mt.learn(baru_, "kuat") and not Mt.learn(baru_, "lari") and Mt.points(baru_) == 0, "skill: poin terpakai")
	check(not Mt.reset_skills(baru_) and Mt.points(baru_) == 0, "skill: reset butuh koin")
	baru_.coins = 300
	check(Mt.reset_skills(baru_) and Mt.points(baru_) == 2 and baru_.coins == 0, "skill: reset mengembalikan poin")
	var polos_ = G.new()
	polos_.setup(3, 0, Mt.fresh(), "babak")
	var jago: Dictionary = Mt.fresh()
	jago.skills = {"kuat": 3, "lari": 2, "tas": 3, "tepat": 99}
	var terlatih = G.new()
	terlatih.setup(3, 0, jago, "babak")
	check(is_equal_approx(terlatih.s.damage, polos_.s.damage * 1.12) and is_equal_approx(terlatih.s.speed, polos_.s.speed * 1.06) and terlatih.s.bag_max == polos_.s.bag_max + 15 and terlatih.s.sk.tepat == 3, "skill: efek terpasang dan level dibatasi")
	var buku_: Dictionary = Mt.fresh()
	var jalan_ := {"mode": "tualang", "felled": 10, "bosses": 1, "kills": 4, "score": 0, "bag": {"coins": 0, "wood": 0, "coal": 0, "gold": 2, "kristal": 0}, "level": 1}
	Mt.bank(buku_, jalan_, 0, "2026-12-18")
	check(buku_.xp == 20 + 55 + 20 + 4, "level: EXP dari hasil ronde")
	jalan_.kills = 0
	jalan_.bag.gold = 0
	Mt.bank(buku_, jalan_, 0, "2026-12-18")
	check(buku_.xp == 99, "level: setor kedua tidak menghitung ulang")

	# bos bertahap: fase amarah
	var gelanggang = G.new()
	gelanggang.setup(3, 5, {}, "babak")
	gelanggang.s.theme = 4
	var raja: Dictionary = gelanggang.spawn_foe("bos", Vector2(6, 0))
	raja.wake = 0.0
	raja.theme = 4
	gelanggang._move_foes(0.1, Vector2.ZERO, false)
	check(not raja.get("rage", false), "bos: belum mengamuk saat nyawa penuh")
	raja.hp = raja.max * 0.4
	var marah_: Array = gelanggang._move_foes(0.1, Vector2.ZERO, false)
	var again_: Array = gelanggang._move_foes(0.1, Vector2.ZERO, false)
	check(raja.rage and marah_.filter(func(e): return e.e == "rage").size() == 1 and again_.filter(func(e): return e.e == "rage").is_empty(), "bos: mengamuk tepat sekali")
	raja.cast = {}
	gelanggang._start_cast(raja, Vector2.ZERO)
	check(raja.special == 5.0 and raja.cast.again == 1 and is_equal_approx(raja.cast.left, 0.9 * 0.75), "bos: jurus lebih sering, cepat, dua cincin")
	var cincin_ := 0
	for i in 200:
		if raja.cast.is_empty():
			break
		gelanggang._casting(raja, 0.05, Vector2(30, 30), false)
		if not raja.cast.is_empty() and raja.cast.again == 0:
			cincin_ = 1
	check(cincin_ == 1 and raja.cast.is_empty(), "bos: cincin kedua lalu selesai")
	raja.theme = 0
	gelanggang._start_cast(raja, Vector2.ZERO)
	var tujuan2: Vector2 = raja.cast.again[0]
	gelanggang._casting(raja, 1.0, Vector2(30, 30), false)
	check(raja.cast.type == "terjang" and raja.cast.to == tujuan2, "bos: seruduk bolak-balik")
	gelanggang._casting(raja, 1.0, Vector2(30, 30), false)
	check(raja.cast.is_empty(), "bos: seruduk kedua selesai")
	raja.theme = 1
	gelanggang._start_cast(raja, Vector2.ZERO)
	check(raja.cast.spots.size() >= 7, "bos: cincin meteor")
	gelanggang._reward(raja, 1.0)
	var kantong_taring: Dictionary = Mt.fresh()
	gelanggang.s.bag.coins = 0
	Mt.bank(kantong_taring, gelanggang.s, 0, "2026-12-18")
	check(kantong_taring.taring == 2 and gelanggang.s.taring == 0, "bos: taring masuk gudang sekali")

	# Bengkel
	var pandai: Dictionary = Mt.fresh()
	pandai.wood = 30
	pandai.coal = 5
	check(not Mt.craft(pandai, "obat") and pandai.wood == 30, "bengkel: butuh bangunan dulu")
	pandai.camp = {"bengkel": 1}
	check(Mt.craft(pandai, "obat") and pandai.kit.obat == 1 and pandai.wood == 0 and pandai.coal == 0, "bengkel: bayar dan dapat satu")
	check(not Mt.craft(pandai, "obat") and pandai.kit.obat == 1, "bengkel: bahan habis tidak bisa lagi")
	var harga_awal: int = Mt.price(pandai, "axe")
	pandai.asah = 1
	pandai.coins = 1000
	check(Mt.price(pandai, "axe") == int(harga_awal * 0.7) and Mt.upgrade(pandai, "axe") and pandai.asah == 0 and pandai.coins == 1000 - int(harga_awal * 0.7), "bengkel: batu asah memotong harga sekali")
	pandai.camp = {"bengkel": 3, "altar": 1}
	check(not Mt.toggle_charm(pandai, "taring"), "bengkel: Jimat Taring tidak bisa dari altar")
	pandai.taring = 12
	pandai.gold = 40
	pandai.kristal = 10
	check(Mt.craft(pandai, "taring") and not Mt.craft(pandai, "taring") and pandai.taring == 6 and Mt.toggle_charm(pandai, "taring"), "bengkel: jimat dibuat sekali lalu dipasang")
	var pandai_hero = G.new()
	pandai_hero.setup(3, 0, pandai, "babak")
	var raksasa: Dictionary = pandai_hero.spawn_foe("bos", Vector2.ZERO)
	var nyawa_awal: float = raksasa.hp
	pandai_hero._hurt_foe(raksasa, 2.0, Vector2.ONE)
	check(is_equal_approx(nyawa_awal - raksasa.hp, 2.3), "bengkel: jimat menambah 15% ke bos")

	# Gua Rahasia
	var urutan_gua: Array = G.gua_order(42)
	check(urutan_gua.size() == 5 and urutan_gua[4] == "bos" and urutan_gua == G.gua_order(42) and ["gelombang", "jebakan", "teka", "harta"].all(func(x): return x in urutan_gua), "gua: lima ruang, bos terakhir, urutan dari benih")
	var gua_uji = {}
	for i in 5:
		var ruang_uji = G.new()
		ruang_uji.setup(1, 0, {"room": i, "gua_seed": 42}, "gua")
		gua_uji[ruang_uji.s.gua.type] = ruang_uji
	check(gua_uji.size() == 5 and gua_uji.bos.s.portals.is_empty() and gua_uji.bos.s.enemies.size() == 1 and gua_uji.bos.s.enemies[0].max > 1.0, "gua: tiap ruang tersusun")
	var penjaga = gua_uji.gelombang
	check(not penjaga.s.portals[0].open, "gua: gerbang penjaga tertutup")
	for round_ in 2:
		penjaga.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 11)})
		check(penjaga.s.enemies.size() == 4, "gua: gelombang %d di tingkat Normal" % (round_ + 1))
		penjaga.s.enemies.clear()
	penjaga.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 11)})
	check(penjaga.room_clear() and penjaga.s.portals[0].open, "gua: gerbang terbuka sesudah dua gelombang")
	var lorong = gua_uji.jebakan
	var petak: Vector2 = lorong.s.gua.traps[0].pos
	var nyawa_duri: int = lorong.s.hearts
	lorong._traps(lorong.s.gua.traps, 1.3, petak, true)
	check(lorong.s.hearts == nyawa_duri, "gua: lompat lolos dari duri")
	lorong._traps(lorong.s.gua.traps, load("res://data.gd").TRAP_PERIOD, petak, false)
	check(lorong.s.hearts == nyawa_duri - 1, "gua: duri melukai yang berdiri")
	check(not gua_uji.teka.s.portals[0].open and gua_uji.harta.s.portals[0].open, "gua: teka-teki mengunci, harta tidak")
	var sarang = gua_uji.bos
	sarang._hurt_foe(sarang.s.enemies[0], 9999.0, Vector2.ZERO)
	var akhir_gua: Array = sarang.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO})
	check(sarang.s.cleared and akhir_gua.any(func(e): return e.e == "over" and e.stars > 0), "gua: bos tumbang berarti tamat")
	var pendaki: Dictionary = Mt.fresh()
	check(not Mt.gua_open(pendaki), "gua: terkunci sebelum Ekspedisi tamat")
	check(Mt.gua_clear(pendaki, 2, 90) == 600 and Mt.gua_clear(pendaki, 2, 120) == 600 and pendaki.gua.best2 == 90 and pendaki.gua.cleared == 2 and pendaki.taring == 4, "gua: hadiah dan waktu tercepat")

	var half_save: Dictionary = Mt.load_from({"exp": {"0": {"done": true}}})
	check(Mt.expedition(half_save, 0).done and Mt.expedition(half_save, 0).zone == 0 and Mt.expedition(half_save, 0).zones is Dictionary, "simpanan ekspedisi setengah rusak dilengkapi")

	var Suara = load("res://sfx.gd")
	check(Suara.gfx_low({"gfx": 1, "lite": false}) and Suara.gfx_low({"gfx": 0, "lite": true}) and not Suara.gfx_low({"gfx": 3, "lite": true}), "mode grafis menentukan hemat atau tidak")
	check(Suara.fps_cap({"cap": 0, "cap30": true}) == 30 and Suara.fps_cap({"cap": 0, "cap30": false}) == 60 and Suara.fps_cap({"cap": 120, "cap30": true}) == 120, "batas FPS, termasuk simpanan lama")
	check(Suara.fps_floor(120) == 54 and Suara.fps_floor(60) == 54 and Suara.fps_floor(30) == 27, "ambang turun grafis")
	check(is_equal_approx(Suara.scale_3d(1.0, 810, 1080), 0.75) and Suara.scale_3d(0.7, 810, 720) == 0.7, "resolusi 3D dibatasi di layar besar saja")
	var tegak: Transform2D = Suara.safe_fit(Vector2(800, 1778), Vector2(1080, 2400), Rect2(0, 100, 1080, 2250), Vector2(1080, 2400))
	check(tegak.origin.y > 0.0 and tegak.origin.y + 1778.0 * tegak.get_scale().y <= 1778.0 - 36.0, "potret: tampilan turun dari poni dan naik dari garis gestur")
	var cfg_lama := ConfigFile.new()
	cfg_lama.set_value("opt", "lite", true)
	check(Suara.old_gfx(cfg_lama, 0) == 1 and Suara.old_gfx(ConfigFile.new(), 9) == 3, "pilihan grafis hemat lama jadi Hemat")
	var pas: Transform2D = Suara.safe_fit(Vector2(1600, 720), Vector2(2400, 1080), Rect2(90, 0, 2310, 1080), Vector2(2400, 1080))
	check(is_equal_approx((pas * Vector2.ZERO).x, 60.0) and is_equal_approx((pas * Vector2(1600, 0)).x, 1540.0), "tombol menjauhi poni di kedua sisi")
	check(Suara.safe_fit(Vector2(1280, 720), Vector2(1280, 720), Rect2(0, 0, 1280, 720), Vector2(1280, 720)) == Transform2D.IDENTITY, "tanpa poni tampilan tidak diubah")

	var Regu = load("res://mabar.gd")
	var kursi := {"h": Regu.clean({"ip": ""}), "a": Regu.clean({"ip": "10.0.0.2", "order": 2}), "b": Regu.clean({"ip": "10.0.0.3", "order": 1, "watch": true}), "c": Regu.clean({"ip": "10.0.0.4", "order": 3})}
	check(Regu.heir(kursi, "h") == "a", "host baru = pemain paling lama, penonton belakangan")
	check(Regu.heir({"h": kursi.h}, "h") == "", "tanpa calon tidak ada host baru")
	check(Regu.heir({"h": kursi.h, "b": kursi.b}, "h") == "b", "penonton jadi host bila tidak ada pemain lain")
	var warisan = G.new()
	warisan.setup(3, 7, {}, "babak")
	warisan.s.puppet = true
	warisan.s.time = 10.0
	warisan.spawn_foe("bos", Vector2(3, 3)).id = 500
	warisan.take_over()
	check(not warisan.s.puppet and warisan.s.next_id >= 500 and warisan.s.boss_done, "mengambil alih musuh: id tidak bentrok, bos tidak dobel")

	var kebun: Dictionary = Mt.load_from({"coins": 1000, "camp": {"kebun": 1, "pos": 10}, "pos_at": 1000})
	check(not Mt.plant(kebun, "obat", 1000) and Mt.plant(kebun, "kayu", 1000) and not Mt.plant(kebun, "kayu", 1000), "kebun: bibit sesuai level, satu tanaman sekali")
	check(Mt.garden_left(kebun, 1000) == 7200 and Mt.harvest(kebun, 8199).is_empty(), "belum waktunya tidak bisa dipanen")
	check(Mt.harvest(kebun, 8200).wood == 30 and kebun.wood == 30 and Mt.garden_left(kebun, 8200) == -1, "panen menambah kayu")
	Mt.collect(kebun, 1000 + 99 * 3600)
	check(kebun.wood == 30 + 160 and kebun.coal == 40, "pekerja dibatasi 8 jam: 160 kayu, 40 bara di Pos level 10")
	check(Mt.load_from({"garden": {"crop": "hilang"}}).garden.is_empty(), "tanaman tak dikenal diabaikan")
	check(Suara.night_amount(2, 23, 0.0) == 0.0 and Suara.night_amount(0, 23, 0.0) == 1.0 and Suara.night_amount(1, 12, 0.0) == 0.0 and Suara.night_amount(1, 12, 120.0) == 1.0, "tiga pilihan siang-malam")

	var dusun = G.new()
	dusun.setup(0, 5, {}, "desa")
	for i in 200:
		dusun.apply({"t": "tick", "dt": 0.5, "at": Vector2.ZERO, "air": false})
	check(dusun.s.enemies.is_empty() and dusun.s.trees.is_empty() and not dusun.s.over and dusun.s.half == Vector2(12, 12), "desa aman: tanpa musuh, tanpa waktu habis")

	var titan = G.new()
	titan.setup(0, 5, {"now": 604800 * 2 + 5}, "raya")
	var bos_raya: Dictionary = titan.s.enemies[0]
	check(titan.s.theme == 2 and bos_raya.max == 220.0 and titan.s.raya.phase == 1, "bos raya minggu ini, fase 1")
	bos_raya.hp = 60.0
	bos_raya.wake = 99.0
	titan.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 8), "air": false})
	check(titan.s.raya.phase == 3 and titan.s.raya.traps.size() == 12 and titan.s.enemies.size() == 4, "fase 3: duri dan anak buah")
	titan.s.enemies.clear()
	titan.apply({"t": "tick", "dt": 0.1, "at": Vector2(0, 8), "air": false})
	check(titan.s.over and titan.s.raya.won and titan.s.raya.part == 1.0, "bos raya tumbang")
	var penantang: Dictionary = Mt.load_from({})
	var upah_raya: Dictionary = Mt.raya_reward(penantang, 0.5, "h1", 2)
	check(upah_raya.taring == 3 and upah_raya.kristal == 2 and penantang.coins == 150 and penantang.title == "", "hadiah setengah")
	upah_raya = Mt.raya_reward(penantang, 1.0, "h1", 2)
	check(upah_raya.taring == 0 and upah_raya.coins == 75 and penantang.title != "", "hari yang sama: seperempat koin saja, gelar tetap didapat")
	Mt.raya_reward(penantang, 0.05, "h2", 2)
	check(penantang.raya.day == "h1", "percobaan gagal total tidak menghabiskan jatah")

	var teks_mode: Dictionary = load("res://data.gd").MODE_INFO
	var kartu := ["babak", "buru", "jelajah", "teka", "ekspedisi", "gua", "bertahan", "mabar", "raya", "desa"]
	check(kartu.all(func(k): return teks_mode.has(k) and teks_mode[k].size() >= 3 and ResourceLoader.exists("res://icons/mode/%s.jpg" % k)), "tiap kartu mode punya penjelasan")

	var lemah = load("res://game.gd").new()
	lemah.setup(0, 5, {"now": 604800 * 2 + 5}, "raya")
	var bos_lemah := {}
	for i in 100:
		lemah.apply({"t": "tick", "dt": 0.1, "at": Vector2(12, 12)})
		for musuh_lemah in lemah.s.enemies:
			if musuh_lemah.kind == "bos":
				bos_lemah = musuh_lemah
		if not bos_lemah.is_empty():
			break
	lemah.s.raya.casting = true
	bos_lemah.cast = {}
	lemah._raya(0.1, Vector2(12, 12), false)
	check(float(bos_lemah.get("open", 0.0)) > 2.0, "titik lemah terbuka sesudah jurus")
	var nyawa_bos: float = bos_lemah.hp
	lemah._hurt_foe(bos_lemah, 1.0, Vector2.ZERO)
	check(is_equal_approx(nyawa_bos - bos_lemah.hp, 2.0) and lemah.s.raya.weak == 1 and is_equal_approx(lemah.s.raya.dmg, 2.0), "pukulan titik lemah dua kali")
	lemah._raya(3.0, Vector2(12, 12), false)
	nyawa_bos = bos_lemah.hp
	lemah._hurt_foe(bos_lemah, 1.0, Vector2.ZERO)
	check(is_equal_approx(nyawa_bos - bos_lemah.hp, 1.0), "titik lemah tertutup lagi")
	var juara_lemah: Dictionary = load("res://meta.gd").load_from({})
	var MetaLemah = load("res://meta.gd")
	check(MetaLemah.raya_reward(juara_lemah, 1.0, "a", 0, 90.0).record and not MetaLemah.raya_reward(juara_lemah, 1.0, "b", 0, 120.0).record and MetaLemah.raya_reward(juara_lemah, 1.0, "c", 0, 60.0).record and is_equal_approx(juara_lemah.raya.fast, 60.0), "rekor tercepat World Boss")

	var MetaTeman = load("res://meta.gd")
	check(MetaTeman.friend_lines({"name": "A"}).is_empty() and MetaTeman.friend_lines({"level": 3, "stage": 4, "title": "Penakluk Salju"})[0] == "Level 3  ·  Penakluk Salju", "baris profil teman")

	var MetaKabar = load("res://meta.gd")
	check(MetaKabar.level_news(3, 4, true) == "" and MetaKabar.level_news(3, 4, false).begins_with("Naik ke level 4"), "kabar level ditahan selama layar hasil")
	check(MetaKabar.level_news(3, 6, false) == "Naik ke level 6! +3 poin skill" and MetaKabar.level_news(6, 6, false) == "", "beberapa level tidak hilang dan tidak dobel")
	check(MetaKabar.raya_percent(0.0) == [0, 100] and MetaKabar.raya_percent(0.7) == [70, 30] and MetaKabar.raya_percent(0.999) == [99, 1] and MetaKabar.raya_percent(1.0) == [100, 0], "persen kerusakan dan sisa")
	check(load("res://data.gd").raya_name(4) == "Raja " + load("res://data.gd").THEMES[4].name, "satu nama World Boss")
	var raja_uji = load("res://game.gd").new()
	raja_uji.setup(0, 5, {"now": 604800 * 2 + 5}, "raya")
	var badan_uji := {}
	var buka_saat_jurus_uji := false
	var total_luka_uji := 0.0
	var minta_uji := false
	for n_uji in 3000:
		for kejadian_uji in raja_uji.apply({"t": "tick", "dt": 0.05, "at": Vector2(12, 12)}):
			minta_uji = minta_uji or kejadian_uji.e == "weak"
		raja_uji.s.hearts = raja_uji.s.max_hearts
		for musuh_uji in raja_uji.s.enemies:
			if musuh_uji.kind == "bos":
				badan_uji = musuh_uji
		if not badan_uji.is_empty():
			if not badan_uji.cast.is_empty() and float(badan_uji.get("open", 0.0)) > 0.0:
				buka_saat_jurus_uji = true
			if n_uji % 20 == 0 and badan_uji.hp > 40.0:
				var dulu_uji: float = badan_uji.hp
				raja_uji._hurt_foe(badan_uji, 1.0, Vector2.ZERO)
				total_luka_uji += dulu_uji - badan_uji.hp
	check(minta_uji and not buka_saat_jurus_uji, "titik lemah tidak pernah bersamaan dengan jurus")
	check(total_luka_uji > 0.0 and is_equal_approx(raja_uji.s.raya.dmg, total_luka_uji) and badan_uji.hp >= 0.0, "statistik kerusakan sama dengan nyawa yang hilang")

	var Jaringan = load("res://net.gd")
	check(Jaringan.room_problem(7301) == "" and Jaringan.room_problem(null).begins_with("Room tidak") and Jaringan.room_problem(7302).begins_with("Versi") and Jaringan.room_problem(2).begins_with("Itu bukan"), "pesan room online")
	var sambung = Jaringan.new()
	var pesan_gagal := []
	sambung.failed.connect(func(t): pesan_gagal.append(t))
	sambung.online_join("12")
	check(sambung.backend == "" and pesan_gagal.size() == 1, "kode room salah tidak membuka sambungan")
	sambung._begin()
	sambung._process(25.0)
	check(sambung.backend == "" and sambung.writer == null and sambung.reader == null and pesan_gagal[-1].begins_with("Koneksi timeout"), "timeout membersihkan sambungan")
	sambung._process(1.0)
	check(pesan_gagal.size() == 2 and sambung.code == "", "sesudah keluar tidak ada kabar lagi")
	sambung.free()

	var Ruang = load("res://mabar.gd")
	var ruang = Ruang.new()
	ruang.net = Jaringan.new()
	var kabar := []
	ruang.net.failed.connect(func(t): kabar.append(t))
	ruang.net.backend = "online"
	ruang._process(Jaringan.JOIN_WAIT + 1.0)
	check(ruang.net.backend == "" and kabar.size() == 1 and kabar[0].begins_with("Host tidak menjawab"), "tamu tidak menunggu host selamanya")
	ruang.migrating = true
	ruang.seats = {"x": {}}
	ruang.leave()
	check(ruang.seats.is_empty() and not ruang.migrating and ruang.attempts.is_empty() and not ruang.busy() and ruang.unseated == 0.0, "keluar room membersihkan keadaan")
	ruang._process(60.0)
	check(kabar.size() == 1, "sesudah keluar room tidak ada timer yang menyala")
	ruang.net.free()
	ruang.free()

	# misi mingguan
	var senin := Meta.week_of(4 * 86400)  # Senin 5 Jan 1970
	check(Meta.week_of(4 * 86400 - 1) == senin - 1 and Meta.week_of(11 * 86400 - 1) == senin and Meta.week_of(11 * 86400) == senin + 1, "minggu berganti tiap Senin")
	var lama := Meta.load_from({"coins": 777, "kristal": 5, "owned": [0, 2], "taring": 3, "stats": {"fall": 9}})
	check(lama.coins == 777 and lama.kristal == 5 and lama.taring == 3 and lama.owned == [0, 2] and lama.weekly.is_empty() and lama.cos.is_empty() and lama.decor.is_empty(), "simpanan v5.7 utuh")
	var tugas := Meta.weekly(lama, 100)
	check(tugas.size() == 3 and Meta.weekly(lama, 100) == tugas and Meta.weekly(Meta.fresh(), 100) == tugas, "misi mingguan stabil dalam seminggu")
	var satu: Array = tugas[0]
	lama.weekly.got[satu[0]] = satu[2]
	check(Meta.load_from(lama).weekly.got[satu[0]] == satu[2], "progres mingguan tersimpan")
	lama.xp = Meta.xp_for(Data.LEVEL_MAX - 1)  # tanpa koin bonus naik level
	var koin_dulu: int = lama.coins
	check(Meta.claim_weekly(lama, satu) and lama.coins == koin_dulu + satu[3].coins and not Meta.claim_weekly(lama, satu) and lama.coins == koin_dulu + satu[3].coins, "hadiah mingguan sekali saja")
	Meta.weekly(lama, 99)
	check(satu[0] in lama.weekly.done, "jam dimundurkan tidak mengulang minggu")
	Meta.weekly(lama, 101)
	check(lama.weekly.week == 101 and lama.weekly.done.is_empty() and lama.weekly.got.is_empty(), "minggu baru direset")
	Meta.count(lama, "fall", 3)
	Meta.bank(lama, {"bag": {"coins": 0}, "kills": 0, "bosses": 0, "felled": 0, "score": 0, "mode": "babak"}, 2, "x")
	check(lama.weekly.got.fall == 3 and lama.weekly.got.stage == 1, "kegiatan mengisi misi mingguan")
	# kosmetik
	var gaya := Meta.fresh()
	check(Meta.unlock_cosmetics(gaya).is_empty() and not Meta.wear(gaya, "penjelajah"), "kosmetik terkunci di awal")
	var kekuatan := Meta.axe_damage(gaya)
	gaya.xp = Meta.xp_for(29)
	check("penjelajah" in Meta.unlock_cosmetics(gaya) and Meta.level_of(gaya) == 30, "level 30 membuka kosmetik")
	gaya.raya = {"best": 1.0}
	check(Meta.unlock_cosmetics(gaya) == ["salju"], "world boss membuka kosmetik")
	gaya.exp = {"2": {"done": true}}
	check("relik" in Meta.unlock_cosmetics(gaya), "ekspedisi 3 membuka kosmetik")
	gaya.gua = {"best2": 300}
	check("penjaga" in Meta.unlock_cosmetics(gaya), "gua sulit membuka kosmetik")
	var damage_level := Meta.axe_damage(gaya)
	for id in gaya.cos:
		Meta.wear(gaya, id)
	check(Meta.axe_damage(gaya) == damage_level and Meta.title_of(gaya) != "" and Meta.load_from(gaya).cos == gaya.cos, "kosmetik tidak menambah kekuatan dan tersimpan")
	check(Meta.expedition(gaya, 2).done, "cara baca ekspedisi sama dengan permainan")
	# mode, hiasan, data uji
	var urut := []
	for group in Data.MODE_GROUPS:
		urut.append_array(group[1])
	check(urut.size() == 13 and urut.all(func(id): return Data.MODE_INFO.has(id) and urut.count(id) == 1), "tiap mode ada di satu kelompok")
	var baru := Meta.fresh()
	check(Meta.mode_lock(baru, "gua") != "" and Meta.mode_lock(baru, "raya") != "" and Meta.mode_lock(baru, "babak") == "" and Meta.mode_lock(gaya, "raya") == "", "syarat kartu terkunci")
	check(not Meta.buy_decor(baru, "obor"), "hiasan perlu bahan")
	baru.wood = 500
	baru.gold = 40
	check(Meta.buy_decor(baru, "obor") and baru.wood == 100 and baru.gold == 10 and not Meta.buy_decor(baru, "obor") and Meta.load_from(baru).decor == ["obor"], "hiasan dibayar sekali dan tersimpan")
	var csv := Meta.telemetry_csv([{"mode": "babak", "level": 1.0, "attack_power": 4.0300001, "remaining_hp": 3.0, "session_duration": 60.0, "fps_min": null, "fps_average": null, "ram_peak": null}])
	check(csv == ",".join(Meta.TELEMETRY) + "\nbabak,,1,4.03,3,60,,,,,,,,\n", "data uji: baris lama terbaca, bulat tanpa .0, kosong tetap kosong")
	var raya_row := Meta.telemetry_row({"mode": "raya", "level": 0, "account": 30, "frames": 0, "sum": 0.0, "low": INF, "ram": 0.0, "end": {"stars": 0, "fainted": true}},
		{"damage": 4.0, "hearts": 0, "elapsed": 35.0, "total": 120.0, "bosses": 0, "enemies": [{"kind": "bos", "hp": 100.0, "max": 220.0}]})
	check(raya_row.stage_index == 0 and raya_row.account_level == 30 and raya_row.outcome == "pingsan" and raya_row.boss_hp_pct == 46 and raya_row.damage_dealt == 120.0, "data uji World Boss: tingkat 0, pingsan, sisa bos")
	check(Meta.outcome({}, {"hearts": 2}) == "keluar" and Meta.outcome({"stars": 2, "fainted": false}, {"hearts": 2}) == "menang" and Meta.outcome({"stars": 0, "fainted": false}, {"hearts": 2}) == "waktu_habis", "data uji: hasil sesi")

	var cuplik := {"mode": "raya", "level": 0, "frames": 0, "sum": 0.0, "low": INF, "ram": 0.0}
	var baris := Meta.telemetry_row(cuplik, {"damage": 4.032, "hearts": -1, "elapsed": 35.9})
	check(baris.remaining_hp == 0 and baris.session_duration == 35 and baris.attack_power == 4.03 and baris.fps_min == null and baris.ram_peak == null, "data uji memakai keadaan akhir sesi")
	check(Meta.badge_text(9) == "9" and Meta.badge_text(35) == "9+", "lencana dibatasi 9+")
	var Bunyi = load("res://sfx.gd")
	var terakhir := {}
	check(Bunyi.allowed(terakhir, "hit", 1000) and not Bunyi.allowed(terakhir, "hit", 1030) and Bunyi.allowed(terakhir, "fall", 1030) and Bunyi.allowed(terakhir, "hit", 1060), "jeda minimal suara yang sama")

	# masa berlaku room
	check(Data.room_timer(-1.0, 1, false, false, 1.0) == Data.ROOM_IDLE, "room baru diberi 180 detik")
	check(Data.room_timer(1.0, 1, false, false, 2.0) == 0.0, "sendirian lewat 180 detik = hangus")
	check(Data.room_timer(100.0, 2, false, false, 1.0) == -1.0 and Data.room_timer(-1.0, 1, false, false, 0.1) == 180.0, "tamu masuk menghentikan, tamu keluar mulai ulang")
	check(Data.room_timer(-1.0, 1, true, false, 1.0) == Data.ROOM_AFTER and Data.room_timer(0.5, 1, true, false, 1.0) == 0.0, "sesudah ronde 60 detik")
	check(Data.room_timer(-1.0, 1, true, true, 1.0) == -1.0, "lomba berjalan tidak dihitung")
	check(not Data.beat_dead(1000.0, 91000.0) and Data.beat_dead(1000.0, 91001.0), "detak mati lebih dari 90 detik")
	var lobi = Ruang.new()
	lobi.net = Jaringan.new()
	lobi.net.backend = "lan"
	lobi.net.hosting = true
	lobi.net.id = "h"
	var tutup := []
	lobi.failed.connect(func(t): tutup.append(t))
	lobi.seats = {"h": Ruang.clean({"name": "Host"})}
	lobi.host_id = "h"
	lobi._age(0.1)
	lobi._age(170.0)
	check(lobi.expiry == 10.0 and lobi.extend() and lobi.expiry == Data.ROOM_IDLE and not lobi.extend(), "perpanjang mengulang 180 dan ada jeda")
	lobi.seats["t"] = Ruang.clean({"name": "Sari"})
	lobi._age(0.1)
	check(lobi.expiry == -1.0 and lobi.unready() == ["Sari"], "tamu masuk: timer mati, belum siap tercatat")
	lobi.seats["t"].ready = true
	lobi.say_wait = 0.0
	check(lobi.unready().is_empty() and lobi.say(2) and not lobi.say(3), "siap, dan quick-chat berjeda")
	lobi.kick("t")
	lobi._on_message("t", {"t": "join", "game": "rimba", "name": "Sari"})
	check(not lobi.seats.has("t") and lobi.kicked.has("t"), "yang dikeluarkan tidak bisa masuk lagi")
	lobi._age(0.1)
	lobi._age(Data.ROOM_IDLE + 1.0)
	check(tutup.size() == 1 and tutup[0].begins_with("Room sudah hangus") and lobi.seats.is_empty() and lobi.expiry == -1.0, "hangus: room dibersihkan")
	lobi.net.free()
	lobi.free()

	# suara: semua nama yang dipanggil kode harus ada
	var polos := RegEx.create_from_string('Sfx\\.play\\("([a-z_]+)"')
	var tak_ada := []
	for berkas in DirAccess.get_files_at("res://"):
		if berkas.ends_with(".gd"):
			for cocok in polos.search_all(FileAccess.get_file_as_string("res://" + berkas)):
				var nama := cocok.get_string(1)
				if not nama.ends_with("_") and not nama in Bunyi.NAMES and Bunyi.recipe(nama).is_empty():
					tak_ada.append(nama)
	for kind in Data.FOES:
		if Bunyi.recipe(Bunyi.hit_name(kind)).is_empty():
			tak_ada.append(kind)
	for senjata in Data.WEAPONS:
		if Bunyi.recipe("swing_" + senjata.kind).is_empty():
			tak_ada.append(senjata.kind)
	for orang in Data.CHARS:
		if orang.has("power") and (Bunyi.recipe("jurus_" + orang.power.jurus).is_empty() or not Bunyi.TONES.has(orang.power.jurus)):
			tak_ada.append(orang.power.jurus)
	for jurus in ["terjang", "meteor", "gelombang", "duri"]:
		if Bunyi.recipe("cast_" + jurus).is_empty():
			tak_ada.append(jurus)
	check(tak_ada.is_empty(), "suara tanpa resep: %s" % str(tak_ada))
	var wav = Bunyi.synth(Bunyi.recipe("hit_bos"))
	check(wav.data.size() > 4000 and wav.mix_rate == Bunyi.RATE, "suara buatan berisi data")

	# preset, login, siap diambil, berkah gua, saran
	var p9 := Meta.fresh()
	p9.owned = [0, 1]
	p9.char = 1
	p9.slots = ["kritis"]
	p9.charms = ["kritis"]
	Meta.save_preset(p9, 0)
	p9.char = 0
	p9.slots = []
	check(Meta.apply_preset(p9, 0) and p9.char == 1 and p9.slots == ["kritis"] and not Meta.apply_preset(p9, 2), "preset disimpan dan dipakai")
	p9.owned = [0]
	p9.char = 0
	check(not Meta.apply_preset(p9, 0) and p9.char == 0, "preset karakter yang tidak dimiliki ditolak")
	var v58 := Meta.fresh()
	v58.erase("presets")
	v58.erase("login")
	check(Meta.load_from(v58).presets == {} and Meta.load_from(v58).login == {}, "simpanan v5.8 tetap terbaca")
	var p10 := Meta.fresh()
	check(Meta.claim_login(p10, 100) == "50 koin" and p10.coins == 50 and Meta.claim_login(p10, 100) == "" and Meta.claim_login(p10, 99) == "", "login sehari sekali, jam mundur ditolak")
	check(Meta.claim_login(p10, 102) == "30 kayu" and Meta.claim_login(p10, 105) == "50 koin", "terlewat sehari lanjut, lebih dari itu ulang")
	for i in range(106, 112):
		Meta.claim_login(p10, i)
	check(p10.kit.get("obat", 0) == 1 and Meta.login_state(p10, 112).at == 0, "hari ke-7 lalu kembali ke awal")
	check(Meta.ready_count(Meta.fresh(), "2026-12-18", 10, 100) == 1 and Meta.claim_all(Meta.fresh(), "2026-12-18", 10, 100) == 1, "siap diambil menghitung login")
	var tanpa = Game.new()
	tanpa.setup(0, 5, Meta.fresh(), "gua")
	var berkah := Meta.fresh()
	berkah["buffs"] = ["serang", "nyawa", "koin"]
	var dengan = Game.new()
	dengan.setup(0, 5, berkah, "gua")
	check(is_equal_approx(dengan.s.damage, tanpa.s.damage * 1.25) and dengan.s.max_hearts == tanpa.s.max_hearts + 2 and dengan.s.hearts == dengan.s.max_hearts and is_equal_approx(dengan.s.coin_mult, tanpa.s.coin_mult * 2.0), "berkah gua berlaku")
	check(Meta.serang(Meta.fresh()) == 10, "angka SERANG untuk saran")

	check(Meta.reset_text(4 * 86400) == "Harian ganti 24 jam 0 menit lagi  ·  Mingguan 7 hari 0 jam lagi" and Meta.reset_text(4 * 86400 - 3600).begins_with("Harian ganti 1 jam 0 menit"), "hitung mundur misi (Senin)")

	# v5.10.0
	var q := Meta.fresh()
	check(Meta.prestasi_badge(q, "2026-12-19", 200) == 1 and Meta.login_progress(q, 200) == 0, "lencana menghitung login")
	Meta.claim_login(q, 200)
	check(Meta.prestasi_badge(q, "2026-12-19", 200) == 0 and Meta.login_progress(q, 200) == 1 and Meta.claim_login(q, 200) == "" and q.coins == 50, "klaim tidak bisa dobel")
	q.login = {"day": 200, "next": 7}
	check(Meta.login_progress(q, 200) == 7 and Meta.login_progress(q, 201) == 0, "7/7 lalu putaran baru")
	q.wood = 10
	q.coins = 500
	var biaya := Meta.cost_state(q, {"wood": 30, "coins": 120})
	check(not biaya[0].ok and biaya[0].short == 20 and biaya[1].ok and biaya[1].short == 0, "biaya cukup dan kurang")
	q.camp = {"pos": 2}
	q.pos_at = 1000
	var bagian := Meta.ready_parts(q, "2026-12-19", 10, 201, 1000 + 3600 * 3)
	check(bagian.map(func(x): return x[1]) == ["Login", "Pos"] and Meta.ready_count(q, "2026-12-19", 10, 201, 1000 + 3600 * 3) == 2 and Meta.claim_all(q, "2026-12-19", 10, 201, 1000 + 3600 * 3) == 2, "siap diambil termasuk Pos")
	check(Meta.mission_mode("sell_wood") == "jelajah" and Meta.mission_mode("boss") == "buru" and Meta.mission_mode("trip") == "ekspedisi" and Meta.mission_mode("fall") == "babak" and Meta.mission_mode("pos") == "markas", "pintasan misi")
	Meta.save_preset(q, 0)
	Meta.next_tag(q, 0)
	Meta.save_preset(q, 0)
	check(q.presets["0"].tag == "Tebang", "label preset bertahan saat ditimpa")
	var senjata_pemain: Array = Data.WEAPONS.map(func(w): return str(w.model))
	var Barang9 = load("res://barang.gd")
	for jenis in ["kroco", "pencuri", "pendekar", "penyihir", "bos"]:
		var rakit: Node3D = Barang9.foe_weapon(jenis)
		check(Barang9.FOE_ARMS.has(jenis) and rakit.get_child_count() > 3 and rakit.get_meta("trim").size() > 0 and not senjata_pemain.has(Barang9.FOE_ARMS[jenis]), "senjata musuh khusus: " + jenis)
		rakit.free()
	check(Meta.still_wanted(5, 5) and not Meta.still_wanted(4, 5), "jawaban profil lama diabaikan")
	check(Meta.seat_label("Penebang", "Penebang", true, "HOST") == "Penebang  (kamu)  ·  HOST" and Meta.seat_label("Riyan", "Ksatria", true, "") == "Riyan  (kamu)  ·  Ksatria", "nama karakter tidak dobel")
	check(Meta.sort_ips(["172.27.0.1", "10.0.0.2", "192.168.1.5"]) == ["192.168.1.5", "10.0.0.2", "172.27.0.1"], "IP Wi-Fi lebih dulu")

	var tulis_versi := RegEx.create_from_string('"v?5\\.[0-9]+\\.[0-9]+')
	check(["main.gd", "screens.gd", "social.gd"].all(func(f): return tulis_versi.search(FileAccess.get_file_as_string("res://" + f)) == null), "versi hanya dari satu sumber")

	var kuat := Meta.fresh()
	var dasar := Game.build_stats(kuat)
	kuat.up = {"axe": 2, "hearts": 1, "bag": 1}
	var naik := Game.build_stats(kuat)
	check(dasar.size() == 7 and int(naik[0][1]) > int(dasar[0][1]) and int(naik[3][1]) == int(dasar[3][1]) + 1 and int(naik[6][1]) == int(dasar[6][1]) + Data.BAG_UP, "ringkasan kekuatan ikut upgrade")
	check(kuat.up.axe == 2 and kuat.meal == "", "ringkasan tidak mengubah profil")
	Meta.toggle_pin(kuat, "gua")
	check(Meta.load_from(kuat).pins == ["gua"], "pin mode tersimpan")
	Meta.toggle_pin(kuat, "gua")
	check(kuat.pins.is_empty() and Meta.load_from({"pins": 5}).pins == [], "pin dilepas dan simpanan rusak aman")
	check(Meta.mode_best(kuat, "buru", {}) == "", "belum ada rekor")
	kuat.hunt = 2
	kuat.board = [{"score": 90, "label": "Babak 1", "date": ""}, {"score": 40, "label": "Bertahan 30 dtk", "date": ""}]
	check(Meta.mode_best(kuat, "buru", {}).begins_with("Bos kalah: 2/") and Meta.mode_best(kuat, "bertahan", {}) == "Terbaik: skor 40" and Meta.mode_best(kuat, "babak", {"1": 3}) == "★ 3  ·  skor terbaik 90", "rekor tiap mode")

	check(Meta.koma(0.4) == "0,40" and Meta.koma(5.25, 1) in ["5,2", "5,3"], "angka desimal memakai koma")
	check(Meta.zone_of("Jawa Barat") == 420 and Meta.zone_of("Bali") == 480 and Meta.zone_of("Papua") == 540 and Meta.zone_of("") == 0, "zona provinsi")
	check(Meta.zone_label(420) == "WIB" and Meta.zone_label(480) == "WITA" and Meta.zone_label(540) == "WIT" and Meta.zone_label(330) == "UTC+5:30" and Meta.zone_label(-180) == "UTC-3", "label zona")
	var saat := int(Time.get_unix_time_from_datetime_string("2026-12-19T05:18:00"))
	var wib := Meta.local_time(saat, 480, "Jawa Barat")
	check(wib.hour == 12 and wib.minute == 18 and wib.zona == "WIB" and Meta.date_text(wib) == "Sabtu, 19 Des 2026", "jam ikut provinsi")
	check(Meta.local_time(saat, 480).zona == "WITA" and Meta.local_time(saat, 0).zona == "UTC+0", "jam ikut zona HP")
	check([4, 5, 11, 15, 18].map(func(h): return Meta.day_part(h)) == ["malam", "pagi", "siang", "sore", "malam"], "bagian hari")

	var rilis_baru = JSON.parse_string(FileAccess.get_file_as_string("res://baru.json"))
	var angka := func(v: String) -> int: return v.split(".")[0].to_int() * 10000 + v.split(".")[1].to_int() * 100 + v.split(".")[2].to_int()
	check(rilis_baru is Dictionary and angka.call(rilis_baru.versi) >= angka.call(ProjectSettings.get_setting("application/config/version")), "baru.json tidak tertinggal dari versi game")
	check(("(v%s)" % rilis_baru.versi) in FileAccess.get_file_as_string("res://../PANDUAN-GAME.md").get_slice("\n", 0), "PANDUAN-GAME.md mencatat versi")
	var rekam := FileAccess.get_file_as_string("res://alat/video.gd")
	var Data13 = load("res://data.gd")
	var Meta13 = load("res://meta.gd")
	check(Meta13.ping_level(-1) == "putus" and Meta13.ping_level(79) == "79 ms", "teks jaringan")
	check(Meta13.suggest_mine(14, 14) == ["kamu 14 ✓", "4ade80"] and Meta13.suggest_mine(20, 18) == ["kamu 18", "fb923c"], "warna saran SERANG")
	check(Meta13.beginner_step(1, 1, "babak") == 1 and Meta13.beginner_step(9, 2, "jelajah") == 3 and Meta13.beginner_step(9, 9, "babak") == 0 and Meta13.beginner_step(1, 1, "gua") == 0, "jalur pemula")
	var kapital := RegEx.create_from_string("\"[^\"\n]*\\b([Mm]usuh|[Gg]rafis)\\b[^\"\n]*\"")
	for berkas in ["data", "main", "screens", "panduan", "social", "hias", "meta", "game"]:
		var sisa := Array(FileAccess.get_file_as_string("res://%s.gd" % berkas).split("\n")).filter(func(l): return not l.strip_edges().begins_with("#") and kapital.search_all(l).any(func(h): return h.get_string() != "\"musuh\""))
		check(sisa.is_empty(), "MUSUH dan GRAFIS kapital di %s.gd: %s" % [berkas, sisa.slice(0, 2)])
	check("caption.visible = text != \"\"" in FileAccess.get_file_as_string("res://alat/video.gd"), "bar subtitle kosong tidak digambar")
	check(not rilis_baru.fitur.is_empty() and rilis_baru.fitur.all(func(f): return f.judul != "" and f.sesudah != ""), "tiap fitur punya judul dan penjelasan")
	check("MODE_INFO" in FileAccess.get_file_as_string("res://panduan.gd") and Data.MODE_GROUPS.all(func(g): return g[1].all(func(id): return Data.MODE_INFO.has(id))), "tiap mode dijelaskan")

	# v5.14.0
	var baru_main: Dictionary = Meta13.fresh()
	var akun_lama: Dictionary = Meta13.load_from({"xp": 999999})
	check(Meta13.beginner_step(Meta13.level_of(baru_main), 1, "babak") == 1, "pemula tampil di akun Lv 1 Babak 1")
	check(Meta13.level_of(akun_lama) == 30 and Meta13.beginner_step(30, 5, "babak") == 0 and Meta13.beginner_step(30, 2, "babak", {"1": 3, "2": 2, "3": 1}) == 0, "pemula hilang di Lv 30 (babak 5 atau bintang 1-3 terisi)")
	var jam: Dictionary = Meta13.fresh()
	jam.pos_at = 5000
	jam.garden = {"crop": Data.CROPS.keys()[0], "at": 5000}
	Meta13.fix_clock(jam, 1000)
	check(jam.pos_at == 1000 and jam.garden.at == 1000, "jam HP dimundurkan tidak membuat Pos dan Kebun macet")
	var catat := []
	for i in 25:
		catat = Meta13.add_note(catat, "peristiwa %d" % i, "01/01 00:00")
	check(catat.size() == 20 and catat[0][1] == "peristiwa 24", "Catatan Rimba paling banyak 20, terbaru di atas")
	var dipunya: Array = Meta13.pick_list(Data.CHARS, [0, 1], range(Data.CHARS.size()), "punya", "")
	check(dipunya == [0, 1] and Meta13.pick_list(Data.CHARS, [0, 1], range(Data.CHARS.size()), "kunci", "").size() == Data.CHARS.size() - 2, "saringan Dimiliki dan Terkunci")
	var harga: Array = Meta13.pick_list(Data.CHARS, [], range(Data.CHARS.size()), "semua", "price")
	check(range(harga.size() - 1).all(func(i): return Data.CHARS[harga[i]].price <= Data.CHARS[harga[i + 1]].price), "urut harga naik")
	check(Meta13.diff_text(6, 5) == ["+1", "4ade80"] and Meta13.diff_text(95, 100, 1, "%") == ["-5%", "f87171"] and Meta13.diff_text(0.3, 0.45, -1)[1] == "4ade80" and Meta13.diff_text(1, 1) == ["", ""], "selisih hijau dan merah")
	check(Data.SUGGEST.keys().all(func(k): return Data.MODE_GROUPS.any(func(g): return k in g[1])), "tiap saran SERANG punya kartu mode")
	check(not Data.RECIPES.values().any(func(r): return ": " in r.info), "keterangan resep tanpa titik dua ganda")

	# latihan bos di desa: bos menyerang, titik lemah terbuka, tidak bisa pingsan
	var guru := Game.new()
	guru.setup(0, 1, {"spar": true}, "latih")
	var dilihat := {}
	for i in 600:
		for kejadian in guru.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO, "air": false}):
			dilihat[kejadian.e] = true
		if guru.s.over:
			break
	check(dilihat.has("cast") and dilihat.has("weak") and guru.s.spar.hits > 0 and guru.s.hearts >= 1, "latihan bos: jurus, titik lemah, tanpa pingsan")
	check(guru.s.over and guru.s.enemies.size() == 1, "latihan bos selesai sesudah 60 detik tanpa anak buah")
	var bos: Dictionary = guru.s.enemies.filter(func(f): return f.kind == "bos")[0]
	guru.s.over = false
	guru.s.time = 30.0
	bos.open = 2.0
	bos.windup = 0.5
	guru.apply({"t": "tick", "dt": 0.1, "at": bos.pos + Vector2(1.0, 0.0), "air": false})
	check(bos.windup == 0.0 and bos.cool > 1.0, "latihan bos: diam selama TITIK LEMAH")

	var ingat: Dictionary = Meta13.fresh()
	ingat.camp = {"pos": 1}
	ingat.pos_at = 1000
	ingat.garden = {"crop": Data.CROPS.keys()[0], "at": 1000}
	var daftar: Array = Meta13.reminders(ingat, 2000)
	check(daftar.map(func(r): return [r[0], r[1]]) == [[1, 1000 + 8 * 3600], [2, 1000 + 2 * 3600]], "jadwal notifikasi Pos dan Kebun")
	check(Meta13.reminders(ingat, 1000 + 9 * 3600).is_empty() and Meta13.reminders(Meta13.fresh(), 0).is_empty(), "yang sudah lewat tidak dijadwalkan")
	var sebelum: Array = Meta13.reminders(ingat, 40000)
	var ambil: Dictionary = ingat.duplicate(true)
	Meta13.claim_all(ambil, "2026-12-19", 51, 20806, 40000)
	var sesudah: Array = Meta13.reminders(ambil, 40000)
	check(sebelum.is_empty() and sesudah.size() == 1 and sesudah[0][1] == 40000 + 8 * 3600, "Ambil semua mengulang jadwal Pos")
	check(Meta13.frame_level(50.0) == "20 ms/frame" and Meta13.frame_level(18.0) == "56 ms/frame", "teks waktu bingkai")
	var cepat: Array = []
	cepat.resize(100)
	cepat.fill(16.0)
	var lambat: Array = []
	lambat.resize(100)
	lambat.fill(50.0)
	check(Meta13.perf_report(cepat).gfx == 3 and Meta13.perf_report(lambat) == {"avg": 20, "low": 20, "gfx": 1} and Meta13.perf_report([]).gfx == 1, "saran preset uji performa")
	check(Meta13.newcomer(Meta13.fresh(), 1) and not Meta13.newcomer(Meta13.fresh(), 4), "pemain baru")
	_uji_518()
	_uji_519()
	_uji_520()
	_uji_521()
	_uji_522()
	_uji_523()
	_uji_524()
	var berita: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://baru.json"))
	check(berita.fitur.all(func(f): return f.has_all(["id", "judul", "sebelum", "sesudah"])), "baru.json lengkap")

	_uji_525()
	_uji_526()
	_uji_527()
	_uji_530()
	_uji_532()

	if not "--tanpa-ui" in OS.get_cmdline_user_args():  # uji layar boleh dijalankan terpisah, bersamaan
		var popups := _start_popups()  # lima ukuran layar, jalan bersamaan dengan uji layar lain
		var ui := []
		var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "alat/uji_ui.tscn"], ui, true)
		var keluaran: String = ui[0]
		check(rc == 0 and "UI GAGAL: 0" in keluaran and not "SCRIPT ERROR" in keluaran, "uji layar (popup, Info Game, Tampilan)")
		if rc != 0 or "SCRIPT ERROR" in keluaran:
			print(keluaran)
		_check_popups(popups)

	print("GAGAL: ", fail)
	quit(1 if fail else 0)


# Uji batas popup per ukuran layar, tiap proses dengan folder data sendiri (simpanan asli tidak tersentuh).
func _start_popups() -> Array:
	var before := OS.get_environment("APPDATA")
	var out := []
	for i in 6:  # 0-4: popup per ukuran layar, 5: Mode LIVE (profil, simpanan, saklar)
		var home := OS.get_cache_dir().path_join("rimba_uji_popup%d" % i)
		DirAccess.make_dir_recursive_absolute(home)
		var report := home.path_join("hasil.txt")
		DirAccess.remove_absolute(report)
		OS.set_environment("APPDATA", home)
		out.append([OS.create_process(OS.get_executable_path(), ["--headless", "--log-file", report, "--path", ProjectSettings.globalize_path("res://"), "alat/uji_ui.tscn", "--"] + (["--popup", "--layar=%d" % i] if i < 5 else ["--live"])), report])
	OS.set_environment("APPDATA", before)
	return out


func _check_popups(jobs: Array) -> void:
	for job in jobs:
		var limit := Time.get_ticks_msec() + 1200000  # laptop sering sibuk dipakai sesi lain
		while OS.is_process_running(job[0]) and Time.get_ticks_msec() < limit:
			OS.delay_msec(500)
		if OS.is_process_running(job[0]):
			OS.kill(job[0])
		var text := FileAccess.get_file_as_string(job[1])
		var ok := "UI GAGAL: 0" in text and not "SCRIPT ERROR" in text
		check(ok, "semua popup muat di layar (%s)" % job[1].get_base_dir().get_file())
		if not ok:
			print(text)


# 5.25: sebab kalah, lencana MVP, papan rekor, pengingat build, paket online lebih pendek.
# v5.26.0: pindah host online dan misi bersama
func _uji_526() -> void:
	var Net = load("res://net.gd")
	var Mabar = load("res://mabar.gd")
	var online := {"h": {"watch": false, "order": 0, "ip": ""}, "b": {"watch": false, "order": 2, "ip": ""}, "a": {"watch": false, "order": 1, "ip": ""}}
	check(Mabar.heir(online, "h") == "" and Mabar.heir(online, "h", [], false) == "a", "online: pengganti tanpa alamat IP, yang tertua")
	check(Mabar.heir(online, "h", ["a"], false) == "b" and Mabar.heir(online, "h", ["a", "b"], false) == "", "pengganti yang diam dilewati")
	# host hilang: bisa pindah host -> lost; tanpa pengganti -> room berakhir
	var net = Net.new()
	var lost := [0]
	var failed := [0]
	net.lost.connect(func(): lost[0] += 1)
	net.failed.connect(func(_t): failed[0] += 1)
	net.backend = "online"
	net.code = "123456"
	net.can_migrate = true
	net._on_room("put", {"path": "/", "data": null})
	net._on_room("put", {"path": "/host", "data": ""})
	net._on_room("put", {"path": "/host", "data": "abc"})
	check(lost[0] == 2 and failed[0] == 0 and net.backend == "online", "host hilang atau pamit: pindah host, room tidak ditutup")
	net.can_migrate = false
	net._on_room("put", {"path": "/", "data": null})
	check(failed[0] == 1 and net.backend == "", "tanpa pengganti: room berakhir")
	net.free()
	# misi bersama: bos Gua dan Ekspedisi lebih tebal, kerusakan teman mengurangi nyawanya
	for how in ["gua", "ekspedisi"]:
		var solo := Game.new()
		var duo := Game.new()
		var p: Dictionary = Meta.fresh()
		var q: Dictionary = Meta.fresh()
		q.coop = 2
		if how == "gua":
			p.room = 4
			q.room = 4
		else:
			p.zone = 2
			q.zone = 2
		p.gua_seed = 7
		q.gua_seed = 7
		solo.setup(0, 5, p, how)
		duo.setup(0, 5, q, how)
		for g in [solo, duo]:
			if how == "ekspedisi":
				g.s.elapsed = 5.0
				g.apply({"t": "tick", "dt": 0.1, "at": Vector2.ZERO, "air": false})
		var boss_solo: Array = solo.s.enemies.filter(func(f): return f.kind == "bos")
		var boss_duo: Array = duo.s.enemies.filter(func(f): return f.kind == "bos")
		if boss_solo.is_empty() or boss_duo.is_empty():
			check(how == "ekspedisi", "%s: ada bos untuk dicek" % how)  # zona 2 mungkin bukan zona bos
			continue
		check(is_equal_approx(boss_duo[0].max, boss_solo[0].max * 1.75), "%s bersama: bos 75%% lebih tebal" % how)
		duo.apply({"t": "allies", "dmg": boss_duo[0].max * 0.5, "at": Vector2.ZERO})
		check(boss_duo[0].hp <= boss_duo[0].max * 0.5 + 0.001, "%s bersama: kerusakan teman mengurangi nyawa bos" % how)
	var host = Mabar.new()
	host.seats = {"a": Mabar.clean({"tim": true}), "b": Mabar.clean({})}
	host.net = Net.new()
	host.net.backend = "lan"
	check(not host.can_team(), "misi bersama menunggu semua kursi paham")
	host.seats.b.tim = true
	check(host.can_team() and Mabar.clean({"area": 500}).area == 99 and Mabar.clean({}).area == -1, "kursi misi bersama dan area dibatasi")
	host.plan = "gua"
	check(host.how() == "gua" and not host.shared_foes() and host.room().is_empty(), "misi bersama: musuh tiap pemain sendiri")
	host.net.free()
	host.free()


func _uji_525() -> void:
	var Meta = load("res://meta.gd")
	var Net = load("res://net.gd")
	var Mabar = load("res://mabar.gd")
	var lose := {"mode": "babak", "level": 1, "felled": 3, "score": 0, "hearts": 2, "taken": 4}
	check(Meta.diagnosis(lose).begins_with("Kurang %d pohon lagi" % (Game.target_for(1) - 3)), "diagnosis Babak menyebut kurang pohon")
	check(Meta.diagnosis({"mode": "buru", "hunt": {"won": false}, "hearts": 0, "taken": 3, "enemies": [{"kind": "bos", "hp": 25.0, "max": 100.0}]}).begins_with("Bos sisa 25%"), "diagnosis bos menyebut sisa HP")
	check(Meta.diagnosis({"mode": "raya", "raya": {"won": false, "part": 0.4}}).begins_with("Bos sisa 60%"), "diagnosis World Boss")
	check(Meta.diagnosis({"mode": "buru", "hunt": {"won": true}, "hearts": 2}) == "", "menang: tanpa diagnosis")
	var seats := [{"jasa": [0, 3, 0, 100, 2]}, {"jasa": [2, 1, 0, 500, 1]}, {"jasa": [0, 0, 0, 0, 0]}]
	check(Meta.mvp(seats) == ["Pembantu Api", "Penyelamat", "Rekan Setia"], "satu lencana per pemain")
	check(Meta.board_text("chain0", 185) == "03:05" and Meta.board_text("fire", 7) == "Gelombang 7" and Meta.board_text("best", 90) == "90", "angka papan rekor")
	var p: Dictionary = Meta.fresh()
	p.hunt = 4
	check("+0" in Meta.build_hint(p, "buru") and Meta.build_hint(Meta.fresh(), "gua") == "", "pengingat build hanya bila relevan")
	check(Mabar._jasa([1.0, -3, 2]) == [1, 0, 2, 0, 0] and Mabar._jasa("x") == [0, 0, 0, 0, 0], "jasa dari jaringan dibatasi")
	var foes := range(20).map(func(i): return [i, "kerangka", Vector2(1.2345678 * i, -3.987654321), 3.3333333333, 10.0, 0.123456789, 0.0, 0.0, true, 2, false, false, Vector2(0.7071067, 0.7071067), false, 0])
	var short := JSON.stringify(Net.wire(foes))
	var back: Array = Net.unwire(JSON.parse_string(short))
	check(back.size() == 20 and back[3][2].is_equal_approx(Vector2(3.7, -3.99)), "angka dipendekkan, posisi tetap")
	var long := JSON.stringify(foes.map(func(f): return f.map(func(x): return {"v2": [x.x, x.y]} if x is Vector2 else x)))
	print("paket 20 musuh: ", long.length(), " -> ", short.length(), " byte")
	check(short.length() < long.length() * 0.8, "paket online lebih pendek")


# Mode LIVE (v5.28): aturan murni, pemeriksaan pesan, antrean. Layar dan profil ada di alat/uji_ui.gd (uji_527).
func _uji_527() -> void:
	var Live = load("res://live.gd")
	# Mode Biasa tidak berubah: aksi dan benih tetap memberi hasil yang sama dengan sebelum mode LIVE ada (sidik dicatat sebelum perubahan)
	var sidik := {"bertahan": "d6b33ea06c3d8e0277df24b2ac2a22c7", "api": "84d7437cea843e84484f6fe6878e1fbe", "buru": "1eefd753e111c22cbb383dfe8add7132"}
	for how in sidik:
		var g := Game.new()
		g.setup(1 if how != "api" else 0, 123, {"coop": 0}, how)
		for i in 1500:
			var at := Vector2.from_angle(i * 0.013) * 4.0
			g.apply({"t": "tick", "dt": 0.1, "at": at, "air": false})
			if i % 4 == 0:
				g.apply({"t": "attack", "at": at})
			if i % 50 == 25:
				g.apply({"t": "skill", "at": at})
		var d: Dictionary = g.s.duplicate(true)
		d.erase("live")
		d.erase("live_n")
		check(var_to_str(d).md5_text() == sidik[how], "Mode Biasa tidak berubah: %s" % how)

	for how in ["bertahan", "api", "buru"]:
		var off := Game.new()
		off.setup(1 if how == "bertahan" else 0, 5, {}, how)
		var before := var_to_str(off.s)
		check(off.apply({"t": "live", "fx": "senjata_emas", "user": "A"}).is_empty() and var_to_str(off.s) == before, "tanpa s.live efek ditolak (%s)" % how)

		var g := Game.new()
		g.setup(1 if how == "bertahan" else 0, 5, {}, how)
		g.s.live = true
		g.s.rage = 0.0
		g.apply({"t": "live", "fx": "jurus_10", "user": "A"})
		check(is_equal_approx(g.s.rage, 10.0), "jurus_10 mengisi 10%% (%s)" % how)
		g.s.hearts = 1
		if how == "api":
			g.s.fire.hp = 50.0
			g.apply({"t": "live", "fx": "nyawa", "user": "A"})
			check(is_equal_approx(g.s.fire.hp, 55.0) and g.s.hearts == 1, "nyawa di Jaga Api: api pulih 5%")
		else:
			g.apply({"t": "live", "fx": "nyawa", "user": "A"})
			check(g.s.hearts == 2, "nyawa pulih 1 (%s)" % how)
		g.apply({"t": "live", "fx": "senjata_emas", "user": "A", "dur": 99})
		check(is_equal_approx(g.s.golden, 15.0), "durasi dijepit 15 detik")
		g.s.golden = 0.0
		g.apply({"t": "live", "fx": "senjata_emas", "user": "A"})
		check(is_equal_approx(g.s.golden, 8.0), "Senjata Emas 8 detik")
		g.s.shield = 0.0
		var out := g.apply({"t": "live", "fx": "bom_perisai", "user": "A", "at": Vector2.ZERO})
		check(g.s.shield >= 8.0 and out.any(func(e): return e.e == "item" and e.type == "bom"), "bom area dan perisai")
		g.s.fever = 0.0
		out = g.apply({"t": "live", "fx": "demam_rimba", "user": "A"})
		check(g.s.fever >= 8.0 and is_equal_approx(g.s.rage, Game.RAGE) and out.any(func(e): return e.e == "demam"), "Demam Rimba dan JURUS penuh")
		g.apply({"t": "live", "fx": "magnet", "user": "A"})
		g.s.shield = 0.0
		g.apply({"t": "live", "fx": "perisai", "user": "A"})
		g.apply({"t": "live", "fx": "jam_beku", "user": "A"})
		check(g.s.magnet >= 8.0 and g.s.shield >= 8.0 and g.s.frozen >= 5.0, "magnet, perisai, jam beku")
		check(g.apply({"t": "live", "fx": "bom_nuklir", "user": "A"}).is_empty() and g.apply({"t": "live", "fx": "", "user": "A"}).is_empty(), "efek tak dikenal ditolak")

		var mine := Game.new()
		mine.setup(1 if how == "bertahan" else 0, 5, {}, how)
		mine.s.live = true
		mine.s.enemies.clear()
		out = mine.apply({"t": "live", "fx": "kera_penjarah", "user": "Z".repeat(40), "at": Vector2.ZERO})
		var kera: Dictionary = mine.s.enemies[0]
		check(kera.kind == "kera" and kera.nick.length() == 20 and kera.live and out.any(func(e): return e.e == "spawn"), "Kera Penjarah bernama pengirim (maks 20 huruf)")
		out = mine.apply({"t": "live", "fx": "musuh_elit", "user": "Boss", "at": Vector2.ZERO})
		var elit: Dictionary = mine.s.enemies[1]
		check(elit.get("elite", false) and elit.live_elite and elit.nick == "Boss", "MUSUH elit bernama pengirim")
		mine.s.hearts = 1
		mine._reward(elit, 1.0)
		check(mine.s.hearts == mine.s.max_hearts, "elit LIVE kalah: nyawa penuh")
		mine.s.enemies.clear()
		for i in 6:
			mine.apply({"t": "live", "fx": "kera_penjarah", "user": "B%d" % i, "at": Vector2.ZERO})
		check(mine.s.enemies.filter(func(f): return f.get("live", false)).size() == 3, "paling banyak 3 MUSUH LIVE hidup (%s)" % how)
		check(mine.apply({"t": "live", "fx": "kera_penjarah", "user": "X", "at": Vector2.ZERO})[0].e == "live_wait", "MUSUH keempat menunggu")
		mine.s.enemies.clear()
		for i in 15:
			mine.spawn_foe("kroco", Vector2(i, 1))
		check(mine.apply({"t": "live", "fx": "musuh_elit", "user": "X", "at": Vector2.ZERO})[0].e == "live_wait" and mine.s.enemies.size() == 15, "total MUSUH 15: elit menunggu")
		mine.s.coop = 2
		check(mine.apply({"t": "live", "fx": "magnet", "user": "A"}).is_empty(), "Mabar tidak menerima efek LIVE")
		mine.s.coop = 1
		mine.s.down = 3.0
		check(mine.apply({"t": "live", "fx": "magnet", "user": "A"})[0].e == "live_wait", "pemain pingsan: efek menunggu")
	var other := Game.new()
	other.setup(1, 5, {}, "babak")
	other.s.live = true
	check(other.apply({"t": "live", "fx": "magnet", "user": "A"}).is_empty(), "mode di luar Bertahan, Jaga Api, Perburuan Bos tidak menerima efek")

	# pesan dari server
	var ok := {"v": 1, "id": "a1", "type": "gift", "user": "Nama", "gift": "Mawar", "count": 5, "coins": 50, "effect": "senjata_emas", "params": {"dur": 8}}
	var mix := func(extra: Dictionary) -> Dictionary: return ok.merged(extra, true)
	check(Live.check(ok).effect == "senjata_emas" and Live.check(ok).count == 5, "pesan sah diterima")
	for bad in [null, "x", 5, [], {}, mix.call({"v": 2}), mix.call({"id": ""}), mix.call({"id": "x".repeat(65)}), mix.call({"effect": "bom_nuklir"}), mix.call({"type": "hadiah"})]:
		check(Live.check(bad).is_empty(), "pesan rusak ditolak: %s" % str(bad).left(30))
	var wild: Dictionary = Live.check(mix.call({"count": 99999999, "coins": -5, "user": "A\u0001B" + "C".repeat(40), "params": {"dur": 9999}}))
	check(wild.count == 9999 and wild.coins == 0 and wild.dur == 15.0 and wild.user.length() == 20 and not "\u0001" in wild.user, "angka dijepit, nama dibersihkan dan dipotong")
	check(Live.check(mix.call({"count": "abc", "params": "x"})).count == 1, "angka rusak tidak membuat macet")
	for url in ["wss://live.contoh.com", "ws://localhost:8080", "ws://127.0.0.1", "ws://192.168.1.5:8080", "ws://10.0.0.2", "ws://172.16.0.1", "ws://100.64.1.2:9", "ws://100.127.0.1", "ws://pc.local:1"]:
		check(Live.url_ok(url), "alamat boleh: " + url)
	for url in ["", "ws://", "ws://contoh.com", "ws://8.8.8.8", "ws://172.32.0.1", "ws://100.128.0.1", "ws://100.63.0.1", "http://localhost", "wss://", "localhost:8080"]:
		check(not Live.url_ok(url), "alamat ditolak: " + url)

	# antrean
	var q = Live.new()
	check(q.push(ok) and not q.push(ok) and q.counts.ganda == 1 and q.queue.size() == 1, "ID ganda ditolak")
	check(not q.push({"v": 1}) and q.counts.rusak == 1, "pesan rusak dihitung, tidak membuat macet")
	q.queue.clear()
	q.seen.clear()
	q.push(mix.call({"id": "s50", "count": 50, "coins": 500, "effect": "demam_rimba"}))
	check(q.queue.size() == 1 and q.queue[0].count == 50, "streak x50: satu proses berjumlah 50")
	q.queue.clear()
	for i in 3:
		q.push(mix.call({"id": "m%d" % i}))
	check(q.queue.size() == 1 and q.counts.gabung == 2, "efek sejenis yang menunggu digabung")
	q.queue.clear()
	q.counts = {"masuk": 0, "ganda": 0, "rusak": 0, "gabung": 0, "ganti": 0}
	var names := ["senjata_emas", "magnet", "perisai", "musuh_elit", "kera_penjarah", "jurus_10", "demam_rimba"]
	for i in 200:  # banjir 200 gift
		q.push(mix.call({"id": "f%d" % i, "effect": names[i % names.size()]}))
	check(q.queue.size() <= Live.MAX_QUEUE and q.counts.masuk == 200, "banjir 200 gift: antrean dibatasi")
	check(q.queue.size() + q.counts.gabung + q.counts.ganti == 200, "banjir 200 gift: tidak ada yang hilang diam-diam")
	var applied := 0
	var shots := 0
	var game := Game.new()
	game.setup(1, 9, {}, "bertahan")
	game.s.live = true
	game.s.enemies.clear()
	var guard := 0
	while (not q.queue.is_empty() or q.spill > 0) and guard < 5000:  # tiap langkah 0,5 detik: paling banyak 2 efek per detik
		guard += 1
		q.gap = 0.0
		var item: Dictionary = q.take(false)
		if item.is_empty():
			break
		var res := game.apply({"t": "live", "fx": item.effect, "user": item.user, "dur": item.dur, "at": Vector2.ZERO})
		if res.size() > 0 and res[0].e == "live_wait":
			q.hold(item)
			game.s.enemies.clear()  # MUSUH dikalahkan: antrean jalan lagi
			continue
		applied += 1
		shots = maxi(shots, game.s.enemies.filter(func(f): return f.get("live", false)).size())
	check(guard < 5000 and shots <= 3 and applied > 0, "banjir 200 gift: habis diproses, MUSUH LIVE paling banyak 3")
	check(q.take(true).is_empty(), "efek menunggu saat permainan sibuk")
	q.push(mix.call({"id": "w1"}))
	q.gap = 0.0
	check(q.take(false).effect == "senjata_emas" and q.take(false).is_empty(), "paling banyak 2 efek per detik")
	q.free()
	var r = Live.new()
	r.wanted = true
	var waits := []
	for i in 7:
		r._lost()
		waits.append(r.retry_in)
	check(waits == [1.0, 2.0, 4.0, 8.0, 16.0, 30.0, 30.0], "sambung ulang dengan jeda bertahap: %s" % str(waits))
	r.push(ok)
	r.stop()
	check(r.state == "mati" and r.queue.is_empty() and not r.wanted and r.peer == null, "stop: antrean kosong, tidak menyambung lagi")
	check(not r.start("ws://8.8.8.8:1", "1", "a") and r.state == "putus" and not r.wanted, "alamat publik tanpa wss:// ditolak")
	r.free()


func _uji_530() -> void:  # satu akun di banyak perangkat
	var meta = load("res://meta.gd")
	var a: String = meta.sync_mark({"a": 1, "b": {"c": 2, "d": 3}})
	check(a == meta.sync_mark({"b": {"d": 3, "c": 2}, "a": 1}), "sidik tidak bergantung urutan")
	check(meta.sync_decide("s", "s", "x") == "diam", "isi sama: tidak perlu apa-apa")
	check(meta.sync_decide("s", "l", "l") == "ambil", "perangkat ini tidak berubah: ambil dari server")
	check(meta.sync_decide("s", "l", "lama") == "tanya", "dua-duanya berubah: tanya pemain")


func _uji_532() -> void:  # karakter premium Jaka Pendekar
	var Meta = load("res://meta.gd")
	var i: int = Data.CHARS.size() - 1
	var jaka: Dictionary = Data.CHARS[i]
	check(jaka.name == "Jaka Pendekar" and jaka.price > Data.CHARS.slice(0, i).map(func(c): return c.price).max(), "Jaka paling mahal")
	var p: Dictionary = Meta.fresh()
	p.coins = jaka.price - 1
	check(not Meta.pick_char(p, i), "koin kurang ditolak")
	p.coins = jaka.price
	check(Meta.pick_char(p, i) and p.coins == 0, "Jaka terbeli")
	var body = load("res://assets/models/Jaka.glb").instantiate()
	var anim: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	for label in jaka.swings + [jaka.spin]:
		check(anim.has_animation(label) and anim.get_animation(label).length > jaka.clip[0] + jaka.clip[1], "gerakan " + label)
	body.free()
