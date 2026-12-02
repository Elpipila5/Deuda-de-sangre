extends Node
## Dos enfrentamientos únicos después de la decisión de dejar a los Necios.
const Data=preload("res://historia/desenlace_guion.gd")
const Places=preload("res://historia/desenlace_lugares.gd")
const Home=preload("res://historia/redencion_lugares.gd")
const Actor=preload("res://historia/personaje_fiesta.gd")
const Scene=preload("res://historia/escena_mundo.gd")
const Enemy=preload("res://historia/enemigo_final.gd")
const Weapon=preload("res://historia/arma_npc.gd")
const Hints=preload("res://input_hints.gd")
const Closing=preload("res://historia/final_campana.gd")
var game
var zen_left:=false
var traitors_done:=false
var finished:=false
var traitor_brief_seen:=false
var boss_brief_seen:=false
var last_words_seen:Array=[false,false]
var boss_last_words:=false
var departure_seen:=false
var phase:=""
var marked:=true
var last_stage:=""
var scene:CanvasLayer
var current_scene:=""
var film_root:Node3D
var film_cast:Dictionary={}
var dying_enemy:Node3D
var dying_group:Array=[]
var closing:CanvasLayer
var gang:Array=[]
var down:Array=[]
var traitors_down:Array=[false,false]
var boss:Node3D
var boss_down:=false
var wave:=0
var wave_wait:=0.0
var supplies:Array=[]
var failure_reason:=""
var tracker_panel:PanelContainer
var tracker:Label
var prompt:Label

func _init():process_mode=Node.PROCESS_MODE_ALWAYS
func _ready():
	scene=Scene.new()
	scene.game=game
	scene.camera_collision_mask=1|8
	add_child(scene)
	scene.speaker_names.merge(Data.NAMES,true)
	scene.finished.connect(_scene_finished)
	closing=Closing.new();closing.game=game;add_child(closing)
	closing.finished.connect(_closing_finished)
	_build_overlay()
	_refresh()
func unlocked()->bool:
	return game.redencion.joint_done and game.redencion.left_necios
func stage()->String:
	if not unlocked() or finished:return ""
	if not zen_left:return "zen"
	if phase in ["ir_mariana","final_cine"]:return "epilogo"
	return "tornillo" if traitors_done else "traidores"
func is_active()->bool:return not phase.is_empty() or scene_active()
func scene_active()->bool:return scene.active or (closing!=null and closing.active)
func _playing()->bool:return game.misiones._can_play() and not game.player.cutscene
func _world_free()->bool:
	return game.misiones.active_id.is_empty() and not game.historia.is_active() and not game.acto_tres.is_active() and not game.acto_tres.scene_active() and not game.redencion.is_active() and not game.misiones.director.active and not game.misiones.arrival.active
func _near(point:Vector3,radius:=4.0)->bool:return game.acto_tres._near(point,radius)
func _sync():
	var next:=stage()
	if next==last_stage:return
	last_stage=next
	marked=not next.is_empty()
	if not next.is_empty():
		game.redencion.marked=""
		game.acto_tres.marked=""
		game.misiones.marked_contact=""
		game.misiones._clear_marker()
func _refresh_contacts():
	if game.misiones==null:return
	for id in ["zen","llaves","carnicero"]:
		var contact=game.misiones.contacts.get(id)
		if not is_instance_valid(contact):continue
		contact.visible=not unlocked() or (id=="zen" and not zen_left and not scene.active)
		contact.collision_layer=1 if contact.visible else 0
func _process(delta:float):
	_sync()
	_refresh_contacts()
	if _playing() and unlocked() and _world_free():
		if phase=="traidores":_update_traitors()
		elif phase=="tornillo":_update_final(delta)
		elif phase in ["ir_traidores","ir_tornillo"] and game.player.in_car==null and game.wanted()==0 and _near(Places.entrance(phase=="ir_traidores"),12):
			_begin_battle(phase=="ir_traidores")
	_refresh()
