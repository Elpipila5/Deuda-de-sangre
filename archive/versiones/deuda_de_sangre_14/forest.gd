extends RefCounted
## Bosques y rocas con los modelos de tree_pack (res://models/trees) y EEE Low Poly Rock Pack (res://models/rocks).
## - main.gd llama a Forest.reset() al empezar, Forest.add_tree()/add_rock() desde add_tree()/add_rock(),
##   Forest.scatter() para rellenar con bosques las zonas vacías y Forest.flush() para crear los MultiMesh.
## - Todo se agrupa en bloques de 150 m (un MultiMesh por bloque y tipo) para que la GPU descarte lo que no se ve.

const Settings = preload("res://settings.gd")

const TREE_DIR = "res://models/trees/"
const ROCK_DIR = "res://models/rocks/"
const CH = 150.0   # tamaño del bloque de culling

# nombre, escala mín, escala máx, peso (bosque), urbano (copa angosta, apta para calles y jardines)
const TREES = [
	["tree-branched", 0.9, 1.4, 1.0, false],
	["tree-columnar", 1.0, 1.6, 1.0, true],
	["tree-conical", 1.0, 1.5, 1.6, true],
	["tree-open", 0.9, 1.3, 1.0, true],
	["tree-oval", 0.9, 1.4, 1.0, true],
	["tree-pyramidal", 1.0, 1.5, 1.4, true],
	["tree-round", 0.9, 1.4, 1.2, true],
	["tree-spreading", 0.7, 1.1, 0.8, false],
	["tree-vase", 0.9, 1.3, 0.8, false],
]
const CONIFER = ["tree-conical", "tree-columnar", "tree-pyramidal"]

# archivo, escala mín, escala máx, grupo (0 pequeña, 1 mediana, 2 grande, 3 formación/risco)
const ROCKS = [
	["Low_Poly_Rock_Small_001", 1.6, 3.0, 0], ["Low_Poly_Rock_Small_002", 1.6, 3.0, 0],
	["Low_Poly_Rock_Small_003", 1.4, 2.6, 0], ["Low_Poly_Rock_Small_004", 1.6, 3.0, 0],
	["Low_Poly_Rock_001", 1.0, 2.2, 1], ["Low_Poly_Rock_002", 1.0, 2.2, 1], ["Low_Poly_Rock_003", 1.0, 2.0, 1],
	["Low_Poly_Rock_004", 1.0, 1.8, 1], ["Low_Poly_Rock_005", 1.0, 1.8, 1], ["Low_Poly_Rock_006", 1.0, 1.7, 1],
	["Low_Poly_Cuboid_Rock_002", 1.0, 1.8, 1], ["Low_Poly_Cuboid_Rock_003", 1.0, 1.7, 1],
	["Low_Poly_Cuboid_Rock_004", 1.0, 1.6, 1], ["Low_Poly_Cuboid_Rock_005", 0.9, 1.5, 1],
	["Low_Poly_Cuboid_Rock_006", 1.0, 1.6, 1], ["Low_Poly_Cuboid_Rock_007", 1.0, 1.8, 1],
	["Low_Poly_Cuboid_Rock_008", 0.9, 1.5, 1], ["Low_Poly_Cuboid_Rock_009", 0.9, 1.5, 1],
	["Low_Poly_Rock_Big_001", 0.9, 1.6, 2], ["Low_Poly_Rock_Big_002", 1.0, 1.8, 2], ["Low_Poly_Rock_Big_003", 0.9, 1.5, 2],
	["Low_Poly_Rock_Big_004", 0.8, 1.4, 2], ["Low_Poly_Rock_Big_005", 0.7, 1.2, 2], ["Low_Poly_Rock_Boulder", 1.0, 1.8, 2],
	["Low_Poly_Cuboid_Rock_012", 0.9, 1.4, 2],
	["Low_Poly_Cuboid_Rock_010", 0.45, 0.8, 3], ["Low_Poly_Cuboid_Rock_011", 0.3, 0.5, 3],
]

