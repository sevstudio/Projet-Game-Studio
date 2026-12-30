"""
Rôle    : six créatures des raretés 6 à 8 et leurs œufs -> assets/voxel/<id>.glb, oeuf_<id>.glb, pivots.json,
          assets/nouveaux_voxel.glb (même structure que tous_voxel.glb) et assets/apercu_nouveaux.png.
          Réutilise la grille de voxel.py et les outils de voxel_especes.py.
          Usage (Blender) : p = ".../outils-3d/voxel_nouveaux.py"; g = {"__file__": p}
          exec(open(p, encoding="utf-8").read(), g); g["tout"](r".../dossier_des_vignettes")
          Ne travaille que dans la scène « Zoo » ; rien n'est enregistré dans un .blend.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib
import bpy
import numpy as np

_ICI = pathlib.Path(__file__).resolve().parent
V = {"__file__": str(_ICI / "voxel.py")}
exec(compile((_ICI / "voxel.py").read_text(encoding="utf-8"), V["__file__"], "exec"), V)
_charger = V["charger"]
E = _charger()
oeil, joues, chaine, anneau, coquille, bande, pattes = (E[n] for n in ("oeil", "joues", "chaine", "anneau", "coquille", "bande", "pattes"))
G = (1, -1)

# couleurs ajoutées à la suite de la palette (les index des anciennes ne bougent pas)
NEUVES = {
    "braise": (255, 98, 12), "lave": (232, 32, 40), "soufre": (255, 228, 40), "cendre": (58, 24, 34),
    "nacre": (255, 232, 246), "aurore": (64, 255, 184), "ocean": (38, 104, 232), "abysse": (30, 40, 128),
    "pierre": (84, 80, 138), "pierref": (48, 44, 88), "neant": (52, 22, 78), "neantf": (28, 10, 44), "toxique": (132, 255, 48),
}
for _n, _c in NEUVES.items():
    V["COUL"][_n] = _c
    for _s, _t in (("", _c), ("-", tuple(int(x * 0.86) for x in _c)), ("+", tuple(int(x + (255 - x) * 0.22) for x in _c))):
        V["TONS"][_n + _s] = _t
        V["NOMS"].append(_n + _s)
V["LISSES"] |= {"soufre", "aurore", "toxique"}  # parties « lumineuses »


# ------------------------------------------------------------------ outils
def etoile(v, p, c, r, coul, ep=0.9):
    for axes in ((r, ep, ep), (ep, r, ep), (ep, ep, r)):
        v.ell(p, c, axes, coul, p=2)
    v.ell(p, c, (r * 0.55,) * 3, coul, p=2)


def aureole(v, p, c, r, ep, coul):
    """Anneau vertical (plan x, z), derrière la tête."""
    def test(x, y, z):
        return abs(math.hypot(x - c[0], z - c[2]) - r) <= ep and abs(y - c[1]) <= 1
    v.forme(p, (c[0] - r - ep, c[1] - 1, c[2] - r - ep), (c[0] + r + ep, c[1] + 1, c[2] + r + ep), test, coul, dessous=True)


def rayons(v, p, c, r0, r1, n, coul, pointe):
    for i in range(n):
        a = math.tau * i / n + math.pi / 2
        d = (math.cos(a), 0, math.sin(a))
        fin = tuple(c[k] + d[k] * r1 for k in range(3))
        v.seg(p, tuple(c[k] + d[k] * r0 for k in range(3)), fin, 1.3, 0.4, coul, dessous=True)
        v.box(p, (fin[0] - 1, fin[1] - 1, fin[2] - 1), (fin[0] + 1, fin[1] + 1, fin[2] + 1), pointe, dessous=True)


def cristal(v, p, a, b, r, coul, pointe="blanc"):
    m = tuple(a[n] + (b[n] - a[n]) * 0.68 for n in range(3))
    v.seg(p, a, m, r, r * 0.85, coul)
    v.seg(p, m, b, r * 0.85, 0.3, pointe)


def semer(v, coul_base, couls, seuil, parties=None):
    """Étoiles piquées dans la peau."""
    for (i, j, k), c in v.c.items():
        if c[1] in coul_base and (parties is None or c[0] in parties):
            h = E["hasard3"](i, j, k)
            if h < seuil:
                c[1] = couls[h % len(couls)]


# ================================================================== Monde 1
def tigre(v):
    v.ell("corps", (0, 5, 16), (9, 12, 8.5), "braise", p=2.4)
    v.tache((0, -5, 13), (7, 7, 7), "creme", parties={"corps"})
    pattes(v, 7, -3, 13, 13, 3, "braise", "soufre", griffes="blanc", bracelet="or")
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 13), (-1, 13)), 1):
        p = f"patte{n}"
        v.ell(p, (s * 7.5, y, 11.5), (4, 4.5, 4.5), "braise")
        v.peindre(lambda x, y, z: 6 <= z < 8 or 11 <= z < 13, "cendre", parties={p}, de="braise")
    # rayures en chevrons sur le dos et les flancs
    v.peindre(lambda x, y, z: z > 13 and int(y + abs(x) * 0.6 + (24 - z) * 0.25) % 6 < 2, "cendre", parties={"corps"}, de="braise")
    anneau(v, "corps", (0, -5, 21), (8, 5.5), 1.4, "or")
    v.box("corps", (-2.5, -13, 17), (2.5, -10, 22), "cyan")
    # crinière de flammes : trois couronnes rouge -> orange -> jaune
    for y, r, coul, lg in ((-3, 9, "lave", 9), (-5, 9, "braise", 7), (-7, 8.5, "soufre", 4)):
        for a in range(-60, 241, 30):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            v.seg("tete", (c * r * 0.7, y, 29 + s * r * 0.7), (c * (r + lg), y + 3, 29 + s * (r + lg) + 2), 3, 0.4, coul)
    v.ell("tete", (0, -10, 28), (10, 7.5, 8), "braise", p=2.5)
    v.tache((0, -16, 24), (9, 5, 4), "creme", parties={"tete"})
    v.ell("tete", (0, -16.5, 24), (4.6, 3.5, 3), "creme", p=2.6)
    v.box("tete", (-2, -21, 25), (2, -19, 27), "cendre")
    v.motif("tete", -2, 24, ["n..n", ".nn."], {"n": "noir"})
    for x in (-3, 2):
        v.box("tete", (x, -20, 20), (x + 1, -19, 23), "blanc")
    oeil(v, 2, 32, iris="soufre", l=5, h=6, bord="cendre")
    joues(v, 6, 25)
    v.motif("tete", -3, 36, ["n.nn.n", "n.nn.n", "..nn.."], {"n": "cendre"})
    for s in G:
        v.voile("tete", [(s * 5, 33), (s * 12, 40), (s * 11, 31)], -10, 3, "braise")
        v.voile("tete", [(s * 7, 34), (s * 10.5, 37.5), (s * 10, 32)], -11, 1, "cendre")
        # cornes de cristal de feu
        chaine(v, "tete", [(s * 4, -10, 35, 2.4), (s * 6, -9, 41, 1.8), (s * 10, -7, 45, 0.5)], "soufre")
        v.peindre(lambda x, y, z: z > 42, "lave", parties={"tete"}, de="soufre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        flamme = [(7, 19), (13, 30), (19, 33), (18, 28), (27, 36), (25, 28), (31, 29), (24, 22), (27, 20), (17, 17), (9, 15)]
        v.voile(n, [(s * x, z) for x, z in flamme], 5, 3, "lave")
        v.peindre(lambda x, y, z: z - abs(x) * 0.35 > 17, "braise", parties={n})
        v.peindre(lambda x, y, z: z - abs(x) * 0.35 > 22.5, "soufre", parties={n})
    q = [(0, 16, 16, 3.2), (0, 23, 17, 3), (0, 26, 24, 2.6), (0, 24, 30, 2.2)]
    chaine(v, "queue", q, "braise")
    v.peindre(lambda x, y, z: int(z + y * 0.5) % 5 < 2, "cendre", parties={"queue"})
    for x, y, z, r, c in ((0, 23, 33, 4, "lave"), (0, 22, 36, 3.2, "braise"), (0, 21, 39, 2.2, "soufre"), (0, 19, 42, 1.2, "soufre")):
        v.ell("queue", (x, y, z), (r, r, r), c, p=2)
    for x, y, z, p in ((14, -8, 38, "tete"), (-15, -2, 40, "tete"), (13, 14, 30, "corps"), (-12, 20, 28, "queue"), (16, 2, 8, "corps")):
        v.box(p, (x, y, z), (x + 2, y + 2, z + 2), "soufre" if x > 0 else "braise")


def cerf(v):
    v.ell("corps", (0, 5, 21), (7.5, 11, 7.5), "nacre", p=2.3)
    pattes(v, 5, -3, 13, 18, 2, "nacre", "or", bracelet=None)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z < 9, "aurore", parties={f"patte{n}"}, de="nacre")
        v.peindre(lambda x, y, z: z < 6, "cyan", parties={f"patte{n}"}, de="aurore")
        v.peindre(lambda x, y, z: 9 <= z < 10, "or", parties={f"patte{n}"}, de="nacre")
    # dos aux couleurs d'aurore boréale
    for z0, c in ((23, "rose"), (25, "violet"), (27, "ciel")):
        v.peindre(lambda x, y, z: z > z0 + math.sin(y * 0.6) * 1.5, c, parties={"corps"})
    for x, y, z in ((7, 3, 20), (7, 9, 21), (6, 12, 18), (-7, 3, 20), (-7, 9, 21), (-6, 12, 18)):
        v.tache((x, y, z), (1.8, 1.4, 1.4), "soufre", parties={"corps"})
    chaine(v, "tete", [(0, -3, 23, 5), (0, -8, 33, 3.8)], "nacre")
    anneau(v, "tete", (0, -5, 27), (5, 5), 1.2, "or")
    v.box("tete", (-2, -12, 24), (2, -9, 29), "cyan")
    v.ell("tete", (0, -10, 37), (7.5, 6.5, 6.5), "nacre", p=2.4)
    v.ell("tete", (0, -16, 34), (4, 4, 3.3), "nacre", p=2.4)
    v.box("tete", (-1.5, -21, 35), (1.5, -19, 37), "violetf")
    oeil(v, 2, 40, iris="violet", l=4, h=6)
    joues(v, 4, 34)
    etoile(v, "tete", (0, -17.5, 43), 2.5, "soufre")
    # grands bois d'or à pointes de cristal
    for s in G:
        v.voile("tete", [(s * 5, 37), (s * 14, 41), (s * 6, 42)], -9, 2, "nacre")
        v.voile("tete", [(s * 7, 38.5), (s * 12, 40.5), (s * 7, 41)], -10, 1, "rose")
        chaine(v, "tete", [(s * 3, -9, 43, 1.8), (s * 7, -8, 50, 1.6), (s * 14, -7, 54, 1.4), (s * 17, -7, 61, 0.9)], "or")
        for a, b, c in (((7, -8, 50), (5, -8, 59), "cyan"), ((11, -7.5, 52), (11, -8, 62), "rose"), ((14, -7, 54), (23, -7, 56), "aurore"),
                        ((15.5, -7, 57), (23, -7, 63), "violet")):
            cristal(v, "tete", (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), 1.4, "or", c)
            etoile(v, "tete", (s * b[0], b[1], b[2]), 1.8, c)
    aureole(v, "tete", (0, -4, 48), 9.5, 1, "soufre")
    # ailes de rubans d'aurore
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for k, (c, pts) in enumerate((("aurore", [(6, 24), (16, 37), (28, 43), (22, 34), (10, 24)]),
                                      ("cyan", [(6, 21), (18, 30), (32, 33), (23, 26), (9, 20)]),
                                      ("rose", [(6, 18), (17, 23), (28, 22), (19, 18), (8, 16)]))):
            v.voile(n, [(s * x, z) for x, z in pts], 4 + k, 2, c)
        v.peindre(lambda x, y, z: abs(x) > 24, "violet", parties={n})
    for x, c, dz in ((-3, "aurore", 0), (0, "rose", 3), (3, "cyan", 1)):
        chaine(v, "queue", [(x * 0.5, 15, 22, 2), (x, 21, 25 + dz, 2.6), (x * 1.8, 25, 21 + dz, 0.8)], c)
    for x, y, z, c in ((14, -6, 14, "aurore"), (-15, 4, 30, "rose"), (11, 18, 34, "cyan"), (-10, -14, 20, "soufre")):
        etoile(v, "corps", (x, y, z), 2.4, c)


def phenix(v):
    v.ell("corps", (0, 2, 18), (8.5, 8.5, 10), "lave")
    v.tache((0, -6, 16), (7, 5, 9), "soufre", parties={"corps"})
    for z in (13, 17, 21):
        for x in ((-4, 0, 4) if z != 17 else (-2, 2)):
            v.motif("corps", x - 2, z, ["j..j", ".jj."], {"j": "braise"})
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 4), (-1, 4)), 1):
        p = f"patte{n}"
        v.box(p, (s * 4 - 1.5, y - 1.5, 0), (s * 4 + 1.5, y + 1.5, 10), "or", dessous=True)
        v.box(p, (s * 4 - 2, y - 3, 0), (s * 4 + 2, y + 2, 2), "or", dessous=True)
        for dx in (-1.5, 1.5):
            v.box(p, (s * 4 + dx - 0.5, y - 5, 0), (s * 4 + dx + 0.5, y - 3, 1), "soufre", dessous=True)
    anneau(v, "corps", (0, 0, 25), (7.5, 6.5), 1.2, "or")
    etoile(v, "corps", (0, -8, 24), 3, "cyan", ep=1.2)
    v.ell("tete", (0, -2, 34), (8.5, 7, 7.5), "braise", p=2.4)
    v.tache((0, -8, 33), (8, 4, 5), "soufre", parties={"tete"})
    oeil(v, 2, 37, iris="cyan", l=5, h=6, bord="lave")
    v.box("tete", (-2, -12, 29), (2, -9, 32), "or")
    v.box("tete", (-1, -13, 27), (1, -11, 30), "orf")
    for x, dz, c in ((0, 12, "soufre"), (-4, 8, "braise"), (4, 8, "braise"), (-7, 4, "lave"), (7, 4, "lave")):
        chaine(v, "tete", [(x * 0.5, -2, 39, 2.2), (x, 0, 40 + dz * 0.6, 1.7), (x * 1.5, 3, 40 + dz, 0.6)], c)
        etoile(v, "tete", (x * 1.5, 3, 40 + dz), 1.7, "rose" if x else "cyan")
    # soleil derrière la tête
    aureole(v, "tete", (0, 4, 35), 14, 1, "or")
    rayons(v, "tete", (0, 4, 35), 15, 19, 14, "soufre", "braise")
    # immenses ailes à trois rangs de plumes
    for s, n in ((1, "aileG"), (-1, "aileD")):
        plumes = [(7, 24), (13, 37), (22, 44), (36, 49), (32, 42), (39, 40), (32, 36), (37, 31), (29, 29), (32, 23), (24, 22),
                  (25, 15), (17, 17), (15, 12), (8, 14)]
        v.voile(n, [(s * x, z) for x, z in plumes], 3, 3, "lave")
        v.peindre(lambda x, y, z: z - abs(x) * 0.4 > 16, "braise", parties={n})
        v.peindre(lambda x, y, z: z - abs(x) * 0.4 > 24, "soufre", parties={n})
        v.peindre(lambda x, y, z: abs(x) - z * 0.3 > 24, "magenta", parties={n})
        chaine(v, n, [(s * 7, 2, 23, 2.2), (s * 17, 2, 39, 1.9), (s * 35, 2, 48, 0.9)], "or")
    # longues plumes de queue à « yeux » colorés
    for x, z, c in ((0, 36, "cyan"), (-11, 29, "rose"), (11, 29, "rose"), (-19, 15, "violet"), (19, 15, "violet")):
        chaine(v, "queue", [(x * 0.15, 8, 14, 2.6), (x * 0.65, 17, 10 + z * 0.35, 2), (x, 20, z, 1.4)], "braise", dessous=True)
        v.ell("queue", (x, 20, z), (4, 2, 4), "soufre", p=2)
        v.ell("queue", (x, 19, z), (2.4, 2.4, 2.4), c, p=2)
    for x, y, z, p in ((18, -8, 8, "corps"), (-20, -4, 12, "corps"), (15, -10, 30, "corps"), (-14, -9, 44, "tete")):
        v.box(p, (x, y, z), (x + 2, y + 2, z + 2), "soufre")


# ================================================================== Monde 2
def baleine(v):
    v.ell("corps", (0, 6, 15), (13, 17, 11), "ocean", p=2.4)
    v.peindre(lambda x, y, z: z > 19 + math.sin(y * 0.4) * 2, "abysse", parties={"corps"})
    v.peindre(lambda x, y, z: z < 11, "cielc", parties={"corps"})
    v.peindre(lambda x, y, z: z < 11 and int(abs(x)) % 4 < 1, "cyan", parties={"corps"})
    v.ell("tete", (0, -9, 17), (12, 10, 11), "ocean", p=2.6)
    v.peindre(lambda x, y, z: z > 22 + math.sin(y * 0.4) * 2, "abysse", parties={"tete"})
    v.peindre(lambda x, y, z: z < 13, "cielc", parties={"tete"})
    v.peindre(lambda x, y, z: z < 11 and int(abs(x)) % 4 < 1, "cyan", parties={"tete"})
    oeil(v, 5, 22, iris="cyan", l=5, h=6, bord="abysse")
    joues(v, 8, 15)
    v.motif("tete", -5, 14, ["n........n", ".nnnnnnnn."], {"n": "noir"})
    etoile(v, "tete", (0, -19, 24), 3, "soufre", ep=1)
    # corne de narval en cristal et couronne
    chaine(v, "tete", [(0, -15, 26, 2.6), (0, -22, 33, 1.6), (0, -28, 40, 0.4)], "cristal")
    v.peindre(lambda x, y, z: z > 27 and y < -15 and int(z) % 3 == 0, "violet", parties={"tete"}, de="cristal")
    E["couronne"](v, "tete", -8, 27, 5, "rose")
    # jet d'étoiles
    for x, z, r, c in ((0, 34, 1.5, "cyan"), (-4, 39, 2.4, "soufre"), (4, 41, 2, "rose"), (0, 45, 3, "cristal")):
        chaine(v, "tete", [(0, -2, 27, 1), (x, -1, z, 0.8)], "cyan", dessous=True)
        etoile(v, "tete", (x, -1, z), r, c)
    semer(v, ("abysse", "ocean"), ("blanc", "soufre", "cyan", "rose"), 4)
    for y, h in ((6, 9), (13, 8), (19, 6)):
        cristal(v, "corps", (0, y, 23), (0, y + 4, 25 + h), 3, "violet", "magenta")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        nageoire = [(10, 15), (18, 21), (27, 23), (32, 29), (31, 19), (26, 13), (18, 8), (10, 8)]
        v.voile(n, [(s * x, z) for x, z in nageoire], 0, 4, "ocean")
        v.peindre(lambda x, y, z: abs(x) + (20 - z) > 27, "cyan", parties={n})
        v.peindre(lambda x, y, z: abs(x) > 28, "violet", parties={n})
        etoile(v, n, (s * 20, -1, 15), 2.6, "soufre")
    for n, (s, y) in enumerate(((1, -5), (-1, -5), (1, 13), (-1, 13)), 1):
        p = f"patte{n}"
        cristal(v, p, (s * 8, y, 7), (s * 12, y - 2, 0.5), 3, "cyan", "cristal")
    q = [(0, 19, 15, 7.5), (0, 27, 17, 4.5), (0, 32, 24, 3)]
    chaine(v, "queue", q, "ocean")
    for s in G:
        v.voile("queue", [(0, 22), (s * 7, 25), (s * 17, 37), (s * 9, 34), (s * 8, 38), (0, 29)], 31, 3, "abysse")
        v.peindre(lambda x, y, z: z > 32 and y > 30, "violet", parties={"queue"}, de="abysse")
        etoile(v, "queue", (s * 17, 32, 38), 2.2, "soufre")

    # anneau planétaire incliné
    def test(x, y, z):
        d = math.hypot(x / 20, (y - 7) / 22)
        return 1 <= d <= 1.13 and abs(z - 12 - x * 0.22) <= 0.9
    v.forme("corps", (-24, -19, 4), (24, 33, 22), test, "soufre", dessous=True)
    for x, y, z, c in ((20, -8, 24, "rose"), (-22, 10, 30, "cyan"), (17, 24, 30, "soufre"), (-18, -16, 8, "violet")):
        etoile(v, "corps", (x, y, z), 2.4, c)


def golem(v):
    v.ell("corps", (0, 2, 22), (12, 8, 9.5), "pierre", p=3.6)
    v.ell("corps", (0, 2, 13), (7, 6, 4), "pierref", p=3)
    v.peindre(lambda x, y, z: (int(x + z * 0.5) % 9 == 0 or int(z - x * 0.3) % 8 == 0) and y < 2, "pierref", parties={"corps"}, de="pierre")
    # cœur-étoile
    v.ell("corps", (0, -6, 22), (6, 1.8, 6), "pierref", p=2)
    for dx, dz in ((0, 7), (7, 0), (-7, 0), (0, -7), (4, 4), (-4, 4), (4, -4), (-4, -4)):
        v.seg("corps", (0, -7.5, 22), (dx, -7.5, 22 + dz), 2.2 if 0 in (dx, dz) else 1.5, 0.4, "soufre")
    v.ell("corps", (0, -8, 22), (2.8, 1.8, 2.8), "blanc", p=2)
    anneau(v, "corps", (0, 1, 15.5), (8.5, 7), 1.4, "or")
    v.box("corps", (-2.5, -7, 13), (2.5, -5, 18), "cyan")
    # tête
    v.ell("tete", (0, -1, 35), (8, 6.5, 6), "pierre", p=3.6)
    v.box("tete", (-7, -8, 33), (7, -6, 37), "neantf")
    for x in (-5, 2):
        v.box("tete", (x, -9, 33), (x + 3, -8, 37), "cyan")
        v.box("tete", (x + 1, -10, 35), (x + 2, -9, 36), "blanc")
    v.box("tete", (-9, -5, 38), (9, 3, 40), "or")
    for x, h, r, c in ((0, 13, 2.6, "cyan"), (-5, 9, 2.2, "violet"), (5, 9, 2.2, "violet")):
        cristal(v, "tete", (x, -1, 39), (x * 1.7, -1, 40 + h), r, c)
    aureole(v, "tete", (0, 4, 38), 13, 1, "soufre")
    for a in (20, 55, 90, 125, 160):
        etoile(v, "tete", (13 * math.cos(math.radians(a)), 4, 38 + 13 * math.sin(math.radians(a))), 2.8, "soufre", ep=1)
    for n, s in ((1, 1), (2, -1)):  # bras énormes, posés au sol
        p = f"patte{n}"
        v.ell(p, (s * 15, 0, 26), (6, 6, 5.5), "pierre", p=3.2)
        chaine(v, p, [(s * 16, 0, 23, 3), (s * 17, -3, 14, 3)], "pierref")
        v.ell(p, (s * 18, -5, 6.5), (5.5, 6, 6.5), "pierre", p=3.6)
        anneau(v, p, (s * 18, -5, 11), (5, 5.5), 1.2, "or")
        v.box(p, (s * 18 - 2, -12, 5), (s * 18 + 2, -10, 9), "cyan")
        for dx in (-3, 0, 3):
            v.box(p, (s * 18 + dx - 1, -12, 0), (s * 18 + dx + 1, -10, 2), "soufre")
    for n, s in ((3, 1), (4, -1)):
        p = f"patte{n}"
        v.box(p, (s * 6 - 3, 0, 0), (s * 6 + 3, 7, 12), "pierref", dessous=True)
        v.box(p, (s * 6 - 4, -4, 0), (s * 6 + 4, 8, 4), "pierre", dessous=True)
        v.box(p, (s * 6 - 4, -4, 4), (s * 6 + 4, -3, 5), "or", dessous=True)
        v.box(p, (s * 6 - 1, -1, 6), (s * 6 + 1, 0, 10), "cyan")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # amas de cristaux sur les épaules, et éclats en orbite
        for a, b, r, c in (((13, 2, 29), (20, 2, 45), 3, "cyan"), ((16, 2, 29), (28, 2, 38), 2.6, "violet"),
                           ((11, 3, 30), (12, 4, 41), 2, "rose")):
            cristal(v, n, (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), r, c)
        for x, z, c in ((28, 24, "cyan"), (29, 12, "violet")):
            v.ell(n, (s * x, 2, z), (2.2, 2.2, 3.6), c, p=1.2)
    for y, z in ((9, 27), (9, 20)):
        cristal(v, "queue", (0, y, z), (0, y + 8, z + 4), 2.6, "violet", "rose")
    for x, z in ((5, 16), (-5, 15)):
        cristal(v, "queue", (x, 9, z), (x * 2, 15, z - 2), 1.8, "cyan")
    semer(v, ("pierre", "pierref"), ("soufre", "cyan", "blanc"), 3)


def hydre(v):
    v.ell("corps", (0, 7, 14), (12, 12, 10), "neant", p=2.4)
    v.peindre(lambda x, y, z: y < 6 and z < 17 and abs(x) < 7, "violet", parties={"corps"})
    v.peindre(lambda x, y, z: int(z) % 3 == 0, "magenta", parties={"corps"}, de="violet")
    pattes(v, 9, -1, 14, 9, 3, "neant", "neantf", griffes="toxique", bracelet="magenta")
    # orbe du néant sur le poitrail
    v.ell("corps", (0, -5, 15), (5, 3, 5), "or", p=2)
    v.ell("corps", (0, -7, 15), (3.5, 2.5, 3.5), "toxique", p=2)
    v.box("corps", (-1, -10, 13), (1, -9, 17), "noir")

    def tete(x, y, z, iris, corne):
        v.ell("tete", (x, y, z), (7, 6, 5.5), "neant", p=2.5)
        v.ell("tete", (x, y - 4, z - 5), (5.5, 4.5, 2), "violet", p=2.8)
        v.box("tete", (x - 4, y - 8, z - 4), (x + 4, y - 3, z - 2), "neantf")
        for dx in (-4, -2, 1, 3):
            v.box("tete", (x + dx, y - 9, z - 4), (x + dx + 1, y - 7, z - 2), "blanc")
        for s in G:
            # yeux lumineux en amande (les têtes sont décentrées : oeil() ne sait que la symétrie sur x = 0)
            x0 = int(x) + (1 if s > 0 else -5)
            v.motif("tete", x0, int(z) + 2, ["iiii", "ibni", ".nn."], {"i": iris, "b": "blanc", "n": "noir"})
            chaine(v, "tete", [(x + s * 4, y, z + 4, 2), (x + s * 8, y + 2, z + 8, 1.4), (x + s * 8, y + 2, z + 13, 0.4)], corne)

    chaine(v, "tete", [(0, 2, 18, 5), (0, 1, 27, 4), (0, -5, 37, 3.6)], "neant")
    for s in G:
        chaine(v, "tete", [(s * 7, 3, 17, 4.5), (s * 16, 1, 21, 3.4), (s * 17, -4, 27, 3.2)], "neant")
    v.peindre(lambda x, y, z: int(z) % 4 == 0 and z > 19, "magenta", parties={"tete"}, de="neant")
    tete(0, -8, 40, "toxique", "magenta")
    tete(18, -7, 29, "magenta", "toxique")
    tete(-18, -7, 29, "cyan", "toxique")
    E["couronne"](v, "tete", -8, 45, 4, "toxique")
    aureole(v, "tete", (0, 4, 43), 13, 1, "violet")
    rayons(v, "tete", (0, 4, 43), 14, 18, 12, "magenta", "toxique")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        voilure = [(9, 20), (16, 35), (27, 46), (36, 44), (33, 38), (38, 30), (31, 31), (32, 20), (24, 24), (22, 13), (16, 18), (10, 11)]
        v.voile(n, [(s * x, z) for x, z in voilure], 10, 2, "violetf")
        v.peindre(lambda x, y, z: abs(x) - z * 0.25 > 22, "magenta", parties={n})
        chaine(v, n, [(s * 9, 10, 20, 2.4), (s * 18, 10, 36, 2), (s * 28, 10, 46, 1)], "neantf")
        for fin in ((38, 30), (32, 20), (22, 13)):
            v.seg(n, (s * 18, 10, 36), (s * fin[0], 10, fin[1]), 1.2, 0.8, "neantf")
        cristal(v, n, (s * 27, 10, 45), (s * 29, 10, 53), 1.8, "magenta", "toxique")
    q = [(0, 17, 13, 6), (0, 26, 7, 4.2), (0, 33, 9, 3), (0, 36, 17, 2.2), (0, 33, 24, 1.6)]
    chaine(v, "queue", q, "neant")
    etoile(v, "queue", (0, 32, 27), 4, "toxique", ep=1.3)
    for y, z in ((10, 22), (17, 17), (26, 10), (33, 10), (36, 17)):
        cristal(v, "queue" if y > 17 else "corps", (0, y, z), (0, y + 3, z + 7), 2.2, "magenta", "toxique")
    semer(v, ("neant",), ("magenta", "cyan", "blanc", "toxique"), 3)


# ================================================================== œufs
def pointes(v, z, n, coul, pointe, lg=5, decal=0.0, r=9.5, monte=2):
    """Couronne de pointes autour de l'œuf."""
    for i in range(n):
        a = math.tau * (i + decal) / n
        d = (math.sin(a), -math.cos(a))
        cristal(v, "oeuf", (d[0] * (r - 2), d[1] * (r - 2), z), (d[0] * (r + lg), d[1] * (r + lg), z + monte), 1.7, coul, pointe)


