extends RefCounted
# Update terakhir: Senin, 28/12/2026 12:03 WIB
# Tiap popup harus utuh di area aman pada lima ukuran layar. Dipanggil uji_ui.gd (atau: ... alat/uji_ui.tscn -- --popup).

const Screens := preload("res://screens.gd")
const Social := preload("res://social.gd")
const Panduan := preload("res://panduan.gd")
const Link := preload("res://link.gd")

# [nama, ukuran layar game, ukuran jendela HP (kosong = tanpa poni), poni samping, bar bawah, bar atas] (px HP)
const LAYAR := [
	["1280x720", Vector2i(1280, 720), Vector2(), 0.0, 0.0, 0.0],
	["1600x720", Vector2i(1600, 720), Vector2(), 0.0, 0.0, 0.0],
	["2340x1080 poni", Vector2i(1560, 720), Vector2(2340, 1080), 72.0, 32.0, 0.0],
	["2400x1080 poni", Vector2i(1600, 720), Vector2(2400, 1080), 72.0, 32.0, 0.0],
	["960x540 mini", Vector2i(1280, 720), Vector2(1280, 720), 0.0, 90.0, 90.0],  # tinggi efektif 540
]

var t: Node  # uji_ui
var m
var at := ""
var count := 0


func run(test: Node) -> void:
	t = test
	m = test.m
	load("res://hias.gd").instant = true  # keadaan akhir popup, tanpa animasi masuk
	var size_before: Vector2i = m.get_tree().root.content_scale_size
	var keep: Dictionary = m.profile.duplicate(true)
	var unlocked: int = Sfx.opt.unlocked
	_rich()
	var only := -1  # -- --layar=2 : satu ukuran saja (bisa dijalankan paralel)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--layar="):
			only = int(arg.get_slice("=", 1))
	for layar in LAYAR:
		if only >= 0 and LAYAR[only] != layar:
			continue
		at = layar[0]
		var view: Vector2i = layar[1]
		m.get_tree().root.content_scale_size = view
		m.get_tree().root.size = view
		var win: Vector2 = layar[2]
		m.safe_test = Transform2D() if win == Vector2() else Sfx.safe_fit(Vector2(view), win, Rect2(layar[3], layar[5], win.x - 2.0 * layar[3], win.y - layar[4] - layar[5]), win)
		var unit := 1.0 if win == Vector2() else view.y / win.y
		m.safe_edge = Vector2(layar[5], layar[4]) * unit
		await t.wait(0.1)
		await _all(not at.begins_with("960"))
	print("popup diperiksa: ", count)
	m.safe_test = Transform2D()
	m.safe_edge = Vector2.ZERO
	m.get_tree().root.content_scale_size = size_before
	m.get_tree().root.size = size_before
	Sfx.opt.unlocked = unlocked
	m.profile = keep
	m.close_popup()
	m.show_menu()


# Profil "penuh": daftar panjang dan tulisan paling lebar.
func _rich() -> void:
	Sfx.opt.unlocked = 12
	m.profile.merge({"coins": 999999, "wood": 9999, "coal": 999, "gold": 999, "kristal": 999, "taring": 99, "hunt": 4, "tutor": true,
		"title": "Penakluk World Boss Mimpi Buruk", "motto": "Semboyan yang sangat panjang sekali ya"}, true)
	m.profile.friends = range(8).map(func(i): return {"code": "ABC%03d" % i, "name": "Nama Panjang %d" % i, "char": i % 4, "motto": "Halo"})
	m.profile.board = range(10).map(func(i): return {"label": "Babak %d" % i, "score": 123456, "date": "20/12/2026"})
	m.profile.camp = {"dapur": 3, "bengkel": 3, "altar": 3, "kandang": 2, "kebun": 2}


# Buka satu popup, tunggu tata letak, periksa, tutup.
func _one(label: String, open: Callable, fits := false) -> void:
	print("  .. ", label)
	m.close_popup()
	await t.wait(0.02)
	open.call()
	for i in 4:
		await m.get_tree().process_frame
	await _check(label, fits)


