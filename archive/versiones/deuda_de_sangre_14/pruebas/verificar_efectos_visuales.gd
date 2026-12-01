extends SceneTree
var game
var checks=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("EFECTOS ","OK " if valid else "FALLO ",label)
func settle():
	for i in 3:await process_frame
func run():
	seed(21112026);game=load("res://main.tscn").instantiate();root.add_child(game)
	for i in 12:await process_frame
	game.set_process(false);game.set_physics_process(false);game.menu.state="play";game.menu.root.hide();game._start_game()
	game.misiones.set_process(false);game.player.set_physics_process(false)
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	var low=game.ExplosionFx.spawn(game,Vector3(800,120,800),12.0,0)
	var high=game.ExplosionFx.spawn(game,Vector3(820,120,800),12.0,3)
	verify("fuego humo y chispas independientes",high.emitters.size()==3 and high.get_node("Fuego").lifetime<high.get_node("Humo").lifetime)
	verify("fuego y humo usan laminas sin esfera naranja",high.get_node("Fuego").mesh is QuadMesh and high.get_node("Humo").mesh is QuadMesh)
	verify("humo compartido tambien con estelas",low.get_node("Humo").mesh==high.get_node("Humo").mesh and high.get_node("Humo").material_override==game.ExplosionFx.cloud_material(false))
	var count_low=0;var count_high=0
	for emitter in low.emitters:count_low+=emitter.amount
	for emitter in high.emitters:count_high+=emitter.amount
	verify("calidad baja reduce particulas sin eliminar capas",count_low<count_high and count_high<=90 and low.emitters.size()==3)
	verify("rafagas unicas sin bucles infinitos",high.emitters.all(func(e):return e.one_shot and e.lifetime<=3.0 and e.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	verify("destello no añade sombras costosas",not high.lamp.shadow_enabled)
	await settle();var age=high.age
	paused=true;await create_timer(0.2).timeout
	verify("pausa conserva la fase del efecto",is_equal_approx(high.age,age))
	paused=false
	for i in 12:game.ExplosionFx.spawn(game,Vector3(850+i,120,800),12.0,2)
	await settle()
	var effects=game.get_children().filter(func(n):return n.get_script()==game.ExplosionFx and not n.is_queued_for_deletion())
	verify("cadena de explosiones limitada a ocho efectos",effects.size()<=8)
	# Daño y alcance permanecen independientes del efecto visual.
	var center=Vector3(900,120,900)
	var near=game.NpcScript.new();game.add_child(near);near.setup(game,center,false,true,center,"civ",1.0);near.global_position=center+Vector3(0,0,1);near.set_physics_process(false)
	var far=game.NpcScript.new();game.add_child(far);far.setup(game,center,false,true,center,"civ",1.0);far.global_position=center+Vector3(0,0,20);far.set_physics_process(false)
	var health=far.health
	var car=game.CarScript.new();car.setup(Color.BLUE,game);game.add_child(car);car.global_position=center+Vector3(3,0,0);car.health=500;car.set_physics_process(false)
	game.player.health=1000;game.player.armor=0;game.player.global_position=center+Vector3(0,0,6)
	game.explode(center,12.0,100.0,false)
	verify("explosion conserva daño de NPC cercanos",near.mode=="dead")
	verify("explosion respeta alcance original",far.health==health)
	verify("explosion conserva reduccion de daño al coche",is_equal_approx(car.health,440.0))
	verify("explosion conserva daño al jugador",is_equal_approx(game.player.health,950.0))
	var woods=[]
	for node in game.find_children("*","GeometryInstance3D",true,false):
		var material=node.material_override
		if material is ShaderMaterial and material.shader.code.contains("vec3 wood =") and not woods.has(material):woods.append(material)
	verify("bancas comparten un material de madera",woods.size()==1)
	await create_timer(4.0).timeout;await settle()
	effects=game.get_children().filter(func(n):return n.get_script()==game.ExplosionFx and not n.is_queued_for_deletion())
	verify("explosiones liberan sus nodos al terminar",effects.is_empty())
	print("RESULTADO_EFECTOS_VISUALES ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"capacidad_efectos":8,"particulas_baja":count_low,"particulas_ultra":count_high,"limite":"prueba funcional sin renderizador GPU"}))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await settle();quit(0 if failures.is_empty() else 1)
