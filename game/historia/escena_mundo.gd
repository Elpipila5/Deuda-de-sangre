extends CanvasLayer
## Diálogo en el escenario jugable con restauración de cámara, pausa y controles.
signal finished
const Dialogue = preload("res://cinematicas/dialogo_ui.gd")
const ScriptData = preload("res://historia/fiesta_guion.gd")
const Phone = preload("res://historia/telefono.gd")
const Knife = preload("res://historia/cuchillo.gd")
const Sfx = preload("res://sfx.gd")
const Grip=preload("res://historia/agarre_cuchillo.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
const Voice=preload("res://dialogue_voice.gd")
var game
var active := false
var ui: Control
var camera: Camera3D
var lines: Array = []
var index := 0
var focus := {}
var actor_poses:Array=[]
var snapshot := {}
var ready_at := 0
var scene_id := ""
var speaker_names:Dictionary=ScriptData.NAMES.duplicate()
var skip_handler:Callable
var view_distance:=0.0
var camera_collision_mask:=1
var shot_settings:Dictionary={}
var phone:PanelContainer
var intro_left := 0.0
var impact_done := false
var film_knife:Node3D
var hand:Skeleton3D
var hand_index := -1
var hand_attachment:Node3D
var grip:Node3D
var shot_origin := Vector3.ZERO
var shot_side := Vector3.ZERO
var shot_point := Vector3.ZERO
var shot_time := 0.0
var impact:AudioStreamPlayer
var voice:AudioStreamPlayer
var voice_prefix:=""

func _init():
	layer=31
	process_mode=Node.PROCESS_MODE_ALWAYS
	process_priority=100

func _ready():
	ui=Dialogue.new()
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.advance_requested.connect(advance)
	ui.skip_requested.connect(skip)
	ui.hide()
	phone=Phone.new()
	add_child(phone)
	impact=AudioStreamPlayer.new()
	impact.stream=Sfx.noise_burst(0.12,25.0,0.08,0.15)
	impact.volume_db=-14.0
	add_child(impact)
	voice=Voice.new()
	voice.game=game
	add_child(voice)

func _layout_phone():
	var screen:Vector2=game.get_viewport().get_visible_rect().size
	var width:=minf(390,screen.x*0.4)
	phone.position=Vector2(screen.x-width-60,screen.y*0.11)
	phone.size=Vector2(width,screen.y*0.57)

func play(title:String, dialogue:Array, actors:Dictionary, id:="",line_prefix:="") -> bool:
	if active or dialogue.is_empty(): return false
	var player=game.player
	snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"camera":game.get_viewport().get_camera_3d(),"active":player.active,"cutscene":player.cutscene,"invulnerable":player.invulnerable,"hud":game.hud.visible,"overlay":game.misiones.overlay.visible,"menu":game.menu.state,"body":player.body.visible,"vm":player.vm.visible}
	active=true
	scene_id=id
	voice.clear()
	voice_prefix=line_prefix
	intro_left=0.0
	impact_done=false
	phone.clear()
	lines=dialogue
	focus=actors.duplicate()
	index=0
	ready_at=Time.get_ticks_msec()+180
	player.close_wheel()
	player.active=false
	player.cutscene=true
	player.invulnerable=true
	player.vm.hide()
	player.body.hide()
	game.hud.hide()
	game.misiones.overlay.hide()
	game.menu.state="story_scene"
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	camera=Camera3D.new()
	camera.near=0.06
	camera.far=700.0
	camera.fov=48.0
	game.add_child(camera)
	camera.make_current()
	ui.configure({"titulo":title,"color":ScriptData.COLOR},false,false)
	ui.show()
	show_line()
	actor_poses=FixedPose.capture(focus)
	if scene_id=="revelacion": _begin_attack()
	return true

