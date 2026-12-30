"""
Rôle    : formes des espèces des zones 52 à 70 (dragons, mythes, fantaisie), lues par voxel_bestiaire.py.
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


def coffre(v, p, c, l=6, h=5, bois="chocolat", ferrure="or"):
    """Coffre au trésor ouvert ; c = milieu du bas."""
    x, y, z = c
    v.box(p, (x - l, y - l * 0.7, z), (x + l, y + l * 0.7, z + h), bois)
    for dx in (-l, -1, l - 2):
        v.box(p, (x + dx, y - l * 0.7 - 1, z), (x + dx + 2, y + l * 0.7, z + h), ferrure)
    v.box(p, (x - l, y + l * 0.5, z + h), (x + l, y + l * 0.7 + 2, z + h * 2), bois)
    for k in range(9):
        a = k * 2.4
        boule(v, p, (x + math.cos(a) * l * 0.55, y + math.sin(a) * l * 0.35, z + h + 0.6), 1.7, ("or", "jaunec", "or", "rouge")[k % 4])


def tete_sup(v, x, y, z, r, c, iris, museau_c=None, nez="noir", oreille=None):
    """Tête de plus, décentrée (oeil() ne sait que la symétrie sur x = 0)."""
    v.ell("tete", (x, y, z), r, c, p=2.4)
    v.ell("tete", (x, y - r[1] * 0.85, z - r[2] * 0.4), (r[0] * 0.55, r[1] * 0.6, r[2] * 0.42), museau_c or c, p=2.4)
    v.box("tete", (x - 1.5, y - r[1] * 1.5, z - r[2] * 0.2), (x + 1.5, y - r[1] * 1.2, z + 1), nez)
    k = int(z + r[2] * 0.55)
    for x0 in (round(x) + 1, round(x) - 5):
        v.motif("tete", x0, k, [".nn.", "nbin", "niin", ".nn."], {"i": iris, "b": "blanc", "n": "noir"})
    if oreille:
        for s in G:
            chaine(v, "tete", [(x + s * r[0] * 0.6, y + 1, z + r[2] * 0.6, 2.2), (x + s * r[0] * 0.95, y + 1, z + r[2] + 5, 0.6)], oreille)


def roue(v, p, c, r, coul, dents=8, coeur=None, ep=1.0, plan="y"):
    """Roue dentée ; plan = axe de la roue (y : vue de face, x : vue de profil)."""
    def test(x, y, z):
        a, b, e = (x - c[0], z - c[2], y - c[1]) if plan == "y" else (y - c[1], z - c[2], x - c[0])
        d = math.hypot(a, b)
        dent = math.cos(math.atan2(b, a) * dents) > 0
        return abs(e) <= ep and r * 0.38 < d <= (r if dent else r * 0.78)
    m = r + 1
    v.forme(p, (c[0] - m, c[1] - m, c[2] - m), (c[0] + m, c[1] + m, c[2] + m), test, coul)
    if coeur:
        v.ell(p, c, (r * 0.4, ep + 0.6, r * 0.4) if plan == "y" else (ep + 0.6, r * 0.4, r * 0.4), coeur, p=2)


# ================================================================== 52 Dragons des forêts
@espece
def dragon_feuille(v):
    S = corps_dragon(v, "vert", "vertc", ["mousse", "vert", "lime"], "vertf", ["brunc", "lime"], "vertf", corps=(6.4, 8, 6.4), haut=6, cou=3, tete=(8, 7, 6.6), rx=2.2,
                     env=17, h=17, iris="ambre", ch=6, queue_g=None, crete_lg=4)
    b = S.bq
    for d in ((0, 0, 9), (-6, 1, 5), (6, 1, 5)):
        feuille(v, "queue", b[:3], (b[0] + d[0], b[1] + d[1], b[2] + d[2]), "lime", r=2.4)
    # pousse à deux feuilles entre les cornes
    v.seg("tete", (0, S.T.y, S.T.z + 5), (0, S.T.y, S.T.z + 10), 0.9, 0.8, "vertf")
    for s in G:
        feuille(v, "tete", (0, S.T.y, S.T.z + 10), (s * 7, S.T.y - 1, S.T.z + 13), "lime", r=2.2)
    fleur(v, "corps", (6.2, 0, S.zc + 4), 1.8, "rose")
    fleur(v, "corps", (-5.4, 7, S.zc + 5), 1.7, "blanc")
    taches(v, "vertf", n=9, r=1.5, parties=("corps",), de="vert")


@espece
def dragon_mousse(v):
    S = corps_dragon(v, "olive", "beurre", ["mousse"], "olivef", ["os", "brunc"], None, corps=(10, 12, 9), haut=7, cou=4, tete=(9, 7.6, 7), rx=3.6,
                     iris="lime", cornes_g="taureau", ch=9, queue_g=None, sans_ailes=True, crete_lg=0)
    # mousse épaisse sur le dos, qui coule sur les flancs
    v.peindre(lambda x, y, z: z > S.zc + 2.5 + 1.8 * math.sin(x * 0.9 + y * 0.6), "mousse", parties={"corps", "queue"}, de="olive")
    v.peindre(lambda x, y, z: z > S.T.z + 3 + math.sin(x * 1.2), "mousse", parties={"tete"}, de="olive")
    for x, y, h, r, c in ((-4, 1, 5, 4, "rouge"), (4.5, 7, 7, 4.6, "orange"), (-5, 10, 4, 3.4, "rouge"), (3, -2, 3, 2.6, "peche")):
        champignon(v, "corps", (x, y, S.dos(y) - 1.6), h, r, chapeau=c)
    for x, y in ((7, 1), (-8, 5), (0, 4), (6, 12)):
        fleur(v, "corps", (x, y, S.dos(y) - abs(x) * 0.35 + 0.6), 1.4, "blanc")
    champignon(v, "tete", (5, S.T.y, S.T.z + 5.4), 2, 2.4, chapeau="rouge")
    b = S.bq
    for k in range(3):
        champignon(v, "queue", (b[0] + (k - 1) * 3.4, b[1], b[2] - 1), 2 + (k == 1) * 3, 2.6 + (k == 1), chapeau="rouge" if k == 1 else "orange")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 4 < z < 7 + math.sin(x * 2), "mousse", parties={f"patte{n}"})
    for s in G:  # fougères en ailerons
        n = "aileG" if s > 0 else "aileD"
        for k in range(4):
            feuille(v, n, (s * 8.6, -1 + k * 3, S.zc + 4), (s * (17 - k), 1 + k * 4, S.zc + 12 - k * 2), "vert" if k % 2 else "lime", r=2)


@espece
def dragon_chene(v):
    S = corps_dragon(v, "brunc", "caramel", ["vertf", "vert", "lime"], "brun", ["os", "vert"], None, corps=(11, 14, 10), haut=11, cou=9, tete=(9.4, 8, 7.4), rx=4,
                     env=30, h=30, iris="lime", cornes_g="bois", ch=14, queue_g=None, griffes="os", crete_lg=0, cuir="plumes")
    # écorce
    v.peindre(lambda x, y, z: int(x * 1.3 + math.sin(z * 0.6) * 1.6 + 60) % 4 == 0, "chocolat", parties={"corps", "patte1", "patte2", "patte3", "patte4", "queue", "tete"}, de="brunc")
    d = S.dos(5)
    arbre(v, "corps", (0, 7, d - 2), 10, 11, tronc="brun", feuilles=("vert", "vertf", "mousse", "lime"), fruits="ambre")
    for x, y, h, r in ((-7, 0, 3, 3.6), (6.6, 14, 2, 4)):
        v.ell("corps", (x, y, S.dos(y) - 1), (r, r, 2.6), "mousse", p=2.2)
    for x, z, c in ((-9, 8, "lime"), (9, 8, "vert"), (0, 14, "lime")):  # feuillage dans les bois
        boule(v, "tete", (x, S.T.y + 2, S.T.z + z + 5), 2.8, c, dessous=True)
    for x, y in ((8, 2), (-8, 8)):
        champignon(v, "corps", (x, y, S.dos(y) - 5), 3, 2.6)
    b = S.bq
    for k, (dx, dz) in enumerate(((0, 0), (3.6, 1), (-3.6, 1), (0, 4.4))):
        boule(v, "queue", (b[0] + dx, b[1], b[2] + dz), 3.8, ("vert", "lime", "vertf", "mousse")[k])
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z < 4 and int(x * 2 + 60) % 3 == 0, "mousse", parties={f"patte{n}"})
    # barbe de lianes
    for x in (-3, 0, 3):
        chaine(v, "tete", [(x, S.m.y + 3, S.m.z - 4, 1.3), (x * 1.1, S.m.y + 4, S.m.z - 9 - (x == 0) * 3, 0.7)], "mousse")


# ================================================================== 53 Dragons des mers
@espece
def dragon_corail(v):
    S = corps_dragon(v, "corail", "creme", ["rosef", "corail", "peche"], "rosef", ["peche", "blanc"], "rosef", corps=(6.6, 8.4, 6.6), haut=6, cou=4, tete=(8, 7, 6.6), rx=2.2,
                     env=18, h=17, iris="turq", cornes_g="bois", ch=8, queue_g=None, crete_lg=3.6)
    taches(v, "peche", n=12, r=1.6, parties=("corps", "queue"), de="corail", coeur="blanc")
    b = S.bq
    for s in G:
        v.voile("queue", [(0, b[2] - 2), (s * 8, b[2] + 2), (s * 6, b[2] + 9), (0, b[2] + 4)], b[1] - 1, 2, "rosef")
    for x, y, h, c in ((4, 1, 6, "turq"), (-4, 6, 7, "ambre"), (3, 10, 5, "violet")):  # coraux tubulaires
        z = S.dos(y) - 1
        v.seg("corps", (x, y, z), (x * 1.2, y, z + h), 1.5, 1.8, c)
        v.seg("corps", (x, y, z + h * 0.4), (x + 3, y + 1, z + h * 0.8), 1.1, 1.3, c)
        v.tache((x * 1.2, y, z + h + 1.6), (1.1, 1.1, 1), "blanc", parties={"corps"})
    etoile(v, "tete", (5, S.T.y - 4, S.T.z + 5), 2.4, "ambre", ep=1)


@espece
def dragon_perle(v):
    S = long_dragon(v, "turq", "nacre", "rosec", "blanc", "or", r=4.6, tete=(8, 7.4, 6.8), haut=1.1, iris="rose", perle="nacre", cornes_g="bois", ch=9, moustache="or")
    v.peindre(lambda x, y, z: (int(y * 1.1 + 80) + int(z + 40)) % 4 == 0 and int(x + 60) % 2 == 0, "aqua", parties={"corps", "queue"}, de="turq")
    a = S.pts[len(S.pts) // 2]
    for s, n in ((1, "aileG"), (-1, "aileD")):  # voiles de nageoires
        q = S.pts[int(len(S.pts) * 0.72)]
        v.voile(n, [(q[0] + s * 4, q[2] - 2), (q[0] + s * 15, q[2] + 9), (q[0] + s * 17, q[2] + 2), (q[0] + s * 13, q[2] - 5)], q[1], 2, "rosec")
        v.peindre(lambda x, y, z: int(z * 0.9 + abs(x) * 0.5 + 40) % 4 == 0, "aqua", parties={n})
    p = (0, S.m.y - 6, S.m.z - 9)
    v.tache((-1.4, p[1] - 3, p[2] + 1.6), (1.3, 1.6, 1.3), "blanc", parties={"corps"})
    anneau(v, "corps", p, (5, 5), 0.7, "or", dessous=True)


@espece
def dragon_maree(v):
    S = corps_dragon(v, "ocean", "cielc", ["abysse", "ocean", "cyan", "blanc"], "bleuf", ["cristal", "cyan"], "turq", corps=(10, 13, 9.4), haut=10, cou=10, tete=(9, 8, 7.2), rx=3.6,
                     env=34, h=33, iris="aurore", ch=12, queue_g=None, gemme="cristal", crete_lg=8)
    v.peindre(lambda x, y, z: z > S.zc + 3 and int(z * 1.2 + math.sin(y * 0.8) * 2 + 60) % 5 == 0, "ciel", parties={"corps", "queue"}, de="ocean")
    for s in G:  # nageoires de joue en éventail
        v.voile("tete", [(s * 7, S.T.z + 3), (s * 17, S.T.z + 9), (s * 15, S.T.z + 2), (s * 18, S.T.z - 3), (s * 13, S.T.z - 4), (s * 7, S.T.z - 4)], S.T.y + 3, 2, "turq")
        v.peindre(lambda x, y, z: abs(x) > 14, "cristal", parties={"tete"}, de="turq")
        # deux vagues qui s'enroulent sous lui
        for k in range(12):
            a = math.radians(200 - k * 26)
            e = 7.5 - k * 0.42
            v.ell("corps", (s * (17 + math.cos(a) * e), 2, 8 + math.sin(a) * e), (2.7 - k * 0.1, 4, 2.7 - k * 0.1), "blanc" if k > 7 else "cyan" if k > 3 else "cielf")
    b = S.bq
    v.voile("queue", [(-1.5, b[2] - 2), (-11, b[2] + 6), (-8, b[2] + 15), (0, b[2] + 7), (8, b[2] + 15), (11, b[2] + 6), (1.5, b[2] - 2)], b[1] - 1, 2, "turq")
    v.peindre(lambda x, y, z: z > b[2] + 8, "cristal", parties={"queue"}, de="turq")
    v.seg("tete", (0, S.T.y - 2, S.T.z + 6), (0, S.T.y - 1, S.T.z + 17), 1.3, 1.1, "or")  # trident au front
    for x in (-4, 0, 4):
        v.seg("tete", (x, S.T.y - 1, S.T.z + 13), (x, S.T.y - 1, S.T.z + 20 + (x == 0) * 3), 1.2, 0.5, "or")
    v.box("tete", (-4.5, S.T.y - 2, S.T.z + 12), (4.5, S.T.y, S.T.z + 14), "or")


# ================================================================== 54 Dragons de glace
@espece
def dragon_givre(v):
    S = corps_dragon(v, "glace", "blanc", ["glacef", "glace", "blanc"], "glacef", ["blanc", "cyan"], "glacef", corps=(6.6, 8, 6.6), haut=6, cou=3, tete=(8.4, 7.2, 6.8), rx=2.3,
                     env=18, h=18, iris="cielf", ch=7, queue_g=None, crete_lg=4.5)
    b = S.bq
    for k in range(3):  # flocon
        a = math.pi * k / 3
        v.seg("queue", (b[0] - math.cos(a) * 7, b[1], b[2] + 4 - math.sin(a) * 7), (b[0] + math.cos(a) * 7, b[1], b[2] + 4 + math.sin(a) * 7), 1.1, 1.1, "cyan")
    boule(v, "queue", (b[0], b[1], b[2] + 4), 2.4, "blanc")
    v.peindre(lambda x, y, z: z > S.T.z + 4 + math.sin(x * 1.3), "blanc", parties={"tete"}, de="glace")
    anneau(v, "tete", (0, S.T.y + 3.4, S.T.z - 6.6), (5.6, 5), 1.5, "rouge")  # écharpe
    chaine(v, "tete", [(4, S.T.y - 1, S.T.z - 7, 1.7), (6, S.T.y - 3, S.T.z - 14, 1.5)], "rouge")
    semis(v, ("glace",), ("blanc", "cyan"), seuil=7)


@espece
def dragon_stalactite(v):
    S = corps_dragon(v, "glacef", "cielc", ["ciel"], "bleu", ["blanc", "cyan"], None, corps=(10, 12.5, 9), haut=8, cou=4, tete=(9, 8, 7), rx=3.8,
                     iris="cyan", cornes_g="cristal", ch=11, queue_g="massue", sans_ailes=True, crete_lg=0)
    for x, y, h, r, c in ((0, -2, 11, 3, "cyan"), (-4, 4, 14, 3.4, "glace"), (4.5, 5, 12, 3, "ciel"), (0, 10, 13, 3.2, "cyan"), (-5, 11, 8, 2.4, "ciel"), (6, -1, 7, 2.2, "glace")):
        cristal(v, "corps", (x, y, S.dos(y) - 2), (x * 1.6, y + 3, S.dos(y) + h), r, c)
    for x in (-7.5, -4, 4, 7.5):  # glaçons sous le ventre et le menton
        v.seg("corps", (x, 3, S.zc - 5), (x, 3, S.zc - 11), 1.6, 0.4, "cyan")
    for x in (-3, 0, 3):
        v.seg("tete", (x, S.m.y + 2, S.m.z - 4), (x, S.m.y + 2, S.m.z - 9 - (x == 0) * 2), 1.4, 0.4, "blanc")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # éventail d'éclats
        for k in range(4):
            cristal(v, n, (s * 8, 3 + k, S.zc + 2), (s * (21 - k * 1.5), 4 + k * 3, S.zc + 1 + k * 6), 2.4, "ciel" if k % 2 else "cyan")
    v.peindre(lambda x, y, z: z > S.zc + 5 + math.sin(x + y * 0.7), "blanc", parties={"corps"}, de="glacef")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 4 < z < 6, "cyan", parties={f"patte{n}"})


@espece
def dragon_glacier(v):
    S = corps_dragon(v, "blanc", "glace", ["glacef", "ciel", "cielc", "blanc"], "bleuc", ["cyan", "blanc"], "cyan", corps=(10.4, 13.5, 9.6), haut=11, cou=10, tete=(9.4, 8, 7.4), rx=3.8,
                     env=35, h=34, iris="cyan", ch=13, queue_g=None, gemme="cyan", crete_lg=9, griffes="cyan")
    v.peindre(lambda x, y, z: True, "neige", de="blanc", parties={"corps", "queue", "tete", "patte1", "patte2", "patte3", "patte4"})
    oeil(v, 2, S.oeil, iris="cyan", l=5, h=5)
    v.peindre(lambda x, y, z: z < S.zc - 2 + math.sin(y) * 1.4, "ciel", parties={"corps"}, de="neige")
    # couronne d'éclats et barbe de givre
    for x, h, c in ((0, 13, "cyan"), (-4, 9, "ciel"), (4, 9, "ciel")):
        cristal(v, "tete", (x, S.T.y - 1, S.T.z + 5), (x * 1.6, S.T.y, S.T.z + 7 + h), 2, c)
    for x in (-4, -2, 0, 2, 4):
        v.seg("tete", (x, S.m.y + 3, S.m.z - 4), (x * 0.8, S.m.y + 4, S.m.z - 12 + abs(x)), 1.5, 0.4, "cristal")
    b = S.bq
    for a in range(0, 360, 45):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        cristal(v, "queue", (b[0], b[1], b[2] + 3), (b[0] + c * 9, b[1], b[2] + 3 + s * 9), 1.8, "cyan" if a % 90 else "ciel")
    for s in G:
        for y in (0, 7):
            cristal(v, "corps", (s * 7, y, S.zc + 5), (s * 12, y + 4, S.zc + 14), 2.2, "ciel")
    for x, y, z in ((18, -10, 14), (-20, -6, 22), (14, 6, 4), (-13, -14, 6)):
        etoile(v, "corps", (x, y, z), 2, "cristal", ep=0.8)


# ================================================================== 55 Dragons de lave
def fissures(v, S, de, couls=("braise", "soufre"), parties=("corps", "queue", "tete"), pas=9):
    """Veines de lave dans la roche."""
    v.peindre(lambda x, y, z: abs((x * 0.8 + y * 1.1 + z * 0.9 + 3 * math.sin(z * 0.5 + y * 0.4) + 200) % pas) < 1.5, couls[0], parties=set(parties), de=de)
    v.peindre(lambda x, y, z: abs((x * 0.8 + y * 1.1 + z * 0.9 + 3 * math.sin(z * 0.5 + y * 0.4) + 199.6) % pas) < 0.7, couls[1], parties=set(parties), de=couls[0])


@espece
def dragon_tison(v):
    S = corps_dragon(v, "orange", "soufre", ["lave", "braise", "soufre"], "rougef", ["cendre", "soufre"], "lave", corps=(6.6, 8, 6.6), haut=6, cou=3, tete=(8.4, 7.2, 6.8), rx=2.3,
                     env=18, h=17, iris="lave", ch=6, queue_g="flamme", crete_lg=5)
    v.peindre(lambda x, y, z: z > S.zc + 4, "braise", parties={"corps"}, de="orange")
    flamme(v, "tete", (0, S.T.y + 1, S.T.z + 7), 2.8)
    taches(v, "lave", n=8, r=1.4, parties=("corps",), de="orange")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z < 3, "cendre", parties={f"patte{n}"}, de="orange")


@espece
def dragon_magma(v):
    S = corps_dragon(v, "cendre", "braise", ["lave"], "cendre", ["soufre", "lave"], None, corps=(10.4, 12.5, 9.4), haut=7.5, cou=4, tete=(9.4, 8, 7.2), rx=4,
                     iris="soufre", cornes_g="taureau", ch=11, queue_g="massue", sans_ailes=True, crete_lg=0, griffes="soufre")
    fissures(v, S, "cendre", parties=("corps", "queue", "tete", "patte1", "patte2", "patte3", "patte4"))
    for x, y, h in ((0, -3, 6), (-4.4, 2, 7), (4.4, 4, 8), (0, 9, 8), (-4, 13, 5), (4, 13, 5)):  # plaques de roche en fusion
        z = S.dos(y) - 2
        v.seg("corps", (x, y, z), (x * 1.3, y + 2, z + h), 3, 1.6, "grisf")
        v.tache((x * 1.3, y + 2, z + h + 1), (2.2, 2.2, 2.4), "braise", parties={"corps"}, de="grisf")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for k in range(3):
            v.seg(n, (s * 9, 2 + k * 3, S.zc + 4), (s * (17 - k), 3 + k * 4, S.zc + 12 - k * 3), 2.8, 1.2, "grisf")
            v.tache((s * (17 - k), 3 + k * 4, S.zc + 12 - k * 3), (3, 3, 3), "soufre", parties={n})
    for x in (-3, 3):  # bave de lave
        chaine(v, "tete", [(x, S.m.y + 1, S.m.z - 3, 1.2), (x, S.m.y + 1, S.m.z - 8, 1.5)], "soufre")
    v.ell("corps", (0, 0, 0.8), (11, 13, 0.9), "lave", dessous=True)


@espece
def dragon_volcan(v):
    S = corps_dragon(v, "rougef", "soufre", ["cendre", "lave", "braise", "soufre"], "cendre", ["cendre", "braise"], "braise", corps=(11, 14, 10), haut=11, cou=10, tete=(9.6, 8.2, 7.4), rx=4,
                     env=35, h=34, iris="soufre", ch=14, queue_g="flamme", crete_lg=0, griffes="soufre")
    fissures(v, S, "rougef", couls=("braise", "soufre"), parties=("corps", "queue", "patte1", "patte2", "patte3", "patte4"), pas=11)
    z = S.dos(6) - 3
    v.forme("corps", (-10, -4, z), (10, 16, z + 15), lambda x, y, d: math.hypot(x, y - 6) <= 9.6 - (d - z) * 0.42 + 0.7 * math.sin(math.atan2(y - 6, x) * 6), "cendre")
    v.ell("corps", (0, 6, z + 14.6), (3.6, 3.6, 1.6), "soufre")
    for k in range(7):  # coulées et gerbe
        a = math.tau * k / 7
        dx, dy = math.cos(a), math.sin(a)
        chaine(v, "corps", [(dx * 3.4, 6 + dy * 3.4, z + 14.4, 1.4), (dx * 6.8, 6 + dy * 6.8, z + 7, 1.3), (dx * 8.4, 6 + dy * 8.4, z + 3 + k % 3, 1)], "braise" if k % 2 else "lave")
        chaine(v, "corps", [(dx, 6 + dy, z + 15, 1.6), (dx * 4, 6 + dy * 4, z + 23 + k % 3 * 2, 1.2), (dx * 7, 6 + dy * 7, z + 21 + k % 3 * 2, 0.7)], ("soufre", "braise", "lave")[k % 3])
    flamme(v, "corps", (0, 6, z + 16), 3.4)
    crete(v, "tete", [(S.T.y + 5, S.T.z + 3), (S.T.y + 8, S.T.z - 4)], "braise", "soufre", lg=6)
    boule(v, "tete", (0, S.m.y - 3.4, S.m.z - 2.4), 2.6, "braise")
    boule(v, "tete", (0, S.m.y - 4.4, S.m.z - 2.4), 1.7, "soufre")


# ================================================================== 56 Dragons d'orage
@espece
def dragon_etincelle(v):
    S = corps_dragon(v, "soufre", "blanc", ["ambre", "soufre", "blanc"], "indigo", ["indigo", "cyan"], "indigo", corps=(6.6, 8, 6.6), haut=6, cou=3, tete=(8.4, 7.2, 6.8), rx=2.3,
                     env=18, h=18, iris="indigo", ch=7, queue_g=None, crete_lg=4)
    v.peindre(lambda x, y, z: True, "jaune", parties={"corps", "tete", "queue", "patte1", "patte2", "patte3", "patte4"}, de="soufre")
    rayures(v, "indigo", pas=7, ep=2, parties=("corps", "queue"), de="jaune", zmin=S.zc)
    b = S.bq
    eclair(v, "queue", (b[0] + 2, b[1], b[2] + 11), 13, r=1.8)
    for s in G:
        eclair(v, "tete", (s * 12, S.T.y + 2, S.T.z + 9), 8, "cyan", r=1, s=s)
        v.tache((s * 5.6, S.T.y - 6.4, S.T.z - 2.4), (1.8, 2, 1.6), "rouge", parties={"tete"})


@espece
def dragon_nuee(v):
    S = long_dragon(v, "bleuc", "blanc", "soufre", "blanc", "soufre", r=4.8, tete=(8.2, 7.4, 7), haut=1.1, iris="indigo", griffe="soufre", cornes_g="arriere", ch=11)
    for k in (0.05, 0.3, 0.55, 0.85):
        q = S.pts[int(k * (len(S.pts) - 1))]
        nuage(v, "queue" if k < 0.25 else "corps", (q[0] + (5 if k * 10 % 2 < 1 else -5), q[1] + 1, max(4, q[2] - 3)), 4.6, "blanc", "bleuc-")
    for k in (0.2, 0.62):
        q = S.pts[int(k * (len(S.pts) - 1))]
        eclair(v, "corps", (q[0] + 7, q[1] - 2, q[2] + 1), 10)
        eclair(v, "corps", (q[0] - 7, q[1] - 2, q[2] + 2), 9, s=-1)
    v.peindre(lambda x, y, z: (int(y * 1.1 + 80) + int(z + 40)) % 5 == 0, "bleu", parties={"corps", "queue"}, de="bleuc")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        q = S.pts[int(len(S.pts) * 0.74)]
        nuage(v, n, (q[0] + s * 10, q[1] + 2, q[2] + 3), 4.4, "blanc", "cielc")
        eclair(v, n, (q[0] + s * 13, q[1], q[2] + 1), 8, s=s)


@espece
def dragon_tonnerre(v):
    S = corps_dragon(v, "indigo", "lavande", ["nuitf", "indigo", "violet", "soufre"], "nuitf", ["soufre", "blanc"], "soufre", corps=(10.4, 13.5, 9.6), haut=11, cou=10, tete=(9.4, 8, 7.4), rx=3.8,
                     env=36, h=35, iris="soufre", ch=14, queue_g=None, crete_lg=9, griffes="soufre", yeux=dict(x=2, l=5, h=5, joue=False))
    for s, n in ((1, "aileG"), (-1, "aileD")):  # éclairs dans les membranes
        for a, h in ((14, 30), (24, 26)):
            eclair(v, n, (s * (S.corps[0] + a), 4.4, S.zc + h), 19, r=1.5, s=s)
        eclair(v, "corps", (s * 9.4, 2, S.zc + 7), 12, r=1.5, s=s)
    eclair(v, "corps", (1.6, -7.4, S.zc + 8), 13, "soufre", r=1.8)
    nuage(v, "corps", (0, 9, S.dos(9) + 1.5), 7, "gris", "grisf")
    nuage(v, "corps", (0, 4, 3.6), 9, "gris", "grisf")
    b = S.bq
    nuage(v, "queue", (b[0], b[1], b[2] + 2), 4.6, "grisc", "gris")
    eclair(v, "queue", (b[0] + 1, b[1] - 3, b[2] + 1), 12, r=1.6)
    for s in G:
        for k in (0, 1):
            chaine(v, "tete", [(s * 7, S.T.y + 3, S.T.z - 1 - k * 3, 2.2), (s * (15 - k), S.T.y + 7, S.T.z + 4 - k * 5, 0.5)], "violet")
    etoile(v, "tete", (0, S.T.y - 6, S.T.z + 6.4), 2.6, "cyan", ep=1)
    semis(v, ("indigo",), ("cyan", "soufre", "blanc"), seuil=2)


# ================================================================== 57 Dragons d'or
@espece
def dragon_tresor(v):
    S = corps_dragon(v, "emeraude", "or", ["rouge"], "or", ["or", "jaunec"], "or", corps=(10, 12.5, 9.2), haut=8, cou=4, tete=(9.2, 8, 7), rx=3.7,
                     iris="or", ch=10, queue_g="fleche", sans_ailes=True, crete_lg=0, griffes="or", bracelet="or")
    v.peindre(lambda x, y, z: z > S.zc and (int(y + 60) + int(z * 1.2)) % 3 == 0 and int(x + 60) % 3 == 0, "or", parties={"corps", "queue"}, de="emeraude")
    coffre(v, "corps", (0, 7, S.dos(7) - 2.5), l=8, h=6)
    couronne(v, "tete", S.T.y, S.T.z + 6, 5, "rouge")
    anneau(v, "tete", (0, S.T.y + 4, S.T.z - 7), (6.6, 6), 1.5, "or")
    v.ell("tete", (0, S.T.y - 2.4, S.T.z - 9), (2.4, 1.6, 3), "rouge")
    # tas de pièces et de gemmes sous ses pattes
    for k in range(34):
        a, e = k * 2.4, 6 + (k * 7 % 10)
        v.ell("corps", (math.cos(a) * e, 3 + math.sin(a) * e * 1.1, 0.9 + (k % 3) * 0.7), (2.3, 2.3, 0.9), "or" if k % 4 else "jaunec", dessous=True)
    for x, y, c in ((13, -9, "rouge"), (-13, -6, "cyan"), (-10, 15, "violet"), (12, 12, "cyan")):
        v.ell("corps", (x, y, 2), (2, 2, 2.2), c, p=1.4)
    for s, n in ((1, "aileG"), (-1, "aileD")):  # petites ailes brodées
        v.voile(n, [(s * 8, S.zc + 3), (s * 14, S.zc + 14), (s * 21, S.zc + 13), (s * 19, S.zc + 7), (s * 15, S.zc + 7), (s * 13, S.zc + 1)], 6, 2, "rouge")
        chaine(v, n, [(s * 8, 6.6, S.zc + 3, 1.6), (s * 14, 6.6, S.zc + 14, 1.4), (s * 21, 6.6, S.zc + 13, 0.8)], "or")


@espece
def dragon_empereur(v):
    S = long_dragon(v, "or", "creme", "rouge", "rouge", "corail", r=5.6, tete=(9.4, 8.4, 7.8), haut=1.35, iris="rouge", griffe="blanc", perle="cyan", ondes=2.4, cornes_g="bois", ch=12, lg=1.25, moustache="rouge")
    v.peindre(lambda x, y, z: (int(y * 1.1 + 80) + int(z * 1.1 + 40)) % 4 == 0 and int(x + 60) % 3 < 2, "ambre", parties={"corps", "queue"}, de="or")
    v.peindre(lambda x, y, z: (int(y * 1.1 + 80) + int(z * 1.1 + 40)) % 8 == 2 and int(x + 60) % 4 == 0, "rouge", parties={"corps", "queue"}, de="or")
    couronne(v, "tete", S.T.y + 1, S.T.z + 7, 6, "emeraude")
    p = (0, S.m.y - 6, S.m.z - 9)
    boule(v, "corps", p, 4.6, "cyan")
    v.tache((-1.6, p[1] - 4, p[2] + 2), (1.6, 2, 1.6), "blanc", parties={"corps"})
    for k in range(6):
        a = math.tau * k / 6
        flamme(v, "corps", (p[0] + math.cos(a) * 6, p[1] + 1, p[2] + math.sin(a) * 6), 1.3)
    for k in (0.15, 0.45):  # anneaux de jade
        q = S.pts[int(k * (len(S.pts) - 1))]
        anneau(v, "queue" if k < 0.25 else "corps", (q[0], q[1], q[2]), (q[3] + 1, q[3] + 1), 1.5, "emeraude")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # ailes-étendards
        q = S.pts[int(len(S.pts) * 0.72)]
        v.voile(n, [(q[0] + s * 4, q[2] + 1), (q[0] + s * 14, q[2] + 15), (q[0] + s * 24, q[2] + 13), (q[0] + s * 19, q[2] + 8), (q[0] + s * 21, q[2] + 2), (q[0] + s * 14, q[2] + 3), (q[0] + s * 13, q[2] - 4)], q[1] + 1, 2, "rouge")
        v.peindre(lambda x, y, z: abs(x - q[0]) + (z - q[2]) * 0.4 > 20, "soufre", parties={n})
        chaine(v, n, [(q[0] + s * 4, q[1] + 1, q[2] + 1, 2), (q[0] + s * 14, q[1] + 1, q[2] + 15, 1.6), (q[0] + s * 24, q[1] + 1, q[2] + 13, 0.8)], "ambre")
    for x, y, z in ((14, -8, 6), (-15, 0, 12), (12, 10, 30)):
        nuage(v, "corps", (x, y, z), 3.4, "creme", "peche")


# ================================================================== 58 Dragons du néant
@espece
def dragon_ombre(v):
    S = corps_dragon(v, "neant", "nuitc", ["neantf", "neant", "violet"], "neantf", ["violet", "magenta"], "magenta", corps=(6.6, 8, 6.6), haut=6, cou=3, tete=(8.4, 7.2, 6.8), rx=2.3,
                     env=19, h=18, iris="magenta", ch=8, queue_g=None, crete_lg=5, griffes="magenta")
    b = S.bq
    for k in range(3):  # queue qui part en fumée
        boule(v, "queue", (b[0] + (k - 1) * 2, b[1] + k, b[2] + 2 + k * 3), 3 - k * 0.7, ("neant", "violetf", "violet")[k])
    for x, y, z, r in ((9, 6, 3, 2.4), (-9, 2, 4, 2), (7, -7, 2, 1.6), (-7, 12, 3, 2.2)):
        boule(v, "corps", (x, y, z), r, "violetf")
    semis(v, ("neant",), ("magenta", "cyan", "violet"), seuil=4)


@espece
def dragon_eclipse(v):
    S = corps_dragon(v, "neantf", "violetf", ["neantf", "violetf", "ambre", "soufre"], "encre", ["soufre", "blanc"], "ambre", corps=(8.6, 11, 8.4), haut=9, cou=7, tete=(8.8, 7.6, 7), rx=3.1,
                     env=28, h=27, iris="soufre", ch=11, queue_g=None, crete_lg=6, griffes="soufre")
    # le soleil caché derrière la tête : disque noir, couronne de feu
    c = (0, S.T.y + 5, S.T.z + 5)
    rayons(v, "tete", c, 14, 20, 16, "ambre", "soufre")
    for r, coul in ((14, "soufre"), (12.6, "ambre")):
        aureole(v, "tete", c, r, 1, coul)
    b = S.bq
    boule(v, "queue", (b[0], b[1], b[2] + 3), 4.4, "noir")
    aureole(v, "queue", (b[0], b[1], b[2] + 3), 5.6, 0.9, "soufre")
    v.ell("corps", (0, -7.6, S.zc + 1), (3.4, 1.6, 3.4), "noir")
    aureole(v, "corps", (0, -7.8, S.zc + 1), 4.4, 0.9, "soufre")
    semis(v, ("neantf",), ("soufre", "ambre", "violet"), seuil=3)


@espece
def dragon_neant(v):
    S = corps_dragon(v, "neantf", "magenta", ["neantf", "neant", "violet", "magenta"], "nuitf", ["cyan", "blanc"], "magenta", corps=(11, 14.5, 10.4), haut=12, cou=11, tete=(9.8, 8.4, 7.8), rx=4.2,
                     env=40, h=39, iris="cyan", ch=16, queue_g=None, crete_lg=10, griffes="cyan", bracelet="magenta", yeux=dict(x=2, l=5, h=5, joue=False, bord="violet"))
    # trou noir au cœur du poitrail, anneaux d'accrétion
    q = (0, -11.5, S.zc + 1)
    boule(v, "corps", q, 5.4, "noir")
    for r, c in ((7, "soufre"), (8.8, "magenta"), (10.4, "violet")):
        anneau_incline(v, "corps", q, r, c, ep=0.9, pente=0.35, haut=0.9)
    # grand anneau autour du corps
    for r, c, e in ((25, "magenta", 1.2), (27.6, "cyan", 1), (30, "violet", 0.9)):
        anneau_incline(v, "corps", (0, 4, S.zc), r, c, ep=e, pente=0.2, haut=1)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        cristal(v, n, (s * 19, 5, S.zc + 30), (s * 21, 4, S.zc + 45), 2.6, "magenta", "cyan")
        chaine(v, "tete", [(s * 6, S.T.y - 2, S.T.z + 5, 2.4), (s * 15, S.T.y + 1, S.T.z + 8, 1.8), (s * 18, S.T.y - 2, S.T.z + 15, 0.5)], "magenta")
        for k in range(3):
            v.seg("tete", (s * 7, S.T.y + 2, S.T.z - k * 3), (s * (14 - k * 2), S.T.y + 7, S.T.z + 2 - k * 4), 2, 0.5, "violet")
    etoile(v, "tete", (0, S.T.y - 6.4, S.T.z + 7), 3.2, "cyan", ep=1.2)
    b = S.bq
    boule(v, "queue", (b[0], b[1], b[2] + 3), 4.6, "noir")
    for r, c in ((6.4, "cyan"), (8, "magenta")):
        anneau_incline(v, "queue", (b[0], b[1], b[2] + 3), r, c, ep=0.9, pente=0.4, haut=0.9)
    semis(v, ("neantf", "neant"), ("blanc", "cyan", "magenta", "soufre"), seuil=3)
    for x, y, z, c in ((24, -12, 34, "cyan"), (-26, -8, 40, "magenta"), (20, 16, 60, "soufre"), (-18, -16, 10, "cyan")):
        etoile(v, "corps", (x, y, z), 3, c)


# ================================================================== 59 Olympe
@espece
def chouette_sage(v):
    S = oiseau(v, "marbre", None, corps=(7.6, 7, 8.4), haut=3, tete=(9, 7.4, 7.4), pat="or", avance=2)
    for k in range(4):
        for x in range(-2 + k % 2, 3):
            v.motif("corps", x * 3 - 1, int(S.zc + 4 - k * 3), ["o.o", ".o."], {"o": "sable"})
    for s in G:
        v.tache((s * 4, S.T.y - 7, S.T.z + 1), (4.2, 3.4, 4.6), "blanc", parties={"tete"}, de="marbre")
    bec(v, S, "or", l=2.4, w=1.6, h=1.8)
    oeil(v, 1, int(S.T.z + 4), l=6, h=6, iris="ambre")
    # laurier d'or, toge et parchemin
    for s in G:
        for k in range(5):
            a = math.radians(20 + k * 30)
            q = (s * math.cos(a) * 8.6, S.T.y - 1.4, S.T.z + 3 + math.sin(a) * 5.4)
            feuille(v, "tete", q, (q[0] + s * 1.5, q[1] - 1, q[2] + 4), "or" if k % 2 else "ambre", r=1.5)
        v.voile("tete", [(s * 4, S.T.z + 5), (s * 9, S.T.z + 12), (s * 9, S.T.z + 3)], S.T.y + 1, 2, "marbre-")
    v.peindre(lambda x, y, z: -1 < (x + (z - S.zc) * 0.9) < 3.4 and y < 4, "ocean", parties={"corps"})
    v.peindre(lambda x, y, z: 3.4 <= (x + (z - S.zc) * 0.9) < 4.6 and y < 4, "or", parties={"corps"})
    ailes(v, S, ["marbre", "sable", "or"], env=17, h=17, y=2, os="or")
    eventail(v, S, ["marbre", "or"], n=3, lg=6, ouvre=22)
    v.seg("patte1", (3, -4.6, 1.4), (9, -4.6, 1.4), 1.6, 1.6, "creme")
    for x in (3, 9):
        v.seg("patte1", (x, -4.6, 1.4), (x + 0.6, -4.6, 1.4), 2, 2, "or")


@espece
def minotaure(v):
    S = robot(v, "marbre", "chocolat", "or", corps=(10, 7, 9), haut=10, tete=(8, 7, 7), poing=4.8, accent="or")
    T = S.T
    v.ell("tete", (0, T.y - 6, T.z - 2.6), (5, 4, 3.4), "creme", p=2.6)
    for s in G:
        v.box("tete", (s * 2.4 - 0.6, T.y - 10.6, T.z - 2), (s * 2.4 + 0.6, T.y - 9, T.z - 0.6), "brun")
    aureole(v, "tete", (0, T.y - 9.6, T.z - 5), 1.8, 0.7, "or")
    visage(v, S, x=2, l=4, h=5, iris="rouge", joue=False, dk=1)
    cornes(v, S, "taureau", "os", "or", h=15)
    oreilles(v, S, "cote", "marbre", "rosec", h=5)
    v.ell("tete", (0, T.y + 1, T.z + 6), (5, 5, 3), "chocolat", p=2.3)
    for x in (-3, 0, 3):
        v.seg("tete", (x, T.y - 3, T.z + 7), (x * 1.2, T.y - 6.4, T.z + 4.4), 1.8, 0.8, "chocolat")
    # pectoraux, ceinture, jupe à lanières, veines dorées du marbre
    v.peindre(lambda x, y, z: y < 0 and abs(z - S.zc - 1 - abs(x) * 0.16) < 0.6, "sable", parties={"corps"}, de="marbre")
    v.peindre(lambda x, y, z: y < 0 and abs(x) < 0.6 and z > S.zc - 5, "sable", parties={"corps"}, de="marbre")
    anneau(v, "corps", (0, 2, 13), (8.6, 7), 1.6, "or")
    v.box("corps", (-2, -6.6, 11.4), (2, -4, 15), "rouge")
    for k in range(9):
        a = math.tau * k / 9
        v.seg("corps", (math.sin(a) * 7, 2 - math.cos(a) * 6, 12), (math.sin(a) * 8.6, 2 - math.cos(a) * 7.4, 6.6), 1.9, 1.5, "rouge" if k % 2 else "rougef")
    v.peindre(lambda x, y, z: abs((x * 0.7 + y * 0.6 + z * 1.1 + 3 * math.sin(z * 0.4) + 200) % 13) < 0.9, "or", de="marbre")
    for q in ("patte1", "patte2"):
        v.peindre(lambda x, y, z: 9 <= z < 12, "or", parties={q})
    # double hache
    x = 14.4
    v.seg("patte2", (-x, -7, 2), (-x, -7, 34), 1.1, 1.1, "brun")
    for s in G:
        v.voile("patte2", [(-x, 27), (-x + s * 8, 22), (-x + s * 9.4, 28), (-x + s * 8, 34), (-x, 29.4)], -8, 2, "argent")
        v.peindre(lambda a, b, z: abs(a + x) > 7.4 and z > 20, "or", parties={"patte2"}, de="argent")
    queue(v, S, "tombante", "marbre", "chocolat")


@espece
def cerbere(v):
    S = quad(v, "encre", None, corps=(9.4, 13, 8.6), haut=12, rx=3.2, pied="cendre", tete=(8.4, 7.6, 7.4), cou=3, avance=4, rcou=6, griffes="soufre", bracelet="or")
    museau(v, S, r=(4.4, 5, 3.2), coul="grisf", nez="noir")
    visage(v, S, x=2, l=4, h=5, iris="braise", joue=False)
    oreilles(v, S, "pointe", "encre", "lave", h=8)
    for s in G:
        chaine(v, "tete", [(s * 6, 0, S.zc + 4, 5), (s * 14, -5, S.T.z - 5, 4.4)], "encre")
        tete_sup(v, s * 16, S.T.y + 3, S.T.z - 4, (7.4, 7, 6.6), "encre", "soufre" if s > 0 else "aurore", museau_c="grisf", oreille="encre")
        anneau(v, "tete", (s * 13, -2, S.T.z - 9), (5.4, 5), 1.2, "or", dessous=True)
        for d in (-1, 1):
            v.box("tete", (s * 16 + d * 2 - 0.5, S.T.y - 7.6, S.T.z - 9.6), (s * 16 + d * 2 + 0.5, S.T.y - 6, S.T.z - 7.4), "blanc")
            v.box("tete", (d * 2.4 - 0.5, S.m.y + 0.2, S.m.z - 4.6), (d * 2.4 + 0.5, S.m.y + 1.6, S.m.z - 2), "blanc")
    # collier clouté, braises sur l'échine
    anneau(v, "tete", (0, S.T.y + 4, S.T.z - 8), (7, 6.4), 1.7, "or")
    for k in range(5):
        a = math.radians(-60 + k * 30)
        v.seg("tete", (math.sin(a) * 7, S.T.y + 4 - math.cos(a) * 6.4, S.T.z - 8), (math.sin(a) * 10, S.T.y + 4 - math.cos(a) * 9.6, S.T.z - 8), 1.2, 0.4, "blanc")
    for k in range(5):
        y = 0 + k * 3.6
        flamme(v, "corps", (0, y, S.dos(y) - 0.5), 2.4 - k * 0.15, dy=0.8)
    chaine(v, "queue", [(0, S.yq - 2, S.zq, 2.6), (0, S.yq + 6, S.zq + 3, 2.4), (0, S.yq + 8, S.zq + 11, 2)], "encre")
    flamme(v, "queue", (0, S.yq + 8, S.zq + 13), 3.4)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 6 < z < 8 + math.sin(x * 2), "braise", parties={f"patte{n}"}, de="encre")


# ================================================================== 60 Valhalla
RUNES = (["c.c", "cc.", "cc.", "c.."], ["c.c", "ccc", "c.c", "c.c"], ["cc.", "c.c", "cc.", "c.c"])


@espece
def corbeau_runes(v):
    S = oiseau(v, "ardoise", None, corps=(6.8, 7.4, 7.6), haut=4, tete=(7.6, 7, 6.8), pat="grisf", avance=3)
    bec(v, S, "ambre", l=6, w=2.6, h=2.6)
    visage(v, S, x=2, l=4, h=5, iris="cyan", joue=False, dk=1)
    # casque à cornes
    v.forme("tete", (-9, S.T.y - 8, S.T.z + 2.6), (9, S.T.y + 9, S.T.z + 9),
            lambda x, y, z: z > S.T.z + 3.4 and (x / 8.4) ** 2 + ((y - S.T.y) / 7.8) ** 2 + ((z - S.T.z) / 8.2) ** 2 <= 1, "acier")
    v.peindre(lambda x, y, z: z < S.T.z + 5.2 or abs(x) < 1, "or", parties={"tete"}, de="acier")
    for s in G:
        chaine(v, "tete", [(s * 7, S.T.y, S.T.z + 5, 2), (s * 12, S.T.y, S.T.z + 8, 1.7), (s * 13, S.T.y, S.T.z + 14, 0.5)], "os")
    ailes(v, S, ["ardoise", "encre", "bleuf"], env=20, h=19, y=2, os="encre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for k, m in enumerate(RUNES):
            x0 = 7 + k * 5
            v.motif(n, x0 if s > 0 else -x0 - 3, int(S.zc + 12 - k), m, {"c": "cyan"}, relief=1)
    v.motif("corps", -1, int(S.zc + 2), RUNES[2], {"c": "cyan"})
    eventail(v, S, ["ardoise", "encre"], n=5, lg=9, ouvre=17, incl=0.1)


@espece
def bouc_tonnerre(v):
    S = quad(v, "neige", None, corps=(7.6, 11, 7.4), haut=11, rx=2.5, pattec="neige", pied="ardoise", tete=(7.4, 6.8, 6.6), cou=4, avance=3, rcou=5.4)
    for k in range(20):  # longue toison
        a = math.radians(-20 + (k % 10) * 24.5)
        y = -4 + (k // 10) * 9 + (k % 3)
        v.seg("corps", (math.cos(a) * 6.4, y, S.zc + math.sin(a) * 5), (math.cos(a) * 9, y + 1.5, S.zc - 6 + math.sin(a) * 3), 2.6, 1, "neige" if k % 3 else "grisc")
    museau(v, S, r=(3.6, 4, 3), coul="grisc", nez="ardoise", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="cyan")
    cornes(v, S, "bouquetin", "or", "ambre", h=17)
    oreilles(v, S, "cote", "neige", "rosec", h=5)
    chaine(v, "tete", [(0, S.m.y + 3, S.m.z - 2, 2.4), (0, S.m.y + 3.4, S.m.z - 8, 1.8), (0, S.m.y + 5, S.m.z - 12, 0.7)], "neige")  # barbiche
    v.peindre(lambda x, y, z: z < S.m.z - 7, "cyan", parties={"tete"}, de="neige")
    # harnais et petit marteau runique
    for y in (-3, 7):
        v.peindre(lambda x, a, z: abs(a - y) < 1.1, "rouge", parties={"corps"})
    v.box("corps", (-5, 0, S.dos(3) - 1), (5, 6, S.dos(3) + 1.4), "rouge")
    v.seg("corps", (0, 3, S.dos(3)), (0, 3, S.dos(3) + 9), 1.1, 1.1, "brun")
    v.box("corps", (-5.6, 0, S.dos(3) + 8), (5.6, 6, S.dos(3) + 14), "acier")
    for s in G:
        v.box("corps", (s * 5 - 1, -0.6, S.dos(3) + 7.6), (s * 5 + 1, 6.6, S.dos(3) + 14.4), "or")
        eclair(v, "corps", (s * 10.4, -1, S.zc + 9), 10, "cyan", r=1.2, s=s)
    v.motif("corps", -1, int(S.dos(3) + 12), RUNES[1], {"c": "cyan"})
    queue(v, S, "courte", "neige", lg=1.1)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3 <= z < 4.4, "cyan", parties={f"patte{n}"})


@espece
def loup_geant(v):
    S = quad(v, "acierf", "grisc", corps=(9.6, 14, 9), haut=13, rx=3.2, pied="grisc", tete=(9.8, 8.4, 8.2), cou=2, avance=3, rcou=7, griffes="cyan")
    v.peindre(lambda x, y, z: y < S.T.y - 2 and z < S.T.z, "grisc", parties={"tete"}, de="acierf")
    museau(v, S, r=(4.6, 6, 3.6), coul="grisc", nez="noir")
    visage(v, S, x=2, l=5, h=5, iris="cyan", joue=False, bord="ardoise")
    oreilles(v, S, "pointe", "acierf", "ardoise", h=10)
    criniere(v, S, ["ardoise", "acier", "grisc"], r=9, lg=7, pas=26, y=4)
    v.ell("tete", (0, S.T.y, S.T.z), (9.4, 8, 7.8), "acierf", dessous=True)
    for s in G:
        v.box("tete", (s * 3 - 0.6, S.m.y + 0.4, S.m.z - 6), (s * 3 + 0.6, S.m.y + 2, S.m.z - 2.4), "blanc")
    # chaîne brisée et runes sur les flancs
    for k in range(9):
        a = math.radians(-100 + k * 25)
        v.ell("corps", (math.sin(a) * 9.6, -5 - math.cos(a) * 6, S.zc + 1 - abs(k - 4) * 0.2), (1.8, 1.8, 1.8), "or" if k % 2 else "ambre")
    for k in range(3):
        v.ell("corps", (0, -12, S.zc - 2 - k * 3), (1.5, 1.5, 2), "ambre" if k % 2 else "or")
    for s in G:
        for k in range(3):
            y0 = 2 + k * 5
            for r, l in enumerate(RUNES[k]):
                for n, ch in enumerate(l):
                    if ch == "c":
                        v.peindre(lambda x, y, z: s * x > 5 and y0 + n < y < y0 + n + 1.4 and abs(z - S.zc - 4 + r * 1.4) < 0.8, "cyan", parties={"corps"})
    crete(v, "corps", [(y, S.dos(y)) for y in (3, 7, 11, 15)], "ardoise", "cyan", r=2.6, lg=7, dy=4)
    queue(v, S, "panache", "acierf", "grisc", lg=1.25)
    semis(v, ("ardoise",), ("cyan", "blanc"), seuil=3)


# ================================================================== 61 Sables des dieux
@espece
def scarabee(v):
    S = insecte(v, "orf", "or", corps=(10, 11, 7), haut=5, tete=(6.6, 5, 5), patte="orf", tetec="turqf")
    v.peindre(lambda x, y, z: abs(x) < 0.9 and z > S.zc, "turqf", parties={"corps"}, de="or")
    v.peindre(lambda x, y, z: z > S.zc and -3 < y < -1, "turq", parties={"corps"}, de="or")
    for s in G:
        v.tache((s * 5.6, 5, S.dos(5) - 1.4), (2.6, 3.4, 3), "turq", parties={"corps"})
        v.tache((s * 5.6, 5, S.dos(5) - 1.2), (1.3, 1.8, 2.6), "rouge", parties={"corps"})
        v.seg("tete", (s * 3, S.T.y - 3, S.T.z + 2), (s * 5, S.T.y - 8, S.T.z + 4), 1.3, 0.6, "or")
        ailes_n = "aileG" if s > 0 else "aileD"  # ailes de cérémonie, rayées
        v.voile(ailes_n, [(s * 8, S.zc + 3), (s * 14, S.zc + 14), (s * 24, S.zc + 17), (s * 26, S.zc + 11), (s * 20, S.zc + 6), (s * 12, S.zc + 1)], 5, 2, "turq")
        for k, c in enumerate(("or", "ocean", "or", "rouge")):
            v.peindre(lambda x, y, z: 11 + k * 4 < abs(x) + (z - S.zc) * 0.25 < 12.6 + k * 4, c, parties={ailes_n})
    visage(v, S, x=1, l=4, h=4, joue=True)
    # disque solaire porté sur la tête
    z = S.T.z + 13
    v.ell("tete", (0, S.T.y + 1, z), (6.4, 1.8, 6.4), "rouge")
    aureole(v, "tete", (0, S.T.y + 1, z), 6.6, 1.1, "or")
    for s in G:
        chaine(v, "tete", [(s * 3, S.T.y, S.T.z + 3, 1.4), (s * 7.6, S.T.y + 1, z - 4, 1.4), (s * 8.6, S.T.y + 1, z + 4, 0.7)], "or")
    boule(v, "queue", (0, S.yq + 1, S.zq), 2.4, "orf")


@espece
def chat_pharaon(v):
    S = quad(v, "encre", None, corps=(6.6, 10.5, 6.8), haut=12, rx=1.9, pied="encre", tete=(8, 6.8, 6.8), cou=5, avance=3, rcou=4, griffes="or", bracelet="or")
    museau(v, S, r=(3.2, 2.4, 2.2), nez="or", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="soufre", joue=False)
    for s in G:  # trait d'or des yeux
        v.motif("tete", 6 if s > 0 else -8, S.oeil - 3, ["oo", ".."], {"o": "or"})
        v.motif("tete", 2 if s > 0 else -6, S.oeil + 1, ["oooo"], {"o": "or"})
    oreilles(v, S, "pointe", "encre", "or", h=9)
    aureole(v, "tete", (9, S.T.y - 0.6, S.T.z + 9), 1.8, 0.7, "or")
    # némès rayé
    v.forme("tete", (-10, S.T.y - 3, S.T.z - 12), (10, S.T.y + 8, S.T.z + 9),
            lambda x, y, z: (z > S.T.z and (x / 9) ** 2 + ((y - S.T.y - 1) / 7.6) ** 2 + ((z - S.T.z) / 8) ** 2 <= 1 and y > S.T.y - 2)
            or (z <= S.T.z and 5 < abs(x) < 9.4 + (S.T.z - z) * 0.08 and abs(y - S.T.y - 2) < 2.4), "or", dessous=True)
    v.peindre(lambda x, y, z: int(z + 60) % 3 == 0, "ocean", parties={"tete"}, de="or")
    v.box("tete", (-7.4, S.T.y - 4, S.T.z + 6), (7.4, S.T.y - 1, S.T.z + 7.6), "or")
    chaine(v, "tete", [(0, S.T.y - 5, S.T.z + 7, 1.6), (0, S.T.y - 6, S.T.z + 11, 1.3), (0, S.T.y - 8, S.T.z + 12, 1)], "emeraude")
    # large collier
    for k, c in enumerate(("or", "turq", "rouge", "or")):
        anneau(v, "corps", (0, -4, S.zc + 6 - k * 1.5), (6 + k * 0.8, 5 + k * 0.8), 1, c)
    q = [(0, S.yq - 1, S.zq, 1.8), (0, S.yq + 6, S.zq + 2, 1.7), (0, S.yq + 9, S.zq + 10, 1.6), (0, S.yq + 6, S.zq + 18, 1.5), (0, S.yq + 9, S.zq + 22, 1.2)]
    chaine(v, "queue", q, "encre")
    for z in (8, 17):
        v.peindre(lambda x, y, d: abs(d - S.zq - z) < 1.2, "or", parties={"queue"})


@espece
def sphinx(v):
    S = quad(v, "sable", None, corps=(10, 14, 8.6), haut=6, rx=3.6, tete=(9.4, 8, 8.2), cou=8, avance=2, rcou=6.4, griffes="or", bracelet="or")
    for s, n in ((1, "patte1"), (-1, "patte2")):  # allongé, pattes avant tendues
        v.ell(n, (s * 7, -13, 3), (3.8, 11, 3), "sable", p=3)
        for d in (-2, 0, 2):
            v.box(n, (s * 7 + d - 0.6, -25, 0), (s * 7 + d + 0.6, -23, 2), "or")
        v.peindre(lambda x, y, z: -19 < y < -16, "or", parties={n})
    museau(v, S, r=(3.6, 2.4, 2.4), coul="sable+", nez="caramel", nl=2)
    visage(v, S, x=2, l=5, h=5, iris="turq")
    T = S.T
    v.forme("tete", (-15, T.y - 3, T.z - 14), (15, T.y + 10, T.z + 11),
            lambda x, y, z: (z > T.z and (x / 11.4) ** 2 + ((y - T.y - 1) / 9) ** 2 + ((z - T.z) / 10) ** 2 <= 1 and y > T.y - 2)
            or (z <= T.z and 6 < abs(x) < 11.4 + (T.z - z) * 0.16 and abs(y - T.y - 2) < 3), "or", dessous=True)
    v.peindre(lambda x, y, z: int(z + 60) % 4 < 2 and (abs(x) > 6 or z > T.z + 7), "ocean", parties={"tete"}, de="or")
    v.box("tete", (-9, T.y - 5.4, T.z + 6.6), (9, T.y - 1, T.z + 9), "or")
    chaine(v, "tete", [(0, T.y - 6, T.z + 8, 2), (0, T.y - 7, T.z + 14, 1.7), (0, T.y - 10, T.z + 15, 1.2)], "emeraude")
    v.seg("tete", (0, T.y - 6, T.z - 7), (0, T.y - 7, T.z - 14), 1.7, 2.2, "ocean")  # barbe postiche
    v.peindre(lambda x, y, z: z < T.z - 7 and abs(x) < 3 and y < T.y - 3 and int(z + 60) % 3 == 0, "or", parties={"tete"}, de="ocean")
    for k, c in enumerate(("or", "turq", "rouge", "or")):
        anneau(v, "corps", (0, -5, S.zc + 7 - k * 1.7), (8 + k, 6 + k * 0.7), 1.1, c, dessous=False)
    ailes(v, S, ["ocean", "turq", "or", "rouge"], env=26, h=27, y=4, os="or", z=S.zc + 1)
    queue(v, S, "fine", "sable", "ocean", lg=1.3)
    v.box("corps", (-13, -8, 0), (13, 20, 2), "caramel", dessous=True)  # socle gravé
    v.peindre(lambda x, y, z: z < 2 and int(x + y + 80) % 4 == 0, "or", parties={"corps"}, de="caramel")


# ================================================================== 62 Jardin des esprits
@espece
def lanterne(v):
    v.ell("tete", (0, 0, 17), (10, 10, 10), "corail", p=2.5)
    v.peindre(lambda x, y, z: int(z) % 4 == 0, "rouge", parties={"tete"})
    v.peindre(lambda x, y, z: y < 0 and math.hypot(x, z - 16.5) < 8, "soufre", parties={"tete"})
    v.peindre(lambda x, y, z: y < 0 and math.hypot(x, z - 16.5) < 8 and int(z) % 4 == 0, "ambre", parties={"tete"})
    for z in (6, 27):
        v.ell("tete", (0, 0, z), (6.6, 6.6, 1.6), "encre", p=4)
        v.ell("tete", (0, 0, z + (1.4 if z > 10 else -1.4)), (5, 5, 1), "or", p=4)
    chaine(v, "tete", [(0, 0, 28, 0.9), (0, 0, 34, 0.8)], "or")
    aureole(v, "tete", (0, 0, 35), 2.4, 0.8, "or")
    oeil(v, 2, 21, l=4, h=5)
    joues(v, 5, 15)
    v.motif("tete", -2, 14, ["nnnn", ".jj."], {"n": "noir", "j": "rouge"})
    v.ell("corps", (0, 0, 3.4), (3, 3, 2), "or")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # manches de papier
        v.voile(n, [(s * 9, 20), (s * 17, 23), (s * 19, 16), (s * 15, 12), (s * 9, 15)], -1, 2, "creme")
        v.peindre(lambda x, y, z: abs(x) > 16, "corail", parties={n})
    for x in (-2, 0, 2):
        chaine(v, "queue", [(x * 0.6, 0, 3, 0.9), (x, 1, 0.6, 0.8)], "rouge")
    for x, y, z, c in ((14, -6, 27, "aurore"), (-15, -4, 7, "aurore"), (13, 4, 5, "cyan")):  # feux follets
        flamme(v, "corps", (x, y, z), 1.7, couls=(c, "cristal", "blanc"))


@espece
def tanuki(v):
    S = quad(v, "brunc", "creme", corps=(8, 8, 8), haut=5, rx=2.5, pied="brun", pattec="brun", tete=(9, 7.4, 7))
    v.ell("corps", (0, -2.6, S.zc - 0.5), (6.6, 5, 6.6), "creme", p=2.3)
    aureole(v, "corps", (0, -7.6, S.zc - 1), 3, 0.7, "caramel")
    v.peindre(lambda x, y, z: y < S.T.y and z < S.T.z - 1, "creme", parties={"tete"})
    for s in G:
        v.tache((s * 4.4, S.T.y - 6.4, S.T.z + 0.6), (4.2, 4, 3.2), "brunf", parties={"tete"})
    museau(v, S, r=(3.4, 3, 2.4), coul="creme", nez="noir")
    visage(v, S, x=2, l=4, h=5, bord=None)
    oreilles(v, S, "ronde", "brun", "peche", h=3)
    # feuille magique sur la tête, chapeau de paille dans le dos, gourde
    feuille(v, "tete", (-2, S.T.y - 3, S.T.z + 7.6), (6, S.T.y - 4, S.T.z + 10), "lime", r=2.8)
    v.seg("tete", (6, S.T.y - 4, S.T.z + 10), (8, S.T.y - 4, S.T.z + 11.6), 0.7, 0.6, "vertf")
    v.forme("corps", (-11, 6, S.zc - 6), (11, 15, S.zc + 14), lambda x, y, z: math.hypot(x, z - S.zc - 4) < 10.6 - (y - 9.4) * 2.6 and 9 < y < 13.4, "beurre")
    v.peindre(lambda x, y, z: y > 9 and int(math.hypot(x, z - S.zc - 4)) % 3 == 0, "caramel", parties={"corps"}, de="beurre")
    boule(v, "patte2", (-10.4, -7, 3.6), 3.2, "caramel")
    boule(v, "patte2", (-10.4, -7, 8), 2.1, "caramel")
    anneau(v, "patte2", (-10.4, -7, 6), (2, 2), 0.8, "rouge")
    v.box("patte2", (-11.2, -8, 9.8), (-9.6, -6, 11.6), "creme")
    q = [(0, S.yq - 1, S.zq - 3, 2.6), (6, S.yq + 5, S.zq - 1, 4), (12, S.yq + 5, S.zq + 6, 4.6), (14, S.yq + 4, S.zq + 13, 2)]
    chaine(v, "queue", q, "brunc")
    v.peindre(lambda x, y, z: int(z * 0.7 + x * 0.6 + 40) % 5 < 2, "brun", parties={"queue"})


@espece
def kitsune(v):
    S = quad(v, "neige", None, corps=(7.6, 11, 7.2), haut=12, rx=2.1, pied="corail", tete=(9, 7.6, 7.4), cou=3, avance=2, rcou=5)
    v.peindre(lambda x, y, z: y < S.T.y - 1 and z < S.T.z - 1, "blanc", parties={"tete"}, de="neige")
    museau(v, S, r=(3.4, 4.6, 2.6), coul="blanc", nez="rougef", nl=2)
    visage(v, S, x=2, l=4, h=5, iris="ambre")
    oreilles(v, S, "pointe", "neige", "rouge", h=11)
    v.motif("tete", -2, int(S.T.z + 6), [".rr.", "rrrr", ".rr.", ".rr."], {"r": "rouge"})
    for s in G:
        v.motif("tete", 7 if s > 0 else -9, int(S.T.z - 1), ["rr", ".."], {"r": "rouge"})
    # neuf queues en éventail, à bout de flamme
    for k in range(9):
        a = math.radians((k - 4) * 21)
        c = ("rouge", "corail", "ambre")[abs(k - 4) % 3]
        dx, dz = math.sin(a), math.cos(a)
        y = S.yq + 3 + abs(k - 4) * 0.5
        pts = [(dx * 1.5, S.yq - 2, S.zq, 1.8), (dx * 12, y + 3, S.zq + 3 + dz * 12, 3.2), (dx * 23, y + 5, S.zq + 4 + dz * 23, 3.6), (dx * 31, y + 4, S.zq + 4 + dz * 31, 0.8)]
        chaine(v, "queue", pts, "neige", dessous=True)
        v.peindre(lambda x, b, z: math.hypot(x, z - S.zq - 4) > 23 + math.sin(x + z), c, parties={"queue"}, de="neige")
    # collier à grelot, corde sacrée
    anneau(v, "tete", (0, S.T.y + 4, S.T.z - 8), (6, 5.4), 1.4, "rouge")
    boule(v, "tete", (0, S.T.y - 2, S.T.z - 9), 2.4, "or")
    v.peindre(lambda x, y, z: abs(y - 4) < 1.1, "rouge", parties={"corps"})
    for s in G:
        v.voile("corps", [(s * 8, S.zc + 2), (s * 10.6, S.zc), (s * 8.6, S.zc - 2), (s * 11, S.zc - 5), (s * 8, S.zc - 5)], 3, 1.6, "creme")
        for x, y, z in ((s * 15, -9, 26), (s * 17, -4, 9)):
            flamme(v, "corps", (x, y, z), 2, couls=("cielf", "cyan", "blanc"))


# ================================================================== 63 Bonbons
@espece
def ourson_gelee(v):
    v.ell("corps", (0, 2, 11), (7.6, 6.6, 7.6), "rose", p=2.3)
    v.tache((0, -5, 10), (5, 4, 5), "rosec", parties={"corps"})
    v.ell("tete", (0, 0, 24), (8.4, 7, 7.4), "rose", p=2.4)
    S = NS(T=NS(x=0, y=0, z=24), r=(8.4, 7, 7.4), corps=(7.6, 6.6, 7.6), zc=11, c="rose", yq=8, zq=8, rq=2)
    museau(v, S, r=(3.4, 2.6, 2.4), coul="rosec", nez="rosef", nl=2)
    visage(v, S, x=2, l=4, h=5)
    oreilles(v, S, "ronde", "rose", "rosec", h=3.4)
    for n, (s, y, z) in enumerate(((1, -4, 13), (-1, -4, 13), (1, -2, 3.4), (-1, -2, 3.4)), 1):
        v.ell(f"patte{n}", (s * (8 if n < 3 else 5), y, z), (2.8, 3.4, 2.8) if n < 3 else (3.4, 4.4, 3.4), "rose", p=2.3)
        v.tache((s * (8 if n < 3 else 5), y - 4, z), (1.6, 2, 1.6), "rosec", parties={f"patte{n}"})
    # reflets de gelée et cristaux de sucre
    for p, c, r in (("tete", (-5, -4.6, 28), (1.8, 2.6, 1.2)), ("corps", (-5, -3, 15), (1.2, 2.4, 2)), ("tete", (6, -3, 28.4), (1, 1.6, 1))):
        v.tache(c, r, "blanc", parties={p}, de="rose")
    semis(v, ("rose",), ("blanc", "neonrose", "rosec"), seuil=9)
    boule(v, "queue", (0, 9, 8), 2.4, "rose")
    # nœud réglisse
    for s in G:
        v.voile("tete", [(0, 17.4), (s * 5, 19.4), (s * 5, 14.4)], -7, 2, "aqua")
    v.box("tete", (-1.2, -8, 15.6), (1.2, -5, 18.4), "blanc")


@espece
def lapin_chocolat(v):
    S = quad(v, "chocolat", "caramel", corps=(7.6, 8.4, 7.6), haut=5.5, rx=2.4, pied="brun", tete=(8.6, 7.2, 7.2))
    museau(v, S, r=(3.6, 2.6, 2.4), coul="caramel", nez="rose", nl=2, bouche="brunf")
    visage(v, S, x=2, l=4, h=5)
    oreilles(v, S, "longue", "chocolat", "caramel", h=17)
    # oreille croquée, glaçage qui coule, vermicelles, ruban
    for c in list(v.c):
        x, y, z = c
        if v.c[c][0] == "tete" and x > 1 and z > S.T.z + 17 + (x % 3) + math.hypot(x - 8, 0) * 0.3:
            del v.c[c]
    v.peindre(lambda x, y, z: x > 1 and z > S.T.z + 15.5, "creme", parties={"tete"}, de="chocolat")
    v.peindre(lambda x, y, z: z > S.zc + 2 + 2 * math.sin(y * 0.9 + x * 0.6), "rosec", parties={"corps"}, de="chocolat")
    v.peindre(lambda x, y, z: x < 0 and z > S.T.z + 17 + math.sin(x * 2), "rosec", parties={"tete"}, de="chocolat")
    semis(v, ("rosec",), ("rouge", "cyan", "jaune", "blanc", "vert"), seuil=14, parties=("corps",))
    anneau(v, "tete", (0, S.T.y + 3, S.T.z - 7), (6, 5.4), 1.3, "ambre")
    for s in G:
        v.voile("tete", [(0, S.T.z - 7), (s * 6.4, S.T.z - 4.4), (s * 6.4, S.T.z - 10)], S.T.y - 4.4, 2, "ambre")
    queue(v, S, "pompon", "blanc")


@espece
def elephant_barbapapa(v):
    S = quad(v, "rosec", None, corps=(11, 13, 10), haut=9, rx=3.8, pied="blanc", tete=(10, 8.4, 9), avance=3)
    # nuages de barbe à papa sur le dos et la tête
    for k in range(17):
        a, b = k * 2.4, math.acos(1 - (k + 0.5) / 17)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        boule(v, "corps", (d[0] * 9.4, 3 + d[1] * 11, S.zc + 1 + d[2] * 9), 4.8, ("rose", "aqua", "lavande")[k % 3], p=2.2)
    for x, y, c in ((0, 1, "rose"), (-5, 2, "aqua"), (5, 2, "lavande"), (0, 5, "lavande")):
        boule(v, "tete", (x, S.T.y + y, S.T.z + 8.4 + (x == 0) * 1.6), 4, c, p=2.2)
    trompe(v, S, "rosec", lg=17, r=3.6, anneau_c="rose", leve=True)
    visage(v, S, x=3, l=5, h=6)
    oreilles(v, S, "elephant", "rosec", "aqua", h=9)
    # sucettes en guise de défenses, sucre d'orge à la trompe
    for s in G:
        v.seg("tete", (s * 5, S.T.y - 6, S.T.z - 5), (s * 6, S.T.y - 12, S.T.z - 4), 0.9, 0.9, "blanc")
        v.ell("tete", (s * 6, S.T.y - 13, S.T.z - 3), (3, 1.2, 3), "rouge" if s > 0 else "vert")
        v.peindre(lambda x, y, z: s * x > 2 and y < S.T.y - 11 and int(math.atan2(z - S.T.z + 3, x - s * 6) * 2 + math.hypot(x - s * 6, z - S.T.z + 3) + 40) % 3 == 0, "blanc", parties={"tete"}, de="rouge" if s > 0 else "vert")
    b = S.bout
    v.seg("tete", (b[0], b[1], b[2] - 1), (b[0], b[1] - 1, b[2] + 9), 1, 1, "blanc")
    boule(v, "tete", (b[0], b[1] - 1, b[2] + 12), 4.4, "rose", p=2.2)
    boule(v, "tete", (b[0] + 2, b[1] - 1, b[2] + 15), 2.8, "aqua", p=2.2)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3 < z < 9 and int(z + x * 0.7 + 40) % 4 < 2, "rouge" if n % 2 else "aqua", parties={f"patte{n}"}, de="rosec")
    for x, y, c in ((-6, -6, "jaune"), (7, 0, "rouge"), (-8, 8, "vert"), (4, 12, "jaune")):  # dragées
        v.ell("corps", (x, y, S.dos(y) + 2.6 - abs(x) * 0.3), (1.8, 1.8, 1.3), c)
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.5), (0, S.yq + 5, S.zq + 2, 1.3)], "rosec")
    boule(v, "queue", (0, S.yq + 7, S.zq + 4), 3.6, "aqua", p=2.2)


# ================================================================== 64 Coffre à jouets
@espece
def canard_bain(v):
    v.ell("corps", (0, 3, 8), (10, 12, 8), "jaune", p=2.3)
    v.tache((0, 3, 0), (12, 14, 2), "ambre", parties={"corps"})
    v.ell("tete", (0, -4, 21), (8.6, 8, 8), "jaune", p=2.2)
    S = NS(T=NS(x=0, y=-4, z=21), r=(8.6, 8, 8), corps=(10, 12, 8), zc=8, c="jaune", yq=14, zq=10, rq=2)
    v.ell("tete", (0, -12.4, 18), (4.6, 3.6, 1.6), "corail", p=2.6)
    v.ell("tete", (0, -11.6, 16), (3.4, 2.6, 1.2), "rouge", p=2.6)
    visage(v, S, x=2, l=4, h=5)
    v.tache((-5, -8, 26.4), (1.8, 2.4, 1.2), "blanc", parties={"tete"})
    v.tache((-7, -4, 12), (1.6, 2.4, 1.6), "blanc", parties={"corps"})
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.ell(n, (s * 10, 4, 9), (1.8, 6, 4), "ambre", p=2.3)
    v.seg("queue", (0, 13, 10), (0, 18, 16), 3, 0.8, "jaune")
    # chapeau de marin et bulles
    v.ell("tete", (0, -3, 29), (6, 6, 1.6), "blanc", p=3)
    v.ell("tete", (0, -3, 31), (4.4, 4.4, 2.4), "blanc", p=2.6)
    v.peindre(lambda x, y, z: 29.6 < z < 31, "ocean", parties={"tete"}, de="blanc")
    for x, y, z, r in ((13, -6, 4, 3), (-13, -3, 3, 2.6), (12, 8, 3, 2.4), (-11, 11, 4, 3), (7, -11, 2.4, 2.4), (-6, -11, 2, 2), (15, 0, 11, 1.8)):
        boule(v, "corps", (x, y, z), r, "cielc", dessous=True)
        v.tache((x - r * 0.4, y - r * 0.7, z + r * 0.5), (r * 0.35,) * 3, "blanc", parties={"corps"}, de="cielc")


@espece
def cheval_bois(v):
    S = quad(v, "caramel", None, corps=(6.6, 11, 6.6), haut=14, rx=1.9, tete=(6, 7, 6), cou=7, avance=5, rcou=4.4, p=3)
    v.peindre(lambda x, y, z: int(z * 1.3 + math.sin(y * 0.5) * 1.5 + 60) % 5 == 0, "brunc", parties={"corps", "tete"}, de="caramel")
    museau(v, S, r=(3.8, 5, 3.2), coul="caramel+", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.6, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1), "brun")
    visage(v, S, x=1, l=4, h=5)
    oreilles(v, S, "droite", "caramel", "rosec", h=4)
    for k in range(8):  # crinière de laine
        t = k / 7
        boule(v, "tete", (0, S.T.y + 1 + t * 8, S.T.z + 6 - t * 12), 2.8, "creme" if k % 2 else "neige", p=2.2)
    boule(v, "tete", (0, S.T.y - 4, S.T.z + 6), 2.2, "creme")
    # bride, selle
    v.peindre(lambda x, y, z: abs(y - S.T.y + 4) < 0.9, "rouge", parties={"tete"}, de="caramel")
    v.box("corps", (-7, -1, S.zc - 2), (7, 7, S.zc + 7), "rouge", dessous=False)
    v.ell("corps", (0, 3, S.zc + 7), (4, 5, 1.6), "brun", p=2.6)
    v.peindre(lambda x, y, z: abs(x) > 6 and (y < 0 or y > 6 or z < S.zc - 1), "or", parties={"corps"}, de="rouge")
    for s in G:
        etoile(v, "corps", (s * 7.4, 3, S.zc + 1.6), 2, "or", ep=0.8)
        # patins à bascule
        for k in range(24):
            y = 3 - 21 + k * 42 / 23
            v.ell("corps", (s * 4.4, y, 1.4 + ((y - 3) / 21) ** 2 * 7), (1.6, 1.8, 1.4), "corail" if k % 6 < 3 else "creme")
    for y in (-6, 12):
        v.box("corps", (-4.4, y - 1, 1.6), (4.4, y + 1, 3.4), "brunc")
    for x in (-2, 0, 2):
        chaine(v, "queue", [(x * 0.4, S.yq - 1, S.zq, 1.4), (x, S.yq + 5, S.zq + 1, 1.8), (x * 1.4, S.yq + 7, S.zq - 9, 1.2)], "creme" if x else "neige")


@espece
def nounours(v):
    v.ell("corps", (0, 3, 15), (12, 10, 12), "caramel", p=2.3)
    v.ell("corps", (0, -3, 14), (8.4, 6, 8.6), "creme", p=2.3)
    v.ell("tete", (0, 0, 35), (12.6, 10.4, 10.6), "caramel", p=2.4)
    S = NS(T=NS(x=0, y=0, z=35), r=(12.6, 10.4, 10.6), corps=(12, 10, 12), zc=15, c="caramel", yq=12, zq=9, rq=3)
    museau(v, S, r=(5.6, 4, 4), coul="creme", nez="brunf", nl=4)
    v.box("tete", (-0.6, S.m.y, S.m.z - 3), (0.6, S.m.y + 1.6, S.m.z + 1), "brunf")
    oreilles(v, S, "ronde", "caramel", "creme", h=5)
    # un œil de verre, un bouton cousu
    oeil(v, 3, 40, l=5, h=6)
    v.ell("tete", (-5.5, -9.4, 37.4), (3.6, 1.8, 3.6), "bleu")
    for dx in (-1, 1):
        for dz in (-1, 1):
            v.box("tete", (-5.5 + dx - 0.6, -12, 37.4 + dz - 0.6), (-5.5 + dx + 0.6, -10.4, 37.4 + dz + 0.6), "blanc")
    joues(v, 8, 32)
    for n, (s, y, z, r) in enumerate(((1, -3, 19, (4.6, 5, 7)), (-1, -3, 19, (4.6, 5, 7)), (1, -9, 5, (5.4, 7, 5.2)), (-1, -9, 5, (5.4, 7, 5.2))), 1):
        x = s * (13 if n < 3 else 8.4)
        v.ell(f"patte{n}", (x, y, z), r, "caramel", p=2.3)
        if n > 2:
            v.tache((x, y - 7, z), (3.6, 2.4, 3.6), "creme", parties={f"patte{n}"})
            for d in (-2.4, 0, 2.4):
                v.tache((x + d, y - 6.4, z + 3.6), (0.9, 2, 0.9), "chocolat", parties={f"patte{n}"})
        else:
            v.tache((x, y - 3.6, z - 5.6), (3, 3, 2.6), "creme", parties={f"patte{n}"})
    # coutures et pièces rapportées
    v.peindre(lambda x, y, z: abs(x) < 0.7 and int(z) % 3 < 2 and z > S.T.z + 3, "chocolat", parties={"tete"}, de="caramel")
    v.peindre(lambda x, y, z: x > 5 and y < 4 and 17 < z < 24, "rouge", parties={"corps"}, de="caramel")
    v.peindre(lambda x, y, z: int(x + z + 40) % 3 == 0, "blanc", parties={"corps"}, de="rouge")
    v.peindre(lambda x, y, z: x < -7 and z > 38, "vert", parties={"tete"}, de="caramel")
    v.peindre(lambda x, y, z: int(x + 60) % 3 == 0 or int(z) % 3 == 0, "vertc", parties={"tete"}, de="vert")
    # grand nœud papillon
    for s in G:
        v.voile("tete", [(0, 25), (s * 9, 29), (s * 9, 20)], -11.4, 3, "rouge")
        v.tache((s * 6, -12, 25), (1.4, 2, 1.4), "blanc", parties={"tete"}, de="rouge")
    v.box("tete", (-2, -12.6, 23), (2, -8, 27), "rougef")
    boule(v, "queue", (0, 13.6, 8), 4, "caramel")


# ================================================================== 65 Monde arcade
def cubique(v, pas=3):
    """Gros pixels : chaque paquet de voxels prend la couleur de son coin."""
    neuf = {}
    for (i, j, k), (p, c) in list(v.c.items()):
        neuf.setdefault((i // pas, j // pas, k // pas, p), []).append(c)
    v.c.clear()
    for (a, b, d, p), couls in neuf.items():
        if len(couls) * 2 >= pas ** 3:
            c = max(sorted(set(couls)), key=couls.count)
            for x in range(pas):
                for y in range(pas):
                    for z in range(pas):
                        v.c[a * pas + x, b * pas + y, d * pas + z] = [p, c]


def oeil_pixel(v, x, k, blanc="blanc", iris="bleu", p="tete", s=2):
    """Œil d'arcade : carré blanc, pupille carrée."""
    for i0 in (x, -x - 3 * s):
        v.motif(p, i0, k, ["b" * 3 * s] * (4 * s), {"b": blanc})
        d = 0 if i0 > 0 else s
        v.motif(p, i0 + d, k - s, ["n" * 2 * s] * (2 * s), {"n": iris}, relief=1)


