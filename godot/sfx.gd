# Update terakhir: Jumat, 18/12/2026 18:09 WIB
# Suara, musik, dan pengaturan + rekor yang disimpan (pola sfx.gd Nusapoli).
extends Node

var CONFIG := "user://config.cfg"
const NAMES := ["chop", "fall", "power", "hit", "jump", "tap", "win", "lose", "combo"]

var opt := {"sfx": true, "music": true, "vibe": true, "mute": false, "sfx_vol": 1.0, "music_vol": 0.7,
	"name": "", "unlocked": 1, "best": {}, "stars": {}, "profile": {}, "fps": false, "lite": false, "weather": true, "meter": true, "assist": true, "crash": "", "crash_seen": 0, "hud": {}, "menu": {}}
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


func set_opt(key: String, value) -> void:
	opt[key] = value
	var cfg: ConfigFile = read_cfg(CONFIG)[0]
	cfg.set_value("opt", key, value)
	write_cfg(CONFIG, cfg)
	if key in ["music", "music_vol", "mute"]:
		apply_music()


func play(name: String, volume := 1.0, pitch := 1.0) -> void:
	if opt.mute or not opt.sfx or not streams.has(name):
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


func apply_music() -> void:
	if opt.mute or not opt.music or float(opt.music_vol) <= 0.0:
		music.stop()
		return
	music.volume_db = linear_to_db(float(opt.music_vol))
	if not music.playing:
		music.play()
