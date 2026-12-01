extends SceneTree
## Recorre el bucle físico real: no llama _drive ni _player para simular movimiento.
var game
var p
var m
var checks=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("CONDUCCION ","OK " if valid else "FALLO ",label)
func axis(id:int,value:float,device:int=2):
	var event=InputEventJoypadMotion.new();event.axis=id;event.axis_value=value;event.device=device
	Input.parse_input_event(event);Input.flush_buffered_events()
func button(id:int,pressed:bool):
	var event=InputEventJoypadButton.new();event.button_index=id;event.pressed=pressed;event.device=2
	Input.parse_input_event(event);Input.flush_buffered_events()
func key(id:int,pressed:bool):
	var event=InputEventKey.new();event.keycode=id;event.physical_keycode=id;event.pressed=pressed
	Input.parse_input_event(event);Input.flush_buffered_events()
func frames(count:int):
	for i in count:await physics_frame
	await process_frame
func release():
	for id in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:axis(id,0.0)
	for id in [JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER]:button(id,false)
	for id in [KEY_W,KEY_S,KEY_SPACE,KEY_SHIFT]:key(id,false)
func run():
	seed(21112026)
	game=load("res://main.tscn").instantiate();root.add_child(game)
	for i in 12:await process_frame
	game.set_process(false);game.set_physics_process(false)
	game.menu.state="play";game.menu.root.hide();game._start_game()
	p=game.player;m=game.misiones;m.set_process(false);m.input_locked=false
	p.health=100000.0
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	var floor=StaticBody3D.new();floor.collision_layer=1;game.add_child(floor)
	var collision=CollisionShape3D.new();collision.shape=BoxShape3D.new();collision.shape.size=Vector3(1000,1,1000);collision.position.y=119.5;floor.add_child(collision)
	await frames(3)
	var car=game.CarScript.new();car.setup(Color.BLUE,game);game.add_child(car);car.global_position=Vector3(0,120.1,0)
	p.global_position=car.global_position+Vector3(-2.4,0,0);p.velocity=Vector3.ZERO
	await frames(3)
	button(JOY_BUTTON_Y,true);await frames(2);button(JOY_BUTTON_Y,false)
	verify("Y entra al coche en el bucle normal",p.in_car==car and car.driven)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	var start=car.global_position
	await frames(75)
	verify("RT desplaza realmente el coche",car.speed>8.0 and car.global_position.distance_to(start)>5.0)
	verify("camara sigue al coche durante aceleracion",p.global_position.distance_to(car.global_transform*car.seat)<1.0)
	var yaw=car.rotation.y;axis(JOY_AXIS_LEFT_X,0.8);await frames(25);axis(JOY_AXIS_LEFT_X,0.0)
	verify("stick gira el coche en marcha",absf(angle_difference(yaw,car.rotation.y))>0.1)
	# Abrir/cerrar repetidamente sin soltar RT reproducia la camara flotante indefinida.
	for attempt in 5:
		m.open_journal();await process_frame;m.close_journal();await frames(2)
	await frames(16)
	verify("diario no retiene bloqueo por gatillo mantenido",not m.blocks_player_input())
	verify("camara vuelve al coche sin esperar a soltar RT",p.global_position.distance_to(car.global_transform*car.seat)<1.0 and root.get_camera_3d()==p.cam)
	verify("cerrar diario no pausa la fisica del coche",car.is_physics_processing() and not paused and p.active)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0);axis(JOY_AXIS_TRIGGER_LEFT,1.0)
	var speed=car.speed;await frames(40)
	verify("LT frena con fisica activa",car.speed<speed-5.0)
	await frames(55)
	verify("LT permite marcha atras",car.speed<0.0)
	release();p._exit_car();car.set_physics_process(false);car.queue_free();await frames(3)
	var heli=game.HeliScript.new();heli.setup(game,"player");game.add_child(heli);heli.global_position=Vector3(100,135,100);heli.rotor_speed=38.0
	p._enter_car(heli);axis(JOY_AXIS_TRIGGER_RIGHT,1.0);axis(JOY_AXIS_LEFT_Y,-0.8)
	start=heli.global_position;await frames(60)
	verify("RT despega y stick desplaza helicoptero",heli.global_position.y>start.y+3.0 and Vector2(heli.global_position.x-start.x,heli.global_position.z-start.z).length()>3.0)
	yaw=heli.rotation.y;axis(JOY_AXIS_LEFT_X,-0.8);await frames(25);axis(JOY_AXIS_LEFT_X,0.0)
	verify("stick gira helicoptero con fisica activa",absf(angle_difference(yaw,heli.rotation.y))>0.1)
	for attempt in 5:
		m.open_journal();await process_frame;m.close_journal();await frames(2)
	await frames(16)
	verify("diario no bloquea altura ni camara del helicoptero",not m.blocks_player_input() and p.global_position.distance_to(heli.global_transform*heli.seat)<1.0)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0);axis(JOY_AXIS_TRIGGER_LEFT,1.0);await frames(35)
	verify("LT baja helicoptero",heli.vy<0.0)
	button(JOY_BUTTON_RIGHT_SHOULDER,true);m._lock_input();m.unlock_at=0;await frames(2)
	verify("bumper mantenido no congela jugador al reanudar",not m.blocks_player_input() and p.global_position.distance_to(heli.global_transform*heli.seat)<1.0)
	release();await frames(3)
	heli.global_position.y=135.0;heli.vy=0.0
	key(KEY_SPACE,true);await frames(25)
	verify("Espacio conserva ascenso con teclado",heli.vy>0.0)
	key(KEY_SPACE,false);key(KEY_SHIFT,true);await frames(35)
	verify("Shift conserva descenso con teclado",heli.vy<0.0)
	release();p._exit_car();heli.set_physics_process(false)
	print("RESULTADO_CONDUCCION_CAMARA ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"bucle":"fisica real con eventos Xbox"}))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await process_frame;await process_frame
	quit(0 if failures.is_empty() else 1)
