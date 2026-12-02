extends RefCounted
## Estado y objetivos de los tres encargos adicionales. Sólo se crean al aceptar una variante.
const Data = preload("res://misiones/encargos.gd")
const Locations = preload("res://misiones/locaciones.gd")
const CargoTruck = preload("res://cargo_truck.gd")
const Hints = preload("res://input_hints.gd")
const COLORS = [
	{"nombre":"azul", "color":Color("285ec9")},
	{"nombre":"rojo", "color":Color("b8282e")},
	{"nombre":"verde", "color":Color("2e8050")},
	{"nombre":"blanco", "color":Color("c8cbd0")}]
const BODIES = ["sedán", "cupé", "SUV"]
const BODY_HINTS = ["sedán sin alerón", "cupé con alerón trasero", "SUV alto de carrocería cuadrada"]
const TARGET_NAMES = ["El Cobrador", "La Sombra", "El Contador"]
const TARGET_POSITIONS = [Vector3(0,0.08,13), Vector3(8,0.08,-11), Vector3(9,0.08,15)]
const CAR_POSITIONS = [Vector3(-9,0.08,-13), Vector3(0,0.08,-13), Vector3(9,0.08,-13)]
var system
var game
var clock: Label
var packages: Node3D
var courier: Node3D
var cargo_car: Node3D
var delivery_zone: Node3D
var delivery_label: Label3D
var target_sites: Array[int] = []
var legacy_cargo_delivered = false
var legacy_target_layout = false
var time_remaining = 0.0
var warned = false
var specs: Array = []
var clue_spec: Dictionary = {}
var correct_index = -1
var checked: Array[int] = []
var cars: Array = []
var targets: Array = []
var targets_down: Array[bool] = []
var failure_reason = ""
var run_id = 0

func _init(owner):
	system = owner
	game = owner.game

func build_overlay(parent: CanvasLayer):
	clock = Label.new()
	parent.add_child(clock)
	clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	clock.offset_left=-392
	clock.offset_right=-16
	clock.offset_top=146
	clock.offset_bottom=186
	clock.add_theme_font_size_override("font_size", 28)
	clock.add_theme_color_override("font_shadow_color", Color.BLACK)
	clock.add_theme_constant_override("shadow_offset_x", 2)
	clock.add_theme_constant_override("shadow_offset_y", 2)
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock.hide()

func is_variant(id: String) -> bool:
	return not system.active_id.is_empty() and system.active_variant == id

func prepare_context(id: String, variant: String) -> Dictionary:
	if id != "llaves" or variant != "sin_foto": return {}
	var paint = game.rng.randi_range(0, COLORS.size() - 1)
	var body = game.rng.randi_range(0, BODIES.size() - 1)
	var correct = game.rng.randi_range(0, 2)
	var choices = []
	var decoy = 0
	for i in 3:
		if i == correct: choices.append({"pintura": paint, "modelo": body})
		elif decoy == 0:
			choices.append({"pintura": paint, "modelo": (body + 1) % BODIES.size()})
			decoy += 1
		else: choices.append({"pintura": (paint + 1) % COLORS.size(), "modelo": body})
	return {"candidatos": choices, "correcto": correct, "pistas":{"pintura":paint,"modelo":body}, "color": COLORS[paint]["nombre"], "carroceria": BODY_HINTS[body]}

