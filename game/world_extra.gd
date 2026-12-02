extends RefCounted

const Signs = preload("res://signs.gd")
## Construcciones extra: taller, base, casas, mansión, zonas de cobertura y puntos de guardado.


static func fence(g, a: Vector3, b: Vector3, m):
	var mid = (a + b) / 2.0
	var length = a.distance_to(b)
	var bx = g.add_box(g, mid + Vector3(0, 1.2, 0), Vector3(length, 2.4, 0.2), m, true)
	bx.rotation.y = atan2(-(b.z - a.z), (b.x - a.x))


static func compound(g, c: Vector3, w: float, d: float, gate: String, gate_w := 9.0):
	var m = g.mat(Color(0.35, 0.37, 0.4), 0.7, 0.5)
	var hx = w / 2.0
	var hz = d / 2.0
	var corners = [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var sides = ["n", "e", "s", "w"]
	for i in 4:
		var a = c + corners[i]
		var b = c + corners[(i + 1) % 4]
		if sides[i] == gate:
			var dir = (b - a).normalized()
			var mid = (a + b) / 2.0
			fence(g, a, mid - dir * gate_w / 2.0, m)
			fence(g, mid + dir * gate_w / 2.0, b, m)
		else:
			fence(g, a, b, m)


static func house(g, c: Vector3, yaw: float, w: float, d: float, h: float, wall_col: Color, roof_col := Color(0.3, 0.3, 0.34)) -> Node3D:
	var root = Node3D.new()
	g.add_child(root)
	root.position = c
	root.rotation.y = yaw
	g.add_rain_zone(c, Vector2(w * 0.5 + 0.3, d * 0.5 + 0.3), h + 0.35, yaw)
	var wm = g.mat(wall_col, 0.9)
	var t = 0.3
	g.add_box(root, Vector3(0, 0.02, 0), Vector3(w, 0.04, d), g.mat(Color(0.5, 0.42, 0.33), 0.9), false)
	g.add_box(root, Vector3(0, h / 2.0, d / 2.0 - t / 2.0), Vector3(w, h, t), wm, true)
	g.add_box(root, Vector3(-w / 2.0 + t / 2.0, h / 2.0, 0), Vector3(t, h, d), wm, true)
	g.add_box(root, Vector3(w / 2.0 - t / 2.0, h / 2.0, 0), Vector3(t, h, d), wm, true)
	var seg = (w - 2.6) / 2.0
	g.add_box(root, Vector3(-(1.3 + seg / 2.0), h / 2.0, -d / 2.0 + t / 2.0), Vector3(seg, h, t), wm, true)
	g.add_box(root, Vector3(1.3 + seg / 2.0, h / 2.0, -d / 2.0 + t / 2.0), Vector3(seg, h, t), wm, true)
	g.add_box(root, Vector3(0, h - 0.5, -d / 2.0 + t / 2.0), Vector3(2.6, 1.0, t), wm, true)
	var wl = g.mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, true)
	for z in [-d * 0.2, d * 0.2]:
		g.add_box(root, Vector3(-w / 2.0 - 0.02, h * 0.55, z), Vector3(0.06, 1.1, 1.5), wl, false)
		g.add_box(root, Vector3(w / 2.0 + 0.02, h * 0.55, z), Vector3(0.06, 1.1, 1.5), wl, false)
	g.add_box(root, Vector3(0, h + 0.15, 0), Vector3(w + 0.6, 0.3, d + 0.6), g.mat(roof_col, 0.8), true)
	# interior
	g.add_box(root, Vector3(-w / 2.0 + 1.3, 0.3, d / 2.0 - 1.6), Vector3(1.0, 0.6, 2.0), g.mat(Color(0.6, 0.2, 0.2), 0.9), false)
	g.add_box(root, Vector3(w / 2.0 - 1.5, 0.45, 0), Vector3(1.2, 0.9, 2.4), g.mat(Color(0.45, 0.3, 0.18), 0.9), true)
	var l = OmniLight3D.new()
	l.position = Vector3(0, h - 0.6, 0)
	l.omni_range = maxf(w, d) * 0.9
	l.light_energy = 1.0
	root.add_child(l)
	return root


