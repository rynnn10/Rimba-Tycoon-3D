# Update terakhir: Jumat, 18/12/2026 22:58 WIB
# Mabar "Lomba Tebang": semua pemain main babak yang sama (benih sama) serentak,
# saling melihat posisi dan skor. Host menyimpan daftar pemain dan menyiarkannya.
extends Node

const Net := preload("res://net.gd")
const GAME := "rimba"

signal changed
signal started(seed_value: int, level: int)
signal failed(text: String)
signal found(ip: String, host_name: String)
signal sabotaged(kind: String)
signal lifted  # co-op: saya dibangunkan teman
signal sim(from: String, msg: Dictionary)  # musuh bersama: kabar dari host, atau pukulan tamu
signal joined(player_name: String, back: bool)  # ada yang masuk; back = dia pernah di room ini
signal left(player_name: String)
signal late(level: int, seed_value: int)  # saya masuk saat lomba sedang berjalan: pilih pemain atau penonton
signal notice(text: String)
signal took_over  # host keluar dan sekarang saya host-nya

const PRANKS := ["musuh", "kabut", "beku"]

var net: Node
var seats := {}  # id -> {name, char, weapon, code, motto, x, y, r, score, hearts, done}
var mine := {}
var level := 1
var seed_value := 0
var round_no := 0  # naik tiap lomba dimulai
var playing := false
var coop := false  # true = Lawan Bos Bersama (level = nomor peta buru)
var tick := 0.0
var known := {}  # kode pemain yang pernah di room ini (untuk pesan "kembali")
var greeted := false  # sudah ditawari jadi penonton sesudah masuk
var live_now := false  # host: ada lomba yang sedang berjalan
var synced := false  # tamu: host memegang musuh (host versi lama tidak mengirim tanda ini)
var host_id := ""
var migrating := false  # host hilang: sedang sambung ulang / pindah host
var attempts: Array = []  # alamat yang dicoba berurutan; "" = saya jadi host
var retry := 0.0
var absent := {}  # host baru: kursi yang belum tersambung lagi
var absent_wait := 0.0
var unseated := 0.0  # tamu: lama belum dicatat host (room penuh / host mati tanpa pamit)


func _ready() -> void:
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.connected.connect(_on_connected)
	net.message.connect(_on_message)
	net.found.connect(func(ip, host_name): found.emit(ip, host_name))
	net.lost.connect(_on_lost)
	net.status.connect(func(text):
		if not migrating:
			failed.emit(text))
	net.failed.connect(func(text):
		if migrating:  # percobaan berikutnya diatur _process
			return
		_reset()
		failed.emit(text)
		changed.emit())


func in_room() -> bool:
	return net.backend != "" and seats.has(net.id)


func busy() -> bool:
	return net.backend != ""


func host(online: bool, me: Dictionary) -> void:
	_reset()
	mine = clean(me)
	net.host_label = mine.name
	if online:
		net.online_create()
	else:
		net.host_lan()


func join(online: bool, target: String, me: Dictionary) -> void:
	_reset()
	mine = clean(me)
	if online:
		net.online_join(target)
	else:
		net.join_lan(target)


func leave() -> void:
	net.stop()
	_reset()
	changed.emit()


func _reset() -> void:
	seats = {}
	round_no = 0
	playing = false
	coop = false
	known = {}
	greeted = false
	live_now = false
	synced = false
	host_id = ""
	migrating = false
	attempts = []
	absent = {}
	unseated = 0.0


# Pengganti host: pemain (bukan penonton) yang paling lama di room. "" = tidak ada yang bisa.
static func heir(list: Dictionary, old_host: String) -> String:
	var best := []
	for id in list:
		var seat: Dictionary = list[id]
		if id != old_host and seat.ip != "":
			var rank := [int(seat.watch), seat.order, id]
			if best.is_empty() or rank < best:
				best = rank
	return "" if best.is_empty() else best[2]


func _on_lost() -> void:
	var next := heir(seats, host_id)
	if not seats.has(net.id) or host_id == "" or next == "":
		net._fail("Host keluar.")
		return
	# semua mencoba host lama sekali (mungkin hanya sinyal saya), lalu pindah ke penggantinya
	attempts = [net.host_ip]
	if next == net.id:
		attempts.append("")
	else:
		var ip: String = seats[next].ip
		attempts.append_array([ip, ip, ip])
	migrating = true
	retry = 0.3
	net.stop()
	notice.emit("Sambungan ke host putus, mencoba menyambung lagi...")


func _attempt() -> void:
	if attempts.is_empty():  # semua gagal
		net.stop()
		_reset()
		failed.emit("Host tidak tersambung lagi. Lanjut main sendiri")
		changed.emit()
		return
	var target: String = attempts.pop_front()
	retry = 4.0
	if target != "":
		net.join_lan(target)
		return
	var waiting := seats.duplicate()
	waiting.erase(host_id)
	waiting.erase(net.id)
	seats.erase(host_id)
	net.host_label = mine.name
	net.host_lan()
	if not net.hosting:
		attempts = []
		retry = 0.0
		return
	absent = waiting
	absent_wait = 12.0
	took_over.emit()


