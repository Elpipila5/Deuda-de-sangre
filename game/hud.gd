extends CanvasLayer
## HUD: minimapa, vida, chaleco, dinero, estrellas de búsqueda, arma y mensajes.
## Los botones mostrados cambian solos entre teclado/ratón y mando de Xbox.

const Hints = preload("res://input_hints.gd")
const ControlsTable = preload("res://controls_table.gd")
const RocketSight = preload("res://rocket_sight.gd")

var game
var root
var lbl_money
var lbl_weapon
var lbl_ammo
var lbl_msg
var toasts
var prompt_box
var strip
var wheel
var help_panel
var lbl_wasted
var lbl_cross
var lbl_hit
var bar_hp
var bar_ar
var lbl_hp_value
var lbl_ar_value
var lbl_reserve
var flash
var stars
var minimap
var scope
var rocket_scope
var lbl_time
var dash
var lbl_lock
var radio_button
var msg_t = 0.0
var help_t = 15.0


class VitalIcons extends Control:
	func _draw():
		var panel = StyleBoxFlat.new()
		panel.bg_color = Color(0.035,0.055,0.075,0.82)
		panel.set_corner_radius_all(9)
		draw_style_box(panel,Rect2(0,0,346,72))
		draw_rect(Rect2(12,46,22,7),Color("ed7c7b"))
		draw_rect(Rect2(19.5,38.5,7,22),Color("ed7c7b"))
		draw_colored_polygon(PackedVector2Array([Vector2(12,12),Vector2(23,8),Vector2(34,12),Vector2(32,26),Vector2(23,32),Vector2(14,26)]),Color("76afe6"))

class Minimap extends Control:
	var game

	func _process(_delta):
		if is_visible_in_tree(): queue_redraw()

	func _draw():
		if game==null or game.player==null or game.navigation==null: return
		var area:=Rect2(Vector2.ZERO,size-Vector2(0,39))
		game.navigation.draw_area(self,area,game.player.global_position,0.9,game.player.view_yaw())
		draw_rect(area,Color("91a0aa"),false,2)
		draw_rect(Rect2(0,area.size.y,size.x,39),Color("0e1721ed"))
		var dest:Dictionary=game.navigation.destination()
		var text:String=Hints.fmt("[{world_map}] Abrir mapa")
		if not dest.is_empty(): text="◆ %d m  ·  "%int(game.player.global_position.distance_to(dest.pos))+Hints.fmt("[{world_map}] Mapa")
		draw_string(ThemeDB.fallback_font,Vector2(10,area.size.y+26),text,HORIZONTAL_ALIGNMENT_LEFT,size.x-20,17,Color("e4c587"))


