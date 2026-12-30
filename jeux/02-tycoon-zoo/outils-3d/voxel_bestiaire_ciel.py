"""
Rôle    : formes des espèces des zones 33 à 51 (ciel et espace), lues par voxel_bestiaire.py.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math
from types import SimpleNamespace as NS

ESPECES = {}


def espece(f):
    ESPECES[f.__name__] = f
    return f


def repere(x, y, z, r, corps=(5, 5, 5), zc=10, c="blanc", yq=8):
    return NS(T=NS(x=x, y=y, z=z), r=r, corps=corps, zc=zc, c=c, yq=yq, zq=zc, rq=3)


def repeindre(v, table, parties=None):
    for de, a in table.items():
        v.peindre(lambda x, y, z: True, a, parties=parties, de=de)


def nuage(v, p, c, r, coul="blanc", ombre="cielc"):
    for dx, dy, dz, e in ((0, 0, 0, 1), (0.9, 0.1, -0.15, 0.72), (-0.9, 0.2, -0.2, 0.75), (0.45, -0.5, 0.15, 0.65), (-0.4, 0.6, 0.2, 0.6)):
        v.ell(p, (c[0] + dx * r, c[1] + dy * r, c[2] + dz * r), (r * e, r * e, r * e * 0.72), coul, p=2.2, dessous=True)
    v.peindre(lambda x, y, z: z < c[2] - r * 0.32, ombre, parties={p}, de=coul)


def eclair(v, p, c, h, coul="soufre", r=1.3, s=1):
    """Zigzag vertical, de haut en bas à partir de c."""
    pts = [(0, 0), (-0.28, -0.36), (0.12, -0.42), (-0.22, -1)]
    chaine(v, p, [(c[0] + s * a * h, c[1], c[2] + b * h, r if k < 3 else 0.4) for k, (a, b) in enumerate(pts)], coul)


def anneau_incline(v, p, c, r, coul, ep=1.0, pente=0.22, haut=0.9):
    def test(x, y, z):
        return abs(math.hypot(x - c[0], y - c[1]) - r) <= ep and abs(z - c[2] - (x - c[0]) * pente) <= haut
    v.forme(p, (c[0] - r - 2, c[1] - r - 2, c[2] - r * pente - 2), (c[0] + r + 2, c[1] + r + 2, c[2] + r * pente + 2), test, coul, dessous=True)


def casque(v, S, coul="blanc", visiere="or", r=1.18):
    """Collerette et bulle ouverte de cosmonaute (la face reste libre)."""
    T, e = S.T, [q * r for q in S.r]

    def test(x, y, z):
        d = abs((x - T.x) / e[0]) ** 2.4 + abs((y - T.y) / e[1]) ** 2.4 + abs((z - T.z) / e[2]) ** 2.4
        return d <= 1 and (y > T.y - e[1] * 0.28)
    v.forme("tete", [T.x - e[0], T.y - e[1], T.z - e[2]], [T.x + e[0], T.y + e[1], T.z + e[2]], test, coul, dessous=True)
    v.peindre(lambda x, y, z: y < T.y - e[1] * 0.28 + 1.4, visiere, parties={"tete"}, de=coul)


# ================================================================== 33 Falaises aux oiseaux
@espece
def macareux(v):
    S = oiseau(v, "encre", "neige", corps=(6.8, 6.4, 8), haut=2, tete=(7.4, 6.6, 6.6), pat="orange", palme=True)
    for s in G:
        v.tache((s * 3.6, S.T.y - 6.6, S.T.z - 0.5), (3.8, 5, 4.4), "neige", parties={"tete"})
    y, z = S.T.y - 5.5, S.T.z - 1.5
    for k, c in enumerate(("bleu", "jaune", "corail", "orange")):
        v.ell("tete", (0, y - k * 1.5, z - k * 0.4), (2.2, 1.4, 3.6 - k * 0.65), c, p=2.4)
    visage(v, S, x=2, l=4, h=5)
    for s in G:
        v.seg("tete", (s * 3, S.T.y - 6.8, S.oeil + 1), (s * 6, S.T.y - 5.4, S.oeil + 2), 0.8, 0.7, "corail")
    ailes(v, S, ["encre", "ardoise"], env=11, h=9, y=1, z=S.zc - 4, genre="pliee")
    v.ell("queue", (0, 8.5, 5), (2.4, 2.6, 1.5), "encre")
    # trois petits poissons dans le bec
    for x in (-3.4, 0, 3.4):
        v.ell("tete", (x, y - 5.4, z - 2.4), (1, 1.2, 2.6), "argent")


@espece
def mouette(v):
    S = oiseau(v, "neige", None, corps=(6.4, 7.5, 6.8), haut=5, tete=(6.8, 6.2, 6.2), pat="ambre", palme=True, avance=3)
    bec(v, S, "ambre", l=4, w=1.9, h=1.9, crochu=True)
    visage(v, S, x=1, l=4, h=5)
    ailes(v, S, ["grisc", "neige", "encre"], env=19, h=17, y=2, os="gris")
    eventail(v, S, ["neige", "grisc"], n=3, lg=7, ouvre=22, incl=0)
    # cornet de frites volé
    q = (0, S.T.y - 9, S.T.z - 5)
    v.seg("tete", (q[0], q[1], q[2] - 5), q, 1.6, 3, "rouge")
    for x, h in ((-1.8, 4), (0, 5.5), (1.8, 3.6), (0.8, 3)):
        v.box("tete", (x - 0.6, q[1] - 0.6, q[2]), (x + 0.6, q[1] + 0.6, q[2] + h), "jaune")
    # bouée rayée
    anneau(v, "corps", (0, 2, S.zc - 1), (7.4, 8.2), 1.6, "blanc")
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(y - 2, x)) / 30 + 12) % 2 == 0, "rouge", parties={"corps"}, de="blanc")


@espece
def albatros(v):
    S = oiseau(v, "neige", None, corps=(7.4, 9, 7.4), haut=6, tete=(7, 6.8, 6.4), pat="rosec", palme=True, avance=5, cou=2)
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1), (0, S.T.y - 14, S.T.z - 1.5), 2.6, 1.8, "peche")
    v.seg("tete", (0, S.T.y - 14, S.T.z - 1.5), (0, S.T.y - 15, S.T.z - 4), 1.7, 0.7, "corail")
    visage(v, S, x=2, l=4, h=4)
    for s in G:
        v.seg("tete", (s * 2.5, S.T.y - 6.4, S.oeil + 1), (s * 7, S.T.y - 4.6, S.oeil + 1.6), 0.8, 0.6, "gris")
    ailes(v, S, ["neige", "acier", "ardoise"], env=34, h=19, y=2, os="blanc")
    eventail(v, S, ["neige", "ardoise"], n=5, lg=9, ouvre=18, incl=0)
    # écharpe d'aventurier et sacoche
    anneau(v, "tete", (0, S.T.y + 3.5, S.T.z - 6.5), (5.4, 5), 1.5, "corail")
    chaine(v, "tete", [(4, S.T.y + 7, S.T.z - 6, 1.7), (9, S.T.y + 13, S.T.z - 4, 1.9), (12, S.T.y + 20, S.T.z - 6, 1.2)], "corail")
    v.ell("corps", (0, -7.5, S.zc - 2), (3.4, 2, 3), "brunc", p=3)
    v.box("corps", (-1, -10.4, S.zc - 2), (1, -9, S.zc), "or")
    # rose des vents sur le dos des ailes
    for s, n in ((1, "aileG"), (-1, "aileD")):
        etoile(v, n, (s * 20, 1.2, S.zc + 9), 3.6, "cyan", ep=1)


# ================================================================== 34 Nuages
@espece
def mouton_nuage(v):
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 8), (-1, 8)), 1):
        v.box(f"patte{n}", (s * 4 - 1.6, y - 1.6, 0), (s * 4 + 1.6, y + 1.6, 7), "lavande")
        v.box(f"patte{n}", (s * 4 - 1.8, y - 2.4, 0), (s * 4 + 1.8, y + 1.8, 2), "violet")
    for k in range(26):
        a, b = k * 2.4, math.acos(1 - 2 * (k + 0.5) / 26)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        boule(v, "corps", (d[0] * 6, 3 + d[1] * 7.5, 12 + d[2] * 5), 4, "neige")
    v.peindre(lambda x, y, z: z < 8.6, "cielc", parties={"corps"})
    v.ell("tete", (0, -8, 15), (6.4, 5.4, 6), "lavande", p=2.4)
    S = repere(0, -8, 15, (6.4, 5.4, 6), c="lavande")
    visage(v, S, x=1, l=4, h=5)
    v.motif("tete", -2, 12, ["n..n", ".nn."], {"n": "noir"})
    oreilles(v, S, "tombe", "lavande", h=5)
    for x, y, z in ((0, -7, 21), (-4, -6, 20), (4, -6, 20)):
        boule(v, "tete", (x, y, z), 3.2, "neige")
    boule(v, "queue", (0, 13, 12), 2.8, "neige")
    # gouttes de pluie et soleil timide
    for x, y in ((5, 2), (-6, 5), (2, 10)):
        v.ell("corps", (x, y, 3), (1, 1, 1.7), "cyan")


@espece
def cigogne(v):
    S = oiseau(v, "neige", None, corps=(6.4, 8, 6.4), haut=13, tete=(5.8, 6, 5.4), cou=8, avance=6, pat="corail", ecart=2.6, rp=0.8, rcou=2.2)
    v.seg("tete", (0, S.T.y - 4, S.T.z - 0.5), (0, S.T.y - 16, S.T.z - 2), 2, 0.8, "corail")
    visage(v, S, x=1, l=4, h=4)
    ailes(v, S, ["neige", "grisc", "encre"], env=23, h=20, y=2, os="blanc")
    eventail(v, S, ["encre"], n=3, lg=7, ouvre=20, incl=-0.1)
    # casquette de facteur
    z = S.T.z + 5
    v.ell("tete", (0, S.T.y, z), (5.8, 5.6, 1.6), "cielf", p=2.4)
    v.ell("tete", (0, S.T.y, z + 1.8), (5, 4.8, 2), "cielf", p=2.4)
    v.ell("tete", (0, S.T.y - 5, z - 0.3), (4, 2.6, 0.8), "bleuf", p=2.4)
    v.box("tete", (-1, S.T.y - 6, z + 0.5), (1, S.T.y - 4, z + 3), "or")
    # baluchon au bec, avec un œuf
    q = (0, S.T.y - 14, S.T.z - 9)
    for x in (-2, 2):
        v.seg("tete", (0, S.T.y - 14, S.T.z - 2), (x, q[1], q[2] + 3), 0.7, 0.7, "rosec")
    v.ell("tete", q, (5, 4.4, 4), "rosec", p=2.3)
    v.ell("tete", (0, q[1], q[2] + 3.4), (2.8, 2.6, 3.4), "soufre")
    taches(v, "blanc", n=8, r=1, parties=("tete",), de="rosec")


@espece
def pegase(v):
    S = quad(v, "neige", None, corps=(7.4, 11.5, 7.4), haut=12, rx=2, pied="or", tete=(6.2, 6.6, 6.2), cou=8, avance=4, rcou=4.8)
    museau(v, S, r=(3.9, 4.8, 3.3), coul="rosec", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.4, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1.2), "rosef")
    visage(v, S, x=2, l=4, h=5, iris="cielf")
    oreilles(v, S, "droite", "neige", "rosec", h=5)
    for k in range(10):  # crinière de nuages
        t = k / 9
        y, z = S.T.y - 3 + t * 11, S.T.z + 6 - t * 16
        boule(v, "tete", (math.sin(k * 2) * 1.6, y, z + 1), 3 - t * 0.6, "cielc" if k % 2 else "ciel")
    ailes(v, S, ["neige", "cielc", "ciel", "cielf"], env=30, h=28, y=3, os="or")
    for k in range(6):
        boule(v, "queue", (math.sin(k) * 2, S.yq + 1 + k * 1.5, S.zq + 2 - k * 2.4), 3.2 - k * 0.25, "cielc" if k % 2 else "ciel")
    v.voile("tete", [(-4, S.T.z + 5), (-4, S.T.z + 9), (-1.5, S.T.z + 7), (0, S.T.z + 11), (1.5, S.T.z + 7), (4, S.T.z + 9), (4, S.T.z + 5)], S.T.y - 3, 2, "or")
    anneau(v, "tete", (0, S.T.y + 6, S.T.z - 9), (5.4, 5.2), 1.1, "or")
    etoile(v, "tete", (0, S.T.y + 0.5, S.T.z - 10), 2.6, "cyan")
    for n, (s, y) in enumerate(((1, 3 - 6.4), (-1, 3 - 6.4), (1, 9.4), (-1, 9.4)), 1):  # il galope sur des nuages
        nuage(v, f"patte{n}", (s * 4.4, y, 1.6), 3.6)


# ================================================================== 35 Orage
@espece
def anguille(v):
    pts = [(math.sin(t * 0.75) * 7, 18 - t * 2.4, 9 + math.sin(t * 0.9) * 3.5, 2 + min(t, 6) * 0.42) for t in range(11)]
    chaine(v, "corps", pts[3:], "indigo")
    chaine(v, "queue", [(pts[0][0] - 5, 24, 13, 0.8)] + pts[:4], "indigo")
    f = pts[-1]
    v.ell("tete", (0, f[1] - 5, f[2] + 4), (7, 6.6, 6), "indigo", p=2.4)
    chaine(v, "corps", [f, (0, f[1] - 3, f[2] + 2, 4.4)], "indigo")
    S = repere(0, f[1] - 5, f[2] + 4, (7, 6.6, 6))
    v.peindre(lambda x, y, z: z < S.T.z - 2, "lavande", parties={"tete"})
    visage(v, S, x=2, l=4, h=5, iris="soufre", joue=False)
    joues(v, 5, S.oeil - 5)
    v.motif("tete", -3, int(S.T.z - 2.5), ["nbnnbn"], {"n": "noir", "b": "blanc"})
    v.peindre(lambda x, y, z: int(x * 0.8 + y * 0.9 + 80) % 6 < 2, "soufre", parties={"corps", "queue"}, de="indigo")
    for k in range(1, 10, 2):
        q = pts[k]
        v.seg("queue" if k < 4 else "corps", (q[0], q[1], q[2] + q[3] - 1), (q[0], q[1] + 2, q[2] + q[3] + 3.5), 1.5, 0.5, "cyan")
    for s in G:
        eclair(v, "tete", (s * 10, S.T.y, S.T.z + 9), 7, s=s, r=1)
        v.seg("tete", (s * 6, S.T.y, S.T.z + 3), (s * 9.5, S.T.y + 2, S.T.z + 8), 1.4, 0.7, "cyan")


@espece
def belier_foudre(v):
    S = quad(v, "neige", None, corps=(6.6, 9.5, 6.4), haut=8, rx=2, pied="encre", pattec="ardoise", tete=(7, 6.2, 6.4), avance=2, tetec="ardoise")
    for k in range(24):  # laine en nuages d'orage
        a, b = k * 2.4, math.acos(1 - 2 * (k + 0.5) / 24)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        boule(v, "corps", (d[0] * 6.4, 3.5 + d[1] * 8.4, S.zc + 1 + d[2] * 5.6), 4, "gris")
    v.peindre(lambda x, y, z: z < S.zc - 3, "grisf", parties={"corps"}, de="gris")
    v.peindre(lambda x, y, z: z > S.zc + 6, "grisc", parties={"corps"}, de="gris")
    museau(v, S, r=(3.6, 3, 2.8), coul="ardoise", nez="encre", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="cyan", joue=False)
    cornes(v, S, "belier", "soufre", h=10)
    v.peindre(lambda x, y, z: int(y * 1.1 + z * 0.9 + 80) % 4 == 0, "ambre", parties={"tete"}, de="soufre")
    boule(v, "tete", (0, S.T.y, S.T.z + 6.6), 3.2, "grisc")
    eclair(v, "corps", (9, 1, S.zc + 1), 9)
    eclair(v, "corps", (-9, 6, S.zc + 2), 9, s=-1)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3 <= z < 5, "soufre", parties={f"patte{n}"})
    boule(v, "queue", (0, S.yq + 2, S.zq + 1), 2.8, "grisc")


@espece
def oiseau_tonnerre(v):
    S = oiseau(v, "indigo", None, corps=(8.4, 8.4, 10), haut=7, tete=(7.6, 7, 7), pat="soufre", avance=4, ecart=3.6, rp=1.4)
    v.tache((0, -7, S.zc), (6, 4.4, 8), "bleuf", parties={"corps"})
    eclair(v, "corps", (1.4, -7.4, S.zc + 6), 11, r=1.6)
    bec(v, S, "soufre", l=5, w=3, h=3, crochu=True)
    visage(v, S, x=2, l=5, h=5, iris="cyan", bord="nuitf", joue=False, dk=1)
    for s in G:
        chaine(v, "tete", [(s * 4, S.T.y - 2, S.T.z + 5, 2.4), (s * 9, S.T.y + 2, S.T.z + 12, 1.8), (s * 10, S.T.y + 5, S.T.z + 19, 0.6)], "indigo")
        v.peindre(lambda x, y, z: z > S.T.z + 13, "cyan", parties={"tete"}, de="indigo")
    houppe(v, S, ["cyan", "soufre"], n=3, h=8, dy=6)
    ailes(v, S, ["indigo", "bleu", "ciel", "soufre"], env=33, h=32, y=3, os="nuitf")
    eventail(v, S, ["indigo", "soufre"], n=5, lg=15, ouvre=18, incl=-0.15, r=2.6)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        eclair(v, n, (s * 22, 1.6, S.zc + 21), 13, r=1.6, s=s)
        eclair(v, n, (s * 36, 1.6, S.zc + 12), 13, r=1.3, s=s)
    nuage(v, "corps", (0, 2, 3.4), 6.4, "gris", "grisf")
    anneau(v, "corps", (0, 0, S.zc + 7), (7.4, 7), 1.1, "or")


# ================================================================== 36 Arc-en-ciel
ARC = ("rouge", "orange", "jaune", "vert", "ciel", "bleu", "violet")


@espece
def perruche(v):
    S = oiseau(v, "ciel", None, corps=(6, 6, 7.6), haut=4, tete=(7, 6.4, 6.6), pat="rosec")
    v.peindre(lambda x, y, z: z < S.zc - 2, "vert", parties={"corps"})
    v.peindre(lambda x, y, z: S.zc - 2 <= z < S.zc + 2, "menthe", parties={"corps"})
    v.peindre(lambda x, y, z: z > S.T.z + 1.5, "jaune", parties={"tete"}, de="ciel")
    v.peindre(lambda x, y, z: z > S.T.z + 4, "corail", parties={"tete"}, de="jaune")
    bec(v, S, "peche", l=2.4, w=1.9, h=1.9, crochu=True)
    visage(v, S, x=1, l=4, h=5)
    ailes(v, S, ["corail", "ambre", "jaune", "vert", "ciel"], env=17, h=17, y=2, os="rouge")
    eventail(v, S, ["bleu", "violet", "rose"], n=5, lg=12, ouvre=13, incl=-0.4, r=1.6)
    houppe(v, S, ["rose", "corail", "jaune"], n=3, h=5)


@espece
def poney(v):
    S = quad(v, "nacre", None, corps=(7, 9, 6.6), haut=7, rx=2.2, pied="rose", tete=(7.4, 6.8, 6.6), cou=3, avance=2, rcou=5)
    museau(v, S, r=(4, 3.6, 3), coul="rosec", nez=None)
    v.motif("tete", -2, int(S.m.z), ["n..n", ".nn."], {"n": "rosef"})
    visage(v, S, x=2, l=4, h=5, iris="violet")
    oreilles(v, S, "droite", "nacre", "rose", h=4)
    for k in range(7):
        t = k / 6
        x = (k - 3) * 1.5
        chaine(v, "tete", [(x * 0.4, S.T.y - 3 + t * 5, S.T.z + 6, 2), (x, S.T.y + 3 + t * 4, S.T.z + 4 - t * 2, 2.2), (x * 1.4, S.T.y + 7 + t * 2, S.T.z - 3 - t * 4, 1)], ARC[k])
        chaine(v, "queue", [(x * 0.4, S.yq - 1, S.zq + 1, 1.5), (x * 0.9, S.yq + 6, S.zq + 3, 1.8), (x * 1.2, S.yq + 9, S.zq - 5, 1.6), (x * 1.3, S.yq + 7, S.zq - 10, 0.8)], ARC[k])
    # arc-en-ciel sur la croupe
    for s in G:
        for k, c in enumerate(("rouge", "jaune", "ciel")):
            v.peindre(lambda x, y, z: s * x > 3 and 3 - k <= math.hypot(y - 7, z - S.zc + 2) < 4 - k + 0.6 and z > S.zc - 2, c, parties={"corps"}, de="nacre")
    fleur(v, "tete", (5.5, S.T.y - 2, S.T.z + 6), 2, "blanc")


# ================================================================== 37 Aurore
@espece
def lievre_aurore(v):
    S = quad(v, "nuit", "menthe", corps=(6, 8, 6), haut=6.5, rx=1.9, pied="aurore", tete=(7.2, 6.4, 6.4))
    museau(v, S, r=(3.4, 2.6, 2.3), coul="menthe", nez="violet", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="aurore")
    oreilles(v, S, "longue", "nuit", "aurore", h=18)
    v.peindre(lambda x, y, z: z > S.T.z + 17 + math.sin(x), "cyan", parties={"tete"}, de="nuit")
    v.peindre(lambda x, y, z: z > S.T.z + 14, "violet", parties={"tete"}, de="nuit")
    for z0, c in ((2.4, "aurore"), (4.2, "cyan"), (5.6, "violet")):
        v.peindre(lambda x, y, z: z > S.zc + z0 + math.sin(y * 0.8) * 0.8, c, parties={"corps"}, de="nuit" if c == "aurore" else None)
    queue(v, S, "pompon", "aurore")
    semis(v, ("nuit",), ("blanc", "cyan", "soufre"), seuil=4)
    etoile(v, "tete", (0, S.T.y - 5.6, S.T.z + 5), 1.8, "soufre", ep=0.8)


@espece
def loup_aurore(v):
    S = quad(v, "nuit", None, corps=(7.4, 11.5, 7), haut=10, rx=2.2, pied="cyan", tete=(8, 7, 6.8), avance=2, griffes="blanc")
    tete_c = lambda x, y, z: y < S.T.y - 2 and z < S.T.z
    v.peindre(tete_c, "menthe", parties={"tete"})
    museau(v, S, r=(3.6, 4.6, 2.7), coul="menthe", nez="nuitf")
    visage(v, S, x=2, l=4, h=5, iris="aurore")
    oreilles(v, S, "pointe", "nuit", "aurore", h=8)
    # crinière et dos en rideaux d'aurore
    couls = ("aurore", "cyan", "violet", "rose")
    for k in range(12):
        t = k / 11
        y = S.T.y + 1 + t * 19
        z = S.T.z + 5 if t < 0.3 else S.dos(y)
        h = 9 - abs(t - 0.3) * 6
        p = "tete" if t < 0.3 else "corps"
        for s in G:
            chaine(v, p, [(s * 2, y, z - 1, 2.2), (s * 3.4, y + 2.5, z + h * 0.6, 1.6), (s * 2.6, y + 5, z + h, 0.5)], couls[(k + (s > 0)) % 4])
    q = [(0, S.yq - 1, S.zq, 2.4), (0, S.yq + 6, S.zq + 3, 4.4), (0, S.yq + 11, S.zq + 11, 5), (0, S.yq + 9, S.zq + 19, 3.2), (0, S.yq + 12, S.zq + 24, 0.8)]
    chaine(v, "queue", q, "violet")
    v.peindre(lambda x, y, z: z > S.zq + 8 + math.sin(x + y), "cyan", parties={"queue"})
    v.peindre(lambda x, y, z: z > S.zq + 14 + math.sin(x + y), "aurore", parties={"queue"})
    semis(v, ("nuit",), ("blanc", "cyan", "soufre"), seuil=4)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 2 <= z < 5, "violet", parties={f"patte{n}"})


# ================================================================== 38 Îles flottantes
@espece
def ecureuil_volant(v):
    S = quad(v, "brunc", "creme", corps=(5.6, 8, 5.4), haut=6, rx=1.6, pied="peche", tete=(7.4, 6.2, 6.2))
    museau(v, S, r=(3, 2.4, 2.2), coul="creme", nl=2)
    visage(v, S, x=1, l=5, h=6)
    oreilles(v, S, "ronde", "brunc", "peche", h=2.6)
    for s, n in ((1, "aileG"), (-1, "aileD")):  # membrane tendue
        v.forme(n, (min(s * 4, s * 17), -5, S.zc - 2), (max(s * 4, s * 17), 13, S.zc + 7),
                lambda x, y, z: abs(y - 3.6) < 8.5 - (abs(x) - 4) * 0.18 - 2.4 * math.exp(-((abs(x) - 11) / 4) ** 2) and abs(z - S.zc - 0.02 * (abs(x) - 4) ** 2) < 0.95, "caramel")
        v.peindre(lambda x, y, z: abs(x) > 15, "creme", parties={n})
        for y in (-4, 11):
            boule(v, n, (s * 16.5, y, S.zc + 3), 1.8, "peche")
    q = [(0, S.yq - 1, S.zq, 2), (0, S.yq + 6, S.zq + 2, 3), (0, S.yq + 14, S.zq + 2, 3.2), (0, S.yq + 19, S.zq + 4, 1.2)]
    chaine(v, "queue", q, "brunc")
    lunettes(v, S, "cyan", "cuivre")
    v.voile("corps", [(-4, S.zc + 4), (4, S.zc + 4), (0, S.zc - 2)], -6.6, 1.6, "rouge")


@espece
def tortue_ile(v):
    S = tortue(v, "mousse", "brunc", "vertf", corps=(11, 12, 5), haut=6, tete=(7, 6.6, 6), pied="mousse")
    v.peindre(lambda x, y, z: z > S.haut - 4.5 + math.sin(x * 0.9) + math.cos(y * 0.8), "vert", parties={"corps"}, de="brunc")
    visage(v, S, x=2, l=4, h=5)
    v.motif("tete", -3, int(S.T.z - 2.5), ["n....n", ".nnnn."], {"n": "noir"})
    z = S.haut - 1
    # l'île : montagne, cascade, palmier, maisonnette, dessous rocheux et nageoires
    for k in range(4):
        v.ell("corps", (-3, 7, z + k * 3.4), (6.4 - k * 1.3, 5.6 - k * 1.1, 3), "gris" if k < 3 else "neige", p=2.5)
    v.box("corps", (-4, 0.6, z - 3), (-1.6, 3.4, z + 8), "cyan")
    v.box("corps", (-5, -3, z - 2.6), (0, 2, z - 0.4), "aqua")
    arbre(v, "corps", (6, 3, z - 1), 7, 4, fruits="corail")
    arbre(v, "corps", (5, 11, z - 2), 5, 3.4, feuilles=("lime", "vert"))
    v.box("corps", (3, -5, z - 2.4), (8, -0.5, z + 2), "creme")
    for k in range(3):
        v.box("corps", (2.4 + k, -5.4, z + 2 + k), (8.6 - k, 0, z + 3 + k), "rouge")
    v.box("corps", (4.8, -5.6, z - 2), (6.4, -4.8, z + 0.6), "brun")
    for x, y, h in ((0, 3, 0.4), (4, 7, 1.6), (-5, -1, 1.6)):
        v.seg("corps", (x, y, S.zc - 4), (x * 0.8, y, h), 3, 0.6, "gris", dessous=True)
    nuage(v, "corps", (-10, 10, z + 11), 2.8)
    nuage(v, "corps", (10, -3, z + 12), 2.4)


@espece
def griffon(v):
    S = quad(v, "caramel", None, corps=(8, 12.5, 7.6), haut=10, rx=2.6, tete=(7.6, 7, 7), cou=6, avance=4, rcou=5.4, griffes="encre", tetec="neige")
    v.peindre(lambda x, y, z: y < -3.4, "neige", parties={"corps"})
    v.peindre(lambda x, y, z: True, "neige", parties={"tete"}, de="caramel")
    for n in (1, 2):
        v.peindre(lambda x, y, z: z < 9, "ambre", parties={f"patte{n}"})
    for k in range(18):  # plastron de plumes
        a = math.radians(180 + (k % 6) * 36)
        zz = S.zc + 9 - (k // 6) * 4
        v.seg("corps", (math.cos(a) * 5.5, -5 + math.sin(a) * 4, zz), (math.cos(a) * 8, -5 + math.sin(a) * 7, zz - 4), 2.2, 0.8, ("neige", "creme", "beurre")[k // 6])
    bec(v, S, "ambre", l=5, w=3, h=3, crochu=True)
    visage(v, S, x=2, l=4, h=5, iris="emeraude", joue=True, dk=1)
    aigrettes(v, S, "caramel", h=7)
    houppe(v, S, ["neige", "creme"], n=3, h=5, dy=6)
    ailes(v, S, ["chocolat", "caramel", "beurre", "neige"], env=32, h=30, y=2, os="brun")
    queue(v, S, "fine", "caramel", "chocolat", lg=1.2)
    boule(v, "queue", S.bq, 3, "chocolat")
    anneau(v, "tete", (0, S.T.y + 5, S.T.z - 7.4), (6, 5.4), 1.2, "or")
    v.box("tete", (-2, S.T.y - 2.4, S.T.z - 10), (2, S.T.y, S.T.z - 6), "emeraude")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 4 <= z < 5.6, "or", parties={f"patte{n}"})


# ================================================================== 39 Palais céleste
@espece
def colombe(v):
    S = oiseau(v, "blanc", None, corps=(6.2, 6.6, 7), haut=4, tete=(6.8, 6.2, 6.2), pat="or", avance=3)
    repeindre(v, {"blanc": "nacre"})
    bec(v, S, "or", l=2.6, w=1.7, h=1.6)
    visage(v, S, x=1, l=4, h=5, iris="ambre")
    ailes(v, S, ["nacre", "beurre", "or"], env=20, h=20, y=2, os="or")
    eventail(v, S, ["nacre", "or"], n=5, lg=9, ouvre=20, incl=0.1)
    aureole(v, "tete", (0, S.T.y + 2, S.T.z + 9), 4.4, 0.9, "or")
    anneau(v, "corps", (0, 0, S.zc + 5), (5.2, 5), 0.9, "or")
    chaine(v, "tete", [(-5, S.T.y - 9, S.T.z - 2, 0.7), (4, S.T.y - 9, S.T.z - 1, 0.7)], "brunc")
    for x in (-5, -2, 1, 4):
        feuille(v, "tete", (x, S.T.y - 9, S.T.z - 1.6), (x + 1.5, S.T.y - 9, S.T.z + 2), "vert", r=1.1)


@espece
def lion_gardien(v):
    S = quad(v, "emeraude", None, corps=(8.6, 10.5, 8), haut=8, rx=3.2, tete=(9.4, 7.6, 7.8), avance=2, griffes="or", bracelet="or", pied="turqf")
    repeindre(v, {"emeraude": "turq"})
    v.tache((0, -8, S.zc), (6, 5, 6), "beurre", parties={"corps"})
    # crinière en boucles d'or
    for rang, (R, n) in enumerate(((9.5, 11), (7.6, 9), (4.4, 6))):
        for k in range(n):
            a = math.radians(-50 + 280 * k / (n - 1))
            q = (math.cos(a) * R, S.T.y + 1.4 + rang * 2.3, S.T.z + 1.4 + math.sin(a) * R * 0.95)
            boule(v, "tete", q, 3, "or", p=2.4)
            v.tache((q[0], q[1] - 3, q[2]), (1.2, 1.4, 1.2), "rouge", parties={"tete"}, de="or")
    v.ell("tete", (0, S.T.y, S.T.z), (9, 7.6, 7), "turq", p=2.5)
    v.ell("tete", (0, S.T.y - 6.5, S.T.z - 2), (5.6, 3.4, 3), "turq", p=2.6)
    boule(v, "tete", (0, S.T.y - 10, S.T.z - 0.6), 1.8, "or")
    v.box("tete", (-4.5, S.T.y - 9, S.T.z - 6), (4.5, S.T.y - 5, S.T.z - 4), "rouge")
    for x in (-4, -2, 1, 3):
        v.box("tete", (x, S.T.y - 9.6, S.T.z - 5), (x + 1, S.T.y - 8, S.T.z - 3.6), "blanc")
    visage(v, S, x=3, l=5, h=5, iris="rouge", bord="or", joue=False, dk=1)
    boule(v, "tete", (0, S.T.y - 3, S.T.z + 8), 2.4, "rouge")
    for k in range(5):
        a = math.radians(30 + k * 30)
        chaine(v, "queue", [(0, S.yq - 1, S.zq, 2.4), (math.cos(a) * 5, S.yq + 4, S.zq + math.sin(a) * 6, 2.6), (math.cos(a) * 9, S.yq + 5, S.zq + 3 + math.sin(a) * 11, 0.9)], "or" if k % 2 else "ambre")
    # patte posée sur une boule de jade
    boule(v, "patte1", (6.4, -9.5, 4), 4, "menthe", p=2.2)
    v.peindre(lambda x, y, z: int(x + z) % 4 == 0, "or", parties={"patte1"}, de="menthe")


@espece
def qilin(v):
    S = quad(v, "beurre", "corail", corps=(7.4, 11.5, 7.2), haut=12, rx=2, pied="or", tete=(6.8, 7, 6.4), cou=8, avance=5, rcou=4.6)
    # écailles de nacre et de jade
    v.peindre(lambda x, y, z: z > S.zc - 1 and (int(y + 60) + int(z * 1.2)) % 3 == 0 and int(x + 60) % 2 == 0, "turq", parties={"corps"}, de="beurre")
    v.peindre(lambda x, y, z: z > S.zc - 1 and (int(y + 60) + int(z * 1.2)) % 3 == 1 and int(x + 60) % 4 == 1, "or", parties={"corps"}, de="beurre")
    museau(v, S, r=(4, 5, 3.2), coul="beurre", nez=None)
    for s in G:
        boule(v, "tete", (s * 1.9, S.m.y + 0.6, S.m.z + 1), 1.3, "corail")
        chaine(v, "tete", [(s * 3, S.m.y + 1, S.m.z, 0.9), (s * 8, S.m.y - 3, S.m.z - 3, 0.8), (s * 11, S.m.y - 2, S.m.z + 2, 0.6)], "or")
    visage(v, S, x=2, l=4, h=5, iris="turq")
    cornes(v, S, "bois", "or", "corail", h=13)
    oreilles(v, S, "cote", "beurre", "corail", h=5)
    for k in range(11):  # crinière et dos de flammes de jade
        t = k / 10
        y = S.T.y - 1 + t * 24
        z = S.T.z + 6 - t * 12 if t < 0.45 else S.dos(y)
        p = "tete" if t < 0.45 else "corps"
        chaine(v, p, [(0, y, z - 1, 2.4), (0, y + 3, z + 3, 2), (0, y + 6, z + 6.5 - t * 2, 0.7)], ("turq", "aurore", "cyan")[k % 3])
    for k in range(3):
        x = (k - 1) * 3
        chaine(v, "queue", [(0, S.yq - 1, S.zq, 2), (x, S.yq + 6, S.zq + 5, 2.8), (x * 1.6, S.yq + 9, S.zq + 13, 2.2), (x * 1.2, S.yq + 6, S.zq + 19, 0.7)], ("turq", "aurore", "cyan")[k])
    for n, (s, y) in enumerate(((1, -3.4), (-1, -3.4), (1, 9.4), (-1, 9.4)), 1):  # petites flammes aux sabots
        for d in G:
            chaine(v, f"patte{n}", [(s * 4.4 + d * 1.6, y + 1, 3, 1.4), (s * 4.4 + d * 3.4, y + 3.4, 6.6, 0.5)], "corail" if d > 0 else "soufre")
    boule(v, "corps", (0, S.m.y - 2, S.zc + 2), 3, "cyan")
    anneau_incline(v, "corps", (0, S.m.y - 2, S.zc + 2), 4.6, "or", ep=0.7, haut=0.7)
    aureole(v, "tete", (0, S.T.y + 4, S.T.z + 4), 13, 1, "or")


# ================================================================== 40 Stratosphère
@espece
def oie_aviatrice(v):
    S = oiseau(v, "neige", None, corps=(6.4, 8.6, 6.6), haut=4, tete=(6, 6, 5.6), cou=6, avance=5, pat="orange", palme=True, rcou=2.8)
    v.ell("tete", (0, S.T.y - 6.6, S.T.z - 1.4), (3, 4, 1.7), "orange", p=2.5)
    visage(v, S, x=1, l=4, h=5)
    v.ell("tete", (0, S.T.y + 1.4, S.T.z + 1.6), (6.8, 5.6, 5.4), "chocolat", p=2.4)  # casque de cuir
    lunettes(v, S, "cyan", "cuivre")
    for s in G:
        v.ell("tete", (s * 6.2, S.T.y + 1, S.T.z - 2.4), (1.4, 2.4, 3.4), "chocolat", p=2.4)
    anneau(v, "tete", (0, S.T.y + 3.4, S.T.z - 7), (4.2, 4), 1.4, "rouge")
    chaine(v, "tete", [(2, S.T.y + 6, S.T.z - 7, 1.6), (4, S.T.y + 12, S.T.z - 4, 1.8), (6, S.T.y + 18, S.T.z - 5, 1)], "rouge")
    ailes(v, S, ["neige", "grisc", "bleu"], env=19, h=16, y=2, os="blanc")
    eventail(v, S, ["neige"], n=3, lg=7, ouvre=22, incl=0.4)
    v.peindre(lambda x, y, z: z > S.zc - 1 and 2 < y < 7, "brunc", parties={"corps"})
    v.box("corps", (-3.4, 3, S.zc + 5), (3.4, 9, S.zc + 10), "cuivre")
    for s in G:
        flamme(v, "corps", (s * 1.8, 11.5, S.zc + 5.4), 1.3)


@espece
def ours_ballon(v):
    S = quad(v, "neige", None, corps=(7, 7.5, 6.6), haut=3.4, rx=2.4, pied="lavande", tete=(8, 6.8, 6.6))
    repeindre(v, {"neige": "peche"})
    museau(v, S, r=(3.8, 2.6, 2.6), coul="creme", nl=3)
    visage(v, S, x=2, l=4, h=5)
    oreilles(v, S, "ronde", "peche", "corail", h=2.8)
    queue(v, S, "pompon", "peche", lg=0.7)
    # nacelle et ballon rayé
    anneau(v, "corps", (0, 3, S.zc - 1), (8.8, 9.6), 1.8, "caramel")
    anneau(v, "corps", (0, 3, S.zc + 1.6), (9, 9.8), 1, "brun")
    zb = S.T.z + 26
    for sx in G:
        for dy in (-5, 11):
            v.seg("corps", (sx * 8.4, 3 + (dy - 3) * 0.95, S.zc + 1), (sx * 5, 3 + (dy - 3) * 0.5, zb - 13), 0.6, 0.6, "brun")
    v.ell("corps", (0, 3, zb), (15, 15, 15.5), "rouge", p=2.1)
    v.seg("corps", (0, 3, zb - 12), (0, 3, zb - 18), 6.4, 4.4, "rouge")
    bandes = ("rouge", "blanc", "ambre", "blanc", "cielf", "blanc")
    for k, c in enumerate(bandes):
        v.peindre(lambda x, y, z: z > zb - 19 and int((math.degrees(math.atan2(y - 3, x)) + 360) / 30) % 6 == k, c, parties={"corps"}, de="rouge" if c != "rouge" else None)
    v.peindre(lambda x, y, z: abs(z - zb) < 1.6 and math.hypot(x, y - 3) > 12, "or", parties={"corps"})
    etoile(v, "corps", (0, -12.4, zb), 4.4, "soufre", ep=1.2)
    flamme(v, "corps", (0, 3, zb - 20), 1.5)


@espece
def raie_celeste(v):
    v.forme("corps", (-10, -13, 7), (10, 16, 17), lambda x, y, z: (x / 10) ** 2 + ((y - 1.5) / 14) ** 2 + ((z - 12) / 4.4) ** 2 <= 1, "bleuf")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.forme(n, (min(s * 7, s * 31), -14, 8), (max(s * 7, s * 31), 16, 27),
                lambda x, y, z: abs(x) > 7 and abs(y - 1 - (abs(x) - 7) * 0.2) < 13 * (1 - (abs(x) - 7) / 24) ** 0.75 and abs(z - 12 - ((abs(x) - 7) / 24) ** 2 * 12) < 1.9 - (abs(x) - 7) * 0.035, "bleuf")
        v.peindre(lambda x, y, z: abs(x) > 17, "bleu", parties={n})
        v.peindre(lambda x, y, z: abs(x) > 25, "ciel", parties={n})
    v.ell("tete", (0, -10, 13), (8, 6, 5), "bleuf", p=2.4)
    v.peindre(lambda x, y, z: z < 10.4, "cielc", parties={"corps", "tete"})
    for s in G:
        chaine(v, "tete", [(s * 6, -14, 12, 2), (s * 6.4, -19, 11, 1.4)], "bleu")
    S = repere(0, -10, 14, (8, 6, 5))
    visage(v, S, x=2, l=5, h=5, iris="cyan", dk=0)
    semis(v, ("bleuf", "bleu"), ("blanc", "soufre", "cyan"), seuil=6)
    # constellation sur le dos
    pts = [(-4, -3), (0, 1), (5, 0), (3, 6), (-3, 8)]
    for (a, b), (c, d) in zip(pts, pts[1:]):
        v.seg("corps", (a, b, 16.2), (c, d, 16.2), 0.7, 0.7, "cyan")
    for a, b in pts:
        etoile(v, "corps", (a, b, 16.6), 1.9, "soufre", ep=0.8)
    for x in (-2.4, 2.4):
        chaine(v, "queue", [(x * 0.5, 14, 12, 2), (x, 24, 13, 1.4), (x * 2, 34, 17, 1), (x * 1.6, 40, 16, 0.6)], "bleu")
        etoile(v, "queue", (x * 1.6, 40, 16.4), 2.4, "soufre")
    nuage(v, "corps", (0, 6, 3.4), 5)


# ================================================================== 41 Station orbitale
@espece
def hamster_astro(v):
    S = quad(v, "blanc", None, corps=(7, 7, 7), haut=4, rx=2.3, pied="orange", tete=(8, 6.6, 6.6), tetec="caramel+")
    tete_joues = lambda x, y, z: z < S.T.z and y < S.T.y
    v.peindre(tete_joues, "creme", parties={"tete"})
    museau(v, S, r=(2.8, 2, 1.9), coul="creme", nez="rose", nl=2)
    visage(v, S, x=2, l=4, h=5)
    casque(v, S, "blanc", "or")
    for s in G:
        v.ell("tete", (s * 6, S.T.y + 1, S.T.z + 9), (2.4, 1.8, 2.4), "caramel+")
        v.ell("tete", (s * 9.4, S.T.y + 1.5, S.T.z), (1.4, 2.6, 2.6), "orange", p=2.6)
    v.seg("tete", (6, S.T.y + 3, S.T.z + 5), (8.4, S.T.y + 3, S.T.z + 14), 0.7, 0.7, "gris")
    boule(v, "tete", (8.4, S.T.y + 3, S.T.z + 14.6), 1.4, "rouge")
    v.box("corps", (-3.4, -5.4, S.zc - 1), (3.4, -3, S.zc + 3), "acierf")
    for x, c in ((-2.6, "rouge"), (-0.6, "soufre"), (1.4, "aurore")):
        v.box("corps", (x, -6.2, S.zc), (x + 1.2, -4.6, S.zc + 1.6), c)
    v.box("corps", (-4.6, 8, S.zc - 4), (4.6, 12.5, S.zc + 6), "grisc")
    for s in G:
        v.seg("queue", (s * 2.6, 11, S.zc - 4), (s * 2.6, 11, S.zc - 6.4), 1.8, 2.2, "acierf")
        chaine(v, "queue", [(s * 2.6, 11, S.zc - 6.6, 1.5), (s * 2.6, 11, 0.6, 0.6)], "cyan")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3 <= z < 4.4, "orange", parties={f"patte{n}"})


@espece
def robochien(v):
    S = quad(v, "argent", None, corps=(6.6, 10.5, 6), haut=9, rx=1.8, pied="acierf", tete=(7.6, 7, 6.4), avance=2, p=4)
    v.ell("tete", (0, S.T.y, S.T.z), (7.6, 7, 6.4), "argent", p=4)
    v.peindre(lambda x, y, z: int(y + 60) % 7 == 0, "acierf", parties={"corps"})
    v.peindre(lambda x, y, z: z < S.zc - 3, "acier", parties={"corps"})
    v.ell("tete", (0, S.T.y - 7.5, S.T.z - 2.6), (3.8, 3.6, 2.8), "acier", p=4)
    v.box("tete", (-1.5, S.T.y - 12, S.T.z - 1.6), (1.5, S.T.y - 10, S.T.z + 0.4), "encre")
    # visière à diodes
    v.box("tete", (-6.6, S.T.y - 8, S.T.z + 0.5), (6.6, S.T.y - 5, S.T.z + 5), "encre")
    v.motif("tete", 2, int(S.T.z + 4), [".cc.", "c..c"], {"c": "cyan"})
    v.motif("tete", -6, int(S.T.z + 4), [".cc.", "c..c"], {"c": "cyan"})
    for s in G:  # oreilles-paraboles, roues dentées aux articulations
        v.seg("tete", (s * 6, S.T.y + 1, S.T.z + 4), (s * 8, S.T.y + 1, S.T.z + 11), 1.2, 1, "acierf")
        v.ell("tete", (s * 8.4, S.T.y, S.T.z + 12), (3, 1.2, 3), "orange")
        boule(v, "tete", (s * 8.4, S.T.y - 1.4, S.T.z + 12), 1.2, "cyan")
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 9), (-1, 9)), 1):
        v.ell(f"patte{n}", (s * 6.6, y, S.zc - 1), (2, 3.4, 3.4), "orange")
        v.ell(f"patte{n}", (s * 8, y, S.zc - 1), (1, 1.6, 1.6), "acierf")
        v.peindre(lambda x, a, z: 3 < z < 6, "acierf", parties={f"patte{n}"})
    for k in range(4):
        boule(v, "queue", (0, S.yq + 1 + k * 1.6, S.zq + 1 + k * 3), 1.7, "acier" if k % 2 else "orange")
    boule(v, "queue", (0, S.yq + 8, S.zq + 14), 2.2, "cyan")
    v.box("corps", (-2.6, 0, S.zc + 5), (2.6, 7, S.zc + 7.6), "cyan")
    v.peindre(lambda x, y, z: int(y + 60) % 2 == 0, "bleu", parties={"corps"}, de="cyan")
    anneau(v, "tete", (0, S.T.y + 4, S.T.z - 6), (5.4, 4.8), 1.1, "orange")


@espece
def mecha_singe(v):
    S = robot(v, "argent", "acierf", "cyan", corps=(10, 7.5, 9), haut=10, tete=(8, 7, 6.6), poing=5.4, accent="orange")
    T = S.T
    for s in G:  # oreilles et masque de singe
        v.ell("tete", (s * 8.6, T.y, T.z), (3, 2, 3.6), "orange", p=3)
        v.ell("tete", (s * 9, T.y - 1.6, T.z), (1.8, 1, 2.2), "acierf", p=3)
    v.ell("tete", (0, T.y - 4, T.z - 2.4), (6, 5, 3.8), "blanc", p=3)
    v.box("tete", (-6.4, T.y - 8, T.z), (6.4, T.y - 4, T.z + 4), "encre")
    for i0 in (1, -5):
        v.motif("tete", i0, int(T.z + 3), ["cccc", "cbbc", "cccc"], {"c": "cyan", "b": "blanc"})
    v.motif("tete", -3, int(T.z - 3), ["n....n", ".nnnn."], {"n": "acierf"})
    v.box("tete", (-1.5, T.y - 3, T.z + 6), (1.5, T.y + 5, T.z + 9), "orange")
    v.seg("tete", (4, T.y + 2, T.z + 5), (6, T.y + 2, T.z + 15), 0.8, 0.8, "acierf")
    boule(v, "tete", (6, T.y + 2, T.z + 16), 1.8, "rouge")
    # réacteur, blason, propulseurs
    v.ell("corps", (0, -5.6, S.zc + 1), (4.6, 2, 4.6), "acierf")
    v.ell("corps", (0, -6.8, S.zc + 1), (3.2, 1.8, 3.2), "cyan")
    v.ell("corps", (0, -7.8, S.zc + 1), (1.4, 1.4, 1.4), "blanc")
    for s in G:
        v.box("corps", (s * 7.6 - 1.6, -6.4, S.zc - 3), (s * 7.6 + 1.6, -5, S.zc + 6), "orange")
        v.seg("corps", (s * 5, 10, S.zc + 7), (s * 5, 11, S.zc - 4), 3.2, 3.6, "acier")
        flamme(v, "corps", (s * 5, 11, S.zc - 9), 1.8, couls=("cyan", "ciel", "blanc"))
        q = "patte1" if s > 0 else "patte2"
        v.ell(q, (s * 13.4, 1, S.zc + 8), (5.4, 5.2, 2.6), "orange", p=3)
        v.peindre(lambda x, y, z: 10 <= z < 12, "cyan", parties={q})
        for d in (-3, 0, 3):
            v.box(q, (s * 15 + d - 1, -10, 0), (s * 15 + d + 1, -7.4, 4), "acierf")
    chaine(v, "queue", [(0, 8, 10, 2), (0, 15, 9, 1.9), (0, 21, 14, 1.8), (0, 20, 23, 1.7), (0, 15, 26, 1.6), (0, 13, 22, 1.4)], "acier")
    anneaux(v, "orange", pas=4, ep=1, de="acier")


# ================================================================== 42 Lune
@espece
def lapin_lune(v):
    S = quad(v, "lavande", "neige", corps=(6.8, 7.6, 6.8), haut=5, rx=2.2, pied="neige", tete=(8, 6.8, 6.8))
    repeindre(v, {"lavande": "grisc"})
    museau(v, S, r=(3.6, 2.4, 2.3), coul="neige", nez="rose", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="ciel")
    oreilles(v, S, "longue", "grisc", "lavande", h=16)
    taches(v, "gris", n=9, r=1.8, parties=("corps", "tete"), de="grisc", coeur="grisf")
    queue(v, S, "pompon", "neige")
    v.motif("tete", -2, int(S.T.z + 6), [".jj.", "jj..", "jj..", ".jj."], {"j": "soufre"})
    # croissant de lune en balancelle
    for k in range(15):
        a = math.radians(195 + k * 10.7)
        r = 3.4 * math.sin(math.pi * (k + 0.7) / 15.4)
        boule(v, "corps", (math.cos(a) * 14, 3, 15 + math.sin(a) * 13), max(0.8, r), "soufre", dessous=True)
    # maillet et mochi
    v.seg("patte1", (7, -8, 6), (7, -8, 16), 0.9, 0.9, "brunc")
    v.seg("patte1", (4, -8, 17), (10, -8, 17), 2.4, 2.4, "caramel")


@espece
def papillon_lune(v):
    chaine(v, "corps", [(0, 7, 14, 2.4), (0, 3, 19, 4), (0, 0, 24, 4)], "neige")
    v.peindre(lambda x, y, z: int(z) % 4 < 2, "menthe", parties={"corps"})
    for k in range(9):
        a = k * 0.7
        boule(v, "corps", (math.cos(a) * 4, -1 + math.sin(a) * 3, 25.5), 2.2, "neige")
    v.ell("tete", (0, -3, 31), (7.2, 6.4, 6.2), "neige", p=2.4)
    S = repere(0, -3, 31, (7.2, 6.4, 6.2), corps=(4, 4, 6), zc=22)
    visage(v, S, x=1, l=5, h=6, iris="aurore")
    for s in G:  # antennes plumeuses
        chaine(v, "tete", [(s * 3, -4, 36, 1.1), (s * 7, -5, 42, 1), (s * 12, -5, 45, 0.7)], "or")
        for t in (0.25, 0.5, 0.75, 1):
            x, z = s * (3 + 8 * t), 36 + 9 * t
            v.seg("tete", (x, -5, z), (x + s * 2.4, -5, z - 2.6), 0.7, 0.6, "soufre")
    ailes(v, S, ["emeraude", "menthe", "cristal", "soufre"], env=30, h=34, z=11, y=3, genre="papillon", x0=2)
    for s, n in ((1, "aileG"), (-1, "aileD")):  # longues traînes et lunes en ocelles
        chaine(v, n, [(s * 12, 3.6, 13, 3.6), (s * 16, 3.6, 4, 2.6), (s * 12, 3.6, 0.8, 1.4)], "menthe", dessous=True)
        for x, z, r in ((20, 36, 4), (14, 17, 3)):
            v.ell(n, (s * x, 1.4, z), (r, 1.4, r), "violet", p=2)
            v.ell(n, (s * x, 0.9, z), (r * 0.72, 1.4, r * 0.72), "soufre", p=2)
            v.ell(n, (s * (x + r * 0.3), 0.4, z + r * 0.15), (r * 0.5, 1.4, r * 0.5), "violet", p=2)
    v.ell("queue", (0, 8.5, 11), (1.8, 1.8, 3), "menthe")
    for n, s in enumerate((1, -1, 1, -1), 1):
        v.seg(f"patte{n}", (s * 2.4, -1 if n < 3 else 5, 17), (s * 4.6, -4 if n < 3 else 6, 11), 0.9, 0.7, "or")
    v.motif("tete", -2, 36, [".jj.", "jj..", ".jj."], {"j": "soufre"})


# ================================================================== 43 Mars
@espece
def souris_mars(v):
    S = quad(v, "corail", "peche", corps=(5.8, 7.6, 5.8), haut=5, rx=1.7, pied="peche", tete=(7.4, 6.6, 6.2))
    repeindre(v, {"corail": "rouille+"})
    v.seg("tete", (0, S.T.y - 5, S.T.z - 1.6), (0, S.T.y - 9, S.T.z - 1.6), 3, 1.8, "peche")
    boule(v, "tete", (0, S.T.y - 10.4, S.T.z - 1), 1.4, "rose")
    visage(v, S, x=2, l=4, h=5, iris="toxique")
    oreilles(v, S, "ronde", "rouille+", "rose", h=5.4)
    antennes(v, S, "rouille", "toxique", h=7, x=1.5, ecart=2.4)
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.3), (0, S.yq + 7, S.zq - 3, 1.1), (0, S.yq + 12, S.zq + 3, 1), (0, S.yq + 10, S.zq + 9, 0.8)], "peche")
    boule(v, "queue", (0, S.yq + 10, S.zq + 10), 1.5, "toxique")
    # fromage-météorite
    v.voile("corps", [(-4.5, 1), (4.5, 1), (4.5, 6)], -10, 4, "ambre")
    for x, z in ((2, 2), (3, 4), (0, 2.4)):
        v.tache((x, -10, z), (0.9, 1.4, 0.9), "orange", parties={"corps"}, de="ambre")


@espece
def scorpion_mars(v):
    S = crustace(v, "rouille", "cuivre", corps=(9, 11, 5.6), haut=5, pince="grisc", taille=1.2, dard="toxique")
    v.peindre(lambda x, y, z: int(y + 40) % 5 == 0, "toxique", parties={"corps"}, de="rouille")
    v.peindre(lambda x, y, z: z > S.dos(y) - 1.6 and abs(x) < 6 and 0 < y < 12, "grisc", parties={"corps"})
    visage(v, S, x=2, l=4, h=5, iris="toxique", joue=False, dk=1)
    v.motif("tete", -3, int(S.T.z - 2), ["bnbbnb"], {"n": "noir", "b": "blanc"})
    # coupole d'explorateur et antenne radar sur le dos
    v.ell("corps", (0, 5, S.zc + 6), (5, 5, 4.6), "cyan", p=2.1)
    v.peindre(lambda x, y, z: z > S.zc + 5 and (int(x + 60) % 5 == 0 or z < S.zc + 6), "acierf", parties={"corps"}, de="cyan")
    v.box("aileG", (12, -15, 6), (19, -13, 8), "cuivre")
    boule(v, "queue", (0, S.yq - 3.5, S.zc + 20), 3.4, "grisc")
    for s in G:
        v.seg("queue", (s * 1.6, S.yq - 2, S.zc + 21), (s * 4, S.yq, S.zc + 27), 1, 0.6, "toxique")
    for k in range(3):
        v.box("corps", (-7.4, -1 + k * 4, S.zc + 2), (-5.6, 1 + k * 4, S.zc + 4), "soufre")


@espece
def ver_sables(v):
    chaine(v, "queue", [(0, 40, 3, 1), (0, 33, 7, 3.6), (0, 27, 6, 5)], "rouille")
    chaine(v, "corps", [(0, 26, 6, 5), (0, 19, 13, 6.4), (0, 10, 14, 7.4), (0, 4, 14, 8), (0, 0, 22, 8.4), (0, -5, 31, 8.8)], "rouille")
    v.peindre(lambda x, y, z: int(z * 0.75 + y * 0.75 + 80) % 5 < 2, "sable", parties={"corps", "queue"}, de="rouille")
    v.peindre(lambda x, y, z: int(z * 0.75 + y * 0.75 + 80) % 5 == 2, "brunf", parties={"corps", "queue"}, de="rouille")
    # gueule en rosace
    c = (0, -9, 35)
    v.ell("tete", c, (10.4, 7, 10.4), "sable", p=2.3)
    v.ell("tete", (0, -14, 35), (7.6, 4.4, 7.6), "rougef", p=2)
    for k in list(v.c):
        x, y, z = (q + 0.5 for q in k)
        if v.c[k][0] == "tete" and y < -14 and math.hypot(x, z - 35) < 6.4:
            del v.c[k]
    for rang, (R, n, coul) in enumerate(((8.4, 14, "blanc"), (5.6, 10, "os"))):
        for k in range(n):
            a = math.tau * (k + rang * 0.5) / n
            v.seg("tete", (math.cos(a) * R, -14.4 + rang * 1.6, 35 + math.sin(a) * R), (math.cos(a) * (R - 3.4), -16.4 + rang * 2, 35 + math.sin(a) * (R - 3.4)), 1, 0.5, coul)
    for k in range(6):  # pétales de mâchoire
        a = math.tau * k / 6 + 0.5
        chaine(v, "tete", [(math.cos(a) * 9, -10, 35 + math.sin(a) * 9, 3.2), (math.cos(a) * 14, -14, 35 + math.sin(a) * 13, 2.4), (math.cos(a) * 15, -18, 35 + math.sin(a) * 14, 0.8)], "rouille")
    for s in G:  # yeux tout doux, il est gentil
        boule(v, "tete", (s * 6.4, -11, 45.4), 3.6, "sable")
        boule(v, "tete", (s * 6.4, -13, 45.8), 2.8, "noir")
        v.box("tete", (s * 6.4 - 1.5, -16.6, 46), (s * 6.4 + 0.5, -14.6, 48), "blanc")
    v.ell("corps", (0, 14, 1.2), (15, 24, 2), "sable", p=2.2, dessous=True)
    v.peindre(lambda x, y, z: z < 3 and int(math.hypot(x, (y - 14) * 0.6)) % 5 == 0, "caramel", parties={"corps"}, de="sable")
    for y, z in ((22, 17), (12, 21), (2, 27)):
        crete(v, "corps", [(y, z)], "toxique", "blanc", r=1.8, lg=5)


# ================================================================== 44 Astéroïdes
@espece
def tatou_meteore(v):
    S = quad(v, "grisf", None, corps=(7.5, 9.5, 6.5), haut=4, rx=2, pied="ardoise", tete=(5.6, 6, 5), avance=2, griffes="soufre")
    v.ell("corps", (0, 4, S.zc + 1.4), (9, 10.5, 7.6), "ardoise", p=2.3)
    taches(v, "grisf", n=11, r=2.4, parties=("corps",), de="ardoise", coeur="encre")
    v.peindre(lambda x, y, z: (int(x * 1.3 + y * 0.8 + 100) % 11 == 0 or int(z * 1.2 - y * 0.8 + 100) % 11 == 0), "braise", parties={"corps"}, de="ardoise")
    v.peindre(lambda x, y, z: z < S.zc - 3, "gris", parties={"corps"})
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1.4), (0, S.T.y - 9, S.T.z - 2), 2.8, 1.6, "gris")
    boule(v, "tete", (0, S.T.y - 9.6, S.T.z - 1.4), 1.3, "noir")
    visage(v, S, x=1, l=4, h=4, iris="ambre")
    oreilles(v, S, "pointe", "grisf", "braise", h=5)
    q = [(0, 13, S.zc - 1, 2.8), (0, 19, S.zc, 2.4)]
    chaine(v, "queue", q, "ardoise")
    for k, (c, r) in enumerate((("lave", 3), ("braise", 2.6), ("soufre", 1.9))):  # traînée de feu
        chaine(v, "queue", [(0, 18 + k * 2, S.zc, r), (0, 28 + k * 2, S.zc + 4, 0.6)], c)
    for x, y, z in ((11, 2, S.zc + 7), (-10, 9, S.zc + 9)):
        boule(v, "corps", (x, y, z), 1.6, "grisf", p=2.6)


@espece
def taupe_foreuse(v):
    v.ell("corps", (0, 4, 10), (8, 9, 8.4), "ardoise", p=2.3)
    v.peindre(lambda x, y, z: 2 < y < 6, "soufre", parties={"corps"})
    v.peindre(lambda x, y, z: 2 < y < 6 and int(x + z + 60) % 6 < 3, "encre", parties={"corps"}, de="soufre")
    v.ell("tete", (0, -5, 13), (7.4, 6.4, 6.8), "ardoise", p=2.4)
    S = repere(0, -5, 13, (7.4, 6.4, 6.8), corps=(8, 9, 8.4), zc=10, c="ardoise", yq=13)
    for k in range(6):  # foreuse
        v.seg("tete", (0, -10 - k * 2, 12), (0, -12 - k * 2, 12), 4.6 - k * 0.75, 4 - k * 0.75, "grisc" if k % 2 else "acier")
    anneau_z = lambda x, y, z: -11 < y < -9.4
    v.peindre(anneau_z, "orange", parties={"tete"}, de="acier")
    visage(v, S, x=2, l=4, h=4, iris="ambre", joue=True, dk=1)
    z = S.T.z + 5.4  # casque de mineur
    v.forme("tete", (-9, -14, z), (9, 4, z + 6), lambda x, y, d: (x / 7.6) ** 2 + ((y + 4.6) / 6.8) ** 2 + ((d - z) / 5) ** 2 <= 1, "soufre")
    v.ell("tete", (0, -5, z), (8.4, 7.8, 0.9), "ambre", p=2.4)
    v.ell("tete", (0, -11, z + 2.6), (2.2, 1.8, 2.2), "acierf")
    v.ell("tete", (0, -12.4, z + 2.6), (1.5, 1.2, 1.5), "cyan")
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 10), (-1, 10)), 1):
        if n < 3:
            chaine(v, f"patte{n}", [(s * 7, y, 8, 2.6), (s * 11, y - 3, 4, 2.6)], "ardoise")
            for d in (-2.4, 0, 2.4):
                v.seg(f"patte{n}", (s * 11 + d, y - 5, 3.4), (s * 11.4 + d * 1.3, y - 9, 1.4), 1.1, 0.5, "argent")
        else:
            v.ell(f"patte{n}", (s * 5, y - 1, 2), (2.8, 3.6, 2.2), "rosec", p=2.5)
    chaine(v, "queue", [(0, 12, 7, 1.6), (0, 18, 5, 0.8)], "rosec")
    for x, y, r in ((9, 9, 2.6), (-9, 5, 2.2)):
        v.ell("corps", (x, y, 1.6), (r, r, 1.8), "violet", p=1.4)


# ================================================================== 45 Saturne
@espece
def chat_anneaux(v):
    S = quad(v, "sable", "creme", corps=(6, 8.6, 6), haut=8, rx=1.7, pied="creme", tete=(8, 6.6, 6.6))
    rayures(v, "caramel", pas=5, ep=2, parties=("corps",), de="sable", zmin=S.zc)
    museau(v, S, r=(3, 2, 2), coul="creme", nez="rose", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="turq")
    oreilles(v, S, "pointe", "sable", "rose", h=6)
    v.motif("tete", -3, int(S.T.z + 6), ["c.cc.c", "c.cc.c"], {"c": "caramel"})
    queue(v, S, "longue", "sable", "caramel")
    anneau_incline(v, "corps", (0, 2.6, S.zc + 1), 15, "beurre", ep=1.4, pente=0.24, haut=0.8)
    anneau_incline(v, "corps", (0, 2.6, S.zc + 1), 12.2, "caramel", ep=0.8, pente=0.24, haut=0.8)
    anneau_incline(v, "queue", (0, S.yq + 9, S.zq + 9), 4.4, "beurre", ep=0.8, pente=0.3)
    for a, c in ((40, "corail"), (200, "turq")):
        x, y = math.cos(math.radians(a)) * 15, 2.6 + math.sin(math.radians(a)) * 15
        boule(v, "corps", (x, y, S.zc + 1 + x * 0.24), 2.2, c)


@espece
def poulpe_saturne(v):
    v.ell("tete", (0, 2, 22), (10, 10, 9.5), "peche", p=2.1)
    for z0, z1, c in ((14, 16, "caramel"), (18.6, 20, "creme"), (24, 26.4, "caramel"), (28, 29.6, "creme")):
        v.peindre(lambda x, y, z: z0 <= z < z1, c, parties={"tete"})
    v.ell("corps", (0, 2, 12), (7, 7, 3.6), "peche", p=2.2)
    tentacules(v, "peche", "corail", n=8, r=2.4, R=7, z=11, lg=8, ouvre=1.6, leve=4)
    oeil(v, 2, 23, l=5, h=6)
    joues(v, 6, 17)
    v.motif("tete", -2, 17, ["n..n", ".nn."], {"n": "noir"})
    for r, c in ((14, "or"), (16.4, "beurre"), (18.4, "caramel")):
        anneau_incline(v, "corps", (0, 2, 23), r, c, ep=0.95, pente=0.26, haut=0.8)
    for x, y, z, c in ((17, -3, 32, "cyan"), (-14, 6, 33, "rose"), (-19, -6, 16, "soufre")):
        etoile(v, "corps", (x, y, z), 2, c)
    antennes(v, repere(0, 2, 22, (10, 10, 9.5)), "caramel", "soufre", h=7, x=3)
    boule(v, "queue", (0, 9, 12), 2, "corail")


# ================================================================== 46 Soleil
@espece
def coccinelle_solaire(v):
    S = insecte(v, "cendre", "orange", corps=(9, 9.6, 7.6), haut=4, tete=(6.6, 5, 5.4), patte="cendre", tetec="cendre")
    v.peindre(lambda x, y, z: abs(x) < 0.9, "cendre", parties={"corps"}, de="orange")
    # petits soleils à la place des points
    for x, y in ((4.4, 0), (5, 7), (3.6, 12)):
        for s in G:
            z = S.zc + 7.6 * math.sqrt(max(0.05, 1 - (x / 9) ** 2.3 - abs((y - 4) / 9.6) ** 2.3))
            boule(v, "corps", (s * x, y, z), 2, "soufre")
            v.tache((s * x, y, z + 1.6), (1, 1, 1.2), "blanc", parties={"corps"}, de="soufre")
    visage(v, S, x=1, l=4, h=5, iris="soufre")
    antennes(v, S, "cendre", "soufre", h=6)
    rayons(v, "corps", (0, 13, S.zc + 2), 9, 13, 12, "soufre", "braise")
    aureole(v, "corps", (0, 13, S.zc + 2), 8.6, 1, "ambre")
    flamme(v, "queue", (0, S.yq + 1, S.zc), 1.8)


@espece
def lion_solaire(v):
    S = quad(v, "or", "jaunec", corps=(8, 12, 7.6), haut=9, rx=2.7, pied="jaunec", tete=(8.6, 7, 7.4), avance=2, griffes="blanc", bracelet="orange")
    # crinière en rayons : trois couronnes, pointes triangulaires
    for k, (coul, R, lg, dy, n) in enumerate((("lave", 9, 11, 5, 12), ("orange", 9, 8, 3, 12), ("soufre", 8.6, 4.6, 1, 12))):
        for j in range(n):
            a = math.tau * (j + (k % 2) * 0.5) / n
            c, s = math.cos(a), math.sin(a)
            v.seg("tete", (c * R * 0.7, S.T.y + dy, S.T.z + s * R * 0.7), (c * (R + lg), S.T.y + dy, S.T.z + s * (R + lg)), 3.6, 0.5, coul, dessous=True)
    v.ell("tete", (0, S.T.y, S.T.z), (8.6, 7, 7.4), "or", p=2.4)
    museau(v, S, r=(4.4, 3.2, 3), coul="jaunec", nez="rougef", nl=4)
    visage(v, S, x=2, l=5, h=5, iris="lave")
    oreilles(v, S, "ronde", "or", "orange", h=2.6)
    v.motif("tete", -2, int(S.T.z + 6), [".rr.", "rrrr", ".rr."], {"r": "lave"})
    v.peindre(lambda x, y, z: z > S.dos(y) - 1.4 and int(y + abs(x) + 60) % 5 < 2, "orange", parties={"corps"}, de="or")
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.6), (0, S.yq + 6, S.zq, 1.4), (0, S.yq + 9, S.zq + 7, 1.3), (0, S.yq + 8, S.zq + 12, 1.2)], "or")
    flamme(v, "queue", (0, S.yq + 8, S.zq + 14), 3)
    v.box("corps", (-2, -12, S.zc - 1), (2, -9, S.zc + 4), "lave")


# ================================================================== 47 Nébuleuse
@espece
def meduse_nebuleuse(v):
    S = cloche(v, "violet", "magenta", r=11, z=24, h=11, filets=("rose", "violet", "cyan"), lg=21)
    v.peindre(lambda x, y, z: z > 29 + math.sin(x * 0.7) * 1.4, "magenta", parties={"tete"}, de="violet")
    v.peindre(lambda x, y, z: z > 32.4 + math.sin(x * 0.9), "rose", parties={"tete"}, de="magenta")
    semis(v, ("violet", "magenta"), ("blanc", "cyan", "soufre"), seuil=7, parties={"tete"})
    S.r, S.T.z = (11, 11, 7), 27
    visage(v, S, x=2, l=5, h=6, iris="cyan")
    for k in range(4):
        a = k * 1.6
        chaine(v, "queue", [(math.cos(a) * 3, 3 + math.sin(a) * 3, 22, 2.4), (math.cos(a + 1) * 4, 3 + math.sin(a + 1) * 4, 14, 2.2), (math.cos(a + 2) * 3, 3 + math.sin(a + 2) * 3, 5, 0.9)], "lavande" if k % 2 else "rose", dessous=True)
    anneau_incline(v, "corps", (0, 2, 30), 15, "cyan", ep=0.8, pente=0.2)
    for x, y, z, c in ((15, -2, 36, "soufre"), (-15, 5, 24, "rose"), (9, -10, 14, "cyan")):
        etoile(v, "corps", (x, y, z), 2.2, c)


@espece
def renard_stellaire(v):
    S = quad(v, "nuitf", "violet", corps=(6.6, 9.6, 6.2), haut=8, rx=1.9, pied="magenta", tete=(8.2, 6.8, 6.6), avance=1)
    v.peindre(lambda x, y, z: y < S.T.y - 1 and z < S.T.z - 1, "lavande", parties={"tete"})
    museau(v, S, r=(3.2, 3.8, 2.4), coul="lavande", nez="nuitf", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="cyan")
    oreilles(v, S, "pointe", "nuitf", "magenta", h=9)
    semis(v, ("nuitf",), ("blanc", "cyan", "soufre", "rose"), seuil=7)
    # trois queues-galaxies
    for k, (a, c1, c2) in enumerate(((0, "violet", "cyan"), (1, "magenta", "soufre"), (-1, "bleu", "rose"))):
        q = [(a, S.yq - 1, S.zq, 2), (a * 6, S.yq + 6, S.zq + 4 + (a == 0) * 3, 4), (a * 11, S.yq + 9, S.zq + 12 + (a == 0) * 6, 4.6), (a * 12, S.yq + 6, S.zq + 19 + (a == 0) * 7, 2.6), (a * 11, S.yq + 3, S.zq + 23 + (a == 0) * 7, 0.7)]
        chaine(v, "queue", q, c1)
        v.peindre(lambda x, y, z: z > S.zq + 15 + (abs(x) < 5) * 6 + math.sin(x * 2 + y), c2, parties={"queue"}, de=c1)
    semis(v, ("violet", "magenta", "bleu"), ("blanc",), seuil=4, parties={"queue"})
    for k in range(5):
        a = math.radians(200 + k * 35)
        v.seg("corps", (math.cos(a) * 4, -5 + math.sin(a) * 3, S.zc + 4), (math.cos(a) * 7, -6 + math.sin(a) * 5, S.zc - 1), 2.4, 0.7, "lavande")
    etoile(v, "tete", (0, S.T.y - 6, S.T.z + 5.4), 2.2, "soufre", ep=0.9)


# ================================================================== 48 Comètes
@espece
def levrier_comete(v):
    S = quad(v, "bleuf", "cielc", corps=(5.6, 12, 6.4), haut=12, rx=1.6, pied="cyan", tete=(5.8, 6, 5.4), cou=5, avance=4, rcou=3.6)
    v.peindre(lambda x, y, z: z < S.zc + 1 and 3 < y < 11, "bleuf", parties={"corps"})
    for k in [c for c, d in v.c.items() if d[0] == "corps" and 5 < c[1] < 12 and c[2] < S.zc - 3.4]:
        del v.c[k]
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1.4), (0, S.T.y - 13, S.T.z - 2.4), 3, 1.7, "bleuf")
    boule(v, "tete", (0, S.T.y - 14, S.T.z - 1.8), 1.4, "cyan")
    visage(v, S, x=1, l=4, h=4, iris="cyan", dk=1)
    for s in G:
        chaine(v, "tete", [(s * 4, S.T.y + 1, S.T.z + 3, 1.8), (s * 7, S.T.y + 6, S.T.z + 5, 1.6), (s * 8, S.T.y + 12, S.T.z + 4, 0.6)], "ciel")
    for x, z, c, lg in ((0, 1, "cyan", 22), (2.4, 3, "ciel", 17), (-2.4, 3, "blanc", 15), (0, 5, "cielc", 12)):
        chaine(v, "queue", [(x * 0.4, S.yq - 2, S.zq + z - 2, 2.2), (x, S.yq + lg * 0.5, S.zq + z, 2), (x * 1.8, S.yq + lg, S.zq + z + 3, 0.6)], c)
    for n in range(1, 5):
        y = (-3.7, -3.7, 9.7, 9.7)[n - 1]
        s = 1 if n % 2 else -1
        chaine(v, f"patte{n}", [(s * 3.4, y + 2, 2.6, 1.3), (s * 3.4, y + 7, 4, 0.5)], "ciel")
    semis(v, ("bleuf",), ("blanc", "cyan"), seuil=5)
    anneau(v, "tete", (0, S.T.y + 5, S.T.z - 6), (4.4, 4.2), 1, "soufre")
    etoile(v, "tete", (0, S.T.y + 0.4, S.T.z - 7), 2, "soufre")


@espece
def cheval_comete(v):
    S = quad(v, "nuitf", None, corps=(7.6, 12, 7.6), haut=13, rx=2.1, pied="cyan", tete=(6.4, 6.8, 6.4), cou=9, avance=5, rcou=4.8)
    repeindre(v, {"nuitf": "abysse"})
    museau(v, S, r=(4, 5.2, 3.4), coul="bleu", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.4, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1.4), "cyan")
    visage(v, S, x=2, l=4, h=5, iris="cyan", joue=False)
    oreilles(v, S, "droite", "abysse", "cyan", h=6)
    couls = ("blanc", "cristal", "cyan", "ciel", "bleuc")
    for k in range(13):  # crinière : longue chevelure de comète
        t = k / 12
        y, z = S.T.y - 2 + t * 12, S.T.z + 7 - t * 18
        lg = 17 - abs(t - 0.3) * 9
        w = math.sin(k * 1.7) * 2.4
        chaine(v, "tete", [(0, y, z, 2.6), (w * 0.6, y + lg * 0.45, z + 3.4, 2.4), (w, y + lg, z + 3 + math.sin(k) * 2, 0.6)], couls[k % 5])
    for k in range(7):
        x = (k - 3) * 1.5
        chaine(v, "queue", [(x * 0.3, S.yq - 2, S.zq + 1, 2.2), (x, S.yq + 9, S.zq + 4 + math.sin(k) * 2, 2.6), (x * 1.8, S.yq + 20 + (k % 3) * 3, S.zq + 2 + math.cos(k) * 4, 0.7)], couls[k % 5])
    for n, (s, y) in enumerate(((1, -3.7), (-1, -3.7), (1, 9.7), (-1, 9.7)), 1):
        flamme(v, f"patte{n}", (s * 4.6, y + 2.4, 3.4), 2, couls=("ciel", "cyan", "blanc"), dy=1.4)
    semis(v, ("abysse",), ("blanc", "cyan", "soufre"), seuil=7)
    etoile(v, "tete", (0, S.T.y - 6, S.T.z + 4.6), 3, "soufre", ep=1)
    # harnais d'étoiles, corne de glace
    cristal(v, "tete", (0, S.T.y - 3, S.T.z + 5), (0, S.T.y - 8, S.T.z + 17), 2, "cyan", "blanc")
    anneau(v, "corps", (0, -5, S.zc + 3), (7.4, 6), 1.2, "argent")
    etoile(v, "corps", (0, -11, S.zc), 3.4, "soufre", ep=1.2)


# ================================================================== 49 Cité alien
@espece
def blob_alien(v):
    v.ell("corps", (0, 1, 6), (11, 10, 6.4), "toxique", p=2.3)
    repeindre(v, {"toxique": "lime"})
    v.ell("tete", (0, 0, 14), (8.4, 7.6, 8), "lime", p=2.3)
    v.peindre(lambda x, y, z: z < 3, "vert", parties={"corps"})
    for x, y, r in ((9, -4, 2.6), (-10, 3, 2.8), (5, 9, 2.4), (-5, -8, 2.2)):
        boule(v, "corps", (x, y, 1.8), r, "lime")
    for x, z in ((-5, 24), (0, 27), (5, 24)):  # trois yeux sur tiges
        v.seg("tete", (x * 0.6, 0, 19), (x * 1.3, -1, z), 1.4, 1.2, "lime")
        boule(v, "tete", (x * 1.3, -1, z + 2), 3.4, "blanc", p=2.2)
        v.tache((x * 1.3, -4.4, z + 2), (1.9, 1.7, 2.1), "violetf", parties={"tete"}, de="blanc")
        v.box("tete", (x * 1.3 - 1, -5, z + 2.4), (x * 1.3, -3.5, z + 3.6), "blanc")
    v.motif("tete", -5, 14, ["n........n", ".nnnnnnnn.", "..rrrrrr.."], {"n": "noir", "r": "rose"})
    joues(v, 5, 16)
    taches(v, "vert", n=7, r=1.6, parties=("corps", "tete"), de="lime")
    for n, (s, y) in enumerate(((1, -6), (-1, -6), (1, 7), (-1, 7)), 1):
        v.ell(f"patte{n}", (s * 6, y, 1.4), (2.8, 3, 1.7), "vert", p=2.5)
    v.ell("queue", (0, 11.5, 3), (2.4, 3, 2.4), "lime")
    boule(v, "corps", (0, 2, 9), 2, "cyan")


@espece
def oeil_volant(v):
    boule(v, "tete", (0, 0, 20), 11, "violet", p=2.1)
    v.ell("tete", (0, -6, 20), (8.6, 6.4, 8.6), "blanc", p=2.1)
    v.ell("tete", (0, -10, 20), (5.4, 3.4, 5.4), "toxique", p=2)
    v.ell("tete", (0, -12.2, 20), (3.2, 2, 3.4), "noir", p=2)
    v.box("tete", (1, -15, 21), (3, -13, 23), "blanc")
    v.peindre(lambda x, y, z: z > 25 + y * 0.1 and y < 0, "violetf", parties={"tete"}, de="blanc")
    v.ell("corps", (0, 2, 9.4), (5, 5, 3), "violetf")
    # soucoupe sous l'œil
    v.ell("corps", (0, 1, 8), (13, 13, 2.2), "argent", p=2.3)
    for k in range(10):
        a = math.tau * k / 10
        boule(v, "corps", (math.cos(a) * 11.6, 1 + math.sin(a) * 11.6, 8.4), 1.5, ("cyan", "rose", "soufre")[k % 3])
    v.ell("corps", (0, 1, 5.6), (6, 6, 1.6), "acierf")
    chaine(v, "corps", [(0, 1, 4.6, 3), (0, 1, 0.6, 4.6)], "cristal")
    S = repere(0, 0, 20, (11, 11, 11), corps=(9, 9, 9), zc=20)
    for x, h in ((-6, 9), (0, 12), (6, 9)):
        chaine(v, "tete", [(x, 1, 29, 1.6), (x * 1.4, 2, 29 + h, 1.2)], "violet")
        boule(v, "tete", (x * 1.4, 1, 30 + h), 2.4, "blanc")
        v.tache((x * 1.4, -1.6, 30 + h), (1.3, 1.4, 1.4), "magenta", parties={"tete"}, de="blanc")
    ailes(v, S, ["violetf", "magenta"], env=14, h=16, y=3, genre="cuir", z=14)
    chaine(v, "queue", [(0, 9, 20, 2.6), (0, 16, 17, 1.8), (0, 21, 21, 1)], "violet")


@espece
def mante_alien(v):
    # abdomen, thorax dressé, faux
    chaine(v, "corps", [(0, 8, 14, 4.6), (0, 17, 15, 5.4), (0, 27, 18, 2)], "emeraude")
    v.peindre(lambda x, y, z: int(y + 40) % 4 == 0, "toxique", parties={"corps"}, de="emeraude")
    chaine(v, "corps", [(0, 8, 15, 4), (0, 2, 22, 3.2), (0, -2, 31, 3.4)], "emeraude")
    v.ell("tete", (0, -4, 38), (8.6, 5.4, 5.4), "emeraude", p=2.1)
    v.ell("tete", (0, -7, 34), (3.4, 3, 3.4), "toxique", p=2.3)
    S = repere(0, -4, 38, (8.6, 5.4, 5.4), corps=(5, 6, 6), zc=18, c="emeraude", yq=27)
    for s in G:
        v.ell("tete", (s * 7, -5.4, 40), (4.2, 3.6, 5), "magenta", p=2.1)
        v.tache((s * 7.6, -9, 40.6), (2, 1.8, 2.6), "nuitf", parties={"tete"}, de="magenta")
        v.box("tete", (s * 7 - 0.5, -10, 41.6), (s * 7 + 1.5, -8, 43.6), "blanc")
        v.seg("tete", (s * 1.4, -9, 32), (s * 2.4, -10, 29), 1, 0.5, "soufre")
    antennes(v, S, "emeraude", "cyan", h=11, x=2, ecart=5)
    for s, n in ((1, "aileG"), (-1, "aileD")):  # pattes ravisseuses
        chaine(v, n, [(s * 3.4, -2, 28, 2), (s * 11, -5, 24, 2), (s * 13, -9, 33, 2)], "emeraude")
        chaine(v, n, [(s * 13, -9, 33, 2.4), (s * 13, -14, 27, 1.9), (s * 12, -16, 19, 0.5)], "toxique")
        for k in range(4):
            v.seg(n, (s * 13, -12 - k, 29 - k * 2.4), (s * 13, -10 - k, 28 - k * 2.4), 0.7, 0.5, "blanc")
    ailes_pts = (("cyan", 9, 27), ("violet", 5, 22))
    for s, n in ((1, "patte3"), (-1, "patte4")):  # élytres translucides
        for c, w, h in ailes_pts:
            v.seg("corps", (s * 2, 9, 19), (s * (w + 6), 24, h + 6), 2.2, 3.4, c)
    for n, (s, y, yy) in enumerate(((1, 6, -1), (-1, 6, -1), (1, 13, 20), (-1, 13, 20)), 1):
        chaine(v, f"patte{n}", [(s * 3, y, 14, 1.7), (s * 11, (y + yy) / 2, 20, 1.5), (s * 14, yy, 9, 1.3), (s * 17, yy, 0.7, 0.9)], "emeraude")
        v.tache((s * 11, (y + yy) / 2, 20), (2.4, 2.4, 2.4), "soufre", parties={f"patte{n}"})
    # couronne et collerette d'impératrice
    v.voile("tete", [(-6, 42), (-9, 51), (-4, 46), (-2.4, 54), (0, 47), (2.4, 54), (4, 46), (9, 51), (6, 42)], -4, 2.4, "or")
    boule(v, "tete", (0, -5, 45), 2, "cyan")
    for k in range(9):
        a = math.radians(-20 + k * 27.5)
        feuille(v, "corps", (math.cos(a) * 3, 0, 31 + math.sin(a) * 2), (math.cos(a) * 10, 2, 32 + math.sin(a) * 9), "violet" if k % 2 else "magenta", r=2)
    chaine(v, "queue", [(0, 26, 18, 2), (0, 32, 21, 0.6)], "toxique")


# ================================================================== 50 Jungle alien
@espece
def plante_croque(v):
    # pot de racines, tige, tête-piège
    for n, (s, y) in enumerate(((1, -4), (-1, -4), (1, 6), (-1, 6)), 1):
        chaine(v, f"patte{n}", [(s * 2, y * 0.4 + 1, 6, 2), (s * 6, y, 4, 1.8), (s * 9, y * 1.5, 0.8, 1)], "violetf")
    v.ell("corps", (0, 1, 6.4), (5.6, 5.6, 4.6), "violet", p=2.3)
    chaine(v, "corps", [(0, 1, 9, 2.6), (0, 4, 15, 2.2), (0, 2, 20, 2.2)], "aurore")
    v.ell("tete", (0, -3, 31), (10.4, 9.4, 7), "magenta", p=2.3)
    v.ell("tete", (0, -2.4, 22.6), (9.6, 8.8, 4), "magenta", p=2.3)
    v.box("tete", (-8, -10, 24.6), (8, 3, 27), "nuitf", dessous=True)
    for k in [q for q, d in v.c.items() if d[0] == "tete" and 24 <= q[2] < 27 and q[1] < -4]:
        del v.c[k]
    v.box("tete", (-7.4, -4, 24), (7.4, 2, 27), "rouge")
    for k in range(-7, 8, 2):
        d = -11.4 + abs(k) * 0.42
        v.seg("tete", (k, d, 27.4), (k, d, 24.6), 0.9, 0.5, "blanc")
        if abs(k) < 7:
            v.seg("tete", (k + 1, d + 0.6, 24), (k + 1, d + 0.6, 26), 0.8, 0.5, "blanc")
    v.ell("tete", (0, -8, 24.4), (2.4, 5, 0.9), "rose")
    taches(v, "soufre", n=10, r=1.6, parties=("tete",), de="magenta")
    S = repere(0, -3, 32, (10.4, 9.4, 7), zc=8, yq=6)
    oeil(v, 2, 36, l=5, h=5, iris="aurore")
    for k in range(7):  # collerette de feuilles
        a = math.tau * k / 7 + 0.4
        feuille(v, "corps", (math.cos(a) * 2, 2 + math.sin(a) * 2, 18), (math.cos(a) * 12, 2 + math.sin(a) * 11, 20), "aurore" if k % 2 else "turq", r=2.6)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        chaine(v, n, [(s * 3, 2, 12, 1.4), (s * 9, 0, 10, 1.3), (s * 13, -2, 14, 1.2)], "aurore")
        feuille(v, n, (s * 12, -2, 13), (s * 18, -3, 18), "turq", r=2.8)
    chaine(v, "queue", [(0, 6, 6, 1.8), (0, 13, 3, 1.4), (0, 18, 6, 0.7)], "violetf")


@espece
def cameleon_neon(v):
    S = lezard(v, "nuit", "magenta", corps=(6.4, 11.5, 7.4), haut=5, tete=(7, 8, 7), queue2="aurore", genre="spirale", ecart=1.05, pied="nuitc")
    for k, coul in enumerate(("neonrose", "cyan", "aurore", "soufre")):
        v.peindre(lambda x, y, z: int(y * 0.9 + abs(z - S.zc) * 0.8 + 60) % 12 == k * 3, coul, parties={"corps"}, de="nuit")
    crete(v, "corps", [(y, S.dos(y)) for y in (-5, -1, 3, 7, 11)], "neonrose", "soufre", r=1.7, lg=5)
    voile_y(v, "tete", [(S.T.y - 3, S.T.z + 4), (S.T.y + 9, S.T.z + 17), (S.T.y + 8, S.T.z + 1)], -1.6, 3.2, "nuit")
    voile_y(v, "tete", [(S.T.y + 1, S.T.z + 6), (S.T.y + 8, S.T.z + 14), (S.T.y + 7, S.T.z + 4)], -2.2, 4.4, "neonrose")
    for s in G:
        boule(v, "tete", (s * 6.4, S.T.y - 1.5, S.T.z + 1.5), 4.2, "cyan", p=2.2)
        boule(v, "tete", (s * 8.2, S.T.y - 3.2, S.T.z + 1.5), 2.8, "blanc")
        boule(v, "tete", (s * 9.2, S.T.y - 4.8, S.T.z + 1.5), 1.6, "noir")
    v.motif("tete", -5, int(S.T.z - 2), ["n........n", ".nnnnnnnn."], {"n": "aurore"})
    for s in G:
        chaine(v, "tete", [(s * 2, S.T.y - 4, S.T.z + 6, 1.1), (s * 4, S.T.y - 8, S.T.z + 11, 0.9)], "nuitc")
        boule(v, "tete", (s * 4, S.T.y - 8, S.T.z + 12), 1.6, "soufre")
    chaine(v, "tete", [(0, S.T.y - 7, S.T.z - 4, 1), (0, S.T.y - 14, S.T.z - 4, 0.9), (0, S.T.y - 17, S.T.z, 0.9)], "neonrose")
    boule(v, "tete", (0, S.T.y - 17, S.T.z + 1.6), 1.9, "neonrose")


@espece
def panthere_neon(v):
    S = quad(v, "nuitf", None, corps=(7.8, 13, 7.2), haut=10, rx=2.4, pied="violet", tete=(8.6, 7.4, 7), avance=3, griffes="aurore")
    v.peindre(lambda x, y, z: (int(y + abs(x) * 0.7 + 60) % 7 == 0 or int(z * 1.1 - y * 0.6 + 60) % 9 == 0), "aurore", parties={"corps"}, de="nuitf")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: int(z) % 4 == 0 and z > 2, "aurore", parties={f"patte{n}"}, de="nuitf")
    museau(v, S, r=(4, 3.2, 2.8), coul="nuit", nez="neonrose")
    visage(v, S, x=2, l=5, h=5, iris="aurore", joue=False, dk=1)
    oreilles(v, S, "pointe", "nuitf", "neonrose", h=5)
    for s in G:
        v.box("tete", (s * 3 - 0.5, S.m.y + 1, S.m.z - 5), (s * 3 + 0.5, S.m.y + 2.4, S.m.z - 1.6), "blanc")
        for z in (0, 2.4):
            chaine(v, "tete", [(s * 3.6, S.m.y + 1, S.m.z + z, 0.7), (s * 9, S.m.y - 1, S.m.z + z * 1.6, 0.6)], "cyan")
    v.motif("tete", -3, int(S.T.z + 6), ["a.aa.a", ".a..a.", "..aa.."], {"a": "aurore"})
    # tentacules lumineux d'épaule et fleurs aliens sur l'échine
    for s in G:
        chaine(v, "corps", [(s * 4, -4, S.zc + 5, 2), (s * 9, -2, S.zc + 14, 1.6), (s * 15, -5, S.zc + 18, 1.3), (s * 19, -9, S.zc + 14, 1.1)], "violet")
        v.ell("corps", (s * 19.4, -10, S.zc + 12), (2.4, 2.4, 3.4), "neonrose")
    for y, c in ((1, "neonrose"), (6, "cyan"), (11, "soufre")):
        fleur(v, "corps", (0, y, S.dos(y) + 1.4), 2.4, c, "blanc")
    for k in (0, 1):
        s = 1 if k else -1
        chaine(v, "queue", [(s, S.yq - 1, S.zq, 1.9), (s * 4, S.yq + 8, S.zq, 1.7), (s * 6, S.yq + 12, S.zq + 9, 1.5), (s * 4, S.yq + 10, S.zq + 17, 1.3)], "nuitf")
        boule(v, "queue", (s * 4, S.yq + 10, S.zq + 19), 2.6, "aurore" if k else "neonrose")
    anneaux(v, "aurore", pas=5, ep=1, de="nuitf")


# ================================================================== 51 Trou noir
@espece
def corbeau_ombre(v):
    S = oiseau(v, "neantf", None, corps=(7, 7.4, 8), haut=5, tete=(7.4, 6.8, 6.6), pat="violetf", avance=3)
    bec(v, S, "nuit", l=6, w=2.6, h=2.6, crochu=True)
    visage(v, S, x=2, l=4, h=5, iris="magenta", bord="violetf", joue=False)
    houppe(v, S, ["neant", "violetf"], n=5, h=6, dy=6)
    ailes(v, S, ["neantf", "neant", "violetf", "magenta"], env=22, h=22, y=2, os="noir")
    eventail(v, S, ["neant", "violetf"], n=5, lg=11, ouvre=18, incl=-0.2, r=2.2)
    semis(v, ("neantf", "neant"), ("violet", "magenta", "blanc"), seuil=4)
    # petit trou noir à son disque
    v.ell("corps", (0, -6.4, S.zc), (3, 2, 3), "noir")
    for r, c in ((4.6, "magenta"), (6, "soufre")):
        aureole(v, "corps", (0, -6, S.zc), r, 0.7, c)
    for x, y, z in ((13, -6, S.zc + 14), (-14, -2, S.zc + 12), (10, -8, 4)):
        v.box("corps", (x, y, z), (x + 2, y + 2, z + 2), "violet")


@espece
def araignee_vide(v):
    S = arachnide(v, "neantf", "violet", corps=(8, 7.4, 6.6), abdomen=(10, 10.5, 9.5), haut=11, bout="cyan", r=2, large=22)
    a = S.abd
    # l'abdomen est un trou noir : cœur vide, disque d'accrétion, étoiles
    boule(v, "corps", (0, a[1], a[2]), 9.4, "noir")
    for r, c, e in ((12.5, "soufre", 1.1), (14.6, "magenta", 1), (16.4, "violet", 0.9)):
        anneau_incline(v, "corps", (0, a[1], a[2]), r, c, ep=e, pente=0.3, haut=0.9)
    semis(v, ("neantf",), ("violet", "cyan", "blanc"), seuil=5)
    oeil(v, 1, int(S.T.z + 5), l=6, h=6, iris="cyan")
    for s in G:
        for x, z, r in ((7, 5, 1.8), (4, 7.4, 1.6)):
            boule(v, "tete", (s * x, S.T.y - 4.6, S.T.z + z), r, "cyan")
        chaine(v, "tete", [(s * 2.6, S.T.y - 6, S.T.z - 3, 1.8), (s * 2.8, S.T.y - 8, S.T.z - 7, 0.6)], "magenta")
    for x, y, z, c in ((14, 2, a[2] + 12, "cyan"), (-12, 14, a[2] + 14, "magenta"), (0, 24, a[2] + 8, "soufre")):
        etoile(v, "corps", (x, y, z), 2.2, c)
    chaine(v, "queue", [(0, S.yq - 2, S.zq, 2), (0, S.yq + 4, S.zq - 2, 0.8)], "violet")
