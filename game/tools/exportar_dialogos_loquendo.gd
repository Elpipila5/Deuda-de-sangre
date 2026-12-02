extends SceneTree
## Extrae los textos vigentes de las mismas estructuras que lee el juego.
const Intro=preload("res://historia/introduccion_guion.gd")
const Jobs=preload("res://misiones/encargos.gd")
const Variants=preload("res://misiones/variantes.gd")
const Party=preload("res://historia/fiesta_guion.gd")
const After=preload("res://historia/acto_tres_guion.gd")
const Redemption=preload("res://historia/redencion_guion.gd")
const Ending=preload("res://historia/desenlace_guion.gd")
var scenes:Array=[]
var names:Dictionary={}
func _init():call_deferred("run")
func add_scene(category:String,id:String,title:String,source:String,lines:Array):
	var rows:Array=[]
	for i in lines.size():
		var line=lines[i]
		var who:String=str(line.get("habla","")) if line is Dictionary else str(line[0])
		var text:String=str(line.get("texto","")) if line is Dictionary else str(line[1])
		var note:String=str(line.get("indicacion","")) if line is Dictionary else ""
		var speaker:String="moises" if who=="moisex" else who
		var name:String=str(line.get("nombre",names.get(speaker,speaker))) if line is Dictionary else str(names.get(speaker,speaker))
		var spoken:=text
		var kind:="dialogo"
		if text.begins_with("(Pensando)"):
			spoken=text.trim_prefix("(Pensando)").strip_edges();kind="pensamiento"
			note="Pensamiento de Moisés. No leer la palabra Pensando. "+note
		elif who=="relato":kind="narracion"
		elif who=="mensaje":kind="mensaje_pantalla"
		elif text.replace(".","").strip_edges().is_empty():kind="pausa"
		var base:="%s_%03d_%s"%[id,i+1,speaker]
		var row:Dictionary={"id":base,"archivo":base+".mp3","intervencion":i+1,"habla_origen":who,"personaje_id":speaker,"personaje":name,"texto_pantalla":text,"texto_grabar":spoken,"tipo":kind,"indicacion":note.strip_edges(),"grabar":kind not in ["pausa","mensaje_pantalla"],"condicion":{}}
		if text.contains("{color}") or text.contains("{carroceria}"):
			var bodies:Array=["sedan","cupe","suv"]
			for color in Variants.COLORS:
				for j in Variants.BODY_HINTS.size():
					var variant:Dictionary=row.duplicate(true)
					variant.id=base+"_"+color.nombre+"_"+bodies[j]
					variant.archivo=variant.id+".mp3"
					variant.condicion={"color":color.nombre,"carroceria":Variants.BODY_HINTS[j]}
					variant.texto_pantalla=text.replace("{color}",color.nombre).replace("{carroceria}",Variants.BODY_HINTS[j])
					variant.texto_grabar=variant.texto_pantalla
					variant.indicacion="Variante de la misma intervención: el juego elige una según las pistas del auto."
					rows.append(variant)
		else:rows.append(row)
	scenes.append({"id":id,"categoria":category,"titulo":title,"fuente":source,"lineas":rows})
