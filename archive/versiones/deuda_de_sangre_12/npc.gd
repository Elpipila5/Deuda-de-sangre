extends CharacterBody3D
## Peatones y policías: humanoides articulados con animación procedural.

static var _meshes = {}
static var _civil_model_index := 0
static var _rival_model_index := 0
const CIVIL_MODELS = ["npc men.glb", "nuevos/civil_mujer.glb"]
const RIVAL_MODELS = ["npc gangsta woman.glb", "nuevos/rival_hombre.glb"]

# ---- Ragdoll -------------------------------------------------------------
# Máximo de cadáveres con ragdoll activos a la vez (cada uno son ~13 cuerpos
# físicos). Al pasar el límite se elimina el más antiguo.
const MAX_RAGDOLLS := 8
const RAGDOLL_LIFETIME := 12.0
static var _corpses: Array = []
# Nombres alternativos entre rigs (npc men / gangsta / tornillo -> personaje 1 / 2).
const RAGDOLL_ALT := {"Spine01": "Spine1", "neck": "Neck", "head_end": "HeadTop_End"}
# hueso: [hueso donde termina el segmento, radio, masa, swing (grados), twist (grados)]
const RAGDOLL_BONES := {
	"Hips": ["Spine01", 0.13, 10.0, 0.0, 0.0],
	"Spine01": ["neck", 0.14, 14.0, 35.0, 25.0],
	"Head": ["head_end", 0.10, 4.0, 45.0, 35.0],
	"LeftArm": ["LeftForeArm", 0.05, 2.0, 70.0, 40.0],
	"LeftForeArm": ["LeftHand", 0.045, 1.5, 55.0, 25.0],
	"RightArm": ["RightForeArm", 0.05, 2.0, 70.0, 40.0],
	"RightForeArm": ["RightHand", 0.045, 1.5, 55.0, 25.0],
	"LeftUpLeg": ["LeftLeg", 0.08, 7.0, 60.0, 25.0],
	"LeftLeg": ["LeftFoot", 0.06, 4.0, 50.0, 15.0],
	"LeftFoot": ["LeftToeBase", 0.045, 1.0, 30.0, 15.0],
	"RightUpLeg": ["RightLeg", 0.08, 7.0, 60.0, 25.0],
	"RightLeg": ["RightFoot", 0.06, 4.0, 50.0, 15.0],
	"RightFoot": ["RightToeBase", 0.045, 1.0, 30.0, 15.0],
}

var game
var cop = false
var faction = "civ"   # civ, cop, rival, ally
var roam = 28.0
var alert_t = 0.0
var sight_cd = 0.0
var mode = "wander"   # wander, flee, chase, handsup, dead
var home = Vector3.ZERO
var in_park = false
var t = 0.0
var dir_sign = 1.0
var target = Vector3.ZERO
var flee_from = Vector3.ZERO
var flee_t = 0.0
var handsup_t = 0.0
var health = 40.0
var shoot_cd = 1.0
var stuck_t = 0.0
var side_t = 0.0
var side_sign = 1.0
var wait_t = 0.0
var idle_kind = 0     # 0 nada, 1 celular, 2 mirar alrededor
var mugged = false
var walk_speed = 1.5
var cur_speed = 0.0
var phase = 0.0
var life = 0.0
var seed_v = 0.0
var flinch = 0.0
var last_dmg = 0.0
var near = true
# articulaciones
var vis
var model_visual = null
var hips
var spine
var headp
var th_l
var th_r
var sh_l
var sh_r
var ua_l
var ua_r
var fa_l
var fa_r


static func _get_mesh(key: String) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var m
	if key == "thigh":
		m = CapsuleMesh.new()
		m.radius = 0.078
		m.height = 0.5
	elif key == "shin":
		m = CapsuleMesh.new()
		m.radius = 0.06
		m.height = 0.48
	elif key == "uarm":
		m = CapsuleMesh.new()
		m.radius = 0.048
		m.height = 0.32
	elif key == "farm":
		m = CapsuleMesh.new()
		m.radius = 0.04
		m.height = 0.3
	elif key == "torso":
		m = CapsuleMesh.new()
		m.radius = 0.16
		m.height = 0.62
	elif key == "sphere":
		m = SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
	elif key == "neck":
		m = CylinderMesh.new()
		m.top_radius = 0.05
		m.bottom_radius = 0.055
		m.height = 0.1
	elif key == "cyl":
		m = CylinderMesh.new()
		m.top_radius = 0.5
		m.bottom_radius = 0.5
		m.height = 1.0
	else:
		m = BoxMesh.new()
		m.size = Vector3.ONE
	if m is CapsuleMesh or m is SphereMesh or m is CylinderMesh:
		m.radial_segments = 8
		m.rings = 4
	_meshes[key] = m
	return m


