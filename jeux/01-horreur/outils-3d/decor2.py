# Suite de decor.py (planches 2 et 3, puis construire / exporter). Lu par decor.py, pas seul.

# ==================== Planche 2 : décor et accessoires ====================
def PileLivres():
    o = Objet("PileLivres"); z = 0
    for i, (m, e, L) in enumerate((("velours", .62, 3.0), ("vert", .55, 2.8), ("boisclair", .5, 2.7), ("pages", .01, 0), ("bois", .45, 2.4), ("velours", .5, 2.6))):
        if not L: continue
        o.livre((o.alea.uniform(-.12, .12), o.alea.uniform(-.12, .12), z + e / 2), (L, L * .74, e), m, (0, 0, (-9, 7, -4, 0, 12, -6)[i]))
        o.boite((L * .3, -L * .38, z + e / 2), (.12, .05, e * 1.02), "or", arrondi=0); z += e
    for s in (-1, 1):  # livre ouvert
        o.boite((s * .72, 0, z + .2), (1.4, 1.9, .2), "texte", (0, s * -9, 0), 0); o.boite((s * .75, 0, z + .06), (1.5, 2.05, .08), "bois", (0, s * -9, 0), 0)
    o.bougie((.85, .55, z + .28), .85, .2)
    return [o]

def CageOiseaux():
    o, b = Objet("CageOiseaux"), Objet("CageBalancoire")
    for a in range(4):
        t = pi / 4 + a * pi / 2
        o.pied_galbe(1.1 * cos(t), 1.1 * sin(t), 1.5, "bois", .24, cos(t), sin(t))
    o.tour([(1.5, 1.35), (1.75, 1.45), (1.7, 1.75), (1.85, 1.85)], (0, 0, 0), "bois", 16)
    o.tour([(1.85, 1.85), (1.9, 1.95), (1.8, 2.05), (1.85, 2.3), (1.7, 2.35), (0, 2.3)], (0, 0, 0), "or", 18)
    H, R = 5.9, 1.65
    for i in range(16):
        t = 2 * pi * i / 16
        if i in (0, 15): continue  # ouverture de la porte
        o.tube([(R * cos(t), R * sin(t), 2.3), (R * cos(t), R * sin(t), H), (R * .92 * cos(t), R * .92 * sin(t), H + .75), (R * .6 * cos(t), R * .6 * sin(t), H + 1.35), (.15 * cos(t), .15 * sin(t), H + 1.65)], .055, "or", 4)
    for i in (0, 15):
        t = 2 * pi * i / 16
        o.tube([(R * cos(t), R * sin(t), 4.9), (R * cos(t), R * sin(t), H), (R * .92 * cos(t), R * .92 * sin(t), H + .75), (R * .6 * cos(t), R * .6 * sin(t), H + 1.35), (.15 * cos(t), .15 * sin(t), H + 1.65)], .055, "or", 4)
    for z in (3.5, 4.9, H): o.tube([(R * cos(2 * pi * i / 20), R * sin(2 * pi * i / 20), z) for i in range(20) if z != 3.5 or 1 < i < 18], .075, "or", 5, ferme=(z != 3.5))
    o.tour([(.3, H + 1.55), (.36, H + 1.7), (.12, H + 1.9)], (0, 0, 0), "or", 9)
    o.tube([(.34 * cos(a), 0, H + 2.2 + .34 * sin(a)) for a in [2 * pi * i / 12 for i in range(12)]], .08, "or", 5, ferme=True)
    # porte grande ouverte
    M = pose((1.6, .62, 0), (0, 0, 28))
    for x in (0, .45, .9, 1.35): o.tube([(x, 0, 2.55), (x, 0, 4.8)], .055, "or", 4, M=M)
    for z in (2.55, 3.6, 4.8): o.tube([(0, 0, z), (1.35, 0, z)], .06, "or", 4, M=M)
    for x, y, a in ((-.5, -.4, 20), (.4, -.6, 70)):  # plumes noires
        o.decoupe([(0, 0), (.14, .3), (.12, .75), (0, 1.0), (-.12, .7), (-.12, .25)], .03, (x, y, 2.36), "noir", (90, 0, a))
    for s in (-1, 1): b.tube([(s * .5, 0, 3.9), (s * .12, 0, H + 1.5)], .04, "or", 4)
    b.tour([(.1, -.62), (.1, .62)], (0, 0, 3.9), "bois", 6, (0, 90, 0))
    return [o, b]

