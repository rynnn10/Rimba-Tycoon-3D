# Update terakhir: Minggu, 27/12/2026 01:58 WIB
# Tampilan 3D: arena per tema, pemain, musuh, sumber daya, efek. Keadaan dibaca dari Game.s.
extends Node3D

const Fx := preload("res://fx.gd")
const Barang := preload("res://barang.gd")
const Hias := preload("res://hias.gd")
# Warna selubung musuh, supaya tidak mirip karakter pemain yang modelnya sama.
const TINT := {"old/chars/char-zombie": Color(0.42, 0.23, 0.08, 0.78), "old/chars/char-ghost": Color(0.65, 0.08, 0.3, 0.72),
	"old/chars/char-vampire": Color(0.08, 0.08, 0.1, 0.75), "old/chars/char-skeleton": Color(0.35, 0.07, 0.07, 0.72),
	"Skeleton_Minion": Color(0.16, 0.03, 0.22, 0.6), "Skeleton_Rogue": Color(0.16, 0.03, 0.22, 0.6),
	"Skeleton_Warrior": Color(0.16, 0.03, 0.22, 0.6), "Skeleton_Mage": Color(0.16, 0.03, 0.22, 0.6)}
const SPEED := 6.2
const GRAVITY := 22.0
const TREE_MODELS := [
	["tree_default", "tree_oak", "tree_fat", "tree_pineRoundC", "tree_pineTallB_detailed"],
	["tree_default_dark", "tree_oak_dark", "tree_fat_darkh", "tree_thin_dark", "tree_pineTallB_detailed"],
	["tree_palm", "tree_palmTall", "tree_palmDetailedTall", "tree_palmBend", "tree_palmShort"],
	["tree_default_fall", "tree_oak_fall", "tree_thin_fall", "tree_simple_fall", "tree_small_fall"],
	["tree_pineDefaultA", "tree_pineSmallB", "tree_pineRoundC", "tree_cone_dark", "tree_pineTallB_detailed"],
	["cactus_tall", "cactus_short", "tree_palmShort", "cactus_tall", "tree_palmBend"],
	["tree_cone_dark", "tree_blocks_dark", "tree_thin_dark", "tree_fat_darkh", "tree_default_dark"],
]
# properti tema dari versi lama (kit Kenney): [model, jumlah, skala]
const PROPS := [
	[["log_stack", 6, 2.5], ["mushroom_redGroup", 14, 2.2]],
	[["old/graveyard/gravestone-cross", 14, 2.6], ["old/graveyard/gravestone-bevel", 14, 2.6], ["old/graveyard/crypt-small", 4, 3.0], ["old/graveyard/iron-fence", 12, 2.6]],
	[["old/pirate/barrel", 16, 2.4], ["old/pirate/ship-wreck", 2, 1.3], ["old/pirate/palm-detailed-straight", 10, 1.6]],
	[["old/market/shelf-boxes", 10, 2.6], ["old/market/shopping-cart", 8, 2.6], ["old/market/cash-register", 6, 2.6]],
	[["rock_largeA", 8, 2.0], ["log_stack", 6, 2.5], ["dungeon/barrel_large", 6, 1.0]],
	[["rock_tallC", 10, 2.4], ["cactus_short", 14, 2.4], ["dungeon/box_stacked", 6, 1.0]],
	[["dungeon/pillar", 14, 1.0], ["dungeon/column", 10, 1.2], ["dungeon/torch_lit", 12, 1.6], ["dungeon/banner_red", 8, 1.0], ["dungeon/box_large", 8, 1.0]],
]
const WEAPON_NODES := ["Axe", "Sword", "Knife", "Crossbow", "Wand", "Staff", "Shield", "Mug", "Spellbook", "Throwable", "Offhand", "Blade", "Quiver"]
const SWING_SETS := {
	"2h": ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "2H_Melee_Attack_Stab"],
	"1h": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Stab"],
	"cast": ["Spellcast_Shoot", "1H_Ranged_Shoot"],
}
const RIGS := {
	"kaykit": {"idle": "Idle", "run": "Running_A", "jump": "Jump_Idle",
		"spin": "2H_Melee_Attack_Spinning", "hurt": "Hit_A", "win": "Cheer", "die": "Death_A"},
	"mini": {"idle": "idle", "run": "sprint", "jump": "jump", "swings": ["attack-melee-right", "attack-melee-left"],
		"spin": "attack-kick-right", "hurt": "emote-no", "win": "emote-yes", "die": "die"},
}
const SKEL := {"idle": "Idle_Combat", "run": "Running_A", "windup": "1H_Melee_Attack_Chop", "stun": "Hit_A", "die": "Death_C_Skeletons"}
const MINI := {"idle": "idle", "run": "walk", "windup": "attack-melee-right", "stun": "emote-no", "die": "die"}
# [model, skala, rig]
const FOE_MODELS := {
	"tameng": ["Skeleton_Warrior", 0.95, "skel"], "dukun": ["Skeleton_Mage", 0.95, "skel"],
	"kroco": ["Skeleton_Minion", 0.85, "skel"], "pencuri": ["Skeleton_Rogue", 0.85, "skel"], "pendekar": ["Skeleton_Warrior", 1.05, "skel"],
	"penyihir": ["Skeleton_Mage", 0.85, "skel"], "zombie": ["old/chars/char-zombie", 3.0, "mini"], "hantu": ["old/chars/char-ghost", 2.7, "mini"],
	"vampir": ["old/chars/char-vampire", 2.9, "mini"], "lebah": ["", 1.0, "bee"],
	"kelelawar": ["", 1.0, "bat"], "salju": ["", 1.0, "snow"], "kaktus": ["", 1.0, "cactus"], "golem": ["", 1.0, "golem"],
	"akar": ["", 1.0, "root"], "kera": ["", 1.0, "ape"],
}
const BOSSES := [["Skeleton_Warrior", 2.0, "skel"], ["old/chars/char-vampire", 5.5, "mini"], ["old/chars/char-skeleton", 5.5, "mini"], ["old/chars/char-zombie", 5.5, "mini"],
	["", 3.0, "snow"], ["", 3.0, "cactus"], ["", 2.6, "golem"]]

var player: Node3D
var body: Node3D
var anim: AnimationPlayer
var rig: Dictionary = RIGS.kaykit
var camera: Camera3D
var environment: Environment
var sun: DirectionalLight3D
var ground: StandardMaterial3D
var scenery: Node3D
var leaves: CPUParticles3D
var weather: Node3D  # kabut, hujan, salju, pasir sesuai tema
var lite := false
var heavy_swing := false  # pukulan ke-3: jejak dan tembakan lebih besar
var dust: CPUParticles3D
var bubble: MeshInstance3D  # perisai
var aim_ring: MeshInstance3D  # penanda sasaran di tanah
var dash_left := 0.0
var dash_dir := Vector2.ZERO
var half := Vector2(Game.ARENA, Game.ARENA)  # setengah ukuran arena (bulat bila x == y)
var floor_node: MeshInstance3D
var hero := -1
var arm := -1
var swings: Array = []
var bars := {}  # id -> papan darah pohon/batu
var player_bar: Node3D
var zoom := 1.0  # menu: cubit untuk memperbesar
var raid := false  # sedang World Boss
var foe_shadow := false  # diisi main.gd: hanya preset Tinggi
var pan := Vector2.ZERO  # menu: geser peta
var yaw := 0.0  # diputar dengan menggeser layar
var height := 0.0
var fall_speed := 0.0
var busy := 0.0  # sisa animasi serang
var shake := 0.0
var shake_on := true  # saklar "Guncangan layar & kilat"
var velocity := Vector2.ZERO
var swing_count := 0
var trees := {}  # id -> Node3D
var ores := {}
var items := {}
var logs := {}
var foes := {}
var coins := {}
var shots := {}
var props := {}  # benda teka-teki
var gates := {}  # portal
var ghosts := {}  # pemain lain saat mabar
var golden := false  # senjata sedang berwarna emas
var traders := {}
var camps := {}  # api unggun Ekspedisi
var npcs := {}  # penduduk pemberi misi
var casts := {}  # daerah merah jurus bos, per id bos
var birds := {}
var pet: Node3D
var barrels := {}  # tong peledak dan jamur pulih
var fire_node: Node3D  # Api Unggun Suci dan empat tapaknya
var pad_ring: MeshInstance3D  # jangkauan tapak yang didekati
var pad_board: Label3D  # tingkat dan biaya, hijau cukup / jingga kurang
var arena_node: Node3D  # pilar Rantai Bos
var fever_ring: MeshInstance3D
var trail: MeshInstance3D  # jejak tebasan, satu dipakai ulang
var trail_color := Color("e2e8f0")
var arrows: Array = []  # anak panah menara, dipakai ulang
var arrow_next := 0
var pet_kind := ""
var pointer: Node3D  # panah Burung Hantu ke peti


static func model(name: String, scale_ := 1.0) -> Node3D:
	var path := "res://assets/%s.glb" % name if "/" in name else "res://assets/models/%s.glb" % name
	var n: Node3D = load(path).instantiate()
	n.scale = Vector3.ONE * scale_
	return n


static func _paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


static func _mesh(mesh: PrimitiveMesh, color: Color, glow := 0.0) -> MeshInstance3D:
	mesh.material = _paint(color, glow)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	return n


static func _box_mesh(size: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, color, glow)


static func _cyl(top: float, bottom: float, height: float, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	return _mesh(mesh, color, glow)


# Kristal bersisi (belah ketupat) bercahaya.
static func _gem(radius: float, color: Color, glow := 2.5) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 3.0
	mesh.radial_segments = 4
	mesh.rings = 1
	return _mesh(mesh, color, glow)


static var _fur_tex: Texture2D


# Bulu: warna dikali tekstur serat (assets/items/bulu.png) supaya tidak tampak plastik.
static func _fur(color: Color) -> StandardMaterial3D:
	if _fur_tex == null:
		var image: Image = load("res://assets/items/bulu.png").get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		_fur_tex = ImageTexture.create_from_image(image)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = _fur_tex
	mat.uv1_scale = Vector3(3, 3, 1)
	mat.roughness = 0.95
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


# Bola berbahan sendiri (mis. bulu).
static func _skin(radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	return n


# Kapsul dari titik a ke titik b: untuk anggota badan yang melengkung wajar.
static func _limb(a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = a.distance_to(b) + radius * 2.0
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = (a + b) / 2.0
	n.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return n


static func _ball(radius: float, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	return _mesh(mesh, color, glow)


# AnimationPlayer sebuah karakter, gerak diamnya dibuat berulang.
func _animator(node: Node3D) -> AnimationPlayer:
	var a: AnimationPlayer = node.find_children("*", "AnimationPlayer", true, false)[0]
	for loop in ["Idle", "Running_A", "Jump_Idle", "Idle_Combat", "Walking_D_Skeletons", "2H_Melee_Attack_Spinning", "idle", "walk", "sprint"]:
		if a.has_animation(loop):
			a.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	return a


func _ready() -> void:
	_sky()
	ground = StandardMaterial3D.new()
	ground.uv1_triplanar = true
	ground.uv1_scale = Vector3.ONE * 0.05
	floor_node = MeshInstance3D.new()
	floor_node.position.y = -0.5
	add_child(floor_node)
	_floor()

	player = Node3D.new()
	add_child(player)
	dust = _particles(Color(0.82, 0.74, 0.55), 12, 0.14)
	dust.lifetime = 0.45
	dust.initial_velocity_max = 1.2
	dust.gravity = Vector3(0, 0.5, 0)
	dust.emitting = false
	player.add_child(dust)
	bubble = _ball(1.4, Color(0.5, 0.6, 1.0, 0.25), 0.6)
	bubble.position.y = 1.1
	bubble.visible = false
	player.add_child(bubble)

	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.82
	hoop.outer_radius = 1.0
	aim_ring = _mesh(hoop, Color.WHITE, 1.2)
	aim_ring.visible = false
	add_child(aim_ring)

	leaves = _particles(Color("d9f99d"), 60, 0.12)
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(16, 0.5, 16)
	leaves.direction = Vector3(1, -0.4, 0.3)
	leaves.initial_velocity_min = 0.4
	leaves.initial_velocity_max = 1.2
	leaves.gravity = Vector3(0, -0.25, 0)
	add_child(leaves)

	camera = Camera3D.new()
	camera.fov = 58
	add_child(camera)
	player_bar = plate(2.6, Color("4ade80"), 1.5)
	player.add_child(player_bar)
	set_hero(0, 0)
	set_theme(0)
	_follow(1.0)


func _sky() -> void:
	var env := WorldEnvironment.new()
	environment = Environment.new()
	env.environment = environment
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_enabled = true
	environment.fog_density = 0.0035
	environment.fog_sky_affect = 0.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.3
	environment.glow_hdr_threshold = 1.2
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


# Lantai: piringan untuk arena bulat, kotak untuk zona Ekspedisi yang memanjang.
func _floor() -> void:
	if half.x == half.y:
		var disc := CylinderMesh.new()
		disc.top_radius = half.x + 40
		disc.bottom_radius = half.x + 40
		disc.height = 1.0
		disc.material = ground
		floor_node.mesh = disc
	else:
		var box := BoxMesh.new()
		box.size = Vector3(half.x * 2 + 80, 1.0, half.y * 2 + 80)
		box.material = ground
		floor_node.mesh = box


# Warna langit, tanah, dan hiasan tema. Malam mengikuti jam HP (seperti versi lama).
# Langit dan matahari menurut gelap malam (0 siang .. 1 malam). Tidak membangun ulang apa pun.
var theme_id := 0
var night_now := -1.0
var sky_mode := 0  # diisi main.gd dari pengaturan
const Settings := preload("res://sfx.gd")  # nama autoload tidak dikenal saat tes
var sky_wait := 0.0


func _night() -> float:
	return Settings.night_amount(sky_mode, Time.get_datetime_dict_from_system().hour, Time.get_ticks_msec() / 1000.0)


func _daylight(night: float) -> void:
	night_now = night
	var look: Dictionary = Data.THEMES[theme_id]
	var sky: ProceduralSkyMaterial = environment.sky.sky_material
	sky.sky_top_color = Color(look.sky[0]).darkened(0.6 * night)
	sky.sky_horizon_color = Color(look.sky[1]).darkened(0.6 * night)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color(look.ground[0])
	environment.ambient_light_color = Color("c6cfe2").lerp(Color("8ea0d8"), night)  # bayangan sejuk
	environment.ambient_light_energy = lerpf(0.34, 0.6, night)
	environment.fog_light_color = sky.sky_horizon_color.lerp(Color("9fc4dd"), 0.3).darkened(0.55 * night)
	sun.light_color = Color("ffdc9e").lerp(Color("a5b4fc"), night)  # matahari hangat
	sun.light_energy = lerpf(1.0, 0.75, night)


func set_theme(id: int, arena := Vector2(Game.ARENA, Game.ARENA)) -> void:
	theme_id = id
	_daylight(_night())
	var look: Dictionary = Data.THEMES[id]
	environment.fog_density = WEATHER[id % WEATHER.size()].fog * 0.3  # warna tema tidak tenggelam kabut
	_weather(id)

	if ground.get_meta("theme", -1) != id:  # tekstur tanah hanya dibuat ulang bila tema berganti
		ground.set_meta("theme", id)
		var noise := FastNoiseLite.new()
		noise.frequency = 0.02
		var ramp := Gradient.new()
		ramp.set_color(0, Color(look.ground[0]))
		ramp.set_color(1, Color(look.ground[2]))
		ramp.add_point(0.55, Color(look.ground[1]))
		var texture := NoiseTexture2D.new()
		texture.noise = noise
		texture.color_ramp = ramp
		texture.seamless = true
		ground.albedo_texture = texture

	if scenery and id == theme_id and arena == half:
		return
	theme_id = id
	half = arena
	_floor()
	if scenery:
		scenery.queue_free()
	scenery = Node3D.new()
	add_child(scenery)
	_decorate(id)


# Cuaca per tema (urut Data.THEMES): kepadatan kabut, kabut tanah, dan butiran yang turun/terbang.
const WEATHER := [
	{"fog": 0.012, "mist": Color(0.86, 0.95, 0.9, 0.34)},
	{"fog": 0.022, "mist": Color(0.7, 0.75, 0.95, 0.45)},
	{"fog": 0.012, "mist": Color(0.85, 0.92, 1.0, 0.23)},
	{"fog": 0.018, "mist": Color(0.85, 0.78, 0.95, 0.4)},
	{"fog": 0.014, "mist": Color(0.95, 0.97, 1.0, 0.34)},
	{"fog": 0.014, "mist": Color(0.95, 0.82, 0.55, 0.31)},
	{"fog": 0.024, "mist": Color(0.55, 0.7, 0.9, 0.4)},
]


static var _soft: Texture2D
static var _cloud: Texture2D


# Titik lembut (salju, kunang-kunang) dan gumpalan kabut berserat: tepinya memudar, dibuat sekali.
static func _sprite(cloudy: bool) -> Texture2D:
	if (_cloud if cloudy else _soft) != null:
		return _cloud if cloudy else _soft
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for x in 96:
		for y in 96:
			var fade := clampf(1.0 - Vector2(x - 48, y - 48).length() / 48.0, 0.0, 1.0)
			var a := fade * clampf(0.55 + noise.get_noise_2d(x, y) * 1.4, 0.0, 1.0) * 1.3 if cloudy else smoothstep(0.0, 0.7, fade)
			image.set_pixel(x, y, Color(1, 1, 1, minf(a, 1.0)))
	var made := ImageTexture.create_from_image(image)
	if cloudy:
		_cloud = made
	else:
		_soft = made
	return made


# Satu sistem butiran: papan bertekstur yang selalu menghadap kamera, muncul dan hilang perlahan.
static func _flakes(tex: Texture2D, color: Color, size: Vector2, amount: int, life: float, box: Vector3, glow := false) -> CPUParticles3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	if glow:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = mat
	var p := CPUParticles3D.new()
	p.mesh = quad
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.35
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	p.color_ramp = fade
	return p


func _weather(id: int) -> void:
	var type := id % WEATHER.size()
	if weather:
		if weather.get_meta("type") == type:  # tema sama: biarkan, membuat ulang butiran membuat tersendat
			return
		weather.queue_free()
	var look: Dictionary = WEATHER[type]
	weather = Node3D.new()
	weather.set_meta("type", type)
	weather.visible = not lite
	add_child(weather)
	# dua lapis kabut hanyut: rendah dan tebal, tinggi dan tipis
	for layer in [[1.0, 1.0, Vector2(9.0, 3.6), 22], [2.6, 0.55, Vector2(14.0, 5.0), 12]]:
		var mist := _flakes(_sprite(true), Color(look.mist, look.mist.a * layer[1]), layer[2], layer[3], 14.0, Vector3(18, 0.3, 18))
		mist.position.y = layer[0]
		mist.direction = Vector3(1, 0, 0.3)
		mist.spread = 12.0
		mist.initial_velocity_min = 0.3
		mist.initial_velocity_max = 0.9
		weather.add_child(mist)
	if type in [0, 1, 6]:  # hutan: kunang-kunang; kuburan dan gua: butiran arwah
		var motes := _flakes(_sprite(false), Color(["fef08a", "c4b5fd", "7dd3fc"][[0, 1, 6].find(type)]), Vector2(0.22, 0.22), 34, 5.0, Vector3(12, 1.2, 12), true)
		motes.position.y = 1.5
		motes.spread = 180.0
		motes.initial_velocity_min = 0.15
		motes.initial_velocity_max = 0.55
		weather.add_child(motes)
	match type:
		2:  # hujan miring, percikan di tanah, dan kilat
			var rain := _flakes(_sprite(false), Color(0.75, 0.85, 1.0, 0.75), Vector2(0.05, 0.9), 320, 0.75, Vector3(16, 0.5, 16))
			rain.position.y = 9.0
			rain.direction = Vector3(0.18, -1, 0)
			rain.spread = 2.0
			rain.initial_velocity_min = 13.0
			rain.initial_velocity_max = 17.0
			weather.add_child(rain)
			var splash := _flakes(_sprite(false), Color(0.85, 0.92, 1.0, 0.7), Vector2(0.24, 0.07), 90, 0.25, Vector3(12, 0.02, 12))
			splash.position.y = 0.08
			splash.direction = Vector3.UP
			splash.spread = 60.0
			splash.initial_velocity_min = 0.3
			splash.initial_velocity_max = 0.8
			weather.add_child(splash)
			var bolt := Timer.new()
			bolt.wait_time = 7.0
			bolt.autostart = true
			bolt.timeout.connect(func():
				if not weather.visible:
					return
				var base := sun.light_energy
				var flash := bolt.create_tween()
				for step in [base + 2.2, base, base + 1.4, base]:
					flash.tween_property(sun, "light_energy", step, 0.07))
			weather.add_child(bolt)
		4:  # salju: serpih bulat lembut yang berayun, dua ukuran
			for layer in [[0.11, 260, 1.3], [0.24, 60, 1.9]]:
				var snow := _flakes(_sprite(false), Color.WHITE, Vector2(layer[0], layer[0]), layer[1], 6.0, Vector3(15, 1.0, 15))
				snow.position.y = 6.5
				snow.direction = Vector3(0.3, -1, 0.1)
				snow.spread = 25.0
				snow.initial_velocity_min = layer[2] * 0.7
				snow.initial_velocity_max = layer[2] * 1.2
				snow.tangential_accel_min = -0.7
				snow.tangential_accel_max = 0.7
				weather.add_child(snow)
		5:  # badai pasir: garis butiran cepat dan gumpalan debu
			var sand := _flakes(_sprite(false), Color(0.93, 0.76, 0.46, 0.85), Vector2(0.45, 0.05), 220, 2.2, Vector3(2, 1.6, 16))
			sand.position = Vector3(-14, 1.6, 0)
			sand.direction = Vector3(1, -0.03, 0)
			sand.spread = 4.0
			sand.initial_velocity_min = 10.0
			sand.initial_velocity_max = 16.0
			weather.add_child(sand)
			var dust_ := _flakes(_sprite(true), Color(0.9, 0.73, 0.45, 0.35), Vector2(4.0, 2.2), 18, 4.0, Vector3(2, 0.6, 16))
			dust_.position = Vector3(-14, 1.2, 0)
			dust_.direction = Vector3(1, 0, 0)
			dust_.spread = 6.0
			dust_.initial_velocity_min = 5.0
			dust_.initial_velocity_max = 8.0
			weather.add_child(dust_)


# Titik di keliling arena (t 0..1), `margin` meter di luar tepi.
func _rim(t: float, margin: float) -> Vector2:
	if half.x == half.y:
		return Vector2.from_angle(TAU * t) * (half.x + margin)
	var w := half.x + margin
	var h := half.y + margin
	var d := t * 4.0 * (w + h)
	if d < 2.0 * w:
		return Vector2(-w + d, -h)
	d -= 2.0 * w
	if d < 2.0 * h:
		return Vector2(w, -h + d)
	d -= 2.0 * h
	if d < 2.0 * w:
		return Vector2(w - d, h)
	return Vector2(-w, h - (d - 2.0 * w))


func _decorate(id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + id
	var placed := {}  # nama model -> daftar letak, digambar sekaligus di akhir
	var round_ := half.x == half.y
	var rim_k := 1.0 if round_ else 4.0 * (half.x + half.y) / (TAU * Game.ARENA)  # kepadatan pagar menurut panjang keliling
	var area_k := 1.0 if round_ else half.x * half.y * 4.0 / (PI * Game.ARENA * Game.ARENA)  # banyaknya hiasan menurut luas
	var put := func(name: String, at: Vector2, size: float, y: float):
		# arena persegi panjang: kamera ada di sisi selatan, benda tinggi di sana menutupi tokoh
		if not round_ and at.y > half.y - 3.0 and not name.begins_with("grass"):
			return
		if not placed.has(name):
			placed[name] = []
		placed[name].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, y, at.y)))
	var scatter := func(name: String, count: int, inner: float, outer: float, size: float):
		var inside: bool = outer <= Game.ARENA
		for i in int(count * (area_k if inside else rim_k)):
			var at: Vector2
			if round_:
				at = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(inner, outer)
			elif inside:
				at = Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			else:
				at = _rim(rng.randf(), rng.randf_range(inner - Game.ARENA, outer - Game.ARENA))
			put.call(name, at, size * rng.randf_range(0.8, 1.25), 0.0)
	# pagar pohon dan gunung di luar arena
	for i in int(56 * rim_k):
		put.call(TREE_MODELS[id][i % TREE_MODELS[id].size()], _rim(i / (56.0 * rim_k), rng.randf_range(2.0, 7.0)), rng.randf_range(3.4, 5.2), 0.0)
	for i in int(22 * rim_k):
		put.call("rock_largeA" if i % 2 else "rock_tallC", _rim(i / (22.0 * rim_k), rng.randf_range(14.0, 22.0)), rng.randf_range(9.0, 17.0), -1.0)
	scatter.call("rock_largeA", 8, Game.ARENA + 1.0, Game.ARENA + 4.0, 2.5)
	for prop in PROPS[id]:
		scatter.call(prop[0], prop[1], Game.ARENA - 2.0, Game.ARENA + 3.0, prop[2])
	if id != 2:  # pantai tidak berumput
		scatter.call("grass", 110, 1.0, Game.ARENA, 2.0)
		scatter.call("grass_large", 50, 1.0, Game.ARENA, 2.0)
		scatter.call("plant_bush", 20, 1.0, Game.ARENA, 2.0)
	if id == 0:
		for flower in ["flower_redA", "flower_yellowB", "flower_purpleC"]:
			scatter.call(flower, 20, 1.0, Game.ARENA, 2.2)
	scatter.call("rock_smallB", 16, 1.0, Game.ARENA, 1.6)
	for name in placed:
		_batch(name, placed[name])


# Satu panggilan gambar per bagian model, berapa pun jumlahnya (ratusan rumput bikin HP patah-patah).
func _batch(name: String, spots: Array) -> void:
	var sample := model(name)
	for part in sample.find_children("*", "MeshInstance3D", true, false):
		var local := Transform3D.IDENTITY
		var node: Node3D = part
		while node != sample:
			local = node.transform * local
			node = node.get_parent()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i] * local)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = many
		if name.begins_with("grass") or name.begins_with("flower"):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scenery.add_child(instance)
	sample.free()