func configure(context: Dictionary, saved := false) -> bool:
	run_id += 1
	failure_reason = ""
	warned = bool(context.get("aviso", false))
	if is_variant("ultimo_envio"):
		legacy_cargo_delivered = saved and system.phase == "entregar" and not context.has("camioneta")
		if saved and not context.has("tiempo"):
			failure_reason = "Falta el tiempo guardado del encargo. Vuelve con Zen."
			return false
		time_remaining = clampf(float(context.get("tiempo", Data.VARIANTS["zen"]["limite_segundos"])), 0.0, Data.VARIANTS["zen"]["limite_segundos"])
		if time_remaining <= 0.0 and system.phase != "volver":
			failure_reason = "El contacto de Zen ya se fue de la ciudad."
			return false
	if is_variant("sin_foto"):
		if context.is_empty() and not saved: context = prepare_context("llaves", "sin_foto")
		var source = context.get("candidatos", [])
		if not source is Array or source.size() != 3:
			failure_reason = "No se pudieron recuperar las pistas del auto. Pide de nuevo el encargo."
			return false
		correct_index = int(context.get("correcto", -1))
		specs = source.duplicate(true)
		for spec in specs:
			if not spec is Dictionary: return _bad_car_data()
			if int(spec.get("pintura", -1)) not in range(COLORS.size()) or int(spec.get("modelo", -1)) not in range(BODIES.size()): return _bad_car_data()
		# Las pistas son la respuesta persistente. El número de un candidato puede
		# cambiar al restaurar una partida; nunca debe invalidar el auto descrito.
		var saved_clue = context.get("pistas",{})
		if saved_clue is Dictionary and saved_clue.has("pintura") and saved_clue.has("modelo"):
			clue_spec={"pintura":int(saved_clue.pintura),"modelo":int(saved_clue.modelo)}
		elif correct_index in range(3):clue_spec=specs[correct_index].duplicate()
		else:return _bad_car_data()
		var matches = []
		for i in specs.size():
			if specs[i] == clue_spec: matches.append(i)
		if matches.size()!=1:return _bad_car_data()
		correct_index=matches[0]
		checked.clear()
		for value in context.get("descartados", []):
			var i = int(value)
			if i in range(3) and i != correct_index and not checked.has(i): checked.append(i)
	if is_variant("lista_negra"):
		target_sites.clear()
		legacy_target_layout = saved and not context.has("zonas")
		var zones = context.get("zonas", [])
		if zones is Array and zones.size() == 3 and zones.has(0) and zones.has(1) and zones.has(2):
			for zone in zones: target_sites.append(int(zone))
		else:
			for i in 3: target_sites.append((system.site_index + i) % 3)
		targets_down.clear()
		var down = context.get("bajas", [])
		for i in 3: targets_down.append(bool(down[i]) if i < down.size() else false)
	return true

func _bad_car_data() -> bool:
	failure_reason = "Las pistas del auto no son válidas. Pide de nuevo el encargo."
	return false

func spawn(saved: Dictionary) -> bool:
	if is_variant("ultimo_envio"):
		if system.phase != "volver":
			if not _spawn_cargo(saved.get("camioneta", {})): return false
			courier = system._make_contact("contacto_zen", Data.VARIANTS["zen"]["entrega"], "Contacto de Zen · última salida", Data.DEFINITIONS["zen"]["color"])
			courier.add_to_group("mission_critical")
			_build_delivery_zone()
	elif is_variant("sin_foto"):
		var states = saved.get("autos", [])
		var yaw = float(Locations.get_site("llaves", system.site_index)["giro"])
		for i in 3:
			var state = states[i] if i < states.size() and states[i] is Dictionary else {}
			if bool(state.get("muerto", false)):
				cars.append(null)
				if i == correct_index:
					failure_reason = "El auto que pidió El Llaves quedó destruido."
					return false
				continue
			var preferred = state.get("pos", Locations.point("llaves", system.site_index, CAR_POSITIONS[i]))
			var rotation = float(state.get("giro", yaw))
			var available = system._free_car_position(preferred, rotation)
			if available == null:
				failure_reason = "No hay espacio para uno de los autos. Libera el patio y pide el encargo de nuevo."
				return false
			var car = game.CarScript.new()
			car.variant_override = int(specs[i]["modelo"])
			car.setup(COLORS[int(specs[i]["pintura"])]["color"], game)
			game.add_child(car)
			car.global_position = available
			car.rotation.y = rotation
			car.health = clampf(float(state.get("salud", 100.0)), 1.0, 100.0)
			car.no_enter = not system.has_keys
			car.add_to_group("mission_critical")
			car.set_meta("mission_candidate_index", i)
			car.set_meta("keep_mission_color", true)
			car.set_meta("radio_enabled", bool(state.get("radio", false)))
			cars.append(car)
		if not system.has_keys: system._make_keys()
	elif is_variant("lista_negra") and system.phase != "volver":
		var states = saved.get("objetivos", [])
		for i in 3:
			if targets_down[i]:
				targets.append(null)
				continue
			var state = states[i] if i < states.size() and states[i] is Dictionary else {}
			var pos = Locations.objective("carnicero", target_sites[i])
			var target = system._spawn_guard([pos, pos + Vector3(1.8, 0, 0)])
			target.set_meta("mission_zone_index", target_sites[i])
			target.set_model(system.TARGET_MODELS[(system.target_model_index + i) % system.TARGET_MODELS.size()])
			target.global_position = pos if legacy_target_layout else state.get("pos", pos)
			target.health = clampf(float(state.get("salud", 130.0)), 1.0, 130.0)
			system._label_3d(target, TARGET_NAMES[i] + " · objetivo", Data.DEFINITIONS["carnicero"]["color"], 2.1)
			targets.append(target)
	return true

