# Deuda de Sangre · V1.34 · Edición normal

## Borrar una partida

Abre **Nueva partida** o **Cargar partida**. Cada espacio ocupado tiene un
botón **Borrar**. La confirmación identifica el espacio elegido; selecciona
**Conservar partida** para cancelar o **Borrar partida** para eliminarlo.

Al confirmar se eliminan el archivo principal de ese espacio, su copia de
recuperación y cualquier escritura temporal pendiente. El espacio queda
disponible al instante para crear otra partida. Los demás espacios conservan
su progreso. Una partida borrada no reaparece al reiniciar por una migración
del antiguo sistema de guardado.

## Contenido

Se conservan las misiones, sus requisitos, las cinemáticas, las 41 voces
recibidas y las cuatro canciones de la radio de V1.33. Los modelos, texturas,
música y el identificador del proyecto permanecen iguales para continuar
usando las partidas anteriores.

Abre `game/project.godot` con Godot 4.7.2. Para escuchar las voces de la
introducción desde el comienzo, inicia una partida en un espacio vacío.

## Comprobación

`pruebas/resultado_borrado_partidas.json` comprueba confirmar y cancelar,
el borrado de copias de recuperación, los cinco espacios independientes,
la creación de una partida en el espacio liberado y la prevención de
recuperaciones antiguas. Los verificadores de menú y voces comprueban
además la carga, la introducción y la reproducción de los diálogos.

Informe conjunto: `pruebas/resultado_validacion_v134.json`. Las pruebas
automatizadas se ejecutaron en Linux con Godot 4.7.2 y audio Dummy.
