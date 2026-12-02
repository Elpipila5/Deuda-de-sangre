extends RefCounted
## Animaciones de recarga procedurales, una por tipo de arma.
## Cada estilo define: poses del arma [t, ox,oy,oz, rx,ry,rz] (espacio del viewmodel),
## recorrido de la mano izquierda [t, dx,dy,dz] relativo a un ancla del arma (espacio del arma),
## el accesorio que lleva la mano (cargador, cartucho o cohete) y los sonidos de cada fase.
## t es el avance de la recarga de 0 a 1. Al inicio y al final la mano vuelve a su posición de reposo.

const Kit = preload("res://vehicle_kit.gd")

const STYLE_OF = {"pistol-coonan": "pistol", "revolver-python": "revolver", "uzi": "smg", "smg-mp5": "smg", "smg-mp5x": "smg", "shotgun": "shotgun", "sniper": "bolt", "": "rocket", "apx": "pistol", "pmx": "smg", "ak47": "rifle", "brx1": "bolt_rifle", "rpg7": "rpg"}

const STYLES = {
	"pistol": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.1, 0, 0, 0, -0.08, 0, 0.35], [0.25, 0, -0.03, 0.02, 0.1, 0, 0.45], [0.5, 0, -0.02, 0.02, 0.05, 0, 0.4],
			[0.56, 0, 0.0, 0.035, 0, 0, 0.38], [0.62, 0, 0, 0, -0.1, 0, 0.3], [0.74, 0, 0, 0.02, -0.12, 0, 0.22], [0.82, 0, 0, 0, -0.05, 0, 0.1], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.14, -0.03, -0.20, -0.10], [0.42, -0.005, -0.02, -0.04], [0.52, 0.0, 0.025, -0.03], [0.60, -0.01, -0.03, -0.05], [0.66, 0.10, 0.15, -0.05],
			[0.74, 0.03, 0.15, -0.05], [0.80, 0.10, 0.15, -0.05], [0.90, -0.03, -0.22, -0.10]],
		"prop": "mag", "win": [[0.14, 0.52]],
		"ev": [[0.12, "click"], [0.52, "clack"], [0.74, "slide"], [0.80, "clack"]],
	},
	"revolver": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.12, 0, 0.0, 0.02, -0.1, 0, -0.55], [0.22, 0, 0.01, 0.03, 0.55, 0, -0.55], [0.30, 0, 0.015, 0.04, 0.6, 0, -0.5],
			[0.38, 0, 0.0, 0.02, 0.1, 0, -0.45], [0.5, 0, 0, 0, -0.25, 0, -0.5], [0.7, 0, 0, 0, -0.25, 0, -0.5], [0.78, 0, 0.01, 0.02, 0, 0, -0.2],
			[0.86, 0, 0, 0, 0, 0, 0], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.18, -0.01, -0.06, -0.05], [0.30, 0.0, 0.0, -0.05], [0.40, -0.04, -0.2, -0.1], [0.52, -0.03, -0.18, -0.09], [0.62, 0.0, 0.0, -0.045],
			[0.72, 0.0, 0.0, -0.04], [0.84, -0.05, -0.2, -0.12]],
		"prop": "shell", "win": [[0.42, 0.70]],
		"ev": [[0.14, "click"], [0.30, "clack"], [0.68, "clack"], [0.80, "click"]],
	},
	"smg": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.14, 0, -0.01, 0, -0.1, 0, 0.25], [0.3, 0, -0.03, 0.02, 0.05, 0, 0.35], [0.5, 0, -0.02, 0.02, 0.0, 0, 0.32],
			[0.7, 0, 0.01, 0.035, -0.05, 0, 0.3], [0.8, 0, 0, 0.0, -0.08, 0, 0.2], [0.88, 0, 0.0, 0.02, -0.1, 0, 0.1], [0.94, 0, 0, 0.0, 0, 0, 0.03], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, -0.02, -0.20, -0.08], [0.30, 0.0, -0.06, -0.05], [0.38, 0.0, -0.12, -0.04], [0.48, -0.02, -0.26, -0.10], [0.62, 0.0, -0.05, -0.04],
			[0.70, 0.0, 0.015, -0.03], [0.76, 0.0, 0.0, -0.04], [0.82, 0.0, 0.15, -0.04], [0.88, -0.07, 0.15, -0.04], [0.93, 0.0, 0.15, -0.04]],
		"prop": "mag", "win": [[0.48, 0.70]],
		"ev": [[0.30, "click"], [0.38, "clack"], [0.70, "clack"], [0.88, "slide"], [0.93, "clack"]],
	},
	"shotgun": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.08, 0, 0, 0.02, -0.15, 0, 0.45], [0.16, 0, 0.012, 0.02, -0.15, 0, 0.45], [0.20, 0, 0, 0.02, -0.15, 0, 0.45],
			[0.34, 0, 0.012, 0.02, -0.15, 0, 0.45], [0.38, 0, 0, 0.02, -0.15, 0, 0.45], [0.52, 0, 0.012, 0.02, -0.15, 0, 0.45], [0.6, 0, 0, 0.02, -0.12, 0, 0.4],
			[0.72, 0, 0, 0.0, -0.05, 0, 0.1], [0.82, 0, 0, 0.03, 0, 0, 0.05], [0.9, 0, 0, 0.0, 0, 0, 0.03], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.08, -0.05, -0.20, -0.10], [0.16, 0.0, -0.03, -0.04], [0.26, -0.05, -0.22, -0.10], [0.34, 0.0, -0.03, -0.04], [0.44, -0.05, -0.22, -0.10],
			[0.52, 0.0, -0.03, -0.04], [0.60, -0.05, -0.2, -0.1], [0.72, 0.19, 0.03, -0.03], [0.82, 0.10, 0.03, -0.03], [0.90, 0.19, 0.03, -0.03]],
		"prop": "shell", "win": [[0.10, 0.16], [0.28, 0.34], [0.46, 0.52]],
		"ev": [[0.16, "click"], [0.34, "click"], [0.52, "click"], [0.82, "pump"], [0.90, "clack"]],
	},
	"bolt": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.12, 0, -0.01, 0.0, -0.05, 0, 0.3], [0.3, 0, -0.02, 0.02, 0.05, 0, 0.4], [0.5, 0, -0.02, 0.02, 0.05, 0, 0.4],
			[0.66, 0, 0.01, 0.035, 0, 0, 0.35], [0.72, 0, 0, 0, 0, 0, 0.3], [0.78, 0, 0.0, 0.06, 0.0, 0, 0.5], [0.84, 0, 0.0, 0.0, 0, 0, 0.5],
			[0.9, 0, 0, 0.04, 0, 0, 0.3], [0.95, 0, 0, 0, 0, 0, 0.1], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, -0.03, -0.20, -0.08], [0.28, 0.0, -0.03, -0.04], [0.34, 0.0, -0.12, -0.05], [0.44, -0.03, -0.25, -0.10], [0.58, 0.0, -0.03, -0.04],
			[0.66, 0.0, 0.02, -0.03], [0.74, 0.17, 0.07, -0.04], [0.9, 0.17, 0.07, -0.04]],
		"prop": "mag", "win": [[0.44, 0.66]],
		"ev": [[0.28, "click"], [0.34, "clack"], [0.66, "clack"], [0.78, "slide"], [0.88, "clack"]],
	},
	"rifle": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.14, 0, -0.01, 0, -0.12, 0, 0.28], [0.3, 0, -0.03, 0.02, 0.05, 0, 0.38], [0.5, 0, -0.02, 0.02, 0.0, 0, 0.35],
			[0.7, 0, 0.01, 0.04, -0.05, 0, 0.32], [0.8, 0, 0, 0.0, -0.08, 0, 0.22], [0.88, 0, 0.0, 0.03, -0.1, 0, 0.1], [0.94, 0, 0, 0.0, 0, 0, 0.03], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, -0.02, -0.20, -0.08], [0.30, 0.0, -0.06, -0.05], [0.38, 0.0, -0.12, -0.04], [0.48, -0.02, -0.26, -0.10], [0.62, 0.0, -0.05, -0.04],
			[0.70, 0.0, 0.015, -0.03], [0.76, 0.0, 0.0, -0.04], [0.82, -0.08, 0.14, -0.04], [0.88, -0.14, 0.14, -0.04], [0.93, -0.08, 0.14, -0.04]],
		"prop": "mag", "win": [[0.48, 0.70]],
		"ev": [[0.30, "click"], [0.38, "clack"], [0.70, "clack"], [0.88, "slide"], [0.93, "clack"]],
	},
	"bolt_rifle": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.12, 0, -0.01, 0.0, -0.05, 0, 0.3], [0.3, 0, -0.02, 0.02, 0.05, 0, 0.4], [0.5, 0, -0.02, 0.02, 0.05, 0, 0.4],
			[0.66, 0, 0.01, 0.035, 0, 0, 0.35], [0.72, 0, 0, 0, 0, 0, 0.3], [0.78, 0, 0.0, 0.05, 0.0, 0, 0.45], [0.84, 0, 0.0, 0.0, 0, 0, 0.45],
			[0.9, 0, 0, 0.03, 0, 0, 0.3], [0.95, 0, 0, 0, 0, 0, 0.1], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, -0.03, -0.20, -0.08], [0.28, 0.0, -0.03, -0.04], [0.34, 0.0, -0.12, -0.05], [0.44, -0.03, -0.25, -0.10], [0.58, 0.0, -0.03, -0.04],
			[0.66, 0.0, 0.02, -0.03], [0.74, -0.02, 0.04, -0.04], [0.80, -0.10, 0.04, -0.04], [0.88, -0.02, 0.04, -0.04]],
		"prop": "mag", "win": [[0.44, 0.66]],
		"ev": [[0.28, "click"], [0.34, "clack"], [0.66, "clack"], [0.78, "slide"], [0.88, "clack"]],
	},
	"rpg": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.15, 0, -0.03, 0.0, -0.45, 0, 0.0], [0.7, 0, -0.03, 0.0, -0.45, 0, 0.0], [0.85, 0, 0.0, 0.02, 0.05, 0, 0.0], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, 0.30, -0.20, -0.14], [0.30, 0.30, -0.18, -0.10], [0.46, 0.10, -0.08, -0.06], [0.62, -0.10, -0.03, -0.03], [0.72, -0.10, -0.15, -0.10]],
		"prop": "rocket", "win": [[0.18, 0.64]], "prop_from": Vector3(0.52, -0.2, -0.12), "prop_to": Vector3(0.0, 0.0, 0.0),
		"ev": [[0.2, "click"], [0.64, "clack"], [0.84, "click"]],
	},
	"rocket": {
		"g": [[0.0, 0, 0, 0, 0, 0, 0], [0.15, 0, -0.03, 0.0, -0.45, 0, 0.0], [0.7, 0, -0.03, 0.0, -0.45, 0, 0.0], [0.85, 0, 0.0, 0.02, 0.05, 0, 0.0], [1.0, 0, 0, 0, 0, 0, 0]],
		"l": [[0.12, 0.35, -0.25, -0.16], [0.30, 0.35, -0.23, -0.12], [0.46, 0.15, -0.10, -0.08], [0.62, -0.15, -0.06, -0.06], [0.72, -0.12, -0.20, -0.12]],
		"prop": "rocket", "win": [[0.18, 0.64]],
		"ev": [[0.2, "click"], [0.64, "clack"], [0.84, "click"]],
	},
}


