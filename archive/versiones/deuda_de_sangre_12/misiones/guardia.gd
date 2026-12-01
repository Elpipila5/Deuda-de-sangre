extends "res://npc.gd"
## Guardia con patrulla y puesto propios: no abandona el recinto al perder al jugador.
var patrol:Array=[]
var patrol_index:int=0
var post:=Vector3.ZERO

func configure(points:Array)->void:
	patrol=points
	post=points[0]
	home=post
	global_position=post
	in_park=true
	_next_target()

func _next_target():
	if patrol.is_empty():
		target=home
		return
	patrol_index=(patrol_index+1)%patrol.size()
	target=patrol[patrol_index]

func _rehome():
	home=post
	in_park=true
	_next_target()

func _cop(delta,p):
	if p==null or p.dead:
		_move(Vector3.ZERO,delta)
		return
	var player_pos:Vector3=p.in_car.global_position if p.in_car!=null else p.global_position
	var direction:Vector3=player_pos-global_position
	direction.y=0
	var distance:float=direction.length()
	var velocity_wanted:=Vector3.ZERO
	var from:Vector3=global_position+Vector3.UP*1.4
	var to:Vector3=player_pos+Vector3.UP
	var query:=PhysicsRayQueryParameters3D.create(from,to,1)
	var clear:bool=get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	# Perseguir sólo alrededor del puesto; las paredes siempre bloquean los tiros.
	if global_position.distance_to(post)>10:
		velocity_wanted=(post-global_position).normalized()*2.5
	elif not clear:
		if global_position.distance_to(target)<0.8 or stuck_t>0.6:
			_next_target()
			stuck_t=0
		velocity_wanted=(target-global_position).normalized()*1.8
	elif distance>13 and global_position.distance_to(post)<6:
		velocity_wanted=direction.normalized()*2.0
	_move(velocity_wanted,delta,direction)
	shoot_cd-=delta
	if clear and distance<44 and shoot_cd<=0:
		shoot_cd=randf_range(0.85,1.4)
		game.sfx_npc_shot(from)
		game.tracer(from,to+Vector3(randf_range(-0.5,0.5),randf_range(-0.35,0.35),0))
		if randf()<clampf(0.55-distance*0.009,0.18,0.5):p.take_damage(randf_range(4,7),global_position,false)
