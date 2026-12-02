# DDS V1.28.4 · Limpieza del mundo y continuidad de la historia

## Carros y dinero

- Los carros destruidos se retiran después de un minuto de juego activo.
  La destrucción inicia un minuto nuevo para los restos.
- Los vehículos que hayas utilizado y dejado vacíos también se retiran al
  minuto. Volver a subir reinicia ese tiempo; mientras conduces se conservan.
- Los vehículos útiles para una misión, los cerrados pendientes de sus llaves,
  el tráfico y los estacionados originales conservan sus reglas normales.
- El tiempo de un carro abandonado se conserva al descargarlo por distancia.
  También puede vencer mientras está descargado; regresar no lo hace reaparecer.
- El dinero que cae al eliminar a un NPC desaparece a los 20 segundos si no se
  recoge. Al vencer se retira tanto del escenario como de la lista de recogibles.
- El dinero recogido solo se paga una vez. Los chalecos y la munición mantienen
  su funcionamiento anterior y no reciben la caducidad del dinero.
- Los tiempos se detienen en menús, pausas y cinemáticas. La limpieza desvincula
  las referencias del jugador antes de liberar un vehículo para evitar el error
  del HUD al intentar acceder a un objeto eliminado.

## Historia sin rótulos de actos

Se quitaron los números de acto de cinemáticas, nombres del narrador, diario,
botones de encargos, objetivos y mensajes del juego. Se conservan los nombres
de las escenas y las indicaciones necesarias para saber adónde ir.

El diario muestra los asuntos que ya están disponibles. No anuncia de antemano
la mudanza ni cuántos días faltan para que Mariana vuelva a hablar. La llamada
mantiene su condición de tres días de juego, sin un contador que adelante el
acontecimiento al jugador.

## Contenido tomado de los guiones

- Se añadió la conversación con Armando de las páginas 1 y 2 del documento
  «Guión - Acto 2». Después del encargo de El Carnicero aparece la casa familiar
  como destino. Armando comenta que llevó a Luis a los cursos de dibujo que
  Moisés había pagado y habla con él de su trabajo. Después se retoma la salida
  nocturna a la fiesta. La charla usa los modelos existentes y mantiene a ambos
  personajes quietos durante el diálogo.
- Se completó el intercambio del apodo Moisex del documento «Guión - Acto 3»,
  incluida la reacción incómoda, la pregunta de si le gusta y su respuesta.
- El guardado recuerda la charla con Armando para evitar repetirla al reintentar.
  Una partida anterior que ya terminó la fiesta continúa desde su avance.

La continuación de Mariana se mantiene dentro de los acontecimientos ya
implementados. Las futuras misiones de redención quedan pendientes de la
propuesta del autor.

## Instalar

El parche es acumulativo para DDS V1.28, V1.28.1, V1.28.2 y V1.28.3.

1. Detén la ejecución del juego.
2. Extrae `Parche_DDS_V1.28.4.zip` donde está `project.godot`.
3. Reemplaza los archivos y conserva las subcarpetas incluidas.
4. Abre el proyecto y carga tu espacio de partida.

También se entrega `DDS_V1.28.4.zip` con el proyecto completo. Se mantienen
el nombre interno del juego y la ubicación de los cinco espacios de guardado.
Los modelos, las texturas, el audio y la configuración del proyecto conservan
sus archivos originales.

## Comprobaciones

573 comprobaciones aprobadas en Godot 4.7.2:

| Prueba | Comprobaciones |
| --- | ---: |
| Caducidad de dinero y vehículos, pausa, streaming y continuidad | 47 |
| Recorrido completo de la fiesta, nueva charla y guardado | 66 |
| Población, restauración a distancia y audio | 61 |
| Familia, mudanza y continuación de Mariana | 78 |
| Inmovilidad, cámaras, cuchillo y ragdoll de la fiesta | 37 |
| Introducción y espacios independientes | 47 |
| Progresión y requisitos por personaje | 160 |
| Referencias de vehículos y retorno al control a pie | 39 |
| Guía, mapa, indicaciones y salto | 38 |

Se observaron temporizadores en fotogramas reales y se comprobaron los límites
de 20 y 60 segundos mediante avance de tiempo controlado. También se revisaron
cuatro capturas OpenGL a 1280 × 720 de los encuadres de la nueva charla y la
interfaz sin rótulos de actos. Los informes están en `pruebas/`.