def oeuf_tigre(v):
    coquille(v, "braise", r=10, h=26)
    v.peindre(lambda x, y, z: int(z + abs(math.atan2(x, -y)) * 4) % 7 < 2 and z > 13, "cendre")
    bande(v, 0, 6, "lave", dents=4, pas=8)
    bande(v, 10, 13, "or")
    bande(v, 6, 8, "soufre", dents=4, pas=8)
    pointes(v, 11.5, 8, "lave", "soufre", decal=0.5)
    v.box("oeuf", (-2.5, -13, 9), (2.5, -10, 15), "cyan")
    for s in G:
        v.voile("oeuf", [(s * 2, 20), (s * 9, 30), (s * 9, 18)], -2, 3, "braise")
        v.voile("oeuf", [(s * 4, 21), (s * 8, 27), (s * 8, 20)], -3, 1, "cendre")
    for z, r, c in ((27, 3, "lave"), (30, 2.2, "braise"), (32.5, 1.4, "soufre")):
        v.ell("oeuf", (0, 0, z), (r, r, r), c, p=2)


def oeuf_cerf(v):
    coquille(v, "nacre", r=10, h=26)
    bande(v, 0, 5, "aurore", dents=3, pas=8)
    bande(v, 5, 8, "cyan", dents=3, pas=8)
    bande(v, 8, 10, "violet", dents=3, pas=8)
    bande(v, 14, 16, "or")
    pointes(v, 15, 6, "or", "rose", lg=4, decal=0.5)
    etoile(v, "oeuf", (0, -11, 15), 3.6, "cyan", ep=1.2)
    for s in G:
        chaine(v, "oeuf", [(s * 3, 0, 23, 1.7), (s * 7, 0, 30, 1.5), (s * 12, 0, 33, 1.2), (s * 13, 0, 39, 0.7)], "or")
        cristal(v, "oeuf", (s * 7, 0, 30), (s * 5, 0, 37), 1.3, "or", "cyan")
        cristal(v, "oeuf", (s * 12, 0, 33), (s * 19, 0, 35), 1.3, "or", "aurore")
    aureole(v, "oeuf", (0, 3, 29), 7, 1, "soufre")