class Dash extends Control:
	const Hints = preload("res://input_hints.gd")
	var kmh = 0.0
	var max_kmh = 120.0
	var hp = 100.0
	var alt = 0.0
	var heli = false
	var tps = false
	var sb
	var cap

	func _process(_d):
		if is_visible_in_tree():
			queue_redraw()

	func _text(font, txt: String, pos: Vector2, fsize: int, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT):
		draw_string(font, pos, txt, align, width, fsize, col)

	func _draw():
		var font = ThemeDB.fallback_font
		if sb == null:
			sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.04, 0.05, 0.07, 0.84)
			sb.set_corner_radius_all(14)
			sb.border_width_top = 3
			sb.border_color = Color(1.0, 0.72, 0.1)
			cap = StyleBoxFlat.new()
			cap.bg_color = Color(1, 1, 1, 0.16)
			cap.set_corner_radius_all(5)
			cap.border_width_bottom = 2
			cap.border_color = Color(1, 1, 1, 0.45)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		# velocímetro
		var c = Vector2(105, 86)
		var a0 = PI * 0.75
		var a1 = PI * 2.25
		var ratio = clampf(kmh / max_kmh, 0.0, 1.0)
		draw_arc(c, 62.0, a0, a1, 48, Color(1, 1, 1, 0.14), 10.0)
		var col = Color(0.95, 0.95, 0.95).lerp(Color(1.0, 0.65, 0.1), clampf(ratio * 2.0, 0.0, 1.0)).lerp(Color(1.0, 0.15, 0.1), clampf(ratio * 2.0 - 1.0, 0.0, 1.0))
		if ratio > 0.01:
			draw_arc(c, 62.0, a0, a0 + (a1 - a0) * ratio, 48, col, 10.0)
		_text(font, str(int(kmh)), Vector2(c.x - 60, c.y + 14), 46, Color.WHITE, 120.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(font, "KM/H", Vector2(c.x - 60, c.y + 36), 15, Color(1, 1, 1, 0.6), 120.0, HORIZONTAL_ALIGNMENT_CENTER)
		# datos
		var x = 215.0
		var title = "HELICÓPTERO" if heli else "VEHÍCULO"
		_text(font, title, Vector2(x, 34), 20, Color(1.0, 0.72, 0.1))
		_text(font, "Integridad", Vector2(x, 62), 14, Color(1, 1, 1, 0.65))
		var bw = 300.0
		draw_rect(Rect2(Vector2(x, 70), Vector2(bw, 12)), Color(0, 0, 0, 0.55))
		var hc = Color(0.3, 0.85, 0.35).lerp(Color(0.95, 0.15, 0.1), 1.0 - clampf(hp / 100.0, 0.0, 1.0))
		draw_rect(Rect2(Vector2(x, 70), Vector2(bw * clampf(hp / 100.0, 0.0, 1.0), 12)), hc)
		_text(font, "%d%%" % int(hp), Vector2(x + bw + 10, 82), 16, Color(1, 1, 1, 0.85))
		if heli:
			_text(font, "Altura", Vector2(x, 112), 14, Color(1, 1, 1, 0.65))
			_text(font, "%d m" % int(alt), Vector2(x + 60, 114), 26, Color.WHITE)
		else:
			_text(font, "Cámara", Vector2(x, 112), 14, Color(1, 1, 1, 0.65))
			_text(font, "3ª persona" if tps else "1ª persona", Vector2(x + 60, 112), 18, Color.WHITE)
		# atajos (botones de mando o teclas, según el dispositivo activo)
		var hints = [["interact", "Bajar"], ["handbrake", "Freno de mano"], ["radio_next", "Emisora"]]
		if heli:
			hints = [["interact", "Bajar"], ["heli_up", "Subir"], ["heli_down", "Bajar"], ["fire_heli", "Fuego"], ["rocket_heli", "Cohete"], ["radio_next", "Emisora"]]
		var hx = 16.0
		for hnt in hints:
			hx += Hints.prompt(self, font, hnt[0], hnt[1], Vector2(hx, size.y - 38.0), 22.0, Color(1, 1, 1, 0.85)) + 14.0


class PromptBox extends Control:
	const Hints = preload("res://input_hints.gd")
	var action = ""
	var text = ""

	func _process(_d):
		if is_visible_in_tree():
			queue_redraw()

	func _draw():
		if text == "":
			return
		var font = ThemeDB.fallback_font
		var w = Hints.prompt_width(font, action, text, 32.0)
		var pill = StyleBoxFlat.new()
		pill.bg_color = Color(0.04, 0.05, 0.08, 0.72)
		pill.set_corner_radius_all(22)
		pill.border_color = Color(1, 1, 1, 0.18)
		pill.set_border_width_all(1)
		draw_style_box(pill, Rect2((size.x - w) * 0.5 - 20.0, -6.0, w + 40.0, 46.0))
		Hints.prompt(self, font, action, text, Vector2((size.x - w) * 0.5, 2.0), 32.0, Color.WHITE)


class Toasts extends Control:
	## Notificaciones apiladas: icono y color según el tipo, entrada deslizante, barra de tiempo y desvanecido.
	const MAXN = 4
	const KINDS = {
		"money": [Color(0.40, 0.95, 0.45), "$"],
		"pickup": [Color(0.35, 0.75, 1.0), "+"],
		"success": [Color(0.40, 0.95, 0.55), "ok"],
		"danger": [Color(1.0, 0.32, 0.28), "!"],
		"warn": [Color(1.0, 0.75, 0.2), "!"],
		"radio": [Color(0.75, 0.55, 1.0), "~"],
		"info": [Color(0.85, 0.9, 1.0), "i"],
	}
	var items = []

	func push(text: String, dur := 3.0):
		for it in items:
			if it["text"] == text:
				it["t"] = minf(it["t"], 0.3)
				it["dur"] = maxf(dur, 1.2)
				it["pulse"] = 1.0
				return
		items.append({"text": text, "dur": maxf(dur, 1.2), "t": 0.0, "kind": _kind(text), "pulse": 0.0})
		while items.size() > MAXN:
			items.pop_front()

	func _kind(text: String) -> String:
		var l = text.to_lower()
		if l.begins_with("+$") or l.contains("asaltaste") or l.contains("+$"):
			return "money"
		if l.begins_with("+"):
			return "pickup"
		if l.begins_with("radio"):
			return "radio"
		for k in ["policía", "tanque", "rival", "ejército", "destruido", "médicos", "mataste", "te busca", "te vieron", "wasted", "cayó"]:
			if l.contains(k):
				return "danger"
		for k in ["no tienes", "cerrado", "termina o abandona", "desactivada", "siguen protegidos", "ya no trae", "no puedes", "falta"]:
			if l.contains(k):
				return "warn"
		for k in ["guardada", "cargada", "recuperad", "recogid", "completad", "eliminado", "despistaste", "bienvenido", "abierto"]:
			if l.contains(k):
				return "success"
		return "info"

	func _process(delta):
		if items.is_empty():
			return
		for it in items:
			it["t"] += delta
			it["pulse"] = maxf(0.0, it["pulse"] - delta * 3.0)
		items = items.filter(func(i): return i["t"] < i["dur"] + 0.35)
		queue_redraw()

	func _draw():
		var font = ThemeDB.fallback_font
		var y = 0.0
		for it in items:
			var info = KINDS[it["kind"]]
			var col: Color = info[0]
			var fs = 22
			var tw = font.get_string_size(it["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var w = clampf(tw + 92.0, 260.0, size.x - 40.0)
			var h = 46.0
			var t = it["t"]
			var d = it["dur"]
			var a_in = clampf(t / 0.22, 0.0, 1.0)
			a_in = 1.0 - pow(1.0 - a_in, 3.0)
			var a_out = clampf((d + 0.35 - t) / 0.35, 0.0, 1.0)
			var alpha = a_in * a_out
			var x = (size.x - w) * 0.5
			var yy = y - (1.0 - a_in) * 26.0
			var pulse = it["pulse"]
			# sombra y panel
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0.35 * alpha)
			sb.set_corner_radius_all(10)
			draw_style_box(sb, Rect2(x + 2, yy + 4, w, h))
			var pn = StyleBoxFlat.new()
			pn.bg_color = Color(0.05, 0.06, 0.09, 0.86 * alpha).lerp(Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.9 * alpha), pulse * 0.6)
			pn.set_corner_radius_all(10)
			pn.border_color = Color(col.r, col.g, col.b, 0.55 * alpha)
			pn.set_border_width_all(1)
			draw_style_box(pn, Rect2(x, yy, w, h))
			# barra de acento
			var ab = StyleBoxFlat.new()
			ab.bg_color = Color(col.r, col.g, col.b, alpha)
			ab.corner_radius_top_left = 10
			ab.corner_radius_bottom_left = 10
			draw_style_box(ab, Rect2(x, yy, 6, h))
			# icono
			var ic = Vector2(x + 34, yy + h * 0.5)
			draw_circle(ic, 15.0, Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, alpha))
			draw_arc(ic, 15.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha), 2.0, true)
			var glyph: String = info[1]
			if glyph == "ok":
				draw_polyline(PackedVector2Array([ic + Vector2(-6, 1), ic + Vector2(-2, 5), ic + Vector2(7, -5)]), Color(col.r, col.g, col.b, alpha), 3.0, true)
			else:
				var gs = 22
				var gw = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x
				draw_string(font, ic + Vector2(-gw * 0.5, 8), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color(col.r, col.g, col.b, alpha))
			# texto (con sombra)
			var tp = Vector2(x + 60, yy + h * 0.5 + 8)
			draw_string(font, tp + Vector2(1.5, 1.5), it["text"], HORIZONTAL_ALIGNMENT_LEFT, w - 72.0, fs, Color(0, 0, 0, 0.7 * alpha))
			draw_string(font, tp, it["text"], HORIZONTAL_ALIGNMENT_LEFT, w - 72.0, fs, Color(1, 1, 1, alpha))
			# barra de tiempo
			var k = clampf(1.0 - t / d, 0.0, 1.0)
			draw_rect(Rect2(x + 10, yy + h - 4, (w - 20) * k, 2), Color(col.r, col.g, col.b, 0.7 * alpha))
			y += h + 8.0


