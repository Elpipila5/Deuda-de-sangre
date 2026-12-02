extends CanvasLayer
## Destino compartido por historia, encargos, minimapa, mapa y guía en pantalla.
const Hints = preload("res://input_hints.gd")
const Place = preload("res://historia/fiesta_lugar.gd")
const Locations = preload("res://misiones/locaciones.gd")
const Roads = preload("res://outer_roads.gd")
var game
var beacon:Control
var map_view:Control
var map_open := false
var local_map := false
var snapshot:Dictionary = {}
var paths:Array = []
var collapsed_hint:Label

class Beacon extends Control:
	var nav
	func _draw():
		if DisplayServer.get_name()=="headless": return
		var dest:Dictionary=nav.destination()
		if dest.is_empty(): return
		var camera:Camera3D=nav.game.get_viewport().get_camera_3d()
		if camera==null: return
		var world:Vector3=dest.pos+Vector3.UP*2.5
		var bounds:=Rect2(Vector2(265,130),size-Vector2(675,305))
		if bounds.size.x<100: bounds=Rect2(Vector2(35,120),size-Vector2(70,260))
		var behind:=camera.is_position_behind(world)
		var offset:Vector3=camera.global_transform.affine_inverse()*world
		var point:=bounds.get_center()
		if not behind and absf(offset.z)>0.01: point=camera.unproject_position(world)
		var visible_point:=not behind and bounds.has_point(point)
		if not visible_point:
			var direction:=Vector2(offset.x,-offset.y)
			if direction.length()<0.1: direction=Vector2(0,1)
			if behind: direction.y=maxf(0.7,absf(direction.y))
			direction=direction.normalized()
			var half:Vector2=bounds.size*0.5
			var factor:=minf(half.x/maxf(absf(direction.x),0.001),half.y/maxf(absf(direction.y),0.001))
			point=bounds.get_center()+direction*factor
			var tangent:=direction.orthogonal()
			draw_colored_polygon(PackedVector2Array([point+direction*14,point-direction*7+tangent*9,point-direction*7-tangent*9]),dest.color)
		else:
			nav.diamond(self,point,dest.color,11)
		var distance:int=int(nav.game.player.global_position.distance_to(dest.pos))
		var text:String=dest.name+" · %d m"%distance
		if ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>310:
			text=dest.name.get_slice(" · ",0)+" · %d m"%distance
		var width:=minf(330,ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20)
		var label_pos:=Vector2(clampf(point.x-width*0.5,bounds.position.x+8,bounds.end.x-width-16),point.y+22)
		draw_style_box(nav.panel_style(),Rect2(label_pos,Vector2(width,33)))
		draw_string(ThemeDB.fallback_font,label_pos+Vector2(9,23),text,HORIZONTAL_ALIGNMENT_LEFT,width-18,17,Color.WHITE)

class MapView extends Control:
	var nav
	var details:Label
	var info_scroll:ScrollContainer
	var close_button:Button
	var zoom_button:Button
	func _ready():
		mouse_filter=Control.MOUSE_FILTER_STOP
		info_scroll=ScrollContainer.new()
		info_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		add_child(info_scroll)
		details=Label.new()
		info_scroll.add_child(details)
		details.custom_minimum_size.x=326
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		details.add_theme_font_size_override("font_size",19)
		close_button=Button.new()
		close_button.text="Volver al juego"
		close_button.pressed.connect(nav.close_map)
		add_child(close_button)
		zoom_button=Button.new()
		zoom_button.pressed.connect(nav.toggle_zoom)
		add_child(zoom_button)
		for button in [close_button,zoom_button]: button.add_theme_font_size_override("font_size",19)
	func _draw():
		draw_rect(Rect2(Vector2.ZERO,size),Color("0b121bf7"))
		draw_string(ThemeDB.fallback_font,Vector2(28,55),"MAPA / DESTINO DE LA MISIÓN",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("e4c587"))
		var dest:Dictionary=nav.destination()
		var rect:=Rect2(28,90,size.x-440,size.y-158)
		var center:=Vector3.ZERO
		var scale_value:=minf(rect.size.x,rect.size.y)/1200.0
		if nav.local_map and not dest.is_empty():
			center=dest.pos
			scale_value=minf(rect.size.x,rect.size.y)/145.0
		# Recortar el mapa sin permitir que las calles se dibujen sobre los controles.
		nav.draw_area(self,rect,center,scale_value,0.0,true)
		draw_rect(rect,Color("667587"),false,2)
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(14,25),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
		info_scroll.position=Vector2(size.x-386,104)
		info_scroll.size=Vector2(350,size.y-245)
		var text:="SIN MISIÓN ACTIVA\n\nAcércate a un contacto o selecciónalo en el diario."
		if not dest.is_empty():
			text=dest.name+"\n%d metros\n\n"%int(nav.game.player.global_position.distance_to(dest.pos))+dest.objective
			if nav.game.historia.is_active(): text+="\n\n"+nav.game.historia.steps_text()
		text+="\n\n◆ Destino de la misión\n▲ Tu posición\n● Contactos\n\n"+Hints.fmt("[{world_map} / {back}] Cerrar mapa")
		details.text=text
		close_button.position=Vector2(size.x-386,size.y-70)
		close_button.size=Vector2(350,44)
		zoom_button.position=Vector2(size.x-386,size.y-124)
		zoom_button.size=Vector2(350,44)
		zoom_button.text="Ver toda la ciudad" if nav.local_map else "Ampliar zona del destino"
		zoom_button.disabled=dest.is_empty()

