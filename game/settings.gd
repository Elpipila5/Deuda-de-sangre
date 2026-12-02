extends RefCounted
## Ajustes del juego (se guardan en user://deuda_de_sangre.cfg)

const PATH = "user://deuda_de_sangre.cfg"
const Slots=preload("res://save_slots.gd")
static var SAVE_PATH="user://partidas/partida_1.cfg"
const MIN_BRIGHTNESS = 70
const MAX_BRIGHTNESS = 180

static var seen_opening = false

static var data = {
	"quality": 2,        # 0 Bajo, 1 Medio, 2 Alto, 3 Ultra, 4 Personalizado
	"fullscreen": false,
	"vsync": true,
	"brightness": 100,    # porcentaje de exposición del mundo 3D
	"render_scale": 1.0,
	"textures": 2,       # 0 Baja, 1 Media, 2 Alta, 3 Ultra (detalle de texturas y materiales)
	"draw_dist": 1600.0, # distancia de dibujado en metros
	"props_dist": 150.0, # distancia a la que se dibujan objetos pequeños (cajas, bancas, etc.)
	"msaa": 1,           # 0 No, 1 2x, 2 4x
	"fxaa": true,
	"shadows": 2,        # 0 No, 1 Medias, 2 Altas
	"shadow_dist": 220.0,
	"ssao": true,
	"ssil": false,
	"volfog": false,
	"cinematic": true,
	"fov": 75.0,
	"sens": 1.0,
	"pad_sens": 1.0,        # sensibilidad del stick derecho (mando)
	"pad_invert_y": false,  # invertir eje vertical del mando
	"pad_vibration": true,  # vibración del mando
	"cycle": false,
	"hour": 10.0,
	"weather": 5,        # 0 Soleado, 1 Atardecer, 2 Nublado, 3 Lluvioso, 4 Nevado, 5 Dinámico
	"weather_v11": true, # marca: el clima dinámico pasó a ser el predeterminado
	"traffic": 28,
	"population_streaming_v1": true,
	"crowd_v121": true,
	"peds": 60,
	"radio": true,
	"master": 0.8,
	"music": 0.6,
	"last_slot": 1,
	"mission_details_visible": true,
}


static func load_all():
	Slots.initialize()
	var cfg = ConfigFile.new()
	if cfg.load(PATH) != OK:
		select_slot(1)
		return
	for k in data.keys():
		if cfg.has_section_key("s", k):
			data[k] = cfg.get_value("s", k)
	data["brightness"] = clampi(int(cfg.get_value("s", "brightness", 100)), MIN_BRIGHTNESS, MAX_BRIGHTNESS)
	if not cfg.has_section_key("s", "weather_v11"):
		data["weather"] = 5   # una sola vez: pasa a clima dinámico aunque el ajuste viejo fuera otro
	if not cfg.has_section_key("s", "population_streaming_v1"):
		var old_traffic = [12, 18, 22, 28]
		var new_traffic = [14, 22, 28, 34]
		var preset = int(data["quality"])
		if preset in [0, 1, 2, 3] and int(data["traffic"]) == old_traffic[preset]:
			data["traffic"] = new_traffic[preset]
		else:
			data["traffic"] = mini(40, roundi(float(data["traffic"]) * 1.25))
	if not cfg.has_section_key("s", "crowd_v121"):
		data["peds"] = mini(int(data["peds"]), 60)   # una sola vez: menos peatones para cuidar los FPS del centro
	select_slot(clampi(int(data.get("last_slot",1)),1,Slots.COUNT))


static func apply_brightness(environment: Environment) -> void:
	if environment != null:
		environment.tonemap_exposure = float(data["brightness"]) / 100.0


static func save():
	var cfg = ConfigFile.new()
	for k in data.keys():
		cfg.set_value("s", k, data[k])
	cfg.save(PATH)


static func apply_preset(q: int):
	data["quality"] = q
	if q == 0:
		data.merge({"msaa": 0, "fxaa": false, "shadows": 1, "shadow_dist": 70.0, "ssao": false, "ssil": false, "volfog": false, "cinematic": false, "render_scale": 0.75,
			"textures": 0, "draw_dist": 700.0, "props_dist": 70.0, "traffic": 14, "peds": 36}, true)
	elif q == 1:
		data.merge({"msaa": 0, "fxaa": true, "shadows": 1, "shadow_dist": 120.0, "ssao": false, "ssil": false, "volfog": false, "cinematic": true, "render_scale": 0.9,
			"textures": 1, "draw_dist": 1100.0, "props_dist": 100.0, "traffic": 22, "peds": 48}, true)
	elif q == 2:
		data.merge({"msaa": 1, "fxaa": true, "shadows": 2, "shadow_dist": 220.0, "ssao": true, "ssil": false, "volfog": false, "cinematic": true, "render_scale": 1.0,
			"textures": 2, "draw_dist": 1700.0, "props_dist": 150.0, "traffic": 28, "peds": 60}, true)
	elif q == 3:
		data.merge({"msaa": 2, "fxaa": true, "shadows": 2, "shadow_dist": 320.0, "ssao": true, "ssil": true, "volfog": true, "cinematic": true, "render_scale": 1.0,
			"textures": 3, "draw_dist": 3000.0, "props_dist": 260.0, "traffic": 34, "peds": 80}, true)


static func has_save() -> bool:
	return Slots.first_saved()>0

static func select_slot(slot:int):
	Slots.active_slot=clampi(slot,1,Slots.COUNT)
	SAVE_PATH=Slots.path_for(Slots.active_slot)
	data["last_slot"]=Slots.active_slot
