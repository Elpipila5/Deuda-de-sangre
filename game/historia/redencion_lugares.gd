extends RefCounted
const World=preload("res://world_extra.gd")
const Signs=preload("res://signs.gd")
const Previous=preload("res://historia/acto_tres_lugares.gd")
const Locations=preload("res://misiones/locaciones.gd")
const HOUSE=Vector3(405,0,270)
const DOOR=Vector3(405,0.1,263)
const MARIANA=Vector3(405,0.1,264.1)
const BASE=Previous.BASE
const PARKING=Vector3(-354,0.1,-80)
const CAR_LOCAL=Vector3(0,0.1,13)
const DATE_CAR=Vector3(405,0.1,252)
const DATE_PARKING=Vector3(40,0.1,-12)

static func refuge(local:Vector3)->Vector3:
	return Locations.point("carnicero",2,local)

static func build(g):
	g.no_build.append([HOUSE,20.0])
	var home=World.house(g,HOUSE,0,12,10,3.4,Color("c3b6a1"),Color("59666a"))
	home.name="CasaDeMariana"
	Signs.board(g,home,Vector3(3.2,2.1,-5.04),PI,"Residencia","Mariana","wood",0.26)
	g.markers.append([DOOR,Color("e8bbcc"),"house","Casa de Mariana"])
	# La carga permanece dentro de la carrocería; no hay cajas flotando sobre el techo.
	return home

static func fill_car(g,car:Node3D):
	var cargo:=Node3D.new()
	cargo.name="CargaInterior"
	car.add_child(cargo)
	for x in [-0.52,0.05,0.62]:
		for z in [0.55,1.12,1.65]:
			g.add_box(cargo,Vector3(x,0.96,z),Vector3(0.46,0.28,0.43),g.mat(Color("ad9c7c")),false)
			g.add_box(cargo,Vector3(x,1.105,z),Vector3(0.1,0.015,0.43),g.mat(Color("5a5149")),false)
	return cargo
