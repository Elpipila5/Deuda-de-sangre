extends CanvasLayer
## Encuentro breve en el mundo real; sólo se dispara cuando un enemigo tiene línea de visión.
var system
var game
var active = false
var camera: Camera3D
var panel: Control
var subtitle: Label
var speaker: Label
var enemy: Node3D
var snapshot = {}
var elapsed = 0.0
var input_ready_at = 0

func _init():
	layer = 29
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(owner):
	system = owner
	game = owner.game
	panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	for bottom in [false, true]:
		var bar = ColorRect.new()
		bar.color = Color(0.025,0.03,0.04,0.96)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
		bar.offset_top = -126 if bottom else 0
		bar.offset_bottom = 0 if bottom else 65
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(bar)
	speaker = Label.new()
	speaker.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	speaker.offset_top = -116
	speaker.offset_left = 64
	speaker.add_theme_font_size_override("font_size", 20)
	speaker.add_theme_color_override("font_color", Color("f5bd57"))
	panel.add_child(speaker)
	subtitle = Label.new()
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle.offset_top = -84
	subtitle.offset_left = 64
	subtitle.offset_right = -64
	subtitle.offset_bottom = -18
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 27)
	panel.add_child(subtitle)
	var skip_hint = Label.new()
	skip_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_hint.offset_left = -300
	skip_hint.offset_right = -36
	skip_hint.offset_top = 20
	skip_hint.text = "A / ESPACIO · Continuar"
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.add_theme_font_size_override("font_size", 18)
	panel.add_child(skip_hint)
	panel.hide()

func can_see(npc: Node3D) -> bool:
	if not is_instance_valid(npc) or npc.get("mode") == "dead": return false
	var player = game.player
	var destination: Vector3 = player.in_car.global_position if is_instance_valid(player.in_car) else player.global_position
	if npc.global_position.distance_to(destination) > 50.0: return false
	var query = PhysicsRayQueryParameters3D.create(npc.global_position + Vector3.UP * 1.4, destination + Vector3.UP, 1|8)
	var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player.in_car

func check_encounter() -> bool:
	if active or not system._can_play() or system.director.active or system.phase == "volver" or system.active_id not in ["zen", "carnicero"]: return false
	var enemies: Array = system.guards.duplicate()
	if system.active_variant == "lista_negra": enemies.append_array(system.extra.targets)
	elif system.active_id == "carnicero": enemies.append(system.target)
	for npc in enemies:
		if not is_instance_valid(npc): continue
		var zone = str(npc.get_meta("mission_zone_index", system.site_index))
		if system.alerts_seen.has(zone) or not can_see(npc): continue
		system.alerts_seen[zone] = true
		play(npc)
		return true
	return false

func play(npc: Node3D):
	if active or not is_instance_valid(npc): return
	var player = game.player
	enemy = npc
	if enemy.is_in_group("npc"):
		var direction: Vector3 = (player.in_car.global_position if is_instance_valid(player.in_car) else player.global_position) - enemy.global_position
		if Vector2(direction.x,direction.z).length_squared() > 0.01: enemy.rotation.y = atan2(-direction.x,-direction.z)
	snapshot = {"paused": get_tree().paused, "mouse": Input.mouse_mode, "active": player.active, "cutscene": player.cutscene, "invulnerable": player.invulnerable, "hud": game.hud.visible, "menu": game.menu.state, "camera": game.get_viewport().get_camera_3d(), "body": player.body.visible, "vm": player.vm.visible}
	player.active = false
	player.cutscene = true
	player.invulnerable = true
	player.vm.hide()
	player.body.visible = player.in_car == null
	if player.model_visual != null: player.model_visual.set_lod(player.body.visible, player.body.visible)
	game.hud.hide()
	system.overlay.hide()
	game.menu.state = "mission_alert"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active = true
	elapsed = 0.0
	input_ready_at = Time.get_ticks_msec() + 180
	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 700.0
	camera.fov = 51.0
	game.add_child(camera)
	camera.make_current()
	speaker.text = "GUARDIA · " + system._site_name().to_upper()
	subtitle.text = "¡Ese güey quiere nuestra droga! ¡Mátenlo!" if system.active_id == "zen" else "¡Ahí está un cabrón! ¡No lo dejen salir!"
	panel.show()
	_frame(0.0)

func _frame(progress: float):
	if not is_instance_valid(enemy): return
	var player = game.player
	var p: Vector3 = player.in_car.global_position if is_instance_valid(player.in_car) else player.global_position
	var facing: Vector3 = (p - enemy.global_position).normalized()
	facing.y = 0.0
	if facing.length_squared() < 0.01: facing = Vector3.FORWARD
	var side = facing.cross(Vector3.UP).normalized()
	var focus: Vector3
	var wanted: Vector3
	if progress < 0.64:
		focus = enemy.global_position + Vector3.UP * 1.2
		wanted = focus + facing * 4.2 + side * (1.4 - progress) + Vector3.UP * 0.55
	else:
		focus = p + Vector3.UP * (0.9 if player.in_car != null else 1.1)
		wanted = focus - facing * (6.0 if player.in_car != null else 3.5) + side * 1.5 + Vector3.UP * 0.65
	var ray = PhysicsRayQueryParameters3D.create(focus, wanted, 1)
	var hit = game.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty(): wanted = hit["position"] + (focus - wanted).normalized() * 0.25
	camera.global_position = wanted
	if camera.global_position.distance_squared_to(focus) > 0.01: camera.look_at(focus)

func _process(delta: float):
	if not active: return
	elapsed += delta
	_frame(elapsed / 3.8)
	if elapsed >= 3.8 or not is_instance_valid(enemy): cancel()

func _input(event: InputEvent):
	if not active: return
	var skip = false
	if event is InputEventKey and event.pressed and not event.echo: skip = event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_ESCAPE]
	elif event is InputEventJoypadButton and event.pressed: skip = event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]
	if skip:
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() >= input_ready_at: cancel()

func cancel():
	if not active: return
	active = false
	panel.hide()
	if is_instance_valid(camera):
		camera.current = false
		camera.queue_free()
	if is_instance_valid(game) and is_instance_valid(game.player):
		var player = game.player
		player.active = snapshot["active"]
		player.cutscene = snapshot["cutscene"]
		player.invulnerable = snapshot["invulnerable"]
		player.body.visible = snapshot["body"]
		player.vm.visible = snapshot["vm"]
		player.look_delta = Vector2.ZERO
		if player.model_visual != null: player.model_visual.set_lod(player.body.visible, player.body.visible)
		game.hud.visible = snapshot["hud"]
		game.menu.state = snapshot["menu"]
		if is_instance_valid(snapshot.get("camera")): snapshot["camera"].make_current()
		if player.in_car == null: system._lock_input()
	if is_instance_valid(system.overlay): system.overlay.show()
	if is_inside_tree(): get_tree().paused = snapshot["paused"]
	Input.mouse_mode = snapshot["mouse"]
	snapshot.clear()
	enemy = null

func _exit_tree():
	if active: cancel()
