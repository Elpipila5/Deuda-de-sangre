extends Node
## Los puntos de reintento duran esta sesión. Sólo el capítulo completado se guarda.
const Data = preload("res://historia/fiesta_guion.gd")
const Place = preload("res://historia/fiesta_lugar.gd")
const Scene = preload("res://historia/escena_mundo.gd")
const Actor = preload("res://historia/personaje_fiesta.gd")
const Knife = preload("res://historia/cuchillo.gd")
const Hints = preload("res://input_hints.gd")
const FamilyPlace=preload("res://historia/acto_tres_lugares.gd")
var game
var phase := ""
var checkpoint := "reunion"
var failure_reason := ""
var suspicion := 0.0
var met_mariana := false
var target_down := false
var paid := false
var replaying := false
var previous_hour := 10.0
var previous_checkpoint := Vector3.ZERO
var world_saved := false
var actors: Dictionary = {}
var cast_root: Node3D
var party_music: AudioStreamPlayer3D
var scene: CanvasLayer
var current_scene := ""
var tracker: Label
var tracker_panel: PanelContainer
var prompt: Label
var marker: Array = []
var beat_timer := 0.0
var route_index := 0
var private_time := 0.0
var knife: Node3D
var knife_issued := false
var room_stage: Node3D
var proxy_actor: Node3D
var checkpoint_position := Vector3.ZERO
var preparations_seen:=false
var preparations_root:Node3D

func _ready():
	scene=Scene.new()
	scene.game=game
	add_child(scene)
	scene.finished.connect(_scene_finished)
	game.misiones.director.finished.connect(_brief_finished)
	tracker_panel=PanelContainer.new()
	game.misiones.overlay.add_child(tracker_panel)
	tracker_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker_panel.offset_left=-392
	tracker_panel.offset_right=-16
	tracker_panel.offset_top=148
	tracker_panel.custom_minimum_size=Vector2(376,0)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("101822ed")
	style.border_color=Data.COLOR
	style.border_width_left=4
	style.set_corner_radius_all(8)
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(edge,14)
	tracker_panel.add_theme_stylebox_override("panel",style)
	tracker=Label.new()
	tracker_panel.add_child(tracker)
	tracker.custom_minimum_size=Vector2(344,0)
	tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.add_theme_font_size_override("font_size",18)
	tracker.add_theme_color_override("font_color",Data.COLOR)
	tracker.add_theme_constant_override("outline_size",5)
	tracker.add_theme_color_override("font_outline_color",Color("10151d"))
	prompt=Label.new()
	game.misiones.overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-420
	prompt.offset_right=420
	prompt.offset_top=-150
	prompt.offset_bottom=-80
	prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",22)
	prompt.add_theme_constant_override("outline_size",5)
	prompt.add_theme_color_override("font_outline_color",Color.BLACK)
	for control in [tracker_panel,tracker,prompt]: control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_refresh()

func is_active() -> bool:
	return phase not in ["","fallida","completada"]

func controls_weapons() -> bool:
	if game.acto_tres!=null and game.acto_tres.controls_weapons():return true
	return is_active() and phase not in ["reunion","viaje"] and Place.local(game.player.global_position).length()<85.0

func fixes_time() -> bool:
	return is_active() and phase!="reunion"

func start() -> bool:
	if phase=="completada" or is_active() or not game.misiones.active_id.is_empty(): return false
	if not game.misiones.party_unlocked():
		game.msg("La fiesta está bloqueada. Completa 5 normales y 5 intermedias de cada contacto.\n"+game.misiones.progression_text(),6)
		return false
	previous_hour=game.hour
	previous_checkpoint=game.checkpoint_pos
	world_saved=true
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	game.misiones.tracker_panel.hide()
	game.misiones.prompt.hide()
	game.hud.help_t=0
	met_mariana=false
	target_down=false
	failure_reason=""
	phase="reunion"
	_issue_knife()
	_checkpoint()
	_refresh()
	return true

