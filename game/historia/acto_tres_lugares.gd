extends RefCounted
const World=preload("res://world_extra.gd")
const Signs=preload("res://signs.gd")
const FAMILY=Vector3(-340,0,210)
const FAMILY_DOOR=Vector3(-335,0.1,210)
const FAMILY_ROOM=Vector3(-339.5,0.1,210)
const FAMILY_REST=Vector3(-342.4,0.1,206.3)
const BAG=Vector3(-342,0.08,212)
const TRUCK_HOME=Vector3(-328,0.08,222)
const NEW_HOME=Vector3(405,0,120)
const NEW_HOME_PARKING=Vector3(379,0.08,120)
const NEW_HOME_DOOR=Vector3(406,0.1,120)
const NEW_HOME_REST=Vector3(417,0.1,122)
const BASE=Vector3(-392,0.1,-80)
const PACKAGE_NPC=Vector3(34,0.08,-28)
const RACE_START=Vector3(200,0.08,132)
const DATE=Vector3(14.5,0.1,-7.5) # Claro del antiguo local: lejos del helipuerto y de los árboles.
const ROUTE=[Vector3(202,0.1,-40),Vector3(202,0.1,-198),Vector3(40,0.1,-198),Vector3(-118,0.1,-198),Vector3(-118,0.1,-40),Vector3(-118,0.1,122),Vector3(40,0.1,122),Vector3(202,0.1,122)]

static func family_house(g):
	g.no_build.append([FAMILY,20.0])
	var home=World.house(g,FAMILY,-PI/2.0,10,8,3,Color("b4a58d"),Color("646462"))
	home.name="CasaDeLaFamilia"
	World.save_point(g,home.to_global(Vector3(0,0,2)))
	var wood=g.mat(Color("705442"))
	# Mesa sencilla, sillas, repisas y recuerdos familiares.
	g.add_box(home,Vector3(0,0.63,2.2),Vector3(1.5,0.12,0.9),wood,true)
	for x in [-0.6,0.6]:
		for z in [1.9,2.5]:g.add_box(home,Vector3(x,0.3,z),Vector3(0.08,0.6,0.08),wood,false)
	for x in [-1.2,1.2]:
		g.add_box(home,Vector3(x,0.4,2.2),Vector3(0.5,0.12,0.5),wood,false)
		g.add_box(home,Vector3(x,0.75,2.47),Vector3(0.5,0.7,0.08),wood,false)
	g.add_box(home,Vector3(-4.76,1.75,0),Vector3(0.035,0.8,1.1),g.mat(Color("805c42")),false)
	g.add_box(home,Vector3(-4.73,1.75,0),Vector3(0.02,0.6,0.9),g.mat(Color("cfbc93")),false)
	Signs.board(g,home,Vector3(2.2,2.35,-4.04),PI,"Familia","Casa de Moisés","wood",0.28)
	g.spawn_parked_at(TRUCK_HOME+Vector3(0,0,-12),-PI/2,Color("7c8b92"),true)
	g.markers.append([FAMILY_DOOR,Color("dfcc9b"),"house","Casa familiar"])
	return home

static func date_stall(g):
	var root:=Node3D.new()
	root.name="PuestoDelEncuentro"
	g.add_child(root)
	root.position=DATE+Vector3(-5,0,0)
	var cream=g.mat(Color("d5cab3"))
	var green=g.mat(Color("49745b"))
	g.add_box(root,Vector3(0,0.9,0),Vector3(3.8,1.8,1.2),cream,true)
	g.add_box(root,Vector3(0,2.4,0),Vector3(4.4,0.18,2.1),green,false)
	for x in [-1.8,1.8]:g.add_box(root,Vector3(x,1.8,0.5),Vector3(0.08,1.3,0.08),green,false)
	Signs.board(g,root,Vector3(0,2.0,0.68),0,"Tacos y hamburguesas","Algo tranquilo","wood",0.35)
	for z in [-2.0,2.5]:
		g.add_box(root,Vector3(4,0.75,z),Vector3(1.3,0.12,1.1),cream,true)
		g.add_box(root,Vector3(4,0.35,z),Vector3(0.12,0.7,0.12),green,false)

static func furnish_new_home(g):
	var bed:Vector3=NEW_HOME_REST+Vector3(0,0,1.8)
	g.add_box(g,bed+Vector3.UP*0.25,Vector3(2.4,0.5,1.4),g.mat(Color("705342")),true)
	g.add_box(g,bed+Vector3.UP*0.55,Vector3(2.3,0.2,1.35),g.mat(Color("6e8991")),false)
	g.add_box(g,bed+Vector3(-0.8,0.7,0),Vector3(0.5,0.15,1.05),g.mat(Color("d5d1be")),false)
	Signs.board(g,g,NEW_HOME_REST+Vector3(0,1.3,2.5),0,"Tu nueva casa","Descanso y guardado","wood",0.3)
