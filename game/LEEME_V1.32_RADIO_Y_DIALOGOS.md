# Deuda de Sangre · V1.32

## Instalar y continuar

El ZIP completo contiene el proyecto de Godot. Descomprime `DDS_V1.32.zip`,
abre `DDS V1.32/project.godot` con Godot 4.7.2 y espera la importación de recursos.

Para actualizar, cierra el juego y Godot. Conserva una copia del proyecto y
extrae `Parche_DDS_V1.32.zip` dentro de la carpeta donde está `project.godot`,
aceptando reemplazar los archivos. Continúa en el mismo espacio de guardado.
El parche conserva los cambios acumulados de las versiones anteriores.

## Una sola advertencia de Llaves y Carnicero

El primer personaje vencido deja de atacar y espera. La partida sigue y el
GPS apunta al que todavía puede combatir. Cuando los dos están vencidos,
empieza **una sola cinemática** con Llaves, Carnicero y Moisés, donde ambos
advierten que Tornillo irá por Moisex. La muerte de los dos se confirma al
terminar esa conversación. No hay una cinemática separada por cada baja.

Se conservan el guardado entre las dos bajas, la interrupción de la escena y
la omisión. Una partida parcial de V1.31 que ya vio las últimas palabras de
uno de ellos puede terminar sin resucitarlo ni repetir su intervención.
La conversación final de Tornillo, el regreso a casa de Mariana, la despedida
familiar y los trayectos de la cita permanecen disponibles según el progreso.

## Radio nueva

Sólo están disponibles las cuatro canciones enviadas, sin recodificar:

| Nombre en la radio | Archivo recibido |
| --- | --- |
| Radio Libre · Tema 1 | AUD-20260926-WA0015.mp3 |
| Radio Libre · Tema 2 | AUD-20260926-WA0012.mp3 |
| Radio Libre · Tema 3 | AUD-20260926-WA0013.mp3 |
| Barrio Royalty | barrio_royalty.mp3 |

Los primeros tres MP3 no traen título en sus metadatos, por eso se muestran
como Tema 1, 2 y 3. Conservan los controles habituales de encendido y emisora.
Se retiran las tres pistas de radio recientes y las cuatro OGG antiguas que
todavía estaban en el proyecto. Al abrir el juego desde el editor se limpia
esa lista de archivos anteriores si quedaron al aplicar el parche.

La música ambiental de la fiesta usaba una de esas pistas retiradas; ahora
utiliza Barrio Royalty. El tema de apertura, introducción y montaje final se
conserva. Los modelos, las texturas y los demás sonidos no cambian.

## Textos para Loquendo

`dialogos_loquendo/01_Dialogos_solicitados.txt` contiene la introducción
completa, los comienzos y aceptaciones de todas las misiones y la despedida
final donde hablan Mariana, Zen y la familia. Son 29 escenas y 182
intervenciones, incluyendo una pausa sin voz y las doce variantes reales de
la pista de color y carrocería del auto de Llaves.

`02_Resto_cinematicas.txt` añade por separado las entregas y las escenas
intermedias, la confesión de Mariana y las últimas palabras. El catálogo
completo abarca 53 escenas, 296 intervenciones y 293 grabaciones con palabras.
Los mensajes de WhatsApp y las pausas se marcan sin voz.

El paquete `Dialogos_completos_Loquendo_DDS_V1.32.zip` incluye esos textos,
archivos por escena y personaje, un CSV, el catálogo JSON y un TXT limpio por
frase. Usa un MP3 por intervención con el nombre indicado. Lee sólo el texto;
los identificadores y las indicaciones no se pronuncian. Moisés y Moisex son
el mismo personaje y usan la misma voz. Los textos se extrajeron directamente
de los guiones que lee el juego. Todavía no se añaden voces generadas: se
prepara el material para incorporar las grabaciones que envíes después.

## Verificación

Los informes de `pruebas/` comprueban la escena conjunta en ambos órdenes de
combate, guardado entre bajas, interrupción y migración parcial, las cuatro
pistas decodificadas, la retirada de las anteriores y las misiones previas.
También se valida la integridad y unicidad del catálogo para Loquendo.

Se revisaron cuatro capturas reales con OpenGL por software. Las pruebas se
ejecutaron con Godot 4.7.2 en Linux; no miden el rendimiento de la GPU del
jugador ni una sesión prolongada en Windows.
