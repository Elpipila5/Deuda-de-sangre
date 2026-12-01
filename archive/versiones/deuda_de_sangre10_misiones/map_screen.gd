extends CanvasLayer
## Mapa a pantalla completa. Se abre con X (mando) o M / X (teclado) y pausa el juego.
## Mover: stick izquierdo / WASD / arrastrar con el ratón. Zoom: RT/LT / rueda del ratón / + -.

const Hints = preload("res://input_hints.gd")

var game
var is_open = false
var view
var center = Vector2.ZERO
var zoom = 0.6


class MapView extends Control:
	const Hints = preload("res://input_hints.gd")
	var owner_map

	func _process(_d):
		if visible:
			queue_redraw()

	func _w2s(p: Vector2) -> Vector2:
		return size / 2.0 + (p - owner_map.center) * owner_map.zoom

	func _rect(c: Vector2, sz: Vector2, col: Color):
		var a = _w2s(c - sz / 2.0)
		draw_rect(Rect2(a, sz * owner_map.zoom), col)

	func _label_at(p: Vector2, text: String, col: Color, fs := 15):
		var font = ThemeDB.fallback_font
		var sp = _w2s(p)
		var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, sp + Vector2(-tw * 0.5 + 1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85))
		draw_string(font, sp + Vector2(-tw * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	func _draw():
		var g = owner_map.game
		if g == null or g.player == null:
			return
		var font = ThemeDB.fallback_font
		var z = owner_map.zoom
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.1, 0.14))
		# terreno jugable
		_rect(Vector2.ZERO, Vector2(g.WALL * 2.0, g.WALL * 2.0), Color(0.15, 0.2, 0.15))
		# calles y manzanas de la ciudad
		_rect(Vector2.ZERO, Vector2(g.PITCH * g.N + g.ROAD, g.PITCH * g.N + g.ROAD), Color(0.2, 0.21, 0.24))
		for i in g.N:
			for j in g.N:
				var bc = g.block_center(i, j)
				var col = Color(0.4, 0.41, 0.45)
				if i == g.PARK.x and j == g.PARK.y:
					col = Color(0.28, 0.55, 0.26)
				elif i == g.WORKSHOP_BLOCK.x and j == g.WORKSHOP_BLOCK.y:
					col = Color(0.5, 0.42, 0.32)
				_rect(Vector2(bc.x, bc.z), Vector2(g.BLOCK, g.BLOCK), col)
		# zonas especiales
		_rect(Vector2(-380, -80), Vector2(64, 52), Color(0.25, 0.4, 0.65))
		_rect(Vector2(405, 120), Vector2(90, 80), Color(0.65, 0.6, 0.45))
		draw_circle(_w2s(Vector2(440, -430)), 80.0 * z, Color(0.35, 0.45, 0.3))
		_label_at(Vector2(-380, -118), "BASE", Color(0.6, 0.8, 1.0), 16)
		_label_at(Vector2(405, 80), "MANSIÓN", Color(1.0, 0.95, 0.7), 16)
		_label_at(Vector2(440, -430), "LOS PINOS", Color(0.85, 1.0, 0.8), 16)
		_label_at(Vector2(0, 0), "PARQUE", Color(0.85, 1.0, 0.8), 14)
		# marcadores
		for m in g.markers:
			var pos = Vector2(m[0].x, m[0].z)
			var sp = _w2s(pos)
			var kind = m[2]
			if kind == "rival":
				draw_arc(sp, 34.0 * z, 0.0, TAU, 32, Color(1, 0.2, 0.2, 0.9), 3.0)
				draw_circle(sp, 34.0 * z, Color(1, 0.1, 0.1, 0.12))
			elif kind == "mission":
				var d = 11.0
				draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -d), sp + Vector2(d, 0), sp + Vector2(0, d), sp + Vector2(-d, 0)]), Color(1.0, 0.85, 0.1))
				draw_string(font, sp + Vector2(-4, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			elif kind == "contact":
				draw_circle(sp, 7.0, m[1])
				draw_arc(sp, 7.0, 0.0, TAU, 20, Color.BLACK, 1.5)
			elif kind == "shop":
				draw_circle(sp, 12.0, Color(0.05, 0.05, 0.05))
				draw_circle(sp, 10.0, Color(1.0, 0.5, 0.15))
				draw_string(font, sp + Vector2(-4.5, 5.5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.BLACK)
			elif kind == "save":
				draw_circle(sp, 8.0, Color(0.3, 1.0, 0.45))
				draw_arc(sp, 8.0, 0.0, TAU, 16, Color.BLACK, 2.0)
			elif kind == "garage":
				draw_rect(Rect2(sp - Vector2(7, 7), Vector2(14, 14)), Color(1.0, 0.6, 0.1))
				draw_string(font, sp + Vector2(-4, 5), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)
			elif kind == "base" or kind == "house":
				draw_rect(Rect2(sp - Vector2(5, 5), Vector2(10, 10)), m[1])
				draw_rect(Rect2(sp - Vector2(5, 5), Vector2(10, 10)), Color.BLACK, false, 1.5)
		for m in g.markers:
			if m[2] == "shop":
				_label_at(Vector2(m[0].x, m[0].z) + Vector2(0, -18), "ARMERÍA", Color(1.0, 0.7, 0.35), 15)
			elif m[2] == "mission":
				_label_at(Vector2(m[0].x, m[0].z) + Vector2(0, 26), "MISIÓN", Color(1.0, 0.9, 0.3), 14)
			elif m[2] == "contact":
				_label_at(Vector2(m[0].x, m[0].z) + Vector2(0, -14), str(m[3]), m[1], 14)
		# vehículos y helicópteros propios cerca (aparcados / sin conductor)
		for n in get_tree().get_nodes_in_group("tank"):
			if not n.dead:
				var tp = _w2s(Vector2(n.global_position.x, n.global_position.z))
				draw_rect(Rect2(tp - Vector2(7, 7), Vector2(14, 14)), Color(0.95, 0.15, 0.15))
				draw_string(font, tp + Vector2(-4, 5), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		for n in get_tree().get_nodes_in_group("car"):
			if n.get("is_heli") == true and n.get("kind") != "police":
				var hp = _w2s(Vector2(n.global_position.x, n.global_position.z))
				draw_circle(hp, 5.0, Color(1.0, 0.4, 0.1))
		# jugador
		var pp = g.player.global_position
		var ps = _w2s(Vector2(pp.x, pp.z))
		var yaw = g.player.view_yaw()
		var f = Vector2(-sin(yaw), -cos(yaw))
		var perp = Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([ps + f * 16.0, ps - f * 9.0 + perp * 9.0, ps - f * 4.0, ps - f * 9.0 - perp * 9.0]), Color.WHITE)
		draw_polyline(PackedVector2Array([ps + f * 16.0, ps - f * 9.0 + perp * 9.0, ps - f * 4.0, ps - f * 9.0 - perp * 9.0, ps + f * 16.0]), Color.BLACK, 2.0)
		# cabecera y leyenda
		draw_rect(Rect2(0, 0, size.x, 56), Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(24, 40), "MAPA", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.72, 0.1))
		draw_string(font, Vector2(size.x - 260, 40), "$" + str(g.money), HORIZONTAL_ALIGNMENT_RIGHT, 236, 30, Color(0.45, 1.0, 0.45))
		draw_rect(Rect2(0, size.y - 52, size.x, 52), Color(0, 0, 0, 0.7))
		var x = 24.0
		var y = size.y - 44.0
		x += Hints.prompt(self, font, "move", "Mover mapa", Vector2(x, y), 30.0) + 26.0
		var zl = "RT / LT  Zoom" if Hints.pad else "RUEDA  Zoom"
		draw_string(font, Vector2(x, y + 22.0), zl, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 0.9))
		x += font.get_string_size(zl, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 30.0
		if Hints.pad:
			Hints.prompt(self, font, "back", "Cerrar mapa", Vector2(x, y), 30.0)
		else:
			Hints.prompt(self, font, "map", "Cerrar mapa", Vector2(x, y), 30.0)


func _ready():
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	view = MapView.new()
	view.owner_map = self
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open():
	if is_open:
		return
	is_open = true
	visible = true
	var pp = game.player.global_position
	center = Vector2(pp.x, pp.z)
	zoom = 0.6
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close():
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(e):
	if not is_open:
		return
	if e.is_action_pressed("map") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 1.12, 0.25, 3.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom / 1.12, 0.25, 3.0)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		center -= e.relative / zoom


func _process(delta):
	if not is_open:
		return
	var v = Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
	center += v * 420.0 * delta / zoom
	var zi = Input.get_action_strength("veh_accel") if Hints.pad else 0.0
	var zo = Input.get_action_strength("veh_brake") if Hints.pad else 0.0
	zoom = clampf(zoom * (1.0 + (zi - zo) * 1.4 * delta), 0.25, 3.0)
	if not Hints.pad:
		if Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD):
			zoom = clampf(zoom * (1.0 + 1.2 * delta), 0.25, 3.0)
		if Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT):
			zoom = clampf(zoom * (1.0 - 1.2 * delta), 0.25, 3.0)
	center.x = clampf(center.x, -700.0, 700.0)
	center.y = clampf(center.y, -700.0, 700.0)
