"""Kit de primitivas (espejo exacto del intérprete GDScript vehicle_kit.gd).
Cada pieza es una tupla; el exportador las escribe como arreglos GDScript.
Ejes como en Godot: x derecha, y arriba, -z adelante. Rotaciones en grados, orden YXZ.
"""
import numpy as np, math

def box(m, c, s, r=(0, 0, 0)): return ("box", m, *c, *s, *r)
def beam(m, p0, p1, tx, ty): return ("beam", m, *p0, *p1, tx, ty)
def loft(m, st): return ("loft", m, [list(map(float, s)) for s in st])
def cyl(m, c, r1, r2, ln, axis='y', segs=12): return ("cyl", m, *c, r1, r2, ln, axis, segs)
def ell(m, c, r, segs=14, rings=8): return ("ell", m, *c, *r, segs, rings)

def mirror(items):
    out = []
    for it in items:
        k = it[0]
        if k == "box":
            _, m, cx, cy, cz, sx, sy, sz, rx, ry, rz = it
            out.append(("box", m, -cx, cy, cz, sx, sy, sz, rx, -ry, -rz))
        elif k == "beam":
            _, m, x0, y0, z0, x1, y1, z1, tx, ty = it
            out.append(("beam", m, -x0, y0, z0, -x1, y1, z1, tx, ty))
        elif k == "cyl":
            _, m, cx, cy, cz, r1, r2, ln, ax, sg = it
            out.append(("cyl", m, -cx, cy, cz, r1, r2, ln, ax, sg))
        elif k == "ell":
            _, m, cx, cy, cz, a, b, c, sg, rg = it
            out.append(("ell", m, -cx, cy, cz, a, b, c, sg, rg))
        else:
            out.append(it)
    return out

def both(items): return list(items) + mirror(items)

# ----------------------------------------------------------------- geometría
def euler_yxz(rx, ry, rz):
    rx, ry, rz = map(math.radians, (rx, ry, rz))
    Rx = np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    Ry = np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]])
    Rz = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
    return Ry @ Rx @ Rz

class Tris:
    def __init__(self): self.t = []   # (mat, a, b, c, na, nb, nc)

    def tri(self, m, a, b, c, center, na=None, nb=None, nc=None):
        a, b, c = map(np.asarray, (a, b, c))
        n = np.cross(c - a, b - a)
        ln = np.linalg.norm(n)
        if ln < 1e-9: return
        n = n / ln
        if center is not None and np.dot(n, (a + b + c) / 3.0 - center) < 0:
            b, c = c, b; n = -n
            nb, nc = nc, nb
        if na is None: na = nb = nc = n
        self.t.append((m, a, b, c, na, nb, nc))

    def quad(self, m, a, b, c, d, center):
        self.tri(m, a, b, c, center); self.tri(m, a, c, d, center)

