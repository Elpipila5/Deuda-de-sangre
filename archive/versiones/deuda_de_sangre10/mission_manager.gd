extends Node
const Hints = preload("res://input_hints.gd")
## SISTEMA DE MISIONES de Deuda de Sangre (capítulo 1: 8 misiones encadenadas).
## - Las misiones de la v6 (El Primer Favor, Trabajo Sucio, Un Coche Prestado) están integradas.
## - Cada misión empieza con una cinemática interactiva con su personaje (dador de misión
##   que espera de pie en el pilar amarillo) y termina con una llamada o escena.
## - Tus decisiones en los diálogos cambian recompensas, enemigos y diálogos posteriores.
## - Los textos y decisiones se editan en story_data.gd.
##
## Cambia aquí posiciones, recompensas y tiempos. node_pos(x, y) = cruce de calles (0..7).

const StoryData = preload("res://story_data.gd")

const START_R = 6.0        # radio de la zona de inicio
const END_R = 7.0          # radio de la zona de entrega
const STEAL_HEAT = 0.8     # búsqueda policial al subirte al coche robado
const RETRY_DELAY = 4.0    # segundos antes de poder reiniciar tras terminar

var game
var layer
var root
var lbl_obj
var lbl_banner
var banner_tw = null

var missions = []
var active = null
var active_t = 0.0
var step = 0
var cooldown = 2.0
var busy = false
var giver_tick = 0.0
var flags = {}         # decisiones tomadas (se guardan en la partida)
var run_flags = {}     # decisiones de la misión en curso

var target_npc = null
var target_car = null
var dest_pos = Vector3.ZERO
var dest_marker = null
var dest_pillar = null

# estado específico de misiones
var boss_scene_done = false
var guards = []
var debtors = []
var debt_i = 0
var wave = 0
var wave_npcs = []
var wave_wait = 0.0
var wave_realert = 0.0
var race_cps = []
var defend_center = Vector3.ZERO


func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	layer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_obj = _label(24, Color(1, 1, 1))
	_place(lbl_obj, 0.5, 0.0, -450.0, 72.0, 900.0, 40.0)
	lbl_banner = _label(64, Color(1, 1, 1))
	_place(lbl_banner, 0.5, 0.5, -500.0, -200.0, 1000.0, 180.0)
	lbl_banner.modulate.a = 0.0

	var pad1 = game.block_center(game.PARK.x, game.PARK.y) + Vector3(-22, 0, 24)
	var park_c = game.block_center(game.PARK.x, game.PARK.y)
	missions = [
		{"id": "deliver", "title": "El Primer Favor", "giver": "tornillo", "intro": "m1_intro", "done_key": "m1_done",
			"start": game.node_pos(Vector2i(3, 4)), "requires": [], "reward": 600, "time": 200.0},
		{"id": "kill", "title": "Trabajo Sucio", "giver": "mariana", "intro": "m2_intro", "done_key": "m2_done",
			"start": game.node_pos(Vector2i(4, 2)), "requires": ["deliver"], "reward": 1000, "time": 0.0},
		{"id": "steal", "title": "Un Coche Prestado", "giver": "tornillo", "intro": "m3_intro", "done_key": "m3_done",
			"start": game.node_pos(Vector2i(2, 3)), "requires": ["deliver"], "reward": 800, "time": 0.0},
		{"id": "collect", "title": "Cobro de Deuda", "giver": "tornillo", "intro": "m4_intro", "done_key": "m4_done",
			"start": game.node_pos(Vector2i(5, 3)), "requires": ["kill", "steal"], "reward": 300, "time": 0.0},
		{"id": "defend", "title": "La Emboscada", "giver": "mariana", "intro": "m5_intro", "done_key": "m5_done",
			"start": game.node_pos(Vector2i(3, 1)), "requires": ["collect"], "reward": 1200, "time": 0.0},
		{"id": "heli", "title": "Vuelo Nocturno", "giver": "mariana", "intro": "m6_intro", "done_key": "m6_done",
			"start": pad1 + Vector3(10, 0, 0), "y": 0.1, "requires": ["collect"], "reward": 1500, "time": 0.0},
		{"id": "race", "title": "Carrera Contra La Sombra", "giver": "sombra", "intro": "m7_intro", "done_key": "m7_done",
			"start": game.node_pos(Vector2i(5, 5)), "requires": ["defend", "heli"], "reward": 1300, "time": 150.0},
		{"id": "final", "title": "Deuda de Sangre", "giver": "tornillo", "intro": "m8_intro", "done_key": "",
			"start": park_c + Vector3(0, 0, 16), "requires": ["race"], "reward": 1000, "time": 0.0},
	]
	for m in missions:
		m["done"] = false
		m["zone_on"] = false
		m["actor"] = null
		m["pillar"] = null
		m["marker"] = [m["start"], Color(1.0, 0.85, 0.1), "mission"]
	_refresh_zones(false)