func show_line():
	var entry:Array=lines[index]
	var who:String=entry[0]
	ui.show_line(speaker_names.get(who,who),entry[1],index+1,lines.size())
	voice.play_line(voice_prefix,index+1,who,str(entry[1]))
	if scene_id=="llamada_mariana":
		_layout_phone()
		phone.show_call("Mariana")
	if scene_id=="mensajes":
		_layout_phone()
		phone.show()
		if who=="mensaje" or index in [2,4]: phone.append_message(index,entry[1],who!="mensaje")
	var focus_key:String=str(entry[2] if entry.size()>2 else who)
	var subject=focus.get(focus_key,focus.get("moises"))
	if not is_instance_valid(subject): return
	var shot:Dictionary=shot_settings.get(focus_key,{})
	var point:Vector3=subject.global_position+Vector3.UP*float(shot.get("height",1.35))
	var side:Vector3=subject.global_transform.basis.x
	var forward:Vector3=-subject.global_transform.basis.z
	var distance:float=float(shot.get("distance",view_distance if view_distance>0 else (4.6 if scene_id=="objetivo" else 2.6)))
	camera.fov=float(shot.get("fov",48.0))
	var desired:Vector3=point+forward*distance+side*float(shot.get("side",0.9))+Vector3.UP*0.14
	if scene_id=="mensajes": desired=point+forward*2.8-side*1.0+Vector3.UP*0.2
	var query=PhysicsRayQueryParameters3D.create(point,desired,camera_collision_mask)
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): desired=hit.position+(point-hit.position).normalized()*0.22
	camera.global_position=desired
	if desired.distance_squared_to(point)>0.01: camera.look_at(point)
	shot_origin=desired
	shot_side=side
	shot_point=point
	shot_time=0.0
	for actor in focus.values():
		if is_instance_valid(actor) and actor.get("talking")!=null: actor.talking=actor==focus.get(who)

func _begin_attack():
	intro_left=1.2
	ui.hide()
	var hero=focus.moises
	var target=focus.ernesto
	hero.perform("cuchillo")
	film_knife=Knife.build()
	for node in hero.find_children("*","Skeleton3D",true,false):
		hand=node
		for i in hand.get_bone_count():
			if hand.get_bone_name(i).to_lower().ends_with("righthand"): hand_index=i;break
		if hand_index>=0:break
	if hand_index>=0:
		var key:String=hero.model._resolve(["cuchillo"])
		grip=Grip.new()
		film_knife.add_child(grip)
		grip.configure(hero,hand)
		# Calibrar una vez en el punto de impacto y conservar la unión a la palma.
		hero.model.animation_player.play(key,0)
		hero.model.animation_player.seek(0.56,true)
		grip._process_modification()
		var wrist:Transform3D=hand.global_transform*hand.get_bone_global_pose(hand_index)
		var palm:Vector3=wrist*Vector3(0,0.065,0.018)
		var basis:=Basis.looking_at(-hero.global_transform.basis.z,Vector3.UP)
		hand_attachment=Node3D.new()
		hand_attachment.name="AgarreManoDerecha"
		hero.add_child(hand_attachment)
		hand_attachment.global_transform=wrist
		hand_attachment.add_child(film_knife)
		film_knife.transform=wrist.affine_inverse()*Transform3D(basis,palm-basis*Vector3(0,0,0.035))
		hero.model.animation_player.seek(0,true)
		grip._process_modification()
		_update_held_knife()
	else:
		game.add_child(film_knife)
		film_knife.global_position=hero.global_position+Vector3.UP*1.1
	var midpoint:Vector3=(hero.global_position+target.global_position)*0.5+Vector3.UP*1.15
	var side:Vector3=target.global_transform.basis.x
	camera.global_position=midpoint+side*3.1+Vector3.UP*0.35
	camera.look_at(midpoint)

func _update_held_knife():
	if not is_instance_valid(hand_attachment) or not is_instance_valid(hand):return
	grip._process_modification()
	var wrist:Transform3D=hand.global_transform*hand.get_bone_global_pose(hand_index)
	hand_attachment.global_transform=Transform3D(wrist.basis.orthonormalized(),wrist.origin)
	grip.update_wrist(wrist.origin)

