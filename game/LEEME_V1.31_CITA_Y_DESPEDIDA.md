# Deuda de Sangre · V1.31

## Instalar

El archivo completo contiene el proyecto de Godot, no un ejecutable de Windows.
Descomprime `DDS_V1.31.zip`, abre `DDS V1.31/project.godot` con Godot 4.7.2 y
deja terminar la importación antes de jugar.

Para actualizar tu proyecto, cierra el juego y Godot. Extrae el contenido de
`Parche_DDS_V1.31.zip` en la carpeta donde está `project.godot`, reemplazando
los archivos. El parche conserva los cambios acumulados desde V1.27. Guarda
una copia de tu proyecto anterior y continúa en el mismo espacio de partida.

No se cambian los archivos originales de modelos, texturas, música ni la
configuración del proyecto. Se mantienen los cinco espacios de guardado y
las correcciones de estabilidad de V1.30.

## Sin mentiras: salida con Mariana

1. Después de su llamada, habla con Mariana en su casa. La conversación de
   recogida termina y devuelve el control al jugador.
2. Sube al auto azul estacionado frente a la casa. Mariana viaja como pasajera.
   Conduce hasta el puesto de comida junto al parque; el mapa muestra la
   ubicación y la distancia. La ruta conecta con las calles existentes.
3. Estaciona despacio en el destino. La conversación sobre su padre y la
   confesión de Moisés empieza al llegar. Ir a pie o usar otro auto no salta
   el recorrido. La policía debe haber dejado de buscarte.
4. Al terminar, vuelves a controlar a Moisés junto al auto, que sigue donde
   lo estacionaste. Sube de nuevo y lleva a Mariana hasta su casa.
5. Al estacionar en casa aparece la despedida. Sólo entonces se completa la
   misión y queda disponible la continuación correspondiente a tu progreso.

La ida, la conversación pendiente, el regreso, la posición y salud del auto
se conservan al guardar y cargar. El diario permite cancelar la salida y
volver a empezarla desde su casa. Si se destruye el auto, la cita falla.
Una cita completada en una versión anterior continúa completada.

## Últimas palabras de los Necios

El Llaves y el Carnicero conservan sus insultos antes del enfrentamiento.
La advertencia de que **Tornillo buscará a Moisex** ocurre ahora después de
vencer a cada uno, en una breve escena individual mientras está moribundo.

El golpe fatal detiene sus ataques. El combate se pausa durante la escena y
el personaje muere al terminar sus últimas palabras, con su ragdoll habitual.
Si ambos reciben el golpe fatal a la vez, sus escenas se reproducen una tras
otra. Omitirlas también confirma las muertes una sola vez.

Tornillo tiene su propia conversación antes de morir. Sus ataques se detienen
y todavía no entra en ragdoll mientras habla. Después de la escena se confirma
su muerte. Si quedan hombres de su banda, aún debes enfrentarlos: se mantienen
los treinta objetivos, los tres grupos, las máquinas gratuitas y los chalecos.

Guardar durante una conversación pendiente no resucita al personaje ni
confirma una muerte antes de tiempo. Al cargar se puede retomar esa escena.
El ragdoll del padre de Mariana y el resto de la misión de la fiesta se conservan.

## Regreso y final de campaña

Después de vencer a Tornillo y sus treinta hombres, el mapa te lleva a casa
de Mariana. Debes regresar por tu cuenta, perder la búsqueda policial si la
hay, bajar del vehículo y hablar con ella. La conversación no se abre desde
el refugio ni traslada automáticamente al jugador.

Allí aparecen **Alejandro, Natalia, Armando y Luis**, con los modelos de la
familia que ya están en el proyecto. Los padres y hermanos confirman que se
irán con Moisés y Mariana. Zen sigue vivo y elige su propio camino.

La conversación continúa con un montaje de 46 segundos: una despedida
familiar al atardecer, la salida de los autos, planos en movimiento, fundidos
y una tarjeta final con el título y el agradecimiento. Utiliza el mismo
`music/menu_theme.ogg` que suena al abrir el juego y durante la introducción,
respetando el volumen configurado. Se puede omitir con Esc, Espacio, Enter,
Start o el botón en pantalla.

Al terminar, la historia queda completada en ese espacio. Si interrumpes el
montaje, volverás a tener disponible la despedida en casa; los combates ya
completados permanecen guardados. La hora, cámara, controles e interfaces se
restauran al salir de las escenas.

**Si ya terminaste V1.30:** al cargar tendrás el regreso a casa de Mariana
disponible para ver este cierre nuevo. No necesitas repetir el combate de
Tornillo ni sus treinta hombres. El cierre de V1.31 ya completado no se repite
al cargar.

## Verificación

Consulta `pruebas/resultado_validacion_v131.json` y los informes individuales.
Incluyen conducción real mediante entradas, ruta libre de obstáculos,
guardado durante la cita y las últimas palabras, dos golpes fatales
simultáneos, interrupción y omisión de los créditos, migración de V1.30,
aislamiento de partidas y las misiones anteriores.

Se revisaron doce capturas reales con OpenGL por software. La validación se
hizo con Godot 4.7.2 en Linux; no mide el rendimiento de la GPU ni sustituye
una sesión larga en Windows con un mando físico.
