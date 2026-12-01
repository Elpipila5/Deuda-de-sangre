extends SceneTree
const Fx=preload("res://explosion_fx.gd")
var checks=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("PRESUPUESTO_FX ","OK " if valid else "FALLO ",label)
func run():
	var world=Node3D.new();root.add_child(world);Fx.prepare()
	var mask=Fx.noise_texture()
	for i in 180:
		if mask.get_image()!=null:break
		await process_frame
	var image=mask.get_image()
	verify("mascara pequena preparada una sola vez",image!=null and image.get_width()==128 and image.get_height()==128 and image.get_data().size()<90000)
	verify("fuego y humo comparten textura",Fx.cloud_material(true).get_shader_parameter("cloud_noise")==mask and Fx.cloud_material(false).get_shader_parameter("cloud_noise")==mask)
	var totals=[]
	for tier in 4:
		var effect=Fx.spawn(world,Vector3(tier*30,0,0),12,tier)
		var count=0
		for emitter in effect.emitters:count+=emitter.amount
		totals.append(count)
		verify("tres capas conservadas calidad %d"%tier,effect.emitters.size()==3 and effect.has_node("Fuego") and effect.has_node("Humo") and effect.has_node("Chispas"))
	verify("Alta reduce mas de un cuarto de las particulas",totals[2]<=49 and totals[2]>30)
	verify("Ultra conserva mas densidad que Baja con menos de 60 particulas",totals[3]<60 and totals[3]>totals[0])
	var a=world.get_child(0);var b=world.get_child(1)
	verify("curvas de expansion compartidas",a.get_node("Fuego").scale_amount_curve==b.get_node("Fuego").scale_amount_curve and a.get_node("Humo").scale_amount_curve==b.get_node("Humo").scale_amount_curve)
	verify("degradados de las tres capas compartidos",a.emitters[0].color_ramp==b.emitters[0].color_ramp and a.emitters[1].color_ramp==b.emitters[1].color_ramp and a.emitters[2].color_ramp==b.emitters[2].color_ramp)
	await create_timer(1.35).timeout
	verify("destello liberado al terminar su fase",is_instance_valid(a) and a.lamp==null)
	verify("fuego y chispas terminados ya no retienen nodos",a.emitters.size()==1 and a.emitters[0].name=="Humo" and a.burst_released)
	verify("humo permanece despues de la rafaga",is_instance_valid(a) and a.has_node("Humo") and a.age<Fx.DURATION)
	await create_timer(2.6).timeout
	verify("el efecto completo se libera",not is_instance_valid(a) and world.get_child_count()==0)
	print("RESULTADO_PRESUPUESTO_EXPLOSIONES ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"particulas_por_calidad":totals,"mascara_bytes":image.get_data().size() if image!=null else -1,"fps_gpu":"no medidos"}))
	world.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
