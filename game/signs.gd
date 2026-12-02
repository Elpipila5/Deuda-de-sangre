extends RefCounted
## Letreros con diseño: panel con marco, tubos de neón o franjas según el estilo, texto con contorno,
## subtítulo, pictograma luminoso y (opcional) postes. El frente del letrero mira hacia +Z local.

const STYLES = {
	"neon": {"panel": Color(0.07, 0.07, 0.09), "frame": Color(0.5, 0.52, 0.56), "text": Color(1.0, 0.93, 0.88), "outline": Color(0.45, 0.03, 0.03), "glow": Color(1.0, 0.12, 0.1), "sub": Color(1.0, 0.62, 0.56)},
	"metal": {"panel": Color(0.93, 0.62, 0.08), "frame": Color(0.08, 0.08, 0.09), "text": Color(0.06, 0.06, 0.07), "outline": Color(1.0, 0.82, 0.35), "glow": Color(1.0, 0.7, 0.1), "sub": Color(0.16, 0.1, 0.02)},
	"wood": {"panel": Color(0.36, 0.22, 0.11), "frame": Color(0.2, 0.12, 0.06), "text": Color(0.97, 0.9, 0.72), "outline": Color(0.15, 0.08, 0.03), "glow": Color(1.0, 0.8, 0.45), "sub": Color(0.9, 0.78, 0.55)},
	"stencil": {"panel": Color(0.34, 0.35, 0.35), "frame": Color(0.16, 0.16, 0.17), "text": Color(0.94, 0.94, 0.9), "outline": Color(0.1, 0.1, 0.1), "glow": Color(1.0, 0.9, 0.7), "sub": Color(0.8, 0.8, 0.76)},
	"warn": {"panel": Color(0.72, 0.07, 0.05), "frame": Color(0.95, 0.95, 0.92), "text": Color(1, 1, 1), "outline": Color(0.25, 0.0, 0.0), "glow": Color(1.0, 0.3, 0.2), "sub": Color(1.0, 0.86, 0.8)},
	"green": {"panel": Color(0.04, 0.12, 0.07), "frame": Color(0.2, 0.5, 0.3), "text": Color(0.7, 1.0, 0.78), "outline": Color(0.0, 0.25, 0.1), "glow": Color(0.3, 1.0, 0.5), "sub": Color(0.5, 0.9, 0.62)},
}


static func _label(text: String, fsize: int, pixel: float, col: Color, outline: Color, osize: int) -> Label3D:
	var l = Label3D.new()
	l.text = text
	l.font_size = fsize
	l.pixel_size = pixel
	l.modulate = col
	l.outline_modulate = outline
	l.outline_size = osize
	l.visibility_range_end = 220.0
	return l


