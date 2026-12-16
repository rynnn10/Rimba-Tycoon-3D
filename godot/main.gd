# Update terakhir: Rabu, 16/12/2026 16:15 WIB
# Menu, HUD, kontrol sentuh, popup. Aturan di game.gd, tampilan 3D di world.gd.
extends Node

const World := preload("res://world.gd")
const BASE_FONT := preload("res://font/jakarta.ttf")
const UPDATED := "Rabu, 16/12/2026 16:03 WIB"  # diisi otomatis oleh rilis.py
const INK := Color("f1f5f9")
const DIM := Color("94a3b8")
const GOLD := Color("ffd166")
const CARD := Color("1d3b34")
const KINDS := {"soft": Color("2f5d52"), "main": Color("0ea371"), "gold": Color("e08e0b"), "red": Color("d64550")}
const STICK := 90.0

var world: World
var game: Game
var theme: Theme
var bold: Font
var root: Control
var overlay: Control
var report := {"name": "", "kind": "Bug", "text": "", "image": null}
var playing := false
var cooldown := 0.0
var pending := {}  # tebasan yang menunggu ayunan mengenai pohon
var menu_spin := false
# sentuhan: index jari -> "stick" / "cam" / "chop" / "jump"
var touches := {}
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var stick_base: Panel
var stick_knob: Panel
var chop_btn: Panel
var jump_btn: Panel
var skill_btn: Panel
var flash: ColorRect
var hud_hearts: Label
var skill_label: Label
var hud_time: Label
var hud_score: Label
var hud_goal: Label
var hud_combo: Label
var hud_power: Label


func _ready() -> void:
	get_tree().quit_on_go_back = false
	theme = _make_theme()
	world = World.new()
	add_child(world)
	Update.message.connect(_toast)
	show_menu()
	Update.check()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and playing and not overlay:
		show_pause()


func _back() -> void:
	if Update.is_open():
		Update.close()
	elif overlay:
		if playing or not (game and game.s.over):
			close_popup()
	elif playing:
		show_pause()
	elif game:
		show_menu()
	else:
		get_tree().quit()


# ---------- permainan ----------

func start(level: int) -> void:
	close_popup()
	game = Game.new()
	game.setup(level)
	menu_spin = false
	world.reset()
	world.sync(game.s)
	touches.clear()
	stick = Vector2.ZERO
	pending = {}
	playing = true
	_hud()


func _process(delta: float) -> void:
	if menu_spin:
		world.yaw += delta * 0.15
		world.move(Vector2.ZERO, delta, false)
	if not playing or overlay or Update.is_open():
		return
	var input := stick
	if input == Vector2.ZERO:
		input = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	world.move(input, delta, game.s.boots > 0.0)
	if Input.is_physical_key_pressed(KEY_SPACE):
		_jump()
	cooldown -= delta
	if Input.is_physical_key_pressed(KEY_Q):
		_skill()
	if cooldown <= 0.0 and (Input.is_physical_key_pressed(KEY_E) or "chop" in touches.values()):
		_swing()  # tahan tombol = menebang terus
	if not pending.is_empty():
		pending.wait -= delta
		if pending.wait <= 0.0:
			_react(game.apply(pending.action))
			pending = {}
	_react(game.apply({"t": "tick", "dt": delta, "at": world.pos2(), "air": world.airborne()}))
	world.sync(game.s)
	_refresh_hud()


# Musuh didahulukan; kalau tidak ada yang dekat, tebang pohon terdekat.
func _swing() -> void:
	var at := world.pos2()
	var target := {}
	var foe := false
	for list in [game.s.enemies, game.s.trees]:
		for x in list:
			if at.distance_to(x.pos) <= Game.REACH and (target.is_empty() or at.distance_to(x.pos) < at.distance_to(target.pos)):
				target = x
		if not target.is_empty():
			foe = list == game.s.enemies
			break
	cooldown = 0.4
	if target.is_empty():
		world.swing(at + Vector2(sin(world.player.rotation.y), cos(world.player.rotation.y)))
		return
	world.swing(target.pos)
	var action := {"t": "attack", "at": at} if foe else {"t": "chop", "id": target.id, "at": at}
	pending = {"action": action, "wait": 0.18}


