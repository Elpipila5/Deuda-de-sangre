# DDS V1.28.2 · Fiesta y personajes en cinemáticas

## Cambios

- El cuchillo se entrega al aceptar La fiesta y permanece guardado durante el
  viaje, la exploración y el acercamiento al objetivo. Sólo se muestra en la
  acción de la cinemática al utilizarlo; se conserva su restricción a esta misión.
- Se eliminó al escolta que seguía al padre de Mariana y salía del despacho.
  El padre recorre su ruta solo y espera dentro de su cuarto. Los dos guardias
  de entrada conservan sus puestos.
- Durante los diálogos se congelan la posición, los giros, las mallas y los huesos
  de los actores. Se suspenden tanto el balanceo al hablar como las animaciones
  de reposo. La cámara usa un plano fijo por intervención y cambia de personaje
  según el diálogo.
- Al cerrar o saltar la cinemática se recupera el estado anterior de los actores.
  Fuera de ella se conserva el movimiento normal del juego, incluida la caminata
  del padre hacia su cuarto.
- Se conserva la acción del cuchillo y el ragdoll posterior. Los personajes quedan
  quietos durante las conversaciones; las acciones concretas de la secuencia y
  la caída física siguen ejecutándose.
- Se ajustó el apoyo físico de los pies y las piernas del padre para reducir el
  hundimiento de la ropa y los zapatos en el suelo. El ragdoll permanece en el
  escenario hasta que se abandona o termina la misión.
- Se actualizaron los textos del encargo y la interfaz para que no mencionen al
  escolta eliminado y dejen claro que el cuchillo está guardado.

## Instalar

El parche es acumulativo para DDS V1.28 y V1.28.1: incluye también la corrección
del acceso a vehículos eliminados al terminar las misiones del Acto III.

1. Detén la ejecución del juego.
2. Extrae `Parche_DDS_V1.28.2.zip` en la carpeta donde está `project.godot`.
3. Reemplaza los archivos y conserva las carpetas `historia` y `cinematicas`.
4. Vuelve a ejecutar el proyecto y carga tu partida.

También se entrega el proyecto completo `DDS_V1.28.2.zip`. Se mantienen la
configuración del proyecto y el formato de los cinco espacios de guardado.

## Validación

En Godot 4.7.2 pasaron 432 comprobaciones entre:

- Inmovilidad real de raíces, mallas y huesos durante el diálogo, cambios de
  interlocutor, planos de cámara y restauración al cerrar.
- Fiesta completa, sigilo, cuchillo oculto, recorrido sin escolta, reintentos,
  salida de la misión y guardado.
- Agarre del cuchillo y ragdoll con 17 segmentos físicos, contactos con el suelo
  y pausa de la simulación.
- Mapa, guía, distancia, salto y controles de las indicaciones.
- Continuación del Acto III, progresión de misiones, cinco partidas y eliminación
  segura de vehículos al completar, abandonar o cargar una misión.

Los informes de las pruebas están en `pruebas/`.