func _spawn_cargo(state: Dictionary) -> bool:
	if bool(state.get("muerto", false)):
		failure_reason = "El camión y la carga quedaron destruidos. Vuelve con Zen."
		return false
	var yaw = float(Locations.get_site("zen", system.site_index)["giro"])
	var preferred = state.get("pos", Locations.objective("zen", system.site_index))
	# Migrar entregas a pie antiguas conservando el plazo restante.
	if legacy_cargo_delivered:
		preferred = game.player.global_position + Vector3(5, 0, 0)
		preferred.y = 0.10
	var available = system._free_car_position(preferred, float(state.get("giro", yaw)), Vector3(2.6,2.35,6.2))
	if available == null and legacy_cargo_delivered:
		for offset in [Vector3(-5,0,0),Vector3(0,0,5),Vector3(0,0,-5)]:
			var nearby = game.player.global_position + offset
			nearby.y = 0.10
			available = system._free_car_position(nearby, yaw, Vector3(2.6,2.35,6.2))
			if available != null: break
	if available == null and legacy_cargo_delivered:
		available = system._free_car_position(Locations.objective("zen", system.site_index), yaw, Vector3(2.6,2.35,6.2))
	if available == null:
		failure_reason = "No hay espacio para el camión. Libera el paso y vuelve con Zen."
		return false
	cargo_car = CargoTruck.new()
	cargo_car.variant_override = 2
	cargo_car.setup(Color("364743"), game)
	game.add_child(cargo_car)
	cargo_car.name = "CamionDeZen"
	cargo_car.global_position = available
	cargo_car.rotation.y = float(state.get("giro", yaw))
	cargo_car.health = clampf(float(state.get("salud", cargo_car.max_health)), 1.0, cargo_car.max_health)
	cargo_car.no_enter = system.phase == "objetivo"
	cargo_car.add_to_group("mission_critical")
	cargo_car.set_meta("radio_enabled", bool(state.get("radio", false)))
	var bundles = Node3D.new()
	bundles.name = "CargaDeZen"
	cargo_car.add_child(bundles)
	# Cuatro cajas sobre un palé que descansa en el piso real del modelo.
	var floor_height: float = game.SupplyModels.cargo_bed_height()
	bundles.set_meta("floor_height",floor_height)
	bundles.set_meta("crate_count",4)
	game.add_box(bundles,Vector3(0,floor_height+0.045,1.60),Vector3(1.60,0.09,1.90),game.mat(Color("685039")),false)
	for x in [-0.40,0.40]:
		for z in [1.20,2.00]:
			var crate=game.add_box(bundles,Vector3(x,floor_height+0.30,z),Vector3(0.68,0.42,0.62),game.mat(Color("8c8067")),false)
			crate.set_meta("cargo_crate",true)
			game.add_box(bundles,Vector3(x,floor_height+0.515,z),Vector3(0.10,0.010,0.63),game.mat(Color("c3b99b")),false)
	return true