func _init():
	layer=14
	process_mode=Node.PROCESS_MODE_ALWAYS

func _ready():
	paths=Roads.all_paths(Locations.SITES)
	# Acceso del Salón Aurora: la misma avenida usada por la misión.
	paths.append({"pts":[Vector3(288,0,-40),Place.world(Place.EXIT),Place.world(Place.ENTRY)],"w":12.0})
	beacon=Beacon.new()
	beacon.nav=self
	add_child(beacon)
	beacon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beacon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_view=MapView.new()
	map_view.nav=self
	add_child(map_view)
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.hide()
	collapsed_hint=Label.new()
	add_child(collapsed_hint)
	collapsed_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	collapsed_hint.offset_left=-240
	collapsed_hint.offset_right=-16
	collapsed_hint.offset_top=148
	collapsed_hint.offset_bottom=178
	collapsed_hint.add_theme_font_size_override("font_size",16)
	collapsed_hint.add_theme_constant_override("outline_size",5)
	collapsed_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	collapsed_hint.hide()

func destination() -> Dictionary:
	if game.desenlace!=null and game.desenlace.has_destination():
		return {"pos":game.desenlace._goal(),"name":game.desenlace.destination_name(),"color":game.desenlace.Data.COLOR,"objective":game.desenlace.objective(),"search":false}
	if game.redencion!=null and game.redencion.has_destination():
		return {"pos":game.redencion._goal(),"name":game.redencion.destination_name(),"color":game.redencion.Data.COLOR,"objective":game.redencion.objective(),"search":false}
	if game.historia!=null and game.historia.is_active():
		return {"pos":game.historia._goal(),"name":game.historia.destination_name(),"color":game.historia.Data.COLOR,"objective":game.historia.objective(),"search":false}
	if game.acto_tres!=null and game.acto_tres.has_destination():
		return {"pos":game.acto_tres._goal(),"name":game.acto_tres.destination_name(),"color":game.acto_tres.Data.COLOR,"objective":game.acto_tres.objective(),"search":false}
	var system=game.misiones
	if system==null: return {}
	var goal:Variant=system._goal()
	if goal==null: return {}
	var id:String=system.active_id if not system.active_id.is_empty() else system.marked_contact
	var name_text:String=system.Data.DEFINITIONS[id]["nombre"]
	if not system.active_id.is_empty() and system.phase!="volver": name_text=system._site_name()
	var search:bool=not system.active_id.is_empty() and system.active_variant!="clasica" and system.extra.search_zone()
	if search: name_text+=" · Zona de búsqueda"
	return {"pos":goal,"name":name_text,"color":system.Data.DEFINITIONS[id]["color"],"objective":system._objective_text(),"search":search}

func _process(_delta:float):
	var playing:bool=not map_open and game.menu.state=="play" and game.player.active and not game.player.dead and not get_tree().paused
	var details:bool=bool(game.Settings.data.get("mission_details_visible",true))
	beacon.visible=playing and details
	collapsed_hint.visible=playing and not details and not destination().is_empty()
	collapsed_hint.text="Pausa: mostrar indicaciones" if Hints.pad else "[I] Mostrar indicaciones"
	if beacon.visible: beacon.queue_redraw()
	if map_open: map_view.queue_redraw()