static func style_of(w) -> String:
	return STYLE_OF.get(w["model"], "pistol")


## Punto del arma al que va la mano izquierda (cargador, recámara o boca del cañón).
static func anchor(w) -> Vector3:
	if w.has("anchor"):
		return w["anchor"]
	var h: Vector3 = w["hand"]
	match w["model"]:
		"pistol-coonan":
			return h + Vector3(-0.005, -0.07, -0.02)
		"revolver-python":
			return h + Vector3(0.09, 0.07, -0.02)
		"uzi":
			return h + Vector3(0.0, -0.08, -0.02)
		"smg-mp5", "smg-mp5x":
			return h + Vector3(0.09, -0.12, -0.02)
		"shotgun":
			return h + Vector3(0.13, -0.03, -0.02)
		"sniper":
			return h + Vector3(0.26, 0.01, -0.02)
	return w["muzzle"]


## Interpolación suavizada entre fotogramas [t, v0, v1, ...] (ordenados por t).
static func kf(fr: Array, p: float) -> Array:
	var last: Array = fr[fr.size() - 1]
	if p <= fr[0][0]:
		return fr[0].slice(1)
	if p >= last[0]:
		return last.slice(1)
	for i in range(fr.size() - 1):
		var a: Array = fr[i]
		var b: Array = fr[i + 1]
		if p >= a[0] and p <= b[0]:
			var k: float = (p - a[0]) / maxf(b[0] - a[0], 0.0001)
			k = k * k * (3.0 - 2.0 * k)
			var out := []
			for j in range(1, a.size()):
				out.append(lerpf(a[j], b[j], k))
			return out
	return last.slice(1)


