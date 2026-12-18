# Update terakhir: Jumat, 18/12/2026 23:44 WIB
# Suara, musik, dan pengaturan + rekor yang disimpan (pola sfx.gd Nusapoli).
extends Node

var CONFIG := "user://config.cfg"
const NAMES := ["chop", "fall", "power", "hit", "jump", "tap", "win", "lose", "combo"]

var opt := {"sfx": true, "music": true, "vibe": true, "mute": false, "sfx_vol": 1.0, "music_vol": 0.7,
	"name": "", "unlocked": 1, "best": {}, "stars": {}, "profile": {}, "fps": false, "lite": false, "gfx": 0, "cap30": false, "weather": true, "sky": 0, "meter": true, "assist": true, "crash": "", "crash_seen": 0, "hud": {}, "menu": {}}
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
	for i in 8:
		players.append(AudioStreamPlayer.new())
		add_child(players[i])
	for n in NAMES:
		streams[n] = load("res://assets/sfx/%s.ogg" % n)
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


# Siang-malam: 0 ikut jam HP, 1 bergulir (4 menit sekali putar), 2 selalu siang.
static func night_amount(mode: int, hour: int, seconds: float) -> float:
	if mode == 2:
		return 0.0
	if mode == 1:
		return clampf(0.5 - cos(seconds / 240.0 * TAU), 0.0, 1.0)
	return 1.0 if hour >= 18 or hour < 6 else 0.0


# Poni/lubang kamera: seluruh tombol dikecilkan ke tengah sebesar sisi yang paling terpotong.
static func safe_fit(view: Vector2, window: Vector2, safe: Rect2, screen: Vector2) -> Transform2D:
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
	if opt.mute or not opt.sfx or not streams.has(name) or not allowed(last_play, name, Time.get_ticks_msec()):
		return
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
