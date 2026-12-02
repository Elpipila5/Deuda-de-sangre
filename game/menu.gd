extends CanvasLayer
## Pantalla de carga, opening cinematográfico, menú principal, opciones y pausa.

const Settings = preload("res://settings.gd")
const ControlsTable = preload("res://controls_table.gd")
const SlotsUI=preload("res://save_slots_ui.gd")
const ACCENT = Color(1.0, 0.72, 0.1)
const BLOOD = Color(0.86, 0.09, 0.09)
const GRAPHIC_KEYS = ["msaa", "fxaa", "shadows", "shadow_dist", "ssao", "ssil", "volfog", "cinematic", "render_scale", "textures", "draw_dist", "props_dist"]

signal play_pressed

var game
var state = "loading"   # loading, opening, title, options, pause, play
var t = 0.0
var root
var fade
var shade
var bar_top
var bar_bot
var lbl_loading
var lbl_line
var lbl_skip
var logo_box
var panel_main
var panel_pause
var slot_picker:Control
var pause_slot:Label
var details_button:Button
var pause_snapshot:Dictionary={}
var panel_opts
var tabs
var quality_opt
var cycle_control: CheckButton
var shots = []
var lines = []
var total_time = 0.0
var orbit_a = 0.0
var opts_return = "title"
var busy = false
var hover_player: AudioStreamPlayer
var hover_last_ms = -1000
var hover_play_count = 0


func _ready():
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	hover_player = AudioStreamPlayer.new()
	hover_player.stream = load("res://audio/ui/select_menu.mp3")
	hover_player.stream.loop = false
	hover_player.volume_db = -12.0
	hover_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hover_player)
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_bind_hover_sounds(root)
	state = "loading"


func _play_hover(control: Control):
	if not is_instance_valid(control) or not control.is_visible_in_tree():
		return
	if control is BaseButton and control.disabled:
		return
	var now = Time.get_ticks_msec()
	if now - hover_last_ms < 55:
		return
	hover_last_ms = now
	hover_play_count += 1
	hover_player.play()


func _bind_hover_sounds(node: Node):
	if node is Control and (node is BaseButton or node is Slider or node is TabBar) and not node.has_meta("hover_sound_bound"):
		node.set_meta("hover_sound_bound", true)
		node.mouse_entered.connect(_play_hover.bind(node))
		node.focus_entered.connect(_play_hover.bind(node))
		if node is OptionButton:
			node.get_popup().id_focused.connect(func(_id): _play_hover(node))
		if node is TabBar and node.has_signal("tab_hovered"):
			node.connect("tab_hovered", func(_index): _play_hover(node))
	for child in node.get_children():
		_bind_hover_sounds(child)


# ------------------------------------------------------------------ construcción UI
func _place(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float):
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox + w
	c.offset_bottom = oy + h


