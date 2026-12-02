# Historia principal y primera misión de la fiesta

**V1.33:** se incorporan cuarenta y una grabaciones: veinte de la
introducción, once de los preparativos de la fiesta y diez de la mudanza.
La música baja mientras hablan y las voces se detienen al avanzar, omitir
o cancelar. Consulta `../LEEME_V1.33_VOCES.md`.

**V1.32:** Llaves y Carnicero dan su advertencia en una sola escena después de
vencer a ambos. La radio usa los cuatro MP3 enviados y los textos vigentes
para grabar voces están en `../dialogos_loquendo/`.
Consulta `../LEEME_V1.32_RADIO_Y_DIALOGOS.md`.

**V1.31:** la primera cita tiene conducción de ida y vuelta. Llaves, Carnicero
y Tornillo hablan después de recibir su golpe fatal, antes de morir. El final
requiere regresar a casa de Mariana e incluye a los padres y hermanos de
Moisés y un montaje con la música de apertura.
Consulta `../LEEME_V1.31_CITA_Y_DESPEDIDA.md`.

**V1.30:** después de dejar a los Necios se puede hablar con Zen en la plaza,
enfrentar a Llaves y Carnicero y cerrar la historia contra Tornillo y treinta
hombres. Zen queda vivo. Consulta `../LEEME_V1.30_FINAL_Y_ESTABILIDAD.md`.

**V1.29.1:** Mariana permanece en su casa después de la fiesta y usa el modelo
original de esa misión. Se puede localizar desde el diario y se recupera el
progreso de partidas anteriores. Consulta `../LEEME_V1.29.1_MARIANA.md`.

**V1.29:** la continuación con Mariana está integrada. Consulta
`../LEEME_V1.29_MARIANA.md` para la cita y confesión, el encargo conjunto de los
tres contactos y la decisión de dejar a los Necios. Ambas visitas a Mariana
empiezan en su casa; la nueva información se guarda por espacio de partida.

La fiesta aparece en el **Acto 2**, páginas 1-4. Los tres guiones enviados son la referencia
de esta campaña. Moisés conoce a Mariana en la fiesta y descubre el apellido de Ernesto
después del ataque. Alejandro sigue vivo. El apodo Moisex llega en el Acto 3.

## Jugar la primera misión

Ve con **El Carnicero**, acércate a pie y pulsa **E / RB**. En sus trabajos elige
**Empezar La fiesta**: abre directamente la conversación del encargo principal.
La lista conserva sus dos encargos repetibles y permite desplazarse con teclado y mando.
El diario **J / clic del stick derecho** conserva una entrada opcional para marcar e
iniciar la historia. El marcador dorado lleva después al Salón Aurora, al este de la
ciudad. Aparca y preséntate a pie en el acceso.

Para desbloquearla necesitas 5 normales y 5 intermedias de cada contacto.
Cada intermedia se desbloquea tras 5 normales del mismo personaje. La fiesta
sólo se completa una vez por espacio de partida; ya no tiene opción de repetición.
Consulta **LEEME_PROGRESION_Y_PARTIDAS.md** para los contadores y los cinco espacios.

Habla con el invitado dentro del salón y con Mariana en la terraza lateral. Una escena
muestra la llegada del anfitrión. Síguelo hasta el despacho: camina solo, sin escolta.
Usa **E / RB o clic izquierdo / RT** a menos de dos metros por detrás,
cuando esté solo. El cuchillo se entrega al aceptar y permanece oculto hasta el ataque. Las armas de fuego
permanecen guardadas durante esta parte de la misión.

El indicador de sospecha aumenta si un guardia ve al jugador en la zona privada.
Las paredes y el biombo bloquean la visión. Al llegar a 100 % la misión falla.
Desde el diario puedes reintentar el último punto o abandonar.

Después del ataque sal discretamente por la entrada. La misión termina con los mensajes de
Mariana al día siguiente, siguiendo el guion. Se otorgan **$8,000 una sola vez**.

Los puntos de reintento duran la sesión. Al salir se descarta una fiesta incompleta.
La historia completada y su pago se guardan en el espacio actual. El diario marca al
Carnicero para ir a aceptar el encargo cuando se cumplen sus requisitos.

## Estado de los tres actos

