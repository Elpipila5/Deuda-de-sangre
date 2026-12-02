extends Node3D
## Arma visual en la mano del mismo esqueleto, conservando la pose de apuntado.
const Loader=preload("res://gun_loader.gd")
var actor:Node3D
var game
var skeleton:Skeleton3D
var hand:=-1
var mount:BoneAttachment3D
var visual:Node3D
var grip:=Vector3.ZERO
var muzzle:=Vector3.ZERO
var size_scale:=1.0
func _init():process_mode=Node.PROCESS_MODE_PAUSABLE
func setup(who:Node3D,world,model_name:="ak47")->bool:
	actor=who;game=world
	var roots:Array=actor.model_visual.find_children("*","Skeleton3D",true,false)
	if roots.is_empty():return false
	skeleton=roots[0]
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with("RightHand"):hand=i;break
	if hand<0:return false
	visual=Loader.make(model_name,false)
	if visual==null:return false
	var bounds:AABB=Loader.bounds(visual)
	size_scale=(.86 if model_name=="ak47" else .24)/maxf(bounds.size.x,.01)
	grip=Vector3(-.16,-.072,0) if model_name=="ak47" else Vector3(-.065,-.068,0)
	muzzle=Vector3(.442,0,0) if model_name=="ak47" else Vector3(.108,0,0)
	mount=BoneAttachment3D.new()
	mount.bone_name=skeleton.get_bone_name(hand)
	skeleton.add_child(mount)
	mount.add_child(visual)
	_update()
	return true
func _process(_delta:float):
	if is_instance_valid(actor) and actor.get("mode")!="dead":_update()
func _update():
	if not is_instance_valid(skeleton) or not is_instance_valid(visual):return
	var wrist:Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(hand)).origin
	var direction:Vector3=-actor.global_basis.z
	if is_instance_valid(game.player):
		var target:Vector3=game.player.in_car.global_position if is_instance_valid(game.player.in_car) else game.player.global_position
		if target.distance_squared_to(wrist)>.01:direction=(target+Vector3.UP-wrist).normalized()
	if direction.length_squared()<.01:return
	var up:=Vector3.UP if absf(direction.y)<.98 else Vector3.RIGHT
	var basis:Basis=Basis.looking_at(direction,up)*Basis(Vector3.UP,PI/2)
	basis=basis.scaled(Vector3.ONE*size_scale)
	visual.global_transform=Transform3D(basis,wrist-basis*grip)
func origin()->Vector3:
	return visual.to_global(muzzle) if is_instance_valid(visual) else actor.global_position+Vector3.UP*1.4
func _exit_tree():
	# La unión pertenece al esqueleto; también se retira si se quita sólo el arma.
	if is_instance_valid(mount) and not mount.is_queued_for_deletion():mount.queue_free()
