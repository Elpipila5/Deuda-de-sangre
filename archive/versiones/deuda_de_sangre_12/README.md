# Deuda de Sangre 11 (Godot 4.3+) · versión con encargos y música gánster

1. Abre Godot 4 (4.2 o superior) -> Importar -> selecciona `project.godot`.
   La primera vez Godot importa los modelos de armas (carpeta `guns/`); espera a que termine.
2. Play (F5). Opening cinematográfico -> menú principal -> JUGAR.
   Renderer recomendado: Forward+ (SSAO, SSIL y niebla volumétrica solo funcionan ahí).

## Controles
Teclado y ratón | Mando de Xbox (esquema de GTA V). Los botones en pantalla cambian solos según lo que uses.

| Acción | Teclado/ratón | Mando Xbox |
|---|---|---|
| Mover / cámara | WASD / ratón | LS / RS |
| Correr | Shift | A (mantener) |
| Saltar (y abrir paracaídas) | Espacio | L3 (abrir paracaídas: A) |
| Disparar / apuntar | Clic izq / der | RT / LT |
| Recargar | R | X |
| Rueda de armas | Tab (mantener) o 1-8 / rueda | LB (mantener) o D-pad izq/der |
| Subir/bajar de vehículo, guardar, Armería | F | Y |
| Hablar con un contacto de encargos / asaltar peatón | E | RB |
| Diario de encargos | J | R3 |
| Ayuda / Pausa | H / Esc | VIEW / MENU |
| Coche: acelerar / frenar / girar | W / S / A D | RT / LT / LS |
| Coche: freno de mano | Espacio | A |
| **Coche: cambiar de radio** | **R** (T = anterior) | **D-pad →** (← = anterior) |
| Helicóptero: subir / bajar | Espacio / Shift | A / LB |
| Helicóptero: ametralladora / cohete | Clic izq / der | RT / LT |
Diálogos: Espacio/clic (A) continuar, 1-3 (X/Y/B) elegir, Esc (MENU) saltar.
Ajustes de mando (sensibilidad, invertir Y, vibración) y tabla completa: Opciones > Controles.

## Armería
Empiezas solo con la Pistola. En el parque (marcador naranja "$" en el minimapa) hay una Armería: párate en el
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
y Dinámico (cambia solo).

## Créditos
Armas: "Weapon Pack (Guns)" de @unkindfox (carpeta guns/obj_mtl).
Árboles: "tree_pack_v_0_1" (carpeta models/trees).
Rocas: "EEE - Low Poly Rock Pack 001" de Emerald Eel Entertainment (carpeta models/rocks).
Música: compuesta y sintetizada por código y renderizada a OGG (carpeta music/, ver tools/gen_music.py).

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
- Se quitó el mapa a pantalla completa (tecla M / doble B). Queda el minimapa del HUD.
- Policías rediseñados (npc.gd): gorra de plato con placa, lentes oscuros, uniforme azul marino, chaleco
  táctico con placa y portanombre, banda reflectante, radio en el hombro, cinturón con linterna y hebilla,
  funda de pistola, guantes, botas altas y rótulo "POLICÍA" en la espalda. Con 4+ estrellas llegan con casco táctico.
- Música gánster (tools/gen_music.py): tema de menú / pausa / cinemáticas "mafia noir" en vals de re menor
  (mandolina en trémolo, cuerdas, contrabajo y timbales) y 4 estaciones de radio en el coche y el helicóptero:
  West Coast G-Funk 92.0 (bajo funk, silbido con portamento, piano eléctrico), Boom Bap Mafioso 88.0 (piano polvoriento,
  vinilo, metales con swing), Trap Oscuro 99.5 (808 con deslizamientos, hi-hats con redobles, coro) y
  Lowrider Soul 74.0 (Rhodes en 12/8, falsete, guitarra con wah). R / D-pad → siguiente, T / D-pad ← anterior.
  El volumen se controla en Opciones > Volumen de la música; la radio se apaga en Opciones > Juego.
- Bosques en todas las zonas vacías (fuera de la ciudad, casas y carreteras) con los 9 tipos de árbol del pack,
  zonas de pinar, riscos y rocas sueltas con las rocas del pack (forest.gd). Los árboles de la ciudad y los jardines
  también usan ahora esos modelos. Colisiones en troncos y rocas; los bloques se descartan por distancia.
  Si faltan los modelos, el juego usa los árboles procedurales de antes.