def Gueridon():
    o = Objet("Gueridon")
    for a in (90, 210, 330):
        t = math.radians(a)
        o.tube([(.2 * cos(t), .2 * sin(t), 1.1), (.8 * cos(t), .8 * sin(t), .95), (1.3 * cos(t), 1.3 * sin(t), .35), (1.75 * cos(t), 1.75 * sin(t), .14)], [.3, .28, .22, .2], "bois", 7)
    o.tour([(.35, .7), (.42, .9), (.25, 1.15), (.5, 1.6), (.52, 2.0), (.25, 2.5), (.22, 2.9), (.45, 3.1), (.8, 3.2)], (0, 0, 0), "boisclair", 10)
    o.tour([(1.7, 3.2), (1.95, 3.25), (2.05, 3.4), (1.95, 3.5), (0, 3.52)], (0, 0, 0), "bois", 20)
    def napperon(u, v):
        a, r = 2 * pi * u, 1.55 * v
        x, y = r * cos(a) - .35, r * sin(a) - .55
        d = math.hypot(x, y); z = 3.56
        if d > 2.0: z -= (d - 2.0) * 2.2; x, y = x * 2.06 / d, y * 2.06 / d
        return (x, y, z)
    o.tissu(napperon, 20, 5, "ivoire", .03)
    o.tour([(.35, 0), (.62, .05), (.68, .1), (.3, .07)], (-.75, -.7, 3.58), "ivoire", 12)
    o.tour([(.18, 0), (.3, .08), (.4, .36), (.42, .42), (.36, .4), (.25, .15)], (-.75, -.7, 3.66), "ivoire", 12)
    o.tube([(-1.12, -.7, 4.0), (-1.38, -.7, 3.95), (-1.32, -.7, 3.78), (-1.05, -.7, 3.76)], .045, "ivoire", 5)
    o.tour([(.3, 0), (.34, .08), (.62, .35), (.66, .6), (.45, .92), (.3, 1.0), (.33, 1.04), (.2, 1.2), (.05, 1.26), (.1, 1.36), (0, 1.44)], (.65, .35, 3.55), "ivoire", 14)
    o.tube([(.15, .1, 3.95), (-.2, -.05, 4.1), (-.35, -.12, 4.45), (-.55, -.2, 4.62)], [.17, .13, .09, .07], "ivoire", 7)
    o.tube([(1.15, .55, 4.4), (1.6, .75, 4.45), (1.65, .77, 4.1), (1.25, .6, 3.85)], .06, "ivoire", 5)
    return [o]

def Applique():
    """Origine au mur (y = 0), centre de la plaque."""
    o, f = Objet("Applique"), Objet("AppliqueFlammes")
    o.boule((0, -.12, 0), (.85, .3, 1.25), "or", 14, 8)
    o.tour([(.5, 0), (.62, .1), (.45, .22), (.16, .3)], (0, -.35, -.1), "or", 12, (90, 0, 0))
    for s in (1, -1):
        for x, z, a, L in ((0, 1.6, 0, .75), (.42, 1.4, 32, .6), (-.42, 1.4, -32, .6), (.68, 1.0, 62, .45), (-.68, 1.0, -62, .45), (0, 2.3, 0, .55), (.25, 2.1, 25, .35), (-.25, 2.1, -25, .35)):
            o.boule((x, -.1, s * z), (.24, .13, L), "or", 7, 5, r=(0, s * a, 0))
        o.tube([(0, -.6, -.1), (s * .5, -1.0, -.5), (s * 1.1, -1.2, -.95), (s * 1.7, -1.2, -.8), (s * 1.95, -1.2, -.2), (s * 1.9, -1.2, .2)], [.12, .15, .15, .14, .12, .12], "or", 7)
        o.tube([(s * .5, -.9, -.45), (s * .75, -1.0, -.05), (s * 1.0, -1.05, -.2), (s * .85, -1.0, -.4)], [.1, .09, .07, .04], "or", 5)
        o.tour([(.15, 0), (.62, .1), (.66, .18), (.3, .22), (.22, .4), (.32, .55), (.28, .7)], (s * 1.9, -1.2, .1), "or", 11)
        o.bougie((s * 1.9, -1.2, .75), 1.35, .2, f)
        o.boule((s * 1.9, -1.2, -.02), (.07, .07, .22), "ivoire", 6, 5)
    return [o, f]

def Globe():
    o = Objet("Globe")
    for a in (45, 135, 225, 315):
        t = math.radians(a); x, y = 1.75 * cos(t), 1.75 * sin(t)
        o.pied_tourne((x, y, 0), 3.4, "bois", .25)
        o.tube([(x, y, .7), (0, 0, .7)], .12, "bois", 6)
    o.tour([(.25, .4), (.35, .6), (.3, .9), (.12, 1.1), (.1, 1.4)], (0, 0, 0), "bois", 9)
    n = 24
    vs, fs = [], []
    for (r, z) in ((2.25, 3.35), (2.25, 3.65), (1.72, 3.65), (1.72, 3.35)):
        vs += [(r * cos(2 * pi * i / n), r * sin(2 * pi * i / n), z) for i in range(n)]
    for k in range(4):
        for i in range(n): fs.append([k * n + i, k * n + (i + 1) % n, ((k + 1) % 4) * n + (i + 1) % n, ((k + 1) % 4) * n + i])
    o.ajouter(vs, fs, "boisclair")
    o.boule((0, 0, 3.55), (1.52, 1.52, 1.52), "carte", 20, 12, r=(0, 23, 0))
    o.tube([(1.68 * sin(a), 0, 3.55 + 1.68 * cos(a)) for a in [2 * pi * i / 28 for i in range(28)]], .1, "or", 6, ferme=True)
    o.boule((.72, 0, 5.18), (.14, .14, .24), "or", 7, 5, r=(0, 23, 0))
    return [o]

