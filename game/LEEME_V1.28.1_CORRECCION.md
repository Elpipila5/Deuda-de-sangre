# DDS V1.28.1 · Corrección al terminar misiones

Se corrigió el fallo de `hud.gd:623` al intentar leer un vehículo que ya había
sido eliminado. Al cerrar la carrera o la mudanza, el juego borraba los vehículos
de la misión y el aviso para subir podía conservar una referencia a ellos hasta
el siguiente paso de física.

La limpieza del Acto III ahora desvincula los autos, los rivales de la carrera y
el camión antes de eliminarlos. El jugador y la interfaz descartan referencias
liberadas o pendientes de borrado. Interactuar no permite entrar en un vehículo
eliminado. Si desaparece el vehículo conducido, se recuperan la cámara a pie y
la colisión del jugador.

Archivos corregidos:

- `hud.gd`
- `player.gd`
- `historia/acto_tres.gd`

## Aplicar el parche pequeño

Detén la ejecución del juego. Extrae `Parche_DDS_V1.28.1.zip` en la carpeta de tu
proyecto V1.28 donde está `project.godot`, conservando la carpeta `historia` y
reemplazando los tres archivos anteriores. Vuelve a ejecutar y carga tu partida.

También está disponible el proyecto completo `DDS_V1.28.1.zip`.
La corrección conserva el formato y la ubicación de las partidas existentes.

## Pruebas

Se reprodujo el fallo original con la misma pila en `hud.gd:623`.
Después de corregirlo pasaron, en Godot 4.7.2:

- 39 comprobaciones de referencias, cierre, abandono y carga de misiones,
  autos rivales, camión y recuperación a pie tras eliminar el vehículo conducido.
- 70 comprobaciones del flujo completo del Acto III y sus guardados.
- 16 comprobaciones de conducción, cámara y controles de teclado y mando.

Los resultados de estas ejecuciones están en `pruebas/`.
