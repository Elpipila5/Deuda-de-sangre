# DDS V1.28.3 · Introducción del Acto I y salida de la familia

## Introducción al crear una partida

La opción Nueva partida inicia una adaptación en cinemáticas del documento
«Guión - Acto 1»: vista aérea de la ciudad y del barrio, fin del turno de
recolector, cena familiar, encuentro con el conocido, entrega del primer auto,
compra de despensa y presentación de El Llaves, Zen y El Carnicero.

Después de esa presentación Moisés llega al camino este de la plaza. El juego
devuelve los controles, deja las manos libres y marca la ubicación real de
El Llaves en el taller, con distancia y destino en el mapa. Desde ahí continúan
los encargos que ya existían. El montaje inicial no suma repeticiones a los
requisitos de las misiones ni modifica la economía inicial de la partida.

- E, Espacio, Enter o A del mando: continuar el diálogo.
- Omitir introducción, Esc, B o Start: saltar el montaje completo y comenzar
  en la misma entrada a las misiones de la plaza.
- Cada espacio guarda si ya terminó la introducción. Si se cierra antes de
  acabarla, al cargar vuelve a empezar la introducción con el espacio intacto.
- Las partidas de versiones anteriores continúan desde su guardado y no
  reproducen una introducción que quedaría fuera de su momento narrativo.
- Los personajes permanecen quietos durante el diálogo y la cámara cambia
  de interlocutor. Al terminar o al omitir se retiran los actores temporales,
  se restaura el reloj y vuelve la cámara del jugador.

## Casa de los padres después de la fiesta

- Alejandro y Natalia desaparecen al terminar la discusión en la que echan
  a Moisés de la casa.
- La despedida posterior incluye únicamente a Moisés, Armando y Luis.
- Al terminar la despedida se retiran los hermanos de ese reparto temporal.
  Volver a la casa tras la mudanza no vuelve a crear a la familia.
- El estado se conserva al guardar y cargar. También se reconocen partidas
  anteriores que ya habían comenzado a cargar el camión o terminado la mudanza.
- Si se abandona la mudanza después de la discusión, retomarla conserva la
  despedida pendiente en vez de saltarla o volver a mostrar a los padres.

Se conservan los cambios de V1.28.1 y V1.28.2: referencias seguras a vehículos,
cuchillo guardado, recorrido del padre de Mariana sin escolta, personajes
inmóviles durante los diálogos y su ragdoll después de morir. No se sustituyen
texturas, modelos ni materiales de los archivos originales.

## Instalación

El parche es acumulativo para DDS V1.28, V1.28.1 y V1.28.2.

1. Detén el juego y cierra la ejecución del proyecto en Godot.
2. Extrae `Parche_DDS_V1.28.3.zip` en la carpeta que contiene `project.godot`.
3. Reemplaza los archivos y conserva sus subcarpetas.
4. Abre el proyecto. Para ver la introducción elige Nueva partida y un espacio
   vacío; para seguir tu progreso elige Cargar partida o Continuar.

También se entrega el proyecto completo en `DDS_V1.28.3.zip`.
Se conserva el nombre interno del proyecto y la ubicación de los cinco guardados.

## Validación

372 comprobaciones aprobadas en Godot 4.7.2:

| Prueba | Comprobaciones |
| --- | ---: |
| Introducción, ocho escenas, omisión, retorno al juego y espacios independientes | 47 |
| Acto III, conversaciones familiares, mudanza y migración de guardados | 78 |
| Selector real de partidas y menús | 11 |
| Poses, cámaras de la fiesta y conservación del ragdoll | 37 |
| Progresión, requisitos por personaje y cinco partidas | 160 |
| Referencias a vehículos eliminados y retorno al control a pie | 39 |

Además se revisaron doce capturas del recorrido con renderizado OpenGL a
1280 × 720, incluidos los encuadres de la familia, la presentación de los
contactos, el auto y la llegada jugable a la plaza. Las pruebas usan guardados
aislados. Los informes están en `pruebas/`.
