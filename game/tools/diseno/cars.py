from kit import *
import math


WZ = (-1.4, 1.4)
def arch_y(z, wr):
    """Borde inferior de la carrocería en z: arco circular sobre cada rueda."""
    best = .28
    r = wr + .10
    for wz in WZ:
        dz = abs(z - wz)
        if dz < r:
            best = max(best, min(.30 + math.sqrt(r * r - dz * dz), .80))
    return best

def interp(st, z):
    for i in range(len(st) - 1):
        a, b = st[i], st[i + 1]
        if a[0] <= z <= b[0]:
            t = 0 if b[0] == a[0] else (z - a[0]) / (b[0] - a[0])
            return [a[k] + (b[k] - a[k]) * t for k in range(1, 5)]
    return list(st[-1][1:]) if z > st[-1][0] else list(st[0][1:])

def with_arches(st, wr):
    zs = set(round(s[0], 4) for s in st)
    r = wr + .10
    for wz in WZ:
        for k in range(-8, 9):
            zs.add(round(wz + k * r / 8.0, 4))
    out = []
    for z in sorted(zs):
        yb, yt, wb, wt = interp(st, z)
        yb = max(yb, arch_y(z, wr))
        out.append((z, min(yb, yt - .05), yt, wb, wt))
    return out

def wheel(scale=1.0):
    """Rueda centrada en el origen, eje X. Simétrica (rayos por ambos lados) para usarla en ambos costados."""
    s = scale; it = []
    it += [cyl('tire', (0, 0, 0), .38 * s, .38 * s, .24, 'x', 18)]
    it += [cyl('tire2', (0, 0, 0), .335 * s, .335 * s, .275, 'x', 18)]          # hombro
    it += [cyl('rim', (0, 0, 0), .255 * s, .255 * s, .285, 'x', 16)]
    it += [cyl('dark', (0, 0, 0), .205 * s, .205 * s, .292, 'x', 16)]           # plato interior
    for side in (-1, 1):
        for k in range(5):
            a = math.radians(k * 72 + 18)
            y0, z0 = math.cos(a) * .045 * s, math.sin(a) * .045 * s
            y1, z1 = math.cos(a) * .235 * s, math.sin(a) * .235 * s
            it.append(beam('rim', (side * .147, y0, z0), (side * .147, y1, z1), .018, .046 * s))
        it += [cyl('chrome', (side * .148, 0, 0), .07 * s, .07 * s, .02, 'x', 10)]
        for k in range(5):
            a = math.radians(k * 72)
            it += [cyl('chrome', (side * .156, math.cos(a) * .105 * s, math.sin(a) * .105 * s), .014, .014, .014, 'x', 6)]
    return it

