# Deuda de Sangre · Proyecto Godot

## Progreso por personaje y cinco partidas

**I** o **Pausa → Ocultar indicaciones** oculta el panel y la flecha. La mano de
Moisés sujeta el cuchillo durante la puñalada y Ernesto cae con ragdoll físico.

Cada personaje desbloquea su intermedia al completar 5 normales propias.
La fiesta requiere **5 normales y 5 intermedias de cada uno de los tres contactos**:
30 repartidas entre las seis metas. La historia principal no es repetible.

Hay **cinco espacios de partida**. Nueva partida sólo permite espacios vacíos;
Cargar partida permite elegir entre los guardados, y Continuar usa el último
espacio. El guardado anterior pasa al espacio 1 conservando el archivo original.

Instrucciones completas: **LEEME_PROGRESION_Y_PARTIDAS.md**. Resultados actuales:
**pruebas/resultado_progresion_guardados_y_cinematica.json**.
Esta revisión pasó **485 comprobaciones**, incluidas la progresión, los espacios
de guardado, sus menús, la misión completa y la puñalada con ragdoll.

## La fiesta, guía de objetivos y mapa

La misión muestra tareas, destino y distancia desde su aceptación. Se corrigió
la posición de los paneles y avisos que quedaban fuera de la pantalla.
**M / cruceta arriba** abre el mapa, con vista de ciudad y ampliación del destino.
La flecha de pantalla y el rombo del minimapa siguen el objetivo activo de cada misión.
El mapa también está disponible desde la pausa.

El Carnicero entrega el encargo en el parque y permanece allí. Ernesto, padre de
Mariana, está en la recepción desde que entras y usa su modelo animado en toda
la misión. El cuchillo se entrega al aceptar y sólo se usa en esta misión; se
retira al atacar, fallar, abandonar o completar. Los planos de la introducción
cambian según el personaje que habla. El salto supera las bardas de 1.6 metros.

La fiesta en curso no se recupera al salir del juego. Los reintentos se mantienen
sólo durante la sesión; la historia completada y la recompensa sí se guardan.
Los guardados antiguos con una fiesta interrumpida vuelven a la ubicación anterior.
Los encargos repetibles conservan su sistema de guardado.

Instrucciones: **LEEME_ACTUALIZACION_FIESTA.txt**. Pruebas de esta revisión:
**pruebas/resultado_fiesta.json**, **pruebas/resultado_guia_misiones.json** y
**pruebas/resultado_modelos_fiesta.json**. El conjunto de esta revisión pasó
**287 comprobaciones en Godot 4.7.2** (misión, guía, modelos y encargos).
Detalle: **pruebas/resultado_revision_fiesta_y_mapa.json**.

## Helicópteros enemigos a menor altura

En combate aéreo, los helicópteros policiales buscan una altura de unos **6 metros por encima
del helicóptero del jugador**, con techo de **150 metros**. También descienden cuando el jugador baja.
Se eliminó la ventaja anterior de 55 a 140 metros adicionales y la entrada de refuerzos 90 metros arriba.

Al perseguir al jugador en tierra buscan 38 metros sobre él. Un sondeo del terreno cada 0.25 segundos
les permite ganar altura antes de cruzar edificios, con 12 metros de separación respecto al tejado.
Se acercan después de ganar ese despeje y vuelven a bajar cuando la ruta está libre.

Verificación en Godot 4.7.2: **26 comprobaciones de altura y obstáculos**, más **16 de conducción y cámara**.
Detalle: **pruebas/resultado_altura_helicopteros.json**. Pruebas automatizadas en el motor, sin partida visual
en Windows ni mando físico. Extrae el ZIP en una carpeta nueva y abre su project.godot.

## El chaleco recibe primero el daño

El chaleco absorbe primero el daño disponible y la vida sólo pierde el sobrante cuando se agota.
Por ejemplo: con 100 de vida y 100 de chaleco, un impacto de 20 deja 100 de vida y 80 de chaleco.
Con 10 de chaleco, un impacto de 25 deja el chaleco en 0 y resta 15 de vida.

