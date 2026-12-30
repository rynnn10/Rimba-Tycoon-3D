extends Node
# Update terakhir: Rabu, 23/12/2026 23:19 WIB
# Uji layar (butuh autoload), dipanggil tests.gd:  godot --headless --path . alat/uji_ui.tscn

var fail := 0
var m


func check(ok: bool, name: String) -> void:
	if not ok:
		fail += 1
		print("UI x ", name)


# Mode baru, layar hasil, dan editor HUD.
# Bug 5.19.0: lobi terpotong, teks FPS terlipat, musuh gepeng sesudah dipukul beruntun.
func uji_519(tombol: Callable) -> void:
	var simpan_hud: Dictionary = Sfx.opt.hud.duplicate(true)
	var meter := [Sfx.opt.meter, Sfx.opt.fps]
	var ukuran: Vector2i = get_tree().root.content_scale_size
	Sfx.opt.meter = true
	Sfx.opt.fps = true
	var mb = m.mabar
	for host in [true, false]:
		for lebar in [1280, 1600, 1560]:
			get_tree().root.content_scale_size = Vector2i(lebar, 720)
			get_tree().root.size = Vector2i(lebar, 720)
			await wait()
			mb.net.backend = "lan"
			mb.net.hosting = host
			mb.net.id = "a" if host else "b"
			mb.net.code = "123456"
			mb.host_id = "a"
			for i in 4:
				var id: String = "abcd"[i]
				mb.seats[id] = {"name": "Penebang Bernama Panjang Sekali %d" % i, "char": i, "weapon": 0, "code": "ABCDE%d" % i, "motto": "Tebang dulu, pikir belakangan", "watch": i == 3, "ready": false, "order": i, "since": 0}
			load("res://social.gd").lobby(m)
			await wait()
			await wait()
			var view: Rect2 = get_viewport().get_visible_rect()
			for text in (["Keluar room", "Bagikan Link", "Salin Undangan"] if host else ["Siap", "Keluar room", "Bagikan Link", "Salin Undangan"]):
				var found: Array = tombol.call(text)
				check(found.size() >= 1 and view.encloses(found.back().get_global_rect()), "lobi %d %s: tombol %s terlihat utuh" % [lebar, "host" if host else "tamu", text])
			m.close_popup()
			mb.seats.clear()
			mb.net.backend = ""
	for lebar in [1280, 1560, 1600]:
		get_tree().root.content_scale_size = Vector2i(lebar, 720)
		get_tree().root.size = Vector2i(lebar, 720)
		for besar in [0.5, 1.0, 1.5]:
			Sfx.opt.hud = {"fps": [9999.0, 0.0, besar, true]}
			m.start(1)
			await wait()
			m.fps_label.text = "FPS 20  ·  50 ms/frame  ·  RAM 680 MB  ·  GRAFIS 120 MB  ·  MUSUH 20"
			m._place_meter(false)
			await wait()
			var view: Vector2 = get_viewport().get_visible_rect().size
			check(m.fps_label.get_line_count() == 1, "FPS satu baris di %d skala %s" % [lebar, besar])
			check(Rect2(Vector2.ZERO, view).grow(1.0).encloses(m.hud_rect("fps")), "FPS tidak keluar layar di %d skala %s" % [lebar, besar])
	get_tree().root.content_scale_size = ukuran
	Sfx.opt.hud = {}
	# semua musuh rakitan: pukulan beruntun sampai mati tidak mengubah skala
	m.start(0, "bertahan")
	await wait()
	m.game.s.safe = 999.0
	for kind in ["akar", "golem", "kaktus", "salju", "kera", "lebah", "kelelawar", "bos"]:
		m.game.s.enemies.clear()
		var foe: Dictionary = m.game.spawn_foe(kind, m.world.pos2() + Vector2(3, -3))
		if kind == "akar":
			m.game._make_elite(foe)
		await wait()
		var shape: Node3D = m.world.foes[foe.id].get_child(0)
		var awal: Vector3 = m.world.foes[foe.id].get_meta("dasar")
		for i in 8:
			m.world.foe_hit(foe.id)
			await get_tree().create_timer(0.04).timeout
		await get_tree().create_timer(0.3).timeout
		check(shape.scale.is_equal_approx(awal), "%s: skala kembali sesudah dipukul beruntun (%s, seharusnya %s)" % [kind, shape.scale, awal])
		m.world.foe_hit(foe.id)
		m.game.s.enemies.clear()
		m.world.kill(foe.id, foe.pos, 10, 1, false)
		await wait()
	m.show_menu()
	await wait()
	# gelar, preset HUD, tabrakan
	m.profile.api = {"best": 4}
	load("res://screens.gd").cosmetics(m)
	await wait()
	check(tombol.call("Menuju Mode").size() >= 5, "gelar terkunci punya tombol Menuju Mode")
	m.close_popup()
	m.start(1)
	await wait()
	m.show_layout()
	await wait()
	tombol.call("Jempol Dekat")[0].pressed.emit()
	await wait()
	check(Sfx.opt.hud.has("chop") and is_equal_approx(m.hud_cfg("chop")[2], 1.2), "preset Jempol Dekat terpasang")
	check(m.hud_clash(m.BUTTONS.keys()).is_empty(), "preset Jempol Dekat tidak menumpuk tombol")
	Sfx.opt.hud = {}
	m._hud_apply("chop")
	m._layout_done()
	await wait()
	m.show_menu()
	await wait()
	Sfx.opt.hud = simpan_hud
	Sfx.opt.meter = meter[0]
	Sfx.opt.fps = meter[1]