func _mi(parent: Node, key: String, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = _get_mesh(key)
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	mi.visibility_range_end = 110.0
	parent.add_child(mi)
	return mi


func _pivot(parent: Node, pos: Vector3) -> Node3D:
	var p = Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p


func setup(g, home_pos: Vector3, is_cop: bool, park: bool, start = null, fac := "", roam_r := 28.0):
	game = g
	home = home_pos
	faction = "civ"
	if is_cop:
		faction = "cop"
	elif fac != "":
		faction = fac
	cop = (faction == "cop")
	roam = roam_r
	in_park = park
	seed_v = randf() * 100.0
	walk_speed = randf_range(1.2, 1.7)
	collision_layer = 4
	collision_mask = 1 | 2
	add_to_group("npc")
	var cs = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	if cop:
		add_to_group("cop")
		health = 80.0
		mode = "chase"
	elif faction == "rival":
		add_to_group("rival")
		health = 70.0
	elif faction == "ally":
		add_to_group("ally")
		health = 120.0
	# Optimización: el cuerpo procedural (≈35 mallas) solo se construye si no hay modelo GLB.
	if cop:
		_build_body()
	elif not _install_npc_model():
		_build_body()
	dir_sign = 1.0 if randf() < 0.5 else -1.0
	if park:
		position = home + Vector3(randf_range(-roam, roam), 0.05, randf_range(-roam, roam))
		if start != null:
			position = Vector3(start.x, 0.05, start.z)
	else:
		if start != null:
			t = game.ring_t(Vector2(start.x - home.x, start.z - home.z))
		else:
			t = randf() * 8.0 * game.RING
		position = game.ring_point(home, t) + Vector3(0, 0.05, 0)
	rotation.y = randf() * TAU
	_next_target()


func _build_body():
	var skins = [Color(0.96, 0.8, 0.68), Color(0.85, 0.65, 0.5), Color(0.66, 0.46, 0.33), Color(0.45, 0.3, 0.22), Color(0.3, 0.2, 0.15)]
	var hairs = [Color(0.05, 0.04, 0.04), Color(0.2, 0.12, 0.07), Color(0.4, 0.26, 0.12), Color(0.78, 0.6, 0.3), Color(0.6, 0.6, 0.62), Color(0.5, 0.17, 0.08)]
	var swat = false
	var female = randf() < 0.5
	var skin = game.mat(skins[randi() % skins.size()], 0.85)
	var hair = game.mat(hairs[randi() % hairs.size()], 0.8)
	var top_c = Color.from_hsv(randf(), randf_range(0.25, 0.8), randf_range(0.45, 0.95))
	var bottom_c = Color.from_hsv(randf_range(0.55, 0.68), randf_range(0.3, 0.7), randf_range(0.2, 0.5))
	if randf() < 0.3:
		bottom_c = Color.from_hsv(randf(), 0.2, randf_range(0.15, 0.7))
	var top_type = randi() % 4
	var bottom_type = randi() % 3
	var shoe_c = [Color(0.9, 0.9, 0.9), Color(0.08, 0.08, 0.08), Color(0.3, 0.18, 0.1), Color(0.7, 0.15, 0.15)][randi() % 4]
	if cop:
		female = randf() < 0.2
		swat = game.wanted() >= 4
		top_c = Color(0.09, 0.13, 0.27) if not swat else Color(0.07, 0.09, 0.15)
		bottom_c = Color(0.05, 0.07, 0.14) if not swat else Color(0.05, 0.06, 0.1)
		top_type = 1
		bottom_type = 2
		shoe_c = Color(0.03, 0.03, 0.035)
	elif faction == "rival":
		female = randf() < 0.15
		top_c = Color(0.5, 0.04, 0.04)
		bottom_c = Color(0.06, 0.06, 0.07)
		top_type = 2
		bottom_type = 2
		shoe_c = Color(0.05, 0.05, 0.05)
	elif faction == "ally":
		female = randf() < 0.3
		top_c = Color(0.06, 0.4, 0.5)
		bottom_c = Color(0.35, 0.3, 0.2)
		top_type = 2
		bottom_type = 0
		shoe_c = Color(0.1, 0.1, 0.1)
	var shirt = game.mat(top_c, 0.9)
	var pants = game.mat(bottom_c, 0.9)
	var shoes = game.mat(shoe_c, 0.7)
	var sleeve_up = shirt
	var sleeve_low = shirt
	if top_type == 0:
		sleeve_low = skin
	elif top_type == 3:
		sleeve_up = skin
		sleeve_low = skin
	elif top_type == 2:
		var jc = game.mat(top_c.darkened(0.35), 0.8)
		shirt = jc
		sleeve_up = jc
		sleeve_low = jc
	var leg_up = pants
	var leg_low = pants
	if bottom_type == 1:
		leg_low = skin
	var h = randf_range(0.93, 1.07)
	var w = randf_range(0.95, 1.08)
	if female:
		h *= 0.95
	vis = Node3D.new()
	vis.scale = Vector3(w, h, w)
	add_child(vis)
	hips = _pivot(vis, Vector3(0, 0.93, 0))
	var hip_w = 1.12 if female else 1.0
	_mi(hips, "sphere", Vector3(0, 0, 0), pants, Vector3(0.32 * hip_w, 0.24, 0.22))
	spine = _pivot(hips, Vector3.ZERO)
	var sh_w = 0.9 if female else 1.08
	_mi(spine, "torso", Vector3(0, 0.27, 0), shirt, Vector3(1.15 * sh_w, 1.0, 0.72))
	_mi(spine, "neck", Vector3(0, 0.62, 0), skin)
	headp = _pivot(spine, Vector3(0, 0.66, 0))
	_mi(headp, "sphere", Vector3(0, 0.1, 0), skin, Vector3(0.21, 0.25, 0.23))
	# cara
	var dark = game.mat(Color(0.03, 0.03, 0.04), 0.4)
	_mi(headp, "sphere", Vector3(-0.04, 0.115, -0.105), dark, Vector3(0.028, 0.02, 0.014))
	_mi(headp, "sphere", Vector3(0.04, 0.115, -0.105), dark, Vector3(0.028, 0.02, 0.014))
	# pelo / gorra
	var style = randi() % 5
	if cop:
		style = 8 if swat else 9
	if style == 8:
		# casco táctico (búsqueda de 4+ estrellas)
		var helm = game.mat(Color(0.05, 0.06, 0.08), 0.5, 0.2)
		_mi(headp, "sphere", Vector3(0, 0.15, 0.01), helm, Vector3(0.27, 0.24, 0.29))
		_mi(headp, "box", Vector3(0, 0.1, -0.125), helm, Vector3(0.23, 0.03, 0.04))
		_mi(headp, "box", Vector3(0, 0.205, -0.01), game.mat(Color(0.9, 0.75, 0.2), 0.4, 0.5), Vector3(0.1, 0.012, 0.16))
	elif style == 9:
		# gorra de plato de policía: copa, banda, visera y placa dorada
		var cap_m = game.mat(Color(0.04, 0.06, 0.16), 0.6)
		var band = game.mat(Color(0.02, 0.02, 0.04), 0.5)
		var gold = game.mat(Color(0.95, 0.8, 0.25), 0.3, 0.8)
		_mi(headp, "cyl", Vector3(0, 0.2, 0), cap_m, Vector3(0.25, 0.09, 0.25))
		_mi(headp, "cyl", Vector3(0, 0.245, 0), cap_m, Vector3(0.28, 0.03, 0.28))
		_mi(headp, "cyl", Vector3(0, 0.16, 0), band, Vector3(0.256, 0.035, 0.256))
		var vz = _mi(headp, "box", Vector3(0, 0.15, -0.14), band, Vector3(0.21, 0.012, 0.13))
		vz.rotation.x = 0.18
		_mi(headp, "box", Vector3(0, 0.205, -0.127), gold, Vector3(0.045, 0.05, 0.012))
	elif style == 0:
		pass   # calvo
	else:
		_mi(headp, "sphere", Vector3(0, 0.14, 0.015), hair, Vector3(0.235, 0.2, 0.25))
		if female and style >= 2:
			_mi(headp, "sphere", Vector3(0, -0.02, 0.07), hair, Vector3(0.2, 0.42, 0.14))
	if not cop and randf() < 0.15:
		var capc = game.mat(Color.from_hsv(randf(), 0.6, 0.7), 0.8)
		_mi(headp, "cyl", Vector3(0, 0.205, 0), capc, Vector3(0.245, 0.08, 0.245))
		_mi(headp, "box", Vector3(0, 0.175, -0.13), capc, Vector3(0.22, 0.015, 0.12))
	if randf() < (0.65 if cop else 0.22):
		_mi(headp, "box", Vector3(0, 0.12, -0.108), dark, Vector3(0.2, 0.04, 0.02))
	if faction == "rival":
		var bd = game.mat(Color(0.75, 0.03, 0.03), 0.8)
		_mi(headp, "cyl", Vector3(0, 0.17, 0), bd, Vector3(0.245, 0.06, 0.245))
		_mi(headp, "box", Vector3(0, 0.06, -0.1), bd, Vector3(0.2, 0.09, 0.03))
	elif faction == "ally":
		var tc = game.mat(Color(0.04, 0.35, 0.45), 0.8)
		_mi(headp, "cyl", Vector3(0, 0.2, 0), tc, Vector3(0.25, 0.09, 0.25))
		_mi(headp, "box", Vector3(0, 0.17, -0.13), tc, Vector3(0.22, 0.015, 0.12))
	if cop:
		_cop_torso_gear()
	elif randf() < 0.18:
		_mi(spine, "box", Vector3(0, 0.3, 0.18), game.mat(Color.from_hsv(randf(), 0.5, 0.45), 0.9), Vector3(0.27, 0.36, 0.14))
	# brazos
	var sx = 0.22 * sh_w
	ua_l = _pivot(spine, Vector3(-sx, 0.5, 0))
	_mi(ua_l, "uarm", Vector3(0, -0.14, 0), sleeve_up)
	fa_l = _pivot(ua_l, Vector3(0, -0.29, 0))
	_mi(fa_l, "farm", Vector3(0, -0.13, 0), sleeve_low)
	_mi(fa_l, "sphere", Vector3(0, -0.29, 0), skin, Vector3(0.09, 0.1, 0.09))
	ua_r = _pivot(spine, Vector3(sx, 0.5, 0))
	_mi(ua_r, "uarm", Vector3(0, -0.14, 0), sleeve_up)
	fa_r = _pivot(ua_r, Vector3(0, -0.29, 0))
	_mi(fa_r, "farm", Vector3(0, -0.13, 0), sleeve_low)
	_mi(fa_r, "sphere", Vector3(0, -0.29, 0), skin, Vector3(0.09, 0.1, 0.09))
	if faction != "civ":
		var gun = game.mat(Color(0.08, 0.08, 0.09), 0.4, 0.8)
		_mi(fa_r, "box", Vector3(0, -0.33, -0.09), gun, Vector3(0.05, 0.1, 0.22))
	# piernas
	th_l = _pivot(hips, Vector3(-0.095 * hip_w, -0.02, 0))
	_mi(th_l, "thigh", Vector3(0, -0.22, 0), leg_up)
	sh_l = _pivot(th_l, Vector3(0, -0.44, 0))
	_mi(sh_l, "shin", Vector3(0, -0.22, 0), leg_low)
	_mi(sh_l, "box", Vector3(0, -0.44, -0.05), shoes, Vector3(0.11, 0.07, 0.27))
	th_r = _pivot(hips, Vector3(0.095 * hip_w, -0.02, 0))
	_mi(th_r, "thigh", Vector3(0, -0.22, 0), leg_up)
	sh_r = _pivot(th_r, Vector3(0, -0.44, 0))
	_mi(sh_r, "shin", Vector3(0, -0.22, 0), leg_low)
	_mi(sh_r, "box", Vector3(0, -0.44, -0.05), shoes, Vector3(0.11, 0.07, 0.27))
	if cop:
		_cop_limb_gear()


## Chaleco táctico, cinturón con equipo, placa, radio y rótulo POLICÍA en la espalda.
func _cop_torso_gear() -> void:
	var swat = game.wanted() >= 4
	var vest = game.mat(Color(0.03, 0.035, 0.05) if swat else Color(0.04, 0.05, 0.09), 0.85)
	var strap = game.mat(Color(0.015, 0.015, 0.02), 0.9)
	var gold = game.mat(Color(0.95, 0.8, 0.25), 0.3, 0.8)
	var yel = game.mat(Color(0.95, 0.85, 0.15), 0.5)
	var white = game.mat(Color(0.9, 0.9, 0.92), 0.6)
	var leather = game.mat(Color(0.03, 0.03, 0.035), 0.55, 0.2)
	# chaleco: placas delantera y trasera + hombreras
	_mi(spine, "box", Vector3(0, 0.3, 0), vest, Vector3(0.4, 0.4, 0.27))
	_mi(spine, "box", Vector3(-0.17, 0.5, 0), strap, Vector3(0.07, 0.06, 0.25))
	_mi(spine, "box", Vector3(0.17, 0.5, 0), strap, Vector3(0.07, 0.06, 0.25))
	# placa dorada y portanombre en el pecho
	_mi(spine, "box", Vector3(-0.1, 0.4, -0.138), gold, Vector3(0.055, 0.065, 0.01))
	_mi(spine, "box", Vector3(0.1, 0.4, -0.138), white, Vector3(0.09, 0.025, 0.01))
	# bolsillos de cargadores y banda reflectante
	_mi(spine, "box", Vector3(-0.08, 0.2, -0.145), strap, Vector3(0.07, 0.09, 0.04))
	_mi(spine, "box", Vector3(0.08, 0.2, -0.145), strap, Vector3(0.07, 0.09, 0.04))
	_mi(spine, "box", Vector3(0, 0.3, -0.139), yel, Vector3(0.36, 0.018, 0.005))
	# radio en el hombro izquierdo con antena y micrófono
	_mi(spine, "box", Vector3(-0.15, 0.43, -0.145), leather, Vector3(0.05, 0.09, 0.035))
	_mi(spine, "box", Vector3(-0.16, 0.51, -0.145), leather, Vector3(0.01, 0.09, 0.01))
	# cinturón con hebilla, linterna y esposas
	_mi(spine, "box", Vector3(0, 0.02, 0), leather, Vector3(0.39, 0.065, 0.26))
	_mi(spine, "box", Vector3(0, 0.02, -0.132), gold, Vector3(0.04, 0.04, 0.01))
	var fl = _mi(spine, "cyl", Vector3(-0.2, 0.0, 0.0), strap, Vector3(0.04, 0.15, 0.04))
	fl.rotation.z = 0.12
	_mi(spine, "box", Vector3(0.16, 0.0, 0.14), strap, Vector3(0.07, 0.06, 0.04))
	# rótulo POLICÍA en la espalda
	var lb = Label3D.new()
	lb.text = "POLICÍA"
	lb.font_size = 48
	lb.pixel_size = 0.0024
	lb.modulate = Color(0.98, 0.9, 0.2)
	lb.outline_size = 0
	lb.double_sided = false
	lb.no_depth_test = false
	lb.position = Vector3(0, 0.33, 0.137)
	lb.visibility_range_end = 35.0
	spine.add_child(lb)


## Guantes, parches, funda de pistola y botas.
func _cop_limb_gear() -> void:
	var glove = game.mat(Color(0.03, 0.03, 0.035), 0.7)
	var gold = game.mat(Color(0.95, 0.8, 0.25), 0.3, 0.7)
	var leather = game.mat(Color(0.03, 0.03, 0.035), 0.55, 0.2)
	for fa in [fa_l, fa_r]:
		_mi(fa, "sphere", Vector3(0, -0.29, 0), glove, Vector3(0.1, 0.11, 0.1))
	for ua in [ua_l, ua_r]:
		var sgn = -1.0 if ua == ua_l else 1.0
		_mi(ua, "box", Vector3(sgn * 0.045, -0.1, 0), gold, Vector3(0.01, 0.05, 0.05))
	# funda de pistola en el muslo derecho
	_mi(th_r, "box", Vector3(0.085, -0.14, 0.0), leather, Vector3(0.05, 0.2, 0.1))
	_mi(th_r, "box", Vector3(0.085, -0.03, 0.0), game.mat(Color(0.08, 0.08, 0.09), 0.4, 0.7), Vector3(0.045, 0.05, 0.08))
	# botas altas
	_mi(sh_l, "box", Vector3(0, -0.36, 0), leather, Vector3(0.1, 0.17, 0.115))
	_mi(sh_r, "box", Vector3(0, -0.36, 0), leather, Vector3(0.1, 0.17, 0.115))


# ------------------------------------------------------------------ comportamiento
func _install_npc_model() -> bool:
	# Los personajes especiales no forman parte de la población aleatoria.
	# Policía conserva temporalmente su representación propia hasta tener un modelo policial.
	if faction == "cop":
		return false
	var chosen := ""
	if faction == "rival":
		chosen = RIVAL_MODELS[_rival_model_index % RIVAL_MODELS.size()]
		_rival_model_index += 1
	elif faction == "ally":
		chosen = "npc gangsta woman.glb"
	elif faction == "civ":
		chosen = CIVIL_MODELS[_civil_model_index % CIVIL_MODELS.size()]
		_civil_model_index += 1
	else:
		return false
	return _load_model(chosen)


func _load_model(file: String) -> bool:
	var mv = Node3D.new()
	mv.set_script(load("res://characters/character_visual.gd"))
	mv.name = "NPCVisual"
	add_child(mv)
	mv.initialize("res://characters/" + file)
	if not mv.is_ready():
		mv.queue_free()
		return false
	if model_visual != null:
		model_visual.queue_free()
	model_visual = mv
	if vis != null:
		vis.visible = false
	return true


## Cambia el modelo 3D de este personaje (por ejemplo, jefes de misión con otro aspecto).
func set_model(file: String) -> void:
	_load_model(file)


func _next_target():
	idle_kind = 0
	if in_park:
		target = home + Vector3(randf_range(-roam, roam), 0.0, randf_range(-roam, roam))
		return
	var side_len = 2.0 * game.RING
	if randf() < 0.15:
		dir_sign = -dir_sign
	var step = randf_range(6.0, 22.0)
	var base = t
	if dir_sign < 0.0:
		base = t - 0.01
	var k0 = floorf(base / side_len)
	var t2 = t + dir_sign * step
	var bound = k0 * side_len
	if dir_sign > 0.0:
		bound = (k0 + 1.0) * side_len
		if t2 > bound:
			t2 = bound
	else:
		if t2 < bound:
			t2 = bound
	t = t2
	target = game.ring_point(home, t)


func _rehome():
	home = game.block_center_at(global_position)
	in_park = game.is_park_at(home)
	t = game.ring_t(Vector2(global_position.x - home.x, global_position.z - home.z))
	_next_target()


func scare(from_pos: Vector3):
	if mode == "dead" or mode == "handsup" or faction != "civ":
		return
	mode = "flee"
	flee_from = from_pos
	flee_t = randf_range(4.0, 8.0)


func mug() -> int:
	if mode == "dead" or faction != "civ" or mugged:
		return -1
	mugged = true
	mode = "handsup"
	handsup_t = 1.7
	flee_from = game.player.global_position
	return randi_range(20, 180)


func retire():
	if not cop:
		return
	cop = false
	remove_from_group("cop")
	in_park = true
	home = global_position
	mode = "wander"
	_next_target()
	get_tree().create_timer(12.0).timeout.connect(queue_free)


func take_damage(dmg, from_pos = Vector3.ZERO, by_player = false):
	if mode == "dead":
		return
	health -= dmg
	last_dmg = dmg
	flinch = 1.0
	if health <= 0.0:
		_die(by_player, from_pos)
		return
	if faction == "civ":
		mode = "wander"
		scare(from_pos)
	elif faction == "cop":
		if by_player:
			game.add_heat(0.05)
	elif faction == "rival":
		if mode != "chase":
			mode = "chase"
			alert_t = 12.0
			game.alert_faction("rival", global_position, 40.0)


func _die(by_player, from_pos):
	mode = "dead"
	remove_from_group("npc")
	remove_from_group("cop")
	remove_from_group("rival")
	remove_from_group("ally")
	collision_layer = 0
	collision_mask = 0
	var prev_vel := velocity
	velocity = Vector3.ZERO
	# Si el NPC tiene modelo GLB con esqueleto, muere como ragdoll físico.
	var sim: PhysicalBoneSimulator3D = null
	if model_visual != null:
		sim = _build_ragdoll()
	if sim != null:
		_launch_ragdoll(sim, prev_vel, from_pos)
		_register_corpse()
		get_tree().create_timer(RAGDOLL_LIFETIME).timeout.connect(_fade_corpse)
	elif model_visual != null:
		# Respaldo (esqueleto no compatible): caída procedural aleatoria.
		if model_visual.animation_player != null:
			model_visual.animation_player.stop()
		var fall_type := randi_range(0, 3)
		var fall_rotation := Vector3.ZERO
		match fall_type:
			0:
				fall_rotation.x = PI * 0.5
			1:
				fall_rotation.x = -PI * 0.5
			2:
				fall_rotation.z = PI * 0.5
			_:
				fall_rotation.z = -PI * 0.5
		var fall_tween := create_tween()
		fall_tween.set_parallel(true)
		fall_tween.tween_property(model_visual, "rotation", fall_rotation, randf_range(0.45, 0.75)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall_tween.tween_property(model_visual, "position:y", 0.85, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall_tween.set_parallel(false)
		fall_tween.tween_interval(10.0)
		fall_tween.tween_property(model_visual, "position:y", -1.2, 1.5)
		fall_tween.tween_callback(queue_free)
	elif vis != null:
		# Policías (modelo procedural, sin esqueleto).
		var fall_tween2 := create_tween()
		fall_tween2.tween_property(vis, "rotation:x", [PI * 0.5, -PI * 0.5][randi_range(0, 1)], 0.6)
		fall_tween2.tween_interval(10.0)
		fall_tween2.tween_property(vis, "position:y", -1.2, 1.5)
		fall_tween2.tween_callback(queue_free)
	game.on_npc_killed(self, by_player)

# ------------------------------------------------------------------ ragdoll
## Busca un hueso por nombre ignorando prefijos tipo "smartrig:" y usando
## el nombre alternativo del otro rig si hace falta. Devuelve su índice o -1.
func _rag_find(skel: Skeleton3D, bone_name: String) -> int:
	var wanted: Array = [bone_name]
	if RAGDOLL_ALT.has(bone_name):
		wanted.append(RAGDOLL_ALT[bone_name])
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		var colon := n.rfind(":")
		if colon >= 0:
			n = n.substr(colon + 1)
		if n in wanted:
			return i
	return -1


func _build_ragdoll() -> PhysicalBoneSimulator3D:
	var skel: Skeleton3D = null
	for n in model_visual.find_children("*", "Skeleton3D", true, false):
		skel = n
		break
	if skel == null:
		return null
	# Comprobar que el rig es compatible antes de tocar nada.
	var valid := 0
	for bone_name in RAGDOLL_BONES:
		if _rag_find(skel, bone_name) >= 0 and _rag_find(skel, RAGDOLL_BONES[bone_name][0]) >= 0:
			valid += 1
	if valid < 8:
		return null
	# Detener la animación para que no pelee con la física.
	if model_visual.animation_player != null:
		model_visual.animation_player.active = false
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	skel.add_child(sim)
	for bone_name in RAGDOLL_BONES:
		var cfg: Array = RAGDOLL_BONES[bone_name]
		var bi := _rag_find(skel, bone_name)
		var ei := _rag_find(skel, cfg[0])
		if bi < 0 or ei < 0:
			continue
		# Vector del hueso al extremo del segmento, en el espacio local del hueso.
		var g_b := skel.get_bone_global_rest(bi)
		var g_e := skel.get_bone_global_rest(ei)
		var seg: Vector3 = g_b.basis.inverse() * (g_e.origin - g_b.origin)
		var seg_len := seg.length()
		if seg_len < 0.01:
			continue
		var radius: float = cfg[1]
		var cap := CapsuleShape3D.new()
		cap.radius = radius
		cap.height = maxf(seg_len, radius * 2.0 + 0.02)
		var dir := seg / seg_len
		var shape_basis := Basis()
		if dir.dot(Vector3.UP) < -0.999:
			shape_basis = Basis(Vector3.RIGHT, PI)
		else:
			shape_basis = Basis(Quaternion(Vector3.UP, dir))
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + String(bone_name)
		sim.add_child(pb)
		pb.bone_name = skel.get_bone_name(bi)
		pb.mass = cfg[2]
		pb.collision_layer = 0   # nada choca con el cadáver...
		pb.collision_mask = 1    # ...y él solo choca con el mundo (suelo, edificios)
		pb.friction = 0.9
		pb.linear_damp = 0.4
		pb.angular_damp = 3.0
		if bone_name == "Spine01" or bone_name == "Head":
			pb.set_meta("rag_push", true)
		if bone_name != "Hips":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			pb.set("joint_constraints/swing_span", cfg[3])
			pb.set("joint_constraints/twist_span", cfg[4])
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.transform = Transform3D(shape_basis, seg * 0.5)
		pb.add_child(cs)
	return sim


func _launch_ragdoll(sim: PhysicalBoneSimulator3D, prev_vel: Vector3, from_pos: Vector3) -> void:
	# Esperar un frame de física para que los cuerpos y las uniones estén listos.
	await get_tree().physics_frame
	if not is_instance_valid(sim) or not is_inside_tree():
		return
	sim.physical_bones_start_simulation()
	# Empujón: lejos del origen del daño (bala, explosión, coche) + inercia del NPC.
	var push := Vector3.ZERO
	var away := global_position - from_pos
	away.y = 0.0
	if from_pos != Vector3.ZERO and away.length() > 0.1:
		push = away.normalized() * clampf(2.0 + last_dmg * 0.05, 2.0, 7.0)
	push += Vector3.UP * 1.0
	var base_v := prev_vel * 0.9 + push
	for pb in sim.get_children():
		if pb is PhysicalBone3D:
			pb.apply_central_impulse(base_v * pb.mass)
			if pb.has_meta("rag_push"):
				pb.apply_central_impulse(push * pb.mass * 0.5)


func _register_corpse() -> void:
	_corpses = _corpses.filter(func(c): return is_instance_valid(c))
	_corpses.append(self)
	while _corpses.size() > MAX_RAGDOLLS:
		var old = _corpses.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func _fade_corpse() -> void:
	if not is_instance_valid(self) or model_visual == null:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	for m in model_visual.find_children("*", "MeshInstance3D", true, false):
		tw.tween_property(m, "transparency", 1.0, 1.5)
	tw.chain().tween_callback(queue_free)


func _move(v: Vector3, delta: float, face = null):
	cur_speed = v.length()
	var look = v
	if face != null:
		look = face
	if look.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), clampf(delta * 9.0, 0.0, 1.0))
	velocity.x = v.x
	velocity.z = v.z
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y -= 20.0 * delta
	move_and_slide()
	if cur_speed > 0.1:
		var rv = get_real_velocity()
		if Vector2(rv.x, rv.z).length() < cur_speed * 0.25:
			stuck_t += delta
		else:
			stuck_t = 0.0
	else:
		stuck_t = 0.0


func _physics_process(delta):
	if mode == "dead":
		return
	life += delta
	var d2 = global_position.distance_squared_to(game.cam_pos)
	near = d2 < 8100.0
	# Optimización: oculta y detiene la animación de los personajes lejanos.
	if vis != null:
		vis.visible = model_visual == null and d2 < 16900.0
	if model_visual != null:
		model_visual.set_lod(d2 < 16900.0, near)
	var p = game.player
	if faction == "rival":
		_rival_think(delta, p)
	elif faction == "ally":
		_ally_think(delta)
	if mode == "chase":
		_cop(delta, p)
	elif mode == "handsup":
		handsup_t -= delta
		_move(Vector3.ZERO, delta, (flee_from - global_position))
		if handsup_t <= 0.0:
			mode = "wander"
			scare(flee_from)
	elif mode == "flee":
		flee_t -= delta
		var away = global_position - flee_from
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3(randf() - 0.5, 0, randf() - 0.5)
		away = away.normalized()
		_move(away * 5.0, delta)
		if stuck_t > 0.5:
			flee_from = global_position + away.rotated(Vector3.UP, randf_range(-2.0, 2.0)) * 5.0
			stuck_t = 0.0
		if flee_t <= 0.0:
			mode = "wander"
			_rehome()
	else:
		_wander(delta)
	if near:
		_animate(delta)


func _wander(delta):
	if wait_t > 0.0:
		wait_t -= delta
		_move(Vector3.ZERO, delta)
		return
	var to = target - global_position
	to.y = 0.0
	if to.length() < 0.8:
		_next_target()
		if randf() < 0.3:
			wait_t = randf_range(3.0, 8.0)
			idle_kind = 1 + randi() % 2
		_move(Vector3.ZERO, delta)
	else:
		_move(to.normalized() * walk_speed, delta)
	if stuck_t > 0.6:
		stuck_t = 0.0
		dir_sign = -dir_sign
		_next_target()


func _cop(delta, p):
	if p == null or p.dead:
		_move(Vector3.ZERO, delta)
		return
	var to = p.global_position - global_position
	to.y = 0.0
	var dist = to.length()
	if dist > 230.0:
		if faction == "cop":
			queue_free()
		return
	var dirn = Vector3.ZERO
	if dist > 0.01:
		dirn = to / dist
	var spd = 0.0
	if dist > 14.0:
		spd = 5.2
	elif dist < 8.0:
		spd = -1.8
	if stuck_t > 0.5:
		side_t = 1.0
		side_sign = 1.0 if randf() < 0.5 else -1.0
		stuck_t = 0.0
	var mv = dirn
	if side_t > 0.0:
		side_t -= delta
		mv = dirn.rotated(Vector3.UP, side_sign * 1.3)
		if spd == 0.0:
			spd = 3.0
	_move(mv * spd, delta, dirn)
	shoot_cd -= delta
	if dist < 45.0 and shoot_cd <= 0.0:
		var from = global_position + Vector3(0, 1.4, 0)
		var tgt = p.global_position + Vector3(0, 1.0, 0)
		var q = PhysicsRayQueryParameters3D.create(from, tgt, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			shoot_cd = randf_range(0.5, 1.0)
			game.sfx_npc_shot(from)
			var chance = clampf(0.55 - dist * 0.01, 0.15, 0.55)
			var end = tgt + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), randf_range(-0.6, 0.6))
			game.tracer(from, end)
			if randf() < chance:
				p.take_damage(randf_range(5.0, 9.0), global_position, false)
		else:
			shoot_cd = 0.3