func _next_order() -> int:
	var top := 0
	for id in seats:
		top = maxi(top, seats[id].order)
	return top + 1


# Musuh bersama hanya di Wi-Fi/hotspot: internet terlalu lambat untuk posisi musuh.
func shared_foes() -> bool:
	return net.backend == "lan" and (net.hosting or synced)


func send_sim(msg: Dictionary) -> void:
	msg.t = "sim"
	msg.game = GAME
	if net.hosting:
		net.publish(msg, false)
	else:
		net.send(msg)


# Data dari jaringan tidak dipercaya: dibatasi sebelum dipakai.
static func clean(d: Dictionary) -> Dictionary:
	return {"name": str(d.get("name", "Pemain")).strip_edges().left(14), "code": str(d.get("code", "")).left(8), "motto": str(d.get("motto", "")).left(40),
		"char": clampi(int(d.get("char", 0)), 0, Data.CHARS.size() - 1), "weapon": clampi(int(d.get("weapon", 0)), 0, Data.WEAPONS.size() - 1),
		"x": clampf(float(d.get("x", 0)), -30, 30), "y": clampf(float(d.get("y", 0)), -30, 30), "r": float(d.get("r", 0)),
		"score": maxi(int(d.get("score", 0)), 0), "hearts": clampi(int(d.get("hearts", 5)), 0, 20), "done": bool(d.get("done", false)), "dmg": clampf(float(d.get("dmg", 0)), 0, 100000), "since": maxi(int(d.get("since", 0)), 0), "watch": bool(d.get("watch", false)), "order": maxi(int(d.get("order", 0)), 0), "ip": str(d.get("ip", "")).left(45)}


func start(at_level: int, together := false) -> void:
	if not net.hosting:
		return
	level = at_level
	coop = together
	seed_value = randi() % 1000000 + 1
	round_no += 1
	for id in seats:
		seats[id].score = 0
		seats[id].done = false
		seats[id].dmg = 0.0
		seats[id].hearts = 5
	mine.dmg = 0.0
	mine.hearts = 5
	mine.score = 0
	mine.done = false
	_publish()
	playing = true
	started.emit(seed_value, level)


# Keadaan saya selama lomba (dikirim berkala).
func report(pos: Vector2, facing: float, score: int, hearts: int, done := false, dmg := 0.0) -> void:
	mine.merge({"x": pos.x, "y": pos.y, "r": facing, "score": score, "hearts": hearts, "done": done, "dmg": dmg}, true)
	if net.hosting and seats.has(net.id):
		seats[net.id] = mine.duplicate()


# Kirim gangguan ke lawan dengan skor tertinggi. Mengembalikan namanya ("" bila tidak ada).
func sabotage() -> String:
	var rivals := others()
	if not playing or rivals.is_empty():
		return ""
	rivals.sort_custom(func(a, b): return a.score > b.score)
	var note := {"t": "ganggu", "game": GAME, "to": rivals[0].id, "kind": PRANKS[randi() % PRANKS.size()]}
	if net.hosting:
		net.publish(note)
	else:
		net.send(note)
	return rivals[0].name


# Co-op: bangunkan teman yang pingsan.
func lift(id) -> void:
	var note := {"t": "bangkit", "game": GAME, "to": id}
	if net.hosting:
		net.publish(note)
	else:
		net.send(note)


func _prank(msg: Dictionary) -> void:
	if str(msg.get("to")) != str(net.id):
		return
	if msg.get("t") == "bangkit":
		lifted.emit()
	elif str(msg.get("kind")) in PRANKS:
		sabotaged.emit(str(msg.kind))


# Pemain lain saja.
func others() -> Array:
	var out := []
	for id in seats:
		if id != net.id and not seats[id].watch:
			var seat: Dictionary = seats[id].duplicate()
			seat.id = id
			out.append(seat)
	return out


func ranking() -> Array:
	var list: Array = seats.values().filter(func(x): return not x.watch)
	list.sort_custom(func(a, b): return a.score > b.score)
	return list


# Lomba masih berjalan selama ada pemain (bukan penonton) yang belum selesai.
func live() -> bool:
	return playing and seats.values().any(func(x): return not x.watch and not x.done)


# Jadi penonton (atau kembali jadi pemain di ronde berikutnya).
func set_watch(on: bool) -> void:
	mine.watch = on
	if net.hosting:
		if seats.has(net.id):
			seats[net.id].watch = on
			_publish()
	else:
		net.send(_packet("join"))


func watchers() -> Array:
	return seats.values().filter(func(x): return x.watch)


