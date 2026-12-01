extends Node
## F6: visor independiente. No carga la ciudad ni escribe partidas.
const Director=preload("res://cinematicas/director.gd")
const Data=preload("res://misiones/encargos.gd")
var director:CanvasLayer
var menu:Control
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	director=Director.new()
	add_child(director)
	director.finished.connect(func(_skipped:bool):menu.show())
	var layer:=CanvasLayer.new()
	add_child(layer)
	menu=ColorRect.new()
	menu.color=Color("101725")
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(menu)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var box:=VBoxContainer.new()
	box.custom_minimum_size.x=760
	box.add_theme_constant_override("separation",18)
	center.add_child(box)
	_label(box,"DEUDA DE SANGRE",20,Color("e3444b"))
	_label(box,"Ensayo de cinemáticas",42,Color.WHITE)
	_label(box,"Moisex + El Llaves con sus modelos. Carnicero y Zen provisionales.\nE / Espacio: mostrar texto y avanzar  ·  Esc: omitir escena",18,Color("b1bed1"))
	for id in Data.ORDER:
		var data:Dictionary=Data.get_definition(id)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		box.add_child(row)
		var label:=Label.new()
		label.text=str(data["nombre"])+"  /  "+str(data["titulo"])
		label.custom_minimum_size.x=440
		label.add_theme_font_size_override("font_size",21)
		label.modulate=data["color"]
		row.add_child(label)
		for closing in [false,true]:
			var button:=Button.new()
			button.text="Ver cierre" if closing else "Ver inicio"
			button.custom_minimum_size=Vector2(140,48)
			button.add_theme_font_size_override("font_size",18)
			button.pressed.connect(_play.bind(id,closing))
			row.add_child(button)
	_label(box,"Los ensayos no aceptan misiones ni entregan recompensas.\nPara jugar los encargos, ejecuta el proyecto con F5 y abre M.",17,Color("8795aa"))
func _label(parent:Node,text:String,font_size:int,color:Color)->void:
	var label:=Label.new()
	label.text=text
	label.add_theme_font_size_override("font_size",font_size)
	label.modulate=color
	parent.add_child(label)
func _play(id:String,closing:bool)->void:
	menu.hide()
	if not director.play(id,closing,null,true):menu.show()