def PorteManteau():
    """Manteau et chapeau en haut : de loin, on dirait quelqu'un debout."""
    o = Objet("PorteManteau")
    for a in (45, 135, 225, 315):
        t = math.radians(a)
        o.tube([(.15 * cos(t), .15 * sin(t), 1.0), (.6 * cos(t), .6 * sin(t), .85), (1.05 * cos(t), 1.05 * sin(t), .3), (1.4 * cos(t), 1.4 * sin(t), .13)], [.2, .2, .17, .16], "bois", 6)
    o.tour([(.28, .7), (.2, 1.1), (.3, 1.4), (.18, 1.9), (.2, 3.2), (.3, 3.5), (.18, 3.8), (.18, 6.2), (.3, 6.5), (.2, 6.9), (.28, 7.6), (.16, 8.0), (.24, 8.3), (0, 8.55)], (0, 0, 0), "boisclair", 9)
    for i in range(6):
        t = 2 * pi * i / 6 + .3
        o.tube([(.15 * cos(t), .15 * sin(t), 7.0), (.7 * cos(t), .7 * sin(t), 6.9), (1.05 * cos(t), 1.05 * sin(t), 7.3), (.95 * cos(t), .95 * sin(t), 7.7)], [.1, .1, .09, .09], "bois", 5)
        o.boule((.95 * cos(t), .95 * sin(t), 7.75), (.13, .13, .13), "or", 6, 4)
    def manteau(u, v):
        a = 2 * pi * u
        l = (.55 + .95 * min(1, v * 6)) * (1 - .22 * math.exp(-((v - .45) / .14) ** 2)) + .28 * v
        p = .42 + .3 * min(1, v * 5) + .2 * v
        k = 1 + .09 * sin(a * 6) * v
        return (l * cos(a) * k, -.42 + p * sin(a) * k, 7.25 - v * 5.6 - .35 * abs(cos(a)) ** 3 * min(1, v * 4) - (.16 * sin(a * 9) if v > .97 else 0))
    o.tissu(manteau, 26, 14, "noir", .1)
    for s in (-1, 1):
        o.tube([(s * 1.35, -.45, 6.45), (s * 1.75, -.5, 5.2), (s * 1.8, -.65, 3.9), (s * 1.72, -.8, 3.1)], [.36, .38, .33, .34], "noir", 8)
        o.decoupe([(0, 0), (.62, -.2), (.55, -1.5), (.06, -2.1)], .1, (s * .06, -1.12, 6.95), "noir", (8, 0, 0) if s > 0 else (8, 0, 180))
        o.boule((s * .16, -1.38, 4.6), (.08, .05, .08), "or", 6, 4); o.boule((s * .16, -1.36, 4.0), (.08, .05, .08), "or", 6, 4)
    # haut-de-forme posé sur le sommet
    o.tour([(1.05, 0), (1.12, .06), (1.02, .12), (.66, .14), (.62, .7), (.72, 1.45), (.66, 1.5), (0, 1.48)], (0, -.1, 8.3), "noir", 16, (6, 5, 0), (1, 1.12, 1))
    o.tour([(.665, .16), (.67, .42)], (0, -.1, 8.3), "velours", 16, (6, 5, 0), (1.01, 1.13, 1))
    return [o]

def Cadres():
    """Au mur : dos à y = 0, centre du groupe à l'origine."""
    o = Objet("Cadres")
    def cadre(x, z, w, h, motif, rond, inc=0):
        M = pose((x, -.18, z), (0, inc, 0))
        if rond:
            o.tube([(w / 2 * cos(a), 0, h / 2 * sin(a)) for a in [2 * pi * i / 24 for i in range(24)]], .24, "or", 6, M=M, ferme=True)
            for i in range(12):
                a = 2 * pi * i / 12
                o.ajouter(*perle((w / 2 + .1) * cos(a), (h / 2 + .1) * sin(a)), "or", M, True)
            o.image((0, -.04, 0), w, h, motif, M=M, rond=True)
        else:
            for s in (-1, 1):
                o.boite((s * w / 2, 0, 0), (.46, .36, h + .46), "or", arrondi=.12, M=M); o.boite((0, 0, s * h / 2), (w + .46, .36, .46), "or", arrondi=.12, M=M)
                for t in (-1, 1): o.ajouter(*perle(s * w / 2, t * h / 2, .3), "or", M, True)
            o.image((0, -.04, 0), w, h, motif, M=M)
        o.boite((0, .1, 0), (w * .8, .12, h * .8), "bois", arrondi=0, M=M)
        o.boule((x, -.3, z + h / 2 + .32), (.4, .16, .22), "or", 8, 5)
    cadre(-.1, 2.6, 2.7, 3.6, "portrait1", True); cadre(3.1, 1.9, 2.1, 2.9, "portrait2", False, 5)
    cadre(-3.2, .9, 2.3, 3.1, "portrait4", True); cadre(-.1, -2.1, 2.7, 3.6, "portrait3", False); cadre(3.0, -1.6, 1.6, 2.2, "jute", True)
    return [o]

def perle(x, z, r=.17):
    vs = [(x + r, 0, z), (x - r, 0, z), (x, 0, z + r), (x, 0, z - r), (x, -r * 1.6, z), (x, r, z)]
    return vs, [[0, 2, 4], [2, 1, 4], [1, 3, 4], [3, 0, 4], [2, 0, 5], [1, 2, 5], [3, 1, 5], [0, 3, 5]]

