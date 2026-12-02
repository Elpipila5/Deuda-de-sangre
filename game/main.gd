extends Node3D
## DEUDA DE SANGRE - mundo, reglas del juego, policía, explosiones, etc.

const Sfx = preload("res://sfx.gd")
const PlayerScript = preload("res://player.gd")
const CarScript = preload("res://car.gd")
const NpcScript = preload("res://npc.gd")
const HudScript = preload("res://hud.gd")
const MenuScript = preload("res://menu.gd")
const HeliScript = preload("res://heli.gd")
const DestructibleScript = preload("res://destructible.gd")
const Shaders = preload("res://shaders.gd")
const Settings = preload("res://settings.gd")
const WorldExtra = preload("res://world_extra.gd")
const MissionScript = preload("res://misiones/sistema_misiones.gd")
const MissionLocations = preload("res://misiones/locaciones.gd")
const Kit = preload("res://vehicle_kit.gd")
const Signs = preload("res://signs.gd")
const Terrain = preload("res://terrain.gd")
const OuterRoads = preload("res://outer_roads.gd")
const Hints = preload("res://input_hints.gd")
const ShopScript = preload("res://weapon_shop.gd")
const ForestScript = preload("res://forest.gd")
const SupplyModels = preload("res://supply_models.gd")
const Vending = preload("res://vending.gd")
const TankScript = preload("res://tank.gd")
const PlayerTankScript = preload("res://player_tank.gd")
const StaticBatch = preload("res://static_batch.gd")
const PopulationStream = preload("res://population_stream.gd")
const WorldCleanup = preload("res://world_cleanup.gd")
const RuntimeSafety=preload("res://runtime_safety.gd")
const ExplosionFx = preload("res://explosion_fx.gd")
const BloodFx = preload("res://blood_fx.gd")
const GunLoader = preload("res://gun_loader.gd")
const PartyScript = preload("res://historia/fiesta.gd")
const ActThreeScript = preload("res://historia/acto_tres.gd")
const IntroductionScript = preload("res://historia/introduccion.gd")
const ActThreePlaces = preload("res://historia/acto_tres_lugares.gd")
const RedemptionScript=preload("res://historia/redencion.gd")
const RedemptionPlaces=preload("res://historia/redencion_lugares.gd")
const EndingPlaces=preload("res://historia/desenlace_lugares.gd")
const EndingScript=preload("res://historia/desenlace.gd")
const DialogueVoice=preload("res://dialogue_voice.gd")
const PartyPlace = preload("res://historia/fiesta_lugar.gd")
const NavigationScript = preload("res://mission_navigation.gd")
const WORKSHOP_BLOCK = Vector2i(4, 3)
const SHOP_REL = Vector3(14.5, 0.0, -7.5)   # antiguo claro de la tienda en el parque; se conserva despejado
const SHOP_POSITION = Vector3(61, 0, 350)  # armería: local al este de la salida sur, lejos del centro

const N = 7              # bloques por lado (7x7)
const BLOCK = 64.0       # tamaño de un bloque
const ROAD = 16.0        # ancho de calle
const PITCH = 80.0       # BLOCK + ROAD
const LANE = 3.6         # desplazamiento del carril
const HALF = 280.0       # (N/2) * PITCH
const WALL = 570.0       # muro invisible del mapa
const RING = 30.6        # banqueta por donde caminan los peatones
const PARK = Vector2i(3, 3)
const ATARDECER_HOUR = 17.7
const WEATHER_NAMES = ["Soleado", "Atardecer", "Nublado", "Lluvioso", "Nevado"]
# La hora y el tiempo atmosférico avanzan por separado. Un día completo dura 12 minutos de juego.
const DAY_LENGTH_SECONDS = 720.0
# Sorteo independiente al iniciar y cada 90-200 s: despejado 30%, nublado 25%, lluvia 25%, nieve 20%.
# Atardecer es una hora natural del ciclo; el perfil 1 solo se usa al elegirlo manualmente.
const DYNAMIC_WEATHER_WEIGHTS = [[0, 30], [2, 25], [3, 25], [4, 20]]
# cubierta de nubes, nubosidad, niebla extra, lluvia, nieve, desenfoque
const WEATHER_PROFILES = [
	[0.40, 0.0, 0.0, 0.0, 0.0, 0.0],
	[0.50, 0.15, 0.0003, 0.0, 0.0, 0.0],
	[0.95, 0.85, 0.0045, 0.0, 0.0, 1.1],
	[1.0, 0.95, 0.0025, 1.0, 0.0, 0.25],
	[0.9, 0.7, 0.002, 0.0, 1.0, 0.2],
]

const BUILDING_SHADER = """
shader_type spatial;
uniform vec4 wall_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float side = step(abs(wnorm.y), 0.5);
	float u = abs(wnorm.x) > 0.5 ? wpos.z : wpos.x;
	vec2 cell = vec2(u / 3.5, wpos.y / 3.5);
	vec2 f = fract(cell);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.25, f.y) * step(f.y, 0.78);
	win *= side * step(1.0, wpos.y);
	float lit = step(0.62, fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453));
	vec3 glass = mix(vec3(0.12, 0.2, 0.3), vec3(1.0, 0.9, 0.55), lit);
	ALBEDO = mix(wall_color.rgb, glass, win);
	EMISSION = win * lit * vec3(0.9, 0.75, 0.3) * 0.35;
	ROUGHNESS = mix(0.9, 0.15, win);
	METALLIC = win * 0.3;
}
"""

var rng = RandomNumberGenerator.new()
var player
var hud
var mats = {}
var sounds = {}
var heat = 0.0
var money = 500
var kills = 0
var prev_wanted = 0
var cop_timer = 0.0
var npc_timer = 1.0
var rockets = []
var pickups = []
var dead_screen = false
var spawn_point = Vector3.ZERO
var building_shader
var building_mat
var grass_mat
var water_mat
var lamp_mat
var sky_mat
var env
var sun
var menu
var historia
var navigation
var intro_cam
var post_rect
var post_mat
var post_clear_shader
var post_blur_shader
var static_boxes: Array = []
var collect_static_boxes = true
var optimization_stats = {}
var population
var music
var music_level = 0.0
var radio_on = false
var radio_player
var radio_level = 0.0
var radio_station = 0
var radio_resume_position = 0.0
var tune_player
const MENU_THEME = "res://music/menu_theme.ogg"
const RadioLibrary=preload("res://radio_library.gd")
const STATIONS=RadioLibrary.STATIONS
var hour = 10.0
var applied_hour = -1.0
var night = 0.0
var cloud_t = 0.0
var time_tick = 0.0
var cam_pos = Vector3.ZERO
var lamp_pos = []
var lamp_pool = []
var mission_lamp_positions := PackedVector3Array()
var lamp_hum: AudioStreamPlayer3D
var hyd_xf = []
var heli_timer = 0.0
var save_points = []
var markers = []
var repair_zones = []
var no_build = [[Vector3(HALF + 90.0, 0, 0), 14.0]]
var checkpoint_pos = Vector3.ZERO
var pending_load = false
var pending_new_slot = false
var repair_cd = 0.0
var rival_msg_cd = 0.0
var weather_kind = 0
var dynamic = false
var dyn_timer = 0.0
var saved_hour = 10.0
var wx_cover = 0.4
var wx_overcast = 0.0
var wx_fog = 0.0
var wx_rain = 0.0
var wx_snow = 0.0
var wx_blur = 0.0
var wx_wet = 0.0
var wx_snowc = 0.0
var lights = 0.0
var lightning = 0.0
var thunder_t = 12.0
var rain_fx
var snow_fx
var terrain            # relieve exterior (terrain.gd); terrain.h(x, z) da la altura
var terrain_mat
var road_mats = []      # materiales de las calles exteriores (humedad y nieve)
var outer_paths = []    # trazados de las calles exteriores
var rain_zones = []      # zonas techadas: [centro, mitad x, mitad z, altura del techo]
var precip_mats = []    # materiales de lluvia y nieve (reciben las zonas cercanas)
var rain_snd
var wind_snd
var asphalt_mat
var slab_mat
var foliage_mat
var bin_xf = []
var palette = [
	Color(0.75, 0.7, 0.62), Color(0.55, 0.57, 0.6), Color(0.62, 0.32, 0.25), Color(0.35, 0.4, 0.5),
	Color(0.85, 0.83, 0.78), Color(0.45, 0.5, 0.42), Color(0.7, 0.55, 0.4), Color(0.3, 0.33, 0.38),
]

# listas para MultiMesh (miles de árboles/rocas/postes con pocas llamadas de dibujo)
var trunk_xf = []
var round_xf = []
var round_col = []
var cone_xf = []
var cone_col = []
var rock_xf = []
var misiones
var acto_tres
var redencion
var desenlace
var introduccion
var world_cleanup
var runtime_safety
var hints
var vending
var shop_ui
var shop_points = []
var tank_timer = 0.0
var tank_cd = 0.0
var decals = []
var decal_tex
var fog_extra = 0.0
var lamp_last_cam = Vector3(99999, 0, 99999)
var rock_col = []
var pole_xf = []
var head_xf = []


func _ready():
	RadioLibrary.remove_obsolete()
	Settings.load_all()
	Shaders.set_detail(int(Settings.data["textures"]))
	rng.randomize()
	population = PopulationStream.new(self)
	_setup_input()
	hints = Hints.new()
	add_child(hints)
	menu = MenuScript.new()
	menu.game = self
	add_child(menu)
	menu.play_pressed.connect(_start_game)
	await get_tree().process_frame
	await get_tree().process_frame
	_make_sounds()
	ExplosionFx.prepare()
	BloodFx.prepare()
	_setup_post()
	_setup_environment()
	_setup_weather_fx()
	building_mat = ShaderMaterial.new()
	building_mat.shader = Shaders.make(Shaders.BUILDING)
	_build_ground()
	_build_city()
	_build_park()
	_build_estates()
	MissionLocations.build(self)   # nueve recintos de encargos (reservan espacio antes del bosque)
	EndingPlaces.build(self)
	PartyPlace.build(self)
	_build_weapon_shop_outskirts()
	_build_outskirts()
	vending = Vending.new(self)
	vending.build()
	EndingPlaces.services(self)
	_flush_multimeshes()
	collect_static_boxes = false
	optimization_stats = StaticBatch.build(self, static_boxes)
	static_boxes.clear()
	spawn_point = block_center(PARK.x, PARK.y) + Vector3(0, 0.3, 14)
	checkpoint_pos = spawn_point
	intro_cam = Camera3D.new()
	intro_cam.far = 3000.0
	add_child(intro_cam)
	intro_cam.current = true
	_spawn_player()
	for i in int(Settings.data["traffic"]):
		_spawn_car(false)
	for i in 16:
		_spawn_car(true)
	_spawn_npcs()
	_spawn_pickups()
	_spawn_helis()
	_spawn_gangs()
	hud = HudScript.new()
	hud.game = self
	add_child(hud)
	hud.visible = false
	misiones = MissionScript.new()
	misiones.game = self
	add_child(misiones)
	historia = PartyScript.new()
	historia.game = self
	add_child(historia)
	acto_tres = ActThreeScript.new()
	acto_tres.game = self
	add_child(acto_tres)
	redencion=RedemptionScript.new()
	redencion.game=self
	add_child(redencion)
	introduccion = IntroductionScript.new()
	introduccion.game = self
	add_child(introduccion)
	world_cleanup=WorldCleanup.new()
	world_cleanup.game=self
	add_child(world_cleanup)
	runtime_safety=RuntimeSafety.new()
	runtime_safety.game=self
	add_child(runtime_safety)
	desenlace=EndingScript.new()
	desenlace.game=self
	add_child(desenlace)
	navigation = NavigationScript.new()
	navigation.game = self
	add_child(navigation)
	shop_ui = ShopScript.new()
	shop_ui.game = self
	add_child(shop_ui)
	_make_lamp_pool()
	apply_settings()
	_init_weather()
	menu.start_opening()
	population.update(0.0, true)


# ---------------------------------------------------------------- utilidades
func block_center(i: int, j: int) -> Vector3:
	return Vector3((i + 0.5 - N / 2.0) * PITCH, 0.0, (j + 0.5 - N / 2.0) * PITCH)


func node_pos(a: Vector2i) -> Vector3:
	return Vector3((a.x - N / 2.0) * PITCH, 0.0, (a.y - N / 2.0) * PITCH)


func node_ok(a: Vector2i) -> bool:
	return a.x >= 0 and a.x <= N and a.y >= 0 and a.y <= N


func block_idx_at(pos: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(pos.x / PITCH) + 3, 0, N - 1), clampi(roundi(pos.z / PITCH) + 3, 0, N - 1))


func block_center_at(pos: Vector3) -> Vector3:
	var b = block_idx_at(pos)
	return block_center(b.x, b.y)


func is_park_at(c: Vector3) -> bool:
	return block_idx_at(c) == PARK


