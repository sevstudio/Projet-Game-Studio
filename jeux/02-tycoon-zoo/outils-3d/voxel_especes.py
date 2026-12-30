"""
Rôle    : les formes des dix espèces et de leurs œufs (lu par voxel.py, qui fournit la grille « v »).
          Coordonnées en voxels : X largeur (+X = gauche), -Y devant, Z haut.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math

G = (1, -1)  # les deux côtés (gauche +X, droite -X)


# ------------------------------------------------------------------ petits outils communs
def oeil(v, x, k, iris="noir", l=5, h=6, partie="tete", relief=0, bord=None):
    """Grand œil brillant ; x = distance du bord intérieur à l'axe, k = rangée du haut."""
    lignes = []
    for r in range(h):
        ligne = ""
        for n in range(l):
            coin = (r in (0, h - 1)) and (n in (0, l - 1))
            c = "n"
            if iris != "noir" and not (0 < n < l - 1 and 1 < r < h - 1):
                c = "i"
            if (1 <= n <= 2 and 1 <= r <= 2) if l > 4 else (n == 1 and r == 1):
                c = "b"
            if n == l - 2 and r == h - 2:
                c = "b"
            ligne += "." if coin else c
        lignes.append(ligne)
    cle = {"n": "noir", "b": "blanc", "i": iris}
    for i0 in (x, -x - l):
        if bord:
            v.motif(partie, i0 - 1, k + 1, ["o" * (l + 2)] * (h + 2), {"o": bord}, relief=relief)
        v.motif(partie, i0, k, lignes, cle, relief=relief)


def joues(v, x, k, partie="tete"):
    for i0 in (x, -x - 3):
        v.motif(partie, i0, k, ["jjj", "jjj"], {"j": "joue"})


def pattes(v, x, yav, yar, haut, rx, coul, pied, avant=1.5, griffes=None, bracelet=None):
    """patte1 avant gauche, 2 avant droite, 3 arrière gauche, 4 arrière droite."""
    for n, (s, y) in enumerate(((1, yav), (-1, yav), (1, yar), (-1, yar)), 1):
        p = f"patte{n}"
        v.box(p, (s * x - rx, y - rx, 0), (s * x + rx, y + rx, haut), coul, dessous=True)
        v.box(p, (s * x - rx - 0.5, y - rx - avant, 0), (s * x + rx + 0.5, y + rx, 2), pied, dessous=True)
        if griffes:
            for dx in (-rx + 0.5, 0, rx - 0.5):
                v.box(p, (s * x + dx - 0.5, y - rx - avant - 1, 0), (s * x + dx + 0.5, y - rx - avant, 1), griffes)
        if bracelet:
            v.box(p, (s * x - rx - 0.5, y - rx - 0.5, 3), (s * x + rx + 0.5, y + rx + 0.5, 5), bracelet)


def chaine(v, partie, pts, coul, **kw):
    """Suite de cônes : pts = [(x, y, z, rayon), ...]."""
    for a, b in zip(pts, pts[1:]):
        v.seg(partie, a[:3], b[:3], a[3], b[3], coul, **kw)


def anneau(v, partie, c, r, ep, coul, **kw):
    """Collier / auréole horizontal."""
    def test(x, y, z):
        d = math.hypot((x - c[0]) / r[0], (y - c[1]) / r[1])
        return abs(d - 1) * min(r) <= ep and abs(z - c[2]) <= ep
    v.forme(partie, (c[0] - r[0] - ep, c[1] - r[1] - ep, c[2] - ep), (c[0] + r[0] + ep, c[1] + r[1] + ep, c[2] + ep), test, coul, **kw)


def couronne(v, partie, y, z, l, gemme="cyan"):
    v.box(partie, (-l, y - 2, z), (l, y + 2, z + 2), "or")
    for x, h in ((-l + 1, 3), (0, 4), (l - 1, 3)):
        v.box(partie, (x - 1, y - 2, z + 2), (x + 1, y, z + 2 + h), "or")
        v.box(partie, (x - 1, y - 2, z + 2 + h), (x + 1, y, z + 3 + h), "jaunec")
    v.box(partie, (-1, y - 3, z), (1, y - 2, z + 2), gemme)


# ================================================================== Monde 1
def poussin(v):
    v.ell("corps", (0, 1, 9), (8.5, 8, 7), "jaune")
    v.tache((0, -6, 7), (6, 5, 5), "creme", parties={"corps"})
    for s, n in ((1, 1), (-1, 2)):
        p = f"patte{n}"
        v.box(p, (s * 3 - 1, -1, 0), (s * 3 + 1, 1, 4), "orange", dessous=True)
        v.box(p, (s * 3 - 2, -5, 0), (s * 3 + 2, 1, 1), "orange", dessous=True)
    # pattes arrière : ergots, pour garder les quatre parties animables
    for s, n in ((1, 3), (-1, 4)):
        v.box(f"patte{n}", (s * 3 - 1.5, 1, 0), (s * 3 + 1.5, 5, 1), "orange", dessous=True)
        v.box(f"patte{n}", (s * 3 - 1, 1, 0), (s * 3 + 1, 3, 3), "orange", dessous=True)
    v.ell("tete", (0, -1, 19), (8, 7, 7), "jaune")
    # chapeau : un morceau de coquille au bord en dents de scie
    v.ell("tete", (1.5, 0, 24), (6.5, 6, 5), "neige", p=2.1)
    for (i, j, k), c in list(v.c.items()):
        if c[1] == "neige" and k < 23 + (1 if (i + j) % 4 < 2 else 0):
            c[1] = "jaune"
    v.seg("tete", (-4, -1, 24), (-7, -1, 29), 1.6, 0.7, "jaunec")
    v.seg("tete", (-3, -1, 25), (-3, -1, 30), 1.2, 0.7, "orange")
    v.box("tete", (-3, -10, 15), (3, -6, 17), "orange")
    v.box("tete", (-2, -9, 13), (2, -6, 15), "orange")
    v.box("tete", (-1, -11, 15), (1, -10, 16), "orange")
    oeil(v, 2, 21, l=4, h=5)
    joues(v, 4, 16)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.ell(n, (s * 9, 1.5, 10), (2.2, 5, 4), "jaunec")
        for j, (y, z) in enumerate(((2, 6), (4.5, 7), (6.5, 9))):
            v.seg(n, (s * 9, y, z + 2), (s * 10, y + 2, z - 1), 1.3, 0.8, "jaune")
    for x in (-3, 0, 3):
        v.seg("queue", (x * 0.5, 7, 9), (x, 11, 14), 1.6, 0.8, "jaunec")