# ------------------------------------------------------------------ animación
func _animate(delta):
	if model_visual != null:
		if mode == "dead":
			model_visual.play_action(["damage walk", "idle"])
		elif mode == "chase":
			model_visual.play_action(["shoot run", "walk shoot", "walk", "normal walk"])
		elif cur_speed > 0.15:
			model_visual.play_action(["normal walk", "walk", "walk not aim gun"])
		else:
			model_visual.play_action(["idle", "fight pose"])
		return
	var spd = cur_speed
	var moving = clampf(spd / 1.0, 0.0, 1.0)
	var run = clampf((spd - 1.8) / 3.2, 0.0, 1.0)
	if spd > 0.1:
		phase += delta * lerpf(4.5, 2.0, run) * spd
	var amp = (0.45 + 0.5 * run) * moving
	var s = sin(phase)
	var c = cos(phase)
	var tth_l = s * amp * 0.95
	var tth_r = -s * amp * 0.95
	var tsh_l = -(0.08 + maxf(0.0, c) * (0.7 + 0.5 * run) * moving)
	var tsh_r = -(0.08 + maxf(0.0, -c) * (0.7 + 0.5 * run) * moving)
	var tua_l = -s * amp * 0.9
	var tua_r = s * amp * 0.9
	var tfa_l = 0.15 + run * 1.2
	var tfa_r = 0.15 + run * 1.2
	var tsp_x = -0.03 - run * 0.22
	var tsp_y = s * 0.12 * amp
	var thd_y = -tsp_y * 0.6
	var thd_x = 0.0
	var tz_l = 0.0
	var tz_r = 0.0
	var hip_y = 0.93 - absf(s) * 0.035 * amp - run * 0.05
	if mode == "handsup":
		tua_l = 2.7
		tua_r = 2.7
		tfa_l = 0.5
		tfa_r = 0.5
		tz_l = -0.35
		tz_r = 0.35
		thd_x = 0.1
	elif mode == "chase":
		tua_r = 1.5
		tfa_r = 0.08
		tua_l = 1.35
		tfa_l = 0.4
		tsp_y = 0.25
		thd_y = -0.25
	elif moving < 0.1:
		if idle_kind == 1:
			tua_r = 0.95
			tfa_r = 1.9
			thd_x = -0.35
		elif idle_kind == 2:
			thd_y = sin(life * 0.7 + seed_v) * 0.7
		tsp_x = -0.03 + sin(life * 1.8 + seed_v) * 0.012
	if mode == "flee":
		thd_x = 0.1
	var k = clampf(delta * 14.0, 0.0, 1.0)
	th_l.rotation.x = lerpf(th_l.rotation.x, tth_l, k)
	th_r.rotation.x = lerpf(th_r.rotation.x, tth_r, k)
	sh_l.rotation.x = lerpf(sh_l.rotation.x, tsh_l, k)
	sh_r.rotation.x = lerpf(sh_r.rotation.x, tsh_r, k)
	ua_l.rotation.x = lerpf(ua_l.rotation.x, tua_l, k)
	ua_r.rotation.x = lerpf(ua_r.rotation.x, tua_r, k)
	ua_l.rotation.z = lerpf(ua_l.rotation.z, tz_l, k)
	ua_r.rotation.z = lerpf(ua_r.rotation.z, tz_r, k)
	fa_l.rotation.x = lerpf(fa_l.rotation.x, tfa_l, k)
	fa_r.rotation.x = lerpf(fa_r.rotation.x, tfa_r, k)
	flinch = maxf(0.0, flinch - delta * 4.0)
	spine.rotation.x = lerpf(spine.rotation.x, tsp_x - flinch * 0.3, k)
	spine.rotation.y = lerpf(spine.rotation.y, tsp_y, k)
	headp.rotation.y = lerpf(headp.rotation.y, thd_y, k)
	headp.rotation.x = lerpf(headp.rotation.x, thd_x, k)
	hips.position.y = lerpf(hips.position.y, hip_y, k)


