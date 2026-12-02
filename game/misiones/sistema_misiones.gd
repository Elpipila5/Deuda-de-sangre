extends Node
## Un encargo activo; identificadores de objetivos, pago único y persistencia.
const Data=preload("res://misiones/encargos.gd")
const Locations=preload("res://misiones/locaciones.gd")
const Guard=preload("res://misiones/guardia.gd")
const Actor=preload("res://cinematicas/actor.gd")
const Director=preload("res://cinematicas/director.gd")
const Hints=preload("res://input_hints.gd")
const Variants=preload("res://misiones/variantes.gd")
const Arrival=preload("res://cinematicas/alerta.gd")
const TARGET_MODELS=["npc gangsta woman.glb","nuevos/rival_hombre.glb"]
const REPEATS_REQUIRED=5
var game:Node
var director:CanvasLayer
var contacts:Dictionary={}
var completed:Array[String]=[]
var active_id:String=""
var phase:String=""
var active_variant:String="clasica"
var extra
var arrival
var alerts_seen:Dictionary={}
var selected_variants:Dictionary={}
var variant_completions:Dictionary={}
var pending_variant:String="clasica"
var pending_context:Dictionary={}
var marker_label:Label3D
var target:Node3D
var mission_car:Node3D
var receiver:Node3D
var marker:Array=[]
var marker_visual:Node3D
var marker_ring:MeshInstance3D
var marked_contact:String=""
var pending_id:String=""
var pending_action:String=""
var overlay:CanvasLayer
var tracker:Label
var tracker_panel:PanelContainer
var prompt:Label
var journal:Control
var journal_snapshot:Dictionary={}
var input_locked:bool=false
var unlock_at:int=0
var tick:float=0
var site_index:int=0
var last_sites:Dictionary={}
var completions:Dictionary={}
var guards:Array=[]
var key_pickup:Node3D
var has_keys:bool=false
var target_down:bool=false
var target_model_index:int=0
var last_target_model_index:int=-1
func _init()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
func _ready()->void:
	director=Director.new()
	add_child(director)
	director.finished.connect(_cinematic_finished)
	if not InputMap.has_action("mission_journal"):
		InputMap.add_action("mission_journal")
		var key:=InputEventKey.new()
		key.physical_keycode=KEY_J
		InputMap.action_add_event("mission_journal",key)
		var pad_button:=InputEventJoypadButton.new()
		pad_button.device=-1
		pad_button.button_index=JOY_BUTTON_RIGHT_STICK
		InputMap.action_add_event("mission_journal",pad_button)
	for id in Data.ORDER:
		var info:Dictionary=Data.get_definition(id)
		var actor:=_make_contact(id,info["contacto"],info["nombre"],info["color"])
		contacts[id]=actor
		game.markers.append([actor.global_position,info["color"],"contact",info["nombre"]])
	_build_overlay()
	extra=Variants.new(self)
	extra.build_overlay(overlay)
	arrival=Arrival.new()
	add_child(arrival)
	arrival.setup(self)
func _make_contact(id:String,pos:Vector3,title:String,color:Color)->Node3D:
	var body:=StaticBody3D.new()
	body.name="Contacto_"+id
	body.collision_layer=1
	body.collision_mask=0
	game.add_child(body)
	body.position=pos
	var collision:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.30
	capsule.height=1.72
	collision.shape=capsule
	collision.position.y=0.86
	body.add_child(collision)
	var actor=Actor.new()
	body.add_child(actor)
	actor.setup(id)
	actor.rotation.y=PI/2.0 if id!="llaves" else -PI/2.0
	_label_3d(body,title,color,2.15)
	_ring(body,0.55,color)
	return body
func _make_packages(pos:Vector3,color:Color)->Node3D:
	var body:=StaticBody3D.new()
	body.name="PaquetesDeZen"
	body.collision_layer=1
	body.collision_mask=0
	game.add_child(body)
	body.position=pos
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(0.85,0.6,0.6)
	collision.shape=shape
	collision.position.y=0.30
	body.add_child(collision)
	for item in [Vector3(-0.2,0.16,0),Vector3(0.2,0.16,0),Vector3(0,0.46,0)]:
		game.add_box(body,item,Vector3(0.38,0.28,0.50),game.mat(Color("796451"),0.95),false)
		game.add_box(body,item+Vector3(0,0.145,0),Vector3(0.08,0.008,0.51),game.mat(Color("c6b99e"),0.95),false)
	_label_3d(body,"Paquetes de Zen",color,1.15)
	_ring(body,0.8,color)
	return body
func _label_3d(parent:Node3D,title:String,color:Color,height:float)->Label3D:
	var label:=Label3D.new()
	label.text=title
	label.position.y=height
	label.font_size=30
	label.pixel_size=0.006
	label.modulate=color
	label.outline_size=8
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=65
	parent.add_child(label)
	return label
func _ring(parent:Node3D,radius:float,color:Color)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=0.02
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(color,0.35)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.material_override=material
	instance.position.y=0.025
	parent.add_child(instance)
	return instance