La prueba específica pasó **22 comprobaciones en Godot 4.7.2**, incluyendo impactos sucesivos,
protección dentro de vehículos, invulnerabilidad y daño mortal. Resultado: **pruebas/resultado_chaleco.json**.
Se conservan las partidas guardadas y los cambios anteriores de combate, explosiones y retícula.

## Explosiones más ligeras, combate accesible y nueva retícula

Las explosiones mantienen fuego, humo, chispas y destello con menos partículas: Alta pasa de 66 a 48
por efecto y Ultra de 82 a 58. Una pequeña máscara de ruido, curvas y degradados se comparten; el
fuego y el destello terminados liberan sus nodos antes que el humo. Se conserva el daño original.

Policías, rivales, guardias y helicópteros policiales tienen menos precisión y disparan con más pausas.
Los disparos fallidos pasan fuera del personaje y no le causan daño; moverse reduce su precisión y
las coberturas bloquean las balas. Se bajó el balance general sin añadir un selector de dificultad.

El lanzacohetes usa una **cuadrícula central de 3 × 3** con barra de adquisición y confirmación verde.
El área completa captura vehículos visibles; ya no exige acertar un rayo diminuto. Mantén LT / clic
derecho unos 0.6 segundos y dispara con RT / clic izquierdo. Conserva el misil guiado y la comprobación
de obstáculos. Su zoom de 32° permite ver más alrededor; el francotirador conserva su mira y sus 18°.

Guía: **LEEME_EXPLOSIONES_COMBATE_MIRA.md**. Resultado actual: **895 comprobaciones correctas**
en Godot 4.7.2. Detalle: **pruebas/resultado_explosiones_combate_mira.json**. Sin FPS de GPU medidos
ni partida visual en Windows con mando físico. Extrae en una carpeta nueva y abre project.godot.

## Controles, cámara, pistas y efectos revisados

Los vehículos vuelven a responder al mantener los gatillos después de cerrar las misiones. La cámara
sigue al coche o helicóptero durante el bloqueo breve de botones y se restablece al cerrar el diario,
incluso después de abrirlo/cerrarlo repetidamente. Se mantienen las asignaciones Xbox y de teclado.

El Llaves conserva el color y la carrocería pedidos como respuesta persistente y comprueba el aspecto
real del candidato. Puedes bajar mientras acaba de frenar: al quedar estacionado en el taller se registra
la entrega correcta. Se aclararon las siluetas en las pistas, sin poner marcas sobre el auto verdadero.

Las bancas tienen madera con vetas y desgaste, y metal pintado. Las fachadas añaden grano de estuco
y ladrillo desde calidad Alta, con detalle limitado por distancia. Los materiales se comparten.
Las explosiones usan ráfagas de fuego, humo ascendente, chispas y un destello breve; la estela del
cohete también usa humo suave. Hay un máximo de ocho efectos simultáneos y se conserva el daño.

Guía, controles y enlaces para texturas: **LEEME_CONTROLES_CAMARA_VISUALES.txt**.
Verificación de esa entrega: **850 comprobaciones correctas**, incluyendo conducción con física real, doce
combinaciones de pistas y shaders compilados en las cuatro calidades. Detalle en
**pruebas/resultado_controles_camara_visuales.json**. Sin partida visual en Windows, mando físico
ni FPS de renderizado medidos. Extrae en una carpeta nueva y abre su project.godot.

## Caídas, T-62, Ka-52 y entrega de Zen

Se corrigieron los cuerpos que formaban picos al morir: el ragdoll conserva la longitud y escala de los
huesos, limita las articulaciones y corrige los pesos de ropa que seguían un hueso auxiliar inmóvil.
Se mantienen las caídas físicas y el límite de ocho cadáveres; los cuerpos se estabilizan y desaparecen.