@espece
def fantome_pixel(v):
    fantome(v, "violet", "violetf", r=11, h=30, z=0, bras=True, pointes=4)
    cubique(v, 3)
    v.peindre(lambda x, y, z: z > 21, "violet+", parties={"tete"}, de="violet")
    oeil_pixel(v, 2, 23, iris="bleuf")
    v.motif("tete", -3, 11, ["nnnnnn", "nnnnnn"], {"n": "nuitf"})
    for x in (-9, 6):
        v.motif("tete", x, 14, ["jjj", "jjj"], {"j": "neonrose"})
    for x, y, z, c in ((16, -6, 27, "jaune"), (16, -6, 9, "jaune"), (-19, -6, 24, "neonrose"), (-18, 3, 6, "cyan")):  # pastilles
        v.box("corps", (x, y, z), (x + 3, y + 3, z + 3), c)
    v.box("queue", (-3, 14, 3), (3, 18, 9), "violetf")


@espece
def serpent_pixel(v):
    def bloc(p, x, y, z, c, t=6):
        v.box(p, (x - t / 2, y - t / 2, z), (x + t / 2, y + t / 2, z + t), c)
    chemin = [(12, 18), (6, 18), (0, 18), (-6, 18), (-12, 18), (-12, 12), (-12, 6), (-6, 6), (0, 6), (6, 6), (12, 6), (12, 0), (12, -6), (6, -6), (0, -6)]
    for k, (x, y) in enumerate(chemin):
        bloc("queue" if k < 4 else "corps", x, y, 0, "vert" if k % 2 else "lime")
        v.box("queue" if k < 4 else "corps", (x - 1, y - 1, 6), (x + 1, y + 1, 7), "vertf")
    for k, z in enumerate((6, 12, 18)):
        bloc("corps", 0, -6, z, "vert" if k % 2 == 0 else "lime")
    v.box("tete", (-8, -15, 23), (8, 0, 35), "lime")
    v.box("tete", (-8, -15, 23), (8, 0, 25), "vert")
    oeil_pixel(v, 1, 34, iris="encre", s=2)
    v.motif("tete", -4, 25, ["nnnnnnnn"], {"n": "vertf"})
    for x, y in ((0, -17), (-1, -20), (1, -20)):
        v.box("tete", (x - 1, y - 2, 24), (x + 1, y + 2, 25), "rouge")
    v.box("tete", (-6, -9, 35), (-2, -5, 38), "ambre")  # manette-couronne
    v.box("tete", (2, -9, 35), (6, -5, 38), "ambre")
    v.box("tete", (-2, -9, 35), (2, -5, 41), "jaune")
    # la pomme du score
    v.box("corps", (-13, -13, 0), (-6, -6, 6), "rouge")
    v.box("corps", (-13, -13, 4), (-11, -11, 6), "corail")
    v.box("corps", (-10, -10, 6), (-9, -9, 8), "brun")
    v.box("corps", (-9, -10, 7), (-6, -9, 9), "vert")


