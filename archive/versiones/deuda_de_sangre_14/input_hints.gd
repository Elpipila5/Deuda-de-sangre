extends Node
## Detecta si el jugador usa mando (Xbox) o teclado+ratón y dibuja los glifos de botones
## correspondientes (A/B/X/Y, LB/RB, LT/RT, sticks...) o teclas de PC.
## Se añade como nodo hijo de main (process_mode ALWAYS) y expone funciones estáticas.

static var pad = false

# acción -> [texto teclado/ratón, texto mando Xbox]
const LABELS = {
	"move": ["WASD", "LS"],
	"look": ["RATÓN", "RS"],
	"sprint": ["SHIFT", "L3"],
	"jump": ["ESPACIO", "A"],
	"reload": ["R", "X"],
	"interact": ["F", "Y"],
	"mug": ["E", "RB"],
	"mission_journal": ["J", "R3"],
	"mission_hud": ["I", "MENU"],
	"world_map": ["M", "D-PAD ↑"],
	"shoot": ["CLIC IZQ", "RT"],
	"aim": ["CLIC DER", "LT"],
	"wheel": ["TAB", "LB"],
	"weapon_step": ["RUEDA", "D-PAD ↔"],
	"weapon_slots": ["1–8", "LB"],
	"holster": ["0", "D-PAD ↓"],
	"help": ["H", "VIEW"],
	"radio_next": ["R", "D-PAD →"],
	"radio_prev": ["T", "D-PAD ←"],
	"radio_toggle": ["G", "D-PAD ↓"],
	"pause": ["ESC", "MENU"],
	"parachute": ["ESPACIO", "A"],
	"handbrake": ["ESPACIO", "RB"],
	"heli_up": ["ESPACIO", "RT"],
	"heli_down": ["SHIFT", "LT"],
	"accel": ["W", "RT"],
	"brake": ["S", "LT"],
	"steer": ["A / D", "LS ↔"],
	"confirm": ["ENTER", "A"],
	"back": ["ESC", "B"],
	"advance": ["ESPACIO", "A"],
	"skip": ["ESC", "MENU"],
	"fire_heli": ["CLIC IZQ", "RB"],
	"rocket_heli": ["CLIC DER", "LB"],
	"ammo": ["R", "X"],
	"nav": ["↑ ↓", "D-PAD ↕"],
}

const PAD_IDS = ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "L3", "R3", "MENU", "VIEW", "D-PAD ↔", "D-PAD ↕", "D-PAD →", "D-PAD ←", "D-PAD ↓", "D-PAD ↑", "LS ↔", "B×2"]


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(e):
	if e is InputEventJoypadButton and e.pressed:
		pad = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.55:
		pad = true
	elif e is InputEventKey and e.pressed and not e.echo:
		pad = false
	elif e is InputEventMouseButton and e.pressed:
		pad = false
	elif e is InputEventMouseMotion and e.relative.length() > 4.0:
		pad = false


# ---------------------------------------------------------------- textos
static func lab(action: String) -> String:
	var l = LABELS.get(action, ["?", "?"])
	return l[1] if pad else l[0]


## Reemplaza {accion} por el nombre del botón/tecla activo. Ej: "Pulsa {interact}"
static func fmt(text: String) -> String:
	var out = text
	for k in LABELS.keys():
		var token = "{" + k + "}"
		if out.find(token) >= 0:
			out = out.replace(token, lab(k))
	return out


# ---------------------------------------------------------------- glifos
static func _pad_color(id: String) -> Color:
	match id:
		"A":
			return Color(0.33, 0.75, 0.3)
		"B":
			return Color(0.88, 0.25, 0.25)
		"X":
			return Color(0.25, 0.5, 0.95)
		"Y":
			return Color(0.97, 0.75, 0.12)
	return Color(0.35, 0.37, 0.42)