func _build_delivery_zone():
	delivery_zone=Node3D.new()
	delivery_zone.name="EntregaDelCamion"
	game.add_child(delivery_zone)
	delivery_zone.global_position=Data.VARIANTS["zen"]["estacionamiento"]
	var paint=game.mat(Color("78d9ba"),0.8,0.0,true)
	for z in [-1.85,1.85]: game.add_box(delivery_zone,Vector3(0,0.025,z),Vector3(10.8,0.025,0.09),paint,false)
	for x in [-5.4,5.4]: game.add_box(delivery_zone,Vector3(x,0.025,0),Vector3(0.09,0.025,3.8),paint,false)
	for x in [-4.7,4.7]: game.add_box(delivery_zone,Vector3(x,0.026,0),Vector3(0.09,0.025,1.1),paint,false)
	delivery_label=system._label_3d(delivery_zone,"ENTREGA · ESTACIONA EL CAMIÓN",Color("b2f0d1"),1.0)
	delivery_label.visibility_range_end=90.0

func _cargo_at_dropoff() -> bool:
	if not is_instance_valid(cargo_car) or cargo_car.dead: return false
	var relative: Vector3=cargo_car.global_position-Data.VARIANTS["zen"]["estacionamiento"]
	return absf(relative.x)<5.1 and absf(relative.z)<2.1 and absf(relative.y)<1.5 and absf(cargo_car.speed)<1.0

func guard_layout() -> Array:
	var layout = []
	if is_variant("lista_negra"):
		for zone in target_sites:
			var posts = Locations.guard_posts("carnicero", zone)
			for i in [0, 1]: layout.append({"zona": zone, "puntos": posts[i]})
	elif is_variant("ultimo_envio"):
		for points in Locations.guard_posts("zen", system.site_index): layout.append({"zona": system.site_index, "puntos": points})
		for x in [-5, 5]:
			var pos = Locations.point("zen", system.site_index, Vector3(x,0.08,7))
			layout.append({"zona": system.site_index, "puntos": [pos, pos + Vector3(0,0,2)]})
	return layout

func guard_states(saved: Array) -> Array:
	if is_variant("ultimo_envio") and (legacy_cargo_delivered or system.phase == "entregar"):
		var dead = []
		for i in 6: dead.append({"muerto": true})
		return dead
	return [] if is_variant("lista_negra") and legacy_target_layout else saved

func _letter(i: int) -> String:
	return ["A", "B", "C"][i]

func clue_text() -> String:
	if clue_spec.is_empty(): return ""
	return "Pistas: %s · %s" % [str(COLORS[int(clue_spec["pintura"])]["nombre"]).capitalize(), BODY_HINTS[int(clue_spec["modelo"])]]

func _candidate_matches(car) -> bool:
	if not is_instance_valid(car) or car.dead or not cars.has(car) or clue_spec.is_empty():return false
	return car.variant==int(clue_spec["modelo"]) and car.body_mat.albedo_color.is_equal_approx(COLORS[int(clue_spec["pintura"])]["color"])

func _candidate_at_workshop(car) -> bool:
	if not _candidate_matches(car):return false
	var delta:Vector3=car.global_position-Data.DEFINITIONS["llaves"]["entrega"]
	return Vector2(delta.x,delta.z).length()<4.5 and absf(delta.y)<2.0 and absf(car.speed)<1.0

func advance_time(delta: float):
	if not is_variant("ultimo_envio") or system.phase not in ["objetivo", "entregar"] or not system._can_play(): return
	time_remaining = maxf(0.0, time_remaining - maxf(delta, 0.0))
	if time_remaining <= 0.0:
		system.fail("El contacto de Zen se fue de la ciudad antes de recibir los paquetes.")
	elif time_remaining <= 60.0 and not warned:
		warned = true
		game.msg("Zen: ¡Sólo queda un minuto! El contacto está por irse.", 4.0)

