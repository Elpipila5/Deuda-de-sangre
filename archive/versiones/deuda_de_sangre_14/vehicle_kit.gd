extends RefCounted
## Construye mallas fusionadas (una superficie por material) a partir de las piezas de vehicle_specs.gd.
## Autos, helicópteros, lanzacohetes y manos comparten mallas y materiales: muy pocos nodos y draw calls.

const Specs = preload("res://vehicle_specs.gd")

static var _meshes := {}
static var _mats := {}


# ------------------------------------------------------------------ materiales compartidos
static func _m(c: Color, rough := 0.6, metal := 0.0, emit := 0.0, unshaded := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func mat(key: String) -> StandardMaterial3D:
	if _mats.is_empty():
		_mats = {
			"glass": _m(Color(0.06, 0.10, 0.15), 0.05, 0.8),
			"chrome": _m(Color(0.78, 0.80, 0.85), 0.15, 1.0),
			"trim": _m(Color(0.05, 0.05, 0.055), 0.55, 0.3),
			"under": _m(Color(0.03, 0.03, 0.035), 0.85),
			"dark": _m(Color(0.04, 0.04, 0.045), 0.7, 0.2),
			"int": _m(Color(0.07, 0.07, 0.08), 0.8),
			"int2": _m(Color(0.20, 0.20, 0.22), 0.6, 0.2),
			"seat": _m(Color(0.25, 0.20, 0.17), 0.9),
			"tire": _m(Color(0.04, 0.04, 0.045), 0.95),
			"tire2": _m(Color(0.10, 0.10, 0.11), 0.9),
			"rim": _m(Color(0.72, 0.74, 0.80), 0.25, 0.9),
			"hl": _m(Color(1.0, 0.95, 0.7), 0.3, 0.0, 2.2),
			"tl": _m(Color(1.0, 0.08, 0.08), 0.3, 0.0, 2.2),
			"tl2": _m(Color(0.8, 0.05, 0.05), 0.3, 0.0, 1.4),
			"amber": _m(Color(1.0, 0.6, 0.1), 0.3, 0.0, 1.4),
			"plate": _m(Color(0.9, 0.9, 0.85), 0.5),
			"caliper": _m(Color(0.8, 0.12, 0.1), 0.4, 0.3),
			"blade": _m(Color(0.06, 0.06, 0.07), 0.6, 0.3),
			"yellow": _m(Color(0.9, 0.75, 0.1), 0.5, 0.1),
			"light_r": _m(Color(1.0, 0.1, 0.1), 0.3, 0.0, 2.5),
			"light_g": _m(Color(0.1, 1.0, 0.2), 0.3, 0.0, 2.5),
			"light_b": _m(Color(0.2, 0.4, 1.0), 0.3, 0.0, 3.0),
			"lens": _m(Color(0.3, 0.75, 1.0), 0.05, 0.3, 0.8),
			"white": _m(Color(0.9, 0.9, 0.92), 0.5, 0.0, 0.5),
			"olive": _m(Color(0.27, 0.32, 0.20), 0.55, 0.4),
			"metal": _m(Color(0.17, 0.18, 0.20), 0.35, 0.85),
			"metal_light": _m(Color(0.52, 0.55, 0.60), 0.28, 0.9),
			"metal_dark": _m(Color(0.05, 0.055, 0.06), 0.45, 0.7),
			"red": _m(Color(0.8, 0.1, 0.1), 0.5, 0.2),
			"glove": _m(Color(0.09, 0.09, 0.10), 0.85),
			"pad": _m(Color(0.17, 0.17, 0.19), 0.6, 0.1),
			"skin": _m(Color(0.86, 0.67, 0.52), 0.85),
			"sleeve": _m(Color(0.13, 0.15, 0.20), 0.9),
			"sleeve2": _m(Color(0.10, 0.115, 0.16), 0.92),
			"flame": _m(Color(1.0, 0.55, 0.1), 0.5, 0.0, 4.0, true),
		}
	return _mats[key]


# ------------------------------------------------------------------ API
## Malla fusionada de un diseño: {"mesh": ArrayMesh, "mats": [claves de material por superficie]}
static func mesh_for(name: String) -> Dictionary:
	if not _meshes.has(name):
		_meshes[name] = build(Specs.SPECS[name])
	return _meshes[name]


## Crea un MeshInstance3D con el diseño. overrides: {clave de material: Material} (p. ej. la pintura "body").
static func instance(name: String, overrides := {}, shadows := true) -> MeshInstance3D:
	var d = mesh_for(name)
	var mi = MeshInstance3D.new()
	mi.mesh = d["mesh"]
	var names: Array = d["mats"]
	for i in names.size():
		var k: String = names[i]
		if overrides.has(k):
			mi.set_surface_override_material(i, overrides[k])
		else:
			mi.set_surface_override_material(i, mat(k))
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ construcción
static func build(spec: Array) -> Dictionary:
	var groups := {}
	var order := []
	for p in spec:
		var m: String = p[1]
		if not groups.has(m):
			groups[m] = {"v": [], "n": []}
			order.append(m)
		var g = groups[m]
		match p[0]:
			"box":
				_box(g, p)
			"beam":
				_beam(g, p)
			"loft":
				_loft(g, p[2])
			"cyl":
				_cyl(g, p)
			"ell":
				_ell(g, p)
	var mesh := ArrayMesh.new()
	var names := []
	for m in order:
		var g = groups[m]
		if g["v"].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(g["v"])
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(g["n"])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		names.append(m)
	return {"mesh": mesh, "mats": names}


## Triángulo orientado hacia afuera respecto a "center" (sentido horario = cara frontal en Godot).
static func _tri(g: Dictionary, a: Vector3, b: Vector3, c: Vector3, center, na = null, nb = null, nc = null) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if center != null and n.dot((a + b + c) / 3.0 - center) < 0.0:
		var t = b
		b = c
		c = t
		n = -n
		var tn = nb
		nb = nc
		nc = tn
	if na == null:
		na = n
		nb = n
		nc = n
	g["v"].append(a)
	g["v"].append(b)
	g["v"].append(c)
	g["n"].append(na)
	g["n"].append(nb)
	g["n"].append(nc)


static func _quad(g: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, center) -> void:
	_tri(g, a, b, c, center)
	_tri(g, a, c, d, center)


const _FACES = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]


