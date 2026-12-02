extends SceneTree
## Comprueba la piel deformada en Godot, los presupuestos y los finales de animación.
const Actor=preload("res://historia/personaje_fiesta.gd")
const SkinTools=preload("res://pruebas/skin_util.gd")
const Knife=preload("res://historia/cuchillo.gd")
var checks:=0
var failures:Array[String]=[]
var cases:=[]

func _init(): call_deferred("run")

func verify(label:String,valid:bool):
	checks+=1
	if not valid: failures.append(label)
	print("MODELOS_FIESTA ","OK " if valid else "FALLO ",label)

func skin_bounds(actor) -> AABB:
	var result:=AABB()
	var first:=true
	for mesh in actor.find_children("*","MeshInstance3D",true,false):
		var skin:Mesh=SkinTools.bake(mesh)
		for surface in skin.get_surface_count():
			for vertex in skin.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var world:Vector3=mesh.global_transform*vertex-actor.global_position
				if first: result=AABB(world,Vector3.ZERO);first=false
				else: result=result.expand(world)
	return result

func run():
	for name in ["mariana","ernesto","moises"]:
		var actor=Actor.new()
		root.add_child(actor)
		actor.setup("fiesta/"+name+".glb",name,Color.WHITE)
		var player:AnimationPlayer=actor.model.animation_player
		verify(name+" tiene textura y animación de espera",actor.model.has_action(["idle"]) and player!=null)
		var texture_pixels:=0
		var triangles:=0
		var textured:=true
		var bounded:=true
		for mesh in actor.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				triangles+=mesh.mesh.surface_get_array_index_len(surface)/3
				var material:BaseMaterial3D=mesh.get_active_material(surface)
				textured=textured and material!=null and material.albedo_texture!=null
				if material!=null and material.albedo_texture!=null:
					texture_pixels+=material.albedo_texture.get_width()*material.albedo_texture.get_height()
					bounded=bounded and material.albedo_texture.get_width()<=1024 and material.normal_texture==null and material.roughness_texture==null
		verify(name+" conserva texturas de color y materiales ligeros",textured and bounded and texture_pixels<=3*1024*1024)
		verify(name+" mantiene geometría por debajo de 20 mil triángulos",triangles>3000 and triangles<20000)
		var dimensions:=[]
		for clip in ["idle","walk","herido","caer","cuchillo"]:
			if not actor.model.has_action([clip]): continue
			var key:String=actor.model._resolve([clip])
			var animation:Animation=player.get_animation(key)
			var intact:=true
			var max_extent:=0.0
			var min_ground:=INF
			var last:=AABB()
			player.play(key,0)
			for sample in [0.0,0.25,0.5,0.75,1.0]:
				player.seek(animation.length*sample,true)
				await process_frame
				var box:=skin_bounds(actor)
				last=box
				max_extent=maxf(max_extent,maxf(box.size.x,maxf(box.size.y,box.size.z)))
				min_ground=minf(min_ground,box.position.y)
				intact=intact and box.is_finite() and max_extent<3.0
			verify(name+" · "+clip+" deforma sin estirar la piel",intact)
			if clip=="caer":
				verify("la caída termina cerca del piso",last.position.y>-.12 and last.position.y<.25 and last.end.y<.9)
				verify("la caída no se repite en bucle",animation.loop_mode==Animation.LOOP_NONE)
			dimensions.append({"clip":clip,"extension_maxima":max_extent,"piso_minimo":min_ground,"final":var_to_str(last)})
		cases.append({"modelo":name,"triangulos":triangles,"pixeles_textura":texture_pixels,"clips":dimensions})
		actor.queue_free()
		await process_frame
	var knife:=Knife.build()
	root.add_child(knife)
	var parts:=knife.find_children("*","MeshInstance3D",true,false)
	var triangles:=0
	var bounds:=AABB()
	var first:=true
	var materials_ok:=true
	for part in parts:
		for surface in part.mesh.get_surface_count():
			triangles+=part.mesh.surface_get_array_index_len(surface)/3
			materials_ok=materials_ok and part.get_active_material(surface)!=null
			for vertex in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var point:Vector3=part.global_transform*vertex
				if first: bounds=AABB(point,Vector3.ZERO);first=false
				else: bounds=bounds.expand(point)
	verify("el cuchillo proviene del GLB exportado de deerKnife.blend",knife.scene_file_path==Knife.ASSET)
	verify("el cuchillo conserva las tres partes del modelo enviado",parts.size()==3 and triangles==356)
	verify("el cuchillo tiene escala de mano y la hoja apunta al frente",is_equal_approx(bounds.size.z,.42) and bounds.position.z<-.3 and bounds.end.z<.12)
	verify("el cuchillo no depende de los PNG externos ausentes",materials_ok and FileAccess.get_file_as_bytes(Knife.ASSET).size()<50000)
	knife.queue_free()
	await process_frame
	var report={"comprobaciones":checks,"fallos":failures,"modelos":cases,"cuchillo":{"triangulos":triangles,"partes":parts.size(),"dimensiones":var_to_str(bounds)},"metodo":"animaciones importadas y piel calculada por CPU con los pesos de Godot"}
	var file=FileAccess.open("res://pruebas/resultado_modelos_fiesta.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t")+"\n")
	file.close()
	print("RESULTADO_MODELOS_FIESTA ",JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
