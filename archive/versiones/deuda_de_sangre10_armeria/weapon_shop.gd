extends CanvasLayer
## Armería. Empiezas solo con la pistola; con el dinero que ganas compras armas y munición.
## Se abre en el punto naranja frente al mostrador (F / Y). Pausa el juego mientras está abierta.
## Mando: D-pad / LS elegir · A comprar o equipar · X munición · B cerrar
## Teclado: ↑↓ / W S elegir · ENTER comprar o equipar · R munición · ESC cerrar (o clic con el ratón)

const Hints = preload("res://input_hints.gd")
const AMMO_CAP_MULT = 3
const GUN_DIR = "res://guns/obj_mtl/"

# Mismo orden que Player.WEAPONS
const CATALOG = [
	{"price": 0, "ammo_price": 40, "ammo_pack": 24, "desc": "Tu arma inicial. Fiable, precisa y barata de recargar."},
	{"price": 900, "ammo_price": 60, "ammo_pack": 18, "desc": "Revólver de gran calibre: lento, pero cada bala hace mucho daño."},
	{"price": 1500, "ammo_price": 90, "ammo_pack": 96, "desc": "Cadencia altísima a corta distancia. Gasta munición rápido."},
	{"price": 2500, "ammo_price": 110, "ammo_pack": 90, "desc": "Subfusil equilibrado, ideal para tiroteos en la ciudad."},
	{"price": 3800, "ammo_price": 140, "ammo_pack": 90, "desc": "Versión mejorada del MP5: más daño y mejor precisión."},
	{"price": 3000, "ammo_price": 100, "ammo_pack": 18, "desc": "Devastadora a corta distancia. Dispara 9 perdigones por tiro."},
	{"price": 5500, "ammo_price": 160, "ammo_pack": 15, "desc": "Un disparo, una baja. Apunta para usar la mira telescópica."},
	{"price": 9000, "ammo_price": 300, "ammo_pack": 4, "desc": "Cohetes explosivos. Apunta a un vehículo para fijarlo con misil guiado."},
]

var game
var is_open = false
var sel = 0
var view
var pivot
var shown_preview = -1
var toast = ""
var toast_t = 0.0
var toast_ok = true
var sfx
var preview_camera:Camera3D
var preview_extent:=Vector3.ONE
var hud_was_visible:=false


const ShopView = preload("res://ui/weapon_shop_view.gd")


func _ready():
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = ShopView.new()
	view.shop = self
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(view)
	_build_preview()
	sfx = AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx)


func _build_preview():
	var vpc = SubViewportContainer.new()
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.preview_host.add_child(vpc)
	vpc.custom_minimum_size = Vector2(0, 154)
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(700, 230)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vpc.add_child(vp)
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.9)
	env.ambient_light_energy = 1.2
	var we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam = Camera3D.new()
	preview_camera = cam
	cam.fov = 32.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.25, 2.8), Vector3.ZERO, Vector3.UP)
	var light = DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees = Vector3(-35, 40, 0)
	light.light_energy = 1.6
	var fill = OmniLight3D.new()
	fill.position = Vector3(-1.5, 1.0, 2.0)
	fill.light_energy = 2.2
	fill.omni_range = 6.0
	vp.add_child(fill)
	pivot = Node3D.new()
	vp.add_child(pivot)
	view.preview_host.resized.connect(_fit_preview)


func _update_preview():
	shown_preview = sel
	for c in pivot.get_children():
		c.queue_free()
	var pl = game.player
	var w = pl.WEAPONS[sel]
	var mesh = null
	if str(w["model"]) != "":
		mesh = load(GUN_DIR + str(w["model"]) + ".obj")
	if mesh != null:
		var mi = MeshInstance3D.new()
		mi.mesh = mesh
		var gm = pl._gm()
		for i in mesh.get_surface_count():
			var m = mesh.surface_get_material(i)
			var nm = ""
			if m != null:
				nm = m.resource_name
			if gm.has(nm):
				mi.set_surface_override_material(i, gm[nm])
		var aabb = mesh.get_aabb()
		var longest = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		var sc = 1.5 / maxf(longest, 0.01)
		mi.scale = Vector3.ONE * sc
		mi.position = -(aabb.position + aabb.size * 0.5) * sc
		pivot.add_child(mi)
		preview_extent = aabb.size * sc
	else:
		var holder = Node3D.new()
		var tube = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = 0.075
		cm.bottom_radius = 0.075
		cm.height = 0.95
		tube.mesh = cm
		tube.rotation_degrees = Vector3(0, 0, 90)
		tube.material_override = game.mat(Color(0.27, 0.32, 0.2), 0.55, 0.4)
		holder.add_child(tube)
		var grip = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = Vector3(0.05, 0.16, 0.05)
		grip.mesh = bm
		grip.position = Vector3(-0.1, -0.1, 0)
		grip.material_override = pl._gm()["metal_dark"]
		holder.add_child(grip)
		holder.scale = Vector3.ONE * 1.6
		pivot.add_child(holder)
		preview_extent = Vector3(1.6, 0.45, 0.3)
	_fit_preview()