def grenouille(v):
    v.ell("corps", (0, 2, 8), (10, 9, 6.5), "vert")
    v.tache((0, -5, 5), (7.5, 6, 5.5), "vertc", parties={"corps"})
    for c in ((-5, 4, 14), (4, 7, 13), (6, -1, 13), (-7, -1, 11), (0, 3, 15)):
        v.tache(c, (2.6, 2.6, 2.6), "vertf", parties={"corps"})
    v.ell("tete", (0, -3, 15), (10.5, 7.5, 5.5), "vert", p=2.6)
    v.tache((0, -10, 11), (10, 7, 2.6), "vertc", parties={"tete"})
    for s in G:
        v.ell("tete", (s * 6, -4, 20), (4.6, 4.2, 4.6), "vert")
    oeil(v, 3, 23, l=6, h=6, bord="jaunec")
    v.motif("tete", -7, 15, ["n............n", ".nnnnnnnnnnnn."], {"n": "noir"})
    v.motif("tete", -2, 17, ["n..n"], {"n": "vertf"})
    joues(v, 7, 16)
    # fleur de nénuphar sur la tête
    for x, y in ((-2.5, -1), (2.5, -1), (0, 1.5), (0, -3.5)):
        v.ell("tete", (x, y - 0, 21.5), (2.2, 2.2, 1.3), "rose")
    v.ell("tete", (0, -1, 22.5), (1.5, 1.5, 1.5), "jaune")
    anneau(v, "corps", (0, -1, 10.5), (9.6, 8), 0.8, "vertf", dessous=True)
    for n, s in ((1, 1), (2, -1)):
        p = f"patte{n}"
        v.seg(p, (s * 7, -5, 8), (s * 8, -8, 1), 2.3, 1.8, "vert", dessous=True)
        for dx in (-2.5, 0, 2.5):
            v.seg(p, (s * 8, -8, 0.6), (s * 8 + dx, -11, 0.6), 1, 0.9, "vertc", dessous=True)
    for n, s in ((3, 1), (4, -1)):
        p = f"patte{n}"
        v.ell(p, (s * 10.5, 5, 6.5), (3.6, 6, 5), "vert")
        v.tache((s * 13, 6, 9), (3, 3, 3), "vertf", parties={p})
        v.box(p, (s * 11 - 3, -2, 0), (s * 11 + 3, 7, 2), "vert", dessous=True)
        for dx in (-2.5, 0, 2.5):
            v.seg(p, (s * 11 + dx, -2, 0.8), (s * 11 + dx * 1.4, -5, 0.8), 1, 1, "vertc")


def renard(v):
    v.ell("corps", (0, 3, 13), (7, 9.5, 6.5), "roux")
    v.tache((0, -6, 11), (5.5, 6, 6), "creme", parties={"corps"})
    pattes(v, 4.5, -2, 9, 10, 2, "brun", "brun", bracelet=None)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z > 6, "roux", parties={f"patte{n}"})
    # foulard bleu et médaillon
    v.ell("corps", (0, -4, 16.5), (6, 4.5, 2.2), "bleu", p=3)
    v.voile("corps", [(-5, 16), (5, 16), (0, 9)], -9, 2, "bleu")
    v.box("corps", (-1.5, -10, 12), (1.5, -9, 15), "jaunec")
    v.ell("tete", (0, -6, 23), (8.5, 6.5, 6.5), "roux")
    for s in G:
        for dz, dx in ((0, 0), (-3, -1)):
            v.seg("tete", (s * 6, -6, 21 + dz), (s * (12 + dx), -5, 19 + dz), 2.4, 0.6, "creme")
        v.voile("tete", [(s * 2, 27), (s * 9, 39), (s * 10.5, 25)], -6, 3, "roux")
        v.voile("tete", [(s * 4.5, 28), (s * 8.5, 34), (s * 8.5, 27)], -7, 1, "creme")
        v.peindre(lambda x, y, z: z > 34, "brun", parties={"tete"})
    v.tache((0, -12, 20), (8, 5, 3.6), "creme", parties={"tete"})
    v.ell("tete", (0, -12.5, 20), (3.4, 3.8, 2.4), "creme")
    v.box("tete", (-1.5, -17, 21), (1.5, -15, 23), "noir")
    v.motif("tete", -1, 28, ["cc", "cc", "cc"], {"c": "creme"})
    oeil(v, 2, 26, l=4, h=5)
    joues(v, 5, 20)
    q = [(0, 11, 14, 2.5), (0, 16, 17, 5), (0, 18, 24, 6), (0, 15, 31, 4), (0, 11, 34, 1)]
    chaine(v, "queue", q, "roux")
    v.peindre(lambda x, y, z: z > 28.5 + (hasard2(x, y) % 3), "creme", parties={"queue"})
    # les « pixels » qui flottent autour de la queue
    for x, y, z in ((8, 17, 27), (-9, 19, 21), (6, 21, 33), (-7, 12, 32)):
        v.box("queue", (x, y, z), (x + 2, y + 2, z + 2), "cyan")


def hasard2(x, y):
    return int(abs(x * 7 + y * 13))


