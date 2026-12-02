extends RefCounted
## Mantiene la pose durante el diálogo y restaura el estado previo al salir.
static func hold(actor:Node):
	if not is_instance_valid(actor):return
	actor.set_process(false)
	actor.set_physics_process(false)
	for mixer in actor.find_children("*","AnimationMixer",true,false):mixer.active=false

static func capture(actors:Dictionary)->Array:
	var snapshots:Array=[]
	var captured:Dictionary={}
	for actor in actors.values():
		if not is_instance_valid(actor) or captured.has(actor.get_instance_id()):continue
		captured[actor.get_instance_id()]=true
		var mixers:Array=[]
		for mixer in actor.find_children("*","AnimationMixer",true,false):
			if mixer is AnimationPlayer and mixer.active and mixer.is_playing():mixer.advance(0.0)
			mixers.append({"node":mixer,"active":mixer.active})
		snapshots.append({"actor":actor,"process":actor.is_processing(),"physics":actor.is_physics_processing(),"mixers":mixers})
		hold(actor)
	return snapshots

static func restore(snapshots:Array):
	for saved in snapshots:
		var actor=saved.actor
		if not is_instance_valid(actor):continue
		actor.set_process(saved.process)
		actor.set_physics_process(saved.physics)
		# La física de un cuerpo ya fallecido conserva el control del esqueleto.
		if is_instance_valid(actor.get("ragdoll")):continue
		for state in saved.mixers:
			if is_instance_valid(state.node):state.node.active=state.active