func _check(label: String, fits: bool) -> void:
	var tag := "%s @ %s: " % [label, at]
	var box: Control = m.overlay
	if box == null or not box.has_meta("kotak"):
		t.check(false, tag + "popup tidak terbuka")
		return
	await _shot(label)
	count += 1
	var view: Vector2 = m.get_viewport().get_visible_rect().size
	var layer: CanvasLayer = box.get_parent()
	var unit := 1.0 if m.safe_test == Transform2D() else 1.0
	var safe := Rect2(m.safe_test.origin.x, m.safe_edge.x * unit, view.x - 2.0 * m.safe_test.origin.x, view.y - m.safe_edge.x - m.safe_edge.y).grow(0.5)
	var panel: Control = box.get_meta("kotak")
	var frame: Rect2 = layer.transform * panel.get_global_rect()
	t.check(safe.encloses(frame), tag + "bingkai keluar area aman %s di %s" % [frame, safe])
	var v: Control = box.get_meta("badan")
	var mid: ScrollContainer = v.get_parent()
	t.check(v.get_combined_minimum_size().x <= mid.size.x + 0.5, tag + "isi melebar %d > %d" % [v.get_combined_minimum_size().x, mid.size.x])
	# badan tidak boleh kempis: kalau isinya tergulir, bingkainya harus sudah setinggi area aman
	if v.get_combined_minimum_size().y > mid.size.y + 1.0:
		t.check(frame.size.y >= safe.size.y - 40.0, tag + "badan kempis: tampak %d dari %d" % [mid.size.y, v.get_combined_minimum_size().y])
	for b: Button in box.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		var rect: Rect2 = layer.transform * b.get_global_rect()
		if v.is_ancestor_of(b):  # di badan: boleh tergulir ke bawah, tidak boleh terpotong ke samping
			t.check(rect.position.x >= frame.position.x - 0.5 and rect.end.x <= frame.end.x + 0.5, tag + "tombol '%s' terpotong samping" % b.text.get_slice("\n", 0))
		else:
			t.check(safe.encloses(rect), tag + "tombol tetap '%s' keluar area aman" % b.text.get_slice("\n", 0))
	if fits:
		t.check(v.get_combined_minimum_size().y <= mid.size.y + 0.5, tag + "hasil harus terbaca tanpa gulir (%d > %d)" % [v.get_combined_minimum_size().y, mid.size.y])


# -- --foto=<folder> (tanpa --headless): simpan gambar tiap popup untuk dicek mata.
func _shot(label: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--foto="):
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [arg.get_slice("=", 1), at.get_slice("x", 0), label.replace(" ", "_")])


# Popup "Versi baru tersedia" berdiri sendiri (update.gd), diperiksa terpisah.
func _update() -> void:
	var up = m.get_node("/root/Update")
	m.close_popup()
	var auto: bool = up.auto_tutorial
	up.auto_tutorial = false
	up._offer({"version": "9.9.9", "notes": "- baris perubahan yang cukup panjang untuk dibungkus\n".repeat(20), "url": "", "page": "", "size": 1})
	for i in 4:
		await m.get_tree().process_frame
	var view: Vector2 = m.get_viewport().get_visible_rect().size
	var safe := Rect2(0, m.safe_edge.x, view.x, view.y - m.safe_edge.x - m.safe_edge.y).grow(0.5)
	for b: Button in up.layer.find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			t.check(safe.encloses(b.get_global_rect()), "update @ %s: tombol '%s' keluar layar %s" % [at, b.text, b.get_global_rect()])
	count += 1
	await _shot("update")
	for i in 2:
		await m.get_tree().process_frame
	up.close()
	up.auto_tutorial = auto


# Layar hasil satu mode: keadaan paling ramai (semua baris muncul).
func _result(how: String, won: bool, fits: bool, arg := 0) -> void:
	m.close_popup()
	m.start(arg, how, {"char": 0, "weapon": 0, "back": m.show_menu} if how == "latih" else {})
	await m.get_tree().process_frame
	var s: Dictionary = m.game.s
	s.mastery_gain = 24
	s.mastery_up = 2
	s.reaksi_cnt = {"meledak": 12, "pecah": 9, "uap": 7}
	s.taken = 6
	s.felled = 3 if not won else 99
	s.score = 100 if not won else 99999
	s.hearts = 0 if not won else 3
	match how:
		"buru": s.hunt.won = won
		"ekspedisi", "gua": s.cleared = won
		"rantai": s.rush.won = won
	m.playing = false
	s.over = true
	s.revived = true
	m._results(3 if won else 0, not won)
	for i in 5:
		await m.get_tree().process_frame
	await _check("hasil %s %s" % [how, "menang" if won else "kalah"], fits)
	m.show_menu()
	await m.get_tree().process_frame