def panda(v):
    v.ell("corps", (0, 2, 15), (10, 8.5, 9.5), "neige", p=2.4)
    v.peindre(lambda x, y, z: 16 < z < 25 and y < 5, "encre", parties={"corps"})
    pattes(v, 6, -3, 6, 11, 3, "encre", "encre", griffes="violet", bracelet="or")
    # écharpe épique, gemme, tige de bambou dans le dos
    anneau(v, "corps", (0, 0, 22.5), (8.5, 7), 1.6, "violet")
    v.voile("corps", [(2, 22), (7, 22), (8, 11), (4, 12)], -9, 2, "violet")
    v.peindre(lambda x, y, z: 13 < z < 15, "or", parties={"corps"}, de="violet")
    v.box("corps", (-2, -9, 20), (2, -7, 24), "or")
    v.box("corps", (-1, -10, 21), (1, -9, 23), "cyan")
    v.seg("corps", (-13, 9, 8), (12, 9, 36), 1.5, 1.5, "vert")
    for t in (0.2, 0.45, 0.7):
        v.tache((-13 + 25 * t, 9, 8 + 28 * t), (1.6, 3, 1.6), "vertf", parties={"corps"})
    for d in ((5, 3), (-1, 5), (4, -2)):
        v.seg("corps", (10, 9, 34), (10 + d[0], 9, 34 + d[1]), 1.6, 0.5, "vert")
    v.ell("tete", (0, -2, 31), (11, 8.5, 9), "neige", p=2.4)
    for s in G:
        v.ell("tete", (s * 9, -1, 39), (4, 3, 4), "encre")
        v.tache((s * 9, -4, 39), (2, 2, 2), "violetf", parties={"tete"})
        # taches en amande, penchées
        v.peindre(lambda x, y, z: y < -6 and ((((x - s * 5) * 0.8 + s * (z - 31) * 0.6) / 3.2) ** 2
                  + (((z - 31) * 0.8 - s * (x - s * 5) * 0.6) / 4.8) ** 2) <= 1, "encre", parties={"tete"})
    for i0 in (3, -7):
        v.motif("tete", i0, 33, [".bb.", "bbnb", "bnnb", ".bb."], {"n": "noir", "b": "blanc"})
    v.ell("tete", (0, -10, 27), (4, 2.5, 3), "neige")
    v.box("tete", (-2, -13.5, 28), (2, -12, 30), "noir")
    v.motif("tete", -2, 26, ["n..n", ".nn."], {"n": "noir"})
    joues(v, 7, 27)
    # couronne de feuilles
    for x, z, dx in ((-2, 40, -5), (1, 40, 4), (0, 40, 0)):
        v.seg("tete", (x, -5, z), (x + dx, -5, z + 3), 1.6, 0.5, "vert")
    v.ell("queue", (0, 11, 13), (3.5, 2.8, 3.5), "encre")


def dragon(v):
    v.ell("corps", (0, 4, 16), (9, 11, 9), "or", p=2.4)
    v.peindre(lambda x, y, z: y < 0 and abs(x) < 6 and z < 21, "creme", parties={"corps"})
    v.peindre(lambda x, y, z: int(z) % 3 == 0, "jaunec", parties={"corps"}, de="creme")
    pattes(v, 7.5, -2, 11, 13, 3, "or", "orf", griffes="blanc", bracelet="rouge")
    for n, (s, y) in enumerate(((1, -2), (-1, -2), (1, 11), (-1, 11)), 1):
        v.ell(f"patte{n}", (s * 8, y, 11), (4, 4.5, 4.5), "or")
        v.tache((s * 12, y, 11), (2, 3, 3), "orf", parties={f"patte{n}"})
    chaine(v, "corps", [(0, -2, 20, 6), (0, -7, 27, 5)], "or")
    v.peindre(lambda x, y, z: y < -8 and abs(x) < 4 and z < 29, "creme", parties={"corps"}, de="or")
    anneau(v, "corps", (0, -4, 23.5), (6.5, 6), 1.3, "rouge")
    v.box("corps", (-2, -12, 21), (2, -10, 25), "cyan")
    for y, z in ((1, 25), (6, 25.5), (11, 23)):
        v.seg("corps", (0, y, z - 1), (0, y + 3, z + 5), 2, 0.5, "rouge")
    v.ell("tete", (0, -9, 33), (8.5, 7.5, 7), "or", p=2.4)
    v.ell("tete", (0, -16, 30), (5.5, 4.5, 3.8), "or", p=2.6)
    v.box("tete", (-4, -19, 26), (4, -12, 28), "creme")
    for x in (-3.5, 2.5):
        v.box("tete", (x, -20, 27), (x + 1, -19, 29), "blanc")
        v.box("tete", (x, -21, 32), (x + 1, -19, 33), "brun")
    for s in G:
        chaine(v, "tete", [(s * 5, -7, 37, 2.4), (s * 9, -3, 43, 1.8), (s * 9.5, 3, 45, 0.6)], "creme")
        v.peindre(lambda x, y, z: z > 44, "rouge", parties={"tete"})
        for z, l in ((33, 14), (29, 13)):
            v.seg("tete", (s * 6, -7, z), (s * l, -3, z + 1), 2, 0.5, "rouge")
        v.seg("tete", (s * 3, -15, 37), (s * 8, -13, 39), 1.3, 1.3, "orf")
    oeil(v, 2, 37, iris="rouge", l=5, h=5)
    joues(v, 6, 30)
    couronne(v, "tete", -9, 39, 4)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        voilure = [(8, 22), (15, 36), (29, 40), (33, 31), (28, 27), (26, 19), (21, 23), (18, 13), (14, 20), (9, 14)]
        v.voile(n, [(s * x, z) for x, z in voilure], 6, 2, "rouge")
        v.peindre(lambda x, y, z: z < 23 + (abs(x) - 8) * 0.35, "rougef", parties={n})
        os_ = [(8, 6, 21, 2.3), (15, 6, 36, 2), (29, 6, 40, 1.1)]
        chaine(v, n, [(s * a, b, c, d) for a, b, c, d in os_], "orf")
        for fin in ((33, 31), (26, 19), (18, 13)):
            v.seg(n, (s * 15, 6, 36), (s * fin[0], 6, fin[1]), 1.2, 0.8, "orf")
        v.seg(n, (s * 15, 6, 36), (s * 15, 6, 42), 1.2, 0.5, "creme")
    q = [(0, 13, 14, 5), (0, 20, 9, 3.8), (0, 27, 9, 2.8), (0, 31, 15, 2), (0, 30, 21, 1.3)]
    chaine(v, "queue", q, "or")
    v.voile("queue", [(-5, 21), (0, 29), (5, 21), (0, 23)], 29, 2, "rouge")
    for y, z in ((17, 15), (23, 13), (28, 13)):
        v.seg("queue", (0, y, z - 2), (0, y + 2, z + 2), 1.6, 0.5, "rouge")