# ---------------------------------------------------------------- guardado
func save_state() -> Dictionary:
	var done = []
	for m in missions:
		if m["done"]:
			done.append(m["id"])
	return {"done": done, "flags": flags}


func load_state(d) -> void:
	if not (d is Dictionary):
		return
	var done = d.get("done", [])
	for m in missions:
		m["done"] = done.has(m["id"])
	flags = d.get("flags", {})
	_refresh_zones(false)


func _is_done(id: String) -> bool:
	for m in missions:
		if m["id"] == id:
			return m["done"]
	return false


func _available(m) -> bool:
	if m["done"]:
		return false
	for r in m["requires"]:
		if not _is_done(r):
			return false
	return true


## Muestra/oculta pilares y marcadores según qué misiones están desbloqueadas.
func _refresh_zones(announce: bool) -> void:
	for m in missions:
		var want = _available(m) and active != m
		if want and not m["zone_on"]:
			m["zone_on"] = true
			if m["pillar"] == null or not is_instance_valid(m["pillar"]):
				m["pillar"] = _pillar(m["start"], START_R, Color(1.0, 0.85, 0.1))
			m["pillar"].visible = true
			if game.markers.find(m["marker"]) < 0:
				game.markers.append(m["marker"])
			if announce:
				game.msg("Nueva misión disponible: %s" % m["title"], 4.0)
		elif not want and m["zone_on"]:
			m["zone_on"] = false
			if m["pillar"] != null and is_instance_valid(m["pillar"]):
				m["pillar"].visible = false
			var i = game.markers.find(m["marker"])
			if i >= 0:
				game.markers.remove_at(i)
			_free_giver(m)


# ---------------------------------------------------------------- dadores de misión (personajes)
func _update_givers() -> void:
	var cp = game.cam_pos
	for m in missions:
		if not m["zone_on"] or active != null:
			if m["actor"] != null:
				_free_giver(m)
			continue
		var d = _flat_dist(cp, m["start"])
		var a = m["actor"]
		if a == null or not is_instance_valid(a):
			m["actor"] = null
			if d < 110.0:
				a = game.cutscene.spawn_actor(m["giver"], m["start"] + Vector3(0, m.get("y", 0.06), 0))
				if a != null:
					a.show_tag("! " + a.display_name, a.name_color)
					a.face_point(game.player.global_position)
					m["actor"] = a
		elif d > 150.0:
			_free_giver(m)
		else:
			a.set_lod(d < 90.0, d < 45.0)
			if d < 40.0:
				a.face_point(game.player.global_position)


func _free_giver(m) -> void:
	if m["actor"] != null and is_instance_valid(m["actor"]):
		m["actor"].queue_free()
	m["actor"] = null


# ---------------------------------------------------------------- ciclo principal
func _process(delta):
	var p = game.player
	if p == null or game.hud == null or game.menu.state != "play":
		layer.visible = false
		return
	layer.visible = game.hud.visible
	if busy:
		return
	if cooldown > 0.0:
		cooldown -= delta
	giver_tick -= delta
	if giver_tick <= 0.0:
		giver_tick = 0.6
		_update_givers()
	if active == null:
		lbl_obj.text = ""
		_check_starts(p)
		return
	if p.dead:
		_fail("Moriste")
		return
	if active["time"] > 0.0:
		active_t -= delta
		if active_t <= 0.0:
			_fail("Se acabó el tiempo")
			return
	match active["id"]:
		"deliver":
			_update_deliver()
		"kill":
			_update_kill()
		"steal":
			_update_steal(p)
		"collect":
			_update_collect()
		"defend":
			_update_defend(delta)
		"heli":
			_update_heli(p)
		"race":
			_update_race(p)
		"final":
			_update_final()


