extends RefCounted
const Previous=preload("res://historia/redencion_guion.gd")
const COLOR=Color("e6aa80")
const NAMES={"moises":"Moisés","mariana":"Mariana","zen":"Zen","llaves":"El Llaves","carnicero":"El Carnicero","tornillo":"Tornillo","alejandro":"Alejandro","natalia":"Natalia","armando":"Armando","luis":"Luis"}
const TITLES={"zen":"Cada quien su camino","traidores":"La ruptura","traidores_fin":"La ruptura · Últimas palabras","tornillo":"La última deuda","tornillo_fin":"La última deuda · El final de Tornillo","epilogo":"Empezar de cero"}
static func model(id:String)->String:
	if id in ["alejandro","natalia","armando","luis"]:return "familia/"+id+".glb"
	return "tornillo.glb" if id=="tornillo" else str(Previous.MODELS[id])
static func dialogue(id:String)->Array:
	match id:
		"zen":return [
			["zen","Ya sé que te vas de los Necios, Moi. Tranquilo, no vine a detenerte."],
			["moises","¿No vas a decirme que les debo todo, como los demás?"],
			["zen","No. Después del carro con la droga me cayó el veinte: siempre habrá otro encargo. Yo también quiero salirme."],
			["moises","Mariana y yo queremos empezar de cero. Pero El Llaves y el Carnicero no lo van a dejar así."],
			["zen","Ya te están buscando. Se juntaron en el refugio del norte. Si no los enfrentas, van a ir hasta la casa de Mariana."],
			["moises","Entonces voy a hablarles de frente."],
			["zen","Si mandan a Tornillo, su último refugio está al sur, en La Herradura. Yo me voy por mi lado. Cuídate, carnal."]]
		"traidores":return [
			["llaves","¡Mira quién vino! El pinche traidor. ¿Te llenaste los bolsillos y ahora ya no nos conoces?"],
			["moises","Ya terminé con ustedes. No se acerquen a Mariana ni a mi familia."],
			["carnicero","¡Cabrón desagradecido! Aquí no decides irte y ya."],
			["llaves","No vas a venir a darnos órdenes después de todo lo que hicimos por ti."],
			["moises","Les di la oportunidad de dejarlo aquí."],
			["carnicero","Pues ven. A ver si te queda valor para sostener lo que dices."]]
		"traidores_fin":return [
			["llaves","¿Crees que ya ganaste, Moisex? Tornillo va a buscarte. No va a dejar esto así."],
			["carnicero","Traidor... Tornillo va a buscarte, Moisex. Aunque nosotros ya no estemos."],
			["moises","Ya no voy a vivir haciendo sus encargos."],
			["llaves","El jefe va a ir por ti... Acuérdate de lo que te dije."],
			["moises","Si viene por mí, lo voy a enfrentar. A mi familia la dejan en paz."],
			["carnicero","La Herradura, al sur... Ahí está el jefe. Esto todavía no termina."]]
		"tornillo":return [
			["tornillo","Así que tú eres el que decidió traicionarnos. Esto se termina aquí."],
			["moises","No voy a seguir trabajando para ti. Y no vas a volver a buscarnos."],
			["tornillo","Todavía tengo treinta hombres dispuestos a pararte. A ver hasta dónde llegas."]]
		"tornillo_fin":return [
			["tornillo","Moisex... Pensé que siempre ibas a volver por otro encargo."],
			["moises","Yo también lo pensé. Hasta que entendí lo que estaba perdiendo."],
			["tornillo","No vas a borrar lo que hiciste trabajando para mí."],
			["moises","No. Pero desde hoy decido lo que hago con mi vida."],
			["tornillo","Entonces vete... Mientras todavía tengas a dónde volver."]]
		"epilogo":return [
			["mariana","Volviste. Eso era lo que más quería. ¿Ya terminó?"],
			["moises","Sí. Tornillo y sus hombres ya no van a buscarnos. Esta vez sí podemos irnos."],
			["natalia","Mariana nos llamó. No queríamos que tuvieras que despedirte otra vez, hijo."],
			["alejandro","Nos vamos con ustedes. No puedo cambiar lo que pasó en casa, pero sí estar contigo ahora."],
			["moises","¿De verdad quieren dejar todo esto?"],
			["armando","Ya lo hablamos. Tú no te vas solo, carnal. Nosotros también queremos empezar de nuevo."],
			["luis","Y esta vez nos vamos todos. Ya tenemos las cosas listas."],
			["mariana","Hay sitio para todos. Una casa tranquila y un trabajo honrado; lo demás lo iremos resolviendo."],
			["zen","Me alegra verlos juntos. Yo también me voy, pero por mi lado. Esta vez cada quien elige su camino."],
			["moises","Cuídate, Zen. Gracias por no darme la espalda."],
			["alejandro","Vámonos, hijo. Hay una vida esperándonos fuera de aquí."],
			["moises","Juntos. Desde cero."]]
	return []