@espece
def dino_arcade(v):
    S = bipede(v, "aurore", "jaune", corps=(10, 12, 11), haut=15, cuisse=6, tete=(11, 11, 9), cou=8, griffes="blanc", qlg=1.35, avance=8, gueule=False)
    v.ell("tete", (0, S.T.y - 10, S.T.z - 2), (9, 7, 6.6), "aurore", p=3)
    repeindre(v, {"aurore": "turq"})
    cubique(v, 3)
    y0 = S.T.y - 16
    oeil_pixel(v, 3, round(S.T.z + 9), iris="nuitf", s=2)
    v.motif("tete", -7, round(S.T.z - 4), ["nnnnnnnnnnnnnn", "nnnnnnnnnnnnnn", "b.bb.bb.bb.bb."], {"n": "nuitf", "b": "blanc"}, relief=1)
    for s in G:
        v.box("tete", (s * 4 - 1, y0 - 2, S.T.z + 2), (s * 4 + 1, y0 + 2, S.T.z + 4), "nuitf")
    for k in range(6):  # crête en escalier néon
        y = 0 + k * 4
        z = int(S.dos(min(12, y)))
        h = 9 - k
        v.box("corps", (-1.5, y, z - 2), (1.5, y + 4, z + h), "neonrose" if k % 2 else "magenta")
    for k in range(3):
        v.box("tete", (-1.5, S.T.y + 1 + k * 3, S.T.z + 5 - k * 3), (1.5, S.T.y + 4 + k * 3, S.T.z + 14 - k * 4), "neonrose" if k % 2 == 0 else "magenta")
    # écran et boutons d'arcade sur le ventre
    zc = int(S.zc)
    v.motif("corps", -6, zc + 4, ["e" * 12] * 9, {"e": "nuitf"}, relief=2)
    v.motif("corps", -4, zc + 2, ["..c..c..", "...cc...", "..cccc..", ".cc.cc.c", "cccccccc", "c.c..c.c"], {"c": "toxique"}, relief=3)
    for x, c in ((-6, "rouge"), (-1, "jaune"), (4, "cyan")):
        v.motif("corps", x, zc - 6, ["cc", "cc"], {"c": c}, relief=2)
    for x, z in ((17, 40), (-20, 46), (19, 14)):  # pièces
        v.box("corps", (x, -8, z), (x + 4, -6, z + 6), "jaune")
        v.box("corps", (x + 1, -9, z + 1), (x + 3, -8, z + 5), "ambre")


