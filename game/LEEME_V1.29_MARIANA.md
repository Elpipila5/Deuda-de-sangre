# DDS V1.29 · Mariana y un nuevo comienzo

Continuación de la historia de V1.28.4, basada en la propuesta del autor.

## Las tres misiones

1. **Sin mentiras.** Después de la llamada de Mariana, ve a buscarla a su casa,
   al este de la ciudad. Salen al puesto junto al parque, hablan de su padre y
   Moisés confiesa lo ocurrido. Mariana acepta la verdad y expresa que su padre
   se buscó ese final por sus actividades ilícitas. La secuencia termina al
   regresar a su casa. Es una misión de cinemáticas, sin combate ni escolta.
2. **La última carga.** Después de la confesión, termina los tres encargos únicos
   posteriores a la fiesta, la mudanza y la conversación del apodo en la base.
   El Llaves, Zen y el Carnicero te dan juntos un encargo: eliminar a **15 rivales
   y un cabecilla**, recuperar la camioneta azul con la carga dentro y llevarla a
   la base de los Necios. Hay que estacionarla despacio por el acceso este,
   bajar y hablar para entregarla. Pago único: **$6,000**. Si se destruye, puedes
   reintentar el encargo en la base. Se conserva el progreso al guardar y cargar
   a mitad del combate o del traslado.
3. **Un nuevo comienzo.** Tras entregar la camioneta, vuelve a buscar a Mariana
   a su casa. En otra misión de cinemáticas, ella convence a Moisés de dejar a
   los Necios y marcharse juntos a empezar de cero. La secuencia muestra esa
   decisión. Sus encargos quedan cerrados en ese espacio de partida; puedes
   seguir explorando, usar las tiendas, descansar en tu casa y guardar.

El diario y el mapa muestran el siguiente destino, su distancia y los requisitos
que faltan. **I**, o la opción de pausa con mando, permite ocultar las indicaciones.
Los interlocutores mantienen una pose fija y la cámara cambia según quien habla.
El puesto de la cita ocupa el claro del antiguo local, separado del helipuerto.
La casa de Mariana tiene un camino desde la avenida del este y suelo nivelado.

## Guardados anteriores

Los cinco espacios siguen separados. Una partida de V1.28.4 que ya vio el
encuentro anterior con Mariana recibe la nueva confesión disponible en su casa.
Se conservan la fiesta, la mudanza, los contadores por contacto, el dinero y el
equipo. Las misiones nuevas son únicas y su pago no se duplica al cargar.

El nombre interno del proyecto se conserva para que Godot encuentre las partidas
existentes. También se conservan los modelos, texturas, audio y la configuración
del proyecto originales.

## Instalar

- **Proyecto completo:** extrae `DDS_V1.29.zip` y abre su `project.godot` con Godot.
- **Parche acumulativo:** detén el juego y extrae `Parche_DDS_V1.29.zip` en la
  carpeta donde está `project.godot`, reemplazando archivos y conservando las
  subcarpetas. Incluye los cambios acumulados desde V1.28 hasta V1.29.

Carga tu espacio habitual. La nueva continuación se activa después de la fiesta
y de la llamada que llega tras tres días de tiempo del juego. Puedes descansar
en tu casa para adelantar ocho horas cada vez.

## Verificación

El informe `pruebas/resultado_validacion_v129.json` reúne las comprobaciones de
esta entrega. `pruebas/verificar_redencion.gd` recorre las tres misiones, sus
requisitos, la interrupción de cinemáticas, las bajas y salud al cargar, el
vehículo correcto, los accesos, el pago único y los espacios independientes.
También se revisaron nueve capturas OpenGL de la casa, la cita, los tres
contactos, la camioneta y la última conversación, a 1280 × 720.

Para ejecutar las pruebas en Linux, usa un directorio temporal propio como
`STORY_TEST_ROOT` y `XDG_DATA_HOME`. No uses tus partidas reales para las pruebas.