func interaction()->String:
	if not unlocked() or not _playing() or scene.active or not _world_free() or game.player.in_car!=null or game.wanted()>0:return ""
	if stage()=="zen" and game.misiones._can_reach(game.misiones.contacts.zen):return "zen"
	if phase=="ir_traidores" and _near(Places.entrance(true),12):return "traidores"
	if phase=="ir_tornillo" and _near(Places.entrance(false),12):return "tornillo"
	if phase=="ir_mariana" and _near(Home.DOOR,4.5):return "epilogo"
	return ""
func try_interact()->bool:
	match interaction():
		"zen":return _play("zen")
		"traidores":return _begin_battle(true)
		"tornillo":return _begin_battle(false)
		"epilogo":return _play("epilogo")
	return false
func _actor(id:String,pos:Vector3)->Node3D:
	var actor=Actor.new()
	film_root.add_child(actor)
	actor.setup(Data.model(id),Data.NAMES[id],Data.COLOR)
	actor.global_position=pos
	if actor.model.animation_player!=null:actor.model.animation_player.advance(0.0)
	return actor
func _play(id:String)->bool:
	if scene_active() or not _world_free():return false
	var victim=dying_enemy
	var group:Array=dying_group.duplicate()
	dying_enemy=null
	dying_group.clear()
	_clear_film()
	if id.ends_with("_fin"):dying_enemy=victim
	if id=="traidores_fin":dying_group=group
	film_root=Node3D.new()
	film_root.name="CinematicaDesenlace"
	game.add_child(film_root)
	var cast:Dictionary={}
	if id=="traidores_fin":
		var center:Vector3=Places.traitor(Vector3(0,.1,-13))
		cast.moises=_actor("moises",center+Vector3(0,0,-2.7))
		for i in 2:
			if last_words_seen[i]:continue
			var who:String="llaves" if i==0 else "carnicero"
			cast[who]=_actor(who,center+Vector3(-1.2 if i==0 else 1.2,0,0))
			Enemy.wounded_pose(cast[who].model)
		for enemy in dying_group:
			if is_instance_valid(enemy):enemy.hide()
	elif id.ends_with("_fin"):
		var who:String=id.trim_suffix("_fin")
		var center:Vector3=dying_enemy.global_position if is_instance_valid(dying_enemy) else (Places.final(Vector3(0,.1,16)) if who=="tornillo" else Places.traitor(Vector3(0,.1,-13)))
		cast[who]=_actor(who,center)
		Enemy.wounded_pose(cast[who].model)
		cast.moises=_actor("moises",center+Vector3(0,0,-2.5))
		if is_instance_valid(dying_enemy):dying_enemy.hide()
	elif id=="zen":
		var center:Vector3=game.misiones.contacts.zen.global_position
		cast.zen=_actor("zen",center)
		cast.moises=_actor("moises",center+Vector3(0,0,2.6))
	elif id=="traidores":
		cast.llaves=_actor("llaves",Places.traitor(Vector3(-1.5,.1,-22)))
		cast.carnicero=_actor("carnicero",Places.traitor(Vector3(1.5,.1,-22)))
		cast.moises=_actor("moises",Places.traitor(Vector3(0,.1,-25)))
	elif id=="tornillo":
		cast.tornillo=_actor("tornillo",Places.final(Vector3(0,.1,13)))
		cast.moises=_actor("moises",Places.final(Vector3(0,.1,9)))
		cast.tornillo.model.play_action(["static aim","idle large gun","idle"])
		# La escena inmoviliza el reparto: completar primero el cambio de pose,
		# sin congelar la mezcla que todavía conserva los brazos del reposo.
		var player:AnimationPlayer=cast.tornillo.model.animation_player
		if player!=null:
			player.play(cast.tornillo.model.current_animation,0.0)
			player.seek(.12,true)
		var gun=Weapon.new()
		cast.tornillo.add_child(gun)
		gun.setup(cast.tornillo,game)
	else:
		cast.moises=_actor("moises",Home.DOOR+Vector3(-1.3,0,0))
		cast.mariana=_actor("mariana",Home.DOOR+Vector3(1,0,0))
		cast.zen=_actor("zen",Home.DOOR+Vector3(0,0,-1.8))
		cast.alejandro=_actor("alejandro",Home.DOOR+Vector3(-3.0,0,-1.2))
		cast.natalia=_actor("natalia",Home.DOOR+Vector3(-2.5,0,1.2))
		cast.armando=_actor("armando",Home.DOOR+Vector3(3.0,0,-1.1))
		cast.luis=_actor("luis",Home.DOOR+Vector3(3.2,0,1.3))
	for key in cast:
		if key!="moises":cast[key].face_point(cast.moises.global_position)
	var partner:String=("llaves" if cast.has("llaves") else "carnicero") if id=="traidores_fin" else (id.trim_suffix("_fin") if id.ends_with("_fin") else ("zen" if id=="zen" else ("llaves" if id=="traidores" else ("tornillo" if id=="tornillo" else "mariana"))))
	cast.moises.face_point(cast[partner].global_position)
	current_scene=id
	film_cast=cast
	scene.view_distance=2.8
	scene.shot_settings={}
	for key in cast:scene.shot_settings[key]={"side":1.25,"height":1.15,"fov":42.0}
	var dialogue:Array=Data.dialogue(id)
	if id=="traidores_fin":
		# No repetir palabras ya vistas al cargar una partida parcial de V1.31.
		dialogue=dialogue.filter(func(line):return line[0]=="moises" or cast.has(line[0]))
	if not scene.play(Data.TITLES[id],dialogue,cast,"desenlace_"+id):
		current_scene="";_clear_film();return false
	_refresh_contacts()
	game.redencion._refresh_host()
	return true
