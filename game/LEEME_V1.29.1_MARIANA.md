# DDS V1.29.1 · Mariana vuelve a aparecer en su casa

Se corrige el problema que impedía encontrar a Mariana y continuar hasta el
encargo conjunto de Zen, El Llaves y el Carnicero.

- Después de la fiesta, Mariana permanece visible en su casa: antes de la
  llamada, entre las misiones, durante el encargo y mientras preparan su salida.
- La casa y las cinemáticas usan **el mismo modelo de Mariana de la fiesta**.
- El diario permite marcar su casa y el mapa completo muestra su nombre.
- Si aún no corresponde la siguiente misión, hablar con ella explica la espera
  o los asuntos pendientes. Se conservan los tres días previos a la llamada.
- Una partida antigua que ya vio el encuentro o la confesión recupera esa parte
  del progreso aunque le falte el indicador de la llamada. No se repite la fiesta
  ni se borra el avance para arreglarlo.
- Cargar otra partida oculta el personaje de la anterior, incluso durante la
  introducción. Al volver al espacio original se restaura sin duplicarlo.

## Cómo continuar

1. Con el juego cerrado, extrae `Parche_DDS_V1.29.1.zip` en la carpeta donde está
   `project.godot`. Reemplaza los archivos y conserva las subcarpetas.
2. Carga **tu mismo espacio de partida**. No hace falta empezar de nuevo.
3. Abre el diario con **J** y selecciona **Marcar casa de Mariana**. Su casa queda
   al este de la ciudad; el mapa muestra la ubicación y la distancia.
4. Acércate a pie y pulsa **E / RB** para hablar. Después de la salida y la
   confesión, y de resolver los pendientes anteriores, se habilita la reunión
   de los tres contactos en la base.

También se entrega `DDS_V1.29.1.zip` con el proyecto completo. El parche conserva
los cambios acumulados desde V1.28. Los cinco espacios siguen separados y se
mantienen los archivos originales de modelos, texturas, audio y `project.godot`.

## Verificación

`pruebas/verificar_presencia_mariana.gd` reproduce la ausencia y recorre la
espera, la llamada real, una partida cargada, la cita, el comienzo del encargo
conjunto, la decisión final y el cambio de espacio de guardado.

Los resultados de esta entrega están en
`pruebas/resultado_validacion_v1291.json`. También se comprueban la cadena de
redención completa, los guardados, los requisitos por personaje y la inmovilidad
y el ragdoll de la fiesta.