# Tokoh beserta senjatanya. Dipakai juga oleh preview di layar Karakter dan Senjata.
# Bayangan bulat lembut di bawah kaki: satu gambar dan satu bahan dipakai bersama.
static var _blob_mesh: QuadMesh


static func blob(radius: float) -> MeshInstance3D:
	if not _blob_mesh:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.32), Color(0, 0, 0, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		var picture := GradientTexture2D.new()
		picture.gradient = fade
		picture.fill = GradientTexture2D.FILL_RADIAL
		picture.fill_from = Vector2(0.5, 0.5)
		picture.fill_to = Vector2(1.0, 0.5)
		picture.width = 64
		picture.height = 64
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = picture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mesh = QuadMesh.new()
		_blob_mesh.size = Vector2(2, 2)
		_blob_mesh.orientation = PlaneMesh.FACE_Y
		_blob_mesh.material = mat
	var shade := MeshInstance3D.new()
	shade.name = "bayangan"
	shade.mesh = _blob_mesh
	shade.scale = Vector3(radius, 1.0, radius)
	shade.position.y = 0.03
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shade


static func build_hero(i: int, weapon: int) -> Node3D:
	var look: Dictionary = Data.CHARS[i]
	weapon = Meta.usable(i, weapon)
	var mini: bool = look.rig == "mini"
	var node := model(look.model, 3.0 if mini else 0.95)
	var shade := blob(0.62 / node.scale.x)
	shade.position.y /= node.scale.y
	node.add_child(shade)
	for part in node.find_children("*", "MeshInstance3D", true, false):
		if WEAPON_NODES.any(func(word): return word in String(part.name)):
			part.visible = false
	if look.has("dress"):
		_dress(node, look.dress)
	if look.has("tool"):  # alat khas (tongkat alam, beliung) menggantikan senjata
		_on_bone(node, "handslot.r", _tool(look.tool), Vector3.ZERO)
		return node
	if look.has("power"):  # karakter berjurus: tangan kosong
		return node
	var item: Node3D = load("res://assets/%s" % Data.WEAPONS[weapon].model).instantiate()
	node.set_meta("senjata", item)
	var skeletons := node.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() and skeletons[0].find_bone("handslot.r") >= 0:
		var slot := BoneAttachment3D.new()
		slot.bone_name = "handslot.r"
		skeletons[0].add_child(slot)
		slot.add_child(item)
	else:  # karakter lama: tidak punya tulang tangan, tempel di simpul lengan kanan
		var hand: Node3D = node.find_child("arm-right", true, false)
		(hand if hand else node).add_child(item)
		var old: bool = Data.WEAPONS[weapon].model.begins_with("old/")
		item.scale = Vector3.ONE * (0.75 if old else 0.32)
		item.position = Vector3(-0.09, -0.11, 0.03)
		item.rotation = Vector3(PI / 2.4, 0, 0)
	return node


# Tempelkan benda ke tulang karakter (at, rot, dan skala dalam ruang tulang).
static func _on_bone(node: Node3D, bone: String, item: Node3D, at: Vector3, rot := Vector3.ZERO, scale_ := 1.0) -> void:
	var skeletons := node.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or skeletons[0].find_bone(bone) < 0:
		return
	var slot := BoneAttachment3D.new()
	slot.bone_name = bone
	skeletons[0].add_child(slot)
	item.position = at
	item.rotation = rot
	item.scale = Vector3.ONE * scale_
	slot.add_child(item)


static func _group(parts: Array) -> Node3D:  # [[mesh, posisi, skala]]
	var g := Node3D.new()
	for part in parts:
		part[0].position = part[1]
		part[0].scale = part[2] if part.size() > 2 else Vector3.ONE
		g.add_child(part[0])
	return g


# Pawana: tongkat sulur berkristal hijau. Togar: beliung baja.
static func _tool(kind: String) -> Node3D:
	if kind == "tongkat":
		var staff := _group([[_cyl(0.045, 0.06, 2.3, Color("6b4423")), Vector3(0, 0, 0)], [_gem(0.14, Color("4ade80"), 3.0), Vector3(0, 1.25, 0)],
			[_ball(0.09, Color("65a30d")), Vector3(0.1, 0.95, 0), Vector3(1.8, 0.5, 1.0)], [_ball(0.09, Color("65a30d")), Vector3(-0.1, 0.75, 0), Vector3(1.8, 0.5, 1.0)],
			[_ball(0.09, Color("65a30d")), Vector3(0.1, 0.1, 0), Vector3(1.8, 0.5, 1.0)], [_cyl(0.07, 0.07, 0.05, Color("4d7c0f")), Vector3(0, 0.5, 0)]])
		staff.rotation = Vector3.ZERO
		return staff
	var pick := _group([[_cyl(0.05, 0.06, 1.5, Color("78350f")), Vector3(0, 0, 0)], [_cyl(0.06, 0.06, 0.1, Color("57534e")), Vector3(0, 0.62, 0)],
		[_mesh(BoxMesh.new(), Color("94a3b8")), Vector3(0, 0.72, 0), Vector3(0.12, 0.12, 0.9)],
		[_cyl(0.0, 0.06, 0.3, Color("cbd5e1")), Vector3(0, 0.72, 0.55), Vector3(1, 1, 1)], [_cyl(0.0, 0.06, 0.3, Color("cbd5e1")), Vector3(0, 0.72, -0.55), Vector3(1, 1, 1)]])
	for tip in pick.get_children().slice(3):
		tip.rotation = Vector3(PI / 2.0 if tip.position.z > 0.0 else -PI / 2.0, 0, 0)
	return pick


# Pakaian khas: warna badan, topeng dan mahkota daun (Pawana), topi lentera dan tas (Togar).
static func _dress(node: Node3D, who: String) -> void:
	var tone := Color(0.16, 0.5, 0.18, 0.5) if who == "pawana" else Color(0.72, 0.58, 0.3, 0.5)
	for part in node.find_children("*", "MeshInstance3D", true, false):
		var n := String(part.name)
		if "Head" in n:
			continue
		if "Hat" in n or ("Cape" in n and who == "togar"):
			part.visible = false
		elif "Body" in n or "Arm" in n or "Leg" in n or "Cape" in n:
			part.material_overlay = _paint(Color(tone, 0.8) if "Cape" in n else tone)
	if who == "pawana":
		var mask := _group([[_ball(0.24, Color("8a5a2b")), Vector3(0, 0, 0), Vector3(1.0, 1.15, 0.45)], [_ball(0.05, Color("1c1109")), Vector3(-0.09, 0.05, 0.1)],
			[_ball(0.05, Color("1c1109")), Vector3(0.09, 0.05, 0.1)], [_cyl(0.0, 0.05, 0.14, Color("6b4423")), Vector3(0, -0.08, 0.1), Vector3(1, 1, 1)]])
		_on_bone(node, "head", mask, Vector3(0, 0.16, 0.44), Vector3.ZERO, 1.15)
		for i in 7:
			var a := TAU * i / 7.0
			var leaf := _ball(0.13, Color("22c55e") if i % 2 == 0 else Color("65a30d"), 0.3)
			_on_bone(node, "head", leaf, Vector3(sin(a) * 0.4, 0.5 + (i % 2) * 0.1, cos(a) * 0.4), Vector3(0, a, 0.6), 1.0)
			leaf.scale = Vector3(0.5, 0.3, 1.5)
		for i in 8:
			var a := TAU * i / 8.0
			var cape := _ball(0.16, Color("22c55e") if i % 2 == 0 else Color("3f8f2c"))
			_on_bone(node, "chest", cape, Vector3(sin(a) * 0.5, 0.3, cos(a) * 0.4 - 0.04), Vector3(0.9, a, 0), 1.0)
			cape.scale = Vector3(0.7, 0.4, 2.0)
	else:
		var hat := _group([[_cyl(0.46, 0.46, 0.05, Color("c9a96a")), Vector3(0, 0, 0)], [_cyl(0.26, 0.3, 0.24, Color("c9a96a")), Vector3(0, 0.12, 0)],
			[_cyl(0.285, 0.285, 0.06, Color("57432a")), Vector3(0, 0.07, 0)], [_gem(0.06, Color("facc15"), 1.2), Vector3(0, 0.12, 0.33)]])
		_on_bone(node, "head", hat, Vector3(0, 0.55, 0.04), Vector3.ZERO, 1.35)
		_on_bone(node, "head", _ball(0.2, Color("5b3a1e")), Vector3(0, -0.14, 0.34), Vector3.ZERO, 1.0)
		var pack := _group([[_mesh(BoxMesh.new(), Color("78350f")), Vector3(0, 0, 0), Vector3(0.5, 0.6, 0.28)], [_gem(0.08, Color("fb923c"), 2.0), Vector3(0.14, 0.36, 0.0)],
			[_gem(0.07, Color("22d3ee"), 2.0), Vector3(-0.1, 0.34, 0.02)]])
		_on_bone(node, "chest", pack, Vector3(0, 0.2, -0.45), Vector3.ZERO, 1.2)


# Warnai emas: senjatanya saja, atau (tanpa senjata) selubung emas di seluruh badan.
static func gild(node: Node3D, on: bool, overlay := false) -> void:
	var mat: StandardMaterial3D = null
	if on:
		mat = _paint(Color(1.0, 0.82, 0.2, 0.45 if overlay else 1.0), 0.9)
		if not overlay:
			mat.metallic = 0.7
			mat.roughness = 0.25
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for part in parts:
		if overlay:
			part.material_overlay = mat
		else:
			part.material_override = mat


func set_golden(on: bool) -> void:
	if on == golden:
		return
	golden = on
	if body.has_meta("senjata"):
		gild(body.get_meta("senjata"), on)
	else:
		gild(body, on, true)


static func tint(node: Node3D, model_name: String) -> void:
	if not TINT.has(model_name):
		return
	var mat := _paint(TINT[model_name])
	for part in node.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = mat


static func swings_of(i: int, weapon: int) -> Array:
	var look: Dictionary = Data.CHARS[i]
	if look.rig == "mini":
		return RIGS.mini.swings
	if look.has("swings"):
		return look.swings
	return SWING_SETS[Data.WEAPONS[Meta.usable(i, weapon)].swing]


var aura: MeshInstance3D


# Cincin warna di kaki hero ({} = tidak pakai). Hanya hiasan.
func set_aura(look: Dictionary) -> void:
	if aura:
		aura.queue_free()
		aura = null
	if look.is_empty():
		return
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.8
	aura = _mesh(ring, Color(look.color, 0.85), 0.5)
	aura.position.y = 0.06
	aura.scale.y = 0.2
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(aura)


func set_hero(i: int, weapon: int) -> void:
	if i == hero and weapon == arm:
		return
	hero = i
	arm = weapon
	rig = RIGS[Data.CHARS[i].rig]
	if Data.CHARS[i].has("spin"):
		rig = rig.duplicate()
		rig.spin = Data.CHARS[i].spin
	if body:
		body.queue_free()
	golden = false
	body = build_hero(i, weapon)
	player.add_child(body)
	anim = _animator(body)
	swings = swings_of(i, weapon).filter(func(a): return anim.has_animation(a))
	anim.play(rig.idle)


static func _particles(color: Color, amount: int, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size, size * 0.4, size)
	box.material = _paint(color, 0.25)
	p.mesh = box
	p.amount = amount
	p.spread = 180.0
	p.angle_max = 180.0
	return p


# Daur ulang: efek pertempuran disembunyikan lalu dipakai lagi, bukan dibuat dan dibuang tiap pukulan.
# Tetap anak dunia ini (bukan yatim); lebih dari SPARE per jenis dibuang.
const SPARE := 24
var spare := {}  # jenis -> [node tersembunyi]


func take(key: String) -> Node3D:
	var list: Array = spare.get(key, [])
	while not list.is_empty():
		var node = list.pop_back()
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.visible = true
			return node
	return null


func give(key: String, node: Node3D) -> void:
	var list: Array = spare.get_or_add(key, [])
	if list.size() >= SPARE:
		node.queue_free()
		return
	node.visible = false
	list.append(node)


# Semburan sekali jalan: serpihan kayu, tulang, percikan.
func burst(at: Vector2, color: Color, amount := 16, up := 1.0) -> void:
	var key := "sembur:%s:%d" % [color.to_html(), amount]
	var p := take(key) as CPUParticles3D
	if p:
		p.position = Vector3(at.x, up, at.y)
		p.restart()
	else:
		p = burst_on(self, at, color, amount, up, false)
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(p):
			give(key, p))


static func burst_on(parent: Node3D, at: Vector2, color: Color, amount := 16, up := 1.0, once := true) -> CPUParticles3D:
	var p := _particles(color, amount, 0.22)
	p.position = Vector3(at.x, up, at.y)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.7
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.direction = Vector3.UP
	p.spread = 70.0
	parent.add_child(p)
	p.emitting = true
	if once:
		parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	return p


func ring(at: Vector2, radius: float, color: Color) -> void:
	ring_on(self, at, radius, color)


static func ring_on(parent: Node3D, at: Vector2, radius: float, color: Color) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	var mesh := _mesh(torus, color, 2.0)
	mesh.position = Vector3(at.x, 0.4, at.y)
	parent.add_child(mesh)
	var tw := mesh.create_tween()
	tw.tween_property(mesh, "scale", Vector3(radius, 1.0, radius), 0.35).from(Vector3(0.3, 1.0, 0.3)).set_ease(Tween.EASE_OUT)
	tw.tween_callback(mesh.queue_free)


func pos2() -> Vector2:
	return Vector2(player.position.x, player.position.z)


func airborne() -> bool:
	return height > 0.5


# Markas Rimba 3D: pos penebang, dapur, kandang, dan altar tumbuh sesuai level bangunan (0 = belum ada, tampil sebagai tapak kosong).
# Papan ikon kecil yang melayang pelan di atas bangunan.
static func _sign(parent: Node3D, art: String, height: float) -> void:
	var icon := Sprite3D.new()
	icon.name = "Papan"
	icon.texture = load("res://assets/ui/%s.png" % art)
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.pixel_size = 0.62 / maxf(icon.texture.get_width(), 1.0)
	icon.position.y = height
	parent.add_child(icon)
	icon.tree_entered.connect(func():
		var bob := icon.create_tween().set_loops()
		bob.tween_property(icon, "position:y", height + 0.14, 1.1).set_trans(Tween.TRANS_SINE)
		bob.tween_property(icon, "position:y", height, 1.1).set_trans(Tween.TRANS_SINE))