func _fit_preview():
	if preview_camera == null:
		return
	var aspect = maxf(view.preview_host.size.x, 1.0) / maxf(view.preview_host.size.y, 1.0)
	var width = Vector2(preview_extent.x, preview_extent.z).length()
	var half_height = maxf(preview_extent.y * 0.65, width * 0.65 / aspect)
	var distance = maxf(1.1, half_height / tan(deg_to_rad(preview_camera.fov * 0.5)) + 0.2)
	preview_camera.look_at_from_position(Vector3(0, half_height * 0.15, distance), Vector3.ZERO, Vector3.UP)


func open():
	if is_open:
		return
	is_open = true
	visible = true
	sel = game.player.cur
	toast = ""
	toast_t = 0.0
	hud_was_visible = game.hud.visible
	game.hud.visible = false
	game.player.close_wheel()
	_update_preview()
	view.refresh()
	view.preview_host.get_child(0).get_child(0).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close():
	if not is_open:
		return
	is_open = false
	visible = false
	game.hud.visible = hud_was_visible
	view.preview_host.get_child(0).get_child(0).render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _say(text: String, ok: bool):
	toast = text
	toast_ok = ok
	toast_t = 3.0
	view.refresh()
	if game.sounds.has("pickup") and sfx != null:
		sfx.stream = game.sounds["pickup"] if ok else game.sounds["crash"]
		sfx.volume_db = -4.0
		sfx.play()


func buy():
	var p = game.player
	var cat = CATALOG[sel]
	var w = p.WEAPONS[sel]
	if p.owned[sel]:
		if sel == p.cur:
			_say("Ya llevas equipada esta arma", false)
		else:
			p.select_weapon(sel)
			_say("%s equipada" % w["name"], true)
		return
	var price = int(cat["price"])
	if game.money < price:
		_say("Te faltan $%d para comprar esta arma" % (price - game.money), false)
		return
	game.money -= price
	p.give_weapon(sel)
	_say("¡Compraste %s! (-$%d)" % [w["name"], price], true)


func buy_ammo():
	var p = game.player
	var cat = CATALOG[sel]
	var w = p.WEAPONS[sel]
	if not p.owned[sel]:
		_say("Primero compra esta arma", false)
		return
	var cap = int(w["res"]) * AMMO_CAP_MULT
	if p.res[sel] >= cap:
		_say("Ya llevas la munición máxima de esta arma", false)
		return
	var price = int(cat["ammo_price"])
	if game.money < price:
		_say("No te alcanza para munición ($%d)" % price, false)
		return
	var amount = mini(cap - p.res[sel], int(cat["ammo_pack"]))
	game.money -= price
	p.res[sel] += amount
	_say("+%d munición para %s (-$%d)" % [amount, w["name"], price], true)


func _input(e):
	if not is_open:
		return
	if (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value)>0.55):
		Hints.pad = true
	elif (e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed):
		Hints.pad = false
	var n = game.player.WEAPONS.size()
	var handled = true
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		close()
	elif e.is_action_pressed("ui_down", true) or (e is InputEventKey and e.pressed and e.physical_keycode == KEY_S):
		sel = (sel + 1) % n
	elif e.is_action_pressed("ui_up", true) or (e is InputEventKey and e.pressed and e.physical_keycode == KEY_W):
		sel = posmod(sel - 1, n)
	elif e.is_action_pressed("ui_accept"):
		buy()
	elif (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_R) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_X):
		buy_ammo()
	else:
		handled = false
	if handled:
		view._select(sel)
		get_viewport().set_input_as_handled()


func _process(delta):
	if not is_open:
		return
	if pivot != null:
		pivot.rotation.y += delta * 0.35
	if sel != shown_preview:
		_update_preview()
	if toast_t > 0.0:
		toast_t -= delta
	if view.last_signature != view.signature():
		view.refresh()
	view.update_feedback()
