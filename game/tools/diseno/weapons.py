from kit import *
import math

def launcher():
    """Lanzacohetes de hombro. Espacio de arma: cañón hacia +X, Y arriba, Z a la derecha del jugador."""
    ty, tx = .05, .12
    it = [cyl('olive', (tx, ty, 0), .072, .072, .78, 'x', 16)]
    it += [cyl('olive', (.53, ty, 0), .072, .098, .12, 'x', 16), cyl('dark', (.592, ty, 0), .08, .08, .02, 'x', 14),
           cyl('metal', (.485, ty, 0), .078, .078, .02, 'x', 16)]                                       # boca con anillo
    it += [cyl('metal', (-.345, ty, 0), .115, .074, .15, 'x', 16), cyl('dark', (-.422, ty, 0), .1, .1, .02, 'x', 14)]   # tobera trasera
    for x in (-.2, .0, .3):
        it.append(cyl('metal', (x, ty, 0), .0765, .0765, .018, 'x', 16))                               # aros de refuerzo
    it += [cyl('dark', (.12, ty, 0), .0785, .0785, .3, 'x', 16)]                                        # protector térmico
    for x in (.40, .445):
        it.append(cyl('yellow', (x, ty, 0), .0735, .0735, .028, 'x', 16))                               # bandas de advertencia
    # empuñadura, gatillo y carcasa
    it += [box('metal', (-.09, -.012, 0), (.13, .055, .07)), box('dark', (-.105, -.085, 0), (.045, .13, .042), (0, 0, -14)),
           box('metal', (-.07, -.045, 0), (.05, .018, .045)), box('red', (-.055, -.052, 0), (.012, .035, .012)),
           beam('metal', (-.06, -.04, .0), (-.02, -.045, .0), .012, .012)]
    it += [box('dark', (.20, -.072, 0), (.042, .105, .042), (0, 0, 6)), box('metal', (.20, -.012, 0), (.07, .02, .05))]   # asa delantera
    # mira óptica y miras de hierro
    it += [box('metal', (.05, .128, 0), (.11, .03, .045)), box('metal', (.05, .172, 0), (.22, .05, .05)),
           cyl('dark', (.175, .172, 0), .033, .033, .035, 'x', 12), cyl('lens', (.1935, .172, 0), .027, .027, .004, 'x', 12),
           cyl('dark', (-.065, .172, 0), .03, .03, .03, 'x', 12), cyl('lens', (-.0815, .172, 0), .02, .02, .004, 'x', 12),
           box('metal', (.0, .205, 0), (.025, .018, .02)),
           box('metal', (.40, .13, 0), (.014, .04, .014)), box('metal', (-.18, .125, 0), (.02, .035, .035))]
    # seguro, argolla de correa y detalles
    it += [box('red', (-.15, .09, .05), (.03, .02, .03)), cyl('metal', (.27, -.03, .02), .018, .018, .012, 'z', 8),
           cyl('metal', (-.21, -.025, -.02), .018, .018, .012, 'z', 8), box('dark', (-.14, .05, -.08), (.07, .05, .02)),
           box('metal', (-.14, .05, -.075), (.04, .03, .012))]
    return it

def rocket(flame=True):
    """Cohete en vuelo, nariz hacia -Z (como el nodo look_at del juego)."""
    it = [cyl('olive', (0, 0, 0), .075, .075, .62, 'z', 12), cyl('red', (0, 0, -.43), .0, .075, .24, 'z', 12),
          cyl('yellow', (0, 0, -.19), .0765, .0765, .04, 'z', 12), cyl('white', (0, 0, -.26), .0765, .0765, .02, 'z', 12),
          cyl('metal', (0, 0, .35), .072, .06, .12, 'z', 12), cyl('dark', (0, 0, .43), .055, .075, .06, 'z', 12)]
    for ang in (0, 90, 180, 270):
        a = math.radians(ang)
        it.append(box('olive', (math.cos(a) * .12, math.sin(a) * .12, .34), (.16 if ang % 180 == 0 else .012, .012 if ang % 180 == 0 else .16, .2)))
    if flame:
        it += [cyl('flame', (0, 0, .62), .06, .0, .38, 'z', 10), cyl('white', (0, 0, .50), .04, .02, .12, 'z', 8)]
    return it

def hand(side):
    """Guante táctico cerrado sobre la empuñadura, centrado en el punto de agarre. side=+1 derecha, -1 izquierda."""
    s = side; it = []
    it += [box('glove', (-.003, 0, s * .040), (.074, .104, .022)), box('pad', (-.003, .0, s * .053), (.06, .08, .006)),     # dorso de la mano + refuerzo
           box('glove', (-.044, -.008, s * .015), (.028, .092, .07)),                                                        # talón de la palma
           box('pad', (.036, .046, s * .036), (.02, .012, .03))]                                                             # nudillo
    for i in range(4):
        y = .037 - i * .0245
        it += [box('glove', (.038, y, s * .004), (.03, .022, .10)), box('glove', (.0, y, -s * .042), (.05, .02, .028)),      # falange y yema
               box('pad', (.052, y, s * .03), (.004, .016, .03))]
    it += [beam('glove', (-.025, .046, s * .052), (.052, .052, s * .038), .026, .028), box('glove', (.058, .052, s * .036), (.02, .022, .028))]  # pulgar
    return it

def forearm(left=False):
    """Antebrazo con manga: eje +Y hacia el codo, muñeca en el origen."""
    it = [cyl('skin', (0, .01, 0), .028, .03, .07, 'y', 12), cyl('glove', (0, -.012, 0), .034, .034, .05, 'y', 12),
          cyl('glove', (0, .022, 0), .037, .037, .014, 'y', 12), cyl('sleeve2', (0, .056, 0), .043, .043, .03, 'y', 12),
          cyl('sleeve', (0, .27, 0), .042, .055, .44, 'y', 12)]
    for y in (.1, .18, .27, .36):
        r = .0455 + (y - .056) * .02
        it.append(cyl('sleeve2', (0, y, 0), r, r, .012, 'y', 12))
    if left:
        it += [cyl('metal_light', (0, .05, 0), .036, .036, .018, 'y', 14), cyl('dark', (0, .05, 0), .037, .037, .01, 'y', 14)]
    return it