static func shed(g, c: Vector3, yaw: float, w: float, d: float, h: float, label: String) -> Node3D:
	var root = Node3D.new()
	g.add_child(root)
	root.position = c
	root.rotation.y = yaw
	g.add_rain_zone(c, Vector2(w * 0.5 + 0.3, d * 0.5 + 0.3), h + 0.4, yaw)
	var wm = g.mat(Color(0.55, 0.56, 0.58), 0.9)
	var t = 0.4
	g.add_box(root, Vector3(0, 0.02, 0), Vector3(w, 0.04, d), g.mat(Color(0.3, 0.3, 0.32), 0.8), false)
	g.add_box(root, Vector3(0, h / 2.0, d / 2.0 - t / 2.0), Vector3(w, h, t), wm, true)
	g.add_box(root, Vector3(-w / 2.0 + t / 2.0, h / 2.0, 0), Vector3(t, h, d), wm, true)
	g.add_box(root, Vector3(w / 2.0 - t / 2.0, h / 2.0, 0), Vector3(t, h, d), wm, true)
	g.add_box(root, Vector3(0, h + 0.2, 0), Vector3(w + 0.6, 0.4, d + 0.6), g.mat(Color(0.25, 0.25, 0.28), 0.8), true)
	g.add_box(root, Vector3(0, h - 0.45, -d / 2.0 + 0.2), Vector3(w, 0.9, 0.4), g.mat(Color(0.9, 0.5, 0.1), 0.6), true)
	var dark = g.mat(Color(0.12, 0.12, 0.14), 0.8)
	for bx in [-w * 0.25, w * 0.25]:
		g.add_box(root, Vector3(bx, 0.05, 0), Vector3(3.2, 0.06, 5.5), dark, false)
		g.add_box(root, Vector3(bx - 1.9, 1.0, d / 2.0 - 1.2), Vector3(0.3, 2.0, 0.3), g.mat(Color(0.9, 0.7, 0.1), 0.5), false)
	g.add_box(root, Vector3(-w / 2.0 + 1.0, 0.5, d / 2.0 - 1.0), Vector3(1.4, 1.0, 0.8), g.mat(Color(0.7, 0.1, 0.1), 0.6), true)
	Signs.board(g, root, Vector3(0, h - 0.5, -d / 2.0 - 0.1), PI, label, "Reparación · Pintura · Blindaje", "metal", 0.8, "wrench")
	for lx in [-w * 0.25, w * 0.25]:
		var l = OmniLight3D.new()
		l.position = Vector3(lx, h - 0.8, 0)
		l.omni_range = 14.0
		l.light_energy = 1.2
		root.add_child(l)
	return root


static func zone_extents(yaw: float, w: float, d: float) -> Vector2:
	if absf(sin(yaw)) > 0.5:
		return Vector2(d / 2.0 - 1.0, w / 2.0 - 1.0)
	return Vector2(w / 2.0 - 1.0, d / 2.0 - 1.0)


static func workshop(g, c: Vector3):
	var center = c + Vector3(-19, 0, -16)
	shed(g, center, PI / 2.0, 22.0, 14.0, 4.5, "TALLER")
	g.repair_zones.append([center, zone_extents(PI / 2.0, 22.0, 14.0)])
	g.markers.append([center, Color(1.0, 0.6, 0.1), "garage"])
	g.add_box(g, c + Vector3(-19, 0.03, 0), Vector3(14, 0.05, 6), g.mat(Color(0.3, 0.3, 0.32), 0.8), false)


