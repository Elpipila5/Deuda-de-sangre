# Validación de esta entrega

Motor: Godot 4.6.3, Linux. Fecha: 11 de noviembre de 2026.

## Pruebas de integración

Ejecutado:

```sh
godot --headless --path . --script res://pruebas/verificar_encargos.gd
```

Resultado: **110 comprobaciones correctas, 0 fallos**, sin errores de script en esta ejecución.

Se cargó la escena principal y se comprobó:

- Retirada del gestor antiguo y existencia de los tres contactos.
- Los nueve destinos alejados, sus objetivos, cuatro guardias para Zen/Llaves y cinco para el Carnicero.
- Accesos a pie, salida de las tres cocheras y tramos de patrulla con consultas físicas contra las colisiones del mapa.
- Daño real de los guardias y bloqueo de sus tiros por los muros.
- Seis cinemáticas: pausa, restauración de la cámara y controles, y vistas previas sin efectos sobre el progreso o el dinero.
- Zen: paquetes bloqueados mientras quedan guardias, recogida con E, regreso y cierre.
- Carnicero: muerte del objetivo insuficiente mientras sobrevivan escoltas; desaparición del cadáver sin perder el avance; cierre después de eliminar a todos.
- Llaves: bloqueo del carro, llaves interiores recogibles, conducción del coche identificado y entrega solamente estando detenido.
- Serialización y lectura mediante ConfigFile; restauración de ubicación, bajas, llaves, auto, fases e historial.
- Pago único por vuelta, repetición con otro destino, limpieza tras abandono y compatibilidad con el progreso de los encargos antiguos.

Estas comprobaciones automatizan estados, daño e interacción; no equivalen a completar todos los trayectos conduciendo manualmente.

## Revisión visual

Se renderizaron con OpenGL Compatibility los exteriores de los tres tipos de recinto, el interior de la mansión, la escena de Llaves y el diario a 1280 × 720. La revisión confirmó textos visibles, acceso a la residencia, cochera, mesa con llaves y la corrección del material de Moisés en la cinemática.

Los decorados conservan el estilo geométrico del mapa. Carnicero y Zen mantienen sus actores provisionales. No se hizo una medición de rendimiento en Windows ni un balance exhaustivo de dificultad. Forward+ conserva los efectos gráficos del proyecto; la comprobación visual utilizó Compatibility.
