extends SceneTree
const Slots=preload("res://save_slots.gd")
var game
var checks:=0
var failures:Array=[]
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("BORRADO_PARTIDAS ","OK " if valid else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	var legacy:=ConfigFile.new();legacy.set_value("s","pos",Vector3(0,.3,14));legacy.set_value("s","money",700);legacy.save(Slots.LEGACY_PATH)
	Slots.initialize()
	var original_legacy:=FileAccess.get_sha256(Slots.LEGACY_PATH)
	verify("el guardado antiguo aún migra a la primera partida",Slots.has_save(1))
	for slot in range(1,6):
		var cfg:=ConfigFile.new();cfg.set_value("s","pos",Vector3(0,.3,14));cfg.set_value("s","money",slot*1000)
		Slots.write_config(cfg,slot);Slots.write_config(cfg,slot)
		var pending:=FileAccess.open(Slots.path_for(slot)+".tmp",FileAccess.WRITE);pending.store_string("interrumpido");pending.close()
	var keep_hash:=FileAccess.get_sha256(Slots.path_for(2))
	verify("los cinco espacios ocupados impiden crear otra partida",Slots.first_empty()==0)
	verify("un número de espacio inválido no borra ninguno",Slots.delete_slot(0)==ERR_INVALID_PARAMETER and Slots.delete_slot(6)==ERR_INVALID_PARAMETER and FileAccess.get_sha256(Slots.path_for(2))==keep_hash)
	game=load("res://main.tscn").instantiate();root.add_child(game);current_scene=game;await frames(20)
	game.menu._finish_opening();game.menu.busy=false;game.menu.fade.color.a=0
	game.menu._open_slots("new");await frames()
	var picker=game.menu.slot_picker
	verify("cada partida ocupada tiene su botón Borrar",picker.delete_buttons.size()==5 and picker.delete_buttons.all(func(button):return not button.disabled))
	picker.delete_buttons[0].pressed.emit();await frames()
	verify("Borrar pide confirmar el espacio elegido",picker.confirmation.visible and picker.pending_delete==1 and picker.confirmation.dialog_text.contains("PARTIDA 1"))
	picker.confirmation.canceled.emit();await frames()
	verify("cancelar conserva la partida y su recuperación",Slots.has_save(1) and FileAccess.file_exists(Slots.path_for(1)+".bak") and picker.pending_delete==0)
	picker._ask_delete(1);picker.confirmation.hide();picker.confirmation.confirmed.emit();await frames()
	verify("confirmar borra sólo el espacio seleccionado y sus copias",not Slots.occupied(1) and not Slots.has_save(1) and not FileAccess.file_exists(Slots.path_for(1)+".bak") and not FileAccess.file_exists(Slots.path_for(1)+".tmp"))
	verify("el botón de partida nueva se habilita sin reiniciar",not picker.choices[0].disabled and picker.delete_buttons[0].disabled and Slots.first_empty()==1)
	verify("borrar una partida conserva las otras cuatro",range(2,6).all(func(slot):return Slots.has_save(slot)) and FileAccess.get_sha256(Slots.path_for(2))==keep_hash)
	Slots.initialize()
	verify("reiniciar no resucita la partida desde el guardado antiguo",not Slots.occupied(1) and not Slots.has_save(1) and FileAccess.get_sha256(Slots.LEGACY_PATH)==original_legacy)
	picker.choices[0].pressed.emit();await create_timer(1.5).timeout
	verify("el espacio liberado crea una partida con su introducción",Slots.active_slot==1 and game.introduccion.active and Slots.has_save(1) and Slots.read_config(1).get_value("s","money")==500)
	verify("la partida nueva no recupera el progreso eliminado",not game.historia.paid and game.misiones.party_progress()==0 and game.money==500)
	game.introduccion.cancel();game.menu.state="title";game.menu.root.show();game.menu._open_slots("load");await frames()
	picker=game.menu.slot_picker
	for slot in range(1,6):
		picker._ask_delete(slot);picker.confirmation.hide();picker.confirmation.confirmed.emit();await frames()
	verify("el borrado también funciona en Cargar partida",Slots.first_saved()==0 and Slots.first_empty()==1 and picker.choices.all(func(button):return button.disabled))
	game.menu._close_slots();await frames()
	verify("el menú deja de ofrecer Continuar al borrar todas",not game.menu.panel_main.get_children().any(func(node):return node is Button and node.text=="CONTINUAR"))
	Slots.initialize()
	verify("los espacios siguen vacíos después de otra inicialización",Slots.first_saved()==0 and range(1,6).all(func(slot):return not Slots.occupied(slot)))
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"espacios":5,"eliminacion":"Archivo principal, recuperación y temporal; protección ante remigración antigua"}
	var out:=FileAccess.open("res://pruebas/resultado_borrado_partidas.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await frames(10)
	print("RESULTADO_BORRADO_PARTIDAS ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