class Strip extends Control:
	const Hints = preload("res://input_hints.gd")
	var items = []

	func _process(_d):
		if is_visible_in_tree():
			queue_redraw()

	func _draw():
		var font = ThemeDB.fallback_font
		var x = 0.0
		for it in items:
			x += Hints.prompt(self, font, it[0], it[1], Vector2(x, 2.0), 24.0, Color(1, 1, 1, 0.78)) + 18.0


class Wheel extends Control:
	const Hints = preload("res://input_hints.gd")
	var player
	var game

	func _process(_d):
		visible = player != null and player.wheel_open
		if is_visible_in_tree():
			queue_redraw()

	func _draw():
		if player == null:
			return
		var font = ThemeDB.fallback_font
		var c = size / 2.0
		var n = player.weapon_order.size() + 1
		var step = TAU / n
		draw_circle(c, 226.0, Color(0, 0, 0, 0.45))
		for i in n:
			var weapon_id = player.weapon_in_slot(i)
			var a = -PI / 2.0 + i * step
			var a0 = a - step / 2.0 + 0.035
			var a1 = a + step / 2.0 - 0.035
			var pts = PackedVector2Array()
			for k in 11:
				var t = lerpf(a0, a1, k / 10.0)
				pts.append(c + Vector2(cos(t), sin(t)) * 205.0)
			for k in 11:
				var t2 = lerpf(a1, a0, k / 10.0)
				pts.append(c + Vector2(cos(t2), sin(t2)) * 96.0)
			var sel = (weapon_id == player.wheel_sel)
			var col = Color(0.1, 0.11, 0.14, 0.88)
			if sel:
				col = Color(1.0, 0.72, 0.1, 0.95)
			elif (weapon_id == player.cur and player.weapon_equipped) or (weapon_id < 0 and not player.weapon_equipped):
				col = Color(0.22, 0.28, 0.36, 0.92)
			draw_colored_polygon(pts, col)
			var mid = c + Vector2(cos(a), sin(a)) * 150.0
			var nm = "Manos libres" if weapon_id < 0 else str(player.WEAPONS[weapon_id]["name"])
			var tcol = Color(1, 1, 1, 0.95)
			if sel:
				tcol = Color(0.05, 0.05, 0.05)
			var fs = 12 if n >= 11 else (14 if n >= 8 else 16)
			var lines = nm.split(" ")
			if nm == "Lanzacohetes": lines = PackedStringArray(["Lanza", "cohetes"])
			for line in lines.size():
				var tsz = font.get_string_size(lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				var y = 4.0 + (line - (lines.size() - 1) * 0.5) * 18.0
				draw_string(font, mid + Vector2(-tsz.x * 0.5, y), lines[line], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tcol)
			var sub = str(i)
			var ssz = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			draw_string(font, mid + Vector2(-ssz.x * 0.5, 30.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tcol)
		# centro: arma seleccionada
		var selected = player.wheel_sel
		var title = "Manos libres" if selected < 0 else str(player.WEAPONS[selected]["name"])
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, c + Vector2(-tw * 0.5, -6.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		var info = "Guardar el arma" if selected < 0 else "%d / %d" % [player.mag[selected], player.res[selected]]
		var iw = font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, c + Vector2(-iw * 0.5, 20.0), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.5))
		var hint = "Suelta " + Hints.lab("wheel") + " para elegir"
		var hw = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, c + Vector2(-hw * 0.5, 250.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))


