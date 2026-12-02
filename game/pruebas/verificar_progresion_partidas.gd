extends SceneTree
## Umbrales por contacto, cierre real de encargos, migración y aislamiento de cinco partidas.
const Slots=preload("res://save_slots.gd")
const Settings=preload("res://settings.gd")
var game
var m
var p
var story
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")

func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("PROGRESION ","OK " if valid else "FALLO ",label)

func frames(count:=3):
	for i in count:await process_frame

func finish_job(id:String,variant:String):
	m.input_locked=false
	m._accept(id,variant)
	verify("el encargo desbloqueado se acepta: "+id+"/"+variant,m.active_id==id and m.active_variant==variant)
	m.phase="volver"
	var before:int=m.normal_count(id) if variant=="clasica" else m.intermediate_count(id)
	verify("el contacto abre el cierre: "+id,m._start_cinematic(id,true,false))
	m.director._finish(true)
	var after:int=m.normal_count(id) if variant=="clasica" else m.intermediate_count(id)
	verify("la entrega cuenta una única repetición: "+id,after==before+1 and m.active_id.is_empty())
	var money:int=game.money
	m._cinematic_finished(false)
	verify("repetir el evento de cierre no duplica progreso ni dinero",game.money==money and (m.normal_count(id) if variant=="clasica" else m.intermediate_count(id))==after)
	await frames()

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		quit(2)
		return
	# Una partida anterior a los espacios: se conserva sin alterar el archivo original.
	var legacy:=ConfigFile.new()
	legacy.set_value("s","pos",Vector3(0,.3,14))
	legacy.set_value("s","money",777)
	legacy.set_value("misiones","datos",{"version":3,"veces":{"zen":2}})
	legacy.save(Slots.LEGACY_PATH)
	var legacy_hash:=FileAccess.get_sha256(Slots.LEGACY_PATH)
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(14)
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	m=game.misiones
	p=game.player
	story=game.historia
	m.set_process(false)
	story.set_process(false)
	p.set_physics_process(false)
	p.health=100000
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	verify("el guardado anterior se copia a la partida 1",Slots.has_save(1) and Slots.read_config(1).get_value("s","money")==777)
	verify("la migración conserva el archivo anterior intacto",FileAccess.get_sha256(Slots.LEGACY_PATH)==legacy_hash)
	Settings.select_slot(1)
	game._apply_save()
	verify("continuar carga el dinero y los contadores anteriores",game.money==777 and m.normal_count("zen")==2 and m.intermediate_count("zen")==0)
	m.restore({})
	for id in m.Data.ORDER:
		verify("la misión normal está disponible sin requisitos: "+id,m.can_accept(id,"clasica"))
		var special:String=m.Data.VARIANTS[id]["id"]
		verify("la intermedia está bloqueada al comenzar: "+id,not m.can_accept(id,special))
		m._accept(id,special)
		verify("llamar directamente a aceptar tampoco omite el requisito",m.active_id.is_empty())
		verify("la introducción bloqueada no llega a abrirse",not m._start_cinematic(id,false,false,special) and not m.director.active)
	verify("La fiesta se bloquea sin las seis metas",not story.start() and not story.knife_issued and not story.is_active())
	# Treinta de un único personaje, incluso mezcladas, no sustituyen los otros cuatro contadores.
	m.restore({"version":3,"veces_variante":{"zen:clasica":30,"zen:ultimo_envio":30}})
	verify("sesenta encargos de Zen no desbloquean la fiesta",not m.party_unlocked() and m.party_progress()==10 and not story.start())
	m.restore({"version":3,"veces_variante":{"zen:clasica":5}})
	verify("cinco normales desbloquean sólo la intermedia del mismo personaje",m.can_accept("zen","ultimo_envio") and not m.can_accept("llaves","sin_foto") and not m.can_accept("carnicero","lista_negra"))
	m.restore({"version":3,"veces_variante":{"zen:clasica":4}})
	verify("cuatro normales todavía no alcanzan el requisito",not m.can_accept("zen","ultimo_envio"))
	m.restore({})
	for id in m.Data.ORDER:
		for i in 5:await finish_job(id,"clasica")
		verify("cinco entregas reales desbloquean la intermedia de "+id,m.can_accept(id,str(m.Data.VARIANTS[id]["id"])))
	verify("quince normales permiten las tres intermedias pero no la fiesta",m.party_progress()==15 and not m.party_unlocked() and not story.start())
	for id in m.Data.ORDER:
		for i in 5:await finish_job(id,str(m.Data.VARIANTS[id]["id"]))
	verify("cinco normales más cinco intermedias de los tres contactos habilitan la fiesta",m.party_unlocked() and m.party_progress()==30)
	var advanced:Dictionary=m.serialize()
	for id in m.Data.ORDER:
		var almost:Dictionary=advanced.duplicate(true)
		almost.veces_variante[id+":"+str(m.Data.VARIANTS[id]["id"])]=4
		m.restore(almost)
		verify("una sola intermedia faltante mantiene el bloqueo: "+id,not m.party_unlocked() and m.party_progress()==29)
	m.restore(advanced)
	m._accept("zen","clasica")
	m.fail("Prueba de abandono")
	verify("abandonar no suma repeticiones",m.normal_count("zen")==5)
	m._accept("zen","clasica")
	verify("las normales continúan siendo repetibles tras el desbloqueo",m.active_id=="zen")
	m.fail("Limpieza")
	verify("la fiesta desbloqueada entrega el cuchillo",story.start() and story.knife_issued)
	story.abandon()
	story._complete()
	verify("la fiesta completada no se puede aceptar ni repetir",story.paid and not story.start())
	story._contact_replay()
	verify("la antigua acción de repetición no reactiva la fiesta",story.phase=="completada" and not story.knife_issued)
	game.money=1111
	p.owned[2]=true
	p.res[2]=123
	game.save_game(p.global_position,false,false)
	var first_hash:=FileAccess.get_sha256(Slots.path_for(1))
	Settings.select_slot(2)
	m.restore({})
	story.restore({})
	game.money=222
	p.owned[2]=false
	p.res[2]=12
	game.save_game(p.global_position,false,false)
	verify("guardar la partida 2 deja intacta la partida 1",FileAccess.get_sha256(Slots.path_for(1))==first_hash and Slots.has_save(2))
	Settings.select_slot(1)
	game._apply_save()
	verify("la partida 1 recupera dinero, armas y las seis metas",game.money==1111 and p.owned[2] and p.res[2]==123 and m.party_unlocked() and story.paid)
	Settings.select_slot(2)
	game._apply_save()
	verify("la partida 2 mantiene su inventario e historia independientes",game.money==222 and not p.owned[2] and p.res[2]==12 and not m.party_unlocked() and not story.paid)
	game.menu.root.show()
	game.menu.state="title"
	game.menu._open_slots("new")
	await frames()
	verify("nueva partida muestra cinco espacios y deshabilita los ocupados",game.menu.slot_picker.choices.size()==5 and game.menu.slot_picker.choices[0].disabled and game.menu.slot_picker.choices[1].disabled and not game.menu.slot_picker.choices[2].disabled)
	game.menu.slot_picker._choose(1)
	verify("un evento sobre un espacio ocupado no lo sobrescribe ni cambia de partida",Slots.active_slot==2 and FileAccess.get_sha256(Slots.path_for(1))==first_hash)
	game.menu._close_slots()
	game.menu._open_slots("load")
	await frames()
	verify("cargar permite las partidas existentes y bloquea los vacíos",not game.menu.slot_picker.choices[0].disabled and not game.menu.slot_picker.choices[1].disabled and game.menu.slot_picker.choices[2].disabled)
	game.menu._close_slots()
	game.menu.root.hide()
	game.menu.state="play"
	game.money=333
	game.save_game(p.global_position,false,false)
	var corrupt:=FileAccess.open(Slots.path_for(2),FileAccess.WRITE)
	corrupt.store_string("archivo interrumpido")
	corrupt.close()
	game._apply_save()
	verify("un guardado interrumpido recupera la copia anterior de su propio espacio",game.money==222 and Slots.has_save(2) and Slots.read_config(1).get_value("s","money")==1111)
	verify("el selector informa del progreso independiente",Slots.describe(1).contains("La fiesta completada") and Slots.describe(2).contains("0 misiones"))
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"espacios":Slots.COUNT,"progresion":"5 normales y 5 intermedias de cada uno de los tres contactos"}
	var out:=FileAccess.open("res://pruebas/resultado_progresion_partidas.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_PROGRESION ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream=null
	await create_timer(.2).timeout
	game.queue_free()
	await frames(4)
	quit(0 if failures.is_empty() else 1)
