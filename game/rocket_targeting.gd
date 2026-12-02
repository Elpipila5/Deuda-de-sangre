extends RefCounted
## La misma región de pantalla sirve para dibujar la cuadrícula y adquirir el objetivo.
const RANGE=500.0
const LOCK_SECONDS=0.6
const SCAN_INTERVAL=0.05

static func capture_rect(view_size:Vector2) -> Rect2:
	var dimensions=Vector2.ONE*0.24*minf(view_size.x,view_size.y)
	return Rect2((view_size-dimensions)*0.5,dimensions)

static func _shape(body) -> CollisionShape3D:
	for child in body.get_children():
		if child is CollisionShape3D and child.shape!=null and not child.disabled:return child
	return null

static func screen_rect(camera:Camera3D,body) -> Rect2:
	if not is_instance_valid(body):return Rect2()
	var collision=_shape(body)
	if collision==null or camera.is_position_behind(collision.global_position):return Rect2()
	var bounds=Vector3.ONE
	if collision.shape is BoxShape3D:bounds=collision.shape.size*0.5
	elif collision.shape is CapsuleShape3D:bounds=Vector3(collision.shape.radius,collision.shape.height*0.5,collision.shape.radius)
	elif collision.shape is SphereShape3D:bounds=Vector3.ONE*collision.shape.radius
	var lo=Vector2(INF,INF);var hi=Vector2(-INF,-INF)
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var point=collision.global_transform*(bounds*Vector3(x,y,z))
				if camera.is_position_behind(point):continue
				var pixel=camera.unproject_position(point)
				lo=lo.min(pixel);hi=hi.max(pixel)
	return Rect2(lo,hi-lo) if lo.is_finite() and hi.is_finite() else Rect2()

static func select_target(camera:Camera3D,current=null):
	var view_size=camera.get_viewport().get_visible_rect().size
	var capture=capture_rect(view_size)
	var candidates=[]
	for body in camera.get_tree().get_nodes_in_group("car"):
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.dead or body.get("driven")==true:continue
		var distance=camera.global_position.distance_to(body.global_position)
		if distance>RANGE:continue
		var box=screen_rect(camera,body)
		if not box.has_area() or not box.intersects(capture):continue
		var score=box.get_center().distance_squared_to(capture.get_center())+distance*0.01
		if body==current:score=-1.0
		candidates.append({"body":body,"box":box,"score":score})
	candidates.sort_custom(func(a,b):return a.score<b.score)
	var space=camera.get_world_3d().direct_space_state
	for candidate in candidates:
		var overlap:Rect2=candidate.box.intersection(capture)
		var center=overlap.get_center()
		var points=[center,center+Vector2(overlap.size.x*0.25,0),center-Vector2(overlap.size.x*0.25,0),center+Vector2(0,overlap.size.y*0.25),center-Vector2(0,overlap.size.y*0.25)]
		for point in points:
			var origin=camera.project_ray_origin(point)
			var ray=PhysicsRayQueryParameters3D.create(origin,origin+camera.project_ray_normal(point)*RANGE,1|8)
			var hit=space.intersect_ray(ray)
			if not hit.is_empty() and hit.collider==candidate.body:return candidate.body
	return null