# calles de las afueras (ax, az, bx, bz, semiancho): ahí no se plantan árboles
const ROADS = [
	[-352.0, -80.0, -286.0, -80.0, 8.0],
	[285.0, 120.0, 359.0, 120.0, 8.0],
	[-338.0, 210.0, -286.0, 210.0, 8.0],
	[150.0, -346.0, 150.0, -288.0, 8.0],
	[-70.0, 288.0, -70.0, 346.0, 8.0],
	[300.0, -286.0, 300.0, -430.0, 10.0],
	[300.0, -430.0, 530.0, -430.0, 10.0],
]

static var tree_items = []   # [tipo, Transform3D, Color, colisión, radio]
static var rock_items = []   # [tipo, Transform3D, Color, colisión, escala Vector3]
static var _loaded = false
static var _ok = false
static var _tree_meshes = []
static var _rock_meshes = []
static var _rock_pts = []
static var _shapes = {}


static func reset() -> void:
	tree_items = []
	rock_items = []
	_shapes = {}


## Carga los modelos una sola vez. Devuelve false si falta alguno (entonces main.gd usa los árboles procedurales).
static func models_ok() -> bool:
	if _loaded:
		return _ok
	_loaded = true
	_ok = true
	_tree_meshes = []
	_rock_meshes = []
	_rock_pts = []
	for t in TREES:
		var m = load(TREE_DIR + t[0] + ".obj")
		if not (m is Mesh):
			push_warning("Forest: no se pudo cargar " + t[0])
			_ok = false
			return false
		_tree_meshes.append(m)
	for r in ROCKS:
		var m2 = load(ROCK_DIR + r[0] + ".obj")
		if not (m2 is Mesh):
			push_warning("Forest: no se pudo cargar " + r[0])
			_ok = false
			return false
		_rock_meshes.append(m2)
		var arr = m2.surface_get_arrays(0)
		_rock_pts.append(arr[Mesh.ARRAY_VERTEX])
	return true


# ---------------------------------------------------------------- altas de objetos
static func add_tree(g, pos: Vector3, s := 1.0, urban := true, collide := true, conifer_bias := 0.0) -> void:
	var rng: RandomNumberGenerator = g.rng
	var idx = _pick_tree(rng, urban, conifer_bias)
	var t = TREES[idx]
	var sc = s * rng.randf_range(t[1], t[2])
	var tilt = Basis(Vector3.RIGHT, rng.randf_range(-0.035, 0.035)) * Basis(Vector3.BACK, rng.randf_range(-0.035, 0.035))
	var b = (Basis(Vector3.UP, rng.randf() * TAU) * tilt).scaled(Vector3(sc, sc, sc))
	var leaf = Color(0.12 + rng.randf() * 0.14, 0.36 + rng.randf() * 0.22, 0.09 + rng.randf() * 0.1)
	if CONIFER.has(t[0]):
		leaf = Color(leaf.r * 0.7, leaf.g * 0.82, leaf.b * 0.9)
	var ty = g.terrain.h(pos.x, pos.z) if g.terrain != null else 0.0
	tree_items.append([idx, Transform3D(b, Vector3(pos.x, ty, pos.z)), leaf, collide, 0.33 * sc])


static func add_rock(g, pos: Vector3, s := 1.0, group := -1, collide := true) -> void:
	var rng: RandomNumberGenerator = g.rng
	if group < 0:
		if s < 1.0:
			group = 0 if rng.randf() < 0.6 else 1
		elif s < 2.0:
			group = 1
		else:
			group = 2
	var idx = _pick_rock(rng, group)
	var r = ROCKS[idx]
	var sc = rng.randf_range(r[1], r[2])
	var sv = Vector3(sc * rng.randf_range(0.9, 1.15), sc * rng.randf_range(0.85, 1.15), sc * rng.randf_range(0.9, 1.15))
	var yaw = rng.randf() * TAU
	var b = Basis(Vector3.UP, yaw).scaled(sv)
	var gr = rng.randf_range(0.42, 0.62)
	var col = Color(gr, gr * rng.randf_range(0.95, 1.0), gr * rng.randf_range(0.86, 0.96))
	if rng.randf() < 0.18:
		col = Color(gr * 0.8, gr * 0.98, gr * 0.78)   # algo de musgo
	var height = (_aabb_h(idx)) * sv.y
	var ry = g.terrain.h(pos.x, pos.z) if g.terrain != null else 0.0
	rock_items.append([idx, Transform3D(b, Vector3(pos.x, ry, pos.z)), col, collide and height > 0.7, sv, yaw])