# -------------------------------------------------------------------- carrocería
def car(kind="sedan"):
    P = dict(sedan=dict(hood_end=-.60, ws0=-.62, ws1=-.12, r1=.95, r0=1.55, roof=1.40, deck=.885, wb=.95, ln=2.16, wheel=1.0),
             coupe=dict(hood_end=-.30, ws0=-.34, ws1=.12, r1=.78, r0=1.34, roof=1.30, deck=.86, wb=.96, ln=2.16, wheel=1.0),
             suv=dict(hood_end=-.55, ws0=-.60, ws1=-.22, r1=1.62, r0=1.98, roof=1.66, deck=.885, wb=.96, ln=2.17, wheel=1.12))[kind]
    hood_end, ws0, ws1, r1, r0, roof, deck, wb, ln = [P[k] for k in ("hood_end", "ws0", "ws1", "r1", "r0", "roof", "deck", "wb", "ln")]
    it = []
    wt = wb - .045
    # ---- carrocería principal (pintura)
    body = [(-ln, .34, .60, wb - .15, wb - .21),
            (-ln + .08, .28, .72, wb - .05, wb - .11),
            (-1.85, .28, .80, wb - .01, wb - .07),
            (-1.55, .28, .875, wb, wb - .05),
            (hood_end, .28, deck + .005, wb, wb - .04),
            (ln - .50 if kind != "suv" else 1.2, .28, deck, wb, wb - .04),
            (ln - .12, .28, deck - .04 if kind != "suv" else deck, wb - .02, wb - .08),
            (ln - .02, .34, deck - .17 if kind != "suv" else deck - .10, wb - .1, wb - .17)]
    if kind == "coupe":
        body[5] = (1.55, .28, deck, wb, wb - .04)
    wr = .38 * P["wheel"]
    it.append(loft('body', with_arches(body, wr)))
    it += [box('under', (0, .24, 0), (1.40, .10, 1.7)), box('under', (0, .24, -2.02), (1.6, .10, .3)), box('under', (0, .24, 2.02), (1.6, .10, .3))]
    # molduras laterales y bajos
    for sx in (-1, 1):
        it.append(box('trim', (sx * (wb - .005), .31, 0), (.07, .09, 2 * ln - 1.1)))              # faldón
        it.append(beam('trim', (sx * (wb + .002), .66, -1.9), (sx * (wb + .002), .70, ln - .15), .012, .014))  # línea de carácter
    # ---- cabina: cristales + techo + pilares
    gl = [(ws0, .88, .90, wb - .12, wb - .15), (ws1, .88, roof, wb - .13, wb - .25),
          (r1, .88, roof, wb - .13, wb - .25), (r0, .88, .92 if kind != "suv" else roof - .08, wb - .11, wb - .15 if kind != "suv" else wb - .22)]
    it.append(loft('glass', gl))
    it.append(loft('body', [(ws1 - .04, roof - .02, roof + .015, wb - .30, wb - .36), (ws1 + .02, roof - .015, roof + .05, wb - .24, wb - .27),
                            (r1 - .02, roof - .015, roof + .05, wb - .24, wb - .27), (r1 + .05, roof - .02, roof + .015, wb - .30, wb - .36)]))
    for sx in (-1, 1):
        it.append(beam('body', (sx * (wb - .12), .90, ws0), (sx * (wb - .25), roof, ws1), .055, .05))               # A
        bz = (ws1 + r1) / 2 + .12
        it.append(beam('body', (sx * (wb - .13), .90, bz), (sx * (wb - .25), roof - .01, bz), .06, .055))          # B
        it.append(beam('body', (sx * (wb - .11), .90, r0), (sx * (wb - .25), roof - .01, r1), .075, .06))          # C
        it.append(beam('chrome', (sx * (wb - .115), .905, ws0), (sx * (wb - .115), .905, r0), .02, .02))           # filo cromado
        it.append(beam('trim', (sx * (wb + .003), .62, ws0 + .3), (sx * (wb + .003), .88, ws0 + .3), .01, .012))  # junta puerta
        it.append(beam('trim', (sx * (wb + .003), .62, bz), (sx * (wb + .003), .88, bz), .01, .012))
        it.append(beam('trim', (sx * (wb + .003), .62, r0 - .15), (sx * (wb + .003), .85, r0 - .15), .01, .012))
        for hz in (ws0 + .75, bz + .75):                                                                            # manijas
            it.append(box('chrome', (sx * (wb + .012), .80, hz), (.022, .03, .17)))
        it.append(beam('body', (sx * (wb + .0), 0.96, ws0 + .06), (sx * (wb + .12), .99, ws0 + .02), .03, .03))    # espejo: brazo
        it.append(box('body', (sx * (wb + .17), .99, ws0 + .02), (.1, .09, .16)))
        it.append(box('glass', (sx * (wb + .17), .99, ws0 + .095), (.085, .075, .01)))
    # ---- frente
    it += [box('trim', (0, .60, -ln - .005), (1.05, .20, .06)), box('chrome', (0, .66, -ln - .035), (1.0, .018, .02))]
    for k in range(4):
        it.append(box('chrome', (0, .54 + k * .045, -ln - .04), (.96 - k * .02, .014, .015)))
    it += [box('trim', (0, .395, -ln + .01), (1.78, .16, .20)), box('chrome', (0, .46, -ln - .075), (1.6, .03, .02)),
           box('trim', (0, .30, -ln - .04), (1.7, .07, .24)),
           box('plate', (0, .42, -ln - .09), (.52, .14, .012)), box('trim', (0, .42, -ln - .085), (.54, .16, .008))]
    for sx in (-1, 1):
        x = sx * .63
        it += [box('trim', (x, .70, -ln + .02), (.40, .20, .07)), cyl('chrome', (x, .70, -ln - .02), .095, .095, .02, 'z', 14),
               cyl('hl', (x, .70, -ln - .035), .078, .078, .02, 'z', 14), box('amber', (sx * .86, .60, -ln + .05), (.1, .05, .03)),
               cyl('hl', (sx * .72, .44, -ln - .02), .035, .035, .02, 'z', 8)]
    it += [beam('trim', (-.5, deck + .005, hood_end - .02), (-.05, deck + .03, hood_end - .1), .012, .01),
           beam('trim', (.05, deck + .03, hood_end - .1), (.5, deck + .005, hood_end - .02), .012, .01)]       # limpiaparabrisas
    it += [beam('trim', (-.42, deck + .003, -1.5), (-.42, deck + .003, hood_end - .2), .012, .006),
           beam('trim', (.42, deck + .003, -1.5), (.42, deck + .003, hood_end - .2), .012, .006)]              # nervaduras del cofre
    # ---- trasera
    it += [box('trim', (0, .40, ln - .02), (1.78, .17, .2)), box('chrome', (0, .47, ln + .075), (1.6, .03, .02)),
           box('plate', (0, .60, ln + .015), (.5, .13, .012)), box('trim', (0, .60, ln + .008), (.52, .15, .008))]
    for sx in (-1, 1):
        x = sx * .62
        it += [box('trim', (x, .72, ln - .02), (.42, .17, .06)), box('tl', (x, .72, ln + .01), (.38, .13, .02)),
               box('tl2', (sx * .87, .72, ln - .02), (.06, .13, .1)), box('tl2', (sx * .30, .70, ln + .005), (.22, .035, .02)),
               cyl('chrome', (sx * .56, .33, ln + .08), .045, .042, .16, 'z', 10), cyl('dark', (sx * .56, .33, ln + .165), .03, .03, .01, 'z', 8)]
    # ---- pasos de rueda: labio, pozo oscuro y calipers
    for sx in (-1, 1):
        for wz in WZ:
            r = wr + .10
            prev = None
            for k in range(-8, 9):
                z = wz + k * r / 8.0
                p = (sx * (wb + .004), arch_y(z, wr), z)
                if prev is not None and p[1] > .29:
                    it.append(beam('trim', prev, p, .035, .05))
                prev = p
            it += [box('dark', (sx * .86, .76, wz), (.17, .06, 2 * r)), box('dark', (sx * .73, .55, wz), (.04, .5, 2 * r - .1))]
            it.append(box('caliper', (sx * (wb - .18), wr + .13, wz + .03), (.05, .13, .11)))
    # ---- interior visible
    it += [box('int', (0, .94, ws0 + .02), (1.56, .13, .16)), box('int2', (0, .985, ws0 - .02), (1.50, .04, .1)),
           box('int', (0, .80, ws0 + .66), (.22, .22, .78)), box('int', (0, 1.30, ws1 - .1), (.22, .06, .04))]
    seat_z = (ws1 + r1) / 2 - .02
    for sx in (-1, 1):
        it += [box('seat', (sx * .4, .78, seat_z), (.46, .13, .5)), box('seat', (sx * .4, 1.02, seat_z + .27), (.44, .5, .12), (-9, 0, 0)),
               box('seat', (sx * .4, 1.31, seat_z + .30), (.24, .17, .09), (-9, 0, 0))]
    it += [box('seat', (0, .78, r0 - .45), (1.5, .13, .45)), box('seat', (0, 1.0, r0 - .18), (1.5, .45, .12), (-9, 0, 0))]
    # ---- piezas por carrocería
    if kind == "sedan":
        it += [cyl('trim', (.5, roof + .12, r1 - .2), .008, .008, .24, 'y', 5)]    # antena
    if kind == "coupe":
        for sx in (-1, 1):
            it += [beam('body', (sx * .62, deck + .02, ln - .38), (sx * .62, deck + .20, ln - .25), .05, .05)]
        it += [box('body', (0, deck + .22, ln - .22), (1.52, .035, .34), (6, 0, 0)), box('trim', (0, deck + .205, ln - .22), (1.5, .02, .3), (6, 0, 0))]
        it += [box('trim', (0, .30, -ln - .13), (1.8, .035, .30)),            # splitter
               box('trim', (sx_ := .75, .55, -.9), (.02, .1, .5)), box('trim', (-.75, .55, -.9), (.02, .1, .5))]
        for k in range(4):
            it += [box('trim', (sx_ + .006, .55, -1.0 + k * .06), (.012, .09, .02)), box('trim', (-sx_ - .006, .55, -1.0 + k * .06), (.012, .09, .02))]
        it += [cyl('chrome', (.28, .33, ln + .08), .045, .042, .16, 'z', 10), cyl('chrome', (-.28, .33, ln + .08), .045, .042, .16, 'z', 10)]
    if kind == "suv":
        for sx in (-1, 1):
            it += [beam('chrome', (sx * .66, roof + .05, ws1 + .1), (sx * .66, roof + .05, r1 + .05), .035, .03)]
            for z in (ws1 + .1, (ws1 + r1) / 2, r1 + .05):
                it += [box('trim', (sx * .66, roof + .035, z), (.04, .05, .04))]
        for z in (ws1 + .3, (ws1 + r1) / 2 + .1):
            it += [beam('chrome', (-.66, roof + .075, z), (.66, roof + .075, z), .035, .03)]
        it += [box('chrome', (0, .50, -ln - .16), (1.5, .08, .06)), beam('chrome', (-.5, .50, -ln - .16), (-.5, .88, -ln - .12), .05, .04),
               beam('chrome', (.5, .50, -ln - .16), (.5, .88, -ln - .12), .05, .04), box('trim', (0, .62, -ln - .17), (1.0, .06, .04))]
        it += [cyl('tire', (0, .85, r0 + .13), .33, .33, .2, 'z', 18), cyl('rim', (0, .85, r0 + .245), .2, .2, .03, 'z', 12)]
        for sx in (-1, 1):
            for wz in (-1.4, 1.4):
                it += [box('trim', (sx * (wb + .0), .34, wz + (.62 if wz > 0 else -.62)), (.03, .13, .12))]
    return it

if __name__ == "__main__":
    for k in ("sedan", "coupe", "suv"):
        print(k, len(car(k)))
    print("rueda", len(wheel()))
