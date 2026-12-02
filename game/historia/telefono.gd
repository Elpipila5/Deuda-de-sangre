extends PanelContainer
## Conversación visible del epílogo: los pensamientos no se envían como mensajes.
var messages:VBoxContainer
var scroll:ScrollContainer
var shown := {}
var header:Label
var call_status:Label

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("101b20")
	frame.set_corner_radius_all(22)
	frame.set_border_width_all(5)
	frame.border_color=Color("303941")
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: frame.set_content_margin(edge,14)
	add_theme_stylebox_override("panel",frame)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	add_child(column)
	header=Label.new()
	header.text="09:12   ·   Mariana\nMensajes"
	header.add_theme_font_size_override("font_size",20)
	header.add_theme_color_override("font_color",Color("b8e4d0"))
	column.add_child(header)
	call_status=Label.new()
	call_status.text="Llamada en curso\n\nEscuchando…"
	call_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	call_status.add_theme_font_size_override("font_size",23)
	column.add_child(call_status)
	call_status.hide()
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(scroll)
	messages=VBoxContainer.new()
	messages.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	messages.add_theme_constant_override("separation",10)
	scroll.add_child(messages)
	hide()

func append_message(id:int,text:String,outgoing:bool):
	if shown.has(id): return
	shown[id]=true
	var bubble:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("245c4b") if outgoing else Color("293b42")
	style.set_corner_radius_all(12)
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(edge,12)
	bubble.add_theme_stylebox_override("panel",style)
	messages.add_child(bubble)
	var label:=Label.new()
	label.text=text+("   ✓✓" if outgoing else "")
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x=280
	label.add_theme_font_size_override("font_size",17)
	bubble.add_child(label)
	_scroll_end.call_deferred()

func _scroll_end(): scroll.scroll_vertical=int(scroll.get_v_scroll_bar().max_value)

func clear():
	shown.clear()
	header.text="09:12   ·   Mariana\nMensajes"
	call_status.hide()
	scroll.show()
	for child in messages.get_children(): child.queue_free()
	hide()

func show_call(contact:String):
	header.text=contact+"\nTeléfono"
	scroll.hide()
	call_status.show()
	show()