class Stars extends Control:
	var level = 0

	func _process(_d):
		if is_visible_in_tree():
			queue_redraw()

	func _draw():
		for i in 5:
			var c = Vector2(20 + i * 38, 20)
			var pts = PackedVector2Array()
			for k in 10:
				var r = 16.0 if k % 2 == 0 else 7.0
				var a = -PI / 2.0 + k * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			var col = Color(0.3, 0.3, 0.3, 0.7)
			if i < level:
				col = Color(1.0, 0.85, 0.1)
			draw_colored_polygon(pts, col)


class Scope extends Control:
	func _process(_d):
		if is_visible_in_tree():
			queue_redraw()

	func _draw():
		var c = size / 2.0
		var r = minf(size.x, size.y) * 0.42
		var big = size.length()
		draw_arc(c, r + big, 0.0, TAU, 160, Color.BLACK, big * 2.0)
		draw_arc(c, r, 0.0, TAU, 128, Color(0, 0, 0, 0.9), 3.0)
		draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.85), 1.5)
		draw_line(c + Vector2(0, -r), c + Vector2(0, r), Color(0, 0, 0, 0.85), 1.5)
		draw_circle(c, 2.0, Color(1, 0.1, 0.1))


func _label(text: String, fsize: int, color := Color.WHITE) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func _place(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float):
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox + w
	c.offset_bottom = oy + h