static func _hexa(g: Dictionary, P: Array, c: Vector3) -> void:
	for f in _FACES:
		_quad(g, P[f[0]], P[f[1]], P[f[2]], P[f[3]], c)


static func _box(g: Dictionary, p: Array) -> void:
	var c = Vector3(p[2], p[3], p[4])
	var h = Vector3(p[5], p[6], p[7]) * 0.5
	var bs = Basis.from_euler(Vector3(deg_to_rad(p[8]), deg_to_rad(p[9]), deg_to_rad(p[10])))
	var P := []
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			for d in [-1.0, 1.0]:
				P.append(c + bs * Vector3(h.x * a, h.y * b, h.z * d))
	_hexa(g, P, c)


static func _beam(g: Dictionary, p: Array) -> void:
	var p0 = Vector3(p[2], p[3], p[4])
	var p1 = Vector3(p[5], p[6], p[7])
	var d = p1 - p0
	var ln = d.length()
	if ln < 1e-5:
		return
	var zax = d / ln
	var xax = Vector3.UP.cross(zax)
	if xax.length() < 1e-4:
		xax = Vector3.RIGHT
	xax = xax.normalized()
	var yax = zax.cross(xax)
	var c = (p0 + p1) * 0.5
	var P := []
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			for e in [-1.0, 1.0]:
				P.append(c + xax * (p[8] * 0.5) * a + yax * (p[9] * 0.5) * b + zax * (ln * 0.5) * e)
	_hexa(g, P, c)


static func _loft(g: Dictionary, st: Array) -> void:
	for i in range(st.size() - 1):
		var A = _corners(st[i])
		var B = _corners(st[i + 1])
		var c := Vector3.ZERO
		for q in 4:
			c += A[q] + B[q]
		c /= 8.0
		for q in 4:
			var q2 = (q + 1) % 4
			_quad(g, A[q], A[q2], B[q2], B[q], c)
		if i == 0:
			_quad(g, A[0], A[1], A[2], A[3], c)
		if i == st.size() - 2:
			_quad(g, B[0], B[1], B[2], B[3], c)


static func _corners(s: Array) -> Array:
	return [Vector3(-s[3], s[1], s[0]), Vector3(s[3], s[1], s[0]), Vector3(s[4], s[2], s[0]), Vector3(-s[4], s[2], s[0])]


static func _cp(ax: String, u: float, y: float, v: float) -> Vector3:
	if ax == "y":
		return Vector3(u, y, v)
	if ax == "x":
		return Vector3(y, u, v)
	return Vector3(u, v, y)


static func _cyl(g: Dictionary, p: Array) -> void:
	var c = Vector3(p[2], p[3], p[4])
	var r1: float = p[5]
	var r2: float = p[6]
	var ln: float = p[7]
	var ax: String = p[8]
	var sg: int = p[9]
	for i in sg:
		var a0 = TAU * i / sg
		var a1 = TAU * (i + 1) / sg
		var p00 = c + _cp(ax, cos(a0) * r1, -ln * 0.5, sin(a0) * r1)
		var p01 = c + _cp(ax, cos(a1) * r1, -ln * 0.5, sin(a1) * r1)
		var p10 = c + _cp(ax, cos(a0) * r2, ln * 0.5, sin(a0) * r2)
		var p11 = c + _cp(ax, cos(a1) * r2, ln * 0.5, sin(a1) * r2)
		var n0 = _cp(ax, cos(a0), 0.0, sin(a0))
		var n1 = _cp(ax, cos(a1), 0.0, sin(a1))
		_tri(g, p00, p01, p11, c, n0, n1, n1)
		_tri(g, p00, p11, p10, c, n0, n1, n0)
		if r1 > 1e-6:
			_tri(g, c + _cp(ax, 0.0, -ln * 0.5, 0.0), p00, p01, c)
		if r2 > 1e-6:
			_tri(g, c + _cp(ax, 0.0, ln * 0.5, 0.0), p10, p11, c)


static func _ell(g: Dictionary, p: Array) -> void:
	var c = Vector3(p[2], p[3], p[4])
	var r = Vector3(p[5], p[6], p[7])
	var sg: int = p[8]
	var rg: int = p[9]
	for i in rg:
		for j in sg:
			var t0 = PI * i / rg
			var t1 = PI * (i + 1) / rg
			var f0 = TAU * j / sg
			var f1 = TAU * (j + 1) / sg
			var a = _ep(c, r, t0, f0)
			var b = _ep(c, r, t0, f1)
			var cc = _ep(c, r, t1, f1)
			var d = _ep(c, r, t1, f0)
			if i > 0:
				_tri(g, a[0], b[0], cc[0], c, a[1], b[1], cc[1])
			if i < rg - 1:
				_tri(g, a[0], cc[0], d[0], c, a[1], cc[1], d[1])


static func _ep(c: Vector3, r: Vector3, th: float, ph: float) -> Array:
	var u = Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th))
	var n = Vector3(u.x / r.x, u.y / r.y, u.z / r.z).normalized()
	return [c + Vector3(u.x * r.x, u.y * r.y, u.z * r.z), n]
