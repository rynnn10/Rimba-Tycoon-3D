# Update terakhir: Rabu, 23/12/2026 23:19 WIB
# Mode LIVE: penghubung WebSocket ke live-server (TikTok LIVE -> Node.js -> sini), antrean efek, dan rekor LIVE.
# Node ini hanya ada selama saklar LIVE menyala; BIASA = dibebaskan, tidak ada koneksi apa pun.
extends Node

const STORE := "user://live.json"  # alamat, username, rekor LIVE. Kode pairing dan nama penonton TIDAK disimpan.
const MAX_QUEUE := 30
const GAP := 0.5  # detik antar efek = paling banyak 2 efek per detik
const SEEN_MAX := 500
const SILENT := 30.0  # tanpa kabar sebegini lama = anggap putus
const BEAT := 10.0
const TYPES := ["gift", "like", "follow", "comment"]
const MODES := Game.LIVE_MODES
const STATES := {"mati": "Mati", "menghubungkan": "Menghubungkan", "terhubung": "Terhubung", "putus": "Putus"}

signal changed  # status atau antrean berubah

var url := ""
var code := ""  # hanya di memori
var user := ""
var state := "mati"
var error := ""
var queue: Array = []
var seen: Array = []
var notes: Array = []  # catatan untuk pengembang: penggabungan, antrean penuh, pesan ditolak
var counts := {"masuk": 0, "ganda": 0, "rusak": 0, "gabung": 0, "ganti": 0}
var wanted := false
var peer: WebSocketPeer
var retry := 1.0
var retry_in := 0.0
var beat_in := BEAT
var quiet := 0.0
var gap := 0.0
var spill := 0  # efek yang tidak muat di antrean, dibayar sebagai isi JURUS
var hello := false
var conn := 0.0


# ---------- pemeriksaan (murni, dipakai tes) ----------

# Pesan dari server -> bentuk bersih, atau {} bila rusak. Angka dijepit, nama dipotong.
static func check(msg) -> Dictionary:
	if not msg is Dictionary or str(msg.get("v", 0)).to_int() != 1:
		return {}
	var id := str(msg.get("id", ""))
	var effect := str(msg.get("effect", ""))
	if id == "" or id.length() > 64 or not str(msg.get("type", "")) in TYPES or not effect in Game.LIVE_FX:
		return {}
	var params = msg.get("params", {})
	var dur := 8.0
	if params is Dictionary:
		dur = clampf(str(params.get("dur", 8)).to_float(), 1.0, 15.0)
	return {"id": id, "type": str(msg.type), "user": clean_name(str(msg.get("user", ""))), "gift": str(msg.get("gift", "")).left(30),
		"count": clampi(str(msg.get("count", 1)).to_int(), 1, 9999), "coins": clampi(str(msg.get("coins", 0)).to_int(), 0, 10000000), "effect": effect, "dur": dur, "n": 1}


static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127:
			out += ch
	return out.left(20)


# ws:// hanya untuk jaringan sendiri (localhost, LAN, Tailscale 100.64-127.x). Internet wajib wss://.
static func url_ok(u: String) -> bool:
	var low := u.strip_edges().to_lower()
	if low.begins_with("wss://") and low.length() > 8:
		return true
	if not low.begins_with("ws://"):
		return false
	var host := low.substr(5).split("/")[0].split(":")[0]
	if host in ["localhost", "127.0.0.1"] or host.ends_with(".local"):
		return true
	var part: Array = Array(host.split("."))
	if part.size() != 4 or not part.all(func(x): return x.is_valid_int()):
		return false
	var a := int(part[0])
	var b := int(part[1])
	return a == 10 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 100 and b >= 64 and b <= 127)


# ---------- penyimpanan ----------

static func load_store() -> Dictionary:
	var out := {"url": "", "user": "", "best": {}, "feed": true}
	var f := FileAccess.open(STORE, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	if data is Dictionary:
		out.url = str(data.get("url", "")).left(200)
		out.user = str(data.get("user", "")).left(40)
		out.feed = bool(data.get("feed", true))
		var best = data.get("best", {})
		if best is Dictionary:
			for how in MODES:
				out.best[how] = maxi(int(best.get(how, 0)), 0)
	return out


static func save_store(store: Dictionary) -> void:
	var f := FileAccess.open(STORE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"url": store.url, "user": store.user, "feed": store.feed, "best": store.best}))


# ---------- sambungan ----------

func start(address: String, pairing: String, name_: String) -> bool:
	stop()
	url = address.strip_edges()
	code = pairing.strip_edges()
	user = name_.strip_edges().trim_prefix("@")
	if not url_ok(url):
		error = "Alamat harus wss:// (atau ws:// di jaringan sendiri)"
		_to("putus")
		return false
	error = ""
	wanted = true
	retry = 1.0
	_open()
	return true


