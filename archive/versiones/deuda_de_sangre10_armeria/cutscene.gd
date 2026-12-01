extends Node
## MOTOR DE CINEMÁTICAS INTERACTIVAS
## - Congela el mundo (pausa), pone barras de cine, mueve la cámara entre planos
##   (primer plano, sobre el hombro, contrapicado, órbita, cenital...).
## - Diálogo con efecto de máquina de escribir y decisiones con teclas 1-3 o clic.
## - Las decisiones aplican efectos (dinero, armadura, búsqueda policial) y guardan banderas
##   que luego cambian diálogos y misiones.
## Uso:  var res = await game.cutscene.play(StoryData.beats("m1_intro"), stage)

const Hints = preload("res://input_hints.gd")
const StoryData = preload("res://story_data.gd")
const ActorScript = preload("res://story_actor.gd")
const BAR_H = 92.0
const TYPE_SPEED = 52.0

signal advance_sig
signal pick_sig(idx)

var game
var active = false
var skipping = false
var cam
var root
var bar_top
var bar_bot
var fade
var panel
var lbl_name
var lbl_text
var lbl_hint
var choice_box
var lbl_prompt
var choice_list
var cast_info = {}

var actors = {}
var stage = {}
var flags = {}
var vars = {}
var result = {}

var typing = false
var type_pos = 0.0
var type_len = 0
var waiting_advance = false
var waiting_pick = false
var choice_count = 0

var shot_t = 0.0
var shot_dur = 7.0
var p0 = Vector3.ZERO
var p1 = Vector3.ZERO
var l0 = Vector3.ZERO
var l1 = Vector3.ZERO
var orbit = false
var orbit_c = Vector3.ZERO
var orbit_a = 0.0
var orbit_r = 4.5
var bars_t = 0.0
var bars_target = 0.0
var fade_a = 0.0
var fade_target = 0.0
var prev_hud = true


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	cast_info = StoryData.cast()
	cam = Camera3D.new()
	cam.far = 1500.0
	cam.near = 0.05
	add_child(cam)
	var layer = CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	bar_top = ColorRect.new()
	bar_top.color = Color(0, 0, 0, 1)
	bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_top)
	bar_top.anchor_left = 0.0
	bar_top.anchor_right = 1.0
	bar_top.anchor_top = 0.0
	bar_top.anchor_bottom = 0.0
	bar_bot = ColorRect.new()
	bar_bot.color = Color(0, 0, 0, 1)
	bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_bot)
	bar_bot.anchor_left = 0.0
	bar_bot.anchor_right = 1.0
	bar_bot.anchor_top = 1.0
	bar_bot.anchor_bottom = 1.0
	_build_panel()
	_build_choices()
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_panel():
	panel = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.06, 0.82)
	sb.border_color = Color(1.0, 0.72, 0.1, 0.9)
	sb.border_width_left = 4
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	panel.anchor_left = 0.1
	panel.anchor_right = 0.9
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -BAR_H - 170.0
	panel.offset_bottom = -BAR_H - 14.0
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	lbl_name = Label.new()
	lbl_name.add_theme_font_size_override("font_size", 28)
	lbl_name.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_name.add_theme_constant_override("outline_size", 6)
	lbl_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_name)
	lbl_text = Label.new()
	lbl_text.add_theme_font_size_override("font_size", 26)
	lbl_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_text.custom_minimum_size = Vector2(900, 70)
	lbl_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_text)
	lbl_hint = Label.new()
	lbl_hint.text = "[ESPACIO / clic] continuar      [ESC] saltar cinemática"
	lbl_hint.add_theme_font_size_override("font_size", 15)
	lbl_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_hint)
	panel.visible = false


func _build_choices():
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 10)
	root.add_child(choice_box)
	choice_box.anchor_left = 0.14
	choice_box.anchor_right = 0.86
	choice_box.anchor_top = 1.0
	choice_box.anchor_bottom = 1.0
	choice_box.offset_top = -BAR_H - 380.0
	choice_box.offset_bottom = -BAR_H - 14.0
	choice_box.alignment = BoxContainer.ALIGNMENT_END
	lbl_prompt = Label.new()
	lbl_prompt.add_theme_font_size_override("font_size", 30)
	lbl_prompt.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	lbl_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_prompt.add_theme_constant_override("outline_size", 8)
	choice_box.add_child(lbl_prompt)
	choice_list = VBoxContainer.new()
	choice_list.add_theme_constant_override("separation", 8)
	choice_box.add_child(choice_list)
	choice_box.visible = false


