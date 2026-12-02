extends SceneTree
const Actor=preload("res://historia/personaje_fiesta.gd")
var checks:=0
var failures:Array[String]=[]
var measurements:Dictionary={}

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("ESTABILIDAD ","OK " if value else "FALLO ",label)

func run():
	var stage:=Node3D.new()
	root.add_child(stage)
	for file in ["fiesta/moises.glb","fiesta/mariana.glb","fiesta/ernesto.glb","nuevos/carnicero.glb","familia/alejandro.glb","familia/natalia.glb","familia/armando.glb","familia/luis.glb"]:
		var actor=Actor.new()
		stage.add_child(actor)
		actor.setup(file,file,Color.WHITE)
		actor.set_process(false)
		var ap:AnimationPlayer=actor.model.animation_player
		verify("animación de reposo disponible: "+file,ap!=null and actor.model.has_action(["idle"]))
		if ap==null:continue
		ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var skeleton:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
		var feet:Array=[]
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).ends_with("LeftFoot") or skeleton.get_bone_name(i).ends_with("RightFoot"):feet.append(i)
		var lows:Array=[INF,INF]
		var highs:Array=[-INF,-INF]
		var root_shift:=0.0
		for sample in 121:
			actor.talking=sample%2==0
			actor._process(.1)
			ap.seek(sample*.1,true)
			skeleton.force_update_all_bone_transforms()
			root_shift=maxf(root_shift,absf(actor.model.position.y))
			for i in feet.size():
				var foot:Vector3=skeleton.global_transform*skeleton.get_bone_global_pose(feet[i]).origin
				lows[i]=minf(lows[i],foot.y)
				highs[i]=maxf(highs[i],foot.y)
		var vertical:=0.0
		for i in feet.size():vertical=maxf(vertical,highs[i]-lows[i])
		measurements[file]={"desplazamiento_cuerpo_m":root_shift,"oscilacion_pies_m":vertical}
		verify("hablar no hace saltar el cuerpo: "+file,root_shift<.001)
		verify("los pies permanecen estables durante doce segundos: "+file,feet.size()==2 and vertical<.045)
		actor.queue_free()
		await process_frame
	# Dos instancias del mismo modelo no deben volver a convertir una acción puntual en un bucle.
	var first=Actor.new()
	stage.add_child(first)
	first.setup("fiesta/moises.glb","Moisés",Color.WHITE)
	first.perform("cuchillo")
	var key:String=first.model._resolve(["cuchillo"])
	var other=Actor.new()
	stage.add_child(other)
	other.setup("fiesta/moises.glb","Moisés",Color.WHITE)
	verify("otra instancia conserva la acción de cuchillo sin bucle",first.model.animation_player.get_animation(key).loop_mode==Animation.LOOP_NONE)
	verify("cada personaje tiene un recurso de animación independiente",first.model.animation_player.get_animation(key)!=other.model.animation_player.get_animation(key))
	var report:={"comprobaciones":checks,"fallos":failures,"mediciones":measurements,"motor":Engine.get_version_info().string}
	var out:=FileAccess.open("res://pruebas/resultado_estabilidad_cinematicas.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_ESTABILIDAD ",JSON.stringify(report))
	stage.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
