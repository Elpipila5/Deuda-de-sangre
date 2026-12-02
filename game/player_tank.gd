extends "res://tank.gd"
## Tanque T-62 JUGABLE, único, escondido en la colonia Los Pinos.  (va en la raíz del proyecto, junto a tank.gd)
##
## TECLADO + RATÓN                      MANDO
##   W / S ........ avanzar / retroceder    RT ........ avanzar (analógico)
##   A / D ........ girar el casco          LT ........ retroceder (analógico)
##   Espacio ...... freno                   Stick izq.  girar el casco
##   Ratón ........ torreta y cámara        Stick der.  torreta y cámara
##   Clic izq. .... disparar                RB ........ disparar
##   Clic der. .... apuntar / fijar         LB ........ apuntar: el cuadrado fija vehículos
##                                                      y el obús los persigue (teledirigido)
## F sube y baja. Aplasta coches y peatones.

var driven = false
var seat = Vector3(0, 2.3, 0.8)
var exit_offset = Vector3(-3.4, 0.2, 0.0)
var cam_dist = 13.0          # la cámara de conducción lo lee (vehículo grande)
var cam_h = 2.8
var shell_cd = 0.0
var announced = false
var lock_aim = false         # true mientras se apunta (LB / clic derecho): el jugador fija objetivos
const SHELL_TIME = 2.6

# animación
var visual: Node3D           # contenedor de casco + torreta que se mueve sobre la suspensión
var turret_base = Vector3.ZERO
var recoil = 0.0
var prev_speed = 0.0
var t_anim = 0.0
var dust = []
var track_mats = []          # [izquierda, derecha]: materiales cuyo UV se desplaza para mover las orugas
var track_dist = [0.0, 0.0]
var track_pitch = 0.3
var prev_yaw = 0.0
var fit_pitch = 0.0          # ajuste al terreno
var fit_roll = 0.0
var fit_lift = 0.0

# Contorno de la oruga en coordenadas del juego (z, y): tramo inferior de adelante hacia atrás, luego el superior.
const TRACK_LOOP = [Vector2(-2.773, 0.5), Vector2(-2.632, 0.212), Vector2(-2.351, 0.077), Vector2(-2.07, 0.061), Vector2(-1.789, 0.044),
	Vector2(-1.508, 0.011), Vector2(-1.227, 0.009), Vector2(-0.946, 0.006), Vector2(-0.664, 0.003), Vector2(-0.383, 0.0),
	Vector2(-0.102, 0.0), Vector2(0.179, 0.0), Vector2(0.46, 0.0), Vector2(0.741, 0.0), Vector2(1.022, 0.003),
	Vector2(1.303, 0.006), Vector2(1.584, 0.009), Vector2(1.865, 0.011), Vector2(2.146, 0.072), Vector2(2.428, 0.131),
	Vector2(2.709, 0.265), Vector2(2.849, 0.5), Vector2(2.709, 0.732), Vector2(2.428, 0.811), Vector2(2.146, 0.843),
	Vector2(1.865, 0.878), Vector2(1.584, 0.879), Vector2(1.303, 0.882), Vector2(1.022, 0.885), Vector2(0.741, 0.888),
	Vector2(0.46, 0.888), Vector2(0.179, 0.888), Vector2(-0.102, 0.888), Vector2(-0.383, 0.888), Vector2(-0.664, 0.885),
	Vector2(-0.946, 0.881), Vector2(-1.227, 0.879), Vector2(-1.508, 0.877), Vector2(-1.789, 0.87), Vector2(-2.07, 0.867),
	Vector2(-2.351, 0.863), Vector2(-2.632, 0.784)]
const TRACK_X = [[-1.647, -0.993], [1.016, 1.671]]   # [izquierda, derecha]
const TRACK_HALF_GAUGE = 1.3


func setup(g):
	super.setup(g)
	remove_from_group("tank")        # no cuenta como tanque enemigo
	ai = false
	no_enter = false
	max_speed = 11.0
	health = 900.0
	max_health = 900.0
	# Casco y torreta pasan a un nodo "Suspension" para poder cabecear, balancearse y vibrar.
	visual = Node3D.new()
	visual.name = "Suspension"
	add_child(visual)
	for ch in get_children():
		if ch == visual or ch is CollisionShape3D:
			continue
		remove_child(ch)
		visual.add_child(ch)
	turret_base = turret.position
	_make_tracks()
	_make_dust()