func _check_starts(p):
	if cooldown > 0.0 or p.dead:
		return
	var pos = _ppos()
	for m in missions:
		if not m["zone_on"]:
			continue
		if _flat_dist(pos, m["start"]) < START_R:
			if p.in_car != null:
				lbl_obj.text = Hints.fmt("Bájate del vehículo ({interact}) para hablar con %s") % game.cutscene.cast_info[m["giver"]]["name"]
				return
			_start(m)
			return


func _start(m) -> void:
	busy = true
	run_flags = {}
	boss_scene_done = false
	var res = await _intro(m)
	_free_giver(m)
	active = m
	step = 0
	active_t = m["time"]
	_refresh_zones(false)
	game.msg("Misión: %s" % m["title"], 3.0)
	_banner(m["title"], Color(1.0, 0.85, 0.1))
	_begin(m, res)
	busy = false


func _begin(m, _res) -> void:
	match m["id"]:
		"deliver":
			_begin_deliver()
		"kill":
			_begin_kill()
		"steal":
			_begin_steal()
		"collect":
			_begin_collect()
		"defend":
			_begin_defend()
		"heli":
			_begin_heli()
		"race":
			_begin_race()
		"final":
			_begin_final()


# ---------------------------------------------------------------- cinemáticas: puesta en escena
func _merge(res) -> void:
	if res is Dictionary and res.has("flags"):
		for k in res["flags"]:
			flags[k] = true
			run_flags[k] = true


## Reproduce una cinemática con los personajes indicados.
## specs: [[id, posicion, mirar_a], ...]   pair: [id_a, id_b] para los encuadres   reuse: {id: actor existente}
func _scene(beats: Array, specs: Array, pair: Array, side = null, vars := {}, reuse := {}) -> Dictionary:
	var actors = reuse.duplicate()
	var spawned = []
	for sp in specs:
		var id = sp[0]
		if actors.has(id) and is_instance_valid(actors[id]):
			actors[id].global_position = sp[1]
		else:
			var a = game.cutscene.spawn_actor(id, sp[1])
			if a == null:
				continue
			actors[id] = a
			spawned.append(a)
		actors[id].hide_tag()
		actors[id].face_point(sp[2])
	var st = {"actors": actors, "pair": pair, "flags": flags, "vars": vars}
	if side != null:
		st["side"] = side
	var res = await game.cutscene.play(beats, st)
	for a in spawned:
		if is_instance_valid(a):
			a.queue_free()
	_merge(res)
	return res


func _tag_beats(arr: Array, flag: String) -> Array:
	var out = []
	for b in arr:
		var c = b.duplicate(true)
		c["if"] = flag
		out.append(c)
	return out


func _intro(m) -> Dictionary:
	var y = m.get("y", 0.06)
	var s = m["start"] + Vector3(0, y, 0)
	var pp = game.player.global_position
	var d = Vector3(pp.x - s.x, 0, pp.z - s.z)
	if d.length() < 1.0:
		d = Vector3(0, 0, 1)
	d = d.normalized()
	var mp = s + d * 2.8
	var giver = m["giver"]
	var reuse = {}
	if m["actor"] != null and is_instance_valid(m["actor"]):
		reuse[giver] = m["actor"]
	var specs = [[giver, s, mp], ["moisex", mp, s]]
	var beats = StoryData.beats(m["intro"])
	if m["id"] == "final":
		var sd = Vector3(-d.z, 0, d.x)
		specs.append(["mariana", s + sd * 2.4 + d * 0.8, s])
		beats = beats + _tag_beats(StoryData.beats("m8_end_peace"), "final_paz")
	return await _scene(beats, specs, ["moisex", giver], null, {}, reuse)


