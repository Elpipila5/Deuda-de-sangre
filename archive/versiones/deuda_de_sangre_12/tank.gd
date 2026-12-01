extends CharacterBody3D
## Tanque del ejército: aparece con 5 estrellas de búsqueda. Persigue al jugador por las calles
## (o en línea recta si lo ve), dispara obuses y aplasta coches y peatones.
## Los disparos normales casi no le hacen daño: hay que usar el lanzacohetes o explosiones.

var game
var health = 600.0
var max_health = 600.0
var dead = false
var is_tank = true
var no_enter = true
var ai = true
var speed = 0.0
var max_speed = 10.0
var retiring = false
var retire_t = 0.0
var wreck_t = 0.0
var to_node = Vector2i(-99, -99)
var dir2 = Vector2i.ZERO
var los = false
var los_t = 0.0
var fire_cd = 3.0
var stuck_t = 0.0
var back_t = 0.0
var hit_cd = 0.0
var aligned = false
var turret
var muzzle
var mats = []


func _mat(c: Color, rough := 0.7, metal := 0.4) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	mats.append(m)
	return m


func _box(parent: Node, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func setup(g):
	game = g
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	floor_snap_length = 0.5
	add_to_group("car")
	add_to_group("tank")
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = Vector3(3.6, 1.8, 6.0)
	cs.shape = bs
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	var olive = _mat(Color(0.27, 0.32, 0.2))
	var dark = _mat(Color(0.07, 0.07, 0.07), 0.9, 0.1)
	_box(self, Vector3(3.0, 0.9, 5.6), Vector3(0, 0.95, 0), olive)
	_box(self, Vector3(0.85, 1.1, 6.2), Vector3(-1.75, 0.55, 0), dark)
	_box(self, Vector3(0.85, 1.1, 6.2), Vector3(1.75, 0.55, 0), dark)
	_box(self, Vector3(2.6, 0.12, 0.5), Vector3(0, 1.0, -2.9), olive)
	turret = Node3D.new()
	turret.position = Vector3(0, 1.65, 0.3)
	add_child(turret)
	_box(turret, Vector3(2.4, 0.8, 2.8), Vector3.ZERO, olive)
	_box(turret, Vector3(0.7, 0.35, 0.7), Vector3(0.5, 0.55, 0.5), dark)
	var gun = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.14
	cm.height = 3.6
	gun.mesh = cm
	gun.material_override = dark
	gun.rotation_degrees = Vector3(90, 0, 0)
	gun.position = Vector3(0, 0.1, -2.6)
	turret.add_child(gun)
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.1, -4.5)
	turret.add_child(muzzle)


func _nearest_node(p: Vector3) -> Vector2i:
	var h = game.N / 2.0
	return Vector2i(clampi(roundi(p.x / game.PITCH + h), 0, game.N), clampi(roundi(p.z / game.PITCH + h), 0, game.N))


func _physics_process(delta):
	if game == null:
		return
	hit_cd = maxf(0.0, hit_cd - delta)
	if dead:
		wreck_t -= delta
		if wreck_t <= 0.0:
			queue_free()
		velocity = Vector3(0, velocity.y - 22.0 * delta, 0)
		move_and_slide()
		return
	if retiring:
		retire_t -= delta
		if retire_t <= 0.0:
			queue_free()
	var pl = game.player
	var tgt = pl.global_position
	var flat = Vector3(tgt.x - global_position.x, 0, tgt.z - global_position.z)
	var dist = flat.length()
	los_t -= delta
	if los_t <= 0.0:
		los_t = 0.3
		var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 2.2, 0), tgt + Vector3(0, 1.0, 0), 1, [get_rid()])
		los = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	_aim_turret(tgt, delta)
	fire_cd -= delta
	if not retiring and los and dist < 120.0 and aligned and fire_cd <= 0.0 and not pl.dead:
		fire_cd = randf_range(4.0, 5.5)
		_fire(pl, tgt)
	# ---- movimiento: directo si ve al jugador, si no por las calles
	var want = Vector3.ZERO
	if not retiring:
		if los:
			if dist > 16.0:
				want = flat.normalized()
		else:
			want = _road_dir(tgt)
	var fwd = -global_transform.basis.z
	var tspeed = 0.0
	if want != Vector3.ZERO:
		var ang = atan2(-want.x, -want.z)
		var diff = wrapf(ang - rotation.y, -PI, PI)
		rotation.y += clampf(diff, -1.1 * delta, 1.1 * delta)
		tspeed = max_speed * clampf(1.0 - absf(diff) / 1.3, 0.0, 1.0)
	if back_t > 0.0:
		back_t -= delta
		tspeed = -4.0
		rotation.y += 0.5 * delta
	speed = move_toward(speed, tspeed, 6.0 * delta)
	fwd = -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= 22.0 * delta
	move_and_slide()
	# ---- atascado: marcha atrás y recalcular ruta
	if tspeed > 2.0 and get_real_velocity().length() < 1.0:
		stuck_t += delta
	else:
		stuck_t = 0.0
	if stuck_t > 1.2:
		stuck_t = 0.0
		back_t = 1.4
		to_node = _nearest_node(global_position)
		dir2 = Vector2i.ZERO
	_crush(pl)


