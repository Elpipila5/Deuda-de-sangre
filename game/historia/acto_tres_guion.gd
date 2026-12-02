extends RefCounted
## Encargos del guionista y continuación del Acto III. Diálogos nuevos sin voz grabada.
const COLOR=Color("e5bf7c")
const NAMES={"moises":"Moisés","alejandro":"Alejandro","natalia":"Natalia","armando":"Armando","luis":"Luis","vecino":"Vecino","maton":"Integrante de los Necios","mariana":"Mariana"}
const JOBS={
	"zen":{"titulo":"Paquete equivocado","recompensa":3000,"resumen":"Un vecino confundió la droga de Zen con un pedido suyo. Encuéntralo, recupera el paquete y devuélvelo.","color":Color("77c2ab")},
	"llaves":{"titulo":"La primera bandera","recompensa":5000,"resumen":"Compite con el auto de El Llaves, pasa por los ocho controles en orden y gana a tres corredores.","color":Color("e2ad64")},
	"carnicero":{"titulo":"La cuadrilla del este","recompensa":8000,"resumen":"Una banda rival aprovecha el desorden posterior a la fiesta. Elimina a sus veinte integrantes en el refugio del este y regresa.","color":Color("e55c65")}}

static func line(who:String,text:String,shot:="")->Dictionary:
	return {"habla":who,"texto":text,"plano":shot if not shot.is_empty() else ("moisex" if who=="moisex" else "contacto"),"voz":""}

static func briefing(id:String)->Dictionary:
	var intro:Array=[]
	var outro:Array=[]
	match id:
		"zen":
			intro=[line("zen","Moi, después de lo de la fiesta todos andan distraídos. Dejé un paquete junto a un pedido y un vecino se llevó el mío por error."),line("moisex","¿Sabe lo que trae?"),line("zen","No. Piensa que son cosas que compró. Te marco dónde se sienta a esperar el camión. Habla con él y tráemelo; no hace falta hacerle nada."),line("moisex","Va, yo arreglo el malentendido.")]
			outro=[line("moisex","Era el paquete equivocado. El vecino te lo devolvió sin problema."),line("zen","Qué alivio. Ya voy a dejar de poner todo en cajas iguales. Aquí está lo tuyo.")]
		"llaves":
			intro=[line("llaves","Después de la fiesta hay que bajar el perfil. Hoy el encargo es al volante: quiero que ganes una carrera con el carro que preparé."),line("moisex","Eso suena mejor. ¿Dónde arranca?"),line("llaves","En el cruce del este. Son tres rivales y ocho controles, en orden. El auto amarillo es el tuyo; súbete y habrá cuenta regresiva. No se vale cambiar de carro ni disparar."),line("moisex","Gano la carrera y vuelvo contigo."),line("llaves","Exacto. Si pierdes o destruyes el carro, hablamos y lo intentas de nuevo.")]
			outro=[line("llaves","¡Primero! Sabía que ese motor todavía tenía con qué."),line("moisex","También ayudó quien iba manejando."),line("llaves","Está bien, está bien. Aquí tienes tu parte.")]
		"carnicero":
			intro=[line("carnicero","Una cuadrilla rival está aprovechando lo de la fiesta para meterse en nuestros negocios. Se reunió en el escondite del camino del este."),line("moisex","¿Cuántos son?"),line("carnicero","Veinte. Esta vez es la banda completa. Te marqué el acceso; lleva municiones y chaleco. No regreses dejando el trabajo a medias."),line("moisex","Entendido. Vuelvo cuando termine.")]
			outro=[line("moisex","El refugio está despejado. Eran veinte."),line("carnicero","Bien. Aquí está tu pago. Después de estos encargos, ya todos saben quién eres.")]
	var result:Dictionary=JOBS[id].duplicate(true)
	result["nombre"]={"zen":"Zen","llaves":"El Llaves","carnicero":"El Carnicero"}[id]
	result["intro"]=intro
	result["outro"]=outro
	return result

