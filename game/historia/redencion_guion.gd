extends RefCounted
## Continuación propuesta por el guionista: confesión, encargo conjunto y ruptura.
const COLOR=Color("e8bbcc")
const NAMES={"moises":"Moisés", "mariana":"Mariana", "llaves":"El Llaves", "zen":"Zen", "carnicero":"El Carnicero"}
const MODELS={"moises":"moisex.glb", "mariana":"fiesta/mariana.glb", "llaves":"animations tall childbase.glb", "zen":"nuevos/zen.glb", "carnicero":"nuevos/carnicero.glb"}
const TITLES={"recoger":"Sin mentiras", "confesion":"Sin mentiras · La verdad", "regreso":"Sin mentiras · De regreso", "encargo":"La última carga", "entrega":"La última carga · La entrega", "despedida":"Un nuevo comienzo"}

static func dialogue(id:String)->Array:
	match id:
		"recoger":return [
			["mariana","Gracias por venir por mí. Ya necesitaba salir de esta casa."],
			["moises","Si todavía tienes ganas, vamos por esos tacos. Sin prisas."],
			["mariana","Sí. Hoy quiero hablar contigo de lo de mi papá. Aquí todo me recuerda a él."],
			["moises","Vamos. Hay algo que yo también tengo que decirte."]]
		"confesion":return [
			["mariana","Desde la fiesta todos me dicen cómo debería sentirme. Nadie pregunta qué pasaba de verdad en mi casa."],
			["moises","¿Tú sabías en qué estaba metido tu papá?"],
			["mariana","Sí. La droga, los negocios, la gente a la que hacía daño... Nos daba de todo, pero eso no borraba lo demás."],
			["moises","Mariana, no puedo seguir acercándome a ti escondiendo esto. Yo maté a tu papá esa noche."],
			["moises","Fue un encargo del Carnicero. Lo seguí al cuarto y lo hice. No te estoy pidiendo que me justifiques."],
			["mariana","Mírame, Moisés. No te odio por decírmelo. Mi papá sabía lo que hacía y aun así siguió."],
			["mariana","Por todos esos negocios ilícitos y por el daño que causó, él mismo se buscó ese final. Se lo merecía. No voy a culparte por sus decisiones."],
			["moises","Pensé que al saberlo no ibas a querer volver a verme."],
			["mariana","Sí quiero verte. Que haya sido mi papá no me obliga a defender todo lo que hizo. Prefiero esta verdad a que sigas mintiéndome."],
			["moises","No quiero seguir siendo el que acepta cualquier cosa por dinero. Pero estoy bien metido con los Necios."],
			["mariana","Entonces empieza por decidir quién quieres ser. Yo quiero conocer a ese Moisés, al que puede elegir algo distinto."],
			["moises","Gracias por escucharme. De aquí en adelante, contigo no habrá más mentiras."]]
		"regreso":return [
			["mariana","Me hizo bien salir contigo. Y que por fin me hablaras de frente."],
			["moises","A mí también. ¿Te puedo volver a buscar?"],
			["mariana","Claro. Pasa por mi casa cuando puedas. Todavía tenemos mucho de qué hablar."]]
		"encargo":return [
			["llaves","Te mandamos llamar los tres porque esta vez el trabajo va junto. Queremos un carro, con todo lo que trae adentro."],
			["zen","Es una camioneta azul. Los asientos de atrás y la cajuela están llenos de droga. El carro y la carga tienen que llegar completos."],
			["carnicero","La guardan en el refugio del camino del este. Son quince de su banda y el cabecilla. No salgas con que dejaste al jefe por ahí."],
			["moises","¿Y después de despejar el lugar?"],
			["llaves","Te llevas esa camioneta, ninguna otra. La traes a la base y la estacionas despacio por el acceso este."],
			["zen","No descargues nada en la calle. Nosotros recibimos el carro aquí."],
			["carnicero","Quince y el cabecilla. Luego el carro. Aquí te esperan seis mil."],
			["moises","Entendido. Voy por él."],
			["moises","(Pensando) Otro encargo más. Le dije a Mariana que quería cambiar... ¿cuántas veces voy a seguir diciéndome que este será el último?"]]
		"entrega":return [
			["llaves","Es el carro que pedimos. Bien, déjalo ahí."],
			["zen","La carga está completa. Con esto recuperamos todo de una sola vez."],
			["carnicero","Y ya no queda nadie de esa banda para reclamarla. Buen trabajo, Moisex."],
			["moises","Ya cumplí con los tres."],
			["llaves","Aquí están tus seis mil. Descansa; luego habrá más."],
			["moises","(Pensando) Siempre va a haber más. Si sigo esperando a terminar todos sus trabajos, nunca voy a salir de aquí."]]
		"despedida":return [
			["mariana","Te estaba esperando. ¿Terminaste lo que te pidieron?"],
			["moises","Sí. El Llaves, Zen y el Carnicero me mandaron por un carro cargado. Ya lo dejé en su base."],
			["mariana","¿Y ahora qué sigue? ¿Otro carro, otra persona, otro encargo?"],
			["moises","Eso dijeron. Que después habrá más."],
			["mariana","Entonces deja de esperar a que ellos te den permiso de vivir. Mi papá también decía que todo era por nuestro futuro y nunca paró."],
			["moises","Si me voy, para los Necios voy a ser un traidor."],
			["mariana","Quedarte por miedo a lo que ellos digan no puede ser tu única opción. Vámonos a otro lugar, Moisés. Los dos. Empecemos de cero."],
			["moises","No te puedo prometer una mansión ni la vida que tenías."],
			["mariana","No te estoy pidiendo eso. Quiero una casa tranquila, un trabajo normal y saber que vas a regresar. Podemos construir algo nosotros."],
			["moises","Tampoco puedo borrar lo que hice. Ni lo de tu papá ni todo lo demás."],
			["mariana","No te pido que lo borres. Te pido que no sigas haciendo lo mismo. Lo que decidas desde hoy también cuenta."],
			["moises","Está bien. Dejo a los Necios. No más encargos para ellos. Me voy contigo."],
			["mariana","Entonces prepara lo necesario. Nos iremos juntos, sin volver a depender de ellos."],
			["moises","(Pensando) Por primera vez no estaba aceptando un encargo. Estaba eligiendo mi propia vida."]]
	return []