func ring_point(c: Vector3, t: float) -> Vector3:
	var h = RING
	var s = fposmod(t, 8.0 * h)
	var side = int(s / (2.0 * h))
	var u = s - side * 2.0 * h
	if side == 0:
		return c + Vector3(-h + u, 0, -h)
	if side == 1:
		return c + Vector3(h, 0, -h + u)
	if side == 2:
		return c + Vector3(h - u, 0, h)
	return c + Vector3(-h, 0, h - u)


func ring_t(rel: Vector2) -> float:
	var h = RING
	var rx = clampf(rel.x, -h, h)
	var rz = clampf(rel.y, -h, h)
	if absf(rel.y) >= absf(rel.x):
		if rel.y < 0.0:
			return rx + h
		return 4.0 * h + (h - rx)
	if rel.x > 0.0:
		return 2.0 * h + rz + h
	return 6.0 * h + (h - rz)


func mat(c: Color, rough := 0.8, metal := 0.0, emit := false) -> StandardMaterial3D:
	var key = str(c) + str(rough) + str(metal) + str(emit)
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.6
	mats[key] = m
	return m


func add_box(parent: Node, pos: Vector3, size: Vector3, m: Material, collide := true) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	if maxf(size.x, maxf(size.y, size.z)) < 3.0:
		mi.visibility_range_end = float(Settings.data["props_dist"])
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if collide:
		var sb = StaticBody3D.new()
		var cs = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	parent.add_child(mi)
	if collect_static_boxes:
		static_boxes.append(mi)
	return mi


func _mm(mesh: Mesh, m: Material, xforms: Array, colors: Array = [], shadows := true) -> MultiMeshInstance3D:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if colors.size() > 0:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if colors.size() > 0:
			mm.set_instance_color(i, colors[i])
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _vcol_mat(rough := 0.9) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	return m


var step_pool := {}


## Pasos grabados por superficie (res://audio/pasos/<superficie>_<n>.wav).
func _load_step_sounds():
	for surf in ["concrete", "grass", "gravel", "water", "snow"]:
		var list := []
		for i in range(1, 9):
			var path = "res://audio/pasos/%s_%d.wav" % [surf, i]
			if ResourceLoader.exists(path):
				var st = load(path)
				if st != null:
					list.append(st)
		step_pool[surf] = list


## Superficie bajo los pies: estanque, nieve, césped del parque, sendero de grava, exterior de la ciudad o concreto.
func step_surface(pos: Vector3) -> String:
	if pos.y > 3.0:
		return "concrete"
	var pc = block_center(PARK.x, PARK.y)
	if Vector2(pos.x - (pc.x - 20.0), pos.z - (pc.z - 20.0)).length() < 9.0:
		return "water"
	if absf(pos.x) > HALF or absf(pos.z) > HALF:
		return "snow" if wx_snowc > 0.35 else "gravel"
	if wx_snowc > 0.35:
		return "snow"
	if absf(pos.x - pc.x) < BLOCK * 0.5 and absf(pos.z - pc.z) < BLOCK * 0.5:
		if absf(pos.x - pc.x) < 2.5 or absf(pos.z - pc.z) < 2.5:
			return "gravel"
		return "grass"
	if wx_rain > 0.6 and randf() < 0.4:
		return "water"
	return "concrete"


func play_step(pos: Vector3, speed := 5.0):
	var list: Array = step_pool.get(step_surface(pos), [])
	if list.is_empty():
		play_at(sounds["step"], pos, -16.0, 6.0)
		return
	var db = -8.0 + clampf((speed - 5.0) * 0.7, -3.0, 4.0)
	play_at(list[randi() % list.size()], pos, db, 7.0, randf_range(0.94, 1.06))


func play_at(stream, pos: Vector3, db := 0.0, unit := 25.0, pitch := 1.0):
	if stream==null:return
	var p = AudioStreamPlayer3D.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = 450.0
	add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	if runtime_safety!=null:runtime_safety.track(p,"sounds",RuntimeSafety.MAX_SOUNDS)
	p.play()


func msg(text: String, dur := 3.0):
	if hud != null:
		hud.show_msg(text, dur)


# ---------------------------------------------------------------- entrada
func _key(action: String, key: Key):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e = InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _mouse_btn(action: String, btn: MouseButton):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e = InputEventMouseButton.new()
	e.button_index = btn
	InputMap.action_add_event(action, e)


func _pad_btn(action: String, btn: JoyButton):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e = InputEventJoypadButton.new()
	e.device = -1  # cualquier mando conectado, también después de reconectarlo
	e.button_index = btn
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)


func _pad_axis(action: String, axis: JoyAxis, value: float, dz := 0.25):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e = InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = value
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)
	InputMap.action_set_deadzone(action, dz)


## Controles teclado/ratón + mando de Xbox: A saltar, L3 activar carrera.
## Mando: LS mover | RS cámara | X recargar | Y interactuar / subir / bajar
## RT disparar / acelerar | LT apuntar / frenar | LB rueda de armas | RB hablar / freno de mano
## D-pad izq/der cambiar arma | MENU pausa | VIEW ayuda
func _setup_input():
	# InputMap sobrevive al volver al menú: evitar duplicados y asignaciones antiguas.
	for action in ["move_fwd", "move_back", "move_left", "move_right", "look_left", "look_right", "look_up", "look_down", "jump", "sprint", "reload", "interact", "mug", "shoot", "aim", "wheel", "weapon_prev", "weapon_next", "holster", "help", "mission_journal", "mission_hud", "world_map", "radio_next", "radio_prev", "radio_toggle", "pause", "veh_accel", "veh_brake", "handbrake", "heli_up", "heli_down", "fire_heli", "rocket_heli"]:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
	# --- movimiento
	_key("move_fwd", KEY_W)
	_key("move_fwd", KEY_UP)
	_pad_axis("move_fwd", JOY_AXIS_LEFT_Y, -1.0)
	_key("move_back", KEY_S)
	_key("move_back", KEY_DOWN)
	_pad_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_key("move_left", KEY_A)
	_key("move_left", KEY_LEFT)
	_pad_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_key("move_right", KEY_D)
	_key("move_right", KEY_RIGHT)
	_pad_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	# --- cámara con el stick derecho (en teclado se usa el ratón)
	_pad_axis("look_left", JOY_AXIS_RIGHT_X, -1.0, 0.2)
	_pad_axis("look_right", JOY_AXIS_RIGHT_X, 1.0, 0.2)
	_pad_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0, 0.2)
	_pad_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0, 0.2)
	# --- a pie
	_key("jump", KEY_SPACE)
	_pad_btn("jump", JOY_BUTTON_A)
	_key("sprint", KEY_SHIFT)
	_pad_btn("sprint", JOY_BUTTON_LEFT_STICK)
	_key("reload", KEY_R)
	_pad_btn("reload", JOY_BUTTON_X)
	_key("interact", KEY_F)
	_pad_btn("interact", JOY_BUTTON_Y)
	_key("mug", KEY_E)
	_pad_btn("mug", JOY_BUTTON_RIGHT_SHOULDER)
	_mouse_btn("shoot", MOUSE_BUTTON_LEFT)
	_pad_axis("shoot", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.4)
	_mouse_btn("aim", MOUSE_BUTTON_RIGHT)
	_pad_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0, 0.4)
	# --- armas
	_key("wheel", KEY_TAB)
	_pad_btn("wheel", JOY_BUTTON_LEFT_SHOULDER)
	_pad_btn("weapon_prev", JOY_BUTTON_DPAD_LEFT)
	_pad_btn("weapon_next", JOY_BUTTON_DPAD_RIGHT)
	_key("holster", KEY_0)
	_pad_btn("holster", JOY_BUTTON_DPAD_DOWN)
	# --- ayuda y pausa
	_key("help", KEY_H)
	_key("radio_next", KEY_R)
	_pad_btn("radio_next", JOY_BUTTON_DPAD_RIGHT)
	_key("radio_prev", KEY_T)
	_pad_btn("radio_prev", JOY_BUTTON_DPAD_LEFT)
	_key("radio_toggle", KEY_G)
	_pad_btn("radio_toggle", JOY_BUTTON_DPAD_DOWN)
	_pad_btn("help", JOY_BUTTON_BACK)
	_key("mission_journal", KEY_J)
	_key("mission_hud", KEY_I)
	_pad_btn("mission_journal", JOY_BUTTON_RIGHT_STICK)
	if not InputMap.has_action("world_map"): InputMap.add_action("world_map")
	_key("world_map", KEY_M)
	_pad_btn("world_map", JOY_BUTTON_DPAD_UP)
	_key("pause", KEY_ESCAPE)
	_pad_btn("pause", JOY_BUTTON_START)
	# --- vehículos (RT acelera, LT frena/reversa, RB freno de mano)
	_key("veh_accel", KEY_W)
	_key("veh_accel", KEY_UP)
	_pad_axis("veh_accel", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.1)
	_key("veh_brake", KEY_S)
	_key("veh_brake", KEY_DOWN)
	_pad_axis("veh_brake", JOY_AXIS_TRIGGER_LEFT, 1.0, 0.1)
	_key("handbrake", KEY_SPACE)
	_pad_btn("handbrake", JOY_BUTTON_RIGHT_SHOULDER)
	# --- helicóptero: gatillos para altura, bumpers para armamento.
	_key("heli_up", KEY_SPACE)
	_pad_axis("heli_up", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.1)
	_key("heli_down", KEY_SHIFT)
	_pad_axis("heli_down", JOY_AXIS_TRIGGER_LEFT, 1.0, 0.1)
	_mouse_btn("fire_heli", MOUSE_BUTTON_LEFT)
	_pad_btn("fire_heli", JOY_BUTTON_RIGHT_SHOULDER)
	_mouse_btn("rocket_heli", MOUSE_BUTTON_RIGHT)
	_pad_btn("rocket_heli", JOY_BUTTON_LEFT_SHOULDER)
	# --- menús: Godot no incluye A/B en sus acciones de aceptar/cancelar por defecto.
	_pad_btn("ui_accept", JOY_BUTTON_A)
	_pad_btn("ui_cancel", JOY_BUTTON_B)
	for nav in [["ui_up", JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0], ["ui_left", JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0]]:
		_pad_btn(nav[0], nav[1])
		_pad_axis(nav[0], nav[2], nav[3], 0.5)


# ---------------------------------------------------------------- sonidos
func _make_sounds():
	sounds["pistol"] = Sfx.noise_burst(0.30, 20.0, 0.6, 0.6)
	sounds["revolver"] = Sfx.noise_burst(0.55, 8.0, 0.35, 1.0)
	sounds["uzi"] = Sfx.noise_burst(0.16, 30.0, 0.75, 0.35)
	sounds["mp5"] = Sfx.noise_burst(0.20, 26.0, 0.6, 0.45)
	sounds["mp5x"] = Sfx.noise_burst(0.24, 23.0, 0.5, 0.65)
	sounds["shotgun"] = Sfx.noise_burst(0.55, 11.0, 0.35, 0.9)
	sounds["sniper"] = Sfx.noise_burst(0.9, 7.0, 0.3, 1.0)
	sounds["rocket"] = Sfx.noise_burst(0.7, 6.0, 0.25, 0.6)
	sounds["rpg"] = Sfx.noise_burst(0.9, 5.0, 0.22, 0.9)
	sounds["apx"] = Sfx.noise_burst(0.26, 22.0, 0.62, 0.55)
	sounds["pmx"] = Sfx.noise_burst(0.18, 28.0, 0.62, 0.4)
	sounds["ak47"] = Sfx.noise_burst(0.34, 15.0, 0.45, 0.85)
	sounds["brx1"] = Sfx.noise_burst(0.7, 8.5, 0.32, 0.95)
	sounds["explosion"] = Sfx.noise_burst(2.0, 2.2, 0.08, 1.0)
	sounds["crash"] = Sfx.noise_burst(0.4, 12.0, 0.2, 0.5)
	sounds["step"] = Sfx.noise_burst(0.09, 45.0, 0.25, 0.0)
	_load_step_sounds()
	sounds["pickup"] = Sfx.beep(880.0, 0.2)
	sounds["engine"] = Sfx.engine_loop()
	sounds["heli"] = Sfx.heli_loop()
	sounds["rain"] = Sfx.rain_loop()
	sounds["wind"] = Sfx.wind_loop()
	sounds["thunder"] = Sfx.noise_burst(2.8, 1.1, 0.06, 0.9)
	sounds["tune"] = Sfx.noise_burst(0.35, 9.0, 0.55, 0.0)
	sounds["click"] = Sfx.noise_burst(0.05, 70.0, 0.55, 0.15)
	sounds["clack"] = Sfx.noise_burst(0.09, 45.0, 0.35, 0.5)
	sounds["slide"] = Sfx.noise_burst(0.14, 22.0, 0.65, 0.1)
	sounds["pump"] = Sfx.noise_burst(0.16, 20.0, 0.45, 0.3)


func sfx_shot(snd: String, pos: Vector3):
	play_at(sounds[snd], pos, 0.0, 30.0)


func sfx_npc_shot(pos: Vector3):
	play_at(sounds["pistol"], pos, -2.0, 30.0)