static func make_markas(levels: Dictionary, decor := []) -> Node3D:
	var root := Node3D.new()
	for layer in [[1.0, 0.72, 0.6, "5b3a24", -0.34], [1.01, 1.03, 0.1, "3f8f4a", -0.02]]:  # pulau rimba: rumput di atas tanah
		var land := _cyl(layer[0], layer[1], layer[2], Color(layer[3]))
		land.mesh.radial_segments = 28
		land.scale = Vector3(4.7, 1.0, 3.2)
		land.position = Vector3(0, layer[4], -0.25)
		root.add_child(land)
	for i in 16:  # semak dan batu di tepi
		var turn := TAU * i / 16.0 + 0.2
		var stone := i % 3 == 0
		var bush := _ball(0.16 if stone else 0.24, Color("9ca3af") if stone else Color("2f7d3a").lightened(0.12 * (i % 2)))
		bush.scale = Vector3(1.0, 0.65 if stone else 0.85, 1.0)
		bush.position = Vector3(cos(turn) * 4.35, 0.12, -0.25 + sin(turn) * 2.9)
		root.add_child(bush)
	for i in 14:  # bunga dan rumput kecil di dekat tepi
		var turn := TAU * i / 14.0 + 0.55
		var bloom := _ball(0.07, [Color("f9a8d4"), Color("fde047"), Color("f8fafc")][i % 3], 0.25)
		bloom.position = Vector3(cos(turn) * (3.6 + 0.3 * (i % 2)), 0.13, -0.25 + sin(turn) * (2.35 + 0.25 * (i % 3)))
		root.add_child(bloom)
		var blade := _cyl(0.0, 0.07, 0.24, Color("4ade80"))
		blade.position = bloom.position + Vector3(0.14, -0.02, 0.05)
		root.add_child(blade)
	var fly := CPUParticles3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = _paint(Color("fef08a"), 3.0)
	fly.mesh = dot
	fly.amount = 14
	fly.lifetime = 5.0
	fly.preprocess = 5.0
	fly.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fly.emission_box_extents = Vector3(4.2, 0.5, 2.7)
	fly.position = Vector3(0, 0.8, -0.25)
	fly.gravity = Vector3.ZERO
	fly.direction = Vector3(0, 1, 0)
	fly.spread = 180.0
	fly.initial_velocity_min = 0.1
	fly.initial_velocity_max = 0.3
	root.add_child(fly)
	if "obor" in decor:
		for x in [-2.2, 2.3]:
			var pole := _cyl(0.05, 0.07, 0.9, Color("92400e"))
			pole.position = Vector3(x, 0.45, 1.4)
			root.add_child(pole)
			var flame := _ball(0.16, Color("fb923c"), 3.0)
			flame.position = Vector3(x, 1.0, 1.4)
			root.add_child(flame)
	if "patung" in decor:
		for part in [[_cyl(0.45, 0.5, 0.3, Color("78716c")), 0.15], [_cyl(0.18, 0.3, 0.7, Color("facc15")), 0.65], [_ball(0.24, Color("facc15")), 1.2], [_cyl(0.02, 0.18, 0.2, Color("fde047")), 1.5]]:
			part[0].position = Vector3(2.4, part[1], -2.0)
			root.add_child(part[0])
	var spots := {"pos": Vector3(-3.2, 0, 0), "dapur": Vector3(-1.1, 0, -0.4), "kandang": Vector3(1.2, 0, -0.4), "altar": Vector3(3.3, 0, 0), "bengkel": Vector3(0.05, 0, -2.1), "kebun": Vector3(0.1, 0, 1.5)}
	for key in spots:
		var level: int = levels.get(key, 0)
		var piece := Node3D.new()
		piece.position = spots[key]
		root.add_child(piece)
		var pad := _cyl(0.95, 1.05, 0.12, Color("8a6f4d") if level > 0 else Color("6b5a41"))  # tanah rimba, bukan batu abu-abu
		pad.position.y = 0.06
		piece.add_child(pad)
		var path := _mesh(BoxMesh.new(), Color("b08d5f"))  # jalan setapak ke tengah pulau
		var reach: float = Vector2(spots[key].x, spots[key].z + 0.3).length()
		path.scale = Vector3(0.3, 0.02, maxf(reach - 0.7, 0.3))
		path.position = Vector3(spots[key].x * 0.5, 0.05, (spots[key].z - 0.3) * 0.5)
		path.rotation.y = atan2(spots[key].x, spots[key].z + 0.3)
		root.add_child(path)
		if level > 0:
			_sign(piece, {"pos": "kapak", "dapur": "masak", "kandang": "jejak", "bengkel": "bengkel", "kebun": "bibit", "altar": "altar"}[key], 1.9 + (0.25 if key in ["pos", "bengkel"] else 0.0))
		if level == 0:
			var stake := _cyl(0.04, 0.04, 0.7, Color("a16207"))  # patok penanda lahan kosong
			stake.position = Vector3(0, 0.4, 0)
			piece.add_child(stake)
			var flag := _mesh(BoxMesh.new(), Color("facc15"))
			flag.scale = Vector3(0.35, 0.2, 0.02)
			flag.position = Vector3(0.18, 0.65, 0)
			piece.add_child(flag)
			continue
		var grow := 0.75 + 0.07 * level  # makin tinggi level, makin besar
		match key:
			"kebun":
				var soil := _mesh(BoxMesh.new(), Color("5b3a1e"))
				soil.scale = Vector3(1.3, 0.14, 0.9)
				soil.position.y = 0.18
				piece.add_child(soil)
				for i in 3 + level * 2:
					var sprout := _ball(0.09 + 0.02 * level, Color("4ade80") if i % 3 else Color("facc15"))
					sprout.position = Vector3(-0.5 + (i % 5) * 0.25, 0.34, -0.22 + (i / 5) * 0.4)
					piece.add_child(sprout)
			"bengkel":
				var forge := _mesh(BoxMesh.new(), Color("57534e"))  # tungku
				forge.scale = Vector3(0.6, 0.7, 0.6) * grow
				forge.position = Vector3(-0.35, 0.45 * grow, -0.1)
				piece.add_child(forge)
				var ember := _ball(0.16, Color("f97316"), 3.0)
				ember.position = Vector3(-0.35, 0.4 * grow, 0.3 * grow)
				piece.add_child(ember)
				var stump := _cyl(0.18, 0.2, 0.3, Color("92400e"))
				stump.position = Vector3(0.4, 0.27, 0.1)
				piece.add_child(stump)
				var anvil := _mesh(BoxMesh.new(), Color("1f2937"))  # paron
				anvil.scale = Vector3(0.55, 0.16, 0.24) * grow
				anvil.position = Vector3(0.4, 0.52, 0.1)
				piece.add_child(anvil)
			"pos":
				var hut := _mesh(BoxMesh.new(), Color("a16207"))
				hut.scale = Vector3(1.3, 0.9, 1.1) * grow
				hut.position.y = 0.5 * grow
				piece.add_child(hut)
				var roof := CylinderMesh.new()
				roof.top_radius = 0.0
				roof.bottom_radius = 1.1 * grow
				roof.height = 0.7 * grow
				roof.radial_segments = 4
				var cap := _mesh(roof, Color("7f1d1d"))
				cap.position.y = 1.25 * grow
				cap.rotation.y = PI / 4
				piece.add_child(cap)
				var eave := _mesh(BoxMesh.new(), Color("b91c1c"))  # lis atap bertingkat
				eave.scale = Vector3(1.55, 0.09, 1.35) * grow
				eave.position.y = 0.95 * grow
				piece.add_child(eave)
				var flue := _mesh(BoxMesh.new(), Color("78716c"))  # cerobong batu
				flue.scale = Vector3(0.22, 0.55, 0.22) * grow
				flue.position = Vector3(0.38, 1.3, -0.2) * grow
				piece.add_child(flue)
				var door := _mesh(BoxMesh.new(), Color("451a03"))
				door.scale = Vector3(0.3, 0.55, 0.02)
				door.position = Vector3(0, 0.3 * grow, 0.57 * grow)
				piece.add_child(door)
				var sack := _ball(0.22, Color("facc15"), 0.5)  # koin menumpuk di depan pos
				sack.position = Vector3(0.65 * grow, 0.2, 0.7)
				sack.scale = Vector3(1, 0.7, 1)
				piece.add_child(sack)
			"dapur":
				var stove := _cyl(0.55 * grow, 0.65 * grow, 0.8 * grow, Color("78716c"))
				stove.position.y = 0.5 * grow
				piece.add_child(stove)
				var pot := _cyl(0.4 * grow, 0.3 * grow, 0.35, Color("1c1917"))
				pot.position.y = 1.0 * grow
				piece.add_child(pot)
				var fire := _ball(0.18, Color("fb923c"), 3.0)
				fire.position = Vector3(0, 0.3, 0.52 * grow)
				piece.add_child(fire)
				var smoke := CPUParticles3D.new()
				smoke.amount = 5
				smoke.lifetime = 2.0
				smoke.position.y = 1.3 * grow
				smoke.direction = Vector3.UP
				smoke.spread = 12.0
				smoke.initial_velocity_min = 0.5
				smoke.initial_velocity_max = 0.9
				smoke.gravity = Vector3.ZERO
				var puff := SphereMesh.new()
				puff.radius = 0.14
				puff.height = 0.28
				puff.radial_segments = 6
				puff.rings = 3
				puff.material = _paint(Color(0.85, 0.85, 0.88, 0.55))
				smoke.mesh = puff
				var fade_out := Gradient.new()  # asap menipis, bukan bola abu-abu pekat
				fade_out.set_color(0, Color(1, 1, 1, 0.7))
				fade_out.set_color(1, Color(1, 1, 1, 0.0))
				smoke.color_ramp = fade_out
				puff.material.vertex_color_use_as_albedo = true
				smoke.scale_amount_min = 0.7
				smoke.scale_amount_max = 1.6
				piece.add_child(smoke)
			"kandang":
				var pen := _mesh(BoxMesh.new(), Color("92400e"))
				pen.scale = Vector3(1.4, 0.6, 1.0) * grow
				pen.position.y = 0.35 * grow
				piece.add_child(pen)
				for tier in 2:  # atap kayu pelana bertingkat
					var plank := PrismMesh.new()
					plank.size = Vector3(1.65 - 0.35 * tier, 0.34, 1.25 - 0.2 * tier) * grow
					var lid := _mesh(plank, Color("b45309") if tier == 0 else Color("92400e"))
					lid.position.y = (0.82 + 0.22 * tier) * grow
					piece.add_child(lid)
				for i in 5:  # pagar
					var post := _cyl(0.035, 0.04, 0.34, Color("d6a56a"))
					post.position = Vector3(-0.7 + 0.35 * i, 0.27, 0.8)
					piece.add_child(post)
				var pet := _ball(0.2, Color("fde68a"))
				pet.position = Vector3(0.35, 0.18, 0.62)
				piece.add_child(pet)
				var ear := _ball(0.08, Color("fde68a"))
				ear.position = Vector3(0.35, 0.4, 0.62)
				piece.add_child(ear)
			"altar":
				var step := _cyl(0.7 * grow, 0.85 * grow, 0.3, Color("57534e"))
				step.position.y = 0.25
				piece.add_child(step)
				var pillar := _cyl(0.22 * grow, 0.3 * grow, 1.0 * grow, Color("a8a29e"))
				pillar.position.y = 0.9 * grow
				piece.add_child(pillar)
				var gem := _gem(0.2 * grow, Color("c084fc"), 3.0)
				gem.position.y = 1.75 * grow
				gem.set_meta("spin", true)
				piece.add_child(gem)
	# Pekerja yang terlihat: [bangunan, karakter, gerakan, letak]
	# [bangunan, karakter, gerakan, letak, yang dikerjakan, pegang senjata]
	for job in [["pos", 0, "1H_Melee_Attack_Chop", Vector3(-0.85, 0.1, 0.9), Vector3(-1.45, 0, 0.9), true],
			["dapur", 6, "Interact", Vector3(-0.75, 0.1, 1.0), Vector3(-0.2, 0, 1.0), false],
			["bengkel", 0, "1H_Melee_Attack_Slice_Diagonal", Vector3(1.0, 0.1, 0.45), Vector3(0.4, 0, 0.1), true]]:
		if levels.get(job[0], 0) == 0:
			continue
		var man := build_hero(job[1], Data.CHARS[job[1]].get("start", 0))
		man.scale *= 0.55
		man.position = spots[job[0]] + job[3]
		var work: Vector3 = job[4] - job[3]
		man.rotation.y = atan2(work.x, work.z)  # menghadap pekerjaannya, bukan rumahnya
		root.add_child(man)
		if not job[5] and man.has_meta("senjata"):
			man.get_meta("senjata").visible = false
		var prop: Vector3 = spots[job[0]] + job[4]
		if job[0] == "pos":  # batang kayu yang sedang ditebang
			var trunk := _cyl(0.16, 0.2, 0.75, Color("92400e"))
			trunk.position = prop + Vector3(0, 0.38, 0)
			root.add_child(trunk)
			var crown := _ball(0.22, Color("4d7c0f"))
			crown.position = prop + Vector3(0, 0.88, 0)
			root.add_child(crown)
		elif job[0] == "dapur":  # meja dan kuali yang sedang diaduk
			var table := _cyl(0.24, 0.24, 0.4, Color("a16207"))
			table.position = prop + Vector3(0, 0.2, 0)
			root.add_child(table)
			var soup := _cyl(0.22, 0.16, 0.2, Color("1c1917"))
			soup.position = prop + Vector3(0, 0.5, 0)
			root.add_child(soup)
		var players := man.find_children("*", "AnimationPlayer", true, false)
		if players.size() and players[0].has_animation(job[2]):
			var a: AnimationPlayer = players[0]
			var move: String = job[2]
			a.animation_finished.connect(func(_done): a.play(move))
			a.play(move)
	_flatten(root)
	return root


# Diorama diam: semua mesh dipindah ke akar dengan material seragam, lalu digabung supaya hemat draw call.
# Yang bergerak (kristal berputar, pekerja, partikel, papan) ditinggal.
static func _flatten(root: Node3D) -> void:
	if not weld_on:
		return
	var mats := {}
	var keep: Array = []
	var stack: Array = []
	for child in root.get_children():
		stack.append([child, Transform3D.IDENTITY])
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		if node is MeshInstance3D and node.get_child_count() == 0:
			if node.has_meta("spin"):
				keep.append(node)
				continue
			var mat := node.get_active_material(0) as StandardMaterial3D
			if mat:  # material kembar (mis. 14 bunga menyala) dijadikan satu
				var key := [mat.albedo_color, mat.emission_enabled, mat.emission, mat.emission_energy_multiplier, mat.transparency]
				if not mats.has(key):
					mats[key] = mat
				node.material_override = mats[key]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if node.mesh.get_aabb().size.y * node.scale.y < 0.45 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var move: Transform3D = item[1] * node.transform
			if node.get_parent() != root:
				node.get_parent().remove_child(node)
				node.transform = move
				root.add_child(node, true)
		elif node.get_class() == "Node3D" and not node.has_meta("senjata") and node.find_children("*", "AnimationPlayer", true, false).is_empty():
			for child in node.get_children():
				stack.append([child, item[1] * (node as Node3D).transform])
	_weld(root, keep)


func show_markas(levels: Dictionary) -> void:
	hide_markas()
	var node := make_markas(levels)
	node.name = "markas"
	node.position = Vector3(0.5, 0, -6.5)
	node.scale = Vector3.ONE * 1.15
	add_child(node)


# Desa Rimba: rumah dan warganya.
func show_desa() -> void:
	var root := Node3D.new()
	root.name = "desa"
	add_child(root)
	var roofs := [Color("b91c1c"), Color("374151"), Color("15803d")]
	for i in Data.DESA.size():
		var who: Dictionary = Data.DESA[i]
		var at := Vector3(who.pos.x, 0, who.pos.y)
		var wall := _mesh(BoxMesh.new(), Color("d6a76c"))
		wall.scale = Vector3(2.6, 1.7, 1.6)
		wall.position = at + Vector3(0, 0.85, -1.9)
		if not who.get("open_air", false):  # pelatih berdiri di lapangan, tanpa rumah yang menutupi
			root.add_child(wall)
		else:
			wall.free()
		var roof := CylinderMesh.new()
		roof.top_radius = 0.0
		roof.bottom_radius = 2.2
		roof.height = 1.2
		roof.radial_segments = 4
		var cap := _mesh(roof, roofs[i % roofs.size()])
		cap.position = at + Vector3(0, 2.3, -1.9)
		cap.rotation.y = PI / 4
		if not who.get("open_air", false):
			root.add_child(cap)
		else:
			cap.free()
		var man := build_hero(who.char, Data.CHARS[who.char].get("start", 0))
		man.name = who.id
		var float_ := Sprite3D.new()  # balon ikon mengambang
		float_.texture = Hias.art(who.icon)
		float_.pixel_size = 0.0065
		float_.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		float_.position = at + Vector3(0, 4.15, -0.6)
		root.add_child(float_)
		var bob := float_.create_tween().set_loops()
		bob.tween_property(float_, "position:y", 4.35, 0.8 + i * 0.07).set_trans(Tween.TRANS_SINE)
		bob.tween_property(float_, "position:y", 4.15, 0.8 + i * 0.07).set_trans(Tween.TRANS_SINE)
		man.position = at
		root.add_child(man)
		var players := man.find_children("*", "AnimationPlayer", true, false)
		if players.size():
			var a: AnimationPlayer = players[0]
			var idle: String = RIGS[Data.CHARS[who.char].rig].idle
			a.animation_finished.connect(func(_done): a.play(idle))
			a.play(idle)
		var sign := Label3D.new()
		sign.text = who.name
		sign.font_size = 64
		sign.outline_size = 16
		sign.pixel_size = 0.006
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.position = at + Vector3(0, 3.45, -0.6)
		root.add_child(sign)
	_flatten(root)


func hide_markas() -> void:
	if has_node("desa"):
		var village := get_node("desa")
		remove_child(village)
		village.queue_free()
	if has_node("markas"):
		var old := get_node("markas")
		remove_child(old)
		old.queue_free()


func reset() -> void:
	hide_markas()
	zoom = 1.0
	pan = Vector2.ZERO
	player.position = Vector3.ZERO
	velocity = Vector2.ZERO
	height = 0.0
	fall_speed = 0.0
	busy = 0.0
	yaw = 0.0
	bubble.visible = false
	aim_ring.visible = false
	dash_left = 0.0
	anim.play(rig.idle)
	sync({})  # buang sisa babak sebelumnya
	sync_ghosts([])


func jump() -> bool:
	if height > 0.0:
		return false
	fall_speed = 8.0
	anim.play(rig.jump, 0.1)
	burst(pos2(), Color(0.82, 0.74, 0.55), 8, 0.1)
	return true


# Meluncur singkat ke arah joystick (atau arah hadap bila diam).
func dash(input: Vector2) -> void:
	dash_dir = input.rotated(-yaw).normalized() if input.length() > 0.1 else Vector2(sin(player.rotation.y), cos(player.rotation.y))
	dash_left = 0.18
	burst(pos2(), Color("e0f2fe"), 14, 0.3)


# Cincin di bawah sasaran; radius 0 = sembunyikan.
func aim(at: Vector2, radius: float, color: Color) -> void:
	aim_ring.visible = radius > 0.0
	if not aim_ring.visible:
		return
	aim_ring.position = Vector3(at.x, 0.08, at.y)
	aim_ring.scale = Vector3(radius, 0.25, radius)
	var mat: StandardMaterial3D = aim_ring.mesh.material
	mat.albedo_color = color
	mat.emission = color


func face(at: Vector2) -> void:
	var d := at - pos2()
	player.rotation.y = atan2(d.x, d.y)


# Animasi sekali jalan yang lamanya disamakan dengan `seconds`.
func _once(label: String, seconds: float) -> void:
	busy = seconds
	anim.stop()
	var look: Dictionary = Data.CHARS[hero]
	var length: float = anim.get_animation(label).length
	if look.has("clip") and (label == look.spin or label in look.swings):  # gerakan keris: hanya bagian menyerang
		var from: float = look.clip[0]
		var to: float = length - look.clip[1]
		anim.play_section(label, from, to, 0.05, (to - from) / seconds)
		return
	anim.play(label, 0.05, maxf(length / seconds, 0.6))


func swing(at: Vector2) -> void:
	face(at)
	swing_count += 1
	_once(swings[swing_count % swings.size()], 0.42)
	_slash(at)


# Tembakan pemain: anak panah atau bola tenaga, meledak kecil di sasaran.
func tracer(at: Vector2, color := Color("93c5fd")) -> void:
	if heavy_swing:
		color = Color("fde047")
	var look: Dictionary = Data.CHARS[hero]
	var arrow: bool = not look.has("power") and Data.WEAPONS[Meta.usable(hero, arm)].kind == "busur"
	var bolt: Node3D = Fx.bolt(self, arrow, color)
	bolt.position = player.position + Vector3(0, 1.4, 0)
	var d := at - pos2()
	bolt.rotation.y = atan2(d.x, d.y)
	bolt.scale = Vector3.ONE * (1.8 if heavy_swing else 1.0)
	add_child(bolt)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "position", Vector3(at.x, 1.2, at.y), 0.18)
	tw.tween_callback(func(): burst(at, color, 10, 1.2))
	tw.tween_callback(bolt.queue_free)


func strike(at: Vector2, to: Vector2, boss: bool) -> void:
	Fx.slash(self, at, to, Color("c084fc") if boss else Color("fecaca"))


# Jurus: gerakan memutar, cincin, lalu animasi khas tiap jurus.
func spin(color := Color("fbbf24"), radius := Game.SKILL_REACH, kind := "putar", hit: Array = []) -> void:
	_once(rig.spin, 1.6 if Data.CHARS[hero].has("clip") else 0.8)
	ring(pos2(), radius, color)
	get_tree().create_timer(0.15).timeout.connect(func(): ring(pos2(), radius * 0.7, color.lightened(0.4)))
	burst(pos2(), color, 40)
	Fx.jurus(self, kind, color, radius, hit)
	shake = maxf(shake, 0.6)


func hurt() -> void:
	_once(rig.hurt, 0.3)
	flash(body, Color("ef4444"))
	burst(pos2(), Color("ef4444"), 14)
	shake = 0.45


# Bangun lagi sesudah pingsan.
func reset_pose() -> void:
	busy = 0.0
	anim.play(rig.idle, 0.2)
	ring(pos2(), 4.0, Color("4ade80"))


func celebrate(won: bool) -> void:
	dust.emitting = false
	height = 0.0
	player.position.y = 0.0
	player.rotation.y = yaw  # menghadap kamera
	anim.play(rig.win if won else rig.die, 0.15)


# input: arah joystick/keyboard relatif layar, panjang 0..1
func move(input: Vector2, delta: float, speed: float) -> void:
	busy -= delta
	fall_speed -= GRAVITY * delta
	height = maxf(height + fall_speed * delta, 0.0)
	if height == 0.0:
		fall_speed = 0.0
	var dir := input.rotated(-yaw).limit_length(1.0)
	velocity = velocity.lerp(dir * SPEED * speed, minf(delta * 12.0, 1.0))
	if dash_left > 0.0:
		dash_left -= delta
		velocity = dash_dir * 18.0
	var p := pos2() + velocity * delta
	for list in [trees, ores, props]:
		for solid in list.values():
			var c := Vector2(solid.position.x, solid.position.z)
			var r: float = solid.get_meta("radius")
			if p.distance_to(c) < r:
				p = c + (p - c).normalized() * r
	for foe in foes.values():  # badan musuh juga padat (kecuali dilompati)
		var c := Vector2(foe.position.x, foe.position.z)
		if height < 0.5 and not foe.get_meta("rig") in ["bee", "bat"] and p.distance_to(c) < 0.9 and p != c:
			p = c + (p - c).normalized() * 0.9
	p = Game.clamp_in(half, p)
	player.position = Vector3(p.x, height, p.y)
	var shade: Node3D = body.find_child("bayangan", false, false) if body else null
	if shade:  # melompat: bayangan tetap di tanah
		shade.position.y = (0.03 - height) / body.scale.y
	var moving := dir.length() > 0.1
	if moving and busy <= 0.0:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.y), minf(delta * 14.0, 1.0))
	body.rotation.x = lerpf(body.rotation.x, 0.16 if moving else 0.0, minf(delta * 8.0, 1.0))  # condong saat lari
	dust.emitting = moving and height == 0.0
	if busy <= 0.0 and height == 0.0:
		var want: String = rig.run if moving else rig.idle
		if anim.current_animation != want:
			anim.play(want, 0.15, maxf(speed, 1.0))
	_follow(delta * 7.0, delta)