func stop() -> void:
	wanted = false
	if peer:
		peer.close()
	peer = null
	queue.clear()
	spill = 0
	_to("mati")


func _open() -> void:
	peer = WebSocketPeer.new()
	peer.inbound_buffer_size = 65536
	if peer.connect_to_url(url) != OK:
		peer = null
		_lost()
		return
	quiet = 0.0
	conn = 0.0
	hello = false
	_to("menghubungkan")


func _lost() -> void:
	if peer:
		peer.close()
	peer = null
	if not wanted:
		return
	retry_in = retry
	retry = minf(retry * 2.0, 30.0)
	_to("putus")


func _to(next: String) -> void:
	if state != next:
		state = next
		changed.emit()


func _process(delta: float) -> void:
	gap = maxf(gap - delta, 0.0)
	if peer == null:
		if wanted and state == "putus":
			retry_in -= delta
			if retry_in <= 0.0:
				_open()
		return
	peer.poll()
	match peer.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not hello:
				hello = true
				peer.send_text(JSON.stringify({"type": "hello", "code": code, "user": user}))
			quiet += delta
			beat_in -= delta
			if beat_in <= 0.0:
				beat_in = BEAT
				peer.send_text('{"type":"ping"}')
			while peer.get_available_packet_count() > 0:
				quiet = 0.001
				_read(peer.get_packet().get_string_from_utf8())
			if quiet > SILENT:
				_lost()
		WebSocketPeer.STATE_CONNECTING:
			conn += delta
			if conn > 10.0:
				_lost()
		WebSocketPeer.STATE_CLOSED:
			_lost()


func _read(text: String) -> void:
	var msg = JSON.parse_string(text)
	if not msg is Dictionary:
		counts.rusak += 1
		return
	match str(msg.get("type", "")):
		"hello_ok":
			retry = 1.0
			_to("terhubung")
		"error":
			error = str(msg.get("reason", "ditolak")).left(60)
			wanted = false  # kode salah dsb: mengulang tidak membantu
			if peer:
				peer.close()
			peer = null
			_to("putus")
		"pong":
			pass
		_:
			push(msg)


# ---------- antrean ----------

# Satu pintu masuk: pesan jaringan dan Tes Efek sama-sama lewat sini.
func push(msg) -> bool:
	var item := check(msg)
	if item.is_empty():
		counts.rusak += 1
		_note("pesan ditolak")
		return false
	if item.id in seen:
		counts.ganda += 1
		return false
	seen.append(item.id)
	if seen.size() > SEEN_MAX:
		seen.pop_front()
	counts.masuk += 1
	_enqueue(item)
	return true


func _enqueue(item: Dictionary) -> void:
	var spawns: bool = item.effect in ["musuh_elit", "kera_penjarah"]
	if not spawns:  # efek sejenis yang menunggu digabung (jurus_10 berlaku sebanyak gabungannya)
		for waiting in queue:
			if waiting.effect == item.effect:
				waiting.n = mini(waiting.n + 1, 10) if item.effect == "jurus_10" else waiting.n
				waiting.dur = maxf(waiting.dur, item.dur)
				counts.gabung += 1
				_note("digabung: %s" % item.effect)
				changed.emit()
				return
	if queue.size() >= MAX_QUEUE:  # penuh: jadi isi JURUS (dihitung di spill), tidak dibuang diam-diam
		counts.ganti += 1
		spill += 1
		_note("antrean penuh: %s jadi isi JURUS" % item.effect)
		changed.emit()
		return
	queue.append(item)
	changed.emit()


# Efek berikutnya bila sudah waktunya dan permainan sedang bebas; kosong bila belum.
func take(busy: bool) -> Dictionary:
	if busy or gap > 0.0 or (queue.is_empty() and spill == 0):
		return {}
	gap = GAP
	changed.emit()
	if queue.is_empty():
		var fill := {"id": "isi", "type": "gift", "user": "", "gift": "", "count": spill, "coins": 0, "effect": "jurus_10", "dur": 8.0, "n": mini(spill, 10)}
		spill = 0
		return fill
	return queue.pop_front()


# Efek MUSUH yang ditunda game (batas MUSUH): kembali ke depan antrean, coba lagi sebentar lagi.
func hold(item: Dictionary) -> void:
	queue.push_front(item)
	gap = 1.5


func _note(text: String) -> void:
	notes.append(text)
	if notes.size() > 60:
		notes.pop_front()