# ------------------------------------------------------------------ pandillas
func _los(p) -> bool:
	var from = global_position + Vector3(0, 1.5, 0)
	var tgt = p.global_position + Vector3(0, 1.0, 0)
	var q = PhysicsRayQueryParameters3D.create(from, tgt, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _rival_think(delta, p):
	if p == null or p.dead:
		if mode == "chase":
			mode = "wander"
			_rehome()
		return
	sight_cd -= delta
	if sight_cd > 0.0:
		return
	sight_cd = 0.4
	var dist = global_position.distance_to(p.global_position)
	if mode == "wander":
		if dist < 45.0 and _los(p):
			mode = "chase"
			alert_t = 12.0
			game.alert_faction("rival", global_position, 40.0)
	elif mode == "chase":
		if dist < 90.0 and _los(p):
			alert_t = 12.0
		alert_t -= 0.4
		if alert_t <= 0.0 or dist > 120.0:
			mode = "wander"
			_rehome()


func _ally_think(delta):
	sight_cd -= delta
	if sight_cd > 0.0 or mode == "dead":
		return
	sight_cd = 0.6
	var best = null
	var bd = 45.0
	for r in get_tree().get_nodes_in_group("rival"):
		var d = r.global_position.distance_to(global_position)
		if d < bd and r.mode != "dead":
			bd = d
			best = r
	if best == null:
		return
	if not _los(best):
		return
	var to = best.global_position - global_position
	rotation.y = atan2(-to.x, -to.z)
	var from = global_position + Vector3(0, 1.4, 0)
	game.sfx_npc_shot(from)
	game.tracer(from, best.global_position + Vector3(0, 1.1, 0))
	if randf() < 0.5:
		best.take_damage(8.0, global_position, false)