## Escena junto a una banqueta (jefes, deudores): los personajes quedan a lo largo de la
## acera y la cámara se coloca del lado de la calle.
func _side_scene(beats: Array, id: String, npc_pos: Vector3, reuse := {}, vars := {}) -> Dictionary:
	var c = game.block_center_at(npc_pos)
	var out = Vector3(npc_pos.x - c.x, 0, npc_pos.z - c.z)
	if out.length() < 0.1:
		out = Vector3(1, 0, 0)
	out = out.normalized()
	var t = Vector3(-out.z, 0, out.x)
	var pp = game.player.global_position
	if t.dot(Vector3(pp.x - npc_pos.x, 0, pp.z - npc_pos.z)) < 0.0:
		t = -t
	var mp = npc_pos + t * 2.8
	var specs = [[id, npc_pos, mp], ["moisex", mp, npc_pos]]
	return await _scene(beats, specs, ["moisex", id], out, vars, reuse)


## Llamada/escena breve: Moisex solo, con la cámara en una dirección despejada.
func _phone(key: String, vars := {}) -> void:
	if key == "":
		return
	var p = game.player
	var beats = StoryData.beats(key)
	if beats.is_empty():
		return
	if p.in_car != null and p.in_car.get("is_heli") == true:
		for b in beats:
			if b.has("text"):
				game.msg(str(b["text"]), 4.0)
				break
		return
	var pos = p.global_position
	if p.in_car != null:
		pos = p.in_car.global_position + p.in_car.global_transform.basis.x * 3.4
		pos.y = p.in_car.global_position.y
	var dv = _clear_dir(pos)
	var specs = [["moisex", pos, pos + dv]]
	await _scene(beats, specs, ["moisex"], null, vars)


func _clear_dir(origin: Vector3) -> Vector3:
	var best = Vector3(0, 0, 1)
	var best_d = -1.0
	var space = game.get_world_3d().direct_space_state
	var from = origin + Vector3(0, 1.6, 0)
	var ex = [game.player.get_rid()]
	if game.player.in_car != null:
		ex.append(game.player.in_car.get_rid())
	for i in 8:
		var a = TAU * float(i) / 8.0
		var dv = Vector3(sin(a), 0, cos(a))
		var q = PhysicsRayQueryParameters3D.create(from, from + dv * 4.5)
		q.exclude = ex
		var hit = space.intersect_ray(q)
		var dd = 4.5
		if not hit.is_empty():
			dd = from.distance_to(hit["position"])
		if dd > best_d:
			best_d = dd
			best = dv
	return best


# ---------------------------------------------------------------- misión 1: El Primer Favor
func _begin_deliver() -> void:
	if run_flags.has("adelanto"):
		active_t -= 30.0
	if run_flags.has("desafio"):
		active["reward"] = 500
	dest_pos = game.node_pos(Vector2i(3, 6))
	step = 0
	_make_dest(dest_pos, Color(1.0, 0.6, 0.15))


func _update_deliver() -> void:
	var d = _flat_dist(_ppos(), dest_pos)
	if step == 0:
		_obj("Recoge el paquete en la bodega del sur (naranja)  (%d m)  ·  %s" % [int(d), _clock(active_t)])
		if d < END_R:
			step = 1
			game.msg("Paquete recogido. Llévalo al punto verde.", 3.0)
			dest_pos = game.node_pos(Vector2i(6, 5))
			_make_dest(dest_pos, Color(0.3, 1.0, 0.4))
		return
	_obj("Lleva el paquete al punto verde  (%d m)  ·  %s" % [int(d), _clock(active_t)])
	if d < END_R:
		_complete()


