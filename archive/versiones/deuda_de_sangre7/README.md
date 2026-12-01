# Deuda de Sangre — encargos repetibles

Abre `project.godot` con Godot 4, espera a que importe los modelos y ejecuta con F5. Esta entrega se comprobó con Godot **4.6.3**. Conserva el mapa, los vehículos, armas, modelos, clima y ajustes de la versión 7. Forward+ sigue siendo el renderizador recomendado.

## Qué se integró

Se recuperaron de la versión anterior las cinemáticas, los 11 diálogos iniciales del autor, el diario, las interacciones con E, los modelos de Moisés y El Llaves y la corrección del tinte amarillo de Moisés. Los cierres y los modelos provisionales de Zen y el Carnicero se conservan. Los campos `voz` están preparados; no se agregaron grabaciones.

La campaña anterior de ocho misiones de prueba se retiró del juego. Ahora los únicos encargos de historia disponibles son los tres siguientes; no hace falta completar una misión introductoria para acceder a ellos.

| Contacto | Encargo | Qué hay que hacer | Pago por vuelta |
|---|---|---|---|
| Zen, camino central del parque | Paquetes perdidos | Ir al depósito de las afueras, eliminar a cuatro guardias, recuperar los paquetes con E y regresar con Zen. | $650 |
| El Llaves, frente al taller al este del parque | Cambio de dueño | Entrar a la residencia, recoger las llaves de la mesa con E, robar el carro viejo de la cochera con F, llevarlo al círculo del taller, detenerse, bajar y hablar con Llaves. Hay cuatro guardias. | $900 |
| El Carnicero, acceso sur del parque | Una deuda pendiente | Localizar el escondite, eliminar al Cobrador y a sus cinco escoltas, y regresar con el Carnicero. | $800 |

## Repetir y orientarse

- Pulsa **M** para abrir el diario y marcar un contacto. Habla con él usando **E**.
- Sólo hay un encargo activo. Para cambiar, termina el actual o abandónalo desde M.
- Después de cobrar, vuelve a hablar con el contacto: puedes repetirlo sin límite.
- Cada encargo elige entre **tres ubicaciones**, evitando la utilizada en la vuelta anterior. Hay **nueve recintos** con caminos de acceso; los objetivos están a más de 350 metros de sus contactos, aproximadamente entre 400 y 650 metros en línea recta.
- El nombre del destino, la distancia y el objetivo aparecen en pantalla. El minimapa marca la dirección. En cada repetición se regeneran los objetivos y guardias del nuevo encargo.
- Las opciones «Ver inicio» y «Ver cierre» del diario son ensayos: no aceptan misiones ni pagan dinero.

## Guardar y continuar

Guarda con **F** en los puntos verdes existentes. Se conservan el encargo activo, su ubicación, los enemigos derrotados, la salud de los supervivientes, el estado del objetivo, las llaves, la posición y salud del coche y el número de encargos completados. El cierre paga una sola vez por vuelta.

Al continuar una partida de la integración anterior se conservan sus encargos completados; un encargo antiguo que estuviera en curso vuelve a estar disponible para iniciarlo con los destinos nuevos. Las misiones de la campaña retirada no reaparecen.

## Controles

WASD: moverse · Shift: correr · Espacio: saltar · Clic izquierdo: disparar · Clic derecho: apuntar · R: recargar · 1–8 o rueda: cambiar de arma.

**E:** hablar, recoger llaves o paquetes; asaltar a un peatón si no hay interacción de misión cercana. **F:** subir/bajar de vehículo o guardar en un punto verde. **M:** diario. **H:** ayuda. **Esc:** pausa. En las cinemáticas: E/Espacio/Enter para avanzar, Esc para omitir.

Cámara: primera persona a pie, tercera persona en vehículos. En coche: W/S acelerar/frenar, A/D girar, Espacio freno de mano. Se conservan los controles de helicóptero y paracaídas.

## Archivos para editar

| Archivo | Contenido |
|---|---|
| `misiones/encargos.gd` | Diálogos, contactos, títulos y pagos. |
| `misiones/locaciones.gd` | Las nueve ubicaciones, edificios, caminos y posiciones de patrulla. |
| `misiones/sistema_misiones.gd` | Objetivos, interacción, repetición, guardado, cierre y limpieza de enemigos. |
| `misiones/guardia.gd` | Patrullas, vigilancia y disparos con línea de visión. |
| `cinematicas/` | Actores, decorados, cámara, subtítulos y reproducción de voces. |
| `characters/character_visual.gd` | Materiales y alineación de los personajes del mundo. |
| `pruebas/prueba_cinematicas.tscn` | Visor independiente de las seis escenas; abrir y ejecutar con F6. |
| `pruebas/verificar_encargos.gd` | Prueba de integración reproducible. |

Los guardias patrullan y combaten cerca de sus puestos. Las paredes bloquean sus disparos. La IA usa el controlador existente con patrullas locales; no utiliza una navegación compleja por toda la ciudad.

## Comprobación realizada

Consulta `VALIDACION_ENCARGOS.md`. Se verificaron 110 condiciones de integración y se renderizaron los recintos, el interior, el diario y las cinemáticas. El equilibrio del combate y el rendimiento en tu equipo pueden requerir ajustes al probarlo jugando.

Créditos originales: armas «Weapon Pack (Guns)» de @unkindfox (`guns/obj_mtl`).