El tanque usa el **T-62** aportado, con torreta y salida de disparo independientes. El helicóptero pilotable
y el policial usan el **Ka-52**, con dos rotores que giran en sentidos opuestos. Se conserva el helicóptero
civil de noticias. Las piezas se agrupan en mallas compartidas y las texturas de ambos modelos son pequeñas.

El camión de Zen lleva **cuatro cajas**, sobre una tarima apoyada en el piso real del cajón. Para entregar,
estaciona en el rectángulo pintado de la calle frente al acceso norte del parque, detente, baja y habla con
el contacto usando **E / RB**. El camión puede quedar a unos 14 metros de él; no tienes que acercarlo al NPC.

| Contacto | Encargo clásico | Variante |
|---|---:|---:|
| Zen | $1,800 | $3,500 |
| El Llaves | $2,200 | $3,200 |
| El Carnicero | $2,000 | $5,000 |

Guía: **LEEME_CUERPOS_VEHICULOS.txt**. Créditos: **CREDITOS_MODELOS_VEHICULOS.txt**.
Verificación de aquella entrega: **710 comprobaciones correctas en Godot 4.7.2**, con vistas previas 3D de modelos
y cuerpos. No se midieron FPS ni se realizó una partida visual en Windows. Los resultados están en
**pruebas/resultado_cuerpos_vehiculos.json**. La misión principal adicional queda pendiente del guion.

## Suministros, vida y vehículos actualizados

Los modelos aportados sustituyen los cubos de chaleco, munición y dinero. El botiquín se exhibe en
las nuevas máquinas. El tanque del ejército ahora utiliza el modelo T-62;
el MilitaryTruck con seis ruedas se usa en la entrega de drogas de Zen.

Hay **33 expendedoras** con +50 de vida por **$15**, y la armería vende chalecos completos por **$80**
y paquetes de balas desde **$25**. Se redujeron los suministros gratuitos a **seis chalecos y ocho cajas**
en total. Las máquinas se indican con una cruz verde en el minimapa y se usan de frente con **F / Y**.

| Arma | Máximo de reserva, sin cargador |
|---|---:|
| Pistola | 160 |
| Revólver | 120 |
| Uzi | 200 |
| MP5 | 240 |
| MP5X | 240 |
| Escopeta | 96 |
| Francotirador | 60 |
| Lanzacohetes | 20 |

Los límites se aplican a las compras, cajas y partidas guardadas. Una compra parcial de balas cobra
sólo la cantidad recibida; vida, escudo y reservas completos no consumen dinero. Se conserva el orden
de compra de las armas, las manos libres y los controles de Xbox.

Guía y precios: **LEEME_SUMINISTROS.txt**. Créditos: **CREDITOS_MODELOS_SUMINISTROS.txt**.
Pruebas de suministros: **pruebas/resultado_suministros.json**; resultado conjunto actual en **pruebas/resultado_cuerpos_vehiculos.json**.
Los modelos nuevos comparten mallas y texturas; las texturas se prepararon a un máximo de 1024 píxeles.

## Tres encargos nuevos

Habla con Zen, El Llaves o El Carnicero usando E / RB y elige el trabajo en el selector.
Los tres encargos originales siguen disponibles. En el diario J / R3 también puedes elegir la variante
que quieres pedir y marcar el contacto; la aceptación se hace al hablar con él.

| Contacto | Nuevo encargo | Mecánica | Pago |
|---|---|---|---|
| Zen | Última salida | 3:30 para eliminar a seis guardias, robar el camión militar con la droga y estacionarlo en el cajón pintado de la calle frente al acceso norte del parque. Baja y entrega con E / RB; luego vuelve con Zen a cobrar. | $3500 |
| El Llaves | Sin foto, con pistas | Tres autos sin aros, flechas ni letreros: combina color y carrocería. Cada señuelo coincide con una sola pista. Examina con E / RB y lleva tu elección al taller; un error permite volver por otro. | $3200 |
| El Carnicero | La lista completa | Tres objetivos repartidos entre el refugio del norte, La Herradura y el escondite del este; puedes eliminarlos en cualquier orden. El HUD indica las bajas y guía al siguiente. Sus escoltas son obstáculos, no objetivos obligatorios de esta variante. | $5000 |