# ---------------------------------------------------------------- misión 2: Trabajo Sucio
func _begin_kill() -> void:
	guards = []
	boss_scene_done = false
	if is_instance_valid(target_npc) and target_npc.mode != "dead":
		pass  # reintento: el jefe sigue vivo, lo reutilizamos
	else:
		var c = game.block_center(5, 1)  # base de una banda rival
		target_npc = game.spawn_faction("rival", c, false, 10.0, c + Vector3(game.RING, 0, 0))
		target_npc.set_model("personaje 1.glb")
		target_npc.health = 200.0 if run_flags.has("m2_loud") else 160.0
		var n = 5 if run_flags.has("m2_loud") else (2 if run_flags.has("m2_quiet") else 3)
		for i in n:
			var g = game.spawn_faction("rival", c, false, 14.0, game.ring_point(c, 40.0 + float(i) * 55.0))
			guards.append(g)
	if run_flags.has("m2_loud"):
		active["reward"] = 1300
	_make_dest(target_npc.global_position, Color(1.0, 0.2, 0.2))


func _update_kill() -> void:
	if not is_instance_valid(target_npc):
		_fail("El objetivo desapareció")
		return
	_move_dest(target_npc.global_position)
	var d = _flat_dist(_ppos(), target_npc.global_position)
	_obj("Elimina al Cholo, jefe de la banda rival  (%d m)" % int(d))
	if target_npc.mode == "dead":
		_complete()
		return
	if not boss_scene_done and d < 24.0:
		boss_scene_done = true
		_boss_scene()


func _boss_scene() -> void:
	busy = true
	var bp = target_npc.global_position
	target_npc.visible = false
	await _side_scene(StoryData.beats("m2_boss"), "cholo", bp)
	if is_instance_valid(target_npc):
		target_npc.visible = true
		target_npc.mode = "chase"
		target_npc.alert_t = 14.0
		game.alert_faction("rival", target_npc.global_position, 80.0)
		for g in guards:
			if is_instance_valid(g) and g.mode != "dead":
				g.mode = "chase"
				g.alert_t = 14.0
	busy = false


# ---------------------------------------------------------------- misión 3: Un Coche Prestado
func _begin_steal() -> void:
	if not (is_instance_valid(target_car) and not target_car.dead):
		var pos = game.node_pos(Vector2i(4, 5)) + Vector3(game.LANE, 0, -30.0)
		target_car = game.spawn_parked_at(pos, 0.0, Color(0.9, 0.05, 0.05), true)
	step = 0
	_make_dest(target_car.global_position, Color(0.3, 0.6, 1.0))


func _update_steal(p) -> void:
	if not is_instance_valid(target_car) or target_car.dead:
		_fail("Destruyeron el coche")
		return
	var in_it = p.in_car == target_car
	if step == 0:
		_move_dest(target_car.global_position)
		var d = _flat_dist(_ppos(), target_car.global_position)
		_obj("Roba el deportivo rojo  (%d m)" % int(d))
		if in_it:
			step = 1
			game.add_heat(STEAL_HEAT)
			game.msg("¡Lo tienes! Llévalo al punto de entrega", 3.0)
			dest_pos = game.node_pos(Vector2i(6, 6))
			_move_dest(dest_pos)
		return
	if not in_it:
		_move_dest(target_car.global_position)
		_obj("Vuelve al deportivo rojo")
		return
	_move_dest(dest_pos)
	var dd = _flat_dist(target_car.global_position, dest_pos)
	_obj("Llévalo al punto azul  (%d m)" % int(dd))
	if dd < END_R:
		_complete()


# ---------------------------------------------------------------- misión 4: Cobro de Deuda (nueva)
func _begin_collect() -> void:
	for a in debtors:
		if is_instance_valid(a):
			a.queue_free()
	debtors = []
	debt_i = 0
	var spots = [[Vector2i(1, 2), 90.0, "Don Chuy"], [Vector2i(5, 4), 30.0, "La Güera"], [Vector2i(2, 5), 150.0, "Memo"]]
	for s in spots:
		var c = game.block_center(s[0].x, s[0].y)
		var pos = game.ring_point(c, s[1])
		var a = game.cutscene.spawn_actor("deudor", pos + Vector3(0, 0.06, 0))
		if a != null:
			a.display_name = s[2]
			a.show_tag(s[2], Color(1.0, 0.9, 0.5))
			a.face_point(c + Vector3(0, 0, 0) + (pos - c) * 3.0)
			debtors.append(a)
	_next_debtor()


