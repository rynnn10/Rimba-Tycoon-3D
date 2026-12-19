extends Node
# Update terakhir: Sabtu, 19/12/2026 08:30 WIB
# Uji layar (butuh autoload), dipanggil tests.gd:  godot --headless --path . alat/uji_ui.tscn

var fail := 0
var m


func check(ok: bool, name: String) -> void:
	if not ok:
		fail += 1
		print("UI x ", name)


func wait(s := 0.3) -> void:
	await get_tree().create_timer(s).timeout


func _popups() -> int:
	return m.get_children().filter(func(c): return c is CanvasLayer and c.layer in [5, 6] and not c.is_queued_for_deletion()).size()


func _ready() -> void:
	get_tree().create_timer(40.0).timeout.connect(get_tree().quit.bind(1))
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
	check(m._menu_cfg("jam") == [0.0, 0.0, 1.0, true] and m._menu_cfg("suara")[0] == 4.0, "tata letak lama tetap dipakai")
	var names: Array = m.find_children("*", "Button", true, false).map(func(b): return b.text)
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

	if saved != null:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(saved)
		file.close()
	print("UI GAGAL: ", fail)
	get_tree().quit(fail)