# ================================================================== 66 Pays des rêves
def bulle_z(v, c, t, coul="blanc", p="corps"):
    """Lettre Z en relief."""
    x, y, z = c
    v.box(p, (x, y, z + t - 1.5), (x + t, y + 1.6, z + t), coul)
    v.box(p, (x, y, z), (x + t, y + 1.6, z + 1.5), coul)
    v.seg(p, (x + 1, y + 0.8, z + 1), (x + t - 1, y + 0.8, z + t - 1), 0.9, 0.9, coul)


def dort(v, S, x=2, l=4, dk=0, c="nuitf"):
    """Paupières baissées et cils."""
    k = round(S.T.z + S.r[2] * 0.05) + dk
    for i0 in (x, -x - l):
        v.motif("tete", i0, k, ["n" + "." * (l - 2) + "n", "." + "n" * (l - 2) + "."], {"n": c})
    joues(v, x + l - 1, k - 3)


@espece
def mouton_reve(v):
    S = quad(v, "lavande", None, corps=(6.6, 8.6, 6.4), haut=6, rx=1.7, pied="nuit", pattec="lilas", tete=(7, 6, 6.2), avance=2, tetec="lilas")
    for k in range(24):
        a, b = k * 2.4, math.acos(1 - 2 * (k + 0.5) / 24)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        boule(v, "corps", (d[0] * 6.6, 3.5 + d[1] * 8.4, S.zc + 1 + d[2] * 5.8), 4, "lavande" if k % 3 else "blanc")
    dort(v, S)
    v.motif("tete", -1, int(S.T.z - 3), ["nn"], {"n": "violet"})
    oreilles(v, S, "tombe", "lilas", h=6)
    # bonnet de nuit
    chaine(v, "tete", [(0, S.T.y + 1, S.T.z + 5, 6), (2, S.T.y + 2, S.T.z + 10, 4), (7, S.T.y + 2, S.T.z + 13, 2.4), (11, S.T.y + 1, S.T.z + 9, 1.2)], "indigo")
    v.peindre(lambda x, y, z: z > S.T.z + 4, "indigo", parties={"tete"}, de="lilas")
    anneau(v, "tete", (0, S.T.y + 1, S.T.z + 4.6), (6.6, 6), 1.4, "blanc")
    boule(v, "tete", (11.4, S.T.y + 1, S.T.z + 7), 2.2, "blanc")
    semis(v, ("indigo",), ("soufre", "blanc"), seuil=9)
    boule(v, "queue", (0, S.yq + 2, S.zq + 1), 2.8, "blanc")
    v.motif("corps", -2, int(S.zc), ["b"], {"b": "blanc"})
    for x, z, t in ((9, S.T.z + 13, 4), (13, S.T.z + 19, 5)):
        bulle_z(v, (x, S.T.y, z), t, "soufre")
    nuage(v, "corps", (0, 3, 2.4), 8, "blanc", "lilas")