func contact_offer(parent:Node):
	# La misma misión del diario también se acepta donde se reciben los encargos.
	var system=game.misiones
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("262331")
	style.border_color=Data.COLOR
	style.border_width_left=5
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(edge,16)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var contents:=VBoxContainer.new()
	contents.add_theme_constant_override("separation",8)
	panel.add_child(contents)
	system._jlabel(contents,"HISTORIA PRINCIPAL / LA FIESTA",23,Data.COLOR)
	if phase=="completada":
		system._jlabel(contents,"Completada · El encargo del jefe ya está resuelto.",17,Color("c3cbd9"))
		return
	if not system.party_unlocked():
		system._jlabel(contents,"BLOQUEADA · Completa 5 normales y 5 intermedias de cada contacto. Las repeticiones de otro personaje no sustituyen las que te faltan.",17,Color("e3ded0"))
		system._jlabel(contents,system.progression_text(),17,Color("dcb878"))
		var locked:Button=system._jbutton(contents,"Empezar La fiesta · Bloqueada",_contact_start)
		locked.disabled=true
		return
	system._jlabel(contents,"El jefe tiene un encargo especial: entrar a una fiesta privada, localizar al anfitrión y salir discretamente. · Pago: $%d"%Data.REWARD,17,Color("e3ded0"))
	if phase=="fallida":
		system._jlabel(contents,failure_reason,16,Color("edb4ae"))
		system._jbutton(contents,"Reintentar La fiesta",_contact_retry)
	else:
		system._jbutton(contents,"Empezar La fiesta",_contact_start)

func _contact_start():
	game.misiones.close_journal()
	if game.player.in_car!=null or not game.misiones._can_reach(game.misiones.contacts.carnicero): return
	if start(): try_interact()

func _contact_retry():
	game.misiones.close_journal()
	retry()

func _contact_replay():
	# La historia principal se completa una sola vez por espacio de guardado.
	return

func _actor(id:String,file:String,pos:Vector3,name_text:String,facing:=Vector3.FORWARD):
	var actor=Actor.new()
	cast_root.add_child(actor)
	actor.setup(file,name_text,Data.COLOR)
	actor.global_position=Place.world(pos)
	actor.face_point(Place.world(pos+facing))
	var body=StaticBody3D.new()
	body.name="Presencia"
	body.collision_layer=4
	body.collision_mask=0
	actor.add_child(body)
	var shape=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=0.3
	capsule.height=1.7
	shape.shape=capsule
	shape.position.y=0.85
	body.add_child(shape)
	actors[id]=actor
	return actor

func _load_cast():
	if is_instance_valid(cast_root): return
	cast_root=Node3D.new()
	game.add_child(cast_root)
	cast_root.name="InvitadosDeLaFiesta"
	_actor("portero","nuevos/rival_hombre.glb",Vector3(4,0.1,-29),"Seguridad")
	_actor("guardia_puerta","nuevos/rival_hombre.glb",Vector3(-7,0.1,-27),"Seguridad")
	_actor("invitado","npc men.glb",Vector3(8,0.1,7),"Invitado")
	_actor("mariana","fiesta/mariana.glb",Place.TERRACE,"Mariana",Vector3.RIGHT)
	for i in 5:
		var pos:Vector3=[Vector3(-11,0.1,2),Vector3(7,0.1,-2),Vector3(-9,0.1,14),Vector3(2,0.1,15),Vector3(-6,0.1,19)][i]
		_actor("invitado_"+str(i),"nuevos/civil_mujer.glb" if i%2==0 else "npc men.glb",pos,"Invitado",Vector3.RIGHT if i%2==0 else Vector3.LEFT)
	party_music=AudioStreamPlayer3D.new()
	cast_root.add_child(party_music)
	party_music.stream=load("res://music/radio_barrio_royalty.mp3")
	if party_music.stream!=null:party_music.stream.loop=true
	party_music.global_position=Place.world(Vector3(-8,2,17))
	party_music.unit_size=12.0
	party_music.max_distance=75.0
	party_music.volume_db=-11.0+linear_to_db(maxf(float(game.Settings.data["music"]),0.0001))
	if party_music.stream!=null:party_music.play()
	_spawn_target()
	if target_down and actors.has("ernesto"):
		actors.ernesto.global_position=Place.world(Place.PRIVATE)
		_lay_target_down(true)