# ---------------------------------------------------------------- cielo y luz
func _setup_environment():
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = Shaders.make(Shaders.SKY)
	sky_mat.set_shader_parameter("cover", 0.5)
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.48, 0.54, 0.66)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_density = 0.0007
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.0
	env.ssao_radius = 2.0
	env.ssao_intensity = 2.5
	env.ssil_radius = 4.0
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_length = 160.0
	env.volumetric_fog_albedo = Color(0.9, 0.93, 1.0)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_angular_distance = 0.4
	sun.shadow_enabled = true
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)


# ---------------------------------------------------------------- terreno
func _wall(pos: Vector3, size: Vector3):
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)


func _build_ground():
	ForestScript.reset()
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = Shaders.make(Shaders.GRASS)
	water_mat = ShaderMaterial.new()
	water_mat.shader = Shaders.make(Shaders.WATER)
	# relieve: colinas y valles solo fuera de la ciudad, montañas más allá del muro (aplanado bajo calles y recintos)
	outer_paths = OuterRoads.all_paths(MissionLocations.SITES)
	outer_paths.append({"pts":OuterRoads.site_path({"centro":PartyPlace.CENTER,"giro":PartyPlace.YAW}),"w":12.0,"lines":true})
	terrain = Terrain.new(2718, float(WALL))
	var flat_shapes=OuterRoads.flatten_shapes(outer_paths, MissionLocations.SITES)
	flat_shapes.append(["circle",Vector2(PartyPlace.CENTER.x,PartyPlace.CENTER.z),58.0,32.0])
	terrain.build(flat_shapes)
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = Shaders.make(Shaders.TERRAIN)
	add_child(terrain.make_visual(terrain_mat))
	add_child(terrain.make_collision())
	var floor_body = StaticBody3D.new()   # suelo de seguridad muy por debajo del relieve
	var floor_cs = CollisionShape3D.new()
	var floor_bs = BoxShape3D.new()
	floor_bs.size = Vector3(2600, 2, 2600)
	floor_cs.shape = floor_bs
	floor_body.add_child(floor_cs)
	floor_body.position = Vector3(0, -46, 0)
	add_child(floor_body)
	_wall(Vector3(0, 200, WALL), Vector3(WALL * 2 + 4, 400, 2))
	_wall(Vector3(0, 200, -WALL), Vector3(WALL * 2 + 4, 400, 2))
	_wall(Vector3(WALL, 200, 0), Vector3(2, 400, WALL * 2 + 4))
	_wall(Vector3(-WALL, 200, 0), Vector3(2, 400, WALL * 2 + 4))


func _asphalt_material() -> ShaderMaterial:
	var code = Shaders.ASPHALT
	code = code.replace("@P@", "%.1f" % PITCH).replace("@R@", "%.1f" % ROAD).replace("@OFF@", "%.1f" % (HALF + PITCH * 0.5))
	var m = ShaderMaterial.new()
	m.shader = Shaders.make(code)
	return m


func _build_city():
	asphalt_mat = _asphalt_material()
	add_box(self, Vector3(0, 0.01, 0), Vector3(HALF * 2 + ROAD, 0.02, HALF * 2 + ROAD), asphalt_mat, false)
	var slab = ShaderMaterial.new()
	slab.shader = Shaders.make(Shaders.SIDEWALK)
	slab_mat = slab
	for i in N:
		for j in N:
			if Vector2i(i, j) == PARK:
				continue
			var c = block_center(i, j)
			add_box(self, Vector3(c.x, 0.03, c.z), Vector3(BLOCK, 0.06, BLOCK), slab, false)
			var dist = Vector2(i - 3, j - 3).length()
			for a in 2:
				for b in 2:
					if Vector2i(i, j) == WORKSHOP_BLOCK and a == 0 and b == 0:
						WorldExtra.workshop(self, c)
					else:
						_build_lot(c + Vector3((a - 0.5) * 32.0, 0, (b - 0.5) * 32.0), dist)
			_block_lamps(c)
			_block_props(c)


func _build_lot(c: Vector3, dist: float):
	var rr = rng.randf()
	if rr < 0.1:
		WorldExtra.cover_lot(self, c)
		return
	if rr < 0.23:
		for k in rng.randi_range(2, 4):
			add_tree(c + Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-11, 11)), rng.randf_range(0.8, 1.2))
		if rng.randf() < 0.5:
			add_rock(c + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9)), rng.randf_range(0.8, 1.5))
		return
	var w = rng.randf_range(20.0, 26.0)
	var d = rng.randf_range(20.0, 26.0)
	var h = 0.0
	if dist < 1.8:
		h = rng.randf_range(45.0, 120.0)
	elif dist < 3.0:
		h = rng.randf_range(20.0, 60.0)
	else:
		h = rng.randf_range(8.0, 24.0)
	if rng.randf() < 0.2:
		h *= 0.6
	_building(c, w, d, h)


func _building(c: Vector3, w: float, d: float, h: float):
	var mi = add_box(self, Vector3(c.x, 0.06 + h / 2.0, c.z), Vector3(w, h, d), building_mat, true)
	mi.set_instance_shader_parameter("wall_color", palette[rng.randi() % palette.size()])
	mi.set_instance_shader_parameter("seed", rng.randf())
	var roof = mat(Color(0.28, 0.28, 0.3), 0.9)
	add_box(self, Vector3(c.x + rng.randf_range(-4, 4), 0.06 + h + 0.6, c.z + rng.randf_range(-4, 4)), Vector3(4, 1.2, 4), roof, false)
	if h > 60.0:
		add_box(self, Vector3(c.x, 0.06 + h + 7.0, c.z), Vector3(0.3, 14.0, 0.3), mat(Color(0.7, 0.1, 0.1), 0.5, 0.0, true), false)


func _block_lamps(c: Vector3):
	for s in [-16.0, 16.0]:
		for e in [Vector3(s, 0, -31), Vector3(s, 0, 31), Vector3(-31, 0, s), Vector3(31, 0, s)]:
			var p = c + e
			pole_xf.append(Transform3D(Basis(), p + Vector3(0, 3.5, 0)))
			head_xf.append(Transform3D(Basis(), p + Vector3(0, 7.05, 0)))
			lamp_pos.append(p + Vector3(0, 7.05, 0))


func _block_props(c: Vector3):
	spawn_destructible("hydrant", c + Vector3(RING, 0, -RING + 5.0))
	spawn_destructible("bin", c + Vector3(-RING, 0, RING - 9.0))
	spawn_destructible("bin", c + Vector3(RING - 8.0, 0, RING))
	var vertical = rng.randf() < 0.5
	for kind in ["crate", "barrel"]:
		if rng.randf() < (0.6 if kind == "crate" else 0.5):
			var along = rng.randf_range(-22.0, 22.0)
			var base = c + Vector3(rng.randf_range(-1.5, 1.5), 0, along)
			if not vertical:
				base = c + Vector3(along, 0, rng.randf_range(-1.5, 1.5))
			if kind == "barrel":
				base += Vector3(2.0, 0, 2.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			for k in rng.randi_range(2, 4):
				var o = Vector3((k % 2) * 1.1, 0, int(k / 2) * 1.1)
				spawn_destructible(kind, base + o, rng.randf_range(-0.3, 0.3))
	if rng.randf() < 0.35:
		var sd = rng.randi_range(0, 3)
		var a2 = rng.randf_range(-18.0, 18.0)
		if sd == 0:
			spawn_destructible("atm", c + Vector3(a2, 0, -31.2), PI)
		elif sd == 1:
			spawn_destructible("atm", c + Vector3(31.2, 0, a2), PI / 2.0)
		elif sd == 2:
			spawn_destructible("atm", c + Vector3(a2, 0, 31.2), 0.0)
		else:
			spawn_destructible("atm", c + Vector3(-31.2, 0, a2), -PI / 2.0)


# ---------------------------------------------------------------- árboles y rocas
func add_tree(pos: Vector3, s := 1.0):
	if _blocked(pos):
		return
	if ForestScript.models_ok():
		ForestScript.add_tree(self, pos, s * 0.85, true)
		return
	var pine = rng.randf() < 0.35
	var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
	trunk_xf.append(Transform3D(b, Vector3(pos.x, 1.5 * s, pos.z)))
	var base_c = Color(0.12 + rng.randf() * 0.15, 0.4 + rng.randf() * 0.25, 0.1 + rng.randf() * 0.1)
	if pine:
		cone_xf.append(Transform3D(b, Vector3(pos.x, 3.8 * s, pos.z)))
		cone_col.append(Color(0.08 + rng.randf() * 0.08, 0.3 + rng.randf() * 0.15, 0.12 + rng.randf() * 0.08))
	else:
		round_xf.append(Transform3D(b, Vector3(pos.x, 3.4 * s, pos.z)))
		round_col.append(base_c)
		for k in 2:
			var o = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.2, 0.9), rng.randf_range(-1.0, 1.0)) * s
			var sc = Vector3.ONE * s * rng.randf_range(0.55, 0.78)
			round_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(sc), Vector3(pos.x, 3.5 * s, pos.z) + o))
			round_col.append(base_c.lightened(rng.randf_range(-0.05, 0.12)))
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = 0.4 * s
	sh.height = 3.0 * s
	cs.shape = sh
	sb.add_child(cs)
	sb.position = Vector3(pos.x, 1.5 * s, pos.z)
	add_child(sb)


func add_rock(pos: Vector3, s := 1.0):
	if _blocked(pos):
		return
	if ForestScript.models_ok():
		ForestScript.add_rock(self, pos, s)
		return
	var sc = Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.6, 1.0), s * rng.randf_range(0.9, 1.4))
	var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(sc)
	rock_xf.append(Transform3D(b, Vector3(pos.x, 0.25 * s, pos.z)))
	var g = rng.randf_range(0.35, 0.6)
	rock_col.append(Color(g, g * 0.97, g * 0.92))
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = SphereShape3D.new()
	sh.radius = 0.5 * s
	cs.shape = sh
	sb.add_child(cs)
	sb.position = Vector3(pos.x, 0.3 * s, pos.z)
	add_child(sb)


func _flush_multimeshes():
	var foliage = ShaderMaterial.new()
	foliage.shader = Shaders.make(Shaders.FOLIAGE)
	foliage_mat = foliage
	ForestScript.flush(self)
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.3
	trunk.height = 3.0
	trunk.radial_segments = 6
	_mm(trunk, mat(Color(0.35, 0.22, 0.12), 1.0), trunk_xf)
	var rnd = SphereMesh.new()
	rnd.radius = 1.9
	rnd.height = 3.8
	rnd.radial_segments = 10
	rnd.rings = 6
	_mm(rnd, foliage, round_xf, round_col)
	var cone = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.8
	cone.height = 6.0
	cone.radial_segments = 8
	_mm(cone, foliage, cone_xf, cone_col)
	var rock = SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 7
	rock.rings = 4
	_mm(rock, _vcol_mat(1.0), rock_xf, rock_col)
	var pole = CylinderMesh.new()
	pole.top_radius = 0.07
	pole.bottom_radius = 0.12
	pole.height = 7.0
	pole.radial_segments = 6
	_mm(pole, mat(Color(0.25, 0.27, 0.3), 0.6, 0.5), pole_xf, [], false)
	var head = BoxMesh.new()
	head.size = Vector3(0.6, 0.18, 0.35)
	lamp_mat = mat(Color(1.0, 0.92, 0.65), 0.5, 0.0, true)
	_mm(head, lamp_mat, head_xf, [], false)


