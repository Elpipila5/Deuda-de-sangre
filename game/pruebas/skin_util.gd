extends RefCounted
## Inspección de la piel por CPU para las pruebas sin renderizador; no se ejecuta durante el juego.
static func bake(source: MeshInstance3D) -> Mesh:
	var mesh = ArrayMesh.new()
	var skin = source.skin
	if skin == null: return source.mesh.duplicate()
	var skeleton = source.get_node(source.skeleton) as Skeleton3D
	var palette = []
	var relative = source.global_transform.affine_inverse()*skeleton.global_transform
	for i in skin.get_bind_count():
		var index = skin.get_bind_bone(i)
		if index<0: index=skeleton.find_bone(skin.get_bind_name(i))
		palette.append(relative*skeleton.get_bone_global_pose(index)*skin.get_bind_pose(i))
	for surface in source.mesh.get_surface_count():
		var data = source.mesh.surface_get_arrays(surface).duplicate(true)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var bones = data[Mesh.ARRAY_BONES]
		var weights = data[Mesh.ARRAY_WEIGHTS]
		if bones!=null and not bones.is_empty():
			var influences = int(bones.size()/vertices.size())
			for i in vertices.size():
				var vertex = Vector3.ZERO
				var normal = Vector3.ZERO
				for j in influences:
					var at = i*influences+j
					var weight: float = weights[at]
					if weight<=0.0: continue
					var transform: Transform3D = palette[bones[at]]
					vertex += (transform*vertices[i])*weight
					if not normals.is_empty():normal+=transform.basis*normals[i]*weight
				vertices[i]=vertex
				if not normals.is_empty(): normals[i]=normal.normalized()
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TANGENT]=null
		data[Mesh.ARRAY_BONES]=null
		data[Mesh.ARRAY_WEIGHTS]=null
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(surface,source.get_active_material(surface))
	return mesh