func _build_overlay()->void:
	overlay=CanvasLayer.new()
	overlay.layer=12
	add_child(overlay)
	tracker_panel=PanelContainer.new()
	overlay.add_child(tracker_panel)
	tracker_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker_panel.offset_left=-392
	tracker_panel.offset_right=-16
	tracker_panel.offset_top=148
	tracker_panel.custom_minimum_size.x=376
	tracker_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("101822e8")
	style.set_corner_radius_all(8)
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(edge,14)
	tracker_panel.add_theme_stylebox_override("panel",style)
	tracker=Label.new()
	tracker_panel.add_child(tracker)
	tracker.custom_minimum_size.x=344
	tracker.add_theme_font_size_override("font_size",18)
	tracker.add_theme_color_override("font_shadow_color",Color.BLACK)
	tracker.add_theme_constant_override("shadow_offset_x",1)
	tracker.add_theme_constant_override("shadow_offset_y",2)
	tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	prompt=Label.new()
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-360
	prompt.offset_right=360
	prompt.offset_top=-135
	prompt.offset_bottom=-105
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",23)
	prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
	prompt.add_theme_constant_override("shadow_offset_y",2)
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
func blocks_player_input()->bool:
	if game.desenlace!=null and game.desenlace.scene_active():return true
	if game.redencion!=null and game.redencion.scene_active():return true
	if game.introduccion!=null and game.introduccion.active:return true
	if game.acto_tres!=null and game.acto_tres.scene_active():return true
	if game.historia != null and game.historia.scene.active:return true
	if director.active or (arrival!=null and arrival.active) or is_instance_valid(journal):return true
	if not input_locked:return false
	if Time.get_ticks_msec()<unlock_at:return true
	# RT/LT y RB también son acelerador, freno y mandos de vuelo. Esperar su
	# liberación aquí detenía indefinidamente al jugador y a su cámara.
	input_locked=false
	return false
func _lock_input()->void:
	input_locked=true
	unlock_at=Time.get_ticks_msec()+180
func _can_play()->bool:
	return is_instance_valid(game.player) and game.player.active and not game.player.dead and game.menu.state=="play" and not get_tree().paused
func _process(delta:float)->void:
	var playing:=_can_play()
	if game.desenlace!=null and game.desenlace.has_destination():
		tracker_panel.hide();tracker.hide();prompt.hide()
		return
	if game.redencion!=null and (game.redencion.has_destination() or game.redencion.left_necios):
		tracker_panel.hide()
		tracker.hide()
		prompt.hide()
		return
	if game.acto_tres!=null and game.acto_tres.has_destination():
		tracker_panel.hide()
		tracker.hide()
		prompt.hide()
		return
	if game.historia != null and game.historia.is_active():
		tracker_panel.hide()
		tracker.hide()
		prompt.hide()
		return
	tracker.visible=playing
	tracker_panel.visible=playing and bool(game.Settings.data.get("mission_details_visible",true))
	prompt.visible=playing
	extra.refresh_clock(playing)
	if not playing:return
	extra.advance_time(delta)
	extra.refresh_clock(playing)
	blocks_player_input()
	_update_objective()
	tick+=delta
	if tick<0.15:return
	tick=0
	_update_tracker()
	if arrival.check_encounter():return
	var candidate:=_near_interaction()
	prompt.text=""
	if candidate.begins_with("variant_"):prompt.text=extra.interaction_prompt(candidate)
	elif candidate=="recuperar":prompt.text=Hints.fmt("[{mug}] Recuperar paquetes") if _living_guards()==0 else "Elimina a los guardias: %d restantes"%_living_guards()
	elif candidate=="llaves_auto":prompt.text=Hints.fmt("[{mug}] Recoger las llaves del carro")
	elif not candidate.is_empty():prompt.text=Hints.fmt("[{mug}] Hablar con ")+str(Data.DEFINITIONS[candidate]["nombre"])
func _can_reach(actor:Node3D)->bool:
	if game.player.global_position.distance_to(actor.global_position)>3.2:return false
	var query:=PhysicsRayQueryParameters3D.create(game.player.global_position+Vector3.UP*1.25,actor.global_position+Vector3.UP,1)
	query.exclude=[game.player.get_rid()]
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit["collider"]==actor
func _near_interaction()->String:
	if game.player.in_car!=null:return ""
	var special:String=extra.near_interaction() if active_variant!="clasica" else ""
	if not special.is_empty():return special
	if active_id=="zen" and phase=="objetivo" and is_instance_valid(receiver) and _can_reach(receiver):return "recuperar"
	if active_id=="llaves" and not has_keys and is_instance_valid(key_pickup) and _can_reach(key_pickup):return "llaves_auto"
	var nearest:=""
	var distance:=3.2
	for id in contacts:
		var actor:Node3D=contacts[id]
		var current:float=actor.global_position.distance_to(game.player.global_position)
		if current<distance and _can_reach(actor):
			distance=current
			nearest=id
	return nearest
func try_interact()->bool:
	if not _can_play() or blocks_player_input():return false
	if game.desenlace!=null:
		if game.desenlace.try_interact():return true
		if game.desenlace.is_active():return false
	if game.redencion!=null:
		if game.redencion.try_interact():return true
		if game.redencion.is_active():return false
	if game.historia != null and game.historia.try_interact():return true
	if game.acto_tres!=null and game.acto_tres.try_interact():return true
	if game.acto_tres!=null and game.acto_tres.is_active():return false
	if game.redencion!=null and game.redencion.left_necios:return false
	var id:=_near_interaction()
	if id.is_empty():return false
	if id.begins_with("variant_"):return extra.interact(id)
	if id=="recuperar":
		if _living_guards()>0:
			game.msg("Los paquetes siguen protegidos. Guardias restantes: %d"%_living_guards(),3)
			return true
		phase="volver"
		receiver.queue_free()
		receiver=null
		game.msg("Paquetes recuperados. Vuelve con Zen.",4)
		_update_marker()
		return true
	if id=="llaves_auto":
		has_keys=true
		key_pickup.queue_free()
		key_pickup=null
		if is_instance_valid(mission_car):mission_car.no_enter=false
		if active_variant=="sin_foto":extra.unlock_cars()
		game.msg("Llaves recogidas. Compara los tres candidatos con las dos pistas." if active_variant=="sin_foto" else Hints.fmt("Llaves recogidas. Saca el carro de la cochera [{interact}]."),4)
		_update_marker()
		return true
	if not active_id.is_empty() and active_id!=id:game.msg(Hints.fmt("Termina o abandona el encargo actual desde [{mission_journal}]."),3.5)
	elif active_id==id and phase!="volver":game.msg(_objective_text(),4)
	elif active_id==id:_start_cinematic(id,true,false)
	else:open_offer(id)
	return true