def Tapisserie():
    """Au mur : dos à y = 0, la tringle en haut à z = 0."""
    o = Objet("Tapisserie")
    o.tube([(-4.1, -.45, 0), (4.1, -.45, 0)], .17, "or", 8)
    for s in (-1, 1):
        o.boule((s * 4.35, -.45, 0), (.4, .26, .26), "or", 8, 5); o.tube([(s * 3.6, 0, 0), (s * 3.6, -.45, 0)], .1, "or", 5)
    for x in (-2.9, 0, 2.9): o.boite((x, -.45, -.1), (1.1, .5, .8), "velours", arrondi=.1)
    def bas(u): return 12.2 - 1.6 * abs(u - .5) * 2 + (.9 if .3 < u < .36 else 0) * -1 + .15 * sin(u * 40)
    def toile(u, v): return (-3.4 + 6.8 * u, -.42 + .13 * sin(u * 13) * (.3 + v) + .06 * sin(v * 9), -.35 - v * bas(u))
    o.tissu(toile, 24, 14, "lion", .08, uv=lambda u, v: (u, 1 - v))
    for i in range(22):
        u = (i + .5) / 22; p = toile(u, 1)
        o.boite((p[0], p[1], p[2] - .22), (.11, .08, o.alea.uniform(.35, .75)), "or", arrondi=0)
    return [o]

def Paravent():
    o = Objet("Paravent")
    w, h = 2.9, 8.2
    x, y = -4.0, .7
    for i, a in enumerate((-26, 26, -26)):
        M = pose((x, y, 0), (0, 0, a))
        for s in (0, 1): o.boite((s * w, 0, h / 2), (.3, .3, h), "bois", arrondi=.06, M=M, ech=8)
        for z in (.75, h - .35): o.boite((w / 2, 0, z), (w, .26, .4), "bois", arrondi=.06, M=M)
        o.decoupe([(0, 0), (w, 0), (w * .93, .3), (w * .7, .5), (w * .5, .85), (w * .3, .5), (w * .07, .3)], .28, (0, 0, h - .2), "bois", M=M)
        o.decoupe([(.1, 0), (.7, -.35), (w / 2, -.12), (w - .7, -.35), (w - .1, 0)], .2, (0, 0, .6), "bois", M=M)
        o.boite((w / 2, .03, h / 2 + .2), (w - .3, .05, h - 1.5), "ivoire", arrondi=0, M=M)
        o.image((w / 2, -.06, h / 2 + .2), w - .3, h - 1.5, "paravent%d" % (i + 1), M=M)
        x += w * cos(math.radians(a)); y += w * sin(math.radians(a))
    return [o]

# ==================== Planche 3 : chambre d'enfant et réserve ====================
def Coiffeuse():
    o = Objet("Coiffeuse")
    for s in (-1, 1):
        o.pied_galbe(s * 2.9, -1.0, 2.9, "bois", .3, s, -1); o.pied_galbe(s * 2.9, 1.0, 2.9, "bois", .3, s, 1)
        o.boite((s * 2.1, 0, 3.0), (2.1, 2.5, 1.2), "bois", arrondi=.08)
        o.boite((s * 2.1, -1.3, 3.0), (1.6, .12, .72), "boisclair", arrondi=.05); o.tube([(s * 2.1 - .25, -1.4, 3.05), (s * 2.1, -1.48, 2.92), (s * 2.1 + .25, -1.4, 3.05)], .05, "or", 5)
    o.boite((0, 0, 3.3), (2.4, 2.4, .6), "bois", arrondi=.05)
    o.boite((0, 0, 3.7), (6.9, 2.9, .28), "boisclair", arrondi=.1, ech=8)
    # miroir ovale
    M = pose((0, .8, 6.3), (-7, 0, 0))
    o.boule((0, .82, 6.3), (1.45, .1, 2.0), "bois", 18, 6, r=(-7, 0, 0))
    o.image((0, -.13, 0), 2.7, 3.8, "miroir", M=M, rond=True, seg=24)
    o.tube([(1.42 * cos(a), 0, 1.97 * sin(a)) for a in [2 * pi * i / 28 for i in range(28)]], .17, "or", 7, M=M, ferme=True)
    for x, z, k in ((0, 8.4, .42), (-.45, 8.25, .3), (.45, 8.25, .3)): o.boule((x, .55, z), (k * .8, .16, k), "or", 8, 5)
    for s in (-1, 1):
        o.tube([(s * 2.5, .8, 3.85), (s * 2.2, .8, 4.4), (s * 1.75, .8, 5.0), (s * 1.95, .8, 5.9), (s * 1.55, .8, 6.3)], [.24, .18, .17, .15, .14], "boisclair", 7)
        o.tour([(.3, -.1), (.36, 0), (.3, .1)], (s * 2.3, .8, 4.15), "boisclair", 9, (90, 0, 0))
    # brosse et parfums
    o.boule((-1.9, -.7, 3.98), (.62, .32, .13), "boisclair", 10, 5, r=(0, 0, 20)); o.tube([(-1.35, -.5, 3.95), (-.6, -.25, 3.93)], [.12, .09], "boisclair", 6)
    for x, k, m in ((.9, 1, "ambre"), (1.6, 1.35, "verre"), (2.2, .95, "ambre")):
        o.tour([(.2 * k, 0), (.32 * k, .15 * k), (.3 * k, .5 * k), (.1 * k, .65 * k), (.1 * k, .8 * k)], (x, -.2, 3.84), m, 9); o.boule((x, -.2, 3.84 + .92 * k), (.11 * k, .11 * k, .15 * k), "or", 7, 5)
    # tabouret
    for a in (45, 135, 225, 315):
        t = math.radians(a); o.pied_galbe(.75 * cos(t) + .6, .75 * sin(t) - 2.9, 1.9, "bois", .2, cos(t), sin(t))
    o.tour([(1.05, 1.7), (1.15, 1.8), (1.1, 2.0)], (.6, -2.9, 0), "boisclair", 14); o.boule((.6, -2.9, 2.05), (1.15, 1.15, .38), "velours", 14, 6); o.boule((.6, -2.9, 2.42), (.1, .1, .06), "or", 6, 4)
    return [o]