# 5.20.1: latar gelap menutupi layar walau popup dikecilkan ke area aman; Tempa menulis bahan yang kurang.
func uji_521(tombol: Callable) -> void:
	var profil: Dictionary = m.profile.duplicate(true)
	var togar: int = load("res://data.gd").CHARS.map(func(c): return c.name).find("Pawana")  # teks terpanjang
	m.profile.owned = m.profile.owned + [togar]
	m.profile.char = togar
	m.profile.forge = {}
	m.profile.taring = 0
	m.profile.coal = 0
	m.profile.gold = 0
	load("res://screens.gd").characters(m, togar)
	await wait()
	var asah: Array = tombol.call("Asah Jurus +1")
	check(asah.size() == 1 and asah[0].disabled and asah[0].text.contains("Kurang 2 taring"), "kartu karakter: Asah Jurus menulis bahan kurang")
	check(asah.size() == 1 and get_viewport().get_visible_rect().encloses(asah[0].get_global_rect()), "tombol Asah Jurus di dalam layar")
	m.close_popup()
	m.profile.merge({"taring": 99, "coal": 999, "gold": 99, "kristal": 99}, true)
	load("res://screens.gd").characters(m, togar)
	await wait()
	tombol.call("Asah Jurus +1")[0].pressed.emit()
	await wait()
	check(m.profile.forge.get("c%d" % togar) == 1 and tombol.call("Asah Jurus +2").size() == 1, "Asah Jurus naik ke +1")
	m.close_popup()
	m.profile.char = 0
	m.start(0, "buru")
	await wait()
	m.game.s.enemies.clear()
	m.game.s.safe = 99.0
	var at: Vector2 = m.world.pos2()
	for kind in ["tameng", "dukun"]:
		m.game.spawn_foe(kind, at + Vector2(3, 0))
	m.game.s.props.append({"id": 950, "kind": "kutuk", "pos": at + Vector2(6, 0), "fuse": -1.0})
	await wait()
	await wait()
	m._react([{"e": "tabib", "from": at, "to": at + Vector2(2, 0)}, {"e": "kutuk", "pos": at}, {"e": "kirim", "wood": 1, "coal": 1}, {"e": "pohon_kuno"}])
	await wait()
	check(m.world.foes.size() == 2, "Tameng Rimba dan Dukun Kabut tampil di dunia")
	m.game.s.hunt.won = true
	m.game.s.over = true
	m._finish(3, false)
	await get_tree().create_timer(2.0).timeout
	check(m.overlay.find_children("Stempel", "Label", true, false).size() == 1, "layar hasil menampilkan stempel peringkat")
	m.show_menu()
	m.profile.merge(profil, true)


# Undangan: tempel, jeda, konfirmasi saat main, dan layar hasil.
func uji_523(tombol: Callable) -> void:
	var L = load("res://link.gd")
	var social = load("res://social.gd")
	var room := {"t": "lan", "ip": "10.0.0.9", "p": 7777, "m": "api", "v": ""}
	var nama: String = Sfx.opt.name
	Sfx.opt.name = "Penguji"
	m.show_menu()
	social.lobby(m)
	await wait()
	check(tombol.call("Tempel & Gabung").size() == 1, "tombol Tempel & Gabung di layar Mabar")
	m.close_popup()

	m.start(1)
	await wait()
	m.open_link(room)
	await wait()
	check(m.playing and tombol.call("Masuk room sekarang").size() == 1 and tombol.call("Tetap main").size() == 1, "undangan saat main: ditanya dulu")
	m.close_popup()

	var mb = m.mabar
	mb.net.backend = "lan"
	mb.net.hosting = true
	mb.net.id = "a"
	mb.host_id = "a"
	mb.seats["a"] = mb.clean({"name": "Penguji", "api": true})
	mb.round_no = 1
	m.racing = true
	m.show_pause()
	await wait()
	check(tombol.call("Bagikan Link").size() == 1 and tombol.call("Salin Undangan").size() == 1, "jeda mabar: tombol undangan")
	m.close_popup()
	m.racing = false
	check(L.parse(social.room_message(m)).get("t") == "lan", "pesan room bisa dibaca lagi")
	mb.seats.clear()
	mb.net.backend = ""
	mb.round_no = 0

	Sfx.opt.name = ""
	m.show_menu()
	m.open_link(room)
	await wait()
	check(m.find_child("Nama", true, false) != null and not m.pending_link.is_empty(), "tanpa nama: isi nama dulu, kode disimpan")
	m.pending_link = {}
	Sfx.opt.name = nama
	m.close_popup()

	m.start(0, "buru")
	await wait()
	m.game.s.mastery_gain = 12
	m.game.s.reaksi_cnt = {"meledak": 2, "pecah": 0, "uap": 1}
	m.game.s.hunt.won = true
	m.game.s.over = true
	var hunt: int = m.profile.hunt
	m._finish(3, false)
	await wait(2.0)
	var kartu: Label = m.find_child("Kuasai", true, false)
	var reaksi: Label = m.find_child("Reaksi", true, false)
	check(kartu != null and "Penguasaan" in kartu.text and reaksi != null and "UAP! x1" in reaksi.text, "layar hasil: penguasaan dan reaksi")
	check(tombol.call("Bos Berikutnya").size() == 1, "layar hasil: tombol Bos Berikutnya")
	m.profile.hunt = hunt
	m.close_popup()


