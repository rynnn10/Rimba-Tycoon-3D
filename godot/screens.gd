# Update terakhir: Rabu, 16/12/2026 17:40 WIB
# Popup di luar babak: toko, misi, karakter, rekor. `m` = main.gd (pembantu tombol/label ada di sana).
extends RefCounted


static func today() -> String:
	return Time.get_date_string_from_system()


static func shop(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Toko Desa  ·  %d koin" % p.coins, 1040)
	var list: VBoxContainer = m._scroll(v, 500)
	m._label(list, "Jual hasil hutan", 22, false, m.GOLD)
	var sell: BoxContainer = m._box(list, false)
	var bonus: float = Data.CHARS[p.char].get("sell", 1.0)
	for good in Data.GOODS:
		var b: Button = m._button(sell, "%s %d\njual %d koin" % [Data.GOODS[good], p[good], int(p[good] * Data.PRICES[good] * bonus)], func():
			if Meta.sell(p, good) > 0:
				Sfx.play("win", 0.7)
			m.save_profile()
			shop(m))
		b.disabled = p[good] == 0
	m._label(list, "Upgrade", 22, false, m.GOLD)
	for key in Data.UPGRADES:
		var info: Dictionary = Data.UPGRADES[key]
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		var now := Meta.level(p, key)
		var note: String = info.info
		if key == "axe":
			note = "Damage %d" % Data.num(Meta.axe_damage(p))
			if now < info.max:
				note += ", jadi %d" % Data.num(Meta.axe_damage(p) + 0.4)
		m._label(row, "%s  (%d/%d)\n%s" % [info.name, now, info.max, note], 19, false)
		var buy: Button = m._button(row, "Penuh" if now >= info.max else "Beli %d" % Meta.price(p, key), func():
			if Meta.upgrade(p, key):
				Sfx.play("power")
			m.save_profile()
			shop(m), "", "main")
		buy.disabled = now >= info.max or p.coins < Meta.price(p, key)
		buy.size_flags_horizontal = Control.SIZE_SHRINK_END
		buy.custom_minimum_size.x = 170


static func missions(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan Misi  ·  %d koin" % p.coins, 1000)
	var list: VBoxContainer = m._scroll(v, 500)
	for mission in Data.MISSIONS:
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		var tier := Meta.tier(p, mission[0])
		var done: bool = tier >= mission[3].size()
		var goal: int = mission[3][mini(tier, mission[3].size() - 1)]
		var info: VBoxContainer = m._box(row, true, 4)
		m._label(info, "%s  ·  %d/%d" % [mission[1], mini(int(p.stats.get(mission[2], 0)), goal), goal], 20, false)
		var bar := ProgressBar.new()
		bar.max_value = goal
		bar.value = p.stats.get(mission[2], 0)
		bar.show_percentage = false
		bar.custom_minimum_size.y = 12
		info.add_child(bar)
		var claim: Button = m._button(row, "Tamat" if done else "Ambil %d" % mission[4][tier], func():
			if Meta.claim(p, mission) > 0:
				Sfx.play("win")
			m.save_profile()
			missions(m), "", "gold")
		claim.disabled = not Meta.can_claim(p, mission)
		claim.size_flags_horizontal = Control.SIZE_SHRINK_END
		claim.custom_minimum_size.x = 170


static func characters(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Karakter  ·  %d koin" % p.coins, 1000)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	m._scroll(v, 430).add_child(grid)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Data.CHARS.size():
		var c: Dictionary = Data.CHARS[i]
		var state := "dipakai" if p.char == i else ("punya" if i in p.owned else "%d koin" % c.price)
		var b: Button = m._button(grid, "%s\n%s\n%s" % [c.name, c.info, state], func():
			if Meta.pick_char(p, i):
				Sfx.play("power")
				m.save_profile()
				m.show_menu()
				characters(m), "", "main" if p.char == i else "soft")
		b.custom_minimum_size.y = 130
		b.disabled = not i in p.owned and p.coins < c.price


static func records(m) -> void:
	var p: Dictionary = m.profile
	var v: VBoxContainer = m.popup("Papan rekor", 900)
	var list: VBoxContainer = m._scroll(v, 480)
	if p.board.is_empty():
		m._label(list, "Belum ada rekor. Main satu babak dulu.", 20)
	for i in p.board.size():
		var row: BoxContainer = m._box(m._card(list, m.CARD), false)
		m._label(row, "#%d   %s" % [i + 1, p.board[i].label], 21, false, m.GOLD if i < 3 else m.INK)
		m._label(row, "%d" % p.board[i].score, 24, true)
		m._label(row, p.board[i].date, 16, true, m.DIM)