El reloj se detiene al pausar, consultar el diario, abrir la armería o ver una cinemática. Empieza después de la conversación
y deja de correr al entregar. Los checkpoints conservan el tiempo restante, las pistas, la identidad del
auto correcto, los candidatos descartados, las bajas y el daño de los objetivos vivos. Los guardados
de versión 2 continúan con su misión clásica. Las variantes guardadas de la entrega anterior migran
conservando el plazo y las bajas; también se guarda el estado del camión y las alertas ya vistas. El taller conserva el color de los candidatos mientras el
encargo de pistas está activo.

Se reutilizan los modelos y recintos existentes; los objetos adicionales sólo se crean durante el encargo.
Los diálogos nuevos son provisionales, basados en las ideas del guionista, y están en misiones/encargos.gd.
Guía: LEEME_NUEVOS_ENCARGOS.txt. Pruebas: pruebas/verificar_nuevos_encargos.gd y
pruebas/verificar_revision_misiones.gd. Resultado conjunto actual: 850 comprobaciones correctas con Godot 4.7.2
sin ventana; no se midieron FPS ni se hizo una revisión visual en Windows.

Zen y El Carnicero tienen escenas de detección en el mundo real: un enemigo cercano debe verte sin una
pared de por medio. Incluyen dos planos y subtítulos, aparecen una vez por zona y pueden omitirse con
A / Espacio / Esc. El Llaves no tiene estas escenas. Las voces nuevas quedan pendientes de los audios del equipo.
El contacto de entrega de Zen utiliza el modelo de gánster masculino.

Las salas de conversación se rediseñaron: taller con elevador y herramientas para El Llaves, sala urbana
con neón y equipo de música para Zen, y trastienda industrial con expedientes para El Carnicero.
La decoración está agrupada por material; las salas se cargan al usarlas y dejan de actualizarse al salir.

## Mando de Xbox actualizado

A salta y abre el paracaídas. L3 (clic del joystick izquierdo) activa la carrera mientras te mueves;
un segundo clic, detenerte, retroceder, apuntar o pausar la cancela. Shift conserva la carrera al mantenerlo.
El coche usa RT/LT para acelerar/frenar, RB para el freno de mano y Y para entrar o salir.
En helicóptero, RT/LT controlan la altura y RB/LB disparan ametralladora/cohete, sin disparar al subir.

A acepta en los menús y B vuelve. El diario tiene foco navegable con cruceta/stick; las conversaciones
aceptan A para continuar y Menú para omitir. La armería usa A para comprar/equipar, X para munición y B
para cerrar. Los avisos de encargos y los controles en pantalla cambian según teclado o mando; la cruceta
muestra la dirección específica. La configuración admite cualquier identificador de mando y evita duplicar
asignaciones al volver al menú. No se han cambiado las teclas del teclado ni los datos guardados.

Guía completa: LEEME_MANDO.txt. Verificación: pruebas/verificar_mando.gd, con eventos Xbox simulados.

## Apuntado, inventario y radio por vehículo

El lanzacohetes usa una cuadrícula de captura propia y zoom de 32°; el francotirador conserva su mira circular y zoom de 18°.
El modelo se oculta durante la mira y conserva la fijación de vehículos y los cohetes teledirigidos.

Las armas reciben espacios consecutivos según el orden de adquisición; las teclas 1–8, la rueda y el HUD
usan ese orden. La pistola inicial ya ocupa el espacio 1. Si no tienes otras armas y compras primero una
escopeta, recibe el 1. Comprar añade el arma al inventario; selecciona su tecla o EQUIPAR para sacarla.
El checkpoint conserva el orden. Los guardados anteriores conservan sus armas y se migran a espacios
consecutivos según el catálogo, porque esas versiones no registraban el historial de compra.

Al iniciar, cargar una partida o reaparecer, el personaje lleva las manos libres. Pulsa 0 / cruceta abajo
para guardar el arma; también puedes elegir Manos libres en la rueda Tab / LB. No se pierden las armas.

