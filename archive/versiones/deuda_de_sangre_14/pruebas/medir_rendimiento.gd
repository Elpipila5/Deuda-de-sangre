extends SceneTree

var game
var report_path = ""
var capture_path = ""
var frames = 180

func _init():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("report="): report_path = arg.trim_prefix("report=")
		if arg.begins_with("capture="): capture_path = arg.trim_prefix("capture=")
		if arg.begins_with("frames="): frames = int(arg.trim_prefix("frames="))
	call_deferred("run")

func run():
	seed(8151926)
	var started = Time.get_ticks_usec()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.rng.seed = 927161
	for i in 12: await process_frame
	var startup_ms = (Time.get_ticks_usec() - started) / 1000.0
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	game.Settings.data["weather"] = 0
	game.Settings.data["cycle"] = false
	game.Settings.data["hour"] = 10.0
	game._init_weather()
	game.player.health = 100000.0
	game.player.global_position = Vector3(0, 0.3, 14)
	game.player.yaw = 0.0
	game.player.pitch = 0.0
	for i in 240: await process_frame
	var proc_ms = 0.0
	var phys_ms = 0.0
	var render_objects = 0.0
	var render_primitives = 0.0
	var render_calls = 0.0
	var ts = Time.get_ticks_usec()
	for i in frames:
		await process_frame
		proc_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		render_objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		render_primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		render_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var elapsed_ms = (Time.get_ticks_usec() - ts) / 1000.0
	var nodes = game.find_children("*", "", true, false)
	var mesh_count = 0
	var box_count = 0
	var mesh_unique = {}
	var material_unique = {}
	var static_bodies = 0
	var shape_count = 0
	var skeletons = 0
	var active_animations = 0
	var active_viewports = 0
	for node in nodes:
		if node is MeshInstance3D and node.mesh != null:
			mesh_count += 1
			if node.mesh is BoxMesh: box_count += 1
			mesh_unique[node.mesh.get_instance_id()] = true
			for s in node.mesh.get_surface_count():
				var m = node.get_active_material(s)
				if m != null: material_unique[m.get_instance_id()] = true
		if node is StaticBody3D: static_bodies += 1
		if node is CollisionShape3D: shape_count += 1
		if node is Skeleton3D: skeletons += 1
		if node is AnimationPlayer and node.active: active_animations += 1
		if node is SubViewport and node.render_target_update_mode == SubViewport.UPDATE_ALWAYS: active_viewports += 1
	var action_us = 0
	var selected = null
	for n in get_nodes_in_group("npc"):
		if n.model_visual != null:
			selected = n.model_visual
			break
	if selected != null:
		ts = Time.get_ticks_usec()
		for i in 10000: selected._resolve(["normal walk", "walk", "walk not aim gun"])
		action_us = Time.get_ticks_usec() - ts
	var report = {"engine": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_method(), "frames": frames, "startup_ms": startup_ms, "process_ms": proc_ms / frames, "physics_ms": phys_ms / frames, "elapsed_ms": elapsed_ms, "render_objects": render_objects / frames, "render_primitives": render_primitives / frames, "draw_calls": render_calls / frames, "nodes": nodes.size(), "mesh_instances": mesh_count, "box_mesh_instances": box_count, "unique_meshes": mesh_unique.size(), "unique_materials": material_unique.size(), "static_bodies": static_bodies, "collision_shapes": shape_count, "skeletons": skeletons, "active_animations": active_animations, "active_hidden_viewports": active_viewports, "animation_lookup_10000_us": action_us, "memory_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, "npc_count": get_nodes_in_group("npc").size(), "vehicle_count": get_nodes_in_group("car").size()}
	print("BENCHMARK ", JSON.stringify(report))
	if game.get("optimization_stats") != null:
		print("BATCH_STATS ", game.optimization_stats)
	if not report_path.is_empty():
		var file = FileAccess.open(report_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
	if not capture_path.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture_path)
	game.queue_free()
	for i in 3: await process_frame
	quit()
