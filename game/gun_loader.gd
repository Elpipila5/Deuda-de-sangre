extends RefCounted
## Carga las armas nuevas (GLB con texturas) y calcula su caja para vistas previas.
## Convención de los modelos: cañón hacia +X, arriba +Y, lado derecho +Z, origen en el eje del cañón.
const GLB_DIR = "res://guns/"
static var _scenes := {}


## Instancia el modelo GLB del arma. Devuelve null si no se pudo cargar.
static func make(model: String, shadows := true) -> Node3D:
	if not _scenes.has(model):
		_scenes[model] = load(GLB_DIR + model + ".glb")
	var packed = _scenes[model]
	if packed == null or not (packed is PackedScene):
		return null
	var root = packed.instantiate()
	if not (root is Node3D):
		root.free()
		return null
	if not shadows:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Caja envolvente de todas las mallas del modelo (en el espacio de su raíz).
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var local: AABB = mi.get_aabb()
		var xf: Transform3D = mi.transform
		var p = mi.get_parent()
		while p != null and p != root and p is Node3D:
			xf = p.transform * xf
			p = p.get_parent()
		var moved: AABB = xf * local
		if first:
			box = moved
			first = false
		else:
			box = box.merge(moved)
	return box


## Granada del RPG (la malla "Ammo"), centrada y orientada con la punta hacia -Z, lista para volar.
static func make_grenade(scale_value := 1.5) -> Node3D:
	var gun := make("rpg7", false)
	if gun == null:
		return null
	var ammo = gun.find_child("Ammo", true, false)
	if ammo == null or not (ammo is MeshInstance3D):
		gun.free()
		return null
	var mesh: Mesh = ammo.mesh
	var box: AABB = mesh.get_aabb()
	gun.free()
	var holder := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = -box.get_center()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pivot := Node3D.new()
	pivot.rotation.y = PI / 2.0
	pivot.scale = Vector3.ONE * scale_value
	pivot.add_child(mi)
	holder.add_child(pivot)
	return holder