func _start_cinematic(id:String,closing:bool,preview:bool,variant:String="clasica")->bool:
	if game.redencion!=null and (game.redencion.is_active() or game.redencion.left_necios):return false
	if director.active or not Data.DEFINITIONS.has(id):return false
	if not preview and ((not closing and not active_id.is_empty()) or (closing and (active_id!=id or phase!="volver"))):return false
	if closing:variant=active_variant
	if not Data.valid_variant(id,variant):return false
	if not closing and not preview and not can_accept(id,variant):
		game.msg(lock_reason(id,variant),4)
		return false
	pending_id=id
	pending_variant=variant
	pending_context=extra.prepare_context(id,variant) if not closing else {}
	pending_action="preview" if preview else ("complete" if closing else "accept")
	var definition:Dictionary=Data.get_definition(id,variant,pending_context)
	if not director.play(id,closing,game,preview,definition):
		pending_id=""
		pending_action=""
		pending_variant="clasica"
		pending_context={}
		return false
	return true
func _cinematic_finished(_skipped:bool)->void:
	var id:=pending_id
	var action:=pending_action
	var variant:=pending_variant
	var context:=pending_context
	pending_variant="clasica"
	pending_context={}
	pending_id=""
	pending_action=""
	_lock_input()
	if action=="accept" and active_id.is_empty():_accept(id,variant,context)
	elif action=="complete" and active_id==id and phase=="volver":
		if not completed.has(id):completed.append(id)
		completions[id]=int(completions.get(id,0))+1
		var key:String=id+":"+active_variant
		variant_completions[key]=int(variant_completions.get(key,0))+1
		var reward:int=_active_definition()["recompensa"]
		# Vaciar el encargo antes de pagar impide cobrar dos veces la misma vuelta.
		active_id=""
		active_variant="clasica"
		phase=""
		marked_contact=""
		_clear_objectives()
		game.add_money(reward)
		game.save_game(game.player.global_position,false,false)
		game.msg("Encargo completado · +$%d · Habla otra vez para una nueva ubicación."%reward,6)
	_update_tracker()

func _active_definition()->Dictionary:
	return Data.get_definition(active_id,active_variant)

func normal_count(id:String)->int:
	return maxi(0,int(variant_completions.get(id+":clasica",0)))

func intermediate_count(id:String)->int:
	if not Data.VARIANTS.has(id):return 0
	return maxi(0,int(variant_completions.get(id+":"+str(Data.VARIANTS[id]["id"]),0)))

func can_accept(id:String,variant:String="clasica")->bool:
	if game.redencion!=null and game.redencion.left_necios:return false
	return Data.DEFINITIONS.has(id) and Data.valid_variant(id,variant) and (variant=="clasica" or normal_count(id)>=REPEATS_REQUIRED)

func lock_reason(id:String,variant:String)->String:
	if game.redencion!=null and game.redencion.left_necios:return "Elegiste dejar a los Necios. Sus encargos quedaron atrás."
	if not Data.DEFINITIONS.has(id):return "Este encargo no está disponible."
	if can_accept(id,variant):return ""
	return "Completa 5 encargos normales de %s para su misión intermedia (%d/5)."%[str(Data.DEFINITIONS[id]["nombre"]),mini(normal_count(id),REPEATS_REQUIRED)]

func party_unlocked()->bool:
	for id in Data.ORDER:
		if normal_count(id)<REPEATS_REQUIRED or intermediate_count(id)<REPEATS_REQUIRED:return false
	return true

func party_progress()->int:
	var count:=0
	for id in Data.ORDER:count+=mini(REPEATS_REQUIRED,normal_count(id))+mini(REPEATS_REQUIRED,intermediate_count(id))
	return count

func progression_text()->String:
	var text:="Requisito de La fiesta: %d/30\n"%party_progress()
	for id in Data.ORDER:
		text+="%s: normales %d/5 · intermedias %d/5\n"%[str(Data.DEFINITIONS[id]["nombre"]),mini(normal_count(id),5),mini(intermediate_count(id),5)]
	return text.strip_edges()

func _accept(id:String,variant:String="clasica",context:Dictionary={})->void:
	if game.redencion!=null and game.redencion.is_active():return
	if not active_id.is_empty() or not Data.DEFINITIONS.has(id) or not Data.valid_variant(id,variant):return
	if not can_accept(id,variant):
		game.msg(lock_reason(id,variant),4)
		return
	if game.historia!=null and game.historia.is_active():return
	game.hud.help_t=0
	active_id=id
	active_variant=variant
	phase="objetivo"
	marked_contact=""
	has_keys=false
	target_down=false
	if id=="carnicero":
		target_model_index=(last_target_model_index+1)%TARGET_MODELS.size()
		last_target_model_index=target_model_index
	var choices:Array=[]
	for i in Locations.SITES[id].size():
		if i!=int(last_sites.get(id,-1)):choices.append(i)
	site_index=int(choices[game.rng.randi_range(0,choices.size()-1)])
	last_sites[id]=site_index
	if active_variant!="clasica" and not extra.configure(context):
		fail(extra.failure_reason)
		return
	if not _spawn_objectives({}):
		fail(extra.failure_reason if active_variant!="clasica" else "No hay espacio libre dentro de la cochera. Intenta otra vez.")
		return
	_spawn_guards([])
	game.msg("Nuevo encargo: %s · %s"%[_active_definition()["titulo"],_site_name()],5)
	_update_marker()