func _spawn_target():
	if actors.has("ernesto"): return
	var target=_actor("ernesto","fiesta/ernesto.glb",Place.ROUTE[0],"El anfitrión",Vector3.BACK)
	if phase=="seguir": target.show_tag("Anfitrión · objetivo",Data.COLOR)
	route_index=1
	private_time=0.0
	beat_timer=0.0

func _make_proxy():
	if actors.has("moises"): return
	if not is_instance_valid(proxy_actor):
		proxy_actor=Actor.new()
		add_child(proxy_actor)
		proxy_actor.setup("fiesta/moises.glb","Moisés",Data.COLOR)
	proxy_actor.one_shot=""
	proxy_actor.frozen=false
	proxy_actor.idle()
	proxy_actor.show()
	proxy_actor.set_process(true)
	proxy_actor.set_lod(true,true)
	proxy_actor.global_position=game.player.global_position
	proxy_actor.face_dir(Vector3(-sin(game.player.yaw),0,-cos(game.player.yaw)))
	actors["moises"]=proxy_actor

func _play_scene(id:String):
	if scene.active: return
	if is_instance_valid(knife): knife.hide()
	_make_proxy()
	current_scene=id
	var partner={"entrada":"portero","informacion":"invitado","mariana":"mariana","revelacion":"ernesto"}.get(id,"")
	if actors.has(partner):
		if id=="revelacion":
			# Ajustar sólo el doble de cine permite un contacto consistente con la hoja.
			actors.moises.global_position=actors.ernesto.global_position+actors.ernesto.global_transform.basis.z*0.84-actors.ernesto.global_transform.basis.x*0.10
		actors.moises.face_point(actors[partner].global_position)
		if id!="revelacion": actors[partner].face_point(actors.moises.global_position)
	if not scene.play("La fiesta · Al día siguiente" if id=="mensajes" else Data.TITLE,Data.lines(id),actors,id):
		current_scene=""

func _preparation_actor(id:String,file:String,pos:Vector3,look:Vector3)->Node3D:
	var actor=Actor.new()
	preparations_root.add_child(actor)
	actor.setup(file,str(Data.NAMES[id]),Data.COLOR)
	actor.global_position=pos
	actor.face_point(look)
	return actor

func _play_preparations():
	if scene.active:return
	_clear_preparations()
	preparations_root=Node3D.new()
	preparations_root.name="CharlaAntesDeLaFiesta"
	game.add_child(preparations_root)
	var hero_pos:Vector3=FamilyPlace.FAMILY_ROOM+Vector3(0.8,0,-0.5)
	var brother_pos:Vector3=FamilyPlace.FAMILY_ROOM+Vector3(-1.2,0,0.7)
	var hero=_preparation_actor("moises","moisex.glb",hero_pos,brother_pos)
	var brother=_preparation_actor("armando","familia/armando.glb",brother_pos,hero_pos)
	var light:=OmniLight3D.new()
	preparations_root.add_child(light)
	light.global_position=FamilyPlace.FAMILY_ROOM+Vector3.UP*2.7
	light.omni_range=9.0
	light.light_energy=0.8
	current_scene="preparativos"
	scene.view_distance=1.8
	if not scene.play("Una charla en casa",Data.lines("preparativos"),{"moises":hero,"armando":brother},"preparativos","fiesta_preparativos"):
		current_scene=""
		_clear_preparations()

func _clear_preparations():
	if is_instance_valid(preparations_root):
		preparations_root.hide()
		preparations_root.queue_free()
	preparations_root=null
	scene.view_distance=0.0

