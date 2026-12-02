extends CharacterBody3D
## Helicópteros: noticias (patrullan), policía (te persiguen) y uno pilotable.

const VehicleModels = preload("res://vehicle_models.gd")
const EnemyAim = preload("res://enemy_aim.gd")
const Kit = preload("res://vehicle_kit.gd")

const POLICE_MAX_ALTITUDE = 150.0
const POLICE_AIR_OFFSET = 6.0
const POLICE_GROUND_OFFSET = 38.0
const POLICE_CLEARANCE = 12.0
const POLICE_SCAN_INTERVAL = 0.25
const POLICE_LOOK_AHEAD = 40.0

var game
var kind = "news"           # news, police, player
var mode = "parked"         # parked, patrol, police, leave, falling, wreck
var is_heli = true
var ai = false
var driven = false
var dead = false
var no_enter = false
var speed = 0.0
var health = 300.0
var vy = 0.0
var life = 0.0
var seat = Vector3(0.0, -0.7, -1.1)
var exit_offset = Vector3(-3.4, 0.3, 0.0)
var rotor_speed = 0.0
var rotor
var coaxial = false
var disc2
var visual_materials: Array = []
var tail_rotor
var disc
var model
var body_mat
var angle = 0.0
var radius = 220.0
var alt = 120.0
var orbit_dir = 1.0
var snd
var spot
var headlight   # faro frontal del helicóptero pilotable (solo de noche)
var smoke
var fire_cd = 0.0
var burst = 0
var burst_cd = 2.0
var rocket_cd = 0.0
var shots = 0
var vel_h = Vector3.ZERO
var max_health = 300.0
var police_clearance = POLICE_CLEARANCE
var police_scan_cd = 0.0


