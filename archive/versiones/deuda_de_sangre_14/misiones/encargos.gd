extends RefCounted
## Diálogos iniciales proporcionados por el autor. Cierres de prueba.
## "voz": AudioStream importado; "indicacion": nota de interpretación, no hablada.
## Destinos variables y recintos: misiones/locaciones.gd. Los contactos permanecen aquí.
const ORDER = ["carnicero", "llaves", "zen"]
const DEFINITIONS = {
	"carnicero": {
		"nombre": "El Carnicero", "titulo": "Una deuda pendiente", "tipo": "ELIMINACIÓN",
		"color": Color("e3444b"), "recompensa": 2000, "lugar": "Parque · acceso sur",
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
		"color":Color("e8b65a"), "recompensa":2200, "lugar":"Taller · al este del parque",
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
		"color":Color("69cfbb"), "recompensa":1800, "lugar":"Parque · camino central",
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
# Nuevos encargos opcionales: se conservan los tres guiones originales.
# Dialogos nuevos provisionales basados en las ideas del guionista; voces por incorporar.
const VARIANTS = {
	"zen": {
		"id": "ultimo_envio", "titulo": "Última salida", "tipo": "ENTREGA CONTRARRELOJ", "recompensa": 3500,
		"resumen": "Roba el camión con la droga, estaciónalo en la calle y habla con el contacto antes de su salida.",
		"limite_segundos": 210.0, "entrega": Vector3(1.8, 0.08, -24),
		"estacionamiento": Vector3(12.0,0.06,-34.0),
		"intro": [
			{"habla":"zen", "plano":"general", "texto":"Moi, ahora sí necesito que le pises. Mi contacto sale de la ciudad en tres minutos y medio. La droga está en un camión que nos robaron.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"¿Y hasta ahorita me dices? ¿Dónde los tienen?", "voz":""},
			{"habla":"zen", "plano":"contacto", "texto":"En el depósito marcado, dentro de un camión militar con capota. Hay seis guardias. Despeja la zona, roba el camión y estaciónalo en el cajón marcado de la calle, frente al acceso norte del parque.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Voy por ellos. Dile que me espere.", "voz":""},
			{"habla":"zen", "plano":"contacto", "texto":"Eso intento, Moi. El reloj corre en cuanto salgamos de aquí. No destruyas el camión. Cuando lo estaciones, baja y habla con él para entregar. No hace falta meter el camión al parque.", "voz":""}],
		"outro": [
			{"habla":"moisex", "plano":"general", "texto":"Le entregué todo antes de que se fuera. La próxima avisa con tiempo.", "voz":""},
			{"habla":"zen", "plano":"contacto", "texto":"Con madre, Moi. Hasta me mandó mensaje. Aquí va tu pago, con extra por la carrera.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Ese extra sí te lo cobro.", "voz":""}]
	},
	"llaves": {
		"id": "sin_foto", "titulo": "Sin foto, con pistas", "tipo": "ROBO CON PISTAS", "recompensa": 3200,
		"resumen": "Busca entre tres autos usando el color y la carrocería; compruébalo en el taller.",
		"intro": [
			{"habla":"llaves", "plano":"general", "texto":"Moi, tengo otro carro para recoger... pero perdí la foto que me mandó el patrón.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"¿Y se supone que adivine cuál es?", "voz":""},
			{"habla":"llaves", "plano":"contacto", "texto":"Tampoco tanto. Me acuerdo de dos cosas: es {color} y la carrocería es {carroceria}. En el patio hay tres candidatos.", "voz":""},
			{"habla":"llaves", "plano":"detalle", "texto":"Las llaves están dentro de la casa. Revisa bien los autos: unos se parecen en el color y otros en la forma. Tráeme el que cumpla las dos pistas.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Va. Y si me equivoco, me lo dices antes de desarmarlo.", "voz":""},
			{"habla":"llaves", "plano":"contacto", "texto":"Eso sí. Lo revisamos aquí en el taller; si no es, vuelves por otro.", "voz":""}],
		"outro": [
			{"habla":"llaves", "plano":"general", "texto":"Ahora sí: coincide con lo que pidió el patrón. Color y carrocería, los dos.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"La próxima guarda la foto, no nada más el chisme.", "voz":""},
			{"habla":"llaves", "plano":"contacto", "texto":"Ya, ya. Aquí está lo tuyo. Bien trabajado.", "voz":""}]
	},
	"carnicero": {
		"id": "lista_negra", "titulo": "La lista completa", "tipo": "ELIMINACIÓN MÚLTIPLE", "recompensa": 5000,
		"resumen": "Elimina a tres objetivos repartidos entre tres refugios, en el orden que prefieras.",
		"intro": [
			{"habla":"carnicero", "plano":"general", "texto":"Esta vez no es uno. Son tres: El Cobrador, La Sombra y El Contador. El patrón quiere cerrar la cuenta completa.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Tres nombres, tres problemas. ¿Están juntos?", "voz":""},
			{"habla":"carnicero", "plano":"contacto", "texto":"Se separaron: uno está en el refugio del norte, otro en La Herradura y otro en el escondite del este. Cada uno tiene escoltas. Tú decides el orden; no vuelvas dejando a uno vivo.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Entendido. Cuando termine con los tres, vuelvo.", "voz":""}],
		"outro": [
			{"habla":"moisex", "plano":"general", "texto":"Los tres están fuera. La lista está completa.", "voz":""},
			{"habla":"carnicero", "plano":"contacto", "texto":"Así se trabaja. Aquí tienes el pago por los tres.", "voz":""},
			{"habla":"moisex", "plano":"moisex", "texto":"Ahora sí quedó saldada esa cuenta.", "voz":""}]
	}
}

static func valid_variant(id:String,variant:String)->bool:
	return variant=="clasica" or (VARIANTS.has(id) and variant==VARIANTS[id]["id"])

static func get_definition(id:String,variant:String="clasica",context:Dictionary={})->Dictionary:
	var result:Dictionary=DEFINITIONS.get(id,{}).duplicate(true)
	if result.is_empty():return result
	if variant!="clasica" and valid_variant(id,variant):result.merge(VARIANTS[id].duplicate(true),true)
	for part in ["intro","outro"]:
		for line in result[part]:
			for token in ["color","carroceria"]:
				line["texto"]=str(line["texto"]).replace("{"+token+"}",str(context.get(token,"desconocido")))
	return result

static func actor_name(id:String)->String:
	return "Moisés" if id=="moisex" else str(DEFINITIONS.get(id,{}).get("nombre","Contacto"))