func _bar(color: Color) -> ProgressBar:
	var b = ProgressBar.new()
	b.show_percentage = false
	b.max_value = 100.0
	var fill = StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(5)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(5)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(b)
	return b


func _ready():
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash = ColorRect.new()
	flash.color = Color(1, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope = Scope.new()
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scope)
	scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope.visible = false
	rocket_scope=RocketSight.new()
	rocket_scope.player=game.player
	rocket_scope.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(rocket_scope)
	rocket_scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rocket_scope.hide()
	minimap = Minimap.new()
	minimap.game = game
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(minimap)
	_place(minimap, 0, 0, 16, 16, 226, 265)
	lbl_money = _label("$0", 34, Color(0.45, 1.0, 0.45))
	lbl_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_money, 1, 0, -340, 14, 324, 46)
	lbl_time = _label("", 22, Color(1, 1, 1, 0.85))
	lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_time, 1, 0, -340, 100, 324, 30)
	stars = Stars.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stars)
	_place(stars, 1, 0, -216, 64, 200, 40)
	var icons = VitalIcons.new()
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(icons)
	_place(icons,0,1,12,-84,346,72)
	bar_hp = _bar(Color(0.85, 0.15, 0.15))
	_place(bar_hp, 0, 1, 54, -44, 225, 20)
	bar_ar = _bar(Color(0.25, 0.5, 1.0))
	_place(bar_ar, 0, 1, 54, -72, 225, 16)
	lbl_hp_value = _label("100",18,Color("efc2ba"))
	_place(lbl_hp_value,0,1,290,-47,58,25)
	lbl_ar_value = _label("0",17,Color("abccee"))
	_place(lbl_ar_value,0,1,290,-75,58,25)
	lbl_weapon = _label("", 26)
	lbl_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_weapon, 1, 1, -360, -110, 344, 36)
	lbl_ammo = _label("", 40, Color(1.0, 0.9, 0.5))
	lbl_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_ammo, 1, 1, -360, -76, 344, 48)
	lbl_reserve = _label("",16,Color("c1c9d3"))
	lbl_reserve.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_reserve,1,1,-360,-27,344,22)
	lbl_cross = _label("+", 30)
	lbl_cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_cross, 0.5, 0.5, -20, -26, 40, 44)
	lbl_hit = _label("X", 24, Color(1, 0.2, 0.2))
	lbl_hit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_hit, 0.5, 0.5, -20, -50, 40, 40)
	prompt_box = PromptBox.new()
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_box)
	_place(prompt_box, 0.5, 0.5, -320, 96, 640, 40)
	lbl_lock = _label("", 24, Color(1.0, 0.3, 0.2))
	lbl_lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_lock, 0.5, 0.5, -200, 40, 400, 34)
	dash = Dash.new()
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dash)
	_place(dash, 0.5, 1, -400, -200, 800, 180)
	dash.visible = false
	radio_button = Button.new()
	radio_button.focus_mode = Control.FOCUS_NONE
	radio_button.add_theme_font_size_override("font_size", 20)
	radio_button.tooltip_text = "Encender o apagar la radio del vehículo actual"
	radio_button.pressed.connect(game.toggle_radio)
	for state in ["normal", "hover", "pressed"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.05, 0.07, 0.90) if state == "normal" else Color(0.16, 0.18, 0.22, 0.96)
		style.set_corner_radius_all(8)
		style.set_border_width_all(1)
		style.border_color = Color(1.0, 0.72, 0.1, 0.65)
		radio_button.add_theme_stylebox_override(state, style)
	root.add_child(radio_button)
	_place(radio_button, 1, 1, -376, -260, 360, 44)
	radio_button.visible = false
	game.menu._bind_hover_sounds(radio_button)
	lbl_msg = _label("", 26, Color(1.0, 0.9, 0.3))
	lbl_msg.visible = false
	toasts = Toasts.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)
	_place(toasts, 0.5, 0, -400, 22, 800, 230)
	help_panel = ControlsTable.new()
	help_panel.row_h = 26.0
	root.add_child(help_panel)
	_place(help_panel, 0, 0, 260, 148, 520, 480)
	strip = Strip.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)
	_place(strip, 0, 1, 16, -108, 620, 30)
	wheel = Wheel.new()
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.player = game.player
	wheel.game = game
	root.add_child(wheel)
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel.visible = false
	lbl_wasted = _label("WASTED", 96, Color(0.85, 0.1, 0.1))
	lbl_wasted.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_wasted, 0.5, 0.5, -400, -90, 800, 130)
	lbl_wasted.visible = false