static func dialogue(id:String)->Array:
	match id:
		"vecino":return [["moises","Disculpe, ¿se llevó una caja que estaba junto a los pedidos?"],["vecino","Sí, pensé que era la mía, pero no reconozco nada de lo que trae."],["moises","La dejaron ahí por error. Vengo a recogerla; su pedido sigue en el local."],["vecino","Ah, con razón. Aquí la tienes. Gracias por avisarme."],["moises","Gracias a usted. Le aviso a Zen que ya apareció."]]
		"familia":return [["alejandro","Mijo, quiero que seas sincero. ¿De dónde sale todo ese dinero?"],["moises","Ya le dije, apá. Conseguí un buen trabajo en un taller."],["alejandro","He esperado una prueba de ese trabajo. Sé que andas en una banda; deja de fingir."],["natalia","Hijo, por favor, deja de mentirnos."],["moises","¿Y qué si es cierto? Antes no alcanzaba para nada. Ahora vivimos mejor."],["alejandro","A base de arruinar la vida de otras personas. No voy a aceptar más ese dinero."],["moises","¿Me está corriendo de la casa que yo arreglé?"],["alejandro","Cuando entiendas por qué está mal, ven a hablar. Ahora tienes que irte."],["natalia","Moisés, tranquilo. No levantes la mano. Somos tu familia."],["moises","...Tiene razón, mamá. Me iré en cuanto recoja mi ropa."]]
		"hermanos":return [["armando","¿Sí te vas de verdad, mano? No es justo, vivimos bien gracias a ti."],["moises","No insultes a papá. Yo fui un tonto por perder el control."],["luis","¿Vas a volver a vernos?"],["moises","Sí, Luis. Esto no es culpa de ustedes. Armando, quédate a cuidarlos; ahora eres el mayor aquí."],["armando","Simón, Moi. Yo me encargo."],["moises","Voy a cargar mis cosas en el camión. Nos hablamos."]]
		"mudanza":return [["moises","Al menos ya tengo dónde quedarme. Los de la banda me dejaron las llaves de esta casa."],["moises","Se siente enorme estando solo. No arregla lo que pasó con mi familia, pero tengo que empezar por algún lado."]]
		"apodo":return [["maton","¡Moi! Con los encargos de Zen, El Llaves y El Carnicero, más lo de la fiesta, ya te ganaste un nombre aquí."],["moises","No manches, ¿neta? Con madre. A ver, dime mi apodo."],["maton","Tu apodo de ahora en adelante será... el Moisex."],["moises","..."],["maton","¿Qué? ¿No te gusta?"],["moises","¿Eh? Ah, no, no, me encanta. Suena... ¿intimidante?"],["maton","Simón. Se me ocurrió a mí. De nada, campeón."],["moises","Sí, sí, gracias. Lo llevaré con orgullo y eso."]]
		"llamada":return [["mariana","Hola, Moisés. ¿Cómo has estado? Ya volví a la ciudad."],["moises","Hola, Mariana. Bien... ¿y tú? ¿Cómo sigues después de lo que pasó?"],["mariana","He estado muy triste y encerrada. Creo que necesito salir un poco. Eres de las pocas personas con las que sentí que podía hablar de verdad."],["moises","Podemos ir a comer. Yo invito."],["mariana","Gracias. Prefiero algo tranquilo, unos tacos o unas hamburguesas. Pasa por mi casa y de ahí nos vamos al puesto junto al parque."],["moises","Va. Paso a buscarte."],["moises","(Pensando) No sabe lo que hice. Me alegra escucharla, pero ocultarle esto puede terminar muy mal."]]
		"encuentro":return [["mariana","Gracias por venir. No quería otro lugar lleno de gente fingiendo que todo está bien."],["moises","Aquí podemos hablar tranquilos. ¿Tacos o hamburguesas?"],["mariana","Tacos. Y gracias por no presionarme para contar todo."],["moises","Tómate tu tiempo. Te escucho."],["mariana","Eso necesitaba. Hoy quiero poder salir y respirar un poco."],["moises","(Pensando) Quiero ayudarla, pero tengo una verdad pendiente. Esto apenas empieza."]]
	return []
