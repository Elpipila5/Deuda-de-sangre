extends RefCounted
## Sangre: charcos de contorno irregular, salpicaduras en suelo y paredes y gotas alargadas al impactar.
## Las texturas se generan una sola vez (se comparten) y se proyectan como decals, así se adaptan al terreno.
## Nada de discos perfectos: cada charco mezcla lóbulos, ruido en el borde, gotas satélite y regueros.

const POOL_VARIANTS = 4
const SPLAT_VARIANTS = 4
const MAX_POOLS = 26
const MAX_SPLATS = 64
const MAX_SPRAYS = 10
const POOL_LIFE = 80.0
const SPLAT_LIFE = 45.0

static var _pool_tex: Array = []
static var _splat_tex: Array = []
static var _drop_mesh: Mesh = null
static var _drop_mat: StandardMaterial3D = null
static var _pools: Array = []
static var _splats: Array = []
static var _sprays: Array = []
static var _last_splat_ms := 0


## Genera texturas y materiales compartidos. Se llama al cargar el juego para no frenar el primer impacto.
static func prepare() -> void:
	if not _pool_tex.is_empty():
		return
	for i in POOL_VARIANTS:
		_pool_tex.append(_make_pool(7100 + i * 31))
	for i in SPLAT_VARIANTS:
		_splat_tex.append(_make_splat(9100 + i * 17))
	var cap := CapsuleMesh.new()
	cap.radius = 0.012
	cap.height = 0.075
	cap.radial_segments = 5
	cap.rings = 2
	_drop_mesh = cap
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.015, 0.02)
	m.roughness = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_drop_mat = m


# ------------------------------------------------------------------ texturas procedurales
static func _make_pool(seed_value: int) -> ImageTexture:
	var size := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var lobes := []
	for k in range(2, 8):
		lobes.append([float(k), rng.randf_range(0.04, 0.13) / (float(k) * 0.45), rng.randf() * TAU])
	var tendrils := []
	for i in rng.randi_range(3, 5):
		tendrils.append([rng.randf() * TAU, rng.randf_range(0.10, 0.2), rng.randf_range(0.72, 0.95)])
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.085
	noise.fractal_octaves = 3
	var cov := PackedFloat32Array()
	cov.resize(size * size)
	var half := float(size) * 0.5
	for py in size:
		for px in size:
			var p := Vector2((float(px) + 0.5) / half - 1.0, (float(py) + 0.5) / half - 1.0)
			var r := p.length()
			var th := atan2(p.y, p.x)
			var edge := 0.5
			for l in lobes:
				edge += float(l[1]) * sin(float(l[0]) * th + float(l[2]))
			for t in tendrils:
				var da := absf(wrapf(th - float(t[0]), -PI, PI))
				edge += float(t[1]) * maxf(0.0, 1.0 - da / 0.28) * float(t[2])
			edge += noise.get_noise_2d(float(px), float(py)) * 0.14
			edge = minf(edge, 0.95)
			cov[py * size + px] = clampf((edge - r) / 0.07 + 0.5, 0.0, 1.0)
	# gotas satélite alrededor del charco
	for i in 18:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.55, 0.93)
		_stamp(cov, size, Vector2(cos(a), sin(a)) * d, rng.randf_range(0.012, 0.055))
	return _to_texture(cov, size, rng, true)


static func _make_splat(seed_value: int) -> ImageTexture:
	var size := 96
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cov := PackedFloat32Array()
	cov.resize(size * size)
	# mancha central pequeña e irregular
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.12
	var half := float(size) * 0.5
	var main_r := rng.randf_range(0.16, 0.26)
	for py in size:
		for px in size:
			var p := Vector2((float(px) + 0.5) / half - 1.0, (float(py) + 0.5) / half - 1.0)
			var edge := main_r + noise.get_noise_2d(float(px), float(py)) * 0.11
			cov[py * size + px] = clampf((edge - p.length()) / 0.06 + 0.5, 0.0, 1.0)
	# salpicadura en abanico: gotas alargadas hacia un lado
	var dir := rng.randf() * TAU
	for i in 26:
		var a := dir + rng.randf_range(-0.7, 0.7)
		var d := rng.randf_range(0.2, 0.92)
		var rad := rng.randf_range(0.012, 0.05) * (1.15 - d * 0.6)
		var c := Vector2(cos(a), sin(a)) * d
		_stamp(cov, size, c, rad)
		# cola de la gota hacia el centro
		_stamp(cov, size, c * 0.93, rad * 0.7)
	return _to_texture(cov, size, rng, false)


static func _stamp(cov: PackedFloat32Array, size: int, center: Vector2, radius: float) -> void:
	var half := float(size) * 0.5
	var cx := (center.x + 1.0) * half
	var cy := (center.y + 1.0) * half
	var pr := radius * half
	for py in range(maxi(0, int(cy - pr - 2.0)), mini(size, int(cy + pr + 3.0))):
		for px in range(maxi(0, int(cx - pr - 2.0)), mini(size, int(cx + pr + 3.0))):
			var d := Vector2(float(px) + 0.5 - cx, float(py) + 0.5 - cy).length()
			var v := clampf((pr - d) / 1.2 + 0.5, 0.0, 1.0)
			var idx := py * size + px
			cov[idx] = maxf(cov[idx], v)


