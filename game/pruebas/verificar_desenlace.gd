extends SceneTree
const Slots=preload("res://save_slots.gd")
const Aim=preload("res://enemy_aim.gd")
var game
var e
var p
var m
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("DESENLACE ","OK " if value else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func at(pos:Vector3):
	p.global_position=pos;p.velocity=Vector3.ZERO
	await physics_frame;await frames()
	game.cam_pos=pos
func interact()->bool:m.input_locked=false;return m.try_interact()
func end_scene():
	e.scene.ready_at=0;e.scene.close();await frames();e._sync()
func freeze():
	for actor in e.gang:
		if is_instance_valid(actor):actor.set_physics_process(false)
	if is_instance_valid(e.boss):e.boss.set_physics_process(false)
func alive()->int:
	return get_nodes_in_group("final_story_enemy").filter(func(n):return is_instance_valid(n) and not n.is_queued_for_deletion() and n.mode!="dead").size()
func clear_pos(pos:Vector3)->bool:
	var shape:=CapsuleShape3D.new();shape.radius=.32;shape.height=1.7
	var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.collision_mask=1
	query.transform=Transform3D(Basis(),pos+Vector3.UP*.88)
	return game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func kill(actor):
	if is_instance_valid(actor) and actor.mode!="dead":actor.take_damage(10000,p.global_position,false)
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	seed(3791)
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(18)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play";game._start_game()
	e=game.desenlace;p=game.player;m=game.misiones
	for c in [e,game.historia,game.acto_tres,game.redencion,m,game.runtime_safety]:c.set_process(false)
	p.set_physics_process(false);p.health=100000
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	verify("las últimas misiones esperan a la decisión con Mariana",not e.unlocked() and e.stage().is_empty() and not e.try_interact())
	game.historia._complete()
	var a=game.acto_tres
	a.call_received=true;a.meeting_done=true;a.moved=true;a.nickname=true;a.confronted=true;a.farewell_done=true
	a.completed={"zen":true,"llaves":true,"carnicero":true,"mudanza":true}
	game.redencion.restore({"confesion":true,"carga":true,"dejo_necios":true})
	e.restore({});e._sync()
	verify("las partidas V1.29.1 empiezan la continuación con Zen",e.stage()=="zen" and game.navigation.destination().pos.is_equal_approx(m.contacts.zen.global_position))
	await at(m.contacts.zen.global_position+Vector3(0,0,2.5))
	verify("hablar con Zen inicia su salida de la banda",interact() and e.current_scene=="zen")
	if e.current_scene!="zen":quit(1);return
	var text:=""
	for line in e.scene.lines:text+=line[1]
	verify("Zen explica que decidió irse después del carro de droga",text.contains("carro con la droga") and text.contains("Yo también quiero salirme"))
	verify("la conversación mantiene los modelos quietos",e.scene.focus.values().all(func(actor):return not actor.is_processing()))
	await end_scene()
	verify("Zen queda vivo y el mapa apunta al refugio del norte",e.zen_left and e.phase=="ir_traidores" and game.navigation.destination().pos.is_equal_approx(e.Places.entrance(true)))
	verify("no aparecen enemigos con el modelo de Zen",get_nodes_in_group("final_story_enemy").is_empty() and not m.contacts.zen.visible)
	verify("la entrada norte permite llegar a pie",clear_pos(e.Places.entrance(true)))
	await at(e.Places.entrance(true))
	verify("la llegada abre la confrontación con Llaves y Carnicero",interact() and e.current_scene=="traidores" and e.scene.focus.has_all(["llaves","carnicero","moises"]))
	text=""
	for line in e.scene.lines:text+=line[1]
	verify("la confrontación conserva el insulto y reserva la amenaza para el final",text.contains("traidor") and not text.contains("El jefe va a ir por ti"))
	await end_scene();freeze()
	verify("el combate tiene sólo a los dos traidores y sus modelos",e.phase=="traidores" and e.gang.size()==2 and e.gang[0].current_model_file=="animations tall childbase.glb" and e.gang[1].current_model_file=="nuevos/carnicero.glb")
	verify("ambos puestos quedan fuera de paredes y coberturas",e.gang.all(func(actor):return clear_pos(actor.global_position)))
	kill(e.gang[0]);e._update_traitors()
	verify("vencer sólo a Llaves no abre una escena ni completa la misión",not e.scene.active and e.gang[0].awaiting_last_words and not e.traitors_done and e.phase=="traidores")
	e.gang[1].take_damage(17,p.global_position,false)
	game.save_game(p.global_position,false,false);game._apply_save();await frames();freeze()
	verify("cargar conserva al primero vencido y la salud de Carnicero",e.zen_left and e.gang[0].awaiting_last_words and is_equal_approx(e.gang[0].health,0) and is_equal_approx(e.gang[1].health,183))
	kill(e.gang[1]);e._update_traitors();await frames()
	verify("la advertencia conjunta sólo aparece al vencer a ambos",e.current_scene=="traidores_fin" and e.scene.focus.has_all(["llaves","carnicero","moises"]) and e.gang.all(func(n):return n.awaiting_last_words))
	await end_scene();e._update_traitors();await frames()
	verify("vencer a los dos habilita la última misión",e.traitors_done and e.phase=="ir_tornillo" and not e.finished and alive()==0)
	verify("no reaparecen como contactos después de caer",not m.contacts.llaves.visible and not m.contacts.carnicero.visible)
	verify("el destino final está en La Herradura",game.navigation.destination().pos.is_equal_approx(e.Places.entrance(false)))
	await at(e.Places.entrance(false))
	verify("Tornillo tiene presentación con su AK-47",interact() and e.current_scene=="tornillo" and e.scene.focus.has("tornillo") and e.scene.focus.tornillo.find_children("*","BoneAttachment3D",true,false).size()>0)
	var film=e.scene.focus.tornillo
	var gun=film.get_children().filter(func(n):return n.get_script()==e.Weapon)[0]
	await frames()
	var hand:Vector3=(gun.skeleton.global_transform*gun.skeleton.get_bone_global_pose(gun.hand)).origin
	verify("la cinemática congela el apuntado con los brazos levantados",hand.y-film.global_position.y>1.0 and not film.is_processing())
	var pose:Transform3D=gun.skeleton.get_bone_global_pose(gun.hand)
	await frames(12)
	verify("el arma permanece en la mano y la pose no gira ni cambia",pose.is_equal_approx(gun.skeleton.get_bone_global_pose(gun.hand)) and gun.visual.to_global(gun.grip).distance_to(hand)<.002)
	await end_scene();freeze();await frames()
	verify("el primer grupo tiene diez hombres más Tornillo",e.phase=="tornillo" and alive()==11 and e.gang.filter(func(n):return is_instance_valid(n)).size()==10)
	verify("Tornillo usa el personaje del repositorio y una AK real",e.boss.current_model_file=="tornillo.glb" and is_instance_valid(e.boss.weapon.visual) and e.boss.weapon.mount.bone_name.ends_with("RightHand"))
	verify("el arma queda a escala de una persona",e.boss.weapon.visual.global_basis.get_scale().x>.1 and e.boss.weapon.visual.global_basis.get_scale().x<3)
	verify("los once puestos están fuera de objetos",e.gang.filter(func(n):return is_instance_valid(n)).all(func(n):return clear_pos(n.global_position)) and clear_pos(e.boss.global_position))
	verify("hay cuatro chalecos y cuatro cajas de munición",e.supplies.size()==8 and e.supplies.slice(0,4).all(func(n):return n.get_meta("type")=="armor") and e.supplies.slice(4).all(func(n):return n.get_meta("type")=="ammo"))
	verify("los suministros se pueden alcanzar",e.supplies.all(func(n):return clear_pos(n.global_position-Vector3.UP*.8)))
	var machines:Array=game.vending.machines.filter(func(machine):return machine.get_meta("final_service",false))
	verify("hay cuatro máquinas de vida repartidas por el refugio",machines.size()==4 and machines.all(func(machine):return game.vending.price(machine)==0))
	await at(machines[0].global_position+machines[0].global_basis.z*1.4)
	p.health=22;var money:int=game.money;m.input_locked=false
	verify("una máquina devuelve vida sin cobrar ni abrir una pausa",game.vending.buy(machines[0]) and is_equal_approx(p.health,72) and game.money==money and not paused)
	p.health=100000;p.armor=0
	game.collect(e.supplies[0])
	verify("el chaleco recupera escudo y queda en recarga",p.armor>0 and not e.supplies[0].is_in_group("pickup"))
	p.armor=0
	# Comprobar precisión y cadencia de verdad contra el cuerpo del jugador.
	await at(e.boss.global_position+Vector3(0,0,-6))
	p.health=100000;p.invulnerable=false
	e.boss.shoot_cd=0;e.boss.shots_left=3
	var shots:int=e.boss.shot_count
	e.boss._cop(.001,p)
	verify("Tornillo puede disparar al jugador sin una pared delante",e.boss.shot_count==shots+1)
	e.boss._cop(.3,p)
	verify("los disparos no son una ráfaga automática rápida",e.boss.shot_count==shots+1)
	e.boss._cop(.36,p);e.boss._cop(.66,p)
	verify("dispara tres veces y espera cuatro segundos",e.boss.shot_count==shots+3 and e.boss.shoot_cd>=3.9)
	e.boss._cop(3.5,p)
	verify("la pausa larga permite moverse o curarse",e.boss.shot_count==shots+3)
	verify("su precisión supera la de los guardias comunes",Aim.probability("boss",20,0)>.8 and Aim.probability("boss",20,6)>Aim.probability("guard",20,0)*2)
	var hits:=0
	for i in 80:
		var shot:Dictionary=Aim.fire(e.boss,p,e.boss.weapon.origin(),"boss",1)
		if shot.hit:hits+=1
	verify("los rayos precisos realmente impactan al jugador",hits>=50)
	# Primera fila: un tercero de treinta, no la misión completa.
	for actor in e.gang.slice(0,10):kill(actor)
	e._update_final(0);await frames();freeze()
	verify("el primer grupo cuenta diez y reserva otros veinte",e.defeated()==10 and e.wave==1 and e.wave_wait>0 and not e.finished)
	verify("Tornillo pausa sus ataques entre grupos",not e.boss.enabled)
	game.save_game(p.global_position,false,false);game._apply_save();await frames();freeze()
	verify("cargar entre grupos conserva bajas, suministros y espera",e.defeated()==10 and e.wave==1 and e.wave_wait>0 and not e.supplies[0].is_in_group("pickup"))
	e._update_final(4.1);freeze();await frames()
	verify("el segundo grupo mantiene el límite de once enemigos",alive()==11 and e.gang.slice(10,20).all(func(n):return is_instance_valid(n)))
	e.gang[10].take_damage(11,p.global_position,false)
	game.save_game(p.global_position,false,false);game._apply_save();await frames();freeze()
	verify("cargar a mitad de grupo no duplica enemigos ni reinicia su vida",alive()==11 and is_equal_approx(e.gang[10].health,49) and e.defeated()==10)
	kill(e.boss);e._update_final(0)
	verify("Tornillo tiene sus últimas palabras antes del ragdoll",e.current_scene=="tornillo_fin" and e.boss.awaiting_last_words and not e.boss_down)
	e.end_session()
	verify("interrumpir las últimas palabras no mata ni resucita al jefe",e.boss.awaiting_last_words and not e.boss_down and not e.boss_last_words and not paused)
	game._apply_save();await frames();freeze()
	verify("cargar conserva a Tornillo moribundo y las diez bajas",e.boss.awaiting_last_words and is_zero_approx(e.boss.health) and e.defeated()==10 and not e.boss_down)
	e._update_final(0)
	verify("la conversación final del jefe se puede retomar",e.current_scene=="tornillo_fin")
	await end_scene();e._update_final(0)
	verify("matar a Tornillo primero no evita sus treinta hombres",e.boss_down and not e.finished and e.defeated()==10)
	for actor in e.gang.slice(10,20):kill(actor)
	e._update_final(0);await frames();e._update_final(4.1);freeze();await frames()
	verify("aparece el tercer y último grupo sin revivir al jefe",e.wave==2 and e.defeated()==20 and alive()==10 and e.boss_down)
	for actor in e.gang.slice(20,30):kill(actor)
	e._update_final(0);await frames()
	verify("treinta hombres y el jefe completan el combate",e.defeated()==30 and e.boss_down and e.phase=="ir_mariana" and alive()==0)
	e._process(0)
	verify("el final espera al jugador sin trasladarlo a casa automáticamente",not e.scene_active() and e.phase=="ir_mariana" and game.navigation.destination().pos.is_equal_approx(e.Home.DOOR))
	await at(e.Home.DOOR+Vector3(0,0,-1))
	verify("hablar en casa inicia el cierre con Mariana, Zen y la familia",interact() and e.current_scene=="epilogo" and e.scene.focus.has_all(["mariana","zen","moises","alejandro","natalia","armando","luis"]) and (not is_instance_valid(game.redencion.mariana) or not game.redencion.mariana.visible))
	await end_scene()
	verify("la conversación continúa con el montaje final y el tema de apertura",e.closing.active and paused and game.music.stream.resource_path==game.MENU_THEME and e.closing.cast.size()==7)
	e.closing.ready_at=0;e.closing.finish();await frames()
	verify("el cierre se guarda una sola vez",e.finished and not e.is_active() and not e.has_destination() and e.phase.is_empty() and Slots.describe(1).contains("Historia completada"))
	verify("Mariana vuelve a estar presente y no quedan enemigos finales",is_instance_valid(game.redencion.mariana) and game.redencion.mariana.visible and alive()==0)
	game.save_game(p.global_position,false,false)
	var hash1:=FileAccess.get_sha256(Slots.path_for(1))
	game.Settings.select_slot(2);game._start_game();e._process(0);await frames()
	verify("otra partida conserva vivos a los tres contactos",not e.unlocked() and not e.finished and m.contacts.values().all(func(contact):return contact.visible) and FileAccess.get_sha256(Slots.path_for(1))==hash1)
	game.Settings.select_slot(1);game._apply_save();await frames()
	verify("la partida final recupera todos los desenlaces sin repetirlos",e.finished and e.zen_left and e.traitors_done and not m.contacts.zen.visible and not m.contacts.llaves.visible and not m.contacts.carnicero.visible and alive()==0)
	var final_state:Dictionary=e.serialize()
	final_state.terminada=false;final_state.fase="ir_tornillo";e.restore(final_state)
	await at(e.Places.entrance(false))
	verify("un reintento no obliga a repetir la presentación de Tornillo",e._begin_battle(false) and e.phase=="tornillo" and not e.scene.active)
	freeze();e.fail("Reintento de prueba.")
	verify("fallar limpia los enemigos y conserva a Zen y los dos traidores",e.phase=="ir_tornillo" and e.zen_left and e.traitors_done and not e.finished and e.gang.is_empty() and e.supplies.is_empty())
	game.Settings.data.mission_details_visible=false;e._refresh()
	verify("el botón de indicaciones también oculta este desenlace",not e.tracker_panel.visible)
	e.restore({"zen_salio":true,"fase":"ir_traidores","charla_traidores":true})
	await at(e.Places.entrance(true));e._begin_battle(true);freeze()
	for enemy in e.gang:kill(enemy)
	e._update_traitors()
	verify("dos golpes fatales simultáneos abren una sola escena conjunta",e.current_scene=="traidores_fin" and e.gang.all(func(n):return n.awaiting_last_words))
	await end_scene();e._update_traitors()
	verify("la escena confirma las dos muertes sin abrir una segunda",not e.scene.active and e.traitors_done and e.phase=="ir_tornillo" and e.last_words_seen==[true,true])
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"misiones_finales":2,"hombres":30,"grupos":3,"maximo_enemigos_vivos":11,"tornillo":{"modelo":"characters/tornillo.glb","arma":"guns/ak47.glb","disparos_por_rafaga":3,"intervalo":.65,"pausa":4.0,"impactos_observados_de_80":hits},"zen":"sale vivo de los Necios","servicios":{"maquinas":4,"chalecos":4,"municion":4}}
	var out:=FileAccess.open("res://pruebas/resultado_desenlace.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await frames(8)
	print("RESULTADO_DESENLACE ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