func _follow(weight: float, delta := 0.0) -> void:
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var flat := Vector3(player.position.x, 0, player.position.z)
	flat += Vector3(pan.x, 0, pan.y)
	# World Boss: lebih mundur dan lebih tinggi supaya seluruh tubuh Raja masuk layar
	var want := flat + (back * (13.5 if raid else 9.0) + Vector3(0, 11.0 if raid else 6.2, 0)) * zoom
	camera.position = camera.position.lerp(want, minf(weight, 1.0))
	if weather:
		weather.position = flat
	camera.look_at(flat + Vector3(0, 2.4 if raid else 1.3, 0) - back * (3.0 if raid else 2.0))
	shake = maxf(shake - delta * 1.6, 0.0)
	camera.h_offset = randf_range(-shake, shake) * (0.5 if shake_on else 0.0)
	camera.v_offset = randf_range(-shake, shake) * (0.5 if shake_on else 0.0)
	leaves.position = flat + Vector3(0, 7, 0)


func _label(parent: Node3D, text: String, y: float, color: Color, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position.y = y
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.01
	l.font_size = size
	l.outline_size = 16
	l.modulate = color
	parent.add_child(l)
	return l


const PLATE := """shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform float ratio = 1.0;
uniform vec4 tint : source_color = vec4(0.3, 0.9, 0.4, 1.0);
uniform vec2 size = vec2(1.4, 0.22);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * size;
	vec2 q = abs(p - size * 0.5) - size * 0.5 + size.y * 0.5;
	if (length(max(q, 0.0)) > size.y * 0.5) discard;
	bool edge = min(min(p.x, size.x - p.x), min(p.y, size.y - p.y)) < 0.045;
	vec3 c = UV.x < ratio ? tint.rgb * (UV.y < 0.45 ? 1.15 : 0.85) : vec3(0.08, 0.06, 0.12);
	ALBEDO = edge ? vec3(0.04, 0.02, 0.08) : c;
	ALPHA = 1.0;
}
"""
static var plate_shader: Shader


# Papan darah: batang yang selalu menghadap kamera, dengan angka di atasnya.
static func plate(y: float, color: Color, width := 1.4) -> Node3D:
	if not plate_shader:
		plate_shader = Shader.new()
		plate_shader.code = PLATE
	var root := Node3D.new()
	root.position.y = y
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 0.22)
	var mat := ShaderMaterial.new()
	mat.shader = plate_shader
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("size", quad.size)
	mat.render_priority = 1
	quad.material = mat
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	var text := Label3D.new()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.render_priority = 3
	text.outline_render_priority = 2
	text.pixel_size = 0.008
	var face := FontVariation.new()
	face.base_font = load("res://font/fredoka.ttf")
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	text.font = face
	text.font_size = 34
	text.outline_size = 9
	text.position.y = 0.26
	root.add_child(text)
	root.set_meta("mat", mat)
	root.set_meta("text", text)
	return root


static func set_plate(node: Node3D, hp: float, top: float, label := "") -> void:
	node.get_meta("mat").set_shader_parameter("ratio", clampf(hp / maxf(top, 0.01), 0.0, 1.0))
	node.get_meta("text").text = "%s%d/%d" % [label, Data.num(hp), Data.num(top)]


# Samakan node dengan keadaan permainan. Kunci yang tidak ada dianggap kosong.
func sync(s: Dictionary) -> void:
	_match(trees, s.get("trees", []), _make_tree)
	_match(ores, s.get("ores", []), _make_ore)
	_match(items, s.get("items", []), _make_item)
	_match(logs, s.get("logs", []), _make_log)
	_match(foes, s.get("enemies", []), _make_foe)
	_match(coins, s.get("coins", []), _make_coin, func(_c): return "koin")
	_match(shots, s.get("shots", []), _make_shot, func(x): return "tembak:" + str(x.get("kind", "")))
	_match(barrels, s.get("props", []), _make_barrel)
	_sync_modes(s)
	var trader: Dictionary = s.get("trader", {})
	_match(traders, [] if trader.is_empty() else [trader], _make_trader)
	var marks: Array = s.get("enemies", [])
	if s.has("gua"):  # lantai duri Gua Rahasia memakai tanda yang sama dengan jurus bos
		marks = marks.duplicate()
		for i in s.gua.traps.size():
			var trap: Dictionary = s.gua.traps[i]
			if trap.t <= Data.TRAP_WARN:
				marks.append({"id": -1 - i, "cast": {"type": "duri", "spots": [trap.pos], "from": trap.pos}})
	if s.has("kilat"):  # hujan meteor
		marks = marks.duplicate()
		for i in s.kilat.traps.size():
			var rock: Dictionary = s.kilat.traps[i]
			if rock.t <= Data.TRAP_WARN:
				marks.append({"id": -1 - i, "cast": {"type": "duri", "spots": [rock.pos], "from": rock.pos}})
	if s.has("raya"):
		marks = marks.duplicate()
		for i in s.raya.traps.size():
			var spike: Dictionary = s.raya.traps[i]
			if spike.t <= Data.TRAP_WARN:
				marks.append({"id": -1 - i, "cast": {"type": "duri", "spots": [spike.pos], "from": spike.pos}})
		for foe in s.enemies:  # bos raksasa
			if foe.kind == "bos" and foes.has(foe.id):
				foes[foe.id].scale = Vector3.ONE * 1.15
	_sync_casts(marks)
	var camp: Dictionary = s.get("camp", {})
	_match(camps, [] if camp.is_empty() else [camp], _make_camp)
	var npc: Dictionary = s.get("npc", {})
	_match(npcs, [] if npc.is_empty() else [npc], _make_npc)
	var bird: Dictionary = s.get("bird", {})
	_match(birds, [] if bird.is_empty() else [{"id": bird.pos, "pos": bird.pos}], _make_bird)
	_sync_pet(s)
	_sync_puzzle(s)
	for c in camps.values():  # api meredup sesudah dipakai
		var fire: MeshInstance3D = c.get_meta("fire")
		fire.scale = Vector3.ONE * (0.55 if s.get("camp", {}).get("used", false) else 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.02))
	for n in npcs.values():
		var done: bool = s.get("npc", {}).get("state", 0) >= 2
		(n.get_meta("tag") as Label3D).text = "PENDUDUK" if done else "PENDUDUK\n!"
	bubble.visible = s.get("shield", 0.0) > 0.0
	set_golden(s.get("golden", 0.0) > 0.0)
	for list in [[s.get("trees", []), trees], [s.get("ores", []), ores]]:
		for t in list[0]:
			var bar: Node3D = list[1][t.id].get_meta("bar")
			set_plate(bar, t.hp, t.max)
			# hanya yang dekat atau sudah dipukul, supaya layar tidak penuh
			bar.visible = t.hp < t.max or pos2().distance_to(t.pos) < 7.0
			var node: Node3D = list[1][t.id]
			if node.has_meta("tag"):  # nama hanya dari dekat supaya tidak menumpuk
				node.get_meta("tag").visible = pos2().distance_to(t.pos) < 9.0
	player_bar.visible = s.has("hearts")
	if player_bar.visible:
		player_bar.get_meta("mat").set_shader_parameter("ratio", float(s.hearts) / s.max_hearts)
		player_bar.get_meta("text").text = "%d/%d" % [maxi(s.hearts, 0), s.max_hearts]
	# pohon di antara kamera dan pemain merunduk supaya tidak menutupi
	var back := Vector2(sin(yaw), cos(yaw))
	for tree in trees.values():
		var d: Vector2 = Vector2(tree.position.x, tree.position.z) - pos2()
		var along := d.dot(back)
		var blocking := along > 1.5 and along < 10.0 and absf(d.cross(back)) < 3.5
		tree.scale.y = lerpf(tree.scale.y, 0.3 if blocking else 1.0, 0.2)
	for l in s.get("logs", []):
		logs[l.id].position = Vector3(l.pos.x, 0, l.pos.y)
		logs[l.id].get_child(0).rotation.z -= l.vel.x * 0.02
	for c in s.get("coins", []):
		coins[c.id].position = Vector3(c.pos.x, 0.6, c.pos.y)
		coins[c.id].rotation.y += 0.07
	for shot in s.get("shots", []):
		shots[shot.id].position = Vector3(shot.pos.x, 1.1, shot.pos.y)
	for f in s.get("enemies", []):
		_pose_foe(f)
	for item in items.values():
		item.get_child(0).rotation.y += 0.04
		item.get_child(0).position.y = 0.9 + sin(Time.get_ticks_msec() * 0.004) * 0.2


func _match(nodes: Dictionary, list: Array, make: Callable, pool := Callable()) -> void:
	var keep := {}
	for entry in list:
		keep[entry.id] = true
		if not nodes.has(entry.id):
			var key: String = pool.call(entry) if pool.is_valid() else ""
			var node: Node3D = take(key) if key != "" else null
			if node:
				for part in node.get_children():
					if part is CPUParticles3D:
						part.restart()  # ekor tidak menyambung dari tempat lama
			else:
				node = make.call(entry)
				node.set_meta("pool", key)
				add_child(node)
			nodes[entry.id] = node
	for id in nodes.keys():
		if not keep.has(id):
			var key := str(nodes[id].get_meta("pool", ""))
			if key == "":
				nodes[id].queue_free()
			else:
				give(key, nodes[id])
			nodes.erase(id)


func _make_bee() -> Node3D:
	var root := Node3D.new()
	var bee := Node3D.new()
	bee.position.y = 1.3
	root.add_child(bee)
	var black := Color("1f2937")
	var abdomen := _ball(0.35, Color("facc15"), 0.4)
	abdomen.scale = Vector3(1.0, 0.95, 1.35)
	abdomen.position.z = -0.12
	bee.add_child(abdomen)
	for z in [-0.34, -0.12, 0.1]:  # pita hitam
		var stripe := _ball(0.352, black)
		stripe.scale = Vector3(1.0, 0.95, 0.16)
		stripe.position = Vector3(0, 0, z)
		bee.add_child(stripe)
	var sting := _cyl(0.0, 0.07, 0.26, black)  # sengat
	sting.rotation_degrees.x = -90
	sting.position = Vector3(0, 0, -0.66)
	bee.add_child(sting)
	var head := _ball(0.25, black)
	head.position = Vector3(0, 0.02, 0.38)
	bee.add_child(head)
	var eyes := []
	for side in [-1.0, 1.0]:  # mata majemuk besar: bola biru gelap, kilau putih, dan pupil
		var eye := _ball(0.15, Color("0ea5e9"), 0.35)
		eye.position = Vector3(side * 0.16, 0.08, 0.52)
		eye.scale = Vector3(0.9, 1.15, 0.9)
		bee.add_child(eye)
		var pupil := _ball(0.075, Color("0c0a09"))
		pupil.position = Vector3(side * 0.18, 0.07, 0.63)
		bee.add_child(pupil)
		var glint := _ball(0.032, Color("ffffff"), 2.0)
		glint.position = Vector3(side * 0.15, 0.13, 0.66)
		bee.add_child(glint)
		eyes.append(eye)
		eyes.append(pupil)
		eyes.append(glint)
	var parts := {}
	for side in [-1.0, 1.0]:
		var feeler := Node3D.new()  # sungut: ruas panjang dengan bola di ujung
		feeler.position = Vector3(side * 0.08, 0.24, 0.56)
		bee.add_child(feeler)
		feeler.add_child(_limb(Vector3.ZERO, Vector3(side * 0.1, 0.3, 0.16), 0.02, _paint(black)))
		var tip := _ball(0.045, Color("facc15"), 0.6)
		tip.position = Vector3(side * 0.1, 0.33, 0.17)
		feeler.add_child(tip)
		parts["feeler_l" if side < 0 else "feeler_r"] = feeler
		for k in 3:  # tiga pasang kaki kecil
			var leg := _limb(Vector3(side * 0.14, -0.26, 0.2 - k * 0.2), Vector3(side * 0.24, -0.52, 0.24 - k * 0.2), 0.022, _paint(black))
			bee.add_child(leg)
		for pair in 2:  # dua pasang sayap: depan besar, belakang kecil
			var wing_pivot := Node3D.new()
			wing_pivot.position = Vector3(side * 0.18, 0.3, 0.08 - pair * 0.22)
			bee.add_child(wing_pivot)
			var wing := _ball(0.3 - pair * 0.07, Color(0.9, 0.97, 1.0, 0.62))
			wing.position = Vector3(side * (0.28 - pair * 0.05), 0.04, 0.0)
			wing.scale = Vector3(1.3, 0.1, 0.7)
			wing_pivot.add_child(wing)
			parts[("wing%d_l" if side < 0 else "wing%d_r") % pair] = wing_pivot
	root.set_meta("crit", {"kind": "bee", "body": bee, "base_y": 1.3, "parts": parts, "eyes": eyes, "eye_scale": eyes.map(func(e): return e.scale)})
	return root


