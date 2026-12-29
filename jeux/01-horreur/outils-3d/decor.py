"""
Rôle    : les 27 objets de décor du manoir, d'après les trois planches de Romain (coffre, images/decor-vivant).
          Usage dans Blender : exec du fichier, puis construire(). Tout va dans la collection « Decor » ; le reste du
          fichier Blender n'est pas touché. exporter() écrit assets/decor/decor_manoir.glb.
          Un objet « XxxFlammes » ne contient que des flammes : dans Roblox elles sont lumineuses (Neon).
Origine : ÉCRIT PAR CLAUDE
Auteur  : Romain Lesur
Date    : 2026-12-29
"""
import math, pathlib, sys
import bpy
sin, cos, pi = math.sin, math.cos, math.pi

def arc(cx, cz, rx, rz, a0, a1, n):
    return [(cx + rx * cos(math.radians(a0 + (a1 - a0) * i / n)), cz + rz * sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

# ==================== Planche 1 : salon et salle à manger ====================
def Cheminee():
    o, f = Objet("Cheminee"), Objet("CheminéeFlammes".replace("é", "e"))
    o.boite((0, -.4, .35), (17, 6.2, .7), "pierre", arrondi=.12)
    for s in (-1, 1):
        x = s * 6
        o.boite((x, 0, 1.2), (3.4, 4.2, 1.0), "pierre", arrondi=.12)
        o.boite((x, .1, 5), (2.8, 3.6, 7), "pierre", arrondi=.08)
        o.boite((x, -1.75, 4.2), (1.7, .3, 4), "pierre", arrondi=.1)
        o.boite((x, -1.9, 4.2), (1.0, .2, 3.2), "pierre", arrondi=.08)
        # console sculptée en volute
        o.decoupe([(0, 0), (.5, .1), (.9, .6), (.8, 1.5), (1.2, 2.2), (1.7, 2.6), (1.7, 3.1), (0, 3.1)], 1.3, (x, -1.6, 6.2), "pierre", (0, 0, -90))
        o.tour([(.38, -.75), (.42, 0), (.38, .75)], (x, -2.35, 6.75), "pierre", 9, (0, 90, 0))
        o.tour([(.5, -.72), (.55, 0), (.5, .72)], (x, -2.8, 8.75), "pierre", 9, (0, 90, 0))
        # jambage intérieur
        o.boite((s * 4.3, .6, 4.2), (.7, 2.8, 7), "pierre", arrondi=.05)
    # linteau à arc surbaissé
    o.decoupe([(-4.8, 10), (-4.8, 6.4)] + arc(0, 6.4, 4.1, 1.5, 180, 0, 14) + [(4.8, 6.4), (4.8, 10)], 3.2, (0, .1, 0), "pierre")
    o.boite((0, 0, 9.2), (14.6, 3.9, 1.5), "pierre", arrondi=.08)
    # frise : cartouche et feuilles
    o.boule((0, -1.95, 9.2), (1.0, .3, .62), "pierre", 10, 6)
    for s in (-1, 1):
        for i in range(4):
            o.boule((s * (1.5 + i * .85), -1.95, 9.2 + .18 * (-1) ** i), (.52, .2, .26), "pierre", 7, 4, r=(0, s * 25 * (-1) ** i, 0))
        o.boite((s * 6, -2.0, 9.2), (1.3, .25, 1.0), "pierre", arrondi=.1)
    o.boite((0, -.1, 10.2), (15.6, 4.6, .5), "pierre", arrondi=.12)
    o.boite((0, -.2, 10.75), (17, 5.4, .65), "pierre", arrondi=.14)
    # foyer : brique noircie
    o.boite((0, 1.9, 4), (8.6, .4, 7.2), "brique", arrondi=0, ech=8)
    for s in (-1, 1):
        o.boite((s * 3.8, .9, 4), (.3, 2.6, 7), "brique", r=(0, 0, s * 12), arrondi=0, ech=8)
    o.boite((0, .3, .8), (8, 3.6, .25), "noir", arrondi=0)
    # chenets, bûches, braises
    for s in (-1, 1):
        o.tube([(s * 2.1, 1.2, 1.4), (s * 2.1, -1.3, 1.4), (s * 2.1, -1.5, 2.0), (s * 2.1, -1.5, 3.0)], .13, "fer", 6)
        o.boule((s * 2.1, -1.5, 3.1), (.25, .25, .25), "fer", 8, 5)
        o.tube([(s * 2.1, -1.4, 1.4), (s * 2.6, -1.6, .95)], .11, "fer", 5); o.tube([(s * 2.1, -1.4, 1.4), (s * 1.6, -1.6, .95)], .11, "fer", 5)
    o.tube([(-2.1, -1.2, 1.9), (2.1, -1.2, 1.9)], .09, "fer", 5)
    for c, l, a, inc in (((-.2, .5, 1.75), 4.6, 6, 0), ((.3, -.4, 1.75), 4.2, -8, 0), ((0, .1, 2.45), 4.0, 24, 8)):
        o.tour([(.36, -l / 2), (.42, -l / 4), (.38, l / 4), (.4, l / 2)], c, "bois", 8, (0, 90 + inc, a))
    for i in range(16):
        f.boite((o.alea.uniform(-2, 2), o.alea.uniform(-.9, 1), 1.12), (.35, .3, .22), "flamme", (0, 0, o.alea.uniform(0, 90)), arrondi=.05)
    for x, y, h in ((-1.1, .2, 1.7), (-.4, -.1, 2.5), (.35, .25, 2.9), (1.0, 0, 2.0), (1.6, .3, 1.3), (0, .5, 2.1)):
        f.flamme((x, y, 1.9), h)
    # pendule dorée et bougies
    o.boite((0, -.2, 11.25), (2.4, 1.3, .35), "or", arrondi=.08)
    o.decoupe([(-1, 0), (-.7, .5), (-.95, 1.3), (-.8, 2.2), (-.35, 2.75), (0, 2.95), (.35, 2.75), (.8, 2.2), (.95, 1.3), (.7, .5), (1, 0)], 1.0, (0, -.2, 11.4), "or")
    o.tour([(.72, 0), (.78, .1), (.66, .16)], (0, -.7, 13.0), "or", 14, (90, 0, 0))
    o.image((0, -.87, 13.0), 1.25, 1.25, "cadran", rond=True)
    o.boule((0, -.2, 14.5), (.22, .22, .3), "or", 8, 5)
    o.bougie((-5.6, -.4, 11.08), 1.7, .32, f); o.bougie((4.7, -.2, 11.08), 1.3, .28, f); o.bougie((5.8, -.5, 11.08), 2.3, .3, f)
    return [o, f]

def dossier_canape(w, z0, z1, bosse, n=22):
    pts = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        z = z1 + bosse * (cos(t * pi) * .5 + .5) - .9 * max(0, abs(t) - .82) / .18
        pts.append((t * w / 2, z))
    return [(-w / 2, z0)] + pts + [(w / 2, z0)], pts

def Canape():
    o = Objet("Canape")
    c, haut = dossier_canape(11.6, 1.6, 5.7, 1.0)
    o.decoupe(c, .9, (0, 1.75, 0), "bois", (-7, 0, 0))
    c2, _ = dossier_canape(10.9, 2.2, 5.35, .95)
    o.decoupe(c2, .55, (0, 1.2, 0), "capiton", (-7, 0, 0), ech=7)
    o.tube([(x, 1.72 + (z - 1) * .12, z + .05) for x, z in haut], .2, "boisclair", 7)
    for i in range(-2, 3):
        o.boule((i * .45, 1.55 + .72, 6.85 - abs(i) * .16), (.32, .22, .3 - abs(i) * .04), "boisclair", 7, 5)
    o.boite((0, -.2, 1.75), (11.4, 4.0, .9), "velours", arrondi=.12)
    o.boite((0, -2.2, 1.45), (11.5, .3, .45), "boisclair", arrondi=.1)
    for i in (-1, 0, 1):
        o.coussin((i * 3.35, -.35, 2.55), (3.3, 3.9, .95), "veloursclair")
    for i in range(-3, 4):
        o.boule((i * 1.5, -2.34, 1.35), (.5, .12, .22), "boisclair", 7, 4)
    for s in (-1, 1):
        o.boite((s * 5.55, -.2, 2.7), (1.0, 4.0, 2.2), "velours", arrondi=.2, seg=2)
        o.tour([(.3, -2.2), (.62, -2.05), (.66, 0), (.6, 1.9), (.4, 2.0)], (s * 5.65, -.1, 3.95), "velours", 12, (-90, 0, 0))
        o.tour([(.16, -.1), (.5, -.06), (.62, 0), (.5, .1)], (s * 5.65, -2.35, 3.95), "boisclair", 12, (90, 0, 0))
        o.tube([(s * 5.65, -2.3, 3.4), (s * 5.5, -2.45, 2.6), (s * 5.6, -2.3, 1.6)], [.18, .24, .28], "boisclair", 7)
        o.pied_galbe(s * 5.3, -1.9, 1.5, "boisclair", .3, s, -1); o.pied_galbe(s * 5.3, 1.7, 1.5, "boisclair", .3, s, 1)
        o.pied_galbe(s * 1.8, -1.95, 1.4, "boisclair", .26, 0, -1)
    # assise déchirée, bourre qui sort
    for x, y, a in ((3.1, -.8, .55), (3.6, -.2, .4), (2.6, -.2, .38), (3.3, -1.5, .34)):
        o.boule((x, y, 3.05), (a, a * .8, a * .45), "ivoire", 8, 5, .5)
    # couverture jetée sur le bras gauche
    def plaid(u, v):
        x = -6.6 + v * 4.2
        z = 4.75 - .25 * abs(v - .3) if v < .5 else 4.7 - (v - .5) * 3.0
        if v < .22: z, x = 4.6 - (.22 - v) * 13, -6.5 - .1 * sin(u * 9)
        return (x + .12 * sin(u * 12), -1.9 + u * 2.4 + .25 * sin(v * 6), z + .12 * sin(u * 14 + v * 4))
    o.tissu(plaid, 12, 14, "ivoire", .1)
    return [o]

def Fauteuil():
    o = Objet("Fauteuil")
    dos = [(-2.0, 1.6), (-2.25, 4.5), (-2.1, 6.6), (-1.5, 7.5), (-.7, 7.75), (0, 8.15), (.7, 7.75), (1.5, 7.5), (2.1, 6.6), (2.25, 4.5), (2.0, 1.6)]
    o.decoupe(dos, .8, (0, 1.7, 0), "bois", (-8, 0, 0))
    o.decoupe([(x * .88, z * .96 + .1) for x, z in dos], .6, (0, 1.2, 0), "velours", (-8, 0, 0), ech=6)
    o.coussin((0, .95, 5.0), (3.3, .8, 4.4), "veloursclair", (-8, 0, 0))
    o.tube([(x, 1.72 + (z - 1) * .14, z) for x, z in dos[1:-1]], .17, "boisclair", 7)
    o.boule((0, 2.65, 8.2), (.6, .25, .36), "boisclair", 9, 5)
    o.boite((0, -.2, 1.85), (4.4, 4.0, 1.0), "velours", arrondi=.15)
    o.coussin((0, -.4, 2.7), (3.6, 3.7, .9), "veloursclair")
    o.boule((0, -.6, 3.02), (1.1, 1.0, .16), "velours", 12, 5)  # creux : comme si quelqu'un venait de se lever
    o.boite((0, -2.2, 1.5), (4.4, .3, .4), "boisclair", arrondi=.1)
    for s in (-1, 1):
        o.boite((s * 2.25, -.2, 2.9), (.9, 3.8, 2.0), "velours", arrondi=.2, seg=2)
        o.tour([(.3, -2.0), (.55, -1.9), (.56, 1.6), (.4, 1.75)], (s * 2.35, -.1, 4.0), "velours", 11, (-90, 0, 0))
        o.tour([(.15, -.1), (.44, -.05), (.54, .02), (.42, .1)], (s * 2.35, -2.15, 4.0), "boisclair", 12, (90, 0, 0))
        o.decoupe([(0, 4.2), (1.5, 4.4), (1.3, 6.2), (.9, 7.0), (0, 7.2)], .55, (s * 2.15, 1.6, 0), "velours", (0, 0, -90 + s * 6))
        o.tube([(s * 2.35, -2.1, 3.5), (s * 2.25, -2.3, 2.5), (s * 2.2, -2.1, 1.6)], [.15, .2, .25], "boisclair", 7)
        o.pied_galbe(s * 1.95, -1.9, 1.5, "boisclair", .32, s, -1); o.pied_galbe(s * 1.9, 1.6, 1.5, "boisclair", .28, s, 1)
        # livre ouvert sur le bras droit
        if s == 1:
            o.boite((2.05, -.9, 4.72), (.75, 1.1, .12), "texte", (0, -14, 0), 0); o.boite((2.75, -.9, 4.72), (.75, 1.1, .12), "texte", (0, 14, 0), 0)
            o.boite((2.4, -.9, 4.6), (1.55, 1.2, .07), "velours", arrondi=0)
    return [o]

def TableManger():
    o, f = Objet("TableManger"), Objet("TableMangerFlammes")
    o.boite((0, 0, 4.05), (16, 6.6, .45), "bois", arrondi=.08, ech=9)
    for y in (-2.2, 0, 2.2):
        o.boite((0, y, 4.3), (15.9, 2.1, .08), "boisclair", arrondi=.03, ech=10)
    o.boite((0, 0, 3.65), (13.4, 4.8, .5), "bois", arrondi=.06, ech=9)
    for s in (-1, 1):
        x = s * 5
        o.boite((x, 0, 3.3), (1.2, 4.4, .45), "bois", arrondi=.12)
        o.tour([(.75, .7), (.55, .95), (.95, 1.5), (1.05, 1.9), (.6, 2.5), (.5, 2.8), (.85, 3.1)], (x, 0, 0), "boisclair", 8, facettes=True)
        o.boite((x, 0, .5), (1.2, 4.8, .55), "bois", arrondi=.15)
        for t in (-1, 1): o.boite((x, t * 2.4, .25), (1.4, 1.1, .5), "bois", arrondi=.15)
    o.boite((0, 0, 1.0), (9.4, .8, .45), "bois", arrondi=.08)
    # chemin de table
    def chemin(u, v):
        x = -8.6 + 17.2 * v
        z = 4.42
        if abs(x) > 8: z = 4.42 - (abs(x) - 8) * 3.6; x = math.copysign(8.12, x)
        return (x, -1.25 + 2.5 * u, z + .02 * sin(v * 40))
    o.tissu(chemin, 3, 30, "velours", .05)
    for x, y in ((-5, -2.2), (3.6, -2.2), (-3.2, 2.2), (4.6, 2.2)):
        o.tour([(.4, 0), (.75, .06), (1.0, .16), (.95, .19), (.6, .1)], (x, y, 4.35), "ivoire", 14)
        for d in (-1.4, 1.4): o.boite((x + d, y, 4.38), (.12, 1.4, .06), "fer", (0, 0, 6 * d), .02)
    verre = [(.42, 0), (.4, .06), (.09, .14), (.09, .75), (.3, .9), (.42, 1.2), (.38, 1.6), (.33, 1.6), (.3, 1.2)]
    o.tour(verre, (6.4, 1.2, 4.35), "fer", 9)
    o.tour(verre, (-2.0, -1.5, 4.75), "fer", 9, (0, 86, 25))
    o.tour([(1.5, 0), (1.62, .08), (1.5, .14)], (3.4, .3, 4.42), "fer", 16)
    o.tour([(1.35, 0), (1.32, .3), (1.05, .8), (.55, 1.12), (.12, 1.22), (.1, 1.35), (.2, 1.5), (0, 1.62)], (3.4, .3, 4.55), "fer", 16)
    # chandelier à trois branches
    o.tour([(.7, 0), (.6, .12), (.2, .3), (.14, 1.0), (.26, 1.25), (.14, 1.5), (.12, 2.2), (.3, 2.35)], (0, 0, 4.42), "fer", 9)
    for s in (-1, 1):
        o.tube([(0, 0, 5.75), (s * .55, 0, 5.5), (s * 1.0, 0, 5.8), (s * 1.05, 0, 6.3)], .09, "fer", 6)
        o.tour([(.1, 0), (.32, .12), (.22, .2)], (s * 1.05, 0, 6.25), "fer", 8)
        o.bougie((s * 1.05, 0, 6.4), 1.0, .15, f)
    o.bougie((0, 0, 6.75), 1.2, .15, f)
    return [o, f]

def Chaise():
    o = Objet("Chaise")
    for s in (-1, 1):
        o.pied_tourne((s * 1.15, -1.15, 0), 2.6, "boisclair", .27)
        o.tube([(s * 1.1, 1.35, 0), (s * 1.1, 1.15, 2.5), (s * 1.2, 1.35, 4.6), (s * 1.3, 1.7, 6.5)], [.2, .22, .2, .22], "boisclair", 6)
        o.tube([(s * 1.15, -1.1, .85), (s * 1.1, 1.25, .85)], .1, "bois", 6)
    o.tube([(-1.1, 0, .85), (1.1, 0, .85)], .1, "bois", 6)
    o.boite((0, 0, 2.6), (2.9, 2.8, .5), "bois", arrondi=.08)
    o.coussin((0, -.05, 2.98), (2.75, 2.65, .6), "velours")
    for i in range(9): o.boule((-1.28 + i * .32, -1.42, 2.75), (.07, .05, .07), "or", 5, 3)
    haut = [(-1.55, 6.2), (-1.5, 6.75), (-.9, 6.85), (-.4, 7.05), (0, 7.2), (.4, 7.05), (.9, 6.85), (1.5, 6.75), (1.55, 6.2), (.7, 6.3), (0, 6.35), (-.7, 6.3)]
    o.decoupe(haut, .32, (0, 1.72, 0), "boisclair")
    o.boule((0, 1.52, 6.82), (.4, .14, .22), "boisclair", 8, 5)
    # dossier ajouré : trois rubans croisés, l'un est fendu
    for a in (-1, 0, 1):
        o.tube([(a * .15, 1.3, 3.2), (a * .55, 1.35, 4.2), (-a * .3, 1.5, 5.2), (a * .6, 1.68, 6.35)], [.13, .14, .13, .14], "bois", 6)
    o.boite((0, 1.27, 3.5), (2.2, .22, .35), "bois", arrondi=.06)
    return [o]

def Bibliotheque():
    o = Objet("Bibliotheque")
    W, H, P = 8.4, 13, 2.6
    o.boite((0, P / 2 - .1, 6.6), (W - .4, .2, 12), "bois", arrondi=0, ech=12)
    for s in (-1, 1):
        o.boite((s * (W / 2 - .25), 0, 6.5), (.5, P, 12), "bois", arrondi=.05, ech=12)
        o.boite((s * (W / 2 - .3), -P / 2 - .05, 6.4), (.5, .18, 9.6), "boisclair", arrondi=.05, ech=10)
        o.boule((s * (W / 2 - .3), -P / 2 - .15, 11.5), (.3, .2, .45), "boisclair", 7, 5)
        o.boite((s * (W / 2 - .7), -P / 2, .4), (1.7, .4, .8), "bois", arrondi=.12)
    o.boite((0, 0, .85), (W + .1, P + .1, .5), "bois", arrondi=.08)
    o.boite((0, 0, 12.2), (W, P, .9), "bois", arrondi=.05)
    for i in range(-4, 5): o.boule((i * .8, -P / 2 - .05, 12.2), (.34, .12, .22), "boisclair", 7, 4)
    o.boite((0, 0, 12.75), (W + .5, P + .4, .25), "boisclair", arrondi=.08); o.boite((0, 0, 13), (W + .9, P + .7, .28), "bois", arrondi=.1)
    zs = [1.1, 3.3, 5.5, 7.7, 9.8]
    for i, z in enumerate(zs):
        if i: o.boite((0, 0, z - .12), (W - .9, P - .3, .24), "boisclair", arrondi=.04, ech=9)
        x, fin = -W / 2 + .6, W / 2 - .6
        while x < fin - .3:
            if (i == 4 and x > -.6) or (i in (1, 3) and -.4 < x < 1.0):  # vide : crâne, toile, livres couchés
                x = 1.0 if i != 4 else fin
                continue
            e = o.alea.uniform(.28, .5); h = o.alea.uniform(1.3, 1.72)
            m = o.alea.choice(["velours", "velours", "vert", "bois", "boisclair", "noir"])
            inc = o.alea.choice([0, 0, 0, 0, 9])
            o.boite((x + e / 2, -.25, z + h / 2 + .02), (e, 1.5, h), m, (0, inc, 0), .05)
            for zz in (.25, .8): o.boite((x + e / 2 + (zz - .5) * h * inc / 60, -1.01, z + h * zz), (e * 1.02, .04, .07), "or", (0, inc, 0), 0)
            x += e + (.35 if inc else .03)
        if i in (1, 3):
            for k in range(3): o.livre((.3, -.2, z + .22 + k * .36), (1.5 - .1 * k, 1.2, .34), ["vert", "velours", "bois"][k], (0, 0, 90 + 8 * k))
    # crâne sur l'étagère du haut
    z = zs[4]
    o.boule((2.0, -.4, z + .95), (.55, .66, .58), "ivoire", 12, 8); o.boite((2.0, -.82, z + .4), (.55, .5, .42), "ivoire", arrondi=.12)
    for s in (-1, 1): o.boule((2.0 + s * .21, -.98, z + .85), (.15, .1, .16), "noir", 8, 5)
    o.boule((2.0, -1.02, z + .6), (.06, .06, .1), "noir", 6, 4)
    for i in range(5): o.boite((1.82 + i * .09, -1.08, z + .34), (.07, .05, .13), "pages", arrondi=0)
    return [o]

def Secretaire():
    o = Objet("Secretaire")
    for s in (-1, 1):
        o.pied_galbe(s * 2.9, -1.3, 3.2, "bois", .34, s, -1); o.pied_galbe(s * 2.9, 1.3, 3.2, "bois", .34, s, 1)
        o.ajouter(*coin_pupitre(s * 3.15, .3), "bois")
    o.boite((0, 0, 3.5), (6.5, 3.4, .9), "bois", arrondi=.06, ech=8)
    for s in (-1, 0, 1):
        o.boite((s * 2.05, -1.75, 3.5), (1.85, .12, .62), "boisclair", arrondi=.05); o.boule((s * 2.05, -1.88, 3.5), (.12, .1, .12), "or", 7, 4)
    o.boite((0, 1.55, 5.4), (6.3, .2, 3.0), "bois", arrondi=0, ech=8)
    o.boite((0, .95, 6.95), (6.8, 1.6, .25), "boisclair", arrondi=.08, ech=8)
    o.boite((0, -2.0, 4.05), (6.2, 3.0, .22), "boisclair", arrondi=.06, ech=8)  # abattant ouvert
    for i in range(7):
        o.boite((-2.7 + i * .9, .95, 5.65), (.1, 1.1, 1.1), "bois", arrondi=0)
    o.boite((0, .95, 5.05), (5.8, 1.1, .12), "boisclair", arrondi=0); o.boite((0, .95, 6.2), (5.8, 1.1, .12), "boisclair", arrondi=0)
    for i in range(6):
        if i in (1, 4): o.boite((-2.25 + i * .9, .9, 5.35), (.5, .9, .4), "texte", arrondi=0)
    for i in range(4):
        dy = -.75 if i == 3 else 0
        o.boite((-2.1 + i * 1.4, .75 + dy, 4.6), (1.3, 1.1, .62), "boisclair", arrondi=.04); o.boule((-2.1 + i * 1.4, .12 + dy, 4.6), (.09, .08, .09), "or", 6, 4)
    # encrier et plume, lettre, bout de bougie
    o.tour([(.32, 0), (.38, .12), (.36, .3), (.16, .4), (.2, .5)], (-1.7, -1.6, 4.16), "noir", 9)
    o.tube([(-1.7, -1.6, 4.5), (-1.95, -1.5, 5.2), (-2.35, -1.4, 6.0)], [.03, .05, .02], "ivoire", 5)
    o.decoupe([(0, 0), (.22, .35), (.2, .9), (0, 1.35), (-.16, .8), (-.14, .3)], .04, (-1.93, -1.5, 5.0), "ivoire", (0, -24, 0))
    o.image((.1, -2.0, 4.19), 1.5, 1.9, "texte", (-90, 0, 12))
    o.boite((.35, -2.3, 4.18), (1.4, 1.7, .02), "ivoire", (0, 0, -9), 0)
    o.tour([(.55, 0), (.6, .08), (.3, .12)], (2.0, -1.8, 4.16), "or", 10); o.bougie((2.0, -1.8, 4.26), .7, .22)
    return [o]

def coin_pupitre(x, e):
    c = [(1.7, 3.9), (1.7, 6.85), (.3, 6.85), (-1.55, 4.0)]
    n = len(c)
    vs = [(x - e / 2, y, z) for y, z in c] + [(x + e / 2, y, z) for y, z in c]
    return vs, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]

def Fenetre():
    o = Objet("Fenetre")
    W, H, z0 = 6.6, 13, 3
    o.boite((0, .15, z0 + H / 2), (W - .4, .12, H - .4), "vitre", arrondi=0, ech=13)
    for s in (-1, 1):
        o.boite((s * W / 2, 0, z0 + H / 2), (.6, .8, H + .6), "bois", arrondi=.08, ech=13)
        o.boite((s * .16, -.05, z0 + H / 2), (.3, .5, H), "boisclair", arrondi=.05, ech=13)
        o.boite((s * W / 4, -.02, z0 + H / 2), (.16, .34, H), "boisclair", arrondi=.03, ech=13)
    for z in (z0, z0 + H): o.boite((0, 0, z), (W + .6, .85, .6), "bois", arrondi=.08, ech=8)
    for i in (1, 2, 3): o.boite((0, -.02, z0 + H * i / 4), (W, .34, .16), "boisclair", arrondi=.03, ech=8)
    o.boite((0, -.35, z0 - .35), (W + 1.4, 1.5, .35), "bois", arrondi=.1, ech=8)
    o.boule((.18, -.38, z0 + 6.4), (.16, .12, .3), "or", 7, 5)
    # carreau cassé
    e = [(0, 0), (.35, .5), (.1, .55), (.25, 1.1), (-.15, .7), (-.4, 1.0), (-.3, .45), (-.7, .3), (-.3, .1), (-.35, -.4)]
    o.decoupe([(x * .8, z * .8) for x, z in e], .04, (2.4, .05, z0 + 4.6), "noir")
    o.tube([(-6.2, -1.1, 17.6), (6.2, -1.1, 17.6)], .22, "or", 8)
    for s in (-1, 1):
        o.boule((s * 6.5, -1.1, 17.6), (.42, .36, .36), "or", 9, 6)
        o.tube([(s * 5.4, .3, 17.6), (s * 5.4, -1.1, 17.6)], .12, "or", 6)
        for i in range(6): o.tour([(.3, -.06), (.36, 0), (.3, .06)], (s * (2.0 + i * .7), -1.1, 17.55), "or", 9, (0, 90, 0))
    return [o]

def rideau(nom, s, defait):
    o = Objet(nom)
    def f(u, v):  # u : largeur (0 = bord extérieur), v : 0 en haut, 1 en bas
        zt = .62
        serre = 1 - .62 * math.exp(-((v - zt) / .16) ** 2)
        if v > zt: serre = max(serre, .38 + (v - zt) * 1.3)
        larg = 4.4 * min(1, serre)
        x = 5.7 - u * larg
        chute = 0
        if defait and v < .25: chute = max(0, u - .45) * 3.2 * (1 - v / .25)
        pli = .34 * (.4 + .6 * min(1, serre)) * sin(u * 30) + .1 * sin(u * 11 + v * 5)
        return (s * x, -1.1 + pli, 17.35 - v * 17.2 - chute + (.18 * sin(u * 17) if v > .97 else 0))
    o.tissu(f, 30, 18, "velours", .1, uv=lambda u, v: (v, abs((u * 5) % 2 - 1)))
    o.tube([(s * (5.75 - 1.0 + 1.0 * cos(a)), -1.1 + .75 * sin(a), 6.7 - .25 * cos(a)) for a in [2 * pi * i / 12 for i in range(12)]], .14, "or", 6, ferme=True)
    o.tour([(.1, 0), (.3, -.25), (.2, -.4), (.34, -1.3), (.02, -1.35)][::-1], (s * 4.0, -1.8, 6.6), "or", 8)
    return o

def FauteuilBascule():
    o = Objet("FauteuilBascule")
    for s in (-1, 1):
        o.tube([(s * 1.55, -3.0 + 6.2 * t, .2 + 1.15 * (2 * t - 1) ** 2) for t in [i / 12 for i in range(13)]], .19, "bois", 6)
        for y, dy in ((-1.2, -.35), (1.1, .4)):
            o.pied_tourne((s * 1.5, y + dy, .3), 2.4, "boisclair", .2, (dy * 22, 0, 0))
        o.tube([(s * 1.5, -1.5, 1.2), (s * 1.5, 1.35, 1.2)], .1, "bois", 6)
        o.pied_tourne((s * 1.6, -1.35, 2.75), 1.75, "boisclair", .17)
        for y in (-.3, .5): o.pied_tourne((s * 1.6, y, 2.75), 1.75, "boisclair", .1)
        o.tube([(s * 1.62, -2.0, 4.35), (s * 1.75, -1.5, 4.6), (s * 1.65, 0, 4.55), (s * 1.55, 1.55, 4.7)], [.26, .24, .17, .17], "bois", 7)
        o.tube([(s * 1.5, 1.3, 2.7), (s * 1.55, 1.6, 4.8), (s * 1.6, 2.4, 7.6)], [.2, .21, .17], "boisclair", 7)
    for y in (-1.5, 1.4): o.tube([(-1.5, y, 1.1), (1.5, y, 1.1)], .1, "bois", 6)
    o.boite((0, 0, 2.7), (3.7, 3.4, .32), "bois", arrondi=.14, seg=2)
    for i in range(5):
        x = -1.0 + i * .5
        o.tube([(x, 1.35, 2.8), (x * 1.05, 1.7, 5.0), (x * 1.1, 2.35, 7.4)], [.1, .13, .1], "boisclair", 6)
    o.decoupe([(-1.9, 7.1), (-1.95, 7.8), (-1.2, 8.05), (0, 8.2), (1.2, 8.05), (1.95, 7.8), (1.9, 7.1), (0, 7.3)], .34, (0, 2.4, 0), "bois")
    def chale(u, v):
        x = -.1 + u * 1.9 + .06 * sin(v * 20)
        if v < .45: y, z = 2.05 - (.45 - v) * 1.9, 8.25 - (.45 - v) * 7.6
        else: y, z = 2.05 + min(1, (v - .45) * 8) * .75, 8.3 - (v - .45) * 5.2
        return (x, y + .1 * sin(u * 15), z + .06 * sin(u * 10))
    o.tissu(chale, 12, 16, "ivoire", .1)
    for i in range(8):
        x = -.05 + i * .26
        o.tube([(x, 1.2, 4.85), (x, 1.12, 4.45)], [.05, .03], "ivoire", 4)
    return [o]

exec(compile((pathlib.Path(DOSSIER) / "decor2.py").read_text(encoding="utf-8"), "decor2.py", "exec"))