func refresh_clock(playing: bool):
	if clock == null: return
	clock.visible = playing and is_variant("ultimo_envio") and system.phase in ["objetivo", "entregar"]
	system.tracker_panel.position.y = 192.0 if clock.visible else 148.0
	if not clock.visible: return
	var seconds = int(ceil(time_remaining))
	clock.text = "SALIDA EN %02d:%02d" % [seconds / 60, seconds % 60]
	clock.modulate = Color("ff6256") if seconds <= 30 else Color("ffd066")

func near_interaction() -> String:
	if game.player.in_car != null: return ""
	if is_variant("ultimo_envio"):
		if system.phase == "entregar" and is_instance_valid(courier) and system._can_reach(courier): return "variant_entregar"
	if is_variant("sin_foto") and system.has_keys and system.phase != "volver":
		var nearest = -1
		var distance = 3.2
		for i in cars.size():
			if not is_instance_valid(cars[i]) or cars[i].dead: continue
			var d = game.player.global_position.distance_to(cars[i].global_position)
			if d < distance and system._can_reach(cars[i]):
				nearest = i
				distance = d
		if nearest >= 0: return "variant_revisar:" + str(nearest)
	return ""

func interaction_prompt(id: String) -> String:
	if id == "variant_entregar":
		if not _cargo_at_dropoff(): return "Estaciona el camión en el cajón marcado de la calle"
		return Hints.fmt("[{mug}] Entregar el camión y su carga")
	if id.begins_with("variant_revisar:"): return Hints.fmt("[{mug}] Revisar candidato · Usa las dos pistas")
	return ""

func interact(id: String) -> bool:
	if id != near_interaction(): return false
	if id == "variant_entregar":
		if not _cargo_at_dropoff():
			game.msg("Deja el camión detenido en el cajón marcado de la calle. Después ven a hablar conmigo.", 4.0)
			return true
		system.phase = "volver"
		cargo_car.no_enter = true
		cargo_car.get_node("CargaDeZen").hide()
		if is_instance_valid(delivery_zone): delivery_zone.hide()
		courier.queue_free()
		courier = null
		game.msg("Entrega a tiempo. El contacto ya puede irse. Vuelve con Zen para cobrar.", 5.0)
	elif id.begins_with("variant_revisar:"):
		var i = int(id.get_slice(":", 1))
		var spec = specs[i]
		game.msg("Candidato %s: color %s, carrocería %s.%s" % [_letter(i), COLORS[int(spec["pintura"])]["nombre"], BODIES[int(spec["modelo"])], " Ya fue descartado en el taller." if checked.has(i) else " Compáralo con las pistas."], 5.0)
	system._update_marker()
	return true

func unlock_cars():
	for car in cars:
		if is_instance_valid(car): car.no_enter = false

func _cargo_at_contact() -> bool:
	# Compatibilidad de llamadas; la entrega usa el cajón de la calle, no la distancia al NPC.
	return _cargo_at_dropoff()

