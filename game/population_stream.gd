extends RefCounted
## Catálogo ligero de población ambiental: los nodos lejanos se liberan, no solo se ocultan.
## Dos radios evitan cargas/descargas repetidas en el límite. Las misiones no pertenecen a este catálogo.
const NPC_LOAD = 110.0
const NPC_UNLOAD = 150.0
const MAX_LIVE_NPC = 34       # tope de peatones vivos a la vez (el resto queda guardado y reaparece al acercarte)
const CROWD_UNLOAD = 75.0     # con la ciudad llena, los peatones más allá de este radio se guardan
const CAR_LOAD = 230.0
const CAR_UNLOAD = 310.0
const INTERVAL = 0.2
const NPC_FIELDS = ["home", "in_park", "roam", "health", "mugged", "t", "dir_sign", "target", "walk_speed", "seed_v", "idle_kind", "wait_t"]
const CAR_FIELDS = ["ai", "speed", "max_speed", "max_health", "health", "cruise", "from_node", "to_node", "dir2", "next_dir2", "move_dir", "was_floor", "vy"]
var game
var records: Array = []
var tick = 0.0
var next_id = 1
var loaded_total = 0
var unloaded_total = 0

func _init(world):
	game = world

func register_npc(node):
	if node.cop or node.has_meta("population_id"):
		return
	_register(node, "npc")

func register_car(node):
	if node.has_meta("population_id") or node.get("is_heli") == true or node.get("is_tank") == true:
		return
	_register(node, "car")

func _register(node, kind: String):
	node.set_meta("population_id", next_id)
	records.append({"id": next_id, "kind": kind, "node": weakref(node), "state": {}, "retired": false})
	next_id += 1

func _live(record):
	var ref = record["node"]
	return ref.get_ref() if ref is WeakRef else null

func _distance_sq(pos: Vector3) -> float:
	var center: Vector3 = game.player.global_position if is_instance_valid(game.player) else game.spawn_point
	var distance = pos.distance_squared_to(center)
	if game.menu != null and game.menu.state == "play":
		distance = minf(distance, pos.distance_squared_to(game.cam_pos))
	return distance

func _protected(node, kind: String) -> bool:
	if node.is_in_group("mission_critical"):
		return true
	if kind == "npc":
		return node.mode != "wander" and node.mode != "dead"
	return node.driven or node.no_enter or (is_instance_valid(game.player) and game.player.in_car == node)

func _snapshot(node, kind: String) -> Dictionary:
	var data = {"position": node.global_position, "rotation": node.rotation}
	for field in NPC_FIELDS if kind == "npc" else CAR_FIELDS:
		data[field] = node.get(field)
	if kind == "npc":
		data["faction"] = node.faction
		data["model"] = node.current_model_file
	else:
		data["variant"] = node.variant
		data["color"] = node.body_mat.albedo_color
		data["roughness"] = node.body_mat.roughness
		data["metallic"] = node.body_mat.metallic
		data["clearcoat"] = node.body_mat.clearcoat_enabled
		data["radio_enabled"] = bool(node.get_meta("radio_enabled", node.ai))
		data["cleanup_abandoned"]=bool(node.get_meta("cleanup_abandoned",false))
		data["cleanup_elapsed"]=float(node.get_meta("cleanup_elapsed",0.0))
	return data

func _can_restore(data: Dictionary, kind: String) -> bool:
	var position: Vector3 = data["position"]
	if is_instance_valid(game.player):
		if position.distance_squared_to(game.player.global_position) < (9.0 if kind == "car" else 2.25):
			return false
	if kind == "car":
		# Comprobar también las cajas orientadas de los autos: sus cambios de posición pueden estar pendientes
		# de sincronización física cuando se crean varios en el mismo cuadro.
		for other in game.get_tree().get_nodes_in_group("car"):
			if other.get_script() == game.CarScript and not other.is_queued_for_deletion() and _cars_overlap(position, data["rotation"], other):
				return false
		var shape = BoxShape3D.new()
		shape.size = Vector3(2.05, 1.15, 4.45)
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.collision_mask = 2 | 4 | 8
		query.transform = Transform3D(Basis.from_euler(data["rotation"]), position + Vector3.UP * 0.8)
		if not game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true

func _cars_overlap(position: Vector3, rotation: Vector3, other) -> bool:
	if absf(position.y - other.global_position.y) > 1.3:
		return false
	var basis = Basis.from_euler(rotation)
	var other_basis = other.global_transform.basis
	var ax = Vector2(basis.x.x, basis.x.z).normalized()
	var az = Vector2(basis.z.x, basis.z.z).normalized()
	var bx = Vector2(other_basis.x.x, other_basis.x.z).normalized()
	var bz = Vector2(other_basis.z.x, other_basis.z.z).normalized()
	var delta = Vector2(other.global_position.x - position.x, other.global_position.z - position.z)
	for axis in [ax, az, bx, bz]:
		var first = absf(ax.dot(axis)) * 1.025 + absf(az.dot(axis)) * 2.225
		var second = absf(bx.dot(axis)) * 1.0 + absf(bz.dot(axis)) * 2.2
		if absf(delta.dot(axis)) > first + second + 0.03:
			return false
	return true

