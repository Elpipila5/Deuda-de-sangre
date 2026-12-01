extends CharacterBody3D
## Coche arcade: tráfico con IA, estacionados, y manejable por el jugador.

var game
var ai = false
var driven = false
var dead = false
var speed = 0.0
var max_speed = 32.0
var health = 100.0
var vy = 0.0
var was_floor = true
var cruise = 11.0
var from_node = Vector2i.ZERO
var to_node = Vector2i.ZERO
var dir2 = Vector2i(0, -1)
var next_dir2 = Vector2i(0, -1)
var blocked_t = 0.0
var ghost_t = 0.0
var body_mat
var wheel_mesh
var engine
var smoke
var lights = []
var rc = 0
var move_dir = Vector3.ZERO
var max_health = 100.0
var seat = Vector3(-0.45, -0.4, -0.15)
var exit_offset = Vector3(-2.3, 0.2, 0.0)
var no_enter = false


func _new_mat(c: Color, rough: float, metal: float, emit := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.0
	return m


func _part(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func setup(c: Color, g):
	game = g
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	floor_snap_length = 0.35
	add_to_group("car")
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(2.0, 1.2, 4.4)
	cs.shape = bs
	cs.position = Vector3(0, 0.8, 0)
	add_child(cs)
	body_mat = _new_mat(c, 0.3, 0.6)
	_part(Vector3(1.9, 0.55, 4.3), Vector3(0, 0.6, 0), body_mat)
	_part(Vector3(1.72, 0.5, 2.2), Vector3(0, 1.12, 0.35), _new_mat(Color(0.08, 0.12, 0.18), 0.1, 0.8))
	_part(Vector3(1.78, 0.08, 2.0), Vector3(0, 1.4, 0.35), body_mat)
	var hl = _new_mat(Color(1.0, 0.95, 0.7), 0.3, 0.0, true)
	var tl = _new_mat(Color(1.0, 0.1, 0.1), 0.3, 0.0, true)
	_part(Vector3(0.4, 0.2, 0.1), Vector3(-0.65, 0.65, -2.16), hl)
	_part(Vector3(0.4, 0.2, 0.1), Vector3(0.65, 0.65, -2.16), hl)
	_part(Vector3(0.4, 0.2, 0.1), Vector3(-0.65, 0.7, 2.16), tl)
	_part(Vector3(0.4, 0.2, 0.1), Vector3(0.65, 0.7, 2.16), tl)
	var wm = _new_mat(Color(0.05, 0.05, 0.05), 0.9, 0.0)
	for sx in [-0.98, 0.98]:
		for sz in [-1.4, 1.4]:
			var w = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = 0.38
			cm.bottom_radius = 0.38
			cm.height = 0.3
			cm.radial_segments = 12
			w.mesh = cm
			w.material_override = wm
			w.position = Vector3(sx, 0.38, sz)
			w.rotation_degrees = Vector3(0, 0, 90)
			add_child(w)
	var trim = _new_mat(Color(0.04, 0.04, 0.045), 0.5, 0.3)
	_part(Vector3(1.96, 0.22, 0.18), Vector3(0, 0.42, -2.2), trim)
	_part(Vector3(1.96, 0.22, 0.18), Vector3(0, 0.42, 2.2), trim)
	_part(Vector3(1.0, 0.16, 0.05), Vector3(0, 0.62, -2.17), trim)
	_part(Vector3(0.12, 0.1, 0.22), Vector3(-1.02, 1.02, -0.55), body_mat)
	_part(Vector3(0.12, 0.1, 0.22), Vector3(1.02, 1.02, -0.55), body_mat)
	_part(Vector3(0.5, 0.14, 0.02), Vector3(0, 0.55, 2.24), _new_mat(Color(0.9, 0.9, 0.85), 0.5, 0.0))
	var rim = _new_mat(Color(0.7, 0.72, 0.78), 0.25, 0.9)
	for sx2 in [-1.14, 1.14]:
		for sz2 in [-1.4, 1.4]:
			var hub = MeshInstance3D.new()
			var hm = CylinderMesh.new()
			hm.top_radius = 0.22
			hm.bottom_radius = 0.22
			hm.height = 0.05
			hm.radial_segments = 10
			hub.mesh = hm
			hub.material_override = rim
			hub.position = Vector3(sx2, 0.38, sz2)
			hub.rotation_degrees = Vector3(0, 0, 90)
			add_child(hub)
	# volante (se ve en primera persona)
	var pivot = Node3D.new()
	pivot.position = Vector3(-0.45, 0.98, -0.5)
	pivot.rotation_degrees = Vector3(72, 0, 0)
	add_child(pivot)
	wheel_mesh = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.2
	tm.rings = 12
	tm.ring_segments = 6
	wheel_mesh.mesh = tm
	wheel_mesh.material_override = _new_mat(Color(0.05, 0.05, 0.05), 0.6, 0.0)
	pivot.add_child(wheel_mesh)


func _grid_vec(d: Vector2i) -> Vector3:
	return Vector3(d.x, 0, d.y)


func start_ai(a: Vector2i, d: Vector2i, t: float):
	ai = true
	from_node = a
	dir2 = d
	to_node = a + d
	next_dir2 = _pick_dir(to_node, dir2)
	var d3 = _grid_vec(d)
	var r3 = Vector3(-d.y, 0, d.x)
	position = game.node_pos(a) + d3 * game.PITCH * t + r3 * game.LANE + Vector3(0, 0.05, 0)
	rotation.y = atan2(-d3.x, -d3.z)
	cruise = randf_range(9.0, 14.0)
	speed = cruise


func place_parked(a: Vector2i, d: Vector2i, t: float):
	ai = false
	var d3 = _grid_vec(d)
	var r3 = Vector3(-d.y, 0, d.x)
	position = game.node_pos(a) + d3 * game.PITCH * t + r3 * 6.2 + Vector3(0, 0.05, 0)
	rotation.y = atan2(-d3.x, -d3.z)
	speed = 0.0


func _pick_dir(node: Vector2i, cur: Vector2i) -> Vector2i:
	var opts = []
	var right = Vector2i(-cur.y, cur.x)
	var left = Vector2i(cur.y, -cur.x)
	if game.node_ok(node + cur):
		opts.append(cur)
		opts.append(cur)
	if game.node_ok(node + right):
		opts.append(right)
	if game.node_ok(node + left):
		opts.append(left)
	if opts.is_empty():
		return -cur
	return opts[randi() % opts.size()]


# ------------------------------------------------------------------ física
func _physics_process(delta):
	if driven and game.misiones != null and game.misiones.blocks_player_input():
		return
	if dead:
		return
	if driven:
		_drive(delta)
	elif ai:
		_ai(delta)
	else:
		if absf(speed) < 0.05:
			speed = 0.0
			return
		speed = move_toward(speed, 0.0, 10.0 * delta)
	_move(delta)
	rc += 1
	if absf(speed) > 5.0 and (driven or rc % 3 == 0):
		_check_runover()


func _move(delta):
	var before = speed
	var fwd_dir = -global_transform.basis.z
	if move_dir == Vector3.ZERO:
		move_dir = fwd_dir
	var gp = 1.0
	if driven:
		gp = game.grip()
	move_dir = move_dir.lerp(fwd_dir, clampf(delta * (2.5 + 9.0 * gp), 0.0, 1.0)).normalized()
	velocity = move_dir * speed
	velocity.y = vy
	move_and_slide()
	var rv = get_real_velocity()
	if is_on_floor():
		vy = 0.0
		was_floor = true
	else:
		if was_floor:
			vy = maxf(rv.y, 0.0)
			was_floor = false
		vy -= 24.0 * delta
	if driven and absf(before) > 6.0:
		for i in get_slide_collision_count():
			var cl = get_slide_collision(i).get_collider()
			if cl != null and cl.is_in_group("destructible"):
				cl.take_damage(absf(before) * 6.0, global_position, true)
	var real = Vector2(rv.x, rv.z).length()
	if absf(before) > 4.0 and real < absf(before) * 0.5:
		if driven:
			game.play_at(game.sounds["crash"], global_position, 0.0)
			take_damage((absf(before) - real) * 2.5)
		speed *= 0.3


func _drive(delta):
	var gr = game.grip()
	var thr = Input.get_axis("move_back", "move_fwd")
	var steer = Input.get_axis("move_right", "move_left")
	if thr > 0.0:
		speed += thr * 17.0 * (0.6 + 0.4 * gr) * maxf(0.15, 1.0 - speed / (max_speed * 1.1)) * delta
	elif thr < 0.0:
		if speed > 0.5:
			speed -= 36.0 * gr * delta
		else:
			speed += thr * 9.0 * delta
	else:
		speed = move_toward(speed, 0.0, 5.0 * delta)
	var hand = Input.is_action_pressed("jump")
	if hand:
		speed = move_toward(speed, 0.0, 35.0 * gr * delta)
	speed = clampf(speed, -9.0, max_speed)
	var dirn = 1.0 if speed >= 0.0 else -1.0
	var turn = steer * 1.9 * clampf(absf(speed) / 6.0, 0.0, 1.0) * dirn * (0.72 + 0.28 * gr)
	if hand:
		turn *= 1.5
	rotate_y(turn * delta)
	wheel_mesh.rotation.y = lerpf(wheel_mesh.rotation.y, -steer * 1.6, clampf(delta * 8.0, 0.0, 1.0))
	if engine != null:
		engine.pitch_scale = 0.7 + absf(speed) / max_speed * 1.9
	for l in lights:
		l.light_energy = 8.0 * game.lights


func _ai(delta):
	var d3 = _grid_vec(dir2)
	var r3 = Vector3(-dir2.y, 0, dir2.x)
	var to_pos = game.node_pos(to_node)
	var along = (global_position - to_pos).dot(d3)
	var turn_off = 0.0
	if next_dir2 != dir2:
		if next_dir2 == Vector2i(-dir2.y, dir2.x):
			turn_off = -game.LANE
		else:
			turn_off = game.LANE
	if along >= turn_off:
		from_node = to_node
		dir2 = next_dir2
		to_node = from_node + dir2
		next_dir2 = _pick_dir(to_node, dir2)
		d3 = _grid_vec(dir2)
		r3 = Vector3(-dir2.y, 0, dir2.x)
		along = (global_position - game.node_pos(to_node)).dot(d3)
		turn_off = 0.0
		if next_dir2 != dir2:
			if next_dir2 == Vector2i(-dir2.y, dir2.x):
				turn_off = -game.LANE
			else:
				turn_off = game.LANE
	# objetivo siempre por delante del umbral de giro (evita que el coche dé vueltas en círculo)
	var ahead = 4.0
	if turn_off < 0.0:
		ahead = 0.0
	var q = game.node_pos(to_node) + r3 * game.LANE + d3 * (maxf(turn_off, 0.0) + ahead)
	var want = q - global_position
	want.y = 0.0
	if want.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-want.x, -want.z), clampf(4.5 * delta, 0.0, 1.0))
	var target_speed = cruise * game.ai_speed_mult()
	if next_dir2 != dir2 and along > -25.0:
		target_speed = 6.0
	# frenar si hay algo adelante
	var fwd = -global_transform.basis.z
	var mask = 2 | 8
	if ghost_t > 0.0:
		mask = 2
		ghost_t -= delta
		collision_mask = 1 | 2
	else:
		collision_mask = 1 | 2 | 8
	var from = global_position + Vector3(0, 0.8, 0) + fwd * 2.4
	var rq = PhysicsRayQueryParameters3D.create(from, from + fwd * (4.0 + speed * 0.9), mask, [get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(rq)
	if not hit.is_empty():
		target_speed = 0.0
	if target_speed == 0.0 and speed < 0.5:
		blocked_t += delta
		if blocked_t > 5.0:
			ghost_t = 3.0
			blocked_t = 0.0
	else:
		blocked_t = 0.0
	var acc = 4.0
	if target_speed < speed:
		acc = 14.0
	speed = move_toward(speed, target_speed, acc * delta)


func _check_runover():
	var fwd = -global_transform.basis.z * signf(speed)
	for n in get_tree().get_nodes_in_group("npc"):
		var d = n.global_position - global_position
		d.y = 0.0
		if d.length() < 2.5 and d.dot(fwd) > -0.5:
			n.take_damage(200.0, global_position, driven)


# ------------------------------------------------------------------ daño
func take_damage(dmg, _from_pos = Vector3.ZERO, by_player = false, explosive = false):
	if dead:
		return
	if explosive:
		health -= dmg
	else:
		health -= dmg * 0.4
	if health < 45.0 and smoke == null:
		_make_smoke()
	if health <= 0.0:
		_explode(by_player)


func _make_smoke():
	smoke = CPUParticles3D.new()
	smoke.amount = 24
	smoke.lifetime = 1.6
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 3.5
	smoke.gravity = Vector3(0, 0.5, 0)
	var sm = SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	smoke.mesh = sm
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.15, 0.15, 0.15, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.material_override = m
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.position = Vector3(0, 1.0, -1.6)
	add_child(smoke)


func _explode(by_player):
	dead = true
	ai = false
	speed = 0.0
	stop_engine()
	body_mat.albedo_color = Color(0.05, 0.05, 0.05)
	if smoke == null:
		_make_smoke()
	game.explode(global_position + Vector3(0, 1, 0), 10.0, 160.0, by_player)


# ------------------------------------------------------------------ motor
func start_engine():
	if engine == null:
		engine = AudioStreamPlayer3D.new()
		engine.stream = game.sounds["engine"]
		engine.volume_db = -5.0
		engine.unit_size = 12.0
		add_child(engine)
	engine.play()
	if lights.is_empty():
		for sx in [-0.65, 0.65]:
			var sl = SpotLight3D.new()
			sl.position = Vector3(sx, 0.75, -2.2)
			sl.spot_range = 55.0
			sl.spot_angle = 34.0
			sl.spot_attenuation = 0.8
			sl.light_color = Color(1.0, 0.95, 0.8)
			sl.light_energy = 0.0
			add_child(sl)
			lights.append(sl)


func stop_engine():
	if engine != null:
		engine.stop()
	for l in lights:
		l.light_energy = 0.0


func repair():
	health = max_health
	if smoke != null:
		smoke.queue_free()
		smoke = null
	body_mat.albedo_color = Color.from_hsv(randf(), randf_range(0.0, 0.9), randf_range(0.35, 0.95))