func _scene_finished():
	var ended=current_scene
	current_scene=""
	if actors.has("moises"):
		proxy_actor.hide()
		proxy_actor.set_process(false)
		proxy_actor.set_lod(false,false)
		actors.erase("moises")
	match ended:
		"preparativos":
			preparations_seen=true
			_clear_preparations()
			_begin_trip()
			game.save_game(game.player.global_position,false,false)
			return
		"entrada": phase="explorar"
		"informacion": phase="mariana"
		"mariana":
			met_mariana=true
			phase="seguir"
			_spawn_target()
			actors.ernesto.show_tag("Anfitrión · objetivo",Data.COLOR)
			_play_scene("objetivo")
			return
		"objetivo": phase="seguir"
		"revelacion":
			phase="huir"
			_lay_target_down()
		"mensajes":
			_complete()
			return
	_checkpoint()
	_refresh()

func _brief_finished(_skipped:bool):
	if current_scene!="encargo": return
	current_scene=""
	if preparations_seen:
		_begin_trip()
		return
	phase="preparativos"
	game._apply_time(18.0)
	_checkpoint()
	_refresh()
	game.msg("Antes de la fiesta · Vuelve a casa y habla con Armando.",5)

func _begin_trip():
	phase="viaje"
	game._apply_time(21.0)
	_checkpoint()
	_refresh()
	game.msg(Hints.fmt("LA FIESTA · Cuchillo recibido\nVe a la entrada del Salón Aurora. [{world_map}] Abrir mapa"),5)

func _reachable(pos:Vector3,radius:=3.0) -> bool:
	var player=game.player
	if player.in_car!=null or player.global_position.distance_to(pos)>radius: return false
	var ray=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*1.3,pos+Vector3.UP*1.3,1)
	ray.exclude=[player.get_rid()]
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty()

func interaction() -> String:
	if not is_active() or scene.active or not current_scene.is_empty(): return ""
	match phase:
		"reunion":
			if game.misiones._can_reach(game.misiones.contacts.carnicero): return "encargo"
		"preparativos":
			if _reachable(FamilyPlace.FAMILY_DOOR,7.0):return "preparativos"
		"viaje":
			if _reachable(Place.world(Place.ENTRY+Vector3(0,0,2)),4.5): return "entrada"
		"explorar":
			if actors.has("invitado") and _reachable(actors.invitado.global_position): return "informacion"
		"mariana":
			if actors.has("mariana") and _reachable(actors.mariana.global_position): return "mariana"
		"seguir":
			if can_use_knife(): return "cuchillo"
	return ""

func try_interact() -> bool:
	var action=interaction()
	if action.is_empty(): return false
	if action=="encargo":
		current_scene="encargo"
		if not game.misiones.director.play("carnicero",false,game,false,Data.briefing()): current_scene=""
	elif action=="preparativos":_play_preparations()
	elif action=="entrada":
		if game.wanted()>0:
			game.msg("Pierde a la policía antes de entrar a la recepción.",3)
			return true
		game.player.holster_weapon()
		_play_scene("entrada")
	elif action=="cuchillo": use_knife()
	else: _play_scene(action)
	return true

func can_use_knife() -> bool:
	if not knife_issued or phase!="seguir" or target_down or not actors.has("ernesto") or private_time<=0.0: return false
	var target=actors.ernesto
	var player=game.player
	if not _reachable(target.global_position,2.0): return false
	var behind:Vector3=(player.global_position-target.global_position).normalized()
	if (-target.global_transform.basis.z).dot(behind)>-0.25: return false
	for id in ["portero","guardia_puerta"]:
		var guard=actors.get(id)
		if is_instance_valid(guard) and guard.global_position.distance_to(target.global_position)<9.0: return false
	return true

func use_knife() -> bool:
	if not can_use_knife(): return false
	target_down=true
	_revoke_knife()
	_play_scene("revelacion")
	return true

func _lay_target_down(instant:=false):
	var actor=actors.ernesto
	actor.hide_tag()
	actor.get_node("Presencia").collision_layer=0
	actor.die(game.player.global_position)

