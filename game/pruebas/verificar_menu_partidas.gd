extends SceneTree
const Slots=preload("res://save_slots.gd")
const Settings=preload("res://settings.gd")
var game
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("MENU_PARTIDAS ","OK " if valid else "FALLO ",label)
func frames(count:=3):
	for i in count:await process_frame
func capture(name:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("STORY_TEST_ROOT")+"/"+name+".png")
func title():
	game.menu._finish_opening()
	game.menu.fade.color.a=0
	game.menu.busy=false
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		quit(2)
		return
	if DisplayServer.get_name()!="headless":root.disable_3d=true
	var first:=ConfigFile.new()
	first.set_value("s","pos",Vector3(0,.3,14))
	first.set_value("s","money",1111)
	first.set_value("historia","fiesta",{"fase":"completada","pagada":true})
	Slots.write_config(first,1)
	var second:=ConfigFile.new()
	second.set_value("s","pos",Vector3(0,.3,14))
	second.set_value("s","money",2222)
	Slots.write_config(second,2)
	var hash1:=FileAccess.get_sha256(Slots.path_for(1))
	var hash2:=FileAccess.get_sha256(Slots.path_for(2))
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await frames(14)
	title()
	game.menu._on_play()
	await frames()
	verify("nueva partida abre el selector y conserva los espacios ocupados",game.menu.state=="slots" and game.menu.slot_picker.choices[0].disabled and game.menu.slot_picker.choices[1].disabled and not game.menu.slot_picker.choices[2].disabled)
	await capture("nueva_partida_espacios.png")
	game.menu.slot_picker.choices[2].pressed.emit()
	await create_timer(1.5).timeout
	verify("elegir el espacio 3 inicia su introducción",game.introduccion.active and game.player.cutscene and not game.player.active and Slots.active_slot==3 and game.money==500 and game.misiones.party_progress()==0 and not game.historia.paid)
	verify("el nuevo espacio queda guardado desde su inicio",Slots.has_save(3) and Slots.read_config(3).get_value("partida","espacio")==3)
	verify("crear otra partida no modifica las dos anteriores",FileAccess.get_sha256(Slots.path_for(1))==hash1 and FileAccess.get_sha256(Slots.path_for(2))==hash2)
	game.introduccion.finish()
	verify("omitir la introducción devuelve el control en la plaza",game.menu.state=="play" and game.player.active and not paused and game.misiones.marked_contact=="llaves")
	game.money=333
	game.save_game(game.player.global_position,false,false)
	var hash3:=FileAccess.get_sha256(Slots.path_for(3))
	game.menu._to_main_menu()
	await frames(18)
	game=current_scene
	title()
	game.menu._open_slots("load")
	await frames()
	verify("volver al menú mantiene las tres partidas disponibles",not game.menu.slot_picker.choices[0].disabled and not game.menu.slot_picker.choices[1].disabled and not game.menu.slot_picker.choices[2].disabled and game.menu.slot_picker.choices[3].disabled)
	await capture("cargar_partida_espacios.png")
	game.menu.slot_picker.choices[0].pressed.emit()
	await create_timer(1.5).timeout
	verify("cargar desde el selector recupera la partida elegida",Slots.active_slot==1 and game.money==1111 and game.historia.paid and game.menu.state=="play")
	verify("cargar otra partida conserva el nuevo progreso del espacio 3",FileAccess.get_sha256(Slots.path_for(3))==hash3)
	game.menu.open_pause()
	await frames()
	verify("la pausa identifica el espacio que se está jugando",game.menu.pause_slot.text.begins_with("PARTIDA 1"))
	verify("el HUD se oculta detrás de los botones de pausa",not game.hud.visible and not game.misiones.overlay.visible)
	verify("los botones de pausa caben en pantalla",root.get_visible_rect().encloses(game.menu.panel_pause.get_global_rect()))
	await capture("pausa_indicaciones.png")
	game.menu.close_pause()
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"metodo":"botones reales, transición de nueva partida, recarga de escena y selección de guardado"}
	var out:=FileAccess.open("res://pruebas/resultado_menu_partidas.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_MENU_PARTIDAS ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream=null
	await create_timer(.2).timeout
	game.queue_free()
	await frames(4)
	quit(0 if failures.is_empty() else 1)
