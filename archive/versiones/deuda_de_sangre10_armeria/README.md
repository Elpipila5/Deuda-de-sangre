# Deuda de Sangre (Godot 4.2+)

1. Abre Godot 4 (4.2 o superior) -> Importar -> selecciona `project.godot`.
   La primera vez Godot importa los modelos de armas (carpeta `guns/`); espera a que termine.
2. Play (F5). Opening cinematográfico -> menú principal -> JUGAR.
   Renderer recomendado: Forward+ (SSAO, SSIL y niebla volumétrica solo funcionan ahí).

## Controles
Teclado y ratón | Mando de Xbox (esquema de GTA V). Los botones en pantalla cambian solos según lo que uses.

| Acción | Teclado/ratón | Mando Xbox |
|---|---|---|
| Mover / cámara | WASD / ratón | LS / RS |
| Correr | Shift | A (mantener) |
| Saltar (y abrir paracaídas) | Espacio | L3 (abrir paracaídas: A) |
| Disparar / apuntar | Clic izq / der | RT / LT |
| Recargar | R | X |
| Rueda de armas | Tab (mantener) o 1-8 / rueda | LB (mantener) o D-pad izq/der |
| Subir/bajar de vehículo, guardar, Armería | F | Y |
| Asaltar peatón | E | RB |
| **Mapa** | M | **B dos veces** (cerrar: B) |
| Ayuda / Pausa | H / Esc | VIEW / MENU |
| Coche: acelerar / frenar / girar | W / S / A D | RT / LT / LS |
| Coche: freno de mano | Espacio | A |
| Helicóptero: subir / bajar | Espacio / Shift | A / LB |
| Helicóptero: ametralladora / cohete | Clic izq / der | RT / LT |
Diálogos: Espacio/clic (A) continuar, 1-3 (X/Y/B) elegir, Esc (MENU) saltar.
Ajustes de mando (sensibilidad, invertir Y, vibración) y tabla completa: Opciones > Controles.

## Armería
Empiezas solo con la Pistola. En el parque (marcador naranja "$" en el mapa) hay una Armería: párate en el
círculo naranja y pulsa F / Y. Compra armas con el dinero de misiones, asaltos y botín, y recarga munición.
Precios en weapon_shop.gd (CATALOG). Las armas compradas se guardan en el checkpoint.

## Tanques (5 estrellas)
Al llegar a 5 estrellas el ejército envía hasta 2 tanques que te persiguen por las calles y disparan obuses
(salen en rojo en el minimapa y el mapa). Las balas casi no los dañan: usa el lanzacohetes (bloquea el objetivo
apuntando). Destruir uno da $750. Se retiran si bajas de 5 estrellas. Ajustes en tank.gd.

## Marcas de disparo
Cada impacto (suelo, paredes, coches, cajas...) deja un agujero (Decal). Máx. 160 a la vez (MAX_DECALS en main.gd).

## Clima (Opciones > Juego > Clima)
Soleado, Atardecer (se encienden faros y luces), Nublado (niebla y vista borrosa),
Lluvioso (charcos, personaje más lento, coches resbalan, relámpagos), Nevado (solo visual)
y Dinámico (cambia solo).

## Créditos
Armas: "Weapon Pack (Guns)" de @unkindfox (carpeta guns/obj_mtl).

## Novedades
- Taller en la ciudad (bloque al este del parque) y en la base: entra con un coche para repararlo y repintarlo (-$100; con estrellas, -$300 extra para despistar a la policía).
- Base al oeste de la ciudad; mansión al este (con helipuerto en el techo); 3 casas en las afueras.
- Puntos verdes de guardado (checkpoint) en la base, mansión y casas. Menú: CONTINUAR.
- Zonas de cobertura (barreras, sacos de arena, contenedores) por la ciudad.
- Pandilleros rivales (rojos) en 3 territorios: te atacan si te ven. Aliados (azul/verde) en la base y la mansión no te atacan.
- Lanzacohetes guiado: apunta (clic der) a un vehículo hasta ver "OBJETIVO BLOQUEADO".
- Helicópteros con techo de vuelo y aterrizaje en tejados; F en el aire = salto con paracaídas (Espacio lo abre).
- Colonia residencial "Los Pinos" lejos de la ciudad (noreste): 10 casas, calle con farolas, cochera, vecinos y un punto de guardado. Se llega por la carretera desde la esquina noreste de la ciudad.


---------------------------------------------------------------------
NOVEDADES (misiones, cinemáticas, texturas y rendimiento)
---------------------------------------------------------------------
MISIONES (mission_manager.gd) - 8 misiones encadenadas, entra a los pilares amarillos:
 1 El Primer Favor (Don Tornillo)  2 Trabajo Sucio (Mariana)  3 Un Coche Prestado (Tornillo)
 4 Cobro de Deuda (3 deudores)     5 La Emboscada (3 oleadas + La Riven)
 6 Vuelo Nocturno (helicóptero)    7 Carrera contra La Sombra (6 puntos, contrarreloj)
 8 Deuda de Sangre (final, 2 finales según tus decisiones)
 Las misiones se desbloquean en cadena. El progreso y las decisiones se guardan en el checkpoint.

CINEMÁTICAS INTERACTIVAS (cutscene.gd, story_actor.gd, story_data.gd)
 El mundo se congela, barras de cine, planos de cámara y diálogo con decisiones.
 Los textos, personajes y decisiones se editan en story_data.gd (sin tocar el código).
 Los nombres/historia son una propuesta: cámbialos a tu gusto.

CÁMARA: solo primera persona a pie; tercera persona automática al subir a un vehículo.

GRÁFICOS Y RENDIMIENTO (Opciones > Gráficos)
 Calidad de texturas Baja/Media/Alta/Ultra: cambia el detalle de los materiales
 (Ultra añade ladrillo, relieve procedural, hierba con matas, hojas), la resolución de las
 texturas de los personajes (512 / 1024 / 2048 / original), el filtrado anisotrópico y los mipmaps.
 Distancia de dibujado y de objetos pequeños, escala de render con FSR.
 NPC sin cuerpo procedural duplicado, animación y modelo apagados cuando están lejos,
 farolas sin ordenar cada frame, animación del jugador apagada en 1ª persona.