@espece
def paresseux_lune(v):
    # croissant de lune
    for k in range(27):
        a = math.radians(150 + k * 9.2)
        r = 5.2 * math.sin(math.pi * (k + 0.9) / 27.8)
        v.ell("corps", (math.cos(a) * 21, 5, 25 + math.sin(a) * 21), (max(1, r), max(1, r * 0.85), max(1, r)), "beurre", p=2.2)
    taches(v, "ambre", n=7, r=1.5, parties=("corps",), de="beurre")
    v.ell("corps", (0, 2, 17), (9, 7, 7.4), "brunc", p=2.3)
    v.tache((0, -5, 16), (6, 4, 5), "caramel", parties={"corps"}, de="brunc")
    v.ell("tete", (0, -3, 29), (9.4, 7.6, 7.6), "brunc", p=2.4)
    S = NS(T=NS(x=0, y=-3, z=29), r=(9.4, 7.6, 7.6), corps=(9, 7, 7.4), zc=17, c="brunc", yq=9, zq=14, rq=2)
    v.tache((0, -10.4, 28), (7.4, 4, 5.6), "creme", parties={"tete"})
    for s in G:
        v.tache((s * 4.6, -10, 28.4), (3, 4, 1.7), "chocolat", parties={"tete"}, de="creme")
    museau(v, S, r=(3, 2.2, 2), coul="creme", nez="brunf", dz=-0.4)
    dort(v, S, x=2, l=4, c="noir")
    v.motif("tete", -3, 23, ["n....n", ".nnnn."], {"n": "brunf"})
    for n, (s, pts) in enumerate(((1, [(8, 0, 20, 3), (16, -2, 18, 2.6), (19, 0, 26, 2.3)]), (-1, [(8, 0, 20, 3), (16, -2, 18, 2.6), (19, 0, 26, 2.3)]),
                                  (1, [(6, 0, 12, 3), (11, -6, 9, 2.6), (13, -7, 12, 2.2)]), (-1, [(6, 0, 12, 3), (11, -6, 9, 2.6), (13, -7, 12, 2.2)])), 1):
        chaine(v, f"patte{n}", [(s * a, b, c, d) for a, b, c, d in pts], "brunc")
        e = pts[-1]
        for d in (-1.6, 0, 1.6):
            v.seg(f"patte{n}", (s * e[0] + d, e[1] - 1, e[2] + 1), (s * e[0] + d, e[1] - 2.4, e[2] + 4.4), 0.8, 0.6, "creme")
    chaine(v, "tete", [(0, -2, 34, 6.4), (-3, -1, 40, 4), (-9, -1, 43, 2.2), (-13, -2, 39, 1.2)], "indigo")
    anneau(v, "tete", (0, -2.4, 33.6), (8, 6.8), 1.4, "blanc")
    boule(v, "tete", (-13.4, -2, 37), 2.4, "soufre")
    semis(v, ("indigo",), ("soufre", "blanc"), seuil=8)
    boule(v, "queue", (0, 9, 13), 2.2, "brunc")
    for x, y, z, r in ((14, -2, 41, 2.6), (20, 2, 47, 2), (-21, 0, 51, 2.4), (6, 2, 50, 1.8)):
        etoile(v, "corps", (x, y, z), r, "soufre")


