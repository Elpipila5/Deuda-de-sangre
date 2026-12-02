extends Node3D
## Agarre cerrado para la toma de la puñalada. La malla original vuelve al terminar.
var skeleton:Skeleton3D
var wrist:=-1
var configured:=false
var repaired_meshes:Array=[]
var wrist_bridge:MeshInstance3D
var skin:StandardMaterial3D

func configure(actor,rig:Skeleton3D):
	skeleton=rig
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).ends_with("RightHand"):wrist=bone;break
	if wrist<0:return
	# Los dedos de este GLB se deforman con la animación de ataque. Sustituir sólo
	# sus caras durante la toma mantiene la manga y el resto del personaje intactos.
	for part in actor.model.find_children("*","MeshInstance3D",true,false):
		if part.skin==null or part.mesh==null:continue
		var bindings:Array[int]=[]
		for bind in part.skin.get_bind_count():
			if str(part.skin.get_bind_name(bind)).contains("RightHand"):bindings.append(bind)
		if bindings.is_empty():continue
		var repaired:=ArrayMesh.new()
		for surface in part.mesh.get_surface_count():
			var arrays:Array=part.mesh.surface_get_arrays(surface).duplicate(true)
			var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var weights=arrays[Mesh.ARRAY_WEIGHTS]
			var bones=arrays[Mesh.ARRAY_BONES]
			if bones!=null and not bones.is_empty():
				var per_vertex:int=bones.size()/vertices.size()
				var hidden:=PackedByteArray()
				hidden.resize(vertices.size())
				for vertex in vertices.size():
					var strength:=0.0
					for j in per_vertex:
						var at:int=vertex*per_vertex+j
						if bindings.has(bones[at]):strength+=weights[at]
					hidden[vertex]=1 if strength>0.55 else 0
				var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				if indices==null or indices.is_empty():
					indices=PackedInt32Array()
					for i in vertices.size():indices.append(i)
				var kept:=PackedInt32Array()
				for tri in range(0,indices.size(),3):
					if hidden[indices[tri]] or hidden[indices[tri+1]] or hidden[indices[tri+2]]:continue
					kept.append_array(PackedInt32Array([indices[tri],indices[tri+1],indices[tri+2]]))
				arrays[Mesh.ARRAY_INDEX]=kept
			repaired.add_surface_from_arrays(part.mesh.surface_get_primitive_type(surface),arrays)
			repaired.surface_set_material(surface,part.mesh.surface_get_material(surface))
		repaired_meshes.append({"part":part,"original":part.mesh})
		part.mesh=repaired
	skin=StandardMaterial3D.new()
	skin.albedo_color=Color("c9afa7")
	skin.roughness=0.95
	var palm:=SphereMesh.new()
	palm.radius=1.0
	palm.height=2.0
	palm.radial_segments=12
	palm.rings=6
	var visual:=MeshInstance3D.new()
	visual.mesh=palm
	visual.material_override=skin
	visual.position=Vector3(-.035,0,.035)
	visual.scale=Vector3(.034,.039,.058)
	add_child(visual)
	for z in [-.005,.018,.041,.064]:
		_capsule(Vector3(-.003,-.028,z),.013,.068,Vector3(0,0,PI/2))
		_capsule(Vector3(.027,-.006,z),.013,.050)
		_capsule(Vector3(.013,.014,z),.012,.047,Vector3(0,0,PI/2))
	_capsule(Vector3(-.003,.034,.014),.016,.080,Vector3(PI/2,0,.3))
	wrist_bridge=MeshInstance3D.new()
	var wrist_mesh:=CapsuleMesh.new()
	wrist_mesh.radius=.031
	wrist_mesh.height=.075
	wrist_mesh.radial_segments=12
	wrist_mesh.rings=4
	wrist_bridge.mesh=wrist_mesh
	wrist_bridge.material_override=skin
	actor.add_child(wrist_bridge)
	configured=true

func _capsule(position_value:Vector3,radius:float,height:float,rotation_value:=Vector3.ZERO):
	var mesh:=CapsuleMesh.new()
	mesh.radius=radius
	mesh.height=height
	mesh.radial_segments=10
	mesh.rings=4
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=skin
	part.position=position_value
	part.rotation=rotation_value
	add_child(part)

func _process_modification():
	if not configured:return
	skeleton.set_bone_pose_rotation(wrist,Quaternion.from_euler(Vector3(.04,.12,.02)))
	skeleton.force_update_all_bone_transforms()

func update_wrist(origin:Vector3):
	if not configured:return
	var palm:Vector3=to_global(Vector3(-.035,0,.035))
	var delta:Vector3=palm-origin
	wrist_bridge.global_position=(origin+palm)*.5
	wrist_bridge.mesh.height=maxf(.065,delta.length()+.04)
	if delta.length()>.001:wrist_bridge.global_basis=Basis(Quaternion(Vector3.UP,delta.normalized()))

func restore():
	for item in repaired_meshes:
		if is_instance_valid(item.part):item.part.mesh=item.original
	repaired_meshes.clear()
	if is_instance_valid(wrist_bridge):wrist_bridge.queue_free()
	wrist_bridge=null