# ---------------------------------------------------------------- parque
func _build_park():
	var c = block_center(PARK.x, PARK.y)
	add_box(self, Vector3(c.x, 0.03, c.z), Vector3(BLOCK, 0.06, BLOCK), grass_mat, false)
	var path = mat(Color(0.72, 0.64, 0.46), 1.0)
	add_box(self, Vector3(c.x, 0.07, c.z), Vector3(5, 0.02, BLOCK - 4), path, false)
	add_box(self, Vector3(c.x, 0.075, c.z), Vector3(BLOCK - 4, 0.02, 5), path, false)
	# fuente central
	var stone = mat(Color(0.65, 0.65, 0.68), 0.7)
	var basin = MeshInstance3D.new()
	var bm = CylinderMesh.new()
	bm.top_radius = 6.0
	bm.bottom_radius = 6.0
	bm.height = 0.9
	basin.mesh = bm
	basin.material_override = stone
	basin.position = c + Vector3(0, 0.45, 0)
	add_child(basin)
	var sb = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = 6.0
	sh.height = 0.9
	cs.shape = sh
	sb.add_child(cs)
	basin.add_child(sb)
	var water = MeshInstance3D.new()
	var wm = CylinderMesh.new()
	wm.top_radius = 5.3
	wm.bottom_radius = 5.3
	wm.height = 0.05
	water.mesh = wm
	water.material_override = water_mat
	water.position = c + Vector3(0, 0.9, 0)
	add_child(water)
	var col = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 0.7
	cm.height = 3.4
	col.mesh = cm
	col.material_override = stone
	col.position = c + Vector3(0, 1.7, 0)
	add_child(col)
	var spray = CPUParticles3D.new()
	spray.amount = 160
	spray.lifetime = 1.4
	spray.direction = Vector3.UP
	spray.spread = 22.0
	spray.initial_velocity_min = 5.0
	spray.initial_velocity_max = 7.5
	spray.gravity = Vector3(0, -9.8, 0)
	var dm = SphereMesh.new()
	dm.radius = 0.05
	dm.height = 0.1
	dm.radial_segments = 4
	dm.rings = 2
	spray.mesh = dm
	var spm = StandardMaterial3D.new()
	spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spm.albedo_color = Color(0.75, 0.88, 1.0, 0.6)
	spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray.material_override = spm
	spray.position = c + Vector3(0, 3.4, 0)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	# estanque
	var pond = MeshInstance3D.new()
	var pm = CylinderMesh.new()
	pm.top_radius = 9.0
	pm.bottom_radius = 9.0
	pm.height = 0.04
	pond.mesh = pm
	pond.material_override = water_mat
	pond.position = c + Vector3(-20, 0.07, -20)
	add_child(pond)
	# árboles
	var placed = 0
	var tries = 0
	while placed < 70 and tries < 500:
		tries += 1
		var rel = Vector3(rng.randf_range(-29, 29), 0, rng.randf_range(-29, 29))
		if absf(rel.x) < 4.5 or absf(rel.z) < 4.5:
			continue
		if rel.length() < 9.0:
			continue
		if Vector2(rel.x + 20, rel.z + 20).length() < 11.0:
			continue
		if absf(rel.x - 20.5) < 8.0 and rel.z > -32.0 and rel.z < 15.0:
			continue
		if Vector2(rel.x + 22.0, rel.z - 24.0).length() < 11.0:
			continue
		if Vector2(rel.x - SHOP_REL.x, rel.z - SHOP_REL.z).length() < 8.5:
			continue
		add_tree(c + rel, rng.randf_range(0.9, 1.4))
		placed += 1
	for k in 10:
		var rel = Vector3(rng.randf_range(-29, 29), 0, rng.randf_range(-29, 29))
		if absf(rel.x) > 5 and absf(rel.z) > 5 and rel.length() > 10 and Vector2(rel.x + 22.0, rel.z - 24.0).length() > 11.0 and Vector2(rel.x - SHOP_REL.x, rel.z - SHOP_REL.z).length() > 8.5:
			add_rock(c + rel, rng.randf_range(0.8, 2.0))
	# bancas
	var park_wood = ShaderMaterial.new()
	park_wood.shader = Shaders.make(Shaders.WOOD)
	var park_metal = mat(Color(0.12,0.14,0.15),0.58,0.65)
	for k in 8:
		var bx = Node3D.new()
		add_child(bx)
		var along = -24.0 + k * 7.0
		if k % 2 == 0:
			bx.position = c + Vector3(3.6, 0, along)
			bx.rotation.y = -PI / 2.0
		else:
			bx.position = c + Vector3(along, 0, 3.6)
			bx.rotation.y = PI
		var wood = park_wood
		add_box(bx, Vector3(0, 0.5, 0), Vector3(1.8, 0.08, 0.5), wood, true)
		add_box(bx, Vector3(0, 0.82, -0.22), Vector3(1.8, 0.45, 0.07), wood, false)
		add_box(bx, Vector3(-0.8, 0.25, 0), Vector3(0.08, 0.5, 0.45), park_metal, false)
		add_box(bx, Vector3(0.8, 0.25, 0), Vector3(0.08, 0.5, 0.45), park_metal, false)
	# farolas del parque
	for k in 8:
		var a = -24.0 + k * 7.0
		for e in [Vector3(-3.5, 0, a), Vector3(a, 0, -3.5)]:
			pole_xf.append(Transform3D(Basis(), c + e + Vector3(0, 3.5, 0)))
			head_xf.append(Transform3D(Basis(), c + e + Vector3(0, 7.05, 0)))
			lamp_pos.append(c + e + Vector3(0, 7.05, 0))
	# rampas para hacer piruetas con coche
	var rm = mat(Color(0.8, 0.55, 0.1), 0.8)
	var r1 = add_box(self, c + Vector3(20, 1.66, 6), Vector3(7, 0.4, 14), rm, true)
	r1.rotation_degrees = Vector3(12, 0, 0)
	var r2 = add_box(self, c + Vector3(20, 1.66, -22), Vector3(7, 0.4, 14), rm, true)
	r2.rotation_degrees = Vector3(-12, 0, 0)


func _build_weapon_shop_outskirts():
	# Acceso desde la avenida x=40, fuera de las manzanas de la ciudad.
	no_build.append([Vector3(40, 0, 324), 49.0])
	no_build.append([SHOP_POSITION, 25.0])
	# la avenida y la explanada son cintas de OuterRoads; aquí solo las rayas de los cajones
	var paint = mat(Color(0.78, 0.77, 0.69), 0.9)
	for z in [338.0, 344.0, 356.0, 362.0]:
		add_box(self, Vector3(52.0, 0.075, z), Vector3(5.0, 0.012, 0.12), paint, false)
	WorldExtra.weapon_shop(self, SHOP_POSITION, -PI / 2.0)
	# cartel de carretera sobre dos postes, visible para quien baja por la avenida
	Signs.board(self, self, Vector3(47, 3.4, 296), PI, "ARMERÍA", "Salida sur · 350 m", "neon", 0.8, "arrow", true, true, true)


# ---------------------------------------------------------------- afueras
func _build_outskirts():
	OuterRoads.build(self, outer_paths)   # calles exteriores (antes del bosque: reservan espacio)
	if ForestScript.models_ok():
		# bosques, pinares y riscos con los modelos de res://models (ver forest.gd)
		ForestScript.scatter(self)
	else:
		for k in 14:
			var cc = Vector3.ZERO
			for t in 20:
				cc = Vector3(rng.randf_range(-WALL + 40, WALL - 40), 0, rng.randf_range(-WALL + 40, WALL - 40))
				if absf(cc.x) > HALF + 50 or absf(cc.z) > HALF + 50:
					break
			for i in 16:
				var p = cc + Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35))
				if absf(p.x) < HALF + 14 and absf(p.z) < HALF + 14:
					continue
				if absf(p.x) > WALL - 6 or absf(p.z) > WALL - 6:
					continue
				add_tree(p, rng.randf_range(0.8, 1.6))
		for k in 80:
			var p = Vector3(rng.randf_range(-WALL + 6, WALL - 6), 0, rng.randf_range(-WALL + 6, WALL - 6))
			if absf(p.x) < HALF + 14 and absf(p.z) < HALF + 14:
				continue
			add_rock(p, rng.randf_range(0.8, 3.0))
	# las montañas son parte del terreno (terrain.gd): crestas más allá del muro, con bosque, roca y nieve


# ---------------------------------------------------------------- spawns
func _spawn_player():
	player = PlayerScript.new()
	player.game = self
	player.process_physics_priority = 10
	add_child(player)
	player.global_position = spawn_point


func _spawn_car(parked: bool):
	var car = CarScript.new()
	var col = Color.from_hsv(rng.randf(), rng.randf_range(0.0, 0.9), rng.randf_range(0.35, 0.95))
	car.setup(col, self)
	add_child(car)
	var dirs = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for tries in 10:
		var a = Vector2i(rng.randi_range(0, N), rng.randi_range(0, N))
		var ds = []
		for dd in dirs:
			if node_ok(a + dd):
				ds.append(dd)
		var d = ds[rng.randi() % ds.size()]
		var t = rng.randf_range(0.25, 0.75)
		if parked:
			car.place_parked(a, d, t)
		else:
			car.start_ai(a, d, t)
		var ok = true
		for o in get_tree().get_nodes_in_group("car"):
			if o != car and o.global_position.distance_to(car.position) < 11.0:
				ok = false
				break
		if player != null and car.position.distance_to(player.position) < 20.0:
			ok = false
		if ok:
			break
	population.register_car(car)
	return car


func spawn_npc(home: Vector3, is_cop := false, in_park := false, start = null, faction := "", roam := 28.0):
	var n = NpcScript.new()
	n.setup(self, home, is_cop, in_park, start, faction, roam)
	add_child(n)
	if population != null:
		population.register_npc(n)
	return n


func _spawn_npcs():
	var per = (float(Settings.data["peds"]) - 22.0) / 48.0
	for i in N:
		for j in N:
			var c = block_center(i, j)
			if Vector2i(i, j) == PARK:
				for k in 22:
					spawn_npc(c, false, true)
			else:
				var n = int(per)
				if rng.randf() < per - n:
					n += 1
				for k in n:
					spawn_npc(c, false, false)


func _random_ring_pos() -> Vector3:
	var c = block_center(rng.randi_range(0, N - 1), rng.randi_range(0, N - 1))
	return ring_point(c, rng.randf() * 8.0 * RING)


func _spawn_pickups():
	# Vida únicamente en las expendedoras. Suministros gratuitos más escasos.
	for k in 2: spawn_pickup("armor",_random_ring_pos())
	for k in 1: spawn_pickup("ammo",_random_ring_pos())
	var pc = block_center(PARK.x,PARK.y)
	spawn_pickup("ammo",pc+Vector3(-8,0,12))
	spawn_pickup("armor",pc+Vector3(0,0,22))


func spawn_pickup(kind: String, pos: Vector3, value := 0):
	if kind == "health": return null
	var n = Node3D.new()
	n.add_child(SupplyModels.make(kind,0.40 if kind == "cash" else 0.72))
	n.set_meta("type",kind)
	n.set_meta("value",value)
	n.add_to_group("pickup")
	add_child(n)
	n.global_position = Vector3(pos.x,0.9,pos.z)
	pickups.append(n)
	return n


func spawn_cash(pos: Vector3, value: int):
	return spawn_pickup("cash", pos, value)


func collect(n):
	if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.is_in_group("pickup"):return
	var pickup_position:Vector3=n.global_position
	var kind = n.get_meta("type")
	if kind == "cash":
		var v = n.get_meta("value")
		add_money(v)
		msg("+$%d" % v, 1.5)
		discard_pickup(n)
	elif kind == "armor":
		if player.armor >= 100.0:
			return
		player.add_armor(60.0)
		_hide_pickup(n)
		msg("+Chaleco", 1.5)
	elif kind == "ammo":
		if player.add_ammo() <= 0: return
		_hide_pickup(n)
		msg("+Munición", 1.5)
	play_at(sounds["pickup"], pickup_position, -4.0, 10.0)


func discard_pickup(n):
	if not is_instance_valid(n) or n.is_queued_for_deletion():return
	n.hide()
	if n.is_in_group("pickup"):n.remove_from_group("pickup")
	pickups.erase(n)
	n.queue_free()


func _hide_pickup(n):
	n.visible = false
	n.remove_from_group("pickup")
	get_tree().create_timer(45.0).timeout.connect(_show_pickup.bind(n))


func _show_pickup(n):
	if is_instance_valid(n):
		n.visible = true
		n.add_to_group("pickup")


# ---------------------------------------------------------------- reglas del juego
func add_money(v: int):
	money += v


func wanted() -> int:
	return mini(5, int(heat))


func add_heat(v: float):
	var before = wanted()
	heat = minf(heat + v, 5.99)
	if wanted() > before:
		msg("¡La policía te busca! Nivel %d" % wanted(), 3.0)


func alert_npcs(pos: Vector3, radius: float):
	for n in get_tree().get_nodes_in_group("npc"):
		if n.faction == "civ" and n.global_position.distance_to(pos) < radius:
			n.scare(pos)


func nearest_car(pos: Vector3, r: float):
	var best = null
	var bd = r
	for c in get_tree().get_nodes_in_group("car"):
		if c.dead or c.get("no_enter") == true:
			continue
		var d = c.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = c
	return best


func carjack(car):
	add_heat(0.8)
	msg("¡Le robaste el coche al conductor!", 3.0)
	var n = spawn_npc(car.global_position, false, true)
	n.global_position = car.global_transform * Vector3(-2.4, 0.1, 0)
	n.scare(player.global_position)


func try_mug(p):
	var best = null
	var bd = 2.8
	var fwd = -p.global_transform.basis.z
	for n in get_tree().get_nodes_in_group("npc"):
		if n.faction != "civ":
			continue
		var d = n.global_position - p.global_position
		d.y = 0
		var dist = d.length()
		if dist < bd and (dist < 1.0 or d.normalized().dot(fwd) > 0.2):
			bd = dist
			best = n
	if best == null:
		return
	var amount = best.mug()
	if amount > 0:
		add_money(amount)
		add_heat(0.35)
		msg("Asaltaste a un peatón: +$%d" % amount, 2.5)
		play_at(sounds["pickup"], p.global_position, -2.0, 10.0)
	else:
		msg("Ya no trae nada...", 1.5)


func blood_hit(pos: Vector3, dir: Vector3, strong := false) -> void:
	if player != null and pos.distance_to(player.global_position) > 80.0:
		return
	BloodFx.hit(self, pos, dir, strong)