# Musuh tanpa model jadi: dirakit dari bentuk dasar.
func _make_critter(kind: String, size: float) -> Node3D:
	if kind == "bee":
		return _make_bee()
	var root := Node3D.new()
	var body_ := Node3D.new()
	root.add_child(body_)
	var put := func(node: MeshInstance3D, at: Vector3, scale_ := Vector3.ONE):
		node.position = at
		node.scale = scale_
		body_.add_child(node)
	match kind:
		"bat":
			body_.position.y = 1.5
			var coat := _fur(Color("3b1d5e"))
			put.call(_skin(0.3, coat), Vector3.ZERO, Vector3(0.95, 1.15, 0.9))
			put.call(_skin(0.19, _fur(Color("8b6bb0"))), Vector3(0, -0.07, 0.18), Vector3(1.0, 1.1, 0.6))  # bulu dada
			put.call(_skin(0.23, coat), Vector3(0, 0.3, 0.12))  # kepala
			put.call(_ball(0.09, Color("6b4a7a")), Vector3(0, 0.25, 0.33), Vector3(1.1, 0.8, 0.9))  # moncong
			put.call(_ball(0.03, Color("f9a8d4")), Vector3(0, 0.29, 0.41), Vector3(1.6, 0.9, 0.6))  # hidung
			put.call(_ball(0.06, Color("2a0a14")), Vector3(0, 0.18, 0.36), Vector3(1.5, 0.7, 0.6))  # mulut
			for side in [-1.0, 1.0]:
				put.call(_cyl(0.0, 0.035, 0.11, Color("fafaf9")), Vector3(side * 0.05, 0.15, 0.4), Vector3(1.0, -1.0, 1.0))  # taring
				put.call(_ball(0.055, Color("f43f5e"), 3.0), Vector3(side * 0.1, 0.36, 0.31))
				var ear := _cyl(0.0, 0.13, 0.42, Color("3b1d5e"))
				ear.rotation.z = -side * 0.35
				put.call(ear, Vector3(side * 0.17, 0.6, 0.08), Vector3(1.0, 1.0, 0.45))
				var inner := _cyl(0.0, 0.07, 0.28, Color("f9a8d4"))
				inner.rotation.z = -side * 0.35
				put.call(inner, Vector3(side * 0.165, 0.57, 0.115), Vector3(1.0, 1.0, 0.3))
				var wing := _bat_wing(side)
				wing.position = Vector3(side * 0.31, 0.04, -0.05)
				body_.add_child(wing)
				put.call(_limb(Vector3.ZERO, Vector3(0, -0.16, 0.05), 0.025, _paint(Color("2e1065"))), Vector3(side * 0.1, -0.4, 0.04))  # kaki
		"snow":
			put.call(_ball(0.55, Color("f8fafc")), Vector3(0, 0.5, 0))
			put.call(_ball(0.4, Color("f1f5f9")), Vector3(0, 1.22, 0))
			put.call(_ball(0.28, Color("f8fafc")), Vector3(0, 1.78, 0))
			put.call(_ball(0.09, Color("fb923c"), 0.6), Vector3(0, 1.76, 0.32), Vector3(0.7, 0.7, 2.0))
			for side in [-1.0, 1.0]:
				put.call(_ball(0.05, Color("111827")), Vector3(side * 0.1, 1.87, 0.25))
				put.call(_ball(0.12, Color("78350f")), Vector3(side * 0.6, 1.3, 0), Vector3(2.4, 0.4, 0.4))
				put.call(_ball(0.05, Color("78350f")), Vector3(side * 0.95, 1.45, 0), Vector3(0.5, 1.8, 0.5))  # ranting jari
				put.call(_ball(0.09, Color("dc2626")), Vector3(side * 0.12, 1.5, 0.36), Vector3(2.4, 0.5, 1.0))  # syal
			for dot in [Vector3(-0.15, 1.7, 0.27), Vector3(-0.07, 1.64, 0.3), Vector3(0.07, 1.64, 0.3), Vector3(0.15, 1.7, 0.27)]:
				put.call(_ball(0.025, Color("111827")), dot)  # senyum arang
			for y in [1.0, 0.75, 0.5]:
				put.call(_ball(0.05, Color("111827")), Vector3(0, y, 0.54))  # kancing
			put.call(_cyl(0.2, 0.2, 0.3, Color("111827")), Vector3(0, 2.15, 0))  # topi
			put.call(_cyl(0.36, 0.36, 0.04, Color("111827")), Vector3(0, 2.0, 0))
			put.call(_cyl(0.205, 0.205, 0.08, Color("dc2626")), Vector3(0, 2.05, 0))
		"cactus":
			put.call(_ball(0.45, Color("15803d")), Vector3(0, 0.95, 0), Vector3(1.0, 2.1, 1.0))
			for side in [-1.0, 1.0]:
				put.call(_ball(0.22, Color("16a34a")), Vector3(side * 0.62, 1.15 + side * 0.15, 0), Vector3(1.0, 1.8, 1.0))
				put.call(_ball(0.08, Color("fde047"), 2.0), Vector3(side * 0.16, 1.35, 0.41))
			put.call(_ball(0.16, Color("ec4899"), 0.5), Vector3(0, 1.95, 0))
			for side in [-1.0, 1.0]:
				put.call(_ball(0.1, Color("fafaf9")), Vector3(side * 0.17, 1.38, 0.38), Vector3(1.0, 1.2, 0.6))  # mata putih
				put.call(_ball(0.055, Color("111827")), Vector3(side * 0.17, 1.37, 0.45))
				put.call(_cyl(0.07, 0.1, 0.34, Color("15803d")), Vector3(side * 0.22, 0.2, 0))  # kaki
				put.call(_ball(0.13, Color("166534")), Vector3(side * 0.22, 0.05, 0.08), Vector3(1.0, 0.5, 1.5))
				put.call(_ball(0.04, Color("fef9c3")), Vector3(side * 0.62, 1.75 + side * 0.15, 0.1))  # duri di lengan
			put.call(_ball(0.07, Color("3a0d0d")), Vector3(0, 1.18, 0.42), Vector3(1.8, 0.7, 0.5))  # mulut
			for spine in [Vector3(-0.38, 0.7, 0.2), Vector3(0.38, 0.9, 0.2), Vector3(-0.3, 1.5, 0.24), Vector3(0.32, 1.55, 0.22), Vector3(0, 0.55, 0.42), Vector3(-0.1, 1.75, 0.3), Vector3(0.12, 0.8, 0.43)]:
				put.call(_cyl(0.0, 0.035, 0.22, Color("fef9c3")), spine)
		"golem":
			var stone := _rough(Color("8a8580"), 0.035, Vector3.ONE * 0.9)
			var dark := _rough(Color("5f5a55"), 0.05, Vector3.ONE, 1.4)
			var i := 0
			for part in [[0.6, Vector3(0, 0.92, 0), Vector3(1.15, 1.0, 0.9)], [0.42, Vector3(0, 0.55, 0), Vector3(1.0, 0.7, 0.9)], [0.32, Vector3(0, 1.66, 0.08), Vector3(1.1, 0.95, 1.0)],
					[0.24, Vector3(-0.68, 1.05, 0.03), Vector3(0.9, 1.2, 0.9)], [0.34, Vector3(-0.82, 0.68, 0.12), Vector3(1.0, 1.15, 1.0)], [0.24, Vector3(0.68, 1.05, 0.03), Vector3(0.9, 1.2, 0.9)], [0.34, Vector3(0.82, 0.68, 0.12), Vector3(1.0, 1.15, 1.0)],
					[0.25, Vector3(-0.32, 0.36, 0), Vector3.ONE], [0.25, Vector3(-0.34, 0.12, 0.08), Vector3(1.2, 0.6, 1.4)], [0.25, Vector3(0.32, 0.36, 0), Vector3.ONE], [0.25, Vector3(0.34, 0.12, 0.08), Vector3(1.2, 0.6, 1.4)]]:
				i += 1
				put.call(_rock(part[0], stone, i), part[1], part[2])
			for side in [-1.0, 1.0]:
				put.call(_rock(0.27, dark, 20 + int(side)), Vector3(side * 0.5, 1.36, 0), Vector3(1.1, 0.8, 1.0))  # bahu
				for k in 3:  # jari batu
					put.call(_rock(0.09, dark, 30 + k), Vector3(side * (0.7 + k * 0.13), 0.38, 0.3))
				put.call(_ball(0.07, Color("22d3ee"), 3.0), Vector3(side * 0.13, 1.7, 0.37))
				put.call(_ball(0.07, Color("22d3ee"), 2.0), Vector3(side * 0.8, 0.72, 0.45), Vector3(0.35, 1.8, 0.3))  # retakan bercahaya
				put.call(_ball(0.13, Color("4d7c2f")), Vector3(side * 0.5, 1.56, 0.02), Vector3(1.4, 0.45, 1.2))  # lumut
			put.call(_rock(0.2, dark, 40), Vector3(0, 1.85, 0.28), Vector3(1.6, 0.45, 0.8))  # alis
			put.call(_rock(0.17, dark, 41), Vector3(0, 1.52, 0.33), Vector3(1.5, 0.6, 0.8))  # rahang
			put.call(_gem(0.11, Color("22d3ee"), 2.5), Vector3(0, 1.06, 0.55))  # inti
			for crack in [[Vector3(-0.16, 1.18, 0.53), 0.7], [Vector3(0.17, 0.92, 0.55), -0.8], [Vector3(-0.13, 0.85, 0.55), 1.0]]:
				var line := _ball(0.035, Color("22d3ee"), 2.0)
				line.rotation.z = crack[1]
				put.call(line, crack[0], Vector3(0.45, 3.2, 0.4))
			put.call(_ball(0.19, Color("4d7c2f")), Vector3(0.18, 1.96, 0.0), Vector3(1.3, 0.4, 1.1))
		"root":  # Golem Akar: jalinan akar tua, lumut, dan kristal biru
			var wood := Color("6b4a2b")
			var bark := Color("8a5a33")
			var grain := _rough(Color("8a5f3c"), 0.06, Vector3(3.0, 0.5, 3.0), 2.0)
			var moss := Color("4d7c2f")
			var glow := Color("22d3ee")
			body_.scale = Vector3.ONE * 1.25
			put.call(_ball(0.78, wood), Vector3(0, 1.55, 0), Vector3(1.15, 1.2, 0.9))
			put.call(_ball(0.55, bark), Vector3(0, 0.95, 0), Vector3(1.0, 0.7, 0.8))
			put.call(_gem(0.2, glow), Vector3(0, 1.75, 0.62))
			put.call(_ball(0.42, moss), Vector3(0, 2.2, -0.05), Vector3(1.6, 0.4, 1.2))
			for side in [-1.0, 1.0]:
				put.call(_cyl(0.3, 0.22, 1.0, wood), Vector3(side * 0.42, 0.5, 0))
				put.call(_ball(0.3, bark), Vector3(side * 0.42, 0.12, 0.12), Vector3(1.1, 0.5, 1.5))
				put.call(_gem(0.1, glow), Vector3(side * 0.42, 0.6, 0.27))
				put.call(_ball(0.42, bark), Vector3(side * 0.95, 2.0, 0))
				put.call(_ball(0.3, moss), Vector3(side * 0.95, 2.28, 0), Vector3(1.2, 0.5, 1.2))
				put.call(_cyl(0.22, 0.17, 1.6, wood), Vector3(side * 1.1, 1.25, 0.1))
				put.call(_gem(0.09, glow), Vector3(side * 1.1, 1.55, 0.22))
				put.call(_ball(0.3, bark), Vector3(side * 1.1, 0.4, 0.15), Vector3(1.0, 1.4, 0.8))
				for claw in 3:
					put.call(_cyl(0.0, 0.05, 0.4, Color("4a3320")), Vector3(side * (1.0 + claw * 0.1), 0.05, 0.3))
				put.call(_ball(0.08, glow, 4.0), Vector3(side * 0.17, 2.98, 0.38))
				put.call(_cyl(0.02, 0.07, 0.9, wood), Vector3(side * 0.32, 3.5, -0.1))
				put.call(_ball(0.14, moss), Vector3(side * 0.34, 3.95, -0.1), Vector3(1.4, 0.5, 1.0))
			put.call(_cyl(0.32, 0.4, 0.5, bark), Vector3(0, 2.4, 0))
			put.call(_ball(0.46, Color("7a5230")), Vector3(0, 2.95, 0.05), Vector3(1.0, 1.0, 0.95))
			put.call(_cyl(0.02, 0.07, 1.1, wood), Vector3(0, 3.65, 0))
			put.call(_ball(0.16, moss), Vector3(0, 4.2, 0), Vector3(1.4, 0.5, 1.0))
			put.call(_cyl(0.2, 0.2, 0.07, Color("1c1109")), Vector3(0, 2.76, 0.42), Vector3(1.8, 0.4, 1.0))
			put.call(_gem(0.09, glow), Vector3(0, 3.35, 0.3))
			for side in [-1.0, 1.0]:  # sulur akar membelit badan, lengan, dan kaki
				for seg in [[Vector3(side * 0.15, 0.8, 0.55), Vector3(side * 0.75, 1.35, 0.55), 0.07], [Vector3(side * 0.75, 1.35, 0.55), Vector3(side * 0.3, 2.0, 0.66), 0.055],
						[Vector3(side * 1.0, 1.9, 0.3), Vector3(side * 1.28, 1.3, 0.2), 0.05], [Vector3(side * 1.28, 1.3, 0.2), Vector3(side * 1.0, 0.7, 0.34), 0.045], [Vector3(side * 0.28, 0.75, 0.24), Vector3(side * 0.62, 0.15, 0.4), 0.06]]:
					put.call(_limb(seg[0], seg[1], seg[2], grain), (seg[0] + seg[1]) / 2.0)
				for leaf in 4:
					put.call(_ball(0.1, Color("65a30d")), Vector3(side * (0.35 + leaf * 0.22), 2.05 - leaf * 0.28, 0.62 - leaf * 0.05), Vector3(1.4, 0.5, 0.8))
				put.call(_cyl(0.01, 0.05, 0.5, Color("4d7c2f")), Vector3(side * 0.16, 2.45, 0.42), Vector3(1.0, -1.0, 1.0))  # janggut lumut
			put.call(_cyl(0.01, 0.07, 0.65, Color("65a30d")), Vector3(0, 2.38, 0.46), Vector3(1.0, -1.0, 1.0))
		"ape":  # Kera Penjarah: berbulu serat, punggung membungkuk, ikat kepala merah, pentungan berduri
			var dark := _fur(Color("4b2f1c"))
			var mid := _fur(Color("6d4a2f"))
			var skin := _paint(Color("c89b74"))
			var black := _paint(Color("140c07"))
			var red := _paint(Color("c81e1e"))
			var leather := _paint(Color("6b3d1a"))
			var steel := _paint(Color("cbd5e1"))
			var add := func(node: MeshInstance3D, at := Vector3.ZERO, sc := Vector3.ONE, rot := Vector3.ZERO):
				if node.position == Vector3.ZERO:
					node.position = at
				node.scale = sc
				if rot != Vector3.ZERO:
					node.rotation_degrees = rot
				body_.add_child(node)
			body_.scale = Vector3.ONE * 0.95
			add.call(_skin(0.52, dark), Vector3(0, 0.98, -0.04), Vector3(1.0, 1.08, 0.92), Vector3(14, 0, 0))  # punggung membungkuk
			add.call(_skin(0.36, mid), Vector3(0, 0.88, 0.28), Vector3(0.95, 1.05, 0.5))  # perut
			for side in [-1.0, 1.0]:
				add.call(_skin(0.3, dark), Vector3(side * 0.52, 1.28, 0.02))  # bahu
				add.call(_limb(Vector3(side * 0.52, 1.28, 0.02), Vector3(side * 0.76, 0.86, 0.2), 0.15, dark))
				add.call(_limb(Vector3(side * 0.28, 0.66, -0.04), Vector3(side * 0.38, 0.4, 0.3), 0.2, dark))  # paha
				add.call(_limb(Vector3(side * 0.38, 0.4, 0.3), Vector3(side * 0.3, 0.1, 0.12), 0.14, dark))  # betis
				add.call(_skin(0.17, skin), Vector3(side * 0.3, 0.07, 0.28), Vector3(1.0, 0.5, 1.6))  # telapak kaki
				add.call(_skin(0.14, mid), Vector3(side * 0.28, 1.34, 0.52))  # rambut pipi
				add.call(_skin(0.11, skin), Vector3(side * 0.34, 1.5, 0.3), Vector3(0.5, 1.0, 1.0))  # telinga
				add.call(_skin(0.065, _paint(Color("fafaf9"))), Vector3(side * 0.12, 1.56, 0.71))  # mata
				add.call(_skin(0.035, black), Vector3(side * 0.12, 1.56, 0.765))
			# lengan kiri menjuntai, lengan kanan mengangkat pentungan
			add.call(_limb(Vector3(-0.76, 0.86, 0.2), Vector3(-0.7, 0.46, 0.34), 0.12, dark))
			add.call(_skin(0.14, skin), Vector3(-0.7, 0.4, 0.36))
			add.call(_limb(Vector3(0.76, 0.86, 0.2), Vector3(0.74, 1.0, 0.56), 0.12, dark))
			add.call(_skin(0.14, skin), Vector3(0.74, 1.02, 0.58))
			add.call(_limb(Vector3(0.7, 0.78, 0.5), Vector3(0.92, 1.82, 0.74), 0.07, leather))  # gagang
			add.call(_skin(0.2, _paint(Color("78350f"))), Vector3(0.94, 1.9, 0.76), Vector3(1.0, 1.35, 1.0))
			for dir in [Vector3(1, 0.3, 0), Vector3(-1, 0.3, 0), Vector3(0, 0.3, 1), Vector3(0, 0.3, -1), Vector3(0.7, 1, 0.5), Vector3(-0.5, 1, -0.6), Vector3(0, -0.4, 0)]:
				var center := Vector3(0.94, 1.9, 0.76)
				add.call(_limb(center + dir.normalized() * 0.16, center + dir.normalized() * 0.36, 0.035, steel))  # duri
			# kepala dan wajah
			add.call(_skin(0.34, dark), Vector3(0, 1.5, 0.36))
			add.call(_skin(0.27, skin), Vector3(0, 1.45, 0.58), Vector3(1.0, 0.95, 0.6))
			add.call(_skin(0.2, skin), Vector3(0, 1.37, 0.72), Vector3(1.1, 0.8, 0.9))
			add.call(_skin(0.032, black), Vector3(-0.055, 1.39, 0.9))
			add.call(_skin(0.032, black), Vector3(0.055, 1.39, 0.9))
			add.call(_skin(0.1, _paint(Color("3a0d0d"))), Vector3(0, 1.28, 0.75), Vector3(1.6, 0.35, 0.6))  # mulut
			for side in [-1.0, 1.0]:
				add.call(_limb(Vector3(side * 0.07, 1.3, 0.8), Vector3(side * 0.07, 1.25, 0.8), 0.018, _paint(Color("fafaf9"))))  # taring
			add.call(_limb(Vector3(-0.22, 1.63, 0.62), Vector3(0.22, 1.63, 0.62), 0.07, dark))  # alis garang
			# ikat kepala merah dengan simpul dan ekor kain
			var band := CylinderMesh.new()
			band.top_radius = 0.355
			band.bottom_radius = 0.345
			band.height = 0.11
			band.cap_top = false
			band.cap_bottom = false
			var wrap := MeshInstance3D.new()
			wrap.mesh = band
			wrap.material_override = red
			add.call(wrap, Vector3(0, 1.7, 0.34), Vector3.ONE, Vector3(-12, 0, 0))
			add.call(_skin(0.345, red), Vector3(0, 1.76, 0.34), Vector3(1.0, 0.42, 1.0))
			add.call(_skin(0.08, red), Vector3(-0.3, 1.7, 0.12))
			add.call(_limb(Vector3(-0.3, 1.7, 0.12), Vector3(-0.52, 1.5, -0.14), 0.04, red))
			add.call(_limb(Vector3(-0.3, 1.7, 0.12), Vector3(-0.42, 1.38, -0.06), 0.04, red))
			# sabuk dan kantong jarahan
			add.call(_limb(Vector3(-0.42, 1.28, 0.3), Vector3(0.34, 0.62, 0.38), 0.05, leather))
			add.call(_skin(0.16, leather), Vector3(0.36, 0.58, 0.2), Vector3(1.0, 1.1, 0.8))
			for spot in [Vector3(-0.12, 0.93, 0.42), Vector3(0.12, 0.84, 0.46)]:
				add.call(_skin(0.065, _paint(Color("fde047"), 1.5)), spot, Vector3(1.0, 1.0, 0.4))
			# ekor melengkung
			var tail := [Vector3(0, 0.58, -0.36), Vector3(0, 0.5, -0.72), Vector3(0, 0.72, -0.98), Vector3(0, 1.04, -1.0)]
			for i in 3:
				add.call(_limb(tail[i], tail[i + 1], 0.065, dark))
	if kind == "root":
		var skin_wood := _rough(Color("8a5f3c"), 0.06, Vector3(3.0, 0.5, 3.0), 2.0)
		for mi in body_.get_children():
			var made: PrimitiveMesh = mi.mesh as PrimitiveMesh
			if made and made.material is StandardMaterial3D and made.material.albedo_color.to_html(false) in ["6b4a2b", "8a5a33", "7a5230"]:
				mi.material_override = skin_wood
	if kind == "cactus":
		var flesh := _rough(Color("1f9d4d"), 0.09, Vector3(2.5, 0.6, 2.5))
		for mi in body_.get_children():
			var made: PrimitiveMesh = mi.mesh as PrimitiveMesh
			if made and made.material is StandardMaterial3D and made.material.albedo_color.to_html(false) in ["15803d", "16a34a"]:
				mi.material_override = flesh
		var ridge := _rough(Color("17803f"), 0.09, Vector3(2.5, 0.6, 2.5))
		for k in 12:  # rusuk tegak dan rumpun duri di sekeliling batang; bagian depan wajah dikosongkan
			var a := k * TAU / 12.0
			var out := Vector3(sin(a), 0, cos(a))
			put.call(_limb(Vector3(0, -0.6, 0), Vector3(0, 0.6, 0), 0.035, ridge), out * 0.43 + Vector3(0, 0.95, 0))
			for y in [0.45, 0.78, 1.1, 1.62]:
				if cos(a) > 0.6 and y > 1.0:
					continue
				var spine := _cyl(0.0, 0.016, 0.17, Color("fef3c7"))
				spine.quaternion = Quaternion(Vector3.UP, (out + Vector3(0, 0.25, 0)).normalized())
				put.call(spine, out * (0.5 - absf(y - 0.95) * 0.12) + Vector3(0, y, 0))
		for petal in 8:  # bunga di puncak
			var a := petal * TAU / 8.0
			put.call(_ball(0.09, Color("f472b6"), 0.4), Vector3(cos(a) * 0.17, 1.95, sin(a) * 0.17), Vector3(1.0, 0.45, 1.0))
		put.call(_ball(0.08, Color("fde047"), 1.0), Vector3(0, 2.08, 0))
	_rig_critter(root, body_, kind)
	root.scale = Vector3.ONE * size
	return root


static var _grain := {}


# Permukaan alami: noda dan relief dari noise (batu, kulit kayu, kaktus), dibuat sekali lalu dipakai ulang.
static func _rough(color: Color, freq: float, stretch := Vector3.ONE, bump := 1.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [color.to_html(), freq, stretch]
	if _grain.has(key):
		return _grain[key]
	var noise := FastNoiseLite.new()
	noise.frequency = freq
	noise.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 0.55, 0.55))
	ramp.set_color(1, Color(1.15, 1.15, 1.15))
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = ramp
	var normal := NoiseTexture2D.new()
	normal.width = 128
	normal.height = 128
	normal.seamless = true
	normal.noise = noise
	normal.as_normal_map = true
	normal.bump_strength = 6.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = tex
	mat.normal_enabled = true
	mat.normal_texture = normal
	mat.normal_scale = bump
	mat.roughness = 0.95
	mat.uv1_triplanar = true
	mat.uv1_scale = stretch
	_grain[key] = mat
	return mat


# Bongkah batu tak beraturan bersisi rata.
static func _rock(radius: float, mat: Material, seed_: int) -> MeshInstance3D:
	var base := SphereMesh.new()
	base.radius = radius
	base.height = radius * 2.0
	base.radial_segments = 9
	base.rings = 5
	var arrays := base.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in index:
		var v := verts[i]
		var h := hash(Vector3i((v * 100.0).round()) + Vector3i(seed_, seed_ * 7, seed_ * 13))
		st.add_vertex(v * (0.82 + 0.34 * float(h % 1000) / 1000.0))
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	return n