func _target_walk(delta:float):
	if scene.active or not actors.has("ernesto") or target_down: return
	var actor=actors.ernesto
	beat_timer+=delta
	if private_time>0.0:
		private_time+=delta
		actor.idle()
		return
	var destination:Vector3=Place.world(Place.ROUTE[route_index])
	var offset:Vector3=destination-actor.global_position
	var step=1.65*delta
	if offset.length()>step:
		actor.face_point(destination)
		actor.global_position+=offset.normalized()*step
		actor.play(["walk","idle"])
	else:
		actor.global_position=destination
		route_index+=1
		if route_index>=Place.ROUTE.size():
			route_index=Place.ROUTE.size()-1
			private_time=0.001
			actor.face_point(Place.world(Place.PRIVATE+Vector3.BACK))
			actor.idle()

func guard_sees(guard:Node3D) -> bool:
	if not is_instance_valid(guard) or guard.is_queued_for_deletion():return false
	var point:Vector3=game.player.global_position+Vector3.UP*1.3
	var origin:Vector3=guard.global_position+Vector3.UP*1.4
	var direction:Vector3=point-origin
	if direction.length()>18.0: return false
	if direction.length()>2.0 and (-guard.global_transform.basis.z).dot(direction.normalized())<0.58: return false
	var query=PhysicsRayQueryParameters3D.create(origin,point,1|8)
	return game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _watch_guards(delta:float):
	var local:Vector3=Place.local(game.player.global_position)
	var trespassing=local.x>18.0 and local.z>13.0
	var seen=false
	if trespassing or game.player.weapon_equipped:
		for id in ["portero","guardia_puerta"]:
			if guard_sees(actors.get(id)): seen=true
	suspicion=clampf(suspicion+delta*(38.0 if seen else -32.0),0,100)
	if suspicion>=100.0: fail("Seguridad te identificó en el área privada.")

func _issue_knife():
	knife_issued=true
	if not is_instance_valid(knife):
		knife=Knife.build()
		knife.hide()
		game.player.cam.add_child(knife)
		knife.position=Vector3(0.34,-0.24,-0.6)
		knife.rotation=Vector3(0.75,-0.15,-0.25)
	knife.hide()

func _revoke_knife():
	knife_issued=false
	if is_instance_valid(knife):
		knife.hide()
		knife.queue_free()
	knife=null

func _knife_view():
	if not is_instance_valid(knife): return
	# Sólo el doble de la cinemática lo muestra al utilizarlo; el jugador lo lleva guardado.
	knife.hide()

func _process(delta:float):
	var playing=game.menu.state=="play" and not get_tree().paused and game.player.active and not game.player.dead
	tracker_panel.visible=playing and is_active() and bool(game.Settings.data.get("mission_details_visible",true))
	tracker.visible=tracker_panel.visible
	prompt.visible=playing and is_active()
	_knife_view()
	if not playing or not is_active(): return
	if phase=="viaje" and game.player.global_position.distance_to(Place.CENTER)<110: _load_cast()
	elif phase=="viaje" and game.player.global_position.distance_to(Place.CENTER)>170 and is_instance_valid(cast_root): _clear_cast()
	if is_instance_valid(party_music):
		party_music.volume_db=-11.0+linear_to_db(maxf(float(game.Settings.data["music"]),0.0001))
	if controls_weapons(): game.player.holster_weapon()
	if phase=="seguir":
		_target_walk(delta)
		if Input.is_action_just_pressed("shoot") and not game.misiones.blocks_player_input(): use_knife()
	if scene.active: return
	if phase in ["explorar","mariana","seguir","huir"] and is_instance_valid(cast_root):
		_watch_guards(delta)
		if not is_active(): return
		if Place.local(game.player.global_position).length()>90.0:
			fail("Saliste de la fiesta antes de terminar el encargo.")
			return
	if phase=="huir" and game.player.global_position.distance_to(Place.world(Place.EXIT))<7.0: _epilogue()
	_refresh()