func on_npc_killed(n, by_player: bool):
	if misiones != null:
		misiones.npc_killed(n, by_player)
	BloodFx.pool(self, n.global_position)
	if by_player:
		kills += 1
		if n.faction == "cop":
			add_heat(1.5)
		elif n.faction == "rival":
			spawn_cash(n.global_position, rng.randi_range(100, 300))
			msg("Pandillero rival eliminado", 2.0)
		elif n.faction == "ally":
			add_heat(1.0)
			msg("¡Mataste a un aliado!", 2.5)
		else:
			add_heat(0.7)
			spawn_cash(n.global_position, rng.randi_range(10, 100))


func on_player_died():
	if dead_screen:
		return
	if desenlace!=null:desenlace.fail("Moisés cayó. Puedes volver al destino para reintentar el enfrentamiento.")
	if redencion!=null:redencion.fail("Moisés cayó. Puedes reintentar el encargo conjunto en la base.")
	if acto_tres != null:
		acto_tres.fail("Moisés cayó. Puedes volver a pedir el encargo a su contacto.")
	if historia != null:
		historia.fail("Moisés cayó durante el encargo.")
	if misiones != null:
		misiones.fail("Moisés cayó. Puedes volver a pedir el encargo.")
	dead_screen = true
	if runtime_safety!=null:runtime_safety.clear_pending()
	var lost = int(money * 0.1)
	money -= lost
	heat = 0.0
	msg("Gastos médicos: -$%d" % lost, 4.0)
	await get_tree().create_timer(3.5).timeout
	dead_screen = false
	player.respawn(checkpoint_pos)


## Con 5 estrellas el ejército manda hasta 2 tanques que te persiguen y disparan.
func _update_tanks(delta):
	tank_timer -= delta
	if tank_timer > 0.0:
		return
	tank_timer = 2.0
	tank_cd -= 2.0
	var alive = []
	for t in get_tree().get_nodes_in_group("tank"):
		if not t.dead and not t.retiring:
			alive.append(t)
	if wanted() >= 5 and not player.dead:
		if alive.size() < 2 and tank_cd <= 0.0:
			tank_cd = 8.0
			spawn_tank()
	else:
		for t in alive:
			t.retire()


var player_tank = null
var player_tank_home = Vector3.ZERO
var player_tank_yaw = 0.0
var player_tank_timer = 0.0


## Único tanque jugable (escondido en Los Pinos). Si lo destruyen reaparece en su escondite.
func spawn_player_tank(pos: Vector3, yaw: float):
	player_tank_home = pos
	player_tank_yaw = yaw
	var t = PlayerTankScript.new()
	t.setup(self)
	add_child(t)
	t.global_position = pos + Vector3(0, 0.3, 0)
	t.rotation.y = yaw
	player_tank = t


func _update_player_tank(delta):
	if is_instance_valid(player_tank) or player_tank_home == Vector3.ZERO:
		player_tank_timer = 0.0
		return
	player_tank_timer += delta
	if player_tank_timer > 150.0 and player.global_position.distance_to(player_tank_home) > 70.0:
		player_tank_timer = 0.0
		spawn_player_tank(player_tank_home, player_tank_yaw)


func spawn_tank():
	var h = N / 2.0
	var best = null
	var best_node = Vector2i.ZERO
	for i in 10:
		var a = rng.randf() * TAU
		var pos = player.global_position + Vector3(cos(a), 0, sin(a)) * rng.randf_range(120.0, 180.0)
		var node = Vector2i(clampi(roundi(pos.x / PITCH + h), 0, N), clampi(roundi(pos.z / PITCH + h), 0, N))
		var p = node_pos(node)
		if p.distance_to(player.global_position) > 90.0:
			best = p
			best_node = node
			break
	if best == null:
		return
	var tank = TankScript.new()
	tank.setup(self)
	add_child(tank)
	tank.global_position = best + Vector3(0, 0.3, 0)
	tank.to_node = best_node
	var d = player.global_position - best
	tank.rotation.y = atan2(-d.x, -d.z)
	msg("¡El ejército envió un tanque!", 3.5)


func _spawn_cop():
	var ang = rng.randf() * TAU
	var pos = player.global_position + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(55.0, 85.0)
	pos.x = clampf(pos.x, -HALF, HALF)
	pos.z = clampf(pos.z, -HALF, HALF)
	var c = block_center_at(pos)
	spawn_npc(c, true, is_park_at(c), pos)


func _refill_npcs():
	pickups = pickups.filter(func(p): return is_instance_valid(p))
	if population != null and population.civilian_count() >= int(Settings.data["peds"]):
		return
	var civ = 0
	for n in get_tree().get_nodes_in_group("npc"):
		if n.faction == "civ":
			civ += 1
	if civ < int(Settings.data["peds"]):
		var i = rng.randi_range(0, N - 1)
		var j = rng.randi_range(0, N - 1)
		if Vector2i(i, j) == PARK:
			return
		var c = block_center(i, j)
		if c.distance_to(player.global_position) < 70.0:
			return
		spawn_npc(c, false, false)


func _process(delta):
	if player == null or hud == null:
		return
	var vc = get_viewport().get_camera_3d()
	if vc != null:
		cam_pos = vc.global_position
	post_mat.set_shader_parameter("t", fmod(Time.get_ticks_msec() / 1000.0, 100.0))
	cloud_t += delta
	_update_weather(delta)
	_update_day_night(delta)
	time_tick -= delta
	if time_tick <= 0.0:
		time_tick = 0.25
		sky_mat.set_shader_parameter("cloud_time", cloud_t)
		_weather_tick()
		_update_lamps()
		_update_lamp_hum()
		_update_precip_zones()
	_update_music(delta)
	if menu.state != "play":
		return
	population.update(delta)
	heat = maxf(0.0, heat - delta * 0.03)
	var w = wanted()
	if w > 0:
		cop_timer -= delta
		if cop_timer <= 0.0:
			cop_timer = 2.0
			if get_tree().get_nodes_in_group("cop").size() < w * 2 + 1 and not player.dead:
				_spawn_cop()
	if w == 0 and prev_wanted > 0:
		for c in get_tree().get_nodes_in_group("cop"):
			c.retire()
		msg("Despistaste a la policía", 3.0)
	prev_wanted = w
	rival_msg_cd -= delta
	repair_cd -= delta
	_check_repair()
	_update_tanks(delta)
	_update_player_tank(delta)
	heli_timer -= delta
	if heli_timer <= 0.0:
		heli_timer = 2.0
		var hp = get_tree().get_nodes_in_group("police_heli")
		var wantn = 0
		if w >= 3:
			wantn = 1
		if w >= 5:
			wantn = 2
		if hp.size() < wantn and not player.dead:
			var a = rng.randf() * TAU
			var hh = spawn_heli("police")
			hh.start_police(player.global_position + Vector3(cos(a) * 300.0, 0.0, sin(a) * 300.0))
			msg("¡Helicóptero de la policía!", 2.5)
		if w < 3:
			for x in hp:
				x.retire()
	for p in pickups:
		if is_instance_valid(p):
			p.rotate_y(delta * 1.6)
	npc_timer -= delta
	if npc_timer <= 0.0:
		npc_timer = 3.0
		_refill_npcs()