func _spawn_objectives(saved:Dictionary)->bool:
	if active_id.is_empty():return true
	if active_variant!="clasica":return extra.spawn(saved)
	var info:Dictionary=Data.get_definition(active_id)
	var pos:Vector3=Locations.objective(active_id,site_index)
	if active_id=="llaves":
		var yaw:=float(saved.get("giro",Locations.get_site(active_id,site_index)["giro"]))
		var available:Variant=_free_car_position(saved.get("pos",pos),yaw)
		if available==null:return false
		mission_car=game.spawn_parked_at(available,yaw,Color("696e65"),false,false)
		mission_car.add_to_group("mission_critical")
		mission_car.body_mat.roughness=0.92
		mission_car.body_mat.metallic=0.1
		mission_car.body_mat.clearcoat_enabled=false
		mission_car.no_enter=not has_keys
		mission_car._part(Vector3(1.65,0.025,0.8),Vector3(0,0.89,-1.55),game.mat(Color("514b40"),0.95))
		mission_car._part(Vector3(0.025,0.17,0.38),Vector3(-0.96,0.64,-1.3),game.mat(Color("744c38"),0.95))
		mission_car.health=clampf(float(saved.get("salud",100.0)),1,100)
		_label_3d(mission_car,"Carro viejo del patrón",info["color"],2.2)
		if not has_keys:_make_keys()
	elif phase!="volver":
		if active_id=="carnicero" and not target_down:
			target=_spawn_guard([pos,pos+Vector3(2,0,0)])
			target.set_model(TARGET_MODELS[target_model_index])
			target.global_position=saved.get("pos",pos)
			target.health=clampf(float(saved.get("salud",160.0)),1,160)
			_label_3d(target,"El Cobrador · objetivo",info["color"],2.1)
		elif active_id=="zen":receiver=_make_packages(pos,info["color"])
	return true

func _free_car_position(preferred:Vector3,yaw:float=0.0,bounds:Vector3=Vector3(2.3,1.4,4.9))->Variant:
	# Nunca trasladar el objetivo al parque si su plaza está ocupada.
	var positions:Array[Vector3]=[preferred]
	for off in [-3.0,3.0]:positions.append(preferred+Basis(Vector3.UP,yaw)*Vector3(off,0,0))
	var shape:=BoxShape3D.new()
	shape.size=bounds
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1|2|8
	query.exclude=[game.player.get_rid()]
	for pos in positions:
		query.transform=Transform3D(Basis(Vector3.UP,yaw),pos+Vector3.UP*(bounds.y*0.5+0.2))
		if game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return pos
	return null

func _update_objective()->void:
	if active_id.is_empty():return
	if active_variant!="clasica":
		extra.update_objective()
		_update_marker()
		return
	if active_id=="carnicero" and phase=="objetivo":
		if not target_down and not is_instance_valid(target):
			fail("Se perdió el objetivo. Vuelve con El Carnicero para reintentar.")
			return
		_check_elimination()
	if active_id=="llaves":
		if not is_instance_valid(mission_car) or mission_car.dead:
			fail("El auto quedó destruido. Vuelve con El Llaves para reintentar.")
			return
		var delivery:Vector3=Data.DEFINITIONS["llaves"]["entrega"]
		var delivered:bool=mission_car.global_position.distance_to(delivery)<4 and absf(mission_car.speed)<1
		if phase=="volver" and not delivered:phase="conducir"
		if game.player.in_car==mission_car:
			if phase=="objetivo":
				game.add_heat(0.8)
				phase="conducir"
			if delivered and phase!="volver":
				phase="volver"
				game.msg(Hints.fmt("Auto entregado. Baja con [{interact}] y habla con El Llaves [{mug}]."),5)
	if active_id=="zen" and phase=="objetivo" and not is_instance_valid(receiver):
		fail("Se perdieron los paquetes. Vuelve con Zen para reintentar.")
		return
	_update_marker()

func npc_killed(npc:Node,by_player:bool)->void:
	if active_id.is_empty():return
	if active_variant!="clasica":
		extra.npc_killed(npc,by_player)
		return
	if npc==target and active_id=="carnicero" and phase=="objetivo":
		if not by_player:
			# La muerte se notifica dentro de _die; limpiar al terminar esa llamada.
			call_deferred("fail","Otro acabó con el objetivo. Vuelve con El Carnicero.")
			return
		target_down=true
	_check_elimination()

func _check_elimination()->void:
	if active_id=="carnicero" and phase=="objetivo" and target_down and _living_guards()==0:
		phase="volver"
		game.msg("Objetivo y escoltas eliminados. Vuelve con El Carnicero.",4)
		_update_marker()

func _living_guards()->int:
	var count:int=0
	for guard in guards:
		if is_instance_valid(guard) and guard.mode!="dead":count+=1
	return count

func _site_name()->String:
	if active_variant=="lista_negra" and phase!="volver":
		var goal=_goal()
		if goal!=null:
			for i in extra.targets.size():
				if not extra.targets_down[i] and is_instance_valid(extra.targets[i]) and extra.targets[i].global_position.is_equal_approx(goal):return str(Locations.get_site("carnicero",extra.target_sites[i])["nombre"])
	return str(Locations.get_site(active_id,site_index)["nombre"]) if not active_id.is_empty() else ""

