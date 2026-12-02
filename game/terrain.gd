extends RefCounted
## Terreno exterior: colinas suaves y valles SOLO fuera de la ciudad, montañas con crestas más allá del muro,
## y zonas aplanadas bajo caminos, recintos y construcciones. La ciudad queda exactamente a nivel 0.
## La malla visual cubre +-EXTENT; la colisión (mapa de alturas) llega un poco más allá del muro.

const Shaders = preload("res://shaders.gd")

const EXTENT = 1000.0      # mitad del lado de la malla visual
const CELL = 8.0           # tamaño de celda
const CITY_FLAT = 300.0    # el relieve empieza pasado el borde de la ciudad (el asfalto llega a 288)
const COLL_HALF = 608.0    # mitad del lado de la colisión (el muro está en 570)
const CHUNK = 32           # celdas por lado de cada trozo de malla

var n := 0                 # vértices por lado
var heights := PackedFloat32Array()
var wall := 570.0
var _na: FastNoiseLite
var _nb: FastNoiseLite
var _nr: FastNoiseLite
var _nm: FastNoiseLite


func _init(seed_value := 7, wall_pos := 570.0):
	wall = wall_pos
	_na = FastNoiseLite.new()
	_na.seed = seed_value
	_na.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_na.frequency = 0.0045
	_na.fractal_octaves = 3
	_nb = FastNoiseLite.new()
	_nb.seed = seed_value + 11
	_nb.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_nb.frequency = 0.0016
	_nb.fractal_octaves = 2
	_nr = FastNoiseLite.new()
	_nr.seed = seed_value + 23
	_nr.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_nr.frequency = 0.0030
	_nr.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_nr.fractal_octaves = 5
	_nm = FastNoiseLite.new()
	_nm.seed = seed_value + 37
	_nm.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_nm.frequency = 0.0021
	_nm.fractal_octaves = 3


