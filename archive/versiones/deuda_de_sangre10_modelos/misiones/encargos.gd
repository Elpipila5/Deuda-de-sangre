extends RefCounted
## Diálogos iniciales proporcionados por el autor. Cierres de prueba.
## "voz": AudioStream importado; "indicacion": nota de interpretación, no hablada.
## Destinos variables y recintos: misiones/locaciones.gd. Los contactos permanecen aquí.
const ORDER = ["carnicero", "llaves", "zen"]
const DEFINITIONS = {
	"carnicero": {
		"nombre": "El Carnicero", "titulo": "Una deuda pendiente", "tipo": "ELIMINACIÓN",
		"color": Color("e3444b"), "recompensa": 800, "lugar": "Parque · acceso sur",
		"contacto": Vector3(-1.8, 0.08, 24),
		"intro": [
			{"habla": "carnicero", "plano": "general", "texto": "pendejo, el patrón quiere que te mande a matar a alguien, hazlo", "voz": ""},
			{"habla": "moisex", "plano": "moisex", "texto": "espera ¿Qué? Osea-", "voz": ""},
			{"habla": "carnicero", "plano": "contacto", "texto": "hazlo", "voz": ""},
			{"habla": "moisex", "plano": "moisex", "texto": "......bueno, lo haré", "voz": ""}],
		"outro": [
			{"habla":"moisex", "plano":"general", "texto":"El Cobrador ya no va a molestar.", "voz":""},
			{"habla":"carnicero", "plano":"contacto", "texto":"Entonces esa cuenta está saldada. Aquí tienes lo acordado.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Una deuda menos.", "voz":""}]
	},
	"llaves": {
		"nombre":"El Llaves", "titulo":"Cambio de dueño", "tipo":"ROBO DE AUTO",
		"color":Color("e8b65a"), "recompensa":900, "lugar":"Taller · al este del parque",
		"contacto":Vector3(51.5,0.08,-12), "entrega":Vector3(51,0.05,-18),
		"intro": [
			{"habla": "llaves", "plano": "general", "texto": "que onda moisés, oye, el jefe te quiere poner a chambear en chinga así que te pondré un encargo fácil, hay un carro viejo que el jefe quiere que robe para tunearlo", "voz": ""},
			{"habla": "moisex", "plano": "moisex", "texto": "eh? Pues, bueno, seguro puedo con eso, suena fácil", "voz": ""}],
		"outro": [
			{"habla":"llaves", "plano":"general", "texto":"Ese es. Y todavía tiene las cuatro ruedas. Vas mejorando.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Ahora sí, suelta lo mío.", "voz":""},
			{"habla":"llaves", "plano":"contacto", "texto":"Trato hecho. El resto lo arreglo yo.", "voz":""}]
	},
	"zen": {
		"nombre":"Zen", "titulo":"Paquetes perdidos", "tipo":"RECUPERACIÓN",
		"color":Color("69cfbb"), "recompensa":650, "lugar":"Parque · camino central",
		"contacto":Vector3(-1.8,0.08,9),
		"intro": [
			{"habla": "zen", "plano": "general", "texto": "que ooooooonda Moi, oye, este, ¿que te iba a decir? Ah, Simon, oye un wey se robó unos paquetes míos de droga, estoy muy ido para ir por ellos, ¿Jalas a ir por ellos?", "voz": "", "indicacion": "con voz relajada"},
			{"habla": "moisex", "plano": "moisex", "texto": "¿Que quieres que haga que?", "voz": ""},
			{"habla": "zen", "plano": "contacto", "texto": "ah, ¿El teléfono no funciona? Bueno, como te dije antes-", "voz": ""},
			{"habla": "moisex", "plano": "moisex", "texto": "olvídalo, si, lo haré", "voz": ""},
			{"habla": "zen", "plano": "contacto", "texto": "con madreeeeee, gracias Moi", "voz": ""}],
		"outro": [
			{"habla":"moisex", "plano":"general", "texto":"Ya recuperé tus paquetes.", "voz":""},
			{"habla":"zen", "plano":"contacto", "texto":"Con madre, Moi. Gracias por recuperarlos. Aquí está tu parte.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Avísame cuando tengas otro encargo.", "voz":""}]
	}
}
static func get_definition(id:String)->Dictionary:
	return DEFINITIONS.get(id,{}).duplicate(true)
static func actor_name(id:String)->String:
	return "Moisés" if id == "moisex" else str(DEFINITIONS.get(id,{}).get("nombre","Contacto"))
