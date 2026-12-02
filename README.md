# Deuda de Sangre

Videojuego desarrollado por **Bugambilia Studio**.

## Versión actual: V1.34 · Edición normal

Abre [`game/project.godot`](game/project.godot) con **Godot 4.7.2** y espera
a que termine la importación de recursos. También puede abrirse con la
edición .NET. La lógica del proyecto actual está escrita en GDScript.

Esta versión incluye todas las misiones, cinemáticas y mejoras de V1.33,
las cuatro canciones de la radio y las 41 grabaciones recibidas. La historia
conserva sus requisitos y desbloqueos habituales.

En **Nueva partida** y **Cargar partida**, cada espacio ocupado tiene un botón
**Borrar**. Confirma el número del espacio para liberar esa partida y crear
otra; los demás espacios conservan sus datos. El guardado borrado no vuelve
a aparecer desde una copia antigua al reiniciar.

Detalles: [`game/LEEME_V1.34_PARTIDAS.md`](game/LEEME_V1.34_PARTIDAS.md).

## Estructura

| Carpeta | Contenido |
| --- | --- |
| `game/` | Proyecto actual de Godot y recursos de ejecución |
| `game/historia/`, `game/misiones/` | Historia, cinemáticas y encargos |
| `game/voces/` | Audios del juego y su correspondencia con el guion |
| `game/assets/audio/voices/originales/` | Las 41 grabaciones originales |
| `game/pruebas/` | Verificadores e informes |
| `design/` | Figma, concept art y arte original |
| `docs/` | Guiones, GDD y documentación |
| `marketing/` | Contenido promocional |
| `archive/versiones/` | Versiones históricas, conservadas por separado |

Los modelos, texturas y música de V1.33 se conservan. Las carpetas de material
fuente en `game/assets/` usan `.gdignore` para evitar importar duplicados y
archivos de autoría. Los suministros usados por el juego en
`game/assets/suministros/` siguen importándose normalmente.

El identificador del proyecto permanece igual para recuperar las partidas
anteriores desde la carpeta de usuario de Godot.

## Verificación

Se ejecutaron 110 comprobaciones con el motor real: borrado y recuperación
de espacios, creación y carga de partidas, conservación de los demás
guardados y reproducción de las voces.

Informe: [`game/pruebas/resultado_validacion_v134.json`](game/pruebas/resultado_validacion_v134.json).
Las pruebas se hicieron en Linux con audio Dummy; no sustituyen una sesión
manual en Windows con mando físico.

## Versiones históricas

El índice de [`archive/versiones/`](archive/versiones/) conserva las versiones
anteriores. Los cambios actuales se integran en `game/` y en el historial de Git.