func _restore(record) -> bool:
	var data: Dictionary = record["state"]
	var kind: String = record["kind"]
	if not _can_restore(data, kind):
		return false
	var node
	if kind == "npc":
		node = game.NpcScript.new()
		node.model_file_override = data["model"]
		game.add_child(node)
		node.setup(game, data["home"], false, data["in_park"], data["position"], data["faction"], data["roam"])
	else:
		node = game.CarScript.new()
		node.variant_override = int(data["variant"])
		node.setup(data["color"], game)
		game.add_child(node)
		node.body_mat.roughness = data["roughness"]
		node.body_mat.metallic = data["metallic"]
		node.body_mat.clearcoat_enabled = data["clearcoat"]
	for field in NPC_FIELDS if kind == "npc" else CAR_FIELDS:
		node.set(field, data[field])
	node.global_position = data["position"]
	node.rotation = data["rotation"]
	node.set_meta("population_id", record["id"])
	if kind == "car":
		node.set_meta("radio_enabled", data["radio_enabled"])
		node.set_meta("cleanup_abandoned",bool(data.get("cleanup_abandoned",false)))
		node.set_meta("cleanup_elapsed",float(data.get("cleanup_elapsed",0.0)))
	if kind == "car" and node.health < 45.0:
		node._make_smoke()
	record["node"] = weakref(node)
	record["state"] = {}
	loaded_total += 1
	return true

func update(delta: float, force := false):
	tick -= delta
	if not force and tick > 0.0:
		return
	tick = INTERVAL
	var npc_budget = 2
	var car_budget = 2
	var live_npcs = 0
	for r in records:
		if r["kind"] == "npc" and not r["retired"]:
			var ln = _live(r)
			if ln != null and not ln.is_queued_for_deletion():
				live_npcs += 1
	for record in records:
		if record["retired"]:
			continue
		var kind: String = record["kind"]
		var node = _live(record)
		if node != null:
			if node.is_queued_for_deletion():
				record["retired"] = true
				continue
			if kind == "car" and (node.driven or game.player.in_car == node):
				continue
			var dead: bool = node.mode == "dead" if kind == "npc" else node.dead
			if dead:
				if _distance_sq(node.global_position) > (NPC_UNLOAD * NPC_UNLOAD if kind == "npc" else CAR_UNLOAD * CAR_UNLOAD):
					node.queue_free()
					record["retired"] = true
				continue
			if _protected(node, kind):
				continue
			var radius = NPC_UNLOAD if kind == "npc" else CAR_UNLOAD
			if kind == "npc" and live_npcs > MAX_LIVE_NPC:
				radius = CROWD_UNLOAD
			if _distance_sq(node.global_position) > radius * radius:
				record["state"] = _snapshot(node, kind)
				record["node"] = null
				node.queue_free()
				unloaded_total += 1
				if kind == "npc":
					live_npcs -= 1
		elif record["state"].is_empty():
			record["retired"] = true
		else:
			var radius = NPC_LOAD if kind == "npc" else CAR_LOAD
			if _distance_sq(record["state"]["position"]) > radius * radius:
				continue
			if kind == "npc" and npc_budget > 0 and live_npcs < MAX_LIVE_NPC and _restore(record):
				npc_budget -= 1
				live_npcs += 1
			elif kind == "car" and car_budget > 0 and _restore(record):
				car_budget -= 1
	records = records.filter(func(record): return not record["retired"])

func retire_car(node):
	var id:int=int(node.get_meta("population_id",-1))
	for record in records:
		if record.kind=="car" and record.id==id:
			record.retired=true
			record.node=null
			record.state={}
			return

func civilian_count() -> int:
	var count = 0
	for record in records:
		if record["kind"] != "npc" or record["retired"]:
			continue
		var node = _live(record)
		if node != null:
			if node.faction == "civ" and node.mode != "dead": count += 1
		elif record["state"].get("faction", "") == "civ":
			count += 1
	return count

func statistics() -> Dictionary:
	var counts = {"npc_active": 0, "npc_saved": 0, "car_active": 0, "car_saved": 0, "loaded_total": loaded_total, "unloaded_total": unloaded_total}
	for record in records:
		if not record["retired"]:
			var suffix = "_active" if _live(record) != null else "_saved"
			counts[record["kind"] + suffix] += 1
	return counts