## Altura sin aplanados en (x, z).
func _raw(x: float, z: float) -> float:
	var cheb = maxf(absf(x), absf(z))
	var city_m = smoothstep(CITY_FLAT, CITY_FLAT + 110.0, cheb)
	var hills = (_na.get_noise_2d(x, z) * 0.65 + _nb.get_noise_2d(x, z) * 0.35) * 22.0
	var m = smoothstep(wall + 5.0, wall + 330.0, cheb)
	var r = clampf(_nr.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
	var mount = (pow(r, 1.6) * 215.0 + (_nm.get_noise_2d(x, z) * 0.5 + 0.5) * 55.0) * m
	return hills * city_m * (1.0 - m * 0.7) + mount


## shapes: ["seg", Vector2 a, Vector2 b, mitad de ancho plano, caída] o ["circle", Vector2 c, radio plano, caída]
func build(shapes: Array) -> void:
	n = int(EXTENT * 2.0 / CELL) + 1
	var mask := PackedFloat32Array()
	mask.resize(n * n)
	mask.fill(1.0)
	for s in shapes:
		if s[0] == "seg":
			_flatten_seg(mask, s[1], s[2], s[3], s[4])
		else:
			_flatten_circle(mask, s[1], s[2], s[3])
	heights.resize(n * n)
	for j in n:
		for i in n:
			var x = i * CELL - EXTENT
			var z = j * CELL - EXTENT
			heights[j * n + i] = _raw(x, z) * mask[j * n + i]


func _cell_range(lo: float, hi: float) -> Vector2i:
	return Vector2i(clampi(int(floor((lo + EXTENT) / CELL)), 0, n - 1), clampi(int(ceil((hi + EXTENT) / CELL)), 0, n - 1))


func _apply(mask: PackedFloat32Array, i: int, j: int, d: float, flat: float, fall: float) -> void:
	var k = smoothstep(flat, flat + fall, d)
	var idx = j * n + i
	if k < mask[idx]:
		mask[idx] = k


func _flatten_circle(mask: PackedFloat32Array, c: Vector2, flat: float, fall: float) -> void:
	var r = flat + fall
	var rx = _cell_range(c.x - r, c.x + r)
	var rz = _cell_range(c.y - r, c.y + r)
	for j in range(rz.x, rz.y + 1):
		for i in range(rx.x, rx.y + 1):
			var d = Vector2(i * CELL - EXTENT, j * CELL - EXTENT).distance_to(c)
			_apply(mask, i, j, d, flat, fall)


func _flatten_seg(mask: PackedFloat32Array, a: Vector2, b: Vector2, flat: float, fall: float) -> void:
	var r = flat + fall
	var rx = _cell_range(minf(a.x, b.x) - r, maxf(a.x, b.x) + r)
	var rz = _cell_range(minf(a.y, b.y) - r, maxf(a.y, b.y) + r)
	var ab = b - a
	var l2 = maxf(ab.length_squared(), 0.0001)
	for j in range(rz.x, rz.y + 1):
		for i in range(rx.x, rx.y + 1):
			var p = Vector2(i * CELL - EXTENT, j * CELL - EXTENT)
			var t = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			_apply(mask, i, j, p.distance_to(a + ab * t), flat, fall)


## Altura del terreno en (x, z) por interpolación bilinear de la malla (coincide con lo que se ve).
func h(x: float, z: float) -> float:
	var fx = clampf((x + EXTENT) / CELL, 0.0, float(n - 1) - 0.001)
	var fz = clampf((z + EXTENT) / CELL, 0.0, float(n - 1) - 0.001)
	var i = int(fx)
	var j = int(fz)
	var tx = fx - i
	var tz = fz - j
	var h00 = heights[j * n + i]
	var h10 = heights[j * n + i + 1]
	var h01 = heights[(j + 1) * n + i]
	var h11 = heights[(j + 1) * n + i + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _hv(i: int, j: int) -> float:
	return heights[clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)]


func _normal(i: int, j: int) -> Vector3:
	return Vector3(_hv(i - 1, j) - _hv(i + 1, j), 2.0 * CELL, _hv(i, j - 1) - _hv(i, j + 1)).normalized()


## Malla visual en trozos (para que se descarten los que no se ven). Devuelve un Node3D con los trozos.
func make_visual(mat: Material) -> Node3D:
	var root = Node3D.new()
	root.name = "Terreno"
	var cells = n - 1
	var ci = 0
	while ci < cells:
		var cj = 0
		while cj < cells:
			var mi = _chunk(ci, cj, mini(ci + CHUNK, cells), mini(cj + CHUNK, cells), mat)
			root.add_child(mi)
			cj += CHUNK
		ci += CHUNK
	return root


func _chunk(i0: int, j0: int, i1: int, j1: int, mat: Material) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for j in range(j0, j1):
		for i in range(i0, i1):
			var ia = [i, i + 1, i, i + 1]
			var ja = [j, j, j + 1, j + 1]
			var p := []
			var nn := []
			for k in 4:
				p.append(Vector3(ia[k] * CELL - EXTENT, _hv(ia[k], ja[k]), ja[k] * CELL - EXTENT))
				nn.append(_normal(ia[k], ja[k]))
			# dos triángulos por celda, con la cara superior hacia arriba (sentido horario visto desde arriba)
			for tri in [[0, 2, 1], [1, 2, 3]]:
				var a = p[tri[0]]
				var b = p[tri[1]]
				var c = p[tri[2]]
				var order = tri
				if (c - a).cross(b - a).y < 0.0:
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					verts.append(p[k])
					norms.append(nn[k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Cuerpo estático con mapa de alturas (hasta un poco más allá del muro).
func make_collision() -> StaticBody3D:
	var cn = int(COLL_HALF * 2.0 / CELL) + 1
	var data := PackedFloat32Array()
	data.resize(cn * cn)
	var start = EXTENT - COLL_HALF
	for j in cn:
		for i in cn:
			data[j * cn + i] = _hv(int((start + i * CELL) / CELL), int((start + j * CELL) / CELL))
	var hs = HeightMapShape3D.new()
	hs.map_width = cn
	hs.map_depth = cn
	hs.map_data = data
	var cs = CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3(CELL, 1.0, CELL)
	var sb = StaticBody3D.new()
	sb.name = "TerrenoColision"
	sb.add_child(cs)
	return sb
