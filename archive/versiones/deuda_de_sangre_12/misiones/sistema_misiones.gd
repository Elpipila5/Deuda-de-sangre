extends Node
## Un encargo activo; identificadores de objetivos, pago único y persistencia.
const Data=preload("res://misiones/encargos.gd")
const Locations=preload("res://misiones/locaciones.gd")
const Guard=preload("res://misiones/guardia.gd")
const Actor=preload("res://cinematicas/actor.gd")
const Director=preload("res://cinematicas/director.gd")
const TARGET_MODELS=["npc gangsta woman.glb","nuevos/rival_hombre.glb"]
var game:Node
var director:CanvasLayer
var contacts:Dictionary={}
var completed:Array[String]=[]
var active_id:String=""
var phase:String=""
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
		pad_button.button_index=JOY_BUTTON_RIGHT_STICK
		InputMap.action_add_event("mission_journal",pad_button)
	for id in Data.ORDER:
		var info:Dictionary=Data.get_definition(id)
		var actor:=_make_contact(id,info["contacto"],info["nombre"],info["color"])
		contacts[id]=actor
		game.markers.append([actor.global_position,info["color"],"contact",info["nombre"]])
	_build_overlay()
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
func _label_3d(parent:Node3D,title:String,color:Color,height:float)->void:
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
	tracker=Label.new()
	tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker.position=Vector2(-350,148)
	tracker.size=Vector2(330,210)
	tracker.add_theme_font_size_override("font_size",18)
	tracker.add_theme_color_override("font_shadow_color",Color.BLACK)
	tracker.add_theme_constant_override("shadow_offset_x",1)
	tracker.add_theme_constant_override("shadow_offset_y",2)
	tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(tracker)
	prompt=Label.new()
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position=Vector2(-360,-135)
	prompt.size=Vector2(720,30)
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",23)
	prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
	prompt.add_theme_constant_override("shadow_offset_y",2)
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(prompt)
func blocks_player_input()->bool:
	if director.active or is_instance_valid(journal):return true
	if not input_locked:return false
	if Time.get_ticks_msec()<unlock_at:return true
	for action in ["mug","shoot","aim","jump"]:
		if Input.is_action_pressed(action):return true
	input_locked=false
	return false
func _lock_input()->void:
	input_locked=true
	unlock_at=Time.get_ticks_msec()+180
func _can_play()->bool:
	return is_instance_valid(game.player) and game.player.active and not game.player.dead and game.menu.state=="play" and not get_tree().paused
func _process(delta:float)->void:
	var playing:=_can_play()
	tracker.visible=playing
	prompt.visible=playing
	if not playing:return
	blocks_player_input()
	_update_objective()
	tick+=delta
	if tick<0.15:return
	tick=0
	_update_tracker()
	var candidate:=_near_interaction()
	prompt.text=""
	if candidate=="recuperar":prompt.text="[E] Recuperar paquetes" if _living_guards()==0 else "Elimina a los guardias: %d restantes"%_living_guards()
	elif candidate=="llaves_auto":prompt.text="[E] Recoger las llaves del carro"
	elif not candidate.is_empty():prompt.text="[E] Hablar con "+str(Data.DEFINITIONS[candidate]["nombre"])
func _can_reach(actor:Node3D)->bool:
	if game.player.global_position.distance_to(actor.global_position)>3.2:return false
	var query:=PhysicsRayQueryParameters3D.create(game.player.global_position+Vector3.UP*1.25,actor.global_position+Vector3.UP,1)
	query.exclude=[game.player.get_rid()]
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit["collider"]==actor
func _near_interaction()->String:
	if game.player.in_car!=null:return ""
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
	var id:=_near_interaction()
	if id.is_empty():return false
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
		game.msg("Llaves recogidas. Saca el carro de la cochera [F].",4)
		_update_marker()
		return true
	if not active_id.is_empty() and active_id!=id:game.msg("Termina o abandona el encargo actual desde [J].",3.5)
	elif active_id==id and phase!="volver":game.msg(_objective_text(),4)
	else:_start_cinematic(id,active_id==id,false)
	return true

func _start_cinematic(id:String,closing:bool,preview:bool)->bool:
	if director.active:return false
	pending_id=id
	pending_action="preview" if preview else ("complete" if closing else "accept")
	if not director.play(id,closing,game,preview):
		pending_id=""
		pending_action=""
		return false
	return true