# Bandingkan daftar pemain dengan sebelumnya, lalu umumkan yang masuk atau keluar.
func _diff(before: Dictionary) -> void:
	if before.is_empty():  # baru masuk: yang sudah ada di room bukan "baru bergabung"
		for id in seats:
			known[seats[id].code] = true
		return
	for id in before:
		if not seats.has(id) and id != net.id:
			left.emit(before[id].name)
	for id in seats:
		if not before.has(id) and id != net.id:
			var code: String = seats[id].code
			joined.emit(seats[id].name, known.has(code))
	for id in seats:
		if seats[id].code != "":
			known[seats[id].code] = true


func _publish() -> void:
	net.publish({"t": "room", "game": GAME, "seats": seats, "level": level, "seed": seed_value, "round": round_no, "coop": coop, "live": live(), "sync": true, "host": net.id})


func _on_connected() -> void:
	if migrating:
		migrating = false
		attempts = []
		notice.emit("Sekarang kamu jadi host" if net.hosting else "Tersambung lagi")
	if net.hosting:
		host_id = net.id
		seats[net.id] = clean(mine)
		_publish()
	else:
		net.send(_packet("join"))
	changed.emit()


func _packet(kind: String) -> Dictionary:
	var d := mine.duplicate()
	d.t = kind
	d.game = GAME
	return d


func _on_message(from: String, msg: Dictionary) -> void:
	if net.hosting:
		var before := seats.duplicate(true)
		if msg.get("t") == "bye":
			seats.erase(from)
		elif msg.get("game") != GAME:
			return
		elif msg.get("t") == "sim":
			if seats.has(from):
				sim.emit(from, msg)
			return
		elif msg.get("t") in ["ganggu", "bangkit"]:  # teruskan ke sasarannya
			if str(msg.get("to")) == str(net.id):
				_prank(msg)
			else:
				net.publish(msg)
			return
		elif msg.get("t") == "join" and (seats.has(from) or seats.size() < Net.MAX_PLAYERS):
			var order: int = seats[from].order if seats.has(from) else _next_order()
			seats[from] = clean(msg)
			seats[from].since = round_no  # lomba sebelum dia masuk tidak diikutkan
			seats[from].order = order  # urutan dan alamat ditentukan host, bukan kiriman tamu
			seats[from].ip = net.address(from) if net.backend == "lan" else ""
			absent.erase(from)
		elif msg.get("t") == "pos" and seats.has(from):
			var kept: Dictionary = seats[from]
			seats[from] = clean(msg)
			for key in ["since", "order", "ip"]:
				seats[from][key] = kept[key]
			if playing:  # disiarkan berkala oleh _process
				return
		else:
			return
		_diff(before)
		_publish()
		changed.emit()
	elif from == "h" and msg.get("t") in ["ganggu", "bangkit"] and msg.get("game") == GAME:
		_prank(msg)
	elif from == "h" and msg.get("t") == "sim" and msg.get("game") == GAME:
		sim.emit(from, msg)
	elif from == "h" and msg.get("t") == "room" and msg.get("game") == GAME:
		var list = msg.get("seats")
		if not list is Dictionary:
			return
		var before := seats.duplicate(true)
		seats = {}
		for id in list:
			if list[id] is Dictionary:
				seats[str(id)] = clean(list[id])
		_diff(before)
		level = maxi(int(msg.get("level", 1)), 0)  # co-op: nomor peta mulai 0
		seed_value = int(msg.get("seed", 1))
		coop = bool(msg.get("coop", false))
		var latest := int(msg.get("round", 0))
		live_now = bool(msg.get("live", false))
		synced = bool(msg.get("sync", false))
		host_id = str(msg.get("host", ""))
		if seats.has(net.id) and latest > maxi(round_no, seats[net.id].since):
			round_no = latest
			playing = true
			started.emit(seed_value, level)
		elif seats.has(net.id) and not greeted:
			greeted = true
			if live_now and latest > 0 and not playing:  # masuk saat lomba berjalan
				late.emit(level, seed_value)
		changed.emit()


func _process(delta: float) -> void:
	if migrating:
		retry -= delta
		if retry <= 0.0:
			_attempt()
		if migrating:
			return
	if not absent.is_empty():
		absent_wait -= delta
		if absent_wait <= 0.0:  # yang tidak kembali dikeluarkan supaya lomba bisa selesai
			for id in absent:
				if seats.has(id):
					left.emit(seats[id].name)
					seats.erase(id)
			absent = {}
			_publish()
			changed.emit()
	if not busy():
		return
	unseated = 0.0 if net.hosting or seats.has(net.id) else unseated + delta
	if unseated > Net.JOIN_WAIT:
		net._fail("Host tidak menjawab atau room sudah penuh")
		return
	tick += delta
	var every := 0.15 if net.backend == "lan" else 0.7
	if tick < every:
		return
	tick = 0.0
	if net.hosting:
		if playing and seats.has(net.id):
			_publish()
	elif not seats.has(net.id):
		if net.backend == "online" and net.code != "" or net.backend == "lan" and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			net.send(_packet("join"))  # ulangi sampai host mencatat
			tick = -1.0
	elif playing and (net.backend == "lan" or net.writer.queue.size() < 3):  # internet lambat: lewati
		net.send(_packet("pos"))
