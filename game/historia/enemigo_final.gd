extends "res://misiones/guardia.gd"
const Weapon=preload("res://historia/arma_npc.gd")
const BURST_SHOTS=3
const SHOT_INTERVAL=.65
const BURST_REST=4.0
var boss:=false
var enabled:=true
var shots_left:=BURST_SHOTS
var shot_count:=0
var weapon:Node3D
var max_health:=60.0
var cinematic_death:=false
var awaiting_last_words:=false
var death_by_player:=false
var death_origin:=Vector3.ZERO
func take_damage(dmg,from_pos=Vector3.ZERO,by_player=false):
	if awaiting_last_words:return
	super.take_damage(dmg,from_pos,by_player)

func _die(by_player,from_pos):
	if cinematic_death:
		if awaiting_last_words:return
		awaiting_last_words=true
		death_by_player=by_player;death_origin=from_pos
		health=0
		enabled=false
		velocity=Vector3.ZERO
		set_physics_process(false)
		set_deferred("collision_layer",0);set_deferred("collision_mask",0)
		for group in ["npc","rival","cop","ally"]:remove_from_group(group)
		if is_instance_valid(weapon) and is_instance_valid(weapon.visual):weapon.visual.hide()
		wounded_pose(model_visual)
		return
	super._die(by_player,from_pos)

static func wounded_pose(visual:Node3D):
	visual.play_action(["damage walk","walk damage gun aim","idle"])
	if visual.animation_player!=null:
		visual.animation_player.play(visual.current_animation,0.0)
		visual.animation_player.seek(.2,true)
		visual.animation_player.active=false
	# Un gesto contenido de agotamiento, sin animación de andar ni desplazamiento.
	visual.rotation.z=-.10
	visual.set_process(false)

func commit_death():
	if not awaiting_last_words or mode=="dead":return
	awaiting_last_words=false
	cinematic_death=false
	show()
	super._die(death_by_player,death_origin)
func prepare(is_boss:bool,hp:float):
	boss=is_boss
	max_health=hp
	health=hp
	shoot_cd=1.8 if boss else randf_range(.9,2.6)
	mode="chase"
	alert_t=60
	model_visual.play_action(["static aim","idle large gun","idle"] if boss else ["static pistol shoot","pistol aim","idle"])
	if model_visual.animation_player!=null:model_visual.animation_player.advance(0.0)
	weapon=Weapon.new()
	add_child(weapon)
	weapon.setup(self,game,"ak47" if boss else "apx")
func set_enabled(value:bool):
	enabled=value and not awaiting_last_words
	set_physics_process(enabled and mode!="dead")
func _physics_process(delta):
	if not enabled or not is_instance_valid(game.player):return
	super._physics_process(delta)
func _animate(delta):
	if boss and mode!="dead":
		model_visual.play_action(["static aim","idle large gun","idle"])
	elif mode!="dead":model_visual.play_action(["static pistol shoot","pistol aim","idle"])
	else:super._animate(delta)
func _cop(delta,p):
	if not enabled or not is_instance_valid(p) or p.dead:return
	var destination:Vector3=p.in_car.global_position if is_instance_valid(p.in_car) else p.global_position
	var direction:Vector3=destination-global_position
	direction.y=0
	var movement:=Vector3.ZERO
	if global_position.distance_to(post)>5:movement=(post-global_position).normalized()*1.4
	elif direction.length()>18 and global_position.distance_to(post)<3:movement=direction.normalized()*1.2
	_move(movement,delta,direction)
	shoot_cd-=delta
	if shoot_cd>0 or direction.length()>48:return
	var from:Vector3=weapon.origin() if is_instance_valid(weapon) else global_position+Vector3.UP*1.4
	var result:Dictionary=EnemyAim.fire(self,p,from,"boss" if boss else "guard",8.0 if boss else 3.0)
	if not result.fired:shoot_cd=.25;return
	if boss:game.sfx_shot("ak47",from)
	else:game.sfx_npc_shot(from)
	shot_count+=1
	if boss:
		shots_left-=1
		if shots_left<=0:shots_left=BURST_SHOTS;shoot_cd=BURST_REST
		else:shoot_cd=SHOT_INTERVAL
	else:shoot_cd=randf_range(1.8,2.6)