def oeuf_phenix(v):
    coquille(v, "lave", r=10, h=26)
    bande(v, 0, 9, "soufre", dents=5, pas=8)
    bande(v, 9, 12, "braise", dents=5, pas=8)
    bande(v, 17, 19, "or")
    pointes(v, 18, 8, "or", "magenta", lg=4, decal=0.5)
    etoile(v, "oeuf", (0, -11, 13), 3.6, "cyan", ep=1.3)
    for x, h, c in ((0, 36, "soufre"), (-4, 33, "braise"), (4, 33, "braise")):
        chaine(v, "oeuf", [(x * 0.4, 0, 24, 2), (x, 0, h - 3, 1.6), (x * 1.7, 0, h, 0.5)], c)
    for s in G:
        v.voile("oeuf", [(s * 8, 9), (s * 12, 21), (s * 24, 30), (s * 21, 22), (s * 25, 18), (s * 18, 16), (s * 20, 11), (s * 9, 6)],
                1, 3, "braise")
        v.peindre(lambda x, y, z: abs(x) > 17, "soufre", de="braise")
        v.peindre(lambda x, y, z: abs(x) > 21, "magenta", de="soufre")


def oeuf_baleine(v):
    coquille(v, "ocean", r=10, h=26)
    v.peindre(lambda x, y, z: z > 18, "abysse")
    bande(v, 0, 7, "cielc", dents=3, pas=8)
    bande(v, 11, 13, "soufre")
    semer(v, ("ocean", "abysse"), ("blanc", "soufre", "cyan", "rose"), 5)
    pointes(v, 12, 6, "cyan", "cristal", decal=0.5)
    chaine(v, "oeuf", [(0, -5, 22, 2.4), (0, -9, 30, 1.4), (0, -12, 36, 0.4)], "cristal")
    for s in G:
        v.voile("oeuf", [(s * 8, 8), (s * 15, 15), (s * 20, 22), (s * 19, 12), (s * 12, 6)], 0, 3, "violet")
        v.voile("oeuf", [(0, 24), (s * 5, 26), (s * 11, 34), (s * 5, 32), (0, 29)], 3, 2, "abysse")
    etoile(v, "oeuf", (0, -11, 17), 3.4, "soufre", ep=1.1)


