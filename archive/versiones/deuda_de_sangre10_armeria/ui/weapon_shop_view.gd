extends PanelContainer
## Interfaz de la armería. Su tema y su escala pertenecen sólo a esta pantalla.
const DESIGN_SIZE=Vector2(1120,660)
const REGULAR=preload("res://ui/fonts/DejaVuSans.ttf")
const BOLD=preload("res://ui/fonts/DejaVuSans-Bold.ttf")
const INK=Color("e9edf1")
const MUTED=Color("91a0ad")
const ACCENT=Color("e9aa63")
const GREEN=Color("99c5af")
const ERROR=Color("e69c96")
const CATEGORIES=["PISTOLA","REVÓLVER","SUBFUSIL","SUBFUSIL","SUBFUSIL","ESCOPETA","PRECISIÓN","EXPLOSIVOS"]
var shop
var preview_host:PanelContainer
var buy_button:Button
var ammo_button:Button
var close_button:Button
var weapon_title:Label
var category:Label
var ownership:Label
var description:Label
var ammo_info:Label
var balance:Label
var feedback:Label
var nav_hint:Label
var rows:Array=[]
var row_prices:Array=[]
var row_numbers:Array=[]
var stat_values:Array=[]
var stat_bars:Array=[]
var normal_row:StyleBoxFlat
var selected_row:StyleBoxFlat
var last_signature:String=""

func _ready():
	theme=Theme.new()
	theme.default_font=REGULAR
	theme.default_font_size=15
	normal_row=_style(Color("111820"),Color("1c2731"),6)
	selected_row=_style(Color("24303b"),ACCENT,6)
	selected_row.border_width_left=3
	add_theme_stylebox_override("panel",_style(Color("0c1118"),Color("303c47"),10,28))
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _style(bg:Color,border:Color,radius:int=6,padding:int=0)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style

func _label(text:String,size_px:int,color:Color=INK,bold:bool=false)->Label:
	var label:=Label.new()
	label.text=text
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",color)
	if bold:label.add_theme_font_override("font",BOLD)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label

func _button(text:String,primary:bool=false)->Button:
	var button:=Button.new()
	button.text=text
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y=46
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_font_override("font",BOLD)
	var background:=ACCENT if primary else Color("19232d")
	button.add_theme_stylebox_override("normal",_style(background,ACCENT if primary else Color("384653"),6,12))
	button.add_theme_stylebox_override("hover",_style(background.lightened(0.12),ACCENT,6,12))
	button.add_theme_stylebox_override("pressed",_style(background.darkened(0.14),ACCENT,6,12))
	button.add_theme_stylebox_override("disabled",_style(Color("172029"),Color("28343f"),6,12))
	button.add_theme_color_override("font_color",Color("15181c") if primary else INK)
	button.add_theme_color_override("font_hover_color",Color("15181c") if primary else INK)
	button.add_theme_color_override("font_pressed_color",Color("15181c") if primary else INK)
	button.add_theme_color_override("font_disabled_color",Color("6f7d89"))
	return button