func _label(parent: Node, text: String, fsize: int, color := Color.WHITE) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 54)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	b.add_theme_color_override("font_hover_color", Color.BLACK)
	b.add_theme_color_override("font_pressed_color", Color.BLACK)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0.35)
	normal.border_width_left = 4
	normal.border_color = Color(1, 1, 1, 0.25)
	var hover = StyleBoxFlat.new()
	hover.bg_color = ACCENT
	hover.border_width_left = 4
	hover.border_color = Color.WHITE
	for s in [normal, hover]:
		s.content_margin_left = 22
		s.content_margin_right = 12
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var focus_style:StyleBoxFlat=hover.duplicate()
	focus_style.draw_center=false
	focus_style.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", focus_style)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_ui():
	# degradado lateral para que el menú se lea bien
	var grad = Gradient.new()
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.82), Color(0, 0, 0, 0.0)])
	var gt = GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	gt.width = 512
	gt.height = 8
	var side = TextureRect.new()
	side.texture = gt
	side.stretch_mode = TextureRect.STRETCH_SCALE
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	_place(side, 0, 0, 0, 0, 760, 0)
	side.anchor_bottom = 1.0
	side.offset_bottom = 0.0
	side.name = "Side"
	side.visible = false

	shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false

	bar_top = ColorRect.new()
	bar_top.color = Color.BLACK
	bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_top)
	bar_top.anchor_right = 1.0
	bar_top.anchor_bottom = 0.12
	bar_bot = ColorRect.new()
	bar_bot.color = Color.BLACK
	bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_bot)
	bar_bot.anchor_right = 1.0
	bar_bot.anchor_top = 0.88
	bar_bot.anchor_bottom = 1.0
	bar_top.visible = false
	bar_bot.visible = false

	# logo del menú
	logo_box = VBoxContainer.new()
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_box)
	_place(logo_box, 0, 0, 80, 70, 900, 200)
	var l1 = _label(logo_box, "DEUDA DE SANGRE", 78, BLOOD)
	var l2 = _label(logo_box, "CRIMEN  ·  VENGANZA  ·  MUNDO ABIERTO", 24, Color(1, 1, 1, 0.85))
	l1.add_theme_constant_override("outline_size", 12)
	logo_box.visible = false

	# menú principal
	panel_main = VBoxContainer.new()
	panel_main.add_theme_constant_override("separation", 10)
	root.add_child(panel_main)
	_place(panel_main, 0, 0.5, 80, -110, 380, 320)
	_refresh_title_choices()
	panel_main.visible = false

	# pausa
	panel_pause = VBoxContainer.new()
	panel_pause.add_theme_constant_override("separation", 10)
	root.add_child(panel_pause)
	_place(panel_pause, 0.5, 0.5, -230, -270, 460, 540)
	_label(panel_pause, "PAUSA", 52, ACCENT)
	pause_slot=_label(panel_pause,"PARTIDA %d"%Settings.Slots.active_slot,16,Color("c3cbd9"))
	_btn(panel_pause, "CONTINUAR", close_pause)
	_btn(panel_pause, "MAPA", _open_map)
	details_button=_btn(panel_pause,"Ocultar indicaciones [I]",_toggle_details)
	_btn(panel_pause, "OPCIONES", _open_options.bind("pause"))
	_btn(panel_pause, "MENÚ PRINCIPAL", _to_main_menu)
	_btn(panel_pause, "SALIR DEL JUEGO", _on_quit)
	panel_pause.visible = false

	# opciones
	panel_opts = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.95)
	sb.border_width_top = 4
	sb.border_color = ACCENT
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(22)
	panel_opts.add_theme_stylebox_override("panel", sb)
	root.add_child(panel_opts)
	panel_opts.anchor_left = 0.5
	panel_opts.anchor_right = 0.5
	panel_opts.anchor_top = 0.5
	panel_opts.anchor_bottom = 0.5
	panel_opts.offset_left = -440
	panel_opts.offset_right = 440
	panel_opts.offset_top = -330
	panel_opts.offset_bottom = 330
	panel_opts.visible = false
	_build_options()

	# textos del opening
	lbl_line = _label(root, "", 54, Color.WHITE)
	lbl_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_line, 0.5, 0.5, -600, 150, 1200, 80)
	lbl_line.modulate.a = 0.0
	lbl_skip = _label(root, "Pulsa cualquier tecla o botón para saltar", 18, Color(1, 1, 1, 0.7))
	_place(lbl_skip, 1, 1, -360, -70, 340, 30)
	lbl_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_skip.visible = false

	lbl_loading = _label(root, "CARGANDO CIUDAD...", 40, ACCENT)
	lbl_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(lbl_loading, 0.5, 0.5, -400, -30, 800, 60)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ------------------------------------------------------------------ opciones
func _row(parent: Node, text: String) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l = Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(340, 36)
	l.add_theme_font_size_override("font_size", 20)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	parent.add_child(h)
	return h


func _changed(key: String, v):
	if typeof(Settings.data[key]) == TYPE_INT:
		v = int(v)
	Settings.data[key] = v
	if key == "brightness":
		Settings.apply_brightness(game.env)
		return
	if key in ["weather", "cycle"]:
		_sync_weather_controls()
	if key in GRAPHIC_KEYS and Settings.data["quality"] != 4:
		Settings.data["quality"] = 4
		if quality_opt != null:
			quality_opt.select(4)
	game.apply_settings()