func _next_debtor() -> void:
	if debt_i >= debtors.size():
		return
	var a = debtors[debt_i]
	_make_dest(a.global_position, Color(0.9, 0.8, 0.2))


func _update_collect() -> void:
	if debt_i >= debtors.size():
		_complete()
		return
	var a = debtors[debt_i]
	if not is_instance_valid(a):
		_fail("El deudor desapareció")
		return
	var d = _flat_dist(_ppos(), a.global_position)
	_obj("Cobra la deuda %d de %d: %s  (%d m)" % [debt_i + 1, debtors.size(), a.display_name, int(d)])
	if d < 4.5 and game.player.in_car == null:
		_debtor_scene()
	elif d < 4.5:
		lbl_obj.text = Hints.fmt("[ Cobro de Deuda ]   Bájate del vehículo ({interact}) para hablar con %s") % a.display_name


func _debtor_scene() -> void:
	busy = true
	var a = debtors[debt_i]
	var key = ["m4_debtor_a", "m4_debtor_b", "m4_debtor_c"][debt_i]
	await _side_scene(StoryData.beats(key), "deudor", a.global_position, {"deudor": a})
	if is_instance_valid(a):
		a.show_tag(a.display_name + " (listo)", Color(0.6, 0.9, 0.6))
	debt_i += 1
	_next_debtor()
	if debt_i >= debtors.size():
		_clear_dest()
	busy = false


# ---------------------------------------------------------------- misión 5: La Emboscada (nueva)
func _begin_defend() -> void:
	wave = 0
	wave_npcs = []
	wave_wait = 3.0
	defend_center = active["start"]
	_make_dest(defend_center, Color(1.0, 0.3, 0.3))


func _spawn_wave(count: int) -> void:
	var cs = []
	for dx in [-1, 0]:
		for dz in [-1, 0]:
			cs.append(game.block_center(3 + dx, 1 + dz))
	for i in count:
		var c = cs[i % cs.size()]
		var n = game.spawn_faction("rival", c, false, 10.0, game.ring_point(c, randf() * 8.0 * game.RING))
		n.mode = "chase"
		n.alert_t = 14.0
		wave_npcs.append(n)


func _wave_alive() -> int:
	var k = 0
	for n in wave_npcs:
		if is_instance_valid(n) and n.mode != "dead":
			k += 1
	return k


func _update_defend(delta) -> void:
	var p = game.player
	var d = _flat_dist(_ppos(), defend_center)
	if d > 110.0:
		_fail("Abandonaste la zona")
		return
	wave_realert -= delta
	if wave_realert <= 0.0:
		wave_realert = 2.0
		for n in wave_npcs:
			if is_instance_valid(n) and n.mode == "wander":
				n.mode = "chase"
				n.alert_t = 14.0
	if wave_wait > 0.0:
		wave_wait -= delta
		_obj("Prepárate… oleada %d de 3 en %d s" % [wave + 1, int(wave_wait) + 1])
		if wave_wait <= 0.0:
			wave += 1
			if wave == 3:
				_wave3_scene()
			else:
				_spawn_wave([0, 4, 6][wave])
				game.msg("¡Oleada %d de 3!" % wave, 3.0)
		return
	var alive = _wave_alive()
	_obj("Resiste la emboscada · oleada %d de 3 · enemigos: %d" % [wave, alive])
	if alive == 0 and wave > 0:
		if wave >= 3:
			_complete()
		else:
			wave_wait = 5.0
			game.msg("Oleada superada. Respira…", 3.0)
	if p.dead:
		_fail("Moriste")


func _wave3_scene() -> void:
	busy = true
	var s = defend_center + Vector3(0, 0.06, 0)
	var rp = s + Vector3(8.0, 0, 0)
	var pp = game.player.global_position
	var mp = Vector3(pp.x, 0.06, pp.z)
	if mp.distance_to(rp) < 4.0 or mp.distance_to(rp) > 14.0:
		mp = s + Vector3(-1.5, 0, 0)
	await _scene(StoryData.beats("m5_wave3"), [["riven", rp, mp], ["moisex", mp, rp]], ["moisex", "riven"])
	_spawn_wave(6)
	var boss = game.spawn_faction("rival", defend_center, false, 10.0, rp)
	boss.health = 140.0
	boss.mode = "chase"
	boss.alert_t = 14.0
	wave_npcs.append(boss)
	game.msg("¡La Riven y su gente atacan!", 3.0)
	busy = false