static func _aabb_h(idx: int) -> float:
	return _rock_meshes[idx].get_aabb().end.y


static func _pick_tree(rng: RandomNumberGenerator, urban: bool, conifer_bias: float) -> int:
	var total = 0.0
	var w = []
	for t in TREES:
		var v = t[3] if (t[4] or not urban) else 0.0
		if conifer_bias > 0.0 and CONIFER.has(t[0]):
			v *= 1.0 + conifer_bias
		w.append(v)
		total += v
	var r = rng.randf() * total
	for i in w.size():
		r -= w[i]
		if r <= 0.0:
			return i
	return 0


static func _pick_rock(rng: RandomNumberGenerator, group: int) -> int:
	var opts = []
	for i in ROCKS.size():
		if ROCKS[i][3] == group:
			opts.append(i)
	return opts[rng.randi() % opts.size()]


# ---------------------------------------------------------------- reglas de dónde se puede plantar
static func _seg_dist(p: Vector3, a: Vector2, b: Vector2) -> float:
	var pp = Vector2(p.x, p.z)
	var ab = b - a
	var t = clampf((pp - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return pp.distance_to(a + ab * t)


static func is_free(g, p: Vector3, margin := 6.0) -> bool:
	if absf(p.x) < g.HALF + 26.0 and absf(p.z) < g.HALF + 26.0:
		return false
	for z in g.no_build:
		if p.distance_to(z[0]) < z[1] + margin:
			return false
	for r in ROADS:
		if _seg_dist(p, Vector2(r[0], r[1]), Vector2(r[2], r[3])) < r[4] + margin:
			return false
	return true


## Rellena con bosques las zonas vacías (fuera de la ciudad, casas y carreteras) + riscos de rocas.
static func scatter(g) -> void:
	if not models_ok():
		return
	var rng: RandomNumberGenerator = g.rng
	var noise = FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0042
	noise.fractal_octaves = 3
	var cone_noise = FastNoiseLite.new()
	cone_noise.seed = rng.randi()
	cone_noise.frequency = 0.006
	var inner = g.WALL - 8.0
	var outer = g.WALL + 140.0   # franja visual detrás del muro invisible (sin colisión)
	var cell = 11.0
	var x = -outer
	while x < outer:
		var z = -outer
		while z < outer:
			var p = Vector3(x + rng.randf() * cell, 0.0, z + rng.randf() * cell)
			z += cell
			var n = noise.get_noise_2d(p.x, p.z)
			if n < -0.02:
				continue
			var dens = smoothstep(-0.02, 0.28, n)
			if rng.randf() > 0.22 + 0.78 * dens:
				continue
			if not is_free(g, p):
				continue
			var inside = absf(p.x) < inner and absf(p.z) < inner
			var bias = maxf(0.0, cone_noise.get_noise_2d(p.x, p.z)) * 2.0   # zonas de pinar
			add_tree(g, p, 0.85 + 0.35 * dens, false, inside, bias)
			if rng.randf() < 0.035:
				add_rock(g, p + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)), 1.2, -1, inside)
		x += cell
	# riscos: una roca grande con otras alrededor
	var made = 0
	var tries = 0
	while made < 30 and tries < 400:
		tries += 1
		var c = Vector3(rng.randf_range(-inner + 25.0, inner - 25.0), 0, rng.randf_range(-inner + 25.0, inner - 25.0))
		if not is_free(g, c, 14.0):
			continue
		made += 1
		var big = 3 if rng.randf() < 0.18 else 2
		add_rock(g, c, 2.5, big)
		for k in rng.randi_range(4, 10):
			var a = rng.randf() * TAU
			var d = rng.randf_range(3.0, 11.0)
			var q = c + Vector3(cos(a) * d, 0, sin(a) * d)
			if is_free(g, q, 4.0):
				add_rock(g, q, rng.randf_range(0.5, 1.9))
	# rocas sueltas por el campo abierto
	for k in 70:
		var q2 = Vector3(rng.randf_range(-inner, inner), 0, rng.randf_range(-inner, inner))
		if is_free(g, q2, 8.0):
			add_rock(g, q2, rng.randf_range(0.5, 1.8))