def Berceau():
    o = Objet("Berceau")
    for s in (-1, 1):  # patins : le berceau bascule d'un côté à l'autre (axe x)
        o.tube([(s * 2.4, -2.1 + 4.2 * t, .2 + 1.0 * (2 * t - 1) ** 2) for t in [i / 10 for i in range(11)]], .18, "bois", 6)
        for y in (-1.25, 1.25): o.pied_tourne((s * 2.4, y, .35), 4.3 if s > 0 else 4.7, "boisclair", .2); o.boule((s * 2.4, y, 4.85 if s > 0 else 5.25), (.24, .24, .24), "boisclair", 8, 5)
        k = .5 if s > 0 else .9
        c = [(-1.2, 1.5), (-1.2, 3.8), (-.7, 4.0 + k * .4), (0, 4.0 + k), (.7, 4.0 + k * .4), (1.2, 3.8), (1.2, 1.5)]
        o.decoupe(c, .18, (s * 2.4, 0, 0), "bois", (0, 0, 90))
    for y in (-1.25, 1.25):
        for z in (1.6, 3.7): o.boite((0, y, z), (4.8, .2, .26), "bois", arrondi=.05)
        for i in range(8): o.tube([(-1.9 + i * .54, y, 1.6), (-1.9 + i * .54, y, 3.7)], .08, "boisclair", 5)
    o.boite((0, 0, 1.6), (4.7, 2.4, .2), "bois", arrondi=0); o.coussin((0, 0, 2.05), (4.6, 2.3, .8), "ivoire")
    o.coussin((-1.6, 0, 2.65), (1.2, 1.9, .55), "ivoire", (0, -10, 0))
    def couv(u, v): return (-.7 + 2.9 * u, -1.1 + 2.2 * v, 2.62 + .13 * sin(u * 11) * cos(v * 7) + (.25 if u < .15 else 0))
    o.tissu(couv, 12, 9, "velours", .14)
    # flèche et voile de dentelle
    o.tube([(-2.75, 0, 1.2), (-2.75, 0, 8.4)], [.2, .15], "bois", 7); o.tube([(-2.95, 0, 8.3), (-.2, 0, 8.3)], .14, "bois", 7)
    o.boule((-2.75, 0, 8.6), (.24, .24, .24), "boisclair", 8, 5); o.boule((-.1, 0, 8.3), (.22, .22, .22), "boisclair", 8, 5)
    for s in (-1, 1):
        def voile(u, v): return (-2.5 + u * (2.0 + .9 * v) - v * .35, s * (.12 + 1.75 * v ** .8 + .13 * sin(u * 22) * v), 8.38 - v * (5.2 + .5 * sin(u * 5)))
        o.tissu(voile, 20, 10, "ivoire", .05)
    return [o]