# ------------------------------------------------------------------ actores
## Crea un personaje de historia (id del reparto) en el mundo.
func spawn_actor(id: String, pos: Vector3):
	var info = cast_info.get(id, null)
	if info == null:
		return null
	var a = Node3D.new()
	a.set_script(ActorScript)
	game.add_child(a)
	a.setup(info["file"], info["name"], info["color"])
	a.global_position = pos
	return a


# ------------------------------------------------------------------ reproducción
func play(beats: Array, st: Dictionary) -> Dictionary:
	if active:
		return {}
	stage = st
	actors = st.get("actors", {})
	flags = st.get("flags", {})
	vars = st.get("vars", {})
	result = {"flags": {}, "picks": [], "money": 0}
	active = true
	skipping = false
	var p = game.player
	p.cutscene = true
	p.invulnerable = true
	p.aiming = false
	if p.vm != null:
		p.vm.visible = false
	prev_hud = game.hud.visible
	game.hud.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	root.visible = true
	lbl_hint.text = Hints.fmt("[{advance}] continuar      [{skip}] saltar cinemática")
	panel.visible = false
	choice_box.visible = false
	cam.fov = 52.0
	cam.make_current()
	_set_shot("wide")
	shot_t = 0.0
	_aim_camera()
	bars_target = 1.0
	fade_a = 1.0
	fade.modulate.a = 1.0
	fade_target = 0.0
	await _wait(0.5, true)
	await _run(beats)
	# cierre
	panel.visible = false
	choice_box.visible = false
	fade_target = 1.0
	await _wait(0.45, true)
	for id in actors:
		if is_instance_valid(actors[id]):
			actors[id].talking = false
	get_tree().paused = false
	p.cutscene = false
	p.invulnerable = false
	game.hud.visible = prev_hud
	p.cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	bars_target = 0.0
	fade_target = 0.0
	active = false
	await _wait(0.45, true)
	root.visible = false
	return result


func _wait(sec: float, force := false) -> void:
	var t = 0.0
	while t < sec and (force or not skipping):
		await get_tree().process_frame
		t += get_process_delta_time()


func _has_flag(k: String) -> bool:
	return flags.get(k, false) == true or result["flags"].has(k)


func _cond(b: Dictionary) -> bool:
	if b.has("if") and not _has_flag(b["if"]):
		return false
	if b.has("ifnot") and _has_flag(b["ifnot"]):
		return false
	return true


func _run(beats: Array) -> void:
	for b in beats:
		if not _cond(b):
			continue
		if b.has("choice"):
			await _do_choice(b)
		elif b.has("who"):
			await _do_line(b)
		else:
			await _do_misc(b)


func _do_misc(b: Dictionary) -> void:
	if b.has("cam"):
		_set_shot(b["cam"])
	if b.has("act") and actors.has(b["act"]):
		actors[b["act"]].play(b.get("anim", ["idle"]))
	if b.has("fx"):
		_apply_fx(b["fx"])
	if b.has("wait"):
		panel.visible = false
		await _wait(float(b["wait"]))


func _fmt(t: String) -> String:
	for k in vars:
		t = t.replace("{" + str(k) + "}", str(vars[k]))
	return t


func _do_line(b: Dictionary) -> void:
	if skipping:
		return
	var who = b["who"]
	var info = cast_info.get(who, {"name": who.capitalize(), "color": Color(1, 1, 1)})
	panel.visible = true
	lbl_name.text = info["name"]
	if actors.has(who) and is_instance_valid(actors[who]) and actors[who].display_name != "":
		lbl_name.text = actors[who].display_name
	lbl_name.add_theme_color_override("font_color", info["color"])
	var cs = str(b.get("cam", ""))
	if cs == "":
		if actors.has(who):
			cs = "close:" + who
		else:
			cs = "two"
	_set_shot(cs)
	for id in actors:
		if is_instance_valid(actors[id]):
			actors[id].talking = (id == who)
	var an = b.get("anim", [])
	if an.size() > 0 and actors.has(who):
		actors[who].play(an)
	var txt = _fmt(str(b["text"]))
	lbl_text.text = txt
	lbl_text.visible_characters = 0
	type_len = txt.length()
	type_pos = 0.0
	typing = true
	waiting_advance = true
	await advance_sig
	waiting_advance = false
	typing = false
	for id in actors:
		if is_instance_valid(actors[id]):
			actors[id].talking = false
	if an.size() > 0 and actors.has(who):
		actors[who].idle()


