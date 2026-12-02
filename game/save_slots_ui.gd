extends Control
const Slots=preload("res://save_slots.gd")
const Settings=preload("res://settings.gd")
var menu
var mode:="load"
var choices:Array[Button]=[]
var delete_buttons:Array[Button]=[]
var back_button:Button
var confirmation:ConfirmationDialog
var pending_delete:=0
var status:Label
var explanation:Label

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
	explanation=menu._label(box,note+" Usa Borrar para liberar un espacio.",18,Color("c9d3e0"))
	explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	explanation.custom_minimum_size.x=760
	for slot in range(1,Slots.COUNT+1):
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		box.add_child(row)
		var button:=Button.new()
		button.name="Espacio"+str(slot)
		button.text="PARTIDA %d   ·   %s"%[slot,Slots.describe(slot)]
		button.custom_minimum_size=Vector2(620,62)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",20)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.disabled=Slots.occupied(slot) if mode=="new" else not Slots.has_save(slot)
		button.pressed.connect(_choose.bind(slot))
		row.add_child(button)
		choices.append(button)
		menu._bind_hover_sounds(button)
		var erase:=Button.new()
		erase.name="Borrar"+str(slot)
		erase.text="BORRAR"
		erase.custom_minimum_size=Vector2(130,62)
		erase.add_theme_font_size_override("font_size",18)
		erase.add_theme_color_override("font_color",Color("eea3a3"))
		erase.disabled=not Slots.occupied(slot)
		erase.pressed.connect(_ask_delete.bind(slot))
		row.add_child(erase)
		delete_buttons.append(erase)
		menu._bind_hover_sounds(erase)
	status=menu._label(box,"Borra un espacio para iniciar otra partida." if mode=="new" and Slots.first_empty()==0 else "",17,Color("e5bd7f"))
	back_button=menu._btn(box,"VOLVER",menu._close_slots)
	confirmation=ConfirmationDialog.new()
	confirmation.title="Borrar partida"
	confirmation.ok_button_text="Borrar partida"
	confirmation.cancel_button_text="Conservar partida"
	confirmation.confirmed.connect(_confirm_delete)
	confirmation.canceled.connect(_cancel_delete)
	add_child(confirmation)
	var focused:=false
	for button in choices:
		if not button.disabled:
			button.grab_focus()
			focused=true
			break
	if not focused:back_button.grab_focus()

func _ask_delete(slot:int):
	if not Slots.occupied(slot):return
	pending_delete=slot
	confirmation.dialog_text="¿Borrar la PARTIDA %d?\nSe eliminarán su progreso y su copia de recuperación.\nLos demás espacios se conservarán."%slot
	confirmation.popup_centered(Vector2i(580,200))
	confirmation.get_cancel_button().grab_focus()

func _cancel_delete():
	confirmation.hide()
	if pending_delete>0:delete_buttons[pending_delete-1].grab_focus()
	pending_delete=0

func cancel_delete()->bool:
	if not confirmation.visible:return false
	_cancel_delete()
	return true

func _confirm_delete():
	var slot:=pending_delete
	pending_delete=0
	if slot<1 or slot>Slots.COUNT:return
	var err:=Slots.delete_slot(slot)
	status.text="Partida %d borrada. Ya puedes usar ese espacio."%slot if err==OK else "No se pudo borrar la partida. Inténtalo de nuevo."
	for i in Slots.COUNT:
		choices[i].text="PARTIDA %d   ·   %s"%[i+1,Slots.describe(i+1)]
		choices[i].disabled=Slots.occupied(i+1) if mode=="new" else not Slots.has_save(i+1)
		delete_buttons[i].disabled=not Slots.occupied(i+1)
	menu._refresh_title_choices()
	if mode=="new" and not choices[slot-1].disabled:choices[slot-1].grab_focus()
	else:back_button.grab_focus()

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