def MaisonPoupee():
    o, f = Objet("MaisonPoupee"), Objet("MaisonPoupeeFlammes")
    o.boite((0, 0, .2), (6.6, 3.6, .4), "bois", arrondi=.08)
    W, D = 5.6, 2.8
    for s in (-1, 1): o.boite((s * W / 2, 0, 2.4), (.16, D, 4.1), "ivoire", arrondi=0)
    o.boite((0, D / 2, 2.4), (W, .14, 4.1), "ivoire", arrondi=0)
    o.image((0, D / 2 - .09, 1.4), W - .1, 1.95, "pieces2"); o.image((0, D / 2 - .09, 3.4), W - .1, 1.95, "pieces1")
    for z in (.45, 2.4, 4.4): o.boite((0, 0, z), (W + .1, D, .14), "boisclair", arrondi=0)
    for x in (-.9, .95): o.boite((x, .1, 2.4), (.1, D - .3, 4), "papier", arrondi=0)
    # petits meubles
    o.boite((-1.9, .3, .85), (1.0, .7, .5), "bois", arrondi=.05); o.boite((1.9, .5, .8), (1.1, .8, .4), "velours", arrondi=.05); o.boite((0, .8, .95), (.6, .4, .9), "boisclair", arrondi=.03)
    o.boite((1.9, .4, 2.75), (1.3, .8, .4), "bois", arrondi=.04); o.boite((1.95, .4, 3.0), (1.2, .75, .18), "ivoire", arrondi=.05); o.boite((-1.8, .8, 3.0), (.5, .4, 1.1), "boisclair", arrondi=.03); o.boite((0, 0, 2.7), (.5, .5, .4), "vert", arrondi=.03)
    # toit, lucarne, cheminée cassée
    for s in (-1, 1): o.boite((0, s * .83, 5.35), (W + .8, .16, 2.55), "toit", (s * 42, 0, 0), 0, ech=6)
    for s in (-1, 1): o.ajouter([(s * W / 2, -1.55, 4.45), (s * W / 2, 1.55, 4.45), (s * W / 2, 0, 6.15), (s * (W / 2 - .12), -1.55, 4.45), (s * (W / 2 - .12), 1.55, 4.45), (s * (W / 2 - .12), 0, 6.15)], [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], "ivoire")
    o.boite((0, 0, 6.22), (W + .9, .2, .16), "noir", arrondi=0)
    o.decoupe([(-.8, 0), (.8, 0), (.8, .5), (0, 1.35), (-.8, .5)], 1.0, (0, -1.35, 4.5), "ivoire"); o.image((0, -1.86, 5.0), .5, .7, "vitre")
    for s in (-1, 1): o.boite((s * .48, -1.4, 5.5), (1.4, 1.2, .1), "toit", (0, s * 43, 0), 0)
    for x, y in ((-1.9, -1.0), (1.8, -.75)): o.decoupe([(-.4, -.2), (.1, -.35), (.45, 0), (.2, .35), (-.2, .2)], .06, (x, y - .07, 5.3), "noir", (-48, 0, 0))
    o.boite((1.8, .55, 6.3), (.7, .6, 1.5), "brique", arrondi=.03, ech=3); o.boite((1.65, .55, 7.15), (.3, .5, .4), "brique", (0, 12, 0), .03, ech=3); o.boite((2.0, .4, 7.05), (.25, .25, .2), "brique", (0, 30, 20), .02, ech=3)
    for s in (-1, 1): o.tour([(.1, 0), (.12, .2), (.03, .7), (0, .8)], (s * 3.1, 0, 6.2), "bois", 6)
    # fenêtre éclairée, sur le côté et dans une pièce
    f.boite((2.89, -.3, 1.5), (.06, .7, .95), "flamme", arrondi=0); f.boite((-2.1, D / 2 - .13, 3.6), (.45, .05, .6), "flamme", arrondi=0)
    o.boite((2.93, -.3, 1.5), (.05, .07, .95), "bois", arrondi=0); o.boite((2.93, -.3, 1.5), (.05, .7, .07), "bois", arrondi=0)
    return [o, f]

def EtagereBocaux():
    """Au mur : dos à y = 0, bas à z = 0."""
    o = Objet("EtagereBocaux")
    def bocal(x, z, r, h, contenu, plein=.65):
        o.tour([(r * .9, 0), (r, .08), (r, h * .78), (r * .62, h * .92), (r * .62, h)], (x, -.85, z), "verre", 10)
        o.tour([(r * 1.03, .1), (r * 1.03, h * .78 * plein)], (x, -.85, z), contenu, 10)
        o.tour([(r * .7, h - .04), (r * .74, h + .2), (0, h + .22)], (x, -.85, z), "jute", 9)
    lignes = [(0.6, [(-2.5, .42, 1.3, "vert"), (-1.4, .4, 1.4, "ambre"), (-.45, .28, .85, "velours")]),
              (3.4, [(-2.5, .45, 1.5, "jute"), (-1.3, .38, 1.1, "bois"), (-.2, .34, 1.25, "feuille"), (1.0, .42, 1.55, "ambre")]),
              (6.2, [(-2.4, .48, 1.7, "vert"), (-1.2, .34, 1.1, "ivoire"), (0, .3, 1.35, "bois"), (1.2, .45, 1.65, "feuille")])]
    for z, pots in lignes:
        o.boite((0, -.85, z), (7.2, 1.7, .24), "bois", arrondi=.06, ech=8)
        for s in (-1, 1): o.decoupe([(0, 0), (-1.4, 0), (-1.2, -.35), (-.5, -.5), (-.35, -1.1), (0, -1.2)], .3, (s * 2.9, 0, z - .1), "bois", (0, 0, 90))
        for x, r, h, m in pots: bocal(x, z + .12, r, h, m)
    o.tour([(.3, 0), (.35, .1), (.6, .5), (.65, .7), (.52, .68), (.3, .3)], (1.6, -.85, .72), "pierre", 12); o.tube([(1.55, -.85, 1.05), (2.2, -.7, 1.95)], [.17, .12], "pierre", 7)
    return [o]

def TonneauSacs():
    o = Objet("TonneauSacs")
    def r(z): return 1.45 + .42 * (1 - ((z - 2.4) / 2.4) ** 2)
    o.tour([(r(z), z) for z in (0, .5, 1.2, 1.9, 2.4, 2.9, 3.6, 4.3, 4.8)] + [(1.3, 4.8), (1.28, 4.62), (0, 4.62)], (-.9, .3, 0), "boisclair", 16, facettes=True)
    for z in (.45, 1.5, 3.3, 4.35): o.tour([(r(z - .15) + .05, z - .15), (r(z) + .08, z), (r(z + .15) + .05, z + .15)], (-.9, .3, 0), "fer", 16)
    def sac(c, k, rr):
        o.tour([(.9 * k, 0), (1.15 * k, .3 * k), (1.15 * k, .9 * k), (.95 * k, 1.6 * k), (.35 * k, 2.15 * k), (.28 * k, 2.25 * k), (.55 * k, 2.6 * k), (.5 * k, 2.62 * k), (.2 * k, 2.3 * k)], c, "jute", 12, rr)
        return
    sac((1.75, .5, 0), 1.15, (0, 4, 0)); o.tour([(.4, -.08), (.42, 0), (.4, .08)], (1.92, .5, 2.55), "bois", 9, (0, 4, 0))
    o.boule((1.6, -1.35, .62), (1.25, .85, .62), "jute", 12, 7, .25, (0, 0, -12)); o.tour([(.5, 0), (.72, .35), (.62, .4)], (.55, -1.25, .55), "jute", 11, (0, -88, -10))
    for x, y, z, k in ((.35, -1.3, .32, .32), (-.1, -1.55, .24, .3), (.05, -1.05, .26, .28), (-.55, -1.35, .22, .26), (.3, -1.75, .22, .25), (.6, -1.2, .62, .28)): o.boule((x, y, z), (k * 1.25, k, k * .85), "boisclair", 8, 6, .2, (0, 0, x * 90))
    return [o]