# ---------------------------------------------------------------- efectos y armas
func tracer(a: Vector3, b: Vector3):
	var dist = a.distance_to(b)
	if dist < 0.5:
		return
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, dist)
	mi.mesh = bm
	mi.material_override = mat(Color(1.0, 0.9, 0.5), 1.0, 0.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = (a + b) * 0.5
	var up = Vector3.UP
	if absf((b - a).normalized().y) > 0.99:
		up = Vector3.RIGHT
	mi.look_at(b, up)
	if runtime_safety!=null:runtime_safety.track(mi,"traces",RuntimeSafety.MAX_TRACES)
	get_tree().create_timer(0.06).timeout.connect(mi.queue_free)


# ---------------------------------------------------------------- marcas de disparo (decals)
const MAX_DECALS = 160


func _make_decal_texture() -> ImageTexture:
	var n = 64
	var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rr = RandomNumberGenerator.new()
	rr.seed = 7
	var chips = []
	for k in 7:
		chips.append([rr.randf() * TAU, rr.randf_range(0.35, 0.8), rr.randf_range(0.04, 0.09)])
	for y in n:
		for x in n:
			var u = (x + 0.5) / n * 2.0 - 1.0
			var v = (y + 0.5) / n * 2.0 - 1.0
			var d = sqrt(u * u + v * v)
			var col = Color(0, 0, 0, 0)
			if d < 0.13:
				col = Color(0.01, 0.01, 0.012, 1.0)
			elif d < 0.3:
				var t = (d - 0.13) / 0.17
				col = Color(0.05 + 0.1 * t, 0.045 + 0.09 * t, 0.04 + 0.08 * t, lerpf(0.98, 0.7, t))
			elif d < 0.95:
				var t2 = (d - 0.3) / 0.65
				col = Color(0.07, 0.065, 0.06, 0.38 * pow(1.0 - t2, 1.6))
			# astillas / grietas radiales
			var ang = atan2(v, u)
			for c in chips:
				var da = absf(wrapf(ang - c[0], -PI, PI))
				if da < c[2] and d > 0.1 and d < c[1]:
					col = Color(0.03, 0.03, 0.03, maxf(col.a, 0.55 * (1.0 - d / c[1])))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Deja una marca de impacto en cualquier superficie (suelo, paredes, coches, cajas...).
## normal = normal de la superficie impactada, collider = objeto impactado.
func bullet_hole(pos: Vector3, normal: Vector3, collider = null):
	if collider != null and is_instance_valid(collider) and collider.is_in_group("npc"):
		return
	if player != null and pos.distance_to(player.global_position) > 160.0:
		return
	if decal_tex == null:
		decal_tex = _make_decal_texture()
	var n = normal
	if n.length() < 0.01:
		n = Vector3.UP
	n = n.normalized()
	var dc = Decal.new()
	dc.texture_albedo = decal_tex
	var sz = randf_range(0.17, 0.26)
	dc.size = Vector3(sz, 0.3, sz)
	dc.normal_fade = 0.25
	dc.distance_fade_enabled = true
	dc.distance_fade_begin = 70.0
	dc.distance_fade_length = 30.0
	dc.cull_mask = 1
	var parent = self
	if collider != null and is_instance_valid(collider) and collider is Node3D:
		if collider.is_in_group("car") or collider.is_in_group("destructible") or collider.has_method("take_damage"):
			parent = collider
	parent.add_child(dc)
	# el eje Y del decal apunta fuera de la superficie; se gira al azar sobre la normal
	var ref = Vector3.RIGHT
	if absf(n.dot(ref)) > 0.9:
		ref = Vector3.FORWARD
	var bx = n.cross(ref).normalized()
	var bz = bx.cross(n).normalized()
	var b = Basis(bx, n, bz).rotated(n, randf() * TAU)
	dc.global_transform = Transform3D(b, pos + n * 0.01)
	decals.append(dc)
	while decals.size() > MAX_DECALS:
		var old = decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	get_tree().create_timer(150.0).timeout.connect(_free_decal.bind(dc))


func _free_decal(dc):
	if is_instance_valid(dc):
		decals.erase(dc)
		dc.queue_free()


func spark(pos: Vector3):
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	mi.mesh = sm
	mi.material_override = mat(Color(1.0, 0.6, 0.15), 1.0, 0.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	get_tree().create_timer(0.1).timeout.connect(mi.queue_free)


func fire_rocket(from: Vector3, dir: Vector3, target = null, enemy := false, rpg := false):
	var holder = Node3D.new()
	add_child(holder)
	holder.global_position = from
	var grenade = null
	if rpg:
		grenade = GunLoader.make_grenade(1.5)
	if grenade != null:
		holder.add_child(grenade)
	else:
		holder.add_child(Kit.instance("rocket", {}, false))
	# estela de humo (partículas en coordenadas del mundo)
	var trail = CPUParticles3D.new()
	trail.amount = 28
	trail.lifetime = 0.8
	trail.local_coords = false
	trail.direction = Vector3(0, 0, 1)
	trail.spread = 10.0
	trail.initial_velocity_min = 0.6
	trail.initial_velocity_max = 1.6
	trail.gravity = Vector3(0, 0.5, 0)
	trail.mesh = ExplosionFx.cloud_mesh()
	trail.material_override = ExplosionFx.cloud_material(false)
	var tgr = Gradient.new()
	tgr.set_color(0, Color(1.0, 0.8, 0.5, 0.75))
	tgr.set_color(1, Color(0.45, 0.45, 0.45, 0.0))
	trail.color_ramp = tgr
	trail.scale_amount_min = 0.22
	trail.scale_amount_max = 0.5
	trail.position = Vector3(0, 0, 0.7)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(trail)
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.light_energy = 3.0
	light.omni_range = 9.0
	holder.add_child(light)
	var up = Vector3.UP
	if absf(dir.y) > 0.99:
		up = Vector3.RIGHT
	holder.look_at(from + dir, up)
	rockets.append({"node": holder, "dir": dir, "life": 6.0, "target": target, "enemy": enemy, "speed": 62.0 if target == null else 72.0})


func _physics_process(delta):
	for r in rockets.duplicate():
		var node = r["node"]
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			rockets.erase(r)
			continue
		var from = node.global_position
		var tg = r.get("target")
		if tg != null and is_instance_valid(tg) and not tg.dead:
			# persigue al vehículo adelantándose a su movimiento
			var aim = tg.global_position + Vector3(0, 1.0, 0)
			var tv = tg.get("velocity")
			if tv is Vector3:
				aim += tv * clampf(aim.distance_to(from) / float(r.get("speed", 70.0)), 0.0, 2.5)
			var want = (aim - from).normalized()
			r["dir"] = r["dir"].lerp(want, clampf(7.0 * delta, 0.0, 1.0)).normalized()
			var up_v = Vector3.UP
			if absf(r["dir"].y) > 0.98:
				up_v = Vector3.RIGHT
			node.look_at(from + r["dir"], up_v)
		var to = from + r["dir"] * float(r.get("speed", 60.0)) * delta
		var q = PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8)
		var hit = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			if r.get("enemy", false):
				explode(hit["position"], 8.0, 90.0, false)
			else:
				explode(hit["position"], 12.0, 220.0, true)
			node.queue_free()
			rockets.erase(r)
		else:
			node.global_position = to
			r["life"] -= delta
			if r["life"] <= 0.0:
				if r.get("enemy", false):
					explode(to, 8.0, 90.0, false)
				else:
					explode(to, 12.0, 220.0, true)
				node.queue_free()
				rockets.erase(r)


func explode(pos: Vector3, radius: float, dmg: float, by_player: bool):
	if runtime_safety!=null:runtime_safety.request_explosion(pos,radius,dmg,by_player)
	else:_apply_explosion(pos,radius,dmg,by_player)


func _apply_explosion(pos:Vector3,radius:float,dmg:float,by_player:bool):
	play_at(sounds["explosion"], pos, 6.0, 60.0)
	ExplosionFx.spawn(self,pos,radius,int(Settings.data["textures"]))
	for n in get_tree().get_nodes_in_group("npc"):
		if not is_instance_valid(n) or n.is_queued_for_deletion():continue
		var d = n.global_position.distance_to(pos)
		if d < radius:
			blood_hit(n.global_position + Vector3(0, 1.0, 0), (n.global_position - pos).normalized() + Vector3(0, 0.4, 0), true)
			n.take_damage(dmg * (1.0 - d / radius) + 40.0, pos, by_player)
	for c in get_tree().get_nodes_in_group("car"):
		if not is_instance_valid(c) or c.is_queued_for_deletion():continue
		var d = c.global_position.distance_to(pos)
		if d < radius and not c.dead:
			c.take_damage(dmg * (1.0 - d / radius) * 0.8, pos, by_player, true)
	for dd in get_tree().get_nodes_in_group("destructible"):
		if not is_instance_valid(dd) or dd.is_queued_for_deletion() or dd.dead:continue
		var dist = dd.global_position.distance_to(pos)
		if dist < radius:
			dd.take_damage(dmg * (1.0 - dist / radius) + 30.0, pos, by_player, true)
	if is_instance_valid(player):player.refresh_interaction_targets()
	var in_own_tank = by_player and is_instance_valid(player) and is_instance_valid(player.in_car) and player.in_car.get("is_tank") == true
	if player != null and not player.dead and not in_own_tank:
		var d = player.global_position.distance_to(pos)
		if d < radius:
			player.take_damage(dmg * (1.0 - d / radius), pos, false)
	if by_player:
		add_heat(0.4)


# ---------------------------------------------------------------- flujo, ajustes, hora del día
func _unhandled_input(event):
	if menu != null and menu.state == "play" and event.is_action_pressed("pause"):
		if player != null:
			player.close_wheel()
		menu.open_pause()


func _start_game():
	if runtime_safety!=null:runtime_safety.clear_pending()
	intro_cam.current = false
	player.cam.make_current()
	player.active = true
	player.holster_weapon()
	set_radio(false)
	hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if pending_load:
		pending_load = false
		_apply_save()
		return
	introduccion.cancel()
	if redencion!=null:redencion.restore({})
	misiones.restore({})
	historia.restore({})
	acto_tres.restore({})
	if desenlace!=null:desenlace.restore({})
	if pending_new_slot:
		pending_new_slot=false
		introduccion.reset_for_new()
		save_game(spawn_point,false,false)
		introduccion.begin()
		return
	introduccion.restore({})
	msg(Hints.fmt("¡Bienvenido a Deuda de Sangre! Pulsa {help} para ver los controles"), 6.0)


func _setup_post():
	var layer = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	post_rect = ColorRect.new()
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(post_rect)
	post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post_mat = ShaderMaterial.new()
	post_blur_shader = Shaders.make(Shaders.POST)
	post_clear_shader = Shaders.make(Shaders.POST.replace("filter_linear_mipmap", "filter_linear"))
	post_mat.shader = post_clear_shader
	post_rect.material = post_mat


func apply_settings():
	var S = Settings.data
	var vp = get_viewport()
	var msaas = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	vp.msaa_3d = msaas[clampi(int(S["msaa"]), 0, 2)]
	if S["fxaa"]:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = S["render_scale"]
	if float(S["render_scale"]) < 0.999:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.use_debanding = true
	# Texturas acordes a la calidad: detalle de shaders, filtrado anisotrópico y mipmaps.
	var tier = clampi(int(S["textures"]), 0, 3)
	Shaders.set_detail(tier)
	vp.set("anisotropic_filtering_level", [0, 1, 3, 4][tier])
	vp.set("texture_mipmap_bias", [0.5, 0.25, 0.0, -0.15][tier])
	# Distancia de dibujado (con niebla extra en Bajo para que no se note el recorte)
	var far = float(S["draw_dist"])
	fog_extra = clampf((1100.0 - far) / 1100.0, 0.0, 1.0) * 0.0016
	if player != null:
		player.cam.far = far
	if intro_cam != null:
		intro_cam.far = far
	var is_fs = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if S["fullscreen"] and not is_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not S["fullscreen"] and is_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if S["vsync"]:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if env != null:
		Settings.apply_brightness(env)
		env.ssao_enabled = S["ssao"]
		env.ssil_enabled = S["ssil"]
		env.volumetric_fog_enabled = S["volfog"]
	if sun != null:
		sun.shadow_enabled = S["shadows"] > 0
		sun.directional_shadow_max_distance = S["shadow_dist"]
		if S["shadows"] == 1:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
		else:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
	if post_rect != null:
		post_rect.visible = S["cinematic"]
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(S["master"], 0.0001)))
	if sky_mat != null and absf(S["hour"] - applied_hour) > 0.001:
		applied_hour = S["hour"]
		if weather_kind == 1:
			saved_hour = S["hour"]
		else:
			hour = S["hour"]
			_apply_time(hour)
	if sky_mat != null and rain_fx != null:
		_update_weather(0.0)
		_weather_tick()


func _apply_time(h: float):
	hour = fposmod(h, 24.0)
	var ang = (hour - 6.0) / 24.0 * TAU
	var e = sin(ang)
	night = 1.0 - smoothstep(-0.12, 0.15, e)
	var dusk = clampf(1.0 - absf(e) / 0.4, 0.0, 1.0) * (1.0 - night * 0.5)
	var oc = wx_overcast
	lights = clampf(maxf(night, maxf(dusk * 0.95, oc * 0.55)), 0.0, 1.0)
	var sun_dir = Vector3(cos(ang) * 0.9, e, -0.35).normalized()
	var ldir = sun_dir
	if e < -0.02:
		ldir = -sun_dir
	sun.global_transform = Transform3D(Basis.looking_at(-ldir, Vector3.UP), Vector3.ZERO)
	var top = Color(0.17, 0.42, 0.85).lerp(Color(0.25, 0.3, 0.55), dusk).lerp(Color(0.01, 0.02, 0.07), night)
	var hor = Color(0.66, 0.8, 0.95).lerp(Color(1.0, 0.58, 0.32), dusk).lerp(Color(0.05, 0.07, 0.14), night)
	var grd = Color(0.3, 0.4, 0.3).lerp(Color(0.2, 0.2, 0.22), dusk).lerp(Color(0.02, 0.03, 0.04), night)
	var scol = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.55, 0.25), dusk)
	var daylight = 1.0 - night * 0.93
	top = top.lerp(Color(0.42, 0.46, 0.52) * daylight, oc * 0.9)
	hor = hor.lerp(Color(0.6, 0.63, 0.68) * daylight, oc * 0.92)
	hor = hor.lerp(Color(0.8, 0.83, 0.88) * daylight, wx_snow * 0.5)
	var rain_dark = 1.0 - 0.3 * wx_rain
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", hor)
	sky_mat.set_shader_parameter("ground_color", grd)
	sky_mat.set_shader_parameter("sun_dir", sun_dir)
	sky_mat.set_shader_parameter("sun_color", scol * (1.0 - oc * 0.92))
	sky_mat.set_shader_parameter("night", night)
	sky_mat.set_shader_parameter("cloud_light", (Color(1, 1, 1).lerp(Color(1.0, 0.75, 0.6), dusk).lerp(Color(0.12, 0.14, 0.22), night)) * rain_dark)
	sky_mat.set_shader_parameter("cloud_dark", (Color(0.6, 0.66, 0.78).lerp(Color(0.55, 0.38, 0.4), dusk).lerp(Color(0.04, 0.05, 0.09), night)) * rain_dark)
	if e >= -0.02:
		sun.light_color = scol
		sun.light_energy = lerpf(0.1, 1.25, clampf(e * 2.2, 0.0, 1.0)) * (1.0 - oc * 0.7)
	else:
		sun.light_color = Color(0.55, 0.65, 1.0)
		sun.light_energy = 0.2
	sun.shadow_opacity = 1.0 - oc * 0.75
	env.ambient_light_energy = 1.0 + night * 1.2 + oc * 0.5
	env.ambient_light_sky_contribution = lerpf(1.0, 0.76, night)
	env.fog_light_color = hor
	env.fog_density = 0.0007 + dusk * 0.0004 + wx_fog + fog_extra
	if building_mat != null:
		building_mat.set_shader_parameter("night", lights)
	if lamp_mat != null:
		lamp_mat.emission_energy_multiplier = 0.5 + lights * 5.0


func _make_lamp_pool():
	lamp_hum = AudioStreamPlayer3D.new()
	lamp_hum.stream = Sfx.lamp_hum_loop()
	lamp_hum.unit_size = 6.0
	lamp_hum.max_distance = 24.0
	lamp_hum.volume_db = -4.0
	lamp_hum.max_db = -3.0
	add_child(lamp_hum)
	for i in 10:
		var l = OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.55)
		l.omni_range = 24.0
		l.omni_attenuation = 1.3
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		lamp_pool.append(l)


func _update_lamps():
	if lights <= 0.35:
		for l in lamp_pool:
			l.visible = false
		lamp_last_cam = Vector3(99999, 0, 99999)
		return
	# Optimización: solo recalcula las farolas cercanas si la cámara se movió.
	var energy = 3.0 * lights
	var budget = 4 if int(Settings.data["textures"]) == 0 else lamp_pool.size()
	for i in lamp_pool.size():
		lamp_pool[i].visible = i < mini(budget, lamp_pos.size())
		lamp_pool[i].light_energy = energy
	if cam_pos.distance_squared_to(lamp_last_cam) < 9.0:
		return
	lamp_last_cam = cam_pos
	var best_d = []
	var best_p = []
	for i in lamp_pool.size():
		best_d.append(INF)
		best_p.append(Vector3.ZERO)
	for p in lamp_pos:
		var d = p.distance_squared_to(cam_pos)
		if d >= best_d[best_d.size() - 1]:
			continue
		var k = best_d.size() - 1
		while k > 0 and best_d[k - 1] > d:
			best_d[k] = best_d[k - 1]
			best_p[k] = best_p[k - 1]
			k -= 1
		best_d[k] = d
		best_p[k] = p
	for i in lamp_pool.size():
		lamp_pool[i].global_position = best_p[i] + Vector3(0, -0.4, 0)


func _update_lamp_hum():
	if menu.state != "play":
		lamp_hum.stop()
		return
	# Un solo bucle 3D sigue la lámpara encendida más cercana al oyente.
	var nearest := Vector3.INF
	var best_sq := lamp_hum.max_distance * lamp_hum.max_distance
	if not lamp_pool.is_empty() and lamp_pool[0].visible:
		var street_position: Vector3 = lamp_pool[0].global_position
		var street_sq: float = cam_pos.distance_squared_to(street_position)
		if street_sq < best_sq:
			nearest = street_position
			best_sq = street_sq
	for position in mission_lamp_positions:
		var distance_sq: float = cam_pos.distance_squared_to(position)
		if distance_sq < best_sq:
			nearest = position
			best_sq = distance_sq
	if nearest.is_finite():
		lamp_hum.global_position = nearest
		if not lamp_hum.playing:
			lamp_hum.play()
	elif lamp_hum.playing:
		lamp_hum.stop()