func _scene_finished():
	var id:=current_scene
	var victim=dying_enemy
	dying_enemy=null
	current_scene=""
	if id=="epilogo":
		phase="final_cine"
		closing.begin(film_cast)
		return
	_clear_film()
	match id:
		"zen":
			zen_left=true
			phase="ir_traidores"
			game.msg("Zen también deja a los Necios. Enfrenta a El Llaves y el Carnicero en el refugio del norte.",7)
		"traidores":
			traitor_brief_seen=true
			phase="traidores"
			_spawn_traitors([])
		"tornillo":
			boss_brief_seen=true
			phase="tornillo"
			_reset_final()
			_spawn_final({})
			game.msg("La última deuda · Tornillo y 30 hombres. Hay vida gratis, chalecos y munición en el refugio.",7)
		"traidores_fin":
			for i in 2:
				last_words_seen[i]=true;traitors_down[i]=true
				if i<gang.size() and is_instance_valid(gang[i]) and gang[i].awaiting_last_words:gang[i].commit_death()
		"tornillo_fin":
			boss_last_words=true;boss_down=true
			if is_instance_valid(victim):victim.commit_death()
	_sync()
	_refresh_contacts()
	game.redencion._refresh_host()
	game.save_game(game.player.global_position,false,false)
	_refresh()
func _closing_finished():
	departure_seen=true;finished=true;phase="";marked=false
	_clear_film()
	game.player.velocity=Vector3.ZERO
	game.redencion.marked=""
	_refresh_contacts();game.redencion._refresh_host()
	game.msg("Historia completada · Moisés, Mariana y su familia empiezan de nuevo. Zen sigue su propio camino.",8)
	game.save_game(game.player.global_position,false,false)
	_refresh()
func _clear_film():
	if is_instance_valid(dying_enemy):dying_enemy.show()
	dying_enemy=null
	for enemy in dying_group:
		if is_instance_valid(enemy):enemy.show()
	dying_group.clear()
	if is_instance_valid(film_root):film_root.hide();film_root.queue_free()
	film_root=null
	film_cast.clear()

func _last_words(enemy,id:String)->bool:
	if not is_instance_valid(enemy) or not enemy.awaiting_last_words:return false
	dying_enemy=enemy
	return _play(id+"_fin")
func _begin_battle(first:bool)->bool:
	if not _playing() or scene.active or game.player.in_car!=null or game.wanted()>0 or not _world_free():return false
	if first and phase!="ir_traidores":return false
	if not first and phase!="ir_tornillo":return false
	if not _near(Places.entrance(first),12):return false
	if not (traitor_brief_seen if first else boss_brief_seen):return _play("traidores" if first else "tornillo")
	if first:phase="traidores";_spawn_traitors([])
	else:phase="tornillo";_reset_final();_spawn_final({})
	game.save_game(game.player.global_position,false,false)
	return true