func _mat(c: Color, rough := 0.4, metal := 0.5, emit := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.5
	return m


func _box(pos: Vector3, size: Vector3, m: Material, parent = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	if parent == null:
		parent = model
	parent.add_child(mi)
	return mi


func _sphere(pos: Vector3, sc: Vector3, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.scale = sc
	mi.material_override = m
	mi.position = pos
	model.add_child(mi)
	return mi


func setup(g, k: String):
	game = g
	kind = k
	collision_layer = 8
	collision_mask = 1 | 8
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_to_group("car")
	var bc = Color(0.92, 0.92, 0.95)
	if kind == "police":
		bc = Color(0.08, 0.12, 0.28)
		health = 350.0
		add_to_group("police_heli")
		no_enter = true
		collision_mask = 0
	elif kind == "news":
		health = 250.0
		no_enter = true
		collision_mask = 0
	else:
		bc = Color(0.13, 0.15, 0.13)
	max_health = health
	model = Node3D.new()
	add_child(model)
	body_mat = _mat(bc, 0.3, 0.6)
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 0.6
	body_mat.clearcoat_roughness = 0.15
	var accent_col = Color(0.95, 0.95, 0.98)
	if kind == "news":
		accent_col = Color(0.85, 0.1, 0.1)
	var accent = _mat(accent_col, 0.4, 0.2)
	coaxial = kind in ["player","police"]
	if coaxial:
		var imported = VehicleModels.install_heli(model,visual_materials)
		rotor=imported.lower
		tail_rotor=imported.upper
		disc=_rotor_disc(rotor,imported.lower_radius)
		disc2=_rotor_disc(tail_rotor,imported.upper_radius)
		seat=Vector3(-0.42,-0.12,-1.85)
	else:
		model.add_child(Kit.instance("heli_" + kind, {"body": body_mat, "accent": accent}))
		# rotor principal (4 palas con puntas de color)
		rotor = Node3D.new()
		rotor.position = Vector3(0, 2.85, 0)
		model.add_child(rotor)
		rotor.add_child(Kit.instance("rotor_main", {}, false))
		disc = MeshInstance3D.new()
		var dm = CylinderMesh.new()
		dm.top_radius = 6.0
		dm.bottom_radius = 6.0
		dm.height = 0.02
		dm.radial_segments = 24
		disc.mesh = dm
		var dmat = StandardMaterial3D.new()
		dmat.albedo_color = Color(0.1, 0.1, 0.12, 0.16)
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		disc.material_override = dmat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.visible = false
		rotor.add_child(disc)
		# rotor de cola
		tail_rotor = Node3D.new()
		tail_rotor.position = Vector3(0.3, 2.0, 6.8)
		model.add_child(tail_rotor)
		tail_rotor.add_child(Kit.instance("rotor_tail", {}, false))
	# colisión
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(2.3, 2.4, 5.0)
	cs.shape = bs
	cs.position = Vector3(0, 1.2, 0)
	add_child(cs)
	# sonido
	snd = AudioStreamPlayer3D.new()
	snd.stream = game.sounds["heli"]
	snd.unit_size = 45.0
	snd.max_distance = 700.0
	snd.volume_db = -2.0
	add_child(snd)
	if kind == "police":
		spot = SpotLight3D.new()
		spot.position = Vector3(0, 0.6, -1.8)
		spot.spot_range = 150.0
		spot.spot_angle = 11.0
		spot.light_energy = 14.0
		spot.light_color = Color(1.0, 0.97, 0.88)
		add_child(spot)
	elif kind == "player":
		# faro delantero: ilumina solo el frente y un poco hacia abajo; se sigue la inclinación del fuselaje
		headlight = SpotLight3D.new()
		headlight.position = Vector3(0, 0.62, -2.05)
		headlight.rotation_degrees = Vector3(-16, 0, 0)
		headlight.spot_range = 95.0
		headlight.spot_angle = 24.0
		headlight.spot_attenuation = 0.85
		headlight.light_energy = 0.0
		headlight.light_color = Color(1.0, 0.96, 0.85)
		headlight.visible = false
		model.add_child(headlight)


func _rotor_disc(parent: Node3D, radius_value: float) -> MeshInstance3D:
	var visual = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius=radius_value
	mesh.bottom_radius=radius_value
	mesh.height=0.015
	mesh.radial_segments=32
	visual.mesh=mesh
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(0.08,0.10,0.10,0.10)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	visual.material_override=material
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.hide()
	parent.add_child(visual)
	return visual


func place_parked(pos: Vector3, yaw: float):
	mode = "parked"
	global_position = pos
	rotation.y = yaw


func start_patrol(r: float, a: float, d: float, ang0: float):
	mode = "patrol"
	radius = r
	alt = a
	orbit_dir = d
	angle = ang0
	rotor_speed = 38.0
	global_position = Vector3(cos(angle) * radius, alt, sin(angle) * radius)


func start_police(pos: Vector3):
	mode = "police"
	global_position = _police_inside_map(pos)
	# La entrada usa la misma altura que el combate, sin sumar otros 90 metros.
	var height = _police_combat_height(game.player) if game.player != null else POLICE_GROUND_OFFSET
	police_clearance = _police_path_clearance(global_position)
	global_position.y = minf(maxf(height, police_clearance), POLICE_MAX_ALTITUDE)
	police_scan_cd = 0.0
	rotor_speed = 38.0
	angle = randf() * TAU
	orbit_dir = 1.0 if randf() < 0.5 else -1.0


func retire():
	if mode != "police":
		return
	mode = "leave"
	remove_from_group("police_heli")
	if spot != null:
		spot.visible = false
	get_tree().create_timer(14.0).timeout.connect(queue_free)


func start_engine():
	pass


func stop_engine():
	pass


func can_exit() -> bool:
	if absf(speed) > 8.0:
		return false
	var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, -3.0, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func get_exit_position() -> Vector3:
	var space = get_world_3d().direct_space_state
	for off in [Vector3(-3.4, 0, 0), Vector3(3.4, 0, 0), Vector3(0, 0, 5.5), Vector3(0, 0, -4.5)]:
		var p = global_transform * off
		var q = PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, -3.0, 0), 1)
		var hit = space.intersect_ray(q)
		if not hit.is_empty():
			return hit["position"] + Vector3(0, 0.15, 0)
	return global_position + Vector3(0, 3.0, 0)


# ------------------------------------------------------------------ física
func _physics_process(delta):
	life += delta
	var spin = 0.0
	if driven or mode == "patrol" or mode == "police" or mode == "leave" or mode == "falling":
		spin = 38.0
	rotor_speed = move_toward(rotor_speed, spin, 12.0 * delta)
	if headlight != null:
		var want_l = 18.0 * game.lights if (driven and mode != "wreck") else 0.0
		headlight.light_energy = lerpf(headlight.light_energy, want_l, clampf(delta * 6.0, 0.0, 1.0))
		headlight.visible = headlight.light_energy > 0.05
	rotor.rotation.y += rotor_speed * delta
	if coaxial: tail_rotor.rotation.y -= rotor_speed * delta
	else: tail_rotor.rotation.x += rotor_speed * 1.6 * delta
	disc.visible = rotor_speed > 22.0
	if disc2!=null:disc2.visible=disc.visible
	if rotor_speed > 3.0:
		if not snd.playing:
			snd.play()
		snd.pitch_scale = 0.75 + rotor_speed / 38.0 * 0.35
	elif snd.playing:
		snd.stop()
	if mode == "wreck":
		return
	if mode == "falling":
		_fall(delta)
	elif driven:
		_player(delta)
	elif mode == "patrol":
		_patrol(delta)
	elif mode == "police":
		_police(delta)
	elif mode == "leave":
		var f = -global_transform.basis.z
		global_position += (f * 30.0 + Vector3(0, 9.0, 0)) * delta
		model.rotation.x = lerpf(model.rotation.x, -0.2, delta * 2.0)
	else:
		if global_position.y > 0.06:
			vy -= 12.0 * delta
			velocity = Vector3(0, vy, 0)
			move_and_slide()
			if get_slide_collision_count() > 0:
				if vy < -10.0 and not dead:
					health = 0.0
					_destroy(false)
				vy = 0.0
		else:
			vy = 0.0
		speed = move_toward(speed, 0.0, 10.0 * delta)
		model.rotation.x = lerpf(model.rotation.x, 0.0, delta * 3.0)
		model.rotation.z = lerpf(model.rotation.z, 0.0, delta * 3.0)


func _player(delta):
	var thr = Input.get_axis("move_back", "move_fwd")
	var yawin = Input.get_axis("move_right", "move_left")
	var up = 0.0
	up = Input.get_action_strength("heli_up") - Input.get_action_strength("heli_down")
	var power = clampf((rotor_speed - 20.0) / 18.0, 0.0, 1.0)
	var tgt = thr * (48.0 if thr > 0.0 else 16.0) * power
	speed = move_toward(speed, tgt, 22.0 * delta)
	rotation.y += yawin * 1.3 * delta * power
	vy = move_toward(vy, up * 14.0 * power if power > 0.5 else minf(up * 14.0 * power, 0.0), 18.0 * delta)
	if power < 0.5 and global_position.y > 0.5:
		vy = minf(vy, -4.0)
	var gq = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, -12.0, 0), 1)
	var gh = get_world_3d().direct_space_state.intersect_ray(gq)
	if not gh.is_empty():
		var dist_g = global_position.y + 0.5 - gh["position"].y
		vy = maxf(vy, -clampf(dist_g * 0.8, 2.5, 14.0))
	var fwd = Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	velocity = fwd * speed + Vector3(0, vy, 0)
	move_and_slide()
	var want = velocity.length()
	var real = get_real_velocity().length()
	if want > 6.0 and real < want * 0.5:
		game.play_at(game.sounds["crash"], global_position, 0.0, 40.0)
		take_damage((want - real) * 4.0, Vector3.ZERO, false, true)
		speed *= 0.3
		vy *= 0.3
	if global_position.y > 160.0:
		global_position.y = 160.0
		vy = minf(vy, 0.0)
	model.rotation.x = lerpf(model.rotation.x, -thr * 0.22 * power, clampf(delta * 3.0, 0.0, 1.0))
	model.rotation.z = lerpf(model.rotation.z, yawin * 0.28 * power, clampf(delta * 3.0, 0.0, 1.0))
	_weapons(delta)


