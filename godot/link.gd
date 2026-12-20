# Update terakhir: Minggu, 20/12/2026 19:30 WIB
# Tautan undangan Mabar: satu-satunya pembuat dan pembaca. Isi tautan dari luar tidak dipercaya.
extends RefCounted

const BASE := "https://rynnn10.github.io/rimba-tycoon-rilis/join"
const SCHEME := "rimbatycoon://join"
# true SESUDAH halaman web/join terpasang di BASE (GitHub Pages). Sebelum itu tautan web akan 404,
# jadi yang dibagikan tautan unduh APK + tautan game untuk tombol "Tempel & Gabung".
const WEB_LIVE := false
const PORT := 7777
const MODES := {"tebang": "Lomba Tebang", "bos": "Lawan Bos Bersama", "api": "Jaga Api Unggun"}
const HISTORY_FLAG := 0x00100000  # FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY: dibuka dari daftar aplikasi terakhir


# room = {t: "online", k} atau {t: "lan", ip, p}; m boleh kosong.
static func query(room: Dictionary, version: String) -> String:
	var parts := ["t=" + room.t]
	if room.t == "online":
		parts.append("k=" + room.k)
	else:
		parts.append("ip=" + room.ip)
		parts.append("p=%d" % room.get("p", PORT))
	if room.get("m", "") != "":
		parts.append("m=" + room.m)
	parts.append("v=" + version)
	return "?" + "&".join(parts)


static func web(room: Dictionary, version: String) -> String:
	return BASE + query(room, version)


static func app(room: Dictionary, version: String) -> String:
	return SCHEME + query(room, version)


static func _ipv4(text: String) -> bool:
	var parts := text.split(".")
	return parts.size() == 4 and Array(parts).all(func(x): return x.is_valid_int() and x.length() <= 3 and not x.begins_with("-") and not x.begins_with("+") and int(x) <= 255)


# Terima: tautan web/game (boleh di tengah teks undangan), kode 6 angka, atau IP host. Cacat = {}.
static func parse(text: String) -> Dictionary:
	if text.length() > 2000:
		return {}
	var plain := text.replace(" ", "").strip_edges()
	if plain.length() == 6 and plain.is_valid_int() and int(plain) >= 0 and not plain.begins_with("+") and not plain.begins_with("-"):
		return {"t": "online", "k": plain, "m": "", "v": ""}
	if _ipv4(plain):
		return {"t": "lan", "ip": plain, "p": PORT, "m": "", "v": ""}
	var finder := RegEx.create_from_string("(?:rimbatycoon://join|https://rynnn10\\.github\\.io/rimba-tycoon-rilis/join(?:/index\\.html|/)?)\\?([^\\s#]*)")
	var found := finder.search(text)
	if not found:
		return {}
	var q := {}
	for pair in found.get_string(1).split("&", false):
		var kv := pair.split("=", true, 1)
		if kv.size() != 2 or q.has(kv[0]):
			return {}
		q[kv[0]] = kv[1]
	var mode: String = q.get("m", "")
	var version: String = q.get("v", "")
	if (mode != "" and not MODES.has(mode)) or version.length() > 12 or not RegEx.create_from_string("^[0-9.]*$").search(version):
		return {}
	match q.get("t", ""):
		"online":
			var k: String = q.get("k", "")
			if k.length() == 6 and RegEx.create_from_string("^[0-9]{6}$").search(k):
				return {"t": "online", "k": k, "m": mode, "v": version}
		"lan":
			var ip: String = q.get("ip", "")
			var port: String = q.get("p", str(PORT))
			if _ipv4(ip) and RegEx.create_from_string("^[0-9]{4,5}$").search(port) and int(port) >= 1024 and int(port) <= 65535:
				return {"t": "lan", "ip": ip, "p": int(port), "m": mode, "v": version}
	return {}


# Teks singkat untuk konfirmasi: "Jaga Api Unggun, kode 123456".
static func title(room: Dictionary) -> String:
	var where: String = "kode " + room.k if room.t == "online" else "host " + room.ip
	return "%s, %s" % [MODES.get(room.get("m", ""), "Mabar"), where]


# Pesan siap kirim untuk lembar Bagikan dan tombol Salin Undangan.
static func message(who: String, room: Dictionary, version: String, apk: String) -> String:
	var lines := ["%s mengajakmu Mabar di Rimba Tycoon (%s)." % [who, MODES.get(room.get("m", ""), "Lomba Tebang / Lawan Bos / Jaga Api")]]
	if WEB_LIVE:
		lines.append("Ketuk untuk masuk (belum punya game: APK terunduh):\n" + web(room, version))
	else:
		lines.append("Belum punya game? Unduh APK: " + apk)
		lines.append("Sudah punya? Salin pesan ini, buka Sosial, Mabar, tekan Tempel & Gabung.\n" + app(room, version))
	lines.append("Kode room: %s" % room.k if room.t == "online" else "IP host: %s" % room.ip)
	lines.append("Lewat internet, boleh beda jaringan." if room.t == "online" else "Harus di Wi-Fi atau hotspot yang sama.")
	return "\n".join(lines)


# Tautan yang membuka game ini (Android). Dibaca sekali lalu dihapus supaya kembali dari Home tidak masuk ulang.
static func take() -> Dictionary:
	if not Engine.has_singleton("AndroidRuntime"):
		return {}
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var intent = activity.getIntent()
	if intent == null:
		return {}
	var data = intent.getDataString()
	var flags := int(intent.getFlags())
	if data != null:
		intent.setData(null)
	JavaClassWrapper.get_exception()  # galat Java tidak boleh tertinggal
	if data == null or flags & HISTORY_FLAG:
		return {}
	return parse(str(data))