func _input(event:InputEvent):
	if event is InputEventKey and event.echo: return
	if event.is_action_pressed("mission_hud") and game.can_open_ui():
		toggle_details()
		get_viewport().set_input_as_handled()
	elif map_open and (event.is_action_pressed("world_map") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		close_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("world_map") and game.can_open_ui():
		open_map()
		get_viewport().set_input_as_handled()

func toggle_details():
	game.Settings.data["mission_details_visible"]=not bool(game.Settings.data.get("mission_details_visible",true))
	game.Settings.save()
	var show_details:bool=game.Settings.data["mission_details_visible"]
	game.misiones.tracker_panel.visible=show_details and game.misiones._can_play() and not game.historia.is_active() and not game.acto_tres.has_destination() and not game.redencion.has_destination() and not game.redencion.left_necios
	game.historia._refresh()
	if game.acto_tres!=null:game.acto_tres._refresh()
	if game.redencion!=null:game.redencion._refresh()
	if game.desenlace!=null:game.desenlace._refresh()
	_process(0)
	game.menu.refresh_details_button()

func open_map():
	if map_open or not game.can_open_ui(): return
	snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"active":game.player.active,"hud":game.hud.visible,"overlay":game.misiones.overlay.visible}
	game.player.close_wheel()
	game.player.active=false
	game.hud.hide()
	game.misiones.overlay.hide()
	game.menu.state="world_map"
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	map_open=true
	local_map=false
	map_view.show()
	map_view.queue_redraw()
	map_view.close_button.grab_focus()

func close_map():
	if not map_open: return
	map_open=false
	map_view.hide()
	game.player.active=snapshot.active
	game.hud.visible=snapshot.hud
	game.misiones.overlay.visible=snapshot.overlay
	game.menu.state="play"
	get_tree().paused=snapshot.paused
	Input.mouse_mode=snapshot.mouse
	game.misiones._lock_input()
	snapshot.clear()

func toggle_zoom():
	local_map=not local_map
	map_view.queue_redraw()

func panel_style() -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("111b29e8")
	style.set_corner_radius_all(7)
	return style

func diamond(canvas:Control,point:Vector2,color:Color,radius:=9.0):
	var points:=PackedVector2Array([point+Vector2(0,-radius),point+Vector2(radius,0),point+Vector2(0,radius),point+Vector2(-radius,0)])
	canvas.draw_circle(point,radius+3,Color("0b121b"))
	canvas.draw_colored_polygon(points,color)
	canvas.draw_circle(point,2.2,Color.WHITE)

func mapped(pos:Vector3,rect:Rect2,center:Vector3,scale_value:float,angle:float) -> Vector2:
	return rect.get_center()+Vector2(pos.x-center.x,pos.z-center.z).rotated(angle)*scale_value

func _segment(canvas:Control,a:Vector2,b:Vector2,rect:Rect2,color:Color,width:float):
	# Liang-Barsky: mismo recorte para minimapa rotado y vista ampliada.
	var delta:=b-a
	var lo:=0.0
	var hi:=1.0
	var p:=[-delta.x,delta.x,-delta.y,delta.y]
	var q:=[a.x-rect.position.x,rect.end.x-a.x,a.y-rect.position.y,rect.end.y-a.y]
	for i in 4:
		if absf(p[i])<0.00001:
			if q[i]<0: return
		else:
			var ratio:float=q[i]/p[i]
			if p[i]<0: lo=maxf(lo,ratio)
			else: hi=minf(hi,ratio)
		if lo>hi: return
	canvas.draw_line(a+delta*lo,a+delta*hi,color,width,true)