# ================================================================== Monde 2
def gelee(v):
    v.ell("corps", (0, 0, 8), (11, 10, 9), "ciel", p=2.5)
    v.peindre(lambda x, y, z: z < 5, "cielf", parties={"corps"})
    for k in list(v.c):
        if k[2] < 1:
            del v.c[k]
    for x, y, z in ((10, -3, 2), (-10.5, 4, 2.5), (5, 9, 2), (-6, -8, 1.5)):
        v.ell("corps", (x, y, z), (2.5, 2.5, 2.8), "cielf")
    v.ell("tete", (0, -0.5, 18), (8.5, 8, 7), "ciel", p=2.4)
    v.tache((-6, -5, 22), (2.6, 3.5, 3), "cielc", parties={"tete"})
    v.motif("tete", -7, 23, ["bb.", "b..", "b.."], {"b": "blanc"})
    oeil(v, 2, 20, l=5, h=6)
    v.motif("tete", -2, 13, ["n..n", ".nn."], {"n": "noir"})
    joues(v, 6, 14)
    # croissant de lune sur le front et antenne étoilée
    v.motif("tete", -2, 24, [".jj.", "jj..", "jj..", ".jj."], {"j": "jaunec"})
    v.seg("tete", (0, 0, 24), (0, 0, 28), 0.9, 0.9, "cielf")
    v.seg("tete", (0, 0, 28), (3, 0, 30), 0.9, 0.9, "cielf")
    for r in ((3.2, 1, 1), (1, 1, 3.2), (1.9, 1.9, 1.9)):
        v.ell("tete", (4.5, 0, 31), r, "jaunec", p=2)
    # anneau de lune, incliné
    def test(x, y, z):
        d = math.hypot(x / 15, y / 14)
        return abs(d - 1) * 14 <= 0.9 and abs(z - 9 - x * 0.25) <= 0.9
    v.forme("corps", (-16, -15, 3), (16, 15, 15), test, "blanc", dessous=True)
    for x, y, z, p in ((13, -5, 19, "corps"), (-13, 2, 17, "corps"), (10, 5, 26, "corps")):
        v.ell(p, (x, y, z), (2, 2, 2), "cielc", p=2.5)
    for n, (s, y) in enumerate(((1, -7), (-1, -7), (1, 6), (-1, 6)), 1):
        v.ell(f"patte{n}", (s * 7, y, 1.5), (3, 3.5, 2), "cielc")


def crabe(v):
    v.ell("corps", (0, 3, 10), (12, 9, 6), "turq", p=2.4)
    v.peindre(lambda x, y, z: z < 8, "turqf", parties={"corps"})
    v.peindre(lambda x, y, z: 8 <= z < 9, "cristal", parties={"corps"})
    cristaux = ((0, 5, 14, 0, 6, 27, 3.4, "cristal"), (5, 3, 13, 10, 3, 23, 2.8, "cyan"), (-5, 3, 13, -10, 3, 23, 2.8, "cyan"),
                (4, 8, 13, 6, 12, 21, 2.4, "violet"), (-4, 8, 13, -7, 12, 20, 2.4, "violet"), (0, 10, 12, 0, 15, 19, 2, "cyan"),
                (8, 6, 12, 14, 8, 16, 1.8, "cristal"), (-8, 6, 12, -14, 8, 16, 1.8, "cristal"))
    for x0, y0, z0, x1, y1, z1, r, c in cristaux:
        m = [(a + (b - a) * 0.65) for a, b in ((x0, x1), (y0, y1), (z0, z1))]
        v.seg("corps", (x0, y0, z0), m, r, r * 0.9, c)
        v.seg("corps", m, (x1, y1, z1), r * 0.9, 0.3, c)
    v.ell("tete", (0, -4, 10), (8.5, 4.5, 5), "turq", p=2.6)
    v.motif("tete", -3, 10, ["n....n", ".nnnn."], {"n": "noir"})
    joues(v, 5, 11)
    for s in G:
        v.seg("tete", (s * 4, -5, 13), (s * 5, -6, 19), 1.6, 1.4, "turqf")
        v.ell("tete", (s * 5, -6, 21.5), (3.8, 3.2, 3.8), "blanc", p=2.4)
    oeil(v, 3, 23, l=4, h=5)
    for s, n in ((1, "pinceG"), (-1, "pinceD")):
        chaine(v, n, [(s * 10, -1, 9, 2.6), (s * 17, -4, 7, 2.2), (s * 19, -9, 11, 2.4)], "turqf")
        v.ell(n, (s * 20, -10, 16), (6.5, 4.5, 7), "turq", p=2.3)
        for k in list(v.c):
            x, y, z = (a + 0.5 for a in k)
            if v.c[k][0] == n and z > 15 and abs(x - s * 19.5) < (z - 15) * 0.45:
                del v.c[k]
        v.peindre(lambda x, y, z: z > 19, "cristal", parties={n})
        v.peindre(lambda x, y, z: 10 <= z < 12, "cristal", parties={n}, de="turq")
        v.seg(n, (s * 25, -10, 15), (s * 29, -10, 19), 1.6, 0.3, "cyan")
    for n, (s, y) in enumerate(((1, 1), (-1, 1), (1, 8), (-1, 8)), 1):
        p = f"patte{n}"
        chaine(v, p, [(s * 10, y, 8, 2), (s * 15, y + (y - 4) * 0.4, 10, 1.7), (s * 17, y + (y - 4) * 0.7, 0.5, 0.9)], "turq", dessous=True)
        v.peindre(lambda x, y, z: z < 4, "turqf", parties={p})
        v.tache((s * 15, y, 11), (2, 3, 2), "cristal", parties={p})


