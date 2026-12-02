extends CanvasLayer
## Montaje de despedida: familia, salida de la ciudad y cierre con el tema original.
signal finished
const Kit=preload("res://vehicle_kit.gd")
const Home=preload("res://historia/redencion_lugares.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
const DURATION=46.0
var game
var active:=false
var elapsed:=0.0
var ready_at:=0
var snapshot:Dictionary={}
var held:Array=[]
var cast:Dictionary={}
var camera:Camera3D
var vehicles:Node3D
var cars:Array=[]
var ui:Control
var shade:ColorRect
var fade:ColorRect
var title:Label
var subtitle:Label
var credit:Label
var skip_button:Button

func _init():process_mode=Node.PROCESS_MODE_ALWAYS;layer=36
func _ready():
	ui=Control.new();add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade=ColorRect.new();ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color(0,0,0,.12);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for top in [true,false]:
		var bar:=ColorRect.new();ui.add_child(bar)
		bar.color=Color("0b1018");bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:bar.offset_bottom=68
		else:bar.offset_top=-68
	title=_label(38,Color("ecd3a5"))
	subtitle=_label(21,Color("e7e9ee"))
	credit=_label(19,Color("d1d7df"))
	fade=ColorRect.new();ui.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color=Color.BLACK;fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	skip_button=Button.new();ui.add_child(skip_button)
	skip_button.text="Omitir final  [Esc / Start]"
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_button.offset_left=-282;skip_button.offset_top=-54
	skip_button.offset_right=-20;skip_button.offset_bottom=-16
	skip_button.pressed.connect(finish)
	ui.hide()
func _label(size:int,color:Color)->Label:
	var label:=Label.new();ui.add_child(label)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.offset_left=-570;label.offset_right=570
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return label
func begin(actors:Dictionary)->bool:
	if active:return false
	var p=game.player
	if is_instance_valid(p.in_car):p._exit_car()
	snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"camera":game.get_viewport().get_camera_3d(),"active":p.active,"cutscene":p.cutscene,"invulnerable":p.invulnerable,"hud":game.hud.visible,"overlay":game.misiones.overlay.visible,"menu":game.menu.state,"body":p.body.visible,"vm":p.vm.visible,"hour":game.hour}
	active=true;elapsed=0;ready_at=Time.get_ticks_msec()+250
	cast=actors.duplicate();held=FixedPose.capture(cast)
	p.close_wheel();p.holster_weapon();p.active=false;p.cutscene=true;p.invulnerable=true
	p.body.hide();p.vm.hide();p.velocity=Vector3.ZERO
	game.hud.hide();game.misiones.overlay.hide()
	game.menu.state="final_historia";get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game._apply_time(17.4)
	game.start_music()
	game.music.play(0)
	game._update_music(.05)
	camera=Camera3D.new();camera.near=.06;camera.far=2400
	game.add_child(camera);camera.make_current()
	vehicles=Node3D.new();vehicles.name="SalidaDeLaFamilia";game.add_child(vehicles)
	cars=[_car("car_sedan",Color("748d9c")),_car("car_suv",Color("b6ab91"))]
	ui.show();_update(0)
	return true
func _car(model:String,color:Color)->Node3D:
	var root:=Node3D.new();vehicles.add_child(root)
	var paint:=StandardMaterial3D.new();paint.albedo_color=color
	root.add_child(Kit.instance(model,{"body":paint}))
	for x in [-.9,.9]:
		for z in [-1.4,1.4]:
			var wheel=Kit.instance("wheel_suv" if model=="car_suv" else "wheel")
			root.add_child(wheel);wheel.position=Vector3(x,.40,z)
	return root
func _route(distance:float)->Vector3:
	if distance<0:return Vector3(405,.08,252-distance)
	if distance<52:return Vector3(405,.08,252-distance)
	return Vector3(405-minf(distance-52,83),.08,200)
func _process(delta:float):
	if not active:return
	elapsed+=delta
	_update(elapsed)
	if elapsed>=DURATION:finish()