func draw_area(canvas:Control,rect:Rect2,center:Vector3,scale_value:float,angle:float,full:=false):
	canvas.draw_rect(rect,Color("18242c"))
	for i in range(8):
		var axis:float=-280+i*80
		for ends in [[Vector3(axis,0,-288),Vector3(axis,0,288)],[Vector3(-288,0,axis),Vector3(288,0,axis)]]:
			_segment(canvas,mapped(ends[0],rect,center,scale_value,angle),mapped(ends[1],rect,center,scale_value,angle),rect,Color("46545e"),maxf(1.5,16*scale_value))
	for path in paths:
		for i in range(path.pts.size()-1):
			_segment(canvas,mapped(path.pts[i],rect,center,scale_value,angle),mapped(path.pts[i+1],rect,center,scale_value,angle),rect,Color("46545e"),maxf(1.8,float(path.w)*scale_value))
	for id in Locations.SITES:
		for site in Locations.SITES[id]:
			var point:=mapped(site.centro,rect,center,scale_value,angle)
			if rect.grow(-5).has_point(point): canvas.draw_circle(point,4,Color("62706e"))
	# Plano del salón: perímetro, puertas, salón, despacho y terraza.
	var party_lines=[[-36,-34,-10,-34],[10,-34,36,-34],[-36,-34,-36,34],[36,-34,36,34],[-36,34,36,34],[-26,-8,-6,-8],[-2,-8,22,-8],[-24,-8,-24,0.5],[-24,8,-24,23],[-24,23,16,23],[16,-8,16,8],[16,14,16,23],[16,24,32,24],[32,0,32,24],[20,0,32,0]]
	for line in party_lines:
		var a:=mapped(Place.world(Vector3(line[0],0,line[1])),rect,center,scale_value,angle)
		var b:=mapped(Place.world(Vector3(line[2],0,line[3])),rect,center,scale_value,angle)
		_segment(canvas,a,b,rect,Color("a79b7a"),maxf(1.5,0.5*scale_value))
	var dest:=destination()
	var player_point:=mapped(game.player.global_position,rect,center,scale_value,angle)
	for marker in game.markers:
		if marker[2]=="mission": continue
		var point:=mapped(marker[0],rect,center,scale_value,angle)
		if not rect.grow(-8).has_point(point): continue
		if marker[2]=="vending":
			if not full:
				canvas.draw_line(point-Vector2(0,4),point+Vector2(0,4),marker[1],2)
				canvas.draw_line(point-Vector2(4,0),point+Vector2(4,0),marker[1],2)
		elif marker[2]=="rival":
			if rect.grow(-34*scale_value).has_point(point): canvas.draw_arc(point,34*scale_value,0,TAU,24,marker[1],2,true)
		else: canvas.draw_circle(point,3 if marker[2]=="cover" else 4.5,marker[1])
		if full and marker.size()>3 and marker[3]=="Casa de Mariana" and game.redencion.house_available() and (dest.is_empty() or dest.pos.distance_squared_to(marker[0])>4.0):
			var label_point:=Vector2(clampf(point.x+10,rect.position.x+8,rect.end.x-110),clampf(point.y-8,rect.position.y+18,rect.end.y-8))
			canvas.draw_string(ThemeDB.fallback_font,label_point,"Mariana",HORIZONTAL_ALIGNMENT_LEFT,-1,16,game.redencion.Data.COLOR)
	for group in ["car","ally","rival","cop"]:
		var color:Color={"car":Color("e6bd58"),"ally":Color("5cc77c"),"rival":Color("e75a59"),"cop":Color("6199ef")}[group]
		for actor in get_tree().get_nodes_in_group(group):
			var point:=mapped(actor.global_position,rect,center,scale_value,angle)
			if not rect.grow(-6).has_point(point): continue
			if group=="car": canvas.draw_rect(Rect2(point-Vector2(2.5,2.5),Vector2(5,5)),Color("64696e") if actor.dead else color)
			else: canvas.draw_circle(point,2.5,color)
	if not dest.is_empty():
		var point:=mapped(dest.pos,rect,center,scale_value,angle)
		_segment(canvas,player_point,point,rect,Color(dest.color,0.7),2.0)
		var edge:=not rect.grow(-16).has_point(point)
		if edge:
			var offset:=point-rect.get_center()
			var half:=rect.size*0.5-Vector2(15,15)
			point=rect.get_center()+offset*minf(half.x/maxf(absf(offset.x),0.001),half.y/maxf(absf(offset.y),0.001))
		if dest.search: canvas.draw_arc(point,15,0,TAU,28,dest.color,3,true)
		else: diamond(canvas,point,dest.color,10)
		if edge:
			var dir:Vector2=(point-rect.get_center()).normalized()
			var tangent:=dir.orthogonal()
			canvas.draw_colored_polygon(PackedVector2Array([point+dir*11,point+dir*3+tangent*6,point+dir*3-tangent*6]),dest.color)
		if full:
			canvas.draw_string(ThemeDB.fallback_font,point+Vector2(14,-12),dest.name,HORIZONTAL_ALIGNMENT_LEFT,rect.end.x-point.x-14,17,Color.WHITE)
	if rect.grow(-9).has_point(player_point):
		var heading:float=game.player.view_yaw()
		var forward:=Vector2(-sin(heading),-cos(heading)).rotated(angle)
		var side:=forward.orthogonal()
		canvas.draw_circle(player_point,10,Color("0b121b"))
		canvas.draw_colored_polygon(PackedVector2Array([player_point+forward*10,player_point-forward*7+side*6,player_point-forward*7-side*6]),Color.WHITE)