func uji_520(tombol: Callable) -> void:
	m.safe_test = Transform2D(0.0, Vector2(0.88, 0.88), 0.0, Vector2(90, 45))
	var bekal := {"taring": m.profile.taring, "coal": m.profile.coal, "gold": m.profile.gold, "char": m.profile.char, "weapon": m.profile.weapon}
	m.profile.char = 0
	m.profile.weapon = 0
	m.profile.taring = 99
	m.profile.coal = 7
	m.profile.gold = 99
	load("res://screens.gd").weapons(m)
	await wait()
	var dim: Control = m.overlay.get_child(0)
	var layer: CanvasLayer = m.overlay.get_parent()
	var penuh: Rect2 = layer.transform * dim.get_global_rect()
	check(penuh.encloses(get_viewport().get_visible_rect()), "latar gelap menutupi seluruh layar di area aman sempit")
	check(tombol.call("Tempa +").any(func(b): return b.text.contains("Kurang 13 bara")), "tombol Tempa menulis bahan yang kurang")
	m.close_popup()
	m.safe_test = Transform2D.IDENTITY
	m.profile.merge(bekal, true)


func uji_518(tombol: Callable) -> void:
	var simpan_hud: Dictionary = Sfx.opt.hud.duplicate(true)
	var profil: Dictionary = m.profile.duplicate(true)
	m.profile.hunt = 3
	for job in [["kilat", 0], ["rantai", 0], ["api", 0]]:
		m.start(job[1], job[0])
		await wait()
		check(m.playing and m.game.s.mode == job[0], "mode %s mulai" % job[0])
		m._leave()
		await wait()
		check(tombol.call("Ya, ke menu").size() == 1, "keluar dari %s minta konfirmasi" % job[0])
		m.back_popup()
		await wait()
	m.start(0, "api")
	m.game.s.fire.wood = 40
	m.game.s.fire.coal = 10
	m.world.player.position = Vector3(4.5, 0, 0)
	await wait()
	await wait()
	check(m.build_btn.visible, "api: tombol Bangun muncul di dekat tapak")
	m._swing()
	m._build_near()
	await wait()
	check(m.game.s.fire.pads[1].lv == 1, "api: tombol Bangun memasang menara")
	m.game.s.fire.hp = 0.0
	m.game.s.time = 0.0
	await get_tree().create_timer(2.0).timeout
	check(tombol.call("Main Lagi").size() == 1, "api: layar hasil")
	m.start(0, "rantai")
	m.game.s.rush.ask = true
	m._react([{"e": "berkah"}])
	await wait()
	check(not m.playing and m.overlay != null, "rantai: layar pilih berkah")
	await get_tree().create_timer(5.6).timeout
	check(m.playing and m.game.s.rush.buffs.size() == 1, "rantai: berkah terpilih sendiri sesudah 5 detik")
	m.show_menu()
	await wait()
	# migrasi tata letak lama 4 tombol
	Sfx.opt.hud = {"chop": [-300.0, -130.0, 1.2]}
	m.start(1)
	await wait()
	var view: Vector2 = get_viewport().get_visible_rect().size
	check(m.hud_spot("chop")[0].is_equal_approx(view + Vector2(-300, -130)) and is_equal_approx(m.hud_spot("chop")[2], 1.2), "tata letak lama terbawa")
	Sfx.opt.hud = {"dash": [0.0, 0.0, 1.0, false], "peta": [-400.0, 200.0, 0.5, true], "chop": [0.0, 0.0, 1.0, false], "bos": [9999.0, 9999.0, 1.5, true]}
	m._hud()
	await wait()
	check(not m.dash_btn.visible and m.chop_btn.visible, "HINDAR bisa disembunyikan, SERANG tidak")
	check(Rect2(Vector2.ZERO, view).grow(1.0).encloses(m.hud_rect("bos")), "bagian HUD tidak keluar layar")
	check(is_equal_approx(m.hud_groups.peta.scale.x, 0.5), "peta kecil bisa diperkecil")
	m.show_layout()
	await wait()
	check(m.hud_edit and m.dash_btn.visible and tombol.call("Pratinjau: Standar").size() == 1, "editor HUD terbuka saat bermain")
	tombol.call("Pratinjau")[0].pressed.emit()
	await wait()
	check(m.boss_bar.visible, "pratinjau Lawan Bos menampilkan bilah bos")
	tombol.call("Kembalikan bawaan")[0].pressed.emit()
	await wait()
	check(Sfx.opt.hud.is_empty(), "Kembalikan bawaan")
	tombol.call("Undo")[0].pressed.emit()
	await wait()
	check(Sfx.opt.hud.has("dash"), "Undo satu langkah")
	Sfx.opt.hud = {}
	m._layout_done()
	await wait()
	check(not m.hud_edit and m.playing, "selesai mengedit kembali ke permainan")
	m.show_menu()
	await wait()
	m.show_layout()
	await wait()
	check(m.hud_edit, "editor HUD terbuka dari menu")
	m._layout_done()
	await wait()
	check(m.game == null and not m.playing, "keluar editor dari menu bersih")
	# bagian HUD bawaan tidak saling bertumpuk di tiga rasio
	var ukuran: Vector2i = get_tree().root.content_scale_size
	for lebar in [1280, 1560, 1600]:
		get_tree().root.content_scale_size = Vector2i(lebar, 720)
		get_tree().root.size = Vector2i(lebar, 720)
		await wait()
		m.start(1)
		await wait()
		var kunci := ["stick", "chop", "pause", "skill", "dash", "jump", "nyawa", "pita", "peta"]
		for a in kunci.size():
			for b in range(a + 1, kunci.size()):
				var iris: Rect2 = m.hud_rect(kunci[a]).intersection(m.hud_rect(kunci[b]))
				var bulat: bool = kunci[a] in m.BUTTONS and kunci[b] in m.BUTTONS
				check(bulat or iris.size.x < 9.0 or iris.size.y < 9.0, "HUD bertumpuk %d: %s dan %s %s" % [lebar, kunci[a], kunci[b], iris.size])
		m.show_menu()
		await wait()
	get_tree().root.content_scale_size = ukuran
	Sfx.opt.hud = simpan_hud
	m.profile = profil


