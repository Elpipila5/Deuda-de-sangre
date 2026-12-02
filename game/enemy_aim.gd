extends RefCounted
## Balance único más accesible: los fallos se dibujan fuera del blanco y no causan daño.
static func probability(role:String,distance:float,speed:float) -> float:
	var chance=clampf(0.32-distance*0.0055,0.07,0.32)
	if role=="guard":chance=clampf(0.30-distance*0.0045,0.08,0.30)
	elif role=="boss":chance=clampf(.90-distance*.003,.68,.90)
	elif role=="heli":chance=clampf(0.14-distance*0.00065,0.06,0.14)
	return chance*lerpf(1.0,.82 if role=="boss" else .6,clampf(speed/8.0,0.0,1.0))

static func target_point(player) -> Vector3:
	if is_instance_valid(player.in_car):return player.in_car.global_position+Vector3.UP
	return player.global_position+Vector3.UP

static func fire(shooter:Node3D,player,origin:Vector3,role:String,damage:float,visibility_checked:bool=false) -> Dictionary:
	var result={"fired":false,"hit":false,"damage":0.0,"end":origin,"chance":0.0}
	if not is_instance_valid(player) or player.dead:return result
	var target=target_point(player)
	var space=shooter.get_world_3d().direct_space_state
	var query=PhysicsRayQueryParameters3D.create(origin,target,1)
	if shooter is CollisionObject3D:query.exclude=[shooter.get_rid()]
	if not visibility_checked and not space.intersect_ray(query).is_empty():return result
	var movement:Vector3=player.in_car.velocity if is_instance_valid(player.in_car) else player.velocity
	var chance=probability(role,origin.distance_to(target),Vector2(movement.x,movement.z).length())
	var accurate=randf()<chance
	var direction=(target-origin).normalized()
	var right=direction.cross(Vector3.UP).normalized()
	if right.length_squared()<0.01:right=Vector3.RIGHT
	var endpoint=target
	if accurate:
		endpoint+=right*randf_range(-0.14,0.14)+Vector3.UP*randf_range(-0.14,0.14)
	else:
		var margin=3.0 if is_instance_valid(player.in_car) else 1.25
		endpoint+=right*(margin+randf_range(0.0,1.25))*(-1.0 if randf()<0.5 else 1.0)+Vector3.UP*randf_range(-0.25,0.8)
	query.to=endpoint;query.collision_mask=1|2|8
	var impact=space.intersect_ray(query)
	var hit=false
	if not impact.is_empty():
		endpoint=impact.position
		hit=accurate and (impact.collider==player or impact.collider==player.in_car)
	shooter.game.tracer(origin,endpoint)
	if hit:player.take_damage(damage,shooter.global_position,false)
	return {"fired":true,"hit":hit,"damage":damage if hit else 0.0,"end":endpoint,"chance":chance}