def chouette(v):
    v.ell("corps", (0, 1, 13), (9, 8, 10), "bleu")
    v.tache((0, -7, 12), (7, 5, 9), "bleuc", parties={"corps"})
    for z in (9, 13, 17):
        for x in ((-4, 0, 4) if z != 13 else (-2, 2)):
            v.motif("corps", x - 2, z, ["j..j", ".jj."], {"j": "creme"})
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 3), (-1, 3)), 1):
        p = f"patte{n}"
        v.box(p, (s * 4 - 1.5, y - 1.5, 0), (s * 4 + 1.5, y + 1.5, 5), "orange", dessous=True)
        v.box(p, (s * 4 - 2, y - 3, 0), (s * 4 + 2, y + 1, 1), "orange", dessous=True)
        if y < 0:
            for dx in (-1.5, 1.5):
                v.box(p, (s * 4 + dx - 0.5, y - 5, 0), (s * 4 + dx + 0.5, y - 3, 1), "jaunec", dessous=True)
    # collier à croissant
    anneau(v, "corps", (0, 0, 20), (8, 7), 0.9, "or")
    v.motif("corps", -2, 19, [".jj.", "jj..", "jj..", ".jj."], {"j": "jaunec"}, relief=1)
    v.ell("tete", (0, 0, 29), (11, 8.5, 9), "bleu", p=2.4)
    for s in G:
        v.tache((s * 5, -8, 29), (6, 5, 6.5), "bleuc", parties={"tete"})
        v.tache((s * 5, -8, 29), (4.8, 5, 5.2), "creme", parties={"tete"})
        chaine(v, "tete", [(s * 7, -1, 34, 2.8), (s * 11, -1, 40, 1.8), (s * 14, -1, 43, 0.5)], "bleuf")
        v.peindre(lambda x, y, z: z > 40, "jaune", parties={"tete"})
    oeil(v, 2, 32, iris="orange", l=6, h=6)
    v.box("tete", (-2, -11, 25), (2, -8, 27), "orange")
    v.box("tete", (-1, -10, 23), (1, -8, 25), "orange")
    v.motif("tete", -3, 37, ["..jj..", "jjjjjj", ".jjjj.", ".j..j."], {"j": "jaune"}, relief=1)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        plumes = [(7, 20), (13, 27), (22, 30), (27, 29), (23, 25), (26, 23), (21, 20), (23, 17), (18, 15), (19, 11), (14, 11),
                  (14, 7), (8, 10)]
        v.voile(n, [(s * x, z) for x, z in plumes], 2, 3, "bleuf")
        v.peindre(lambda x, y, z: abs(x) - z * 0.5 > 6, "bleuc", parties={n})
        v.peindre(lambda x, y, z: abs(x) - z * 0.45 > 11, "jaunec", parties={n})
        chaine(v, n, [(s * 7, 2, 20, 2.2), (s * 13, 2, 26, 1.8), (s * 25, 2, 29, 0.9)], "bleu")
    for x, dz in ((-4, 0), (0, 3), (4, 0)):
        chaine(v, "queue", [(x * 0.4, 7, 9, 2), (x, 13, 8 + dz, 1.8), (x * 1.6, 17, 10 + dz * 1.5, 0.7)], "bleuf", dessous=True)
    v.peindre(lambda x, y, z: y > 12, "bleuc", parties={"queue"})
    v.peindre(lambda x, y, z: y > 15, "jaunec", parties={"queue"})
    for r in ((2.8, 1, 1), (1, 1, 2.8), (1.7, 1.7, 1.7)):
        v.ell("queue", (0, 20, 16), r, "jaune", p=2)


def licorne(v):
    v.ell("corps", (0, 3, 17), (7, 10, 7), "lilas", p=2.3)
    pattes(v, 4.5, -3, 10, 14, 2, "lilas", "violet")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z < 5, "cyan", parties={f"patte{n}"})
        v.peindre(lambda x, y, z: 5 <= z < 6, "or", parties={f"patte{n}"})
    # tapis de selle, collier à gemme, petites ailes
    v.peindre(lambda x, y, z: z > 19 and -1 < y < 8, "violet", parties={"corps"})
    v.peindre(lambda x, y, z: z > 19 and (-1 < y < 0 or 7 < y < 8), "or", parties={"corps"})
    for s in G:
        plumes = [(6, 18), (11, 27), (19, 30), (16, 25), (18, 22), (13, 21), (15, 17), (9, 16)]
        v.voile("corps", [(s * x, z) for x, z in plumes], 4, 2, "blanc")
        v.peindre(lambda x, y, z: abs(x) - z * 0.4 > 4.5, "cyan", parties={"corps"}, de="blanc")
        v.peindre(lambda x, y, z: abs(x) - z * 0.4 > 7, "rose", parties={"corps"}, de="cyan")
    chaine(v, "tete", [(0, -4, 20, 4.8), (0, -8, 29, 3.8)], "lilas")
    anneau(v, "tete", (0, -5, 22.5), (4.6, 4.6), 1, "or")
    v.box("tete", (-2, -11, 20), (2, -9, 24), "rose")
    v.ell("tete", (0, -10, 33), (7, 6.5, 6.5), "lilas", p=2.4)
    v.ell("tete", (0, -16, 30), (4.2, 4, 3.5), "neige", p=2.4)
    for x in (-2.5, 1.5):
        v.box("tete", (x, -21, 30), (x + 1, -19.5, 31), "violetf")
    for s in G:
        chaine(v, "tete", [(s * 5, -8, 37, 2.2), (s * 7.5, -7, 43, 0.5)], "lilas")
        v.seg("tete", (s * 5.3, -10, 38), (s * 6.5, -9, 41), 0.8, 0.6, "rose")
    oeil(v, 2, 36, iris="violet", l=4, h=6)
    joues(v, 4, 30)
    # crinière arc-en-ciel
    for x, y, z, r, c in ((2, -13, 39, 2.6, "rose"), (-2, -9, 40, 3, "cyan"), (1, -5, 39, 3.4, "violet"), (-1, -2, 35, 3.6, "rose"),
                          (1, 0, 31, 3.4, "cyan"), (-1, 0, 27, 3.2, "violet"), (0, 1, 23, 2.8, "rose"), (-6, -10, 36, 2.2, "cyan"),
                          (-7, -8, 32, 2, "violet")):
        v.ell("tete", (x, y, z), (r, r, r), c, p=2.6)
    # corne torsadée
    v.seg("tete", (0, -13, 38), (0, -19, 49), 2, 0.3, "jaunec")
    v.peindre(lambda x, y, z: z > 40 and int(z + x) % 3 == 0, "or", parties={"tete"}, de="jaunec")
    for x, c, dz in ((-2.5, "cyan", -2), (0, "violet", 0), (2.5, "rose", -1)):
        chaine(v, "queue", [(0, 12, 20, 2), (x, 18, 21 + dz, 2.8), (x * 1.5, 21, 14 + dz, 2.4), (x * 2, 19, 6 + dz, 0.8)], c)
    for x, y, z in ((11, -12, 40), (-12, -4, 43), (10, 12, 30)):
        for r in ((2.4, 0.9, 0.9), (0.9, 0.9, 2.4)):
            v.ell("corps", (x, y, z), r, "jaunec", p=2)