func update_objective():
	if is_variant("ultimo_envio"):
		if system.phase == "volver": return
		if not is_instance_valid(cargo_car) or cargo_car.dead:
			system.fail("El camión y la droga quedaron destruidos. Vuelve con Zen para reintentar.")
			return
		if not is_instance_valid(courier):
			system.fail("El contacto ya no está disponible. Vuelve con Zen.")
			return
		if is_instance_valid(delivery_label):
			delivery_label.text="ESTACIONADO · HABLA CON EL CONTACTO" if _cargo_at_dropoff() else "ENTREGA · ESTACIONA EL CAMIÓN"
		if system.phase == "objetivo" and system._living_guards() == 0:
			if cargo_car.no_enter:
				cargo_car.no_enter = false
				game.msg(Hints.fmt("Zona despejada. Sube al camión [{interact}] y lleva la carga al acceso norte del parque."), 4.0)
			if game.player.in_car == cargo_car: system.phase = "entregar"
	elif is_variant("sin_foto"):
		if cars.size() != 3 or not is_instance_valid(cars[correct_index]) or cars[correct_index].dead:
			system.fail("El auto que pidió El Llaves quedó destruido. Puedes reintentar el encargo.")
			return
		var delivery = Data.DEFINITIONS["llaves"]["entrega"]
		var correct = cars[correct_index]
		# Comprobar el auto estacionado también después de bajar. Antes, salir
		# mientras acababa de detenerse impedía completar una elección correcta.
		if system.has_keys and _candidate_at_workshop(correct):
			if system.phase!="volver":
				system.phase="volver"
				game.msg(Hints.fmt("El Llaves: ¡Éste sí coincide! Baja [{interact}] y habla conmigo [{mug}] para cobrar."),5.0)
			return
		if system.phase == "volver": system.phase = "conducir"
		var i = cars.find(game.player.in_car)
		if game.player.in_car == null or i < 0: return
		if system.phase == "objetivo":
			system.phase = "conducir"
			game.add_heat(0.8)
		var current = cars[i]
		if Vector2(current.global_position.x-delivery.x,current.global_position.z-delivery.z).length()<4.5 and absf(current.global_position.y-delivery.y)<2.0 and absf(current.speed)<1.0 and system.phase!="volver":
			if _candidate_matches(current):
				system.phase = "volver"
				game.msg(Hints.fmt("El Llaves: ¡Éste sí coincide! Baja con [{interact}] y habla conmigo [{mug}] para cobrar."), 5.0)
			elif not checked.has(i):
				checked.append(i)
				game.msg("El Llaves: Éste no es. Recuerda las dos pistas; vuelve por otro. " + clue_text(), 6.0)
	elif is_variant("lista_negra") and system.phase == "objetivo":
		for i in targets.size():
			if not targets_down[i] and not is_instance_valid(targets[i]):
				system.fail("Se perdió uno de los objetivos. Vuelve con El Carnicero.")
				return
		check_elimination()

func npc_killed(npc, by_player: bool):
	if not is_variant("lista_negra") or system.phase != "objetivo": return
	var i = targets.find(npc)
	if i < 0 or targets_down[i]: return
	if not by_player:
		call_deferred("_fail_run", run_id, "Otro acabó con uno de los objetivos de la lista. Vuelve con El Carnicero.")
		return
	targets_down[i] = true
	game.msg("Objetivo eliminado: %s · %d/3" % [TARGET_NAMES[i], targets_down.count(true)], 3.0)
	check_elimination()

func _fail_run(expected: int, reason: String):
	if expected == run_id: system.fail(reason)

func check_elimination():
	if targets_down.size() == 3 and targets_down.count(true) == 3 and system.phase == "objetivo":
		system.phase = "volver"
		game.msg("Los tres objetivos fueron eliminados. Vuelve con El Carnicero para cobrar.", 4.0)

func goal() -> Variant:
	if system.phase == "volver": return system.contacts[system.active_id].global_position
	if is_variant("ultimo_envio"):
		if system.phase == "entregar":
			if _cargo_at_dropoff(): return courier.global_position if is_instance_valid(courier) else null
			if game.player.in_car == cargo_car: return Data.VARIANTS["zen"]["estacionamiento"]
		return cargo_car.global_position if is_instance_valid(cargo_car) else null
	if is_variant("sin_foto"):
		if not system.has_keys and is_instance_valid(system.key_pickup): return system.key_pickup.global_position
		var i = cars.find(game.player.in_car)
		if game.player.in_car != null and i >= 0 and not checked.has(i): return Data.DEFINITIONS["llaves"]["entrega"]
		return Locations.point("llaves", system.site_index, Vector3(0,0.08,-13))
	if is_variant("lista_negra"):
		var best = null
		var distance = INF
		for i in targets.size():
			if targets_down[i] or not is_instance_valid(targets[i]): continue
			var d = game.player.global_position.distance_squared_to(targets[i].global_position)
			if d < distance:
				best = targets[i].global_position
				distance = d
		return best
	return null