La radio comienza apagada en vehículos estacionados, de misión y helicópteros. Si robas un coche del tráfico,
trae la radio encendida. G / cruceta abajo la enciende o apaga, con un botón de estado en el HUD del vehículo.
Cada coche recuerda el interruptor al salir y volver, incluso si se descarga por distancia y reaparece.
R / T o cruceta derecha / izquierda cambian de emisora sin encender una radio apagada. La opción
Permitir radio en vehículos sigue disponible como ajuste general.

Detalles y comprobaciones: LEEME_ARMAS_RADIO.txt y pruebas/verificar_armas_radio.gd.

## Población por distancia, radio y sonidos de menú

Los NPC ambientales se descargan al superar 210 m de jugador y cámara y reaparecen al volver a 160 m.
Los autos ambientales usan 310 m para descargarse y 230 m para reaparecer. Se liberan sus nodos, animaciones,
físicas y materiales individuales; queda un registro ligero con posición, modelo y estado. Las cargas se reparten
en pequeños grupos. No se descargan los contactos, objetivos ni vehículos de misión, el auto ocupado o los NPC
en persecución, huida o interacción. Los personajes muertos y los autos destruidos no reaparecen.
El tráfico predeterminado pasa de 22 a 28 autos, conservando la calidad gráfica.

La radio ahora utiliza las tres canciones MP3 proporcionadas: Alex Syntek x Diva Virtual,
videoplayback y Suicidal-Idol x El rap de Fernanfloo. R / T o la cruceta del mando cambian la pista;
cada pista nueva empieza desde el inicio. Solo se carga la canción seleccionada y se conserva su posición al bajar
del vehículo y volver. El tema de menú se conserva. select menu.mp3 suena al pasar el ratón o mover el foco por
opciones interactivas del menú principal, pausa, opciones, diario y armería.

Detalles y pruebas: LEEME_POBLACION_RADIO.txt y pruebas/verificar_poblacion_audio.gd.

## Optimización de la entrega 14

Se agrupan las piezas estáticas por material y zona, conservando sus transformaciones, sombras y cuerpos de colisión.
Los NPC inactivos a más de 160 m de jugador y cámara suspenden sus físicas; se reactivan al acercarte. Las persecuciones,
huidas y asaltos activos continúan. La población no se reduce ni se eliminan vehículos, modelos, misiones o efectos.
La selección de animaciones se reutiliza, la vista 3D de la armería solo se dibuja al abrirla y el HUD evita redibujados
ocultos. Se corrige la alineación de personajes antes de entrar al árbol. El posprocesado conserva sus efectos y solo
genera mipmaps de pantalla cuando el clima necesita desenfoque. La calidad gráfica predeterminada no se ha rebajado.

Detalles, medición de CPU y comandos de prueba: LEEME_OPTIMIZACION.txt. Continúa el clima dinámico con nieve al 20%.

1. Abre Godot 4 (4.2 o superior) -> Importar -> selecciona `project.godot`.
   La primera vez Godot importa los modelos de armas (carpeta `guns/`); espera a que termine.
2. Play (F5). Opening cinematográfico -> menú principal -> JUGAR.
   Renderer recomendado: Forward+ (SSAO, SSIL y niebla volumétrica solo funcionan ahí).

## Controles
Teclado y ratón | Mando de Xbox (A para saltar y L3 para activar la carrera). Los botones en pantalla cambian solos según lo que uses.