def leviathan(v):
    v.ell("corps", (0, 6, 15), (12, 13, 11), "nuit", p=2.3)
    v.peindre(lambda x, y, z: y < 6 and z < 15 and abs(x) < 8, "nuitc", parties={"corps"})
    v.peindre(lambda x, y, z: int(z) % 3 == 0, "violet", parties={"corps"}, de="nuitc")
    anneau(v, "corps", (0, 0, 17), (11.5, 9), 1.3, "or")
    v.box("corps", (-2.5, -11, 14), (2.5, -8, 19), "cyan")
    for y, z, h in ((0, 24, 9), (6, 25, 10), (12, 23, 8), (17, 19, 6)):
        v.seg("corps", (0, y, z - 2), (0, y + 4, z + h), 2.6, 0.4, "magenta")
        v.seg("corps", (0, y + 4, z + h), (0, y + 4.4, z + h + 1.5), 0.8, 0.4, "rose")
    for s in G:
        v.voile("corps", [(s * 9, 18), (s * 22, 31), (s * 20, 23), (s * 25, 20), (s * 19, 17), (s * 21, 11), (s * 10, 12)], 6, 2, "violet")
        v.peindre(lambda x, y, z: abs(x) > 17, "magenta", parties={"corps"}, de="violet")
        v.seg("corps", (s * 9, 7, 17), (s * 22, 7, 31), 1.5, 0.6, "cyan")
    for n, (s, y) in enumerate(((1, -1), (-1, -1), (1, 14), (-1, 14)), 1):
        p = f"patte{n}"
        chaine(v, p, [(s * 9, y, 10, 4), (s * 13, y - 2, 3, 3)], "nuitc", dessous=True)
        v.ell(p, (s * 14, y - 4, 1.8), (4.8, 5.5, 2.4), "violet", p=2.8)
        for dx in (-3, 0, 3):
            v.seg(p, (s * 14 + dx, y - 8, 1), (s * 14 + dx * 1.2, y - 11, 0.8), 1.2, 0.5, "cyan")
    v.ell("tete", (0, -10, 28), (11, 9, 8), "nuit", p=2.5)
    v.ell("tete", (0, -14, 19), (9.5, 8, 3.2), "nuitc", p=2.8)
    v.box("tete", (-8, -19, 20.5), (8, -10, 24), "nuitf")
    for x in (-8, -5, 4, 7):
        v.box("tete", (x, -21, 21), (x + 1, -18, 24), "blanc")
        v.box("tete", (x, -22, 23), (x + 1, -19, 24), "blanc")
    for x in (-3, 2):
        v.box("tete", (x, -22, 21), (x + 1, -20, 23), "blanc")
    oeil(v, 2, 32, iris="cyan", l=6, h=6, bord="nuitf")
    for s in G:
        chaine(v, "tete", [(s * 8, -8, 33, 3.4), (s * 14, -6, 39, 2.6), (s * 15, -6, 46, 1.6), (s * 11, -7, 50, 0.5)], "nuitc")
        v.peindre(lambda x, y, z: z > 41, "magenta", parties={"tete"}, de="nuitc")
        v.seg("tete", (s * 3, -18, 34.5), (s * 10, -16, 37), 1.4, 1.4, "violet")
        for z, x in ((28, 18), (23, 16)):
            v.voile("tete", [(s * 9, z - 3), (s * 9, z + 3), (s * x, z + 4), (s * (x - 2), z), (s * x, z - 4)], -9, 2, "magenta")
        chaine(v, "tete", [(s * 7, -19, 25, 1.2), (s * 12, -21, 21, 0.9), (s * 13, -21, 15, 0.8)], "violet")
        v.ell("tete", (s * 13, -21, 14), (1.6, 1.6, 1.6), "cyan")
    couronne(v, "tete", -12, 35, 5)
    v.motif("tete", -2, 26, ["m..m"], {"m": "magenta"})
    q = [(0, 16, 14, 7), (0, 25, 9, 5), (0, 33, 11, 3.6), (0, 36, 20, 2.6), (0, 32, 27, 1.8)]
    chaine(v, "queue", q, "nuit")
    for s in G:
        v.voile("queue", [(0, 27), (s * 10, 37), (s * 8, 30), (s * 11, 28), (0, 24)], 30, 2, "violet")
        v.peindre(lambda x, y, z: abs(x) > 6, "magenta", parties={"queue"}, de="violet")
    for y, z in ((23, 14), (30, 14), (35, 20)):
        v.seg("queue", (0, y, z), (0, y + 3, z + 5), 1.8, 0.4, "magenta")
    # étoiles dans la peau
    for (i, j, k), c in v.c.items():
        if c[1] in ("nuit", "nuitc"):
            h = hasard3(i, j, k)
            if h < 4:
                c[1] = ("cyan", "blanc", "rose", "jaunec")[h]