func _check(parent: Node, text: String, key: String):
	var h = _row(parent, text)
	var c = CheckButton.new()
	c.button_pressed = Settings.data[key]
	c.toggled.connect(func(v): _changed(key, v))
	h.add_child(c)
	return c


func _sync_weather_controls():
	if not is_instance_valid(cycle_control):
		return
	var automatic = int(Settings.data["weather"]) >= 5
	cycle_control.set_pressed_no_signal(automatic or bool(Settings.data["cycle"]))
	cycle_control.disabled = automatic
	cycle_control.tooltip_text = "El clima dinámico incluye el ciclo día/noche automáticamente." if automatic else "Avanzar la hora mientras juegas, manteniendo el clima elegido."


func _slider(parent: Node, text: String, key: String, mn: float, mx: float, st: float, fmt: String):
	var h = _row(parent, text)
	var s = HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = st
	s.value = float(Settings.data[key])
	s.custom_minimum_size = Vector2(300, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var vl = Label.new()
	vl.custom_minimum_size = Vector2(80, 0)
	vl.add_theme_font_size_override("font_size", 20)
	vl.add_theme_color_override("font_color", ACCENT)
	vl.text = fmt % float(Settings.data[key])
	s.value_changed.connect(func(v):
		vl.text = fmt % v
		_changed(key, v))
	h.add_child(s)
	h.add_child(vl)


func _choice(parent: Node, text: String, key: String, choices: Array):
	var h = _row(parent, text)
	var o = OptionButton.new()
	for c in choices:
		o.add_item(c)
	o.select(int(Settings.data[key]))
	o.custom_minimum_size = Vector2(220, 34)
	o.item_selected.connect(func(i): _changed(key, i))
	h.add_child(o)


func _page(title: String) -> VBoxContainer:
	var sc = ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	tabs.add_child(sc)
	return v


func _build_options():
	for c in panel_opts.get_children():
		c.queue_free()
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel_opts.add_child(vb)
	var title = Label.new()
	title.text = "OPCIONES"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", ACCENT)
	vb.add_child(title)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	vb.add_child(tabs)

	var g = _page("Gráficos")
	var h = _row(g, "Calidad gráfica")
	quality_opt = OptionButton.new()
	for q in ["Baja", "Media", "Alta", "Ultra", "Personalizada"]:
		quality_opt.add_item(q)
	quality_opt.select(int(Settings.data["quality"]))
	quality_opt.custom_minimum_size = Vector2(220, 34)
	quality_opt.item_selected.connect(_on_quality)
	h.add_child(quality_opt)
	_slider(g, "Brillo", "brightness", Settings.MIN_BRIGHTNESS, Settings.MAX_BRIGHTNESS, 5, "%d %%")
	_check(g, "Pantalla completa", "fullscreen")
	_check(g, "Sincronización vertical (VSync)", "vsync")
	_slider(g, "Escala de render (FSR si es menor a 1)", "render_scale", 0.5, 1.0, 0.05, "%.2f")
	_choice(g, "Calidad de texturas y materiales", "textures", ["Baja", "Media", "Alta", "Ultra"])
	_slider(g, "Distancia de dibujado", "draw_dist", 400.0, 3000.0, 100.0, "%d m")
	_slider(g, "Distancia de objetos pequeños", "props_dist", 40.0, 300.0, 10.0, "%d m")
	_choice(g, "Antialiasing MSAA", "msaa", ["Desactivado", "2x", "4x"])
	_check(g, "Antialiasing FXAA", "fxaa")
	_choice(g, "Sombras", "shadows", ["Desactivadas", "Medias", "Altas"])
	_slider(g, "Distancia de sombras", "shadow_dist", 50.0, 400.0, 10.0, "%d m")
	_check(g, "Oclusión ambiental (SSAO)", "ssao")
	_check(g, "Iluminación global en pantalla (SSIL)", "ssil")
	_check(g, "Niebla volumétrica y rayos de luz", "volfog")
	_check(g, "Efectos de cine (viñeta y grano)", "cinematic")

	var j = _page("Juego")
	_slider(j, "Campo de visión (FOV)", "fov", 60.0, 110.0, 1.0, "%d°")
	_slider(j, "Sensibilidad del mouse", "sens", 0.2, 3.0, 0.05, "%.2f")
	cycle_control = _check(j, "Ciclo día / noche", "cycle")
	_slider(j, "Hora del día", "hour", 0.0, 23.9, 0.1, "%.1f h")
	_choice(j, "Clima", "weather", ["Soleado", "Atardecer", "Nublado", "Lluvioso", "Nevado", "Dinámico (clima + día/noche)"])
	_sync_weather_controls()
	_slider(j, "Tráfico (al reiniciar)", "traffic", 5.0, 40.0, 1.0, "%d")
	_slider(j, "Peatones (al reiniciar)", "peds", 30.0, 180.0, 5.0, "%d")
	_check(j, "Permitir radio en vehículos", "radio")

	var ct = _page("Controles")
	_slider(ct, "Sensibilidad del stick derecho (mando)", "pad_sens", 0.3, 3.0, 0.05, "%.2f")
	_check(ct, "Invertir eje vertical del mando", "pad_invert_y")
	_check(ct, "Vibración del mando", "pad_vibration")
	var tbl = ControlsTable.new()
	tbl.mode = "both"
	tbl.sections = ["foot", "car", "heli", "menu"]
	tbl.show_bg = false
	ct.add_child(tbl)
	tbl.refresh()

	var a = _page("Audio")
	_slider(a, "Volumen general", "master", 0.0, 1.0, 0.05, "%.2f")
	_slider(a, "Volumen de la música", "music", 0.0, 1.0, 0.05, "%.2f")

	_btn(vb, "VOLVER", _close_options)
	_bind_hover_sounds(panel_opts)
	_bind_hover_sounds(tabs.get_tab_bar())


## Da foco al primer botón para poder navegar con el mando (D-pad + A).
func _focus_first(panel: Node):
	for c in panel.get_children():
		if c is Button:
			c.grab_focus()
			return


func _on_quality(i: int):
	if i < 4:
		Settings.apply_preset(i)
		game.apply_settings()
		_build_options()
		tabs.current_tab = 0
	else:
		Settings.data["quality"] = 4


func _open_options(from: String):
	opts_return = from
	if game.weather_kind != 1:
		Settings.data["hour"] = snappedf(game.hour, 0.1)
	_build_options()
	panel_main.visible = false
	panel_pause.visible = false
	logo_box.visible = (from == "title")
	panel_opts.visible = true
	state = "options"
	if tabs != null:
		tabs.get_tab_bar().grab_focus()


func _close_options():
	Settings.save()
	panel_opts.visible = false
	if opts_return == "pause":
		panel_pause.visible = true
		state = "pause"
		_focus_first(panel_pause)
	else:
		panel_main.visible = true
		logo_box.visible = true
		state = "title"
		_focus_first(panel_main)


# ------------------------------------------------------------------ flujo
func _tween_fade(to: float, dur: float) -> Tween:
	var tw = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade, "color:a", to, dur)
	return tw


