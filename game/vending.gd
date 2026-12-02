extends RefCounted
## Compra inmediata de vida, sin detener el juego. Las máquinas no tienen actualización por cuadro.
const Models = preload("res://supply_models.gd")
const PRICE = 15
const HEAL = 50.0
var game
var machines: Array = []
var last_buy_ms = -1000
var can_groups = {}

func _init(world): game = world

func build():
	for j in game.N:
		for i in [0,2,4,6]: _machine(game.block_center(i,j)+Vector3(0,0.06,-30),PI)
	for entry in [[Vector3(-2,0.08,-28),PI],[Vector3(2,0.08,28),0.0],[Vector3(-28,0.08,2),-PI/2],[Vector3(28,0.08,-2),PI/2]]:
		_machine(entry[0],entry[1])
	_machine(game.SHOP_POSITION+Vector3(-6.0,0.06,4.8),-PI/2)
	_flush_cans()

func _machine(pos: Vector3, yaw: float):
	var root = Node3D.new()
	root.name = "Expendedora_%02d" % machines.size()
	game.add_child(root)
	root.position = pos
	root.rotation.y = yaw
	root.add_to_group("vending")
	var colors = [Color("753340"),Color("285b63"),Color("444c71")]
	var color = colors[machines.size()%colors.size()]
	var dark = game.mat(Color("111c26"),0.7)
	var metal = game.mat(Color("8a969c"),0.35,0.6)
	var accent = game.mat(Color("73e5b9"),0.5,0.0,true)
	var paint = game.mat(color,0.5,0.25)
	game.add_box(root,Vector3(0,1.05,-0.34),Vector3(1.18,2.1,0.08),paint,false)
	for x in [-0.55,0.55]: game.add_box(root,Vector3(x,1.05,0),Vector3(0.08,2.1,0.76),paint,false)
	game.add_box(root,Vector3(0,0.25,0),Vector3(1.18,0.5,0.76),paint,false)
	game.add_box(root,Vector3(0,1.99,0),Vector3(1.18,0.22,0.76),paint,false)
	game.add_box(root,Vector3(0.44,1.24,0),Vector3(0.28,1.48,0.76),paint,false)
	game.add_box(root,Vector3(-0.16,1.20,-0.27),Vector3(0.76,1.35,0.045),dark,false)
	game.add_box(root,Vector3(0.44,1.45,0.42),Vector3(0.23,0.62,0.05),metal,false)
	game.add_box(root,Vector3(0.44,1.60,0.453),Vector3(0.14,0.12,0.018),accent,false)
	for row in 3: game.add_box(root,Vector3(0.44,1.47-row*0.10,0.455),Vector3(0.10,0.045,0.018),dark,false)
	game.add_box(root,Vector3(-0.13,0.30,0.41),Vector3(0.70,0.21,0.055),dark,false)
	game.add_box(root,Vector3(0,1.95,0.40),Vector3(1.05,0.20,0.05),dark,false)
	game.add_box(root,Vector3(-0.51,1.19,0.44),Vector3(0.025,1.32,0.025),accent,false)
	# El botiquín aportado se exhibe junto a las bebidas; reemplaza los cubos rojos del mapa.
	var medkit = Models.make("health",0.55)
	root.add_child(medkit)
	medkit.position = Vector3(-0.17,1.58,0.02)
	medkit.rotation = Vector3(0.60,0,0)
	for y in [0.70,1.0,1.35]: game.add_box(root,Vector3(-0.16,y,0.0),Vector3(0.76,0.035,0.60),metal,false)
	for row in 2:
		for col in 3:
			var mat = accent if (col+row)%2==0 else metal
			var key = mat.get_instance_id()
			if not can_groups.has(key): can_groups[key] = {"material":mat,"transforms":[]}
			can_groups[key]["transforms"].append(root.transform*Transform3D(Basis.IDENTITY,Vector3(-0.42+col*0.24,0.85+row*0.29,0.10)))
	var label = Label3D.new()
	label.text = "RECARGA · $15"
	label.position = Vector3(0,1.96,0.438)
	label.font_size = 28
	label.pixel_size = 0.0025
	label.modulate = Color("b0f5d2")
	label.outline_size = 2
	label.visibility_range_end = 35.0
	root.add_child(label)
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.18,2.10,0.76)
	shape.position.y = 1.05
	body.add_child(shape)
	root.set_meta("body",body)
	machines.append(root)
	game.markers.append([pos,Color("75e4b0"),"vending","Vida · $15"])

func _flush_cans():
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.065
	mesh.bottom_radius = 0.065
	mesh.height = 0.22
	mesh.radial_segments = 8
	for group in can_groups.values():
		var multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = group["transforms"].size()
		for i in multimesh.instance_count: multimesh.set_instance_transform(i,group["transforms"][i])
		var visual = MultiMeshInstance3D.new()
		visual.multimesh = multimesh
		visual.material_override = group["material"]
		visual.name = "BebidasAgrupadas"
		game.add_child(visual)
	can_groups.clear()

func reachable(machine: Node3D, pos: Vector3) -> bool:
	if not is_instance_valid(machine) or pos.distance_to(machine.global_position) > 2.6: return false
	if (pos-machine.global_position).dot(machine.global_basis.z) < 0.38: return false
	var from = pos+Vector3.UP*1.25
	var to = machine.global_position+machine.global_basis.z*0.48+Vector3.UP*1.25
	var query = PhysicsRayQueryParameters3D.create(from,to,1,[machine.get_meta("body").get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func nearest(pos: Vector3):
	var best = null
	var distance = 2.6
	for machine in machines:
		var d = machine.global_position.distance_to(pos)
		if d < distance and reachable(machine,pos):
			best = machine
			distance = d
	return best

func price(machine:Node3D)->int:
	return maxi(0,int(machine.get_meta("price",PRICE))) if is_instance_valid(machine) else PRICE

func buy(machine: Node3D) -> bool:
	var p = game.player
	if not game.can_open_ui() or p.in_car != null or not machines.has(machine) or not reachable(machine,p.global_position): return false
	if p.health >= 100.0:
		game.msg("Ya tienes la vida completa. No se cobró nada.",2.0)
		return false
	var cost:int=price(machine)
	if game.money < cost:
		game.msg("Necesitas $15 para comprar una bebida.",2.0)
		return false
	if Time.get_ticks_msec()-last_buy_ms < 450: return false
	last_buy_ms = Time.get_ticks_msec()
	game.money -= cost
	var previous = p.health
	p.heal(HEAL)
	game.msg(("Vida recuperada · +%d" if cost==0 else "Bebida comprada · +%d de vida · -$15") % int(p.health-previous),3.0)
	game.play_at(game.sounds["pickup"],p.global_position,-5.0,8.0)
	return true
