extends CharacterBody3D
## Jugador en primera persona: caminar, armas (modelos 3D del pack), conducir, asaltar.

const Settings = preload("res://settings.gd")
const GUN_DIR = "res://guns/obj_mtl/"
const Kit = preload("res://vehicle_kit.gd")
const Reload = preload("res://reload_anim.gd")
const NpcScript = preload("res://npc.gd")
const Hints = preload("res://input_hints.gd")
const PAD_LOOK = 3.1   # velocidad de giro del stick derecho (rad/s)
const RocketTargeting = preload("res://rocket_targeting.gd")
const GunLoader = preload("res://gun_loader.gd")
const JUMP_SPEED = 9.2 # Unos 1.85 m reales: permite superar las bardas de 1.6 m.

# hand/hand2: punto de agarre en el espacio del modelo (el cañón apunta a +X)
# muzzle: boca del cañón | sight: altura de la mira | eject: puerto de expulsión
const WEAPONS = [
	{"name": "Pistola Coonan", "max_res": 160, "model": "pistol-coonan", "snd": "pistol", "dmg": 30.0, "rate": 0.2, "mag": 8, "res": 88, "auto": false, "pellets": 1, "spread": 0.004, "kick": 0.05, "range": 220.0, "reload": 1.3,
		"hand": Vector3(-0.07, -0.03, 0.0), "hand2": null, "muzzle": Vector3(0.125, 0.042, 0.0), "sight": 0.075, "eject": Vector3(0.0, 0.07, 0.02), "casing": "bullet-9mm"},
	{"name": "Revolver Python", "max_res": 120, "model": "revolver-python", "snd": "revolver", "dmg": 58.0, "rate": 0.5, "mag": 6, "res": 48, "auto": false, "pellets": 1, "spread": 0.003, "kick": 0.11, "range": 260.0, "reload": 2.2,
		"hand": Vector3(-0.09, -0.02, 0.0), "hand2": null, "muzzle": Vector3(0.13, 0.039, 0.0), "sight": 0.06, "eject": null, "casing": ""},
	{"name": "Uzi", "max_res": 200, "model": "uzi", "snd": "uzi", "dmg": 11.0, "rate": 0.055, "mag": 32, "res": 192, "auto": true, "pellets": 1, "spread": 0.03, "kick": 0.025, "range": 160.0, "reload": 1.5,
		"hand": Vector3(0.0, -0.04, 0.0), "hand2": null, "muzzle": Vector3(0.2, 0.076, 0.0), "sight": 0.13, "eject": Vector3(0.03, 0.12, 0.02), "casing": "bullet-9mm"},
	{"name": "MP5", "max_res": 240, "model": "smg-mp5", "snd": "mp5", "dmg": 15.0, "rate": 0.08, "mag": 30, "res": 180, "auto": true, "pellets": 1, "spread": 0.016, "kick": 0.03, "range": 200.0, "reload": 1.6,
		"hand": Vector3(-0.15, 0.09, 0.0), "hand2": Vector3(0.055, 0.07, 0.0), "muzzle": Vector3(0.29, 0.177, 0.0), "sight": 0.275, "eject": Vector3(-0.05, 0.2, 0.02), "casing": "bullet-9mm"},
	{"name": "MP5X", "max_res": 240, "model": "smg-mp5x", "snd": "mp5x", "dmg": 19.0, "rate": 0.095, "mag": 30, "res": 150, "auto": true, "pellets": 1, "spread": 0.012, "kick": 0.035, "range": 240.0, "reload": 1.7,
		"hand": Vector3(-0.12, 0.08, 0.0), "hand2": Vector3(0.057, 0.06, 0.0), "muzzle": Vector3(0.3, 0.163, 0.0), "sight": 0.22, "eject": Vector3(-0.05, 0.17, 0.02), "casing": "bullet-9mm"},
	{"name": "Escopeta", "max_res": 96, "model": "shotgun", "snd": "shotgun", "dmg": 17.0, "rate": 0.85, "mag": 6, "res": 36, "auto": false, "pellets": 9, "spread": 0.07, "kick": 0.14, "range": 60.0, "reload": 2.0,
		"hand": Vector3(-0.2, 0.05, 0.0), "hand2": Vector3(0.12, 0.05, 0.0), "muzzle": Vector3(0.33, 0.149, 0.0), "sight": 0.175, "eject": Vector3(0.0, 0.12, 0.02), "casing": "bullet-shotgun"},
	{"name": "Francotirador", "max_res": 60, "model": "sniper", "snd": "sniper", "dmg": 150.0, "rate": 1.3, "mag": 5, "res": 25, "auto": false, "pellets": 1, "spread": 0.0, "kick": 0.12, "range": 800.0, "reload": 2.4, "zoom": true,
		"hand": Vector3(-0.38, -0.12, 0.0), "hand2": Vector3(0.05, -0.04, 0.0), "muzzle": Vector3(0.75, 0.061, 0.0), "sight": 0.22, "eject": Vector3(-0.1, 0.12, 0.02), "casing": "bullet-sniper"},
	{"name": "Lanzacohetes RPG-7", "max_res": 20, "model": "rpg7", "glb": true, "snd": "rpg", "dmg": 0.0, "rate": 1.5, "mag": 1, "res": 8, "auto": false, "pellets": 1, "spread": 0.0, "kick": 0.15, "range": 0.0, "reload": 2.6, "rocket": true, "zoom": true, "zoom_fov": 32.0,
		"hand": Vector3(0.07, -0.065, 0.0), "hand2": Vector3(0.19, -0.045, 0.0), "muzzle": Vector3(0.5, 0.0, 0.0), "sight": 0.12, "eject": null, "casing": "", "anchor": Vector3(0.4, -0.03, 0.0), "ammo_show": 0.64},
	{"name": "Beretta APX A1", "max_res": 170, "model": "apx", "glb": true, "snd": "apx", "dmg": 26.0, "rate": 0.13, "mag": 17, "res": 85, "auto": false, "pellets": 1, "spread": 0.005, "kick": 0.04, "range": 220.0, "reload": 1.4,
		"hand": Vector3(-0.065, -0.068, 0.0), "hand2": null, "muzzle": Vector3(0.108, 0.0, 0.0), "sight": 0.017, "eject": Vector3(0.0, 0.010, 0.017), "casing": "bullet-9mm", "anchor": Vector3(-0.065, -0.14, -0.02)},
	{"name": "Beretta PMX", "max_res": 270, "model": "pmx", "glb": true, "snd": "pmx", "dmg": 16.0, "rate": 0.07, "mag": 30, "res": 150, "auto": true, "pellets": 1, "spread": 0.014, "kick": 0.028, "range": 210.0, "reload": 1.5,
		"hand": Vector3(-0.02, -0.082, 0.0), "hand2": Vector3(0.19, -0.045, 0.0), "muzzle": Vector3(0.325, 0.0, 0.0), "sight": 0.068, "eject": Vector3(0.06, 0.02, 0.037), "casing": "bullet-9mm", "anchor": Vector3(0.123, -0.115, -0.02)},
	{"name": "AK-47", "max_res": 240, "model": "ak47", "glb": true, "snd": "ak47", "dmg": 30.0, "rate": 0.1, "mag": 30, "res": 150, "auto": true, "pellets": 1, "spread": 0.02, "kick": 0.05, "range": 280.0, "reload": 2.0,
		"hand": Vector3(-0.16, -0.072, 0.0), "hand2": Vector3(0.16, -0.042, 0.0), "muzzle": Vector3(0.442, 0.0, 0.0), "sight": 0.047, "eject": Vector3(0.04, 0.012, 0.028), "casing": "bullet-sniper", "anchor": Vector3(0.03, -0.095, -0.02)},
	{"name": "Beretta BRX1", "max_res": 60, "model": "brx1", "glb": true, "snd": "brx1", "dmg": 95.0, "rate": 0.55, "mag": 5, "res": 25, "auto": false, "pellets": 1, "spread": 0.0, "kick": 0.1, "range": 600.0, "reload": 2.2,
		"hand": Vector3(-0.255, -0.07, 0.0), "hand2": Vector3(0.10, -0.045, 0.0), "muzzle": Vector3(0.552, 0.0, 0.0), "sight": 0.036, "eject": Vector3(-0.12, 0.005, 0.03), "casing": "bullet-sniper", "anchor": Vector3(-0.15, -0.065, -0.02)},
]