func _skill() -> void:
	if game.s.rage < Game.RAGE:
		return
	world.spin()
	cooldown = 0.8
	pending = {}
	_react(game.apply({"t": "skill", "at": world.pos2()}))


# Berhenti sekejap saat pukulan telak, supaya terasa berbobot.
func _hit_stop(seconds: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _jump() -> void:
	if world.jump():
		Sfx.play("jump", 0.5)


func _react(events: Array) -> void:
	for ev in events:
		match ev.e:
			"chop":
				Sfx.play("chop", 1.0, randf_range(0.9, 1.15))
				Sfx.vibrate(20)
				world.shake_tree(ev.id)
			"fall":
				Sfx.play("fall", 0.8)
				if ev.combo > 1:
					Sfx.play("combo", 0.8, 0.9 + ev.combo * 0.12)
				Sfx.vibrate(45)
				world.topple(ev.id, ev.points, ev.combo)
			"item":
				Sfx.play("power")
				world.popup_text(world.pos2(), World.ITEM_LOOK[ev.type][1], World.ITEM_LOOK[ev.type][0])
			"hit":
				Sfx.play("hit")
				Sfx.vibrate(250)
				world.popup_text(world.pos2(), "-5 DETIK", Color("ff6b6b"))
			"log":
				_toast("Awas batang! Lompati.")
			"spawn":
				for f in game.s.enemies:
					if f.id == ev.id:
						world.burst(f.pos, Color("8b6b4a"), 20, 0.1)
			"windup":
				Sfx.play("tap", 0.7, 0.6)
			"foe_hit":
				Sfx.play("hit", 0.8, randf_range(1.1, 1.3))
				Sfx.vibrate(30)
				world.foe_hit(ev.id)
			"kill":
				Sfx.play("fall", 0.7, 1.4)
				Sfx.play("combo", 0.8, 0.9 + ev.combo * 0.12)
				Sfx.vibrate(200 if ev.boss else 60)
				world.kill(ev.id, ev.pos, ev.points, ev.combo, ev.boss)
				_hit_stop(0.25 if ev.boss else 0.05)
				if ev.boss:
					_toast("BOS TUMBANG!")
			"hurt":
				Sfx.play("hit", 1.0, 0.7)
				Sfx.vibrate(250)
				world.hurt()
				_flash(Color(0.9, 0.05, 0.05, 0.45))
			"skill":
				Sfx.play("power", 1.0, 0.7)
				Sfx.vibrate(150)
				_flash(Color(1.0, 0.85, 0.3, 0.4))
			"boss":
				Sfx.play("lose", 1.0, 0.6)
				_toast("BOS DATANG!")
				_flash(Color(0.5, 0.1, 0.8, 0.45))
			"over":
				_finish(ev.stars, ev.fainted)


func _flash(color: Color) -> void:
	if not is_instance_valid(flash):
		return
	flash.color = color
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.4)