func run():
	for data in [Intro.NAMES,Party.NAMES,After.NAMES,Redemption.NAMES,Ending.NAMES]:names.merge(data,true)
	names["relato"]="Narrador";names["mensaje"]="Mariana · Mensaje de texto"
	add_scene("inicio","inicio_apertura","Introducción · Vista de la ciudad","historia/introduccion_guion.gd",[["relato",Intro.OPENING]])
	for step in Intro.STEPS:add_scene("inicio","inicio_"+step,"Introducción · "+Intro.TITLES[step],"historia/introduccion_guion.gd",Intro.LINES[step])
	for who in ["llaves","zen","carnicero"]:
		add_scene("aceptacion","normal_"+who,"Misión normal · "+Jobs.DEFINITIONS[who].titulo,"misiones/encargos.gd",Jobs.DEFINITIONS[who].intro)
		add_scene("aceptacion","intermedia_"+who,"Misión intermedia · "+Jobs.VARIANTS[who].titulo,"misiones/encargos.gd",Jobs.VARIANTS[who].intro)
	add_scene("aceptacion","fiesta_preparativos","La fiesta · Preparativos con Armando","historia/fiesta_guion.gd",Party.lines("preparativos"))
	add_scene("aceptacion","fiesta_encargo","La fiesta · Encargo del Carnicero","historia/fiesta_guion.gd",Party.briefing().intro)
	for who in ["zen","llaves","carnicero"]:
		var job:Dictionary=After.briefing(who)
		add_scene("aceptacion","posterior_"+who,"Después de la fiesta · "+job.titulo,"historia/acto_tres_guion.gd",job.intro)
	add_scene("aceptacion","mudanza_inicio","Mudanza · Conversación con los padres","historia/acto_tres_guion.gd",After.dialogue("familia"))
	add_scene("aceptacion","apodo","Un nombre en los Necios · Encuentro en la base","historia/acto_tres_guion.gd",After.dialogue("apodo"))
	add_scene("aceptacion","mariana_recoger","Sin mentiras · Recoger a Mariana","historia/redencion_guion.gd",Redemption.dialogue("recoger"))
	add_scene("aceptacion","encargo_conjunto","La última carga · Encargo de los tres contactos","historia/redencion_guion.gd",Redemption.dialogue("encargo"))
	add_scene("aceptacion","dejar_necios","Un nuevo comienzo · Decisión con Mariana","historia/redencion_guion.gd",Redemption.dialogue("despedida"))
	for id in ["zen","traidores","tornillo"]:add_scene("aceptacion","final_"+id,Ending.TITLES[id]+" · Inicio","historia/desenlace_guion.gd",Ending.dialogue(id))
	add_scene("despedida","despedida_familia",Ending.TITLES.epilogo+" · Mariana, Zen y la familia","historia/desenlace_guion.gd",Ending.dialogue("epilogo"))
	# Material complementario: cierres y escenas intermedias, aparte del guion pedido.
	for who in ["llaves","zen","carnicero"]:
		add_scene("complemento","normal_"+who+"_cierre",Jobs.DEFINITIONS[who].titulo+" · Entrega","misiones/encargos.gd",Jobs.DEFINITIONS[who].outro)
		add_scene("complemento","intermedia_"+who+"_cierre",Jobs.VARIANTS[who].titulo+" · Entrega","misiones/encargos.gd",Jobs.VARIANTS[who].outro)
	for id in ["entrada","informacion","mariana","objetivo","revelacion","mensajes"]:add_scene("complemento","fiesta_"+id,"La fiesta · "+id,"historia/fiesta_guion.gd",Party.lines(id))
	for who in ["zen","llaves","carnicero"]:add_scene("complemento","posterior_"+who+"_cierre",After.JOBS[who].titulo+" · Entrega","historia/acto_tres_guion.gd",After.briefing(who).outro)
	for id in ["vecino","hermanos","mudanza","llamada"]:add_scene("complemento","historia_"+id,"Después de la fiesta · "+id,"historia/acto_tres_guion.gd",After.dialogue(id))
	for id in ["confesion","regreso","entrega"]:add_scene("complemento","mariana_"+id,Redemption.TITLES[id],"historia/redencion_guion.gd",Redemption.dialogue(id))
	for id in ["traidores_fin","tornillo_fin"]:add_scene("complemento",id,Ending.TITLES[id],"historia/desenlace_guion.gd",Ending.dialogue(id))
	DirAccess.make_dir_recursive_absolute("res://dialogos_loquendo")
	var out:=FileAccess.open("res://dialogos_loquendo/catalogo_v132.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"version":"V1.32","escenas":scenes},"\t")+"\n");out.close()
	print("EXPORTACION_DIALOGOS ",scenes.size()," escenas extraídas del código")
	quit()