func objective() -> String:
	match phase:
		"reunion": return "Habla con El Carnicero sobre el encargo del jefe."
		"preparativos":return "Vuelve a la casa familiar y habla con Armando antes de salir a la fiesta."
		"viaje": return "Conduce al Salón Aurora. Estaciona y entra a pie por el acceso principal."
		"explorar": return Hints.fmt("Habla con el invitado señalado en el salón [{mug}].")
		"mariana": return Hints.fmt("Ve por la puerta lateral y habla con Mariana en la terraza [{mug}].")
		"seguir":
			if can_use_knife(): return Hints.fmt("Objetivo a solas. Usa el cuchillo [{shoot} / {mug}].")
			if private_time>0: return "El anfitrión está solo en el despacho. Acércate por detrás."
			return "Sigue al anfitrión señalado. Espera a que entre solo al despacho."
		"huir": return "Sal discretamente por el acceso principal."
		"mensajes": return "Al día siguiente · Revisa los mensajes de Mariana."
		"fallida": return failure_reason+" Abre el diario para reintentar desde el último punto."
		"completada": return "La fiesta terminó. Mariana se ha marchado de la ciudad."
	return "Encargo del jefe: infiltración, cuchillo y salida discreta."

func _goal() -> Vector3:
	match phase:
		"reunion": return game.misiones.contacts.carnicero.global_position
		"preparativos":return FamilyPlace.FAMILY_DOOR
		"explorar": return Place.world(Vector3(8,0.1,7))
		"mariana": return Place.world(Place.TERRACE)
		"seguir": return actors.ernesto.global_position if actors.has("ernesto") else Place.world(Place.ROUTE[0])
		"huir": return Place.world(Place.EXIT)
	return Place.world(Place.ENTRY)

func destination_name() -> String:
	match phase:
		"reunion": return "El Carnicero · Parque, acceso sur"
		"preparativos":return "Armando · Casa familiar"
		"viaje": return "Salón Aurora · Entrada principal"
		"explorar": return "Invitado · Salón principal"
		"mariana": return "Mariana · Terraza lateral"
		"seguir": return "Anfitrión · Despacho privado" if private_time>0 else "Anfitrión · Sigue el marcador"
		"huir": return "Salida · Acceso principal"
	return "Salón Aurora"

func steps_text() -> String:
	var steps=["Habla con Armando en casa","Entra al Salón Aurora","Habla con el invitado","Conoce a Mariana","Sigue al anfitrión y usa el cuchillo","Sal de la fiesta"]
	var index:int={"reunion":0,"preparativos":0,"viaje":1,"explorar":2,"mariana":3,"seguir":4,"huir":5,"mensajes":6}.get(phase,0)
	var text:=""
	for i in steps.size():
		text+=("✓ " if i<index else ("→ " if i==index else "· "))+steps[i]+"\n"
	return text.strip_edges()

func _refresh():
	var playing:bool=game.menu.state=="play" and not get_tree().paused and game.player.active and not game.player.dead
	tracker_panel.visible=playing and is_active() and bool(game.Settings.data.get("mission_details_visible",true))
	tracker.visible=tracker_panel.visible
	prompt.visible=playing and is_active()
	tracker.text="LA FIESTA\n"+destination_name()+" · %d m\n"%int(game.player.global_position.distance_to(_goal()))+objective()+"\n\n"+steps_text()
	if knife_issued: tracker.text+="\nCuchillo guardado · Se usa al acercarte al objetivo"
	if phase in ["seguir","huir"]: tracker.text+="\nSospecha: %d %% · Zona privada vigilada"%int(suspicion)
	tracker.text+=Hints.fmt("\n[{world_map}] Mapa · [{mission_journal}] Diario · [{mission_hud}] Ocultar")
	var action=interaction()
	prompt.text=Hints.fmt("[{mug}] ")+{"encargo":"Hablar del encargo principal","preparativos":"Hablar con Armando","entrada":"Presentarte en la entrada","informacion":"Hablar con el invitado","mariana":"Hablar con Mariana","cuchillo":Hints.fmt("Usar cuchillo · también [{shoot}]")}.get(action,"") if not action.is_empty() else ""
	if not is_active():
		_clear_marker()
		return
	var goal=_goal()
	if marker.is_empty():
		marker=[goal,Data.COLOR,"mission",destination_name()]
		game.markers.append(marker)
	else:
		marker[0]=goal
		marker[3]=destination_name()

