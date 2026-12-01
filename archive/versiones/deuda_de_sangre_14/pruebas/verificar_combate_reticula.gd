extends SceneTree
const Aim=preload("res://enemy_aim.gd")
const Targeting=preload("res://rocket_targeting.gd")
class Shooter extends Node3D:
	var game
var game
var p
var checks=0
var failures:Array[String]=[]
var samples={}
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("COMBATE_RETICULA ","OK " if valid else "FALLO ",label)
func settle():
	await physics_frame
	for i in 3:await process_frame
func new_car(at:Vector3):
	var car=game.CarScript.new();car.setup(Color.BLUE,game);game.add_child(car);car.global_position=at;car.set_physics_process(false)
	return car
func new_wall(at:Vector3):
	var wall=StaticBody3D.new();wall.collision_layer=1;game.add_child(wall)
	var cs=CollisionShape3D.new();cs.shape=BoxShape3D.new();cs.shape.size=Vector3(9,8,1);wall.add_child(cs);wall.global_position=at
	return wall
func lock_frames(count:int=42):
	for i in count:p._update_lock(1.0/60.0)
func run():
	seed(22112026);game=load("res://main.tscn").instantiate();root.add_child(game)
	for i in 12:await process_frame
	game.set_process(false);game.set_physics_process(false);game.menu.state="play";game.menu.root.hide();game._start_game()
	p=game.player;p.set_physics_process(false);p.invulnerable=false;p.health=1000000;p.armor=0
	game.misiones.set_process(false);game.misiones.input_locked=false
	for actor in get_nodes_in_group("npc")+get_nodes_in_group("car"):actor.set_physics_process(false)
	p.global_position=Vector3(0,300,0);p.rotation=Vector3.ZERO;p.head.rotation=Vector3.ZERO;p.cam.position=Vector3.ZERO;p.cam.rotation=Vector3.ZERO;p.cam.fov=32.0;p.third_person=false
	p.give_weapon(7);p.select_weapon(7);p.aiming=true
	var car=new_car(Vector3(2.5,300,-40));await settle()
	var ray=PhysicsRayQueryParameters3D.create(p.cam.global_position,p.cam.global_position-p.cam.global_basis.z*500,1|8)
	var old_hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
	verify("punto central anterior no toca este auto",old_hit.is_empty() or old_hit.collider!=car)
	p._update_lock(1.0/60.0)
	verify("cuadricula adquiere auto fuera del puntito",p.lock_target==car and p.lock_state==1)
	lock_frames()
	verify("fijacion completa en el area real",p.lock_target==car and p.lock_state==2)
	Input.action_press("aim");game.hud._process(0.0);game.hud.rocket_scope._process(0.0)
	verify("bazooka tiene reticula propia sin mira circular roja",game.hud.rocket_scope.visible and not game.hud.scope.visible)
	verify("HUD y captura usan el mismo rectangulo",Targeting.capture_rect(game.hud.rocket_scope.size).is_equal_approx(Targeting.capture_rect(p.cam.get_viewport().get_visible_rect().size)))
	verify("reticula confirma fijacion y progreso",game.hud.rocket_scope.state==2 and is_equal_approx(game.hud.rocket_scope.progress,1.0) and game.hud.rocket_scope.target_box.has_area())
	var other=new_car(Vector3(-2.4,300,-39));await settle();p._update_lock(0.1)
	verify("otro auto en la cuadrícula no roba la fijacion",p.lock_target==car and p.lock_state==2)
	other.queue_free();await settle()
	car.global_position.x=12.0;await settle();p._update_lock(0.1)
	verify("salir de la cuadrícula elimina fijacion",p.lock_target==null and p.lock_state==0)
	car.global_position.x=2.5;var wall=new_wall(Vector3(1,301,-20));await settle();p._update_lock(1.0)
	verify("area amplia no fija a traves de paredes",p.lock_target==null)
	wall.queue_free();await settle();lock_frames()
	verify("retirar obstaculo permite recuperar fijacion",p.lock_target==car and p.lock_state==2)
	car.dead=true;p._update_lock(0.1)
	verify("vehiculo destruido no es objetivo",p.lock_target==null)
	car.dead=false;car.global_position=Vector3(0,300,-510);await settle();p._update_lock(0.1)
	verify("se conserva alcance maximo de 500 metros",p.lock_target==null)
	car.global_position=Vector3(2.5,300,-40);await settle();lock_frames()
	p.mag[7]=1;p._shoot()
	verify("cohete conserva objetivo teledirigido",game.rockets.size()==1 and game.rockets[0].target==car)
	for rocket in game.rockets:rocket.node.queue_free()
	game.rockets.clear();Input.action_release("aim");p._weapon_input();game.hud._process(0.0)
	verify("soltar mira limpia la reticula y el objetivo",not game.hud.rocket_scope.visible and p.lock_target==null)
	p.give_weapon(6);p.select_weapon(6);Input.action_press("aim")
	for i in 60:p._weapon_input()
	game.hud._process(0.0)
	verify("francotirador conserva mira y zoom propios",game.hud.scope.visible and not game.hud.rocket_scope.visible and absf(p.cam.fov-18.0)<0.01)
	Input.action_release("aim");p.holster_weapon();car.queue_free();await settle()
	# Tiros reales contra la capsula del jugador: un fallo visual nunca quita vida.
	var shooter=Shooter.new();shooter.game=game;game.add_child(shooter);shooter.global_position=Vector3(0,300,20)
	p.velocity=Vector3.ZERO;await settle()
	for role in ["foot","guard","heli"]:
		var hits=0;var misses_clean=true;var misses_visible=true
		var origin=Vector3(0,301.4,20) if role!="heli" else Vector3(0,340,50)
		for i in 200:
			var health=p.health
			var shot=Aim.fire(shooter,p,origin,role,5.0)
			if shot.hit:hits+=1
			else:
				misses_clean=misses_clean and p.health==health
				misses_visible=misses_visible and absf(shot.end.x-p.global_position.x)>1.0
			if i%25==0:await settle()
		verify("enemigos aciertan y fallan con menor precision "+role,hits>0 and hits<80)
		verify("fallos no causan daño "+role,misses_clean)
		verify("trazadoras fallidas pasan fuera del jugador "+role,misses_visible)
		verify("moverse reduce precision enemiga "+role,Aim.probability(role,20,9)<Aim.probability(role,20,0))
		samples[role]={"disparos":200,"aciertos":hits}
	wall=new_wall(Vector3(0,301,10));await settle();var before=p.health
	var blocked=Aim.fire(shooter,p,Vector3(0,301.4,20),"guard",5.0)
	verify("cobertura impide tiros y daño",not blocked.fired and p.health==before)
	wall.queue_free();var cover=new_car(Vector3(0,300,10));await settle()
	for i in 60:Aim.fire(shooter,p,Vector3(0,301.4,20),"guard",5.0)
	verify("otro coche bloquea balas destinadas al jugador",p.health==before)
	cover.queue_free();await settle()
	var npc=game.NpcScript.new();game.add_child(npc);npc.setup(game,Vector3.ZERO,false,true,Vector3.ZERO,"rival",1.0);npc.global_position=Vector3(0,300,20);npc.set_physics_process(false);npc.shoot_cd=0.0;npc._cop(1.0/60.0,p)
	verify("rival deja mas tiempo entre tiros",npc.shoot_cd>=1.0)
	var guard=load("res://misiones/guardia.gd").new();game.add_child(guard);guard.setup(game,Vector3.ZERO,false,true,Vector3.ZERO,"rival",1.0);guard.global_position=Vector3(4,300,20);guard.post=guard.global_position;guard.set_physics_process(false);guard.shoot_cd=0.0;guard._cop(1.0/60.0,p)
	verify("guardias tambien usan cadencia mas accesible",guard.shoot_cd>=1.2)
	print("RESULTADO_COMBATE_RETICULA ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"muestra_tiros":samples,"area_720p":Targeting.capture_rect(Vector2(1280,720)).size}))
	Input.action_release("aim");paused=false
	for actor in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):actor.stop();actor.stream=null
	await create_timer(0.2).timeout
	game.queue_free();await settle();quit(0 if failures.is_empty() else 1)
