extends SceneTree
const Player=preload("res://player.gd")
class GameStub extends Node:
	var deaths=0
	func on_player_died():deaths+=1
	func set_radio(_enabled):pass
class CarStub extends Node3D:
	var dead=false
	var driven=true
	var health=500.0
	func take_damage(amount,_origin,_by_player,_explosive):health-=amount
	func stop_engine():pass
var checks=0
var failures:Array[String]=[]
func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("CHALECO ","OK " if valid else "FALLO ",label)
func _init():
	var game=GameStub.new()
	var player=Player.new();player.game=game
	# Se ejecutan los métodos reales de daño/muerte sin cargar el mapa ni modelos.
	player.vm=Node3D.new();player.add_child(player.vm)
	player.body=Node3D.new();player.add_child(player.body)
	player.canopy=Node3D.new();player.add_child(player.canopy)
	player.cam=Camera3D.new();player.add_child(player.cam)
	player.flash_light=OmniLight3D.new();player.add_child(player.flash_light)
	for sample in [[100.0,20.0,80.0,100.0],[20.0,20.0,0.0,100.0],[10.0,25.0,0.0,85.0],[0.0,25.0,0.0,75.0],[100.0,125.0,0.0,75.0],[0.5,1.25,0.0,99.25],[100.0,0.0,100.0,100.0]]:
		player.health=100.0;player.armor=sample[0];player.dead=false
		player.take_damage(sample[1])
		verify("prioridad chaleco %s daño %s"%[sample[0],sample[1]],is_equal_approx(player.armor,sample[2]) and is_equal_approx(player.health,sample[3]))
		verify("daño conservado sin valores negativos",player.armor>=0.0 and is_equal_approx(100.0+sample[0]-player.health-player.armor,sample[1]))
	player.health=100;player.armor=30
	player.take_damage(12);player.take_damage(12)
	verify("tiros sucesivos mantienen la vida mientras queda chaleco",player.health==100 and player.armor==6)
	player.take_damage(12)
	verify("tiro que rompe el chaleco aplica solo el sobrante",player.health==94 and player.armor==0)
	player.take_damage(12)
	verify("sin chaleco el siguiente tiro afecta a la vida",player.health==82 and player.armor==0)
	player.health=100;player.armor=50;player.invulnerable=true;player.take_damage(80)
	verify("cinematicas conservan invulnerabilidad",player.health==100 and player.armor==50)
	player.invulnerable=false
	var car=CarStub.new();player.in_car=car;player.take_damage(40)
	verify("vehiculo conserva proteccion y chaleco absorbe daño personal",player.health==100 and player.armor==40 and car.health==476)
	player.armor=5;player.take_damage(40)
	verify("en vehiculo solo sobrante personal afecta a vida",player.armor==0 and player.health==95)
	player.in_car=null;car.free()
	player.health=100;player.armor=100;player.take_damage(250)
	verify("daño mortal sobrante activa muerte una sola vez",player.dead and player.health==0 and player.armor==0 and game.deaths==1)
	player.take_damage(25)
	verify("jugador muerto no procesa mas daño",game.deaths==1 and player.health==0 and player.armor==0)
	print("RESULTADO_CHALECO ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string}))
	player.free();game.free();quit(0 if failures.is_empty() else 1)