# ---------------------------------------------------------------- misión 6: Vuelo Nocturno (nueva)
func _begin_heli() -> void:
	step = 0
	dest_pos = Vector3(440.0, 0.0, -430.0)
	_make_dest(dest_pos, Color(0.7, 0.4, 1.0))


func _update_heli(p) -> void:
	var d = _flat_dist(_ppos(), dest_pos)
	var in_heli = p.in_car != null and p.in_car.get("is_heli") == true
	if step == 0:
		_obj(Hints.fmt("Sube al helicóptero del parque ({interact}) y vuela a Los Pinos"))
		if in_heli:
			step = 1
			game.msg("Vuela al punto morado, en Los Pinos (noreste)", 4.0)
		return
	if in_heli:
		_obj("Vuela a Los Pinos y aterriza  (%d m)" % int(d))
		return
	if d < 45.0:
		_complete()
	else:
		step = 0
		game.msg("Bajaste lejos del destino. Vuelve a subir al helicóptero.", 3.0)


# ---------------------------------------------------------------- misión 7: Carrera (nueva)
func _begin_race() -> void:
	step = 0
	race_cps = [Vector2i(5, 6), Vector2i(2, 6), Vector2i(1, 3), Vector2i(2, 1), Vector2i(5, 1), Vector2i(6, 3)]
	_make_dest(game.node_pos(race_cps[0]), Color(1.0, 0.55, 0.1))


func _update_race(p) -> void:
	if step >= race_cps.size():
		_complete()
		return
	var cp = game.node_pos(race_cps[step])
	var in_car = p.in_car != null and p.in_car.get("is_heli") != true
	var d = _flat_dist(_ppos(), cp)
	if not in_car:
		_obj("Consigue un coche  ·  %s" % _clock(active_t))
		return
	_obj("Punto %d de %d  (%d m)  ·  %s" % [step + 1, race_cps.size(), int(d), _clock(active_t)])
	if d < 12.0:
		step += 1
		game.play_at(game.sounds["pickup"], cp, 0.0, 10.0)
		if step < race_cps.size():
			_make_dest(game.node_pos(race_cps[step]), Color(1.0, 0.55, 0.1))
		else:
			_clear_dest()


# ---------------------------------------------------------------- misión 8: Deuda de Sangre (final)
func _begin_final() -> void:
	flags["ending"] = "paz" if run_flags.has("final_paz") else "sangre"
	if run_flags.has("final_paz"):
		active["reward"] = 1000
		_complete()
		return
	var s = active["start"] + Vector3(0, 0.06, 0)
	var c = game.block_center(game.PARK.x, game.PARK.y)
	target_npc = game.spawn_faction("rival", c, true, 10.0, s + Vector3(0, 0, 7.0))
	target_npc.set_model("tornillo.glb")
	target_npc.health = 260.0
	target_npc.mode = "chase"
	target_npc.alert_t = 20.0
	guards = []
	for i in 4:
		var g = game.spawn_faction("rival", c, true, 14.0, s + Vector3(-9.0 + 6.0 * float(i), 0, 12.0))
		g.mode = "chase"
		g.alert_t = 20.0
		guards.append(g)
	active["reward"] = 3000
	_make_dest(target_npc.global_position, Color(1.0, 0.2, 0.2))


func _update_final() -> void:
	if not is_instance_valid(target_npc):
		_fail("El objetivo desapareció")
		return
	_move_dest(target_npc.global_position)
	var d = _flat_dist(_ppos(), target_npc.global_position)
	_obj("Termina con Don Tornillo  (%d m)" % int(d))
	if target_npc.mode == "chase":
		target_npc.alert_t = 20.0
	if target_npc.mode == "dead":
		_complete()


