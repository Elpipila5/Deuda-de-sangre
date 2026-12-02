extends CanvasLayer
## El mundo se pausa; los decorados se reutilizan sin destruir materiales entre diálogos.
signal finished(skipped:bool)
const Data=preload("res://misiones/encargos.gd")
const Stage=preload("res://cinematicas/escenario.gd")
const Settings=preload("res://settings.gd")
const DialogueUI=preload("res://cinematicas/dialogo_ui.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
var active:bool=false
var game:Node
var root:Control
var stage:Node3D
var stages:Dictionary={}
var ui:Control
var viewport:SubViewport
var voice:AudioStreamPlayer
var lines:Array=[]
var line_index:int=0
var snapshot:Dictionary={}
var actor_poses:Array=[]
var input_ready_at:int=0
func _init()->void:
	layer=30
	process_mode=Node.PROCESS_MODE_ALWAYS
func _build_ui()->void:
	root=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(root)
	var container:=SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch=true
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(container)
	viewport=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.gui_disable_input=true
	container.add_child(viewport)
	ui=DialogueUI.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)
	ui.advance_requested.connect(advance)
	ui.skip_requested.connect(skip)
	voice=AudioStreamPlayer.new()
	add_child(voice)
func play(id:String,closing:bool=false,world:Node=null,preview:bool=false,definition_override:Dictionary={})->bool:
	if active or not Data.DEFINITIONS.has(id) or not is_inside_tree():return false
	game=world
	snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"disable_3d":get_viewport().disable_3d}
	if is_instance_valid(game):
		snapshot["player_active"]=game.player.active
		snapshot["hud_visible"]=game.hud.visible
		snapshot["menu_state"]=game.menu.state
		game.player.active=false
		game.hud.visible=false
		game.menu.state="cinematic"
	# El decorado usa su propio World3D; evitar dibujar también la ciudad detrás.
	get_viewport().disable_3d=true
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	active=true
	input_ready_at=Time.get_ticks_msec()+180
	var definition:Dictionary=definition_override if not definition_override.is_empty() else Data.get_definition(id)
	lines=definition["outro" if closing else "intro"]
	line_index=0
	if root==null:_build_ui()
	root.show()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if not stages.has(id):
		var created=Stage.new()
		viewport.add_child(created)
		created.build(id,definition["color"])
		stages[id]=created
	for key in stages:
		stages[key].visible=key==id
		stages[key].process_mode=Node.PROCESS_MODE_INHERIT if key==id else Node.PROCESS_MODE_DISABLED
		stages[key].camera.current=false
	stage=stages[id]
	Settings.apply_brightness(viewport.find_world_3d().environment)
	stage.camera.make_current()
	stage.set_shot("general",true)
	ui.configure(definition,closing,preview)
	_show_line()
	actor_poses=FixedPose.capture(stage.actors)
	return true
func _show_line()->void:
	var line:Dictionary=lines[line_index]
	ui.show_line(line.get("nombre",Data.actor_name(line["habla"])),line["texto"],line_index+1,lines.size())
	var shot:String=str(line.get("plano","moisex" if line["habla"]=="moisex" else "contacto"))
	stage.set_shot(shot,true)
	stage.set_speaker(line["habla"])
	voice.stop()
	var path:=str(line.get("voz",""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var stream:AudioStream=load(path) as AudioStream
		if stream!=null:
			voice.stream=stream
			voice.play()
func advance()->void:
	if not active or Time.get_ticks_msec()<input_ready_at:return
	if not ui.is_revealed():
		ui.reveal()
		return
	line_index+=1
	if line_index>=lines.size():_finish(false)
	else:_show_line()
func skip()->void:
	if active and Time.get_ticks_msec()>=input_ready_at:_finish(true)
func cancel()->void:
	if not active:return
	active=false
	voice.stop()
	root.hide()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	_restore()
func _input(event:InputEvent)->void:
	if not active:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:advance()
		elif event.keycode==KEY_ESCAPE:skip()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_A:advance()
		elif event.button_index==JOY_BUTTON_START:skip()
		get_viewport().set_input_as_handled()
func _finish(skipped:bool)->void:
	if not active:return
	active=false
	voice.stop()
	root.hide()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	_restore()
	finished.emit(skipped)
func _restore()->void:
	FixedPose.restore(actor_poses)
	actor_poses.clear()
	if snapshot.is_empty():return
	if is_instance_valid(game):
		if is_instance_valid(game.player):game.player.active=bool(snapshot.get("player_active",false))
		if is_instance_valid(game.hud):game.hud.visible=bool(snapshot.get("hud_visible",false))
		if is_instance_valid(game.menu):game.menu.state=snapshot.get("menu_state","play")
	if is_inside_tree():
		get_viewport().disable_3d=bool(snapshot.get("disable_3d",false))
		get_tree().paused=bool(snapshot["paused"])
	Input.mouse_mode=snapshot["mouse"]
	snapshot.clear()
func _exit_tree()->void:
	if active:
		active=false
		_restore()