func _finish(stars: int, fainted: bool) -> void:
	playing = false
	touches.clear()
	pending = {}
	world.celebrate(stars > 0)
	var level: int = game.s.level
	var key := str(level)
	var best: Dictionary = Sfx.opt.best.duplicate()
	var record: bool = game.s.score > int(best.get(key, 0))
	if record:
		best[key] = game.s.score
		Sfx.set_opt("best", best)
	var saved: Dictionary = Sfx.opt.stars.duplicate()
	saved[key] = maxi(stars, int(saved.get(key, 0)))
	Sfx.set_opt("stars", saved)
	if stars > 0:
		Sfx.set_opt("unlocked", maxi(Sfx.opt.unlocked, level + 1))
	Sfx.play("win" if stars > 0 else "lose")
	var finished := game
	await get_tree().create_timer(1.3).timeout  # beri waktu animasi menang/pingsan
	if game != finished or playing:
		return

	var v := popup("Babak %d selesai" % level if stars > 0 else ("Kamu pingsan" if fainted else "Waktu habis"), 760, false)
	_label(v, "★".repeat(stars) + "☆".repeat(3 - stars), 72, true, GOLD)
	_label(v, "Skor %d%s" % [game.s.score, "  (rekor baru!)" if record else ""], 30)
	_label(v, "Pohon %d dari target %d  ·  Musuh kalah %d" % [game.s.felled, Game.target_for(level), game.s.kills], 22, true, DIM)
	var row := _box(v, false)
	_button(row, "Menu", show_menu, "arrow-left")
	_button(row, "Ulangi", start.bind(level), "refresh-cw")
	if stars > 0:
		_button(row, "Babak %d" % (level + 1), start.bind(level + 1), "play", "main")


func show_pause() -> void:
	if not playing:
		return
	touches.clear()
	stick = Vector2.ZERO
	var v := popup("Jeda", 760, false)
	_button(v, "Lanjut", close_popup, "play", "main")
	_button(v, "Ulangi babak", start.bind(game.s.level), "refresh-cw")
	_button(v, "Menu utama", show_menu, "arrow-left")


# ---------- layar ----------

func _screen() -> Control:
	close_popup()
	if root:
		root.get_parent().queue_free()
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.theme = theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	return root


# Panel menempel di sisi layar. h/v: 0 awal, 1 tengah, 2 akhir.
func _panel(h: int, v: int, width: float) -> VBoxContainer:
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, 16)
	root.add_child(holder)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = width
	p.size_flags_horizontal = [Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END][h]
	p.size_flags_vertical = [Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END][v]
	holder.add_child(p)
	return _box(p) as VBoxContainer


func show_menu() -> void:
	playing = false
	menu_spin = true
	game = null
	world.reset()
	var demo := Game.new()
	demo.setup(1, 11)
	for spot in [Vector2(4, 1), Vector2(6, -3), Vector2(2.5, -5)]:
		demo.spawn_foe("pendekar" if spot.x > 5 else "kroco", spot).wake = 0.0
	world.sync(demo.s)
	_screen()
	var v := _panel(0, 1, 460)
	_label(v, "RIMBA TYCOON", 44, true, GOLD)
	_label(v, "Rimba Rush: tebang, lawan kerangka, kejar combo", 19, true, DIM)
	var level: int = Sfx.opt.unlocked
	_button(v, "Main babak %d" % level, start.bind(level), "play", "main")
	_button(v, "Pilih babak", show_levels, "trophy")
	var row := _box(v, false)
	_button(row, "Pengaturan", show_settings, "settings")
	_small(row, "share-2", Update.share_app)
	_small(row, "volume-x" if Sfx.opt.mute else "volume-2", show_sound)
	_label(v, "v%s · %s" % [Update.version(), UPDATED], 14, true, DIM)