def build(spec):
    T = Tris()
    for it in spec:
        k, m = it[0], it[1]
        if k == "box":
            _, _, cx, cy, cz, sx, sy, sz, rx, ry, rz = it
            R = euler_yxz(rx, ry, rz); c = np.array([cx, cy, cz])
            h = np.array([sx, sy, sz]) / 2
            P = [c + R @ (h * np.array([a, b, d])) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
            # índices: bit2=x, bit1=y, bit0=z
            for (i, j, k2, l) in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
                T.quad(m, P[i], P[j], P[k2], P[l], c)
        elif k == "beam":
            _, _, x0, y0, z0, x1, y1, z1, tx, ty = it
            p0 = np.array([x0, y0, z0]); p1 = np.array([x1, y1, z1]); d = p1 - p0
            ln = np.linalg.norm(d)
            if ln < 1e-6: continue
            zax = d / ln
            xax = np.cross(np.array([0.0, 1.0, 0.0]), zax)
            if np.linalg.norm(xax) < 1e-4: xax = np.array([1.0, 0.0, 0.0])
            xax /= np.linalg.norm(xax); yax = np.cross(zax, xax)
            c = (p0 + p1) / 2
            h = (tx / 2, ty / 2, ln / 2)
            P = [c + xax * h[0] * a + yax * h[1] * b + zax * h[2] * d2 for a in (-1, 1) for b in (-1, 1) for d2 in (-1, 1)]
            for (i, j, k2, l) in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
                T.quad(m, P[i], P[j], P[k2], P[l], c)
        elif k == "loft":
            st = it[2]
            def corners(s):
                z, yb, yt, wb, wt = s
                return [np.array([-wb, yb, z]), np.array([wb, yb, z]), np.array([wt, yt, z]), np.array([-wt, yt, z])]
            for i in range(len(st) - 1):
                A, B = corners(st[i]), corners(st[i + 1])
                c = (sum(A) + sum(B)) / 8
                for q in range(4):
                    q2 = (q + 1) % 4
                    T.quad(m, A[q], A[q2], B[q2], B[q], c)
                if i == 0: T.quad(m, A[0], A[1], A[2], A[3], c)
                if i == len(st) - 2: T.quad(m, B[0], B[1], B[2], B[3], c)
        elif k == "cyl":
            _, _, cx, cy, cz, r1, r2, ln, ax, sg = it
            c = np.array([cx, cy, cz])
            def pt(a, y, r):
                u, v = math.cos(a) * r, math.sin(a) * r
                return {'y': np.array([u, y, v]), 'x': np.array([y, u, v]), 'z': np.array([u, v, y])}[ax] + c
            def nrm(a):
                u, v = math.cos(a), math.sin(a)
                return {'y': np.array([u, 0, v]), 'x': np.array([0, u, v]), 'z': np.array([u, v, 0])}[ax]
            for i in range(sg):
                a0, a1 = 2 * math.pi * i / sg, 2 * math.pi * (i + 1) / sg
                p00, p01 = pt(a0, -ln / 2, r1), pt(a1, -ln / 2, r1)
                p10, p11 = pt(a0, ln / 2, r2), pt(a1, ln / 2, r2)
                n0, n1 = nrm(a0), nrm(a1)
                T.tri(m, p00, p01, p11, c, n0, n1, n1); T.tri(m, p00, p11, p10, c, n0, n1, n0)
                if r1 > 1e-6: T.tri(m, pt(0, -ln / 2, 0), p00, p01, c)
                if r2 > 1e-6: T.tri(m, pt(0, ln / 2, 0), p10, p11, c)
        elif k == "ell":
            _, _, cx, cy, cz, rx, ry, rz, sg, rg = it
            c = np.array([cx, cy, cz]); r = np.array([rx, ry, rz])
            def P(th, ph):
                p = np.array([math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)])
                n = p / r; n /= np.linalg.norm(n)
                return c + p * r, n
            for i in range(rg):
                for j in range(sg):
                    t0, t1 = math.pi * i / rg, math.pi * (i + 1) / rg
                    f0, f1 = 2 * math.pi * j / sg, 2 * math.pi * (j + 1) / sg
                    (a, na), (b, nb), (cc, nc), (d, nd) = P(t0, f0), P(t0, f1), P(t1, f1), P(t1, f0)
                    if i > 0: T.tri(m, a, b, cc, c, na, nb, nc)
                    if i < rg - 1: T.tri(m, a, cc, d, c, na, nc, nd)
    return T.t

def check_orientation(spec):
    """Comprueba que cada triángulo mira hacia afuera (normal·(centroide-pieza) > 0)."""
    bad = 0; tot = 0
    for it in spec:
        T = build([it])
        if not T: continue
        pts = np.array([p for t in T for p in (t[1], t[2], t[3])])
        center = pts.mean(0)
        for (m, a, b, c, na, nb, nc) in T:
            n = np.cross(c - a, b - a)
            if np.linalg.norm(n) < 1e-12: continue
            tot += 1
            # para piezas no convexas (loft) se tolera: se evalúa localmente en el intérprete
            if it[0] in ("box", "beam", "cyl", "ell") and np.dot(n, (a + b + c) / 3 - center) < -1e-9: bad += 1
    return bad, tot
