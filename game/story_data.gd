extends RefCounted
## DATOS DE LA HISTORIA: reparto y diálogos de todas las cinemáticas.
## Aquí puedes cambiar nombres, textos, modelos y decisiones sin tocar el código del juego.
##
## Formato de cada "beat" (paso de la cinemática):
##   L(quien, texto)                        -> línea de diálogo (se avanza con ESPACIO / clic)
##   L(quien, texto, cam, [anim])           -> con encuadre de cámara y animación opcional
##   C(pregunta, [opcion, opcion, ...])     -> decisión interactiva (teclas 1-3 o clic)
##   O(texto, efectos, [beats])             -> opción de una decisión (efectos + respuesta)
##   B({...})                               -> beat suelto (cam, wait, anim, fx, flag...)
##
## Encuadres (cam): "wide", "two", "top", "orbit", "close:ID", "over:ID", "low:ID"
##   (ID = id del personaje: moisex, tornillo, mariana...)
## Efectos (fx): "money", "heat", "armor", "ammo", "flag" (cadena) -> se guardan como decisiones.
## Condiciones en un beat: "if": "flag"  /  "ifnot": "flag".


static func cast() -> Dictionary:
	return {
		"moisex": {"name": "Moisex", "file": "moisex.glb", "color": Color(1.0, 0.83, 0.25)},
		"mariana": {"name": "Mariana", "file": "mariana anivatins v3.glb", "color": Color(0.35, 0.9, 1.0)},
		"tornillo": {"name": "Don Tornillo", "file": "tornillo.glb", "color": Color(1.0, 0.6, 0.15)},
		"cholo": {"name": "El Cholo", "file": "personaje 1.glb", "color": Color(1.0, 0.3, 0.3)},
		"sombra": {"name": "La Sombra", "file": "personaje 2.glb", "color": Color(0.8, 0.5, 1.0)},
		"riven": {"name": "La Riven", "file": "npc gangsta woman.glb", "color": Color(1.0, 0.45, 0.7)},
		"deudor": {"name": "Deudor", "file": "npc men.glb", "color": Color(0.85, 0.85, 0.85)},
		"mama": {"name": "Mamá", "file": "Moisex mom.glb", "color": Color(1.0, 0.75, 0.8)},
		"papa": {"name": "Papá", "file": "Moisex dad.glb", "color": Color(0.7, 0.85, 1.0)},
		"gigante": {"name": "El Gigante", "file": "animations tall childbase.glb", "color": Color(0.9, 0.9, 0.5)},
	}


# ------------------------------------------------------------------ helpers
static func L(who: String, text: String, cam := "", anim := []) -> Dictionary:
	return {"who": who, "text": text, "cam": cam, "anim": anim}


static func C(prompt: String, opts: Array) -> Dictionary:
	return {"choice": opts, "prompt": prompt}


static func O(text: String, fx := {}, then := []) -> Dictionary:
	return {"text": text, "fx": fx, "then": then}


static func B(d: Dictionary) -> Dictionary:
	return d


static func beats(key: String) -> Array:
	match key:
		"m1_intro":
			return _m1_intro()
		"m1_done":
			return _m1_done()
		"m2_intro":
			return _m2_intro()
		"m2_boss":
			return _m2_boss()
		"m2_done":
			return _m2_done()
		"m3_intro":
			return _m3_intro()
		"m3_done":
			return _m3_done()
		"m4_intro":
			return _m4_intro()
		"m4_debtor_a":
			return _m4_debtor_a()
		"m4_debtor_b":
			return _m4_debtor_b()
		"m4_debtor_c":
			return _m4_debtor_c()
		"m4_done":
			return _m4_done()
		"m5_intro":
			return _m5_intro()
		"m5_wave3":
			return _m5_wave3()
		"m5_done":
			return _m5_done()
		"m6_intro":
			return _m6_intro()
		"m6_done":
			return _m6_done()
		"m7_intro":
			return _m7_intro()
		"m7_done":
			return _m7_done()
		"m8_intro":
			return _m8_intro()
		"m8_end_peace":
			return _m8_end_peace()
		"m8_end_blood":
			return _m8_end_blood()
	return []


