extends Node3D
## Personaje de historia: modelo GLB con animaciones, usado en las cinemáticas
## y como "dador de misión" que espera de pie en la zona amarilla.
## Funciona aunque el juego esté en pausa (process_mode = ALWAYS).

var model = null
var display_name = ""
var name_color = Color(1, 1, 1)
var tag = null
var talking = false
var t = 0.0
var base_rot = 0.0
var idle_anims = ["idle"]
const StableAnimation=preload("res://historia/animacion_estable.gd")


func setup(file: String, nm: String, col: Color) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	display_name = nm
	name_color = col
	model = Node3D.new()
	model.set_script(load("res://characters/character_visual.gd"))
	add_child(model)
	model.initialize("res://characters/" + file)
	StableAnimation.prepare(model.animation_player)
	model.current_animation=""
	model.play_action(idle_anims)
	t = randf() * 10.0


## Rótulo flotante sobre la cabeza ("! Nombre" para dadores de misión).
func show_tag(text: String, col: Color) -> void:
	if tag == null:
		tag = Label3D.new()
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 64
		tag.pixel_size = 0.0055
		tag.outline_size = 14
		tag.no_depth_test = false
		tag.position = Vector3(0, 2.3, 0)
		tag.visibility_range_end = 60.0
		add_child(tag)
	tag.text = text
	tag.modulate = col
	tag.visible = true


func hide_tag() -> void:
	if tag != null:
		tag.visible = false


func face_point(p: Vector3) -> void:
	var d = p - global_position
	d.y = 0.0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)
	base_rot = rotation.y


func face_dir(d: Vector3) -> void:
	d.y = 0.0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)
	base_rot = rotation.y


func play(anims: Array) -> void:
	if model != null:
		model.play_action(anims)


func idle() -> void:
	play(idle_anims)


func set_lod(show_model: bool, animate: bool) -> void:
	if model != null:
		model.set_lod(show_model, animate)


## Altura aproximada de la cabeza (para encuadres).
func head_pos() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func _process(delta: float) -> void:
	t += delta
	if talking:
		# pequeño balanceo al hablar (los modelos no tienen animación de boca)
		rotation.y = base_rot + sin(t * 7.0) * 0.025
	else:
		rotation.y = lerp_angle(rotation.y, base_rot, clampf(delta * 6.0, 0.0, 1.0))