func _process(delta:float):
	if not active or not is_instance_valid(camera): return
	if intro_left>0.0:
		intro_left=maxf(0,intro_left-delta)
		_update_held_knife()
		if is_instance_valid(film_knife) and not is_instance_valid(hand_attachment):
			var origin:Vector3=focus.moises.global_position+Vector3.UP*1.1
			if is_instance_valid(hand) and hand_index>=0: origin=(hand.global_transform*hand.get_bone_global_pose(hand_index)).origin
			film_knife.global_position=origin
			var point:Vector3=focus.ernesto.global_position+Vector3.UP*1.15
			if origin.distance_squared_to(point)>0.01: film_knife.look_at(point)
		if intro_left<0.65 and not impact_done:
			impact_done=true
			focus.ernesto.perform("herido")
			impact.play()
		if intro_left<=0.0:
			_clear_attack()
			focus.moises.one_shot=""
			focus.moises.idle()
			if focus.moises.model.animation_player!=null:
				focus.moises.model.animation_player.seek(0,true)
			FixedPose.hold(focus.moises)
			FixedPose.hold(focus.ernesto)
			ui.show()
			show_line()
		return
	shot_time+=delta
	# Plano fijo durante cada intervención; show_line cambia el encuadre al hablar otro personaje.
	camera.global_position=shot_origin
	if camera.global_position.distance_squared_to(shot_point)>0.01: camera.look_at(shot_point)

func _clear_attack():
	if is_instance_valid(grip):grip.restore()
	if is_instance_valid(film_knife): film_knife.queue_free()
	if is_instance_valid(hand_attachment):hand_attachment.queue_free()
	if is_instance_valid(grip):grip.queue_free()
	film_knife=null
	hand_attachment=null
	grip=null
	hand=null
	hand_index=-1
	intro_left=0.0
	impact.stop()

func advance():
	if not active or Time.get_ticks_msec()<ready_at or intro_left>0.0: return
	if not ui.is_revealed():
		ui.reveal()
		return
	index+=1
	if index>=lines.size(): close()
	else: show_line()

func close():
	if not active or Time.get_ticks_msec()<ready_at: return
	cancel()
	finished.emit()

func skip():
	if not active or Time.get_ticks_msec()<ready_at:return
	if skip_handler.is_valid():skip_handler.call()
	else:close()

func cancel():
	if not active: return
	active=false
	voice.clear()
	voice_prefix=""
	_clear_attack()
	ui.hide()
	phone.clear()
	for actor in focus.values():
		if is_instance_valid(actor) and actor.get("talking")!=null: actor.talking=false
	FixedPose.restore(actor_poses)
	actor_poses.clear()
	focus.clear()
	if is_instance_valid(camera):
		camera.current=false
		camera.queue_free()
	camera=null
	var player=game.player
	player.active=snapshot.active
	player.cutscene=snapshot.cutscene
	player.invulnerable=snapshot.invulnerable
	player.body.visible=snapshot.body
	player.vm.visible=snapshot.vm
	player.look_delta=Vector2.ZERO
	game.hud.visible=snapshot.hud
	game.misiones.overlay.visible=snapshot.overlay
	game.menu.state=snapshot.menu
	if is_instance_valid(snapshot.get("camera")): snapshot.camera.make_current()
	else: player.cam.make_current()
	get_tree().paused=snapshot.paused
	Input.mouse_mode=snapshot.mouse
	game.misiones._lock_input()
	player.refresh_vehicle_view()
	snapshot.clear()

func _input(event:InputEvent):
	if not active: return
	var next:=false
	var skip:=false
	if event is InputEventKey and event.pressed and not event.echo:
		next=event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]
		skip=event.keycode==KEY_ESCAPE
	elif event is InputEventJoypadButton and event.pressed:
		next=event.button_index==JOY_BUTTON_A
		skip=event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]
	if next or skip:
		get_viewport().set_input_as_handled()
		if skip: self.skip()
		else: advance()

func _exit_tree():
	if active and is_instance_valid(game) and is_instance_valid(game.player): cancel()
