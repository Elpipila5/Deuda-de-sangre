extends CanvasLayer
## HUD: minimapa, vida, chaleco, dinero, estrellas de búsqueda, arma y mensajes.
## Los botones mostrados cambian solos entre teclado/ratón y mando de Xbox.

const Hints = preload("res://input_hints.gd")
const ControlsTable = preload("res://controls_table.gd")

var game
var root
var lbl_money
var lbl_weapon
var lbl_ammo
var lbl_msg
var prompt_box
var strip
var wheel
var help_panel
var lbl_wasted
var lbl_cross
var lbl_hit
var bar_hp
var bar_ar
var flash
var stars
var minimap
var scope
var lbl_time
var dash
var lbl_lock
var msg_t = 0.0
var help_t = 15.0


class Minimap extends Control:
	var game

	func _process(_d):
		queue_redraw()

	func _draw():
		if game == null or game.player == null:
			return
		var c = size / 2.0
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.12, 0.14))
		var pp = game.player.global_position
		var s = 0.9
		draw_set_transform(c, game.player.view_yaw(), Vector2(s, s))
		for i in game.N:
			for j in game.N:
				var bc = game.block_center(i, j)
				var col = Color(0.55, 0.55, 0.55)
				if i == game.PARK.x and j == game.PARK.y:
					col = Color(0.3, 0.62, 0.28)
				var o = Vector2(bc.x - pp.x - game.BLOCK / 2.0, bc.z - pp.z - game.BLOCK / 2.0)
				draw_rect(Rect2(o, Vector2(game.BLOCK, game.BLOCK)), col)
		for m in game.markers:
			var dm = m[0] - pp
			var v = Vector2(dm.x, dm.z)
			var kind = m[2]
			if kind == "rival":
				draw_arc(v, 34.0, 0.0, TAU, 24, Color(1, 0.15, 0.15, 0.9), 3.0)
				continue
			if kind == "cover":
				if v.length() < 100.0:
					draw_rect(Rect2(v - Vector2(3, 3), Vector2(6, 6)), m[1])
				continue
			if v.length() > 100.0:
				v = v.normalized() * 100.0
			draw_circle(v, 5.0, m[1])
		for n in get_tree().get_nodes_in_group("rival"):
			var dr = n.global_position - pp
			draw_circle(Vector2(dr.x, dr.z), 3.0, Color(0.9, 0.1, 0.1))
		for n in get_tree().get_nodes_in_group("ally"):
			var da = n.global_position - pp
			draw_circle(Vector2(da.x, da.z), 3.0, Color(0.2, 0.9, 0.4))
		for n in get_tree().get_nodes_in_group("car"):
			var d = n.global_position - pp
			var cc = Color(1.0, 0.85, 0.1)
			if n.get("is_heli") == true:
				cc = Color(1.0, 0.4, 0.1)
			if n.get("is_tank") == true:
				cc = Color(0.95, 0.15, 0.15)
			if n.dead:
				cc = Color(0.3, 0.3, 0.3)
			var sz = 7.0 if n.get("is_tank") == true else 5.0
			draw_rect(Rect2(Vector2(d.x, d.z) - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), cc)
		for n in get_tree().get_nodes_in_group("cop"):
			var d = n.global_position - pp
			draw_circle(Vector2(d.x, d.z), 3.5, Color(0.2, 0.4, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(-6, 6)]), Color.WHITE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.8), false, 3.0)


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
		var hints = [["interact", "Bajar"], ["handbrake", "Freno de mano"], ["map", "Mapa"]]
		if heli:
			hints = [["interact", "Bajar"], ["heli_up", "Subir"], ["heli_down", "Bajar"], ["fire_heli", "Fuego"], ["rocket_heli", "Cohete"], ["map", "Mapa"]]
		var hx = 16.0
		for hnt in hints:
			hx += Hints.prompt(self, font, hnt[0], hnt[1], Vector2(hx, size.y - 38.0), 22.0, Color(1, 1, 1, 0.85)) + 14.0


class PromptBox extends Control:
	const Hints = preload("res://input_hints.gd")
	var action = ""
	var text = ""

	func _process(_d):
		queue_redraw()

	func _draw():
		if text == "":
			return
		var font = ThemeDB.fallback_font
		var w = Hints.prompt_width(font, action, text, 32.0)
		Hints.prompt(self, font, action, text, Vector2((size.x - w) * 0.5, 2.0), 32.0, Color.WHITE)