func _checkpoint():
	checkpoint=phase
	match phase:
		"reunion","viaje": checkpoint_position=game.misiones.contacts.carnicero.global_position+Vector3(3,0.1,0)
		"preparativos":checkpoint_position=FamilyPlace.FAMILY_DOOR+Vector3(2,0,0)
		"explorar","mariana": checkpoint_position=Place.world(Vector3(-4,0.1,-3))
		"seguir": checkpoint_position=Place.world(Vector3(-28,0.1,9))
		"huir": checkpoint_position=Place.world(Vector3(24,0.1,20))
		"mensajes": checkpoint_position=Vector3(-328,0.15,210)
	game.checkpoint_pos=checkpoint_position+Vector3.UP*0.3

func _restore_world():
	if world_saved: game._apply_time(previous_hour)
	world_saved=false
	game.checkpoint_pos=previous_checkpoint

func fail(reason:String):
	if not is_active(): return
	scene.cancel()
	current_scene=""
	phase="fallida"
	failure_reason=reason
	_restore_world()
	_clear_cast()
	_revoke_knife()
	game.msg("Misión fallida · "+reason,5)
	_refresh()

func retry():
	if phase!="fallida" or game.player.dead: return
	if not game.misiones.party_unlocked():return
	if game.player.in_car!=null: game.player._exit_car()
	world_saved=true
	phase=checkpoint
	suspicion=0.0
	game.player.global_position=checkpoint_position+Vector3.UP*0.15
	game.player.velocity=Vector3.ZERO
	if fixes_time(): game._apply_time(18.0 if phase=="preparativos" else 21.0)
	if phase not in ["reunion","preparativos","viaje"]: _load_cast()
	if phase in ["reunion","preparativos","viaje","explorar","mariana","seguir"]: _issue_knife()
	if phase=="mensajes": _epilogue()
	game.player.refresh_vehicle_view()
	_checkpoint()
	_refresh()

func abandon():
	if phase=="completada": return
	if game.misiones.director.active and current_scene=="encargo": game.misiones.director.cancel()
	scene.cancel()
	current_scene=""
	phase="completada" if replaying else ""
	met_mariana=replaying
	target_down=replaying
	replaying=false
	_restore_world()
	_clear_cast()
	_revoke_knife()
	failure_reason=""
	suspicion=0
	_refresh()

func end_session():
	if is_active() or phase=="fallida": abandon()
	_revoke_knife()
	_clear_marker()

func _clear_marker():
	if not marker.is_empty(): game.markers.erase(marker)
	marker=[]

func _clear_cast():
	_clear_preparations()
	if is_instance_valid(proxy_actor):
		proxy_actor.hide()
		proxy_actor.set_process(false)
		proxy_actor.set_lod(false,false)
	if is_instance_valid(cast_root): cast_root.queue_free()
	cast_root=null
	party_music=null
	actors.clear()
	if is_instance_valid(room_stage): room_stage.queue_free()
	room_stage=null

func _epilogue():
	phase="mensajes"
	if game.player.in_car!=null: game.player._exit_car()
	game._apply_time(9.0)
	# Decorado pequeño de habitación usado sólo por la cinemática del teléfono.
	room_stage=Node3D.new()
	game.add_child(room_stage)
	room_stage.position=Vector3(0,-120,0)
	var wall=game.mat(Color("b9aa8d"))
	for pos in [Vector3(0,-0.1,0),Vector3(0,2.0,-3),Vector3(-4,2.0,0)]:
		game.add_box(room_stage,pos,Vector3(8,0.2,7) if pos.y<0 else (Vector3(8,4,0.2) if pos.z<0 else Vector3(0.2,4,7)),wall,false)
	game.add_box(room_stage,Vector3(-2,0.3,-1),Vector3(2,0.6,3),game.mat(Color("5b707b")),false)
	game.add_box(room_stage,Vector3(2,1.9,-2.87),Vector3(2,1.5,0.05),game.mat(Color("8eacbd"),0.8,0.0,true),false)
	Place.light(room_stage,Vector3(0,2.7,0),Color("fff0dc"),3.0,9)
	_make_proxy()
	actors.moises.global_position=room_stage.global_position+Vector3(0,0,0.5)
	actors.moises.face_dir(Vector3.BACK)
	_play_scene("mensajes")