func start_opening():
	lbl_loading.visible = false
	game.start_music()
	if Settings.seen_opening:
		_go_title()
		return
	state = "opening"
	t = 0.0
	var pc = game.block_center(3, 3)
	var lane_x = game.node_pos(Vector2i(3, 0)).x + game.LANE
	shots = [
		{"dur": 5.0, "p0": Vector3(-300, 190, -300), "p1": Vector3(-110, 130, -150), "l0": Vector3(0, 40, 0), "l1": Vector3(30, 20, 20), "f0": 70.0, "f1": 62.0},
		{"dur": 4.5, "p0": Vector3(lane_x, 2.3, 250), "p1": Vector3(lane_x, 2.6, 40), "l0": Vector3(lane_x, 6, 150), "l1": Vector3(lane_x, 12, -40), "f0": 75.0, "f1": 80.0},
		{"dur": 4.5, "p0": pc + Vector3(-40, 45, 40), "p1": pc + Vector3(40, 30, 40), "l0": pc + Vector3(0, 4, 0), "l1": pc + Vector3(0, 4, 0), "f0": 60.0, "f1": 55.0},
		{"dur": 4.5, "p0": pc + Vector3(0, 1.8, 46), "p1": pc + Vector3(0, 1.7, 18), "l0": pc + Vector3(0, 8, 0), "l1": pc + Vector3(0, 6, 0), "f0": 68.0, "f1": 62.0},
	]
	total_time = 0.0
	for s in shots:
		total_time += s["dur"]
	lines = [[0.9, 3.9, "LA CIUDAD NO OLVIDA."], [5.4, 8.4, "TODA DEUDA SE COBRA."], [9.9, 12.9, "Y SE PAGA CON SANGRE."], [14.4, total_time - 0.4, "DEUDA DE SANGRE"]]
	bar_top.visible = true
	bar_bot.visible = true
	lbl_skip.visible = true
	fade.color.a = 1.0