func _weapons(delta):
	fire_cd -= delta
	rocket_cd -= delta
	var pl = game.player
	if pl == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var cam = pl.cam
	var cb = cam.global_transform.basis
	var nose = model.global_transform*Vector3(0,1.0,-3.65) if coaxial else global_position + Vector3(0, 0.7, 0) + (-global_transform.basis.z) * 2.8
	if Input.is_action_pressed("fire_heli") and fire_cd <= 0.0:
		fire_cd = 0.07
		shots += 1
		var dir = (-cb.z + cb.x * randf_range(-0.012, 0.012) + cb.y * randf_range(-0.012, 0.012)).normalized()
		var q = PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * 600.0, 1 | 4 | 8, [get_rid()])
		var hit = get_world_3d().direct_space_state.intersect_ray(q)
		var end = cam.global_position + dir * 600.0
		if not hit.is_empty():
			end = hit["position"]
			var c = hit["collider"]
			if c.has_method("take_damage"):
				pl.hit_t = 0.15
				c.take_damage(14.0, global_position, true)
			game.spark(end)
			game.bullet_hole(end, hit["normal"], c)
		game.tracer(nose, end)
		if shots % 2 == 0:
			game.play_at(game.sounds["uzi"], nose, -2.0, 40.0)
		if shots % 5 == 0:
			game.alert_npcs(end, 40.0)
	if Input.is_action_just_pressed("rocket_heli") and rocket_cd <= 0.0:
		rocket_cd = 1.6
		game.sfx_shot("rocket", nose)
		var tgt = null
		var rq = PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cb.z * 500.0, 1 | 8, [get_rid()])
		var rh = get_world_3d().direct_space_state.intersect_ray(rq)
		if not rh.is_empty() and rh["collider"].is_in_group("car") and not rh["collider"].dead:
			tgt = rh["collider"]
			game.msg("¡Misil guiado!", 1.0)
		game.fire_rocket(nose, -cb.z, tgt)