static func save_point(g, pos: Vector3):
	var n = Node3D.new()
	g.add_child(n)
	n.position = pos
	var gm = g.mat(Color(0.3, 1.0, 0.45), 0.4, 0.0, true)
	var ring = MeshInstance3D.new()
	var rm = CylinderMesh.new()
	rm.top_radius = 0.9
	rm.bottom_radius = 0.9
	rm.height = 0.06
	ring.mesh = rm
	ring.material_override = gm
	ring.position = Vector3(0, 0.05, 0)
	n.add_child(ring)
	var beam = MeshInstance3D.new()
	var bm = CylinderMesh.new()
	bm.top_radius = 0.35
	bm.bottom_radius = 0.35
	bm.height = 3.0
	beam.mesh = bm
	var bmat = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.3, 1.0, 0.45, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = bmat
	beam.position = Vector3(0, 1.5, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var light = OmniLight3D.new()
	light.light_color = Color(0.3, 1.0, 0.45)
	light.light_energy = 1.2
	light.omni_range = 6.0
	light.position = Vector3(0, 1.0, 0)
	n.add_child(light)
	var lab = Label3D.new()
	lab.text = "GUARDAR"
	lab.font_size = 64
	lab.pixel_size = 0.01
	lab.modulate = Color(0.6, 1.0, 0.7)
	lab.outline_size = 10
	lab.outline_modulate = Color(0.0, 0.25, 0.1)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = Vector3(0, 3.55, 0)
	n.add_child(lab)
	# icono holográfico de disco sobre el punto de guardado
	var holo = Node3D.new()
	holo.set_meta("keep_dynamic_geometry", true)
	n.add_child(holo)
	holo.position = Vector3(0, 2.55, 0)
	var hm = g.mat(Color(0.3, 1.0, 0.45), 0.35, 0.0, true)
	var hd = g.mat(Color(0.03, 0.08, 0.05), 0.8)
	g.add_box(holo, Vector3.ZERO, Vector3(0.62, 0.62, 0.62), hm, false)
	g.add_box(holo, Vector3(0, 0.15, 0.32), Vector3(0.36, 0.22, 0.02), hd, false)
	g.add_box(holo, Vector3(0, -0.2, 0.32), Vector3(0.2, 0.2, 0.02), hd, false)
	var spin = holo.create_tween()
	spin.set_loops()
	spin.tween_property(holo, "rotation:y", TAU, 6.0).from(0.0)
	g.save_points.append(n)
	g.markers.append([pos, Color(0.3, 1.0, 0.45), "save"])


## Armería: kiosco con mostrador, vitrina de armas y un punto de compra (anillo naranja).
## El jugador se para frente al mostrador y pulsa "interactuar" (F / Y) para abrir la tienda.
static func weapon_shop(g, pos: Vector3, yaw: float):
	var root = Node3D.new()
	g.add_child(root)
	root.position = pos
	root.rotation.y = yaw
	g.add_rain_zone(pos, Vector2(4.4, 3.0), 3.8, yaw)
	var wall = g.mat(Color(0.2, 0.21, 0.24), 0.85)
	var roofm = g.mat(Color(0.11, 0.11, 0.13), 0.8)
	var wood = g.mat(Color(0.32, 0.2, 0.1), 0.8)
	var accent = g.mat(Color(0.85, 0.14, 0.1), 0.5)
	var steel = g.mat(Color(0.55, 0.56, 0.6), 0.4, 0.6)
	g.add_box(root, Vector3(0, 0.03, 0.2), Vector3(8.2, 0.05, 5.2), g.mat(Color(0.28, 0.28, 0.3), 0.9), false)
	g.add_box(root, Vector3(0, 1.7, -2.4), Vector3(8.0, 3.4, 0.3), wall, true)
	g.add_box(root, Vector3(-3.85, 1.7, -0.2), Vector3(0.3, 3.4, 4.5), wall, true)
	g.add_box(root, Vector3(3.85, 1.7, -0.2), Vector3(0.3, 3.4, 4.5), wall, true)
	g.add_box(root, Vector3(0, 3.55, 0.0), Vector3(8.6, 0.3, 5.6), roofm, true)
	g.add_box(root, Vector3(0, 0.55, 1.7), Vector3(7.4, 1.1, 0.9), wood, true)
	g.add_box(root, Vector3(0, 1.14, 1.7), Vector3(7.6, 0.08, 1.1), steel, false)
	g.add_box(root, Vector3(0, 3.1, 2.82), Vector3(8.6, 0.9, 0.12), accent, false)
	# vitrina trasera con armas del pack
	g.add_box(root, Vector3(0, 2.0, -2.2), Vector3(7.0, 1.3, 0.08), g.mat(Color(0.06, 0.06, 0.07), 0.9), false)
	var shown = [["pistol-coonan", -2.8], ["uzi", -1.1], ["shotgun", 1.0], ["sniper", 2.7]]
	for sh in shown:
		var path = "res://guns/obj_mtl/" + sh[0] + ".obj"
		if ResourceLoader.exists(path):
			var gm = load(path)
			if gm != null:
				var mi = MeshInstance3D.new()
				mi.mesh = gm
				mi.scale = Vector3.ONE * 2.0
				mi.position = Vector3(sh[1], 2.0, -2.12)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(mi)
	# letrero luminoso
	Signs.board(g, root, Vector3(0, 3.35, 2.98), 0.0, "ARMERÍA", "Armas · Munición", "neon", 0.95, "gun", false, false, true)
	var lt = OmniLight3D.new()
	lt.light_color = Color(1.0, 0.85, 0.6)
	lt.light_energy = 1.6
	lt.omni_range = 9.0
	lt.position = Vector3(0, 2.8, 0.6)
	root.add_child(lt)
	# punto de compra frente al mostrador
	var ring_node = Node3D.new()
	root.add_child(ring_node)
	ring_node.position = Vector3(0, 0, 3.6)
	var gmat = g.mat(Color(1.0, 0.5, 0.15), 0.4, 0.0, true)
	var ring = MeshInstance3D.new()
	var rm = CylinderMesh.new()
	rm.top_radius = 1.0
	rm.bottom_radius = 1.0
	rm.height = 0.06
	ring.mesh = rm
	ring.material_override = gmat
	ring.position = Vector3(0, 0.07, 0)
	ring_node.add_child(ring)
	var beam = MeshInstance3D.new()
	var bm = CylinderMesh.new()
	bm.top_radius = 0.35
	bm.bottom_radius = 0.35
	bm.height = 2.6
	beam.mesh = bm
	var bmat = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.5, 0.15, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = bmat
	beam.position = Vector3(0, 1.3, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_node.add_child(beam)
	g.shop_points.append(ring_node)
	g.markers.append([ring_node.global_position, Color(1.0, 0.5, 0.15), "shop"])


static func pad_marks(g, parent: Node, y: float):
	var yel = g.mat(Color(0.95, 0.8, 0.1), 0.6, 0.0, true)
	g.add_box(parent, Vector3(-1.5, y, 0), Vector3(0.8, 0.03, 5.0), yel, false)
	g.add_box(parent, Vector3(1.5, y, 0), Vector3(0.8, 0.03, 5.0), yel, false)
	g.add_box(parent, Vector3(0, y, 0), Vector3(3.8, 0.03, 0.8), yel, false)


static func base(g, c: Vector3):
	g.no_build.append([c, 58.0])
	compound(g, c, 64.0, 52.0, "e")
	var bar = house(g, c + Vector3(-16, 0, -10), -PI / 2.0, 16.0, 10.0, 3.4, Color(0.45, 0.5, 0.42))
	save_point(g, bar.to_global(Vector3(0, 0, 2.0)))
	for off in [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(0, 0, -3)]:
		pass
	var inside = bar.to_global(Vector3(0, 0.8, -1.5))
	g.spawn_pickup("health", inside + Vector3(-2.0, 0, 0))
	g.spawn_pickup("armor", inside + Vector3(2.0, 0, 0))
	g.spawn_pickup("ammo", inside + Vector3(0, 0, 1.0))
	var sh = shed(g, c + Vector3(14, 0, -12), -PI / 2.0, 20.0, 12.0, 4.2, "TALLER BASE")
	g.repair_zones.append([c + Vector3(14, 0, -12), zone_extents(-PI / 2.0, 20.0, 12.0)])
	var pad = c + Vector3(-12, 0, 16)
	g.make_pad(pad)
	g.spawn_heli("player").place_parked(pad + Vector3(0, 0.05, 0), PI)
	# torre de vigilancia
	var tc = c + Vector3(22, 0, 18)
	var tm = g.mat(Color(0.3, 0.28, 0.25), 0.8)
	for lx in [-1.8, 1.8]:
		for lz in [-1.8, 1.8]:
			g.add_box(g, tc + Vector3(lx, 4.0, lz), Vector3(0.3, 8.0, 0.3), tm, true)
	g.add_box(g, tc + Vector3(0, 8.1, 0), Vector3(4.4, 0.3, 4.4), tm, true)
	g.add_box(g, tc + Vector3(0, 9.0, -2.1), Vector3(4.4, 1.2, 0.2), tm, true)
	# cajas y barriles
	for k in 4:
		g.spawn_destructible("crate", c + Vector3(-26 + (k % 2) * 1.1, 0, 14 + int(k / 2) * 1.1))
	g.spawn_destructible("barrel", c + Vector3(-26, 0, 20))
	g.spawn_destructible("barrel", c + Vector3(-24.8, 0, 20.4))
	# autos
	g.spawn_parked_at(c + Vector3(8, 0, 10), PI / 2.0, Color(0.15, 0.2, 0.45))
	g.spawn_parked_at(c + Vector3(8, 0, 16), PI / 2.0, Color(0.1, 0.1, 0.1), true)
	# aliados
	for k in 4:
		g.spawn_faction("ally", c + Vector3(rand_range_f(-8.0, 8.0), 0, rand_range_f(-4.0, 6.0)), true, 14.0)
	g.markers.append([c, Color(0.3, 0.6, 1.0), "base"])
	g.markers.append([c + Vector3(14, 0, -12), Color(1.0, 0.6, 0.1), "garage"])


static func rand_range_f(a: float, b: float) -> float:
	return randf_range(a, b)


static func mansion(g, c: Vector3):
	g.no_build.append([c, 75.0])
	compound(g, c, 90.0, 80.0, "w", 10.0)
	var hc = c + Vector3(12, 0, 0)
	var mh = house(g, hc, PI / 2.0, 30.0, 18.0, 5.5, Color(0.92, 0.9, 0.84), Color(0.28, 0.28, 0.32))
	var wm = g.mat(Color(0.92, 0.9, 0.84), 0.9)
	g.add_box(mh, Vector3(0, 5.6 + 2.0, 0), Vector3(22.0, 4.0, 12.0), wm, true)
	g.add_box(mh, Vector3(0, 9.7, 0), Vector3(22.6, 0.3, 12.6), g.mat(Color(0.3, 0.3, 0.34), 0.8), true)
	pad_marks(g, mh, 9.88)
	var wl = g.mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, true)
	for z in [-4.0, 0.0, 4.0]:
		g.add_box(mh, Vector3(11.05, 7.6, z), Vector3(0.06, 1.6, 1.8), wl, false)
		g.add_box(mh, Vector3(-11.05, 7.6, z), Vector3(0.06, 1.6, 1.8), wl, false)
	save_point(g, mh.to_global(Vector3(0, 0, 4.0)))
	var inside = mh.to_global(Vector3(0, 0.8, -2.0))
	g.spawn_pickup("health", inside + Vector3(-3, 0, 0))
	g.spawn_pickup("armor", inside + Vector3(3, 0, 0))
	g.spawn_pickup("ammo", inside + Vector3(0, 0, 2))
	# alberca
	var pc = c + Vector3(-12, 0, 24)
	g.add_box(g, pc + Vector3(0, 0.05, 0), Vector3(16, 0.1, 10), g.mat(Color(0.85, 0.85, 0.82), 0.9), false)
	g.add_box(g, pc + Vector3(0, 0.12, 0), Vector3(14, 0.02, 8), g.water_mat, false)
	# camino y autos
	g.add_box(g, c + Vector3(-22, 0.03, 0), Vector3(40, 0.05, 6), g.mat(Color(0.2, 0.2, 0.22), 0.9), false)
	g.spawn_parked_at(c + Vector3(-30, 0, -14), 0.0, Color(0.85, 0.65, 0.1), true)
	g.spawn_parked_at(c + Vector3(-34, 0, -14), 0.0, Color(0.05, 0.05, 0.05), true)
	g.spawn_parked_at(c + Vector3(-38, 0, -14), 0.0, Color(0.7, 0.05, 0.05), true)
	# jardín
	for k in 22:
		var ang = float(k) / 22.0 * TAU
		var p = c + Vector3(cos(ang) * 40.0, 0, sin(ang) * 34.0)
		if p.x < c.x - 30.0 and absf(p.z - c.z) < 12.0:
			continue
		g.add_tree(p, randf_range(0.9, 1.4))
	for k in 3:
		g.spawn_faction("ally", c + Vector3(randf_range(-10.0, 10.0), 0, randf_range(-10.0, 10.0)), true, 22.0)
	g.markers.append([c, Color(1.0, 0.85, 0.2), "house"])


static func small_house(g, c: Vector3, yaw: float, col: Color):
	g.no_build.append([c, 20.0])
	var hh = house(g, c, yaw, 10.0, 8.0, 3.0, col)
	save_point(g, hh.to_global(Vector3(0, 0, 2.0)))
	g.spawn_pickup("health", hh.to_global(Vector3(-2.5, 0.8, -1.0)))
	g.spawn_pickup("ammo", hh.to_global(Vector3(2.5, 0.8, -1.0)))
	for k in 4:
		var a = randf() * TAU
		var p = c + Vector3(cos(a) * 12.0, 0, sin(a) * 12.0)
		g.add_tree(p, randf_range(0.8, 1.2))
	g.spawn_parked_at(hh.to_global(Vector3(-4.0, 0, -9.5)), yaw, Color.from_hsv(randf(), 0.5, 0.7))
	g.markers.append([c, Color(0.9, 0.9, 0.9), "house"])


static func cover_lot(g, c: Vector3):
	var rng = g.rng
	var conc = g.mat(Color(0.62, 0.62, 0.6), 0.95)
	var sand = g.mat(Color(0.62, 0.52, 0.34), 1.0)
	for k in rng.randi_range(3, 5):
		var p = c + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
		var b = g.add_box(g, p + Vector3(0, 0.5, 0), Vector3(3.2, 1.0, 0.6), conc, true)
		b.rotation.y = rng.randf() * PI
	for k in rng.randi_range(2, 3):
		var p = c + Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-11, 11))
		var s = g.add_box(g, p + Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 0.8), sand, true)
		s.rotation.y = rng.randf() * PI
	var cols = [Color(0.15, 0.3, 0.6), Color(0.65, 0.15, 0.1), Color(0.85, 0.5, 0.1), Color(0.2, 0.45, 0.25)]
	for k in rng.randi_range(1, 2):
		var p = c + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
		var ct = g.add_box(g, p + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), g.mat(cols[rng.randi() % 4], 0.7, 0.3), true)
		ct.rotation.y = rng.randf() * PI
	g.markers.append([c, Color(0.3, 0.8, 1.0), "cover"])


