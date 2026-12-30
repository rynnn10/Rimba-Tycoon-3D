# Update terakhir: Rabu, 30/12/2026 00:56 WIB
# Suara, musik, dan pengaturan + rekor yang disimpan (pola sfx.gd Nusapoli).
extends Node

var CONFIG := "user://config.cfg"
const NAMES := ["chop", "fall", "power", "hit", "jump", "tap", "win", "lose", "combo"]
const RATE := 22050
# Suara buatan kode (tanpa file). Tiap lapisan: [bentuk, nada awal, nada akhir, lama, keras, mulai].
# Bentuk: "s" sinus, "k" kotak, "g" gergaji, "n" desis (nada = seberapa cerah).
const RECIPES := {
	# ayunan per jenis senjata
	"swing_kapak": [["n", 900, 300, 0.16, 0.7, 0.0], ["s", 220, 110, 0.14, 0.3, 0.0]],
	"swing_belati": [["n", 4200, 2200, 0.07, 0.6, 0.0]],
	"swing_pedang": [["n", 3000, 900, 0.13, 0.6, 0.0], ["s", 1400, 900, 0.10, 0.15, 0.02]],
	"swing_sihir": [["s", 620, 1240, 0.18, 0.4, 0.0], ["s", 930, 1860, 0.18, 0.2, 0.03]],
	"swing_busur": [["k", 340, 90, 0.07, 0.35, 0.0], ["n", 2500, 1200, 0.10, 0.4, 0.02]],
	# kena, menurut bahan musuh
	"hit_daging": [["s", 200, 80, 0.11, 0.8, 0.0], ["n", 1200, 400, 0.07, 0.5, 0.0]],
	"hit_tulang": [["k", 700, 430, 0.05, 0.4, 0.0], ["k", 520, 300, 0.06, 0.35, 0.04]],
	"hit_batu": [["n", 700, 200, 0.14, 0.9, 0.0], ["s", 120, 55, 0.16, 0.7, 0.0]],
	"hit_kayu": [["s", 320, 180, 0.09, 0.7, 0.0], ["n", 1800, 700, 0.04, 0.4, 0.0]],
	"hit_hantu": [["s", 880, 300, 0.20, 0.45, 0.0], ["s", 660, 240, 0.20, 0.25, 0.02]],
	"hit_serangga": [["g", 900, 500, 0.07, 0.35, 0.0], ["n", 3500, 2000, 0.05, 0.3, 0.0]],
	"hit_salju": [["n", 5000, 1500, 0.12, 0.6, 0.0]],
	"hit_bos": [["s", 150, 45, 0.22, 0.95, 0.0], ["n", 900, 250, 0.14, 0.6, 0.0]],
	# menu: tutup popup, sakelar, bintang favorit
	"tutup": [["s", 620, 300, 0.09, 0.3, 0.0]],
	"sakelar": [["k", 520, 780, 0.05, 0.25, 0.0]],
	"bintang": [["s", 990, 990, 0.08, 0.35, 0.0], ["s", 1480, 1480, 0.14, 0.3, 0.06]],
	"lemah": [["s", 1320, 1320, 0.09, 0.5, 0.0], ["s", 1980, 1980, 0.14, 0.45, 0.05], ["n", 5000, 3000, 0.06, 0.3, 0.0]],
	"kritis": [["k", 990, 1480, 0.08, 0.3, 0.0], ["s", 150, 60, 0.14, 0.7, 0.0]],
	"desis": [["n", 7000, 1500, 0.55, 0.55, 0.0], ["n", 2600, 700, 0.35, 0.3, 0.12]],
	"tahan": [["k", 1100, 1080, 0.16, 0.3, 0.0], ["s", 2300, 2250, 0.20, 0.3, 0.0]],
	"mati": [["g", 420, 60, 0.28, 0.4, 0.0], ["n", 1600, 200, 0.25, 0.5, 0.0]],
	"mati_bos": [["g", 260, 30, 0.9, 0.55, 0.0], ["n", 900, 100, 0.8, 0.7, 0.0], ["s", 80, 35, 1.0, 0.8, 0.1]],
	# aba-aba dan jurus bos
	"awas": [["k", 1200, 1200, 0.06, 0.4, 0.0], ["k", 1200, 1200, 0.08, 0.4, 0.10]],
	"cast_terjang": [["g", 90, 380, 0.5, 0.5, 0.0]],
	"cast_meteor": [["s", 1500, 300, 0.6, 0.45, 0.0], ["n", 800, 2400, 0.6, 0.25, 0.0]],
	"cast_gelombang": [["s", 110, 220, 0.55, 0.7, 0.0], ["n", 300, 900, 0.55, 0.4, 0.0]],
	"cast_duri": [["k", 80, 60, 0.4, 0.4, 0.0], ["n", 2500, 600, 0.3, 0.35, 0.1]],
	"muncul": [["s", 180, 520, 0.22, 0.45, 0.0], ["n", 600, 1800, 0.18, 0.25, 0.0]],
	"mengamuk": [["g", 110, 70, 0.8, 0.6, 0.0], ["g", 117, 74, 0.8, 0.45, 0.0], ["n", 500, 200, 0.6, 0.35, 0.1]],
	"fase": [["k", 220, 220, 0.18, 0.35, 0.0], ["k", 165, 165, 0.22, 0.35, 0.18], ["k", 110, 110, 0.4, 0.4, 0.38]],
	"tembak": [["s", 900, 420, 0.10, 0.45, 0.0]],
	"curi": [["k", 700, 500, 0.08, 0.3, 0.0], ["k", 500, 300, 0.14, 0.3, 0.09]],
	"hentak": [["s", 90, 35, 0.4, 1.0, 0.0], ["n", 400, 120, 0.35, 0.7, 0.0]],
	# pemain
	"hindar": [["n", 600, 3500, 0.16, 0.6, 0.0]],
	"gesit": [["s", 1050, 1570, 0.10, 0.4, 0.0], ["s", 2100, 2100, 0.14, 0.3, 0.08]],
	"mendarat": [["s", 130, 60, 0.09, 0.6, 0.0], ["n", 500, 200, 0.08, 0.35, 0.0]],
	"terluka": [["g", 260, 130, 0.18, 0.5, 0.0], ["n", 900, 300, 0.10, 0.4, 0.0]],
	"jantung": [["s", 70, 45, 0.10, 0.9, 0.0], ["s", 65, 40, 0.12, 0.7, 0.18]],
	"cair": [["n", 6000, 2500, 0.18, 0.5, 0.0], ["s", 1600, 2400, 0.14, 0.2, 0.02]],
	"jurus_penuh": [["s", 660, 660, 0.14, 0.4, 0.0], ["s", 880, 880, 0.14, 0.4, 0.09], ["s", 1320, 1320, 0.35, 0.45, 0.18]],
	# barang, sumber daya, antarmuka
	"peti": [["k", 520, 520, 0.08, 0.25, 0.0], ["k", 780, 780, 0.08, 0.25, 0.08], ["s", 1560, 1560, 0.25, 0.4, 0.16]],
	"penuh": [["k", 240, 240, 0.09, 0.35, 0.0], ["k", 200, 200, 0.12, 0.35, 0.11]],
	"pedagang": [["s", 780, 780, 0.12, 0.4, 0.0], ["s", 1040, 1040, 0.12, 0.4, 0.10], ["s", 930, 930, 0.2, 0.35, 0.20]],
	"gelombang": [["g", 200, 300, 0.25, 0.4, 0.0], ["g", 300, 400, 0.3, 0.4, 0.2]],
	"pulih": [["s", 520, 1040, 0.28, 0.35, 0.0]],
	"kedip": [["s", 1800, 400, 0.12, 0.35, 0.0]],
	"hilang": [["s", 900, 1800, 0.2, 0.25, 0.0], ["n", 3000, 5000, 0.2, 0.2, 0.0]],
	"tambang": [["k", 1500, 1400, 0.04, 0.25, 0.0], ["n", 2500, 900, 0.07, 0.45, 0.0]],
	"barang_kapak": [["s", 440, 880, 0.2, 0.4, 0.0], ["s", 1320, 1320, 0.25, 0.35, 0.15]],
	"barang_bom": [["n", 900, 80, 0.7, 1.0, 0.0], ["s", 100, 30, 0.7, 0.9, 0.0]],
	"barang_lain": [["s", 700, 1050, 0.12, 0.4, 0.0], ["s", 1050, 1400, 0.14, 0.35, 0.08]],
	"koin": [["s", 1760, 1760, 0.05, 0.35, 0.0], ["s", 2350, 2350, 0.12, 0.3, 0.05]],
	"buka": [["s", 520, 700, 0.06, 0.3, 0.0]],
	"chat": [["s", 900, 900, 0.06, 0.35, 0.0], ["s", 1200, 1200, 0.08, 0.3, 0.07]],
	"siap": [["s", 660, 990, 0.14, 0.4, 0.0]],
	# penutup
	"fanfare_bos": [["k", 523, 523, 0.14, 0.25, 0.0], ["k", 659, 659, 0.14, 0.25, 0.13], ["k", 784, 784, 0.14, 0.25, 0.26], ["k", 1046, 1046, 0.55, 0.3, 0.40]],
	"fanfare_raya": [["k", 392, 392, 0.2, 0.25, 0.0], ["k", 523, 523, 0.2, 0.25, 0.18], ["k", 659, 659, 0.2, 0.25, 0.36], ["k", 784, 784, 0.2, 0.25, 0.54], ["k", 1046, 1046, 0.8, 0.3, 0.72], ["s", 131, 131, 1.2, 0.5, 0.0]],
}
const DUCK := ["cast_terjang", "cast_meteor", "cast_gelombang", "cast_duri", "mengamuk", "fase", "mati_bos", "terluka", "jurus_penuh", "fanfare_bos", "fanfare_raya", "awas"]
const STEADY := ["win", "lose", "fanfare_bos", "fanfare_raya", "jurus_penuh", "peti", "chat", "siap", "buka"]  # nada tidak diacak
const MATERIAL := {"kroco": "tulang", "zombie": "daging", "hantu": "hantu", "lebah": "serangga", "kelelawar": "serangga",
	"golem": "batu", "akar": "kayu", "kaktus": "kayu", "salju": "salju", "tameng": "tulang", "dukun": "hantu", "bos": "bos"}