| Acción | Teclado/ratón | Mando Xbox |
|---|---|---|
| Mover / cámara | WASD / ratón | LS / RS |
| Correr | Shift (mantener) | L3: pulsar joystick izquierdo para activar/desactivar |
| Saltar (y abrir paracaídas) | Espacio | A |
| Disparar / apuntar | Clic izq / der | RT / LT |
| Recargar | R | X |
| Rueda de armas / selección por orden de compra | Tab (mantener), 1–8 o rueda | LB (mantener) o D-pad izq/der |
| Guardar arma / manos libres | 0 | D-pad ↓ (a pie) |
| Subir/bajar de vehículo, guardar, Armería | F | Y |
| Hablar con un contacto de encargos / asaltar peatón | E | RB |
| Diario de encargos | J | R3 |
| Ayuda / Pausa | H / Esc | VIEW / MENU |
| Coche: acelerar / frenar / girar | W / S / A D | RT / LT / LS |
| Coche: freno de mano | Espacio | RB |
| **Vehículo: encender / apagar radio** | **G** | **D-pad ↓** |
| **Vehículo: cambiar de radio** | **R** (T = anterior) | **D-pad →** (← = anterior) |
| Helicóptero: subir / bajar | Espacio / Shift | RT / LT |
| Helicóptero: ametralladora / cohete | Clic izq / der | RB / LB |
| Menús: aceptar / volver | Enter / Esc | A / B |
| Menús: navegar | Flechas | Cruceta o stick izquierdo |
Diálogos: Espacio/clic (A) continuar, 1-3 (X/Y/B) elegir, Esc (MENU) saltar.
Ajustes de mando (sensibilidad, invertir Y, vibración) y tabla completa: Opciones > Controles.

## Armería
Empiezas solo con la Pistola. Lejos del centro, en las afueras al sur de la ciudad (sigue el punto naranja "$" del minimapa; hay un letrero en la avenida
de salida), está la Armería: párate en el
círculo naranja y pulsa F / Y. Compra armas con el dinero de misiones, asaltos y botín, y recarga munición.
Precios en weapon_shop.gd (CATALOG). Las armas compradas se guardan en el checkpoint.

## Tanques (5 estrellas)
Al llegar a 5 estrellas el ejército envía hasta 2 tanques que te persiguen por las calles y disparan obuses
(salen en rojo en el minimapa). Las balas casi no los dañan: usa el lanzacohetes (bloquea el objetivo
apuntando). Destruir uno da $750. Se retiran si bajas de 5 estrellas. Ajustes en tank.gd.

## Marcas de disparo
Cada impacto (suelo, paredes, coches, cajas...) deja un agujero (Decal). Máx. 160 a la vez (MAX_DECALS en main.gd).

## Clima (Opciones > Juego > Clima)
Soleado, Atardecer (se encienden faros y luces), Nublado (niebla y vista borrosa),
Lluvioso (charcos, personaje más lento, coches resbalan, relámpagos), Nevado (solo visual)
y Dinámico (clima + día/noche).

Dinámico incluye siempre el ciclo completo de amanecer, día, atardecer y noche: 12 minutos de juego por cada
24 horas del reloj. El clima se sortea por separado al empezar y cada 90-200 segundos, con transiciones suaves:
despejado 30%, nublado 25%, lluvia 25% y nieve 20% por sorteo. Un sorteo puede mantener el clima actual.
Puede estar nublado, llover o nevar de día y de noche; cambiar el clima no salta la hora al atardecer.
En los modos de clima fijo, la casilla «Ciclo día / noche» sigue permitiendo avanzar o detener el reloj.
«Atardecer» conserva su hora fija cuando se elige manualmente. Ver LEEME_CLIMA.txt y pruebas/verificar_clima.gd.

## Créditos
Armas: "Weapon Pack (Guns)" de @unkindfox (carpeta guns/obj_mtl).
Árboles: "tree_pack_v_0_1" (carpeta models/trees).
Rocas: "EEE - Low Poly Rock Pack 001" de Emerald Eel Entertainment (carpeta models/rocks).
Tema de menú: compuesto y sintetizado por código (music/menu_theme.ogg, tools/gen_music.py).
Canciones actuales de radio y sonido de selección: archivos MP3 proporcionados por el usuario, conservados sin conversión.

