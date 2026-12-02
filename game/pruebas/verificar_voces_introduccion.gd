extends SceneTree
const Voice=preload("res://dialogue_voice.gd")
const Bank=preload("res://voces/banco_voces.gd")
var game
var intro
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,ok:bool):
	checks+=1
	if not ok:failures.append(label)
	print("VOCES ","OK " if ok else "FALLO ",label)
func frames(n:=4):
	for i in n:await process_frame
func next_scene():intro.scene.ready_at=0;intro.scene.close();await frames()
func new_intro():
	intro.cancel();intro.reset_for_new();intro.begin();intro._next();await frames()
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://voces/grabaciones_v133.json"))
	verify("se recibieron cuarenta y una grabaciones sin identificadores duplicados",manifest.total==41 and Bank.CLIPS.size()==41)
	var ogg:=0;var mp3:=0
	for item in manifest.grabaciones:
		var clip:AudioStream=Bank.CLIPS.get(item.id)
		if clip is AudioStreamOggVorbis:ogg+=1
		elif clip is AudioStreamMP3:mp3+=1
		verify("grabación y texto correctos: "+item.id,clip!=null and not clip.loop and absf(clip.get_length()-float(item.duracion))<.16 and Bank.TEXTS[item.id]==item.texto and FileAccess.get_sha256("res://"+item.recurso)==item.sha256_recurso)
	verify("los veinticinco M4A son compatibles y los dieciséis MP3 se conservan",ogg==25 and mp3==16)
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(20)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play"
	game.Settings.data.music=.6
	game.pending_new_slot=true;game._start_game()
	intro=game.introduccion;intro.set_process(false)
	for c in [game.historia,game.acto_tres,game.redencion,game.desenlace,game.misiones,game.runtime_safety,game.world_cleanup]:c.set_process(false)
	game.player.set_physics_process(false)
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	game.music_level=1;game._update_music(0)
	var normal_volume:float=game.music.volume_db
	intro._next();await frames()
	var voice=intro.scene.voice
	verify("el primer diálogo reproduce la grabación correcta",intro.scene.scene_id=="introduccion_turno" and voice.current_id=="inicio_turno_001_moises" and voice.playing)
	verify("la voz puede reproducirse mientras la cinemática pausa el mundo",paused and voice.can_process() and not game.player.active)
	verify("la música baja para que se escuche el diálogo",absf(game.music.volume_db-normal_volume-linear_to_db(Voice.MUSIC_DUCK))<.02 and Voice.any_playing())
	await create_timer(.25).timeout
	verify("el audio realmente avanza con el árbol en pausa",voice.get_playback_position()>.1)
	var count:int=voice.play_count
	var pos:float=voice.get_playback_position()
	intro.scene.show_line();await frames()
	verify("repintar el mismo subtítulo no reinicia ni duplica el audio",voice.play_count==count and voice.get_playback_position()>=pos-.03)
	intro.scene.ready_at=0;intro.scene.ui.reveal();intro.scene.advance();await frames()
	verify("una intervención aún sin grabación conserva el texto sin arrastrar la voz anterior",intro.scene.index==1 and not voice.playing and not voice.voiced and voice.stream==null and intro.scene.ui.text_label.text==intro.Data.LINES.turno[1][1])
	verify("la música recupera su volumen al terminar la voz",not Voice.any_playing() and absf(game.music.volume_db-normal_volume)<.02)
	await next_scene()
	var matched:=0
	for step in ["cena","conocido","auto"]:
		verify("la escena conserva su orden: "+step,intro.scene.scene_id=="introduccion_"+step)
		for i in intro.scene.lines.size():
			var line:Array=intro.scene.lines[i]
			intro.scene.index=i;intro.scene.show_line();await frames()
			var id:=Voice.line_id("inicio_"+step,i+1,line[0])
			if Bank.CLIPS.has(id):
				matched+=1
				verify("se oye en su intervención: "+id,voice.current_id==id and voice.playing and voice.stream==Bank.CLIPS[id] and Voice._active.size()==1)
				if id=="inicio_conocido_006_moises":
					var starts:int=voice.play_count
					voice.seek(voice.stream.get_length()-.05)
					await create_timer(.30).timeout
					verify("una frase termina sin repetirse ni mantener baja la música",not voice.playing and not Voice.any_playing() and absf(game.music.volume_db-normal_volume)<.02)
					intro.scene.show_line()
					verify("el plano de una frase terminada no la vuelve a reproducir",voice.play_count==starts and not voice.playing)
			else:verify("la narración pendiente sigue sin voz: "+step,not voice.playing)
		await next_scene()
	verify("las veinte grabaciones quedaron cubiertas por las primeras cuatro escenas",matched==19 and voice.play_count==20 and intro.step==4 and not voice.playing)
	await new_intro()
	voice=intro.scene.voice
	verify("la introducción se puede volver a iniciar con su primera voz",voice.playing and voice.current_id=="inicio_turno_001_moises")
	intro.scene.ready_at=0
	var escape:=InputEventKey.new();escape.pressed=true;escape.keycode=KEY_ESCAPE
	intro.scene._input(escape);await frames()
	verify("omitir por teclado detiene inmediatamente la voz y restaura controles",not intro.active and not voice.playing and not Voice.any_playing() and not paused and game.player.active and not game.player.cutscene)
	await new_intro();voice=intro.scene.voice
	intro.scene.ready_at=0
	var start:=InputEventJoypadButton.new();start.pressed=true;start.button_index=JOY_BUTTON_START
	intro.scene._input(start);await frames()
	verify("omitir con Start también limpia la voz",not intro.active and not voice.playing and not Voice.any_playing() and not paused)
	await new_intro();voice=intro.scene.voice
	intro.cancel();await frames()
	verify("cancelar o cargar otra partida no deja una voz sonando",not voice.playing and voice.stream==null and not Voice.any_playing())
	game._apply_save();await frames()
	verify("continuar una partida cuya introducción ya terminó no la repite",not intro.active and intro.completed and not Voice.any_playing())
	var test=Voice.new();test.game=game;game.add_child(test)
	verify("un texto cambiado no usa una grabación que ya no coincide",not test.play_line("inicio_turno",1,"moises","Otra frase") and not test.playing)
	verify("el texto correcto se puede reproducir después",test.play_line("inicio_turno",1,"moises",Bank.TEXTS.inicio_turno_001_moises))
	test.queue_free();await frames()
	verify("liberar el reproductor elimina su referencia sin bloquear la música",not Voice.any_playing() and Voice._active.is_empty())
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"audios_validados":41,"audios_en_intro":20,"m4a_convertidos":25,"mp3_conservados":16,"escenas":["turno","cena","conocido","auto"],"musica_durante_voz":Voice.MUSIC_DUCK,"control":"avance manual, omisión por teclado y mando, cancelación y carga"}
	var out:=FileAccess.open("res://pruebas/resultado_voces_introduccion.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for n in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):n.stop();n.stream=null
	game.queue_free();await frames(10)
	print("RESULTADO_VOCES ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