@espece
def tapir_reves(v):
    S = quad(v, "nuit", None, corps=(9.6, 13, 9), haut=9, rx=3, pied="indigo", tete=(9, 8.4, 7.8), cou=2, avance=3, rcou=6)
    v.peindre(lambda x, y, z: 0 < y < 12, "lilas", parties={"corps"})
    trompe(v, S, "nuit", lg=9, r=3.6, bout="lilas")
    dort(v, S, x=3, l=4, dk=2, c="blanc")
    oreilles(v, S, "ronde", "nuit", "lilas", h=3.4)
    v.peindre(lambda x, y, z: y < S.T.y - 6 and z > S.T.z + 5, "lilas", parties={"tete"}, de="nuit")
    semis(v, ("nuit",), ("blanc", "soufre", "cyan"), seuil=5)
    # le rêve aspiré : ruban d'étoiles de la trompe vers une bulle
    b = S.bout
    pts = [(b[0], b[1] - 1, b[2]), (-8, b[1] - 3, b[2] + 3), (-16, b[1], b[2] + 9), (-19, b[1] + 4, b[2] + 17)]
    for k, (p, q) in enumerate(zip(pts, pts[1:])):
        v.seg("tete", p, q, 1.4 + k * 0.6, 2 + k * 0.6, ("rose", "cyan", "aurore")[k])
    nuage(v, "tete", (-19, b[1] + 6, b[2] + 25), 7, "blanc", "lilas")
    etoile(v, "tete", (-19, b[1] - 1, b[2] + 25), 3.6, "soufre", ep=1.1)
    # lune et nuages sur le dos, tapis de nuages
    d = S.dos(5)
    for k in range(15):
        a = math.radians(110 + k * 15)
        r = 2.6 * math.sin(math.pi * (k + 0.7) / 15.4)
        boule(v, "corps", (math.cos(a) * 7, 8, d + 9 + math.sin(a) * 7), max(0.8, r), "soufre")
    nuage(v, "corps", (-4, 5, d + 0.4), 4.6, "blanc", "lilas")
    nuage(v, "corps", (4, 11, d - 1), 4.2, "blanc", "lilas")
    nuage(v, "corps", (0, 6, 1.6), 8, "lilas", "lavande")
    for s in G:
        boule(v, "corps", (s * 14, 12, 5), 3, "blanc", dessous=True)
    queue(v, S, "courte", "nuit")
    for x, z, t in ((8, S.T.z + 9, 5), (12, S.T.z + 17, 6)):
        bulle_z(v, (x, S.T.y + 2, z), t, "soufre")