## Dibuja el glifo de un botón. pos = esquina superior izquierda, h = alto. Devuelve el ancho dibujado.
static func glyph(ci: CanvasItem, font: Font, id: String, pos: Vector2, h: float = 26.0) -> float:
	var fs = int(h * 0.55)
	if PAD_IDS.has(id) and pad:
		if id == "B×2":
			var wb = glyph(ci, font, "B", pos, h)
			ci.draw_string(font, pos + Vector2(wb + 3.0, h * 0.74), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.55), Color(1, 1, 1, 0.9))
			return wb + 3.0 + font.get_string_size("×2", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.55)).x
		if id == "A" or id == "B" or id == "X" or id == "Y":
			var c = pos + Vector2(h * 0.5, h * 0.5)
			ci.draw_circle(c, h * 0.5, Color(0.08, 0.08, 0.1, 0.95))
			ci.draw_circle(c, h * 0.5 - 2.0, _pad_color(id))
			var sz = font.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.62))
			ci.draw_string(font, c + Vector2(-sz.x * 0.5, sz.y * 0.28), id, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.62), Color(0.05, 0.05, 0.05))
			return h
		if id == "LS" or id == "RS" or id == "L3" or id == "R3" or id == "LS ↔":
			var c2 = pos + Vector2(h * 0.5, h * 0.5)
			ci.draw_circle(c2, h * 0.5, Color(0.08, 0.08, 0.1, 0.95))
			ci.draw_circle(c2, h * 0.5 - 2.0, Color(0.32, 0.34, 0.4))
			ci.draw_arc(c2, h * 0.27, 0.0, TAU, 20, Color(1, 1, 1, 0.55), 1.5)
			var t = id.substr(0, 1) if id != "LS ↔" else "L"
			var tsz = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5))
			ci.draw_string(font, c2 + Vector2(-tsz.x * 0.5, tsz.y * 0.28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5), Color.WHITE)
			var w0 = h
			if id == "L3" or id == "R3":
				var s3 = "3"
				ci.draw_string(font, pos + Vector2(h + 1.0, h * 0.78), s3, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.45), Color(1, 1, 1, 0.8))
				w0 = h + 10.0
			elif id == "LS ↔":
				ci.draw_string(font, pos + Vector2(h + 1.0, h * 0.78), "↔", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5), Color(1, 1, 1, 0.8))
				w0 = h + 16.0
			return w0
		if id == "LB" or id == "RB":
			var w = h * 1.55
			var r = Rect2(pos + Vector2(0, h * 0.14), Vector2(w, h * 0.72))
			_pill(ci, r, Color(0.45, 0.47, 0.52), h * 0.3)
			_center_text(ci, font, id, r, fs, Color.WHITE)
			return w
		if id == "LT" or id == "RT":
			var w2 = h * 1.55
			var r2 = Rect2(pos, Vector2(w2, h))
			_pill(ci, r2, Color(0.2, 0.21, 0.25), h * 0.42)
			ci.draw_arc(pos + Vector2(w2 * 0.5, h * 0.55), h * 0.52, PI * 1.05, PI * 1.95, 12, Color(1, 1, 1, 0.3), 1.5)
			_center_text(ci, font, id, r2, fs, Color.WHITE)
			return w2
		if id == "MENU" or id == "VIEW":
			var c3 = pos + Vector2(h * 0.5, h * 0.5)
			ci.draw_circle(c3, h * 0.5, Color(0.08, 0.08, 0.1, 0.95))
			ci.draw_circle(c3, h * 0.5 - 2.0, Color(0.35, 0.37, 0.42))
			if id == "MENU":
				for k in 3:
					ci.draw_line(c3 + Vector2(-h * 0.2, (k - 1) * h * 0.14), c3 + Vector2(h * 0.2, (k - 1) * h * 0.14), Color.WHITE, 1.8)
			else:
				var a = Rect2(c3 + Vector2(-h * 0.2, -h * 0.14), Vector2(h * 0.26, h * 0.22))
				var b = Rect2(c3 + Vector2(-h * 0.06, -h * 0.04), Vector2(h * 0.26, h * 0.22))
				ci.draw_rect(a, Color.WHITE, false, 1.6)
				ci.draw_rect(b, Color.WHITE, false, 1.6)
			return h
		if id.begins_with("D-PAD"):
			var c4 = pos + Vector2(h * 0.5, h * 0.5)
			ci.draw_circle(c4, h * 0.5, Color(0.08, 0.08, 0.1, 0.95))
			var u = h * 0.16
			var horizontal = id.ends_with("↔") or id.ends_with("→") or id.ends_with("←")
			ci.draw_rect(Rect2(c4 + Vector2(-h * 0.36, -u * 0.55), Vector2(h * 0.72, u * 1.1)), Color(0.55, 0.57, 0.62) if horizontal else Color(0.3, 0.32, 0.37))
			ci.draw_rect(Rect2(c4 + Vector2(-u * 0.55, -h * 0.36), Vector2(u * 1.1, h * 0.72)), Color(0.3, 0.32, 0.37) if horizontal else Color(0.55, 0.57, 0.62))
			# La flecha distingue abajo, izquierda y derecha también en la tabla de opciones.
			ci.draw_string(font, pos + Vector2(h + 3.0, h * 0.76), id.substr(id.length() - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			return h + 18.0
	# tecla de teclado / ratón
	var tw = font.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * 0.55
	var kw = maxf(h, tw)
	var kr = Rect2(pos, Vector2(kw, h))
	var cap = StyleBoxFlat.new()
	cap.bg_color = Color(0.93, 0.93, 0.95)
	cap.set_corner_radius_all(int(h * 0.2))
	cap.border_width_bottom = 3
	cap.border_color = Color(0.45, 0.46, 0.5)
	ci.draw_style_box(cap, kr)
	_center_text(ci, font, id, Rect2(pos, Vector2(kw, h - 2.0)), fs, Color(0.08, 0.08, 0.1))
	return kw


static func _pill(ci: CanvasItem, r: Rect2, col: Color, rad: float):
	var sb = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	sb.border_width_bottom = 2
	sb.border_color = Color(0, 0, 0, 0.5)
	ci.draw_style_box(sb, r)


static func _center_text(ci: CanvasItem, font: Font, txt: String, r: Rect2, fs: int, col: Color):
	var sz = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	ci.draw_string(font, Vector2(r.position.x + (r.size.x - sz.x) * 0.5, r.position.y + (r.size.y + sz.y * 0.62) * 0.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Dibuja "glifo + texto". Devuelve el ancho total ocupado.
static func prompt(ci: CanvasItem, font: Font, action: String, text: String, pos: Vector2, h: float = 26.0, col: Color = Color(1, 1, 1, 0.92)) -> float:
	var id = lab(action)
	var gw = glyph(ci, font, id, pos, h)
	var fs = int(h * 0.62)
	var x = pos.x + gw + 8.0
	# sombra para legibilidad
	ci.draw_string(font, Vector2(x + 1.5, pos.y + h * 0.74 + 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85))
	ci.draw_string(font, Vector2(x, pos.y + h * 0.74), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return gw + 8.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## Glifo forzando el dispositivo: mode = "kb", "pad" o "auto". Devuelve el ancho.
static func glyph_mode(ci: CanvasItem, font: Font, action: String, mode: String, pos: Vector2, h: float = 26.0) -> float:
	var saved = pad
	if mode == "kb":
		pad = false
	elif mode == "pad":
		pad = true
	var w = glyph(ci, font, lab(action), pos, h)
	pad = saved
	return w


static func prompt_width(font: Font, action: String, text: String, h: float = 26.0) -> float:
	var id = lab(action)
	var fs = int(h * 0.55)
	var gw = h
	if pad:
		if id.begins_with("D-PAD"):
			gw = h + 18.0
		elif id == "LB" or id == "RB" or id == "LT" or id == "RT":
			gw = h * 1.55
		elif id == "L3" or id == "R3":
			gw = h + 10.0
		elif id == "LS ↔":
			gw = h + 16.0
		elif id == "B×2":
			gw = h + 3.0 + font.get_string_size("×2", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	else:
		gw = maxf(h, font.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * 0.55)
	return gw + 8.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.62)).x