# Selaput sayap kelelawar dengan tulang jari, pangkal di titik asal dan membentang ke arah `side`.
static func _bat_wing(side: float) -> MeshInstance3D:
	var tips := [Vector3(0.45, 0.42, 0), Vector3(1.15, 0.28, -0.05), Vector3(1.0, -0.12, -0.1), Vector3(0.66, -0.04, -0.1), Vector3(0.52, -0.34, -0.1), Vector3(0.24, -0.14, -0.05), Vector3(0.0, -0.3, 0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tips.size() - 1:
		for v in [Vector3.ZERO, tips[i], tips[i + 1]]:
			st.add_vertex(Vector3(v.x * side, v.y, v.z))
	st.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("7c3aed")
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = 0.6
	skin.emission_enabled = true
	skin.emission = Color("4c1d95")
	skin.emission_energy_multiplier = 0.35
	var wing := MeshInstance3D.new()
	wing.mesh = st.commit()
	wing.material_override = skin
	var bone := _paint(Color("2e1065"))
	for tip in [0, 1, 2, 4]:
		wing.add_child(_limb(Vector3.ZERO, Vector3(tips[tip].x * side, tips[tip].y, tips[tip].z), 0.022, bone))
	return wing


# Titik putar tiap bagian tubuh (kepala, lengan, kaki, ekor, sayap) dan aturan bagian mana milik siapa, menurut letaknya.
const CRIT_PIVOTS := {
	"golem": {"head": Vector3(0, 1.5, 0.05), "arm_l": Vector3(-0.6, 1.25, 0.05), "arm_r": Vector3(0.6, 1.25, 0.05), "leg_l": Vector3(-0.3, 0.5, 0), "leg_r": Vector3(0.3, 0.5, 0)},
	"root": {"head": Vector3(0, 2.4, 0), "arm_l": Vector3(-0.95, 2.0, 0), "arm_r": Vector3(0.95, 2.0, 0), "leg_l": Vector3(-0.42, 0.9, 0), "leg_r": Vector3(0.42, 0.9, 0)},
	"cactus": {"head": Vector3(0, 1.9, 0), "arm_l": Vector3(-0.35, 1.1, 0), "arm_r": Vector3(0.35, 1.1, 0), "leg_l": Vector3(-0.22, 0.38, 0), "leg_r": Vector3(0.22, 0.38, 0)},
	"snow": {"head": Vector3(0, 1.5, 0), "arm_l": Vector3(-0.45, 1.3, 0), "arm_r": Vector3(0.45, 1.3, 0)},
	"ape": {"head": Vector3(0, 1.4, 0.35), "arm_l": Vector3(-0.5, 1.25, 0.02), "arm_r": Vector3(0.5, 1.25, 0.02), "leg_l": Vector3(-0.28, 0.66, 0), "leg_r": Vector3(0.28, 0.66, 0), "tail": Vector3(0, 0.58, -0.36)},
	"bat": {"wing_l": Vector3(-0.15, 0.05, 0), "wing_r": Vector3(0.15, 0.05, 0)},
}


static func _crit_group(kind: String, p: Vector3) -> String:
	var side := "_l" if p.x < 0.0 else "_r"
	match kind:
		"golem":
			if p.y > 1.45:
				return "head"
			if absf(p.x) > 0.62 and p.y > 0.3:
				return "arm" + side
			if p.y < 0.55 and absf(p.x) > 0.15:
				return "leg" + side
		"root":
			if p.y > 2.35:
				return "head"
			if absf(p.x) > 0.85:
				return "arm" + side
			if p.y < 0.8 and absf(p.x) > 0.2 and absf(p.x) < 0.7:
				return "leg" + side
		"cactus":
			if p.y > 1.8:
				return "head"
			if absf(p.x) > 0.5 and p.y > 0.9:
				return "arm" + side
			if p.y < 0.42 and absf(p.x) > 0.1:
				return "leg" + side
		"snow":
			if p.y > 1.5:
				return "head"
			if absf(p.x) > 0.55:
				return "arm" + side
		"ape":
			if p.z < -0.3:
				return "tail"
			if p.y >= 1.3 and absf(p.x) < 0.5:
				return "head"
			if absf(p.x) >= 0.5 and p.y >= 0.75:
				return "arm" + side
			if p.y < 0.75 and absf(p.x) > 0.15:
				return "leg" + side
		"bat":
			if absf(p.x) >= 0.3:
				return "wing" + side
	return ""


# Pecah bentuk rakitan jadi bagian bergerak, lalu catat mata untuk berkedip.
func _rig_critter(root: Node3D, body_: Node3D, kind: String) -> void:
	var pivots: Dictionary = CRIT_PIVOTS.get(kind, {})
	var made := {}
	for child in body_.get_children():
		var group := _crit_group(kind, child.position)
		if group == "" or not pivots.has(group):
			continue
		if not made.has(group):
			var pivot := Node3D.new()
			pivot.position = pivots[group]
			body_.add_child(pivot)
			made[group] = pivot
		child.reparent(made[group], false)
		child.position -= pivots[group]
	var eyes := []
	for mi in body_.find_children("*", "MeshInstance3D", true, false):
		var ball := mi.mesh as SphereMesh
		var color := Color.GRAY
		var lit := false
		if mi.material_override is StandardMaterial3D:
			color = mi.material_override.albedo_color
		elif ball and ball.material is StandardMaterial3D:
			color = ball.material.albedo_color
			lit = ball.material.emission_enabled
		var p: Vector3 = mi.position
		var parent := mi.get_parent()
		while parent and parent != body_:
			p += parent.position
			parent = parent.get_parent()
		if ball and ball.radius <= 0.1 and mi.scale.is_equal_approx(Vector3.ONE) and p.z > 0.2 and p.y > 0.9 and (lit or color.get_luminance() < 0.2 or color.get_luminance() > 0.93):
			eyes.append(mi)
	root.set_meta("crit", {"kind": kind, "body": body_, "base_y": body_.position.y, "base_scale": body_.scale, "parts": made, "eyes": eyes, "eye_scale": eyes.map(func(e): return e.scale)})


# Gerak makhluk rakitan: napas, langkah, ayunan lengan, kepala menoleh, mata berkedip, sayap mengepak.
# `t` detik, `moving` berlari atau diam, `phase` pembeda antar makhluk. Dipakai di dunia dan di pratinjau koleksi.
func animate_critter(root: Node3D, t: float, moving: bool, phase := 0.0) -> void:
	if not root.has_meta("crit"):
		return
	var c: Dictionary = root.get_meta("crit")
	var kind: String = c.kind
	var body_: Node3D = c.body
	var heavy: bool = kind in ["golem", "root"]
	var s: float = t * ((4.5 if heavy else 8.0) if moving else 1.8) + phase
	var swing := (0.55 if heavy else 0.8) if moving else 0.08
	var flying: bool = kind in ["bee", "bat"]
	if flying:
		body_.position.y = c.base_y + sin(t * 3.2 + phase) * 0.18
		body_.rotation.x = sin(t * 2.1 + phase) * 0.08 + (0.18 if moving else 0.0)
		body_.rotation.z = sin(t * 2.7 + phase) * 0.07
	else:
		var hop := absf(sin(s)) * (0.07 if heavy else 0.2) if moving else sin(s) * 0.025
		if kind == "snow":
			hop = absf(sin(s * 0.7)) * 0.28 if moving else sin(s) * 0.02
		body_.position.y = c.base_y + hop
		var squash := 1.0 + (sin(s * (0.7 if kind == "snow" else 1.0)) * 0.05 if moving else sin(s) * 0.02)
		var base: Vector3 = c.base_scale
		body_.scale = Vector3(base.x / sqrt(squash), base.y * squash, base.z / sqrt(squash))
		body_.rotation.z = sin(s) * (0.05 if heavy else 0.03) if moving else sin(t * 0.9 + phase) * 0.012
		body_.rotation.x = 0.06 if moving else 0.0
	var parts: Dictionary = c.parts
	for name in parts:
		var node: Node3D = parts[name]
		match name:
			"arm_l":
				node.rotation.x = sin(s) * swing
				node.rotation.z = (-0.1 - sin(t * 2.0 + phase) * 0.18) if kind in ["cactus", "snow"] else -0.05
			"arm_r":
				node.rotation.x = -sin(s) * swing
				node.rotation.z = (0.1 + sin(t * 2.0 + phase + 1.0) * 0.18) if kind in ["cactus", "snow"] else 0.05
			"leg_l":
				node.rotation.x = -sin(s) * swing * 1.1
			"leg_r":
				node.rotation.x = sin(s) * swing * 1.1
			"head":
				node.rotation.y = sin(t * 0.8 + phase) * (0.18 if moving else 0.35)
				node.rotation.x = sin(t * 1.7 + phase) * 0.05 + (sin(s * 2.0) * 0.05 if moving else 0.0)
				node.rotation.z = sin(t * 1.1 + phase) * 0.04
			"tail":
				node.rotation.y = sin(s * 0.9) * 0.55
			"wing_l":
				node.rotation.z = sin(t * 16.0 + phase) * 0.55 + 0.25
			"wing_r":
				node.rotation.z = -sin(t * 16.0 + phase) * 0.55 - 0.25
			"wing0_l", "wing1_l":
				node.rotation.z = sin(t * 45.0 + phase) * 0.7
			"wing0_r", "wing1_r":
				node.rotation.z = -sin(t * 45.0 + phase) * 0.7
			"feeler_l":
				node.rotation.x = sin(t * 5.0 + phase) * 0.25
			"feeler_r":
				node.rotation.x = sin(t * 5.0 + phase + 1.3) * 0.25
	var shut := fposmod(t + phase * 0.37, 3.6) < 0.13  # berkedip tiap ±3,6 detik
	var eyes: Array = c.eyes
	for i in eyes.size():
		var base_eye: Vector3 = c.eye_scale[i]
		eyes[i].scale = Vector3(base_eye.x, base_eye.y * (0.1 if shut else 1.0), base_eye.z)


static func arm_foe(shape: Node3D, kind: String) -> void:
	if Barang.FOE_ARMS.has(kind):
		var arm_ := Barang.foe_weapon(kind)
		shape.set_meta("trim", arm_.get_meta("trim"))
		_on_bone(shape, "handslot.r", arm_, Vector3.ZERO)


# Jurus andalan tiap makhluk, k = 0..1: ancang-ancang lalu hantaman. Dipakai saat musuh mau memukul dan di pratinjau koleksi.
func attack_critter(root: Node3D, k: float) -> void:
	if not root.has_meta("crit"):
		return
	var c: Dictionary = root.get_meta("crit")
	var kind: String = c.kind
	var body_: Node3D = c.body
	var parts: Dictionary = c.parts
	var up := smoothstep(0.0, 0.6, k)  # ancang-ancang
	var hit := smoothstep(0.6, 0.72, k) * (1.0 - smoothstep(0.85, 1.0, k))  # hantaman
	var wind := up * (1.0 - smoothstep(0.6, 0.72, k))
	match kind:
		"golem", "root":  # hentakan dua tangan dari atas kepala
			for side in ["arm_l", "arm_r"]:
				if parts.has(side):
					parts[side].rotation.x = -2.7 * wind - 0.9 * hit
					parts[side].rotation.z = (0.25 if side == "arm_l" else -0.25) * wind
			body_.rotation.x = -0.22 * wind + 0.5 * hit
			body_.position.y = c.base_y + 0.18 * wind - 0.14 * hit
		"cactus":  # mengembang lalu berputar menyemburkan duri
			var puff := 1.0 + 0.18 * wind + 0.08 * hit
			body_.scale = c.base_scale * Vector3(puff, 1.0 - 0.1 * wind, puff)
			body_.rotation.y = sin(k * 60.0) * 0.12 * hit
		"snow":  # melempar bola salju
			if parts.has("arm_r"):
				parts["arm_r"].rotation.x = -2.6 * wind + 0.9 * hit
			body_.rotation.x = -0.18 * wind + 0.35 * hit
		"ape":  # ayunan pentungan
			if parts.has("arm_r"):
				parts["arm_r"].rotation.x = -1.9 * wind + 1.0 * hit
				parts["arm_r"].rotation.z = 0.5 * wind
			body_.rotation.y = 0.45 * wind - 0.55 * hit
			body_.rotation.x = 0.3 * hit
		"bat":  # menukik dan menggigit
			body_.position.y = c.base_y + 0.55 * wind - 0.75 * hit
			body_.position.z = -0.3 * wind + 0.9 * hit
			body_.rotation.x = -0.35 * wind + 0.7 * hit
		"bee":  # menekuk badan lalu menusuk dengan sengat
			body_.rotation.x = 1.1 * wind + 0.4 * hit
			body_.position.z = -0.3 * wind + 0.9 * hit
	if kind not in ["cactus"]:
		body_.rotation.y = body_.rotation.y if kind == "ape" else 0.0
	if kind not in ["bat", "bee"]:
		body_.position.z = 0.0


# Bayangan matahari menggambar ulang tiap bagian model; 20 musuh = separuh beban. Hanya preset Tinggi.
func _shade(node: Node) -> void:
	if not foe_shadow:
		for part in node.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Ciri tambahan bos tiap peta: tanduk, mahkota duri, atau batu yang melayang berputar.
func _crown(root: Node3D, theme: int) -> void:
	var color := Color.from_hsv(fmod(theme * 0.137, 1.0), 0.75, 1.0)
	var ring := Node3D.new()
	ring.position.y = 4.5
	root.add_child(ring)
	var kind := theme % 3
	var count: int = [2, 7, 4][kind]
	for i in count:
		var shape: PrimitiveMesh
		if kind == 2:
			var rock := SphereMesh.new()
			rock.radius = 0.34
			rock.height = 0.68
			rock.radial_segments = 5
			rock.rings = 2
			shape = rock
		else:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.2 if kind == 0 else 0.13
			cone.height = 1.0 if kind == 0 else 0.55
			cone.radial_segments = 6
			shape = cone
		var part := _mesh(shape, color)
		var turn := TAU * i / count
		var radius: float = [0.55, 0.6, 1.5][kind]
		part.position = Vector3(cos(turn) * radius, 0.0, sin(turn) * radius if kind > 0 else 0.0)
		if kind == 0:
			part.rotation.z = -0.6 if i == 0 else 0.6
		ring.add_child(part)
	if kind == 2:
		ring.position.y = 2.2
		ring.create_tween().set_loops().tween_property(ring, "rotation:y", TAU, 4.0).from(0.0)


func _make_foe(f: Dictionary) -> Node3D:
	var look: Array = BOSSES[f.theme] if f.kind == "bos" else FOE_MODELS[f.kind]
	var root: Node3D
	if look[0] == "":
		root = Node3D.new()
		root.add_child(_make_critter(look[2], look[1]))
	else:
		root = Node3D.new()
		var shape := model(look[0], look[1])
		tint(shape, look[0])
		if look[2] == "skel":
			arm_foe(shape, f.kind)
			root.set_meta("trim", shape.get_meta("trim", []))
		root.add_child(shape)
		var a := _animator(shape)
		root.set_meta("anim", a)
		if look[2] == "skel":
			a.play("Spawn_Ground_Skeletons", 0.0, a.get_animation("Spawn_Ground_Skeletons").length / 1.2)
		else:  # karakter lama tidak punya animasi bangkit: tumbuh dari tanah
			a.play("idle")
			shape.scale = Vector3.ONE * 0.1
			shape.create_tween().tween_property(shape, "scale", Vector3.ONE * look[1] * (1.3 if f.get("elite", false) else 1.0), 1.0).set_trans(Tween.TRANS_BACK)
	if f.kind == "bos":
		_crown(root, f.theme)
	var alive: Array = []  # mata berkedip satu-satu: jangan digabung
	for child in root.get_children():
		if child.has_meta("crit"):
			alive = child.get_meta("crit").eyes
	_weld(root, alive)
	if f.get("elite", false):  # musuh elit: lebih besar, bercincin ungu-emas
		root.get_child(0).scale *= 1.3
		for band in [[1.0, Color("c084fc")], [1.25, Color("fde047")]]:
			var torus := TorusMesh.new()
			torus.inner_radius = band[0] - 0.12
			torus.outer_radius = band[0]
			var halo := _mesh(torus, band[1], 1.6)
			halo.position.y = 0.12
			root.add_child(halo)
	if f.has("shield"):  # pivot sendiri: menghadap arah perisai, bukan arah badan
		var guard := Node3D.new()
		guard.add_child(shield_shape())
		root.add_child(guard)
		root.set_meta("perisai", guard)
	if f.kind == "dukun":  # bola kabut dan cincin ungu: mudah dicari di kerumunan
		var orb := _ball(0.22, Color("4ade80"), 2.5)
		orb.position.y = 2.75
		var ring_ := TorusMesh.new()
		ring_.inner_radius = 0.75
		ring_.outer_radius = 0.9
		var halo := _mesh(ring_, Color("a855f7"), 1.6)
		halo.position.y = 0.1
		root.add_child(orb)
		root.add_child(halo)
	if f.has("curse"):
		var circle := TorusMesh.new()
		circle.inner_radius = 0.95
		circle.outer_radius = 1.1
		var mark := _mesh(circle, Color("e879f9"), 2.0)
		mark.position.y = 0.16
		root.add_child(mark)
	if f.has("raider"):  # garis oranye pendek yang menunjuk ke Api Unggun
		var line := _box_mesh(Vector3(0.14, 0.04, 1.6), Color("fb923c"), 1.8)
		line.position = Vector3(0, 0.14, 1.5)
		var pointer := Node3D.new()
		pointer.add_child(line)
		root.add_child(pointer)
		root.set_meta("sasar", pointer)
	var old_model: bool = look[0] != "" and look[2] != "skel"  # masih tumbuh dari tanah: skala akhirnya beda dengan sekarang
	root.set_meta("dasar", Vector3.ONE * look[1] * (1.3 if f.get("elite", false) else 1.0) if old_model else root.get_child(0).scale)
	root.add_child(blob(1.7 if f.kind == "bos" else 0.65))
	root.position = Vector3(f.pos.x, 0, f.pos.y)
	root.set_meta("rig", look[2])
	root.set_meta("state", "wake")
	if f.get("mini", false):
		_label(root, "BOS MINI", 4.6, Color("fb923c"), 44)
	var top := 2.6 if f.kind != "bos" else 5.0
	var bar := plate(top, Color("f87171") if f.kind != "bos" else Color("c084fc"), 1.3 if f.kind != "bos" else 3.0)
	root.add_child(bar)
	root.set_meta("bar", bar)
	var zone := CylinderMesh.new()  # daerah bahaya pukulan, muncul saat aba-aba
	zone.top_radius = 2.6 if f.kind == "bos" else 1.7
	zone.bottom_radius = zone.top_radius
	zone.height = 0.03
	var danger := _mesh(zone, Color(1.0, 0.15, 0.1, 0.28), 0.8)
	danger.position.y = 0.05
	danger.visible = false
	root.add_child(danger)
	root.set_meta("zone", danger)
	var warn := _label(root, "!", top + 0.5, Color("fde047"), 110)
	warn.visible = false
	root.set_meta("warn", warn)
	_shade(root)
	return root


static func shield_shape() -> Node3D:
	var root := Node3D.new()
	var disc := _cyl(0.72, 0.72, 0.14, Color("92400e"))
	disc.rotation.x = PI / 2
	disc.position = Vector3(0, 1.1, 0.8)
	root.add_child(disc)
	var boss_ := _ball(0.2, Color("fde047"), 0.8)
	boss_.position = Vector3(0, 1.1, 0.9)
	root.add_child(boss_)
	for side in [-1.0, 1.0]:
		var band := _cyl(0.05, 0.05, 1.3, Color("cbd5e1"))
		band.position = Vector3(side * 0.3, 1.1, 0.9)
		root.add_child(band)
	return root


var glide := 0.5  # seberapa cepat MUSUH menyusul posisinya; online lebih halus karena kabarnya jarang


func _pose_foe(f: Dictionary) -> void:
	var node: Node3D = foes[f.id]
	if node.has_meta("perisai"):
		var guard: Node3D = node.get_meta("perisai")
		if guard.visible and not f.get("shield", false):  # Tameng Rimba pecah: serpihan emas dan putih
			burst(f.pos, Color("fde047"), 18, 2.0)
			burst(f.pos, Color.WHITE, 10, 2.4)
			shatter(f.pos)
		guard.visible = f.get("shield", false)
		var face: Vector2 = f.get("face", Vector2.DOWN)
		guard.rotation.y = atan2(face.x, face.y) - node.rotation.y
	if node.has_meta("sasar"):
		var pointer: Node3D = node.get_meta("sasar")
		pointer.visible = f.get("raider", false)
		pointer.rotation.y = atan2(-f.pos.x, -f.pos.y) - node.rotation.y
	var bits := (1 if float(f.get("burn", 0.0)) > 0.0 else 0) | (2 if float(f.get("chill", 0.0)) > 0.0 else 0) | (4 if float(f.get("root", 0.0)) > 0.0 else 0) | (8 if float(f.get("steam", 0.0)) > 0.0 else 0)
	if bits != int(node.get_meta("unsur_bits", 0)):
		node.set_meta("unsur_bits", bits)
		if not node.has_meta("unsur"):
			var tag := Label3D.new()
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.no_depth_test = true
			tag.font_size = 68
			tag.outline_size = 22
			tag.outline_modulate = Color("0b1020")
			tag.pixel_size = 0.007
			tag.position.y = 2.9
			node.add_child(tag)
			node.set_meta("unsur", tag)
		var tag: Label3D = node.get_meta("unsur")
		tag.text = " ".join([[1, "BAKAR"], [2, "BEKU"], [4, "AKAR"], [8, "UAP"]].filter(func(x): return bits & x[0]).map(func(x): return x[1]))
		tag.modulate = Color("fb923c") if bits & 1 else (Color("a5f3fc") if bits & 2 else (Color("86efac") if bits & 4 else Color("fed7aa")))
	var target := Vector3(f.pos.x, 0, f.pos.y)
	node.position = node.position.lerp(target, glide)
	var to: Vector2 = pos2() - f.pos
	if f.wake <= 0.0:
		node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.y), 0.2)
	var state: String = "wake" if f.wake > 0.0 else ("stun" if f.stun > 0.0 else ("windup" if f.windup > 0.0 else ("run" if f.moving else "idle")))
	if f.get("rage", false) and not node.has_meta("rage"):  # bos mengamuk: membesar dan bertapak merah
		node.set_meta("rage", true)
		node.scale *= 1.1
		var glow := CylinderMesh.new()
		glow.top_radius = 2.2
		glow.bottom_radius = 2.2
		glow.height = 0.04
		var aura := _mesh(glow, Color(1.0, 0.1, 0.05, 0.4), 1.4)
		aura.position.y = 0.04
		node.add_child(aura)
	var open: bool = float(f.get("open", 0.0)) > 0.0
	if open and not node.has_meta("lemah"):  # lingkar emas: titik lemah
		var ring := TorusMesh.new()
		ring.inner_radius = 1.5
		ring.outer_radius = 1.9
		var halo := _mesh(ring, Color(1.0, 0.84, 0.2, 0.85), 2.0)
		halo.position.y = 0.2
		node.add_child(halo)
		node.set_meta("lemah", halo)
	if node.has_meta("lemah"):
		var halo: Node3D = node.get_meta("lemah")
		halo.visible = open
		halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() / 90.0))
	node.get_meta("warn").visible = state == "windup"
	node.get_meta("zone").visible = state == "windup" and not Data.FOES[f.kind].get("ranged", false)
	set_plate(node.get_meta("bar"), f.hp, f.max)
	# papan nyawa baru muncul sesudah terluka (elit selalu): 20 musuh utuh tidak lagi menambah ~60 draw call.
	# Nyawa bos sudah ada di bilah besar atas layar.
	node.get_meta("bar").visible = f.kind != "bos" and (f.hp < f.max or f.get("elite", false))
	for mat in node.get_meta("trim", []):  # aksen senjata menyala merah saat aba-aba
		mat.emission_energy_multiplier = 2.2 if state == "windup" else 0.35
	if not node.has_meta("anim"):  # rakitan: dianimasikan sendiri (napas, langkah, ayunan, kedip)
		animate_critter(node.get_child(0), Time.get_ticks_msec() / 1000.0, f.moving or state == "windup", f.id * 0.7)
		if state == "windup":  # aba-aba pukulan: jurus andalan
			var held: float = minf(node.get_meta("wind", 0.0) + get_process_delta_time() * 1.6, 1.0)
			node.set_meta("wind", held)
			attack_critter(node.get_child(0), held)
		else:
			node.set_meta("wind", 0.0)
		return
	var a: AnimationPlayer = node.get_meta("anim")
	var old: String = node.get_meta("state")
	if state == old or (state == "idle" and old == "windup"):  # biarkan pukulan selesai
		return
	node.set_meta("state", state)
	if state == "wake":
		return
	var names: Dictionary = SKEL if node.get_meta("rig") == "skel" else MINI
	var label: String = names[state]
	var speed := 1.0
	if state == "windup":
		speed = a.get_animation(label).length / (Game.WINDUP + 0.15)
	elif state == "stun":
		speed = 1.6
	elif state == "run" and f.kind == "kroco":
		label = "Walking_D_Skeletons"
	a.play(label, 0.12, speed)


static func flash(node: Node3D, color: Color) -> void:
	var glow := _paint(Color(color, 0.75), 1.5)
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	for part in parts:
		if not part.has_meta("asli"):
			part.set_meta("asli", [part.material_overlay])
		part.material_overlay = glow
	var tw := node.create_tween()
	tw.tween_interval(0.09)
	tw.tween_callback(func():
		for part in parts:
			if is_instance_valid(part) and part.has_meta("asli"):
				part.material_overlay = part.get_meta("asli")[0]
				part.remove_meta("asli"))


func foe_hit(id: int) -> void:
	if not foes.has(id):
		return
	var shape: Node3D = foes[id].get_child(0)
	var size: Vector3 = foes[id].get_meta("dasar")  # bukan skala sekarang: bisa sedang gepeng
	if shape.has_meta("pukul"):
		shape.get_meta("pukul").kill()
	flash(shape, Color.WHITE)
	burst(Vector2(foes[id].position.x, foes[id].position.z), Color("f8fafc"), 12)
	var tw := shape.create_tween()
	shape.set_meta("pukul", tw)
	tw.tween_property(shape, "scale", size * Vector3(1.3, 0.75, 1.3), 0.06)
	tw.tween_property(shape, "scale", size, 0.12).set_trans(Tween.TRANS_BACK)
	shake = maxf(shake, 0.18)


# Gabungkan mesh yang bergerak bersama (satu sendi, atau satu kerangka) supaya digambar sekali.
# Hanya mesh bertulang dan bentuk buatan kode ("@..."): bagian karakter lama dianimasikan per node.
static var weld_on := true  # alat/ukur.gd mematikannya untuk membandingkan
static var _welded := {}  # isi mesh -> ArrayMesh, dipakai bersama semua musuh sejenis
static var _flat_paint: StandardMaterial3D