# ================================================================== 67 Monde des miroirs
def chrome(v, parties, de, c0=0):
    """Reflets en bandes : ciel, horizon sombre, sol clair."""
    tons = ("argent", "blanc", "cielc", "acier", "argent", "grisc")
    v.peindre(lambda x, y, z: True, "argent", parties=set(parties), de=de)
    for k, t in enumerate(tons):
        v.peindre(lambda x, y, z: int((z + y * 0.35 + abs(x) * 0.5 + c0 + 60) / 2.2) % len(tons) == k, t, parties=set(parties), de="argent" if t != "argent" else None if k == 0 else "argent")


@espece
def cygne_miroir(v):
    S = oiseau(v, "argent", None, corps=(8, 11, 6.6), haut=2, tete=(5.8, 5.8, 5.4), cou=14, avance=7, pat="acier", palme=True, rcou=2.7)
    bec(v, S, "cyan", l=4.4, w=2, h=1.8)
    v.box("tete", (-1.6, S.T.y - 6.4, S.T.z + 0.4), (1.6, S.T.y - 4, S.T.z + 2.4), "acierf")
    visage(v, S, x=1, l=3, h=4)
    v.peindre(lambda x, y, z: int(z * 0.8 + y * 0.4 + 60) % 6 == 0, "cielc", parties={"corps", "tete"}, de="argent")
    v.peindre(lambda x, y, z: int(z * 0.8 + y * 0.4 + 60) % 6 == 1, "blanc", parties={"corps", "tete"}, de="argent")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # ailes en éclats de miroir
        for k in range(5):
            a = math.radians(28 + k * 19)
            cristal(v, n, (s * 7, 1 + k * 2, S.zc + 1), (s * (7 + math.cos(a) * 15), 4 + k * 3, S.zc + 2 + math.sin(a) * 17), 2.6, ("cielc", "argent", "cyan", "blanc", "argent")[k])
    eventail(v, S, ["argent", "cielc"], n=3, lg=7, ouvre=24, incl=0.7)
    couronne(v, "tete", S.T.y, S.T.z + 4.6, 3, "rose")
    # le reflet dans l'eau
    v.ell("corps", (0, 2, 0.8), (14, 17, 1), "cyan", dessous=True)
    v.peindre(lambda x, y, z: z < 2 and 0.62 < math.hypot(x / 14, (y - 2) / 17) < 0.78, "blanc", parties={"corps"}, de="cyan")


@espece
def panthere_miroir(v):
    S = quad(v, "argent", None, corps=(7.6, 12.5, 6.8), haut=10, rx=2.4, tete=(8.6, 7.4, 7), avance=3, griffes="cyan")
    museau(v, S, r=(4, 3.4, 2.8), coul="blanc", nez="acierf")
    tout = ("corps", "tete", "patte1", "patte2", "patte3", "patte4")
    for k, t in ((0, "blanc"), (2, "cielc"), (3, "acier"), (4, "acierf")):
        v.peindre(lambda x, y, z: int((z + y * 0.4 + abs(x) * 0.5 + 60) / 1.8) % 7 == k, t, parties=set(tout), de="argent")
    visage(v, S, x=2, l=4, h=5, iris="cyan", joue=False, bord="acierf")
    oreilles(v, S, "ronde", "argent", "cyan", h=3)
    # facettes brisées sur l'épaule et le dos
    for x, y, h, c in ((0, -2, 6, "cyan"), (-3, 3, 7, "cielc"), (3, 6, 7, "blanc"), (0, 11, 5, "cyan")):
        cristal(v, "corps", (x, y, S.dos(y) - 1.4), (x * 1.6, y + 3, S.dos(y) + h), 2, c)
    q = [(0, S.yq - 1, S.zq, 2), (0, S.yq + 7, S.zq - 2, 1.9), (0, S.yq + 12, S.zq + 4, 1.8), (0, S.yq + 11, S.zq + 13, 1.7), (0, S.yq + 14, S.zq + 17, 1.4)]
    chaine(v, "queue", q, "argent")
    anneaux(v, "cyan", pas=5, ep=1, de="argent")
    aureole(v, "tete", (0, S.T.y - 6, S.T.z + 5.4), 1.8, 0.8, "rose")


@espece
def cerf_miroir(v):
    S = quad(v, "cielc", None, corps=(8, 12.5, 7.6), haut=16, rx=2, pied="acier", tete=(7.6, 7.2, 6.8), cou=9, avance=5, rcou=4.8)
    museau(v, S, r=(3.8, 4.4, 3), coul="blanc", nez="acierf")
    for k, t in ((0, "blanc"), (3, "argent"), (5, "ciel")):
        v.peindre(lambda x, y, z: int((z + y * 0.5 + abs(x) * 0.4 + 80) / 1.9) % 8 == k, t, parties={"corps", "tete"}, de="cielc")
    visage(v, S, x=2, l=4, h=5, iris="violet")
    oreilles(v, S, "cote", "cielc", "rosec", h=6)
    # bois en éclats de miroir, un éclat flotte entre eux
    for s in G:
        for a, b, r, c in (((3, 4), (9, 16), 2, "cyan"), ((8, 13), (18, 22), 1.9, "blanc"), ((8, 13), (8, 28), 1.8, "cielc"), ((15, 19), (24, 32), 1.6, "cyan"), ((7, 12), (17, 13), 1.5, "rose"), ((14, 19), (13, 33), 1.4, "lavande")):
            cristal(v, "tete", (s * a[0], S.T.y + 1, S.T.z + a[1]), (s * b[0], S.T.y + 2, S.T.z + b[1]), r, c)
    v.ell("tete", (0, S.T.y + 1, S.T.z + 21), (3.4, 2, 5.4), "cyan", p=1.3)
    v.tache((-1, S.T.y - 1, S.T.z + 23), (1, 1.4, 1.8), "blanc", parties={"tete"})
    # miroir ovale encadré d'or sur le flanc, collier de prismes
    for s in G:
        v.peindre(lambda x, y, z: s * x > 4 and ((y - 4) / 6) ** 2 + ((z - S.zc) / 5) ** 2 < 1, "or", parties={"corps"})
        v.peindre(lambda x, y, z: s * x > 4 and ((y - 4) / 4.6) ** 2 + ((z - S.zc) / 3.7) ** 2 < 1, "aqua", parties={"corps"})
        v.peindre(lambda x, y, z: s * x > 4 and abs((y - 4) + (z - S.zc)) < 1, "blanc", parties={"corps"}, de="aqua")
    for k in range(5):
        a = math.radians(-60 + k * 30)
        cristal(v, "corps", (math.sin(a) * 6, -4 - math.cos(a) * 6, S.zc + 5), (math.sin(a) * 9, -4 - math.cos(a) * 9, S.zc - 1), 1.6, ("rose", "cyan", "soufre", "cyan", "rose")[k])
    for x, y, h, c in ((0, 4, 8, "cyan"), (-3, 9, 7, "lavande"), (3, 12, 6, "blanc")):
        cristal(v, "corps", (x, y, S.dos(y) - 2), (x * 1.5, y + 3, S.dos(y) + h), 2, c)
    for k in (-1, 0, 1):
        cristal(v, "queue", (k, S.yq - 2, S.zq), (k * 4, S.yq + 7, S.zq + 6 - abs(k) * 2), 1.9, "cyan" if k else "blanc")
    for x, y, z in ((16, -8, 16), (-17, -4, 28), (15, 12, 34), (-14, 16, 8)):
        v.ell("corps", (x, y, z), (1.6, 1.2, 2.8), "cristal", p=1.2)


# ================================================================== 68 Ville à l'envers
def immeuble(v, p, c, l, h, mur, fen="soufre", toit="grisf", envers=False):
    """Petite tour à fenêtres ; envers = pend du haut."""
    x, y, z = c
    a, b = (z - h, z) if envers else (z, z + h)
    v.box(p, (x - l, y - l, a), (x + l, y + l, b), mur)
    v.peindre(lambda i, j, k: abs(i - x) <= l and abs(j - y) <= l and a + 1 < k < b - 1 and int(k - a) % 3 == 1
              and (int(i - x + 60) % 3 == 1 if abs(j - y) > l - 1 else int(j - y + 60) % 3 == 1), fen, parties={p}, de=mur)
    q = a if envers else b
    v.box(p, (x - l - 0.6, y - l - 0.6, q - 1), (x + l + 0.6, y + l + 0.6, q + 1), toit)


@espece
def pigeon_envers(v):
    S = oiseau(v, "acier", None, corps=(7, 7.6, 7.6), haut=5, tete=(7, 6.4, 6.4), pat="corail", avance=3)
    v.peindre(lambda x, y, z: S.zc + 3 < z, "emeraude", parties={"corps"}, de="acier")
    v.peindre(lambda x, y, z: S.zc + 5 < z, "violet", parties={"corps"}, de="emeraude")
    v.ell("tete", (0, S.T.y, S.T.z), (7, 6.4, 6.4), "acierf", p=2.4)
    bec(v, S, "ambre", l=3.6, w=1.9, h=1.8)
    v.box("tete", (-1.6, S.T.y - 7.4, S.T.z - 0.6), (1.6, S.T.y - 5, S.T.z + 1.2), "blanc")
    visage(v, S, x=2, l=4, h=5, iris="orange", joue=False)
    ailes(v, S, ["acier", "grisc", "encre"], env=18, h=15, y=2, os="acierf")
    eventail(v, S, ["acier", "encre"], n=3, lg=8, ouvre=20, incl=0.1)
    # tête en bas : tout l'oiseau est retourné, pattes en l'air, accroché à un lampadaire
    H = max(c[2] for c in v.c) + 1
    v.c = {(i, j, H - 1 - k): c for (i, j, k), c in v.c.items()}
    v.box("corps", (-13, -2.4, H - 0.4), (13, 2.4, H + 1.6), "grisf")
    for x in (-13, 12):
        v.box("corps", (x - 1, -2.4, H - 4), (x + 2, 2.4, H), "grisf")
        boule(v, "corps", (x + 0.5, 0, H - 6), 2.6, "soufre")


@espece
def gecko_plafond(v):
    S = lezard(v, "orange", "beurre", corps=(6.6, 12, 4.8), haut=4, tete=(8, 7.6, 5.6), pied="corail", queue2="corail", queue_lg=0.95)
    taches(v, "turq", n=12, r=1.7, parties=("corps", "tete"), de="orange", coeur="aqua")
    yeux_cote(v, S, r=3.6, blanc="lime", dx=-1.4, dy=-2.4, dz=3.2)
    v.motif("tete", -4, int(S.T.z - 1), ["n......n", ".nnnnnn."], {"n": "rougef"})
    H = max(c[2] for c in v.c) + 1
    v.c = {(i, j, H - 1 - k + 9): c for (i, j, k), c in v.c.items()}
    z = H + 9
    for x, y, h, l, m in ((-9, 13, 13, 3.6, "corail"), (9, 14, 10, 3.4, "bleuc"), (0, 18, 15, 3.4, "beurre")):  # la ville pend du plafond
        immeuble(v, "corps", (x, y, z), l, h, m, envers=True)
    v.box("corps", (-13, -14, z - 0.4), (13, 22, z + 1.6), "gris")
    v.peindre(lambda x, y, k: k > z - 0.5 and abs(x) < 1 and int(y + 60) % 6 < 3, "blanc", parties={"corps"}, de="gris")