func _update(time:float):
	if not active:return
	var distance:float=maxf(0,time-10)*4.3
	for i in cars.size():
		var at:=_route(distance-i*7)
		var next:=_route(distance-i*7+.15)
		cars[i].global_position=at
		if at.distance_squared_to(next)>.0001:cars[i].look_at(next)
	for actor in cast.values():
		if is_instance_valid(actor):actor.visible=time<10
	if time<10:
		var t:=smoothstep(0,10,time)
		camera.global_position=Home.DOOR+Vector3(9,5.6,-15).lerp(Vector3(7,3.8,-12),t)
		camera.look_at(Home.DOOR+Vector3(0,1,0));camera.fov=55
	elif time<24:
		camera.global_position=cars[0].global_position+Vector3(9,3.4,-10)
		camera.look_at((cars[0].global_position+cars[1].global_position)*.5+Vector3.UP*.7);camera.fov=59
	else:
		var t:=clampf((time-24)/12,0,1)
		camera.global_position=Vector3(365,14,223).lerp(Vector3(348,32,239),t)
		camera.look_at(cars[0].global_position+Vector3.UP);camera.fov=62
	# Fundidos breves entre planos y una tarjeta final sostenida.
	var black:float=maxf(1-clampf(time/1.3,0,1),clampf((time-35)/1.8,0,1))
	for transition in [10.0,24.0]:black=maxf(black,clampf(1-absf(time-transition)/.65,0,1))
	fade.color.a=black
	# El texto final se dibuja por encima del negro, sin perder legibilidad.
	if time>=36:
		ui.move_child(title,ui.get_child_count()-1);ui.move_child(subtitle,ui.get_child_count()-1);ui.move_child(credit,ui.get_child_count()-1);ui.move_child(skip_button,ui.get_child_count()-1)
		title.text="DEUDA DE SANGRE";title.offset_top=-116
		subtitle.text="FIN · Gracias por jugar";subtitle.offset_top=-38
		credit.text="Historia y personajes\nEquipo de Deuda de Sangre\n\nMoisés, Mariana y su familia · Un nuevo comienzo\nZen · Un camino propio";credit.offset_top=23
	else:
		title.text="EMPEZAR DE CERO" if time<10 else "LEJOS DE LOS NECIOS"
		title.offset_top=166
		subtitle.text="Esta vez, juntos." if time<10 else "El pasado no desaparece. El siguiente paso sí se puede elegir."
		subtitle.offset_top=218
		credit.text=""
func finish():
	if not active or Time.get_ticks_msec()<ready_at:return
	cancel();finished.emit()
func cancel():
	if not active:return
	active=false;ui.hide()
	FixedPose.restore(held);held.clear();cast.clear()
	if is_instance_valid(camera):camera.queue_free()
	camera=null
	if is_instance_valid(vehicles):vehicles.hide();vehicles.queue_free()
	vehicles=null;cars.clear()
	var p=game.player
	p.active=snapshot.active;p.cutscene=snapshot.cutscene;p.invulnerable=snapshot.invulnerable
	p.body.visible=snapshot.body;p.vm.visible=snapshot.vm;p.look_delta=Vector2.ZERO
	game.hud.visible=snapshot.hud;game.misiones.overlay.visible=snapshot.overlay
	game.menu.state=snapshot.menu;game._apply_time(snapshot.hour)
	if is_instance_valid(snapshot.get("camera")):snapshot.camera.make_current()
	else:p.cam.make_current()
	get_tree().paused=snapshot.paused;Input.mouse_mode=snapshot.mouse
	game.misiones._lock_input();p.refresh_vehicle_view();game._update_music(.1)
	snapshot.clear()
func _input(event:InputEvent):
	if not active:return
	var skip:bool=(event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]) or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START])
	if skip:get_viewport().set_input_as_handled();finish()
func _exit_tree():
	if active and is_instance_valid(game) and is_instance_valid(game.player):cancel()
