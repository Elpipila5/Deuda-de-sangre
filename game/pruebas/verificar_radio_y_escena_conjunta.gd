extends SceneTree
const Radio=preload("res://radio_library.gd")
var game
var e
var p
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,ok:bool):
	checks+=1
	if not ok:failures.append(label)
	print("RADIO_CONJUNTA ","OK " if ok else "FALLO ",label)
func frames(n:=4):
	for i in n:await process_frame
func finish_scene():e.scene.ready_at=0;e.scene.close();await frames()
func freeze():
	for n in e.gang:
		if is_instance_valid(n):n.set_physics_process(false)
func start_fight():
	e.restore({"zen_salio":true,"fase":"ir_traidores","charla_traidores":true})
	p.global_position=e.Places.entrance(true);game.cam_pos=p.global_position
	await physics_frame;await frames()
	e._begin_battle(true);freeze()
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(20)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play";game._start_game()
	e=game.desenlace;p=game.player
	for c in [e,game.redencion,game.acto_tres,game.historia,game.misiones,game.runtime_safety,game.world_cleanup]:c.set_process(false)
	p.set_physics_process(false);p.invulnerable=true
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	verify("la radio tiene exactamente las cuatro pistas nuevas",game.STATIONS.size()==4 and game.STATIONS==Radio.STATIONS)
	var proof=JSON.parse_string(FileAccess.get_file_as_string("res://pruebas/origen_radio_v132.json"))
	game.Settings.data.radio=true;game.set_radio(true)
	for i in 4:
		game._set_station(i,false);game._update_music(1)
		var stream=game.radio_player.stream
		verify("se reproduce la pista adjunta %d sin recodificar"%(i+1),stream is AudioStreamMP3 and game.radio_player.playing and stream.loop and stream.get_length()>120 and stream.get_length()<240 and FileAccess.get_sha256(game.STATIONS[i][1])==proof[i].sha256)
	game._set_station(4,false);verify("avanzar después de la cuarta vuelve a la primera",game.radio_station==0)
	game._set_station(-1,false);verify("retroceder desde la primera llega a Barrio Royalty",game.radio_station==3 and game.STATIONS[3][0]=="Barrio Royalty")
	game.set_radio(false);game._update_music(2)
	verify("apagar la radio detiene el sonido",not game.radio_player.playing)
	verify("el tema de apertura y final sigue presente",FileAccess.file_exists(game.MENU_THEME))
	verify("se retiran las siete pistas antiguas y sus importaciones",Radio.OBSOLETE.all(func(name):return not FileAccess.file_exists("res://music/"+name) and not FileAccess.file_exists("res://music/"+name+".import")))
	var folder:="user://prueba_limpieza_radio"
	DirAccess.make_dir_recursive_absolute(folder)
	for name in Radio.OBSOLETE+["menu_theme.ogg","radio_wa0015.mp3","otra_cosa.txt"]:
		var f:=FileAccess.open(folder.path_join(name),FileAccess.WRITE);f.store_string("prueba");f.close()
	var removed:Array=Radio.remove_obsolete(folder)
	verify("la limpieza de un parche sólo elimina la lista de radio retirada",removed.size()==7 and FileAccess.file_exists(folder+"/menu_theme.ogg") and FileAccess.file_exists(folder+"/radio_wa0015.mp3") and FileAccess.file_exists(folder+"/otra_cosa.txt"))
	game.historia._complete()
	var a=game.acto_tres
	a.call_received=true;a.meeting_done=true;a.moved=true;a.nickname=true;a.confronted=true;a.farewell_done=true
	a.completed={"zen":true,"llaves":true,"carnicero":true,"mudanza":true}
	game.redencion.restore({"confesion":true,"carga":true,"dejo_necios":true})
	await start_fight()
	e.gang[1].take_damage(10000,p.global_position,false);e._update_traitors()
	verify("vencer primero a Carnicero no abre ninguna cinemática",not e.scene.active and not paused and e.gang[1].awaiting_last_words and e.gang[0].health>0)
	verify("el objetivo distingue al vencido del que sigue en combate",e.objective().contains("Carnicero: vencido") and e.objective().contains("Llaves: pendiente"))
	verify("el GPS sigue al enemigo que todavía puede combatir",game.navigation.destination().pos.is_equal_approx(e.gang[0].global_position))
	game.save_game(p.global_position,false,false);game._apply_save();await frames();freeze()
	e._update_traitors()
	verify("guardar y cargar con uno vencido tampoco abre una escena",not e.scene.active and e.gang[1].awaiting_last_words and is_zero_approx(e.gang[1].health) and e.gang[0].health>0)
	e.gang[0].take_damage(10000,p.global_position,false);e._update_traitors()
	verify("la única advertencia espera a que ambos estén vencidos",e.current_scene=="traidores_fin" and e.scene.focus.has_all(["llaves","carnicero","moises"]) and paused)
	verify("los dos personajes hablan de Tornillo dentro de esa escena",e.scene.lines.any(func(line):return line[0]=="llaves" and line[1].contains("Tornillo")) and e.scene.lines.any(func(line):return line[0]=="carnicero" and line[1].contains("Tornillo")))
	verify("ninguno ha muerto antes de terminar la conversación",e.gang.all(func(n):return n.awaiting_last_words and n.mode!="dead") and not e.traitors_done)
	e.end_session();verify("interrumpir la escena conserva a ambos moribundos",not e.scene.active and not paused and e.gang.all(func(n):return n.awaiting_last_words))
	game._apply_save();await frames();freeze();e._update_traitors()
	verify("la escena conjunta se retoma al cargar sin curar a nadie",e.current_scene=="traidores_fin" and e.scene.focus.has_all(["llaves","carnicero"]) and e.gang.all(func(n):return is_zero_approx(n.health)))
	await finish_scene();e._update_traitors();await frames()
	verify("terminar la escena confirma ambos desenlaces y libera el siguiente destino",not e.scene.active and e.traitors_done and e.phase=="ir_tornillo" and e.last_words_seen==[true,true])
	game.save_game(p.global_position,false,false);game._apply_save();await frames()
	verify("cargar después no repite la advertencia ni revive a los personajes",e.traitors_done and e.gang.is_empty() and not e.scene.active)
	# Compatibilidad: V1.31 pudo guardar después de las palabras de uno de ellos.
	e.restore({"zen_salio":true,"fase":"traidores","charla_traidores":true,"dos_bajas":[true,false],"ultimas_palabras":[true,false],"banda":[{},{"salud":15}]});freeze()
	e.gang[1].take_damage(10000,p.global_position,false);e._update_traitors()
	verify("una partida parcial V1.31 no resucita ni vuelve a dar voz a Llaves",e.current_scene=="traidores_fin" and not e.scene.focus.has("llaves") and not e.scene.lines.any(func(line):return line[0]=="llaves"))
	await finish_scene();e._update_traitors()
	verify("la migración parcial permite terminar sin bloquear la historia",e.traitors_done and e.phase=="ir_tornillo")
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"pistas_nuevas":4,"pistas_antiguas_retiradas":7,"escena":"Una sola advertencia después de vencer a ambos","migracion":"V1.31 parcial y guardado entre bajas"}
	var out:=FileAccess.open("res://pruebas/resultado_radio_y_escena_conjunta.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for n in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):n.stop();n.stream=null
	game.queue_free();await frames(10)
	print("RESULTADO_RADIO_CONJUNTA ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