def oeuf_golem(v):
    coquille(v, "pierre", r=10, h=26)
    v.peindre(lambda x, y, z: (int(x + z * 0.6) % 8 == 0 or int(z - x * 0.4) % 7 == 0), "pierref")
    bande(v, 4, 7, "or")
    bande(v, 18, 20, "or")
    semer(v, ("pierre", "pierref"), ("soufre", "cyan"), 3)
    for x, z in ((0, 8), (6, 0), (-6, 0), (0, -7), (3.5, 3.5), (-3.5, 3.5), (3.5, -3.5), (-3.5, -3.5)):
        v.seg("oeuf", (0, -10.5, 13), (x, -10.5, 13 + z), 1.8, 0.4, "soufre")
    v.ell("oeuf", (0, -11.5, 13), (2.4, 1.6, 2.4), "cyan", p=2)
    for x, h, r, c in ((0, 37, 2.8, "cyan"), (-4, 32, 2.2, "violet"), (4, 32, 2.2, "violet")):
        cristal(v, "oeuf", (x, 0, 23), (x * 1.9, 0, h), r, c)
    for s in G:
        cristal(v, "oeuf", (s * 7, 0, 14), (s * 18, 0, 23), 2.8, "cyan")
        cristal(v, "oeuf", (s * 7, 0, 9), (s * 17, 0, 11), 2, "violet")