## Banda de orugas animada: una cinta con eslabones que se desplaza sobre cada oruga del casco.
func _make_tracks():
	var length = 0.0
	for i in TRACK_LOOP.size():
		length += TRACK_LOOP[i].distance_to(TRACK_LOOP[(i + 1) % TRACK_LOOP.size()])
	var bars = maxi(1, int(round(length / 0.3)))
	track_pitch = length / float(bars)
	var img := Image.create(64, 8, false, Image.FORMAT_RGBA8)
	for x in 64:
		for y in 8:
			var edge = y == 0 or y == 7
			var c = Color(0.19, 0.19, 0.17) if x < 44 else Color(0.055, 0.055, 0.05)
			if edge:
				c = c.darkened(0.35)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var n_pts = TRACK_LOOP.size()
	for side in 2:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.roughness = 0.92
		mat.metallic = 0.25
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		track_mats.append(mat)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x0 = TRACK_X[side][0]
		var x1 = TRACK_X[side][1]
		var acc = 0.0
		for i in n_pts:
			var a = TRACK_LOOP[i]
			var b = TRACK_LOOP[(i + 1) % n_pts]
			var pa = _loop_point(i)
			var pb = _loop_point((i + 1) % n_pts)
			var na = _loop_normal(i)
			var nb = _loop_normal((i + 1) % n_pts)
			var seg = a.distance_to(b)
			var ua = acc / track_pitch
			var ub = (acc + seg) / track_pitch
			acc += seg
			var v = [
				[Vector3(x0, pa.y, pa.x), Vector3(0, na.y, na.x), Vector2(ua, 0.0)],
				[Vector3(x1, pa.y, pa.x), Vector3(0, na.y, na.x), Vector2(ua, 1.0)],
				[Vector3(x0, pb.y, pb.x), Vector3(0, nb.y, nb.x), Vector2(ub, 0.0)],
				[Vector3(x1, pb.y, pb.x), Vector3(0, nb.y, nb.x), Vector2(ub, 1.0)]]
			for idx in [0, 2, 1, 1, 2, 3]:
				st.set_normal(v[idx][1])
				st.set_uv(v[idx][2])
				st.add_vertex(v[idx][0])
		var mi := MeshInstance3D.new()
		mi.name = "OrugaIzq" if side == 0 else "OrugaDer"
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(mi)


func _loop_normal(i: int) -> Vector2:
	var n_pts = TRACK_LOOP.size()
	var t = (TRACK_LOOP[(i + 1) % n_pts] - TRACK_LOOP[(i - 1 + n_pts) % n_pts]).normalized()
	return Vector2(t.y, -t.x)


func _loop_point(i: int) -> Vector2:
	return TRACK_LOOP[i] + _loop_normal(i) * 0.014