static func _weld(node: Node, keep: Array) -> void:
	if not weld_on:
		return
	var groups := {}
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi and mi.mesh and mi.visible and mi.get_child_count() == 0 and not mi in keep and (mi.skin or str(mi.name).begins_with("@")):
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(i)
				var plain := mat as StandardMaterial3D
				var flat := plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not plain.emission_enabled and plain.albedo_texture == null
				var key := [mi.skin, mi.material_overlay, mi.cast_shadow, null if flat else mat]
				if not groups.has(key):
					groups[key] = []
				groups[key].append([mi, i, plain.albedo_color if flat else Color.WHITE])
		else:
			_weld(child, keep)
	var used := {}
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			continue
		var id := [key[3].get_instance_id() if key[3] else 0]
		for part in list:
			id.append([part[0].transform, part[0].mesh.get_aabb(), part[2]])
		var mesh: ArrayMesh = _welded.get(id.hash())
		if not mesh:
			mesh = _join(list)
			if key[3]:
				mesh.surface_set_material(0, key[3])
			else:
				if not _flat_paint:
					_flat_paint = StandardMaterial3D.new()
					_flat_paint.vertex_color_use_as_albedo = true
					_flat_paint.vertex_color_is_srgb = true
				mesh.surface_set_material(0, _flat_paint)
			_welded[id.hash()] = mesh
		var one := MeshInstance3D.new()
		one.name = "gabung"
		one.mesh = mesh
		one.material_overlay = key[1]
		one.cast_shadow = key[2]
		node.add_child(one)
		if key[0]:
			one.skin = key[0]
			one.skeleton = list[0][0].skeleton
		for part in list:
			used[part[0]] = used.get(part[0], 0) + 1
	for mi in used:
		if used[mi] == mi.mesh.get_surface_count():
			node.remove_child(mi)
			mi.free()


static func _join(list: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for part in list:
		var mi: MeshInstance3D = part[0]
		var from: Array = mi.mesh.surface_get_arrays(part[1])
		var move := mi.transform
		var turn := move.basis.inverse().transposed()
		var base := verts.size()
		for v in from[Mesh.ARRAY_VERTEX]:
			verts.append(move * v)
			colors.append(part[2])
		for n in from[Mesh.ARRAY_NORMAL]:
			normals.append((turn * n).normalized())
		var uv = from[Mesh.ARRAY_TEX_UV]
		if uv == null:
			uv = PackedVector2Array()
			uv.resize(verts.size() - base)
		uvs.append_array(uv)
		if mi.skin:
			bones.append_array(from[Mesh.ARRAY_BONES])
			weights.append_array(from[Mesh.ARRAY_WEIGHTS])
		var order = from[Mesh.ARRAY_INDEX]
		if order == null:
			order = PackedInt32Array(range(verts.size() - base))
		var flip := move.basis.determinant() < 0.0
		for i in range(0, order.size(), 3):
			index.append(base + order[i])
			index.append(base + order[i + (2 if flip else 1)])
			index.append(base + order[i + (1 if flip else 2)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var flags := 0
	if not bones.is_empty():
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		if bones.size() == verts.size() * 8:
			flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh


# Jejak tebasan: seperempat cincin tipis menghadap sasaran, memudar cepat.
func _slash(at: Vector2) -> void:
	if not trail:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 13:
			var a := -1.0 + i / 6.0
			var wide := 0.55 * sin(PI * i / 12.0) + 0.05
			for r in [1.9, 1.9 - wide]:
				tool.add_vertex(Vector3(sin(a) * r, 0.0, cos(a) * r))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		trail = MeshInstance3D.new()
		trail.mesh = tool.commit()
		trail.material_override = mat
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trail)
	var d := at - pos2()
	var mat: StandardMaterial3D = trail.material_override
	mat.albedo_color = Color(trail_color.lerp(Color("fde047"), 0.6), 1.0) if heavy_swing else Color(trail_color, 0.85)
	trail.scale = Vector3.ONE * (1.45 if heavy_swing else 1.0)
	trail.position = player.position + Vector3(0, 1.0, 0)
	trail.visible = true
	var tw := trail.create_tween().set_parallel()
	var turn := atan2(d.x, d.y)
	tw.tween_property(trail, "rotation:y", turn + 0.7, 0.14).from(turn - 0.7)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	tw.chain().tween_callback(func(): trail.visible = false)


# Cincin retak yang melebar lalu hilang.
func shatter(at: Vector2) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = 0.55
	shape.outer_radius = 0.75
	var ring := _mesh(shape, Color("fff7cc"), 2.5)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(at.x, 1.2, at.y)
	ring.rotation.x = PI / 2
	add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE * 3.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)


# Dukun Kabut menyembuhkan: garis hijau-ungu dari dukun ke sasarannya.
func beam(from: Vector2, to: Vector2) -> void:
	var d := to - from
	var holder := Node3D.new()
	holder.position = Vector3((from.x + to.x) / 2, 1.4, (from.y + to.y) / 2)
	holder.rotation.y = atan2(d.x, d.y)
	for part in [[0.34, Color(0.45, 0.1, 0.75, 0.55)], [0.17, Color("22ff88")], [0.06, Color.WHITE]]:
		var line := _box_mesh(Vector3(part[0], part[0], d.length()), part[1], 2.0)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(line)
	add_child(holder)
	var tw := holder.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(holder, "scale", Vector3(0.05, 0.05, 1.0), 0.25)
	tw.tween_callback(holder.queue_free)
	burst(to, Color("4ade80"), 14, 1.4)


# Anak panah Menara Panah: delapan batang dipakai bergiliran.
func arrow(from: Vector2, to: Vector2) -> void:
	if arrows.size() < 8:
		var box := BoxMesh.new()
		box.size = Vector3(0.1, 0.1, 0.9)
		var made := _mesh(box, Color("fde68a"), 1.5)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
		arrows.append(made)
	arrow_next = (arrow_next + 1) % arrows.size()
	var node: MeshInstance3D = arrows[arrow_next]
	node.visible = true
	node.position = Vector3(from.x, 2.6, from.y)
	var d := to - from
	node.rotation.y = atan2(d.x, d.y)
	var tw := node.create_tween()
	tw.tween_property(node, "position", Vector3(to.x, 1.0, to.y), 0.18)
	tw.tween_callback(func(): node.visible = false)


func _make_barrel(p: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(p.pos.x, 0, p.pos.y)
	if p.kind == "kutuk" or Data.FIRE_SUPPLY.has(p.kind):
		var chest := model("old/pirate/chest", 1.7)
		root.add_child(chest)
		var text: String = {"kutuk": "PETI TERKUTUK", "peti_kayu": "PETI KAYU", "peti_bara": "BARA KAYA"}[p.kind]
		var color := Color("e879f9") if p.kind == "kutuk" else Color("86efac")
		_label(root, text, 2.0, color, 34)
		var torus := TorusMesh.new()
		torus.inner_radius = 1.35
		torus.outer_radius = 1.5
		var halo := _mesh(torus, color, 1.8)
		halo.position.y = 0.1
		root.add_child(halo)
	elif p.kind == "tong":
		var barrel := _cyl(0.5, 0.5, 1.2, Color("dc2626"))
		barrel.position.y = 0.6
		root.add_child(barrel)
		for y in [0.35, 0.85]:
			var band := _cyl(0.54, 0.54, 0.12, Color("fde047"))
			band.position.y = y
			root.add_child(band)
	else:
		var stem := _cyl(0.16, 0.22, 0.5, Color("fef3c7"))
		stem.position.y = 0.25
		root.add_child(stem)
		var cap := _cyl(0.05, 0.55, 0.45, Color("f472b6"), 0.8)
		cap.position.y = 0.7
		root.add_child(cap)
	_weld(root, [])
	root.add_child(blob(0.7))
	return root


# Cincin jangkauan dan papan biaya tapak terdekat; pad kosong = sembunyi.
func show_pad(pad: Dictionary, text := "", enough := false) -> void:
	if pad.is_empty():
		if pad_ring:
			pad_ring.visible = false
			pad_board.visible = false
		return
	if not pad_ring:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.985
		torus.outer_radius = 1.0
		pad_ring = _mesh(torus, Color(1.0, 0.9, 0.5, 0.7), 1.2)
		pad_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pad_ring)
		pad_board = _label(self, "", 4.6, Color.WHITE, 40)
	# menara menembak sejauh 11; duri dan lentera berpusat di api
	var reach: float = {"menara": 11.0, "pagar": 6.5, "lentera": 3.0}[pad.type]
	var centre: Vector2 = pad.pos if pad.type == "menara" else Vector2.ZERO
	pad_ring.visible = true
	pad_ring.position = Vector3(centre.x, 0.2, centre.y)
	pad_ring.scale = Vector3(reach, 1.0, reach)
	pad_board.visible = true
	pad_board.position = Vector3(pad.pos.x, 0.7, pad.pos.y + 2.2)  # di depan tapak, tidak tertutup bilah atas
	pad_board.text = text
	pad_board.modulate = Color("4ade80") if enough else Color("fb923c")


# Api unggun, tapak pertahanan, pilar arena, dan aura Demam Rimba.
func _sync_modes(s: Dictionary) -> void:
	trail_color = Color("fde047") if s.get("golden", 0.0) > 0.0 or s.get("fever", 0.0) > 0.0 else Color("e2e8f0")
	if s.get("fever", 0.0) > 0.0 and not fever_ring:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.15
		fever_ring = _mesh(torus, Color("fde047"), 2.0)
		add_child(fever_ring)
	if fever_ring:
		fever_ring.visible = s.get("fever", 0.0) > 0.0
		fever_ring.position = player.position + Vector3(0, 0.15, 0)
		fever_ring.scale = Vector3.ONE * (1.0 + 0.1 * sin(Time.get_ticks_msec() * 0.012))
	for p in s.get("props", []):
		if p.fuse >= 0.0:
			barrels[p.id].scale = Vector3.ONE * (1.15 + 0.15 * sin(Time.get_ticks_msec() * 0.05))
	if arena_node and not s.has("rush"):
		arena_node.queue_free()
		arena_node = null
	elif not arena_node and s.has("rush"):
		arena_node = Node3D.new()
		for i in 8:
			var at: Vector2 = Vector2.from_angle(TAU * i / 8.0) * (s.half.x + 0.5)
			var post := _cyl(0.35, 0.55, 5.0, Color("57534e"))
			post.position = Vector3(at.x, 2.5, at.y)
			arena_node.add_child(post)
			var cloth := BoxMesh.new()
			cloth.size = Vector3(1.0, 1.4, 0.1)
			var flag := _mesh(cloth, Color("b91c1c"))
			flag.position = Vector3(at.x, 4.2, at.y)
			flag.rotation.y = -TAU * i / 8.0
			arena_node.add_child(flag)
		_weld(arena_node, [])
		add_child(arena_node)
	if not s.has("fire"):
		show_pad({})
	if fire_node and not s.has("fire"):
		fire_node.queue_free()
		fire_node = null
	if not s.has("fire"):
		return
	var levels: Array = s.fire.pads.map(func(p): return p.lv)
	if not fire_node or fire_node.get_meta("levels") != levels:
		if fire_node:
			fire_node.free()
		fire_node = _make_fire(s.fire.pads)
		fire_node.set_meta("levels", levels)
		add_child(fire_node)
	var flame: MeshInstance3D = fire_node.get_meta("fire")
	flame.scale = Vector3.ONE * (0.6 + s.fire.hp / 100.0 * 1.1) * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.02))


func _make_fire(pads: Array) -> Node3D:
	var root := Node3D.new()
	var camp := _make_camp({"pos": Vector2.ZERO})
	for child in camp.get_children():
		if child is Label3D:
			child.visible = false
	root.add_child(camp)
	root.set_meta("fire", camp.get_meta("fire"))
	for pad in pads:
		var spot := Node3D.new()
		spot.position = Vector3(pad.pos.x, 0, pad.pos.y)
		root.add_child(spot)
		var base := _cyl(1.2, 1.3, 0.1, Color("a8a29e") if pad.lv == 0 else Color("78716c"))
		base.position.y = 0.05
		spot.add_child(base)
		var lv: int = pad.lv
		if lv > 0 and pad.type == "menara":
			var tower := _cyl(0.35, 0.6, 1.4 + 0.5 * lv, Color("92400e"))
			tower.position.y = (1.4 + 0.5 * lv) / 2.0
			spot.add_child(tower)
			var roof := _cyl(0.0, 0.85, 0.7, Color("b91c1c"))
			roof.position.y = 1.7 + 0.5 * lv
			spot.add_child(roof)
		elif lv > 0 and pad.type == "lentera":
			var post := _cyl(0.12, 0.18, 1.6, Color("57534e"))
			post.position.y = 0.8
			spot.add_child(post)
			var glow := _ball(0.25 + 0.1 * lv, Color("fde68a"), 2.4)
			glow.position.y = 1.9
			spot.add_child(glow)
		var sign_ := _label(spot, "%s%s" % [Data.FIRE_BUILD[pad.type][0], " Lv %d" % lv if lv else ""], 3.6 if pad.type == "menara" else 2.6, Color("fde68a"), 34)
		sign_.no_depth_test = false
		if lv > 0 and pad.type == "pagar":  # pagar duri melingkari api
			var spikes := MultiMeshInstance3D.new()
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.18
			cone.height = 0.5 + 0.2 * lv
			cone.radial_segments = 6
			cone.material = _paint(Color("65a30d"))
			many.mesh = cone
			many.instance_count = 48
			for i in 48:
				var at := Vector2.from_angle(TAU * i / 48.0) * 6.3
				many.set_instance_transform(i, Transform3D(Basis(), Vector3(at.x, cone.height / 2.0, at.y)))
			spikes.multimesh = many
			spikes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(spikes)
		_weld(spot, [])
	return root


# Musuh kalah: node dipisah dari daftar supaya animasi matinya selesai.
func kill(id: int, at: Vector2, points: int, combo: int, boss: bool) -> void:
	burst(at, Color("e2e8f0"), 60 if boss else 24)
	ring(at, 6.0 if boss else 2.0, Color("c084fc") if boss else Color("f8fafc"))
	shake = 0.9 if boss else 0.3
	if points > 0:
		popup_text(at, "+%d%s" % [points, "  x%d" % combo if combo > 1 else ""], Color("fca5a5"))
	if not foes.has(id):
		return
	var node: Node3D = foes[id]
	foes.erase(id)
	node.get_meta("bar").visible = false
	node.get_meta("warn").visible = false
	node.get_meta("zone").visible = false
	if not node.has_meta("anim"):
		node.queue_free()
		return
	var names: Dictionary = SKEL if node.get_meta("rig") == "skel" else MINI
	node.get_meta("anim").play(names.die, 0.05, 1.5)
	get_tree().create_timer(1.6).timeout.connect(node.queue_free)


