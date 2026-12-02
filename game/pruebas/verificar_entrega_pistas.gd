extends SceneTree
## Todas las combinaciones visuales y la entrega después de bajar del coche.
var game
var p
var m
var checks=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("PISTAS ","OK " if valid else "FALLO ",label)
func settle():
	for i in 3:await process_frame
func freeze():
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	p.set_physics_process(false);m.input_locked=false;m.unlock_at=0
func run():
	seed(21112026)
	game=load("res://main.tscn").instantiate();root.add_child(game)
	for i in 12:await process_frame
	game.set_process(false);game.set_physics_process(false);game.menu.state="play";game.menu.root.hide();game._start_game()
	p=game.player;m=game.misiones;m.set_process(false);p.health=100000;freeze()
	for paint in 4:
		for body in 3:
			m.restore({});await settle();freeze()
			var slot=(paint+body)%3
			var choices=[]
			var decoy=0
			for i in 3:
				if i==slot:choices.append({"pintura":paint,"modelo":body})
				elif decoy==0:choices.append({"pintura":paint,"modelo":(body+1)%3});decoy+=1
				else:choices.append({"pintura":(paint+1)%4,"modelo":body})
			var context={"candidatos":choices,"correcto":slot,"pistas":{"pintura":paint,"modelo":body},"color":m.extra.COLORS[paint].nombre,"carroceria":m.extra.BODY_HINTS[body]}
			m._accept("llaves","sin_foto",context);freeze();await settle()
			verify("tres candidatos color %d carroceria %d"%[paint,body],m.active_id=="llaves" and m.extra.cars.size()==3)
			if m.extra.cars.size()!=3:continue
			var car=m.extra.cars[slot]
			verify("auto 3D coincide con las dos pistas",m.extra._candidate_matches(car) and car.variant==body and car.body_mat.albedo_color.is_equal_approx(m.extra.COLORS[paint].color))
			verify("ambos señuelos son diferentes del pedido",not m.extra._candidate_matches(m.extra.cars[(slot+1)%3]) and not m.extra._candidate_matches(m.extra.cars[(slot+2)%3]))
			m.has_keys=true;m.extra.unlock_cars();p._enter_car(car);car.set_physics_process(false)
			car.global_position=m.Data.DEFINITIONS.llaves.entrega;car.speed=2.0;m._update_objective()
			verify("auto en movimiento no se entrega",m.phase!="volver")
			p._exit_car();car.speed=0.0;m._update_objective()
			verify("auto correcto se entrega despues de bajar",p.in_car==null and m.phase=="volver" and not m.extra.checked.has(slot))
			var saved=m.serialize();saved.extra.correcto=(slot+1)%3
			m.restore(saved);freeze();await settle()
			verify("pistas conservan respuesta con indice viejo",m.extra.correct_index==slot and m.extra.clue_spec==context.pistas)
			m._update_objective()
			verify("cargar auto entregado permite cobrar",m.phase=="volver")
			var legacy=m.serialize();legacy.extra.erase("pistas");m.restore(legacy);freeze();await settle()
			verify("partida anterior sin campo nuevo sigue cargando",m.extra.correct_index==slot and m.extra.clue_text().contains(m.extra.COLORS[paint].nombre.capitalize()))
	# El cierre paga una sola vez y no revela el candidato con marcas.
	verify("candidatos siguen sin etiquetas de respuesta",m.extra.cars.all(func(c):return c.find_children("*","Label3D",true,false).is_empty()))
	var before=game.money;m._start_cinematic("llaves",true,false);m.director._finish(true);m._cinematic_finished(true)
	verify("cobro unico tras entrega correcta",game.money==before+3200 and m.active_id.is_empty())
	print("RESULTADO_ENTREGA_PISTAS ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"combinaciones":12}))
	m.restore({});paused=false
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await settle();quit(0 if failures.is_empty() else 1)