# ---------------------------------------------------------------- música
func _load_loop(path: String):
	var st = load(path)
	if st != null and "loop" in st:
		st.loop = true
	return st


func start_music():
	if music != null:
		return
	music = AudioStreamPlayer.new()
	music.stream = _load_loop(MENU_THEME)
	music.volume_db = -80.0
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	radio_player = AudioStreamPlayer.new()
	radio_player.volume_db = -80.0
	radio_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(radio_player)
	tune_player = AudioStreamPlayer.new()
	tune_player.stream = sounds["tune"]
	tune_player.volume_db = -14.0
	tune_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tune_player)
	radio_station = randi() % STATIONS.size()
	# main no se procesa con el árbol en pausa (menú de pausa, diario, cinemáticas): este temporizador
	# mantiene vivo el cambio entre radio y tema de menú mientras tanto.
	var music_timer = Timer.new()
	music_timer.wait_time = 0.05
	music_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	music_timer.timeout.connect(_music_tick)
	add_child(music_timer)
	music_timer.start()


func _music_tick():
	if get_tree().paused:
		_update_music(0.05)


func set_radio(on: bool):
	radio_on = on
	if on and radio_player != null and radio_player.stream == null:
		_set_station(radio_station, false)


func toggle_radio():
	if player == null or player.in_car == null or player.dead or player.cutscene or get_tree().paused:
		return
	if menu.state != "play" or (misiones != null and misiones.blocks_player_input()):
		return
	if not Settings.data["radio"]:
		msg("La radio está desactivada (Opciones > Juego)", 2.0)
		return
	var on = not bool(player.in_car.get_meta("radio_enabled", false))
	player.in_car.set_meta("radio_enabled", on)
	set_radio(on)
	msg("RADIO · " + (STATIONS[radio_station][0] if on else "Apagada"), 2.5)


func _set_station(i: int, announce := true):
	radio_station = posmod(i, STATIONS.size())
	if radio_player == null:
		return
	radio_player.stop()
	radio_player.stream = _load_loop(STATIONS[radio_station][1])
	radio_resume_position = 0.0
	radio_level = 0.0
	if radio_on and Settings.data["radio"]:
		radio_player.play(0.0)
	if announce:
		if tune_player != null and radio_on:
			tune_player.play()
		msg("RADIO · " + STATIONS[radio_station][0] + (" (apagada)" if not radio_on else ""), 2.5)


func next_station(step := 1):
	if not Settings.data["radio"]:
		msg("La radio está desactivada (Opciones > Juego)", 2.0)
		return
	_set_station(radio_station + step)


func _update_music(delta):
	if music == null:
		return
	var in_menu = menu.state not in ["play", "pause", "mission_alert"]
	var want_menu = 0.0
	var want_radio = 0.0
	if in_menu:
		want_menu = 1.0
	elif radio_on and Settings.data["radio"]:
		want_radio = 0.55
	elif menu.state == "pause":
		want_menu = 0.4
	music_level = move_toward(music_level, want_menu, delta * 0.8)
	var voice_duck:float=DialogueVoice.MUSIC_DUCK if DialogueVoice.any_playing() else 1.0
	music.volume_db = linear_to_db(maxf(music_level * Settings.data["music"] * voice_duck, 0.0001))
	if music_level <= 0.002 and music.playing:
		music.stop()
	elif music_level > 0.002 and not music.playing:
		music.play()
	radio_level = move_toward(radio_level, want_radio, delta * 1.2)
	radio_player.volume_db = linear_to_db(maxf(radio_level * Settings.data["music"] * voice_duck, 0.0001))
	if radio_level <= 0.002 and radio_player.playing:
		radio_resume_position = radio_player.get_playback_position()
		radio_player.stop()
	elif radio_level > 0.002 and not radio_player.playing:
		if radio_player.stream == null:
			_set_station(radio_station, false)
		else:
			radio_player.play(radio_resume_position)


# ---------------------------------------------------------------- destruibles y helicópteros
func spawn_destructible(kind: String, pos: Vector3, yaw := 0.0):
	var d = DestructibleScript.new()
	d.setup(self, kind, pos, yaw)
	add_child(d)
	return d


func spawn_debris(pos: Vector3, color: Color, count: int, size := 0.2, power := 5.0):
	var m = mat(color, 0.8)
	for i in count:
		var rb = RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		var sz = size * rng.randf_range(0.6, 1.3)
		var cs = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = Vector3.ONE * sz
		cs.shape = bs
		rb.add_child(cs)
		var mi = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = Vector3.ONE * sz
		mi.mesh = bm
		mi.material_override = m
		rb.add_child(mi)
		add_child(rb)
		rb.global_position = pos + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.4), rng.randf_range(-0.3, 0.3))
		var dir = Vector3(rng.randf_range(-1, 1), rng.randf_range(0.4, 1.4), rng.randf_range(-1, 1)).normalized()
		rb.linear_velocity = dir * rng.randf_range(2.0, power)
		rb.angular_velocity = Vector3(rng.randf_range(-8, 8), rng.randf_range(-8, 8), rng.randf_range(-8, 8))
		if runtime_safety!=null:runtime_safety.track(rb,"debris",RuntimeSafety.MAX_DEBRIS)
		var tw = rb.create_tween()
		tw.tween_interval(rng.randf_range(3.0, 5.0))
		tw.tween_property(mi, "scale", Vector3.ZERO, 0.6)
		tw.tween_callback(rb.queue_free)


func spawn_heli(kind: String):
	var h = HeliScript.new()
	h.setup(self, kind)
	add_child(h)
	return h


func _make_pad(pos: Vector3):
	var pad = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 8.0
	cm.bottom_radius = 8.0
	cm.height = 0.08
	cm.radial_segments = 24
	pad.mesh = cm
	pad.material_override = mat(Color(0.36, 0.37, 0.4), 0.9)
	add_child(pad)
	pad.position = pos + Vector3(0, 0.04, 0)
	var yel = mat(Color(0.95, 0.8, 0.1), 0.6, 0.0, true)
	add_box(self, pos + Vector3(-1.5, 0.09, 0), Vector3(0.8, 0.02, 5.0), yel, false)
	add_box(self, pos + Vector3(1.5, 0.09, 0), Vector3(0.8, 0.02, 5.0), yel, false)
	add_box(self, pos + Vector3(0, 0.09, 0), Vector3(3.8, 0.02, 0.8), yel, false)


func _spawn_helis():
	var h1 = spawn_heli("news")
	h1.start_patrol(200.0, 115.0, 1.0, rng.randf() * TAU)
	var h2 = spawn_heli("news")
	h2.start_patrol(270.0, 145.0, -1.0, rng.randf() * TAU)
	var pad1 = block_center(PARK.x, PARK.y) + Vector3(-22, 0, 24)
	_make_pad(pad1)
	spawn_heli("player").place_parked(pad1 + Vector3(0, 0.05, 0), 0.0)
	var pad2 = Vector3(HALF + 90.0, 0, 0)
	_make_pad(pad2)
	spawn_heli("player").place_parked(pad2 + Vector3(0, 0.05, 0), PI / 2.0)


# ---------------------------------------------------------------- clima
func weather_name() -> String:
	if weather_kind == 0 and night > 0.5:
		return "Despejado"
	return WEATHER_NAMES[weather_kind]


func _update_day_night(delta: float):
	if historia != null and historia.fixes_time():
		return
	if get_tree().paused or menu.state != "play" or weather_kind == 1:
		return
	# Dinámico incluye siempre el ciclo; en los modos fijos se respeta la casilla de Opciones.
	if dynamic or bool(Settings.data["cycle"]):
		hour = fposmod(hour + maxf(delta, 0.0) * 24.0 / DAY_LENGTH_SECONDS, 24.0)


func _pick_dynamic_weather() -> int:
	var roll = rng.randi_range(1, 100)
	var cumulative = 0
	for entry in DYNAMIC_WEATHER_WEIGHTS:
		cumulative += int(entry[1])
		if roll <= cumulative:
			return int(entry[0])
	return 4


func grip() -> float:
	return 1.0 - 0.45 * wx_wet


func move_mult() -> float:
	return 1.0 - 0.2 * wx_rain


func ai_speed_mult() -> float:
	return clampf(1.0 - 0.25 * wx_wet - 0.12 * wx_overcast, 0.5, 1.0)


## Registra una zona techada donde la lluvia y la nieve no deben verse (se admite giro de 90 grados).
func add_rain_zone(center: Vector3, half: Vector2, roof: float, yaw := 0.0):
	var c = absf(cos(yaw))
	var s = absf(sin(yaw))
	rain_zones.append([center, c * half.x + s * half.y, s * half.x + c * half.y, roof])


## Entrega a los shaders de lluvia/nieve las 6 zonas techadas más cercanas a la cámara.
func _update_precip_zones():
	if precip_mats.is_empty():
		return
	var near = []
	for z in rain_zones:
		var dx = z[0].x - cam_pos.x
		var dz = z[0].z - cam_pos.z
		near.append([dx * dx + dz * dz, z])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for m in precip_mats:
		for i in 6:
			if i < near.size() and near[i][0] < 6400.0:
				var z = near[i][1]
				m.set_shader_parameter("za%d" % i, Vector4(z[0].x, z[0].z, z[1], z[2]))
				m.set_shader_parameter("zb%d" % i, Vector4(z[3], 0, 0, 0))
			else:
				m.set_shader_parameter("za%d" % i, Vector4(0, 0, 0, 0))
				m.set_shader_parameter("zb%d" % i, Vector4(0, 0, 0, 0))


func _setup_weather_fx():
	rain_fx = CPUParticles3D.new()
	rain_fx.amount = 1400
	rain_fx.lifetime = 1.1
	rain_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_fx.emission_box_extents = Vector3(30, 0.5, 30)
	rain_fx.direction = Vector3(0.05, -1.0, 0.0)
	rain_fx.spread = 2.0
	rain_fx.initial_velocity_min = 28.0
	rain_fx.initial_velocity_max = 34.0
	rain_fx.gravity = Vector3(0, -5, 0)
	rain_fx.local_coords = false
	var bm = BoxMesh.new()
	bm.size = Vector3(0.012, 0.5, 0.012)
	rain_fx.mesh = bm
	var rm = ShaderMaterial.new()
	rm.shader = Shader.new()
	rm.shader.code = Shaders.PRECIP
	rm.set_shader_parameter("col", Color(0.75, 0.82, 0.95, 0.4))
	precip_mats.append(rm)
	rain_fx.material_override = rm
	rain_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_fx.emitting = false
	add_child(rain_fx)
	snow_fx = CPUParticles3D.new()
	snow_fx.amount = 1600
	snow_fx.lifetime = 8.0
	snow_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow_fx.emission_box_extents = Vector3(25, 0.5, 25)
	snow_fx.direction = Vector3(0, -1, 0)
	snow_fx.spread = 25.0
	snow_fx.initial_velocity_min = 1.8
	snow_fx.initial_velocity_max = 2.8
	snow_fx.gravity = Vector3.ZERO
	snow_fx.local_coords = false
	snow_fx.scale_amount_min = 0.6
	snow_fx.scale_amount_max = 1.5
	var sm = SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	sm.radial_segments = 4
	sm.rings = 2
	snow_fx.mesh = sm
	var sn = ShaderMaterial.new()
	sn.shader = Shader.new()
	sn.shader.code = Shaders.PRECIP
	sn.set_shader_parameter("col", Color(1, 1, 1, 0.9))
	precip_mats.append(sn)
	snow_fx.material_override = sn
	snow_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow_fx.emitting = false
	add_child(snow_fx)
	rain_snd = AudioStreamPlayer.new()
	rain_snd.stream = sounds["rain"]
	rain_snd.volume_db = -80.0
	add_child(rain_snd)
	wind_snd = AudioStreamPlayer.new()
	wind_snd.stream = sounds["wind"]
	wind_snd.volume_db = -80.0
	add_child(wind_snd)


func _init_weather():
	var S = Settings.data
	var w0 = clampi(int(S["weather"]), 0, 5)
	dynamic = w0 == 5
	if dynamic:
		dyn_timer = rng.randf_range(90.0, 200.0)
		w0 = _pick_dynamic_weather()
	weather_kind = w0
	var pr = WEATHER_PROFILES[w0]
	wx_cover = pr[0]
	wx_overcast = pr[1]
	wx_fog = pr[2]
	wx_rain = pr[3]
	wx_snow = pr[4]
	wx_blur = pr[5]
	wx_wet = pr[3]
	wx_snowc = pr[4]
	saved_hour = S["hour"]
	applied_hour = S["hour"]
	hour = S["hour"]
	if w0 == 1:
		hour = ATARDECER_HOUR
	_apply_time(hour)
	_weather_tick()


func _set_weather_kind(k: int):
	if k == weather_kind:
		return
	if weather_kind == 1 and not dynamic:
		hour = saved_hour
	if k == 1:
		saved_hour = hour
		hour = ATARDECER_HOUR
	weather_kind = k
	_apply_time(hour)
	if hud != null:
		msg("Clima: " + WEATHER_NAMES[k], 3.0)


