extends Control
const Hints=preload("res://input_hints.gd")
signal advance_requested
signal skip_requested
var accent:=Color("e3444b")
var chapter:Label
var speaker:Label
var text_label:Label
var counter:Label
var next_button:Button
var skip_button:Button
var chars:float=0.0
var last_pad:bool=false
var final_line:bool=false
var continues_after_scene:=false
var skip_caption:="Omitir escena"
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	chapter=_label(19,Color("d6d7df"))
	speaker=_label(26,Color.WHITE)
	text_label=_label(23,Color("f2f0eb"))
	text_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	counter=_label(15,Color("a4adbe"))
	next_button=_button("Continuar   [E / Espacio]")
	next_button.pressed.connect(func():advance_requested.emit())
	skip_button=_button("Omitir escena   [Esc]")
	skip_button.pressed.connect(func():skip_requested.emit())
	_refresh_controls()
	resized.connect(_layout)
	_layout()
func _label(font_size:int,color:Color)->Label:
	var label:=Label.new()
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
func _button(caption:String)->Button:
	var button:=Button.new()
	button.text=caption
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",16)
	var normal:=StyleBoxFlat.new()
	normal.bg_color=Color("252b39")
	normal.content_margin_left=16
	normal.content_margin_right=16
	normal.content_margin_top=10
	normal.content_margin_bottom=10
	button.add_theme_stylebox_override("normal",normal)
	var hover:StyleBoxFlat=normal.duplicate()
	hover.bg_color=Color("41495e")
	button.add_theme_stylebox_override("hover",hover)
	button.add_theme_stylebox_override("pressed",hover)
	add_child(button)
	return button
func configure(data:Dictionary,closing:bool,preview:bool)->void:
	accent=data["color"]
	chapter.text=("ENSAYO  /  " if preview else "DEUDA DE SANGRE  /  ")+str(data["titulo"]).to_upper()+("  /  CIERRE" if closing else "")
	chapter.modulate=accent.lightened(0.25)
	queue_redraw()
func show_line(name_text:String,dialogue:String,number:int,total:int)->void:
	speaker.text=name_text.to_upper()
	text_label.text=dialogue
	chars=0
	text_label.visible_characters=0
	counter.text="%02d / %02d"%[number,total]
	final_line=number>=total
	_refresh_controls()
func _refresh_controls()->void:
	last_pad=Hints.pad
	next_button.text=("Terminar" if final_line and not continues_after_scene else "Continuar")+"   ["+(Hints.lab("advance") if Hints.pad else "E / Espacio")+"]"
	skip_button.text=Hints.fmt(skip_caption+"   [{skip}]")
func reveal()->void:
	chars=text_label.text.length()
	text_label.visible_characters=-1
func is_revealed()->bool:
	return text_label.visible_characters<0 or text_label.visible_characters>=text_label.text.length()
func _process(delta:float)->void:
	if last_pad!=Hints.pad:_refresh_controls()
	if not is_revealed():
		chars+=delta*48
		text_label.visible_characters=int(chars)
func _layout()->void:
	if chapter==null:return
	var factor:=clampf(size.x/1280.0,0.68,1.35)
	var inset:=42.0*factor
	var bottom_height:=maxf(200*factor,size.y*0.29)
	var top:=size.y-bottom_height
	chapter.position=Vector2(inset,24*factor)
	chapter.size=Vector2(size.x-inset*2,32*factor)
	speaker.position=Vector2(inset+18,top+13*factor)
	speaker.size=Vector2(size.x-inset*2-100,38*factor)
	text_label.position=Vector2(inset+18,top+56*factor)
	text_label.size=Vector2(size.x-inset*2-36,bottom_height-112*factor)
	text_label.add_theme_font_size_override("font_size",int(23*factor))
	speaker.add_theme_font_size_override("font_size",int(26*factor))
	chapter.add_theme_font_size_override("font_size",int(19*factor))
	counter.position=Vector2(size.x-inset-88,top+22*factor)
	next_button.position=Vector2(size.x-inset-250*factor,size.y-49*factor)
	next_button.size=Vector2(250*factor,38*factor)
	skip_button.position=Vector2(inset+18,size.y-49*factor)
	skip_button.size=Vector2(215*factor,38*factor)
	for button in [next_button,skip_button]:button.add_theme_font_size_override("font_size",int(16*factor))
	queue_redraw()
func _draw()->void:
	var factor:=clampf(size.x/1280.0,0.68,1.35)
	var top:=size.y-maxf(200*factor,size.y*0.29)
	draw_rect(Rect2(0,0,size.x,74*factor),Color("0d111bee"))
	draw_rect(Rect2(0,top-10,size.x,size.y-top+10),Color("101521f5"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,top-16),Vector2(size.x*0.48,top-16),Vector2(size.x*0.48+18,top-10),Vector2(0,top-10)]),accent)
	draw_rect(Rect2(42*factor,top+17*factor,4,28*factor),accent)
	draw_line(Vector2(0,73*factor),Vector2(size.x,73*factor),accent.darkened(0.55),1)