# Nada dasar tiap jurus: karakter tanpa senjata juga memakai ini saat menyerang.
const TONES := {"putar": 392, "akar": 196, "koin": 988, "auman": 110, "isap": 233, "arwah": 659, "gempa": 73, "jerat": 165, "seismik": 55, "keris": 880}


static func hit_name(kind: String) -> String:
	return "hit_" + MATERIAL.get(kind, "daging")


static func swing_name(look: Dictionary, weapon_kind: String) -> String:
	return "swing_tinju_%s" % look.power.jurus if look.has("power") else "swing_" + weapon_kind


# Lapisan sebuah suara; [] bila tidak dikenal.
static func recipe(name: String) -> Array:
	if RECIPES.has(name):
		return RECIPES[name]
	if name.begins_with("swing_tinju_"):
		var low: float = TONES.get(name.trim_prefix("swing_tinju_"), 200)
		return [["n", 1400, 500, 0.12, 0.55, 0.0], ["s", low * 1.5, low, 0.12, 0.45, 0.0]]
	if name.begins_with("jurus_") and TONES.has(name.trim_prefix("jurus_")):
		var f: float = TONES[name.trim_prefix("jurus_")]
		return [["g", f, f * 3.0, 0.3, 0.4, 0.0], ["s", f * 4.0, f * 4.0, 0.4, 0.3, 0.15], ["n", 2000, 300, 0.4, 0.5, 0.1], ["s", f, f * 0.5, 0.5, 0.6, 0.1]]
	return []