# ---------------------------------------------------------------- construcción de MultiMesh y colisiones
static func _cyl(r: float) -> CylinderShape3D:
	var key = int(round(r * 20.0))
	if _shapes.has(key):
		return _shapes[key]
	var sh = CylinderShape3D.new()
	sh.radius = maxf(0.2, float(key) / 20.0)
	sh.height = 4.0
	_shapes[key] = sh
	return sh


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CH)), int(floor(p.z / CH)))


static func flush(g) -> void:
	if not models_ok():
		return
	# materiales: hojas con el shader de follaje del juego (balanceo, nieve, lluvia); corteza y rocas estándar
	for i in _tree_meshes.size():
		var mesh: Mesh = _tree_meshes[i]
		# la copa es la superficie con la altura media mayor; el resto es tronco/ramas
		var leaf_s = -1
		var best = -1.0e9
		for s in mesh.get_surface_count():
			var vs = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var sum = 0.0
			for v in vs:
				sum += v.y
			var mean = sum / maxf(float(vs.size()), 1.0)
			if mean > best:
				best = mean
				leaf_s = s
		for s in mesh.get_surface_count():
			if s == leaf_s:
				mesh.surface_set_material(s, g.foliage_mat)
			else:
				var mt = mesh.surface_get_material(s)
				var nm = String(mt.resource_name).to_lower() if mt != null else ""
				mesh.surface_set_material(s, g.mat(Color(0.24, 0.16, 0.10) if nm.find("dark") >= 0 else Color(0.40, 0.29, 0.19), 1.0))
	var rock_mat = g._vcol_mat(1.0)
	for m in _rock_meshes:
		for s in m.get_surface_count():
			m.surface_set_material(s, rock_mat)
	var dist = minf(float(Settings.data["draw_dist"]), 850.0)
	# ---- árboles
	var groups = {}
	var tbodies = {}
	for it in tree_items:
		var p: Vector3 = it[1].origin
		var c = _cell(p)
		var key = Vector3i(c.x, it[0], c.y)
		if not groups.has(key):
			groups[key] = [[], []]
		groups[key][0].append(it[1])
		groups[key][1].append(it[2])
		if it[3]:
			if not tbodies.has(c):
				var sb = StaticBody3D.new()
				g.add_child(sb)
				tbodies[c] = sb
			var cs = CollisionShape3D.new()
			cs.shape = _cyl(it[4])
			cs.position = Vector3(p.x, p.y + 2.0, p.z)
			tbodies[c].add_child(cs)
	for key in groups:
		var mmi = g._mm(_tree_meshes[key.y], null, groups[key][0], groups[key][1])
		mmi.visibility_range_end = dist
		mmi.visibility_range_end_margin = 30.0
	# ---- rocas
	var rgroups = {}
	var rbodies = {}
	for it in rock_items:
		var p2: Vector3 = it[1].origin
		var c2 = _cell(p2)
		var key2 = Vector3i(c2.x, it[0], c2.y)
		if not rgroups.has(key2):
			rgroups[key2] = [[], []]
		rgroups[key2][0].append(it[1])
		rgroups[key2][1].append(it[2])
		if it[3]:
			if not rbodies.has(c2):
				var sb2 = StaticBody3D.new()
				g.add_child(sb2)
				rbodies[c2] = sb2
			var sv: Vector3 = it[4]
			var pts = PackedVector3Array()
			for v in _rock_pts[it[0]]:
				pts.append(Vector3(v.x * sv.x, v.y * sv.y, v.z * sv.z))
			var cv = ConvexPolygonShape3D.new()
			cv.points = pts
			var cs2 = CollisionShape3D.new()
			cs2.shape = cv
			cs2.transform = Transform3D(Basis(Vector3.UP, it[5]), p2)
			rbodies[c2].add_child(cs2)
	for key2 in rgroups:
		var mmi2 = g._mm(_rock_meshes[key2.y], null, rgroups[key2][0], rgroups[key2][1])
		mmi2.visibility_range_end = minf(dist, 650.0)
		mmi2.visibility_range_end_margin = 30.0
	tree_items = []
	rock_items = []
