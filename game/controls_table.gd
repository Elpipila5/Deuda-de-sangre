extends Control
## Tabla de controles dibujada con glifos. Se usa como panel de ayuda (H / VIEW)
## y como página "Controles" de las opciones (muestra teclado y mando a la vez).

const Hints = preload("res://input_hints.gd")

const DATA = {
	"foot": ["A PIE", [
		["move", "Moverse"],
		["look", "Cámara / apuntar"],
		["sprint", "Correr (mantener)"],
		["jump", "Saltar / abrir paracaídas"],
		["shoot", "Disparar"],
		["aim", "Apuntar"],
		["reload", "Recargar"],
		["wheel", "Rueda de armas (mantener)"],
		["weapon_step", "Cambiar de arma"],
		["weapon_slots", "Armas por orden de compra"],
		["holster", "Guardar arma / manos libres"],
		["interact", "Vehículo · Guardar · Armería"],
		["mug", "Hablar con un contacto · Asaltar a un peatón"],
		["mission_journal", "Diario de encargos"],
		["mission_hud", "Indicaciones (con mando, desde Pausa)"],
		["world_map", "Mapa y destino de la misión"],
		["help", "Mostrar / ocultar ayuda"],
		["pause", "Pausa y opciones"],
	]],
	"car": ["VEHÍCULO", [
		["accel", "Acelerar"],
		["brake", "Frenar / marcha atrás"],
		["steer", "Girar"],
		["handbrake", "Freno de mano"],
		["look", "Mirar alrededor"],
		["world_map", "Mapa y destino de la misión"],
		["radio_toggle", "Encender / apagar radio"],
		["radio_next", "Siguiente estación de radio"],
		["radio_prev", "Estación anterior"],
		["interact", "Bajar del vehículo"],
	]],
	"heli": ["HELICÓPTERO", [
		["move", "Inclinar adelante/atrás · girar"],
		["heli_up", "Subir"],
		["heli_down", "Bajar altura"],
		["fire_heli", "Ametralladora"],
		["rocket_heli", "Cohete guiado"],
		["radio_toggle", "Encender / apagar radio"],
		["radio_next", "Siguiente estación de radio"],
		["radio_prev", "Estación anterior"],
		["interact", "Bajar / saltar con paracaídas"],
	]],
	"menu": ["MENÚS Y DIÁLOGOS", [
		["nav", "Navegar opciones"],
		["confirm", "Aceptar / comprar / equipar"],
		["back", "Volver / cerrar menú"],
		["advance", "Continuar conversación"],
		["skip", "Omitir cinemática"],
	]],
}

var sections = ["foot"]
var mode = "auto"      # "auto" (dispositivo activo), "kb", "pad" o "both" (dos columnas)
var show_bg = true
var row_h = 30.0
var head_h = 34.0
var text_x_single = 150.0
var _last_pad = false


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh()


func _process(_d):
	if is_visible_in_tree() and mode == "auto" and _last_pad != Hints.pad:
		refresh()


func needed_size() -> Vector2:
	var h = 14.0
	for s in sections:
		h += head_h + DATA[s][1].size() * row_h + 8.0
	var w = 820.0 if mode == "both" else 520.0
	return Vector2(w, h)


func refresh():
	_last_pad = Hints.pad
	custom_minimum_size = needed_size()
	queue_redraw()


func row_text(action: String, text: String) -> String:
	if action == "sprint":
		if mode == "both":
			return "Correr (Shift mantener / L3 pulsar)"
		if mode == "pad" or (mode == "auto" and Hints.pad):
			return "Correr (pulsar joystick izquierdo)"
	return text


func _draw():
	var font = ThemeDB.fallback_font
	var need = needed_size()
	if show_bg:
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.04, 0.06, 0.82)
		sb.set_corner_radius_all(10)
		sb.border_width_left = 4
		sb.border_color = Color(1.0, 0.72, 0.1)
		draw_style_box(sb, Rect2(Vector2.ZERO, need))
	var y = 10.0
	if mode == "both":
		draw_string(font, Vector2(430.0, y + 24.0), "TECLADO Y RATÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.72, 0.1))
		draw_string(font, Vector2(640.0, y + 24.0), "MANDO XBOX", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.9, 0.5))
	for s in sections:
		var data = DATA[s]
		draw_string(font, Vector2(14.0, y + 26.0), data[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.72, 0.1))
		draw_line(Vector2(14.0, y + head_h - 2.0), Vector2(need.x - 14.0, y + head_h - 2.0), Color(1, 1, 1, 0.18), 1.0)
		y += head_h
		for row in data[1]:
			var gy = y + (row_h - 24.0) * 0.5
			var text = row_text(row[0], row[1])
			if mode == "both":
				draw_string(font, Vector2(14.0, y + row_h * 0.7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.92))
				Hints.glyph_mode(self, font, row[0], "kb", Vector2(430.0, gy), 24.0)
				Hints.glyph_mode(self, font, row[0], "pad", Vector2(640.0, gy), 24.0)
			else:
				Hints.glyph_mode(self, font, row[0], mode, Vector2(14.0, gy), 24.0)
				draw_string(font, Vector2(text_x_single, y + row_h * 0.7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.92))
			y += row_h
		y += 8.0