func _patrol(delta):
	angle += orbit_dir * delta * (28.0 / radius)
	var tgt = Vector3(cos(angle) * radius, alt, sin(angle) * radius)
	global_position = global_position.lerp(tgt, clampf(delta * 1.5, 0.0, 1.0))
	var tang = Vector3(-sin(angle), 0, cos(angle)) * orbit_dir
	rotation.y = lerp_angle(rotation.y, atan2(-tang.x, -tang.z), clampf(delta * 1.5, 0.0, 1.0))
	speed = 28.0
	model.rotation.x = lerpf(model.rotation.x, -0.12, delta * 2.0)
	model.rotation.z = lerpf(model.rotation.z, orbit_dir * 0.12, delta * 2.0)


func _police_combat_height(p) -> float:
	var base = p.global_position.y
	var offset = POLICE_GROUND_OFFSET
	if is_instance_valid(p.in_car) and p.in_car.get("is_heli") == true and not p.in_car.dead:
		base = p.in_car.global_position.y
		offset = POLICE_AIR_OFFSET
	return clampf(base + offset, 20.0, POLICE_MAX_ALTITUDE)


func _police_inside_map(pos: Vector3) -> Vector3:
	var limit = float(game.WALL) - 20.0
	return Vector3(clampf(pos.x, -limit, limit), pos.y, clampf(pos.z, -limit, limit))


func _police_path_clearance(target: Vector3) -> float:
	# Nueve rayos cada cuarto de segundo cubren el fuselaje y anticipan los tejados.
	var path = target - global_position
	path.y = 0.0
	path = path.limit_length(POLICE_LOOK_AHEAD)
	var side = Vector3(-path.z, 0.0, path.x).normalized() * 6.0
	if path.length_squared() < 0.01:
		side = Vector3(6.0, 0.0, 0.0)
	var safe_height = POLICE_CLEARANCE
	var space = get_world_3d().direct_space_state
	for along in [0.0, 0.5, 1.0]:
		for lateral in [-1.0, 0.0, 1.0]:
			var at = global_position + path * along + side * lateral
			var q = PhysicsRayQueryParameters3D.create(Vector3(at.x, 256.0, at.z), Vector3(at.x, -60.0, at.z), 1)
			var hit = space.intersect_ray(q)
			if not hit.is_empty():
				safe_height = maxf(safe_height, hit["position"].y + POLICE_CLEARANCE)
	return safe_height