func _process(delta):
	if game == null or game.intro_cam == null:
		return
	if state == "opening":
		_opening(delta)
	elif state == "title" or (state == "options" and opts_return == "title"):
		_orbit(delta)


func _opening(delta):
	t += delta
	if t >= total_time:
		_finish_opening()
		return
	var acc = 0.0
	var k = shots.size() - 1
	for i in shots.size():
		if t < acc + shots[i]["dur"]:
			k = i
			break
		acc += shots[i]["dur"]
	var s = shots[k]
	var u = clampf((t - acc) / s["dur"], 0.0, 1.0)
	var cam = game.intro_cam
	cam.global_position = s["p0"].lerp(s["p1"], u)
	cam.look_at(s["l0"].lerp(s["l1"], u), Vector3.UP)
	cam.fov = lerpf(s["f0"], s["f1"], u)
	var edge = minf(t - acc, acc + s["dur"] - t)
	fade.color.a = clampf(1.0 - edge / 0.45, 0.0, 1.0)
	var shown = false
	for ev in lines:
		if t >= ev[0] and t <= ev[1]:
			shown = true
			lbl_line.text = ev[2]
			var big = ev[2].begins_with("DEUDA")
			lbl_line.add_theme_font_size_override("font_size", 96 if big else 54)
			lbl_line.add_theme_color_override("font_color", BLOOD if big else Color.WHITE)
			_place(lbl_line, 0.5, 0.5, -600, -70 if big else 150, 1200, 120)
			var a = minf(minf((t - ev[0]) / 0.6, (ev[1] - t) / 0.6), 1.0)
			lbl_line.modulate.a = clampf(a, 0.0, 1.0)
	if not shown:
		lbl_line.modulate.a = 0.0


func _orbit(delta):
	orbit_a += delta * 0.05
	var cam = game.intro_cam
	var r = 170.0
	cam.global_position = Vector3(cos(orbit_a) * r, 75.0 + sin(orbit_a * 1.7) * 18.0, sin(orbit_a) * r)
	cam.look_at(Vector3(0, 22, 0), Vector3.UP)
	cam.fov = 60.0


func _finish_opening():
	if state != "opening":
		return
	Settings.seen_opening = true
	state = "transition"
	lbl_line.modulate.a = 0.0
	var tw = _tween_fade(1.0, 0.4)
	tw.tween_callback(_go_title)


