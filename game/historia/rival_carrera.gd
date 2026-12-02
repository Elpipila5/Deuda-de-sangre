extends "res://car.gd"
## Rivales físicos: recorren los mismos controles, sin un resultado prefijado.
var route:Array=[]
var next_gate:=0
var running:=false
var finished:=false
var finish_time:=-1.0
var race_time:=0.0
var pace:=21.0

func _ai(delta):
	if not running or finished:
		speed=move_toward(speed,0.0,25.0*delta)
		return
	race_time+=delta
	if next_gate>=route.size():
		finished=true
		finish_time=race_time
		return
	var target:Vector3=route[next_gate]
	var offset:Vector3=target-global_position
	offset.y=0
	if offset.length()<9.0:
		next_gate+=1
		if next_gate>=route.size():
			finished=true
			finish_time=race_time
			return
		target=route[next_gate]
		offset=target-global_position
		offset.y=0
	var want:=atan2(-offset.x,-offset.z)
	var angle:=absf(wrapf(want-rotation.y,-PI,PI))
	rotation.y=rotate_toward(rotation.y,want,2.6*delta)
	var desired:float=pace if angle<0.22 else 9.0
	if offset.length()<21 and next_gate+1<route.size():desired=minf(desired,12.0)
	speed=move_toward(speed,desired,(12.0 if desired<speed else 7.0)*delta)
	wheel_mesh.rotation.y=clampf(wrapf(want-rotation.y,-PI,PI),-0.45,0.45)