func _make_dust():
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.58, 0.52, 0.43, 1.0)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.42))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	for sx in [-1.6, 1.6]:
		var p := CPUParticles3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		sm.radial_segments = 6
		sm.rings = 3
		p.mesh = sm
		p.material_override = m
		p.amount = 16
		p.lifetime = 1.3
		p.local_coords = false
		p.emitting = false
		p.direction = Vector3(0, 1, 0.6)
		p.spread = 35.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 1.6
		p.gravity = Vector3(0, 0.5, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.5
		p.color_ramp = grad
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		p.position = Vector3(sx, 0.25, 2.6)
		dust.append(p)


func start_engine():
	game.add_heat(0.5)
	if not announced:
		announced = true
		game.msg("¡Tanque T-62! RT/LT mover · RB disparar · LB apuntar y fijar", 5.0)


func stop_engine():
	lock_aim = false


func get_exit_position() -> Vector3:
	return global_transform * exit_offset


func _pad_pressed(btn) -> bool:
	for id in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(id, btn):
			return true
	return false


func _fire_pressed() -> bool:
	var mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	return mouse or _pad_pressed(JOY_BUTTON_RIGHT_SHOULDER)


func _aim_pressed() -> bool:
	var mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	return mouse or _pad_pressed(JOY_BUTTON_LEFT_SHOULDER)


func _physics_process(delta):
	if game == null:
		return
	hit_cd = maxf(0.0, hit_cd - delta)
	shell_cd = maxf(0.0, shell_cd - delta)
	if dead:
		wreck_t -= delta
		if wreck_t <= 0.0:
			queue_free()
		velocity = Vector3(0, velocity.y - 22.0 * delta, 0)
		move_and_slide()
		for p in dust:
			p.emitting = false
		return
	var fwd_in = 0.0
	var back_in = 0.0
	var steer = 0.0
	var hand = false
	lock_aim = false
	if driven:
		var pl = game.player
		fwd_in = Input.get_action_strength("veh_accel")      # RT / W
		back_in = Input.get_action_strength("veh_brake")     # LT / S
		steer = Input.get_axis("move_right", "move_left")
		hand = Input.is_key_pressed(KEY_SPACE)
		lock_aim = _aim_pressed() and not pl.dead
		var local = wrapf(pl.view_yaw() - rotation.y, -PI, PI)
		turret.rotation.y = rotate_toward(turret.rotation.y, local, 2.2 * delta)
		if _fire_pressed() and shell_cd <= 0.0 and not pl.dead:
			_fire_shell(pl)
	var target_speed = max_speed * fwd_in - 5.0 * back_in
	var rate = 4.5 if target_speed > speed else 6.0
	if absf(target_speed) < 0.05:
		rate = 7.0
	if hand:
		target_speed = 0.0
		rate = 18.0
	speed = move_toward(speed, target_speed, rate * delta)
	rotation.y += steer * 0.95 * clampf(1.0 - absf(speed) / (max_speed * 1.8), 0.55, 1.0) * delta
	var fwd = -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= 22.0 * delta
	move_and_slide()
	if driven and absf(speed) > 1.0:
		_crush_driven()
	_animate(delta, steer)


## Suspensión visual: cabeceo al acelerar/frenar, balanceo al girar, inclinación con el terreno,
## vibración de orugas, retroceso del cañón y polvo.
func _animate(delta, steer):
	t_anim += delta
	var accel = (speed - prev_speed) / maxf(delta, 0.001)
	prev_speed = speed
	_ground_fit(delta)
	var floor_pitch = fit_pitch
	var floor_roll = fit_roll
	# orugas: cada lado avanza a su velocidad (al girar una va más rápido que la otra)
	var yaw_rate = wrapf(rotation.y - prev_yaw, -PI, PI) / maxf(delta, 0.001)
	prev_yaw = rotation.y
	var sp = [speed - yaw_rate * TRACK_HALF_GAUGE, speed + yaw_rate * TRACK_HALF_GAUGE]
	for i in track_mats.size():
		track_dist[i] += sp[i] * delta
		track_mats[i].uv1_offset.x = -fposmod(track_dist[i] / track_pitch, 1.0) * 1.0
	var moving = clampf(absf(speed) / max_speed, 0.0, 1.0)
	var target_pitch = floor_pitch + clampf(accel * 0.012, -0.045, 0.045) - recoil * 0.05
	var target_roll = floor_roll - clampf(steer * absf(speed) * 0.005, -0.045, 0.045)
	var k = clampf(delta * 6.0, 0.0, 1.0)
	visual.rotation.x = lerpf(visual.rotation.x, target_pitch, k)
	visual.rotation.z = lerpf(visual.rotation.z, target_roll, k)
	var bob = sin(t_anim * (6.0 + absf(speed) * 1.2)) * 0.025 * moving + sin(t_anim * 31.0) * 0.006 * moving
	visual.position.y = lerpf(visual.position.y, fit_lift + bob, clampf(delta * 12.0, 0.0, 1.0))
	recoil = move_toward(recoil, 0.0, delta * 1.4)
	turret.position = turret_base + Vector3(0, 0, recoil * 0.55)
	for p in dust:
		p.emitting = absf(speed) > 1.5 and is_on_floor()


## Apoya el tanque en el terreno: 4 rayos bajo las orugas dan el cabeceo, el balanceo y la altura.
func _ground_fit(delta):
	var space = get_world_3d().direct_space_state
	var hs = []
	for o in [Vector2(-1.3, -2.3), Vector2(1.3, -2.3), Vector2(-1.3, 2.3), Vector2(1.3, 2.3)]:
		var from = global_transform * Vector3(o.x, 1.5, o.y)
		var q = PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -4.0, 0), 1, [get_rid()])
		var hit = space.intersect_ray(q)
		if hit.is_empty():
			hs.append(0.0)
		else:
			hs.append(hit["position"].y - global_position.y)
	var front = (hs[0] + hs[1]) * 0.5
	var rear = (hs[2] + hs[3]) * 0.5
	var left = (hs[0] + hs[2]) * 0.5
	var right = (hs[1] + hs[3]) * 0.5
	var k = clampf(delta * 8.0, 0.0, 1.0)
	fit_pitch = lerpf(fit_pitch, clampf(atan2(front - rear, 4.6), -0.5, 0.5), k)
	fit_roll = lerpf(fit_roll, clampf(atan2(right - left, 2.6), -0.4, 0.4), k)
	fit_lift = lerpf(fit_lift, clampf((front + rear) * 0.5 + 0.015, -0.6, 0.8), k)