## Crea un letrero. pos es el centro del panel (respecto a "parent"); yaw gira el frente.
static func board(g, parent: Node3D, pos: Vector3, yaw: float, title: String, sub := "", style := "neon", scale := 1.0, icon := "", post := false, double := false, light := false) -> Node3D:
	var st: Dictionary = STYLES[style]
	var title_t = title.to_upper()
	var chars = maxi(title_t.length(), 3)
	var s = minf(scale, 8.5 / (chars * 0.62))
	var icon_w = 1.15 * s if icon != "" else 0.0
	var tw = chars * 0.62 * s
	var content = icon_w + tw
	var W = content + 1.0 * s
	var has_sub = sub != ""
	var H = (1.15 if not has_sub else 1.6) * s
	var root = Node3D.new()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = yaw
	var m_panel = g.mat(st["panel"], 0.7, 0.05)
	var m_frame = g.mat(st["frame"], 0.45, 0.5 if (style == "neon" or style == "metal") else 0.1)
	var m_glow = g.mat(st["glow"], 0.3, 0.0, true)
	g.add_box(root, Vector3.ZERO, Vector3(W, H, 0.1), m_panel, false)
	var fw = 0.1 * s
	g.add_box(root, Vector3(0, H * 0.5 + fw * 0.5, 0), Vector3(W + fw * 2.0, fw, 0.18), m_frame, false)
	g.add_box(root, Vector3(0, -H * 0.5 - fw * 0.5, 0), Vector3(W + fw * 2.0, fw, 0.18), m_frame, false)
	g.add_box(root, Vector3(W * 0.5 + fw * 0.5, 0, 0), Vector3(fw, H, 0.18), m_frame, false)
	g.add_box(root, Vector3(-W * 0.5 - fw * 0.5, 0, 0), Vector3(fw, H, 0.18), m_frame, false)
	var inset = 0.17 * s
	var tube = 0.04 * s
	if style == "neon" or style == "green" or style == "warn":
		# tubos luminosos que enmarcan el texto
		for sd in ([1.0, -1.0] if double else [1.0]):
			var z = 0.065 * sd
			g.add_box(root, Vector3(0, H * 0.5 - inset, z), Vector3(W - inset * 2.0, tube, tube), m_glow, false)
			g.add_box(root, Vector3(0, -H * 0.5 + inset, z), Vector3(W - inset * 2.0, tube, tube), m_glow, false)
			g.add_box(root, Vector3(W * 0.5 - inset, 0, z), Vector3(tube, H - inset * 2.0, tube), m_glow, false)
			g.add_box(root, Vector3(-W * 0.5 + inset, 0, z), Vector3(tube, H - inset * 2.0, tube), m_glow, false)
	elif style == "metal":
		# franjas de precaución arriba y abajo
		var n = maxi(int(W / (0.5 * s)), 4)
		var bw = W / float(n)
		var black = g.mat(Color(0.05, 0.05, 0.06), 0.6)
		for k in n:
			if k % 2 == 0:
				var bx = -W * 0.5 + bw * (k + 0.5)
				g.add_box(root, Vector3(bx, H * 0.5 - 0.1 * s, 0.056), Vector3(bw * 0.9, 0.13 * s, 0.014), black, false)
				g.add_box(root, Vector3(bx, -H * 0.5 + 0.1 * s, 0.056), Vector3(bw * 0.9, 0.13 * s, 0.014), black, false)
	elif style == "wood":
		var plank = g.mat(Color(0.2, 0.12, 0.06), 0.9)
		for k in 2:
			var py = H * (0.17 - 0.34 * k)
			g.add_box(root, Vector3(0, py, 0.056), Vector3(W - 0.1 * s, 0.025 * s, 0.014), plank, false)
		var nail = g.mat(Color(0.55, 0.52, 0.48), 0.4, 0.8)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var nm = MeshInstance3D.new()
				var cm = CylinderMesh.new()
				cm.top_radius = 0.03 * s
				cm.bottom_radius = 0.03 * s
				cm.height = 0.03
				cm.radial_segments = 8
				nm.mesh = cm
				nm.material_override = nail
				nm.rotation_degrees = Vector3(90, 0, 0)
				nm.position = Vector3(sx * (W * 0.5 - 0.14 * s), sy * (H * 0.5 - 0.14 * s), 0.065)
				root.add_child(nm)
	else:
		# remaches y barra de estarcido
		var rivet = g.mat(Color(0.6, 0.6, 0.62), 0.4, 0.7)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var rm = MeshInstance3D.new()
				var sm = SphereMesh.new()
				sm.radius = 0.035 * s
				sm.height = 0.07 * s
				sm.radial_segments = 8
				sm.rings = 4
				rm.mesh = sm
				rm.material_override = rivet
				rm.position = Vector3(sx * (W * 0.5 - 0.13 * s), sy * (H * 0.5 - 0.13 * s), 0.055)
				root.add_child(rm)
		g.add_box(root, Vector3(0, -H * 0.5 + 0.09 * s, 0.056), Vector3(W - 0.5 * s, 0.03 * s, 0.014), g.mat(st["text"], 0.8), false)
	# texto y subtítulo
	var base_x = -content * 0.5 + icon_w + tw * 0.5
	var ty = 0.18 * s if has_sub else 0.0
	var pix = 0.0105 * s
	for sd in ([1.0, -1.0] if double else [1.0]):
		var lab = _label(title_t, 96, pix, st["text"], st["outline"], 12)
		lab.position = Vector3(base_x * sd, ty, 0.065 * sd)
		if sd < 0.0:
			lab.rotation.y = PI
		root.add_child(lab)
		if has_sub:
			var sp = minf(0.0105 * s * 0.45, (W - 0.7 * s) / (sub.length() * 0.62 * 44.0))
			var sl = _label(sub.to_upper(), 44, sp, st["sub"], st["outline"], 6)
			sl.position = Vector3(0.0, -0.4 * s, 0.065 * sd)
			if sd < 0.0:
				sl.rotation.y = PI
			root.add_child(sl)
	if icon != "":
		_icon(g, root, icon, Vector3(-content * 0.5 + icon_w * 0.5, ty, 0.07), s, st["glow"])
	if post:
		var post_len = pos.y - H * 0.5 - fw
		if post_len > 0.2:
			var m_post = g.mat(Color(0.28, 0.29, 0.31), 0.6, 0.5)
			for sx in [-1.0, 1.0]:
				g.add_box(root, Vector3(sx * (W * 0.5 - 0.3 * s), -H * 0.5 - fw - post_len * 0.5, 0), Vector3(0.12, post_len, 0.12), m_post, true)
	if light:
		var lt = OmniLight3D.new()
		lt.light_color = st["glow"]
		lt.light_energy = 1.0
		lt.omni_range = maxf(5.0, W)
		lt.position = Vector3(0, 0, 1.2 * s)
		root.add_child(lt)
	return root


