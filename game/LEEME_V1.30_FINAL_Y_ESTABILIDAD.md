# Deuda de Sangre · V1.30

## Instalar y continuar

El ZIP completo contiene el proyecto de Godot, no un ejecutable de Windows.
Descomprime `DDS_V1.30.zip` y abre `DDS V1.30/project.godot` con Godot 4.7.2.
Deja terminar la importación de recursos antes de jugar.

Si ya tienes V1.29.1, cierra el juego y Godot, descomprime
`Parche_DDS_V1.30.zip` dentro de la carpeta que contiene tu `project.godot` y
acepta reemplazar los archivos. El parche es acumulativo desde V1.27 e incluye
los cambios de las versiones V1.28 y V1.29. Usa el mismo espacio de guardado.
Conserva una copia de tu proyecto antes de aplicar el parche.

Los cinco espacios y el progreso anterior se conservan. Las partidas donde
ya terminó el encargo conjunto y Mariana convenció a Moisés de dejar a los
Necios reciben el siguiente destino al cargar: hablar con Zen en la plaza.
Si falta esa conversación con Mariana, primero ve a su casa y complétala.

## El cierre de la historia

1. **Cada quien su camino.** Zen explica que decidió irse de la banda después
   del encargo del carro con droga. No es un objetivo enemigo y queda vivo.
2. **La ruptura.** El mapa lleva al refugio del norte. Hay una conversación
   breve con El Llaves y el Carnicero: recriminan la traición y advierten que
   el jefe irá por Moisés. Después empieza el combate contra ambos.
3. **La última deuda.** En La Herradura, al sur, Tornillo espera con treinta
   hombres. Usa el modelo animado existente del mismo personaje del GitHub
   del equipo y sostiene la AK-47 real del juego. Dispara tres tiros separados
   por 0.65 segundos y descansa cuatro segundos. Tiene mejor puntería que los
   guardias comunes; las coberturas siguen bloqueando los disparos.
4. **Empezar de cero.** Un cierre breve reúne a Moisés, Mariana y Zen. Queda
   guardado como historia completada y se puede seguir recorriendo el mundo.

Los treinta hombres llegan en tres grupos de diez, con una pausa de cuatro
segundos entre grupos. Hay como máximo once enemigos vivos de esta misión
a la vez, contando a Tornillo. Vencer al jefe antes no evita los treinta
objetivos. Las bajas, la salud restante, el grupo y los suministros recogidos
se conservan al guardar y cargar. Reintentar no obliga a repetir las escenas
ya vistas. El final es único por partida.

En el recinto final hay cuatro máquinas de vida gratuitas, cuatro chalecos,
cuatro cajas de munición y coberturas. Los chalecos y la munición usan la
recarga habitual del juego. Las máquinas normales de la ciudad conservan su
precio. Las indicaciones y las distancias se pueden ocultar con **I** como
las de las demás misiones. El diario permite volver a marcar el destino.

## Estabilidad

- Se limitan las cachés de modelos, texturas redimensionadas y pieles de
  ragdoll. Antes podían acumular entradas de actores ya retirados al repetir
  misiones y recorrer la ciudad.
- Las explosiones encadenadas se procesan por tandas de hasta cuatro por
  cuadro, sin llamadas recursivas entre vehículos, barriles y enemigos. Los
  daños pendientes se conservan y se descartan al cambiar de partida.
- Hay límites para sonidos simultáneos, trazadoras y escombros temporales.
- Se validan referencias a vehículos, proyectiles y cuerpos antes de usarlas,
  incluyendo la transición de una misión al mundo libre.
- No se cambian los archivos originales de modelos, texturas, audio ni la
  configuración del proyecto. Se conserva el ragdoll del padre de Mariana.

Godot deja un diagnóstico local cada treinta segundos de juego activo:
`user://diagnostico_estabilidad.json`. Al abrir después de un cierre anormal,
conserva la última muestra en `user://diagnostico_cierre_anterior.json`.
Estos archivos no contienen credenciales ni datos de otros programas.

## Comprobación de esta versión

Las pruebas automatizadas incluyen el final completo, guardado entre grupos,
cambio de espacio, reintentos y regresiones de las historias anteriores.
También se repitieron 24 ciclos de la carrera y ocho recreaciones del encargo
conjunto con 128 enemigos, además de una cadena de 36 barriles.

En esa repetición acelerada la memoria estática de Godot pasó de unos 248.2
a 248.3 MiB después de la carga inicial. No equivale al uso total de RAM ni
de memoria de video. Se revisaron ocho capturas reales con el renderizador
OpenGL por software, las cámaras, la pose del arma y los suministros.

Los resultados están en `pruebas/resultado_validacion_v130.json` y los
informes individuales. Estas pruebas no sustituyen una sesión de varias
horas en Windows ni permiten garantizar que cualquier cierre del controlador
gráfico haya desaparecido. No se reprodujo un cierre durante las pruebas.
