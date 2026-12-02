extends SceneTree
const Voice=preload("res://dialogue_voice.gd")
const Bank=preload("res://voces/banco_voces.gd")
var game
var story
var after
var p
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,ok:bool):
	checks+=1
	if not ok:failures.append(label)
	print("VOCES_HISTORIA ","OK " if ok else "FALLO ",label)
func frames(n:=4):
	for i in n:await process_frame
func inspect_lines(controller,prefix:String,expected:int):
	var fixed:Dictionary={}
	for id in controller.scene.focus:fixed[id]=controller.scene.focus[id].global_transform
	for i in controller.scene.lines.size():
		var line:Array=controller.scene.lines[i]
		controller.scene.index=i;controller.scene.show_line();await frames()
		var id:=Voice.line_id(prefix,i+1,line[0])
		verify("intervención en su escena: "+id,controller.scene.voice.playing and controller.scene.voice.current_id==id and controller.scene.voice.stream==Bank.CLIPS[id] and controller.scene.ui.text_label.text==Bank.TEXTS[id])
	verify("las voces conservan a los personajes inmóviles: "+prefix,controller.scene.focus.keys().all(func(id):return fixed[id].is_equal_approx(controller.scene.focus[id].global_transform)))
	verify("cada grabación se inicia una sola vez: "+prefix,controller.scene.voice.play_count==expected)
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(20)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play";game._start_game()
	story=game.historia;after=game.acto_tres;p=game.player
	for c in [story,after,game.redencion,game.desenlace,game.misiones,game.runtime_safety,game.world_cleanup]:c.set_process(false)
	p.set_physics_process(false)
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	verify("la fiesta conserva su desbloqueo y entrega del cuchillo",story.start() and story.knife_issued)
	story.phase="preparativos"
	p.global_position=story.FamilyPlace.FAMILY_DOOR+Vector3(2,0,0)
	await physics_frame;await frames()
	verify("hablar con Armando abre los preparativos con su primera voz",story.try_interact() and story.current_scene=="preparativos" and story.scene.voice.current_id=="fiesta_preparativos_001_armando")
	await inspect_lines(story,"fiesta_preparativos",11)
	story.scene.ready_at=0;story.scene.skip();await frames()
	verify("omitir los preparativos corta la voz y permite viajar a la fiesta",not story.scene.voice.playing and not Voice.any_playing() and not story.scene.active and not paused and story.preparations_seen and story.phase=="viaje")
	story.restore({});story._complete()
	after.restore({})
	p.global_position=after.Places.FAMILY_DOOR+Vector3(2,0,0)
	await physics_frame;await frames()
	verify("la mudanza abre la discusión con la primera voz de Alejandro",after.start_move() and after.current_scene=="familia" and after.scene.voice.current_id=="mudanza_inicio_001_alejandro")
	after.move_truck.set_physics_process(false)
	await inspect_lines(after,"mudanza_inicio",10)
	verify("el último archivo de la mudanza queda en la décima intervención",after.scene.voice.current_id=="mudanza_inicio_010_moises" and after.scene.voice.playing)
	after.scene.ready_at=0;after.scene.close();await frames()
	verify("terminar la discusión corta el audio y conserva la salida de los padres",after.confronted and after.phase=="empacar" and not after.scene.voice.playing and not Voice.any_playing() and not after.family.has("alejandro") and not after.family.has("natalia"))
	after.restore({});await frames()
	var director=game.misiones.director
	verify("aceptar un encargo normal sigue sin voz añadida",director.play("zen",false,game,true) and not director.voice.playing and not Voice.any_playing())
	director.cancel()
	verify("no se añadieron grabaciones de aceptación de encargos",not Bank.CLIPS.keys().any(func(id):return str(id).begins_with("normal_") or str(id).begins_with("intermedia_") or str(id).begins_with("posterior_") or str(id).begins_with("encargo_conjunto")))
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"fiesta_preparativos":11,"mudanza_inicio":10,"ultimo_archivo_mudanza":"mudanza_inicio_010_moises.mp3","encargos_normales":"texto sin nuevas voces"}
	var out:=FileAccess.open("res://pruebas/resultado_voces_fiesta_mudanza.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for n in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):n.stop();n.stream=null
	game.queue_free();await frames(10)
	print("RESULTADO_VOCES_HISTORIA ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
