# Update terakhir: Rabu, 16/12/2026 19:15 WIB
# Profil, teman, dan lobi mabar. `m` = main.gd.
extends RefCounted

const Screens := preload("res://screens.gd")


static func new_code() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # tanpa huruf yang mirip
	var out := ""
	for i in 6:
		out += letters[randi() % letters.length()]
	return out


static func my_name() -> String:
	return Sfx.opt.name if Sfx.opt.name != "" else "Penebang"


static func me(m) -> Dictionary:
	var p: Dictionary = m.profile
	return {"name": my_name(), "char": p.char, "weapon": p.weapon, "code": p.code, "motto": p.motto}


static func _field(m, parent: Node, title: String, text: String, limit: int) -> LineEdit:
	m._label(parent, title, 16, false, m.DIM)
	var e := LineEdit.new()
	e.text = text
	e.max_length = limit
	e.custom_minimum_size.y = 46
	parent.add_child(e)
	return e


static func profile(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Profil", 1040)
	var row: BoxContainer = m._box(v, false, 18)
	var left: VBoxContainer = m._card(row, m.CARD)
	left.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Screens.preview(m, left, p.char, p.weapon, Vector2(280, 240), true)
	m._label(left, "Kode teman: " + p.code, 22, true, m.GOLD)
	var best := 0
	for r in p.board:
		best = maxi(best, int(r.score))
	m._label(left, "Babak selesai %d  ·  Musuh %d  ·  Bos %d\nPeta %d/%d  ·  Skor terbaik %d" % [p.stats.get("stages", 0), p.stats.get("kills", 0),
		p.stats.get("bosses", 0), p.adv.solved.size(), Data.MAPS.size(), best], 17, true, m.DIM)
	var form: BoxContainer = m._box(row, true, 4)
	var name_edit := _field(m, form, "Nama", Sfx.opt.name, 14)
	var motto := _field(m, form, "Semboyan", p.motto, 40)
	var city := _field(m, form, "Kota asal", p.city, 30)
	var keep := func():
		Sfx.set_opt("name", name_edit.text.strip_edges())
		p.motto = motto.text.strip_edges()
		p.city = city.text.strip_edges()
		m.save_profile()
	m._button(form, "Simpan profil", func():
		keep.call()
		m.show_menu()
		m._toast("Profil tersimpan"), "user", "main")
	var more: BoxContainer = m._box(form, false)
	m._button(more, "Ganti karakter", func():
		keep.call()
		Screens.characters(m), "", "blue")
	m._button(more, "Teman (%d)" % p.friends.size(), func():
		keep.call()
		friends(m), "", "violet")


static func add_friend(m, seat: Dictionary) -> void:
	var p: Dictionary = m.profile
	if seat.code == "" or seat.code == p.code:
		return
	p.friends = p.friends.filter(func(f): return f.code != seat.code)
	p.friends.push_front({"code": seat.code, "name": seat.name, "char": seat.char, "motto": seat.motto, "last": Screens.today()})
	m.save_profile()
	m._toast("%s ditambahkan jadi teman" % seat.name)


static func is_friend(m, code: String) -> bool:
	return m.profile.friends.any(func(f): return f.code == code)


static func invite(m) -> void:
	var text := "Ayo mabar Rimba Tycoon! Unduh: https://github.com/%s/releases/latest/download/RimbaTycoon.apk" % m.Update.REPO
	var net: Node = m.mabar.net
	if net.backend == "online" and net.code != "":
		text += "\nKode room: %s (menu Mabar, Gabung online)" % net.code
	OS.shell_open("https://wa.me/?text=" + text.uri_encode())


static func friends(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Teman  ·  %d" % p.friends.size(), 960)
	var list: VBoxContainer = m._scroll(v, 420)
	if p.friends.is_empty():
		m._label(list, "Belum ada teman. Main Mabar, lalu tekan \"+ Teman\" pada nama pemain.", 20)
	for f in p.friends:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		m._label(row, "%s  (%s)\n%s" % [f.name, f.code, f.motto if f.motto != "" else "terakhir main " + f.last], 19, false)
		var remove: Button = m._button(row, "Hapus", func():
			p.friends.erase(f)
			m.save_profile()
			friends(m), "x", "red")
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		remove.custom_minimum_size.x = 160
	m._button(v, "Undang teman lewat WhatsApp", invite.bind(m), "share-2", "main")


static func lobby_key(m) -> String:
	var mabar: Node = m.mabar
	return str([mabar.busy(), mabar.in_room(), mabar.net.code, m.found_host, mabar.seats.keys(),
		mabar.seats.values().map(func(s): return [s.name, s.char, s.motto])])


static func lobby(m) -> void:
	var mabar: Node = m.mabar
	var net: Node = mabar.net
	var v: VBoxContainer = m.popup("Mabar  ·  Lomba Tebang", 1040)
	m.overlay.set_meta("lobi", lobby_key(m))
	if not mabar.busy():
		m._label(v, "Semua pemain main babak yang sama serentak, saling terlihat, skor tertinggi menang. Maksimal 4 orang.", 19, true, m.DIM)
		var make: BoxContainer = m._box(v, false)
		m._button(make, "Buat room Wi-Fi / hotspot", func():
			mabar.host(false, me(m))
			lobby(m), "", "main")
		if Fire.HOST != "":  # online hanya bila server.txt ikut dibangun
			m._button(make, "Buat room online", func():
				mabar.host(true, me(m))
				lobby(m), "", "blue")
		var join: BoxContainer = m._box(v, false)
		var target := LineEdit.new()
		target.placeholder_text = "IP host, atau tekan Cari room" if Fire.HOST == "" else "Kode room 6 angka, atau IP host (Wi-Fi)"
		target.text = m.found_host
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join.add_child(target)
		var go: Button = m._button(join, "Gabung", func():
			var text := target.text.strip_edges()
			if text == "" or (Fire.HOST == "" and not "." in text):
				m._toast("Isi dulu IP host")
				return
			mabar.join(not "." in text, text, me(m))
			lobby(m), "", "gold")
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.custom_minimum_size.x = 200
		m._button(v, "Cari room di Wi-Fi ini", func(): net.search_lan(), "search")
		return
	var info := "Menghubungkan..."
	if mabar.in_room():
		if net.hosting:
			info = "Kode room: %s" % net.code if net.backend == "online" else "Teman gabung dengan IP: %s" % ", ".join(net.local_ips())
		else:
			info = "Sudah masuk. Tunggu host menekan Mulai."
	m._label(v, info, 26, true, m.GOLD)
	for id in mabar.seats:
		var seat: Dictionary = mabar.seats[id]
		var row: BoxContainer = m._box(m._card(v, m.CARD), false)
		m._label(row, "%s%s  ·  %s\n%s" % [seat.name, "  (kamu)" if id == net.id else "", Data.CHARS[seat.char].name, seat.motto], 19, false)
		if id != net.id and not is_friend(m, seat.code):
			var add: Button = m._button(row, "+ Teman", func():
				add_friend(m, seat)
				lobby(m), "", "violet")
			add.size_flags_horizontal = Control.SIZE_SHRINK_END
			add.custom_minimum_size.x = 170
	var buttons: BoxContainer = m._box(v, false)
	if net.hosting and mabar.in_room():
		var level: int = Sfx.opt.unlocked
		var start: Button = m._button(buttons, "Mulai lomba (babak %d)" % level, mabar.start.bind(level), "play", "main")
		start.disabled = mabar.seats.size() < 2
	m._button(buttons, "Undang", invite.bind(m), "share-2", "blue")
	m._button(buttons, "Keluar room", func():
		mabar.leave()
		lobby(m), "x", "red")
