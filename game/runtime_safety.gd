extends Node
## Trabajo de combate acotado por cuadro y diagnóstico de sesiones largas.
const EXPLOSIONS_PER_FRAME=4
const MAX_SOUNDS=32
const MAX_TRACES=72
const MAX_DEBRIS=96
const Visual=preload("res://characters/character_visual.gd")
const Ragdolls=preload("res://ragdoll.gd")
var game
var explosions:Array=[]
var draining:=false
var frame:=-1
var used:=0
var processed:=0
var max_depth:=0
var pools:Dictionary={}
var elapsed:=0.0
var last_snapshot:Dictionary={}

func _ready():
	var previous:=FileAccess.open("user://diagnostico_estabilidad.json",FileAccess.READ)
	if previous!=null:
		var text:String=previous.get_as_text()
		var parsed=JSON.parse_string(text)
		if parsed is Dictionary and not parsed.get("cierre_normal",true):
			var backup:=FileAccess.open("user://diagnostico_cierre_anterior.json",FileAccess.WRITE)
			if backup!=null:backup.store_string(text)
	_write_snapshot(false)

func _playing()->bool:
	return is_instance_valid(game.player) and game.player.active and not game.player.dead and not game.player.cutscene and game.menu.state=="play" and not get_tree().paused

func request_explosion(pos:Vector3,radius:float,damage:float,by_player:bool):
	if not pos.is_finite() or radius<=0 or not is_finite(radius) or not is_finite(damage):return
	explosions.append({"pos":pos,"radius":radius,"damage":damage,"by_player":by_player})
	if not draining and _playing():_drain()

func _drain():
	if draining:return
	var now:int=Engine.get_process_frames()
	if frame!=now:frame=now;used=0
	draining=true
	max_depth=maxi(max_depth,1)
	while not explosions.is_empty() and used<EXPLOSIONS_PER_FRAME and _playing():
		var event:Dictionary=explosions.pop_front()
		used+=1
		processed+=1
		game._apply_explosion(event.pos,event.radius,event.damage,event.by_player)
	draining=false

func _process(delta:float):
	if not _playing():return
	_drain()
	elapsed+=delta
	if elapsed>=30.0:
		elapsed=0.0
		_write_snapshot(false)

func track(node:Node,kind:String,limit:int):
	var list:Array=pools.get(kind,[])
	list=list.filter(func(item):return is_instance_valid(item) and not item.is_queued_for_deletion())
	while list.size()>=limit:
		var old:Node=list.pop_front()
		if old is Node3D:old.hide()
		old.set_process(false)
		old.set_physics_process(false)
		if old is CollisionObject3D:old.set_deferred("collision_layer",0);old.set_deferred("collision_mask",0)
		if old is RigidBody3D:old.set_deferred("freeze",true)
		if old is AudioStreamPlayer3D:old.stop()
		old.queue_free()
	list.append(node)
	pools[kind]=list

func clear_pending():
	explosions.clear()
	for rocket in game.rockets:
		var node=rocket.get("node")
		if is_instance_valid(node):node.hide();node.queue_free()
	game.rockets.clear()

func snapshot()->Dictionary:
	return {"memoria_estatica_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"objetos":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"nodos":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"npc":get_tree().get_nodes_in_group("npc").size(),"vehiculos":get_tree().get_nodes_in_group("car").size(),"explosiones_pendientes":explosions.size(),"cache_texturas":Visual._tex_cache.size(),"cache_personajes":Visual._scene_cache.size(),"cache_ragdoll":Ragdolls._skin_cache.size(),"mision":game.misiones.active_id if game.misiones!=null else "","continuacion":game.redencion.phase if game.redencion!=null else "","fecha":Time.get_datetime_string_from_system()}

func _write_snapshot(normal_exit:bool):
	if not normal_exit and is_instance_valid(game.player):last_snapshot=snapshot()
	last_snapshot["cierre_normal"]=normal_exit
	var file:=FileAccess.open("user://diagnostico_estabilidad.json",FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify(last_snapshot,"\t")+"\n")

func _exit_tree():
	_write_snapshot(true)
