extends RefCounted
## Adaptación del encargo de la fiesta, Acto 2, páginas 1-4.
const TITLE = "La fiesta"
const COLOR = Color("dcb878")
const REWARD = 8000
const NAMES = {"moises":"Moisés","armando":"Armando","mariana":"Mariana","ernesto":"El anfitrión","carnicero":"El Carnicero","invitado":"Invitado","portero":"Seguridad","mensaje":"Mariana · WhatsApp"}

static func lines(scene: String) -> Array:
	match scene:
		"preparativos":
			return [
				["armando","¡Qué onda, Moi! ¿Cómo andas?"],
				["moises","Ando algo preocupado, pero bien dentro de todo. ¿Y Luis?"],
				["armando","Está en los cursos de dibujo que le pagaste. Se supone que lo llevarías a su primer día, pero como no llegaste lo llevé yo."],
				["moises","Ay, maldición. Es verdad, lo olvidé por completo."],
				["armando","Tranquilo, bro, tú se los pagaste. Pero, en fin, ¿qué es eso que te preocupa?"],
				["moises","Cosas del trabajo... Hay una reunión importante."],
				["armando","Ajá, sí, reunión. No ocupas fingir conmigo, sé en qué andas."],
				["moises","¿Qué? No ando en nada de eso..."],
				["armando","Sí, claro. No te preocupes; mientras tengamos dinero no me importa cómo lo consigas. Tener ropa de marca es increíble."],
				["armando","Bueno, ya me voy. Tengo otra cita."],
				["moises","¿Otra? Espero que al menos sea con la misma chica."]]
		"entrada":
			return [["portero","Tu nombre está en la lista. Adelante. Las armas se quedan guardadas."],["moises","El nivel de seguridad de aquí es una locura. ¿Cómo se supone que voy a matar a este tipo?"]]
		"informacion":
			return [["invitado","El anfitrión está recibiendo a sus invitados. El salón y la terraza están abiertos."],["invitado","El despacho del fondo es privado. El anfitrión suele ir solo a revisar sus asuntos; seguridad se queda en la entrada."],["moises","Entendido. Voy a esperar un momento."]]
		"mariana":
			return [
				["moises","Oh, lo siento mucho, ¿está bien?"],
				["mariana","¿Qué? ¿El golpe te afectó mucho y ya no puedes hablar?"],
				["moises","Ah sí, lo siento, es que usted es muy bonita. ¿Acabo de decir eso en voz alta, verdad?"],
				["mariana","Jajajaja, eres algo tonto. ¿No eres alguien recurrente en este tipo de fiestas, cierto?"],
				["moises","¿Qué?"],
				["mariana","Se te nota, tu ropa es de calidad, pero tu forma de ser no es nada parecida a la de los demás."],
				["moises","¿Eso es malo?"],
				["mariana","Bueno, para la mayoría de aquí quizás, pero yo lo encuentro bastante refrescante. Ya perdí la cuenta de los idiotas que intentaron coquetear conmigo diciendo sólo el nombre de su empresa."],
				["moises","Jajajaja, eso sí que es tener confianza en uno mismo, supongo."],
				["mariana","No de la que me interesa, eso sí. Y bueno, ¿no te presentas?"],
				["moises","Ah, sí, perdón, me llamo Moisés."],
				["mariana","Un gusto, Moisés. Yo me llamo Mariana Ortega. ¿De dónde vienes, Moisés?"],
				["moises","Eh... no sé si decirte, me da vergüenza."],
				["mariana","Hey, tranquilo, yo no juzgo. Si vienes de abajo está bien, yo igual. Papá tiene dinero ahora, pero hace unos años vivíamos horrible."],
				["moises","Vaya, qué bueno que hayan podido salir adelante."],
				["mariana","Supongo, aunque ahora él y mamá son bastante engreídos. Igual los quiero, pero yo intento mantenerme humilde y esas cosas."],
				["mariana","Oye, ¿te puedo dar mi número? En serio me encantó hablar contigo. Podríamos ir a algún lado mañana, quizás un café."],
				["moises","Oh, bueno, sí, claro, con gusto."],
				["moises","Eso estuvo increíble, casi olvido por lo que vine realmente."],
			]
		"objetivo":
			return [["moises","Ahí está el anfitrión. Bueno, de vuelta al trabajo, supongo. Debo esperar a que se quede solo.","ernesto"]]
		"revelacion":
			return [
				["ernesto","Eres... de la banda, ¿verdad?"],
				["moises","Lo siento, don, pero rompió la única regla. No se abandona la banda."],
				["ernesto","¡Ja! Ese cobarde ni siquiera lo hizo personalmente. Siempre le faltó visión, por eso lo abandoné y por eso lo superé."],
				["moises","Ajá, sí, ajá. Oiga, conocí a una hermosa chica y quiero ver si la encuentro de nuevo en la fiesta. ¿Podría morirse ya?"],
				["ernesto","Imbécil... No puedo creer que yo, Ernesto Ortega, vaya a morir por un novato idiota como tú..."],
				["moises","Espera, ¿qué? ¿Cómo dices que te apellidas?"],
				["moises","Carajo, carajo... Seguro sólo fue una coincidencia. No creo que sea su padre... ¿o sí? Al carajo, debo salir de aquí rápido."],
			]
		"mensajes":
			return [
				["mensaje","Oye, lo siento, pero debo cancelar nuestra pequeña cita. Pasó algo horrible ayer."],
				["moises","Ay, mierda... Sí era su papá."],
				["moises","No te preocupes, ¿puedo saber qué pasó?"],
				["mensaje","No quiero hablar de eso. Hablamos luego, ¿sí? Estaré fuera de la ciudad un tiempo. Te avisaré cuando me encuentre bien, si aún te interesa."],
				["moises","Claro, tómate tu tiempo."],
			]
	return []

static func briefing() -> Dictionary:
	var intro = [
		{"habla":"carnicero","texto":"Llegaste, al fin."},
		{"habla":"moisex","nombre":"Moisés","texto":"Simón, ¿qué quería decirme el patrón?"},
		{"habla":"carnicero","texto":"Quiere que mates a un objetivo importante. Un desertor de la banda."},
		{"habla":"moisex","nombre":"Moisés","texto":"¿Qué? ¿No se supone que de los importantes te ocupas tú?"},
		{"habla":"carnicero","texto":"El jefe te quiere poner a prueba. Yo pienso que es una terrible idea, pero el jefe habló, así que más te vale no regarla."},
		{"habla":"carnicero","texto":"Se fue cuando tuvo suficiente dinero. Ahora regresa a la ciudad como si nada a abrir negocios. Debemos recordarle a cualquiera que nunca se abandona a los Necios."},
		{"habla":"moisex","nombre":"Moisés","texto":"Sí, claro, yo me encargo."},
		{"habla":"carnicero","texto":"Entra como invitado al Salón Aurora, al este de la ciudad. Te doy este cuchillo para el encargo. Espera a que el anfitrión quede solo, hazlo sin disparos y sal sin que te reconozcan. Yo me quedo aquí."},
	]
	return {"titulo":TITLE,"color":COLOR,"intro":intro,"outro":intro}
