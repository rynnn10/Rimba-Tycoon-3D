extends Node
# Update terakhir: Senin, 21/12/2026 10:58 WIB
# Disalin dari Nusapoli (tanpa suara dan profil server).
# Mabar. Host memegang permainan: pemain mengirim aksi lewat send(), host menyiarkan lewat publish().
#  - LAN / hotspot: ENet langsung antar HP, tanpa internet.
#  - Online: Firebase Realtime Database (fire.gd), perubahan didorong server.
#    rooms/<kode> = {host, state, acts/<id> = {p, m}}. Profil tetap di Google Apps Script (gas/Code.gs).

signal connected  # room siap (host) atau berhasil masuk (pemain)
signal message(from: String, msg: Dictionary)
signal status(text: String)
signal failed(text: String)
signal found(ip: String, host_name: String)
signal lost  # Wi-Fi: sambungan ke host putus (mabar.gd memutuskan sambung ulang / pindah host)

var host_ip := ""  # Wi-Fi: alamat host yang sedang disambung

const PORT := 7777
const BEACON_PORT := 7778
const TAG := "RIMBA"
const MAX_PLAYERS := 4
const ROOM_VER := 7301  # penanda room Rimba (bukan versi game): database-nya dipakai juga oleh game lain
const JOIN_WAIT := 20.0  # detik menunggu server sebelum menyerah
const MIGRATE_AFTER := 45.0  # tanpa detak host selama ini, pemain lain memilih host baru (tanpa pengganti: ROOM_DEAD)

var backend := ""  # "", lan, online
var host_label := "Pemain"
var hosting := false
var id := ""
var code := ""

var udp: PacketPeerUDP
var beacon := false
var tick := 0.0
var peers := {}  # LAN: peer id -> id pemain
var last_state := {}

var writer: Fire  # kirim aksi / state
var reader: Fire  # aliran perubahan dari server
var pending := {}  # hanya keadaan terbaru yang perlu dikirim
var done_acts := {}  # aksi yang sudah diproses host
var waited := 0.0  # lama membuat / masuk room
var seq := 0
var beat_wait := 0.0  # host: kapan detak berikutnya
var beat_age := -1.0  # tamu: lama sejak detak terakhir; -1 = host lama, tidak mengirim detak
var can_migrate := false  # online: ada pemain lain yang bisa jadi host, jadi host hilang bukan akhir room (diatur mabar.gd)


func _ready() -> void:
	id = "%08x%08x" % [randi(), randi()]
	multiplayer.peer_connected.connect(func(peer):
		if hosting and not last_state.is_empty():
			_down.rpc_id(peer, last_state))
	multiplayer.peer_disconnected.connect(func(peer):
		if hosting and peers.has(peer):
			message.emit(peers[peer], {"t": "bye"})
			peers.erase(peer))
	multiplayer.connected_to_server.connect(func():
		var server := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1)
		server.set_timeout(0, 3000, 6000)  # host mati mendadak ketahuan dalam hitungan detik
		connected.emit())
	multiplayer.connection_failed.connect(func(): _fail("Gagal terhubung ke host."))
	multiplayer.server_disconnected.connect(func(): lost.emit())


static func pack(d: Dictionary) -> String:
	return Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))


