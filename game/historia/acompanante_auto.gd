extends Node3D
## Pasajera sin IA ni colisiones: viaja en el mismo auto que conduce el jugador.
const Actor=preload("res://historia/personaje_fiesta.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
var actor:Node3D
func setup(file:String,nm:String,color:Color):
	actor=Actor.new()
	add_child(actor)
	actor.setup(file,nm,color)
	actor.position=Vector3(.45,-.30,.08)
	var player:AnimationPlayer=actor.model.animation_player
	if player!=null:
		player.play(actor.model.current_animation,0)
		player.seek(0,true)
	var skeletons:Array=actor.find_children("*","Skeleton3D",true,false)
	if not skeletons.is_empty():
		var rig:Skeleton3D=skeletons[0]
		for i in rig.get_bone_count():
			var name:String=rig.get_bone_name(i)
			if name.ends_with("UpLeg"):
				rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion(Vector3.RIGHT,-PI*.46))
			elif name.ends_with("LeftLeg") or name.ends_with("RightLeg"):
				rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion(Vector3.RIGHT,PI*.46))
	FixedPose.hold(actor)