# Mode LIVE: profil asli tidak tersentuh, simpanan Mode Biasa aman, pindah sisi 20 kali tanpa sisa, kartu mode, papan HUD.
func uji_527(tombol: Callable) -> void:
	var Layar = load("res://screens.gd")
	var berkas: String = load("res://live.gd").STORE
	var lama_live = FileAccess.get_file_as_bytes(berkas) if FileAccess.file_exists(berkas) else null
	var jejak := "user://lanjut_bertahan.save"
	var lama_lanjut = FileAccess.get_file_as_bytes(jejak) if FileAccess.file_exists(jejak) else null
	var tanda := PackedByteArray([7, 7, 7])
	FileAccess.open(jejak, FileAccess.WRITE).store_buffer(tanda)
	m.close_popup()
	m.show_menu()
	await wait(0.2)
	check(m.live == null and not m.live_mode and m.get_node_or_null("Live") == null, "bawaan Mode Biasa: tanpa koneksi LIVE")
	var profil := var_to_str(m.profile)
	var opsi := var_to_str([Sfx.opt.best, Sfx.opt.stars, Sfx.opt.unlocked, Sfx.opt.get("profile")])
	for how in ["bertahan", "api", "buru"]:
		for akhir in ["menang", "kalah", "keluar", "efek mati"]:
			m._live_switch(true)
			await wait(0.1)
			m.close_popup()
			m.start(1 if how == "bertahan" else 0, how)
			await wait(0.3)
			var tag := "%s %s" % [how, akhir]
			check(m.live_run and m.game.s.live and not is_same(m.real_profile, m.profile), "sesi LIVE bekerja di salinan profil (%s)" % tag)
			m.profile.coins += 999
			m.profile.wood += 5
			m.profile.hunt += 3
			m.profile.stats["kills"] = int(m.profile.stats.get("kills", 0)) + 77
			m.profile.meal = "sup"
			if akhir == "efek mati":
				m.live_fx_on = false
			m.live.push({"v": 1, "id": "u-%s" % tag, "type": "gift", "user": "Ayu", "gift": "Mawar", "count": 1, "coins": 5, "effect": "magnet", "params": {"dur": 8}})
			await wait(1.2)
			if akhir == "efek mati":
				check(m.game.s.magnet <= 0.0 and m.game.s.live and m.live.queue.size() == 1, "Efek LIVE mati: tidak ada efek, ronde tetap LIVE")
				m.game.s.over = true
				m._finish(3, false)
				await wait(1.8)
				check(not m.overlay.find_children("*", "Label", true, false).filter(func(l): return "Sesi LIVE: progres biasa tidak berubah" in l.text).is_empty(), "hasil LIVE sesudah Efek LIVE dimatikan")
			else:
				check(m.game.s.magnet > 0.0 and m.game.s.live_n >= 1, "efek penonton jalan (%s)" % tag)
			if akhir in ["menang", "kalah"]:
				m.game.s.over = true
				m._finish(3 if akhir == "menang" else 0, akhir == "kalah")
				await wait(1.8)
				check(not m.overlay.find_children("*", "Label", true, false).filter(func(l): return "Sesi LIVE: progres biasa tidak berubah" in l.text).is_empty(), "layar hasil LIVE (%s)" % tag)
				check(m.live.queue.size() <= 1 and not m.playing, "ronde selesai: tidak ada efek berjalan")
			m.show_menu()
			await wait(0.2)
			check(var_to_str(m.profile) == profil and m.real_profile.is_empty() and not m.live_run, "profil sama sesudah sesi LIVE (%s)" % tag)
			check(var_to_str([Sfx.opt.best, Sfx.opt.stars, Sfx.opt.unlocked, Sfx.opt.get("profile")]) == opsi, "rekor biasa dan simpanan profil tidak berubah (%s)" % tag)
			check(FileAccess.get_file_as_bytes(jejak) == tanda, "simpanan Lanjutkan Mode Biasa tidak tertimpa (%s)" % tag)
			m._live_switch(false)
	# kartu mode saat LIVE menyala
	m._live_switch(true)
	await wait(0.1)
	m.close_popup()
	Layar.play_menu(m)
	await wait(0.3)
	var tanda_biasa: Array = m.overlay.find_children("*", "Label", true, false).filter(func(l): return "Hanya Mode Biasa" in l.text)
	check(tanda_biasa.size() == 10, "10 kartu bertanda Hanya Mode Biasa (%d)" % tanda_biasa.size())
	var kartu: Array = m.overlay.find_children("*", "Button", true, false).filter(func(b): return not b.find_children("*", "Label", false, false).is_empty() and b.find_children("*", "Label", false, false).any(func(l): return "Hanya Mode Biasa" in l.text))
	kartu[0].pressed.emit()
	await wait(0.2)
	check(not tombol.call("Beralih ke BIASA").is_empty(), "ketuk kartu lain: tawaran beralih ke BIASA")
	tombol.call("Beralih ke BIASA")[0].pressed.emit()
	await wait(0.2)
	check(not m.live_mode and m.live == null, "beralih dari tawaran: kembali ke BIASA")
	# pindah sisi 20 kali: tidak ada node atau sambungan tersisa
	var anak: int = m.get_child_count()
	var yatim := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i in 20:
		m._live_switch(true)
		await wait(0.05)
		m.live.start("ws://127.0.0.1:1", "000000", "x")
		m.close_popup()
		m._live_switch(false)
		await wait(0.05)
	await wait(0.6)
	check(m.live == null and not m.live_mode and m.get_child_count() == anak and m.get_node_or_null("Live") == null, "20 kali BIASA-LIVE-BIASA: tidak ada node tersisa")
	check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= yatim + 3, "20 kali BIASA-LIVE-BIASA: tidak ada node yatim")
	# papan Kabar LIVE tidak menutupi kontrol, bilah bos, atau peta di tiga ukuran
	for lebar in [1280, 1600, 1560]:
		get_tree().root.content_scale_size = Vector2i(lebar, 720)
		get_tree().root.size = Vector2i(lebar, 720)
		m._live_switch(true)
		m.close_popup()
		m.start(0, "buru")
		await wait(0.3)
		for lain in m.HUD_PARTS.keys():
			if lain != "live" and lain != "fps":
				check(m.hud_clash(["live", lain]).is_empty(), "Kabar LIVE tidak menumpuk %s di %d" % [lain, lebar])
		m.show_menu()
		await wait(0.1)
		m._live_switch(false)
	check(m.HUD_PARTS.has("live") and m.MENU_PARTS.has("live"), "Kabar LIVE dan saklar ada di pengatur HUD dan halaman utama")
	if lama_live != null:
		FileAccess.open(berkas, FileAccess.WRITE).store_buffer(lama_live)
	else:
		DirAccess.remove_absolute(berkas)
	if lama_lanjut != null:
		FileAccess.open(jejak, FileAccess.WRITE).store_buffer(lama_lanjut)
	else:
		DirAccess.remove_absolute(jejak)
	m.show_menu()
	await wait(0.2)