func _enemy(file:String,pos:Vector3,hp:float,leader:=false,anchor:=Vector3.INF)->Node3D:
	var actor=Enemy.new()
	actor.model_file_override=file
	actor.add_to_group("mission_critical")
	actor.add_to_group("final_story_enemy")
	game.add_child(actor)
	actor.setup(game,pos,false,true,pos,"rival",3.0)
	var post:Vector3=anchor if anchor.is_finite() else pos
	actor.configure([post,post+Vector3(1.5,0,0)])
	actor.global_position=pos
	actor.prepare(leader,hp)
	return actor
func _spawn_traitors(states:Array):
	for i in 2:
		if traitors_down[i]:gang.append(null);continue
		var state:Dictionary=states[i] if i<states.size() else {}
		var id:String="llaves" if i==0 else "carnicero"
		var pos:Vector3=Places.traitor(Vector3(-6 if i==0 else 6,.1,-13))
		var enemy=_enemy(Data.model(id),state.get("pos",pos),150 if i==0 else 200,false,pos)
		enemy.health=clampf(float(state.get("salud",enemy.max_health)),1,enemy.max_health)
		enemy.cinematic_death=not last_words_seen[i]
		enemy.set_meta("final_role",id)
		game.misiones._label_3d(enemy,Data.NAMES[id],Data.COLOR,2.35)
		gang.append(enemy)
		_restore_wound(enemy,state)
func _dead(enemy)->bool:
	return not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy.mode=="dead"
func _update_traitors():
	if scene_active():return
	if gang.size()<2:return
	var both_defeated:=true
	for i in mini(2,gang.size()):
		if _dead(gang[i]):traitors_down[i]=true
		elif not gang[i].awaiting_last_words:both_defeated=false
	if both_defeated and not (last_words_seen[0] and last_words_seen[1]):
		dying_group=gang.filter(func(enemy):return is_instance_valid(enemy) and enemy.awaiting_last_words)
		_play("traidores_fin")
		return
	if traitors_down[0] and traitors_down[1]:
		traitors_done=true
		phase="ir_tornillo"
		_cleanup_enemies()
		marked=true
		game.msg("El Llaves y el Carnicero cayeron. Tornillo te espera con sus hombres en La Herradura, al sur.",7)
		game.save_game(game.player.global_position,false,false)
func _reset_final():
	_cleanup_enemies()
	down.clear()
	for i in Places.TOTAL:down.append(false)
	for i in Places.TOTAL:gang.append(null)
	boss_down=false;wave=0;wave_wait=0
func _spawn_final(saved:Dictionary):
	if gang.is_empty():
		for i in Places.TOTAL:gang.append(null)
	if not boss_down:
		var state:Dictionary=saved.get("jefe",{})
		boss=_enemy("tornillo.glb",state.get("pos",Places.final(Vector3(0,.1,16))),450,true,Places.final(Vector3(0,.1,16)))
		boss.health=clampf(float(state.get("salud",450)),1,450)
		boss.cinematic_death=not boss_last_words
		boss.set_meta("final_role","tornillo")
		game.misiones._label_3d(boss,"TORNILLO · AK-47",Data.COLOR,2.4)
		boss.set_enabled(wave_wait<=0)
		_restore_wound(boss,state)
	_spawn_supplies(saved.get("suministros",[]))
	if wave_wait<=0:_spawn_wave(saved.get("banda",[]))
func _spawn_wave(states:Array):
	if wave>=3:return
	for i in range(wave*Places.WAVE_SIZE,(wave+1)*Places.WAVE_SIZE):
		if down[i] or is_instance_valid(gang[i]):continue
		var state:Dictionary=states[i] if i<states.size() else {}
		var enemy=_enemy("nuevos/rival_hombre.glb" if i%2==0 else "npc gangsta woman.glb",state.get("pos",Places.post(i)),60,false,Places.post(i))
		enemy.health=clampf(float(state.get("salud",60)),1,60)
		enemy.set_meta("final_role","hombre")
		enemy.set_meta("final_index",i)
		gang[i]=enemy
	if is_instance_valid(boss) and not boss_down:boss.set_enabled(true)