func _build():
	var layout:=VBoxContainer.new()
	layout.add_theme_constant_override("separation",14)
	add_child(layout)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",24)
	layout.add_child(header)
	var branding:=VBoxContainer.new()
	branding.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	branding.add_theme_constant_override("separation",3)
	header.add_child(branding)
	branding.add_child(_label("DEUDA DE SANGRE  /  SUMINISTROS",11,ACCENT,true))
	branding.add_child(_label("ARMERÍA",30,INK,true))
	branding.add_child(_label("PUESTO SUR   ·   Afueras de la ciudad",12,MUTED))
	var wallet:=VBoxContainer.new()
	wallet.alignment=BoxContainer.ALIGNMENT_CENTER
	wallet.add_theme_constant_override("separation",2)
	header.add_child(wallet)
	var caption:=_label("SALDO DISPONIBLE",10,MUTED,true)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	wallet.add_child(caption)
	balance=_label("$0",27,INK,true)
	balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	wallet.add_child(balance)
	close_button=_button("VOLVER")
	close_button.custom_minimum_size=Vector2(116,38)
	close_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(shop.close)
	header.add_child(close_button)
	var separator:=HSeparator.new()
	separator.add_theme_stylebox_override("separator",_style(Color("26313c"),Color("26313c"),0))
	layout.add_child(separator)
	var body:=HBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",26)
	layout.add_child(body)
	var catalog:=VBoxContainer.new()
	catalog.custom_minimum_size.x=300
	catalog.add_theme_constant_override("separation",10)
	body.add_child(catalog)
	var catalog_header:=HBoxContainer.new()
	catalog.add_child(catalog_header)
	var catalog_label:=_label("CATÁLOGO",12,MUTED,true)
	catalog_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	catalog_header.add_child(catalog_label)
	catalog_header.add_child(_label("08 ARMAS",11,MUTED))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	catalog.add_child(scroll)
	var row_box:=VBoxContainer.new()
	row_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row_box.add_theme_constant_override("separation",7)
	scroll.add_child(row_box)
	for i in shop.game.player.WEAPONS.size():
		var row:=Button.new()
		row.custom_minimum_size=Vector2(296,47)
		row.focus_mode=Control.FOCUS_NONE
		row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		row.add_theme_stylebox_override("normal",normal_row)
		row.add_theme_stylebox_override("hover",_style(Color("1d2934"),Color("586572"),6))
		row.add_theme_stylebox_override("pressed",selected_row)
		row.pressed.connect(_select.bind(i))
		row_box.add_child(row)
		rows.append(row)
		var margin:=MarginContainer.new()
		margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left",12)
		margin.add_theme_constant_override("margin_right",12)
		row.add_child(margin)
		var row_content:=HBoxContainer.new()
		row_content.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row_content.add_theme_constant_override("separation",10)
		margin.add_child(row_content)
		var number:=_label("%02d"%(i+1),11,MUTED)
		number.custom_minimum_size.x=20
		row_numbers.append(number)
		row_content.add_child(number)
		var name_label:=_label(str(shop.game.player.WEAPONS[i]["name"]),14,INK)
		name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		row_content.add_child(name_label)
		var price_label:=_label("",11,MUTED,true)
		price_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		row_prices.append(price_label)
		row_content.add_child(price_label)
	var details:=VBoxContainer.new()
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",9)
	body.add_child(details)
	var eyebrow:=HBoxContainer.new()
	details.add_child(eyebrow)
	category=_label("",11,ACCENT,true)
	category.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	eyebrow.add_child(category)
	ownership=_label("",11,GREEN,true)
	eyebrow.add_child(ownership)
	weapon_title=_label("",26,INK,true)
	weapon_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	details.add_child(weapon_title)
	preview_host=PanelContainer.new()
	preview_host.custom_minimum_size.y=154
	preview_host.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preview_host.add_theme_stylebox_override("panel",_style(Color("131d27"),Color("293744"),7))
	details.add_child(preview_host)
	description=_label("",14,MUTED)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y=38
	description.max_lines_visible=2
	details.add_child(description)
	var stats:=HBoxContainer.new()
	stats.add_theme_constant_override("separation",16)
	details.add_child(stats)
	for title in ["DAÑO","CADENCIA","PRECISIÓN","ALCANCE"]:
		var stat:=VBoxContainer.new()
		stat.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override("separation",3)
		stats.add_child(stat)
		stat.add_child(_label(title,10,MUTED,true))
		var value:=_label("",17,INK,true)
		stat_values.append(value)
		stat.add_child(value)
		var bar:=ProgressBar.new()
		bar.custom_minimum_size.y=4
		bar.max_value=1.0
		bar.show_percentage=false
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background",_style(Color("26333e"),Color("26333e"),2))
		bar.add_theme_stylebox_override("fill",_style(ACCENT,ACCENT,2))
		stat_bars.append(bar)
		stat.add_child(bar)
	ammo_info=_label("",11,MUTED)
	details.add_child(ammo_info)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	details.add_child(actions)
	buy_button=_button("COMPRAR",true)
	buy_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	buy_button.pressed.connect(shop.buy)
	actions.add_child(buy_button)
	ammo_button=_button("MUNICIÓN")
	ammo_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ammo_button.pressed.connect(shop.buy_ammo)
	actions.add_child(ammo_button)
	var footer:=HBoxContainer.new()
	footer.add_theme_constant_override("separation",20)
	layout.add_child(footer)
	feedback=_label("",12,MUTED)
	feedback.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	feedback.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(feedback)
	nav_hint=_label("",11,MUTED)
	footer.add_child(nav_hint)

func _layout():
	size=DESIGN_SIZE
	var available:=get_viewport_rect().size
	var fit:=minf(1.25,minf((available.x-40)/DESIGN_SIZE.x,(available.y-32)/DESIGN_SIZE.y))
	fit=maxf(fit,0.25)
	scale=Vector2.ONE*fit
	position=(available-DESIGN_SIZE*fit)*0.5

