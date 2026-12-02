extends Node3D
## Puente entre los personajes GLB y las acciones del juego.
## - Ajusta la resolución de las texturas del personaje según la calidad elegida
##   (Baja 512 px, Media 1024, Alta 2048, Ultra textura original).
## - Permite apagar la animación y ocultar el modelo cuando está lejos (optimización).

const Settings = preload("res://settings.gd")
const TEX_PROPS = ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture", "emission_texture", "ao_texture"]

# Texturas propias que sustituyen a las del GLB (archivo del modelo -> textura).
# Para cambiar la textura de otro personaje, añade su .glb y su .png aquí.
const CUSTOM_TEXTURES = {
	"moisex.glb": "res://characters/moisex_texture.png",
	"tornillo.glb": "res://characters/tornillo_texture.png",
}

const MAX_TEXTURE_CACHE=24
const MAX_SCENE_CACHE=16
const MAX_MATERIAL_IDS=512
static var _scene_cache:Dictionary={}
static var _tex_cache = {}
static var _mat_tier = {}
static var _feet_offsets = {}

var animation_player: AnimationPlayer
var current_animation := ""
var model_node: Node3D = null
var _action_cache = {}


static func texture_limit() -> int:
	return [512, 1024, 2048, 4096][clampi(int(Settings.data["textures"]), 0, 3)]


func initialize(path: String) -> void:
	var scene:PackedScene=_scene_cache.get(path)
	if scene==null:
		scene=load(path)
		if scene!=null:
			while _scene_cache.size()>=MAX_SCENE_CACHE:_scene_cache.erase(_scene_cache.keys()[0])
			_scene_cache[path]=scene
	else:
		_scene_cache.erase(path)
		_scene_cache[path]=scene
	if scene == null:
		push_warning("No se pudo cargar el personaje: " + path)
		return
	var model := scene.instantiate()
	add_child(model)
	model_node = model
	_action_cache.clear()
	# Corrección de eje frontal de los GLB importados.
	model.rotation.y = PI
	# Alinear los pies del modelo con el origen del CharacterBody3D.
	# El cálculo usa las mallas, sin desplazar la colisión ni la IA.
	_align_model_feet(model)
	_apply_custom_texture(model, path)
	_apply_texture_budget(model)
	animation_player = _find_player(model)
	if animation_player != null:
		animation_player.playback_default_blend_time = 0.18
		_loop_all(animation_player)
		play_action(["idle"])


func is_ready() -> bool:
	return model_node != null


# ------------------------------------------------------------------ textura personalizada
## Si el modelo está en CUSTOM_TEXTURES, reemplaza su material por uno nuevo con esa textura.
func _apply_custom_texture(model: Node, path: String) -> void:
	var key := path.get_file()
	if not CUSTOM_TEXTURES.has(key):
		return
	var tex = load(CUSTOM_TEXTURES[key])
	if not (tex is Texture2D):
		push_warning("No se pudo cargar la textura: " + CUSTOM_TEXTURES[key])
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := StandardMaterial3D.new()
			m.albedo_texture = tex
			m.metallic = 0.0
			m.roughness = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, m)


# ------------------------------------------------------------------ texturas por calidad
func _apply_texture_budget(model: Node) -> void:
	var limit = texture_limit()
	var aniso = int(Settings.data["textures"]) >= 2
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is BaseMaterial3D:
				_limit_material(m, limit, aniso)


static func _limit_material(m: BaseMaterial3D, limit: int, aniso: bool) -> void:
	var id = m.get_instance_id()
	if _mat_tier.get(id, -1) == limit:
		return
	if _mat_tier.size()>=MAX_MATERIAL_IDS:_mat_tier.clear()
	_mat_tier[id] = limit
	for prop in TEX_PROPS:
		var meta = "orig_" + prop
		var tex = null
		if m.has_meta(meta):
			tex = m.get_meta(meta)
		else:
			tex = m.get(prop)
			if tex is Texture2D:
				m.set_meta(meta, tex)
		if tex is Texture2D:
			m.set(prop, _shrink(tex, limit))
	if aniso:
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _shrink(tex: Texture2D, limit: int) -> Texture2D:
	var w = tex.get_width()
	var h = tex.get_height()
	if maxi(w, h) <= limit:
		return tex
	var source:String=tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_instance_id())
	var key=source+"_"+str(limit)
	if _tex_cache.has(key):
		var cached:Texture2D=_tex_cache[key]
		_tex_cache.erase(key)
		_tex_cache[key]=cached
		return cached
	var img = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	var k = float(limit) / float(maxi(w, h))
	img.resize(maxi(1, int(w * k)), maxi(1, int(h * k)), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	var t = ImageTexture.create_from_image(img)
	while _tex_cache.size()>=MAX_TEXTURE_CACHE:_tex_cache.erase(_tex_cache.keys()[0])
	_tex_cache[key] = t
	return t


# ------------------------------------------------------------------ optimización
## Oculta el modelo y/o detiene su animación (personajes lejanos).
func set_lod(show_model: bool, animate: bool) -> void:
	if visible != show_model:
		visible = show_model
	if animation_player != null:
		var want = show_model and animate
		if animation_player.active != want:
			animation_player.active = want


func _loop_all(ap: AnimationPlayer) -> void:
	for library in ap.get_animation_library_list():
		var lib = ap.get_animation_library(library)
		for anim_name in lib.get_animation_list():
			var a = lib.get_animation(anim_name)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR


func _align_model_feet(model: Node3D) -> void:
	var cache_key = model.scene_file_path
	if not cache_key.is_empty() and _feet_offsets.has(cache_key):
		model.position.y -= _feet_offsets[cache_key]
		return
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var min_y := INF
	for mesh_node in meshes:
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var bounds := mesh_instance.get_aabb()
		# Acumular transformaciones locales también funciona antes de añadir el NPC al árbol.
		var relative = mesh_instance.transform
		var parent = mesh_instance.get_parent()
		while parent != model and parent != null:
			if parent is Node3D:
				relative = parent.transform * relative
			parent = parent.get_parent()
		for x in [bounds.position.x, bounds.end.x]:
			for y in [bounds.position.y, bounds.end.y]:
				for z in [bounds.position.z, bounds.end.z]:
					min_y = minf(min_y, (relative * Vector3(x, y, z)).y)
	if min_y != INF:
		# Compensación visual: deja los pies cerca de y=0.
		model.position.y -= min_y
		if not cache_key.is_empty():
			_feet_offsets[cache_key] = min_y


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null


func has_action(candidates: Array) -> bool:
	return _resolve(candidates) != ""


func _resolve(candidates: Array) -> String:
	if animation_player == null:
		return ""
	var key = str(candidates)
	if _action_cache.has(key):
		return _action_cache[key]
	var names := animation_player.get_animation_list()
	for library in animation_player.get_animation_library_list():
		if library != "":
			for anim in animation_player.get_animation_library(library).get_animation_list():
				names.append(library + "/" + anim)
	for wanted in candidates:
		for actual in names:
			if actual.to_lower().strip_edges() == wanted.to_lower().strip_edges() or actual.to_lower().get_slice("/", 1).strip_edges() == wanted.to_lower().strip_edges():
				_action_cache[key] = actual
				return actual
	_action_cache[key] = ""
	return ""


func play_action(candidates: Array) -> void:
	var actual = _resolve(candidates)
	if actual == "":
		return
	if current_animation != actual or not animation_player.is_playing():
		current_animation = actual
		animation_player.play(actual, 0.18)
