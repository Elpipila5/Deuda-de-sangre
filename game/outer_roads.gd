extends RefCounted
## Calles externas que salen de la ciudad (recintos de misiones, bases, casas, colonia y armería).
## Cada una es una cinta de asfalto con curvas suaves que parte alineada con la calle exterior de la ciudad,
## con hombro de grava de borde irregular, línea central y líneas de borde pintadas por shader.
## El relieve se aplana alrededor de ellas (ver terrain.gd) para que queden a nivel con la ciudad.

const Shaders = preload("res://shaders.gd")
const RING = 288.0        # borde exterior del asfalto de la ciudad
const ROAD_Y = 0.03

static var _shader: Shader = null


# ---------------------------------------------------------------- trazados
static func _bezier(p0: Vector3, c0: Vector3, c1: Vector3, p3: Vector3, steps: int) -> Array:
	var out := []
	for i in range(steps + 1):
		var t = float(i) / float(steps)
		var u = 1.0 - t
		out.append(p0 * (u * u * u) + c0 * (3.0 * u * u * t) + c1 * (3.0 * u * t * t) + p3 * (t * t * t))
	return out


static func _quad(p0: Vector3, c: Vector3, p2: Vector3, steps: int) -> Array:
	var out := []
	for i in range(steps + 1):
		var t = float(i) / float(steps)
		var u = 1.0 - t
		out.append(p0 * (u * u) + c * (2.0 * u * t) + p2 * (t * t))
	return out


static func _line(a: Vector3, b: Vector3, step := 8.0) -> Array:
	var out := []
	var k = maxi(int(ceil(a.distance_to(b) / step)), 1)
	for i in range(k + 1):
		out.append(a.lerp(b, float(i) / float(k)))
	return out


static func _join(parts: Array) -> Array:
	var out := []
	for p in parts:
		for i in p.size():
			if i == 0 and not out.is_empty():
				continue   # el primer punto de cada tramo repite el último del anterior
			out.append(p[i])
	return out


## Calle de un recinto de misiones: parte de la calle exterior en la línea de la cuadrícula más cercana
## y llega de frente a la entrada del recinto con una curva en S.
static func site_path(site: Dictionary) -> Array:
	var c: Vector3 = site["centro"]
	var giro = float(site["giro"])
	if absf(giro) < 0.1 or is_equal_approx(absf(giro), PI):
		var side = signf(c.z)
		var gx = clampf(roundf((c.x + 280.0) / 80.0) * 80.0 - 280.0, -280.0, 280.0)
		var p0 = Vector3(gx, 0, side * RING)
		var p3 = Vector3(c.x, 0, c.z - side * 33.0)
		var lg = absf(p3.z - p0.z) * 0.45
		return _bezier(p0, p0 + Vector3(0, 0, side * lg), p3 - Vector3(0, 0, side * lg), p3, 44)
	var sd = signf(c.x)
	var gz = clampf(roundf((c.z + 280.0) / 80.0) * 80.0 - 280.0, -280.0, 280.0)
	var q0 = Vector3(sd * RING, 0, gz)
	var q3 = Vector3(c.x - sd * 33.0, 0, c.z)
	var lx = absf(q3.x - q0.x) * 0.45
	return _bezier(q0, q0 + Vector3(sd * lx, 0, 0), q3 - Vector3(sd * lx, 0, 0), q3, 44)


## Todas las calles exteriores: [{"pts": [Vector3], "w": ancho, "lines": marcas}]
static func all_paths(sites: Dictionary) -> Array:
	var out := []
	for id in sites:
		for site in sites[id]:
			out.append({"pts": site_path(site), "w": 12.0, "lines": true})
	# base militar y mansión del este
	out.append({"pts": _line(Vector3(-RING, 0, -80), Vector3(-347, 0, -80)), "w": 10.0, "lines": true})
	out.append({"pts": _line(Vector3(RING, 0, 120), Vector3(359, 0, 120)), "w": 10.0, "lines": true})
	# Casa de Mariana: acceso desde la avenida del este, por delante de la puerta.
	out.append({"pts":_join([_line(Vector3(RING,0,200),Vector3(405,0,200)),_line(Vector3(405,0,200),Vector3(405,0,263))]),"w":6.0,"lines":false})
	# casas sueltas
	out.append({"pts": _line(Vector3(-RING, 0, 210), Vector3(-334, 0, 210)), "w": 6.0, "lines": false})
	out.append({"pts": _line(Vector3(150, 0, -RING), Vector3(150, 0, -346)), "w": 6.0, "lines": false})
	out.append({"pts": _line(Vector3(-70, 0, RING), Vector3(-70, 0, 346)), "w": 6.0, "lines": false})
	# colonia Los Pinos: sale de la esquina noreste, gira al este y termina en la glorieta
	out.append({"pts": _join([_line(Vector3(280, 0, -RING), Vector3(280, 0, -385)), _quad(Vector3(280, 0, -385), Vector3(280, 0, -430), Vector3(325, 0, -430), 14),
		_line(Vector3(325, 0, -430), Vector3(530, 0, -430))]), "w": 12.0, "lines": true})
	# armería: continuación de la avenida x=40 hacia el sur y explanada frente a la tienda
	out.append({"pts": _line(Vector3(40, 0, RING), Vector3(40, 0, 372)), "w": 14.0, "lines": true})
	out.append({"pts": _line(Vector3(48, 0, 350), Vector3(66, 0, 350), 6.0), "w": 30.0, "lines": false})
	return out