func _do_choice(b: Dictionary) -> void:
	var opts = b["choice"]
	panel.visible = false
	for c in choice_list.get_children():
		c.queue_free()
	lbl_prompt.text = str(b.get("prompt", "¿Qué haces?"))
	for i in opts.size():
		var btn = Button.new()
		var tag = "%d." % (i + 1)
		if Hints.pad and i < 3:
			tag = ["X", "Y", "B"][i]
		btn.text = "%s  %s" % [tag, str(opts[i]["text"])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 24)
		btn.custom_minimum_size = Vector2(0, 46)
		btn.pressed.connect(func(): _on_pick(i))
		choice_list.add_child(btn)
	choice_box.visible = true
	choice_count = opts.size()
	for id in actors:
		if is_instance_valid(actors[id]):
			actors[id].talking = false
	var idx = 0
	if not skipping:
		waiting_pick = true
		idx = await pick_sig
		waiting_pick = false
	choice_box.visible = false
	for c in choice_list.get_children():
		c.queue_free()
	idx = clampi(int(idx), 0, opts.size() - 1)
	var o = opts[idx]
	result["picks"].append(idx)
	_apply_fx(o.get("fx", {}))
	await _run(o.get("then", []))


func _on_pick(i: int) -> void:
	if waiting_pick:
		waiting_pick = false
		pick_sig.emit(i)


func _apply_fx(fx: Dictionary) -> void:
	if fx.has("money"):
		game.add_money(int(fx["money"]))
		result["money"] = int(result.get("money", 0)) + int(fx["money"])
	if fx.has("heat"):
		game.add_heat(float(fx["heat"]))
	if fx.has("armor"):
		game.player.add_armor(float(fx["armor"]))
	if fx.has("ammo"):
		game.player.add_ammo()
	if fx.has("flag"):
		result["flags"][str(fx["flag"])] = true


# ------------------------------------------------------------------ entrada
func _input(event) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k = int(event.physical_keycode)
		if k == int(KEY_ESCAPE):
			_skip()
			get_viewport().set_input_as_handled()
			return
		if waiting_pick:
			var n = k - int(KEY_1)
			if n >= 0 and n < choice_count:
				_on_pick(n)
				get_viewport().set_input_as_handled()
			return
		if waiting_advance and (k == int(KEY_SPACE) or k == int(KEY_ENTER) or k == int(KEY_KP_ENTER) or k == int(KEY_E) or k == int(KEY_F)):
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			_skip()
		elif waiting_pick:
			var pk = -1
			if event.button_index == JOY_BUTTON_X:
				pk = 0
			elif event.button_index == JOY_BUTTON_Y:
				pk = 1
			elif event.button_index == JOY_BUTTON_B:
				pk = 2
			if pk >= 0 and pk < choice_count:
				_on_pick(pk)
		elif waiting_advance and event.button_index == JOY_BUTTON_A:
			_advance()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and waiting_advance:
		_advance()
		get_viewport().set_input_as_handled()


func _advance() -> void:
	if typing:
		typing = false
		lbl_text.visible_characters = -1
	elif waiting_advance:
		waiting_advance = false
		advance_sig.emit()


func _skip() -> void:
	skipping = true
	typing = false
	if waiting_advance:
		waiting_advance = false
		advance_sig.emit()
	if waiting_pick:
		waiting_pick = false
		pick_sig.emit(0)


# ------------------------------------------------------------------ cámara
func _pair() -> Array:
	var ids = stage.get("pair", [])
	var out = []
	for id in ids:
		if actors.has(id) and is_instance_valid(actors[id]):
			out.append(actors[id])
	return out


func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	if v.length() < 0.001:
		return Vector3(0, 0, 1)
	return v.normalized()


