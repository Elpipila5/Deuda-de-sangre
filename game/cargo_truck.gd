extends "res://car.gd"
## El camión conserva conducción, motor, daños y radio de los demás vehículos.
const SupplyModels = preload("res://supply_models.gd")
var is_cargo_truck = true
func setup(c: Color, g):
	variant_override = 2
	super.setup(c,g)
	# Sustituir sólo la geometría del SUV de base; conservar colisión, audio y lógica.
	for node in get_children():
		if node is GeometryInstance3D or node is Node3D and not node is CollisionShape3D and node not in [engine,smoke]:
			if not node is AudioStreamPlayer3D and not node is Light3D: node.hide()
	wheel_nodes.clear()
	wheel_pivots.clear()
	var model = SupplyModels.truck()
	add_child(model)
	for node in model.get_children():
		if node.is_in_group("cargo_truck_wheel"):
			var pivot = Node3D.new()
			pivot.position = node.position
			model.add_child(pivot)
			node.reparent(pivot,false)
			node.position = Vector3.ZERO
			wheel_nodes.append(node)
			wheel_pivots.append(pivot)
	wheel_radius = 0.52
	seat = Vector3(-0.50,0.38,-1.90)
	exit_offset = Vector3(-2.25,0.2,-1.7)
	max_speed = 27.0
	max_health = 180.0
	health = max_health
	var collision = get_child(0) as CollisionShape3D
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(2.45,2.35,5.8)
	collision.position = Vector3(0,1.175,0)

func start_engine():
	super.start_engine()
	for i in lights.size(): lights[i].position = Vector3(-0.70 if i == 0 else 0.70,1.17,-2.95)