var game
var active = false
var pad_sprinting = false
var health = 100.0
var armor = 0.0
var dead = false
var in_car = null
var near_car = null
var yaw = 0.0
var pitch = 0.0
var look_yaw = 0.0
var head
var cam
var vm
var gun
var muzzle
var flash
var col
var flash_light
var cur = 0
var mag = []
var res = []
var cooldown = 0.0
var reload_t = 0.0
var arm_l = []                       # [mano, antebrazo] izquierdos del viewmodel
var arm_l_rest = Vector3.ZERO
var arm_l_dir = Vector3(-0.25, -0.6, -0.75)
var rpg_ammo = null                  # granada visible del RPG
var rl_props = {}                    # cargador, cartucho y cohete de recarga
var rl_prev = 0.0
var rl_on = false
var recoil = 0.0
var aiming = false
var bob = 0.0
var step_acc = 0.0
var inspecting = false               # inspección de arma (tecla F)
var inspect_t = 0.0
const INSPECT_TIME = 3.0
# [tiempo 0..1, desplazamiento, rotación(x=cabeceo, y=giro, z=balanceo)]
const INSPECT_KEYS = [
	[0.0, Vector3(0, 0, 0), Vector3(0, 0, 0)],
	[0.14, Vector3(-0.07, 0.05, -0.10), Vector3(0.10, 0.0, 0.0)],
	[0.34, Vector3(-0.12, 0.06, -0.20), Vector3(0.06, 0.5, 0.10)],
	[0.50, Vector3(-0.12, 0.06, -0.20), Vector3(0.06, 0.55, 0.10)],
	[0.70, Vector3(-0.06, 0.06, -0.20), Vector3(0.06, -0.45, -0.10)],
	[0.82, Vector3(-0.06, 0.06, -0.20), Vector3(0.06, -0.5, -0.10)],
	[0.92, Vector3(-0.10, 0.04, -0.14), Vector3(-0.28, 0.0, 0.0)],
	[1.0, Vector3(0, 0, 0), Vector3(0, 0, 0)],
]
var damage_flash = 0.0
var hit_t = 0.0
var flash_t = 0.0
var look_delta = Vector2.ZERO
var gm = {}
var third_person = false
var near_save = null
var chute = false
var canopy
var lock_target = null
var lock_t = 0.0
var lock_state = 0
var lock_scan_t = 0.0
var body
var tj = {}
var tp_gun
var tp_muzzle
var body_phase = 0.0
var model_visual = null
var cutscene = false      # true mientras una cinemática controla la cámara
var invulnerable = false  # true durante cinemáticas
var owned = []            # armas compradas (empiezas solo con la pistola)
var weapon_order: Array[int] = []  # índices del catálogo en orden de adquisición; teclas 1–8
var weapon_equipped = false       # poseer un arma no implica llevarla en la mano
var wheel_open = false    # rueda de armas (LB / TAB)
var wheel_vec = Vector2.ZERO
var wheel_sel = 0
var near_shop = null
var near_vending = null
var interact_kind = ""    # "save", "shop" o "car": lo más cercano con lo que se puede interactuar


func _ready():
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	col = CollisionShape3D.new()
	var cs = CapsuleShape3D.new()
	cs.radius = 0.4
	cs.height = 1.8
	col.shape = cs
	col.position = Vector3(0, 0.9, 0)
	add_child(col)
	head = Node3D.new()
	head.position = Vector3(0, 1.6, 0)
	add_child(head)
	cam = Camera3D.new()
	cam.fov = Settings.data["fov"]
	cam.near = 0.04
	cam.far = 3000.0
	head.add_child(cam)
	vm = Node3D.new()
	cam.add_child(vm)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.8, 0.4)
	flash_light.light_energy = 0.0
	flash_light.omni_range = 14.0
	flash_light.position = Vector3(0.2, -0.1, -1.0)
	cam.add_child(flash_light)
	for w in WEAPONS:
		mag.append(w["mag"])
		res.append(w["res"])
		owned.append(false)
	owned[0] = true
	weapon_order.append(0)
	_build_body()
	_install_moisex()
	_build_canopy()
	vm.visible = false


func view_yaw() -> float:
	if in_car != null:
		return in_car.rotation.y + look_yaw
	return yaw


func _notification(what):
	if what == NOTIFICATION_PAUSED:
		pad_sprinting = false