func _set_shot(spec: String) -> void:
	var parts = spec.split(":")
	var kind = parts[0]
	var tid = ""
	if parts.size() > 1:
		tid = parts[1]
	var pr = _pair()
	if pr.is_empty():
		return
	var a = pr[0]
	var bb = pr[pr.size() - 1]
	var mid = (a.global_position + bb.global_position) * 0.5
	var uab = Vector3(0, 0, 1)
	if pr.size() > 1:
		uab = _flat(bb.global_position - a.global_position)
	else:
		uab = _flat(a.global_transform.basis.z)
	var sab = Vector3(-uab.z, 0, uab.x)
	if stage.has("side") and sab.dot(stage["side"]) < 0.0:
		sab = -sab
	var up = Vector3.UP
	orbit = false
	shot_t = 0.0
	shot_dur = 7.0
	# objetivo del plano
	var t = bb
	if tid != "" and actors.has(tid) and is_instance_valid(actors[tid]):
		t = actors[tid]
	var o = null
	if pr.size() > 1:
		if t == pr[pr.size() - 1]:
			o = pr[0]
		elif t == pr[0]:
			o = pr[pr.size() - 1]
		else:
			o = pr[0]
	var u = uab
	if o != null:
		u = _flat(t.global_position - o.global_position)
	elif pr.size() == 1:
		u = _flat(t.global_transform.basis.z)
	var side = Vector3(-u.z, 0, u.x)
	if stage.has("side") and side.dot(stage["side"]) < 0.0:
		side = -side
	var tp = t.global_position
	match kind:
		"close":
			var h = tp + up * 1.62
			p0 = h - u * 2.2 + side * 0.55
			p1 = h - u * 1.6 + side * 0.4
			l0 = h - up * 0.04
			l1 = l0
		"over":
			var base = tp
			if o != null:
				base = o.global_position
			p0 = base - u * 0.95 + side * 0.55 + up * 1.78
			p1 = p0 + u * 0.3
			l0 = tp + up * 1.55
			l1 = l0
		"low":
			p0 = tp - u * 3.2 + side * 0.7 + up * 0.35
			p1 = p0 + u * 0.7 + up * 0.25
			l0 = tp + up * 1.55
			l1 = tp + up * 1.7
		"two":
			p0 = mid + sab * 3.2 + up * 1.55
			p1 = mid + sab * 2.6 + up * 1.5
			l0 = mid + up * 1.4
			l1 = l0
		"top":
			p0 = mid + sab * 2.0 + up * 12.0
			p1 = mid + sab * 1.0 + up * 9.5
			l0 = mid + up * 0.8
			l1 = l0
			shot_dur = 9.0
		"orbit":
			orbit = true
			orbit_c = mid + up * 1.4
			orbit_a = atan2(sab.z, sab.x)
			orbit_r = 4.3
			shot_dur = 12.0
			p0 = orbit_c + sab * orbit_r + up * 0.4
			p1 = p0
			l0 = orbit_c
			l1 = l0
		_:
			p0 = mid + sab * 4.6 + up * 2.1
			p1 = mid + sab * 3.8 + up * 1.8
			l0 = mid + up * 1.3
			l1 = l0
			shot_dur = 8.0


func _aim_camera() -> void:
	var k = clampf(shot_t / maxf(shot_dur, 0.1), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var pos = p0.lerp(p1, k)
	var look = l0.lerp(l1, k)
	if orbit:
		pos = orbit_c + Vector3(cos(orbit_a), 0.0, sin(orbit_a)) * orbit_r + Vector3(0, 0.4, 0)
	if pos.distance_to(look) > 0.2:
		cam.look_at_from_position(pos, look, Vector3.UP)


func _process(delta: float) -> void:
	if not root.visible:
		return
	shot_t += delta
	if orbit:
		orbit_a += delta * 0.22
	if active:
		_aim_camera()
	bars_t = move_toward(bars_t, bars_target, delta * 2.5)
	bar_top.offset_bottom = BAR_H * bars_t
	bar_bot.offset_top = -BAR_H * bars_t
	fade_a = move_toward(fade_a, fade_target, delta * 3.2)
	fade.modulate.a = fade_a
	if typing:
		type_pos += delta * TYPE_SPEED
		var n = int(type_pos)
		if n >= type_len:
			typing = false
			lbl_text.visible_characters = -1
		else:
			lbl_text.visible_characters = n