func _select(index:int):
	shop.sel=index
	refresh()
	var scroll:ScrollContainer=rows[index].get_parent().get_parent()
	scroll.ensure_control_visible(rows[index])

func _money(value:int)->String:
	var text:=str(value)
	for index in range(text.length()-3,0,-3):text=text.insert(index,",")
	return "$"+text

func _stats(weapon:Dictionary)->Array:
	var rate:=1.0/float(weapon["rate"])
	if weapon.get("rocket",false):return [[1.0,"Explosivo"],[rate/18.0,"%.1f/s"%rate],[0.6,"Guiado"],[0.75,"Largo"]]
	var damage:=float(weapon["dmg"])*float(weapon["pellets"])
	var accuracy:=clampf(1.0-float(weapon["spread"])/0.07*0.9,0.05,1.0)
	return [[damage/160.0,str(int(damage))],[rate/18.0,"%.1f/s"%rate],[accuracy,"%d%%"%int(accuracy*100)],[float(weapon["range"])/800.0,"%d m"%int(weapon["range"])]]

func refresh():
	var player=shop.game.player
	var selected:int=shop.sel
	var weapon:Dictionary=player.WEAPONS[selected]
	var item:Dictionary=shop.CATALOG[selected]
	var owned:bool=player.owned[selected]
	var equipped:bool=owned and player.cur==selected
	balance.text=_money(shop.game.money)
	for i in rows.size():
		rows[i].add_theme_stylebox_override("normal",selected_row if i==selected else normal_row)
		row_numbers[i].modulate=ACCENT if i==selected else Color.WHITE
		row_prices[i].text=("EN USO" if player.cur==i else "ADQUIRIDA") if player.owned[i] else _money(shop.CATALOG[i]["price"])
		row_prices[i].add_theme_color_override("font_color",GREEN if player.owned[i] else (INK if shop.game.money>=int(shop.CATALOG[i]["price"]) else MUTED))
	category.text=CATEGORIES[selected]+"   /   %02d"%(selected+1)
	weapon_title.text=str(weapon["name"])
	ownership.text="EQUIPADA" if equipped else ("EN TU ARSENAL" if owned else "DISPONIBLE")
	ownership.add_theme_color_override("font_color",GREEN if owned else MUTED)
	description.text=str(item["desc"])
	var stats:=_stats(weapon)
	for i in stats.size():
		stat_values[i].text=stats[i][1]
		stat_bars[i].value=clampf(stats[i][0],0.0,1.0)
	var reserve_cap:int=int(weapon["res"])*shop.AMMO_CAP_MULT
	ammo_info.text="CARGADOR %d   ·   RESERVA %d / %d   ·   RECARGA +%d"%[player.mag[selected],player.res[selected],reserve_cap,item["ammo_pack"]] if owned else "CARGADOR %d   ·   MUNICIÓN POR PAQUETE: %d"%[weapon["mag"],item["ammo_pack"]]
	buy_button.text="EQUIPADA" if equipped else ("EQUIPAR" if owned else "COMPRAR  ·  "+_money(item["price"]))
	buy_button.disabled=equipped or (not owned and shop.game.money<int(item["price"]))
	buy_button.tooltip_text="Ya llevas equipada esta arma." if equipped else ("Saldo insuficiente." if buy_button.disabled else "")
	ammo_button.text="MUNICIÓN  ·  "+_money(item["ammo_price"])
	ammo_button.disabled=not owned or player.res[selected]>=reserve_cap or shop.game.money<int(item["ammo_price"])
	ammo_button.tooltip_text="Compra primero el arma." if not owned else ("Reserva completa." if player.res[selected]>=reserve_cap else ("Saldo insuficiente." if ammo_button.disabled else "+%d de munición"%item["ammo_pack"]))
	close_button.text="VOLVER  ·  "+shop.Hints.lab("back")
	nav_hint.text=shop.Hints.lab("nav")+"  Elegir    "+shop.Hints.lab("confirm")+"  Comprar / equipar    "+shop.Hints.lab("ammo")+"  Munición"
	last_signature=signature()
	update_feedback()

func signature()->String:
	var p=shop.game.player
	return str([shop.sel,shop.game.money,p.cur,p.owned,p.mag[shop.sel],p.res[shop.sel],shop.Hints.pad])

func update_feedback():
	feedback.text=shop.toast if shop.toast_t>0 else "Selecciona un arma para consultar sus prestaciones."
	feedback.add_theme_color_override("font_color",(GREEN if shop.toast_ok else ERROR) if shop.toast_t>0 else MUTED)