def hasard3(i, j, k):
    return ((i * 92821 + j * 68917 + k * 31337) ^ (i * j * 13 + k * i * 7)) % 130


# ================================================================== œufs
def coquille(v, base, r=9, h=23):
    """Œuf : plus large en bas, plus pointu en haut."""
    def test(x, y, z):
        t = z / h * 2 - 1
        largeur = r * math.sqrt(max(0, 1 - t * t)) * (1.06 - 0.16 * t)
        return math.hypot(x, y) <= largeur
    v.forme("oeuf", (-r - 2, -r - 2, 0), (r + 2, r + 2, h), test, base)


def bande(v, z0, z1, coul, de=None, dents=0, pas=6):
    def test(x, y, z):
        a = math.atan2(y, x) / math.tau * pas % 1
        d = abs(a - 0.5) * 2 * dents
        return z0 + d <= z < z1 + d
    v.peindre(test, coul, de=de)


def pois(v, coul, pts, r=2.4):
    for az, z in pts:
        a = math.radians(az)
        v.tache((9 * math.sin(a), -9 * math.cos(a), z), (r, r, r), coul)


def oeuf_poussin(v):
    coquille(v, "creme")
    bande(v, 0, 9, "jaune", dents=3)
    pois(v, "jaune", ((-35, 16), (40, 18), (150, 15), (-120, 17)))
    v.box("oeuf", (-2, -12, 10), (2, -9, 12), "orange")
    v.box("oeuf", (-1, -11, 9), (1, -9, 10), "orange")
    v.seg("oeuf", (0, 0, 22), (2, 0, 27), 1.5, 0.6, "orange")
    v.seg("oeuf", (0, 0, 22), (-2, 0, 26), 1.3, 0.6, "jaune")


def oeuf_grenouille(v):
    coquille(v, "vert")
    bande(v, 0, 7, "vertc", dents=2)
    pois(v, "vertf", ((20, 17), (-60, 9), (110, 12), (-140, 18), (180, 8)), 3)
    for s in G:
        v.ell("oeuf", (s * 5, -3, 21), (3.6, 3.4, 3.6), "vert")
        v.motif("oeuf", 3 if s > 0 else -7, 23, [".bb.", "bnnb", "bnnb", ".bb."], {"b": "blanc", "n": "noir"}, relief=1)
    v.motif("oeuf", -5, 12, ["n........n", ".nnnnnnnn."], {"n": "noir"})


def oeuf_renard(v):
    coquille(v, "roux")
    bande(v, 0, 8, "creme", dents=4)
    bande(v, 10, 12, "bleu")
    for s in G:
        v.voile("oeuf", [(s * 2, 19), (s * 8, 29), (s * 9, 17)], -2, 3, "roux")
        v.voile("oeuf", [(s * 4, 20), (s * 7.5, 25), (s * 7.5, 18)], -3, 1, "creme")
    v.peindre(lambda x, y, z: z > 26, "brun")
    chaine(v, "oeuf", [(5, 7, 4, 2), (10, 6, 8, 3.2), (11, 4, 15, 1)], "roux")
    v.peindre(lambda x, y, z: x > 8 and z > 11, "creme")
    v.box("oeuf", (-1.5, -12, 10), (1.5, -10, 13), "cyan")


def oeuf_panda(v):
    coquille(v, "neige")
    bande(v, 0, 6, "encre")
    bande(v, 8, 10, "violet")
    for s in G:
        v.ell("oeuf", (s * 6, 0, 21), (3.4, 2.6, 3.4), "encre")
        v.tache((s * 4, -8, 15), (2.6, 4, 3.4), "encre")
        v.tache((s * 3.5, -9, 15.5), (1.1, 3, 1.3), "blanc")
    v.box("oeuf", (-1, -10, 11), (1, -9, 13), "noir")
    v.box("oeuf", (-1.5, -12, 8), (1.5, -10, 10), "or")
    v.seg("oeuf", (0, 0, 22), (5, 0, 26), 1.6, 0.5, "vert")
    v.seg("oeuf", (0, 0, 22), (-2, 0, 27), 1.4, 0.5, "vertf")


def oeuf_dragon(v):
    coquille(v, "or")
    bande(v, 3, 5, "rouge", dents=3)
    bande(v, 12, 14, "rouge", dents=3)
    v.box("oeuf", (-2, -12, 8), (2, -10, 12), "cyan")
    couronne(v, "oeuf", 0, 22, 4, "rouge")
    for s in G:
        v.voile("oeuf", [(s * 7, 10), (s * 12, 20), (s * 20, 23), (s * 19, 16), (s * 16, 17), (s * 15, 10), (s * 12, 12), (s * 9, 6)],
                2, 2, "rouge")
        chaine(v, "oeuf", [(s * 7, 2, 10, 1.4), (s * 12, 2, 20, 1.3), (s * 20, 2, 23, 0.7)], "orf")
        chaine(v, "oeuf", [(s * 5, 0, 20, 2), (s * 9, 0, 27, 0.5)], "creme")