func _hud() -> void:
	_screen()
	flash = ColorRect.new()
	flash.color = Color(0, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(flash)
	var top := _panel(1, 0, 640)
	var line := _box(top, false, 24)
	hud_time = _label(line, "", 34)
	hud_score = _label(line, "", 34, true, GOLD)
	hud_goal = _label(line, "", 24)
	var left := _panel(0, 0, 190)
	hud_hearts = _label(left, "", 30, true, Color("fb7185"))
	hud_combo = _label(left, "", 24, true, GOLD)
	var side := _panel(2, 0, 70)
	_small(side, "x", show_pause)
	hud_power = _label(top, "", 18, true, Color("7dd3fc"))
	var view := root.get_viewport_rect().size
	chop_btn = _round(Vector2(view.x - 130, view.y - 130), 90, KINDS.main, "SERANG")
	skill_btn = _round(Vector2(view.x - 110, view.y - 300), 62, KINDS.gold, "JURUS")
	skill_label = skill_btn.get_child(0)
	jump_btn = _round(Vector2(view.x - 300, view.y - 90), 62, KINDS.soft, "LOMPAT")
	stick_base = _round(Vector2(170, view.y - 170), STICK, Color(1, 1, 1, 0.14), "")
	stick_knob = _round(Vector2(170, view.y - 170), 40, Color(1, 1, 1, 0.5), "")
	_refresh_hud()


func _refresh_hud() -> void:
	var s := game.s
	hud_time.text = "⏱ %d" % ceili(s.time)
	hud_time.add_theme_color_override("font_color", Color("ff6b6b") if s.time < 10 else INK)
	hud_score.text = str(s.score)
	hud_goal.text = "Pohon %d/%d" % [s.felled, Game.target_for(s.level)]
	hud_combo.text = "COMBO x%d" % s.combo if s.combo > 1 else "Babak %d" % s.level
	var power: Array[String] = []
	if s.golden > 0:
		power.append("Kapak Emas %d" % ceili(s.golden))
	if s.boots > 0:
		power.append("Sepatu Kilat %d" % ceili(s.boots))
	hud_hearts.text = "♥".repeat(maxi(s.hearts, 0)) + "♡".repeat(Game.HEARTS - maxi(s.hearts, 0))
	var full: bool = s.rage >= Game.RAGE
	skill_label.text = "JURUS!" if full else "JURUS\n%d%%" % int(s.rage)
	skill_btn.modulate = Color.WHITE if full else Color(1, 1, 1, 0.45)
	skill_btn.pivot_offset = skill_btn.size / 2
	skill_btn.scale = Vector2.ONE * (1.0 + (sin(Time.get_ticks_msec() * 0.008) * 0.08 if full else 0.0))
	hud_power.text = "  ·  ".join(power)
	hud_power.visible = not power.is_empty()


func _round(center: Vector2, radius: float, color: Color, text: String) -> Panel:
	var p := Panel.new()
	p.size = Vector2.ONE * radius * 2
	p.position = center - p.size / 2
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _flat(Color(color, minf(color.a, 0.85)), int(radius)))
	root.add_child(p)
	if text != "":
		var l := _label(p, text, 22 if radius > 70 else 17)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return p


func _inside(p: Panel, at: Vector2) -> bool:
	return at.distance_to(p.position + p.size / 2) <= p.size.x / 2 + 12


# Multi-sentuh ditangani sendiri: Button biasa hanya mengikuti jari pertama.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_back()
		return
	if not playing or overlay:
		return
	if event is InputEventScreenTouch:
		if not event.pressed:
			if touches.get(event.index) == "stick":
				stick = Vector2.ZERO
				stick_base.position = Vector2(170, root.size.y - 170) - stick_base.size / 2
				stick_knob.position = Vector2(170, root.size.y - 170) - stick_knob.size / 2
			touches.erase(event.index)
		elif _inside(chop_btn, event.position):
			touches[event.index] = "chop"
		elif _inside(skill_btn, event.position):
			touches[event.index] = "skill"
			_skill()
		elif _inside(jump_btn, event.position):
			touches[event.index] = "jump"
			_jump()
		elif event.position.x < root.size.x * 0.45:
			touches[event.index] = "stick"
			stick_from = event.position
			stick_base.position = stick_from - stick_base.size / 2
			stick_knob.position = stick_from - stick_knob.size / 2
		else:
			touches[event.index] = "cam"
	elif event is InputEventScreenDrag:
		match touches.get(event.index):
			"stick":
				var d: Vector2 = (event.position - stick_from).limit_length(STICK)
				stick = d / STICK
				stick_knob.position = stick_from + d - stick_knob.size / 2
			"cam":
				world.yaw -= event.relative.x * 0.006


# ---------- popup dasar ----------

func _weight(w: int) -> Font:
	var f := FontVariation.new()
	f.base_font = BASE_FONT
	f.variation_opentype = {"wght": w}
	f.fallbacks = [ThemeDB.fallback_font]
	return f