func _cinematic_finished(_skipped:bool)->void:
	var id:=pending_id
	var action:=pending_action
	pending_id=""
	pending_action=""
	_lock_input()
	if action=="accept" and active_id.is_empty():_accept(id)
	elif action=="complete" and active_id==id and phase=="volver":
		if not completed.has(id):completed.append(id)
		completions[id]=int(completions.get(id,0))+1
		var reward:int=Data.DEFINITIONS[id]["recompensa"]
		# Vaciar el encargo antes de pagar impide cobrar dos veces la misma vuelta.
		active_id=""
		phase=""
		marked_contact=""
		_clear_objectives()
		game.add_money(reward)
		game.msg("Encargo completado · +$%d · Habla otra vez para una nueva ubicación. Guarda en un punto verde."%reward,6)
	_update_tracker()

func _accept(id:String)->void:
	if not active_id.is_empty() or not Data.DEFINITIONS.has(id):return
	active_id=id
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
	if not _spawn_objectives({}):
		fail("No hay espacio libre dentro de la cochera. Intenta otra vez.")
		return
	_spawn_guards([])
	game.msg("Nuevo encargo: %s · %s"%[Data.DEFINITIONS[id]["titulo"],_site_name()],5)
	_update_marker()

func _spawn_objectives(saved:Dictionary)->bool:
	if active_id.is_empty():return true
	var info:Dictionary=Data.get_definition(active_id)
	var pos:Vector3=Locations.objective(active_id,site_index)
	if active_id=="llaves":
		var yaw:=float(saved.get("giro",Locations.get_site(active_id,site_index)["giro"]))
		var available:Variant=_free_car_position(saved.get("pos",pos),yaw)
		if available==null:return false
		mission_car=game.spawn_parked_at(available,yaw,Color("696e65"),false)
		mission_car.body_mat.roughness=0.92
		mission_car.body_mat.metallic=0.1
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

func _free_car_position(preferred:Vector3,yaw:float=0.0)->Variant:
	# Nunca trasladar el objetivo al parque si su plaza está ocupada.
	var positions:Array[Vector3]=[preferred]
	for off in [-3.0,3.0]:positions.append(preferred+Basis(Vector3.UP,yaw)*Vector3(off,0,0))
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.3,1.4,4.9)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1|2|8
	query.exclude=[game.player.get_rid()]
	for pos in positions:
		query.transform=Transform3D(Basis(Vector3.UP,yaw),pos+Vector3.UP*0.9)
		if game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return pos
	return null

func _update_objective()->void:
	if active_id.is_empty():return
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
				game.msg("Auto entregado. Baja con [F] y habla con El Llaves [E].",5)
	if active_id=="zen" and phase=="objetivo" and not is_instance_valid(receiver):
		fail("Se perdieron los paquetes. Vuelve con Zen para reintentar.")
		return
	_update_marker()

func npc_killed(npc:Node,by_player:bool)->void:
	if active_id.is_empty():return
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
	return str(Locations.get_site(active_id,site_index)["nombre"]) if not active_id.is_empty() else ""

func _spawn_guard(points:Array)->Node3D:
	var guard=Guard.new()
	game.add_child(guard)
	guard.setup(game,points[0],false,true,points[0],"rival",3.0)
	guard.configure(points)
	return guard

func _spawn_guards(saved:Array)->void:
	guards.clear()
	if active_id.is_empty() or phase=="volver":return
	var posts:Array=Locations.guard_posts(active_id,site_index)
	for i in posts.size():
		var state:Dictionary=saved[i] if i<saved.size() and saved[i] is Dictionary else {}
		if bool(state.get("muerto",false)):
			guards.append(null)
			continue
		var guard:Node3D=_spawn_guard(posts[i])
		_label_3d(guard,"Guardia",Color("e35e5e"),2.1)
		guard.health=clampf(float(state.get("salud",70.0)),1,70)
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
	_label_3d(key_pickup,"Llaves del carro [E]",Color("e8b65a"),0.7)
	_ring(key_pickup,0.35,Color("e8b65a"))

func fail(reason:String)->void:
	if active_id.is_empty():return
	active_id=""
	phase=""
	marked_contact=""
	_clear_objectives()
	game.msg("Encargo fallido · "+reason,5)
func _clear_objectives()->void:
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
func _goal()->Variant:
	if active_id.is_empty():return contacts[marked_contact].global_position if contacts.has(marked_contact) else null
	if phase=="volver":return contacts[active_id].global_position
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
		_label_3d(marker_visual,"▼",color,3.15)
	var radius:=3.5 if active_id=="llaves" and phase!="volver" and game.player.in_car==mission_car else 1.4
	if not is_equal_approx(marker_ring.mesh.top_radius,radius):
		marker_ring.mesh.top_radius=radius
		marker_ring.mesh.bottom_radius=radius
	marker[0]=goal
	marker[1]=color
	marker_visual.global_position=Vector3(goal.x,maxf(goal.y,0.06),goal.z)