func show_msg(text: String, dur := 3.0):
	toasts.push(text, dur)


func _process(delta):
	var p = game.player
	if not is_instance_valid(p) or not visible:
		return
	p.refresh_interaction_targets()
	if Input.is_action_just_pressed("help"):
		help_t = 0.0 if help_panel.visible else 20.0
	help_t -= delta
	lbl_money.text = "$" + str(game.money)
	stars.level = game.wanted()
	bar_hp.value = p.health
	bar_ar.value = p.armor
	lbl_hp_value.text = str(int(ceil(p.health)))
	lbl_ar_value.text = str(int(ceil(p.armor)))
	bar_ar.visible = p.armor > 0.0
	flash.color.a = p.damage_flash * 0.35
	lbl_wasted.visible = game.dead_screen
	lbl_hit.visible = p.hit_t > 0.0
	if p.lock_state == 2:
		lbl_lock.text = "[ OBJETIVO BLOQUEADO ]"
	elif p.lock_state == 1:
		lbl_lock.text = "Apuntando..."
	else:
		lbl_lock.text = ""
	var zoom_scope = p.weapon_equipped and p.aiming and p.in_car == null and not p.third_person and p.WEAPONS[p.cur].get("zoom", false)
	var rocket_view=zoom_scope and p.WEAPONS[p.cur].get("rocket",false)
	scope.visible = zoom_scope and not rocket_view
	var tank_sight = p.in_car != null and p.in_car.get("lock_aim") == true
	rocket_scope.visible = rocket_view or tank_sight
	var hh = int(game.hour)
	lbl_time.text = "%02d:%02d  ·  %s" % [hh, int((game.hour - hh) * 60.0), game.weather_name()]
	var driving = p.in_car != null
	var heli = driving and p.in_car.get("is_heli") == true
	lbl_weapon.visible = not driving
	lbl_ammo.visible = not driving and p.weapon_equipped
	lbl_reserve.visible = lbl_ammo.visible
	if lbl_reserve.visible: lbl_reserve.text = "RESERVA %d / %d" % [p.res[p.cur],p.ammo_capacity(p.cur)]
	lbl_cross.visible = ((not driving and p.weapon_equipped) or heli) and not zoom_scope
	if not driving and p.weapon_equipped:
		var w = p.WEAPONS[p.cur]
		lbl_weapon.text = "%d. %s" % [p.weapon_slot(p.cur), w["name"]]
		if p.reload_t > 0.0:
			lbl_ammo.text = "RECARGANDO..."
		else:
			lbl_ammo.text = "%d / %d" % [p.mag[p.cur], p.res[p.cur]]
	elif not driving:
		lbl_weapon.text = "Cuchillo guardado" if game.historia!=null and game.historia.knife_issued and game.historia.controls_weapons() else "Manos libres"
		lbl_ammo.text = ""
	dash.visible = driving
	radio_button.visible = driving and not p.dead
	if driving:
		var enabled = game.radio_on and game.Settings.data["radio"]
		radio_button.text = Hints.lab("radio_toggle") + " · RADIO: " + ("ENCENDIDA" if enabled else "APAGADA")
		radio_button.disabled = p.cutscene or (game.misiones != null and game.misiones.blocks_player_input())
	var pa = ""
	var pt = ""
	if driving:
		dash.kmh = absf(p.in_car.speed) * 3.6
		dash.max_kmh = 175.0 if heli else maxf(60.0, p.in_car.max_speed * 3.6)
		dash.hp = clampf(p.in_car.health / p.in_car.max_health * 100.0, 0.0, 100.0)
		dash.alt = p.in_car.global_position.y
		dash.heli = heli
		dash.tps = p.third_person
	elif p.interact_kind == "save":
		pa = "interact"
		pt = "Guardar partida (checkpoint)"
	elif p.interact_kind == "shop":
		pa = "interact"
		pt = "Armería: armas, chalecos y munición"
	elif p.interact_kind == "vending":
		pa = "interact"
		pt = "Recuperar +50 vida · Gratis" if game.vending.price(p.near_vending)==0 else "Comprar bebida · +50 vida · $15"
	elif p.interact_kind == "car" and is_instance_valid(p.near_car) and not p.near_car.is_queued_for_deletion():
		pa = "interact"
		if p.near_car.get("is_heli") == true:
			pt = "Subir al helicóptero"
		elif p.near_car.ai:
			pt = "Robar coche"
		else:
			pt = "Subir al coche"
	prompt_box.action = pa
	prompt_box.text = pt
	# ayuda según el contexto (a pie / coche / helicóptero)
	help_panel.visible = help_t > 0.0
	if help_panel.visible:
		var secs = ["foot"]
		if driving:
			secs = ["heli"] if heli else ["car"]
		if help_panel.sections != secs:
			help_panel.sections = secs
			help_panel.refresh()
	# tira de atajos permanente (a pie)
	strip.visible = not driving
	if strip.visible:
		strip.items = [["world_map", "Mapa"], ["mission_journal", "Misión"], ["help", "Ayuda"]] if game.historia!=null and game.historia.is_active() else [["wheel", "Armas"], ["world_map", "Mapa"], ["help", "Ayuda"]]