## Novedades
- Taller en la ciudad (bloque al este del parque) y en la base: entra con un coche para repararlo y repintarlo (-$100; con estrellas, -$300 extra para despistar a la policía).
- Base al oeste de la ciudad; mansión al este (con helipuerto en el techo); 3 casas en las afueras.
- Puntos verdes de guardado (checkpoint) en la base, mansión y casas. Menú: CONTINUAR.
- Zonas de cobertura (barreras, sacos de arena, contenedores) por la ciudad.
- Pandilleros rivales (rojos) en 3 territorios: te atacan si te ven. Aliados (azul/verde) en la base y la mansión no te atacan.
- Lanzacohetes guiado: apunta (clic der) a un vehículo hasta ver "OBJETIVO BLOQUEADO".
- Helicópteros con techo de vuelo y aterrizaje en tejados; F en el aire = salto con paracaídas (Espacio lo abre).
- Colonia residencial "Los Pinos" lejos de la ciudad (noreste): 10 casas, calle con farolas, cochera, vecinos y un punto de guardado. Se llega por la carretera desde la esquina noreste de la ciudad.


---------------------------------------------------------------------
NOVEDADES (misiones, cinemáticas, texturas y rendimiento)
---------------------------------------------------------------------
ENCARGOS Y CINEMÁTICAS (carpetas misiones/ y cinematicas/)
 Tres contactos te dan encargos repetibles. Acércate, mira su nombre y pulsa E (RB en mando); se abre
 una conversación con cámara propia. E / Espacio continúa el diálogo y Esc lo omite.
   El Carnicero (parque, acceso sur)  - "Una deuda pendiente": elimina al Cobrador y a sus escoltas. $800
   Zen (parque, camino central)       - "Paquetes perdidos": mata a los guardias y recupera los paquetes [E]. $650
   El Llaves (taller al este del parque) - "Cambio de dueño": recoge las llaves en la mansión [E], roba el
                                          carro viejo y llévalo al círculo del taller sin destruirlo. $900
 Cada encargo se juega en uno de tres recintos (nueve en total, repartidos por las afueras) y no repite el
 anterior. Al volver con el contacto hay cinemática de cierre y se cobra una sola vez. Se pueden repetir.
 El objetivo del Carnicero alterna entre pandillero y pandillera en cada encargo.
 Los contactos y el objetivo activo salen como puntos de color en el minimapa. J abre el diario: marcar un
 contacto o abandonar el encargo. El progreso y el encargo activo se guardan en los puntos verdes.
 Los textos de las conversaciones se editan en misiones/encargos.gd; los recintos en misiones/locaciones.gd.
 Más detalle en LEEME_MISIONES.txt y LEEME_MODELOS.txt.

CÁMARA: solo primera persona a pie; tercera persona automática al subir a un vehículo.

GRÁFICOS Y RENDIMIENTO (Opciones > Gráficos)
 Calidad de texturas Baja/Media/Alta/Ultra: cambia el detalle de los materiales
 (Ultra añade ladrillo, relieve procedural, hierba con matas, hojas), la resolución de las
 texturas de los personajes (512 / 1024 / 2048 / original), el filtrado anisotrópico y los mipmaps.
 Distancia de dibujado y de objetos pequeños, escala de render con FSR.
 NPC sin cuerpo procedural duplicado, animación y modelo apagados cuando están lejos,
 farolas sin ordenar cada frame, animación del jugador apagada en 1ª persona.


---------------------------------------------------------------------
NOVEDADES DE LA VERSIÓN 11
---------------------------------------------------------------------
- La versión inicial 11 usaba sólo minimapa. La actualización actual incluye mapa con M / cruceta arriba.
- Policías rediseñados (npc.gd): gorra de plato con placa, lentes oscuros, uniforme azul marino, chaleco
  táctico con placa y portanombre, banda reflectante, radio en el hombro, cinturón con linterna y hebilla,
  funda de pistola, guantes, botas altas y rótulo "POLICÍA" en la espalda. Con 4+ estrellas llegan con casco táctico.
- Terreno con relieve (terrain.gd): colinas y valles SOLO fuera de la ciudad (la ciudad queda a nivel 0), aplanado bajo calles,
  recintos, base, mansión, colonia y armería, colisión por mapa de alturas, y montañas con crestas, bosque de altura, roca con
  estratos y nieve en las cumbres más allá del muro. Árboles y rocas se asientan sobre el relieve (terrain.h(x, z)).