# ---------------------------------------------------------------- final de misión
func _complete() -> void:
	var m = active
	busy = true
	m["done"] = true
	game.add_money(m["reward"])
	game.msg("Misión completada: %s (+$%d)" % [m["title"], m["reward"]], 4.0)
	_banner("MISIÓN COMPLETADA", Color(0.4, 1.0, 0.4), "+$%d" % m["reward"])
	game.play_at(game.sounds["pickup"], _ppos(), 0.0, 10.0)
	var id = m["id"]
	var key = m["done_key"]
	if id == "final" and flags.get("ending", "") == "sangre":
		key = "m8_end_blood"
	var vars = {}
	if id == "collect":
		if run_flags.has("duro"):
			vars["resumen"] = "Cobraste fuerte; algunos quedaron asustados, y eso llega a mis oídos."
		elif run_flags.has("piedad"):
			vars["resumen"] = "Hubo clemencia por ahí. No te acostumbres."
		else:
			vars["resumen"] = "Todo en orden y sin escándalos."
	_end()
	_refresh_zones(true)
	await _phone(key, vars)
	if id == "final":
		_banner("FIN DEL CAPÍTULO 1", Color(1.0, 0.85, 0.1), "Deuda de Sangre")
	busy = false


func _fail(reason: String) -> void:
	game.msg("Misión fallida: %s" % reason, 4.0)
	_banner("MISIÓN FALLIDA", Color(1.0, 0.25, 0.25), reason)
	_end()
	_refresh_zones(false)  # la zona vuelve a aparecer para reintentar


func _cleanup_extras() -> void:
	for a in debtors:
		if is_instance_valid(a):
			a.queue_free()
	debtors = []


func _end() -> void:
	_clear_dest()
	_cleanup_extras()
	active = null
	step = 0
	cooldown = RETRY_DELAY
	lbl_obj.text = ""


# ---------------------------------------------------------------- marcadores y UI
func _make_dest(pos: Vector3, col: Color) -> void:
	_clear_dest()
	dest_marker = [pos, col, "mission"]
	game.markers.append(dest_marker)
	dest_pillar = _pillar(pos, END_R * 0.6, col)


func _move_dest(pos: Vector3) -> void:
	if dest_marker != null:
		dest_marker[0] = pos
	if dest_pillar != null and is_instance_valid(dest_pillar):
		dest_pillar.global_position = pos + Vector3(0, 30.0, 0)


func _clear_dest() -> void:
	if dest_marker != null:
		var i = game.markers.find(dest_marker)
		if i >= 0:
			game.markers.remove_at(i)
		dest_marker = null
	if dest_pillar != null and is_instance_valid(dest_pillar):
		dest_pillar.queue_free()
	dest_pillar = null


func _pillar(pos: Vector3, radius: float, col: Color) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 60.0
	cm.radial_segments = 20
	mi.mesh = cm
	var mt = StandardMaterial3D.new()
	mt.albedo_color = Color(col.r, col.g, col.b, 0.28)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(mi)
	mi.global_position = pos + Vector3(0, 30.0, 0)
	return mi


func _obj(text: String) -> void:
	lbl_obj.text = "[ %s ]   %s" % [active["title"], text]


func _banner(text: String, col: Color, sub := "") -> void:
	lbl_banner.text = text
	if sub != "":
		lbl_banner.text += "\n" + sub
	lbl_banner.add_theme_color_override("font_color", col)
	lbl_banner.modulate.a = 1.0
	if banner_tw != null:
		banner_tw.kill()
	banner_tw = create_tween()
	banner_tw.tween_interval(2.5)
	banner_tw.tween_property(lbl_banner, "modulate:a", 0.0, 1.0)


func _label(fsize: int, col: Color) -> Label:
	var l = Label.new()
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func _place(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox + w
	c.offset_bottom = oy + h


# ---------------------------------------------------------------- utilidades
func _ppos() -> Vector3:
	var p = game.player
	if p.in_car != null:
		return p.in_car.global_position
	return p.global_position


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _clock(t: float) -> String:
	var s = maxi(0, int(t))
	return "%02d:%02d" % [s / 60, s % 60]
