extends Node3D
## Visuales con escala uniforme y animación del propio esqueleto.
const MODELS = {"moisex":preload("res://cinematicas/modelos/moisex.glb"), "llaves":preload("res://cinematicas/modelos/llaves.glb")}
static var materials: Dictionary = {}
var actor_id: String = ""
var visual: Node3D
var animation_player: AnimationPlayer
var head: Node3D
var arm: Node3D
var speaking: bool = false
var time: float = 0.0
func setup(id:String,height:float=1.7)->void:
	actor_id=id
	visual=Node3D.new()
	visual.name="Visual"
	add_child(visual)
	visual.scale=Vector3.ONE*height/1.7
	if MODELS.has(id):
		var model:Node3D=MODELS[id].instantiate()
		visual.add_child(model)
		_collect(model)
		if animation_player != null:
			for animation_name in animation_player.get_animation_list():
				if str(animation_name).split("/")[-1].strip_edges().to_lower()=="idle":
					var clip:Animation=animation_player.get_animation(animation_name).duplicate()
					clip.loop_mode=Animation.LOOP_LINEAR
					var library:=AnimationLibrary.new()
					library.add_animation("reposo",clip)
					animation_player.add_animation_library("cinematica",library)
					animation_player.play("cinematica/reposo")
					animation_player.advance(0)
					break
	else:
		_placeholder(id)
func _collect(node:Node)->void:
	if node is AnimationPlayer:
		animation_player=node
	if node is MeshInstance3D and node.mesh != null:
		for surface in node.mesh.get_surface_count():
			var source:BaseMaterial3D=node.get_active_material(surface) as BaseMaterial3D
			if source==null:continue
			var key:=actor_id+":"+str(source.get_instance_id())
			if not materials.has(key):
				var material:BaseMaterial3D=source.duplicate()
				# Moisex usa la misma imagen como albedo y normal en el GLB original.
				if actor_id=="moisex":
					material.normal_enabled=false
					material.normal_texture=null
					material.albedo_color=Color.WHITE
					material.vertex_color_use_as_albedo=false
					material.metallic=0.0
					material.metallic_specular=0.15
					material.roughness=0.85
					material.emission_enabled=false
				material.roughness=maxf(material.roughness,0.65)
				materials[key]=material
			node.set_surface_override_material(surface,materials[key])
	for child in node.get_children():_collect(child)
func _material(color:Color)->StandardMaterial3D:
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.85
	return material
func _box(parent:Node3D,pos:Vector3,dimensions:Vector3,color:Color)->void:
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.material_override=_material(color)
	instance.position=pos
	parent.add_child(instance)
func _capsule(parent:Node3D,pos:Vector3,height:float,radius:float,color:Color)->void:
	var mesh:=CapsuleMesh.new()
	mesh.height=height
	mesh.radius=radius
	mesh.radial_segments=12
	mesh.rings=6
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.material_override=_material(color)
	instance.position=pos
	parent.add_child(instance)
func _placeholder(id:String)->void:
	var skin:=Color("ad795b")
	var clothes:=Color("72303a") if id=="carnicero" else (Color("296f68") if id=="zen" else Color("333b4c"))
	for x in [-0.12,0.12]:
		_capsule(visual,Vector3(x,0.43,0),0.76,0.10,Color("20242c"))
		_box(visual,Vector3(x,0.06,0.08),Vector3(0.18,0.12,0.31),Color("151920"))
	_capsule(visual,Vector3(0,1.09,0),0.65,0.245,clothes)
	head=Node3D.new()
	head.position=Vector3(0,1.48,0)
	visual.add_child(head)
	_capsule(head,Vector3.ZERO,0.36,0.14,skin)
	_box(head,Vector3(0,0.13,-0.015),Vector3(0.27,0.10,0.24),Color("202329"))
	for x in [-0.055,0.055]:_box(head,Vector3(x,0.03,0.13),Vector3(0.032,0.025,0.018),Color("151920"))
	_box(head,Vector3(0,-0.06,0.135),Vector3(0.075,0.012,0.014),Color("614139"))
	for x in [-0.31,0.31]:
		var pivot:=Node3D.new()
		pivot.position=Vector3(x,1.32,0)
		visual.add_child(pivot)
		_capsule(pivot,Vector3(0,-0.22,0),0.47,0.075,clothes)
		_capsule(pivot,Vector3(0,-0.49,0.025),0.16,0.058,skin)
		if x>0:arm=pivot
	if id=="carnicero":_box(visual,Vector3(0,0.99,0.265),Vector3(0.36,0.62,0.025),Color("262832"))
	elif id=="zen":_box(visual,Vector3(0,1.18,0.23),Vector3(0.20,0.08,0.025),Color("b5d4bc"))
func _process(delta:float)->void:
	time+=delta
	if visual==null or MODELS.has(actor_id):return
	visual.position.y=sin(time*1.8)*0.007
	if is_instance_valid(head):head.rotation.x=sin(time*3.0)*(0.035 if speaking else 0.012)
	if is_instance_valid(arm):arm.rotation.x=lerpf(arm.rotation.x,-0.25 if speaking else 0.0,minf(delta*5.0,1.0))
