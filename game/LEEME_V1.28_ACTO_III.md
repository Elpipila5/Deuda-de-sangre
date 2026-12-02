# Deuda de Sangre · V1.28

Actualización sobre DDS V1.27. Conserva sus armas, tanque, vehículos, audio,
misiones normales e intermedias, requisitos de la fiesta y cinco partidas.

## Tres encargos posteriores a La fiesta

Termina La fiesta y habla con cada contacto en el parque. Elige el encargo del
Acto III en su lista. También puedes marcar al contacto desde el diario [J].
Son encargos únicos de esta continuación; no alteran los seis contadores
de cinco normales y cinco intermedias necesarios para entrar a la fiesta.

| Contacto | Encargo | Objetivo | Pago |
|---|---|---|---|
| Zen | Paquete equivocado | Hablar con el vecino que confundió la droga con un pedido propio, recuperar la caja y devolverla. | $3,000 |
| El Llaves | La primera bandera | Ganar a tres corredores físicos pasando por ocho controles en orden. | $5,000 |
| El Carnicero | La cuadrilla del este | Despejar el refugio de los veinte integrantes de una banda rival y volver a entregar. | $8,000 |

La carrera ofrece un auto amarillo y una cuenta regresiva. Cambiar de carro,
destruirlo o llegar después de un rival provoca una derrota; se puede reintentar.
No se usan armas durante la carrera. Una partida guardada a mitad de la prueba
reanuda desde la parrilla para que los cuatro corredores tengan la misma salida.

Los rivales de El Carnicero no desaparecen por la distancia. El guardado conserva
las bajas, posiciones y salud de los integrantes restantes.

## Misión extra: Mudanza

Se empieza con [E] en la casa familiar del suroeste, cerca del lugar donde despiertas
después de la fiesta. El mapa y el diario permiten marcarla.

La discusión con Alejandro y Natalia y la despedida de Armando siguen el Acto III.
Luis también está presente. Los cuatro utilizan los diseños y texturas originales
del repositorio facilitado, adaptados con un esqueleto de reposo estable.

1. Habla con tus padres y recoge tu ropa.
2. Despídete de tus hermanos.
3. Recoge tres cajas en casa y lleva cada una a la parte trasera del camión.
4. Conduce el mismo modelo de camión usado en el encargo de Zen.
5. Estaciónalo despacio en el acceso oeste de la mansión con aliados, cerca del salón.
6. Descarga las tres cajas y entra a la casa para terminar la mudanza.

El vehículo reutiliza `cargo_truck.gd`; no se duplicó su conducción ni se cambió
el camión de la misión anterior. La mansión se establece como nuevo hogar y
punto de reaparición. El progreso de carga y el estado del vehículo se guardan.

## Mariana y el tiempo

Mariana vuelve a buscarte después de 72 horas del juego desde que completas
La fiesta. Son días del juego: un día dura 12 minutos de juego activo.
Puedes descansar ocho horas con [E] junto a la cama de la casa familiar o,
después de la mudanza, en tu nueva casa.

La llamada espera si estás en una misión, en una cinemática, conduciendo o
con búsqueda policial. No se pierde por guardar o cambiar de partida y se recibe
una sola vez. Tras la conversación queda marcado un puesto de tacos y hamburguesas
junto al parque, donde puedes encontrarte con ella. La invitación y el tono del
encuentro se basan en el Acto III, sin revelar todavía a Mariana lo ocurrido.

Después de completar los tres encargos, los Necios también te esperan en la base
para la escena donde Moisés recibe el apodo de Moisex.

## Cinemáticas y guardado

Se eliminó el desplazamiento vertical artificial al hablar y se fijó el movimiento
de raíz en reposo y caminata de los actores de historia. Cada instancia usa sus
propias animaciones: las acciones puntuales no se vuelven bucles por cargar otro
actor. Se conserva la animación del cuchillo y el ragdoll de la fiesta.

El diario [J], mapa [M], distancia y botón para ocultar las indicaciones [I] también
funcionan con esta continuación. En mando se usan los controles ya configurados.
Cada uno de los cinco espacios conserva por separado los encargos, la mudanza,
el apodo, el tiempo transcurrido, la llamada y el encuentro.

Las partidas anteriores con La fiesta completada reciben los nuevos encargos;
su reloj de la continuación empieza al cargarlas por primera vez en esta versión.

## Validación incluida

Pruebas automáticas en Godot 4.7.2: flujo del Acto III, aislamiento entre partidas,
recorrido físico de los corredores, estabilidad de ocho modelos, fiesta completa,
agarre del cuchillo, ragdoll y progresión anterior. Los resultados están en `pruebas/`.
El proyecto conserva su configuración de Godot 4.6. Los diálogos nuevos no incluyen
voces grabadas. Al abrirlo por primera vez, Godot importa los nuevos modelos GLB.

Fuentes de personajes: https://github.com/Elpipila5/Deuda-de-sangre/tree/main/game/assets/characters
La procedencia y huellas de los modelos familiares constan en `characters/familia/ORIGEN.json`.
