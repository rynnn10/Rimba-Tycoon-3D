# Update terakhir: Sabtu, 19/12/2026 06:34 WIB
# Cek tampilan: godot --path . alat/foto.tscn -- <folder-hasil>
extends Node

const Screens := preload("res://screens.gd")

var m


func _ready() -> void:
	Sfx.opt.mute = true
	load("res://hias.gd").instant = true  # foto diambil di keadaan akhir popup
	load("res://social.gd").URL = ""  # alat foto tidak boleh mengirim data ke server
	m = load("res://main.tscn").instantiate()
	add_child(m)
	if "tata" in OS.get_cmdline_user_args():
		await _layout()
		get_tree().quit()
		return
	await _shot("menu")
	m.profile = Meta.load_from({"key": "0123456789abcdef", "coins": 900, "wood": 40, "gold": 5, "up": {"pickaxe": 1}, "stats": {"kills": 40}})
	m.show_menu()
	await _shot("menu")
	for level in [3, 4, 7, 10]:
		m.start(level)
		await get_tree().create_timer(3.8).timeout
		var at: Vector2 = m.world.pos2()
		var kinds: Array = Data.THEMES[m.game.s.theme].foes
		for i in 4:
			m.game.spawn_foe(kinds[i], at + Vector2(-5 + i * 3.2, -3.5)).wake = 0.0
		m.game.spawn_foe("bos", at + Vector2(0, -9)).wake = 0.0
		m.game.s.ores[0].pos = at + Vector2(-4, 1)
		m.game.s.ores[1].pos = at + Vector2(4, 1)
		m.game.s.rage = 100.0
		await get_tree().create_timer(0.5).timeout
		await _shot("tema%d" % level)
	Screens.shop(m)
	await _shot("toko")
	Screens.missions(m)
	await _shot("misi")
	m.show_menu()
	Screens.characters(m, 1)
	await get_tree().create_timer(0.8).timeout
	await _shot("karakter")
	Screens.weapons(m, 7)
	await get_tree().create_timer(2.0).timeout
	await _shot("senjata")
	for pair in [[0, 0], [1, 1], [2, 4], [8, 8]]:
		m.profile.char = pair[0]
		m.profile.weapon = pair[1]
		m.start(1)
		await get_tree().create_timer(0.6).timeout
		m.game.s.trees[0].pos = m.world.pos2() + Vector2(2, -1)
		m.game.spawn_foe("zombie", m.world.pos2() + Vector2(-2.5, -1)).wake = 0.0
		await get_tree().create_timer(0.5).timeout
		await _shot("pegang%d" % pair[0])
	m.profile.adv = {"solved": [0], "at": 1, "seen": [0, 1, 3]}
	m.profile.char = 0
	m.profile.weapon = 0
	m.show_menu()
	Screens.atlas(m)
	await _shot("atlas")
	var Social = load("res://social.gd")
	Sfx.opt.name = "Budi"
	m.profile.motto = "Tebang terus"
	m.profile.code = "ABC234"
	m.profile.friends = [{"code": "XYZ789", "name": "Sari", "char": 1, "motto": "", "last": "2026-12-16"}]
	m.show_menu()
	await _shot("menu_baru")
	Social.profile(m)
	await _shot("profil")
	Social.friends(m)
	await _shot("teman")
	Social.lobby(m)
	await _shot("lobi")
	m.mabar.host(false, Social.me(m))
	m.mabar.seats["t"] = m.mabar.clean({"name": "Sari", "char": 1, "code": "XYZ999", "motto": "Siap"})
	Social.lobby(m)
	await _shot("lobi_room")
	m.mabar.start(1)
	await get_tree().create_timer(3.4).timeout
	m.mabar.seats["t"].merge({"x": 3.0, "y": -3.0, "score": 240}, true)
	await get_tree().create_timer(0.6).timeout
	await _shot("lomba")
	m.mabar.leave()
	for map in [0, 1, 3, 4, 6, 8]:
		m.start(map, "tualang")
		await get_tree().create_timer(3.4).timeout
		m.world.player.position = Vector3(0, 0, 11)
		if map >= 6:
			var i := 0
			for kind in Data.THEMES[Data.MAPS[map].theme].foes:
				m.game.spawn_foe(kind, Vector2(-5 + i * 3.3, 7)).wake = 0.0
				i += 1
		await get_tree().create_timer(0.6).timeout
		await _shot("peta%d" % map)
	m.profile.hunt = 3
	m.profile.coins = 900
	m.show_menu()
	Screens.play_menu(m)
	await get_tree().create_timer(1.0).timeout
	await _shot("mode")
	Screens.hunts(m)
	await _shot("buru_daftar")
	Screens.areas(m)
	await _shot("daerah")
	m.start(3, "buru")
	await get_tree().create_timer(3.0).timeout
	await _shot("buru")
	m.profile.char = 1
	m.profile.pickaxe = 1
	m.start(5, "jelajah")
	await get_tree().create_timer(2.6).timeout
	m.game.s.ores[6].pos = m.world.pos2() + Vector2(3, -2)
	m.game.spawn_foe("kaktus", m.world.pos2() + Vector2(-3, -3)).wake = 0.0
	m.game.s.rage = 100.0
	await get_tree().create_timer(0.3).timeout
	await _shot("jelajah")
	m._skill()
	await get_tree().create_timer(0.2).timeout
	await _shot("jurus")
	m._field_shop()
	await _shot("toko_keliling")
	Screens.weapons(m)
	await get_tree().create_timer(1.0).timeout
	await _shot("jurus_kartu")
	m.profile.char = 4
	m.show_menu()
	Screens.weapons(m, 3)
	await get_tree().create_timer(1.0).timeout
	await _shot("senjata_penyihir")
	Screens.records(m, "all")
	await _shot("rekor")
	var Social2 = load("res://social.gd")
	Social2.profile(m)
	await get_tree().create_timer(1.0).timeout
	await _shot("profil_baru")
	Social2.backup_popup(m)
	await _shot("cadangan")
	m.start(1)
	await get_tree().create_timer(0.6).timeout
	m.game.spawn_foe("golem", m.world.pos2() + Vector2(1.5, -1.5)).wake = 0.0
	await get_tree().create_timer(0.3).timeout
	await _shot("cincin")
	Screens.characters(m, 10)
	await get_tree().create_timer(1.0).timeout
	await _shot("karakter_baru")
	m.show_menu()
	m._intro()
	await get_tree().create_timer(1.6).timeout
	await _shot("intro")
	await get_tree().create_timer(2.5).timeout
	var Guide = load("res://panduan.gd")
	m.show_menu()
	m.profile.char = 3
	m.profile.weapon = 4
	for tab in 7:
		Guide.open(m, tab, 1 if tab else 0)
		await get_tree().create_timer(0.7).timeout
		await _shot("cara%d" % tab)
	Screens.shop(m)
	await get_tree().create_timer(0.7).timeout
	await _shot("toko_baru")
	m.start(1)
	await get_tree().create_timer(0.8).timeout
	m.game.s.golden = 8.0
	m.game.s.items.append({"id": 9999, "type": "kapak", "pos": m.world.pos2() + Vector2(2.5, -1)})
	m.game.spawn_foe("penyihir", m.world.pos2() + Vector2(-3, -3)).wake = 0.0
	m.game.spawn_foe("zombie", m.world.pos2() + Vector2(0, -1.4)).wake = 0.0
	m.game._shoot(m.world.pos2() + Vector2(4, -3), Vector2(-0.3, 0.1), "salju")
	await get_tree().create_timer(0.35).timeout
	await _shot("emas")
	m.radar.toggle()
	await _shot("peta_besar")
	for pair in [[3, 0.25], [1, 0.5], [2, 0.4], [8, 0.3], [9, 0.5], [10, 0.6], [11, 0.3]]:
		m.profile.char = pair[0]
		m.profile.weapon = 4
		m.start(1)
		await get_tree().create_timer(0.6).timeout
		for i in 3:
			m.game.spawn_foe("golem", m.world.pos2() + Vector2(-3 + i * 3, -3)).wake = 0.0
		m.game.s.rage = 100.0
		await get_tree().create_timer(0.2).timeout
		m._skill()
		await get_tree().create_timer(pair[1]).timeout
		await _shot("jurus%d" % pair[0])
	m.start(1)
	await get_tree().create_timer(0.5).timeout
	m.keep()
	m.show_menu()
	m.enter("babak", m.show_levels)
	await _shot("lanjut")
	Screens.play_menu(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("mode_lanjut")
	m.resume("babak")
	await get_tree().create_timer(0.8).timeout
	await _shot("dilanjutkan")
	m.forget("babak")
	load("res://social.gd").regions(m)
	await _shot("wilayah")
	Screens.records(m, "all")
	await _shot("rekor_muat")
	# v3.11.0
	m.profile = Meta.load_from({"key": "0123456789abcdef", "code": "ABC234", "coins": 4000, "wood": 900, "coal": 200, "gold": 200, "kristal": 60, "owned": [0, 8], "char": 8, "up": {"pickaxe": 2}})
	m.show_menu()
	for key in ["pos", "dapur", "dapur", "altar"]:
		Meta.build(m.profile, key, 1000)
	Screens.camp(m)
	await _shot("markas")
	Screens.missions(m)
	await _shot("harian")
	Guide.open(m, 6)
	await get_tree().create_timer(0.7).timeout
	await _shot("cara_item")
	Guide.open(m, 1)
	await get_tree().create_timer(0.5).timeout
	var scroller: ScrollContainer = m.overlay.find_children("*", "ScrollContainer", true, false)[0]
	scroller.scroll_vertical = 500
	await get_tree().create_timer(0.3).timeout
	m.overlay.find_children("*", "Button", true, false).filter(func(b): return b.text == Data.CHARS[11].name)[0].pressed.emit()
	await get_tree().create_timer(0.8).timeout
	await _shot("cara_gulir")
	Guide.open(m, 3, 7)
	await get_tree().create_timer(0.6).timeout
	await _shot("cara_jurus")
	m.start(1, "jelajah")
	await get_tree().create_timer(2.0).timeout
	var at: Vector2 = m.world.pos2()
	m.game.s.enemies.clear()
	var n := 0
	for type in Data.ITEMS:
		m.game.s.items.append({"id": 5000 + n, "type": type, "pos": at + Vector2(-5.0 + (n % 5) * 2.5, -3.0 - (n / 5) * 2.8)})
		n += 1
	for i in 5:
		m.game.s.coins.append({"id": 6000 + i, "pos": at + Vector2(-3 + i * 1.5, 1.8), "value": 1})
	m.game.spawn_foe("zombie", at + Vector2(2.2, 0)).wake = 0.0
	m.game.spawn_foe("vampir", at + Vector2(-2.2, 0)).wake = 0.0
	m.game.s.frozen = 30.0
	m.world.zoom = 0.8
	await get_tree().create_timer(0.6).timeout
	await _shot("item")
	m.game.s.frozen = 0.0
	m.game.s.items.clear()
	m.game.s.enemies.clear()
	m.game.s.event_wait = 0.0
	m.game.rng.seed = 4
	m.game.s.trader = {"id": 7000, "pos": at + Vector2(3, -3), "left": 30.0, "roll": 1, "met": false}
	await get_tree().create_timer(1.0).timeout
	await _shot("peristiwa")
	m.show_pause()
	await _shot("jeda")
	m.close_popup()
	m._trader(2)
	await _shot("pedagang")
	m.show_layout()
	await _shot("atur")
	m.close_popup()
	m.game.s.fog = 4.0
	await get_tree().create_timer(0.2).timeout
	await _shot("kabut")
	for theme_boss in [[0, "terjang"], [1, "meteor"], [4, "gelombang"]]:
		m.start(1)
		await get_tree().create_timer(0.4).timeout
		m.game.s.theme = theme_boss[0]
		var boss: Dictionary = m.game.spawn_foe("bos", m.world.pos2() + Vector2(1, -7))
		boss.wake = 0.0
		boss.special = 0.0
		await get_tree().create_timer(0.7 if theme_boss[1] != "gelombang" else 1.3).timeout
		await _shot("bos_" + theme_boss[1])
	m.show_menu()
	Screens.characters(m, 3)
	await get_tree().create_timer(0.8).timeout
	m.start(0, "latih", {"char": 3, "weapon": 4, "back": Screens.characters.bind(m, 3)})
	await get_tree().create_timer(1.0).timeout
	await _shot("latih")
	for how in ["babak", "jelajah"]:
		m.forget(how)
	m.start(1)
	m.show_settings()
	await _shot("setelan")
	m.show_history()
	await _shot("riwayat")
	m.close_popup()
	m.game.s.time = 0.05
	await get_tree().create_timer(0.5).timeout
	await _shot("hasil")
	# ---------- v3.12.0 ----------
	m.profile = Meta.load_from({"key": "0123456789abcdef", "coins": 5362, "wood": 169, "coal": 40, "gold": 14, "kristal": 6, "tutor": true,
		"camp": {"pos": 2, "kandang": 3}, "pos_at": 1, "pet": "serigala", "seen": {"kroco": 12, "zombie": 3, "bos0": 1}, "stats": {"stages": 3, "kills": 40}})
	m.close_popup()
	m.show_menu()
	await get_tree().create_timer(1.5).timeout
	await _shot("v_menu")
	m._menu_awards()
	await _shot("v_prestasi")
	for mission in Data.MISSIONS:  # ambil satu hadiah: angka lencana menu harus ikut turun
		if Meta.claim(m.profile, mission) > 0:
			break
	m.save_profile()
	m.close_popup()
	await _shot("v_menu2")
	Social.profile(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("v_profil")
	m.show_layout()
	await get_tree().create_timer(0.3).timeout
	await _shot("v_atur")
	m.close_popup()
	m.start(1, "ajar")
	await get_tree().create_timer(1.0).timeout
	await _shot("v_ajar0")
	for oak in m.game.s.trees.duplicate():
		m.game._fell(oak, oak.pos)
	await get_tree().create_timer(1.5).timeout
	await _shot("v_ajar1")
	m.game.s.enemies.clear()
	await get_tree().create_timer(1.6).timeout
	await _shot("v_ajar2")
	m.start(0, "jelajah")
	m.game.s.bag.wood = m.game.s.bag_max
	m.game.s.bird_wait = 0.0
	await get_tree().create_timer(0.2).timeout
	m.game.s.bird.pos = m.world.pos2() + Vector2(3, -3)
	m.game.s.ores.clear()
	m.game.s.chest_wait = 0.0
	m._bag_full()
	await get_tree().create_timer(0.6).timeout
	await _shot("v_jelajah")
	for animal in ["tupai", "burung"]:
		m.game.s.pet = animal
		await get_tree().create_timer(1.0).timeout
		await _shot("v_" + animal)
	m.show_menu()
	Screens.challenges(m, "babak", 4)
	await _shot("v_tantangan")
	Screens.bestiary(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("v_koleksi")
	Screens.camp(m)
	await _shot("v_markas")
	# v3.14.0: atur halaman utama, Pawana, Togar, Golem Akar, Kera Penjarah
	m.profile = Meta.load_from({"key": "0123456789abcdef", "coins": 99999, "owned": [0, 15, 16], "stats": {"kills": 40}})
	Sfx.opt.menu = {"judul": [120.0, 50.0, 0.8, true], "bagi": [0.0, 0.0, 1.0, false], "gudang": [0.0, 70.0, 1.2, true]}
	m.show_menu_editor()
	await get_tree().create_timer(1.0).timeout
	await _shot("v_atur_menu")
	Sfx.opt.menu = {}
	m.menu_edit = false
	for who in [15, 16]:
		m.profile.char = who
		m.start(1)
		await get_tree().create_timer(1.5).timeout
		var near: Vector2 = m.world.pos2()
		m.game.spawn_foe("akar", near + Vector2(-3.5, -5)).wake = 0.0
		m.game.spawn_foe("kera", near + Vector2(4, -4)).wake = 0.0
		await get_tree().create_timer(1.0).timeout
		m.game.s.enemies[0].special = 0.0
		await get_tree().create_timer(0.6).timeout
		await _shot("v_baru%d" % who)
		Screens.characters(m, who)
		await get_tree().create_timer(1.0).timeout
		await _shot("v_char%d" % who)
	await _verify()
	get_tree().quit()


# v5.8.0: sepuluh layar verifikasi (w01..w10), keadaan sama tiap dijalankan.
func _verify() -> void:
	var Social = load("res://social.gd")
	m.close_popup()
	m.profile = Meta.load_from({"key": "0123456789abcdef", "xp": 999999, "coins": 5000, "camp": {"pos": 3}, "pos_at": 0,
		"raya": {"best": 1.0}, "exp": {"2": {"done": true}}, "gua": {"best2": 90}, "decor": ["obor", "patung"]})
	m.known_level = 1  # memicu kabar naik level di layar hasil
	for wave in [false, true]:
		m.start(0, "raya")
		await get_tree().create_timer(0.6).timeout
		m.game.s.safe = 99.0
		var boss: Dictionary = m.game.s.enemies.filter(func(f): return f.kind == "bos")[0]
		boss.wake = 0.0
		m.world.player.position = Vector3(boss.pos.x, 0, boss.pos.y + 4.0)
		if wave:
			boss.cast = {"type": "gelombang", "left": 0.0, "radius": 2.5, "from": boss.pos, "hit": false, "again": 0}
			m._toast("Gelombang! Tekan LOMPAT")
		else:
			boss.open = Data.RAYA_OPEN
			boss.special = 99.0
		await get_tree().create_timer(0.3).timeout
		await _shot("w02_gelombang" if wave else "w01_titik_lemah")
	m.save_profile()
	m.game.s.time = 0.05
	await get_tree().create_timer(2.5).timeout
	await _shot("w03_hasil")
	m.show_menu()
	Screens.play_menu(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("w04_kategori")
	m.close_popup()
	var keep: Dictionary = m.profile
	m.profile = Meta.fresh()
	Screens.play_menu(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("w05_terkunci")
	m.profile = keep
	Screens.camp(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("w06_markas")
	Social.friends(m, false)
	await get_tree().create_timer(0.5).timeout
	await _shot("w07_teman")
	Social.lobby(m)
	await get_tree().create_timer(0.5).timeout
	await _shot("w08_mabar")
	Screens.missions(m)
	await get_tree().create_timer(0.5).timeout
	await _shot("w09_misi")
	Meta.unlock_cosmetics(m.profile)
	Meta.wear(m.profile, "penjaga")
	Meta.wear(m.profile, "emas")
	Social.profile(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("w10_profil")
	# v5.9.0: hitung mundur room, preset, login, berkah gua, desa, pratinjau kosmetik, tab hiasan
	m.close_popup()
	var layar = load("res://screens.gd")
	var v59 := [["x01_login", layar.login], ["x02_preset", layar.presets], ["x03_gelar", layar.cosmetics], ["x04_misi", layar.missions]]
	for row in v59:
		row[1].call(m)
		await get_tree().create_timer(0.8).timeout
		await _shot(row[0])
		m.close_popup()
	layar.camp_tab = 1
	layar.camp(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("x05_hiasan")
	m.close_popup()
	m.mabar.host(false, Social.me(m))
	Social.lobby(m)
	await get_tree().create_timer(1.2).timeout
	await _shot("x06_room_hitung_mundur")
	m.mabar.leave()
	m.start(0, "desa")
	await get_tree().create_timer(5.0).timeout
	await _shot("x07_desa")
	m.start(0, "gua")
	layar.gua_buff(m, {"buffs": [], "hearts": 3}, 0)
	await get_tree().create_timer(0.8).timeout
	await _shot("x08_berkah_gua")
	await _v510()


# v5.10.0: klaim login, profil teman, Markas berikon, pratinjau gelar, preset, koleksi, banding senjata.
func _v510() -> void:
	var Social = load("res://social.gd")
	var layar = load("res://screens.gd")
	var barang = load("res://barang.gd")
	m.show_menu()
	m.profile.login = {}
	layar.login(m)
	await get_tree().create_timer(1.0).timeout
	await _shot("y01_login")
	var button: Button = m.overlay.find_children("*", "Button", true, false).back()
	button.pressed.emit()
	await get_tree().create_timer(0.45).timeout
	await _shot("y02_klaim")
	await get_tree().create_timer(1.6).timeout
	m.close_popup()
	var teman := {"name": "Sari", "code": "XYZ999", "char": 3, "motto": "Tebang terus", "last": "hari ini"}
	Social.URL = "http://10.255.255.1/x"  # tidak pernah menjawab: keadaan memuat
	Social.view_friend(m, teman)
	await get_tree().create_timer(1.0).timeout
	await _shot("y03_profil_memuat")
	teman.seen = {"lines": ["Level 18", "Babak terbuka 12", "Jawa Barat"], "at": int(Time.get_unix_time_from_system())}
	m.close_popup()
	Social.view_friend(m, teman)
	await get_tree().create_timer(1.0).timeout
	await _shot("y04_profil_isi")
	m.close_popup()
	Social.URL = ""
	for tab in 2:
		layar.camp_tab = tab
		layar.camp(m)
		await get_tree().create_timer(0.8).timeout
		await _shot("y05_markas_%d" % tab)
		m.close_popup()
	layar.camp_tab = 0
	layar.cos_try = {"frame": "emas", "aura": "salju", "title": "penjelajah"}
	layar.cosmetics(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("y06_pratinjau_gelar")
	m.close_popup()
	Meta.save_preset(m.profile, 0)
	layar.presets(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("y07_preset")
	m.close_popup()
	for kind in barang.FOE_ARMS:
		m.profile.seen[kind] = 1
	layar.bestiary(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("y08_koleksi_senjata")
	m.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var view: SubViewport = layar.stage(m, layer, Vector2(1280, 720))
	view.find_children("*", "Camera3D", false, false)[0].look_at_from_position(Vector3(0, 0.9, 5.6), Vector3(0, 0.9, 0))
	var row := 0
	for pair in [["sword_1handed", "kroco"], ["dagger", "pencuri"], ["axe_1handed", "pendekar"], ["staff", "penyihir"], ["axe_2handed", "bos"]]:
		var good: Node3D = load("res://assets/weapons/%s.gltf" % pair[0]).instantiate()
		good.position = Vector3(-2.6 + row * 1.3, 1.7, 0)
		view.add_child(good)
		var bad: Node3D = barang.foe_weapon(pair[1])
		bad.position = Vector3(-2.6 + row * 1.3, -0.4, 0)
		view.add_child(bad)
		row += 1
	await get_tree().create_timer(1.0).timeout
	await _shot("y09_banding_senjata")
	layer.queue_free()
	layar.stats(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("z01_kekuatan")
	m.close_popup()
	Meta.toggle_pin(m.profile, "gua")
	layar.play_menu(m)
	await get_tree().create_timer(0.8).timeout
	await _shot("z02_pin_mode")
	Meta.toggle_pin(m.profile, "gua")
	m.close_popup()


func _shot(name: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


# "-- <folder> tata": hanya layar yang tata letaknya sering berubah (cepat, untuk banyak ukuran layar).
func _layout() -> void:
	m.profile = Meta.load_from({"key": "0123456789abcdef", "coins": 9000, "wood": 90, "coal": 40, "gold": 30, "kristal": 20, "xp": 46500, "title": "Penjaga Rimba",
		"owned": [0, 1, 2], "arms": [0, 1, 2], "char": 1, "weapon": 2, "camp": {"pos": 2, "dapur": 2, "altar": 1, "kandang": 1, "bengkel": 1, "kebun": 2},
		"up": {"pickaxe": 1}, "stats": {"kills": 400}, "pos_at": 1})
	Sfx.opt.unlocked = 5
	Sfx.opt.stars = {"1": 3, "2": 3, "3": 3, "4": 2}
	m.show_menu()
	await get_tree().create_timer(1.2).timeout
	await _shot("menu")
	for shot in [["mode", Screens.play_menu.bind(m)], ["karakter", Screens.characters.bind(m, 2)], ["senjata", Screens.weapons.bind(m, 4)],
			["markas", Screens.camp.bind(m)], ["suara", m.show_sound], ["datauji", m.show_test_data], ["buru", Screens.hunts.bind(m)],
			["raya", Screens.raya.bind(m)], ["catatan", m.show_notes], ["pengaturan", m.show_settings], ["bekal", m._menu_gear],
			["lobi", m.Social.lobby.bind(m)], ["tombol", m.show_layout], ["atur", m.show_menu_editor], ["hud", m.start.bind(1)]]:
		m.show_menu()
		shot[1].call()
		await get_tree().create_timer(0.8).timeout
		await _shot(shot[0])
