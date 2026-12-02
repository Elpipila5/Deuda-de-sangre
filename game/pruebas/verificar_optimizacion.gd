extends SceneTree
## No cambia ajustes guardados. Comprueba equivalencia geométrica, físicas y reactivación de NPC.
var game
var checks = 0
var failures: Array[String] = []

func _init():
	call_deferred("run")

func verify(label: String, condition: bool):
	checks += 1
	if not condition: failures.append(label)
	print("OPT ", "OK " if condition else "FALLO ", label)

func run():
	seed(8151926)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.rng.seed = 927161
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	game.player.set_physics_process(false)
	game.player.health = 100000.0
	for n in get_nodes_in_group("npc") + get_nodes_in_group("car"): n.set_physics_process(false)
	verify("agrupacion activa", game.optimization_stats["boxes"] > 1000 and game.optimization_stats["batches"] < game.optimization_stats["boxes"])
	verify("registro temporal vaciado", game.static_boxes.is_empty() and not game.collect_static_boxes)
	var population = game.population.statistics()
	verify("poblacion conservada en catalogo", population["npc_active"] + population["npc_saved"] >= 100)
	verify("vehiculos conservados en catalogo", population["car_active"] + population["car_saved"] >= int(game.Settings.data["traffic"]))
	verify("recintos conservados", game.find_children("Recinto_*", "Node3D", false, false).size() == 9)
	verify("contactos conservados", game.misiones.contacts.size() == 3)
	verify("armeria exterior conservada", game.shop_points.size() == 1 and game.shop_points[0].global_position.distance_to(Vector3(61, 0, 350)) < 5.0)
	var shapes = game.find_children("*", "CollisionShape3D", true, false)
	verify("colisiones estaticas activas", shapes.filter(func(s): return s.get_parent() is StaticBody3D).size() > 3500)
	verify("ninguna colision desactivada por distancia", shapes.filter(func(s): return s.disabled).is_empty())
	var holograms_ok = true
	for point in game.save_points:
		var found = false
		for child in point.get_children():
			if child.has_meta("keep_dynamic_geometry"):
				found = child.get_child_count() == 3 and child.get_child(0) is MeshInstance3D
		if not found: holograms_ok = false
	verify("hologramas animados sin fusionar", holograms_ok)

	var fixture = Node3D.new()
	root.add_child(fixture)
	var parent = Node3D.new()
	fixture.add_child(parent)
	parent.position = Vector3(17, 2, 11)
	parent.rotation_degrees = Vector3(0, 90, 0)
	parent.scale = Vector3(1.2, 0.8, 1.1)
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.7, 0.9)
	var boxes = []
	var originals = []
	var collision_nodes = []
	var collision_transforms = []
	for pos in [Vector3(0, 0, 0), Vector3(2, 1, 0), Vector3(3, 2, 2)]:
		var mesh = game.add_box(parent, pos, Vector3(2, 3, 0.4), material, true)
		mesh.rotation.z = 0.2
		originals.append(mesh.global_transform * Transform3D(Basis().scaled(mesh.mesh.size), Vector3.ZERO))
		var shape = mesh.get_child(0).get_child(0)
		collision_nodes.append(shape)
		collision_transforms.append(shape.global_transform)
		boxes.append(mesh)
	var stats = game.StaticBatch.build(fixture, boxes, true)
	verify("cajas de prueba agrupadas", stats["boxes"] == 3 and stats["batches"] == 1)
	var batch = fixture.find_children("*", "MultiMeshInstance3D", true, false)[0]
	var geometry_ok = true
	for i in originals.size():
		var instance_transform = batch.get_meta("validation_transforms")[i] if DisplayServer.get_name() == "headless" else batch.multimesh.get_instance_transform(i)
		var xf = batch.global_transform * instance_transform
		geometry_ok = geometry_ok and xf.is_equal_approx(originals[i])
	verify("posicion giro y tamano identicos", geometry_ok)
	verify("material y color originales", batch.material_override == material)
	verify("sombras originales", batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var collisions_ok = true
	for i in collision_nodes.size():
		collisions_ok = collisions_ok and collision_nodes[i].global_transform.is_equal_approx(collision_transforms[i])
	verify("transformaciones de colision identicas", collisions_ok)
	verify("formas de colision originales", collision_nodes.all(func(s): return s.shape is BoxShape3D and s.shape.size.is_equal_approx(Vector3(2, 3, 0.4))))
	fixture.queue_free()

	var npc = game.spawn_npc(Vector3(260, 0, 0), false, true, Vector3(260, 0, 0))
	npc.set_physics_process(false)
	var old_player_pos = game.player.global_position
	game.cam_pos = Vector3.ZERO
	npc.mode = "wander"
	var old_pos = npc.global_position
	npc._physics_process(1.0 / 60.0)
	verify("NPC lejano conservado y en reposo", npc.global_position.is_equal_approx(old_pos) and npc.velocity == Vector3.ZERO)
	verify("animacion lejana suspendida", not npc.model_visual.visible and not npc.model_visual.animation_player.active)
	game.player.global_position = npc.global_position + Vector3(0, 0, 10)
	game.cam_pos = game.player.global_position
	npc._physics_process(1.0 / 60.0)
	verify("NPC cercano se reactiva", npc.model_visual.visible and npc.model_visual.animation_player.active)
	var candidates = ["normal walk", "walk", "walk not aim gun"]
	var action = npc.model_visual._resolve(candidates)
	verify("animacion real conservada", not action.is_empty() and npc.model_visual.animation_player.has_animation(action))
	verify("resultado de animacion reutilizado", npc.model_visual._action_cache.has(str(candidates)) and npc.model_visual._resolve(candidates) == action)
	game.player.global_position = old_player_pos
	game.cam_pos = old_player_pos
	npc.mode = "flee"
	npc.flee_from = npc.global_position - Vector3(10, 0, 0)
	npc.flee_t = 4.0
	npc._physics_process(1.0 / 60.0)
	verify("huida activa no se congela", npc.flee_t < 4.0 and npc.cur_speed > 0.0)
	var visual = load("res://characters/character_visual.gd").new()
	visual.initialize("res://characters/npc men.glb")
	verify("modelo inicializa fuera del arbol", visual.is_ready() and is_finite(visual.model_node.position.y))
	visual.free()
	game.misiones.input_locked = false
	verify("vista de tienda cerrada no renderiza", game.shop_ui.preview_viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	game.shop_ui.open()
	verify("vista de tienda abierta renderiza", game.shop_ui.is_open and game.shop_ui.preview_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	game.shop_ui.close()
	verify("cerrar tienda apaga vista", not game.shop_ui.is_open and game.shop_ui.preview_viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	game.wx_blur = 0.0
	game._weather_tick()
	verify("sin desenfoque no genera mipmaps de pantalla", game.post_mat.shader == game.post_clear_shader and not game.post_mat.shader.code.contains("filter_linear_mipmap"))
	game.wx_blur = 1.0
	game._weather_tick()
	verify("desenfoque del clima conservado", game.post_mat.shader == game.post_blur_shader and game.post_mat.shader.code.contains("filter_linear_mipmap"))
	print("RESULTADO_OPT ", JSON.stringify({"comprobaciones": checks, "fallos": failures, "agrupacion": game.optimization_stats}))
	game.queue_free()
	for i in 3: await process_frame
	quit(0 if failures.is_empty() else 1)
