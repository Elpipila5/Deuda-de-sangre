extends RefCounted
const Locations=preload("res://misiones/locaciones.gd")
const WAVE_SIZE=10
const TOTAL=30
static func traitor(local:Vector3)->Vector3:return Locations.point("carnicero",0,local)
static func final(local:Vector3)->Vector3:return Locations.point("carnicero",1,local)
static func entrance(first:bool)->Vector3:return traitor(Vector3(0,.1,-37)) if first else final(Vector3(0,.1,-37))
static func post(index:int)->Vector3:return final(Vector3(-24+(index%5)*12,.1,-24+int((index%10)/5)*10))
static func build(g):
	var material=g.mat(Color("65716c"))
	for x in [-8,8]:
		for z in [-22,-3]:g.add_box(g,final(Vector3(x,.65,z)),Vector3(5,1.3,1),material,true)
static func services(g):
	for entry in [[Vector3(-8,.08,-27),PI/2],[Vector3(8,.08,-27),-PI/2],[Vector3(-31,.08,18),PI/2],[Vector3(31,.08,18),-PI/2]]:
		g.vending._machine(final(entry[0]),entry[1])
		var machine:Node3D=g.vending.machines[-1]
		machine.set_meta("price",0)
		machine.set_meta("final_service",true)
		for label in machine.find_children("*","Label3D",true,false):label.text="VIDA · GRATIS"
		g.markers[-1][3]="Vida gratis · La Herradura"
	g.vending._flush_cans()
static func supply_positions()->Array:
	return [Vector3(-10,.1,-29),Vector3(10,.1,-29),Vector3(-31,.1,20.5),Vector3(31,.1,20.5),Vector3(-7,.1,8),Vector3(7,.1,8),Vector3(-29,.1,-6),Vector3(29,.1,-6)]