# ------------------------------------------------------------------ MISIÓN 1 · El Primer Favor
static func _m1_intro() -> Array:
	return [
		B({"cam": "wide", "wait": 1.2}),
		L("tornillo", "Llegas tarde, Moisex. Pero llegas. Eso ya es más de lo que hizo tu padre.", "close:tornillo", ["fight pose", "idle"]),
		L("moisex", "Mi papá no está aquí para defenderse, Don Tornillo.", "over:tornillo"),
		L("tornillo", "Por eso estás tú. Aquí la deuda de sangre no se perdona: se hereda. Cincuenta mil, con intereses.", "low:tornillo"),
		C("¿Qué le respondes?", [
			O("Dígame qué hay que hacer.", {}, [
				L("tornillo", "Así me gusta. Obediente y sin llorar.", "close:tornillo"),
			]),
			O("Mi familia ya pagó de sobra.", {"flag": "desafio"}, [
				L("tornillo", "¿De sobra? Tienes agallas, muchacho. Te las voy a cobrar también.", "close:tornillo", ["fight pose"]),
			]),
			O("Páguemelo por adelantado. +$150", {"money": 150, "flag": "adelanto"}, [
				L("tornillo", "Ja. Toma. Pero el reloj ya corre y no te voy a esperar.", "two"),
			]),
		]),
		L("tornillo", "En la bodega del sur hay un paquete. Llévalo al punto verde antes de que se acabe el tiempo. No lo abras.", "close:tornillo"),
		L("moisex", "¿Y si la policía me para?", "over:tornillo"),
		L("tornillo", "Entonces corre. Y si no puedes correr... reza.", "low:tornillo"),
	]


