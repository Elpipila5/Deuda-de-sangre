extends StaticBody3D
## Objetos destruibles: cajas, barriles explosivos, hidrantes, botes de basura y cajeros.

static var _meshes = {}

var game
var kind = "crate"
var health = 40.0
var dead = false
var vis


static func _cached(key: String) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var m
	if key == "crate":
		m = BoxMesh.new()
		m.size = Vector3(1.0, 1.0, 1.0)
	elif key == "barrel":
		m = CylinderMesh.new()
		m.top_radius = 0.38
		m.bottom_radius = 0.38
		m.height = 1.0
		m.radial_segments = 10
	elif key == "hydrant":
		m = CylinderMesh.new()
		m.top_radius = 0.14
		m.bottom_radius = 0.18
		m.height = 0.7
		m.radial_segments = 8
	elif key == "bin":
		m = CylinderMesh.new()
		m.top_radius = 0.33
		m.bottom_radius = 0.28
		m.height = 0.9
		m.radial_segments = 8
	elif key == "atm":
		m = BoxMesh.new()
		m.size = Vector3(0.9, 2.0, 0.5)
	else:
		m = BoxMesh.new()
		m.size = Vector3(0.62, 0.42, 0.03)
	_meshes[key] = m
	return m


func _add_mesh(key: String, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = _cached(key)
	mi.material_override = m
	mi.position = pos
	mi.visibility_range_end = 180.0
	vis.add_child(mi)
	return mi


func setup(g, k: String, pos: Vector3, yaw: float):
	game = g
	kind = k
	position = pos
	rotation.y = yaw
	collision_layer = 1
	collision_mask = 0
	add_to_group("destructible")
	vis = Node3D.new()
	add_child(vis)
	var cs = CollisionShape3D.new()
	if kind == "crate":
		health = 40.0
		_add_mesh("crate", Vector3(0, 0.5, 0), g.mat(Color(0.58, 0.4, 0.21), 0.9))
		var bs = BoxShape3D.new()
		bs.size = Vector3(1, 1, 1)
		cs.shape = bs
		cs.position = Vector3(0, 0.5, 0)
	elif kind == "barrel":
		health = 30.0
		_add_mesh("barrel", Vector3(0, 0.5, 0), g.mat(Color(0.75, 0.1, 0.07), 0.45, 0.6))
		var cy = CylinderShape3D.new()
		cy.radius = 0.38
		cy.height = 1.0
		cs.shape = cy
		cs.position = Vector3(0, 0.5, 0)
	elif kind == "hydrant":
		health = 60.0
		_add_mesh("hydrant", Vector3(0, 0.35, 0), g.mat(Color(0.8, 0.1, 0.08), 0.5, 0.3))
		var cy2 = CylinderShape3D.new()
		cy2.radius = 0.18
		cy2.height = 0.7
		cs.shape = cy2
		cs.position = Vector3(0, 0.35, 0)
	elif kind == "bin":
		health = 30.0
		_add_mesh("bin", Vector3(0, 0.45, 0), g.mat(Color(0.12, 0.3, 0.18), 0.7, 0.3))
		var cy3 = CylinderShape3D.new()
		cy3.radius = 0.32
		cy3.height = 0.9
		cs.shape = cy3
		cs.position = Vector3(0, 0.45, 0)
	else:
		kind = "atm"
		health = 90.0
		_add_mesh("atm", Vector3(0, 1.0, 0), g.mat(Color(0.25, 0.27, 0.3), 0.4, 0.6))
		_add_mesh("screen", Vector3(0, 1.35, 0.26), g.mat(Color(0.2, 1.0, 0.45), 0.3, 0.0, true))
		var bs2 = BoxShape3D.new()
		bs2.size = Vector3(0.9, 2.0, 0.5)
		cs.shape = bs2
		cs.position = Vector3(0, 1.0, 0)
	add_child(cs)


func take_damage(dmg, _from_pos = Vector3.ZERO, by_player = false, _explosive = false):
	if dead:
		return
	health -= dmg
	var tw = create_tween()
	tw.tween_property(vis, "scale", Vector3(1.06, 0.95, 1.06), 0.05)
	tw.tween_property(vis, "scale", Vector3.ONE, 0.1)
	if health <= 0.0:
		_break(by_player)


func _break(by_player):
	dead = true
	collision_layer = 0
	remove_from_group("destructible")
	var p = global_position
	if kind == "crate":
		game.spawn_debris(p + Vector3(0, 0.5, 0), Color(0.58, 0.4, 0.21), 9, 0.28, 6.0)
		var r = randf()
		if r < 0.25:
			game.spawn_pickup("ammo", p + Vector3(0, 0.3, 0))
		elif r < 0.5:
			game.spawn_cash(p, randi_range(20, 120))
	elif kind == "barrel":
		game.spawn_debris(p + Vector3(0, 0.5, 0), Color(0.3, 0.1, 0.08), 7, 0.22, 7.0)
		game.explode(p + Vector3(0, 0.6, 0), 9.0, 140.0, by_player)
	elif kind == "hydrant":
		game.spawn_debris(p + Vector3(0, 0.35, 0), Color(0.8, 0.1, 0.08), 6, 0.15, 5.0)
		var stub = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = 0.17
		cm.bottom_radius = 0.18
		cm.height = 0.14
		cm.radial_segments = 8
		stub.mesh = cm
		stub.material_override = game.mat(Color(0.7, 0.08, 0.06), 0.5, 0.3)
		game.add_child(stub)
		stub.global_position = p + Vector3(0, 0.07, 0)
		_geyser(p)
	elif kind == "bin":
		game.spawn_debris(p + Vector3(0, 0.45, 0), Color(0.12, 0.3, 0.18), 7, 0.2, 5.0)
		if randf() < 0.3:
			game.spawn_cash(p, randi_range(10, 60))
	else:
		game.spawn_debris(p + Vector3(0, 1.0, 0), Color(0.25, 0.27, 0.3), 12, 0.22, 6.0)
		game.spawn_debris(p + Vector3(0, 1.3, 0), Color(0.2, 1.0, 0.45), 4, 0.1, 5.0)
		for i in 3:
			game.spawn_cash(p + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)), randi_range(100, 300))
		if by_player:
			game.add_heat(0.5)
			game.msg("¡Reventaste un cajero!", 2.5)
	game.play_at(game.sounds["crash"], p, -4.0, 20.0)
	queue_free()


func _geyser(p: Vector3):
	var ps = CPUParticles3D.new()
	ps.amount = 150
	ps.lifetime = 1.6
	ps.direction = Vector3.UP
	ps.spread = 8.0
	ps.initial_velocity_min = 9.0
	ps.initial_velocity_max = 13.0
	ps.gravity = Vector3(0, -9.8, 0)
	var sm = SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 4
	sm.rings = 2
	ps.mesh = sm
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.88, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ps.material_override = m
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(ps)
	ps.global_position = p + Vector3(0, 0.15, 0)
	game.get_tree().create_timer(14.0).timeout.connect(ps.queue_free)