func _spawn_guard(points:Array)->Node3D:
	var guard=Guard.new()
	guard.add_to_group("mission_critical")
	game.add_child(guard)
	guard.setup(game,points[0],false,true,points[0],"rival",3.0)
	guard.configure(points)
	guard.set_meta("mission_zone_index",site_index)
	return guard

func _spawn_guards(saved:Array)->void:
	guards.clear()
	if active_id.is_empty() or phase=="volver":return
	var posts:Array=Locations.guard_posts(active_id,site_index)
	var layout:Array=extra.guard_layout() if active_variant!="clasica" else []
	if not layout.is_empty():
		posts=[]
		for item in layout:posts.append(item["puntos"])
		saved=extra.guard_states(saved)
	for i in posts.size():
		var state:Dictionary=saved[i] if i<saved.size() and saved[i] is Dictionary else {}
		if bool(state.get("muerto",false)):
			guards.append(null)
			continue
		var guard:Node3D=_spawn_guard(posts[i])
		if not layout.is_empty():guard.set_meta("mission_zone_index",layout[i]["zona"])
		_label_3d(guard,"Guardia",Color("e35e5e"),2.1)
		var full_health:float=85.0 if active_variant=="ultimo_envio" else 70.0
		guard.health=clampf(float(state.get("salud",full_health)),1,full_health)
		guard.global_position=state.get("pos",posts[i][0])
		guards.append(guard)

func _make_keys()->void:
	key_pickup=Node3D.new()
	key_pickup.name="LlavesDelCarro"
	game.add_child(key_pickup)
	key_pickup.position=Locations.keys(site_index)
	var metal=game.mat(Color("e6be62"),0.3,0.6)
	var ring_mesh:=TorusMesh.new()
	ring_mesh.inner_radius=0.07
	ring_mesh.outer_radius=0.11
	var key_ring:=MeshInstance3D.new()
	key_ring.mesh=ring_mesh
	key_ring.material_override=metal
	key_ring.position=Vector3(-0.14,0.03,0)
	key_pickup.add_child(key_ring)
	game.add_box(key_pickup,Vector3(0.08,0.03,0),Vector3(0.3,0.04,0.045),metal,false)
	for x in [0.13,0.20]:game.add_box(key_pickup,Vector3(x,0.03,0.04),Vector3(0.035,0.04,0.09),metal,false)
	_label_3d(key_pickup,"Llaves del carro [E / RB]",Color("e8b65a"),0.7)
	_ring(key_pickup,0.35,Color("e8b65a"))

func fail(reason:String)->void:
	if active_id.is_empty():return
	active_id=""
	active_variant="clasica"
	phase=""
	marked_contact=""
	_clear_objectives()
	game.msg("Encargo fallido · "+reason,5)
	_update_tracker()
func _clear_objectives()->void:
	if arrival!=null:arrival.cancel()
	alerts_seen.clear()
	if extra!=null:extra.clear()
	var objects:Array=[target,mission_car,receiver,key_pickup]+guards
	guards.clear()
	key_pickup=null
	if is_instance_valid(mission_car) and game.player.in_car==mission_car:game.player._exit_car()
	target=null
	mission_car=null
	receiver=null
	for object in objects:
		if is_instance_valid(object):
			if object is CollisionObject3D:
				object.collision_layer=0
				object.collision_mask=0
			object.queue_free()
	_clear_marker()
func _clear_marker()->void:
	if not marker.is_empty():game.markers.erase(marker)
	marker=[]
	if is_instance_valid(marker_visual):marker_visual.queue_free()
	marker_visual=null
	marker_ring=null
	marker_label=null
func _goal()->Variant:
	if game.redencion!=null and game.redencion.left_necios:return null
	if active_id.is_empty():return contacts[marked_contact].global_position if contacts.has(marked_contact) else null
	if phase=="volver":return contacts[active_id].global_position
	if active_variant!="clasica":return extra.goal()
	if active_id=="carnicero":
		if not target_down and is_instance_valid(target):return target.global_position
		for guard in guards:
			if is_instance_valid(guard) and guard.mode!="dead":return guard.global_position
	if active_id=="llaves":
		if not has_keys and is_instance_valid(key_pickup):return key_pickup.global_position
		if is_instance_valid(mission_car):return mission_car.global_position if game.player.in_car!=mission_car else Data.DEFINITIONS["llaves"]["entrega"]
	if active_id=="zen" and is_instance_valid(receiver):return receiver.global_position
	return null

func _update_marker()->void:
	var goal:Variant=_goal()
	if goal==null:
		_clear_marker()
		return
	var id:=active_id if not active_id.is_empty() else marked_contact
	var color:Color=Data.DEFINITIONS[id]["color"]
	if marker.is_empty():
		marker=[goal,color,"mission"]
		game.markers.append(marker)
		marker_visual=Node3D.new()
		game.add_child(marker_visual)
		marker_ring=_ring(marker_visual,1.4,color)
		marker_label=_label_3d(marker_visual,"▼",color,3.15)
	var radius:=3.5 if active_variant=="clasica" and active_id=="llaves" and phase!="volver" and game.player.in_car==mission_car else 1.4
	var search:bool=extra.search_zone() if active_variant!="clasica" else false
	# El patio se localiza por el minimapa; ningún aro ni flecha identifica un candidato.
	marker_visual.visible=not search
	if search:radius=12.0
	elif active_variant=="sin_foto" and phase!="volver" and game.player.in_car!=null and extra.cars.has(game.player.in_car):radius=3.5
	if is_instance_valid(marker_label):marker_label.text="Zona de búsqueda" if search else "▼"
	if not is_equal_approx(marker_ring.mesh.top_radius,radius):
		marker_ring.mesh.top_radius=radius
		marker_ring.mesh.bottom_radius=radius
	marker[0]=goal
	marker[1]=color
	marker_visual.global_position=Vector3(goal.x,maxf(goal.y,0.06),goal.z)
