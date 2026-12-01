import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
from kit import build

COL = dict(body=(.85, .12, .14), under=(.04, .04, .045), trim=(.05, .05, .055), glass=(.10, .17, .24), chrome=(.78, .8, .85),
           tire=(.04, .04, .045), tire2=(.10, .10, .11), rim=(.72, .74, .8), dark=(.05, .05, .06), hl=(1, .95, .7), tl=(.9, .06, .06),
           tl2=(.75, .05, .05), amber=(1, .6, .1), plate=(.9, .9, .85), caliper=(.8, .12, .1), int=(.07, .07, .08), int2=(.2, .2, .22),
           seat=(.25, .2, .17), accent=(.95, .95, .98), blade=(.06, .06, .07), light_r=(1, .1, .1), light_g=(.1, 1, .2), light_b=(.2, .4, 1),
           olive=(.27, .32, .2), metal=(.17, .18, .2), metal_light=(.55, .58, .62), rubber=(.05, .05, .05), glove=(.09, .09, .1),
           skin=(.86, .67, .52), sleeve=(.13, .15, .2), yellow=(.9, .75, .1), flame=(1, .55, .1), lens=(.3, .75, 1), white=(.9, .9, .92),
           red=(.8, .1, .1), wood=(.34, .19, .09), metal_dark=(.05, .055, .06), pad=(.12, .12, .13))

def draw(ax, tris, off=(0, 0, 0), rot=None, base=None, col=None):
    col = col or COL
    L = np.array([-.4, -.5, .75]); L /= np.linalg.norm(L)
    polys, cols = [], []
    for (m, a, b, c, na, nb, nc) in tris:
        pts = [np.asarray(p) for p in (a, b, c)]
        if rot is not None: pts = [rot @ p for p in pts]
        pts = [p + np.asarray(off) for p in pts]
        n = (na + nb + nc) / 3
        if rot is not None: n = rot @ n
        shade = 0.50 + 0.62 * max(0.0, float(np.dot(n, L)))
        base_c = np.array(col.get(m, (.5, .5, .5)))
        if m in ("hl", "tl", "amber", "light_r", "light_g", "light_b", "flame", "lens"): shade = 1.0
        cc = np.clip(base_c * shade + (0.03 if m in ("chrome", "rim", "metal_light") else 0) * (1 if shade > .8 else 0), 0, 1)
        polys.append([(p[0], p[2], p[1]) for p in pts])      # x, z(profundidad), y(arriba)
        cols.append(cc)
    pc = Poly3DCollection(polys, facecolors=cols, edgecolors="none", linewidths=0)
    ax.add_collection3d(pc)

def setup(ax, lim, c=(0, 0, 0)):
    ax.set_xlim(c[0] - lim, c[0] + lim); ax.set_ylim(c[2] - lim, c[2] + lim); ax.set_zlim(c[1] - lim, c[1] + lim)
    ax.set_box_aspect((1, 1, 1)); ax.set_axis_off()

def shot(items, views, path, lim=3.0, center=(0, 0.8, 0), size=(15, 5), bg=(.78, .82, .88)):
    fig = plt.figure(figsize=size, facecolor=bg)
    for i, (el, az) in enumerate(views):
        ax = fig.add_subplot(1, len(views), i + 1, projection="3d", facecolor=bg)
        for (tris, off, rot) in items: draw(ax, tris, off, rot)
        setup(ax, lim, center); ax.view_init(el, az)
    plt.subplots_adjust(0, 0, 1, 1, 0, 0)
    fig.savefig(path, dpi=100, facecolor=bg); plt.close(fig)