## Tanque T-62 jugable escondido detrás de las casas, bajo una red de camuflaje y entre pinos.
static func hidden_tank(g, p: Vector3):
	var olive = g.mat(Color(0.2, 0.27, 0.15), 1.0)
	var olive2 = g.mat(Color(0.26, 0.3, 0.17), 1.0)
	var wood = g.mat(Color(0.3, 0.2, 0.12), 0.9)
	var leaf = g.mat(Color(0.08, 0.22, 0.1), 0.95)
	var slab = g.mat(Color(0.32, 0.32, 0.3), 0.95)
	# losa de concreto con colisión: el tanque siempre tiene suelo firme donde aparece
	g.add_box(g, p + Vector3(0, -0.13, 0), Vector3(9.5, 0.3, 11.5), slab, true)
	# red de camuflaje, paredes y postes: todo sólido (la entrada queda abierta hacia la calle, al norte)
	g.add_box(g, p + Vector3(0, 3.7, 0), Vector3(8.6, 0.14, 10.6), olive, true)
	g.add_box(g, p + Vector3(-4.3, 1.85, 0.3), Vector3(0.12, 3.5, 10.0), olive2, true)
	g.add_box(g, p + Vector3(4.3, 1.85, 0.3), Vector3(0.12, 3.5, 10.0), olive2, true)
	g.add_box(g, p + Vector3(0, 1.85, 5.2), Vector3(8.6, 3.5, 0.12), olive2, true)
	for sx in [-4.2, 4.2]:
		for sz in [-4.8, 5.0]:
			g.add_box(g, p + Vector3(sx, 1.85, sz), Vector3(0.24, 3.7, 0.24), wood, true)
	for o in [Vector2(-8, 6), Vector2(-11, 0), Vector2(-8, -6), Vector2(8, 6), Vector2(11, 1), Vector2(8, -6), Vector2(0, 11), Vector2(-5, 10), Vector2(5, 10), Vector2(-13, 7), Vector2(13, 7)]:
		var s = 1.0 + 0.35 * sin(o.x * 3.1 + o.y)
		var base = p + Vector3(o.x, 0, o.y)
		g.add_box(g, base + Vector3(0, 1.1 * s, 0), Vector3(0.7 * s, 2.2 * s, 0.7 * s), wood, true)
		for k in 3:
			var cone = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = (2.3 - 0.6 * k) * s
			cm.height = 2.8 * s
			cm.radial_segments = 7
			cone.mesh = cm
			cone.material_override = leaf
			g.add_child(cone)
			cone.position = base + Vector3(0, (2.3 + k * 1.5) * s, 0)
	g.spawn_player_tank(p, 0.0)


