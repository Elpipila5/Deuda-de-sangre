extends CharacterBody3D
## Helicópteros: noticias (patrullan), policía (te persiguen) y uno pilotable.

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
var smoke
var fire_cd = 0.0
var burst = 0
var burst_cd = 2.0
var rocket_cd = 0.0
var shots = 0
var vel_h = Vector3.ZERO
var max_health = 300.0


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
	var dark = _mat(Color(0.04, 0.04, 0.05), 0.5, 0.4)
	var glass = _mat(Color(0.05, 0.1, 0.16), 0.05, 0.9)
	_sphere(Vector3(0, 1.3, 0), Vector3(2.1, 2.0, 4.6), body_mat)
	_sphere(Vector3(0, 1.45, -1.6), Vector3(1.9, 1.5, 1.9), glass).scale = Vector3(1.9, 1.5, 1.9)
	_box(Vector3(0, 1.5, 4.5), Vector3(0.4, 0.45, 5.0), body_mat)
	_box(Vector3(0, 2.0, 6.8), Vector3(0.1, 1.2, 0.9), body_mat)
	_box(Vector3(0, 1.5, 6.4), Vector3(1.8, 0.07, 0.55), body_mat)
	_box(Vector3(0, 0.85, -1.8), Vector3(1.5, 0.2, 0.5), dark)
	_box(Vector3(0, 0.55, -0.4), Vector3(0.5, 0.25, 0.5), dark)
	# livery
	if kind == "police":
		_box(Vector3(0, 1.3, 0.2), Vector3(2.12, 0.28, 2.2), _mat(Color(0.95, 0.95, 0.98), 0.4, 0.2))
		_box(Vector3(0, 2.34, -0.3), Vector3(0.5, 0.1, 0.9), _mat(Color(0.1, 0.3, 1.0), 0.3, 0.0, true))
	elif kind == "news":
		_box(Vector3(0, 1.2, 0.3), Vector3(2.12, 0.3, 2.0), _mat(Color(0.85, 0.1, 0.1), 0.4, 0.2))
	# skids
	var sk = _mat(Color(0.08, 0.08, 0.09), 0.5, 0.5)
	for sx in [-1.1, 1.1]:
		var skid = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.06
		cm.height = 4.2
		cm.radial_segments = 6
		skid.mesh = cm
		skid.material_override = sk
		skid.rotation_degrees = Vector3(90, 0, 0)
		skid.position = Vector3(sx, 0.1, 0)
		model.add_child(skid)
		for sz in [-1.0, 1.0]:
			_box(Vector3(sx * 0.95, 0.32, sz), Vector3(0.07, 0.5, 0.07), sk)
	# rotor principal
	_box(Vector3(0, 2.55, 0), Vector3(0.25, 0.5, 0.25), dark)
	rotor = Node3D.new()
	rotor.position = Vector3(0, 2.85, 0)
	model.add_child(rotor)
	var bl = _mat(Color(0.05, 0.05, 0.06), 0.6, 0.3)
	_box(Vector3.ZERO, Vector3(12.0, 0.05, 0.38), bl, rotor)
	var b2 = _box(Vector3.ZERO, Vector3(12.0, 0.05, 0.38), bl, rotor)
	b2.rotation_degrees = Vector3(0, 90, 0)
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
	_box(Vector3.ZERO, Vector3(0.04, 1.5, 0.14), bl, tail_rotor)
	var t2 = _box(Vector3.ZERO, Vector3(0.04, 1.5, 0.14), bl, tail_rotor)
	t2.rotation_degrees = Vector3(90, 0, 0)
	# luz de navegación
	_box(Vector3(0, 2.4, 6.8), Vector3(0.15, 0.15, 0.15), _mat(Color(1.0, 0.1, 0.1), 0.3, 0.0, true))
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
	global_position = pos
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
	if driven and game.misiones != null and game.misiones.blocks_player_input():
		return
	life += delta
	var spin = 0.0
	if driven or mode == "patrol" or mode == "police" or mode == "leave" or mode == "falling":
		spin = 38.0
	rotor_speed = move_toward(rotor_speed, spin, 12.0 * delta)
	rotor.rotation.y += rotor_speed * delta
	tail_rotor.rotation.x += rotor_speed * 1.6 * delta
	disc.visible = rotor_speed > 22.0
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
	if Input.is_action_pressed("jump"):
		up += 1.0
	if Input.is_action_pressed("sprint"):
		up -= 1.0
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
	var nose = global_position + Vector3(0, 0.7, 0) + (-global_transform.basis.z) * 2.8
	if Input.is_action_pressed("shoot") and fire_cd <= 0.0:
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
		game.tracer(nose, end)
		if shots % 2 == 0:
			game.play_at(game.sounds["uzi"], nose, -2.0, 40.0)
		if shots % 5 == 0:
			game.alert_npcs(end, 40.0)
	if Input.is_action_just_pressed("aim") and rocket_cd <= 0.0:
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


func _police(delta):
	var p = game.player
	if p == null:
		return
	angle += delta * 0.3 * orbit_dir
	var dcen = Vector2(global_position.x, global_position.z).length()
	var extra = clampf(1.0 - dcen / 220.0, 0.0, 1.0) * 85.0
	var tgt = p.global_position + Vector3(cos(angle) * 45.0, 55.0 + extra, sin(angle) * 45.0)
	var vel = (tgt - global_position) * 0.9
	if vel.length() > 40.0:
		vel = vel.normalized() * 40.0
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
				fire_cd = 0.1
				burst -= 1
				_shoot_player(p)
		elif burst_cd <= 0.0 and to_p.length() < 130.0:
			burst = 8
			burst_cd = randf_range(2.5, 4.0)


func _shoot_player(p):
	var from = global_position + Vector3(0, 0.7, 0) + (-global_transform.basis.z) * 2.8
	var tgt = p.global_position + Vector3(0, 1.0, 0)
	var q = PhysicsRayQueryParameters3D.create(from, tgt, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	shots += 1
	if shots % 2 == 0:
		game.sfx_npc_shot(from)
	var end = tgt + Vector3(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0), randf_range(-1.5, 1.5))
	game.tracer(from, end)
	if randf() < 0.22:
		p.take_damage(6.0, global_position, false)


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
