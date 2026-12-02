extends Node
## Tiempos de juego activo: restos y vehículos abandonados, y dinero sin recoger.
const VEHICLE_SECONDS=60.0
const CASH_SECONDS=20.0
const INTERVAL=0.2
var game
var elapsed:=0.0

func _playing()->bool:
	return is_instance_valid(game.player) and game.player.active and not game.player.dead and not game.player.cutscene and game.menu.state=="play" and not get_tree().paused

func _process(delta:float):
	if not _playing():return
	elapsed+=maxf(0,delta)
	if elapsed<INTERVAL:return
	var step:=elapsed
	elapsed=0.0
	_update_vehicles(step)
	_update_saved_vehicles(step)
	_update_cash(step)

func _update_vehicles(delta:float):
	for car in get_tree().get_nodes_in_group("car"):
		if not is_instance_valid(car) or car.is_queued_for_deletion():continue
		if game.player.in_car==car or bool(car.get("driven")):
			car.set_meta("cleanup_elapsed",0.0)
			continue
		var wreck:bool=bool(car.get("dead"))
		# Los encargos conservan sus vehículos mientras todavía se pueden usar.
		if not wreck and (car.is_in_group("mission_critical") or bool(car.get("no_enter"))):
			car.set_meta("cleanup_elapsed",0.0)
			continue
		if not wreck and (not bool(car.get_meta("cleanup_abandoned",false)) or bool(car.get("ai"))):continue
		var age:float=float(car.get_meta("cleanup_elapsed",0.0))+delta
		car.set_meta("cleanup_elapsed",age)
		if age+0.00001>=VEHICLE_SECONDS:_expire_vehicle(car)

func _expire_vehicle(car:Node3D):
	game.player.forget_vehicle(car)
	game.population.retire_car(car)
	if car.has_method("stop_engine"):car.stop_engine()
	car.hide()
	if car is CollisionObject3D:
		car.set_deferred("collision_layer",0)
		car.set_deferred("collision_mask",0)
	car.queue_free()

func _update_saved_vehicles(delta:float):
	# Alejarse y volver no reinicia el minuto ni resucita el carro eliminado.
	for record in game.population.records:
		if record.kind!="car" or record.retired or game.population._live(record)!=null or record.state.is_empty():continue
		var state:Dictionary=record.state
		if not bool(state.get("cleanup_abandoned",false)):continue
		state["cleanup_elapsed"]=float(state.get("cleanup_elapsed",0.0))+delta
		if float(state.cleanup_elapsed)+0.00001>=VEHICLE_SECONDS:
			record.retired=true
			record.state={}

func _update_cash(delta:float):
	for pickup in get_tree().get_nodes_in_group("pickup"):
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion() or pickup.get_meta("type","")!="cash":continue
		var age:float=float(pickup.get_meta("cleanup_elapsed",0.0))+delta
		pickup.set_meta("cleanup_elapsed",age)
		if age+0.00001>=CASH_SECONDS:game.discard_pickup(pickup)