static func unpack(text: String):
	var raw := Marshalls.base64_to_raw(text)
	if raw.is_empty():
		return null
	return JSON.parse_string(raw.decompress_dynamic(200000, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())


func send(msg: Dictionary) -> void:
	if backend == "lan":
		if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_up.rpc_id(1, id, msg)
	elif backend == "online":
		seq += 1
		writer.request(HTTPClient.METHOD_PUT, "rooms/%s/acts/%s-%d-%d" % [code, id, Time.get_ticks_msec(), seq],
			JSON.stringify({"p": id, "m": JSON.stringify(msg)}), _written)


func publish(msg: Dictionary, keep := true) -> void:
	if keep:  # keadaan yang dikirim ke pemain yang baru tersambung
		last_state = msg
	if backend == "lan":
		if is_inside_tree() and not multiplayer.get_peers().is_empty():
			_down.rpc(msg)
	elif backend == "online":
		pending = merge(pending, msg)


# Lewat internet pesan menjadi JSON, yang tidak mengenal Vector2: bungkus saat kirim, buka saat terima.
static func wire(v):
	if v is float:
		return snappedf(v, 0.01)  # dua angka di belakang koma cukup; paket jadi jauh lebih pendek
	if v is Vector2:
		return {"v2": [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]}
	if v is Array:
		return v.map(wire)
	if v is Dictionary:
		var out := {}
		for key in v:
			out[key] = wire(v[key])
		return out
	return v


static func unwire(v):
	if v is Array:
		return v.map(unwire)
	if v is Dictionary:
		if v.size() == 1 and v.get("v2") is Array and v.v2.size() == 2:
			return Vector2(float(v.v2[0]), float(v.v2[1]))
		var out := {}
		for key in v:
			out[key] = unwire(v[key])
		return out
	return v


# Server hanya punya satu kolom state: kiriman yang belum terkirim tidak boleh menghapus
# musuh bersama ("sim", kejadiannya disambung) atau pesan bangkit/ganggu ("notes").
static func merge(old: Dictionary, msg: Dictionary) -> Dictionary:
	var out := msg.duplicate()
	var notes: Array = old.get("notes", [])
	if msg.get("t") != "room":
		notes = notes + [msg]
		out = old.duplicate() if old.get("t") == "room" else {"t": "notes", "game": msg.get("game", "")}
	if not notes.is_empty():
		out.notes = notes
	var sim: Dictionary = old.get("sim", {})
	if msg.has("sim"):
		var fresh: Dictionary = msg.sim.duplicate()
		fresh.ev = sim.get("ev", []) + fresh.get("ev", [])
		sim = fresh
	if not sim.is_empty():
		out.sim = sim
	return out


func stop() -> void:
	if backend == "online" and code != "":
		# pamit; node terpisah supaya tidak terpotong reset. Host menghapus room: tamu tahu host keluar.
		var h := HTTPRequest.new()
		add_child(h)
		h.timeout = 10.0  # tanpa ini node pamit menggantung bila internet mati
		h.request_completed.connect(func(_a, _b, _c, _d): h.queue_free())
		if hosting and can_migrate:  # masih ada pemain: room tidak dihapus, kolom host dikosongkan supaya pengganti segera tahu
			h.request(Fire.url("rooms/%s/host" % code), [], HTTPClient.METHOD_PUT, '""')
		elif hosting:
			h.request(Fire.url("rooms/" + code), [], HTTPClient.METHOD_DELETE)
		else:
			h.request(Fire.url("rooms/%s/acts/bye-%s-%d" % [code, id, Time.get_ticks_msec()]), [], HTTPClient.METHOD_PUT, JSON.stringify({"p": id, "m": '{"t":"bye"}'}))
	if is_inside_tree() and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if udp:
		udp.close()
		udp = null
	for f in [writer, reader]:
		if f:
			f.close()
	writer = null
	reader = null
	backend = ""
	code = ""
	hosting = false
	beacon = false
	pending = {}
	beat_age = -1.0
	peers.clear()
	last_state = {}
	done_acts.clear()


func _fail(text: String) -> void:
	code = ""  # room sudah tidak ada, tidak usah pamit
	stop()
	failed.emit(text)


# ---------- LAN / hotspot ----------

# Alamat Wi-Fi seorang tamu, menurut host.
func address(player: String) -> String:
	for peer in peers:
		if peers[peer] == player:
			return (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer).get_remote_address()
	return ""


func host_lan() -> void:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		failed.emit("Port %d sedang dipakai." % PORT)
		return
	multiplayer.multiplayer_peer = peer
	backend = "lan"
	hosting = true
	udp = PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	beacon = true
	connected.emit()


func search_lan() -> void:
	stop()
	udp = PacketPeerUDP.new()
	if udp.bind(BEACON_PORT) != OK:
		udp = null
		status.emit("Tidak bisa mencari otomatis, ketik IP host.")
		return
	status.emit("Mencari host di Wi-Fi/hotspot... (atau ketik IP host)")


func join_lan(ip: String, port := PORT) -> void:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if not ip.is_valid_ip_address() or peer.create_client(ip, port) != OK:
		failed.emit("IP host tidak valid (contoh: 192.168.1.5).")
		return
	multiplayer.multiplayer_peer = peer
	backend = "lan"
	host_ip = ip
	status.emit("Menghubungkan ke %s..." % ip)


func local_ips() -> PackedStringArray:
	var a := PackedStringArray()
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			a.append(ip)
	return a


@rpc("authority", "reliable")
func _down(msg: Dictionary) -> void:
	message.emit("h", msg)


@rpc("any_peer", "reliable")
func _up(from: String, msg: Dictionary) -> void:
	if not hosting:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not peers.has(peer):
		peers[peer] = from.left(32)
	message.emit(peers[peer], msg)  # satu koneksi tidak bisa menyamar jadi pemain lain


# ---------- Online (Firebase) ----------

func online_create() -> void:
	if Fire.HOST == "":
		failed.emit("Server online belum disiapkan.")
		return
	_begin()
	hosting = true
	status.emit("Membuat room...")
	_try_create()


func _try_create() -> void:
	var room := str(randi_range(100000, 999999))
	writer.request(HTTPClient.METHOD_GET, "rooms/%s/host" % room, "", func(http_code: int, used):
		if not _ok(http_code):
			return
		if used != null:  # kode sudah dipakai orang lain; bila room Rimba lama yang ditinggalkan, bersihkan
			_sweep(room)
			_try_create()
			return
		writer.request(HTTPClient.METHOD_PUT, "rooms/" + room, JSON.stringify({"host": id, "state": "", "ver": ROOM_VER}), func(put_code: int, _data):
			if not _ok(put_code):
				return
			code = room
			_beat()
			reader.listen("rooms/%s/acts" % room, _on_acts)
			connected.emit()))


# Detak host disimpan di acts/beat: aturan database menolak kolom baru di akar room.
func _beat() -> void:
	beat_wait = Data.ROOM_BEAT
	writer.request(HTTPClient.METHOD_PUT, "rooms/%s/acts/beat" % code, JSON.stringify({"p": id, "m": "{}", "at": {".sv": "timestamp"}}), _written)


# Room Rimba yang detaknya sudah lebih dari sehari: hapus. Longgar, karena pembandingnya jam HP ini.
func _sweep(room: String) -> void:
	writer.request(HTTPClient.METHOD_GET, "rooms/%s/acts/beat" % room, "", func(_c: int, beat):
		if beat is Dictionary and Time.get_unix_time_from_system() * 1000.0 - float(beat.get("at", 0)) > 86400000.0:
			writer.request(HTTPClient.METHOD_DELETE, "rooms/" + room))


func online_join(room: String) -> void:
	if not room.is_valid_int() or room.length() != 6:
		failed.emit("Kode room online harus 6 angka.")
		return
	_begin()
	status.emit("Masuk room...")
	writer.request(HTTPClient.METHOD_GET, "rooms/%s/ver" % room, "", func(http_code: int, ver):
		if not _ok(http_code):
			return
		var bad := room_problem(ver)
		if bad != "":
			_fail(bad)
			return
		_check_alive(room))


# Room yang hostnya sudah mati ditolak langsung: bandingkan detaknya dengan jam server.
func _check_alive(room: String) -> void:
	writer.request(HTTPClient.METHOD_GET, "rooms/%s/acts/beat" % room, "", func(_c: int, beat):
		if not beat is Dictionary:  # host versi lama
			_enter(room)
			return
		writer.request(HTTPClient.METHOD_PUT, "rooms/%s/acts/t-%s" % [room, id], JSON.stringify({"p": id, "m": "{}", "at": {".sv": "timestamp"}}), func(_p: int, probe):
			if probe is Dictionary and Data.beat_dead(float(beat.get("at", 0)), float(probe.get("at", 0))):
				writer.request(HTTPClient.METHOD_DELETE, "rooms/" + room, "", func(_d: int, _e): _fail(Data.ROOM_GONE))
				return
			_enter(room)))


func _enter(room: String) -> void:
	code = room
	reader.listen("rooms/%s" % room, _on_room)
	connected.emit()


# Kenapa room tidak bisa dimasuki ("" = boleh). 73xx = format room Rimba yang lain.
static func room_problem(ver) -> String:
	if ver == null:
		return "Room tidak ditemukan atau sudah berakhir"
	if int(ver) == ROOM_VER:
		return ""
	return "Versi game host berbeda: perbarui game di kedua HP" if int(ver) / 100 == ROOM_VER / 100 else "Itu bukan room Rimba Tycoon"


func _begin() -> void:
	stop()
	backend = "online"
	waited = 0.0
	writer = Fire.new()
	reader = Fire.new()


func _ok(http_code: int) -> bool:
	if http_code == 200:
		return true
	_fail("Tidak bisa terhubung. Periksa internet, lalu coba lagi." if http_code == 0 else "Server online (Firebase) menolak, kode %d." % http_code)
	return false


func _written(http_code: int, _data) -> void:
	_ok(http_code)


# Host: aksi pemain. Data pertama berisi semua aksi, berikutnya satu per satu.
func _on_acts(kind: String, data) -> void:
	if kind == "error":
		_fail("Server online menolak (kode %d)." % int(data))
		return
	if not data is Dictionary or not data.data is Dictionary:
		return
	var acts: Dictionary = data.data if data.path == "/" else {str(data.path).trim_prefix("/"): data.data}
	var keys := acts.keys()
	keys.sort()
	for key in keys:
		var act = acts[key]
		if key == "beat" or done_acts.has(key) or not act is Dictionary or backend != "online":
			continue
		done_acts[key] = false  # false = belum dihapus dari server
		var msg = JSON.parse_string(str(act.get("m", "")))
		if msg is Dictionary:
			message.emit(str(act.get("p", "")), msg)


# Tamu: seluruh room {host, state, acts}. Dari acts hanya suara pemain lain yang dipakai. null = room dihapus.
func _on_room(kind: String, data) -> void:
	if kind == "error":
		_fail("Server online menolak (kode %d)." % int(data))
		return
	if not data is Dictionary:
		return
	var changes := {}
	var base := str(data.path).trim_prefix("/")
	if data.data is Dictionary and (base == "" or base == "acts"):
		for key in data.data:  # kunci patch boleh berupa "acts/xyz"
			changes[key if base == "" else base + "/" + key] = data.data[key]
	elif base == "":
		_host_gone()
		return
	else:
		changes[base] = data.data
	var live: bool = base != ""  # data awal berisi suara lama: tidak diputar
	for key in changes:
		var value = changes[key]
		if (key == "acts" and value is Dictionary and value.has("beat")) or key == "acts/beat":
			beat_age = 0.0
		if key == "acts" and value is Dictionary:
			continue
		if key == "host" and live and str(value) == "":  # host pamit tetapi room tetap ada
			_host_gone()
			return
		if key == "state":
			if value == null:
				_host_gone()
				return
			var state = unpack(str(value)) if str(value) != "" else null
			if state is Dictionary:
				message.emit("h", state)
		elif live and str(key).begins_with("acts/") and value is Dictionary:
			var msg = JSON.parse_string(str(value.get("m", "")))
			if msg is Dictionary and msg.get("t") == "v":  # sisa fitur suara, diabaikan
				message.emit("h", msg)
		if backend != "online":
			return


# Host hilang (room dihapus, atau kolom host dikosongkan): pindah host bila ada pengganti, kalau tidak room berakhir.
func _host_gone() -> void:
	if can_migrate:
		beat_age = 0.0
		lost.emit()
	else:
		_fail("Host keluar.")


# Pemain pengganti: pakai room yang sama (tulis ulang bila sudah dihapus), lalu jadi host.
func online_takeover() -> void:
	if backend != "online" or code == "":
		return
	hosting = true
	beat_age = -1.0
	pending = {}
	done_acts.clear()
	reader.close()
	reader = Fire.new()
	writer.request(HTTPClient.METHOD_PUT, "rooms/" + code, JSON.stringify({"host": id, "state": "", "ver": ROOM_VER}), func(put_code: int, _data):
		if not _ok(put_code):
			return
		_beat()
		reader.listen("rooms/%s/acts" % code, _on_acts)
		connected.emit())


# Host: kirim state terbaru, sekalian membuang aksi yang sudah diproses.
func _publish_online() -> void:
	var patch := {}
	if not pending.is_empty():
		patch.state = pack(pending)
	pending = {}
	for key in done_acts:
		if not done_acts[key]:
			patch["acts/" + key] = null
			done_acts[key] = true
	writer.request(HTTPClient.METHOD_PATCH, "rooms/" + code, JSON.stringify(patch), _written)


func _process(delta: float) -> void:
	tick += delta
	if udp and beacon and tick >= 1.0:
		tick = 0.0
		var targets := ["255.255.255.255"]
		for ip in local_ips():
			targets.append(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")
		for t in targets:
			udp.set_dest_address(t, BEACON_PORT)
			udp.put_packet((TAG + "|" + host_label.left(14)).to_utf8_buffer())
	elif udp and not beacon:
		var host_ip := ""
		var host_name := ""
		while udp.get_available_packet_count() > 0:
			var packet := udp.get_packet().get_string_from_utf8()
			if packet.begins_with(TAG):
				host_ip = udp.get_packet_ip()
				host_name = packet.get_slice("|", 1)
		if host_ip != "":  # dikirim sesudah loop: penerimanya menutup udp (dulu aplikasi mental)
			found.emit(host_ip, host_name)
	if backend == "online" and code != "":
		if hosting:
			beat_wait -= delta
			if beat_wait <= 0.0:
				_beat()
		elif beat_age >= 0.0:
			beat_age += delta
			if can_migrate and beat_age > MIGRATE_AFTER:
				beat_age = 0.0  # dihitung ulang; kalau pengganti juga diam, mabar.gd memilih yang berikutnya
				lost.emit()
			elif not can_migrate and beat_age > Data.ROOM_DEAD:
				_fail(Data.ROOM_GONE)
				return
	if backend == "online" and code == "":  # offline / server lambat: jangan menunggu selamanya
		waited += delta
		if waited > JOIN_WAIT:
			_fail("Koneksi timeout: periksa internet lalu coba lagi")
	if backend == "online":
		if hosting and code != "" and writer.queue.is_empty() and (not pending.is_empty() or done_acts.values().count(false) > 6):
			_publish_online()
		writer.poll(delta)
		if backend == "online":  # bisa berhenti di tengah jawaban
			reader.poll(delta)
		if backend == "online" and maxi(writer.fails, reader.fails) == 4:
			status.emit("Koneksi ke server bermasalah, mencoba lagi...")
