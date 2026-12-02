# Reconstruir los modelos de la fiesta

Los tres GLB de characters/fiesta ya están preparados y no requieren Blender para jugar.
Este script conserva el proceso de adaptación para cambios futuros del equipo.

Se probó con Blender 4.3.2. Descarga Mariana_Modelos.obj y Mariana_texture.png de las
rutas indicadas en characters/fiesta/ORIGEN.txt y colócalos en una misma carpeta.
Usa el Diesel.glb original enviado por el usuario, no el GLB optimizado del juego.

Ejemplo desde la raíz del proyecto, sustituyendo las rutas de entrada:

```sh
blender --background --python tools/preparar_modelos_fiesta.py -- --fuentes /ruta/fuentes_mariana --diesel /ruta/Diesel.glb --revision /ruta/revision
```

El proceso rehace los GLB de Mariana, Ernesto y el doble de Moisés. Conserva los UV,
transfiere los pesos de Mariana, retargetea a Ernesto sin cambiar las longitudes de sus
huesos y hornea las animaciones puntuales. Escribe una escena Blender, un render y un
informe en la carpeta de revisión. Godot vuelve a importar los recursos al abrir el proyecto.

Los originales de los personajes del juego se conservan. Los créditos y las referencias
exactas de GitHub están en characters/fiesta/ORIGEN.txt.

## Cuchillo del archivo deerKnife.blend

El archivo aportado usa el formato de Blender 5.0. Su GLB ya está exportado y el
jugador no necesita Blender. Para rehacerlo con el archivo original:

```sh
blender --background --disable-autoexec /ruta/deerKnife.blend --python tools/preparar_cuchillo_fiesta.py -- --revision /ruta/revision_cuchillo
```

Este exportador se probó con Blender 5.0.0. Reutiliza las tres mallas del archivo,
aplica materiales que no dependen de PNG ausentes y genera un GLB autónomo.