func _objective_text()->String:
	if active_id.is_empty():return "Busca un contacto para empezar o repetir un encargo."
	if phase=="volver":return "Vuelve con "+str(Data.DEFINITIONS[active_id]["nombre"])+Hints.fmt(" y habla [{mug}].")
	if active_variant!="clasica":return extra.objective_text()
	if active_id=="carnicero":return ("Elimina al Cobrador y a sus escoltas." if not target_down else "Objetivo eliminado. Acaba con los escoltas.")+" Guardias: %d."%_living_guards()
	if active_id=="llaves":
		if not has_keys:return Hints.fmt("Entra a la mansión y recoge las llaves de la mesa [{mug}].")
		return "Lleva este carro al círculo del taller y detente." if game.player.in_car==mission_car else Hints.fmt("Roba el carro de la cochera [{interact}]. No lo destruyas.")
	return Hints.fmt("Elimina a los guardias (%d) y recupera los paquetes [{mug}].")%_living_guards()

func _update_tracker()->void:
	if active_id.is_empty():
		tracker.modulate=Color("f2eee6")
		tracker.text=Hints.fmt("ENCARGOS REPETIBLES\n[{mission_journal}] Contactos y encargos\n[{mug}] Hablar al acercarte\nCompletados: %d")%_total_completions()
		if not marked_contact.is_empty():tracker.text+="\n→ "+str(Data.DEFINITIONS[marked_contact]["nombre"])
	else:
		tracker.modulate=Data.DEFINITIONS[active_id]["color"].lightened(0.35)
		tracker.text=str(_active_definition()["titulo"]).to_upper()+"\n"+_site_name()+"\n"+_objective_text()+Hints.fmt("\n[{mission_journal}] Encargos")
	var goal:Variant=_goal()
	if goal!=null:tracker.text+="  ·  %d m"%int(game.player.global_position.distance_to(goal))
func serialize()->Dictionary:
	var data:={"version":3,"completadas":completed.duplicate(),"activa":active_id,"fase":phase,"objeto":{},"ubicacion":site_index,"ultimas":last_sites.duplicate(),"veces":completions.duplicate(),"llaves":has_keys,"objetivo_muerto":target_down,"guardias":[],"modelo_objetivo":target_model_index,"ultimo_modelo_objetivo":last_target_model_index}
	data["variante"]=active_variant
	data["extra"]=extra.serialize()
	data["alertas"]=alerts_seen.duplicate()
	data["selecciones"]=selected_variants.duplicate()
	data["veces_variante"]=variant_completions.duplicate()
	var object:Node3D=mission_car if active_id=="llaves" else target
	if is_instance_valid(object) and (active_id=="llaves" or not target_down):data["objeto"]={"pos":object.global_position,"giro":object.rotation.y,"salud":object.health}
	for guard in guards:
		if not is_instance_valid(guard) or guard.mode=="dead":data["guardias"].append({"muerto":true})
		else:data["guardias"].append({"muerto":false,"pos":guard.global_position,"salud":guard.health})
	return data

func _total_completions()->int:
	var total:int=0
	for value in completions.values():total+=int(value)
	return total

func restore(data:Dictionary)->void:
	_clear_objectives()
	completed.clear()
	active_variant="clasica"
	selected_variants={}
	for id in Data.ORDER:
		var selected:String=str(data.get("selecciones",{}).get(id,"clasica"))
		selected_variants[id]=selected if Data.valid_variant(id,selected) else "clasica"
	variant_completions=data.get("veces_variante",{}).duplicate()
	active_id=""
	phase=""
	marked_contact=""
	last_sites=data.get("ultimas",{}).duplicate()
	completions=data.get("veces",{}).duplicate()
	has_keys=bool(data.get("llaves",false))
	target_down=bool(data.get("objetivo_muerto",false))
	last_target_model_index=clampi(int(data.get("ultimo_modelo_objetivo",-1)),-1,TARGET_MODELS.size()-1)
	target_model_index=clampi(int(data.get("modelo_objetivo",maxi(last_target_model_index,0))),0,TARGET_MODELS.size()-1)
	for id in data.get("completadas",[]):
		if Data.DEFINITIONS.has(str(id)) and not completed.has(str(id)):
			completed.append(str(id))
			if not completions.has(id):completions[id]=1
	if not data.has("veces_variante"):
		for id in Data.ORDER:
			if completions.has(id):variant_completions[id+":clasica"]=int(completions[id])
	# Cada tipo tiene su propio contador: los sobrantes de otro encargo no sustituyen requisitos.
	for id in Data.ORDER:
		variant_completions[id+":clasica"]=normal_count(id)
		variant_completions[id+":"+str(Data.VARIANTS[id]["id"])]=intermediate_count(id)
		completions[id]=normal_count(id)+intermediate_count(id)
		if completions[id]>0 and not completed.has(id):completed.append(id)
		if not can_accept(id,str(selected_variants[id])):selected_variants[id]="clasica"
	var saved_id:=str(data.get("activa",""))
	var saved_phase:=str(data.get("fase",""))
	# Un encargo antiguo continúa disponible; sus objetivos cercanos no se restauran.
	if int(data.get("version",0))>=2 and Data.DEFINITIONS.has(saved_id) and saved_phase in ["objetivo","conducir","entregar","volver"] and can_accept(saved_id,str(data.get("variante","clasica"))):
		active_id=saved_id
		var restored_variant:String=str(data.get("variante","clasica"))
		active_variant=restored_variant if Data.valid_variant(saved_id,restored_variant) else "clasica"
		phase=saved_phase
		alerts_seen=data.get("alertas",{}).duplicate()
		site_index=clampi(int(data.get("ubicacion",0)),0,Locations.SITES[saved_id].size()-1)
		last_sites[saved_id]=site_index
		if saved_id=="carnicero":last_target_model_index=target_model_index
		var state:Dictionary=data.get("extra",{}) if active_variant!="clasica" else data.get("objeto",{})
		if active_variant!="clasica" and not extra.configure(state,true):
			fail(extra.failure_reason)
		elif not _spawn_objectives(state):
			fail(extra.failure_reason if active_variant!="clasica" else "La posición guardada del carro está ocupada. Pide un nuevo encargo.")
		else:_spawn_guards(data.get("guardias",[]))
	_update_marker()
	_update_tracker()