class Strip extends Control:
	const Hints = preload("res://input_hints.gd")
	var items = []

	func _process(_d):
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
		if visible:
			queue_redraw()

	func _draw():
		if player == null:
			return
		var font = ThemeDB.fallback_font
		var c = size / 2.0
		var n = player.WEAPONS.size()
		var step = TAU / n
		draw_circle(c, 226.0, Color(0, 0, 0, 0.45))
		for i in n:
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
			var own = player.owned[i]
			var sel = (i == player.wheel_sel)
			var col = Color(0.1, 0.11, 0.14, 0.88)
			if sel:
				col = Color(1.0, 0.72, 0.1, 0.95) if own else Color(0.6, 0.18, 0.18, 0.95)
			elif i == player.cur:
				col = Color(0.22, 0.28, 0.36, 0.92)
			draw_colored_polygon(pts, col)
			var mid = c + Vector2(cos(a), sin(a)) * 150.0
			var nm = str(player.WEAPONS[i]["name"])
			var tcol = Color(1, 1, 1, 0.95) if own else Color(1, 1, 1, 0.35)
			if sel and own:
				tcol = Color(0.05, 0.05, 0.05)
			var tsz = font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			draw_string(font, mid + Vector2(-tsz.x * 0.5, 4.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tcol)
			var sub = "%d" % (i + 1)
			if not own and game != null and game.shop_ui != null:
				sub = "$%d" % int(game.shop_ui.CATALOG[i]["price"])
			var ssz = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			draw_string(font, mid + Vector2(-ssz.x * 0.5, 22.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.4, 0.9) if not own else tcol)
		# centro: arma seleccionada
		var w = player.WEAPONS[player.wheel_sel]
		var title = str(w["name"])
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, c + Vector2(-tw * 0.5, -6.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		var info = "Sin comprar" if not player.owned[player.wheel_sel] else "%d / %d" % [player.mag[player.wheel_sel], player.res[player.wheel_sel]]
		var iw = font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, c + Vector2(-iw * 0.5, 20.0), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.5))
		var hint = "Suelta " + Hints.lab("wheel") + " para elegir"
		var hw = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, c + Vector2(-hw * 0.5, 250.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))


class Stars extends Control:
	var level = 0

	func _process(_d):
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
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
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
	minimap = Minimap.new()
	minimap.game = game
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(minimap)
	_place(minimap, 0, 0, 16, 16, 190, 190)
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
	bar_hp = _bar(Color(0.85, 0.15, 0.15))
	_place(bar_hp, 0, 1, 16, -44, 280, 22)
	bar_ar = _bar(Color(0.25, 0.5, 1.0))
	_place(bar_ar, 0, 1, 16, -72, 280, 16)
	lbl_weapon = _label("", 26)
	lbl_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_weapon, 1, 1, -360, -110, 344, 36)
	lbl_ammo = _label("", 40, Color(1.0, 0.9, 0.5))
	lbl_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(lbl_ammo, 1, 1, -360, -72, 344, 56)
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
	lbl_msg = _label("", 26, Color(1.0, 0.9, 0.3))
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_msg, 0.5, 0, -400, 24, 800, 40)
	help_panel = ControlsTable.new()
	root.add_child(help_panel)
	_place(help_panel, 0, 0, 16, 220, 520, 480)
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
	lbl_msg.text = text
	msg_t = dur


func _process(delta):
	var p = game.player
	if p == null or not visible:
		return
	if Input.is_action_just_pressed("help"):
		help_t = 0.0 if help_panel.visible else 20.0
	help_t -= delta
	msg_t -= delta
	lbl_msg.visible = msg_t > 0.0
	lbl_money.text = "$" + str(game.money)
	stars.level = game.wanted()
	bar_hp.value = p.health
	bar_ar.value = p.armor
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
	var zoom_scope = p.aiming and p.in_car == null and not p.third_person and p.WEAPONS[p.cur].get("zoom", false)
	scope.visible = zoom_scope
	var hh = int(game.hour)
	lbl_time.text = "%02d:%02d  ·  %s" % [hh, int((game.hour - hh) * 60.0), game.weather_name()]
	var driving = p.in_car != null
	var heli = driving and p.in_car.get("is_heli") == true
	lbl_weapon.visible = not driving
	lbl_ammo.visible = not driving
	lbl_cross.visible = (not driving or heli) and not zoom_scope
	if not driving:
		var w = p.WEAPONS[p.cur]
		lbl_weapon.text = "%d. %s" % [p.cur + 1, w["name"]]
		if p.reload_t > 0.0:
			lbl_ammo.text = "RECARGANDO..."
		else:
			lbl_ammo.text = "%d / %d" % [p.mag[p.cur], p.res[p.cur]]
	dash.visible = driving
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
		pt = "Armería: comprar armas y munición"
	elif p.interact_kind == "car":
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
		strip.items = [["map", "Mapa"], ["wheel", "Armas"], ["help", "Ayuda"]]
