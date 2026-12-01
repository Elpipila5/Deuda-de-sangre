# Explosiones, combate y mira del lanzacohetes

Las explosiones conservan fuego irregular, humo ascendente, chispas y destello. Se redujeron las
capas transparentes superpuestas y se sustituyó el ruido calculado por píxel por una máscara de
128 × 128 compartida, con mipmaps. Se prepara al cargar el juego y las curvas y degradados se reutilizan.

| Calidad | Partículas antes | Partículas ahora |
|---|---:|---:|
| Baja | 34 | 28 |
| Media | 50 | 40 |
| Alta | 66 | 48 |
| Ultra | 82 | 58 |

En Alta son aproximadamente un 27% menos de partículas. Se mantienen como máximo ocho efectos
simultáneos. El destello se libera al terminar su fase y los nodos de fuego y chispas se liberan antes
que el humo, que sigue expandiéndose hasta desaparecer. No cambia el daño ni el alcance de la explosión.

La medición de construcción y liberación en CPU dio una mediana de 0.0354 ms por efecto antes y
0.0292 ms ahora, sobre 180 creaciones de cada versión. Esta medición no representa FPS ni tiempo de GPU.

El combate tiene un balance general más accesible. No se añadió un selector de dificultad.

| Enemigo | Ajuste |
|---|---|
| Policías y rivales a pie | Menor precisión, menor daño por tiro y entre 1.05 y 1.7 segundos entre tiros. |
| Guardias de misión | Menor precisión, menor daño por tiro y entre 1.2 y 1.9 segundos entre tiros. |
| Helicóptero policial | Menor precisión y ráfagas de seis tiros con intervalos mayores. |

Moverte horizontalmente reduce su precisión. Las trazadoras fallidas pasan fuera del personaje y no
le quitan vida. Las paredes y los vehículos interpuestos bloquean las balas. Los aliados conservan
su comportamiento; las armas, munición y daño del jugador se mantienen.

El lanzacohetes tiene una retícula propia con cuadrícula central de 3 × 3, contorno legible y
campo de visión de 32°, más amplio que el zoom de 18° del francotirador. El arma no tapa la vista.

1. Mantén **LT / clic derecho** y encuadra un vehículo dentro de la cuadrícula.
2. La barra y el contorno pasan a ámbar mientras adquiere el objetivo.
3. Mantén el objetivo visible durante unos **0.6 segundos**. El verde confirma la fijación.
4. Dispara con **RT / clic izquierdo** para lanzar el cohete teledirigido.

Se puede adquirir un vehículo que esté dentro de la cuadrícula sin tocarlo con el centro exacto.
También se admite una parte visible del vehículo dentro del área. No se fija a través de paredes
ni más allá de 500 metros. La selección conserva el objetivo actual mientras permanezca visible en
el área; salir del área, destruirlo o soltar la mira cancela la fijación. Sin fijación, el cohete
sigue disparándose en línea recta como antes. El francotirador conserva su mira circular propia.

**Verificación:** 895 comprobaciones correctas en Godot 4.7.2, incluidas las pruebas anteriores,
adquisición fuera del punto central, progreso, obstáculos, misil guiado, disparos enemigos reales,
coberturas y liberación de efectos. En la muestra de 200 tiros por tipo hubo tanto aciertos como fallos;
se comprobó que los fallos no dañan al jugador. Los shaders se compilaron en las cuatro calidades.

Resultados: `pruebas/resultado_explosiones_combate_mira.json`.
No se midieron FPS de renderizado ni se realizó una partida visual en Windows con mando físico.

Extrae el ZIP en una carpeta nueva y abre su `project.godot`. No cambia el nombre interno del proyecto
ni la ubicación de las partidas guardadas; las partidas anteriores siguen siendo compatibles.
