# Deuda de Sangre · V1.33 · Voces de introducción, fiesta y mudanza

## Instalar

El ZIP completo contiene el proyecto de Godot. Descomprime `DDS_V1.33.zip`,
abre `DDS V1.33/project.godot` con Godot 4.7.2 y espera la importación.

Para actualizar tu proyecto, cierra el juego y Godot. Conserva una copia de
la carpeta anterior y descomprime `Parche_DDS_V1.33.zip` donde está
`project.godot`, aceptando reemplazar los archivos. Usa el mismo espacio de
guardado para continuar. El parche conserva las actualizaciones anteriores.

**Para escuchar estas grabaciones desde el comienzo, inicia una partida
nueva en un espacio vacío.** Las partidas que ya terminaron la introducción
conservan su progreso y no vuelven a reproducirla automáticamente.

## Grabaciones incorporadas

Se colocaron las cuarenta y una intervenciones recibidas usando sus identificadores
del guion de Loquendo:

| Escena | Grabaciones |
| --- | ---: |
| Turno de Moisés | 1 |
| Cena familiar | 7 |
| Encuentro con el conocido | 8 |
| Primer encargo del auto | 4 |
| Preparativos de la fiesta con Armando | 11 |
| Conversación inicial de la mudanza | 10 |
| Total | 41 |

Los veinticinco M4A se convirtieron a OGG Vorbis para que Godot los reproduzca.
Los dieciséis MP3 se conservaron sin recodificar. No se recortaron las frases
ni se cambió el tono de las voces. La duración total es de unos 178.6 segundos.
Los archivos del juego, el texto asignado y los datos de cada original están
en `voces/grabaciones_v133.json`.

Cada voz suena al aparecer su intervención. Se mantienen los subtítulos y
el avance manual de la conversación. Avanzar a otra línea detiene el audio
anterior; omitir o cancelar la introducción también lo detiene. Cambiar de
plano sin cambiar de intervención no vuelve a empezar la misma grabación.

La música baja mientras habla un personaje y recupera su volumen al acabar
la frase. El volumen general sigue controlando las voces. Las intervenciones
que todavía no tienen grabación siguen usando su texto habitual.

La asignación también comprueba que el texto del juego coincida con el de
la grabación registrada. Esto evita utilizar una voz antigua si después se
modifica esa frase del guion.

Las conversaciones al aceptar los encargos normales, intermedios y posteriores
continúan con texto, según lo indicado. No se generaron voces para esos encargos.

## Comprobación

`pruebas/resultado_voces_introduccion.json` verifica las cuarenta y una asignaciones,
la reproducción real con el árbol pausado, el final de una frase, el volumen
de la música, el avance, la omisión por teclado y mando, la cancelación y la
carga. `pruebas/resultado_voces_fiesta_mudanza.json` comprueba los dos encuentros
y la última intervención de la mudanza. Los informes de introducción y
misiones anteriores comprueban que se
conserven sus cámaras, personajes y guardados.

No se cambian los archivos originales de modelos, texturas, radio ni música
de apertura. Se conservan las cuatro canciones de V1.32, la advertencia
conjunta de Llaves y Carnicero y la despedida familiar.

La validación se hizo con Godot 4.7.2 en Linux y un controlador de audio de
prueba; no mide la latencia del dispositivo de audio del jugador en Windows.