func _input(event:InputEvent)->void:
	if director.active:return
	if is_instance_valid(journal):
		if event.is_action_pressed("mission_journal") or event.is_action_pressed("ui_cancel"):
			close_journal()
			get_viewport().set_input_as_handled()
	elif _can_play() and event.is_action_pressed("mission_journal"):
		open_journal()
		get_viewport().set_input_as_handled()
func open_journal()->void:
	if not _can_play() or is_instance_valid(journal):return
	journal_snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"hud":game.hud.visible,"menu":game.menu.state}
	get_tree().paused=true
	game.menu.state="missions"
	game.hud.visible=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	journal=ColorRect.new()
	journal.color=Color("0b101bee")
	journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(journal)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal.add_child(center)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(840,minf(610.0,get_viewport().get_visible_rect().size.y-70.0))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	center.add_child(scroll)
	var box:=VBoxContainer.new()
	box.custom_minimum_size=Vector2(760,0)
	box.add_theme_constant_override("separation",12)
	scroll.add_child(box)
	_jlabel(box,"DEUDA DE SANGRE  /  HISTORIA Y ENCARGOS",28,Color.WHITE)
	if game.desenlace!=null:game.desenlace.journal(box)
	if game.redencion!=null:game.redencion.journal(box)
	if game.historia != null and (game.redencion==null or not game.redencion.left_necios):game.historia.journal(box)
	if game.acto_tres!=null:game.acto_tres.journal(box)
	if game.redencion!=null and game.redencion.left_necios:_jlabel(box,"Los encargos de los Necios quedaron atrás. Tu dinero, equipo y progreso se conservan.",17,Color("c8cfdb"))
	if game.redencion==null or not game.redencion.left_necios:_jlabel(box,Hints.fmt("Habla con {mug} para empezar o repetir. Tres destinos por encargo, sin repetir el anterior. Los contactos son puntos de color en el minimapa."),16,Color("a9b6c9"))
	for id in ([] if game.redencion!=null and game.redencion.left_necios else Data.ORDER):
		var chosen:String=str(selected_variants.get(id,"clasica"))
		var info:Dictionary=Data.get_definition(id,active_variant if id==active_id else chosen)
		var count:int=int(variant_completions.get(id+":"+chosen,0))
		var status:="EN CURSO" if id==active_id else ("REPETIR · %d completadas"%count if count>0 else "DISPONIBLE")
		var panel:=PanelContainer.new()
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("1b2434")
		style.border_color=info["color"]
		style.border_width_left=4
		style.content_margin_left=18
		style.content_margin_right=18
		style.content_margin_top=12
		style.content_margin_bottom=12
		panel.add_theme_stylebox_override("panel",style)
		box.add_child(panel)
		var contents:=VBoxContainer.new()
		contents.add_theme_constant_override("separation",6)
		panel.add_child(contents)
		_jlabel(contents,str(info["nombre"])+"  /  "+str(info["titulo"])+"  ·  "+status,20,info["color"])
		_jlabel(contents,str(info["lugar"])+"  ·  $"+str(info["recompensa"])+" por encargo",16,Color("c3cbd9"))
		_jlabel(contents,"Normales: %d · Intermedias: %d\n"%[normal_count(id),intermediate_count(id)]+("Intermedia desbloqueada" if normal_count(id)>=5 else lock_reason(id,str(Data.VARIANTS[id]["id"]))),16,Color("c3cbd9"))
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		contents.add_child(row)
		_jbutton(row,"Marcar contacto",_mark_contact.bind(id))
		var classic:Button=_jbutton(row,"Elegir normal",_select_variant.bind(id,"clasica"))
		var special:Button=_jbutton(row,"Elegir intermedia",_select_variant.bind(id,str(Data.VARIANTS[id]["id"])))
		classic.disabled=not active_id.is_empty()
		special.disabled=not active_id.is_empty() or not can_accept(id,str(Data.VARIANTS[id]["id"]))
	var footer:=HBoxContainer.new()
	footer.add_theme_constant_override("separation",15)
	box.add_child(footer)
	_jbutton(footer,Hints.fmt("Volver al juego   [{mission_journal} / {back}]"),close_journal)
	if not active_id.is_empty():_jbutton(footer,"Abandonar encargo",_abandon)
	var buttons=journal.find_children("*","Button",true,false)
	if not buttons.is_empty():buttons[0].grab_focus()
func _jlabel(parent:Node,text:String,font_size:int,color:Color)->void:
	var label:=Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.modulate=color
	parent.add_child(label)