func _objective_text()->String:
	if active_id.is_empty():return "Busca un contacto para empezar o repetir un encargo."
	if phase=="volver":return "Vuelve con "+str(Data.DEFINITIONS[active_id]["nombre"])+" y habla [E]."
	if active_id=="carnicero":return ("Elimina al Cobrador y a sus escoltas." if not target_down else "Objetivo eliminado. Acaba con los escoltas.")+" Guardias: %d."%_living_guards()
	if active_id=="llaves":
		if not has_keys:return "Entra a la mansión y recoge las llaves de la mesa [E]."
		return "Lleva este carro al círculo del taller y detente." if game.player.in_car==mission_car else "Roba el carro de la cochera [F]. No lo destruyas."
	return "Elimina a los guardias (%d) y recupera los paquetes [E]."%_living_guards()

func _update_tracker()->void:
	if active_id.is_empty():
		tracker.modulate=Color("f2eee6")
		tracker.text="ENCARGOS REPETIBLES\n[J] Contactos y encargos\n[E] Hablar al acercarte\nCompletados: %d"%_total_completions()
		if not marked_contact.is_empty():tracker.text+="\n→ "+str(Data.DEFINITIONS[marked_contact]["nombre"])
	else:
		tracker.modulate=Data.DEFINITIONS[active_id]["color"].lightened(0.35)
		tracker.text=str(Data.DEFINITIONS[active_id]["titulo"]).to_upper()+"\n"+_site_name()+"\n"+_objective_text()+"\n[J] Encargos"
	var goal:Variant=_goal()
	if goal!=null:tracker.text+="  ·  %d m"%int(game.player.global_position.distance_to(goal))
func serialize()->Dictionary:
	var data:={"version":2,"completadas":completed.duplicate(),"activa":active_id,"fase":phase,"objeto":{},"ubicacion":site_index,"ultimas":last_sites.duplicate(),"veces":completions.duplicate(),"llaves":has_keys,"objetivo_muerto":target_down,"guardias":[],"modelo_objetivo":target_model_index,"ultimo_modelo_objetivo":last_target_model_index}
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
	var saved_id:=str(data.get("activa",""))
	var saved_phase:=str(data.get("fase",""))
	# Un encargo antiguo continúa disponible; sus objetivos cercanos no se restauran.
	if int(data.get("version",0))>=2 and Data.DEFINITIONS.has(saved_id) and saved_phase in ["objetivo","conducir","volver"]:
		active_id=saved_id
		phase=saved_phase
		site_index=clampi(int(data.get("ubicacion",0)),0,Locations.SITES[saved_id].size()-1)
		last_sites[saved_id]=site_index
		if saved_id=="carnicero":last_target_model_index=target_model_index
		if not _spawn_objectives(data.get("objeto",{})):
			fail("La posición guardada del carro está ocupada. Pide un nuevo encargo.")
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
	var box:=VBoxContainer.new()
	box.custom_minimum_size=Vector2(760,0)
	box.add_theme_constant_override("separation",12)
	center.add_child(box)
	_jlabel(box,"DEUDA DE SANGRE  /  ENCARGOS",28,Color.WHITE)
	_jlabel(box,"Habla con E para empezar o repetir. Tres destinos por encargo, sin repetir el anterior. Los contactos son puntos de color en el minimapa.",16,Color("a9b6c9"))
	for id in Data.ORDER:
		var info:Dictionary=Data.get_definition(id)
		var status:="EN CURSO" if id==active_id else ("REPETIR · %d completadas"%int(completions[id]) if completions.has(id) else "DISPONIBLE")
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
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		contents.add_child(row)
		_jbutton(row,"Marcar contacto",_mark_contact.bind(id))
	var footer:=HBoxContainer.new()
	footer.add_theme_constant_override("separation",15)
	box.add_child(footer)
	_jbutton(footer,"Volver al juego   [J / Esc]",close_journal)
	if not active_id.is_empty():_jbutton(footer,"Abandonar encargo",_abandon)
func _jlabel(parent:Node,text:String,font_size:int,color:Color)->void:
	var label:=Label.new()
	label.text=text
	label.add_theme_font_size_override("font_size",font_size)
	label.modulate=color
	parent.add_child(label)
func _jbutton(parent:Node,text:String,action:Callable)->void:
	var button:=Button.new()
	button.text=text
	button.focus_mode=Control.FOCUS_NONE
	button.custom_minimum_size.y=36
	button.add_theme_font_size_override("font_size",16)
	button.pressed.connect(action)
	parent.add_child(button)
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
func _mark_contact(id:String)->void:
	marked_contact=id
	close_journal()
	if not active_id.is_empty():game.msg("Sigue marcado el objetivo activo; los contactos tienen puntos de color.",4)
	_update_marker()
	_update_tracker()
func _abandon()->void:
	close_journal()
	fail("Lo abandonaste. Puedes pedirlo de nuevo al contacto.")