| Parte del guion | Trabajo de historia |
|---|---|
| Acto 1, página 1. Trabajo de basurero, cena familiar y encuentro con el conocido. | Integrado en la introducción de cada partida nueva. |
| Acto 1, página 2. Primer traslado de carro por $3,000 y compra de despensa. | Integrado como introducción narrativa y transición a la plaza. |
| Acto 1, página 2. Presentación de Llaves, Zen y El Carnicero. | Integrada; al terminar conduce a los encargos repetibles de la plaza. |
| Acto 2, páginas 1-2. Salto de meses, reunión con El Carnicero y conversación con Armando. | Preparativos y reunión integrados en la misión de la fiesta. |
| Acto 2, páginas 2-4. Fiesta, Mariana, asesinato sigiloso, salida y mensajes. | Misión jugable con modelos adaptados, ataque animado, caída, teléfono y guardado. |
| Acto 3, páginas 1-2. Discusión con Alejandro y Natalia, despedida con Armando y mudanza. | Integrado; se retira a los padres tras la discusión y la mudanza conecta la nueva vivienda. |
| Acto 3, páginas 2-3. Apodo Moisex y nuevo mensaje de Mariana. | Integrado; Mariana llama tras setenta y dos horas del reloj del juego. |

Los guiones dejan al equipo la cantidad y el contenido de varios encargos intermedios.
El tercer acto termina con la invitación de Mariana y el dilema de Moisés. Ese punto
permite continuar la historia en capítulos posteriores.

## Adaptaciones y recursos

El nombre Salón Aurora, su distribución, el diálogo del invitado y las instrucciones del
portero son adaptaciones para convertir la secuencia en un nivel jugable. La recompensa
de $8,000 y la duración de las ventanas de sigilo son valores iniciales de balance.

Mariana utiliza la malla OBJ y la textura Mariana_texture.png del repositorio del equipo,
adaptadas al esqueleto del juego. Ernesto utiliza el GLB Diesel enviado por el usuario:
se retargetearon espera y caminata, se crearon herida y caída, y se sustituyeron ocho mapas
PBR por tres texturas de color de 1024/512 px. Conserva 17,792 triángulos y el archivo GLB
pasa de 10,515,216 a 1,969,272 bytes (81.3 % menos). No se incluyen FBX y OBJ duplicados.
Los archivos nuevos están en characters/fiesta/; los modelos anteriores se conservan.

El doble de Moisés tiene una animación específica de cuchillo, que se sincroniza con
la reacción de Ernesto. La caída usa el esqueleto sin deformar la escala de los huesos
y termina apoyada en el suelo. Omitir la escena también confirma una sola muerte.

El cuchillo es la geometría real de **deerKnife.blend**, exportada a un GLB autónomo de
356 triángulos. Se usa tanto en primera persona como en la mano durante el ataque.
El .blend referencia tres PNG que no venían en el envío; se asignaron materiales de
acero, guarda metálica y empuñadura de asta. No se necesita Blender ni esos PNG para jugar.

El salón tiene mesas con manteles, vajilla y velas, sillas, lámparas, barra, escenario,
molduras, un despacho y vegetación en la terraza. Los detalles redondos se agrupan en
MultiMesh y las cajas usan el agrupador estático del juego; se mantienen ocho luces
sin sombras. Los accesos se verifican con el volumen físico del jugador.

El epílogo muestra las respuestas en un teléfono. Los pensamientos de Moisés permanecen
en los subtítulos y no se envían al chat. Los diálogos pueden avanzarse u omitirse con
teclado, ratón y mando. Se usan subtítulos: todavía no se han aportado voces grabadas
para estas escenas. Los invitados secundarios y la ropa de Moisés usan los recursos
actuales del juego.

El reparto se carga al acercarse al salón y libera sus nodos al alejarse durante el viaje.
El capítulo también libera sus invitados al terminar o abandonar.

El Acto 1 usa tanto Locos OG como Necios para la organización y contiene una aparición
del nombre Alejandra en el diálogo del padre. En la fiesta se usa Necios, como en los actos
2 y 3, y se conserva Alejandro como el padre.

El archivo antiguo story_data.gd contiene escenas de otro prototipo de historia. Los
capítulos nuevos se escriben en historia/ para seguir los tres PDF.

## Comprobación

pruebas/verificar_fiesta.gd recorre la misión mediante el diario, las interacciones y los
controles reales de diálogo. Comprueba las colisiones de los accesos, la visión de guardias,
el ataque por detrás, el reintento, la carga de partida y el pago único.
pruebas/resultado_fiesta.json registra los resultados de la entrega.

pruebas/verificar_modelos_fiesta.gd comprueba las texturas, el presupuesto de triángulos,
la piel deformada de las animaciones. pruebas/verificar_agarre_ragdoll.gd comprueba
el agarre y la caída física de Ernesto. Las comprobaciones de progresión, migración
y espacios se encuentran en pruebas/verificar_progresion_partidas.gd y
pruebas/verificar_menu_partidas.gd.

La verificación automatizada usa Godot 4.7.2 en modo sin renderizado. Se revisaron los
modelos y la animación con renderizados CPU de Blender 4.3.2. El rendimiento en Windows
y el sonido final necesitan una partida en la computadora del jugador y un mando físico.
