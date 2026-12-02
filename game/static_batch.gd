extends RefCounted
## Agrupa cajas estáticas por material y celda sin cambiar tamaño, color, sombras ni colisiones.
## Las piezas animadas y los objetos con lógica propia conservan sus nodos.
const CELL = 64.0

static func build(world: Node3D, boxes: Array, capture_transforms := false) -> Dictionary:
	var started = Time.get_ticks_usec()
	var groups = {}
	var stats = {"boxes": 0, "batches": 0, "shapes": 0, "static_bodies": 0}
	for item in boxes:
		if not is_instance_valid(item) or not (item.mesh is BoxMesh) or not item.visible:
			continue
		var parent = item.get_parent()
		var movable = false
		while parent != world and parent != null:
			if parent is CollisionObject3D or parent.has_meta("keep_dynamic_geometry") or parent.get_script() != null:
				movable = true
				break
			parent = parent.get_parent()
		if movable:
			continue
		for child in item.get_children():
			if not (child is StaticBody3D) or child.get_script() != null or not child.get_groups().is_empty():
				movable = true
		if movable:
			continue
		var pos = item.global_position
		var cell = Vector2i(int(floor(pos.x / CELL)), int(floor(pos.z / CELL)))
		var material = item.get_active_material(0)
		var material_id = material.get_instance_id() if material != null else 0
		var key = "%d:%d:%d:%d:%d:%.3f:%.3f" % [cell.x, cell.y, material_id, item.cast_shadow, item.layers, item.visibility_range_end, item.extra_cull_margin]
		if not groups.has(key):
			groups[key] = {"cell": cell, "items": []}
		groups[key]["items"].append(item)
	var root = Node3D.new()
	root.name = "GeometriaEstaticaAgrupada"
	world.add_child(root)
	var unit_box = BoxMesh.new()
	unit_box.size = Vector3.ONE
	for key in groups:
		var group = groups[key]
		var items: Array = group["items"]
		if items.size() < 2:
			continue
		var cell: Vector2i = group["cell"]
		var origin = Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)
		var first: MeshInstance3D = items[0]
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = unit_box
		mm.instance_count = items.size()
		var visual = MultiMeshInstance3D.new()
		visual.multimesh = mm
		visual.material_override = first.get_active_material(0)
		visual.cast_shadow = first.cast_shadow
		visual.layers = first.layers
		visual.extra_cull_margin = first.extra_cull_margin
		# El margen de la celda evita que una pieza cercana desaparezca antes que en la versión original.
		if first.visibility_range_end > 0.0:
			visual.visibility_range_end = first.visibility_range_end + CELL * 0.75
			visual.visibility_range_end_margin = first.visibility_range_end_margin
		root.add_child(visual)
		visual.global_position = origin
		var captured = []
		for i in items.size():
			var item: MeshInstance3D = items[i]
			var xf = item.global_transform * Transform3D(Basis().scaled(item.mesh.size), Vector3.ZERO)
			xf.origin -= origin
			mm.set_instance_transform(i, xf)
			if capture_transforms:
				captured.append(xf)
			for old_body in item.get_children():
				# Conservar cada cuerpo evita ampliar su volumen de detección y mantiene idéntica la física.
				stats["shapes"] += old_body.get_child_count()
				stats["static_bodies"] += 1
				old_body.reparent(root, true)
			item.free()
			stats["boxes"] += 1
		stats["batches"] += 1
		if capture_transforms:
			# El renderer Dummy de --headless no permite leer las matrices de MultiMesh.
			visual.set_meta("validation_transforms", captured)
	stats["build_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return stats