func _make_theme() -> Theme:
	bold = _weight(800)
	var t := Theme.new()
	t.default_font = _weight(600)
	t.default_font_size = 21
	for kind in KINDS:
		var type: String = "Button" if kind == "soft" else "Button_" + kind
		if kind != "soft":
			t.set_type_variation(type, "Button")
		var c: Color = KINDS[kind]
		var looks := {"normal": c, "hover": c.lightened(0.08), "pressed": c.darkened(0.2), "disabled": Color(c.darkened(0.55), 0.7)}
		for state in looks:
			t.set_stylebox(state, type, _flat(looks[state], 18))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", Color.WHITE)
		t.set_color(state, "CheckButton", INK)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_color("font_color", "Label", INK)
	var panel := _flat(Color("10261f", 0.94), 26)
	panel.set_content_margin_all(16)
	panel.set_border_width_all(2)
	panel.border_color = Color(GOLD, 0.45)
	t.set_stylebox("panel", "PanelContainer", panel)
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, _flat(Color("0a1a15"), 14))
		t.set_color("font_color", type, INK)
		t.set_color("font_placeholder_color", type, DIM)
	return t


func _flat(c: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	return s


func _label(parent: Node, text: String, size := 21, center := true, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if size >= 26:
		l.add_theme_font_override("font", bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, action: Callable, icon := "", kind := "soft") -> Button:
	var b := Button.new()
	b.text = text
	if kind != "soft":
		b.theme_type_variation = "Button_" + kind
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icon != "":
		b.icon = load("res://icons/%s.svg" % icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 28)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(func():
		Sfx.play("tap")
		action.call())
	var up := parent  # di dalam daftar gulir, sentuhan diteruskan agar bisa digeser
	while up:
		if up is ScrollContainer:
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		up = up.get_parent()
	parent.add_child(b)
	return b


func _small(parent: Node, icon: String, action: Callable) -> Button:
	var b := _button(parent, "", action, icon)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 64
	return b


func _box(parent: Node, vertical := true, gap := 10) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	return b


func _card(parent: Node, color: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var s := _flat(color, 16)
	s.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	return _box(p) as VBoxContainer


func popup(title: String, width := 760.0, closable := true) -> VBoxContainer:
	close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	overlay = Control.new()
	overlay.theme = theme
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.tree_exited.connect(layer.queue_free)
	layer.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0.03, 0.02, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = minf(width, get_viewport().get_visible_rect().size.x - 24)
	center.add_child(panel)
	var v := _box(panel, true, 12)
	var head := _box(v, false)
	var left := Control.new()  # penyeimbang tombol tutup supaya judul di tengah
	left.custom_minimum_size.x = 64
	head.add_child(left)
	_label(head, title, 30, true, GOLD)
	if closable:
		_small(head, "x", close_popup)
	else:
		head.add_child(left.duplicate())
	return v as VBoxContainer


func _scroll(parent: Node, height: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = minf(height, get_viewport().get_visible_rect().size.y - 240)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = 18
	parent.add_child(s)
	return _box(s) as VBoxContainer


func close_popup() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


# Pesan singkat di bawah layar.
func _toast(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var l := _label(layer, text, 24, true, GOLD)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -260
	l.offset_bottom = -220
	var tw := l.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(layer.queue_free)


# ---------- babak & pengaturan ----------

func show_levels() -> void:
	var v := popup("Pilih babak", 900)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_scroll(v, 420).add_child(g)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for level in range(1, maxi(Sfx.opt.unlocked, 8) + 1):
		var key := str(level)
		var stars := int(Sfx.opt.stars.get(key, 0))
		var open: bool = level <= Sfx.opt.unlocked
		var b := _button(g, "Babak %d\n%s\n%d" % [level, "★".repeat(stars) + "☆".repeat(3 - stars), int(Sfx.opt.best.get(key, 0))] if open else "Babak %d\nterkunci" % level,
			start.bind(level), "" if open else "lock")
		b.disabled = not open
		b.custom_minimum_size.y = 110


func show_settings() -> void:
	var v := popup("Pengaturan", 920)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	_button(g, "Suara & getar", show_sound, "volume-2")
	_button(g, "Cara main", show_help, "book-open")
	_button(g, "Pengaduan: bug, kritik, saran", _open_complaint, "flag", "gold")
	_button(g, "Bagikan game (APK)", Update.share_app, "share-2")
	_button(g, "Riwayat versi (v%s)" % Update.version(), show_history, "book-open")
	_button(g, "Cek versi terbaru", func(): Update.check(true), "refresh-cw")
	_button(g, "Video cara update", Update.show_tutorial, "video")
	_button(g, "Kredit aset", show_credits, "info")


func show_sound() -> void:
	var v := popup("Suara & getar", 700)
	for part in [["mute", "Senyapkan semua"], ["music", "Musik latar"], ["sfx", "Efek suara"], ["vibe", "Getar"]]:
		var c := CheckButton.new()
		c.text = part[1]
		c.button_pressed = Sfx.opt[part[0]]
		c.toggled.connect(func(on): Sfx.set_opt(part[0], on))
		v.add_child(c)
	for part in [["music_vol", "Volume musik"], ["sfx_vol", "Volume efek"]]:
		var line := _box(v, false)
		_label(line, part[1], 17, false, DIM)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Sfx.opt[part[0]]
		s.custom_minimum_size = Vector2(300, 36)
		s.value_changed.connect(func(x): Sfx.set_opt(part[0], x))
		s.drag_ended.connect(func(_changed): Sfx.play("chop"))
		line.add_child(s)


func show_help() -> void:
	var v := popup("Cara main", 900)
	_label(v, "Tebang pohon dan kalahkan pasukan kerangka dalam 60 detik. Capai target pohon tanpa pingsan untuk membuka babak berikutnya; skor menentukan bintang.

MUSUH: tanda ! berarti mau memukul, menjauh atau lompati. Babak kelipatan 3 ada BOS.
JURUS: terisi dari pohon dan musuh yang kalah; putaran kapak menyapu semua di sekitar.\n\nCOMBO: terus tebang tanpa jeda lebih dari 2 detik, pengali naik sampai x5.\nPOWER-UP: Kapak Emas (sekali tebas), Sepatu Kilat (lari cepat), +10 detik, +1 nyawa.\nPOHON BERBINTANG: skor x3.\nMulai babak 3: batang menggelinding. Lompati, atau waktu berkurang 5 detik.\n\nHP: joystick kiri, geser kanan untuk memutar kamera.\nPC: WASD, E serang, Q jurus, Spasi lompat.", 20, false)


func show_credits() -> void:
	var v := popup("Kredit aset", 900)
	_label(_scroll(v, 420), FileAccess.get_file_as_string("res://assets/CREDITS.md"), 19, false)


# ---------- riwayat: sebelum -> sesudah tiap versi ----------

func show_history() -> void:
	var v := popup("Riwayat versi", 1100)
	var list := _scroll(v, 520)
	for entry in FileAccess.get_file_as_string("res://CHANGELOG.md").split("\n## ").slice(1):
		var lines: PackedStringArray = entry.strip_edges().split("\n")
		var card := _card(list, CARD)
		_label(card, "Versi " + lines[0], 24, false, GOLD)
		var number: String = lines[0].get_slice(" ", 0)
		if Update.has_changes(number):
			_button(card, "Lihat gambar sebelum dan sesudah", Update.show_changes.bind(number), "search")
		var head := _box(card, false, 12)
		_label(head, "Sebelum", 17, true, Color("ff8a80"))
		_label(head, "Sesudah", 17, true, Color("69f0ae"))
		for line in lines.slice(1):
			var text := line.trim_prefix("- ").strip_edges()
			if text == "":
				continue
			if not " => " in text:
				_label(card, "• " + text, 18, false)
				continue
			var row := _box(card, false, 12)
			for side in [[text.get_slice(" => ", 0), Color(0.55, 0.15, 0.15, 0.35)], [text.get_slice(" => ", 1), Color(0.05, 0.5, 0.3, 0.35)]]:
				var cell := _card(row, side[1])
				cell.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
				_label(cell, side[0], 17, false)


# ---------- pengaduan ----------

# Layar game difoto dulu (tanpa popup), supaya bisa dilampirkan.
func _open_complaint() -> void:
	close_popup()
	await RenderingServer.frame_post_draw
	report.screen = get_viewport().get_texture().get_image()
	if report.name == "":
		report.name = Sfx.opt.name
	show_complaint()


func show_complaint(note := "") -> void:
	var v := popup("Pengaduan", 900)
	var list := _scroll(v, 460)
	_label(list, "Nama (wajib diisi)", 15, false, DIM)
	var name_edit := LineEdit.new()
	name_edit.text = report.name
	name_edit.max_length = 30
	name_edit.custom_minimum_size.y = 46
	name_edit.text_changed.connect(func(x): report.name = x)
	list.add_child(name_edit)
	var kinds := _box(list, false)
	for kind in ["Bug", "Kritik", "Saran"]:
		_button(kinds, kind, func():
			report.kind = kind
			show_complaint(), "", "main" if report.kind == kind else "soft")
	var text := TextEdit.new()
	text.placeholder_text = "Tulis aduanmu di sini..."
	text.text = report.text
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.custom_minimum_size.y = 130
	text.text_changed.connect(func(): report.text = text.text)
	list.add_child(text)
	var attach := _box(list, false)
	_button(attach, "Pilih gambar", _pick_image, "search")
	_button(attach, "Pakai screenshot game", func():
		report.image = report.get("screen")
		show_complaint(), "video")
	if report.image:
		var preview := TextureRect.new()
		preview.texture = ImageTexture.create_from_image(report.image)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.y = 180
		list.add_child(preview)
		_button(list, "Hapus gambar", func():
			report.image = null
			show_complaint(), "x")
	_label(v, note, 17, true, Color("ff8a80"))
	_button(v, "Kirim lewat WhatsApp", _send_complaint, "share-2", "main")


func _send_complaint() -> void:
	if report.name.strip_edges() == "":
		show_complaint("Nama wajib diisi.")
		return
	if report.text.strip_edges() == "" and report.image == null:
		show_complaint("Isi aduan atau lampirkan gambar.")
		return
	Sfx.set_opt("name", report.name.strip_edges())
	var body := "PENGADUAN RIMBA TYCOON v%s\nNama: %s\nJenis: %s\n\n%s" % [Update.version(), report.name.strip_edges(), report.kind, report.text.strip_edges()]
	var path := ""
	if report.image:
		DirAccess.make_dir_recursive_absolute("user://aduan")
		path = "user://aduan/aduan.jpg"
		var img: Image = report.image.duplicate()
		if img.get_width() > 1600:
			img.resize(1600, img.get_height() * 1600 / img.get_width())
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(path, 0.85)
	Update.send_complaint(body, path)


func _pick_image() -> void:
	DisplayServer.file_dialog_show("Pilih gambar", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Gambar;image/png,image/jpeg,image/webp"]),
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if not ok or paths.is_empty():
				return
			var data := FileAccess.get_file_as_bytes(paths[0])
			var img := Image.new()
			var result := ERR_FILE_CANT_READ
			if data.size() > 12:
				if data[0] == 0x89:
					result = img.load_png_from_buffer(data)
				elif data[0] == 0xFF:
					result = img.load_jpg_from_buffer(data)
				else:
					result = img.load_webp_from_buffer(data)
			if result == OK:
				report.image = img
			show_complaint.call_deferred("" if result == OK else "Gambar tidak bisa dibuka. Pakai screenshot game saja."))
