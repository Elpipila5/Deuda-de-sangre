# Indicaciones, progreso y partidas

Abre el `project.godot` de esta carpeta después de extraer el ZIP completo.

## Ocultar indicaciones

**I** alterna el panel de tareas y la flecha de destino. Con mando, abre **Pausa**
y selecciona **Ocultar indicaciones** o **Mostrar indicaciones**. La elección se
conserva en los ajustes. El minimapa, su distancia y los avisos de interacción
siguen disponibles; el mapa con **M / cruceta arriba** y el diario con **J / R3**
muestran el objetivo completo aunque el panel esté oculto.

## Requisitos por personaje

| Encargo | Requisito |
|---|---|
| Normal de Zen, El Llaves o El Carnicero | Disponible desde el inicio. |
| Intermedia de un personaje | Completar 5 veces la normal de ese mismo personaje. |
| La fiesta | Completar 5 normales y 5 intermedias de cada uno de los tres personajes. |

Los contadores de la fiesta son seis, con un mínimo de 5 en cada uno: 15 normales
más 15 intermedias. Treinta misiones de un solo personaje no sustituyen las que
faltan. Un exceso de normales tampoco sustituye sus intermedias. El diario y
la oferta de El Carnicero muestran cuánto falta de cada tipo.

Las normales y las intermedias siguen siendo repetibles después del desbloqueo.
La fiesta se completa **una sola vez por partida**, con un solo pago. Fallar o
abandonar no suma repeticiones. La entrega y el cobro de un encargo guardan el
progreso en el espacio que estás jugando.

## Cinco partidas independientes

- **Nueva partida:** elige uno de los cinco espacios vacíos. Los ocupados se
  muestran deshabilitados; empezar otra partida no los sobrescribe.
- **Cargar partida:** elige el espacio que quieres recuperar.
- **Continuar:** carga el último espacio jugado que tenga un guardado válido.
- Los puntos verdes y las misiones guardan siempre en el espacio actual,
  identificado en la pausa. El dinero, inventario, contadores y estado de la
  historia pertenecen a esa partida.
- El guardado único anterior se copia al espacio 1; el archivo de origen se
  conserva. No necesitas empezar de nuevo para mantener tus armas y contadores.
- Cada escritura mantiene una copia anterior para recuperar una interrupción.

La fiesta incompleta se descarta al salir del juego, igual que en la entrega
anterior. Sus puntos de reintento sólo duran la sesión actual. La misión
completada permanece guardada en el espacio correspondiente.

## Puñalada y caída

Se corrigió el agarre de la mano derecha durante la toma de ataque: la muñeca
se alinea, el puño rodea el mango y el cuchillo acompaña la palma en todo el
movimiento. La mano completa original vuelve al terminar esa toma.

Al morir Ernesto, la animación da paso a un ragdoll con 17 cuerpos articulados,
colisiones con el suelo y el mobiliario, y límites de velocidad. La física del
cuerpo también se detiene al pausar y se limpia al abandonar o terminar la misión.

## Verificación

Los resultados de esta entrega están en
`pruebas/resultado_progresion_guardados_y_cinematica.json`.
Se probaron los cierres de encargos, todos los umbrales, los guardados separados,
la migración, la recuperación, los botones reales del menú, el recorrido de
la fiesta, el agarre y la caída en Godot 4.7.2. Se inspeccionaron las interfaces
y las mallas de la cinemática con renderizado en Linux. No se probó un mando
físico en Windows.
