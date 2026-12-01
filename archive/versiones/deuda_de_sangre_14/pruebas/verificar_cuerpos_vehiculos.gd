extends SceneTree
const SkinTools = preload("res://pruebas/skin_util.gd")
var game
var p
var m
var checks = 0
var failures: Array[String] = []
var ragdoll_cases: Array = []
func _init():call_deferred("run")
func verify(label: String, valid: bool):
	checks+=1
	if not valid: failures.append(label)
	print("CUERPOS ","OK " if valid else "FALLO ",label)
func settle():
	for i in 3: await process_frame
func unlock():
	m.input_locked=false;m.unlock_at=0
func freeze():
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	p.set_physics_process(false)
func move_to(pos: Vector3):
	if p.in_car!=null:p._exit_car()
	p.global_position=pos;p.velocity=Vector3.ZERO;unlock()
	await physics_frame;await settle()
func run():
	seed(19112026)
	game=load("res://main.tscn").instantiate();root.add_child(game)
	for i in 12:await process_frame
	game.set_process(false);game.set_physics_process(false);game.menu.state="play";game.menu.root.hide();game._start_game()
	p=game.player;m=game.misiones;m.set_process(false);p.health=100000.0;freeze();unlock()
	# Plataforma aislada para medir caídas sin árboles ni mobiliario aleatorio.
	var platform=StaticBody3D.new();platform.collision_layer=1;platform.collision_mask=0;game.add_child(platform)
	var floor_shape=CollisionShape3D.new();floor_shape.shape=BoxShape3D.new();floor_shape.shape.size=Vector3(60,1,60);floor_shape.position=Vector3(12,119.5,17);platform.add_child(floor_shape)
	await physics_frame
	for file in ["npc men.glb","nuevos/civil_mujer.glb","npc gangsta woman.glb","nuevos/rival_hombre.glb"]:
		for impact in [90.0,1000.0]:
			var npc=game.NpcScript.new();game.add_child(npc);npc.setup(game,Vector3(8,120.2,17),false,true,Vector3(8,120.2,17),"civ",3.0);npc.set_model(file);npc.set_physics_process(false);npc.global_position=Vector3(8,120.2,17)
			await process_frame
			npc.model_visual.animation_player.advance(0.3)
			npc.velocity=Vector3(2,0,0) if impact<1000.0 else Vector3(45,20,-30)
			npc.take_damage(impact,Vector3(5,120,17),false)
			var rag=npc.get_node_or_null("RagdollEstable")
			verify("rig articulado compatible "+file+" "+str(impact),is_instance_valid(rag) and rag.bodies.size()==14)
			if rag==null:continue
			verify("simulacion separada de la piel",npc.find_children("*","PhysicalBone3D",true,false).is_empty() and not npc.model_visual.animation_player.active)
			var intact=true
			var finite=true
			var scales=true
			for frame in 120:
				await physics_frame
				# physics_frame se emite antes de los controladores. Medir después
				# de su proyección y límite de velocidad, como se dibuja el cuerpo.
				await process_frame
				for i in rag.skeleton.get_bone_count():
					if i!=rag.hip_index:intact=intact and rag.skeleton.get_bone_pose_position(i).distance_to(rag.fixed_positions[i])<0.00001
					scales=scales and rag.skeleton.get_bone_pose_scale(i).distance_to(rag.fixed_scales[i])<0.00001
				for body in rag.bodies.values():finite=finite and body.global_transform.is_finite() and body.linear_velocity.length()<15.0
			verify("longitud de todos los huesos intacta "+file,intact)
			verify("escalas del rig conservadas "+file,scales)
			verify("caida limitada sin valores invalidos "+file,finite and rag.bodies.Hips.global_position.y>120.0 and rag.bodies.Hips.global_position.y<121.0)
			var joints=rag.find_children("*","ConeTwistJoint3D",true,false)
			verify("uniones limitadas en radianes",joints.size()==13 and joints.all(func(j):return j.swing_span>0.0 and j.swing_span<PI and j.twist_span<PI))
			rag._apply_pose()
			var error=0.0
			for binding in rag.bindings:
				var actual=(rag.skeleton.global_transform*rag.skeleton.get_bone_global_pose(binding.index)).basis.orthonormalized().get_rotation_quaternion()
				var wanted=(binding.body.global_transform*binding.offset).basis.orthonormalized().get_rotation_quaternion()
				error=maxf(error,actual.angle_to(wanted))
			verify("rotaciones visuales siguen la fisica "+file,error<0.01)
			var connection_error=0.0
			for binding in rag.bindings:
				var expected: Transform3D=rag.skeleton.global_transform*rag.skeleton.get_bone_global_pose(binding.index)*binding.offset.affine_inverse()
				connection_error=maxf(connection_error,binding.body.global_position.distance_to(expected.origin))
			verify("articulaciones no se separan con el impacto "+file,connection_error<0.12)
			var mesh_extent=0.0
			var detached_weights=false
			for mesh in npc.model_visual.find_children("*","MeshInstance3D",true,false):
				var box=SkinTools.bake(mesh).get_aabb()
				mesh_extent=maxf(mesh_extent,maxf(box.size.x,maxf(box.size.y,box.size.z)))
				for surface in mesh.mesh.get_surface_count():
					var arrays=mesh.mesh.surface_get_arrays(surface)
					var bones=arrays[Mesh.ARRAY_BONES];var weights=arrays[Mesh.ARRAY_WEIGHTS]
					for i in bones.size():
						if weights[i]>0.0 and str(mesh.skin.get_bind_name(bones[i])).ends_with("neutral_bone"):detached_weights=true
			verify("piel sin triangulos estirados "+file,mesh_extent<3.0 and mesh_extent>0.3)
			verify("ropa y accesorios siguen al cuerpo "+file,not detached_weights)
			rag.settle()
			verify("cuerpo estable se duerme",not rag.active and rag.bodies.values().all(func(b):return b.freeze))
			ragdoll_cases.append({"modelo":file,"impacto":impact,"extension":mesh_extent,"huesos_intactos":intact,"altura_pelvis":rag.bodies.Hips.global_position.y,"error_rotacion":error})
			npc.queue_free();await settle()
	# Mantener el limite de memoria incluso con muchas bajas en el mismo cuadro.
	var crowded=[]
	for i in 10:
		var npc=game.NpcScript.new();game.add_child(npc);npc.setup(game,Vector3(15+i,0.1,20),false,true,Vector3(15+i,0.1,20),"civ",1.0);npc.set_physics_process(false)
		npc.take_damage(1000.0,Vector3(0,0,20),false);crowded.append(npc)
	await settle()
	verify("maximo ocho cadaveres para proteger memoria",crowded.filter(func(n):return is_instance_valid(n)).size()<=8)
	for npc in crowded:
		if is_instance_valid(npc):npc.queue_free()
	await settle()
	# Vehiculos nuevos con componentes que responden a la logica del juego.
	var tank=game.TankScript.new();tank.setup(game);game.add_child(tank);tank.global_position=Vector3(500,0,500);tank.set_physics_process(false)
	verify("modelo T62 integrado con torreta independiente",tank.has_node("BlindajeYOrugas") and tank.turret.name=="TorretaT62" and tank.get_node("BlindajeYOrugas").mesh.get_surface_count()<=8)
	var previous=tank.turret.rotation.y
	tank._aim_turret(tank.global_position+Vector3(30,0,0),0.5)
	verify("torreta del modelo gira hacia el objetivo",not is_equal_approx(previous,tank.turret.rotation.y) and tank.muzzle.get_parent()==tank.turret)
	verify("boca de fuego coincide con canon",tank.muzzle.position.z<-3.5 and tank.health==600.0)
	tank.queue_free()
	for kind in ["player","police"]:
		var heli=game.HeliScript.new();heli.setup(game,kind);game.add_child(heli);heli.set_physics_process(false);heli.global_position=Vector3(450,100,450)
		verify("Ka52 integrado "+kind,heli.coaxial and heli.model.has_node("FuselajeKa52") and heli.rotor!=heli.tail_rotor)
		heli.mode="parked";heli.rotor_speed=30.0
		var lower=heli.rotor.rotation.y;var upper=heli.tail_rotor.rotation.y
		heli._physics_process(0.1)
		verify("rotores coaxiales giran en sentidos opuestos "+kind,heli.rotor.rotation.y>lower and heli.tail_rotor.rotation.y<upper and heli.tail_rotor.rotation.x==0.0)
		verify("efectos de rotor y sonido conservados "+kind,heli.disc.visible and heli.disc2.visible and heli.snd.playing)
		heli.snd.stop();heli.snd.stream=null;heli.queue_free()
	var news=game.HeliScript.new();news.setup(game,"news");game.add_child(news);news.set_physics_process(false)
	verify("noticiero conserva helicoptero civil",not news.coaxial and news.no_enter)
	news.snd.stop();news.snd.stream=null;news.queue_free()
	# La carga se apoya en el piso; entregar se hace desde el cajon, a distancia del contacto.
	m._accept("zen","ultimo_envio");freeze();unlock();await settle()
	var cargo=m.extra.cargo_car
	var load_node=cargo.get_node("CargaDeZen")
	var crates=load_node.get_children().filter(func(n):return n.has_meta("cargo_crate"))
	var deck=game.SupplyModels.cargo_bed_height()
	verify("cuatro cajas y una tarima sobre el piso real",crates.size()==4 and deck>1.0 and deck<1.4 and crates.all(func(c):return is_equal_approx(c.position.y-c.mesh.size.y*0.5,deck+0.09)))
	verify("cajon de entrega en la calle fuera del parque",is_instance_valid(m.extra.delivery_zone) and m.extra.delivery_zone.global_position.z<-32.0 and m.extra.delivery_zone.global_position.z>-48.0)
	for guard in m.guards:
		if is_instance_valid(guard):guard.take_damage(1000,p.global_position,true)
	m._update_objective();cargo.no_enter=false;p._enter_car(cargo);m._update_objective()
	verify("marcador de conduccion lleva al cajon",m._goal().is_equal_approx(m.Data.VARIANTS.zen.estacionamiento))
	cargo.global_position=m.extra.courier.global_position+Vector3(3.5,0,0);cargo.speed=0
	p._exit_car();await move_to(m.extra.courier.global_position+Vector3(0,0,-1.5))
	verify("contacto rechaza camion fuera del cajon",m.try_interact() and m.phase=="entregar")
	cargo.global_position=m.Data.VARIANTS.zen.estacionamiento+Vector3(0,0.05,0);cargo.speed=2.0
	verify("no entrega camiones que siguen moviendose",not m.extra._cargo_at_dropoff())
	cargo.speed=0.0
	verify("camion estacionado puede estar lejos del NPC",m.extra._cargo_at_dropoff() and cargo.global_position.distance_to(m.extra.courier.global_position)>12.0)
	var saved=m.serialize();m.restore(saved);freeze();unlock();await settle()
	verify("cargar conserva estacionamiento y zona de entrega",m.extra._cargo_at_dropoff() and is_instance_valid(m.extra.delivery_zone))
	await move_to(m.extra.courier.global_position+Vector3(0,0,-1.5))
	verify("hablar desde el contacto entrega camion ya estacionado",m.try_interact() and m.phase=="volver")
	var money=game.money
	m._start_cinematic("zen",true,false);m.director._finish(true);unlock()
	verify("paga la recompensa de Zen aumentada",game.money==money+3500 and m.active_id.is_empty())
	m._cinematic_finished(true)
	verify("nuevo pago sigue siendo unico",game.money==money+3500)
	for id in m.Data.ORDER:
		verify("recompensa clasica aumentada "+id,m.Data.DEFINITIONS[id].recompensa>=1800)
		verify("recompensa variante aumentada "+id,m.Data.VARIANTS[id].recompensa>=3200)
	print("RESULTADO_CUERPOS_VEHICULOS ",JSON.stringify({"motor":Engine.get_version_info().string,"comprobaciones":checks,"fallos":failures,"ragdolls":ragdoll_cases}))
	m.fail("Fin de pruebas");paused=false
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	await create_timer(.2).timeout
	game.queue_free();await settle();quit(0 if failures.is_empty() else 1)