## Crea (ocultos) los accesorios de recarga como hijos del arma.
static func make_props(gun: Node3D, ammo_src = null) -> Dictionary:
	var props := {}
	var mag = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.024, 0.075, 0.02)
	mag.mesh = bm
	mag.material_override = Kit.mat("metal")
	var cap = MeshInstance3D.new()
	var cm = BoxMesh.new()
	cm.size = Vector3(0.022, 0.012, 0.018)
	cap.mesh = cm
	cap.material_override = Kit.mat("yellow")
	cap.position = Vector3(0, 0.043, 0)
	mag.add_child(cap)
	props["mag"] = mag
	var shell = MeshInstance3D.new()
	var sm = CylinderMesh.new()
	sm.top_radius = 0.009
	sm.bottom_radius = 0.009
	sm.height = 0.06
	sm.radial_segments = 8
	shell.mesh = sm
	shell.material_override = Kit.mat("red")
	var base = MeshInstance3D.new()
	var sb = CylinderMesh.new()
	sb.top_radius = 0.0095
	sb.bottom_radius = 0.0095
	sb.height = 0.016
	sb.radial_segments = 8
	base.mesh = sb
	base.material_override = Kit.mat("yellow")
	base.position = Vector3(0, -0.022, 0)
	shell.add_child(base)
	props["shell"] = shell
	if ammo_src != null and is_instance_valid(ammo_src) and ammo_src is MeshInstance3D:
		var grenade = MeshInstance3D.new()
		grenade.mesh = ammo_src.mesh
		props["rocket"] = grenade
	else:
		var rk = Kit.instance("rocket_prop", {}, false)
		rk.rotation.y = -PI / 2.0
		rk.scale = Vector3(0.55, 0.55, 0.55)
		props["rocket"] = rk
	for k in props:
		var n: Node3D = props[k]
		n.visible = false
		if n is GeometryInstance3D:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gun.add_child(n)
	return props


