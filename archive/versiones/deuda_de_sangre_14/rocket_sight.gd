extends Control
const Targeting=preload("res://rocket_targeting.gd")
var player
var progress=0.0
var state=0
var target_box=Rect2()
var target_distance=0

func _process(_delta):
	if not is_visible_in_tree() or not is_instance_valid(player):return
	state=player.lock_state
	progress=clampf(player.lock_t/Targeting.LOCK_SECONDS,0.0,1.0)
	target_box=Rect2()
	if is_instance_valid(player.lock_target):
		target_box=Targeting.screen_rect(player.cam,player.lock_target)
		target_distance=int(player.cam.global_position.distance_to(player.lock_target.global_position))
	queue_redraw()

func _line(a:Vector2,b:Vector2,color:Color,width:float):
	draw_line(a,b,Color(0.01,0.02,0.025,0.9),width+2.0,true)
	draw_line(a,b,color,width,true)

func _corners(box:Rect2,color:Color,width:float):
	if not box.has_area():return
	var step=minf(18.0,minf(box.size.x,box.size.y)*0.25)
	for x in [0,1]:
		for y in [0,1]:
			var point=box.position+box.size*Vector2(x,y)
			_line(point,point+Vector2(step if x==0 else -step,0),color,width)
			_line(point,point+Vector2(0,step if y==0 else -step),color,width)

func _draw():
	var grid=Targeting.capture_rect(size)
	var unit=clampf(minf(size.x,size.y)/720.0,0.6,2.0)
	var color=Color("dbe9dc")
	if state==1:color=Color("ffc45b")
	elif state==2:color=Color("71ed93")
	# Fondo ligero y líneas con contorno: legible tanto sobre cielo como de noche.
	draw_rect(Rect2(grid.position-Vector2(8,8)*unit,grid.size+Vector2(16,16)*unit),Color(0.02,0.04,0.035,0.12))
	_corners(grid,color,2.2*unit)
	for i in [1,2]:
		var x=grid.position.x+grid.size.x*float(i)/3.0
		var y=grid.position.y+grid.size.y*float(i)/3.0
		_line(Vector2(x,grid.position.y),Vector2(x,grid.end.y),Color(color,0.6),unit)
		_line(Vector2(grid.position.x,y),Vector2(grid.end.x,y),Color(color,0.6),unit)
	var center=grid.get_center()
	_line(center-Vector2(5,0)*unit,center+Vector2(5,0)*unit,color,1.5*unit)
	_line(center-Vector2(0,5)*unit,center+Vector2(0,5)*unit,color,1.5*unit)
	if target_box.has_area():_corners(target_box.intersection(Rect2(Vector2.ZERO,size)),color,1.4*unit)
	var bar=Rect2(Vector2(grid.position.x,grid.end.y+14*unit),Vector2(grid.size.x,6*unit))
	draw_rect(bar,Color(0,0,0,0.7));draw_rect(Rect2(bar.position,Vector2(bar.size.x*progress,bar.size.y)),color)
	var status="ENCUADRA EL OBJETIVO"
	if state==1:status="FIJANDO %d%%"%int(progress*100)
	elif state==2:status="OBJETIVO FIJADO"
	var font=ThemeDB.fallback_font
	draw_string_outline(font,Vector2(grid.position.x-100*unit,bar.end.y+24*unit),status,HORIZONTAL_ALIGNMENT_CENTER,grid.size.x+200*unit,int(18*unit),4,Color.BLACK)
	draw_string(font,Vector2(grid.position.x-100*unit,bar.end.y+24*unit),status,HORIZONTAL_ALIGNMENT_CENTER,grid.size.x+200*unit,int(18*unit),color)
	if state>0:draw_string(font,Vector2(grid.position.x,grid.position.y-12*unit),"%d m"%target_distance,HORIZONTAL_ALIGNMENT_CENTER,grid.size.x,int(15*unit),color)
