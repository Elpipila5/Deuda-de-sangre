extends SceneTree
const Visual=preload("res://characters/character_visual.gd")
const Ragdolls=preload("res://ragdoll.gd")
var game
var p
var safety
var checks:=0
var failures:Array[String]=[]
var samples:Array=[]
func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("ESTABILIDAD ","OK " if value else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func sample(label:String):
	var data:Dictionary=safety.snapshot();data["etapa"]=label;samples.append(data)
func racing(rounds:int):
	var a=game.acto_tres
	for i in rounds:
		a._spawn_race()
		for node in a.rivals:node.set_physics_process(false)
		a.race_car.set_physics_process(false)
		p._enter_car(a.race_car)
		p._exit_car()
		a._clear_race()
		await frames()
		game.hud._process(.016)
	verify("varias carreras retiran los cuatro vehículos sin referencias liberadas",a.rivals.is_empty() and not is_instance_valid(a.race_car) and p.in_car==null and (p.near_car==null or is_instance_valid(p.near_car)))
func joint_jobs(rounds:int):
	var r=game.redencion
	for i in rounds:
		r.down.clear()
		for j in r.TOTAL:r.down.append(false)
		r.phase="combate"
		var spawned:bool=r._spawn_job({})
		if not spawned:verify("se puede recrear el encargo sin objetos retenidos",false);break
		for n in r.gang:
			n.set_physics_process(false)
			n.take_damage(1000,p.global_position,false)
		r.mission_car.set_physics_process(false)
		r._count_down()
		verify("la tanda %d conserva las 16 bajas"%i,r.remaining()==0)
		r._cleanup_job();r.phase=""
		await frames(4)
	verify("las tandas del encargo conjunto limpian enemigos y carro",r.gang.is_empty() and not is_instance_valid(r.mission_car))
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(18)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play";game._start_game()
	p=game.player;safety=game.runtime_safety
	for c in [game.misiones,game.historia,game.acto_tres,game.redencion,game.desenlace,game.world_cleanup]:c.set_process(false)
	p.set_physics_process(false);p.health=100000;p.invulnerable=true
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	sample("inicio")
	# No se reutiliza el ID de una textura descargada indefinidamente.
	for i in 100:
		var img:=Image.create(128,128,false,Image.FORMAT_RGBA8)
		img.fill(Color(float(i)/100,.4,.5))
		var tex:=ImageTexture.create_from_image(img)
		Visual._shrink(tex,32)
	verify("el caché de texturas tiene un límite real al generar 100 recursos",Visual._tex_cache.size()<=Visual.MAX_TEXTURE_CACHE)
	for i in 800:Visual._limit_material(StandardMaterial3D.new(),512,false)
	verify("los identificadores de materiales tampoco crecen sin límite",Visual._mat_tier.size()<=Visual.MAX_MATERIAL_IDS)
	await racing(8)
	await joint_jobs(2)
	var warm_skins:int=Ragdolls._skin_cache.size()
	await frames(6);sample("calentamiento")
	await racing(16)
	await joint_jobs(6)
	await frames(8);sample("sesion_repetida")
	verify("las mismas muertes reutilizan las mallas de ragdoll",Ragdolls._skin_cache.size()==warm_skins and Ragdolls._skin_cache.size()<=Ragdolls.MAX_SKIN_CACHE)
	verify("el caché de modelos permanece acotado",Visual._scene_cache.size()<=Visual.MAX_SCENE_CACHE)
	var before:Dictionary=samples[1]
	var after:Dictionary=samples[2]
	verify("el uso de memoria se estabiliza después del calentamiento",int(after.memoria_estatica_bytes)-int(before.memoria_estatica_bytes)<64*1024*1024)
	verify("no se acumulan nodos entre carreras y encargos",int(after.nodos)-int(before.nodos)<80)
	var original_car=game.spawn_parked_at(Vector3(610,.1,410),0,Color.WHITE,false)
	original_car.set_physics_process(false)
	p.in_car=original_car
	original_car.free()
	p.take_damage(1)
	verify("recibir daño con el vehículo ya eliminado limpia la referencia",p.in_car==null)
	var rocket:=Node3D.new();game.add_child(rocket)
	game.rockets.append({"node":rocket,"dir":Vector3.FORWARD,"life":2,"target":null})
	rocket.free();game._physics_process(.016)
	verify("los proyectiles liberados no dejan accesos a objetos borrados",game.rockets.is_empty())
	for i in 160:game.play_at(game.sounds.pistol,p.global_position)
	verify("los sonidos simultáneos permanecen limitados",safety.pools.sounds.size()<=safety.MAX_SOUNDS)
	for i in 180:game.tracer(Vector3(600,2,420),Vector3(610,2,420))
	verify("las trazadoras simultáneas permanecen limitadas",safety.pools.traces.size()<=safety.MAX_TRACES)
	game.spawn_debris(Vector3(600,1,420),Color.GRAY,150)
	verify("los escombros físicos permanecen limitados",safety.pools.debris.size()<=safety.MAX_DEBRIS)
	await frames(5)
	# Reacción en cadena real: evita recursión y reparte el coste entre cuadros.
	var barrels:Array=[]
	for i in 36:
		var node=game.DestructibleScript.new();game.add_child(node)
		node.setup(game,"barrel",Vector3(610+float(i%6)*.3,0,410+float(int(i/6))*.3),0)
		barrels.append(node)
	var applied:int=safety.processed
	game.explode(Vector3(610,1,410),9,200,false)
	verify("una reacción grande no procesa todas las explosiones en el mismo cuadro",safety.processed-applied<=safety.EXPLOSIONS_PER_FRAME and not safety.explosions.is_empty())
	for i in 60:
		if safety.explosions.is_empty():break
		await frames(1)
	verify("la reacción termina sin perder los daños ni dejar una cola infinita",barrels.all(func(node):return not is_instance_valid(node) or node.dead) and safety.explosions.is_empty() and safety.processed-applied==37)
	paused=true
	game.explode(Vector3(610,1,410),9,10,false)
	var pending:int=safety.explosions.size()
	safety._process(.2)
	verify("la pausa no aplica explosiones pendientes",safety.explosions.size()==pending)
	paused=false;safety.clear_pending()
	verify("cargar o cambiar de partida puede descartar los proyectiles anteriores",game.rockets.is_empty() and safety.explosions.is_empty())
	safety._write_snapshot(false)
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://diagnostico_estabilidad.json"))
	verify("el diagnóstico conserva memoria, contadores y estado de sesión",data is Dictionary and data.has("memoria_estatica_bytes") and data.has("cache_ragdoll") and not data.cierre_normal)
	sample("combate_intenso")
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"carreras_repetidas":24,"encargos_conjuntos_recreados":8,"enemigos_procesados":128,"barriles_encadenados":36,"muestras":samples,"limites":{"texturas":Visual.MAX_TEXTURE_CACHE,"modelos":Visual.MAX_SCENE_CACHE,"mallas_ragdoll":Ragdolls.MAX_SKIN_CACHE,"sonidos":safety.MAX_SOUNDS,"trazadoras":safety.MAX_TRACES,"escombros":safety.MAX_DEBRIS,"explosiones_por_cuadro":safety.EXPLOSIONS_PER_FRAME}}
	var out:=FileAccess.open("res://pruebas/resultado_estabilidad_sesion.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	await create_timer(1.3).timeout
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free();await frames(8)
	print("RESULTADO_ESTABILIDAD ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