## Aplica la pose de recarga. Devuelve [desplazamiento, rotación] del viewmodel.
static func apply(pl, w, p: float) -> Array:
	var st: Dictionary = STYLES[style_of(w)]
	var g := kf(st["g"], p)
	var off := Vector3(g[0], g[1], g[2])
	var rot := Vector3(g[3], g[4], g[5])
	if pl.arm_l.size() == 2:
		var anc := anchor(w)
		var rest: Vector3 = pl.arm_l_rest - anc
		var fr: Array = [[0.0, rest.x, rest.y, rest.z]] + st["l"] + [[1.0, rest.x, rest.y, rest.z]]
		var l := kf(fr, p)
		var pos := anc + Vector3(l[0], l[1], l[2])
		pl.arm_l[0].position = pos
		pl.arm_l[1].position = pos + pl.arm_l_dir.normalized() * 0.07
		var vis: bool = w["hand2"] != null or (p > 0.03 and p < 0.97)
		pl.arm_l[0].visible = vis
		pl.arm_l[1].visible = vis
		_props(pl, st, p, pos)
	for e in st["ev"]:
		if pl.rl_prev < e[0] and p >= e[0]:
			pl.game.play_at(pl.game.sounds[e[1]], pl.global_position, -4.0, 6.0)
	pl.rl_prev = p
	return [off, rot]


static func _props(pl, st: Dictionary, p: float, hand_pos: Vector3) -> void:
	for k in pl.rl_props:
		pl.rl_props[k].visible = false
	var kind: String = st["prop"]
	for win in st["win"]:
		if p >= win[0] and p <= win[1]:
			var n: Node3D = pl.rl_props[kind]
			n.visible = true
			if kind == "rocket":
				var k: float = (p - win[0]) / (win[1] - win[0])
				k = k * k * (3.0 - 2.0 * k)
				var from_pos: Vector3 = st.get("prop_from", Vector3(0.95, -0.12, -0.10))
				var to_pos: Vector3 = st.get("prop_to", Vector3(0.45, 0.05, 0.0))
				n.position = from_pos.lerp(to_pos, k)
			elif kind == "mag":
				n.position = hand_pos + Vector3(0, 0.05, 0)
			else:
				n.position = hand_pos + Vector3(0, 0.035, 0)


## Devuelve brazo y accesorios a su sitio al terminar o cancelar la recarga.
static func reset(pl, w) -> void:
	if pl.arm_l.size() == 2:
		pl.arm_l[0].position = pl.arm_l_rest
		pl.arm_l[1].position = pl.arm_l_rest + pl.arm_l_dir.normalized() * 0.07
		var vis: bool = w["hand2"] != null
		pl.arm_l[0].visible = vis
		pl.arm_l[1].visible = vis
	for k in pl.rl_props:
		pl.rl_props[k].visible = false
	pl.rl_prev = 0.0