func _make_tree(t: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(t.pos.x, 0, t.pos.y)
	var size: float = (2.2 + t.size * 0.55) * (1.55 if t.has("old") else 1.0)
	root.set_meta("radius", Game.solid_radius(t))
	var shape := model("tree_detailed_fall" if t.rare else TREE_MODELS[theme_id][t.kind], size)
	root.add_child(shape)
	root.add_child(blob(0.45 * size))
	if t.has("old"):
		_label(root, "POHON KUNO", size * 1.6 + 0.6, Color("86efac"), 36)
	if t.rare:
		_label(root, "★ x3", size * 1.6 + 0.6, Color("ffd166"), 30).no_depth_test = false
	if t.has("until"):
		gild(shape, true)
		_label(root, "POHON EMAS", size * 1.6 + 1.3, Color("fde047"), 36)
	var bar := plate(1.7, Color("fb923c"), 1.2)
	root.add_child(bar)
	root.set_meta("bar", bar)
	shape.scale = Vector3.ONE * 0.1
	shape.create_tween().tween_property(shape, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK)
	return root


func _make_ore(o: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(o.pos.x, 0, o.pos.y)
	root.set_meta("radius", Game.solid_radius(o))
	var color := Color(Data.ORES[o.type].color)
	if o.type == "peti":
		root.add_child(model("old/pirate/chest", 2.4))
		_label(root, "PETI", 1.9, Color("facc15"), 32)
	else:
		var rock := model("old/chars/rock-a" if o.type != "batu_bara" else "old/chars/rock-b", 1.0)
		var box := AABB()
		var first := true
		for part in rock.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _paint(color, 0.0 if o.type == "batu_bara" else 0.6)
			box = part.get_aabb() if first else box.merge(part.get_aabb())
			first = false
		rock.scale = Vector3.ONE * (1.6 / maxf(maxf(box.size.x, box.size.z), 0.1))  # samakan lebar
		root.add_child(rock)
		if o.has("until"):
			_label(root, "KRISTAL METEOR", 3.0, Color("a5f3fc"), 36)
			var beam := CylinderMesh.new()
			beam.top_radius = 0.15
			beam.bottom_radius = 0.6
			beam.height = 9.0
			var light := _mesh(beam, Color(0.5, 0.95, 1.0, 0.3), 2.0)
			light.position.y = 4.5
			root.add_child(light)
		var tag := _label(root, {"emas": "EMAS", "batu_bara": "BATU BARA", "kristal": "KRISTAL", "retak": "PINTU RETAK"}[o.type], 2.0, color.lightened(0.6 if o.type == "batu_bara" else 0.0), 28)
		tag.no_depth_test = false
		root.set_meta("tag", tag)
	var bar := plate(1.4, Color("facc15"), 1.2)
	root.add_child(bar)
	root.set_meta("bar", bar)
	return root


func hit_solid(id: int, color: Color) -> void:
	var node: Node3D = trees.get(id, ores.get(id))
	if not node:
		return
	burst(Vector2(node.position.x, node.position.z), color, 14)
	var tw := node.create_tween()
	for angle in [0.12, -0.08, 0.04, 0.0]:
		tw.tween_property(node, "rotation:z", angle, 0.05)


# Pohon roboh: node lama dipisah dari daftar supaya animasinya selesai.
func topple(id: int, points: int, combo: int, wood: int) -> void:
	if not trees.has(id):
		return
	var t: Node3D = trees[id]
	trees.erase(id)
	var at := Vector2(t.position.x, t.position.z)
	var away := at - pos2()
	var axis := Vector3(away.y, 0, -away.x).normalized()
	var tw := t.create_tween()
	tw.tween_method(func(a: float): t.basis = Basis(axis, a), 0.0, PI / 2, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		burst(at + away.normalized() * 2.0, Color("4ade80"), 30, 0.4)
		shake = maxf(shake, 0.25))
	tw.tween_interval(0.25)
	tw.tween_callback(t.queue_free)
	burst(at, Color("b7793f"), 22)
	popup_text(at, "+%d%s  +%d kayu" % [points, "  x%d" % combo if combo > 1 else "", wood], Color("ffd166"))
	var stump := model("stump_round", 2.0)
	stump.position = Vector3(at.x, 0, at.y)
	add_child(stump)
	get_tree().create_timer(4.0).timeout.connect(stump.queue_free)


# Angka damage: kecil, di samping sasaran, cepat hilang.
func damage_text(at: Vector2, text: String, color: Color) -> void:
	popup_text(at + Vector2(randf_range(-0.7, 0.7), 0.0), text, color, 1.4, 44)


func popup_text(at: Vector2, text: String, color: Color, y := 2.5, size := 40) -> void:
	var holder := take("teks")
	if holder:
		var l: Label3D = holder.get_child(0)
		l.text = text
		l.font_size = size
		l.modulate = color
	else:
		holder = Node3D.new()
		add_child(holder)
		_label(holder, text, 0, color, size)
	holder.position = Vector3(at.x, y, at.y)
	var tw := holder.create_tween()
	tw.tween_property(holder, "position:y", y + 2.0, 0.9)
	tw.tween_callback(give.bind("teks", holder))


func _make_item(item: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(item.pos.x, 0, item.pos.y)
	var look: Array = Data.ITEMS[item.type]
	var gem: Node3D
	var title: String = look[1]
	if item.type == "kapak":
		title = Meta.gold_name_of(hero, arm)
	if item.type == "kapak" and not Data.CHARS[hero].has("power"):
		var weapon: Node3D = load("res://assets/%s" % Data.WEAPONS[Meta.usable(hero, arm)].model).instantiate()
		gild(weapon, true)
		gem = Barang.fit(weapon, 1.3)
	else:
		gem = Barang.make(item.type)
		gem.scale = Vector3.ONE * 1.1
	gem.position.y = 0.9
	root.add_child(gem)
	var mark := CylinderMesh.new()  # alas bercahaya supaya terlihat dari jauh
	mark.top_radius = 0.65
	mark.bottom_radius = 0.65
	mark.height = 0.02
	var glow := _mesh(mark, Color(look[0], 0.35), 0.8)
	glow.position.y = 0.04
	root.add_child(glow)
	_label(root, title, 1.9, look[0].lightened(0.3), 34)
	return root


func _make_coin(_c: Dictionary) -> Node3D:
	return Barang.coin(0.65)


func _make_trader(t: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(t.pos.x, 0, t.pos.y)
	var man := model("old/chars/char-employee", 3.0)
	root.add_child(man)
	_animator(man).play("idle")
	var cart := model("old/market/shopping-cart", 3.0)
	cart.position = Vector3(1.4, 0, 0)
	root.add_child(cart)
	_label(root, "PEDAGANG\ndiskon 50%", 3.2, Color("fde047"), 40)
	return root


# Api unggun: tumpukan batu, kayu, dan api menyala. Padam (redup) sesudah dipakai.
func _make_camp(c: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(c.pos.x, 0, c.pos.y)
	for i in 7:
		var stone := SphereMesh.new()
		stone.radius = 0.34
		stone.height = 0.5
		var rock := _mesh(stone, Color("6b7280"))
		var angle := TAU * i / 7.0
		rock.position = Vector3(cos(angle) * 1.05, 0.2, sin(angle) * 1.05)
		root.add_child(rock)
	for i in 3:
		var log_ := CylinderMesh.new()
		log_.top_radius = 0.12
		log_.bottom_radius = 0.12
		log_.height = 1.3
		var wood := _mesh(log_, Color("78350f"))
		wood.position.y = 0.25
		wood.rotation = Vector3(PI / 2, TAU * i / 3.0, 0)
		root.add_child(wood)
	var flame := CylinderMesh.new()
	flame.top_radius = 0.0
	flame.bottom_radius = 0.55
	flame.height = 1.5
	var fire := _mesh(flame, Color("fb923c"), 2.6)
	fire.position.y = 0.95
	root.add_child(fire)
	root.set_meta("fire", fire)
	_label(root, "API UNGGUN", 2.6, Color("fdba74"), 36).no_depth_test = false
	return root


func _make_npc(n: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(n.pos.x, 0, n.pos.y)
	var man := model("old/chars/char-employee", 3.0)
	man.rotation.y = PI
	root.add_child(man)
	_animator(man).play("idle")
	root.add_child(blob(0.6))
	var tag := _label(root, "PENDUDUK\n!", 3.4, Color("fde047"), 40)
	tag.no_depth_test = false
	root.set_meta("tag", tag)
	return root


# Daerah merah jurus bos: garis terjang, lingkaran meteor, atau cincin gelombang.
func _sync_casts(list: Array) -> void:
	var keep := {}
	for f in list:
		var cast: Dictionary = f.get("cast", {})
		if cast.is_empty():
			continue
		keep[f.id] = true
		if casts.has(f.id) and casts[f.id].get_meta("from") != cast.from:  # serudukan kedua: tanda baru
			casts[f.id].queue_free()
			casts.erase(f.id)
		if not casts.has(f.id):
			casts[f.id] = _make_cast(cast)
			casts[f.id].set_meta("from", cast.from)
			add_child(casts[f.id])
		if cast.type == "gelombang":
			var ring_node: Node3D = casts[f.id].get_node("cincin")
			var r: float = maxf(cast.radius, 1.2 + absf(sin(Time.get_ticks_msec() * 0.01)) * 0.4)
			ring_node.scale = Vector3(r, 1.0, r)
	for id in casts.keys():
		if not keep.has(id):
			casts[id].queue_free()
			casts.erase(id)


func _make_cast(cast: Dictionary) -> Node3D:
	var root := Node3D.new()
	var red := Color(1.0, 0.12, 0.08, 0.34)
	match cast.type:
		"terjang":
			var from := Vector3(cast.from.x, 0.07, cast.from.y)
			var to := Vector3(cast.to.x, 0.07, cast.to.y)
			var box := BoxMesh.new()
			box.size = Vector3(3.0, 0.03, maxf(from.distance_to(to), 0.5))
			var lane := _mesh(box, red, 0.9)
			lane.position = (from + to) * 0.5
			lane.rotation.y = atan2(to.x - from.x, to.z - from.z)
			root.add_child(lane)
		"meteor", "duri":
			for spot in cast.spots:
				var disc := CylinderMesh.new()
				disc.top_radius = Game.THORN_R if cast.type == "duri" else Game.METEOR_R
				disc.bottom_radius = disc.top_radius
				disc.height = 0.03
				var mark := _mesh(disc, red, 0.9)
				mark.position = Vector3(spot.x, 0.07, spot.y)
				root.add_child(mark)
		"gelombang":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.9
			torus.outer_radius = 1.0
			var band := _mesh(torus, Color(1.0, 0.15, 0.1, 0.75), 1.4)
			band.name = "cincin"
			band.position = Vector3(cast.from.x, 0.25, cast.from.y)
			root.add_child(band)
	return root


# Jurus mendarat: ledakan di tiap titiknya.
# ---------- Kurir Burung dan pet pendamping ----------

func _critter_part(parent: Node3D, node: MeshInstance3D, at: Vector3, size := Vector3.ONE) -> void:
	node.position = at
	node.scale = size
	parent.add_child(node)


func _make_bird(o: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(o.pos.x, 0, o.pos.y)
	var bird := Node3D.new()
	bird.position.y = 1.6
	root.add_child(bird)
	_critter_part(bird, _ball(0.45, Color("f8fafc")), Vector3.ZERO, Vector3(1, 0.85, 1.3))
	_critter_part(bird, _ball(0.28, Color("f8fafc")), Vector3(0, 0.35, 0.5))
	_critter_part(bird, _ball(0.12, Color("f59e0b")), Vector3(0, 0.3, 0.85), Vector3(1, 0.7, 1.6))
	for side in [-1.0, 1.0]:
		var wing := _ball(0.4, Color("93c5fd"))
		_critter_part(bird, wing, Vector3(side * 0.6, 0.1, 0), Vector3(1.6, 0.18, 0.7))
		var flap := wing.create_tween().set_loops()
		flap.tween_property(wing, "rotation:z", side * 0.7, 0.25)
		flap.tween_property(wing, "rotation:z", -side * 0.2, 0.25)
	_critter_part(bird, _ball(0.3, Color("a16207")), Vector3(0, -0.55, 0))  # kantong kurir
	_label(root, "KURIR\nsetor di sini", 3.0, Color("bae6fd"), 46)
	var zone := CylinderMesh.new()
	zone.top_radius = 1.8
	zone.bottom_radius = 1.8
	zone.height = 0.03
	_critter_part(root, _mesh(zone, Color(0.55, 0.8, 1.0, 0.3), 0.6), Vector3(0, 0.05, 0))
	return root


func _make_pet(kind: String) -> Node3D:
	var root := Node3D.new()
	var fur := Color({"tupai": "d97706", "serigala": "64748b", "burung": "92400e"}[kind])
	var up := 1.5 if kind == "burung" else 0.35
	var body_ := Node3D.new()
	body_.position.y = up
	root.add_child(body_)
	_critter_part(body_, _ball(0.3, fur), Vector3.ZERO, Vector3(1, 1, 1.35 if kind != "burung" else 1.0))
	_critter_part(body_, _ball(0.22, fur.lightened(0.15)), Vector3(0, 0.28, 0.32))
	for side in [-1.0, 1.0]:
		_critter_part(body_, _ball(0.05, Color("0f172a")), Vector3(side * 0.09, 0.32, 0.52))
		_critter_part(body_, _ball(0.09, fur.darkened(0.2)), Vector3(side * 0.13, 0.5, 0.28), Vector3(0.8, 1.6, 0.8))
		if kind == "burung":
			_critter_part(body_, _ball(0.2, fur.darkened(0.25)), Vector3(side * 0.36, 0, 0), Vector3(1.5, 0.2, 0.9))
		else:
			for z in [-0.2, 0.22]:
				_critter_part(body_, _ball(0.08, fur.darkened(0.35)), Vector3(side * 0.17, -0.27, z))
	if kind == "tupai":
		_critter_part(body_, _ball(0.24, fur.darkened(0.1)), Vector3(0, 0.34, -0.45), Vector3(0.9, 1.8, 0.9))
	elif kind == "serigala":
		_critter_part(body_, _ball(0.1, fur.lightened(0.3)), Vector3(0, 0.22, 0.54), Vector3(1, 0.8, 1.6))
		_critter_part(body_, _ball(0.11, fur), Vector3(0, 0.15, -0.55), Vector3(0.9, 0.9, 2.2))
	return root


func _sync_pet(s: Dictionary) -> void:
	var want: String = s.get("pet", "")
	if want != pet_kind:
		if pet:
			pet.queue_free()
			pet = null
		pet_kind = want
		if want != "":
			pet = _make_pet(want)
			pet.position = player.position
			pet.add_child(blob(0.38))
			add_child(pet)
	if pet:
		var back := Vector3(sin(player.rotation.y), 0, cos(player.rotation.y))
		var to := player.position - back * 1.3 + back.cross(Vector3.UP) * 0.9
		to.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.18
		var step := to - pet.position
		pet.position = pet.position.lerp(to, 0.12)
		if Vector2(step.x, step.z).length() > 0.3:
			pet.rotation.y = atan2(step.x, step.z)
	var chests: Array = s.get("ores", []).filter(func(o): return o.type == "peti")
	var show: bool = want == "burung" and s.get("mode", "") == "jelajah" and not chests.is_empty()
	if not pointer:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.28
		cone.height = 0.8
		pointer = Node3D.new()
		var tip := _mesh(cone, Color("fde047"), 1.5)
		tip.rotation.x = PI / 2
		pointer.add_child(tip)
		add_child(pointer)
	pointer.visible = show
	if show:
		var at := pos2()
		chests.sort_custom(func(a, b): return at.distance_to(a.pos) < at.distance_to(b.pos))
		var dir: Vector2 = (chests[0].pos - at).normalized()
		pointer.position = player.position + Vector3(dir.x * 2.6, 0.7, dir.y * 2.6)
		pointer.rotation.y = atan2(dir.x, dir.y)


func impact(type: String, spots: Array) -> void:
	for spot: Vector2 in spots:
		burst(spot, Color("4ade80") if type == "duri" else Color("fb923c"), 30, 1.6 if type == "meteor" else 0.6)
		ring(spot, Game.THORN_R if type == "duri" else Game.METEOR_R, Color("ef4444"))
	shake = 0.8


func _make_shot(shot: Dictionary) -> Node3D:
	return Fx.shot(self, str(shot.get("kind", "")))


func _make_log(_entry: Dictionary) -> Node3D:
	var root := Node3D.new()
	var spin_node := Node3D.new()  # berputar pada porosnya
	spin_node.position.y = 0.6
	root.add_child(spin_node)
	var mesh := model("log_large", 3.0)
	mesh.position.y = -0.6
	mesh.rotation.y = PI / 2  # panjang batang melintang arah gelinding
	spin_node.add_child(mesh)
	return root


func _make_ghost(seat: Dictionary) -> Node3D:
	var root := Node3D.new()
	var body_ := build_hero(seat.char, seat.weapon)
	root.add_child(body_)
	root.position = Vector3(seat.x, 0, seat.y)
	var a := _animator(body_)
	a.play(RIGS[Data.CHARS[seat.char].rig].idle)
	root.set_meta("anim", a)
	_label(root, seat.name, 3.1, Color("7dd3fc"), 40)
	return root


# Pemain lain: hanya tampilan, tidak padat.
# Balon pesan di atas karakter, hilang sendiri.
func chat_bubble(node: Node3D, text: String) -> void:
	var old: Node = node.get_node_or_null("balon")
	if old:
		old.name = "balon_lama"
		old.queue_free()
	var label := Label3D.new()
	label.name = "balon"
	label.text = "  %s  " % text
	label.font_size = 64
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 24
	label.modulate = Color("fef9c3")
	label.outline_modulate = Color("1e293b")
	label.position.y = 2.9
	node.add_child(label)
	label.create_tween().tween_callback(label.queue_free).set_delay(2.5)


func sync_ghosts(list: Array) -> void:
	_match(ghosts, list, _make_ghost)
	for seat in list:
		var node: Node3D = ghosts[seat.id]
		var to := Vector3(seat.x, 0, seat.y)
		var moving := node.position.distance_to(to) > 0.15
		node.position = node.position.lerp(to, 0.2)
		node.rotation.y = lerp_angle(node.rotation.y, seat.r, 0.3)
		var look: Dictionary = RIGS[Data.CHARS[seat.char].rig]
		var a: AnimationPlayer = node.get_meta("anim")
		var down: bool = seat.hearts <= 0
		var want: String = look.die if down else (look.run if moving else look.idle)
		if a.current_animation != want and not (down and node.get_meta("down", false)):
			if not down:
				a.get_animation(want).loop_mode = Animation.LOOP_LINEAR
			a.play(want, 0.15)
		node.set_meta("down", down)


func _make_prop(o: Dictionary, type: String) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(o.pos.x, 0, o.pos.y)
	root.set_meta("radius", 1.0)
	var lamp: MeshInstance3D
	var top := 2.0
	match type:
		"urutan":  # kristal dua piramida melayang di atas tapak batu, berputar
			var gem := SphereMesh.new()
			gem.radius = 0.5
			gem.height = 1.7
			gem.radial_segments = 6
			gem.rings = 1
			lamp = _mesh(gem, Color(Puzzle.COLORS[o.v]), 0.5)
			lamp.position.y = 1.35
			var base := _cyl(0.7, 0.85, 0.35, Color("57534e"))
			base.position.y = 0.18
			root.add_child(base)
			top = 2.6
		"tuas":  # tiang dengan tuas yang bisa naik turun
			var post := CylinderMesh.new()
			post.top_radius = 0.18
			post.bottom_radius = 0.4
			post.height = 1.0
			var stand := _mesh(post, Color("57534e"))
			stand.position.y = 0.5
			root.add_child(stand)
			var handle := Node3D.new()
			handle.position.y = 1.0
			root.add_child(handle)
			var stick := _cyl(0.07, 0.07, 0.9, Color("d6d3d1"))
			stick.position.y = 0.45
			handle.add_child(stick)
			lamp = _ball(0.3, Color("f43f5e"), 0.6)
			lamp.position.y = 0.95
			handle.add_child(lamp)
			root.set_meta("handle", handle)
			top = 2.6
		"angka":  # papan batu berbingkai rune bercahaya
			var block := BoxMesh.new()
			block.size = Vector3(1.2, 1.2, 0.6)
			lamp = _mesh(block, Color("78716c"))
			lamp.position.y = 0.6
			var frame := BoxMesh.new()
			frame.size = Vector3(1.32, 1.32, 0.5)
			var rune := _mesh(frame, Color("38bdf8"), 1.2)
			rune.position.y = 0.6
			rune.scale = Vector3(1.0, 1.0, 0.9)
			root.add_child(rune)
			root.set_meta("rune", rune)
			var number := _label(root, str(o.v), 1.75, Color.WHITE, 130)
			number.no_depth_test = false
			top = 2.6
		"balok":
			root.add_child(model("dungeon/box_large", 0.85))
			lamp = _ball(0.18, Color("78716c"))
			lamp.position.y = 1.7
	if lamp.get_parent() == null:  # lampu tuas sudah menempel di gagangnya
		root.add_child(lamp)
	root.set_meta("lamp", lamp)
	# cahaya: cincin di tanah, tiang cahaya tipis, dan kerlip yang naik
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.95
	ring_mesh.outer_radius = 1.12
	var ring_ := _mesh(ring_mesh, Color(1, 1, 1, 0.6), 1.0)
	ring_.position.y = 0.06
	root.add_child(ring_)
	root.set_meta("ring", ring_)
	var beam := CylinderMesh.new()
	beam.top_radius = 0.05
	beam.bottom_radius = 0.5
	beam.height = top + 1.0
	var shaft := _mesh(beam, Color(1, 1, 1, 0.14), 0.8)
	shaft.position.y = (top + 1.0) / 2.0
	shaft.visible = false
	root.add_child(shaft)
	root.set_meta("shaft", shaft)
	var sparks := CPUParticles3D.new()
	sparks.amount = 10
	sparks.lifetime = 1.6
	sparks.position.y = 0.3
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.4
	sparks.gravity = Vector3.ZERO
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.7
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = _paint(Color.WHITE, 2.0)
	sparks.mesh = dot
	sparks.emitting = false
	root.add_child(sparks)
	root.set_meta("sparks", sparks)
	root.set_meta("lit_before", false)
	return root


# Papan petunjuk di dunia: judul dan satu kalimat cara menyelesaikan teka-teki di dekatnya.
func _make_sign(type: String) -> Node3D:
	var info: Dictionary = Puzzle.INFO[type]
	var root := Node3D.new()
	root.position = Vector3(-2.9, 0, -1.6)  # di samping, supaya tidak tertimpa batang nyawa pemain
	var post := _cyl(0.08, 0.1, 1.7, Color("78350f"))
	post.position.y = 0.85
	root.add_child(post)
	var board := BoxMesh.new()
	board.size = Vector3(2.5, 1.35, 0.1)
	var plank := _mesh(board, Color("a16207"))
	plank.position.y = 1.9
	root.add_child(plank)
	var edge := BoxMesh.new()
	edge.size = Vector3(2.62, 1.47, 0.06)
	var trim := _mesh(edge, Color("451a03"))
	trim.position = Vector3(0, 1.9, -0.03)
	root.add_child(trim)
	var title := _label(root, info.title, 2.42, Color("fde047"), 30)
	title.no_depth_test = false
	title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	title.position.z = 0.07
	var body_ := _label(root, info.sign, 1.74, Color("fef3c7"), 21)
	body_.no_depth_test = false
	body_.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	body_.position.z = 0.07
	return root


func _make_gate(gate: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(gate.pos.x, 0, gate.pos.y)
	var torus := TorusMesh.new()
	torus.inner_radius = 1.2
	torus.outer_radius = 1.55
	var hoop := _mesh(torus, Color("f43f5e"), 1.5)
	hoop.position.y = 1.6
	hoop.rotation.x = PI / 2
	if absf(gate.pos.x) > absf(gate.pos.y):
		hoop.rotation.y = PI / 2
	root.add_child(hoop)
	root.set_meta("hoop", hoop)
	var text := _label(root, "", 3.7, Color.WHITE, 40)
	text.no_depth_test = false
	root.set_meta("text", text)
	return root


func _sync_puzzle(s: Dictionary) -> void:
	var puzzle: Dictionary = s.get("puzzle", {})
	var type: String = puzzle.get("type", "")
	_match(props, puzzle.get("objects", []), _make_prop.bind(type))
	if type != "" and (not has_node("puzzle_sign") or get_node("puzzle_sign").get_meta("type") != type):
		if has_node("puzzle_sign"):
			var stale := get_node("puzzle_sign")
			remove_child(stale)
			stale.queue_free()
		var sign_ := _make_sign(type)
		sign_.name = "puzzle_sign"
		sign_.set_meta("type", type)
		add_child(sign_)
	elif type == "" and has_node("puzzle_sign"):
		var old_sign := get_node("puzzle_sign")
		remove_child(old_sign)
		old_sign.queue_free()
	_match(gates, s.get("portals", []), _make_gate)
	if type == "balok" and not has_node("plates"):
		var holder := Node3D.new()
		holder.name = "plates"
		add_child(holder)
		for spot in Puzzle.PLATES:
			var disc := CylinderMesh.new()
			disc.top_radius = 1.1
			disc.bottom_radius = 1.1
			disc.height = 0.08
			var plate_ := _mesh(disc, Color("fbbf24"), 0.6)
			plate_.position = Vector3(spot.x, 0.04, spot.y)
			holder.add_child(plate_)
	elif type != "balok" and has_node("plates"):
		var old := get_node("plates")
		remove_child(old)
		old.queue_free()
	var flash := Puzzle.flashing(puzzle) if type == "urutan" else -1
	for o in puzzle.get("objects", []):
		var node: Node3D = props[o.id]
		node.position = node.position.lerp(Vector3(o.pos.x, 0, o.pos.y), 0.25)
		var lamp: MeshInstance3D = node.get_meta("lamp")
		var lit: bool = o.on or flash == o.v
		var mat: StandardMaterial3D = lamp.mesh.material
		if type == "tuas" or type == "balok" or type == "angka":
			mat.albedo_color = Color("4ade80") if lit else (Color("f43f5e") if type == "tuas" else Color("78716c"))
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005 + o.id * 1.3)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = (2.8 + pulse * 1.4) if lit else (0.35 + pulse * 0.35)  # menyala terang, redup bernapas
		if type == "urutan":
			lamp.scale = lamp.scale.lerp(Vector3.ONE * (1.45 if flash == o.v else 1.0), 0.3)
			lamp.rotation.y += 0.04 if lit else 0.012  # kristal berputar
			lamp.position.y = 1.35 + sin(Time.get_ticks_msec() * 0.003 + o.id) * 0.1
		if type == "tuas":
			var handle: Node3D = node.get_meta("handle")
			handle.rotation.z = lerpf(handle.rotation.z, -0.7 if lit else 0.7, 0.25)
		var glow_color: Color = Color(Puzzle.COLORS[o.v]) if type == "urutan" else (Color("4ade80") if lit else Color("fb7185") if type == "tuas" else Color("7dd3fc"))
		if node.has_meta("rune"):
			var rune_mat: StandardMaterial3D = node.get_meta("rune").mesh.material
			rune_mat.albedo_color = glow_color
			rune_mat.emission = glow_color
			rune_mat.emission_energy_multiplier = 2.2 + pulse if lit else 0.6 + pulse * 0.5
		var ring_node: MeshInstance3D = node.get_meta("ring")
		var ring_mat: StandardMaterial3D = ring_node.mesh.material
		ring_mat.albedo_color = Color(glow_color, 0.75 if lit else 0.3)
		ring_mat.emission = glow_color
		ring_mat.emission_energy_multiplier = (1.8 + pulse) if lit else 0.5
		ring_node.scale = Vector3.ONE * (1.0 + (0.1 + 0.1 * pulse if lit else 0.0))
		var shaft_node: MeshInstance3D = node.get_meta("shaft")
		shaft_node.visible = lit
		var shaft_mat: StandardMaterial3D = shaft_node.mesh.material
		shaft_mat.albedo_color = Color(glow_color, 0.16)
		shaft_mat.emission = glow_color
		var sparks: CPUParticles3D = node.get_meta("sparks")
		sparks.emitting = lit
		(sparks.mesh.material as StandardMaterial3D).albedo_color = glow_color
		(sparks.mesh.material as StandardMaterial3D).emission = glow_color
		if lit and not node.get_meta("lit_before"):
			burst(Vector2(node.position.x, node.position.z), glow_color, 14)  # letupan saat menyala
		node.set_meta("lit_before", lit)
	for gate in s.get("portals", []):
		var node: Node3D = gates[gate.id]
		var color := Color("4ade80") if gate.open else Color("f43f5e")
		var mat: StandardMaterial3D = node.get_meta("hoop").mesh.material
		mat.albedo_color = color
		mat.emission = color
		var hint: String = gate.get("hint", "") if gate.get("hint", "") != "" else "terkunci"
		node.get_meta("text").text = gate.label + ("" if gate.open else "\n(%s)" % hint)


# Layar menu: tanpa papan darah, supaya bersih.
func tidy() -> void:
	player_bar.visible = false
	for list in [foes, trees, ores]:
		for node in list.values():
			node.get_meta("bar").visible = false


func _process(delta: float) -> void:  # siang-malam: cukup dicek sekali per detik
	sky_wait -= delta
	if sky_wait > 0.0 or environment == null:
		return
	sky_wait = 1.0
	var night := _night()
	if night_now < 0.0 or absf(night - night_now) > 0.02:
		_daylight(night)