func _update_weather(delta: float):
	var want = clampi(int(Settings.data["weather"]), 0, 5)
	if want < 5:
		dynamic = false
		_set_weather_kind(want)
	else:
		if not dynamic:
			dynamic = true
			dyn_timer = 0.0
		dyn_timer -= delta
		if dyn_timer <= 0.0:
			dyn_timer = rng.randf_range(90.0, 200.0)
			_set_weather_kind(_pick_dynamic_weather())
	var pr = WEATHER_PROFILES[weather_kind]
	var k = clampf(delta * 0.3, 0.0, 1.0)
	wx_cover = lerpf(wx_cover, pr[0], k)
	wx_overcast = lerpf(wx_overcast, pr[1], k)
	wx_fog = lerpf(wx_fog, pr[2], k)
	wx_blur = lerpf(wx_blur, pr[5], k)
	wx_rain = move_toward(wx_rain, pr[3], delta * 0.25)
	wx_snow = move_toward(wx_snow, pr[4], delta * 0.25)
	if wx_rain > 0.4:
		wx_wet = move_toward(wx_wet, 1.0, delta * 0.12)
	else:
		wx_wet = move_toward(wx_wet, 0.0, delta * 0.02)
	if wx_snow > 0.4:
		wx_snowc = move_toward(wx_snowc, 1.0, delta * 0.1)
	else:
		wx_snowc = move_toward(wx_snowc, 0.0, delta * 0.03)
	lightning = move_toward(lightning, 0.0, delta * 2.5)
	env.adjustment_brightness = 1.0 + lightning * 0.6
	rain_fx.global_position = cam_pos + Vector3(0, 22, 0)
	snow_fx.global_position = cam_pos + Vector3(0, 14, 0)


func _weather_tick():
	for m in [asphalt_mat, slab_mat, grass_mat, building_mat, foliage_mat, terrain_mat] + road_mats:
		if m != null:
			m.set_shader_parameter("wet", wx_wet)
			m.set_shader_parameter("snow", wx_snowc)
	sky_mat.set_shader_parameter("cover", wx_cover)
	rain_fx.emitting = wx_rain > 0.15
	snow_fx.emitting = wx_snow > 0.15
	if env != null:
		# reflejos en charcos y asfalto mojado (solo con lluvia y si los efectos de pantalla están activos)
		env.ssr_enabled = Settings.data["ssao"] and wx_wet > 0.35
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
	var S = Settings.data
	if post_rect != null:
		post_rect.visible = S["cinematic"] or wx_blur > 0.01
		var want_shader = post_blur_shader if wx_blur > 0.01 else post_clear_shader
		if post_mat.shader != want_shader:
			post_mat.shader = want_shader
		post_mat.set_shader_parameter("vignette", 0.38 if S["cinematic"] else 0.0)
		post_mat.set_shader_parameter("grain", 0.03 if S["cinematic"] else 0.0)
		post_mat.set_shader_parameter("blur", wx_blur)
	var rv = wx_rain * 0.5
	rain_snd.volume_db = linear_to_db(maxf(rv, 0.0001))
	if rv > 0.01 and not rain_snd.playing:
		rain_snd.play()
	elif rv <= 0.01 and rain_snd.playing:
		rain_snd.stop()
	var wv = wx_snow * 0.45 + wx_overcast * 0.1
	wind_snd.volume_db = linear_to_db(maxf(wv, 0.0001))
	if wv > 0.01 and not wind_snd.playing:
		wind_snd.play()
	elif wv <= 0.01 and wind_snd.playing:
		wind_snd.stop()
	if wx_rain > 0.6:
		thunder_t -= 0.25
		if thunder_t <= 0.0:
			thunder_t = rng.randf_range(14.0, 34.0)
			lightning = 1.0
			get_tree().create_timer(rng.randf_range(0.4, 2.0)).timeout.connect(_thunder)
	_apply_time(hour)


func _thunder():
	var a = rng.randf() * TAU
	play_at(sounds["thunder"], cam_pos + Vector3(cos(a) * 150.0, 30.0, sin(a) * 150.0), 6.0, 200.0)


# ---------------------------------------------------------------- guardado / checkpoints
func nearest_save(pos: Vector3, r: float):
	for sp in save_points:
		if sp.global_position.distance_to(pos) < r:
			return sp
	return null


func nearest_shop(pos: Vector3, r: float):
	for sp in shop_points:
		if sp.global_position.distance_to(pos) < r:
			return sp
	return null


## true si se puede abrir la tienda (no en menús, cinemáticas ni con el jugador muerto)
func can_open_ui() -> bool:
	if menu == null or menu.state != "play" or player == null or player.dead or not player.active:
		return false
	if player.cutscene or dead_screen or get_tree().paused:
		return false
	if misiones != null and misiones.blocks_player_input():
		return false
	if shop_ui != null and shop_ui.is_open:
		return false
	return true


func save_game(pos: Vector3, feedback := true, heal := true):
	var cfg = ConfigFile.new()
	var stored_pos:Vector3=historia.persistence_position(pos) if historia!=null else pos
	if acto_tres!=null:stored_pos=acto_tres.persistence_position(stored_pos)
	if redencion!=null:stored_pos=redencion.persistence_position(stored_pos)
	if desenlace!=null:stored_pos=desenlace.persistence_position(stored_pos)
	if introduccion!=null:stored_pos=introduccion.persistence_position(stored_pos)
	var stored_hour:float=saved_hour if weather_kind==1 else hour
	if historia!=null: stored_hour=historia.persistence_hour(stored_hour)
	if introduccion!=null:stored_hour=introduccion.persistence_hour(stored_hour)
	if desenlace!=null:stored_hour=desenlace.persistence_hour(stored_hour)
	cfg.set_value("s", "pos", stored_pos)
	cfg.set_value("s", "yaw", player.yaw)
	cfg.set_value("s", "money", money)
	cfg.set_value("s", "kills", kills)
	cfg.set_value("s", "hour", stored_hour)
	cfg.set_value("s", "armor", player.armor)
	cfg.set_value("s", "mag", player.mag)
	cfg.set_value("s", "res", player.res)
	cfg.set_value("s", "owned", player.owned)
	cfg.set_value("s", "weapon_order", player.weapon_order)
	cfg.set_value("s", "cur", player.cur)
	if misiones != null:
		cfg.set_value("misiones", "datos", misiones.serialize())
	if historia != null:
		cfg.set_value("historia", "fiesta", historia.serialize())
	if acto_tres != null:
		cfg.set_value("historia", "acto_tres", acto_tres.serialize())
	if redencion!=null:cfg.set_value("historia","redencion",redencion.serialize())
	if desenlace!=null:cfg.set_value("historia","desenlace",desenlace.serialize())
	if introduccion != null:
		cfg.set_value("historia", "introduccion", introduccion.serialize())
	cfg.set_value("partida","espacio",Settings.Slots.active_slot)
	cfg.set_value("partida","guardada_el",Time.get_unix_time_from_system())
	var save_error:Error=Settings.Slots.write_config(cfg,Settings.Slots.active_slot)
	if save_error!=OK:
		msg("No se pudo guardar la partida. El guardado anterior se conserva.",5)
		return
	checkpoint_pos = pos + Vector3(0, 0.3, 0)
	if heal:
		player.heal(100.0)
	if feedback:
		msg("Partida %d guardada · Checkpoint establecido"%Settings.Slots.active_slot, 3.0)
		play_at(sounds["pickup"], pos, 0.0, 10.0)


func _apply_save():
	if runtime_safety!=null:runtime_safety.clear_pending()
	var cfg:ConfigFile=Settings.Slots.read_config(Settings.Slots.active_slot)
	if cfg==null:
		msg("No se pudo cargar este espacio de partida.",4)
		return
	if introduccion!=null:introduccion.cancel()
	if desenlace!=null:desenlace.restore({})
	if redencion!=null:redencion.restore({})
	if player.in_car!=null:player._exit_car()
	player.velocity=Vector3.ZERO
	var pos = cfg.get_value("s", "pos", spawn_point)
	checkpoint_pos = pos + Vector3(0, 0.3, 0)
	player.global_position = checkpoint_pos
	player.yaw = cfg.get_value("s", "yaw", 0.0)
	money = cfg.get_value("s", "money", 500)
	kills = cfg.get_value("s", "kills", 0)
	player.armor = cfg.get_value("s", "armor", 0.0)
	var mg = cfg.get_value("s", "mag", [])
	var rs = cfg.get_value("s", "res", [])
	for i in mini(mg.size(), player.mag.size()):
		player.mag[i] = mg[i]
	for i in mini(rs.size(), player.res.size()):
		player.res[i] = rs[i]
	var ow = cfg.get_value("s", "owned", [])
	for i in mini(ow.size(), player.owned.size()):
		player.owned[i] = bool(ow[i])
	player.owned[0] = true
	player.restore_weapon_order(cfg.get_value("s", "weapon_order", []))
	player.clamp_ammo()
	# Una partida cargada también empieza con las manos libres.
	player.holster_weapon()
	if weather_kind != 1:
		hour = cfg.get_value("s", "hour", hour)
		_apply_time(hour)
	if misiones != null:
		misiones.restore(cfg.get_value("misiones", "datos", {}))
	if historia != null:
		historia.restore(cfg.get_value("historia", "fiesta", {}))
	if acto_tres != null:
		acto_tres.restore(cfg.get_value("historia", "acto_tres", {}))
	if redencion!=null:redencion.restore(cfg.get_value("historia","redencion",{}))
	if desenlace!=null:desenlace.restore(cfg.get_value("historia","desenlace",{}))
	if introduccion != null:
		introduccion.restore(cfg.get_value("historia", "introduccion", {}))
	msg("Partida %d cargada desde el último checkpoint"%Settings.Slots.active_slot, 3.0)


# ---------------------------------------------------------------- taller
func _check_repair():
	var car = player.in_car
	if car == null or car.get("is_heli") == true or car.dead or repair_cd > 0.0:
		return
	if absf(car.speed) > 9.0:
		return
	for z in repair_zones:
		var d = car.global_position - z[0]
		if absf(d.x) < z[1].x and absf(d.z) < z[1].y:
			repair_cd = 8.0
			_do_repair(car)
			return


func _do_repair(car):
	var cost = 0
	if money >= 100:
		cost = 100
	var text = "Vehículo reparado" if bool(car.get_meta("keep_mission_color", false)) else "Vehículo reparado y repintado"
	if wanted() > 0 and money - cost >= 300:
		cost += 300
		heat = 0.0
		text += " · Policía despistada"
	money -= cost
	car.repair()
	msg("%s (-$%d)" % [text, cost], 3.5)
	play_at(sounds["pickup"], car.global_position, 0.0, 12.0)


# ---------------------------------------------------------------- zonas, bases y pandillas
func _blocked(pos: Vector3) -> bool:
	for z in no_build:
		if pos.distance_to(z[0]) < z[1]:
			return true
	return false


func make_pad(pos: Vector3):
	_make_pad(pos)


func spawn_faction(faction: String, home: Vector3, in_park: bool, roam := 28.0, start = null):
	return spawn_npc(home, false, in_park, start, faction, roam)


func spawn_parked_at(pos: Vector3, yaw: float, col: Color, sport := false, ambient := true):
	var car = CarScript.new()
	car.setup(col, self)
	add_child(car)
	car.position = pos + Vector3(0, 0.05, 0)
	car.rotation.y = yaw
	if sport:
		car.max_speed = 44.0
	if ambient and population != null:
		population.register_car(car)
	return car


func alert_faction(fac: String, pos: Vector3, r: float):
	for n in get_tree().get_nodes_in_group(fac):
		if n.mode == "wander" and n.global_position.distance_to(pos) < r:
			n.mode = "chase"
			n.alert_t = 12.0
	if fac == "rival" and rival_msg_cd <= 0.0:
		rival_msg_cd = 20.0
		msg("¡Pandilleros rivales te vieron!", 3.0)


func _build_estates():
	var strip = mat(Color(0.16, 0.16, 0.17), 0.9)
	var bc = Vector3(-380, 0, -80)
	WorldExtra.base(self, bc)
	var mc = Vector3(405, 0, 120)
	WorldExtra.mansion(self, mc)
	WorldExtra.suburb(self, Vector3(440, 0, -430))
	ActThreePlaces.family_house(self)
	RedemptionPlaces.build(self)
	WorldExtra.small_house(self, Vector3(150, 0, -350), PI, Color(0.6, 0.7, 0.8))
	WorldExtra.small_house(self, Vector3(-70, 0, 350), 0.0, Color(0.75, 0.6, 0.6))


func _spawn_gangs():
	for b in [Vector2i(1, 1), Vector2i(5, 1), Vector2i(1, 5)]:
		var c = block_center(b.x, b.y)
		markers.append([c, Color(1.0, 0.15, 0.15), "rival"])
		for k in 6:
			spawn_faction("rival", c, false)