func _police(delta):
	var p = game.player
	if p == null:
		return
	angle += delta * 0.3 * orbit_dir
	var tgt = _police_inside_map(p.global_position + Vector3(cos(angle) * 45.0, 0.0, sin(angle) * 45.0))
	police_scan_cd -= delta
	if police_scan_cd <= 0.0:
		police_scan_cd = POLICE_SCAN_INTERVAL
		police_clearance = _police_path_clearance(tgt)
	tgt.y = minf(maxf(_police_combat_height(p), police_clearance), POLICE_MAX_ALTITUDE)
	var vel = (tgt - global_position) * 0.9
	if vel.length() > 40.0:
		vel = vel.normalized() * 40.0
	# Antes de cruzar un edificio, gana el despeje necesario en vez de atravesarlo.
	var advance = clampf(1.0 - maxf(police_clearance - global_position.y, 0.0) / 8.0, 0.0, 1.0)
	vel.x *= advance
	vel.z *= advance
	global_position += vel * delta
	speed = vel.length()
	var to_p = p.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-to_p.x, -to_p.z), clampf(delta * 2.0, 0.0, 1.0))
	model.rotation.x = lerpf(model.rotation.x, -clampf(vel.length() / 40.0, 0.0, 1.0) * 0.2, delta * 2.0)
	if spot != null:
		spot.look_at(p.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	if game.wanted() >= 3 and not p.dead:
		burst_cd -= delta
		if burst > 0:
			fire_cd -= delta
			if fire_cd <= 0.0:
				fire_cd = 0.16
				burst -= 1
				_shoot_player(p)
		elif burst_cd <= 0.0 and to_p.length() < 130.0:
			burst = 6
			burst_cd = randf_range(3.2, 4.8)


func _shoot_player(p):
	var from = global_position + Vector3(0, 0.7, 0) + (-global_transform.basis.z) * 2.8
	var shot = EnemyAim.fire(self,p,from,"heli",5.0)
	if not shot.fired:return
	shots += 1
	if shots % 2 == 0:
		game.sfx_npc_shot(from)


func _fall(delta):
	vy -= 22.0 * delta
	rotation.y += 3.0 * delta
	model.rotation.z = lerpf(model.rotation.z, 0.6, delta * 2.0)
	velocity = Vector3(vel_h.x, vy, vel_h.z)
	move_and_slide()
	if get_slide_collision_count() > 0 or global_position.y < 0.3:
		mode = "wreck"
		rotor_speed = 0.0
		game.explode(global_position + Vector3(0, 1.0, 0), 12.0, 180.0, false)
		body_mat.albedo_color = Color(0.04, 0.04, 0.04)
		for material in visual_materials:material.albedo_color=Color(0.055,0.055,0.055)
		no_enter = true
		if snd.playing:
			snd.stop()


# ------------------------------------------------------------------ daño
func take_damage(dmg, _from_pos = Vector3.ZERO, by_player = false, explosive = false):
	if dead:
		return
	if explosive:
		health -= dmg
	else:
		health -= dmg * 0.7
	if health < 100.0 and smoke == null:
		_make_smoke()
	if health <= 0.0:
		_destroy(by_player)


func _make_smoke():
	smoke = CPUParticles3D.new()
	smoke.amount = 30
	smoke.lifetime = 2.0
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 4.0
	smoke.gravity = Vector3(0, 0.5, 0)
	var sm = SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	smoke.mesh = sm
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.1, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.material_override = m
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.2
	smoke.position = Vector3(0, 2.0, 1.0)
	add_child(smoke)


func _destroy(by_player):
	dead = true
	no_enter = true
	var was_driven = driven
	if kind == "police":
		remove_from_group("police_heli")
	if spot != null:
		spot.visible = false
	var f = -global_transform.basis.z
	vel_h = f * speed * 0.6
	vy = 0.0
	mode = "falling"
	collision_mask = 1
	if smoke == null:
		_make_smoke()
	game.explode(global_position + Vector3(0, 1.0, 0), 9.0, 120.0, by_player)
	if was_driven:
		game.msg("Tu helicóptero fue destruido", 3.0)