static func suburb(g, c: Vector3):
	## Colonia residencial lejos de la ciudad: calle principal, 10 casas, cochera, árboles y vecinos.
	var rng = g.rng
	g.no_build.append([c, 112.0])
	var street = g.mat(Color(0.16, 0.16, 0.17), 0.9)
	var conc = g.mat(Color(0.62, 0.62, 0.6), 0.95)
	var dark = g.mat(Color(0.2, 0.2, 0.22), 0.9)
	var yel = g.mat(Color(0.9, 0.75, 0.1), 0.7)
	var x_end = c.x + 90.0
	# calle principal y carretera hacia la ciudad
	# (la carretera y la calle principal son una cinta de OuterRoads; aquí solo la glorieta final)
	var cul = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 11.0
	cm.bottom_radius = 11.0
	cm.height = 0.05
	cm.radial_segments = 24
	cul.mesh = cm
	cul.material_override = street
	g.add_child(cul)
	cul.position = Vector3(x_end, 0.025, c.z)
	var x = 312.0
	var zz = -286.0
	while zz > c.z:
		g.no_build.append([Vector3(300.0, 0, zz), 9.0])
		zz -= 20.0
	x = 300.0
	while x < x_end:
		g.no_build.append([Vector3(x, 0, c.z), 9.0])
		x += 24.0
	# arco de entrada
	var post = g.mat(Color(0.35, 0.25, 0.15), 0.8)
	g.add_box(g, Vector3(350.0, 3.6, c.z - 9.5), Vector3(0.6, 7.2, 0.6), post, true)
	g.add_box(g, Vector3(350.0, 3.6, c.z + 9.5), Vector3(0.6, 7.2, 0.6), post, true)
	g.add_box(g, Vector3(350.0, 7.4, c.z), Vector3(0.6, 0.5, 20.2), post, true)
	g.add_box(g, Vector3(350.0, 6.2, c.z), Vector3(0.6, 1.4, 13.0), post, true)
	Signs.board(g, g, Vector3(349.55, 6.2, c.z), -PI / 2.0, "COLONIA LOS PINOS", "Bienvenidos", "wood", 0.9, "house", false, true)
	var palette = [Color(0.85, 0.8, 0.7), Color(0.7, 0.75, 0.8), Color(0.8, 0.65, 0.6), Color(0.65, 0.75, 0.65), Color(0.9, 0.88, 0.8), Color(0.75, 0.7, 0.8)]
	var roofs = [Color(0.45, 0.2, 0.18), Color(0.25, 0.25, 0.3), Color(0.3, 0.35, 0.28), Color(0.4, 0.3, 0.2)]
	var idx = 0
	for side in [-1.0, 1.0]:
		for i in 5:
			var hx = c.x - 60.0 + i * 30.0
			var w = rng.randf_range(9.0, 12.0)
			var d = rng.randf_range(7.0, 9.0)
			var h = rng.randf_range(3.0, 3.5)
			var hz = c.z + side * 20.0
			var yaw = PI if side < 0.0 else 0.0
			var hh = house(g, Vector3(hx, 0, hz), yaw, w, d, h, palette[rng.randi() % palette.size()], roofs[rng.randi() % roofs.size()])
			var front_z = hz - side * d / 2.0
			var street_edge = c.z + side * 8.8
			var mid = (front_z + street_edge) / 2.0
			var wl = absf(front_z - street_edge)
			g.add_box(g, Vector3(hx, 0.025, mid), Vector3(1.6, 0.04, wl), conc, false)
			var dx = hx + w / 2.0 + 2.2
			g.add_box(g, Vector3(dx, 0.025, mid), Vector3(3.4, 0.04, wl), dark, false)
			if rng.randf() < 0.65:
				g.spawn_parked_at(Vector3(dx, 0, mid), yaw, Color.from_hsv(rng.randf(), rng.randf_range(0.0, 0.8), rng.randf_range(0.3, 0.9)))
			for k in 2:
				g.add_tree(Vector3(hx + rng.randf_range(-7.0, 7.0), 0, hz + side * rng.randf_range(6.0, 13.0)), rng.randf_range(0.8, 1.3))
			g.spawn_destructible("bin", Vector3(hx + 2.5, 0, c.z + side * 9.8))
			if idx == 3:
				save_point(g, hh.to_global(Vector3(0, 0, 2.0)))
				g.spawn_pickup("health", hh.to_global(Vector3(-2.5, 0.8, -1.0)))
				g.spawn_pickup("ammo", hh.to_global(Vector3(2.5, 0.8, -1.0)))
			elif idx == 7:
				g.spawn_pickup("armor", hh.to_global(Vector3(0, 0.8, 0.0)))
			idx += 1
	# farolas
	for i in 5:
		for side in [-1.0, 1.0]:
			var p = Vector3(c.x - 45.0 + i * 30.0, 0, c.z + side * 6.2)
			g.pole_xf.append(Transform3D(Basis(), p + Vector3(0, 3.5, 0)))
			g.head_xf.append(Transform3D(Basis(), p + Vector3(0, 7.05, 0)))
			g.lamp_pos.append(p + Vector3(0, 7.05, 0))
	# vecinos
	for k in 8:
		g.spawn_npc(c, false, true, null, "", 55.0)
	g.markers.append([c, Color(0.95, 0.95, 0.6), "house"])
	hidden_tank(g, c + Vector3(45.0, 0, 40.0))
