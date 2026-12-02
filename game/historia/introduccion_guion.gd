extends RefCounted
## Adaptación de «Acto I · Sobrevivir»: montaje previo a los encargos jugables.
const COLOR=Color("dcb878")
const OPENING="La ciudad despierta. En las afueras, otro turno empieza."
const NAMES={"moises":"Moisés","alejandro":"Alejandro","natalia":"Natalia","armando":"Armando","luis":"Luis","conocido":"Viejo conocido","encargado":"Encargado del taller","maton":"Integrante de los Necios","llaves":"El Llaves","zen":"Zen","carnicero":"El Carnicero","relato":"Sobrevivir"}
const STEPS=["turno","cena","conocido","auto","entrega","despensa","base","plaza"]
const TITLES={"turno":"Misma basura","cena":"Sobrevivir","conocido":"Una oportunidad","auto":"El primer encargo","entrega":"El taller","despensa":"La mañana siguiente","base":"Los Necios","plaza":"Tu primer contacto"}
const LINES={
	"turno":[
		["moises","Mismo día, misma basura."],
		["relato","Otro turno como recolector termina. Moisés vuelve a casa con lo justo para el día.","moises"]],
	"cena":[
		["armando","Qué onda, carnal. ¿Cómo te fue hoy?"],
		["luis","¡Hermano! Qué onda."],
		["moises","Lo mismo de siempre. Ese trabajo apenas alcanza para pasar el día."],
		["natalia","Todo trabajo es digno, hijo. Nos ayuda a vivir otro día."],
		["moises","Sobrevivir, mamá, no vivir. Merecemos más."],
		["alejandro","Debiste seguir estudiando. Todavía podemos ahorrar para la prepa."],
		["moises","Mejor guarden ese dinero para Luis. Él sí es muy listo."],
		["relato","Después de cenar, Moisés sale a caminar por el barrio.","moises"]],
	"conocido":[
		["conocido","¡Moi! Cuánto tiempo. ¿Cómo te ha ido?"],
		["moises","Aquí, trabajando de lo que salga. ¿Y tú? Te ves bien."],
		["conocido","Ventajas de la chamba. Trabajo para los Necios."],
		["moises","¿La banda que controla la ciudad?"],
		["conocido","Los mismos. Pagan bien. Si quieres, hay un encargo sencillo: llevar un carro a un taller."],
		["moises","¿Y cuánto pagan por eso?"],
		["conocido","Como tres mil. Te presento al encargado; el carro está aquí cerca."],
		["moises","Eso es más de lo que gano en una semana... Solo es llevar un carro. No será nada malo, ¿no?"]],
	"auto":[
		["encargado","¿Tú eres el nuevo que viene por el trabajo del carro?"],
		["moises","Sí. Me dijeron que había que llevarlo al taller."],
		["encargado","Es este. Déjalo en la entrada y te pago al llegar.","auto"],
		["moises","Está bien. Vamos a hacerlo."]],
	"entrega":[
		["relato","Moisés entrega el auto en el taller. Su primer encargo para los Necios está hecho.","auto"],
		["encargado","Buen trabajo. Aquí están los tres mil. Mañana te presentamos con los que dan los encargos."],
		["moises","¿Tres mil por esto? Claro que vuelvo."]],
	"despensa":[
		["alejandro","¿Y toda esta comida? ¿De dónde sacaste tanto dinero?"],
		["moises","Conseguí una chamba en un taller. Ya pagué la comida y las cuentas."],
		["alejandro","No te vayas a meter en cosas malas. Ten cuidado, hijo."],
		["moises","Me fue bien. Hoy me van a presentar con los demás."]],
	"base":[
		["maton","Estos son los tres que reparten el trabajo. Solo ellos hablan directamente con el jefe."],
		["maton","El Llaves se encarga de los carros y las motos.","llaves"],
		["llaves","Si sabes manejar y traer lo que te pido, nos vamos a entender."],
		["maton","Zen lleva los paquetes, el alcohol y el tabaco.","zen"],
		["zen","Qué onda, Moi. Cuando quieras una chamba, me buscas."],
		["maton","Y El Carnicero se encarga de la seguridad.","carnicero"],
		["carnicero","Cumple tus encargos y no habrá problemas."],
		["maton","Los encuentras en la plaza y en el taller que está al este. Empieza hablando con El Llaves."]],
	"plaza":[
		["moises","Aquí empieza todo. Voy a buscar a El Llaves."],
		["relato","El Llaves está en el taller al este de la plaza. Sigue su marcador y acércate para hablar. Zen y El Carnicero también tienen encargos disponibles.","moises"]]
}