def oeuf_hydre(v):
    coquille(v, "neant", r=10.5, h=27)
    bande(v, 4, 7, "magenta", dents=4, pas=8)
    bande(v, 9, 11, "toxique", dents=4, pas=8)
    bande(v, 19, 21, "violet", dents=2)
    semer(v, ("neant",), ("magenta", "cyan", "blanc", "toxique"), 4)
    pointes(v, 7, 8, "magenta", "toxique", lg=4, r=10, monte=-3)
    v.ell("oeuf", (0, -10, 15.5), (3.8, 2.5, 3.8), "toxique", p=2)
    v.box("oeuf", (-1, -14, 13), (1, -12, 18), "noir")
    E["couronne"](v, "oeuf", 0, 26, 4, "toxique")
    for s in G:
        chaine(v, "oeuf", [(s * 6, 0, 21, 2.8), (s * 14, 0, 26, 2), (s * 15, 0, 35, 0.5)], "violetf")
        v.peindre(lambda x, y, z: z > 29, "magenta", de="violetf")
        v.voile("oeuf", [(s * 8, 11), (s * 14, 21), (s * 22, 24), (s * 19, 17), (s * 21, 11), (s * 15, 14), (s * 9, 9)], 2, 2, "violet")


IDS = ("tigre", "cerf", "phenix", "baleine", "golem", "hydre")
# hauteur en studs, rareté comprise (6 = 2.0, 7 = 2.2, 8 = 2.45) : importer à l'échelle 1
HAUTEUR = dict(tigre=9.4, cerf=11.0, phenix=12.0, baleine=9.6, golem=11.0, hydre=12.0)
HAUTEUR_OEUF = dict(tigre=4.6, cerf=5.2, phenix=5.4, baleine=5.0, golem=5.2, hydre=5.6)