func _jbutton(parent:Node,text:String,action:Callable)->Button:
	var button:=Button.new()
	button.text=text
	button.focus_mode=Control.FOCUS_ALL
	button.custom_minimum_size.y=36
	button.add_theme_font_size_override("font_size",16)
	button.pressed.connect(action)
	parent.add_child(button)
	game.menu._bind_hover_sounds(button)
	return button
func close_journal()->void:
	if not is_instance_valid(journal):return
	journal.hide()
	journal.queue_free()
	journal=null
	get_tree().paused=bool(journal_snapshot.get("paused",false))
	game.menu.state=journal_snapshot.get("menu","play")
	game.hud.visible=bool(journal_snapshot.get("hud",true))
	Input.mouse_mode=journal_snapshot.get("mouse",Input.MOUSE_MODE_CAPTURED)
	journal_snapshot.clear()
	_lock_input()
	if is_instance_valid(game.player):game.player.refresh_vehicle_view()
func _mark_contact(id:String)->void:
	marked_contact=id
	close_journal()
	if not active_id.is_empty():game.msg("Sigue marcado el objetivo activo; los contactos tienen puntos de color.",4)
	_update_marker()
	_update_tracker()
func _abandon()->void:
	close_journal()
	fail("Lo abandonaste. Puedes pedirlo de nuevo al contacto.")

func _select_variant(id:String,variant:String)->void:
	if not active_id.is_empty() or not Data.valid_variant(id,variant):return
	if not can_accept(id,variant):
		game.msg(lock_reason(id,variant),4)
		return
	selected_variants[id]=variant
	marked_contact=id
	close_journal()
	game.msg("Encargo elegido: "+str(Data.get_definition(id,variant)["titulo"])+". Habla con el contacto para aceptarlo.",4)
	_update_marker()
	_update_tracker()

func open_offer(id:String)->void:
	if game.redencion!=null and (game.redencion.is_active() or game.redencion.left_necios):
		game.msg("Elegiste dejar a los Necios. Sus encargos quedaron atrás." if game.redencion.left_necios else "Termina o abandona La última carga desde el diario.",4)
		return
	if game.acto_tres!=null and game.acto_tres.is_active():
		game.msg("Hay un encargo de la historia en curso. Puedes seguirlo o abandonarlo desde el diario.",4)
		return
	if game.historia != null and game.historia.is_active():
		game.msg("Hay una misión principal en curso. Puedes retomarla desde el diario.",4)
		return
	if not _can_play() or not active_id.is_empty() or is_instance_valid(journal) or not Data.DEFINITIONS.has(id):return
	journal_snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"hud":game.hud.visible,"menu":game.menu.state}
	game.player.close_wheel()
	get_tree().paused=true
	game.menu.state="missions"
	game.hud.visible=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	journal=ColorRect.new()
	journal.color=Color("0b101bf5")
	journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(journal)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal.add_child(center)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(840,minf(610.0,get_viewport().get_visible_rect().size.y-70.0))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	center.add_child(scroll)
	var box:=VBoxContainer.new()
	box.custom_minimum_size=Vector2(760,0)
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",14)
	scroll.add_child(box)
	_jlabel(box,"ENCARGOS / "+str(Data.DEFINITIONS[id]["nombre"]).to_upper(),28,Data.DEFINITIONS[id]["color"])
	_jlabel(box,"Elige un encargo. En Última salida tienes 4 minutos desde que termina la conversación." if id=="zen" else "Elige el trabajo que quieres aceptar.",17,Color("c3cbd9"))
	if id=="carnicero" and game.historia!=null: game.historia.contact_offer(box)
	if game.acto_tres!=null:game.acto_tres.contact_offer(box,id)
	if game.redencion!=null and game.redencion.stage()=="encargo":
		_jlabel(box,"El Llaves, Zen y el Carnicero quieren verte juntos en la base · La última carga.",18,Color("e8bbcc"))
		_jbutton(box,"Marcar reunión en la base",game.redencion.mark_next)
	var new_id:String=Data.VARIANTS[id]["id"]
	var preferred:String=str(selected_variants.get(id,"clasica"))
	var options:Array=[preferred,"clasica" if preferred!="clasica" else new_id]
	for variant in options:
		var info:Dictionary=Data.get_definition(id,variant)
		var panel:=PanelContainer.new()
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("1b2434")
		style.border_width_left=4
		style.border_color=info["color"]
		style.content_margin_left=18
		style.content_margin_right=18
		style.content_margin_top=12
		style.content_margin_bottom=12
		panel.add_theme_stylebox_override("panel",style)
		box.add_child(panel)
		var contents:=VBoxContainer.new()
		contents.add_theme_constant_override("separation",8)
		panel.add_child(contents)
		_jlabel(contents,("INTERMEDIA / " if variant!="clasica" else "NORMAL / ")+str(info["titulo"]),23,info["color"])
		_jlabel(contents,str(info.get("resumen",info["tipo"]))+" · Pago: $%d"%int(info["recompensa"]),17,Color("c3cbd9"))
		if not can_accept(id,str(variant)):_jlabel(contents,lock_reason(id,str(variant)),17,Color("d5b884"))
		var accept:Button=_jbutton(contents,"Aceptar: "+str(info["titulo"]),_take_offer.bind(id,str(variant)))
		accept.disabled=not can_accept(id,str(variant))
	_jbutton(box,Hints.fmt("Volver   [{back}]"),close_journal)
	var buttons=journal.find_children("*","Button",true,false)
	if not buttons.is_empty():buttons[0].grab_focus()

func _take_offer(id:String,variant:String)->void:
	if not active_id.is_empty():return
	if not can_accept(id,variant):
		game.msg(lock_reason(id,variant),4)
		return
	selected_variants[id]=variant
	close_journal()
	_start_cinematic(id,false,false,variant)