func _update_final(delta:float):
	if scene_active():return
	if not boss_last_words and _last_words(boss,"tornillo"):return
	if not boss_down and _dead(boss):boss_down=true
	var spawned_limit:int=mini(Places.TOTAL,(wave+(0 if wave_wait>0 else 1))*Places.WAVE_SIZE)
	for i in mini(gang.size(),spawned_limit):
		if _dead(gang[i]):down[i]=true
	if wave_wait>0:
		wave_wait=maxf(0,wave_wait-delta)
		if wave_wait==0:_spawn_wave([])
	elif wave<3:
		var clear:=true
		for i in range(wave*10,(wave+1)*10):
			if not down[i]:clear=false;break
		if clear:
			wave+=1
			if wave<3:
				wave_wait=4.0
				if is_instance_valid(boss) and not boss_down:boss.set_enabled(false);boss.shoot_cd=2
				game.msg("Llega otro grupo. Aprovecha para recuperar vida y chaleco.",4)
	if defeated()==Places.TOTAL and boss_down:
		phase="ir_mariana"
		_cleanup_enemies()
		_clear_supplies()
		marked=true
		game.msg("La última deuda está saldada. Vuelve a casa de Mariana y habla con ella.",8)
		game.save_game(game.player.global_position,false,false)
func defeated()->int:
	var count:=0
	for flag in down:
		if flag:count+=1
	return count
func _spawn_supplies(hidden:Array):
	for i in Places.supply_positions().size():
		var supply=game.spawn_pickup("armor" if i<4 else "ammo",Places.final(Places.supply_positions()[i]))
		supply.set_meta("final_supply",i)
		supplies.append(supply)
		if i<hidden.size() and hidden[i]:game._hide_pickup(supply)
func _clear_supplies():
	for node in supplies:
		if is_instance_valid(node):game.discard_pickup(node)
	supplies.clear()
func _cleanup_enemies():
	var nodes:Array=gang.duplicate()
	if is_instance_valid(boss):nodes.append(boss)
	for node in nodes:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.set_enabled(false)
			node.collision_layer=0;node.collision_mask=0
			node.hide();node.queue_free()
	gang.clear();boss=null
func fail(reason:String):
	if not is_active():return
	var returning:bool=phase in ["ir_mariana","final_cine"]
	closing.cancel()
	scene.cancel();current_scene="";_clear_film()
	_cleanup_enemies();_clear_supplies()
	phase="ir_mariana" if returning else ("ir_tornillo" if traitors_done else ("ir_traidores" if zen_left else ""))
	if not traitors_done:traitors_down=[false,false]
	marked=true
	failure_reason=reason
	game.msg(reason,6)
	_refresh_contacts();_refresh()
func end_session():
	var interrupted:=is_active()
	closing.cancel()
	if phase=="final_cine":phase="ir_mariana"
	scene.cancel();current_scene="";_clear_film()
	if interrupted:game.save_game(persistence_position(game.player.global_position),false,false)
func has_destination()->bool:
	return unlocked() and not finished and _world_free() and (marked or not phase.is_empty())
func _goal()->Vector3:
	if phase=="traidores":
		for enemy in gang:
			if not _dead(enemy) and not enemy.awaiting_last_words:return enemy.global_position
	if phase=="tornillo":
		var nearest:Vector3=Places.entrance(false)
		var distance:=INF
		var candidates:Array=gang.duplicate()
		if not boss_down:candidates.append(boss)
		for enemy in candidates:
			if not _dead(enemy):
				var d:float=enemy.global_position.distance_squared_to(game.player.global_position)
				if d<distance:distance=d;nearest=enemy.global_position
		return nearest
	if phase in ["ir_mariana","final_cine"]:return Home.DOOR
	if stage()=="zen":return game.misiones.contacts.zen.global_position
	return Places.entrance(traitors_done==false)
func destination_name()->String:
	if phase in ["ir_mariana","final_cine"]:return "Casa de Mariana · Empezar de cero"
	if stage()=="zen":return "Zen · Plaza"
	return "La Herradura · Tornillo" if traitors_done else "Refugio del norte · Llaves y Carnicero"