## Pictogramas luminosos hechos con formas simples. Se dibujan en el plano XY, mirando a +Z.
static func _icon(g, root: Node3D, kind: String, pos: Vector3, s: float, col: Color) -> void:
	var m = g.mat(col, 0.35, 0.0, true)
	var dark = g.mat(Color(0.04, 0.04, 0.05), 0.8)
	var ic = Node3D.new()
	root.add_child(ic)
	ic.position = pos
	var k = s * 0.8
	match kind:
		"gun":
			var tm = MeshInstance3D.new()
			var tor = TorusMesh.new()
			tor.inner_radius = 0.27 * k
			tor.outer_radius = 0.33 * k
			tor.rings = 20
			tor.ring_segments = 6
			tm.mesh = tor
			tm.material_override = m
			tm.rotation_degrees = Vector3(90, 0, 0)
			ic.add_child(tm)
			g.add_box(ic, Vector3(0, 0.42 * k, 0), Vector3(0.06 * k, 0.2 * k, 0.05), m, false)
			g.add_box(ic, Vector3(0, -0.42 * k, 0), Vector3(0.06 * k, 0.2 * k, 0.05), m, false)
			g.add_box(ic, Vector3(0.42 * k, 0, 0), Vector3(0.2 * k, 0.06 * k, 0.05), m, false)
			g.add_box(ic, Vector3(-0.42 * k, 0, 0), Vector3(0.2 * k, 0.06 * k, 0.05), m, false)
			g.add_box(ic, Vector3.ZERO, Vector3(0.1 * k, 0.1 * k, 0.05), m, false)
		"wrench":
			var h = g.add_box(ic, Vector3.ZERO, Vector3(0.13 * k, 0.8 * k, 0.05), m, false)
			h.rotation_degrees = Vector3(0, 0, -45)
			var tm2 = MeshInstance3D.new()
			var tor2 = TorusMesh.new()
			tor2.inner_radius = 0.1 * k
			tor2.outer_radius = 0.19 * k
			tor2.rings = 16
			tor2.ring_segments = 6
			tm2.mesh = tor2
			tm2.material_override = m
			tm2.rotation_degrees = Vector3(90, 0, 0)
			tm2.position = Vector3(-0.3 * k, 0.3 * k, 0)
			ic.add_child(tm2)
			g.add_box(ic, Vector3(0.3 * k, -0.3 * k, 0), Vector3(0.2 * k, 0.2 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, 45)
		"save":
			g.add_box(ic, Vector3.ZERO, Vector3(0.7 * k, 0.7 * k, 0.05), m, false)
			g.add_box(ic, Vector3(0, 0.17 * k, 0.03), Vector3(0.42 * k, 0.26 * k, 0.03), dark, false)
			g.add_box(ic, Vector3(0, -0.22 * k, 0.03), Vector3(0.24 * k, 0.24 * k, 0.03), dark, false)
		"house":
			g.add_box(ic, Vector3(0, -0.12 * k, 0), Vector3(0.55 * k, 0.4 * k, 0.05), m, false)
			g.add_box(ic, Vector3(-0.17 * k, 0.17 * k, 0), Vector3(0.5 * k, 0.1 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, 38)
			g.add_box(ic, Vector3(0.17 * k, 0.17 * k, 0), Vector3(0.5 * k, 0.1 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, -38)
			g.add_box(ic, Vector3(0, -0.2 * k, 0.03), Vector3(0.14 * k, 0.24 * k, 0.03), dark, false)
		"warn":
			g.add_box(ic, Vector3(0, -0.32 * k, 0), Vector3(0.84 * k, 0.08 * k, 0.05), m, false)
			g.add_box(ic, Vector3(-0.21 * k, 0.0, 0), Vector3(0.08 * k, 0.9 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, -30)
			g.add_box(ic, Vector3(0.21 * k, 0.0, 0), Vector3(0.08 * k, 0.9 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, 30)
			g.add_box(ic, Vector3(0, 0.0, 0), Vector3(0.07 * k, 0.26 * k, 0.05), m, false)
			g.add_box(ic, Vector3(0, -0.2 * k, 0), Vector3(0.08 * k, 0.08 * k, 0.05), m, false)
		"arrow":
			g.add_box(ic, Vector3(-0.08 * k, 0, 0), Vector3(0.55 * k, 0.13 * k, 0.05), m, false)
			g.add_box(ic, Vector3(0.17 * k, 0.1 * k, 0), Vector3(0.36 * k, 0.1 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, -40)
			g.add_box(ic, Vector3(0.17 * k, -0.1 * k, 0), Vector3(0.36 * k, 0.1 * k, 0.05), m, false).rotation_degrees = Vector3(0, 0, 40)