def _especes():
    """Anciennes + nouvelles : voxel.faire garde ainsi toutes les entrées de pivots.json."""
    e = _charger()
    e["ESPECES"].update({n: globals()[n] for n in IDS})
    e["OEUFS"].update({n: globals()["oeuf_" + n] for n in IDS})
    e["HAUTEUR"].update(HAUTEUR)
    e["HAUTEUR_OEUF"].update(HAUTEUR_OEUF)
    return e


V["charger"] = _especes


def pack():
    """Les 12 modèles dans un seul GLB, disposés comme tous_voxel.glb (colonnes, œufs à z = -14)."""
    e, sc = _especes(), V["scene_zoo"]()
    mat, _ = V["materiau_palette"]()
    objets = []
    for egg in (False, True):
        for i, ident in enumerate(IDS):
            nom = f"oeuf_{ident}" if egg else ident
            vox = V["Vox"]()
            e["OEUFS" if egg else "ESPECES"][ident](vox)
            vox.moucheter()
            racine, obs, _ = V["construire_objets"](sc, nom, vox, e["HAUTEUR_OEUF" if egg else "HAUTEUR"][ident], mat)
            racine.location = (i * 20, 20 if egg else 0, 0)
            if egg:
                obs[0].name = obs[0].data.name = nom
            objets += obs
    for o in objets:  # demi-tour, comme voxel.exporter
        o.location = (-o.location.x, -o.location.y, o.location.z)
        o.data.transform(__import__("mathutils").Matrix.Diagonal((-1, -1, 1, 1)))
    avant = bpy.context.window.scene
    bpy.context.window.scene = sc
    try:
        for o in sc.collection.objects:
            o.select_set(bool(o.get("zoo")))
        bpy.ops.export_scene.gltf(filepath=str(V["ASSETS"] / "nouveaux_voxel.glb"), export_format="GLB", use_selection=True,
                                  use_active_scene=True, export_yup=True, export_animations=False)
    finally:
        bpy.context.window.scene = avant
        V["vider"](sc)


def planche(vignettes, t=600):
    """6 colonnes : les animaux (tigre, cerf, phénix, baleine, golem, hydre), puis leurs œufs."""
    fond = np.empty((2 * t, 6 * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for n, nom in enumerate([*IDS, *(f"oeuf_{i}" for i in IDS)]):
        a = V["lire"](pathlib.Path(vignettes) / f"{nom}.png")
        y, x = (1 - n // 6) * t, n % 6 * t
        al = a[..., 3:4]
        fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    V["ecrire"](fond, V["ASSETS"] / "apercu_nouveaux.png")


def tout(vignettes, lesquels=IDS, exporte=True):
    photo = V["photo"]
    V["photo"] = lambda sc, objets, chemin, **kw: photo(sc, objets, chemin, res=600)
    try:
        bilan = V["faire"](list(lesquels), vignettes=vignettes, exporte=exporte)
    finally:
        V["photo"] = photo
    planche(vignettes)
    if exporte:
        pack()
    return bilan
