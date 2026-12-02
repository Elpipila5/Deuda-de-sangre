extends Node3D
## Física articulada en espacio mundial. La piel sólo recibe rotaciones: conserva longitudes y escalas.
var npc
var skeleton: Skeleton3D
var bodies: Dictionary = {}
var bindings: Array = []
var fixed_positions: Array = []
var fixed_scales: Array = []
var hip_index = -1
var active = false
var age = 0.0
var initial_hip = Vector3.ZERO
var settled = false
const MAX_SKIN_CACHE=16
static var _skin_cache: Dictionary = {}

func _repair_neutral_weights():
	# Algunos GLB incluyen pesos en un hueso raíz auxiliar inmóvil. Esos vértices
	# se quedaban en el punto de muerte, estirando la ropa al desplazarse el cuerpo.
	for visual in npc.model_visual.find_children("*","MeshInstance3D",true,false):
		if visual.mesh == null or visual.skin == null: continue
		var skin: Skin = visual.skin
		var neutral = -1
		var anchors = []
		for i in skin.get_bind_count():
			var name = str(skin.get_bind_name(i))
			if name.get_slice(":",name.get_slice_count(":")-1)=="neutral_bone": neutral=i
			anchors.append(skin.get_bind_pose(i).affine_inverse().origin)
		if neutral<0: continue
		var key:String=visual.mesh.resource_path+"|"+skin.resource_path
		if visual.mesh.resource_path.is_empty():key=str(visual.mesh.get_instance_id())+"|"+str(skin.get_bind_count())
		if not _skin_cache.has(key):
			var repaired = ArrayMesh.new()
			for surface in visual.mesh.get_surface_count():
				var arrays = visual.mesh.surface_get_arrays(surface).duplicate(true)
				var vertices = arrays[Mesh.ARRAY_VERTEX]
				var bones = arrays[Mesh.ARRAY_BONES]
				var weights = arrays[Mesh.ARRAY_WEIGHTS]
				if bones!=null and not bones.is_empty():
					var influences = int(bones.size()/vertices.size())
					for v in vertices.size():
						var strongest = -1
						var strength = 0.0
						var needs_repair = false
						for j in influences:
							var at = v*influences+j
							if bones[at]==neutral and weights[at]>0.0: needs_repair=true
							elif weights[at]>strength: strongest=bones[at];strength=weights[at]
						if not needs_repair: continue
						if strongest<0:
							var distance = INF
							for i in anchors.size():
								if i==neutral: continue
								var next: float = vertices[v].distance_squared_to(anchors[i])
								if next<distance: distance=next;strongest=i
						for j in influences:
							var at = v*influences+j
							if bones[at]==neutral: bones[at]=strongest
					arrays[Mesh.ARRAY_BONES]=bones
				repaired.add_surface_from_arrays(visual.mesh.surface_get_primitive_type(surface),arrays)
				repaired.surface_set_material(surface,visual.mesh.surface_get_material(surface))
			while _skin_cache.size()>=MAX_SKIN_CACHE:_skin_cache.erase(_skin_cache.keys()[0])
			_skin_cache[key]=repaired
		visual.mesh=_skin_cache[key]

func build(owner) -> bool:
	npc = owner
	var skeletons = npc.model_visual.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty(): return false
	skeleton = skeletons[0]
	for bone_name in npc.RAGDOLL_BONES:
		var cfg = npc.RAGDOLL_BONES[bone_name]
		if npc._rag_find(skeleton,bone_name)<0 or npc._rag_find(skeleton,cfg[0])<0: return false
	_repair_neutral_weights()
	if npc.model_visual.animation_player != null: npc.model_visual.animation_player.active = false
	skeleton.clear_bones_global_pose_override()
	skeleton.force_update_all_bone_transforms()
	for i in skeleton.get_bone_count():
		fixed_positions.append(skeleton.get_bone_pose_position(i))
		fixed_scales.append(skeleton.get_bone_pose_scale(i))
	hip_index = npc._rag_find(skeleton,"Hips")
	for bone_name in npc.RAGDOLL_BONES:
		var cfg: Array = npc.RAGDOLL_BONES[bone_name]
		var index: int = npc._rag_find(skeleton,bone_name)
		var endpoint: int = npc._rag_find(skeleton,cfg[0])
		var bone_world = skeleton.global_transform*skeleton.get_bone_global_pose(index)
		var end: Vector3 = skeleton.global_transform*skeleton.get_bone_global_pose(endpoint).origin
		var segment = end-bone_world.origin
		if segment.length()<0.02: return false
		var scale_factor = skeleton.global_basis.get_scale().abs().length()/sqrt(3.0)
		var radius = clampf(float(cfg[1])*scale_factor,0.025,0.18)
		var body = RigidBody3D.new()
		body.name = "Cuerpo_"+bone_name
		body.freeze = true
		body.collision_layer = 0
		body.collision_mask = 1
		body.mass = float(cfg[2])
		body.linear_damp = 0.85
		body.angular_damp = 3.5
		body.can_sleep = true
		body.continuous_cd = true
		var material = PhysicsMaterial.new()
		material.friction = 0.85
		material.bounce = 0.0
		body.physics_material_override = material
		add_child(body)
		var direction = segment.normalized()
		var orientation = Basis(Quaternion(Vector3.UP,direction)) if direction.dot(Vector3.UP)>-0.999 else Basis(Vector3.RIGHT,PI)
		body.global_transform = Transform3D(orientation,(bone_world.origin+end)*0.5)
		var collision = CollisionShape3D.new()
		var capsule = CapsuleShape3D.new()
		capsule.radius = radius
		capsule.height = maxf(segment.length(),radius*2.0+0.01)
		collision.shape = capsule
		body.add_child(collision)
		bodies[bone_name] = body
		bindings.append({"index":index,"body":body,"offset":body.global_transform.affine_inverse()*bone_world,"origin":bone_world.origin,"direction":direction,"depth":_depth(index)})
	bindings.sort_custom(func(a,b): return a["depth"]<b["depth"])
	var by_index = {}
	for binding in bindings: by_index[binding.index]=binding
	for binding in bindings:
		var index: int=binding.index
		var parent_index=skeleton.get_bone_parent(index)
		while parent_index>=0 and not by_index.has(parent_index): parent_index=skeleton.get_bone_parent(parent_index)
		if parent_index<0: continue
		binding["parent_body"]=by_index[parent_index].body
		var bone_name=""
		for key in bodies:
			if bodies[key]==binding.body:bone_name=key;break
		var joint=ConeTwistJoint3D.new()
		joint.name="Union_"+bone_name
		add_child(joint)
		var direction: Vector3=binding.direction
		var basis=Basis(Quaternion(Vector3.RIGHT,direction)) if direction.dot(Vector3.RIGHT)>-0.999 else Basis(Vector3.UP,PI)
		joint.global_transform=Transform3D(basis,binding.origin)
		joint.node_a=joint.get_path_to(by_index[parent_index].body)
		joint.node_b=joint.get_path_to(binding.body)
		var cfg:Array=npc.RAGDOLL_BONES[bone_name]
		joint.swing_span=deg_to_rad(float(cfg[3]))
		joint.twist_span=deg_to_rad(float(cfg[4]))
		joint.bias=0.15
		joint.relaxation=1.0
		joint.exclude_nodes_from_collision=true
	initial_hip = (bodies["Hips"].global_transform*bindings[0]["offset"]).origin
	set_physics_process(false)
	return true

