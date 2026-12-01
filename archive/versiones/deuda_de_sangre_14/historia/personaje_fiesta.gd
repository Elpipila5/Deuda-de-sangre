extends "res://story_actor.gd"
## Acciones puntuales con final estable, independientes de los NPC del mundo.
var frozen := false
var one_shot := ""
const Ragdoll=preload("res://ragdoll.gd")
const RAGDOLL_MAX_SPEED=3.0
const RAGDOLL_BONES={
	"Hips":["Spine",0.15,9.0,0.0,0.0],
	"Spine":["Spine1",0.14,6.0,25.0,15.0],
	"Spine1":["Spine2",0.16,8.0,30.0,20.0],
	"Spine2":["Neck",0.16,8.0,30.0,20.0],
	"Head":["HeadTop_End",0.14,4.0,40.0,30.0],
	"LeftArm":["LeftForeArm",0.05,2.0,60.0,30.0],
	"LeftForeArm":["LeftHand",0.045,1.5,55.0,25.0],
	"LeftHand":["LeftHandMiddle2",0.06,0.7,30.0,20.0],
	"RightArm":["RightForeArm",0.05,2.0,60.0,30.0],
	"RightForeArm":["RightHand",0.045,1.5,55.0,25.0],
	"RightHand":["RightHandMiddle2",0.06,0.7,30.0,20.0],
	"LeftUpLeg":["LeftLeg",0.10,7.0,50.0,25.0],
	"LeftLeg":["LeftFoot",0.10,4.0,50.0,15.0],
	"LeftFoot":["LeftToeBase",0.055,1.0,30.0,15.0],
	"RightUpLeg":["RightLeg",0.10,7.0,50.0,25.0],
	"RightLeg":["RightFoot",0.10,4.0,50.0,15.0],
	"RightFoot":["RightToeBase",0.055,1.0,30.0,15.0]}
var ragdoll:Node3D
var model_visual:
	get:return model

func _rag_find(skeleton:Skeleton3D,bone_name:String)->int:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(bone_name):return i
	return -1

func die(from:Vector3)->bool:
	if is_instance_valid(ragdoll):return true
	talking=false
	frozen=true
	one_shot=""
	hide_tag()
	model.position.y=0
	ragdoll=Ragdoll.new()
	ragdoll.name="RagdollErnesto"
	ragdoll.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(ragdoll)
	if not ragdoll.build(self):
		ragdoll.queue_free()
		ragdoll=null
		perform("caer")
		return false
	ragdoll.launch(Vector3.ZERO,from,12.0)
	return true

func setup(file:String,nm:String,col:Color) -> void:
	super.setup(file,nm,col)
	if model.animation_player==null: return
	for clip in ["herido","caer","cuchillo"]:
		var key:String=model._resolve([clip])
		if not key.is_empty(): model.animation_player.get_animation(key).loop_mode=Animation.LOOP_NONE

func perform(clip:String,at_end:=false):
	var key:String=model._resolve([clip])
	if key.is_empty(): return
	frozen=at_end
	one_shot=key
	talking=false
	model.animation_player.active=true
	model.current_animation=key
	model.animation_player.play(key,0.12 if not at_end else 0.0)
	if at_end:
		model.animation_player.seek(model.animation_player.get_animation(key).length,true)
		model.animation_player.pause()

func idle() -> void:
	if one_shot.is_empty(): super.idle()

func _process(delta:float) -> void:
	if frozen: return
	super._process(delta)