@espece
def girafe_immeuble(v):
    S = quad(v, "beurre", None, corps=(8.6, 11.5, 8.4), haut=17, rx=2.4, pied="grisf", tete=(7, 8, 6.4), cou=30, avance=6, rcou=4.4)
    museau(v, S, r=(4.2, 4.6, 3.2), coul="creme", nez=None)
    for s in G:
        v.box("tete", (s * 2 - 0.5, S.m.y - 0.6, S.m.z + 0.6), (s * 2 + 0.5, S.m.y + 1, S.m.z + 1.6), "brun")
        v.seg("tete", (s * 3, S.T.y + 2, S.T.z + 5), (s * 3, S.T.y + 2, S.T.z + 11), 1.1, 1, "grisf")
        boule(v, "tete", (s * 3, S.T.y + 2, S.T.z + 12), 2, "rouge")
    # les taches sont des fenêtres allumées et des briques
    v.peindre(lambda x, y, z: int(z) % 5 in (1, 2, 3) and int((x if y < S.T.y + 3 or y > 12 else y) + 60) % 4 in (1, 2) and z < S.T.z - 6, "corail", parties={"tete", "corps"}, de="beurre")
    v.peindre(lambda x, y, z: int(z) % 5 in (2, 3) and (int(z) // 5 + int(x + y + 60) // 4) % 3 == 0, "soufre", parties={"tete", "corps"}, de="corail")
    visage(v, S, x=1, l=4, h=5)
    oreilles(v, S, "cote", "beurre", "rosec", h=5)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3 < z < 14 and int(z) % 4 in (1, 2), "corail", parties={f"patte{n}"}, de="beurre")
    # toits et enseigne sur le dos, échelle de secours le long du cou, balcon
    d = S.dos(6) - 2
    immeuble(v, "corps", (-3.6, 5, d), 3.4, 13, "bleuc")
    immeuble(v, "corps", (4, 9, d - 1), 3.2, 9, "corail", toit="vert")
    v.seg("corps", (-3.6, 5, d + 13), (-3.6, 5, d + 20), 0.8, 0.6, "grisf")
    boule(v, "corps", (-3.6, 5, d + 20.4), 1.2, "rouge")
    y0, y1 = 1, S.T.y + 5
    for k in range(9):
        t = k / 8
        y, z = y0 + (y1 - y0) * t + 1.4, S.zc + 9 + (S.T.z - 8 - S.zc - 9) * t
        v.box("tete", (-2.4, y, z), (2.4, y + 1.6, z + 1), "grisf", dessous=True)
    # à l'envers : une petite maison pend sous le ventre, une voiture roule dessous
    immeuble(v, "corps", (0, 3, S.zc - 7), 3.4, 6, "menthe", toit="rouge", envers=True)
    for k in range(3):
        v.box("corps", (-3.4 + k, -0.4 + k, S.zc - 14.4 - k), (3.4 - k, 6.4 - k, S.zc - 13.4 - k), "rouge")
    nuage(v, "tete", (9, S.T.y + 5, S.T.z - 14), 3.4)
    nuage(v, "tete", (-8, S.T.y + 5, S.T.z - 22), 3)
    queue(v, S, "tombante", "beurre", "grisf")


# ================================================================== 69 Rouages du temps
def clef(v, p, c, coul="or", t=1.0):
    """Clef de remontoir, dans le dos."""
    x, y, z = c
    v.seg(p, c, (x, y + 5 * t, z), 1.1 * t, 1.1 * t, coul)
    for s in G:
        aureole(v, p, (x + s * 3.2 * t, y + 5.4 * t, z), 2.6 * t, 0.9 * t, coul)


@espece
def souris_ressort(v):
    S = quad(v, "argent", "grisc", corps=(6.8, 9, 6.4), haut=5, rx=1.8, pied="cuivre", tete=(7.4, 7, 6.4), avance=1)
    museau(v, S, r=(3.2, 3.6, 2.4), coul="grisc", nez="rouge", nl=3)
    visage(v, S, x=2, l=4, h=5)
    for s in G:
        c = (s * 6.6, S.T.y + 1.5, S.T.z + 7)
        v.ell("tete", c, (5, 1.6, 5), "cuivre")
        v.ell("tete", (c[0], c[1] - 1.2, c[2]), (3.4, 1.2, 3.4), "rosec")
        v.box("tete", (s * 6 - 3, S.m.y + 1, S.m.z), (s * 6 + 3, S.m.y + 2, S.m.z + 1), "acierf")
    v.peindre(lambda x, y, z: abs(y - 3) < 0.8 or abs(z - S.zc) < 0.7, "acier", parties={"corps"}, de="argent")
    for y in (-3, 1, 5, 9):
        for s in G:
            v.tache((s * 6.6, y, S.zc + 1.6), (1.6, 0.8, 0.8), "or", parties={"corps"})
    roue(v, "corps", (7, 5, S.zc - 1), 3.6, "or", dents=8, coeur="cuivre", ep=0.9, plan="x")
    roue(v, "corps", (-7, 5, S.zc - 1), 3.6, "or", dents=8, coeur="cuivre", ep=0.9, plan="x")
    # clef sur le dos
    v.seg("corps", (0, 5, S.dos(5) - 1), (0, 5, S.dos(5) + 5), 1.1, 1.1, "or")
    for s in G:
        aureole(v, "corps", (s * 3, 5, S.dos(5) + 7), 2.6, 0.9, "or")
    # queue-ressort
    for k in range(60):
        t = k / 59
        a = t * math.tau * 5
        v.ell("queue", (math.cos(a) * 3, S.yq + 1 + t * 15, S.zq + 2 + math.sin(a) * 3 + t * 6), (1, 1, 1), "cuivre")
    boule(v, "queue", (0, S.yq + 17, S.zq + 9), 2, "rouge")


@espece
def hibou_horloge(v):
    S = oiseau(v, "chocolat", None, corps=(9.4, 7.6, 10), haut=3, tete=(10, 8, 7.6), pat="or", avance=1.6)
    # cadran sur le ventre
    q = (0, -5.6, S.zc)
    v.forme("corps", (-8, -8, S.zc - 8), (8, -2, S.zc + 8), lambda x, y, z: math.hypot(x, z - S.zc) < 7.6 and y > -7.2, "or")
    v.forme("corps", (-7, -9, S.zc - 7), (7, -7, S.zc + 7), lambda x, y, z: math.hypot(x, z - S.zc) < 6.2 and y > -8.2, "creme")
    for k in range(12):
        a = math.tau * k / 12
        v.box("corps", (math.sin(a) * 5 - 0.6, -9, S.zc + math.cos(a) * 5 - 0.6), (math.sin(a) * 5 + 0.6, -8, S.zc + math.cos(a) * 5 + 0.6), "rouge" if k % 3 == 0 else "brunf")
    v.seg("corps", (0, -8.8, S.zc), (0, -8.8, S.zc + 4), 0.8, 0.7, "brunf")
    v.seg("corps", (0, -8.8, S.zc), (3, -8.8, S.zc - 1.4), 0.8, 0.7, "brunf")
    boule(v, "corps", (0, -8.8, S.zc), 1.1, "rouge")
    # yeux-rouages
    for s in G:
        roue(v, "tete", (s * 4.6, S.T.y - 7, S.T.z + 0.8), 5, "or", dents=10, ep=1.2)
    oeil(v, 2, int(S.T.z + 4), l=5, h=6, iris="ambre")
    bec(v, S, "cuivre", l=2.4, w=1.7, h=2, dz=-0.35)
    aigrettes(v, S, "brunc", h=6)
    # toit de coucou, cheminée, pendule
    for k in range(6):
        v.box("tete", (-9 + k * 1.6, S.T.y - 4, S.T.z + 6 + k), (9 - k * 1.6, S.T.y + 6, S.T.z + 7 + k), "rouge" if k % 2 == 0 else "rougef")
    v.box("tete", (3, S.T.y + 1, S.T.z + 9), (6, S.T.y + 4, S.T.z + 14), "cuivre")
    ailes(v, S, ["chocolat", "brunc", "cuivre", "or"], env=19, h=20, y=2, os="cuivre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        roue(v, n, (s * 13, 1.4, S.zc + 9), 4, "or", dents=8, coeur="rouge", ep=1)
    chaine(v, "queue", [(0, 9, S.zc - 6, 1), (0, 11, 4, 0.9)], "or")
    boule(v, "queue", (0, 11, 3.4), 3, "or")
    eventail(v, S, ["chocolat", "cuivre"], n=3, lg=7, ouvre=24)


@espece
def elephant_vapeur(v):
    S = quad(v, "cuivre", None, corps=(11.5, 14, 10.5), haut=10, rx=4, pied="acierf", tete=(10.4, 8.8, 9.4), avance=4, p=2.8, griffes="or")
    # tôles rivetées
    v.peindre(lambda x, y, z: int(y + 60) % 7 == 0, "rouille", parties={"corps"}, de="cuivre")
    v.peindre(lambda x, y, z: int(y + 60) % 7 == 1 and int(z) % 3 == 0, "or", parties={"corps"}, de="cuivre")
    v.peindre(lambda x, y, z: z < S.zc - 5, "acierf", parties={"corps"})
    trompe(v, S, "acier", lg=19, r=3.8, anneau_c="acierf", bout="or")
    visage(v, S, x=3, l=5, h=6, iris="ambre", joue=True)
    for s in G:  # hublots, oreilles de laiton à roue dentée, défenses
        v.ell("tete", (s * 16.6, S.T.y + 2, S.T.z), (7.6, 1.6, 9.4), "rouille", p=2.6)
        v.seg("tete", (s * 8, S.T.y + 2, S.T.z + 2), (s * 13, S.T.y + 2, S.T.z + 2), 1.8, 1.8, "acierf")
        roue(v, "tete", (s * 16.8, S.T.y, S.T.z), 6.4, "or", dents=12, coeur="cyan", ep=1.1)
        roue(v, "corps", (s * 11.8, 9, S.zc + 2), 6, "or", dents=10, coeur="rouge", ep=1.1, plan="x")
        roue(v, "corps", (s * 11.4, 0, S.zc - 1), 4.4, "acier", dents=8, coeur="cuivre", ep=1.1, plan="x")
    defenses(v, S, "marbre", lg=10, haut=7, x=5)
    v.peindre(lambda x, y, z: y < S.T.y - 13 and abs(x) > 4, "or", parties={"tete"}, de="marbre")
    # cheminées et vapeur, chapeau haut-de-forme
    d = S.dos(5) - 2
    for x, y, h in ((-4, 1, 10), (4, 7, 13), (-3, 12, 8)):
        v.seg("corps", (x, y, d - 1), (x, y, d + h), 2.4, 2.2, "acierf")
        anneau(v, "corps", (x, y, d + h), (2.6, 2.6), 1.1, "or")
        nuage(v, "corps", (x + 1, y + 2, d + h + 5), 3.6, "blanc", "grisc")
    v.ell("tete", (0, S.T.y + 1, S.T.z + 9), (7.6, 7, 1.2), "encre", p=3)
    v.seg("tete", (0, S.T.y + 1, S.T.z + 9), (0, S.T.y + 1, S.T.z + 17), 5, 5.4, "encre")
    v.peindre(lambda x, y, z: S.T.z + 10 < z < S.T.z + 12.4, "rouge", parties={"tete"}, de="encre")
    roue(v, "tete", (0, S.T.y - 4.6, S.T.z + 13), 3, "or", dents=8, coeur="cuivre", ep=0.8)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 6 <= z < 8, "or", parties={f"patte{n}"})
        v.peindre(lambda x, y, z: 2 <= z < 3.4, "or", parties={f"patte{n}"}, de="cuivre")
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.5), (0, S.yq + 6, S.zq - 2, 1.4), (0, S.yq + 8, S.zq - 9, 1.2)], "acier")
    roue(v, "queue", (0, S.yq + 8, S.zq - 11), 3, "or", dents=6, coeur="rouge", ep=1)


# ================================================================== 70 Le Premier Œuf
@espece
def poussin_origine(v):
    v.ell("corps", (0, 2, 9), (9, 8.4, 7.6), "beurre")
    v.tache((0, -6, 8), (6, 5, 5), "blanc", parties={"corps"})
    for n, (s, y) in enumerate(((1, 0), (-1, 0)), 1):
        v.box(f"patte{n}", (s * 3 - 1, y - 1, 0), (s * 3 + 1, y + 1, 4), "or", dessous=True)
        v.box(f"patte{n}", (s * 3 - 2, y - 5, 0), (s * 3 + 2, y + 1, 1), "or", dessous=True)
    v.ell("tete", (0, 0, 21), (9, 8, 7.8), "beurre")
    S = NS(T=NS(x=0, y=0, z=21), r=(9, 8, 7.8), corps=(9, 8.4, 7.6), zc=9, c="beurre", yq=10, zq=10, rq=2)
    # demi-coquille gravée d'étoiles sur la tête et sous lui
    v.forme("tete", (-9, -8, 24), (9, 10, 33), lambda x, y, z: z > 24.6 + (1.6 if int(math.atan2(y - 1, x) * 4 + 40) % 2 else 0) and (x / 8.6) ** 2 + ((y - 1) / 8) ** 2 + ((z - 23) / 9) ** 2 <= 1, "marbre")
    v.forme("corps", (-12, -10, 0), (12, 14, 9), lambda x, y, z: z < 5.6 + (1.8 if int(math.atan2(y - 2, x) * 4 + 40) % 2 else 0) and 0.72 < math.hypot(x, y - 2) / (6.4 + z * 0.8) < 1 and not (y < -2 and abs(x) < 5), "marbre", dessous=True)
    semis(v, ("marbre",), ("or", "cyan", "rose"), seuil=9)
    v.box("tete", (-2.6, -10, 17.4), (2.6, -6, 19.6), "ambre")
    v.box("tete", (-1.4, -11, 17), (1.4, -9, 18.6), "orange")
    visage(v, S, x=2, l=4, h=5, iris="ambre", dk=0)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.ell(n, (s * 9.6, 2.5, 10), (2.2, 5, 4), "or")
        for k, c in enumerate(("beurre", "ambre", "blanc")):
            v.seg(n, (s * 10, 3 + k * 2, 10), (s * (14 - k), 6 + k * 2, 13 - k * 3), 1.4, 0.6, c)
    for x in (-3, 0, 3):
        v.seg("queue", (x * 0.5, 9, 10), (x, 14, 15), 1.8, 0.8, "or")
    aureole(v, "tete", (0, 5, 24), 13, 1, "soufre")
    rayons(v, "tete", (0, 5, 24), 14, 17, 12, "or", "blanc")


@espece
def serpent_monde(v):
    S = corps_serpent(v, "turqf", "beurre", tours=2, r=5.4, rayon=16, cou=20, tete=(9, 9, 7.4))
    # le monde dessiné sur ses écailles : mers, terres, neiges
    def terre(x, y, z):
        return math.sin(x * 0.33 + 1) + math.sin(y * 0.29 + z * 0.17) + math.sin((x + y) * 0.21 + z * 0.3)
    v.peindre(lambda x, y, z: True, "ocean", parties={"corps", "queue", "tete"}, de="turqf")
    v.peindre(lambda x, y, z: terre(x, y, z) > 0.55, "vert", parties={"corps", "queue", "tete"}, de="ocean")
    v.peindre(lambda x, y, z: terre(x, y, z) > 1.25, "beurre", parties={"corps", "queue", "tete"}, de="vert")
    v.peindre(lambda x, y, z: terre(x, y, z) > 1.8, "blanc", parties={"corps", "queue", "tete"}, de="beurre")
    museau(v, S, r=(6, 4.6, 3.2), coul="ocean", nez=None, dz=-0.3)
    for s in G:
        v.box("tete", (s * 3 - 0.5, S.m.y - 0.4, S.m.z + 0.6), (s * 3 + 0.5, S.m.y + 1, S.m.z + 1.6), "noir")
        v.box("tete", (s * 3.6 - 0.6, S.m.y + 0.4, S.m.z - 5), (s * 3.6 + 0.6, S.m.y + 2, S.m.z - 2), "blanc")
    visage(v, S, x=2, l=5, h=5, iris="soufre", bord="turqf", joue=False, dk=1)
    cornes(v, S, "bois", "or", "cyan", h=12)
    for k, (z, e) in enumerate(((S.T.z + 2, 9), (S.T.z - 3, 8), (S.T.z - 8, 6))):  # collerette
        for s in G:
            v.seg("tete", (s * 7, S.T.y + 3, z), (s * (9 + e), S.T.y + 7, z + 4 - k * 2), 2.6, 0.5, ("aurore", "cyan", "violet")[k])
    # montagnes, forêt et petit phare sur ses anneaux
    for x, y, z, h, c in ((-13, 13, 12, 9, "gris"), (-8, 17, 12, 7, "gris"), (14, 12, 12, 8, "gris")):
        v.seg("corps", (x, y, z - 2), (x, y, z + h), 4.4, 0.6, c)
        v.peindre(lambda a, b, d: d > z + h - 4 and math.hypot(a - x, b - y) < 4, "blanc", parties={"corps"}, de=c)
    for x, y in ((12, -5), (15, 1), (-14, -3)):
        arbre(v, "corps", (x, y, 11), 3, 3)
    v.seg("corps", (-15, 4, 12), (-15, 4, 21), 1.8, 1.4, "blanc")
    v.peindre(lambda a, b, d: a < -12 and 2 < b < 6 and d > 12 and int(d) % 4 < 2, "rouge", parties={"corps"}, de="blanc")
    boule(v, "corps", (-15, 4, 22.6), 1.9, "soufre")
    # le premier œuf, au centre
    v.ell("corps", (0, S.T.y - 7, 8), (5, 5, 6.6), "marbre", p=2.1)
    v.peindre(lambda x, y, z: y < S.T.y - 2 and abs(x) < 6 and z < 15 and int(z + math.sin(x) * 1.2) % 4 == 0, "or", parties={"corps"}, de="marbre")
    etoile(v, "corps", (0, S.T.y - 12, 8), 2.4, "cyan", ep=1)


@espece
def oiseau_aube(v):
    S = oiseau(v, "creme", None, corps=(9, 9, 11), haut=9, tete=(9, 8, 8), pat="or", avance=4, ecart=4, rp=1.5, cou=3, rcou=5)
    ciel = ("indigo", "violet", "rose", "corail", "ambre", "beurre", "blanc")  # l'aube, du bas vers le haut
    for k, c in enumerate(ciel):
        v.peindre(lambda x, y, z: z > 9 + k * 4 + math.sin(x * 0.6 + y * 0.4), c, parties={"corps"})
    v.peindre(lambda x, y, z: z < S.T.z - 5, "blanc", parties={"tete"}, de="creme")
    bec(v, S, "or", l=5, w=2.8, h=3, crochu=True)
    visage(v, S, x=2, l=5, h=6, iris="ambre", dk=1)
    etoile(v, "corps", (0, -8.6, S.zc + 3), 4.4, "soufre", ep=1.4)
    # soleil levant derrière la tête
    c = (0, S.T.y + 6, S.T.z + 4)
    for r, coul in ((17, "or"), (15.2, "corail"), (13.4, "rosec")):
        aureole(v, "tete", c, r, 1, coul)
    rayons(v, "tete", c, 18, 25, 18, "soufre", "blanc")
    for x, h, k in ((0, 13, "blanc"), (-4, 10, "ambre"), (4, 10, "ambre"), (-7, 6, "corail"), (7, 6, "corail")):
        chaine(v, "tete", [(x * 0.5, S.T.y, S.T.z + 6, 2.2), (x, S.T.y + 2, S.T.z + 6 + h * 0.6, 1.8), (x * 1.5, S.T.y + 4, S.T.z + 6 + h, 0.7)], k)
    ailes(v, S, ["indigo", "violet", "rose", "corail", "ambre", "beurre", "blanc"], env=42, h=42, y=3, os="or", ep=3)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for a, h, k in ((14, 26, "soufre"), (24, 32, "blanc"), (34, 36, "cyan")):
            etoile(v, n, (s * a, 2, S.zc + h), 2.6, k, ep=1.1)
    # traîne : sept plumes, un œuf minuscule au bout de chacune
    for k in range(7):
        a = math.radians((k - 3) * 20)
        dx, dz = math.sin(a), math.cos(a)
        pts = [(dx * 2, S.yq - 1, S.zq, 2.4), (dx * 12, S.yq + 9, S.zq - 2 + dz * 5, 2.4), (dx * 26, S.yq + 14, S.zq + 2 + dz * 14, 1.6)]
        chaine(v, "queue", pts, ciel[k], dessous=True)
        e = pts[-1]
        v.ell("queue", (e[0], e[1], e[2] + 2.4), (3, 2.6, 3.8), "or" if k % 2 else "marbre", p=2.1)
        v.tache((e[0], e[1] - 2.4, e[2] + 2.4), (1.3, 1.6, 1.6), ("cyan", "rose", "soufre")[k % 3], parties={"queue"})
    for x, y, z in ((18, -12, 14), (-20, -8, 20), (22, 4, 8), (-16, -14, 6)):
        nuage(v, "corps", (x, y, z), 3.6, "rosec", "lilas")