func objective()->String:
	match phase:
		"traidores":return "El Llaves: %s · El Carnicero: %s."%[_traitor_status(0),_traitor_status(1)]
		"tornillo":return "Hombres fuera: %d/30 · Tornillo: %s. Vida gratis y chalecos en el refugio."%[defeated(),"fuera" if boss_down else ("%d de vida"%int(boss.health) if is_instance_valid(boss) else "pendiente")]
		"ir_mariana","final_cine":return Hints.fmt("Regresa a casa de Mariana y habla con ella [{mug}]. Tu familia los espera para irse juntos.")
	if stage()=="zen":return Hints.fmt("Habla con Zen [{mug}]. Él también quiere dejar a los Necios.")
	return "Ve a La Herradura, al sur. Enfrenta a Tornillo y sus 30 hombres; usa las coberturas y los suministros." if traitors_done else "Ve al refugio del norte y enfrenta a El Llaves y el Carnicero. Zen no es tu enemigo."
func _traitor_status(i:int)->String:
	if traitors_down[i]:return "fuera"
	if i<gang.size() and is_instance_valid(gang[i]) and gang[i].awaiting_last_words:return "vencido"
	return "pendiente"
func mark_next():
	game.misiones.close_journal();marked=true
	game.redencion.marked="";game.acto_tres.marked="";game.misiones.marked_contact=""
	game.misiones._clear_marker();_refresh()
func journal(parent:Node):
	if not unlocked():return
	var system=game.misiones
	system._jlabel(parent,"SALIR DE LOS NECIOS",23,Data.COLOR)
	if finished:system._jlabel(parent,"HISTORIA COMPLETADA · Tornillo y sus hombres cayeron. Zen quedó con vida.",18,Color("a7d6ae"));return
	system._jlabel(parent,"Cada quien su camino · "+("COMPLETADA" if zen_left else "Habla con Zen en la plaza"),18,Data.COLOR)
	if zen_left:system._jlabel(parent,"La ruptura · "+("COMPLETADA" if traitors_done else "Llaves y Carnicero · Refugio del norte"),18,Data.COLOR)
	if traitors_done:system._jlabel(parent,"La última deuda · Tornillo y treinta hombres · La Herradura",18,Data.COLOR)
	if phase in ["ir_mariana","final_cine"]:system._jlabel(parent,"Empezar de cero · Ve a casa de Mariana. Tu familia se irá con ustedes.",18,Data.COLOR)
	system._jlabel(parent,objective(),16,Color("c8cfdb"))
	if not failure_reason.is_empty():system._jlabel(parent,failure_reason,16,Color("e6aaaa"))
	system._jbutton(parent,"Marcar siguiente destino",mark_next)
func _build_overlay():
	tracker_panel=PanelContainer.new()
	game.misiones.overlay.add_child(tracker_panel)
	tracker_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker_panel.offset_left=-392;tracker_panel.offset_right=-16;tracker_panel.offset_top=146
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("111a27df");style.border_color=Data.COLOR;style.border_width_left=3
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:style.set_content_margin(edge,12)
	tracker_panel.add_theme_stylebox_override("panel",style)
	tracker=Label.new();tracker.custom_minimum_size=Vector2(350,0);tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.add_theme_font_size_override("font_size",17);tracker_panel.add_child(tracker)
	prompt=Label.new();game.misiones.overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-420;prompt.offset_right=420;prompt.offset_top=-164;prompt.offset_bottom=-120
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt.add_theme_font_size_override("font_size",21)
	prompt.add_theme_color_override("font_color",Data.COLOR)
func _refresh():
	if not is_instance_valid(tracker_panel):return
	var playing:=_playing()
	tracker_panel.visible=playing and has_destination() and bool(game.Settings.data.get("mission_details_visible",true))
	tracker.text=("Empezar de cero" if stage()=="epilogo" else ("Cada quien su camino" if stage()=="zen" else ("La última deuda" if traitors_done else "La ruptura")))+"\n"+objective()
	if has_destination():tracker.text+="\n"+destination_name()+" · %d m"%int(game.player.global_position.distance_to(_goal()))
	prompt.visible=playing
	var action:=interaction() if playing else ""
	prompt.text=Hints.fmt("[{mug}] ")+{"zen":"Hablar con Zen","traidores":"Enfrentar a Llaves y Carnicero","tornillo":"Enfrentar a Tornillo","epilogo":"Hablar con Mariana y tu familia"}.get(action,"") if not action.is_empty() else ""