- Calles exteriores (outer_roads.gd): cintas de asfalto con curvas suaves que parten alineadas con la calle exterior de la
  ciudad, hombro de grava de borde irregular, línea central y líneas de borde; cubren recintos de misiones, base, mansión,
  casas, colonia Los Pinos y la armería. Con lluvia se mojan y reflejan (SSR) igual que las de la ciudad.
- Letreros (signs.gd): paneles con marco, tubos de neón o franjas de precaución, texto con contorno, subtítulo y pictograma
  luminoso (armería, taller, colonia, recintos de misiones, cartel de carretera de la armería, punto de guardado).
- Lluvia y nieve no se dibujan bajo techo: casas, talleres, cuartos de las mansiones y la armería registran su zona
  (add_rain_zone) y el shader de precipitación oculta las gotas dentro de ella.
- Alertas del HUD: notificaciones apiladas con icono y color según el tipo (dinero, recogida, éxito, peligro, aviso, radio),
  animación de entrada y salida y barra de tiempo; los avisos de interacción llevan fondo.
- Ragdolls: física articulada separada de la piel; conserva longitudes y escalas, corrige pesos auxiliares de la ropa
  y limita la separación de las uniones. Se exige el rig completo y se conservan como máximo ocho cadáveres.
- Recargas por arma (reload_anim.gd): pistola, revólver, subfusiles (MP5/Uzi), escopeta (cartucho a cartucho y bombeo),
  francotirador (cargador y cerrojo) y lanzacohetes (cohete metido por la boca), con la mano izquierda, accesorios y sonidos.
- Helicóptero pilotable con faro frontal que se enciende de noche; texturas con parteluces, repisas, dinteles, juntas de
  paneles y toldos en los edificios.
- Modelos rediseñados con detalle (vehicle_kit.gd + vehicle_specs.gd): 3 carrocerías de auto (sedán, cupé con alerón y SUV con
  parrilla de techo y defensa) con arcos de rueda, pilares, vidrios, parrilla, faros con aro cromado, calaveras, espejos, manijas,
  placas, escapes e interior con asientos y tablero; ruedas con rin de 5 rayos y caliper que giran, y las delanteras giran con el
  volante. Helicópteros con cabina acristalada, cowling, cola con deriva y estabilizadores, patines con puntales y rotores de
  4 palas; policía con barra de luces y reflector, noticias con cámara y el pilotable con alas, vainas de cohetes y cañón.
  Lanzacohetes con mira óptica, tobera, bandas de advertencia y empuñaduras; cohete con ojiva, aletas, llama y estela de humo.
  Manos con guante táctico (nudillos reforzados) y antebrazo con manga y pliegues; la izquierda lleva reloj.
  Cada modelo es una malla fusionada y compartida (pocos nodos). Los diseños se editan en tools/diseno/*.py y se regeneran
  con: python3 tools/diseno/export_gd.py (vistas previas en tools/diseno/vista_previa/).
- Música: tema de menú / pausa / cinemáticas "mafia noir" en vals de re menor (tools/gen_music.py).
  La radio original se sustituyó por las tres canciones MP3 proporcionadas, descritas al inicio de este documento.
  R / D-pad → siguiente, T / D-pad ← anterior.
  El volumen se controla en Opciones > Volumen de la música. G enciende/apaga la radio del vehículo; Opciones > Juego permite deshabilitarla globalmente.
- Bosques en todas las zonas vacías (fuera de la ciudad, casas y carreteras) con los 9 tipos de árbol del pack,
  zonas de pinar, riscos y rocas sueltas con las rocas del pack (forest.gd). Los árboles de la ciudad y los jardines
  también usan ahora esos modelos. Colisiones en troncos y rocas; los bloques se descartan por distancia.
  Si faltan los modelos, el juego usa los árboles procedurales de antes.