# ------------------------------------------------------------------ entrada
func _unhandled_input(event):
	if dead or not active or get_tree().paused or cutscene or (game.misiones != null and game.misiones.blocks_player_input()):
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if wheel_open:
			wheel_vec = (wheel_vec + event.relative).limit_length(110.0)
			return
		var sens = 0.0022 * Settings.data["sens"]
		if aiming and WEAPONS[cur].get("zoom", false):
			sens *= 0.4
		look_delta += event.relative
		if in_car != null:
			look_yaw = clampf(look_yaw - event.relative.x * sens, -2.2, 2.2)
		else:
			yaw -= event.relative.x * sens
		pitch = clampf(pitch - event.relative.y * sens, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step_weapon(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step_weapon(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k = int(event.physical_keycode) - int(KEY_1)
		if in_car == null and k >= 0 and k < mini(WEAPONS.size(), 9):
			select_weapon_slot(k + 1)


## Cierra la rueda de armas sin cambiar de arma (al pausar, abrir mapa, etc.).
func close_wheel():
	wheel_open = false
	wheel_vec = Vector2.ZERO


## Cambia a la siguiente/anterior arma que ya tengas comprada.
func step_weapon(dir: int):
	if weapon_order.is_empty():
		return
	var slot = weapon_order.find(cur) if weapon_equipped else (-1 if dir > 0 else 0)
	_switch(weapon_order[posmod(slot + dir, weapon_order.size())])


## Los índices de catálogo siguen siendo estables para munición, modelos y guardados.
func weapon_slot(i: int) -> int:
	return weapon_order.find(i) + 1


func weapon_in_slot(slot: int) -> int:
	return weapon_order[slot - 1] if slot > 0 and slot <= weapon_order.size() else -1


func select_weapon_slot(slot: int):
	var i = weapon_in_slot(slot)
	if i >= 0:
		select_weapon(i)
	else:
		game.msg("Este espacio está vacío · compra más armas en la Armería", 2.5)


## Valida el orden guardado; los guardados antiguos se migran por orden de catálogo.
func restore_weapon_order(saved_order):
	weapon_order.clear()
	if saved_order is Array or saved_order is PackedInt32Array or saved_order is PackedInt64Array:
		for value in saved_order:
			if not (value is int):
				continue
			var i = int(value)
			if i >= 0 and i < owned.size() and owned[i] and not weapon_order.has(i):
				weapon_order.append(i)
	for i in owned.size():
		if owned[i] and not weapon_order.has(i):
			weapon_order.append(i)


## Seleccionar explícitamente equipa incluso el arma que estaba guardada.
func select_weapon(i: int):
	if i < 0 or i >= WEAPONS.size() or not owned[i]:
		return
	_switch(i)


## Da el arma al jugador (compra en la armería) con cargador lleno y algo de reserva.
func give_weapon(i: int):
	if i < 0 or i >= WEAPONS.size() or owned[i]:
		return
	owned[i] = true
	weapon_order.append(i)
	mag[i] = WEAPONS[i]["mag"]
	res[i] = mini(ammo_capacity(i), maxi(res[i], int(WEAPONS[i]["res"] / 2)))


func holster_weapon():
	close_wheel()
	_cancel_weapon_action()
	weapon_equipped = false
	vm.visible = false
	if tp_gun != null:
		tp_gun.visible = false
	if in_car == null:
		cam.fov = Settings.data["fov"]


func _cancel_weapon_action():
	if rl_on and gun != null:
		Reload.reset(self, WEAPONS[cur])
	rl_on = false
	reload_t = 0.0
	aiming = false
	recoil = 0.0
	lock_state = 0
	lock_target = null
	lock_t = 0.0
	lock_scan_t = 0.0
	flash_t = 0.0
	flash_light.light_energy = 0.0
	if flash != null:
		flash.visible = false


# ------------------------------------------------------------------ loop
func _physics_process(delta):
	refresh_interaction_targets()
	if dead or not active:
		pad_sprinting = false
		return
	if cutscene:
		pad_sprinting = false
		velocity = Vector3.ZERO
		close_wheel()
		return
	if game.misiones != null and game.misiones.blocks_player_input():
		pad_sprinting = false
		# Un bloqueo breve de botones no debe desligar la cámara del vehículo.
		if is_instance_valid(in_car):
			_car_mode(delta)
			third_person = true
			_update_camera(delta)
		return
	cooldown = maxf(0.0, cooldown - delta)
	hit_t = maxf(0.0, hit_t - delta)
	damage_flash = maxf(0.0, damage_flash - delta * 1.8)
	recoil = lerpf(recoil, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	flash_light.light_energy = move_toward(flash_light.light_energy, 0.0, delta * 70.0)
	look_delta = look_delta.lerp(Vector2.ZERO, clampf(delta * 10.0, 0.0, 1.0))
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0 and flash != null:
			flash.visible = false
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			_finish_reload()
	if in_car == null:
		near_car = game.nearest_car(global_position, 4.2)
		near_save = game.nearest_save(global_position, 3.2)
		near_shop = game.nearest_shop(global_position, 3.4)
		near_vending = game.vending.nearest(global_position)
	else:
		near_car = null
		near_save = null
		near_shop = null
		near_vending = null
	_update_interact_kind()
	_pad_look(delta)
	_wheel_update()
	if in_car == null and not wheel_open and Input.is_action_just_pressed("holster"):
		holster_weapon()
	if Input.is_action_just_pressed("interact") and not wheel_open:
		if in_car == null and interact_kind == "" and _can_inspect():
			inspecting = true
			inspect_t = 0.0
		else:
			_interact()
	if Input.is_action_just_pressed("mug") and in_car == null and not wheel_open:
		if game.misiones != null and game.misiones.try_interact():
			return
		game.try_mug(self)
	if in_car != null and not get_tree().paused:
		if Input.is_action_just_pressed("radio_toggle"):
			game.toggle_radio()
		elif Input.is_action_just_pressed("radio_next"):
			game.next_station(1)
		elif Input.is_action_just_pressed("radio_prev"):
			game.next_station(-1)
	if in_car != null:
		_car_mode(delta)
	else:
		_walk(delta)
	# Cámara automática: primera persona a pie, tercera persona dentro de cualquier vehículo.
	third_person = in_car != null
	_update_camera(delta)
	_viewmodel(delta)
	_collect()


## El stick se pulsa una vez para correr; Shift conserva su comportamiento al mantenerlo.
func _wants_sprint(wish: Vector2) -> bool:
	if not Hints.pad:
		pad_sprinting = false
		return Input.is_action_pressed("sprint") and wish.y <= 0.0
	elif Input.is_action_just_pressed("sprint"):
		pad_sprinting = not pad_sprinting
	if wish.length() <= 0.1 or wish.y > 0.0 or aiming or chute or wheel_open:
		pad_sprinting = false
		return false
	return pad_sprinting


func _walk(delta):
	rotation.y = yaw
	head.rotation.x = pitch
	var wish = Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
	var sprint = _wants_sprint(wish)
	var spd = 9.0 if sprint else 5.5
	if aiming:
		spd *= 0.6
	spd *= game.move_mult()
	var d = transform.basis * Vector3(wish.x, 0, wish.y)
	var k = clampf(12.0 * delta, 0.0, 1.0)
	if chute:
		k = clampf(2.5 * delta, 0.0, 1.0)
		d += -transform.basis.z * 0.3
		spd = 9.0
	velocity.x = lerpf(velocity.x, d.x * spd, k)
	velocity.z = lerpf(velocity.z, d.z * spd, k)
	var was_air = not is_on_floor()
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_SPEED
		else:
			velocity.y = -1.0
	else:
		if Input.is_action_just_pressed("jump") and velocity.y < -6.0:
			_toggle_chute()
		if not chute and velocity.y < -16.0 and _ground_near(45.0):
			_toggle_chute()
			game.msg("Paracaídas automático", 1.5)
		if chute:
			velocity.y = lerpf(velocity.y, -5.0, clampf(delta * 3.0, 0.0, 1.0))
		else:
			velocity.y -= 22.0 * delta
	var pre_v = velocity.y
	move_and_slide()
	if was_air and is_on_floor():
		_land(pre_v)
	var moving = Vector2(velocity.x, velocity.z).length()
	_animate_body(delta, moving)
	if is_on_floor() and moving > 0.5:
		bob += delta * moving * 1.6
		head.position.y = 1.6 + sin(bob) * 0.035
		step_acc += moving * delta
		if step_acc > 2.3:
			step_acc = 0.0
			game.play_step(global_position, moving)
	else:
		head.position.y = lerpf(head.position.y, 1.6, clampf(delta * 8.0, 0.0, 1.0))
	_weapon_input()


func _car_mode(delta):
	pad_sprinting = false
	rotation.y = in_car.rotation.y + look_yaw
	global_position = in_car.global_transform * in_car.seat
	head.rotation.x = pitch
	head.position.y = 1.6
	velocity = Vector3.ZERO
	if in_car.get("is_tank") != true:
		look_yaw = lerpf(look_yaw, 0.0, clampf(delta * 0.8, 0.0, 1.0))   # en el tanque la torreta mantiene la vista
	aiming = false
	var tank_aim = in_car.get("lock_aim") == true
	if tank_aim:
		_update_lock(delta)                       # el tanque fija vehículos como el RPG (LB / clic derecho)
	else:
		lock_state = 0
		lock_target = null
		lock_t = 0.0
	var fov_goal = Settings.data["fov"] + absf(in_car.speed) * 0.5 - (14.0 if tank_aim else 0.0)
	cam.fov = lerpf(cam.fov, fov_goal, clampf(delta * 4.0, 0.0, 1.0))


func refresh_vehicle_view():
	if not active or cutscene or not is_instance_valid(in_car):return
	third_person = true
	_car_mode(0.0)
	_update_camera(0.0)
	cam.make_current()
	reset_physics_interpolation()
	cam.reset_physics_interpolation()


func _collect():
	var c = global_position + Vector3(0, 0.9, 0)
	for n in get_tree().get_nodes_in_group("pickup"):
		if n.global_position.distance_to(c) < 1.9:
			game.collect(n)


# ------------------------------------------------------------------ coche
## Un vehículo de misión puede borrarse entre la física y el siguiente cuadro del HUD.
func refresh_interaction_targets():
	for pair in [["near_car","car"],["near_save","save"],["near_shop","shop"],["near_vending","vending"]]:
		var target=get(pair[0])
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			set(pair[0],null)
			if interact_kind==pair[1]:interact_kind=""
	if typeof(in_car)==TYPE_OBJECT and (not is_instance_valid(in_car) or in_car.is_queued_for_deletion()):
		_exit_car()

## Desvincular el vehículo mientras todavía existe; después ya puede liberarse.
func forget_vehicle(vehicle):
	if not is_instance_valid(vehicle):return
	if in_car==vehicle:_exit_car()
	if near_car==vehicle:
		near_car=null
		if interact_kind=="car":interact_kind=""

func _update_interact_kind():
	refresh_interaction_targets()
	interact_kind = ""
	if in_car != null:
		return
	var best = 1.0e9
	if near_save != null:
		best = near_save.global_position.distance_to(global_position)
		interact_kind = "save"
	if near_shop != null:
		var d = near_shop.global_position.distance_to(global_position)
		if d < best:
			best = d
			interact_kind = "shop"
	if near_vending != null:
		var d = near_vending.global_position.distance_to(global_position)
		if d < best:
			best = d
			interact_kind = "vending"
	if near_car != null:
		var d2 = near_car.global_position.distance_to(global_position)
		if d2 < best:
			best = d2
			interact_kind = "car"


func _interact():
	_update_interact_kind()
	if in_car != null:
		if in_car.get("is_heli") == true and not in_car.can_exit():
			_bail_out()
			return
		_exit_car()
		return
	if interact_kind == "save":
		game.save_game(near_save.global_position)
	elif interact_kind == "shop":
		if game.can_open_ui():
			game.shop_ui.open()
	elif interact_kind == "vending":
		game.vending.buy(near_vending)
	elif interact_kind == "car":
		_enter_car(near_car)


## Cámara con el stick derecho del mando.
func _pad_look(delta):
	if wheel_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var v = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if v == Vector2.ZERO:
		return
	var curve = v * v.length()
	var sens = PAD_LOOK * Settings.data["pad_sens"] * delta
	if aiming:
		sens *= 0.6
		if WEAPONS[cur].get("zoom", false):
			sens *= 0.5
	var inv = -1.0 if Settings.data["pad_invert_y"] else 1.0
	look_delta += curve * 14.0
	if in_car != null:
		look_yaw = clampf(look_yaw - curve.x * sens, -2.2, 2.2)
	else:
		yaw -= curve.x * sens
	pitch = clampf(pitch - curve.y * sens * inv, -1.5, 1.5)


## Rueda de armas (mantener LB / TAB) y cambio rápido con la cruceta.
func _wheel_update():
	if game.historia != null and game.historia.controls_weapons():
		close_wheel()
		return
	var want = Input.is_action_pressed("wheel") and in_car == null and not dead
	if want and not wheel_open:
		wheel_open = true
		wheel_vec = Vector2.ZERO
		wheel_sel = cur if weapon_equipped else -1
	elif wheel_open and not want:
		wheel_open = false
		wheel_vec = Vector2.ZERO
		if wheel_sel < 0:
			holster_weapon()
		else:
			select_weapon(wheel_sel)
	if wheel_open:
		var rs = Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if rs.length() > 0.4:
			wheel_vec = rs * 100.0
		if wheel_vec.length() > 35.0:
			var ang = fposmod(wheel_vec.angle() + PI / 2.0, TAU)
			var n = weapon_order.size() + 1  # espacio 0: manos libres
			var slot = int(floor(ang / (TAU / n) + 0.5)) % n
			wheel_sel = weapon_in_slot(slot)
	elif in_car == null:
		if Input.is_action_just_pressed("weapon_next"):
			step_weapon(1)
		elif Input.is_action_just_pressed("weapon_prev"):
			step_weapon(-1)


func _vibrate(weak: float, strong: float, dur: float):
	if Hints.pad and Settings.data["pad_vibration"]:
		Input.start_joy_vibration(0, weak, strong, dur)


func _enter_car(c):
	if not is_instance_valid(c) or c.is_queued_for_deletion() or c.dead:return
	if c.no_enter:
		game.msg(str(c.get_meta("locked_message","El carro está cerrado. Busca las llaves del encargo [E].")), 3.0)
		return
	# Conservar el estado de cada vehículo. El tráfico trae la radio encendida al robarlo.
	var vehicle_radio = bool(c.get_meta("radio_enabled", c.ai))
	c.set_meta("radio_enabled", vehicle_radio)
	if c.ai:
		game.carjack(c)
	c.ai = false
	c.driven = true
	c.set_meta("cleanup_abandoned",true)
	c.set_meta("cleanup_elapsed",0.0)
	c.set_physics_process(true)
	in_car = c
	col.set_deferred("disabled", true)
	velocity = Vector3.ZERO
	look_yaw = 0.0
	close_wheel()
	_cancel_weapon_action()
	vm.visible = false
	c.start_engine()
	game.set_radio(vehicle_radio)
	refresh_vehicle_view()


func _exit_car():
	var c = in_car
	in_car = null
	if is_instance_valid(c):
		c.driven = false
		c.stop_engine()
		if c.has_method("get_exit_position"):
			global_position = c.get_exit_position()
		else:
			global_position = c.global_transform * c.exit_offset
		yaw = c.rotation.y
	near_car = null
	if interact_kind=="car":interact_kind=""
	third_person = false
	look_yaw = 0.0
	col.set_deferred("disabled", false)
	velocity = Vector3.ZERO
	game.set_radio(false)
	if is_instance_valid(cam):_update_camera(0.0)


# ------------------------------------------------------------------ armas
func _switch(i: int):
	if game.historia != null and game.historia.controls_weapons():
		return
	if i < 0 or i >= WEAPONS.size() or not owned[i] or (i == cur and weapon_equipped):
		return
	_cancel_weapon_action()
	cur = i
	weapon_equipped = true
	cooldown = 0.3
	_build_vm()
	vm.position += Vector3(0, -0.45, 0)
	_viewmodel(0.0)


func _weapon_input():
	if game.historia != null and game.historia.controls_weapons():
		holster_weapon()
		return
	aiming = weapon_equipped and not wheel_open and Input.is_action_pressed("aim")
	if not weapon_equipped:
		_update_lock(get_physics_process_delta_time())
		cam.fov = lerpf(cam.fov, Settings.data["fov"], clampf(get_physics_process_delta_time() * 12.0, 0.0, 1.0))
		return
	var w = WEAPONS[cur]
	var base = Settings.data["fov"]
	var tf = base
	if aiming:
		tf = (40.0 if third_person else float(w.get("zoom_fov",18.0))) if w.get("zoom", false) else base * 0.78
	cam.fov = lerpf(cam.fov, tf, clampf(get_physics_process_delta_time() * 12.0, 0.0, 1.0))
	_update_lock(get_physics_process_delta_time())
	if Input.is_action_just_pressed("reload") and not wheel_open:
		_start_reload()
	var want = false
	if w["auto"]:
		want = Input.is_action_pressed("shoot")
	else:
		want = Input.is_action_just_pressed("shoot")
	if want and not wheel_open and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and cooldown <= 0.0 and reload_t <= 0.0:
		_shoot()


func _start_reload():
	inspecting = false
	if not weapon_equipped:
		return
	var w = WEAPONS[cur]
	if reload_t > 0.0 or mag[cur] >= w["mag"] or res[cur] <= 0:
		return
	reload_t = w["reload"]


func _finish_reload():
	var w = WEAPONS[cur]
	var take = mini(w["mag"] - mag[cur], res[cur])
	mag[cur] += take
	res[cur] -= take


func _shoot():
	inspecting = false
	if not weapon_equipped:
		return
	var w = WEAPONS[cur]
	if mag[cur] <= 0:
		_start_reload()
		return
	mag[cur] -= 1
	cooldown = w["rate"]
	recoil += w["kick"]
	pitch = clampf(pitch + w["kick"] * 0.12, -1.5, 1.5)
	flash_light.light_energy = 4.5
	if third_person:
		game.spark(_mpos())
	if flash != null:
		flash.visible = true
		flash.rotation.x = randf() * TAU
		flash_t = 0.05
	game.sfx_shot(w["snd"], global_position)
	game.alert_npcs(global_position, 45.0)
	_vibrate(0.25, 0.45 if w["pellets"] > 1 or w.get("rocket", false) else 0.2, 0.09)
	var cb = cam.global_transform.basis
	if w.get("rocket", false):
		game.fire_rocket(_mpos(), -cb.z, lock_target if lock_state == 2 else null, false, true)
		return
	_eject_casing(w)
	var space = get_world_3d().direct_space_state
	var from = cam.global_position
	var sp = w["spread"]
	if aiming:
		sp *= 0.4
	for i in w["pellets"]:
		var dir = -cb.z + cb.x * randf_range(-sp, sp) + cb.y * randf_range(-sp, sp)
		dir = dir.normalized()
		var to = from + dir * w["range"]
		var q = PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8)
		var hit = space.intersect_ray(q)
		var end = to
		if not hit.is_empty():
			end = hit["position"]
			var c = hit["collider"]
			var dmg = w["dmg"]
			if c.is_in_group("npc"):
				hit_t = 0.15
				if end.y - c.global_position.y > 1.5:
					dmg *= 3.0
					game.msg("¡Headshot!", 1.0)
				game.blood_hit(end, dir, dmg >= 60.0)
				c.take_damage(dmg, global_position, true)
			elif c.is_in_group("car") or c.has_method("take_damage"):
				hit_t = 0.15
				c.take_damage(dmg, global_position, true)
			game.spark(end)
			game.bullet_hole(end, hit["normal"], c)
		game.tracer(_mpos(), end)


func _eject_casing(w):
	if w["casing"] == "" or w["eject"] == null:
		return
	var mesh = load(GUN_DIR + w["casing"] + ".obj")
	if mesh == null:
		return
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3.ONE * 1.6
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var m = mesh.surface_get_material(i)
		var nm = ""
		if m != null:
			nm = m.resource_name
		if _gm().has(nm):
			mi.set_surface_override_material(i, _gm()[nm])
	game.add_child(mi)
	var p0 = (tp_gun if third_person else gun).to_global(w["eject"])
	mi.global_position = p0
	var cb = cam.global_transform.basis
	var p1 = p0 + cb.x * randf_range(0.5, 0.9) + cb.y * 0.15 - cb.z * randf_range(-0.2, 0.2)
	var tw = mi.create_tween()
	tw.tween_property(mi, "global_position", p1, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var ground = Vector3(p1.x + randf_range(-0.2, 0.2), 0.04, p1.z + randf_range(-0.2, 0.2))
	tw.tween_property(mi, "global_position", ground, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(4.0)
	tw.tween_callback(mi.queue_free)
	var tr = mi.create_tween()
	tr.tween_property(mi, "rotation", Vector3(randf() * 12.0, randf() * 12.0, randf() * 12.0), 0.55)


# ------------------------------------------------------------------ viewmodel
func _gm() -> Dictionary:
	if gm.is_empty():
		gm["metal"] = game.mat(Color(0.17, 0.18, 0.2), 0.35, 0.85)
		gm["metal_dark"] = game.mat(Color(0.05, 0.055, 0.06), 0.45, 0.7)
		gm["metal_light"] = game.mat(Color(0.52, 0.55, 0.6), 0.28, 0.9)
		gm["wood_dark"] = game.mat(Color(0.34, 0.19, 0.09), 0.65, 0.0)
		gm["glass_blue"] = game.mat(Color(0.3, 0.75, 1.0), 0.05, 0.3, true)
		gm["metal_copper"] = game.mat(Color(0.8, 0.45, 0.22), 0.6, 0.1)
		gm["metal_gold"] = game.mat(Color(0.95, 0.75, 0.3), 0.3, 0.9)
	return gm


func _hip_pos(w) -> Vector3:
	var h = w["hand"]
	return Vector3(0.17, -0.2, -0.5) + Vector3(0.0, -h.y, h.x)


func _ads_pos(w) -> Vector3:
	var h = w["hand"]
	return Vector3(0.0, -w["sight"] - 0.012, -0.45 + h.x)


func _add_arm(hand_pos: Vector3, dir: Vector3, right := true):
	var d = dir.normalized()
	# mano con guante táctico cerrada sobre la empuñadura
	var hand = Kit.instance("hand_r" if right else "hand_l", {}, false)
	hand.position = hand_pos
	gun.add_child(hand)
	# antebrazo con manga (el izquierdo lleva reloj)
	var fa = Kit.instance("forearm_r" if right else "forearm_l", {}, false)
	fa.position = hand_pos + d * 0.07
	fa.basis = Basis(Quaternion(Vector3.UP, d))
	gun.add_child(fa)
	return [hand, fa]


func _build_vm():
	inspecting = false
	for c in vm.get_children():
		c.visible = false
		c.queue_free()
	var w = WEAPONS[cur]
	gun = Node3D.new()
	gun.rotation.y = PI / 2.0
	vm.add_child(gun)
	var loaded = false
	rpg_ammo = null
	if w.get("glb", false):
		var scene = GunLoader.make(w["model"], false)
		if scene != null:
			gun.add_child(scene)
			rpg_ammo = scene.find_child("Ammo", true, false)
			loaded = true
	elif w["model"] != "":
		var mesh = load(GUN_DIR + w["model"] + ".obj")
		if mesh != null:
			var mi = MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in mesh.get_surface_count():
				var m = mesh.surface_get_material(i)
				var nm = ""
				if m != null:
					nm = m.resource_name
				if _gm().has(nm):
					mi.set_surface_override_material(i, _gm()[nm])
			gun.add_child(mi)
			loaded = true
	if not loaded:
		# lanzacohetes (o respaldo si falta el modelo)
		gun.add_child(Kit.instance("launcher", {}, false))
	_add_arm(w["hand"], Vector3(-0.5, -0.55, 0.65))
	# brazo izquierdo: en el guardamanos si el arma se sostiene con dos manos; si no, solo aparece al recargar
	if w["hand2"] != null:
		arm_l_rest = w["hand2"]
		arm_l = _add_arm(arm_l_rest, arm_l_dir, false)
	else:
		arm_l_rest = Reload.anchor(w) + Vector3(-0.04, -0.34, -0.16)
		arm_l = _add_arm(arm_l_rest, arm_l_dir, false)
		arm_l[0].visible = false
		arm_l[1].visible = false
	rl_props = Reload.make_props(gun, rpg_ammo)
	rl_prev = 0.0
	rl_on = false
	muzzle = Node3D.new()
	muzzle.position = w["muzzle"]
	gun.add_child(muzzle)
	flash = MeshInstance3D.new()
	var fm = SphereMesh.new()
	fm.radius = 0.035
	fm.height = 0.07
	fm.radial_segments = 8
	fm.rings = 4
	flash.mesh = fm
	flash.scale = Vector3(3.0, 1.0, 1.0)
	flash.position = Vector3(0.05, 0, 0)
	var fmat = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.85, 0.45)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.7, 0.25)
	fmat.emission_energy_multiplier = 5.0
	flash.material_override = fmat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.visible = false
	muzzle.add_child(flash)
	vm.position = _hip_pos(w)
	vm.rotation = Vector3.ZERO
	_build_tp_gun()


func _can_inspect() -> bool:
	return weapon_equipped and not dead and not aiming and reload_t <= 0.0 and not inspecting and not wheel_open


func _inspect_pose(t: float) -> Array:
	var a = INSPECT_KEYS[0]
	for i in range(1, INSPECT_KEYS.size()):
		var b = INSPECT_KEYS[i]
		if t <= float(b[0]):
			var k = clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			return [a[1].lerp(b[1], k), a[2].lerp(b[2], k)]
		a = b
	return [Vector3.ZERO, Vector3.ZERO]


func _viewmodel(delta):
	if not weapon_equipped:
		vm.visible = false
		return
	var w = WEAPONS[cur]
	var target = _hip_pos(w)
	if aiming and not w.get("zoom", false):
		target = _ads_pos(w)
	vm.visible = in_car == null and not third_person and not (aiming and w.get("zoom", false))
	var off = Vector3(0, 0, recoil)
	var rot = Vector3(recoil * 1.6, 0, 0)
	if reload_t > 0.0:
		var rp = clampf(1.0 - reload_t / w["reload"], 0.0, 1.0)
		var rr = Reload.apply(self, w, rp)
		off += rr[0]
		rot += rr[1]
		rl_on = true
	elif rl_on:
		Reload.reset(self, w)
		rl_on = false
	if rpg_ammo != null and is_instance_valid(rpg_ammo):
		var loaded_now = mag[cur] > 0
		if reload_t > 0.0:
			loaded_now = (1.0 - reload_t / w["reload"]) >= float(w.get("ammo_show", 0.64))
		rpg_ammo.visible = loaded_now
	if inspecting:
		if aiming or reload_t > 0.0 or dead or in_car != null:
			inspecting = false
		else:
			inspect_t += delta
			var tt = inspect_t / INSPECT_TIME
			if tt >= 1.0:
				inspecting = false
			else:
				var ip = _inspect_pose(tt)
				var sc = clampf(0.28 / maxf(float(w["muzzle"].x), 0.1), 0.45, 1.0)   # armas largas giran menos
				off += Vector3(ip[0].x * sc, ip[0].y, ip[0].z * sc)
				rot += Vector3(ip[1].x, ip[1].y * sc, ip[1].z * sc)
	var sway = Vector3(-look_delta.x * 0.0006, look_delta.y * 0.0006, 0.0)
	var bobv = Vector3(sin(bob * 0.5) * 0.006, absf(cos(bob * 0.5)) * 0.006, 0.0)
	if aiming:
		bobv *= 0.2
	vm.position = vm.position.lerp(target + off + sway + bobv, clampf(delta * 16.0, 0.0, 1.0))
	vm.rotation = vm.rotation.lerp(rot, clampf(delta * 14.0, 0.0, 1.0))


# ------------------------------------------------------------------ estado
func take_damage(dmg, from_pos = Vector3.ZERO, _by_player = false):
	refresh_interaction_targets()
	if dead or invulnerable:
		return
	if in_car != null and not in_car.dead:
		in_car.take_damage(dmg * 0.6, from_pos, false, true)
		dmg *= 0.25
	if armor > 0.0:
		# El chaleco absorbe primero todo el daño disponible; sólo pasa el sobrante.
		var a = minf(armor, dmg)
		armor -= a
		dmg -= a
	health -= dmg
	damage_flash = 1.0
	_vibrate(0.6, 0.3, 0.18)
	if health <= 0.0:
		_die()


func _die():
	dead = true
	health = 0.0
	holster_weapon()
	if in_car != null:
		in_car.driven = false
		in_car.stop_engine()
		in_car = null
		game.set_radio(false)
	vm.visible = false
	body.visible = false
	chute = false
	canopy.visible = false
	game.on_player_died()


func respawn(pos: Vector3):
	pad_sprinting = false
	holster_weapon()
	health = 100.0
	armor = 0.0
	dead = false
	in_car = null
	global_position = pos
	velocity = Vector3.ZERO
	col.set_deferred("disabled", false)
	for i in WEAPONS.size():
		mag[i] = WEAPONS[i]["mag"]
		res[i] = mini(ammo_capacity(i), maxi(res[i], int(WEAPONS[i]["res"] / 2)))
	pitch = 0.0
	look_yaw = 0.0
	head.position.y = 1.6


func heal(a: float):
	health = minf(100.0, health + a)


func add_armor(a: float):
	armor = minf(100.0, armor + a)


func ammo_capacity(i: int) -> int:
	return int(WEAPONS[i]["max_res"]) if i >= 0 and i < WEAPONS.size() else 0


func clamp_ammo():
	for i in WEAPONS.size():
		mag[i] = clampi(int(mag[i]), 0, int(WEAPONS[i]["mag"]))
		res[i] = clampi(int(res[i]), 0, ammo_capacity(i))


func add_ammo_to(i: int, amount: int) -> int:
	if i < 0 or i >= WEAPONS.size() or not owned[i] or amount <= 0: return 0
	var received = mini(amount, maxi(0, ammo_capacity(i) - int(res[i])))
	res[i] += received
	return received


func add_ammo() -> int:
	var received = 0
	for i in WEAPONS.size(): received += add_ammo_to(i, int(WEAPONS[i]["mag"]) * 2)
	return received


# ------------------------------------------------------------------ tercera persona
func _mpos() -> Vector3:
	if third_person and tp_muzzle != null:
		return tp_muzzle.global_position
	return muzzle.global_position


func _mi(parent: Node, key: String, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = NpcScript._get_mesh(key)
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _pv(parent: Node, pos: Vector3) -> Node3D:
	var n = Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _build_body():
	body = Node3D.new()
	body.visible = false
	add_child(body)
	var skin = game.mat(Color(0.85, 0.66, 0.5), 0.85)
	var jacket = game.mat(Color(0.09, 0.09, 0.11), 0.8)
	var jeans = game.mat(Color(0.1, 0.14, 0.26), 0.9)
	var shoes = game.mat(Color(0.05, 0.05, 0.05), 0.7)
	var hair = game.mat(Color(0.05, 0.04, 0.04), 0.8)
	var red = game.mat(Color(0.7, 0.05, 0.05), 0.7)
	var hips = _pv(body, Vector3(0, 0.93, 0))
	tj["hips"] = hips
	_mi(hips, "sphere", Vector3.ZERO, jeans, Vector3(0.34, 0.24, 0.23))
	var spine = _pv(hips, Vector3.ZERO)
	tj["spine"] = spine
	_mi(spine, "torso", Vector3(0, 0.27, 0), jacket, Vector3(1.2, 1.0, 0.75))
	_mi(spine, "box", Vector3(0, 0.56, -0.02), red, Vector3(0.3, 0.07, 0.2))
	_mi(spine, "neck", Vector3(0, 0.62, 0), skin)
	var hd = _pv(spine, Vector3(0, 0.66, 0))
	tj["head"] = hd
	_mi(hd, "sphere", Vector3(0, 0.1, 0), skin, Vector3(0.21, 0.25, 0.23))
	_mi(hd, "sphere", Vector3(0, 0.14, 0.015), hair, Vector3(0.235, 0.2, 0.25))
	_mi(hd, "box", Vector3(0, 0.12, -0.108), game.mat(Color(0.02, 0.02, 0.03), 0.3), Vector3(0.2, 0.04, 0.02))
	for side in [-1.0, 1.0]:
		var key = "l" if side < 0.0 else "r"
		var ua = _pv(spine, Vector3(0.23 * side, 0.5, 0))
		_mi(ua, "uarm", Vector3(0, -0.14, 0), jacket)
		var fa = _pv(ua, Vector3(0, -0.29, 0))
		_mi(fa, "farm", Vector3(0, -0.13, 0), jacket)
		_mi(fa, "sphere", Vector3(0, -0.29, 0), skin, Vector3(0.09, 0.1, 0.09))
		tj["ua" + key] = ua
		tj["fa" + key] = fa
		var th = _pv(hips, Vector3(0.095 * side, -0.02, 0))
		_mi(th, "thigh", Vector3(0, -0.22, 0), jeans)
		var sh = _pv(th, Vector3(0, -0.44, 0))
		_mi(sh, "shin", Vector3(0, -0.22, 0), jeans)
		_mi(sh, "box", Vector3(0, -0.44, -0.05), shoes, Vector3(0.11, 0.07, 0.27))
		tj["th" + key] = th
		tj["sh" + key] = sh


func _install_moisex():
	# Mantener articulaciones originales para la posición del arma, pero ocultar sus mallas.
	for node in body.find_children("*", "MeshInstance3D", true, false):
		node.visible = false
	model_visual = Node3D.new()
	model_visual.set_script(load("res://characters/character_visual.gd"))
	model_visual.name = "MoisexVisual"
	body.add_child(model_visual)
	model_visual.initialize("res://characters/moisex.glb")


func _build_tp_gun():
	if tj.is_empty():
		return
	if tp_gun != null:
		tp_gun.visible = false
		tp_gun.queue_free()
	var w = WEAPONS[cur]
	tp_gun = Node3D.new()
	tj["far"].add_child(tp_gun)
	tp_gun.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0))
	var hp = w["hand"]
	tp_gun.position = Vector3(0, -0.3, 0) - tp_gun.basis * Vector3(hp.x, hp.y, 0.0)
	var loaded = false
	if w.get("glb", false):
		var scene = GunLoader.make(w["model"], true)
		if scene != null:
			tp_gun.add_child(scene)
			loaded = true
	elif w["model"] != "":
		var mesh = load(GUN_DIR + w["model"] + ".obj")
		if mesh != null:
			var mi = MeshInstance3D.new()
			mi.mesh = mesh
			for i in mesh.get_surface_count():
				var m = mesh.surface_get_material(i)
				var nm = ""
				if m != null:
					nm = m.resource_name
				if _gm().has(nm):
					mi.set_surface_override_material(i, _gm()[nm])
			tp_gun.add_child(mi)
			loaded = true
	if not loaded:
		tp_gun.add_child(Kit.instance("launcher"))
	tp_muzzle = Node3D.new()
	tp_muzzle.position = w["muzzle"]
	tp_gun.add_child(tp_muzzle)


func _animate_body(delta, spd):
	if model_visual != null:
		model_visual.set_lod(body.visible, body.visible)
		if spd > 0.15:
			model_visual.play_action(["normal walk", "walk"])
		elif aiming:
			model_visual.play_action(["idle rifle", "idle"])
		else:
			model_visual.play_action(["idle"])
	if not third_person or in_car != null or tj.is_empty():
		return
	var moving = clampf(spd / 1.0, 0.0, 1.0)
	var run = clampf((spd - 3.0) / 4.0, 0.0, 1.0)
	if spd > 0.1:
		body_phase += delta * lerpf(4.5, 2.0, run) * spd
	var amp = (0.45 + 0.5 * run) * moving
	var s = sin(body_phase)
	var c = cos(body_phase)
	var k = clampf(delta * 14.0, 0.0, 1.0)
	tj["thl"].rotation.x = lerpf(tj["thl"].rotation.x, s * amp * 0.95, k)
	tj["thr"].rotation.x = lerpf(tj["thr"].rotation.x, -s * amp * 0.95, k)
	tj["shl"].rotation.x = lerpf(tj["shl"].rotation.x, -(0.08 + maxf(0.0, c) * (0.7 + 0.5 * run) * moving), k)
	tj["shr"].rotation.x = lerpf(tj["shr"].rotation.x, -(0.08 + maxf(0.0, -c) * (0.7 + 0.5 * run) * moving), k)
	var uar = 1.3 if aiming else 0.9
	var far_ = 0.3 if aiming else 0.8
	var ual = 1.1 if aiming else 0.55
	var fal = 0.9
	tj["uar"].rotation.x = lerpf(tj["uar"].rotation.x, uar, k)
	tj["far"].rotation.x = lerpf(tj["far"].rotation.x, far_, k)
	tj["ual"].rotation.x = lerpf(tj["ual"].rotation.x, ual, k)
	tj["fal"].rotation.x = lerpf(tj["fal"].rotation.x, fal, k)
	tj["ual"].rotation.z = lerpf(tj["ual"].rotation.z, -0.25, k)
	tj["spine"].rotation.x = lerpf(tj["spine"].rotation.x, -0.03 - run * 0.15, k)
	tj["head"].rotation.x = lerpf(tj["head"].rotation.x, clampf(pitch, -0.8, 0.8), k)
	tj["hips"].position.y = lerpf(tj["hips"].position.y, 0.93 - absf(s) * 0.03 * amp - run * 0.04, k)


func _update_camera(delta):
	body.visible = third_person and in_car == null and not dead and not cutscene
	var car_view = in_car != null and in_car.get("is_heli") != true
	cam.rotation.x = lerpf(cam.rotation.x, -0.1 if (car_view and third_person) else 0.0, clampf(delta * 6.0, 0.0, 1.0))
	if not third_person:
		cam.position = cam.position.lerp(Vector3.ZERO, clampf(delta * 10.0, 0.0, 1.0))
		return
	var local = Vector3(0.6, 0.2, 3.0)
	if in_car != null:
		if in_car.get("is_heli") == true:
			local = Vector3(0, 3.5, 16.0)
		else:
			local = Vector3(0, 1.7, 7.2)
	elif aiming:
		local = Vector3(0.45, 0.15, 1.7)
	var from = head.global_position
	var desired = head.global_transform * local
	if car_view:
		# cámara centrada en el vehículo (no en el asiento del conductor) para verlo completo
		from = in_car.global_position + Vector3(0, 1.7 + (float(in_car.get("cam_h")) - 2.8 if in_car.get("cam_h") != null else 0.0), 0)
		var cdist = float(in_car.get("cam_dist")) if in_car.get("cam_dist") != null else 7.6
		desired = from + head.global_basis * Vector3(0, 1.2 + (cdist - 7.6) * 0.18, cdist)
	var q = PhysicsRayQueryParameters3D.create(from, desired, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		desired = hit["position"] + (from - desired).normalized() * 0.3
	var k = 1.0
	if in_car == null:
		k = clampf(delta * 22.0, 0.0, 1.0)
	cam.global_position = cam.global_position.lerp(desired, k)


# ------------------------------------------------------------------ paracaídas y caída
func _build_canopy():
	canopy = Node3D.new()
	canopy.visible = false
	add_child(canopy)
	var top = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radial_segments = 16
	sm.rings = 8
	top.mesh = sm
	top.scale = Vector3(5.2, 2.2, 5.2)
	top.position = Vector3(0, 5.0, 0)
	top.material_override = game.mat(Color(0.8, 0.1, 0.1), 0.8)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.add_child(top)
	var stripe = MeshInstance3D.new()
	stripe.mesh = sm
	stripe.scale = Vector3(5.25, 2.25, 1.6)
	stripe.position = Vector3(0, 5.0, 0)
	stripe.material_override = game.mat(Color(0.95, 0.95, 0.95), 0.8)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.add_child(stripe)
	var lm = game.mat(Color(0.1, 0.1, 0.1), 0.9)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var a = Vector3(sx * 2.2, 4.4, sz * 2.2)
			var b = Vector3(sx * 0.15, 1.5, sz * 0.1)
			var l = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = 0.012
			cm.bottom_radius = 0.012
			cm.height = a.distance_to(b)
			cm.radial_segments = 4
			l.mesh = cm
			l.material_override = lm
			l.position = (a + b) / 2.0
			l.basis = Basis(Quaternion(Vector3.UP, (a - b).normalized()))
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			canopy.add_child(l)


func _toggle_chute():
	chute = not chute
	canopy.visible = chute
	game.msg("Paracaídas abierto" if chute else "Paracaídas cortado", 1.5)


func _ground_near(dist: float) -> bool:
	var q = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, -dist, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _land(pre_v: float):
	if chute:
		chute = false
		canopy.visible = false
		return
	if pre_v < -14.0:
		take_damage((-pre_v - 14.0) * 7.0)


func _bail_out():
	var c = in_car
	in_car = null
	c.driven = false
	c.stop_engine()
	global_position = c.global_position + c.global_transform.basis.x * -3.5 + Vector3(0, 0.5, 0)
	yaw = c.rotation.y
	look_yaw = 0.0
	col.set_deferred("disabled", false)
	velocity = Vector3(c.velocity.x * 0.7, -2.0, c.velocity.z * 0.7)
	game.set_radio(false)
	game.msg(Hints.fmt("¡Saltaste! Pulsa {parachute} para abrir el paracaídas"), 4.0)


# ------------------------------------------------------------------ misil guiado
func _update_lock(delta):
	var tank_aim = in_car != null and in_car.get("lock_aim") == true
	if not tank_aim and (not weapon_equipped or not WEAPONS[cur].get("rocket", false) or not aiming or in_car != null):
		lock_target = null
		lock_t = 0.0
		lock_state = 0
		lock_scan_t = 0.0
		return
	lock_scan_t-=delta
	var tgt=lock_target if is_instance_valid(lock_target) and not lock_target.dead else null
	if lock_scan_t<=0.0:
		tgt=RocketTargeting.select_target(cam,tgt)
		lock_scan_t=RocketTargeting.SCAN_INTERVAL
	if tgt != null and tgt == lock_target:
		lock_t += delta
	else:
		lock_target = tgt
		lock_t = 0.0
	if lock_target == null:
		lock_state = 0
	elif lock_t >= RocketTargeting.LOCK_SECONDS:
		lock_state = 2
	else:
		lock_state = 1