func _complete():
	if phase=="completada": return
	var reward_due:=not paid
	phase="completada"
	paid=true
	replaying=false
	world_saved=false
	game._apply_time(9.0)
	game.player.global_position=Vector3(-328,0.15,210)
	game.player.velocity=Vector3.ZERO
	_clear_cast()
	_revoke_knife()
	_clear_marker()
	if reward_due: game.add_money(Data.REWARD)
	if reward_due and game.acto_tres!=null:game.acto_tres.restore({})
	game.save_game(game.player.global_position,false,false)
	game.msg("La fiesta · Misión completada · $%d"%Data.REWARD if reward_due else "La fiesta · Repetición completada",6)
	if game.acto_tres!=null:game.msg("Tus contactos tienen nuevos encargos. También puedes volver a ver a tu familia.",7)
	_refresh()

func serialize() -> Dictionary:
	var completed:=paid or phase=="completada"
	return {"version":5,"fase":"completada" if completed else "","mariana":completed,"objetivo_muerto":completed,"pagada":completed,"charla_armando":preparations_seen or completed}

func persistence_position(requested:Vector3) -> Vector3:
	return previous_checkpoint if is_active() or phase=="fallida" else requested

func persistence_hour(requested:float) -> float:
	return previous_hour if is_active() or phase=="fallida" else requested

func restore(data:Dictionary):
	scene.cancel()
	_clear_cast()
	_clear_marker()
	_revoke_knife()
	var saved_phase:=str(data.get("fase",""))
	paid=bool(data.get("pagada",false)) or saved_phase=="completada"
	preparations_seen=bool(data.get("charla_armando",paid)) or paid
	phase="completada" if paid else ""
	# Migración de los guardados anteriores: no reactivar una fiesta interrumpida.
	if not saved_phase.is_empty() and saved_phase!="completada" and data.has("checkpoint_anterior"):
		game.checkpoint_pos=data["checkpoint_anterior"]
		game.player.global_position=game.checkpoint_pos+Vector3.UP*0.15
		game.player.velocity=Vector3.ZERO
		game._apply_time(float(data.get("hora_anterior",10.0)))
	met_mariana=paid
	target_down=paid
	replaying=false
	failure_reason=""
	checkpoint="reunion"
	current_scene=""
	suspicion=0
	world_saved=false
	_refresh()

func journal(parent:Node):
	var system=game.misiones
	system._jlabel(parent,"HISTORIA PRINCIPAL",21,Data.COLOR)
	var status:String="COMPLETADA" if phase=="completada" else ("EN CURSO" if is_active() else ("BLOQUEADA" if not system.party_unlocked() else "DISPONIBLE"))
	system._jlabel(parent,"LA FIESTA  ·  "+status,20,Color.WHITE)
	system._jlabel(parent,objective(),16,Color("d2d6de"))
	if phase!="completada":system._jlabel(parent,system.progression_text(),16,Color("dcb878"))
	var row=HBoxContainer.new()
	parent.add_child(row)
	if phase=="":
		var button=system._jbutton(row,"Ir con El Carnicero",_journal_start)
		button.disabled=not system.active_id.is_empty() or not system.party_unlocked()
	elif phase=="fallida":
		system._jbutton(row,"Reintentar desde el último punto",_journal_retry)
	if is_active() or phase=="fallida": system._jbutton(row,"Abandonar misión principal",_journal_abandon)

func _journal_start():
	game.misiones.close_journal()
	game.misiones.marked_contact="carnicero"
	game.misiones._update_marker()
	game.misiones._update_tracker()
	game.msg(Hints.fmt("Ve con El Carnicero y habla [{mug}] para aceptar La fiesta."),4)

func _journal_retry():
	game.misiones.close_journal()
	retry()

func _journal_abandon():
	game.misiones.close_journal()
	abandon()