def PanierLinge():
    o = Objet("PanierLinge")
    o.tour([(1.35, 0), (1.45, .1), (1.75, 1.6), (1.95, 3.0), (2.05, 3.05), (2.05, 3.3), (1.85, 3.3), (1.75, 2.7)], (0, 0, 0), "osier", 20)
    o.tube([(2.0 * cos(a), 2.0 * sin(a), 3.25) for a in [2 * pi * i / 20 for i in range(20)]], .15, "osier", 6, ferme=True)
    for s in (-1, 1): o.tube([(s * 1.95, -.55, 3.2), (s * 2.25, -.45, 3.9), (s * 2.3, 0, 4.15), (s * 2.25, .45, 3.9), (s * 1.95, .55, 3.2)], .14, "osier", 6)
    for x, y, z, k in ((-.7, .3, 3.3, 1.1), (.6, .5, 3.35, 1.15), (0, -.6, 3.3, 1.1), (.1, .2, 3.8, .95)): o.boule((x, y, z), (k, k * .85, k * .5), "ivoire", 12, 7, .55, (0, 0, x * 80))
    def drap(u, v):
        larg = 1.0 + .9 * max(0, v - .7) * 3
        a = -.95
        r = 1.2 + .95 * min(1, v / .25) if v < .25 else 2.2 + .15 * (v - .25)
        z = 3.75 - .25 * v / .25 if v < .25 else 3.5 - (v - .25) * 5.2
        if z < .08: r += (.08 - z) * 1.1; z = .08 + .1 * abs(sin(u * 9 + v * 11))
        t = (u - .5) * larg
        x, y = r * cos(a) - t * sin(a), r * sin(a) + t * cos(a)
        return (x + .1 * sin(u * 16) * cos(a), y + .12 * sin(u * 16) * sin(a), z)
    o.tissu(drap, 12, 20, "ivoire", .09)
    return [o]

def PlanteMorte():
    o = Objet("PlanteMorte")
    for a in (45, 135, 225, 315):
        t = math.radians(a); o.pied_galbe(.75 * cos(t), .75 * sin(t), 1.8, "bois", .2, cos(t), sin(t))
    o.boite((0, 0, 1.9), (2.1, 2.1, .25), "bois", arrondi=.06); o.tube([(-.7, -.7, .7), (.7, .7, .7)], .08, "bois", 5); o.tube([(.7, -.7, .7), (-.7, .7, .7)], .08, "bois", 5)
    o.tour([(.65, 2.0), (.95, 2.3), (1.2, 2.9), (1.18, 3.3)], (0, 0, 0), "ivoire", 14); o.tour([(1.18, 3.3), (1.0, 3.7), (1.2, 3.85), (1.2, 4.0), (1.0, 4.0), (.95, 3.75), (0, 3.7)], (0, 0, 0), "velours", 14)
    o.tube([(.3, -1.12, 2.5), (.15, -1.22, 2.9), (.4, -1.2, 3.2), (.25, -1.12, 3.6)], .025, "noir", 4)
    for i in range(9):  # palmes sèches qui retombent
        a = 2 * pi * i / 9 + .3; L = o.alea.uniform(2.4, 3.6); H = o.alea.uniform(2.6, 4.8)
        P = [Vector((cos(a) * L * t ** 1.4, sin(a) * L * t ** 1.4, 3.7 + H * (1.55 * t - .95 * t ** 2.6))) for t in [k / 9 for k in range(10)]]
        o.tube(P, [.09 - .006 * k for k in range(10)], "feuille", 4)
        cote = Vector((-sin(a), cos(a), 0))
        for k in range(3, 10):
            for s in (-1, 1):
                l = .95 * (1 - abs(k - 6) * .1) * o.alea.uniform(.7, 1.1)
                d = cote * s * .8 + (P[k] - P[k - 1]).normalized() * .5 + Vector((0, 0, -.55))
                p, q = P[k], P[k] + d * l
                m = (p + q) / 2 + Vector((0, 0, .1)); e = (P[k] - P[k - 1]).normalized() * .13
                o.ajouter([p, m + e, q, m - e, m + Vector((0, 0, .035)), m - Vector((0, 0, .035))], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [1, 0, 5], [2, 1, 5], [3, 2, 5], [0, 3, 5]], "feuille")
    return [o]