func persistence_position(requested:Vector3)->Vector3:
	if scene.active:
		if current_scene=="traidores":return Places.entrance(true)
		if current_scene=="tornillo":return Places.entrance(false)
		if current_scene=="epilogo":return Home.DOOR+Vector3(0,0,-2)
	return requested
func _state(enemy)->Dictionary:
	return {} if _dead(enemy) else {"pos":enemy.global_position,"salud":enemy.health,"moribundo":enemy.awaiting_last_words,"autor":enemy.death_by_player,"origen":enemy.death_origin}
func _restore_wound(enemy:Node3D,state:Dictionary):
	if state.get("moribundo",false):enemy._die(bool(state.get("autor",false)),state.get("origen",game.player.global_position))
func persistence_hour(requested:float)->float:
	return float(closing.snapshot.get("hour",requested)) if closing.active else requested
func serialize()->Dictionary:
	var states:Array=[]
	for enemy in gang:states.append(_state(enemy))
	var hidden:Array=[]
	for node in supplies:hidden.append(not is_instance_valid(node) or not node.is_in_group("pickup"))
	return {"version":2,"zen_salio":zen_left,"traidores":traitors_done,"terminada":finished,"charla_traidores":traitor_brief_seen,"charla_tornillo":boss_brief_seen,"ultimas_palabras":last_words_seen.duplicate(),"tornillo_ultimas":boss_last_words,"salida_vista":departure_seen,"fase":phase,"marcada":marked,"dos_bajas":traitors_down.duplicate(),"bajas":down.duplicate(),"banda":states,"jefe":_state(boss),"jefe_fuera":boss_down,"grupo":wave,"pausa_grupo":wave_wait,"suministros":hidden}
func restore(data:Dictionary):
	closing.cancel()
	scene.cancel();current_scene="";_clear_film();_cleanup_enemies();_clear_supplies()
	zen_left=unlocked() and bool(data.get("zen_salio",false))
	traitors_done=zen_left and bool(data.get("traidores",false))
	departure_seen=bool(data.get("salida_vista",false))
	finished=traitors_done and bool(data.get("terminada",false)) and departure_seen
	traitor_brief_seen=zen_left and bool(data.get("charla_traidores",false))
	boss_brief_seen=traitors_done and bool(data.get("charla_tornillo",false))
	marked=bool(data.get("marcada",true)) and unlocked()
	failure_reason=""
	phase=str(data.get("fase","")) if zen_left and not finished else ""
	if phase in ["epilogo","final_cine"] or (data.get("terminada",false) and not departure_seen):phase="ir_mariana"
	if phase not in ["ir_traidores","traidores","ir_tornillo","tornillo","ir_mariana"]:phase="ir_tornillo" if traitors_done and not finished else ("ir_traidores" if zen_left and not finished else "")
	var two:Array=data.get("dos_bajas",[])
	traitors_down=[bool(two[0]) if two.size()>0 else false,bool(two[1]) if two.size()>1 else false]
	var words:Array=data.get("ultimas_palabras",traitors_down)
	last_words_seen=[bool(words[0]) if words.size()>0 else false,bool(words[1]) if words.size()>1 else false]
	var saved_down:Array=data.get("bajas",[])
	down.clear()
	for i in Places.TOTAL:down.append(bool(saved_down[i]) if i<saved_down.size() else false)
	boss_down=bool(data.get("jefe_fuera",false))
	boss_last_words=bool(data.get("tornillo_ultimas",boss_down))
	wave=clampi(int(data.get("grupo",0)),0,3)
	wave_wait=clampf(float(data.get("pausa_grupo",0)),0,4)
	if phase=="traidores":_spawn_traitors(data.get("banda",[]))
	elif phase=="tornillo":_spawn_final(data)
	last_stage=stage()
	_refresh_contacts();game.redencion._refresh_host();_refresh()