func _all(results_fit: bool) -> void:
	m.show_menu()
	await t.wait(0.05)
	for job in [["babak", 1], ["buru", 0], ["raya", 0], ["kilat", 0], ["rantai", 0], ["api", 0], ["gua", 0], ["ekspedisi", 0]]:
		for won in [false, true]:
			if won and job[0] in ["raya", "api"]:
				continue
			await _result(job[0], won, results_fit, job[1])
	for job in [["bertahan", 0], ["jelajah", 0], ["tualang", 0], ["latih", 0]]:
		await _result(job[0], false, false, job[1])
	var p: Dictionary = m.profile
	var list := {
		"main": Screens.play_menu.bind(m), "toko": Screens.shop.bind(m), "skill": Screens.skills.bind(m), "misi": Screens.missions.bind(m),
		"karakter": Screens.characters.bind(m), "senjata": Screens.weapons.bind(m), "gelar": Screens.cosmetics.bind(m), "markas": Screens.camp.bind(m),
		"tempa": func(): Screens.forge(m, Data.RECIPES.keys()[0]), "tantangan babak": Screens.challenges.bind(m, "babak", 12),
		"tantangan bos": Screens.challenges.bind(m, "buru", 0), "koleksi": Screens.bestiary.bind(m), "hewan": Screens.animals.bind(m), "teka-teki": func(): Screens.puzzle_info(m, Puzzle.HINTS.keys()[0]),
		"rekor saya": Screens.records.bind(m), "rekor semua": Screens.records.bind(m, "all", "chain0"), "rekor teman": Screens.records.bind(m, "friends", "fire"),
		"peta": Screens.atlas.bind(m), "perburuan": Screens.hunts.bind(m), "daerah": Screens.areas.bind(m), "kekuatan": Screens.stats.bind(m),
		"gua": Screens.gua.bind(m), "ekspedisi": Screens.expeditions.bind(m), "warga": func(): Screens.folk(m, Data.DESA[0]),
		"login": Screens.login.bind(m), "preset": Screens.presets.bind(m), "rantai bos": Screens.rush.bind(m), "world boss": Screens.raya.bind(m),
		"info mode": func(): Screens.mode_info(m, Data.MODE_INFO.keys()[0], "Mode"),
		"cadangan": Social.backup_popup.bind(m), "provinsi": Social.regions.bind(m), "profil": Social.profile.bind(m),
		"teman": func(): Social.friends(m, false), "profil teman": func(): Social.view_friend(m, p.friends[0]),
		"catatan": m.show_notes, "babak": m.show_levels, "pengaturan": m.show_settings, "data uji": m.show_test_data,
		"suara": m.show_sound, "kredit": m.show_credits, "riwayat": m.show_history, "pengaduan": func(): m.show_complaint(),
		"keluar game": m._ask_quit, "hapus data uji": m._confirm_wipe, "pedagang": func(): m._trader(0),
		"lomba berjalan": func(): m._late_popup(3, 1), "isi nama": func():
			var name_before: String = Sfx.opt.name
			Sfx.opt.name = ""
			m.open_link({"t": "lan", "ip": "192.168.1.2", "p": 7777, "m": "", "v": "", "k": ""})
			Sfx.opt.name = name_before,
		"mabar": Social.lobby.bind(m),
		"donasi": load("res://donasi.gd").popup.bind(m),
		"akun dan cadangan": Social.backup_popup.bind(m),
		"progres berbeda": Social.conflict_popup.bind(m, {"profile": {}, "unlocked": 3}, "0123456789abcdef", "x"),
		"donasi pingsan": load("res://donasi.gd").popup.bind(m, true, true),
	}
	for tab in Panduan.INFO_TABS.size():
		list["info %d" % tab] = Panduan.info.bind(m, tab)
	for tab in Panduan.TABS.size():
		list["cara main %d" % tab] = Panduan.open.bind(m, tab)
	for label in list:
		await _one(label, list[label])
	for backend in ["lan", "online"]:  # lobi penuh empat kursi
		m.close_popup()
		var mb = m.mabar
		mb.net.backend = backend
		mb.net.hosting = true
		mb.net.code = "482913"
		mb.net.set_process(false)
		mb.net.id = "a"
		mb.host_id = "a"
		mb.mine = mb.clean({"name": "Penebang Hebat", "tim": true})  # kursi saya lengkap, seperti saat main
		for row in [["a", "Penebang Hebat"], ["b", "Rani Kirana Dewi"], ["c", "Budi Santoso"], ["d", "Sinta"]]:
			mb.seats[row[0]] = mb.clean({"name": row[1], "api": true, "daring": true, "tim": true, "ready": true, "hearts": 5, "jasa": [1, 2, 3, 400, 5]})
		await _one("lobi " + backend, Social.lobby.bind(m))
		await _one("misi bersama " + backend, Social.team_pick.bind(m))
		for how in ["ekspedisi", "gua"]:  # hasil misi bersama: lencana tim dan tombol lobi
			m.team_run = how
			await _result(how, true, results_fit)
			m.team_run = how
			await _result(how, false, results_fit)
		m.racing = true
		await _result("buru", true, results_fit)
		m.racing = true
		await _result("api", false, results_fit)
		m.racing = false
		mb.seats.clear()
		mb.net.backend = ""
		mb.net.hosting = false
		mb.net.code = ""
		mb.coop = false
		mb.api = false
		mb.net.set_process(true)
	# Mode LIVE: pengaturan, tes efek, tawaran beralih, kartu mode, hasil sesi, jeda
	var berkas: String = load("res://live.gd").STORE
	var lama = FileAccess.get_file_as_bytes(berkas) if FileAccess.file_exists(berkas) else null
	m.close_popup()
	m.show_menu()
	await m.get_tree().process_frame
	m._live_switch(true)
	await _one("pengaturan LIVE", m.show_live)
	await _one("tes efek LIVE", m.show_live_test)
	await _one("hanya mode biasa", m.live_ask.bind("Mabar"))
	await _one("main (LIVE aktif)", Screens.play_menu.bind(m))
	for how in ["bertahan", "api", "buru"]:
		for won in [false, true]:
			m.close_popup()
			m.start(1 if how == "bertahan" else 0, how)
			await m.get_tree().process_frame
			m.live_stats = {"who": {"Penonton Dengan Nama Panjang Sekali": 123456, "Budi": 2, "Cici": 1, "Dedi": 1}, "fx": {"perisai": 4, "musuh_elit": 2, "magnet": 1}}
			m.game.s.score = 99999 if won else 100
			m.game.s.live_n = 7
			m.playing = false
			m.game.s.over = true
			m._live_results(3 if won else 0, not won)
			for i in 5:
				await m.get_tree().process_frame
			await _check("hasil LIVE %s %s" % [how, "menang" if won else "kalah"], results_fit)
			m.show_menu()
			await m.get_tree().process_frame
	m.start(1, "bertahan")
	await m.get_tree().process_frame
	await _one("jeda LIVE", m.show_pause)
	m.show_menu()
	m._live_switch(false)
	if lama != null:
		FileAccess.open(berkas, FileAccess.WRITE).store_buffer(lama)
	else:
		DirAccess.remove_absolute(berkas)
	# jeda, berkah, keluar sesi, lanjutkan, hidup lagi, bertumpuk di atas hasil
	m.close_popup()
	m.start(1)
	await m.get_tree().process_frame
	await _one("jeda", m.show_pause)
	m.close_popup()
	m.start(0, "gua")
	await m.get_tree().process_frame
	await _one("keluar sesi", m._leave)
	m.close_popup()
	m.start(1)
	await m.get_tree().process_frame
	m.keep()
	m.show_menu()
	await _one("lanjutkan", func(): m.enter("babak", func(): pass))
	m.forget("babak")
	m.start(0, "gua")
	await m.get_tree().process_frame
	await _one("berkah gua", func(): Screens.gua_buff(m, {"buffs": []}, 0))
	m.start(0, "rantai")
	await m.get_tree().process_frame
	await _one("berkah rantai", Screens.rush_buff.bind(m))
	m.close_popup()
	m.show_menu()
	await m.get_tree().process_frame
	await _one("tutorial selesai", func():
		var v: VBoxContainer = m.popup("Tutorial selesai!", 640)
		m._label(v, "x", 20))
	await _result("babak", false, results_fit, 1)
	await _one("hidup lagi", func():
		var v: VBoxContainer = m.popup("Kamu pingsan", 700, false)
		m._label(v, "Hidup lagi dengan 3 nyawa? Koinmu: %d" % m.profile.coins, 22)
		var choice: HFlowContainer = m._footer()
		m._button(choice, "Selesai", m.close_popup, "x")
		m._button(choice, "Hidup lagi (100 koin)", m.close_popup, "refresh-cw", "gold"))
	await _update()