func _depth(index: int) -> int:
	var result = 0
	while index>=0:
		result+=1
		index=skeleton.get_bone_parent(index)
	return result

func launch(previous_velocity: Vector3, from: Vector3, damage: float):
	await get_tree().physics_frame
	if not is_inside_tree() or not is_instance_valid(skeleton): return
	var away = npc.global_position-from
	away.y = 0.0
	var push = Vector3.ZERO
	if from!=Vector3.ZERO and away.length()>0.1: push=away.normalized()*clampf(2.0+damage*0.025,2.0,4.0)
	var velocity = (previous_velocity*0.6+push+Vector3.UP*0.55).limit_length(npc.RAGDOLL_MAX_SPEED)
	for body in bodies.values():
		body.freeze = false
		body.linear_velocity = velocity
		body.angular_velocity = Vector3(-velocity.z,0.25,velocity.x).limit_length(1.7)
	active = true
	set_physics_process(true)

func _apply_pose():
	if not is_instance_valid(skeleton): return
	for binding in bindings:
		var index: int = binding["index"]
		if not is_instance_valid(binding["body"]):continue
		var target: Transform3D = binding["body"].global_transform*binding["offset"]
		if not target.is_finite(): continue
		var parent = skeleton.get_bone_parent(index)
		var parent_world = skeleton.global_transform
		if parent>=0: parent_world=parent_world*skeleton.get_bone_global_pose(parent)
		var rotation = (parent_world.basis.orthonormalized().inverse()*target.basis.orthonormalized()).get_rotation_quaternion().normalized()
		skeleton.set_bone_pose_rotation(index,rotation)
		# Únicamente la pelvis traslada el conjunto. El resto conserva los puntos de unión del rig.
		if index==hip_index:
			var origin = parent_world.affine_inverse()*target.origin
			if origin.is_finite(): skeleton.set_bone_pose_position(index,origin)
		else:
			skeleton.set_bone_pose_position(index,fixed_positions[index])
		skeleton.set_bone_pose_scale(index,fixed_scales[index])
		# Actualizar el padre antes de resolver sus descendientes en este mismo paso.
		skeleton.force_update_all_bone_transforms()
	skeleton.force_update_all_bone_transforms()

func _physics_process(delta: float):
	if not active or not is_instance_valid(skeleton): return
	age+=delta
	var speed = 0.0
	for body in bodies.values():
		if not is_instance_valid(body):continue
		body.linear_velocity=body.linear_velocity.limit_length(14.0)
		body.angular_velocity=body.angular_velocity.limit_length(9.0)
		speed=maxf(speed,body.linear_velocity.length()+body.angular_velocity.length()*0.2)
	_apply_pose()
	# Proyección de los puntos de unión: impide que un choque contra el suelo
	# acumule separación y energía en la cadena de cuerpos pequeños.
	for binding in bindings:
		if not binding.has("parent_body") or not is_instance_valid(binding.body) or not is_instance_valid(binding.parent_body):continue
		var body: RigidBody3D = binding.body
		var expected: Transform3D = skeleton.global_transform*skeleton.get_bone_global_pose(binding.index)*binding.offset.affine_inverse()
		if body.global_position.distance_squared_to(expected.origin)>0.0025:
			body.global_position=expected.origin
			body.linear_velocity=body.linear_velocity.lerp(binding.parent_body.linear_velocity,0.7).limit_length(10.0)
	if (age>2.5 and speed<0.12) or age>8.0: settle()

func settle():
	_apply_pose()
	for body in bodies.values():
		if is_instance_valid(body):body.freeze=true
	active=false
	settled=true
	set_physics_process(false)
