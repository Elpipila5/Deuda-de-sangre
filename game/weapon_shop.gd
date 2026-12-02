extends CanvasLayer
## Armería. Empiezas solo con la pistola; con el dinero que ganas compras armas y munición.
## Se abre en el punto naranja frente al mostrador (F / Y). Pausa el juego mientras está abierta.
## Mando: D-pad / LS elegir · A comprar o equipar · X munición · B cerrar
## Teclado: ↑↓ / W S elegir · ENTER comprar o equipar · R munición · ESC cerrar (o clic con el ratón)

const Hints = preload("res://input_hints.gd")
const Models = preload("res://supply_models.gd")
const Settings = preload("res://settings.gd")
const GunLoader = preload("res://gun_loader.gd")
const ARMOR_PRICE = 80
const GUN_DIR = "res://guns/obj_mtl/"

# Mismo orden que Player.WEAPONS
const CATALOG = [
	{"price": 0, "ammo_price": 25, "ammo_pack": 24, "desc": "Tu arma inicial. Fiable, precisa y barata de recargar."},
	{"price": 900, "ammo_price": 35, "ammo_pack": 18, "desc": "Revólver de gran calibre: lento, pero cada bala hace mucho daño."},
	{"price": 1500, "ammo_price": 45, "ammo_pack": 96, "desc": "Cadencia altísima a corta distancia. Gasta munición rápido."},
	{"price": 2500, "ammo_price": 50, "ammo_pack": 90, "desc": "Subfusil equilibrado, ideal para tiroteos en la ciudad."},
	{"price": 3800, "ammo_price": 55, "ammo_pack": 90, "desc": "Versión mejorada del MP5: más daño y mejor precisión."},
	{"price": 3000, "ammo_price": 45, "ammo_pack": 18, "desc": "Devastadora a corta distancia. Dispara 9 perdigones por tiro."},
	{"price": 5500, "ammo_price": 60, "ammo_pack": 15, "desc": "Un disparo, una baja. Apunta para usar la mira telescópica."},
	{"price": 9000, "ammo_price": 120, "ammo_pack": 4, "desc": "Lanzacohetes RPG-7. Apunta a un vehículo: el cuadrado lo fija y el cohete lo persigue."},
	{"price": 1200, "ammo_price": 30, "ammo_pack": 34, "desc": "Pistola Beretta de 17 tiros. Rápida, precisa y cómoda de recargar."},
	{"price": 3200, "ammo_price": 50, "ammo_pack": 90, "desc": "Subfusil Beretta PMX: compacto, 30 balas y mucha cadencia."},
	{"price": 4800, "ammo_price": 70, "ammo_pack": 60, "desc": "Fusil de asalto clásico. Daño alto y gran alcance en ráfagas."},
	{"price": 6800, "ammo_price": 70, "ammo_pack": 15, "desc": "Rifle de cerrojo lineal. Apuntas por encima del arma, sin mira de francotirador."},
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
var preview_viewport: SubViewport


class ShopView extends Control:
	const Hints = preload("res://input_hints.gd")
	var shop
	var hover_key = ""

	func _stats(w) -> Array:
		var total = float(w["dmg"]) * float(w["pellets"])
		var rate_s = 1.0 / float(w["rate"])
		var acc = clampf(1.0 - float(w["spread"]) / 0.07 * 0.9, 0.05, 1.0)
		if w.get("rocket", false):
			return [["Daño", 1.0, "Explosivo"], ["Cadencia", clampf(rate_s / 18.0, 0.0, 1.0), "%.1f/s" % rate_s], ["Precisión", 0.6, "Guiado"], ["Alcance", 0.75, "Largo"]]
		return [
			["Daño", clampf(total / 160.0, 0.04, 1.0), "%d" % int(total)],
			["Cadencia", clampf(rate_s / 18.0, 0.04, 1.0), "%.1f/s" % rate_s],
			["Precisión", acc, "%d%%" % int(acc * 100.0)],
			["Alcance", clampf(float(w["range"]) / 800.0, 0.08, 1.0), "%d m" % int(w["range"])],
		]

	func row_rect(i: int) -> Rect2:
		return Rect2(24, 92 + i * 36, 400, 33)

	func buy_rect() -> Rect2:
		return Rect2(450, 520, 290, 52)

	func ammo_rect() -> Rect2:
		return Rect2(752, 520, 150, 52)

	func close_rect() -> Rect2:
		return Rect2(914, 520, 102, 52)

	func _gui_input(e):
		if e is InputEventMouseMotion:
			var key = ""
			for i in shop.item_count():
				if row_rect(i).has_point(e.position): key = "weapon:" + str(i)
			if buy_rect().has_point(e.position): key = "buy"
			elif ammo_rect().has_point(e.position): key = "ammo"
			elif close_rect().has_point(e.position): key = "close"
			if key != hover_key:
				hover_key = key
				if not key.is_empty(): shop.game.menu._play_hover(self)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var n = shop.item_count()
			for i in n:
				if row_rect(i).has_point(e.position):
					shop.sel = i
					if e.double_click:
						shop.buy()
					return
			if buy_rect().has_point(e.position):
				shop.buy()
			elif ammo_rect().has_point(e.position):
				shop.buy_ammo()
			elif close_rect().has_point(e.position):
				shop.close()

	func _btn(r: Rect2, col: Color, action: String, text: String, dim := false):
		var font = ThemeDB.fallback_font
		var sb = StyleBoxFlat.new()
		sb.bg_color = col if not dim else col.darkened(0.55)
		sb.set_corner_radius_all(6)
		draw_style_box(sb, r)
		var gw = Hints.glyph_mode(self, font, action, "auto", r.position + Vector2(10, (r.size.y - 26.0) * 0.5), 26.0)
		draw_string(font, r.position + Vector2(gw + 20.0, r.size.y * 0.5 + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - gw - 28.0, 19, Color(1, 1, 1, 0.95 if not dim else 0.55))

	func _draw():
		var g = shop.game
		var p = g.player
		var font = ThemeDB.fallback_font
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.05, 0.08, 0.96)
		sb.border_width_top = 5
		sb.border_color = Color(1.0, 0.5, 0.15)
		sb.set_corner_radius_all(8)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		draw_string(font, Vector2(24, 62), "ARMERÍA", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1.0, 0.6, 0.2))
		draw_string(font, Vector2(size.x - 300, 60), "$" + str(g.money), HORIZONTAL_ALIGNMENT_RIGHT, 276, 36, Color(0.45, 1.0, 0.45))
		# lista de armas
		for i in p.WEAPONS.size():
			var r = row_rect(i)
			var w = p.WEAPONS[i]
			var cat = shop.CATALOG[i]
			var own = p.owned[i]
			var isel = (i == shop.sel)
			var rs = StyleBoxFlat.new()
			rs.bg_color = Color(1.0, 0.6, 0.15, 0.95) if isel else Color(0.12, 0.13, 0.17, 0.92)
			rs.set_corner_radius_all(5)
			draw_style_box(rs, r)
			var tc = Color(0.05, 0.05, 0.05) if isel else Color(1, 1, 1, 0.95)
			draw_string(font, r.position + Vector2(14, 24), str(w["name"]), HORIZONTAL_ALIGNMENT_LEFT, 240, 20, tc)
			if own:
				var tag = ("EQUIPADA" if i == p.cur and p.weapon_equipped else "TUYA") + " · " + str(p.weapon_slot(i))
				draw_string(font, r.position + Vector2(150, 24), tag, HORIZONTAL_ALIGNMENT_RIGHT, 236, 16, Color(0.1, 0.45, 0.15) if isel else Color(0.5, 1.0, 0.55))
			else:
				var afford = g.money >= int(cat["price"])
				var pc = Color(0.05, 0.05, 0.05) if isel else (Color(0.5, 1.0, 0.55) if afford else Color(1.0, 0.45, 0.4))
				draw_string(font, r.position + Vector2(150, 24), "$" + str(int(cat["price"])), HORIZONTAL_ALIGNMENT_RIGHT, 236, 20, pc)
		var armor_row = row_rect(p.WEAPONS.size())
		var armor_style = StyleBoxFlat.new()
		armor_style.bg_color = Color("b7a76a") if shop.is_armor() else Color("1d2937")
		armor_style.set_corner_radius_all(5)
		draw_style_box(armor_style,armor_row)
		draw_string(font,armor_row.position+Vector2(14,23),"Chaleco · 100 escudo",HORIZONTAL_ALIGNMENT_LEFT,270,19,Color("18202a") if shop.is_armor() else Color.WHITE)
		draw_string(font,armor_row.position+Vector2(300,30),"$80",HORIZONTAL_ALIGNMENT_RIGHT,86,21,Color("18202a") if shop.is_armor() else Color("8fe3ba"))
		if shop.is_armor():
			_draw_armor(font,p)
			return
		# detalle del arma elegida
		var ws = p.WEAPONS[shop.sel]
		var cs = shop.CATALOG[shop.sel]
		var owns = p.owned[shop.sel]
		draw_string(font, Vector2(450, 86), str(ws["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		var st = _stats(ws)
		for k in st.size():
			var y = 330.0 + k * 30.0
			draw_string(font, Vector2(450, y + 14), st[k][0], HORIZONTAL_ALIGNMENT_LEFT, 120, 17, Color(1, 1, 1, 0.8))
			draw_rect(Rect2(570, y, 300, 16), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(570, y, 300.0 * st[k][1], 16), Color(1.0, 0.6, 0.15))
			draw_string(font, Vector2(880, y + 14), st[k][2], HORIZONTAL_ALIGNMENT_LEFT, 130, 17, Color(1, 0.9, 0.6))
		var info = "Cargador %d" % int(ws["mag"])
		if owns:
			info += "   ·   Munición: %d en cargador + %d de reserva (máx. %d)" % [p.mag[shop.sel], p.res[shop.sel], p.ammo_capacity(shop.sel)]
		draw_string(font, Vector2(450, 462), info, HORIZONTAL_ALIGNMENT_LEFT, 570, 15, Color(1, 1, 1, 0.7))
		draw_multiline_string(font, Vector2(450, 486), str(cs["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 570, 16, 2, Color(1, 1, 1, 0.55))
		# botones
		var price = int(cs["price"])
		var buy_txt = "COMPRAR  $%d" % price
		var buy_col = Color(0.2, 0.55, 0.25)
		var buy_dim = false
		if owns:
			if shop.sel == p.cur and p.weapon_equipped:
				buy_txt = "EQUIPADA"
				buy_dim = true
			else:
				buy_txt = "EQUIPAR"
				buy_col = Color(0.2, 0.4, 0.7)
		elif g.money < price:
			buy_dim = true
		_btn(buy_rect(), buy_col, "confirm", buy_txt, buy_dim)
		var ammo_dim = (not owns) or p.res[shop.sel] >= p.ammo_capacity(shop.sel) or g.money < shop.ammo_cost()
		_btn(ammo_rect(), Color(0.55, 0.4, 0.15), "ammo", "BALAS $%d" % shop.ammo_cost(), ammo_dim)
		_btn(close_rect(), Color(0.4, 0.2, 0.2), "back", "SALIR")
		if shop.toast_t > 0.0:
			var tcol = Color(0.5, 1.0, 0.55) if shop.toast_ok else Color(1.0, 0.5, 0.45)
			draw_string(font, Vector2(24, 586), shop.toast, HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 20, tcol)
		else:
			var nav = Hints.lab("nav") + "  elegir arma"
			draw_string(font, Vector2(24, 586), nav, HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 16, Color(1, 1, 1, 0.45))

	func _draw_armor(font, p):
		draw_string(font,Vector2(450,86),"PROTECCIÓN PERSONAL",HORIZONTAL_ALIGNMENT_LEFT,550,27,Color.WHITE)
		draw_string(font,Vector2(450,350),"Chaleco blindado",HORIZONTAL_ALIGNMENT_LEFT,540,30,Color("a9d3f4"))
		draw_string(font,Vector2(450,389),"Escudo actual: %d / 100" % int(p.armor),HORIZONTAL_ALIGNMENT_LEFT,540,21,Color.WHITE)
		draw_multiline_string(font,Vector2(450,432),"Repone el chaleco hasta 100 puntos de escudo.\nNo ocupa un espacio de arma.",HORIZONTAL_ALIGNMENT_LEFT,550,19,3,Color("b5c1cf"))
		_btn(buy_rect(),Color("336581"),"confirm","CHALECO $80",p.armor >= 100.0 or shop.game.money < 80)
		_btn(close_rect(),Color(0.4,0.2,0.2),"back","SALIR")
		if shop.toast_t > 0.0: draw_string(font,Vector2(24,586),shop.toast,HORIZONTAL_ALIGNMENT_LEFT,size.x-48,20,Color("8de3b3") if shop.toast_ok else Color("f79d8d"))

func item_count() -> int: return game.player.WEAPONS.size()+1
func is_armor() -> bool: return sel == game.player.WEAPONS.size()
func ammo_cost() -> int:
	if is_armor(): return 0
	var pack = int(CATALOG[sel]["ammo_pack"])
	var amount = mini(pack,maxi(0,game.player.ammo_capacity(sel)-int(game.player.res[sel])))
	return ceili(float(CATALOG[sel]["ammo_price"])*float(amount)/float(pack))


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
	view.mouse_exited.connect(func(): view.hover_key = "")
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(view)
	view.anchor_left = 0.5
	view.anchor_right = 0.5
	view.anchor_top = 0.5
	view.anchor_bottom = 0.5
	view.offset_left = -520
	view.offset_right = 520
	view.offset_top = -300
	view.offset_bottom = 300
	_build_preview()
	sfx = AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx)


func _build_preview():
	var vpc = SubViewportContainer.new()
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(vpc)
	vpc.position = Vector2(450, 100)
	vpc.size = Vector2(560, 210)
	var vp = SubViewport.new()
	preview_viewport = vp
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(560, 210)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vpc.add_child(vp)
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.65, 0.7)
	env.ambient_light_energy = 1.0
	var we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam = Camera3D.new()
	cam.fov = 32.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.25, 2.8), Vector3.ZERO, Vector3.UP)
	var light = DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees = Vector3(-35, 40, 0)
	pivot = Node3D.new()
	vp.add_child(pivot)


func _update_preview():
	shown_preview = sel
	for c in pivot.get_children():
		c.queue_free()
	var pl = game.player
	if is_armor():
		var armor = Models.make("armor",1.05)
		armor.visibility_range_end = 0
		pivot.add_child(armor)
		return
	var w = pl.WEAPONS[sel]
	if w.get("glb", false):
		var scene = GunLoader.make(str(w["model"]), false)
		if scene != null:
			var box: AABB = GunLoader.bounds(scene)
			var sc2 = 1.5 / maxf(maxf(box.size.x, maxf(box.size.y, box.size.z)), 0.01)
			scene.scale = Vector3.ONE * sc2
			scene.position = -(box.position + box.size * 0.5) * sc2
			pivot.add_child(scene)
			return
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


func open():
	if is_open:
		return
	is_open = true
	visible = true
	sel = game.player.cur
	toast = ""
	toast_t = 0.0
	game.player.close_wheel()
	_update_preview()
	view.hover_key = ""
	Settings.apply_brightness(preview_viewport.find_world_3d().environment)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close():
	if not is_open:
		return
	is_open = false
	visible = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _say(text: String, ok: bool):
	toast = text
	toast_ok = ok
	toast_t = 3.0
	if game.sounds.has("pickup") and sfx != null:
		sfx.stream = game.sounds["pickup"] if ok else game.sounds["crash"]
		sfx.volume_db = -4.0
		sfx.play()


func buy():
	if is_armor():
		buy_armor()
		return
	var p = game.player
	var cat = CATALOG[sel]
	var w = p.WEAPONS[sel]
	if p.owned[sel]:
		if sel == p.cur and p.weapon_equipped:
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
	_say("¡Compraste %s! (-$%d) · Espacio %d · Selecciona EQUIPAR para usarla" % [w["name"], price, p.weapon_slot(sel)], true)


func buy_armor():
	var p = game.player
	if p.armor >= 100.0:
		_say("Ya tienes el chaleco completo. No se cobró nada.",false)
		return
	if game.money < ARMOR_PRICE:
		_say("Necesitas $80 para un chaleco.",false)
		return
	game.money -= ARMOR_PRICE
	p.add_armor(100.0)
	_say("Chaleco completo · Escudo 100/100 · -$80",true)


func buy_ammo():
	if is_armor():
		_say("Elige un arma para comprar su munición.",false)
		return
	var p = game.player
	var cat = CATALOG[sel]
	var w = p.WEAPONS[sel]
	if not p.owned[sel]:
		_say("Primero compra esta arma", false)
		return
	var cap = p.ammo_capacity(sel)
	if p.res[sel] >= cap:
		_say("Ya llevas la munición máxima de esta arma", false)
		return
	var price = ammo_cost()
	if game.money < price:
		_say("No te alcanza para munición ($%d)" % price, false)
		return
	game.money -= price
	var actual = p.add_ammo_to(sel,int(cat["ammo_pack"]))
	_say("+%d munición para %s (-$%d)" % [actual, w["name"], price], true)


func _input(e):
	if not is_open:
		return
	var n = item_count()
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
		get_viewport().set_input_as_handled()


func _process(delta):
	if not is_open:
		return
	if pivot != null:
		pivot.rotation.y += delta * 0.9
	if sel != shown_preview:
		_update_preview()
	if toast_t > 0.0:
		toast_t -= delta
	view.queue_redraw()