func _fire_shell(pl):
	shell_cd = SHELL_TIME
	var from = muzzle.global_position
	var fwd = -turret.global_transform.basis.z
	var d = fwd
	var cam = pl.cam
	var far = cam.global_position - cam.global_transform.basis.z * 400.0
	var q = PhysicsRayQueryParameters3D.create(cam.global_position, far, 1 | 4 | 8, [get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	var aim_pt = far
	if not hit.is_empty():
		aim_pt = hit["position"]
	var want = (aim_pt - from).normalized()
	if want.dot(fwd) > 0.96:
		d = want                                   # la torreta ya apunta: dispara al punto de mira
	else:
		d = Vector3(fwd.x, clampf(want.y, -0.25, 0.25), fwd.z).normalized()
	# teledirigido: si hay un vehículo fijado (LB), el obús lo persigue como el RPG
	var target = null
	if pl.lock_state == 2 and is_instance_valid(pl.lock_target) and not pl.lock_target.dead:
		target = pl.lock_target
	game.fire_rocket(from, d, target, false, false)
	game.sfx_shot("rpg", from)
	speed -= 0.8
	recoil = 1.0


func _crush_driven():
	for i in get_slide_collision_count():
		var c = get_slide_collision(i).get_collider()
		if c == null or c == self or not (c is Node):
			continue
		if c.is_in_group("tank"):
			continue
		elif c.is_in_group("car"):
			if not c.dead:
				c.take_damage(500.0, global_position, true, true)
		elif c.is_in_group("destructible") or c.is_in_group("npc"):
			c.take_damage(400.0, global_position, true)
	for n in get_tree().get_nodes_in_group("npc"):
		var dv = n.global_position - global_position
		dv.y = 0.0
		if dv.length() < 3.0 and dv.dot(-global_transform.basis.z) > -0.5:
			n.take_damage(300.0, global_position, true)


func take_damage(dmg, from_pos = Vector3.ZERO, by_player = false, explosive = false):
	if dead:
		return
	if by_player and explosive:
		return                                     # inmune a sus propios obuses
	super.take_damage(dmg, from_pos, by_player, explosive)


func _destroy(_by_player):
	var was_driven = driven and game.player.in_car == self
	if was_driven:
		game.player._exit_car()
		game.player.global_position = global_transform * Vector3(-8.0, 0.3, 0.0)   # lejos de la explosión
		game.player.take_damage(25.0, global_position)
	driven = false
	lock_aim = false
	dead = true
	wreck_t = 40.0
	speed = 0.0
	for m in mats:
		m.albedo_color = m.albedo_color.darkened(0.8)
	var tw = create_tween()
	tw.tween_property(turret, "rotation:z", 0.5, 0.4)
	tw.parallel().tween_property(turret, "position:y", turret_base.y + 0.4, 0.4)
	game.explode(global_position + Vector3(0, 1.5, 0), 6.0 if was_driven else 12.0, 160.0, false)
	game.msg("Tu tanque fue destruido. Volverá a aparecer en Los Pinos.", 4.0)