def oeuf_gelee(v):
    coquille(v, "ciel")
    bande(v, 0, 6, "cielf", dents=2, pas=8)
    pois(v, "cielc", ((-40, 15), (60, 10), (150, 17), (-130, 8), (25, 19)), 2.2)
    v.motif("oeuf", -3, 16, [".jjjj.", "jjj...", "jj....", "jj....", "jjj...", ".jjjj."], {"j": "jaunec"}, relief=1)
    def test(x, y, z):
        return abs(math.hypot(x, y) - 13) <= 0.9 and abs(z - 8 - x * 0.22) <= 0.9
    v.forme("oeuf", (-15, -15, 2), (15, 15, 14), test, "blanc", dessous=True)
    v.seg("oeuf", (0, 0, 22), (0, 0, 26), 0.8, 0.8, "cielf")
    for r in ((2.8, 1, 1), (1, 1, 2.8), (1.7, 1.7, 1.7)):
        v.ell("oeuf", (0, 0, 27), r, "jaunec", p=2)


def oeuf_crabe(v):
    coquille(v, "turq")
    bande(v, 0, 7, "turqf", dents=3, pas=8)
    bande(v, 11, 13, "cristal")
    for x0, z0, x1, z1, c in ((0, 20, 0, 30, "cristal"), (3, 19, 9, 26, "cyan"), (-3, 19, -9, 26, "cyan"), (6, 14, 13, 18, "violet"),
                              (-6, 14, -13, 18, "violet")):
        v.seg("oeuf", (x0, 0, z0), (x1, 0, z1), 2.4, 0.3, c)
    for s in G:
        v.ell("oeuf", (s * 3.5, -9, 17), (2.4, 2, 2.4), "blanc")
        v.tache((s * 3.2, -11, 17), (1.2, 1.5, 1.5), "noir")


def oeuf_chouette(v):
    coquille(v, "bleu")
    bande(v, 0, 8, "bleuc", dents=3, pas=8)
    for s in G:
        v.tache((s * 4, -8, 15), (4.2, 4, 4.2), "creme")
        v.tache((s * 3.5, -9, 15), (2.2, 3, 2.4), "orange")
        v.tache((s * 3.2, -9.5, 15), (1.2, 3, 1.4), "noir")
        chaine(v, "oeuf", [(s * 5, -2, 20, 2), (s * 9, -2, 26, 0.5)], "bleuf")
        v.voile("oeuf", [(s * 7, 14), (s * 15, 19), (s * 13, 14), (s * 15, 11), (s * 12, 9), (s * 12, 6), (s * 8, 7)], 0, 3, "bleuf")
        v.peindre(lambda x, y, z: abs(x) > 12, "jaunec", de="bleuf")
    v.box("oeuf", (-1, -12, 10), (1, -9, 12), "orange")
    pois(v, "jaunec", ((180, 17), (130, 11), (-140, 13)), 1.6)


def oeuf_licorne(v):
    coquille(v, "lilas")
    bande(v, 3, 6, "rose", dents=3)
    bande(v, 6, 9, "cyan", dents=3)
    bande(v, 9, 12, "violet", dents=3)
    v.seg("oeuf", (0, -2, 21), (0, -5, 33), 2, 0.3, "jaunec")
    v.peindre(lambda x, y, z: z > 23 and int(z + x) % 3 == 0, "or", de="jaunec")
    for x, y, z, c in ((3, 1, 22, "rose"), (-3, 1, 22, "cyan"), (0, 4, 21, "violet"), (0, 7, 18, "rose")):
        v.ell("oeuf", (x, y, z), (2.6, 2.6, 2.6), c)
    for s in G:
        v.voile("oeuf", [(s * 7, 12), (s * 11, 20), (s * 17, 22), (s * 14, 17), (s * 16, 15), (s * 12, 13), (s * 13, 9), (s * 8, 9)],
                1, 2, "blanc")
    v.box("oeuf", (-1.5, -12, 13), (1.5, -10, 16), "cyan")


def oeuf_leviathan(v):
    coquille(v, "nuit", r=10, h=25)
    bande(v, 4, 7, "magenta", dents=3)
    bande(v, 16, 18, "violet", dents=2)
    for (i, j, k), c in v.c.items():
        if c[1] == "nuit" and hasard3(i, j, k) < 5:
            c[1] = ("cyan", "blanc", "rose", "jaunec", "cyan")[hasard3(i, j, k)]
    v.box("oeuf", (-3, -13, 10), (3, -10, 15), "cyan")
    v.box("oeuf", (-1, -14, 10), (1, -13, 15), "noir")
    couronne(v, "oeuf", 0, 24, 4)
    for s in G:
        chaine(v, "oeuf", [(s * 6, 0, 19, 2.6), (s * 13, 0, 24, 1.8), (s * 13, 0, 31, 0.5)], "nuitc")
        v.peindre(lambda x, y, z: z > 26 and abs(x) > 9, "magenta", de="nuitc")
        v.voile("oeuf", [(s * 8, 8), (s * 8, 15), (s * 17, 19), (s * 15, 13), (s * 18, 9)], 0, 2, "violet")
        v.peindre(lambda x, y, z: abs(x) > 14, "magenta", de="violet")
    for y in (4, 8):
        v.seg("oeuf", (0, y, 21 - y * 0.6), (0, y + 5, 27 - y), 2, 0.4, "magenta")


ORDRE = ("poussin", "grenouille", "renard", "panda", "dragon", "gelee", "crabe", "chouette", "licorne", "leviathan")
ESPECES = {n: globals()[n] for n in ORDRE}
OEUFS = {n: globals()["oeuf_" + n] for n in ORDRE}
# hauteur en studs (la taille de la rareté est comprise : importer à l'échelle 1)
HAUTEUR = dict(poussin=3.6, grenouille=3.6, renard=5.0, panda=5.8, dragon=8.2, gelee=3.6, crabe=3.8, chouette=5.4,
               licorne=7.0, leviathan=8.6)
HAUTEUR_OEUF = dict(poussin=3.2, grenouille=3.3, renard=3.5, panda=3.6, dragon=4.2, gelee=3.4, crabe=3.8, chouette=3.7,
                    licorne=4.2, leviathan=4.4)