## Formas para aplanar el terreno bajo calles y construcciones (formato de Terrain.build).
static func flatten_shapes(paths: Array, sites: Dictionary) -> Array:
	var shapes := []
	for p in paths:
		var pts: Array = p["pts"]
		for i in range(pts.size() - 1):
			shapes.append(["seg", Vector2(pts[i].x, pts[i].z), Vector2(pts[i + 1].x, pts[i + 1].z), float(p["w"]) * 0.5 + 14.0, 36.0])
	for id in sites:
		for site in sites[id]:
			shapes.append(["circle", Vector2(site["centro"].x, site["centro"].z), 62.0, 48.0])
	shapes.append(["circle", Vector2(-380, -80), 58.0, 46.0])     # base
	shapes.append(["circle", Vector2(405, 120), 76.0, 46.0])      # mansión
	shapes.append(["circle", Vector2(440, -430), 112.0, 50.0])    # colonia
	shapes.append(["circle", Vector2(405,270), 24.0, 30.0])       # casa de Mariana
	shapes.append(["circle", Vector2(-340, 210), 30.0, 30.0])     # casas sueltas
	shapes.append(["circle", Vector2(150, -350), 30.0, 30.0])
	shapes.append(["circle", Vector2(-70, 350), 30.0, 30.0])
	shapes.append(["circle", Vector2(57, 350), 34.0, 42.0])       # armería
	return shapes


# ---------------------------------------------------------------- malla
static func build(g, paths: Array) -> void:
	if _shader == null:
		_shader = Shaders.make(Shaders.ROAD)
	var cache := {}
	var idx = 0
	for p in paths:
		var key = "%s_%s" % [p["w"], p["lines"]]
		if not cache.has(key):
			var m = ShaderMaterial.new()
			m.shader = _shader
			m.set_shader_parameter("road_hw", float(p["w"]) * 0.5)
			m.set_shader_parameter("total_hw", float(p["w"]) * 0.5 + 3.0)
			m.set_shader_parameter("lines", 1.0 if p["lines"] else 0.0)
			cache[key] = m
			g.road_mats.append(m)
		_ribbon(g, p, cache[key], idx * 0.0015)
		idx += 1


static func _ribbon(g, p: Dictionary, m: Material, y_off := 0.0) -> void:
	var pts: Array = p["pts"]
	if pts.size() < 2:
		return
	var hw = float(p["w"]) * 0.5 + 3.0
	var L := []
	var R := []
	var vs := []
	var cum = 0.0
	for i in pts.size():
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == pts.size() - 1:
			t = pts[i] - pts[i - 1]
		else:
			t = pts[i + 1] - pts[i - 1]
		t.y = 0.0
		t = t.normalized()
		var nrm = Vector3(-t.z, 0.0, t.x)
		var c = Vector3(pts[i].x, ROAD_Y + y_off, pts[i].z)
		L.append(c + nrm * hw)
		R.append(c - nrm * hw)
		if i > 0:
			cum += pts[i].distance_to(pts[i - 1])
		vs.append(cum)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in range(pts.size() - 1):
		var a = L[i]
		var b = R[i]
		var c2 = L[i + 1]
		var d = R[i + 1]
		var ua = Vector2(0, vs[i])
		var ub = Vector2(1, vs[i])
		var uc = Vector2(0, vs[i + 1])
		var ud = Vector2(1, vs[i + 1])
		for tri in [[a, b, c2, ua, ub, uc], [b, d, c2, ub, ud, uc]]:
			var x0: Vector3 = tri[0]
			var x1: Vector3 = tri[1]
			var x2: Vector3 = tri[2]
			var u0: Vector2 = tri[3]
			var u1: Vector2 = tri[4]
			var u2: Vector2 = tri[5]
			if (x2 - x0).cross(x1 - x0).y < 0.0:
				var tx = x1
				x1 = x2
				x2 = tx
				var tu = u1
				u1 = u2
				u2 = tu
			verts.append(x0)
			verts.append(x1)
			verts.append(x2)
			uvs.append(u0)
			uvs.append(u1)
			uvs.append(u2)
			for k in 3:
				norms.append(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	# el bosque respeta la calle
	var r = float(p["w"]) * 0.5 + 6.0
	var last = Vector3(1.0e9, 0, 1.0e9)
	for q in pts:
		if q.distance_to(last) >= 9.0:
			g.no_build.append([q, r])
			last = q