func _road_dir(tgt: Vector3) -> Vector3:
	if to_node == Vector2i(-99, -99):
		to_node = _nearest_node(global_position)
	var goal = _nearest_node(tgt)
	var np = game.node_pos(to_node)
	var gp = global_position
	if Vector2(np.x - gp.x, np.z - gp.z).length() < 7.0:
		var diff = goal - to_node
		if diff == Vector2i.ZERO:
			var f = Vector3(tgt.x - gp.x, 0, tgt.z - gp.z)
			return f.normalized()
		var cand = []
		if diff.x != 0:
			cand.append(Vector2i(signi(diff.x), 0))
		if diff.y != 0:
			cand.append(Vector2i(0, signi(diff.y)))
		if absi(diff.y) > absi(diff.x):
			cand.reverse()
		var step = cand[0]
		if step == -dir2 and cand.size() > 1:
			step = cand[1]
		dir2 = step
		to_node += step
		np = game.node_pos(to_node)
	var d = Vector3(np.x - gp.x, 0, np.z - gp.z)
	return d.normalized()


func _aim_turret(tgt: Vector3, delta: float):
	var to = tgt - global_position
	var ang = atan2(-to.x, -to.z)
	var local = wrapf(ang - rotation.y, -PI, PI)
	turret.rotation.y = rotate_toward(turret.rotation.y, local, 1.5 * delta)
	aligned = absf(wrapf(local - turret.rotation.y, -PI, PI)) < 0.1


func _fire(pl, tgt: Vector3):
	var tv = Vector3.ZERO
	if pl.in_car != null:
		tv = pl.in_car.velocity
	else:
		tv = pl.velocity
	var from = muzzle.global_position
	var t = from.distance_to(tgt) / 60.0
	var aim = tgt + Vector3(0, 0.9, 0) + Vector3(tv.x, 0, tv.z) * t * 0.7 + Vector3(randf_range(-2.0, 2.0), 0, randf_range(-2.0, 2.0))
	game.fire_rocket(from, (aim - from).normalized(), null, true)
	game.sfx_shot("rocket", from)


func _crush(pl):
	for i in get_slide_collision_count():
		var c = get_slide_collision(i).get_collider()
		if c == null or c == self or not (c is Node):
			continue
		if c == pl:
			if hit_cd <= 0.0 and speed > 2.0:
				hit_cd = 1.0
				pl.take_damage(45.0, global_position)
		elif c.is_in_group("tank"):
			continue
		elif c.get("driven") == true:
			if hit_cd <= 0.0:
				hit_cd = 1.0
				c.take_damage(70.0, global_position, false, true)
		elif c.is_in_group("car") and not c.dead:
			c.take_damage(500.0, global_position, false, true)
		elif c.is_in_group("destructible") or c.is_in_group("npc"):
			c.take_damage(400.0, global_position, false)
	for n in get_tree().get_nodes_in_group("npc"):
		var d = n.global_position - global_position
		d.y = 0.0
		if d.length() < 3.0 and d.dot(-global_transform.basis.z) > -0.5 and absf(speed) > 2.0:
			n.take_damage(300.0, global_position, false)


func take_damage(dmg, _from_pos = Vector3.ZERO, by_player = false, explosive = false):
	if dead:
		return
	if explosive:
		health -= dmg
	else:
		health -= dmg * 0.06
	if health <= 0.0:
		_destroy(by_player)


func _destroy(by_player):
	dead = true
	wreck_t = 40.0
	speed = 0.0
	for m in mats:
		m.albedo_color = m.albedo_color.darkened(0.8)
	var tw = create_tween()
	tw.tween_property(turret, "rotation:z", 0.5, 0.4)
	tw.parallel().tween_property(turret, "position:y", 1.9, 0.4)
	game.explode(global_position + Vector3(0, 1.5, 0), 12.0, 200.0, by_player)
	if by_player:
		game.add_money(750)
		game.msg("¡Tanque destruido! +$750", 3.0)


func retire():
	if retiring or dead:
		return
	retiring = true
	retire_t = 3.0

func repair():
	pass
