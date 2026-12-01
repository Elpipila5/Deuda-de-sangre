extends Control
const Slots=preload("res://save_slots.gd")
const Settings=preload("res://settings.gd")
var menu
var mode:="load"
var choices:Array[Button]=[]
var back_button:Button

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color("0c121cf2")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size.x=820
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("182230")
	style.border_color=Color("dcb878")
	style.border_width_top=4
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	panel.add_child(box)
	menu._label(box,"NUEVA PARTIDA" if mode=="new" else "CARGAR PARTIDA",30,Color("dcb878"))
	var note:String="Elige un espacio vacío. Las partidas existentes se conservan." if mode=="new" else "Cada espacio conserva su dinero, armas y progreso por separado."
	var explanation:Label=menu._label(box,note,18,Color("c9d3e0"))
	explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	explanation.custom_minimum_size.x=760
	for slot in range(1,Slots.COUNT+1):
		var button:=Button.new()
		button.name="Espacio"+str(slot)
		button.text="PARTIDA %d   ·   %s"%[slot,Slots.describe(slot)]
		button.custom_minimum_size=Vector2(760,62)
		button.add_theme_font_size_override("font_size",20)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.disabled=Slots.occupied(slot) if mode=="new" else not Slots.has_save(slot)
		button.pressed.connect(_choose.bind(slot))
		box.add_child(button)
		choices.append(button)
		menu._bind_hover_sounds(button)
	if mode=="new" and Slots.first_empty()==0:menu._label(box,"Los cinco espacios están ocupados. Puedes cargar cualquiera sin perder los demás.",17,Color("e5bd7f"))
	back_button=menu._btn(box,"VOLVER",menu._close_slots)
	var focused:=false
	for button in choices:
		if not button.disabled:
			button.grab_focus()
			focused=true
			break
	if not focused:back_button.grab_focus()

func _choose(slot:int):
	# Revalidar al pulsar también protege los espacios ocupados frente a eventos repetidos.
	if mode=="new" and Slots.occupied(slot):return
	if mode=="load" and not Slots.has_save(slot):return
	Settings.select_slot(slot)
	Settings.save()
	menu.game.pending_load=mode=="load"
	menu.game.pending_new_slot=mode=="new"
	menu._hide_slot_picker()
	menu._launch_game()