func search_zone() -> bool:
	if not is_variant("sin_foto") or not system.has_keys or system.phase == "volver": return false
	var i = cars.find(game.player.in_car)
	return game.player.in_car == null or i < 0 or checked.has(i)

func objective_text() -> String:
	if is_variant("ultimo_envio"):
		if system.phase == "entregar":
			if _cargo_at_dropoff(): return Hints.fmt("Camión estacionado. Baja [{interact}] y habla con el contacto del acceso norte [{mug}].")
			return Hints.fmt("Deja el camión en el cajón marcado de la calle, baja [{interact}] y camina hasta el contacto [{mug}].")
		if system._living_guards() == 0: return Hints.fmt("Sube al camión con la droga [{interact}]. No lo destruyas y llega antes de la salida.")
		return "Elimina a los seis guardias (%d restantes) y roba el camión con la droga." % system._living_guards()
	if is_variant("sin_foto"):
		var text = clue_text() + "\n"
		if not system.has_keys: return text + Hints.fmt("Recoge las llaves dentro de la casa [{mug}].")
		var i = cars.find(game.player.in_car)
		if game.player.in_car != null and i >= 0 and not checked.has(i): return text + "Lleva el candidato al taller y detente para comprobarlo."
		return text + Hints.fmt("Compara los tres autos. Revisa [{mug}] y entra con [{interact}].") + ("\nDescartados: %d" % checked.size() if not checked.is_empty() else "")
	if is_variant("lista_negra"):
		var names: Array[String] = []
		for i in 3:
			if not targets_down[i]: names.append(TARGET_NAMES[i])
		return "Objetivos eliminados: %d/3 · Tres zonas distintas\nFaltan: %s. Puedes elegir el orden." % [targets_down.count(true), ", ".join(names)]
	return ""

func serialize() -> Dictionary:
	if system.active_id.is_empty() or system.active_variant == "clasica": return {}
	var data = {"tiempo": time_remaining, "aviso": warned, "candidatos": specs.duplicate(true), "correcto": correct_index, "descartados": checked.duplicate(), "bajas": targets_down.duplicate(), "autos": [], "objetivos": []}
	data["pistas"]=clue_spec.duplicate()
	data["zonas"] = target_sites.duplicate()
	if is_variant("ultimo_envio"):
		data["camioneta"] = {"muerto": true} if not is_instance_valid(cargo_car) or cargo_car.dead else {"pos": cargo_car.global_position, "giro": cargo_car.rotation.y, "salud": cargo_car.health, "radio": bool(cargo_car.get_meta("radio_enabled", false))}
	for car in cars:
		if not is_instance_valid(car) or car.dead: data["autos"].append({"muerto": true})
		else: data["autos"].append({"muerto": false, "pos": car.global_position, "giro": car.rotation.y, "salud": car.health, "radio": bool(car.get_meta("radio_enabled", false))})
	for i in targets.size():
		var target = targets[i]
		if targets_down[i] or not is_instance_valid(target): data["objetivos"].append({"muerto": true})
		else: data["objetivos"].append({"pos": target.global_position, "salud": target.health})
	return data

func clear():
	run_id += 1
	var objects = [packages, courier, cargo_car, delivery_zone] + cars + targets
	if is_instance_valid(game.player.in_car) and objects.has(game.player.in_car): game.player._exit_car()
	for object in objects:
		if is_instance_valid(object) and not object.is_queued_for_deletion():
			if object is CollisionObject3D:
				object.collision_layer = 0
				object.collision_mask = 0
			object.queue_free()
	packages = null
	courier = null
	cargo_car = null
	delivery_zone = null
	delivery_label = null
	target_sites.clear()
	legacy_cargo_delivered = false
	legacy_target_layout = false
	cars.clear()
	targets.clear()
	targets_down.clear()
	specs.clear()
	clue_spec.clear()
	checked.clear()
	correct_index = -1
	time_remaining = 0.0
	if clock != null: clock.hide()
	if system.tracker_panel != null: system.tracker_panel.position.y = 148.0