static func synth(layers: Array) -> AudioStreamWAV:
	var length := 0.0
	for l in layers:
		length = maxf(length, l[5] + l[3])
	var mix := PackedFloat32Array()
	mix.resize(int(length * RATE) + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for l in layers:
		var first := int(l[5] * RATE)
		var n := int(l[3] * RATE)
		var phase := 0.0
		var held := 0.0
		for i in n:
			var t := float(i) / n
			var freq := lerpf(l[1], l[2], t)
			var v := 0.0
			if l[0] == "n":
				held = lerpf(held, rng.randf_range(-1.0, 1.0), clampf(freq / RATE * 4.0, 0.02, 1.0))
				v = held
			else:
				phase = fmod(phase + freq / RATE, 1.0)
				v = sin(phase * TAU) if l[0] == "s" else (signf(0.5 - phase) if l[0] == "k" else phase * 2.0 - 1.0)
			mix[first + i] += v * l[4] * minf(i / (RATE * 0.004), 1.0) * pow(1.0 - t, 1.6)
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


var ducking: Tween


# Musik mengecil sebentar saat suara penting.
func duck() -> void:
	if not music.playing or (fade and fade.is_running()):
		return
	if ducking:
		ducking.kill()
	var full := linear_to_db(float(opt.music_vol))
	ducking = create_tween()
	ducking.tween_property(music, "volume_db", full - 10.0, 0.08)
	ducking.tween_interval(0.5)
	ducking.tween_property(music, "volume_db", full, 0.4)

var opt := {"sfx": true, "music": true, "vibe": true, "mute": false, "sfx_vol": 1.0, "music_vol": 0.7,
	"name": "", "unlocked": 1, "best": {}, "stars": {}, "profile": {}, "fps": false, "lite": false, "gfx": 0, "cap30": false, "cap": 0, "step": 0, "weather": true, "sky": 0, "meter": true, "shake": true, "notif": false, "assist": true, "crash": "", "crash_seen": 0, "sync": {}, "akun": {}, "google": {}, "hud": {}, "menu": {}, "potret": false, "tegak": false, "hud2": {}, "menu2": {}}
var streams := {}
var players: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var next := 0


var restored := false  # simpanan utama rusak, yang dipakai cadangannya


# Baca simpanan. Bila file utama rusak atau kosong, pakai cadangannya.
static func read_cfg(path: String) -> Array:  # [ConfigFile, dari cadangan]
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK and cfg.has_section("opt"):
		return [cfg, false]
	var spare := ConfigFile.new()
	if spare.load(path + ".bak") == OK and spare.has_section("opt"):
		return [spare, true]
	return [ConfigFile.new(), false]


# Tulis aman: yang lama (bila utuh) jadi cadangan, yang baru ditulis ke .tmp lalu diganti nama.
static func write_cfg(path: String, cfg: ConfigFile) -> void:
	var old := ConfigFile.new()
	if old.load(path) == OK and old.has_section("opt"):
		DirAccess.copy_absolute(path, path + ".bak")
	if cfg.save(path + ".tmp") == OK:
		DirAccess.rename_absolute(path + ".tmp", path)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():  # simulator di PC: "-- hp=2" jadi pemain tersendiri
		if arg.begins_with("hp="):
			CONFIG = "user://config_hp%d.cfg" % int(arg.trim_prefix("hp="))
	var read := read_cfg(CONFIG)
	var cfg: ConfigFile = read[0]
	restored = read[1]
	for k in opt:
		opt[k] = cfg.get_value("opt", k, opt[k])
	opt.gfx = old_gfx(cfg, opt.gfx)
	for arg in OS.get_cmdline_user_args():  # simulator: beri nama supaya terdaftar di server dan bisa dicari sebagai teman
		if arg.begins_with("hp=") and opt.name == "":
			opt.name = "Penebang %d" % int(arg.trim_prefix("hp="))
	for i in 16:
		players.append(AudioStreamPlayer.new())
		add_child(players[i])
	for n in NAMES:
		streams[n] = load("res://assets/sfx/%s.ogg" % n)
	for kind in TONES:  # suara jurus rekaman (buatan sendiri); yang tidak ada tetap disintesis
		var berkas := "res://assets/sfx/jurus_%s.ogg" % kind
		if ResourceLoader.exists(berkas):
			streams["jurus_" + kind] = load(berkas)
	music = AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load("res://assets/music/forest_stage.ogg")
	song.loop = true
	music.stream = song
	add_child(music)
	apply_music()


# Grafis: 0 Otomatis, 1 Hemat, 2 Normal, 3 Tinggi. "lite" = Otomatis sudah turun sendiri.
static func gfx_low(o: Dictionary) -> bool:
	return o.gfx == 1 or (o.gfx == 0 and o.lite)


func low() -> bool:
	return gfx_low(opt)


# Simpanan sebelum v5.1.0: saklar "Grafis hemat" menyala berarti memilih Hemat.
static func old_gfx(cfg: ConfigFile, now: int) -> int:
	if not cfg.has_section_key("opt", "gfx") and cfg.get_value("opt", "lite", false):
		return 1
	return clampi(now, 0, 3)


const CAPS := [30, 60, 90, 120]
const SCALES := [1.0, 0.85, 0.7, 0.6]  # resolusi 3D per tingkat GRAFIS Otomatis
# Batas tinggi gambar 3D dalam piksel (HP 1080p jauh lebih berat daripada bedanya di mata). HUD tetap tajam.
const HEIGHTS := {"tinggi": 810, "normal": 720, "hemat": 600}
const AUTO_HEIGHTS := [810, 720, 650, 560]


static func scale_3d(wanted: float, height: int, pixels: float) -> float:
	return minf(wanted, height / maxf(pixels, 1.0))


static func fps_cap(o: Dictionary) -> int:  # 0 = belum memilih (simpanan lama memakai saklar 30 FPS)
	return int(o.cap) if int(o.cap) in CAPS else (30 if o.cap30 else 60)


# Di bawah angka ini Otomatis menurunkan grafis. Target paling tinggi 60: layar 90/120 tidak memaksa grafis turun.
static func fps_floor(cap: int) -> int:
	return int(mini(cap, 60) * 0.9)


# Siang-malam: 0 ikut jam HP, 1 bergulir (4 menit sekali putar), 2 selalu siang.
static func night_amount(mode: int, hour: int, seconds: float) -> float:
	if mode == 2:
		return 0.0
	if mode == 1:
		return clampf(0.5 - cos(seconds / 240.0 * TAU), 0.0, 1.0)
	return 1.0 if hour >= 18 or hour < 6 else 0.0


# Poni/lubang kamera: seluruh tombol dikecilkan ke tengah sebesar sisi yang paling terpotong.
static func safe_fit(view: Vector2, window: Vector2, safe: Rect2, screen: Vector2) -> Transform2D:
	if view.y > view.x:  # potret: poni di atas, garis gestur di bawah
		var top := maxf(safe.position.y, 0.0) * view.y / maxf(window.y, 1.0)
		var bottom := maxf(screen.y - safe.end.y, 0.0) * view.y / maxf(window.y, 1.0)
		var shrink := 1.0 - minf(top + bottom, view.y * 0.12) / maxf(view.y, 1.0)
		return Transform2D(0.0, Vector2(shrink, shrink), 0.0, Vector2(view.x * (1.0 - shrink) / 2.0, top))
	var side := maxf(maxf(safe.position.x, screen.x - safe.end.x), 0.0) * view.x / maxf(window.x, 1.0)
	side = minf(side, view.x * 0.08)
	var k := 1.0 - 2.0 * side / maxf(view.x, 1.0)
	return Transform2D(0.0, Vector2(k, k), 0.0, Vector2(side, view.y * (1.0 - k) / 2.0))


func set_opt(key: String, value) -> void:
	opt[key] = value
	var cfg: ConfigFile = read_cfg(CONFIG)[0]
	cfg.set_value("opt", key, value)
	write_cfg(CONFIG, cfg)
	if key in ["music", "music_vol", "mute"]:
		apply_music()


const GAP_MS := 50  # suara yang sama tidak ditumpuk: pukulan area ke banyak musuh tidak pecah
var last_play := {}


static func allowed(last: Dictionary, name: String, now: int) -> bool:
	if now - int(last.get(name, -GAP_MS)) < GAP_MS:
		return false
	last[name] = now
	return true


func play(name: String, volume := 1.0, pitch := 1.0) -> void:
	if opt.mute or not opt.sfx or not allowed(last_play, name, Time.get_ticks_msec()):
		return
	if not streams.has(name):  # dibuat saat pertama dipakai, lalu disimpan
		var layers := recipe(name)
		if layers.is_empty():
			return
		streams[name] = synth(layers)
	if name in DUCK:
		duck()
	if not name in STEADY:
		pitch *= randf_range(0.93, 1.07)
	next = (next + 1) % players.size()
	var p := players[next]
	p.stream = streams[name]
	p.volume_db = linear_to_db(clampf(volume * float(opt.sfx_vol), 0.001, 1.0))
	p.pitch_scale = pitch
	p.play()


func vibrate(ms: int) -> void:
	if opt.vibe:
		Input.vibrate_handheld(ms)


var fade: Tween


# Akhir pertarungan: musik bos meredup dulu, baru musik hutan.
func fade_boss() -> void:
	if ducking:
		ducking.kill()
	if not music.playing:
		boss_music(false)
		return
	fade = create_tween()
	fade.tween_property(music, "volume_db", -40.0, 0.5)
	fade.tween_callback(boss_music.bind(false))


# Musik World Boss; di luar itu musik hutan biasa.
func boss_music(on: bool) -> void:
	if fade:
		fade.kill()
		fade = null
		apply_music()
	var path := "res://assets/music/%s.ogg" % ("boss" if on else "forest_stage")
	if music.stream.resource_path == path:
		return
	var song: AudioStreamOggVorbis = load(path)
	song.loop = true
	music.stream = song
	apply_music()


func apply_music() -> void:
	if opt.mute or not opt.music or float(opt.music_vol) <= 0.0:
		music.stop()
		return
	music.volume_db = linear_to_db(float(opt.music_vol))
	if not music.playing:
		music.play()