def LampeHuile():
    o, f = Objet("LampeHuile"), Objet("LampeHuileFlammes")
    def linge(u, v):
        x, y = -1.35 + 2.7 * u, -1.2 + 2.4 * v
        return (x + .1 * sin(v * 9), y + .1 * sin(u * 8), .06 + .05 * abs(sin(u * 7 + v * 5)))
    o.tissu(linge, 8, 8, "ivoire", .06)
    o.tour([(.95, .1), (1.0, .2), (.85, .4), (.8, .55), (.45, .75), (.3, .95), (.42, 1.1), (.62, 1.3), (.6, 1.55), (.4, 1.7), (.5, 1.78), (.5, 1.95), (.32, 2.05)], (0, 0, 0), "or", 14)
    for i in range(8): a = 2 * pi * i / 8; o.tube([(.48 * cos(a), .48 * sin(a), 1.9), (.55 * cos(a), .55 * sin(a), 2.2)], [.07, .03], "or", 4)
    o.tube([(.45, 0, 1.6), (1.0, 0, 1.62)], .06, "or", 5); o.tour([(.17, -.05), (.17, .05)], (1.05, 0, 1.62), "or", 9, (0, 90, 0))
    f.flamme((0, 0, 2.15), .85)
    v = Objet("LampeHuileVerre")
    v.tour([(.36, 2.0), (.72, 2.5), (.75, 2.9), (.5, 3.5), (.38, 3.9), (.4, 4.7)], (0, 0, 0), "verre", 14)
    v.tour([(.41, 4.62), (.44, 4.68), (.41, 4.74)], (0, 0, 0), "verre", 14)
    return [o, f, v]

def Gravats():
    o = Objet("Gravats")
    for c, L, r in (((0, .5, .35), 7, (0, 3, 12)), ((-.4, -.3, .75), 7.6, (0, -7, -28)), ((.8, -.2, 1.0), 7.2, (0, 6, 34)), ((-1.2, .9, .3), 5.2, (0, 0, -8)), ((1.5, -1.2, .2), 4.6, (0, 0, 5))):
        n = 5; h = .42  # bouts cassés en dents
        g = [(-L / 2 - o.alea.uniform(0, .5), -h + 2 * h * i / n) for i in range(n + 1)]; d = [(L / 2 + o.alea.uniform(0, .5), h - 2 * h * i / n) for i in range(n + 1)]
        o.decoupe(d + g, .22, c, o.alea.choice(["bois", "boisclair"]), (r[0] + 90, r[1], r[2]), ech=8)
    for i in range(13):
        a, d, k = o.alea.uniform(0, 6.28), o.alea.uniform(.8, 3.8), o.alea.uniform(.16, .5)
        o.boule((d * cos(a), d * sin(a) * .7, k * .5), (k * 1.3, k, k * .8), "pierre", 6, 4, .9, (a * 40, 0, a * 57))
    for x, y, k in ((-.9, 1.5, 1.15), (.4, 1.6, .85)): o.boule((x, y, k * .6), (k * 1.2, k * .8, k), "pierre", 7, 5, .8)
    def lambeau(u, v): return (.5 + 1.9 * u + 1.1 * v, -.5 - 2.4 * v + .4 * u, 1.35 - 1.1 * v ** 1.3 + .22 * sin(v * 7) + (.35 * (1 - v * 6) if v < .17 else 0))
    o.tissu(lambeau, 6, 12, "papier", .06)
    return [o]

def Rideaux(): return [rideau("RideauGauche", -1, True), rideau("RideauDroit", 1, False)]

MODELES = [Cheminee, Canape, Fauteuil, TableManger, Chaise, Bibliotheque, Secretaire, Fenetre, Rideaux, FauteuilBascule,
           PileLivres, CageOiseaux, Gueridon, Applique, Globe, PorteManteau, Cadres, Tapisserie, Paravent,
           Coiffeuse, Berceau, MaisonPoupee, EtagereBocaux, TonneauSacs, PanierLinge, PlanteMorte, LampeHuile, Gravats]

def materiau(nom, lumiere):
    m = bpy.data.materials.get(nom) or bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    sortie, b, t = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfPrincipled"), nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(str(ATLAS), check_existing=True); t.image.reload()
    nt.links.new(t.outputs[0], b.inputs["Base Color"]); nt.links.new(b.outputs[0], sortie.inputs[0])
    b.inputs["Roughness"].default_value = .85
    if lumiere: nt.links.new(t.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 3
    return m

def construire():
    ancienne = bpy.data.collections.get("Decor")
    if ancienne:  # seulement ce que ce script a posé
        for ob in list(ancienne.objects):
            me = ob.data; bpy.data.objects.remove(ob); 
            if me and me.users == 0: bpy.data.meshes.remove(me)
        col = ancienne
    else:
        col = bpy.data.collections.new("Decor"); bpy.context.scene.collection.children.link(col)
    mat, feu = materiau("Decor", False), materiau("DecorFlammes", True)
    bilan = {}
    for i, fab in enumerate(MODELES):
        for o in fab():
            ob = o.fin(col, feu if o.nom.endswith("Flammes") else mat)
            ob.location = ((i % 7) * 22, (i // 7) * 26, 0)
            d = ob.dimensions
            bilan[ob.name] = [len(ob.data.polygons), round(d.x, 1), round(d.y, 1), round(d.z, 1)]
    return bilan