func wait(s := 0.3) -> void:
	await get_tree().create_timer(s).timeout


func _popups() -> int:
	return m.get_children().filter(func(c): return c is CanvasLayer and c.layer in [5, 6] and not c.is_queued_for_deletion()).size()


func _ready() -> void:
	get_tree().create_timer(280.0).timeout.connect(get_tree().quit.bind(1))
	var path: String = Sfx.CONFIG
	var saved = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	load("res://social.gd").URL = ""
	Update.auto_tutorial = false
	var Buku = load("res://panduan.gd")
	var Layar = load("res://screens.gd")
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await wait(0.5)
	m.profile.tutor = true
	m.close_popup()
	m.show_menu()
	await wait()

	Sfx.set_opt("notif", true)
	m.show_sound()
	await wait()
	m._permission_result(m.Pengingat.IZIN, false)
	await wait()
	check(not Sfx.opt.notif and not m.notif_box.button_pressed, "izin ditolak: saklar kembali mati")
	if "--popup" in OS.get_cmdline_user_args():
		await load("res://alat/uji_popup.gd").new().run(self)
		_finish(path, saved)
		return
	var tombol := func(awal: String) -> Array:
		return m.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(awal) and b.is_visible_in_tree() and not b.is_queued_for_deletion())
	if "--live" in OS.get_cmdline_user_args():  # uji Mode LIVE berjalan di prosesnya sendiri, bersamaan dengan uji layar lain
		await uji_527(tombol)
		_finish(path, saved)
		return
	check(tombol.call("Uji Notifikasi").is_empty() and tombol.call("Buka Pengaturan Notifikasi").is_empty(), "tanpa tombol uji; di PC tidak diblokir")
	m.Pengingat.simulate = true
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await wait()
	check(tombol.call("Buka Pengaturan Notifikasi").size() == 1, "diblokir: pintas Pengaturan HP tampil")
	m.Pengingat.simulate = false
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await wait()
	check(tombol.call("Buka Pengaturan Notifikasi").is_empty() and not m.Pengingat.open_settings(), "diizinkan lagi: peringatan hilang; pintas aman di PC")
	m.notif_denied = false
	check(m.fps_label.get_child_count() == 0, "ms tanpa kotak atau lencana")
	m.close_popup()
	var simpan_buka: int = Sfx.opt.unlocked
	var simpan_xp: int = m.profile.xp
	Sfx.opt.unlocked = 1
	m.profile.xp = 0
	Layar.play_menu(m)
	await wait()
	check(tombol.call("Petualangan").size() == 1, "pemain baru: kelompok mode terlipat")
	tombol.call("Petualangan")[0].pressed.emit()
	await wait()
	check(tombol.call("Petualangan")[0].get_parent().get_child(tombol.call("Petualangan")[0].get_index() + 1).visible, "lipatan terbuka satu ketuk")
	Sfx.opt.unlocked = 12
	m.close_popup()
	Layar.play_menu(m)
	await wait()
	check(tombol.call("Petualangan").is_empty(), "pemain lama: semua mode terbuka seperti biasa")
	Sfx.opt.unlocked = simpan_buka
	m.profile.xp = simpan_xp
	m.close_popup()
	m.start(0, "gua")
	await wait()
	m._leave()
	await wait()
	check(m.playing and tombol.call("Ya, ke menu").size() == 1, "keluar dari Gua minta konfirmasi")
	m.back_popup()
	m.show_menu()
	await wait()
	# tata letak bawaan di tiga ukuran layar, halaman utama dan tombol main
	var hud: Dictionary = Sfx.opt.hud
	var menu_simpan: Dictionary = Sfx.opt.menu
	Sfx.opt.hud = {}
	Sfx.opt.menu = {}
	var ukuran: Vector2i = get_tree().root.content_scale_size
	for lebar in [1280, 1560, 1600]:  # 16:9, 19.5:9, 20:9 pada tinggi 720
		get_tree().root.content_scale_size = Vector2i(lebar, 720)
		get_tree().root.size = Vector2i(lebar, 720)
		m.show_menu()
		await wait()
		await wait()
		var view: Vector2 = get_viewport().get_visible_rect().size
		var kotak := {}
		for key in m.MENU_PARTS:
			if key != "info" and m.menu_groups.has(key) and m.menu_groups[key].visible:
				kotak[key] = m._menu_rect(key)
		var nama := kotak.keys()
		for a in nama.size():
			check(Rect2(Vector2.ZERO, view).grow(14.0).encloses(kotak[nama[a]]), "%s di luar layar %s: %s" % [nama[a], view, kotak[nama[a]]])
			for b in range(a + 1, nama.size()):
				var iris: Rect2 = kotak[nama[a]].intersection(kotak[nama[b]])
				check(iris.size.x < 9.0 or iris.size.y < 9.0, "bertumpuk %s: %s dan %s %s" % [view, nama[a], nama[b], iris.size])
		m.start(1)
		await wait()
		var bulat: Array = m.BUTTONS.keys()
		for a in bulat.size():
			var satu: Array = m.hud_spot(bulat[a])
			for b in range(a + 1, bulat.size()):
				var dua: Array = m.hud_spot(bulat[b])
				check(satu[0].distance_to(dua[0]) >= satu[1] + dua[1], "tombol main bertumpuk %s: %s %s" % [view, bulat[a], bulat[b]])
		m.show_menu()
		await wait()
	get_tree().root.content_scale_size = ukuran
	Sfx.opt.hud = hud
	Sfx.opt.menu = menu_simpan
	await uji_518(tombol)
	await uji_519(tombol)
	await uji_520(tombol)
	m.close_popup()
	await uji_521(tombol)
	m.close_popup()
	await uji_523(tombol)
	m.close_popup()
	var gelar := str(m.profile.title)
	var tata: Dictionary = Sfx.opt.menu
	Sfx.opt.menu = {}
	m.profile.title = "Penjaga Rimba"
	m.show_menu()
	await wait()
	check(m._menu_rect("jam").position.y >= m._menu_rect("profil").end.y, "jam tidak menimpa kartu profil")
	m.profile.title = gelar
	Sfx.opt.menu = tata
	m.show_menu()
	await wait()

	m._menu_gear()
	var first: Control = m.overlay
	Layar.stats(m)
	check(m.overlay != first and m.popup_stack.size() <= 1, "popup kedua menumpuk satu")
	var labels: Array = m.overlay.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("Muatan tas" in labels and labels.any(func(t): return t.ends_with(" dtk") and "," in t), "Kekuatanmu: Muatan tas tampil dan angka berkoma")
	m.back_popup()
	m.back_popup()
	m.back_popup()  # ketukan berlebih selagi animasi tutup: tidak boleh macet
	check(m.overlay == null and m.popup_stack.is_empty(), "tutup bertumpuk kembali kosong")
	await wait()
	check(_popups() == 0, "popup yang ditutup benar-benar dibuang")
	m.popup("Uji  ·  1 koin")
	var one: Control = m.overlay
	m.popup("Uji  ·  2 koin")
	await wait()
	check(m.popup_stack.is_empty() and m.overlay != one and _popups() == 1, "gambar ulang tidak menumpuk")
	m.close_popup()
	await wait()

	var news: Dictionary = Buku.news()
	var cards: Array = Buku.info_cards()
	for tab in Buku.INFO_TABS.size():
		check(not Buku.find_cards(cards, tab, "").is_empty(), "Info Game tab %d berisi" % tab)
	check(Buku.find_cards(cards, 0, "taring").size() > 0 and Buku.find_cards(cards, 0, "qwxz").is_empty(), "pencarian Info Game")
	Buku.info(m, 6)
	check(m.overlay.find_children("*", "Label", true, false).any(func(l): return news.versi in l.text), "Info Game memuat versi aktif")
	m.close_popup()
	Buku.open(m, 0)
	check(m.overlay.find_children("*", "Label", true, false).any(func(l): return l.text == "Baru di versi " + news.versi), "Cara main memuat versi aktif")
	m.close_popup()
	Buku.open(m, 5)
	await wait()
	m.close_popup()
	check(Buku.foe_list().size() == Data.FOES.size() - 1 + Data.THEMES.size(), "semua musuh dan bos di Cara main")
	for key in ["atur", "suara", "bagi", "info", "gudang", "profil", "judul", "papan", "main", "versi", "jam"]:
		check(m.MENU_PARTS.has(key), "bagian halaman utama: " + key)
	Sfx.opt.menu = {"suara": [4.0, 0.0, 1.0, true]}  # simpanan lama tanpa "jam"
	check(m._menu_cfg("jam")[0] == 0.0 and m._menu_cfg("jam")[2] == 1.0 and m._menu_cfg("suara")[0] == 4.0, "tata letak lama tetap dipakai")  # jam bawaan boleh turun
	var names: Array = m.find_children("*", "Button", true, false).map(func(b): return b.tooltip_text if b.text == "" else b.text)
	check("Tampilan" in names and not "Suara" in names, "tombol bernama Tampilan")

	# v5.13.0
	Buku.info(m, 6)
	var cari: LineEdit = m.overlay.find_children("*", "LineEdit", true, false)[0]
	cari.text = "taring"
	cari.text_changed.emit("taring")
	await wait()
	var judul: Label = m.overlay.find_children("*", "Label", true, false).filter(func(l): return l.text.begins_with("Info Game"))[0]
	var hits: int = Buku.find_cards(Buku.info_cards(), 6, "taring").size()
	check(judul.text == "Info Game · Hasil cari: \"taring\" (%d topik)" % hits, "judul hasil cari dan jumlah topik")
	check(not m.overlay.find_children("*", "Button", true, false).any(func(b): return b.text == "Yang Baru" and b.theme_type_variation == "Button_gold"), "tab tidak menyala saat mencari")
	check(m.overlay.find_children("*", "RichTextLabel", true, false).any(func(r): return "[bgcolor=" in r.text), "kata dicari disorot")
	m.overlay.find_children("*", "Button", true, false).filter(func(b): return b.text == "×")[0].pressed.emit()
	await wait()
	check(cari.text == "" and judul.text == "Info Game · Yang Baru", "tombol hapus pencarian")
	check(Buku.mark("[x] Taring", "taring") == "[lb]x] [bgcolor=#fde047][color=#1e1b4b]Taring[/color][/bgcolor]", "sorot kata")
	m.close_popup()
	for row in ["SERANG", "Nyawa", "Lari", "Muatan tas", "Kritis"]:
		var tujuan: String = Layar.STAT_LOOK[row][3]
		Layar.improve(m, row)
		await wait(0.2)
		check(m.overlay.find_children("*", "Control", true, false).any(func(c): return c.get_meta("target", "") == tujuan), "Tingkatkan %s punya kartu tujuan" % row)
		m.close_popup()
		await wait(0.2)
	Layar.characters(m)
	await wait()
	check(m.overlay.find_children("Gembok", "", true, false).size() == Data.CHARS.size() - m.profile.owned.size(), "gembok di tiap karakter terkunci")
	m.close_popup()

	# v5.14.0
	m.note_file = "user://catatan_uji.json"
	DirAccess.remove_absolute(m.note_file)
	m.show_menu()
	await wait(0.2)
	check(m.find_children("*", "Button", true, false).any(func(b): return b.text == "+" and b.is_visible_in_tree()), "tombol + Gudang tampil")
	check(m.find_children("Saran", "Button", true, false).is_empty() and not m.MENU_PARTS.has("saran"), "pita Langkah Berikutnya sudah dihapus")
	Sfx.opt.menu = {"saran": [0.0, 40.0, 1.2, true], "gudang": [0.0, 30.0, 1.0, true]}  # simpanan lama yang masih punya pita
	m.show_menu()
	await wait(0.2)
	check(m._menu_cfg("gudang")[1] == 30.0 and m.menu_groups.has("gudang"), "simpanan lama dengan kunci pita tetap terbaca")
	Sfx.opt.menu = {}
	m.note("uji")
	m.note("uji 2")
	check(m.notes().size() == 2 and m.notes()[0][1] == "uji 2" and m.notes()[1][1] == "uji", "Catatan Rimba menumpuk di berkas sendiri")
	DirAccess.remove_absolute(m.note_file)
	var telemetri: String = m.TELEMETRY_FILE
	var lama_data = FileAccess.get_file_as_bytes(telemetri) if FileAccess.file_exists(telemetri) else null
	DirAccess.remove_absolute(telemetri)
	m.show_test_data()
	await wait()
	var salin: Array = m.overlay.find_children("*", "Button", true, false).filter(func(b): return b.text in ["Salin CSV", "Salin JSON", "Hapus data uji"])
	check(salin.size() == 3 and salin.all(func(b): return b.disabled), "tombol data uji mati saat 0 sesi")
	m.close_popup()
	if lama_data != null:
		FileAccess.open(telemetri, FileAccess.WRITE).store_buffer(lama_data)
	Buku.info(m, 6)
	cari = m.overlay.find_children("*", "LineEdit", true, false)[0]
	cari.text = "taring"
	cari.text_changed.emit("taring")
	await wait()
	var isi: Array = m.overlay.find_children("*", "RichTextLabel", true, false).filter(func(r): return "Jimat Taring" in r.get_parsed_text())
	check(not isi.is_empty() and isi.all(func(r): return r.text.to_lower().count("taring") == r.text.to_lower().count("[color=#1e1b4b]taring")), "semua kata taring disorot")
	m.close_popup()
	for mode in [Layar.hunts, Layar.expeditions, Layar.gua, Layar.raya]:
		mode.call(m)
		await wait()
		check(not m.overlay.find_children("Persiapan", "", true, false).is_empty(), "panel Persiapan sebelum bertarung")
		m.close_popup()
		await wait(0.2)
	Layar.pick_filter = "kunci"
	Layar.characters(m)
	await wait()
	check(m.overlay.find_children("Gembok", "", true, false).size() == Data.CHARS.size() - m.profile.owned.size(), "saringan Terkunci")
	Layar.pick_filter = "semua"
	m.close_popup()
	m.profile.presets = {"0": {"tag": "", "char": 0, "weapon": 0, "pet": "", "slots": []}}
	m.profile.char = 0
	m.profile.weapon = 0
	var awal := 0
	for putaran in 3:
		for buka in [Layar.camp.bind(m), Layar.characters.bind(m), Layar.shop.bind(m), Layar.cosmetics.bind(m), Buku.info.bind(m, 0), Buku.open.bind(m, 5), m.show_test_data, m.show_notes, m.show_sound]:
			buka.call()
			await wait(0.2)
			m.close_popup()
			await wait(0.2)
		await wait(1.0)
		var sekarang := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if putaran == 0:
			awal = sekarang
		elif putaran == 2:
			print("node: ", awal, " -> ", sekarang, ", yatim: ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			check(sekarang <= awal + 15 and m.find_children("*", "SubViewport", true, false).size() <= 2, "buka-tutup popup tidak menumpuk node atau viewport")

	_finish(path, saved)


func _finish(path: String, saved) -> void:
	if saved != null:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(saved)
		file.close()
	print("UI GAGAL: ", fail)
	get_tree().quit(fail)