## Convierte la cobertura en color: centro denso y oscuro, bordes más claros y brillantes.
static func _to_texture(cov: PackedFloat32Array, size: int, rng: RandomNumberGenerator, thick: bool) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var tone := FastNoiseLite.new()
	tone.seed = rng.randi()
	tone.frequency = 0.05
	for py in size:
		for px in size:
			var c := cov[py * size + px]
			if c <= 0.002:
				img.set_pixel(px, py, Color(0, 0, 0, 0))
				continue
			var n := tone.get_noise_2d(float(px), float(py)) * 0.5 + 0.5
			var depth := clampf(c * (0.65 + n * 0.55), 0.0, 1.0)
			var dark := Color(0.2, 0.004, 0.01)
			var wet := Color(0.5, 0.025, 0.03)
			var col := wet.lerp(dark, depth if thick else depth * 0.7)
			img.set_pixel(px, py, Color(col.r, col.g, col.b, clampf(c * 1.05, 0.0, 1.0) * (0.93 if thick else 0.88)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ decals
static func _orient(n: Vector3, spin: float) -> Basis:
	var ref := Vector3.RIGHT
	if absf(n.dot(ref)) > 0.9:
		ref = Vector3.FORWARD
	var bx := n.cross(ref).normalized()
	var bz := bx.cross(n).normalized()
	return Basis(bx, n, bz).rotated(n, spin)


static func _place_decal(game: Node, tex: Texture2D, pos: Vector3, normal: Vector3, extent: Vector2, depth: float) -> Decal:
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var dc := Decal.new()
	dc.texture_albedo = tex
	dc.size = Vector3(extent.x, depth, extent.y)
	dc.normal_fade = 0.3
	dc.distance_fade_enabled = true
	dc.distance_fade_begin = 55.0
	dc.distance_fade_length = 25.0
	dc.cull_mask = 1
	game.add_child(dc)
	dc.global_transform = Transform3D(_orient(n, randf() * TAU), pos + n * (depth * 0.25))
	return dc


static func _fade_out(dc: Decal, life: float) -> void:
	if not is_instance_valid(dc):
		return
	var tw := dc.create_tween()
	tw.tween_interval(life)
	tw.tween_property(dc, "modulate:a", 0.0, 6.0)
	tw.tween_callback(dc.queue_free)


static func _trim(list: Array, limit: int) -> void:
	var alive := list.filter(func(d): return is_instance_valid(d))
	list.clear()
	list.append_array(alive)
	while list.size() > limit:
		var old = list.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Charco bajo un cuerpo: aparece pequeño y se extiende despacio, con forma distinta cada vez.
static func pool(game: Node3D, pos: Vector3) -> void:
	prepare()
	var space = game.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.2, 0), pos + Vector3(0, -3.0, 0), 1)
	var hit: Dictionary = space.intersect_ray(q)
	var at := pos + Vector3(0, 0.03, 0)
	var normal := Vector3.UP
	if not hit.is_empty():
		at = hit["position"]
		normal = hit["normal"]
	_trim(_pools, MAX_POOLS - 1)
	var w := randf_range(1.5, 2.3)
	var d := randf_range(1.3, 1.9)
	var dc := _place_decal(game, _pool_tex[randi() % _pool_tex.size()], at, normal, Vector2(w, d) * 0.3, 0.7)
	_pools.append(dc)
	var grow := dc.create_tween()
	grow.tween_interval(0.35)
	grow.tween_property(dc, "size", Vector3(w, 0.7, d), randf_range(4.5, 6.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade_out(dc, POOL_LIFE)


## Impacto: chorro de gotas alargadas y manchas en el suelo y en la pared tras la víctima.
static func hit(game: Node3D, pos: Vector3, dir: Vector3, strong := false) -> void:
	prepare()
	var tree := game.get_tree()
	if tree == null:
		return
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.UP
	_trim(_sprays, MAX_SPRAYS)
	var p := CPUParticles3D.new()
	p.amount = 22 if strong else 12
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.96
	p.local_coords = false
	p.direction = d
	p.spread = 62.0 if strong else 34.0
	p.initial_velocity_min = 2.4 if strong else 1.8
	p.initial_velocity_max = 8.0 if strong else 5.6
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.particle_flag_align_y = true
	p.mesh = _drop_mesh
	p.material_override = _drop_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(p)
	p.global_position = pos
	p.emitting = true
	_sprays.append(p)
	tree.create_timer(1.2).timeout.connect(func(): if is_instance_valid(p): p.queue_free())
	# manchas (limitadas para no saturar con armas automáticas)
	var now := Time.get_ticks_msec()
	if not strong and now - _last_splat_ms < 110:
		return
	_last_splat_ms = now
	var space = game.get_world_3d().direct_space_state
	var rays := [Vector3.DOWN * 3.2]
	if absf(d.y) < 0.85:
		rays.append(d * 4.0)
	for v in rays:
		var q := PhysicsRayQueryParameters3D.create(pos, pos + v, 1)
		var h: Dictionary = space.intersect_ray(q)
		if h.is_empty():
			continue
		_trim(_splats, MAX_SPLATS - 1)
		var s := randf_range(0.45, 0.95) * (1.3 if strong else 1.0)
		var dc := _place_decal(game, _splat_tex[randi() % _splat_tex.size()], h["position"], h["normal"], Vector2(s, s * randf_range(0.7, 1.1)), 0.5)
		_splats.append(dc)
		_fade_out(dc, SPLAT_LIFE)