static func _m1_done() -> Array:
	return [
		L("tornillo", "(Llamada) El paquete llegó completo. Quizá sí saliste a tu padre... en lo bueno.", "close:moisex"),
		L("moisex", "Cuarenta y nueve mil cuatrocientos más, Don Tornillo. ¿No?", "close:moisex"),
		L("tornillo", "(Llamada) Ja. Mariana te busca. Dice que tiene algo más 'limpio' para ti.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 2 · Trabajo Sucio
static func _m2_intro() -> Array:
	return [
		B({"cam": "two", "wait": 0.8}),
		L("mariana", "Moisex, por fin. Necesito que me escuches antes de disparar.", "close:mariana"),
		L("moisex", "Siempre dices lo mismo, Mariana.", "over:mariana"),
		L("mariana", "Porque siempre disparas primero. El Cholo controla el territorio rojo y tiene los libros de cuentas de Tornillo.", "close:mariana"),
		{"who": "mariana", "text": "Y ya se enteró de que le contestaste a Don Tornillo. Anda desconfiado... con razón.", "cam": "two", "anim": [], "if": "desafio"},
		L("mariana", "El Cholo está en su base rodeado de pandilleros. ¿Cómo quieres hacerlo?", "close:mariana"),
		C("¿Cómo entras?", [
			O("Por la puerta grande. A balazos. (+$300, más guardias)", {"flag": "m2_loud", "ammo": 1}, [
				L("mariana", "Ni modo. Llévate todas las balas que encuentres, y por favor no mueras.", "close:mariana"),
			]),
			O("Con cabeza: tú me guías. (menos guardias)", {"flag": "m2_quiet"}, [
				L("mariana", "Te marco la ruta. Son menos guardias, pero ojo con su gente de confianza.", "close:mariana"),
			]),
			O("Primero dame un chaleco. (+60 de armadura)", {"armor": 60}, [
				L("mariana", "Tómalo. Que no digan que no te cuido.", "two"),
			]),
		]),
		L("mariana", "El punto rojo es su ubicación. Y Moisex... regresa vivo, ¿sí?", "close:mariana", ["idle"]),
	]


static func _m2_boss() -> Array:
	return [
		B({"cam": "wide", "wait": 0.8}),
		L("cholo", "Mira nomás. El perrito de Tornillo vino hasta mi casa.", "low:cholo"),
		L("moisex", "Vengo por los libros, Cholo.", "over:cholo"),
		L("cholo", "¿Los libros? ¿Sabes qué dicen? Que tu papá nunca le debió nada a Tornillo. Era al revés.", "close:cholo", ["fight pose"]),
		L("moisex", "Mientes.", "close:moisex"),
		C("¿Qué le dices?", [
			O("¿Qué quieres decir con 'al revés'?", {"flag": "twist"}, [
				L("cholo", "Pregúntale a Tornillo por qué su socio, el de tu viejo, amaneció en el río. Ya basta de plática.", "close:cholo"),
			]),
			O("Cállate y pelea.", {"flag": "m2_hothead"}, [
				L("cholo", "Eso quería oír.", "low:cholo"),
			]),
			O("Un paso más y disparo.", {}, [
				L("cholo", "Ja, ja, ja. Atrevido. Me caes bien... qué lástima.", "close:cholo"),
			]),
		]),
		L("cholo", "¡Muchachos! ¡Háganlo polvo!", "low:cholo", ["pistol aim", "static aim", "idle"]),
	]


static func _m2_done() -> Array:
	return [
		L("mariana", "(Llamada) Lo lograste. Mandé a alguien por los libros del Cholo.", "close:moisex"),
		{"who": "mariana", "text": "(Llamada) Y lo que dijo el Cholo... Moisex, tengo las pruebas. Es cierto. Tienes que verlas.", "cam": "close:moisex", "anim": [], "if": "twist"},
		{"who": "mariana", "text": "(Llamada) Nos vemos pronto. Tornillo ya te tiene otro encargo, no lo hagas esperar.", "cam": "close:moisex", "anim": [], "ifnot": "twist"},
	]


# ------------------------------------------------------------------ MISIÓN 3 · Un Coche Prestado
static func _m3_intro() -> Array:
	return [
		B({"cam": "wide", "wait": 0.8}),
		L("tornillo", "Hay un deportivo rojo estacionado al sur. Es de un tipo que me debe más que tú.", "close:tornillo"),
		L("moisex", "¿Quiere que se lo robe?", "over:tornillo"),
		L("tornillo", "Quiero que me lo 'preste'. Lo traes al punto azul y a mí no me conoces.", "low:tornillo"),
		C("¿Qué dices?", [
			O("Hecho. Pero la policía va a ir detrás de mí.", {}, [
				L("tornillo", "Para eso tienes pies de chofer. Despístala o pasa por un taller.", "close:tornillo"),
			]),
			O("Esto no es parte de la deuda.", {"flag": "reclamo"}, [
				L("tornillo", "Todo es parte de la deuda. Todo, muchacho.", "close:tornillo", ["fight pose"]),
			]),
		]),
		L("tornillo", "Ah, y no lo rayes. Es un cliente importante.", "two"),
	]


static func _m3_done() -> Array:
	return [
		L("tornillo", "(Llamada) Ni un rasguño. ¿Ves? Cuando quieres, sí sirves.", "close:moisex"),
		L("moisex", "Esto empieza a no gustarme, Don Tornillo.", "close:moisex"),
		L("tornillo", "(Llamada) No tiene que gustarte. Tiene que pagarse.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 4 · Cobro de Deuda
static func _m4_intro() -> Array:
	return [
		B({"cam": "wide", "wait": 0.8}),
		L("tornillo", "Tres negocios del barrio me deben la cuota del mes. Tú vas a cobrar.", "close:tornillo"),
		L("moisex", "¿Y si no tienen?", "over:tornillo"),
		L("tornillo", "Tú decides cómo cobrar: amable, duro o ninguno. Pero yo me entero de todo.", "low:tornillo"),
		L("moisex", "Voy a ir con cuidado.", "close:moisex"),
		L("tornillo", "El punto amarillo en tu minimapa. Ve por ellos, uno por uno.", "two"),
	]


static func _m4_debtor_a() -> Array:
	return [
		B({"cam": "two", "wait": 0.5}),
		L("deudor", "¡Joven! Pase, pase. Don Chuy, el de los tacos. Ya sé a qué viene.", "close:deudor", ["walk with phone", "idle"]),
		L("deudor", "Este mes cayó poca gente, la lluvia, los precios... ya sabe cómo está.", "close:deudor"),
		C("¿Cómo cobras?", [
			O("Con amabilidad. Cobrar lo justo. (+$150)", {"money": 150}, [
				L("deudor", "Dios se lo pague, joven. Tome, y llévese unos tacos para el camino.", "close:deudor"),
			]),
			O("Amenazarlo. Quiero todo. (+$250, la policía se entera)", {"money": 250, "heat": 0.4, "flag": "duro"}, [
				L("deudor", "¡No, no! Ya... ya le doy todo. Por favor, no le haga daño a mi negocio.", "close:deudor"),
			]),
			O("Perdonar la cuota este mes. (+$0)", {"flag": "piedad"}, [
				L("deudor", "Joven... usted es un hombre de bien. No lo olvidaré.", "close:deudor"),
			]),
		]),
	]


static func _m4_debtor_b() -> Array:
	return [
		B({"cam": "two", "wait": 0.5}),
		L("deudor", "Tú eres el chavo de Tornillo. La estética está vacía, mira. Cero clientas.", "close:deudor"),
		L("deudor", "Tengo la mitad. La otra mitad... la tengo si me das una semana.", "close:deudor"),
		C("¿Cómo cobras?", [
			O("Llevarme la mitad y volver luego. (+$120)", {"money": 120}, [
				L("deudor", "Gracias. De verdad. Dile a Tornillo que la semana que entra le llevo el resto.", "close:deudor"),
			]),
			O("Exigir todo hoy. (+$250, la policía se entera)", {"money": 250, "heat": 0.4, "flag": "duro"}, [
				L("deudor", "¡Está bien! Está bien... lo saco de la caja. No me haga nada.", "close:deudor"),
			]),
			O("Dejarla en paz. (+$0)", {"flag": "piedad"}, [
				L("deudor", "No sé qué decir. Sé que Tornillo no perdona. Gracias.", "close:deudor"),
			]),
		]),
	]


static func _m4_debtor_c() -> Array:
	return [
		B({"cam": "two", "wait": 0.5}),
		L("deudor", "Moisex... ¿verdad? Yo conocí a tu padre. Trabajábamos juntos en el taller de Tornillo.", "close:deudor"),
		L("deudor", "No tengo el dinero. Y si te soy sincero, sé cosas de tu papá que te harían cambiar de opinión sobre todo esto.", "close:deudor"),
		C("¿Qué haces?", [
			O("Escuchar lo que sabe. (+$0)", {"flag": "twist"}, [
				L("deudor", "Tu viejo no murió por deber. Murió por saber. Pregúntale a Tornillo dónde estaba esa noche.", "close:deudor"),
				L("moisex", "...", "close:moisex"),
			]),
			O("Cobrarle y callarlo. (+$250, la policía se entera)", {"money": 250, "heat": 0.4, "flag": "duro"}, [
				L("deudor", "Está bien. Cobra. Pero la verdad no se paga con dinero, muchacho.", "close:deudor"),
			]),
			O("Dejarlo ir sin cobrar. (+$0)", {"flag": "piedad"}, [
				L("deudor", "Cuídate. Este barrio no es lo que parece.", "close:deudor"),
			]),
		]),
	]


static func _m4_done() -> Array:
	return [
		L("tornillo", "(Llamada) Los tres negocios me avisaron. Mmm... {resumen}", "close:moisex"),
		L("tornillo", "(Llamada) Te estás volviendo útil, Moisex. Eso me preocupa y me gusta a la vez.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 5 · La Emboscada
static func _m5_intro() -> Array:
	return [
		B({"cam": "two", "wait": 0.6}),
		L("mariana", "Moisex, mal momento: me llegó el aviso. Los rojos van a atacar este cruce con todo.", "close:mariana", ["idle large gun", "idle"]),
		L("moisex", "¿Cuántos?", "over:mariana"),
		L("mariana", "Tres oleadas. Y detrás de la tercera viene La Riven. Esa no se detiene con un tiro.", "close:mariana"),
		C("¿Qué plan tienes?", [
			O("Aguantamos aquí. Tú cúbreme, yo los espero. (+armadura 40)", {"armor": 40}, [
				L("mariana", "Siempre el valiente. Toma, protege ese pecho.", "two"),
			]),
			O("Los sorprendo antes de que lleguen. (+munición)", {"ammo": 1}, [
				L("mariana", "Municiones extra, entonces. Dispara y muévete.", "close:mariana"),
			]),
			O("Esto ya es cosa de Tornillo, no mía.", {"flag": "frio"}, [
				L("mariana", "Hoy no tienes opción. Haz tu parte o pierdes la zona.", "close:mariana"),
			]),
		]),
		L("mariana", "¡Ahí vienen! Mucha suerte, Moisex.", "wide"),
	]


static func _m5_wave3() -> Array:
	return [
		B({"cam": "wide", "wait": 0.6}),
		L("riven", "Qué bonito grupo. Tornillo te manda a morir y tú le haces caso.", "low:riven", ["fight pose", "idle"]),
		L("moisex", "Retírate, Riven. No quiero matar a una mujer.", "over:riven"),
		L("riven", "Ay, qué caballero. Ya me caíste bien. ¡Muchachos, a este lo quiero con los ojos abiertos!", "close:riven"),
	]


static func _m5_done() -> Array:
	return [
		L("mariana", "(Llamada) Dos de nuestros cayeron pero la zona sigue nuestra. Eres bueno, Moisex.", "close:moisex"),
		L("mariana", "(Llamada) Tengo algo especial: un helicóptero en el parque. Encuéntrame ahí cuando puedas.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 6 · Vuelo Nocturno
static func _m6_intro() -> Array:
	return [
		B({"cam": "wide", "wait": 0.8}),
		L("mariana", "Este paquete tiene que llegar a Los Pinos, la colonia del noreste. Por tierra es una trampa. Por aire, no.", "close:mariana"),
		L("moisex", "Nunca he volado uno.", "over:mariana"),
		L("mariana", "Espacio sube, Shift baja, WASD gira y avanza. Aterriza cerca de las casas y baja del helicóptero.", "two"),
		C("¿Qué dices?", [
			O("Suena fácil. Voy.", {}, [
				L("mariana", "Eso mismo dijo el último piloto. Ja. Es broma. Creo.", "close:mariana"),
			]),
			O("¿Qué hay en el paquete?", {"flag": "pregunto"}, [
				L("mariana", "Pruebas. Lo que el Cholo dijo y algo más. Si cae en manos de Tornillo, nos entierran.", "close:mariana"),
			]),
		]),
		L("mariana", "Sube al helicóptero y vuela hasta el punto morado, Moisex.", "wide"),
	]


static func _m6_done() -> Array:
	return [
		L("mariana", "(Llamada) El paquete llegó. Ahora sí sabemos quién mató a tu padre. Y no fue el Cholo.", "close:moisex"),
		L("moisex", "Fue Tornillo.", "close:moisex"),
		L("mariana", "(Llamada) Antes de enfrentarlo hay que cortar sus piernas: La Sombra maneja su red de autos. Ve por ella.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 7 · Carrera Contra La Sombra
static func _m7_intro() -> Array:
	return [
		B({"cam": "wide", "wait": 0.8}),
		L("sombra", "El famoso Moisex. Dicen que sabes conducir. Yo digo que sabes obedecer.", "low:sombra", ["fight pose", "idle"]),
		L("moisex", "Vengo por información, Sombra. No por carreras.", "over:sombra"),
		L("sombra", "Entonces gánamela. Seis puntos por la ciudad, sin que la policía te pare. Si llegas, hablo.", "close:sombra"),
		C("¿Aceptas?", [
			O("Acepto. Y gano.", {}, [
				L("sombra", "Eso quiero ver.", "low:sombra"),
			]),
			O("No tengo tiempo para juegos.", {"flag": "serio"}, [
				L("sombra", "Entonces no tienes información. Tú decides.", "close:sombra"),
			]),
		]),
		L("sombra", "Consigue un coche y sigue los puntos naranjas en orden. El tiempo ya corre.", "wide"),
	]


static func _m7_done() -> Array:
	return [
		L("sombra", "(Llamada) Nada mal. Tornillo te va a esperar en el parque. Va a estar solo... y muy enojado.", "close:moisex"),
		L("moisex", "¿Dónde exactamente?", "close:moisex"),
		L("sombra", "(Llamada) Donde empezaste. Ahí donde aprendiste a caminar, ¿te acuerdas? En la fuente.", "close:moisex"),
	]


# ------------------------------------------------------------------ MISIÓN 8 · Deuda de Sangre (final)
static func _m8_intro() -> Array:
	return [
		B({"cam": "top", "wait": 1.4}),
		L("tornillo", "Siéntate, muchacho. Hoy se cierra la cuenta.", "close:tornillo"),
		L("moisex", "Sé lo que le hizo a mi padre.", "over:tornillo"),
		{"who": "tornillo", "text": "Vaya. Y también me contestaste a mí, la primera vez. Con ese carácter...", "cam": "low:tornillo", "anim": [], "if": "desafio"},
		L("tornillo", "Tu viejo se iba a ir con los libros. Los míos. Me traicionó, Moisex. Y yo no perdono a quien me traiciona.", "close:tornillo"),
		L("mariana", "Lo sabemos todo, Tornillo. Ya mandé las pruebas fuera de la ciudad.", "close:mariana"),
		L("tornillo", "Mariana... mi querida Mariana. Tú ya sabías esto cuando lo trajiste aquí.", "two"),
		B({"cam": "orbit", "wait": 1.2}),
		L("mama", "(Llamada) ¿Moisex? Hijo, por favor... deja eso. Tu padre no querría que te manches las manos.", "close:moisex"),
		L("papa", "(Voz grabada) Hijo, si escuchas esto, no me vengues. Vive.", "close:moisex"),
		C("Es la hora de decidir.", [
			O("Perdono la deuda. Que se acabe aquí. (+$5000)", {"flag": "final_paz", "money": 5000}, [
				L("moisex", "La deuda se acaba hoy. Para ti y para mí. Vete de la ciudad, Tornillo.", "close:moisex"),
				L("tornillo", "...Eres mejor que tu padre. Y mucho mejor que yo.", "close:tornillo"),
			]),
			O("La deuda de sangre se paga con sangre.", {"flag": "final_sangre"}, [
				L("moisex", "Mi padre pagó. Ahora te toca a ti.", "low:moisex", ["pistol aim", "static aim", "idle"]),
				L("tornillo", "¡Entonces ven por mí, muchacho!", "low:tornillo", ["fight pose", "idle"]),
			]),
			O("Mariana, ¿tú qué harías?", {"flag": "final_mariana"}, [
				L("mariana", "Yo ya no soy quien decide. Haz lo que tu padre te pidió... o lo que tu corazón diga.", "close:mariana"),
				L("tornillo", "¡Pierdes el tiempo! ¡Mátenlo!", "low:tornillo"),
			]),
		]),
	]


static func _m8_end_peace() -> Array:
	return [
		B({"cam": "orbit", "wait": 1.0}),
		L("mariana", "Nunca vi a nadie hacer algo así. Quizá la deuda de sangre sí se puede cerrar.", "close:mariana"),
		L("moisex", "Quizá. Hoy sí.", "close:moisex"),
		B({"cam": "top", "wait": 2.0}),
	]


static func _m8_end_blood() -> Array:
	return [
		B({"cam": "orbit", "wait": 1.0}),
		L("mariana", "(Llamada) Se acabó. La ciudad es tuya... pero la sangre no se quita.", "close:moisex"),
		L("moisex", "Ya lo sé. Ya lo sé...", "close:moisex"),
		B({"cam": "top", "wait": 2.0}),
	]