func _go_title():
	state = "title"
	bar_top.visible = false
	bar_bot.visible = false
	lbl_skip.visible = false
	lbl_loading.visible = false
	root.get_node("Side").visible = true
	logo_box.visible = true
	panel_main.visible = true
	panel_opts.visible = false
	_focus_first(panel_main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_tween_fade(0.0, 0.8)


func _input(event):
	if state == "opening":
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			_finish_opening()
			get_viewport().set_input_as_handled()
	elif state=="slots" and event.is_action_pressed("ui_cancel"):
		if not slot_picker.cancel_delete():_close_slots()
		get_viewport().set_input_as_handled()
	elif state == "options" or state == "pause":
		if event.is_action_pressed("ui_cancel") or (state == "pause" and event.is_action_pressed("pause")):
			if state == "options":
				_close_options()
			else:
				close_pause()
			get_viewport().set_input_as_handled()


func _on_play():
	_open_slots("new")

func _refresh_title_choices():
	for child in panel_main.get_children():
		panel_main.remove_child(child)
		child.queue_free()
	if Settings.has_save():
		_btn(panel_main,"CONTINUAR",_on_continue)
		_btn(panel_main,"CARGAR PARTIDA",_open_slots.bind("load"))
	_btn(panel_main,"JUGAR (PARTIDA NUEVA)" if Settings.has_save() else "JUGAR",_on_play)
	_btn(panel_main,"OPCIONES",_open_options.bind("title"))
	_btn(panel_main,"SALIR",_on_quit)
	_bind_hover_sounds(panel_main)

func _open_slots(mode:String):
	if busy or is_instance_valid(slot_picker):return
	state="slots"
	panel_main.hide()
	logo_box.hide()
	slot_picker=SlotsUI.new()
	slot_picker.menu=self
	slot_picker.mode=mode
	root.add_child(slot_picker)
	slot_picker.move_to_front()

func _hide_slot_picker():
	if is_instance_valid(slot_picker):
		slot_picker.hide()
		slot_picker.queue_free()
	slot_picker=null

func _close_slots():
	_hide_slot_picker()
	state="title"
	panel_main.show()
	logo_box.show()
	_focus_first(panel_main)

func _launch_game():
	if busy:
		return
	busy = true
	var tw = _tween_fade(1.0, 0.5)
	tw.tween_callback(func():
		root.get_node("Side").visible = false
		logo_box.visible = false
		panel_main.visible = false
		state = "play"
		play_pressed.emit())
	tw.tween_property(fade, "color:a", 0.0, 0.8)
	tw.tween_callback(func():
		busy = false
		root.visible = false)


func _on_continue():
	var slot:int=int(Settings.data.get("last_slot",1))
	if not Settings.Slots.has_save(slot):slot=Settings.Slots.first_saved()
	if slot<=0:return
	Settings.select_slot(slot)
	game.pending_load = true
	game.pending_new_slot=false
	_launch_game()


func _on_quit():
	if game.desenlace!=null:game.desenlace.end_session()
	if game.redencion!=null:game.redencion.end_session()
	if game.historia != null: game.historia.end_session()
	Settings.save()
	get_tree().quit()


func _to_main_menu():
	if game.desenlace!=null:game.desenlace.end_session()
	if game.redencion!=null:game.redencion.end_session()
	if game.historia != null: game.historia.end_session()
	Settings.save()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _open_map():
	close_pause()
	game.navigation.open_map()

func refresh_details_button():
	if is_instance_valid(details_button):details_button.text=("Ocultar" if bool(Settings.data.get("mission_details_visible",true)) else "Mostrar")+" indicaciones"

func _toggle_details():
	game.navigation.toggle_details()


func open_pause():
	if state != "play":
		return
	pause_snapshot={"hud":game.hud.visible,"overlay":game.misiones.overlay.visible}
	game.hud.hide()
	game.misiones.overlay.hide()
	state = "pause"
	pause_slot.text="PARTIDA %d · Guardado independiente"%Settings.Slots.active_slot
	refresh_details_button()
	root.visible = true
	shade.visible = true
	panel_pause.visible = true
	_focus_first(panel_pause)
	fade.color.a = 0.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_pause():
	Settings.save()
	state = "play"
	root.visible = false
	shade.visible = false
	panel_pause.visible = false
	panel_opts.visible = false
	get_tree().paused = false
	game.hud.visible=bool(pause_snapshot.get("hud",true))
	game.misiones.overlay.visible=bool(pause_snapshot.get("overlay",true))
	pause_snapshot.clear()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
