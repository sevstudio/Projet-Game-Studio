"""
Rôle    : formes des espèces des zones 1 à 32 (terre et mer), lues par voxel_bestiaire.py.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math

ESPECES = {}


def espece(f):
    ESPECES[f.__name__] = f
    return f


def tete_peinte(v, S, c, r, coul, de=None):
    """Tache sur la face avant de la tête, en fractions du rayon : c = (x, z), r = (rx, rz)."""
    for s in ((1, -1) if c[0] else (1,)):
        v.tache((s * c[0] * S.r[0], S.T.y - S.r[1], S.T.z + c[1] * S.r[2]), (r[0] * S.r[0], S.r[1], r[1] * S.r[2]), coul, parties={"tete"}, de=de)


# ================================================================== 1 Prairie
@espece
def lapin(v):
    S = quad(v, "caramel", "creme", corps=(6.2, 7.5, 6), haut=5, rx=2, tete=(7.5, 6.5, 6.5), pied="creme")
    museau(v, S, r=(3.6, 2.6, 2.4), coul="creme", nez="rose", nl=2)
    v.box("tete", (-1, S.m.y + 0.5, S.m.z - 3), (1, S.m.y + 2.5, S.m.z - 1), "blanc")
    visage(v, S)
    oreilles(v, S, "longue", "caramel", "rosec")
    queue(v, S, "pompon", "blanc")
    fleur(v, "tete", (5.5, S.T.y - 2, S.T.z + 6.5), 2.2, "blanc")


@espece
def herisson(v):
    v.ell("corps", (0, 4, 8), (8.5, 9.5, 7.5), "chocolat", p=2.2)
    v.peindre(lambda x, y, z: z < 5, "creme", parties={"corps"})
    for k in range(70):
        a, b = k * 2.399, math.acos(1 - (k + 0.5) / 70 * 1.15)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        if d[1] < -0.72:
            continue
        q = (d[0] * 8.5, 4 + d[1] * 9.5, 8 + d[2] * 7.5)
        if q[2] > 4:
            v.seg("corps", q, (q[0] + d[0] * 3, q[1] + d[1] * 3 + 1, q[2] + d[2] * 3 + 0.6), 1.1, 0.5, "brun")
            v.tache((q[0] + d[0] * 3, q[1] + d[1] * 3 + 1, q[2] + d[2] * 3 + 0.6), (1.1, 1.1, 1.1), "beurre", de="brun")
    pattes(v, 4.5, -1.5, 9, 4, 1.6, "creme", "peche")
    v.ell("tete", (0, -5, 8.5), (6, 5, 5.5), "creme", p=2.3)
    v.seg("tete", (0, -8.5, 7.5), (0, -13, 8), 2.6, 1.2, "creme")
    boule(v, "tete", (0, -13.5, 8.8), 1.6, "noir")
    oeil(v, 1, 12, l=4, h=4)
    joues(v, 3, 7)
    for s in G:
        v.ell("tete", (s * 5, -3.5, 13), (1.8, 1.3, 1.8), "peche")
    fleur(v, "corps", (-4, 1, 16), 2.4, "blanc")
    fleur(v, "corps", (4.5, 7, 15.5), 2, "rose")
    v.ell("queue", (0, 13.5, 6), (1.2, 1.5, 1.2), "creme")


# ================================================================== 2 Ferme
@espece
def cochon(v):
    S = quad(v, "rose+", None, corps=(8, 10, 7.5), haut=5, rx=2.2, pied="rosef", tete=(8, 6.5, 7))
    v.peindre(lambda x, y, z: True, "rosec", de="rose+")
    v.ell("tete", (0, S.T.y - 6, S.T.z - 2), (4, 2.8, 3), "rose", p=2.6)
    for s in G:
        v.box("tete", (s * 1.7 - 0.5, S.T.y - 9.6, S.T.z - 3), (s * 1.7 + 0.5, S.T.y - 8, S.T.z - 0.5), "rosef")
        v.voile("tete", [(s * 3, S.T.z + 5), (s * 8, S.T.z + 10), (s * 9.5, S.T.z + 4)], S.T.y - 3, 2, "rose")
    visage(v, S, dk=1)
    # fente de tirelire, pièces
    v.box("corps", (-1, -1, S.zc + 6.5), (1, 8, S.zc + 9), "rosef")
    v.ell("corps", (0, 3.5, S.zc + 10), (0.9, 3.4, 3.4), "or", p=2)
    v.ell("corps", (0, 3.5, S.zc + 10), (1.2, 1.4, 1.4), "jaunec", p=2)
    for k in range(9):
        a = k * 0.85
        v.ell("queue", (math.sin(a) * 1.7, S.yq + k * 0.6, S.zq + 2 + math.cos(a) * 1.7), (1, 1, 1), "rose")


@espece
def vache(v):
    S = quad(v, "neige", None, corps=(8.5, 12, 8), haut=8, rx=2.4, pied="chocolat", tete=(8, 7, 7.5), avance=2)
    taches(v, "encre", n=7, r=4.2, parties=("corps",), graine=3)
    tete_peinte(v, S, (0.62, 0.35), (0.62, 0.75), "encre")
    v.ell("tete", (0, S.T.y - 6, S.T.z - 3), (5.6, 3.6, 3.6), "rosec", p=2.5)
    for s in G:
        v.box("tete", (s * 2.5 - 0.5, S.T.y - 10.5, S.T.z - 3), (s * 2.5 + 0.5, S.T.y - 9, S.T.z - 1), "rosef")
    visage(v, S, dk=1)
    oreilles(v, S, "cote", "encre", "rose")
    cornes(v, S, "taureau", "os", "chocolat", h=7)
    v.ell("corps", (0, 8, S.zc - 7), (3.4, 3.4, 2.6), "rose")
    for k in range(7):
        a = math.radians(-60 + k * 50)
        fleur(v, "tete", (math.cos(a) * 5.5, S.T.y + 1 + math.sin(a) * 3.5, S.T.z + 7.5), 1.8, "blanc" if k % 2 else "jaune", "jaune" if k % 2 else "orange")
    anneau(v, "corps", (0, -6.5, S.zc + 2), (6.2, 4.4), 1, "rouge")
    v.ell("corps", (0, -12.5, S.zc - 2), (2.8, 2.2, 2.8), "or", p=3)
    v.box("corps", (-1, -14, S.zc - 6), (1, -12, S.zc - 4), "orf")
    queue(v, S, "tombante", "neige", "encre")


# ================================================================== 3 Verger
@espece
def ecureuil(v):
    S = quad(v, "roux", "creme", corps=(5.6, 6.5, 6.5), haut=5, rx=1.7, pied="brun", tete=(7.2, 6.2, 6.2))
    museau(v, S, r=(3.2, 2.6, 2.3), coul="creme", nl=2)
    visage(v, S)
    oreilles(v, S, "pointe", "roux", "brun", h=6)
    queue(v, S, "ecureuil", "roux", "soufre-")
    # pomme tenue contre le ventre
    y = -7.5
    v.ell("corps", (0, y, 7.5), (3.6, 3.3, 3.4), "rouge", p=2.2)
    v.tache((-1.6, y - 3, 9), (1.1, 1.2, 1.1), "blanc", parties={"corps"}, de="rouge")
    v.seg("corps", (0, y, 10.5), (0.5, y, 13), 0.7, 0.7, "brun")
    feuille(v, "corps", (0.5, y, 12), (4, y, 13.5), "vert")


@espece
def abeille(v):
    v.ell("corps", (0, 5, 13), (7, 9, 7), "jaune", p=2.2)
    v.peindre(lambda x, y, z: int(y + 40) % 6 < 3 and y > 0, "encre", parties={"corps"}, de="jaune")
    v.seg("queue", (0, 13, 12.5), (0, 18.5, 11.5), 2, 0.4, "encre")
    v.ell("tete", (0, -5, 14.5), (7, 6, 6.5), "jaune", p=2.4)
    S = type("S", (), {})()
    S.T, S.r, S.corps, S.zc = type("T", (), dict(x=0, y=-5, z=14.5))(), (7, 6, 6.5), (7, 9, 7), 13
    anneau(v, "corps", (0, -1, 14), (6.4, 5.6), 1.6, "creme")
    visage(v, S, l=4, h=5)
    v.motif("tete", -2, 11, ["n..n", ".nn."], {"n": "noir"})
    antennes(v, S, "encre", "orange", h=7)
    ailes(v, S, ["cielc", "blanc"], env=13, h=13, z=16, y=2, genre="insecte", x0=3)
    for n, (s, y) in enumerate(((1, 0), (-1, 0), (1, 6), (-1, 6)), 1):
        chaine(v, f"patte{n}", [(s * 4, y, 8, 1.2), (s * 5, y - 1, 4, 1.1)], "encre")
        boule(v, f"patte{n}", (s * 5, y - 1, 3.4), 1.8, "ambre")
    fleur(v, "tete", (-4, -5, 20.5), 2, "rosec")


@espece
def ours_miel(v):
    S = quad(v, "chocolat", None, corps=(9.5, 10.5, 9), haut=7, rx=3.4, pied="brun", tete=(9.5, 8, 8), griffes="os")
    v.tache((0, -8, S.zc + 1), (6, 5, 4), "beurre", parties={"corps"})
    museau(v, S, r=(4.6, 3.4, 3.2), coul="peche", nl=4)
    visage(v, S, x=3)
    oreilles(v, S, "ronde", "chocolat", "peche", h=3.8)
    # miel qui coule sur la tête, ruche sur le dos, abeilles
    v.peindre(lambda x, y, z: z > S.T.z + 4.5 - 3 * (0.5 + 0.5 * math.sin(x * 1.3 + y * 0.9)), "ambre", parties={"tete"}, de="chocolat")
    boule(v, "tete", (0, S.T.y, S.T.z + 8), 3, "ambre")
    for k, r in enumerate((5, 6, 6.4, 5.6, 4)):
        v.ell("corps", (0, 6, S.zc + 9 + k * 2.6), (r, r, 1.9), "soufre-" if k % 2 else "ambre", p=2.4)
    v.box("corps", (-1.5, -1, S.zc + 11), (1.5, 1, S.zc + 14), "brun")
    for x, y, z in ((12, -4, S.zc + 14), (-11, 2, S.zc + 18), (7, 14, S.zc + 22)):
        v.ell("corps", (x, y, z), (1.6, 2.2, 1.6), "jaune")
        v.box("corps", (x - 2, y - 0.5, z - 2), (x + 2, y + 0.5, z + 2), "encre")
        v.box("corps", (x - 1, y, z + 1.5), (x + 1, y + 2, z + 3), "blanc")
    queue(v, S, "pompon", "brun")


# ================================================================== 4 Forêt
@espece
def singe(v):
    S = corps_singe(v, "chocolat", "peche")
    oreilles(v, S, "ronde", "chocolat", "peche", h=3.2)
    visage(v, S)
    v.motif("tete", -3, int(S.T.z - 2.5), ["n....n", ".nnnn."], {"n": "noir"})
    houppe(v, S, ["brun"], n=3, h=4)
    chaine(v, "queue", [(0, 7, 6, 1.6), (0, 13, 6, 1.6), (0, 17, 12, 1.5), (0, 15, 19, 1.5), (0, 11, 21, 1.4), (0, 10, 17, 1.2)], "chocolat")
    # banane
    chaine(v, "patte1", [(9, -7, 3, 1.2), (10, -9, 7, 1.7), (9.5, -8, 11, 1.1)], "jaune")
    v.box("patte1", (9, -8.5, 11), (10, -7.5, 13), "brun")


@espece
def loup(v):
    S = quad(v, "gris", "grisc", corps=(6.5, 10.5, 6.5), haut=9, rx=1.9, pied="grisc", tete=(7.5, 6.5, 6.5), avance=1)
    v.peindre(lambda x, y, z: z > S.zc + 2.5 + math.sin(y) * 0.8, "grisf", parties={"corps"})
    tete_peinte(v, S, (0, 0.75), (0.75, 0.55), "grisf")
    tete_peinte(v, S, (0.7, -0.35), (0.6, 0.5), "grisc")
    museau(v, S, r=(3.4, 4.4, 2.6), coul="grisc")
    visage(v, S, iris="ambre", joue=False)
    for s in G:
        v.box("tete", (s * 2.4 - 0.5, S.m.y + 1, S.m.z - 3.5), (s * 2.4 + 0.5, S.m.y + 2, S.m.z - 1.5), "blanc")
        for z in (0, -3):
            v.seg("tete", (s * 6, S.T.y + 1, S.T.z - 1 + z), (s * 10.5, S.T.y + 3, S.T.z - 3 + z), 2.2, 0.5, "grisc")
    oreilles(v, S, "pointe", "grisf", "peche", h=7)
    queue(v, S, "panache", "gris", "blanc", lg=0.85)
    feuille(v, "tete", (4, S.T.y, S.T.z + 6), (9, S.T.y - 3, S.T.z + 9), "vert", r=2)


@espece
def gorille(v):
    S = corps_singe(v, "ardoise", "gris", corps=(9.5, 7.5, 10), haut=6, bras=(3.6, 4.4), tete=(8.5, 7.5, 7.5), large=1.05, gorille=True)
    v.peindre(lambda x, y, z: z > S.zc + 5 and y > 3, "argent", parties={"corps"})
    v.tache((0, -4.5, S.zc + 1), (6.5, 4, 5), "gris", parties={"corps"})
    v.ell("tete", (0, S.T.y + 1, S.T.z + 6), (5.5, 5.5, 4.5), "ardoise")
    v.box("tete", (-6.5, S.T.y - 8.5, S.T.z + 2.5), (6.5, S.T.y - 5, S.T.z + 4.5), "encre")
    visage(v, S, x=2, l=4, h=4, joue=False, iris="ambre")
    for x in (-1.6, 1.6):
        v.box("tete", (x - 0.8, S.T.y - 8.6, S.T.z - 2), (x + 0.8, S.T.y - 6, S.T.z - 0.6), "noir")
    v.motif("tete", -3, int(S.T.z - 4), ["nnnnnn"], {"n": "noir"})
    # mousse, champignons et feuilles : l'ancien de la forêt
    for s in G:
        q = "patte1" if s > 0 else "patte2"
        v.tache((s * 11.5, 1, S.zc + 8), (5.5, 5.5, 3.6), "mousse", parties={q})
        champignon(v, q, (s * 12, 1, S.zc + 6), 3.5, 2.8)
        champignon(v, q, (s * 9.5, 3.5, S.zc + 7), 2.6, 2, chapeau="ambre")
        v.peindre(lambda x, y, z: 7 <= z < 9.5, "vertf", parties={q})
    for k in range(9):
        a = math.radians(k * 40)
        feuille(v, "tete", (math.cos(a) * 5, S.T.y + 1 + math.sin(a) * 5, S.T.z + 7.5), (math.cos(a) * 8.5, S.T.y + 1 + math.sin(a) * 8, S.T.z + 11), "vert" if k % 2 else "lime", r=1.8)


# ================================================================== 5 Jungle
@espece
def toucan(v):
    S = oiseau(v, "encre", None, corps=(7, 7, 8), haut=5, tete=(7, 6.5, 6.5), pat="cielf")
    v.tache((0, -5, S.zc + 4), (5.5, 4, 5), "jaune", parties={"corps"})
    v.peindre(lambda x, y, z: z < S.zc - 4, "rouge", parties={"corps"})
    tete_peinte(v, S, (0, -0.1), (0.9, 0.8), "neige")
    # grand bec par tranches de couleur
    y, z = S.T.y - 5.5, S.T.z - 1.5
    for k, coul in enumerate(("noir", "orange", "jaune", "vert", "rouge")):
        t = k * 2.6
        v.seg("tete", (0, y - t, z - 0.03 * t * t), (0, y - t - 2.6, z - 0.03 * (t + 2.6) ** 2), 3.7 - k * 0.45, 3.4 - k * 0.5, coul)
    visage(v, S, iris="cyan", bord="orange", joue=False, dk=1)
    ailes(v, S, ["encre", "bleu", "ciel"], env=15, h=15, y=2)
    eventail(v, S, ["encre", "rouge"], n=3, lg=9, ouvre=22, incl=-0.2, r=2)
    houppe(v, S, ["encre", "jaune"], n=3, h=5)


@espece
def cameleon(v):
    S = lezard(v, "vert", "lime", corps=(5.5, 10, 6.5), haut=4, tete=(6, 7, 6), queue2="soufre-", genre="spirale", ecart=1.05)
    for k, coul in enumerate(("turq", "soufre-", "corail", "violet")):
        v.peindre(lambda x, y, z: (int(y + abs(z - S.zc) * 0.6 + 40)) % 16 // 2 == k * 2, coul, parties={"corps"}, de="vert")
    crete(v, "corps", [(y, S.dos(y)) for y in (-4, 0, 4, 8)], "lime", r=1.4, lg=2.5)
    voile_y(v, "tete", [(S.T.y - 3, S.T.z + 4), (S.T.y + 8, S.T.z + 13), (S.T.y + 7, S.T.z + 1)], -1.5, 3, "vert")
    voile_y(v, "tete", [(S.T.y + 1, S.T.z + 6), (S.T.y + 7, S.T.z + 11), (S.T.y + 6, S.T.z + 4)], -2, 4, "turq")
    for s in G:
        boule(v, "tete", (s * 5.5, S.T.y - 1.5, S.T.z + 1.5), 3.6, "soufre-", p=2.2)
        boule(v, "tete", (s * 7, S.T.y - 3, S.T.z + 1.5), 2.4, "blanc")
        boule(v, "tete", (s * 7.8, S.T.y - 4.4, S.T.z + 1.5), 1.4, "noir")
    v.motif("tete", -4, int(S.T.z - 2), ["n......n", ".nnnnnn."], {"n": "vertf"})
    # langue enroulée
    chaine(v, "tete", [(0, S.T.y - 6, S.T.z - 3, 1), (0, S.T.y - 12, S.T.z - 3, 0.9), (0, S.T.y - 15, S.T.z, 0.9)], "rose")
    boule(v, "tete", (0, S.T.y - 15, S.T.z + 1.5), 1.7, "rose")


@espece
def jaguar(v):
    S = quad(v, "soufre-", "creme", corps=(7.5, 12, 7), haut=8.5, rx=2.4, pied="creme", tete=(8.5, 7, 7), avance=1.5, griffes="emeraude", bracelet="or")
    v.peindre(lambda x, y, z: True, "ambre", de="soufre-")
    taches(v, "brunf", n=26, r=1.9, parties=("corps", "tete"), de="ambre", coeur="emeraude", graine=5)
    for n in range(1, 5):
        taches(v, "brunf", n=5, r=1.2, parties=(f"patte{n}",), de="ambre", graine=n)
    museau(v, S, r=(4.2, 3.2, 2.8), coul="creme", nez="rose")
    visage(v, S, iris="emeraude", x=2, l=5, h=5, bord="brunf")
    oreilles(v, S, "ronde", "ambre", "brunf", h=3)
    v.box("tete", (-1.5, S.T.y - 8, S.T.z + 4.5), (1.5, S.T.y - 6, S.T.z + 8), "emeraude")
    for s in G:
        v.box("tete", (s * 3 - 0.5, S.m.y + 1, S.m.z - 4.5), (s * 3 + 0.5, S.m.y + 2.5, S.m.z - 1.5), "blanc")
    # collier de feuilles et plumes
    anneau(v, "corps", (0, -6.5, S.zc + 3.5), (7, 4.8), 1.3, "emeraude")
    for k in range(7):
        a = math.radians(180 + 30 * k)
        feuille(v, "corps", (math.cos(a) * 7, -6.5 + math.sin(a) * 5, S.zc + 3), (math.cos(a) * 9, -6.5 + math.sin(a) * 7, S.zc - 2.5), ("vert", "lime", "turq")[k % 3], r=1.7)
    queue(v, S, "longue", "ambre", "brunf", lg=1.1)


# ================================================================== 6 Marécage
@espece
def heron(v):
    S = oiseau(v, "acier", "neige", corps=(6, 8, 6), haut=15, tete=(5, 6, 4.6), cou=12, avance=6, pat="olive", ecart=2.6, rp=0.8, rcou=2.2)
    v.peindre(lambda x, y, z: z < S.T.z + 1, "neige", parties={"tete"})
    v.seg("tete", (0, S.T.y - 4, S.T.z), (0, S.T.y - 15, S.T.z - 2), 2, 0.6, "ambre")
    visage(v, S, x=2, l=3, h=4, joue=False, iris="noir")
    for s in G:
        chaine(v, "tete", [(s * 2, S.T.y + 2, S.T.z + 3.5, 1.6), (s * 3, S.T.y + 9, S.T.z + 4, 1.1), (s * 3, S.T.y + 14, S.T.z + 1, 0.5)], "encre")
    ailes(v, S, ["acier", "ardoise"], env=14, h=11, y=1, z=S.zc - 5, genre="pliee")
    eventail(v, S, ["ardoise"], n=3, lg=7, ouvre=20, incl=-0.3)
    # roseaux et nénuphar aux pieds
    for x, y, h in ((7, 6, 13), (8.5, 3, 9), (-7.5, 7, 11)):
        v.seg("corps", (x, y, 0.5), (x, y, h), 0.7, 0.7, "vertf")
        v.seg("corps", (x, y, h), (x, y, h + 4), 1.4, 1.4, "chocolat")
    v.ell("corps", (0, 1, 0.6), (10, 9, 0.9), "mousse")
    fleur(v, "corps", (-6, -4, 1.8), 2, "rose")


@espece
def crocodile(v):
    S = lezard(v, "mousse", "vertc", corps=(8.5, 14, 6), haut=4, tete=(7.5, 6, 5.5), queue_lg=1.15, queue2="vertf")
    v.peindre(lambda x, y, z: (int(x + 100) % 4 < 2) == (int(y + 100) % 4 < 2) and z > S.zc + 1, "vertf", parties={"corps"}, de="mousse")
    for y in range(-8, 16, 4):
        for x in (-3.5, 3.5):
            v.seg("corps", (x, y, S.dos(y) - 1.5), (x, y + 1.5, S.dos(y) + 2), 1.5, 0.5, "olivef")
    # longue gueule ouverte
    y0 = S.T.y - 4
    v.ell("tete", (0, y0 - 6, S.T.z - 0.5), (5.6, 9, 2.2), "mousse", p=2.8)
    v.ell("tete", (0, y0 - 5, S.T.z - 5), (5.2, 8.5, 1.5), "vertc", p=2.8)
    v.box("tete", (-4, y0 - 9, S.T.z - 4), (4, y0, S.T.z - 2.5), "rosef", dessous=True)
    for k in range(6):
        for s in G:
            v.box("tete", (s * 4.5 - 0.6, y0 - 12 + k * 2.2, S.T.z - 4.4 + (k % 2)), (s * 4.5 + 0.6, y0 - 11 + k * 2.2, S.T.z - 2 + (k % 2)), "blanc")
    for s in G:
        boule(v, "tete", (s * 2.5, y0 - 13.5, S.T.z + 1.6), 1.4, "vertf")
        boule(v, "tete", (s * 4, S.T.y - 1, S.T.z + 5.5), 3.4, "mousse")
    S.T.z += 4.5
    visage(v, S, iris="soufre", x=2, l=4, h=4, joue=False, dk=-1)
    # lentilles d'eau, vieux nénuphar et champignon
    for x, y in ((-5, 0), (4, 6), (0, 10)):
        v.ell("corps", (x, y, S.dos(y) + 0.6), (3, 3, 0.9), "lime")
    fleur(v, "corps", (4, 6, S.dos(6) + 2), 2, "rosec")


# ================================================================== 7 Savane
@espece
def zebre(v):
    S = quad(v, "neige", None, corps=(6.5, 10.5, 6.5), haut=11, rx=1.8, pied="encre", tete=(6.2, 6.2, 6), cou=6, avance=2, rcou=4.2)
    rayures(v, "encre", pas=5, ep=2, parties=("corps",), pente=0.35)
    v.peindre(lambda x, y, z: int(z + y * 0.4 + 40) % 5 < 2 and y > S.T.y - 3, "encre", parties={"tete"}, de="neige")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z > 2 and int(z) % 4 < 2, "encre", parties={f"patte{n}"}, de="neige")
    museau(v, S, r=(3.8, 4.2, 3.2), coul="grisf", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.6, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1), "noir")
    visage(v, S, x=2, l=3, h=5, joue=False)
    joues(v, 3, int(S.T.z - 1))
    oreilles(v, S, "droite", "neige", "rosec", h=5)
    for k in range(7):
        v.seg("tete", (0, S.T.y - 2 + k * 1.5, S.T.z + 4 - k * 1.9), (0, S.T.y + k * 1.7, S.T.z + 9.5 - k * 2.2), 1.5, 1.2, "encre" if k % 2 else "neige")
    queue(v, S, "tombante", "neige", "encre")


@espece
def girafe(v):
    S = quad(v, "beurre", "creme", corps=(6.5, 9, 6.5), haut=13, rx=1.8, pied="chocolat", tete=(5.6, 6, 5), cou=20, avance=5, rcou=4)
    taches(v, "caramel", n=42, r=2.5, parties=("corps", "tete"), de="beurre", graine=2)
    for n in range(1, 5):
        taches(v, "caramel", n=5, r=1.4, parties=(f"patte{n}",), de="beurre", graine=n + 3)
    v.ell("tete", (0, S.T.y, S.T.z), (5.6, 6, 5), "beurre")
    museau(v, S, r=(3.8, 4.4, 3), coul="creme", nez=None)
    for s in G:
        v.box("tete", (s * 1.6 - 0.5, S.m.y - 0.4, S.m.z + 0.5), (s * 1.6 + 0.5, S.m.y + 1, S.m.z + 1.5), "brun")
        v.seg("tete", (s * 2, S.T.y + 1, S.T.z + 4), (s * 2.4, S.T.y + 1, S.T.z + 8.5), 1, 1, "beurre")
        boule(v, "tete", (s * 2.4, S.T.y + 1, S.T.z + 9.5), 1.9, "chocolat")
    visage(v, S, x=2, l=3, h=4)
    oreilles(v, S, "cote", "beurre", "peche", h=5)
    for k in range(9):
        t = k / 8
        y, z = S.T.y + 4 + t * 5, S.T.z + 2 - t * 21
        v.seg("tete", (0, y, z), (0, y + 2, z + 1), 1.4, 1.1, "chocolat")
    queue(v, S, "tombante", "beurre", "chocolat")
    # nid posé sur la tête
    v.ell("tete", (0, S.T.y + 0.5, S.T.z + 5), (3.2, 3.2, 1.4), "brunc", p=2.4)
    boule(v, "tete", (0, S.T.y + 0.5, S.T.z + 7), 1.8, "ciel")


@espece
def lion(v):
    S = quad(v, "ambre", "beurre", corps=(8, 12, 7.5), haut=9, rx=2.7, pied="beurre", tete=(8.5, 7, 7.5), avance=2, griffes="blanc")
    criniere(v, S, ["chocolat", "roux", "orange"], r=9, lg=6, pas=30, y=1)
    museau(v, S, r=(4.6, 3.4, 3.2), coul="creme", nl=4, nez="brun")
    visage(v, S, x=2, l=5, h=5, iris="ambre")
    oreilles(v, S, "ronde", "ambre", "peche", h=2.8)
    couronne(v, "tete", int(S.T.y) - 1, int(S.T.z + 7), 5, "rouge")
    v.box("corps", (-2.5, -13, S.zc), (2.5, -10, S.zc + 5), "or")
    v.box("corps", (-1.5, -14, S.zc + 1), (1.5, -12, S.zc + 4), "rouge")
    queue(v, S, "fine", "ambre", "chocolat", lg=1.1)
    boule(v, "queue", S.bq, 2.6, "chocolat")


# ================================================================== 8 Bambouseraie
@espece
def panda_roux(v):
    S = quad(v, "rouille", "encre", corps=(6.5, 8.5, 6), haut=6, rx=2, pattec="encre", tete=(8.2, 6.6, 6.6))
    v.peindre(lambda x, y, z: True, "roux", parties={"corps", "tete"}, de="rouille")
    tete_peinte(v, S, (0.62, -0.35), (0.42, 0.42), "neige")
    tete_peinte(v, S, (0.45, 0.62), (0.2, 0.18), "neige")
    museau(v, S, r=(3.3, 2.6, 2.4), coul="neige", nl=2)
    visage(v, S, x=2, l=4, h=5)
    oreilles(v, S, "ronde", "neige", "brun", h=3)
    q = [(0, S.yq - 1, S.zq, 2.6), (0, S.yq + 6, S.zq + 1, 4), (0, S.yq + 11, S.zq + 7, 4.2), (0, S.yq + 11, S.zq + 14, 3), (0, S.yq + 9, S.zq + 17, 1)]
    chaine(v, "queue", q, "roux")
    anneaux(v, "brunf", pas=6, ep=3, de="roux")
    for s, dz in ((1, 0), (-1, 2)):
        v.seg("tete", (s * 1, S.T.y - 7.5, S.T.z - 4), (s * 8, S.T.y - 9, S.T.z - 5 + dz), 0.8, 0.8, "vert")
    feuille(v, "tete", (7, S.T.y - 9, S.T.z - 4.5), (12, S.T.y - 9, S.T.z - 2), "lime")


@espece
def pangolin(v):
    S = quad(v, "caramel", "peche", corps=(7.5, 11, 6.5), haut=5, rx=2.2, pied="peche", tete=(5.5, 6.5, 5), avance=2.5, griffes="os")
    v.peindre(lambda x, y, z: z > S.zc - 2, "brunc", parties={"corps"})

    def ecailles(partie, dos, larg, y0, y1, pas=3.4):
        k, y = 0, y0
        while y < y1:
            for j in range(-3, 4):
                x = (j + (k % 2) * 0.5) * 3
                h = dos(y) - 0.022 * x * x * 3
                if abs(x) < larg:
                    v.seg(partie, (x, y, h - 1), (x * 1.08, y + 3, h + 0.8), 1.7, 0.7, "caramel" if (j + k) % 2 else "or-")
            y += pas
            k += 1
    ecailles("corps", S.dos, 8, -7, 13)
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1), (0, S.T.y - 11, S.T.z - 2.5), 3, 1.4, "peche")
    boule(v, "tete", (0, S.T.y - 11.5, S.T.z - 2), 1.4, "noir")
    ecailles("tete", lambda y: S.T.z + 4.6, 5, S.T.y - 3, S.T.y + 5)
    visage(v, S, x=1, l=4, h=4, dk=-1)
    q = [(0, 12, S.zc - 1, 5), (0, 20, S.zc - 3, 4), (0, 27, S.zc - 3, 2.6), (0, 32, S.zc, 1)]
    chaine(v, "queue", q, "brunc")
    ecailles("queue", lambda y: S.zc + 3.5 - (y - 12) * 0.32, 4.5, 13, 28)
    v.seg("corps", (-9, 4, 4), (9, 5, 26), 1.2, 1.2, "vert")
    feuille(v, "corps", (7, 5, 23), (13, 5, 24), "lime")
    feuille(v, "corps", (9, 5, 26), (6, 5, 31), "lime")


# ================================================================== 9 Rivière
@espece
def canard(v):
    S = oiseau(v, "grisc", None, corps=(7, 8.5, 6.5), haut=4, tete=(6.5, 6, 6), cou=1, avance=5, pat="orange", palme=True)
    v.peindre(lambda x, y, z: y < -2, "brunc", parties={"corps"})
    v.peindre(lambda x, y, z: True, "emeraude", parties={"tete"}, de="grisc")
    anneau(v, "corps", (0, -3, S.T.z - 5.5), (4.6, 4.2), 1, "blanc")
    v.ell("tete", (0, S.T.y - 7.5, S.T.z - 2), (3.6, 4, 1.4), "jaune", p=2.6)
    visage(v, S, x=1, l=4, h=5)
    ailes(v, S, ["grisc", "bleu", "blanc"], env=10, h=8, y=3, z=S.zc - 3, genre="pliee")
    chaine(v, "queue", [(0, 9, S.zc, 2.4), (0, 14, S.zc + 4, 1.2), (0, 12, S.zc + 6, 0.8)], "encre")
    # béret de marin
    v.ell("tete", (0, S.T.y, S.T.z + 6), (5.4, 5, 1.8), "blanc", p=2.6)
    v.ell("tete", (0, S.T.y, S.T.z + 4.8), (5, 4.6, 1), "bleuf", p=2.6)
    boule(v, "tete", (0, S.T.y, S.T.z + 8.2), 1.4, "rouge")


@espece
def loutre(v):
    S = quad(v, "chocolat", "peche", corps=(6, 10.5, 5.8), haut=5, rx=1.9, pied="brun", tete=(7.6, 6.4, 6.2), avance=0.5)
    v.peindre(lambda x, y, z: z < S.T.z - 1 and y < S.T.y, "peche", parties={"tete"})
    museau(v, S, r=(4.2, 2.8, 2.6), coul="creme", nl=3)
    for s in G:
        for z in (0, -2):
            v.seg("tete", (s * 4, S.m.y + 1, S.m.z + z), (s * 9, S.m.y + 1, S.m.z + z * 1.6), 0.6, 0.5, "neige")
    visage(v, S)
    oreilles(v, S, "ronde", "chocolat", "peche", h=2)
    chaine(v, "queue", [(0, 12, S.zc, 3.2), (0, 19, S.zc - 3, 2.8), (0, 26, S.zc - 2, 1.6), (0, 29, S.zc + 1, 0.8)], "brun")
    # galet favori et goutte
    v.ell("tete", (0, S.T.y - 0.5, S.T.z + 6.6), (3.6, 3, 1.8), "acier", p=2.3)
    v.ell("tete", (0.3, S.T.y - 0.5, S.T.z + 9.3), (2.4, 2.1, 1.4), "grisc", p=2.3)
    poisson_mini(v, "corps", (9, 2, S.zc + 4), "cyan")


def poisson_mini(v, p, c, coul, nag="orange"):
    v.ell(p, c, (1.6, 3.4, 2.4), coul)
    voile_y(v, p, [(c[1] + 2.6, c[2]), (c[1] + 6, c[2] + 2.8), (c[1] + 6, c[2] - 2.8)], c[0] - 0.5, 1.2, nag)
    v.box(p, (c[0] - 1.8, c[1] - 2, c[2] + 0.4), (c[0] + 1.8, c[1] - 1, c[2] + 1.4), "noir")


@espece
def hippopotame(v):
    S = quad(v, "lavande", "rosec", corps=(10, 13, 9), haut=5, rx=3.2, pied="violet", tete=(8.5, 7, 7), avance=3)
    y0 = S.T.y - 7
    v.ell("tete", (0, y0 - 1, S.T.z - 2), (8, 6, 4.8), "lavande", p=2.6)
    v.ell("tete", (0, y0, S.T.z - 8), (7, 6, 2.2), "rosec", p=2.6)
    v.box("tete", (-6, y0 - 4, S.T.z - 7), (6, y0 + 3, S.T.z - 5.6), "rosef", dessous=True)
    for s in G:
        boule(v, "tete", (s * 3, y0 - 5, S.T.z + 2), 1.9, "lavande")
        v.box("tete", (s * 3 - 0.5, y0 - 7.2, S.T.z + 2), (s * 3 + 0.5, y0 - 5, S.T.z + 3), "violetf")
        v.box("tete", (s * 4.5 - 1, y0 - 5.5, S.T.z - 7), (s * 4.5 + 1, y0 - 3.5, S.T.z - 3.5), "blanc")
    S.T.z += 1.5
    visage(v, S, x=2, l=4, h=4, dk=1, joue=False)
    joues(v, 5, int(S.T.z - 1))
    oreilles(v, S, "ronde", "lavande", "rose", h=2.4)
    # nénuphar en chapeau, bouée canard
    v.ell("tete", (0, S.T.y + 1, S.T.z + 7), (6, 6, 1.1), "vert", p=2.4)
    fleur(v, "tete", (1.5, S.T.y, S.T.z + 8.5), 2.6, "rose")
    anneau(v, "corps", (0, 4, S.zc + 1), (11, 13.5), 2.3, "jaune")
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(y - 4, x)) / 30 + 40) % 2 == 0, "blanc", parties={"corps"}, de="jaune")
    queue(v, S, "courte", "lavande")


# ================================================================== 10 Montagne
@espece
def marmotte(v):
    S = corps_singe(v, "caramel", "creme", corps=(6.8, 6, 8), haut=4, bras=(1.8, 2), tete=(7.4, 6.4, 6.4), pied="brun", large=0.8)
    v.tache((0, -3, S.zc - 1), (4.6, 4, 6), "creme", parties={"corps"})
    museau(v, S, r=(3.6, 2.6, 2.5), coul="creme", nl=2)
    v.box("tete", (-1, S.m.y + 0.5, S.m.z - 3.2), (1, S.m.y + 2.5, S.m.z - 1), "blanc")
    visage(v, S)
    oreilles(v, S, "ronde", "caramel", "brun", h=2.2)
    chaine(v, "queue", [(0, 8, 4, 2.4), (0, 14, 3, 2.2), (0, 18, 5, 1.2)], "brun")
    # bonnet et sifflet
    v.ell("tete", (0, S.T.y, S.T.z + 5), (6.6, 5.8, 3.4), "rouge", p=2.4)
    v.ell("tete", (0, S.T.y, S.T.z + 3.6), (7, 6.2, 1.2), "blanc", p=2.6)
    boule(v, "tete", (0, S.T.y, S.T.z + 9.5), 2.2, "blanc")
    v.box("corps", (-2, -5.5, S.zc + 1), (2, -3.5, S.zc + 4), "or")


@espece
def bouquetin(v):
    S = quad(v, "brunc", "creme", corps=(6.8, 9.5, 6.5), haut=9, rx=1.9, pied="encre", tete=(6.4, 6, 6), cou=4, avance=1.5, rcou=4.5)
    v.peindre(lambda x, y, z: z < 5 and z > 2, "creme", parties={f"patte{n}" for n in range(1, 5)})
    museau(v, S, r=(3.4, 3.6, 2.7), coul="creme", nl=2)
    visage(v, S, x=2, l=3, h=4)
    chaine(v, "tete", [(0, S.m.y + 2, S.m.z - 2, 1.6), (0, S.m.y + 2, S.m.z - 7, 0.6)], "creme")
    oreilles(v, S, "cote", "brunc", "peche", h=5)
    cornes(v, S, "bouquetin", "os", "chocolat", h=15)
    queue(v, S, "courte", "creme")
    # neige sur le dos, edelweiss
    v.peindre(lambda x, y, z: z > S.dos(y) - 2 - abs(math.sin(x * 1.4 + y)) and abs(x) < 6, "neige", parties={"corps"})
    fleur(v, "corps", (0, 4, S.dos(4) + 1.5), 2.4, "blanc")
    v.ell("corps", (0, 3, 0.6), (9, 11, 1.4), "gris", p=2.6)


@espece
def aigle(v):
    S = oiseau(v, "chocolat", None, corps=(7.5, 7.5, 9), haut=6, tete=(7, 6.8, 6.5), pat="jaune", avance=3)
    v.peindre(lambda x, y, z: True, "neige", parties={"tete"})
    for k in range(10):
        a = math.radians(k * 36)
        v.seg("tete", (math.cos(a) * 5, S.T.y + 1 + math.sin(a) * 5, S.T.z - 3), (math.cos(a) * 7.6, S.T.y + 1 + math.sin(a) * 7.6, S.T.z - 8), 2, 0.6, "neige")
    bec(v, S, "jaune", l=5, w=2.8, h=2.8, crochu=True)
    visage(v, S, iris="ambre", x=2, l=4, h=4, joue=False, dk=1)
    for s in G:
        v.seg("tete", (s * 1.6, S.T.y - 6.8, S.oeil + 0.5), (s * 6.5, S.T.y - 5.5, S.oeil + 2.6), 1, 1, "grisc")
    taches(v, "caramel", n=12, r=1.6, parties=("corps",), de="chocolat")
    ailes(v, S, ["chocolat", "caramel", "neige"], env=27, h=25, y=2, os="brun")
    eventail(v, S, ["neige", "grisc"], n=5, lg=12, ouvre=20, incl=-0.1, r=2.2)
    v.ell("corps", (0, 2, 0.8), (7, 6, 2.2), "gris", p=2.8, dessous=True)
    houppe(v, S, ["neige"], n=3, h=4, dy=5)


# ================================================================== 11 Désert
@espece
def fennec(v):
    S = quad(v, "sable", "creme", corps=(5.5, 8, 5.5), haut=7, rx=1.6, pied="creme", tete=(7.2, 6, 6))
    tete_peinte(v, S, (0.6, -0.4), (0.5, 0.45), "creme")
    museau(v, S, r=(2.8, 3, 2.2), coul="creme", nl=2)
    visage(v, S)
    for s in G:  # oreilles immenses
        v.voile("tete", [(s * 1.5, S.T.z + 3), (s * 9, S.T.z + 20), (s * 13, S.T.z + 14), (s * 7.6, S.T.z + 1)], S.T.y, 2, "sable")
        v.voile("tete", [(s * 3.5, S.T.z + 5), (s * 9, S.T.z + 16.5), (s * 11, S.T.z + 12.5), (s * 6.8, S.T.z + 4)], S.T.y - 1, 1, "peche")
    queue(v, S, "panache", "sable", "brun", lg=0.8)
    anneau(v, "corps", (0, -3.5, S.zc + 3.5), (5, 4), 1.2, "turq")
    v.voile("corps", [(-4, S.zc + 4), (4, S.zc + 4), (0, S.zc - 3)], -8.5, 1.5, "turq")
    v.box("corps", (-1, -9.5, S.zc + 1), (1, -8, S.zc + 3), "or")


@espece
def dromadaire(v):
    S = quad(v, "caramel", "sable", corps=(7.5, 11, 7), haut=12, rx=2, pied="brunc", tete=(5.8, 6.4, 5), cou=9, avance=6, rcou=3.6)
    v.ell("corps", (0, 4, S.zc + 7), (5, 5.5, 6.5), "caramel", p=2.1)
    museau(v, S, r=(4, 4.6, 3.2), coul="sable", nez=None)
    v.motif("tete", -2, int(S.m.z), ["n..n", ".nn."], {"n": "brun"})
    visage(v, S, x=2, l=3, h=4)
    oreilles(v, S, "ronde", "caramel", "peche", h=2)
    houppe(v, S, ["chocolat"], n=3, h=3)
    # selle, tapis et pompons
    v.peindre(lambda x, y, z: z > S.zc - 3 and -2 < y < 10, "rouge", parties={"corps"})
    v.peindre(lambda x, y, z: z > S.zc - 3 and int(y + 40) % 4 == 0, "or", parties={"corps"}, de="rouge")
    v.peindre(lambda x, y, z: S.zc - 3 < z < S.zc - 1, "turq", parties={"corps"}, de="rouge")
    v.ell("corps", (0, 4, S.zc + 14), (4, 4.5, 1.6), "chocolat", p=2.6)
    for s in G:
        for y in (-1, 4, 9):
            boule(v, "corps", (s * 7.8, y, S.zc - 4), 1.5, "or")
        v.ell("corps", (s * 8.5, 4, S.zc + 1), (2.2, 3.2, 3), "brunc", p=2.8)
    anneau(v, "tete", (0, S.T.y - 3, S.T.z - 0.5), (5.8, 3.4), 0.8, "rouge")
    queue(v, S, "tombante", "caramel", "chocolat")


@espece
def cobra(v):
    S = corps_serpent(v, "sable", "creme", tours=2, r=3.8, rayon=11, cou=17, tete=(6, 6.5, 4.8), motif="chocolat")
    z = S.T.z - 8
    v.ell("aileG", (6.2, -1.5, z), (6, 1.8, 9.5), "sable", p=2.2)
    v.ell("aileD", (-6.2, -1.5, z), (6, 1.8, 9.5), "sable", p=2.2)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.peindre(lambda x, y, d: ((abs(x) - 5) / 7) ** 2 + ((d - z) / 9.5) ** 2 > 0.72, "or", parties={n})
        v.ell(n, (s * 6, -3, z + 2), (2.8, 1.2, 3.2), "turq", p=2)
        v.ell(n, (s * 6, -3.8, z + 2), (1.4, 1.2, 1.7), "encre", p=2)
    v.peindre(lambda x, y, d: d > S.z1 + 2 and int(d) % 3 == 0 and y < -1, "or", parties={"corps"}, de="creme")
    visage(v, S, iris="rouge", x=2, l=4, h=4, joue=False, dk=1)
    for s in G:
        v.box("tete", (s * 2.5 - 0.5, S.T.y - 6.8, S.T.z - 5), (s * 2.5 + 0.5, S.T.y - 5.5, S.T.z - 1.5), "blanc")
    chaine(v, "tete", [(0, S.T.y - 6, S.T.z - 2, 0.8), (0, S.T.y - 11, S.T.z - 3, 0.7)], "rouge")
    for s in G:
        v.seg("tete", (0, S.T.y - 11, S.T.z - 3), (s * 2.5, S.T.y - 13.5, S.T.z - 2), 0.6, 0.6, "rouge")
    couronne(v, "tete", int(S.T.y), int(S.T.z + 4), 4, "turq")


# ================================================================== 12 Canyon
@espece
def tatou(v):
    S = quad(v, "peche", None, corps=(7.5, 10, 6.5), haut=3.5, rx=1.9, pied="brunc", tete=(5, 6, 4.6), avance=2.5, griffes="os")
    v.ell("corps", (0, 4, S.zc + 1), (8.6, 10.5, 7), "rouille", p=2.3)
    v.peindre(lambda x, y, z: z < S.zc - 3, "peche", parties={"corps"})
    v.peindre(lambda x, y, z: int(y + 40) % 4 == 0, "brunf", parties={"corps"}, de="rouille")
    v.peindre(lambda x, y, z: int(y + 40) % 4 == 2 and int(abs(x) + z) % 4 < 2, "caramel", parties={"corps"}, de="rouille")
    v.ell("tete", (0, S.T.y + 0.5, S.T.z + 2), (5.4, 5, 3.6), "rouille", p=2.4)
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1.5), (0, S.T.y - 10, S.T.z - 2), 2.6, 1.4, "peche")
    boule(v, "tete", (0, S.T.y - 10.5, S.T.z - 1.6), 1.3, "noir")
    visage(v, S, x=1, l=3, h=4, dk=-1)
    oreilles(v, S, "longue", "peche", "rose", h=6)
    chaine(v, "queue", [(0, 13, S.zc - 2, 2.4), (0, 20, S.zc - 4, 1.8), (0, 26, S.zc - 3, 0.8)], "rouille")
    anneaux(v, "brunf", pas=4, ep=1, de="rouille")
    for x, y, c in ((-3, 1, "gris"), (3, 6, "acier")):
        v.ell("corps", (x, y, S.zc + 8), (2.2, 2.2, 1.7), c, p=2.6)


@espece
def scorpion(v):
    S = crustace(v, "rouille", "brunf", corps=(8, 10, 5), haut=4, pince="cuivre", taille=1.05, dard="soufre")
    v.peindre(lambda x, y, z: int(y + 40) % 5 == 0, "brunf", parties={"corps"}, de="rouille")
    visage(v, S, x=2, l=3, h=4, joue=True, iris="noir")
    crete(v, "corps", [(s * 4, y, S.dos(y) - 1) for s in G for y in (0, 5, 10)], "cuivre", r=1.3, lg=2)
    boule(v, "queue", (0, S.yq - 3.5, S.zc + 20), 3, "cuivre")
    v.motif("tete", -2, int(S.T.z - 1), ["n..n", ".nn."], {"n": "noir"})


@espece
def condor(v):
    S = oiseau(v, "encre", None, corps=(8, 8, 9), haut=6, tete=(5.6, 6, 5.4), cou=3, avance=5, pat="gris", rcou=3)
    v.peindre(lambda x, y, z: True, "corail", parties={"tete"}, de="encre")
    for k in range(12):  # collerette de plumes
        a = math.radians(k * 30)
        v.seg("corps", (math.cos(a) * 3.5, -3 + math.sin(a) * 3, S.zc + 7.5), (math.cos(a) * 7.4, -3 + math.sin(a) * 6.4, S.zc + 8.5), 2.2, 1, "blanc")
    bec(v, S, "os", l=5, w=2.4, h=2.4, crochu=True)
    v.ell("tete", (0, S.T.y - 3, S.T.z + 5), (1.6, 3, 2.4), "rouge")
    visage(v, S, x=2, l=3, h=4, iris="ambre", joue=False)
    ailes(v, S, ["encre", "blanc", "ardoise"], env=31, h=26, y=2, os="encre")
    v.peindre(lambda x, y, z: abs(x) > 27, "rouille", parties={"aileG", "aileD"})
    eventail(v, S, ["encre", "ardoise"], n=5, lg=11, ouvre=18, incl=-0.15, r=2.2)
    # perché sur un rocher rayé du canyon
    v.ell("corps", (0, 2, 1.5), (8.5, 7, 3), "rouille", p=3, dessous=True)
    v.peindre(lambda x, y, z: z < 4.5 and int(z) % 2 == 0, "caramel", parties={"corps"}, de="rouille")
    anneau(v, "corps", (0, -1, S.zc + 4), (7.6, 7.4), 0.9, "turq")
    v.box("corps", (-2, -10.5, S.zc + 1), (2, -8, S.zc + 5), "turq")


# ================================================================== 13 Oasis
@espece
def flamant(v):
    S = oiseau(v, "rose", "rosec", corps=(6, 7.5, 5.5), haut=16, tete=(4.8, 5.2, 4.6), cou=11, avance=7, pat="corail", ecart=2.4, rp=0.8, rcou=1.9)
    v.seg("tete", (0, S.T.y - 4, S.T.z - 1), (0, S.T.y - 8, S.T.z - 1.5), 2.2, 2, "creme")
    v.seg("tete", (0, S.T.y - 8, S.T.z - 1.5), (0, S.T.y - 9.5, S.T.z - 5), 2, 0.8, "noir")
    visage(v, S, x=2, l=3, h=4, joue=False)
    ailes(v, S, ["rose", "corail", "rosef"], env=13, h=10, y=1, z=S.zc - 4, genre="pliee")
    eventail(v, S, ["corail", "rose"], n=5, lg=7, ouvre=24, incl=0.5)
    houppe(v, S, ["rosef", "corail"], n=3, h=4)
    v.ell("corps", (0, 1, 0.6), (9, 8, 0.9), "aqua")
    v.peindre(lambda x, y, z: z < 2 and int(math.hypot(x, y - 1)) % 4 == 0, "blanc", parties={"corps"}, de="aqua")


@espece
def gazelle(v):
    S = quad(v, "caramel", "neige", corps=(5.8, 9.5, 5.8), haut=12, rx=1.5, pied="encre", tete=(5.6, 5.6, 5.2), cou=6, avance=3, rcou=3.2)
    v.peindre(lambda x, y, z: abs(z - (S.zc - 1.5)) < 1.3, "brun", parties={"corps"})
    tete_peinte(v, S, (0.55, 0.1), (0.22, 0.7), "brun")
    museau(v, S, r=(2.8, 3.8, 2.4), coul="neige", nl=2)
    visage(v, S, x=2, l=3, h=5)
    oreilles(v, S, "cote", "caramel", "rosec", h=6)
    cornes(v, S, "bouquetin", "brunf", "gris", h=12)
    queue(v, S, "tombante", "caramel", "encre", lg=0.6)
    # collier de dattes et palme
    anneau(v, "tete", (0, S.T.y + 5.5, S.T.z - 9), (4.2, 4.2), 1, "or")
    for k in range(5):
        a = math.radians(200 + k * 35)
        v.ell("tete", (math.cos(a) * 4.8, S.T.y + 5.5 + math.sin(a) * 5, S.T.z - 11), (1.2, 1.2, 1.8), "rouille")
    for s in G:
        feuille(v, "tete", (s * 1, S.T.y + 2, S.T.z + 4.5), (s * 8, S.T.y + 5, S.T.z + 6), "vert", r=1.6)


@espece
def elephant(v):
    S = quad(v, "acier", None, corps=(10.5, 12, 9.5), haut=8, rx=3.6, pied="acierf", tete=(9.5, 8, 8.5), avance=3)
    v.peindre(lambda x, y, z: z < 2, "or", parties={f"patte{n}" for n in range(1, 5)})
    oreilles(v, S, "elephant", "acier", "rosec", h=8.5)
    visage(v, S, x=4, l=4, h=5, dk=1)
    trompe(v, S, "acier", r=3.4, anneau_c="acierf", bout="or", leve=True)
    defenses(v, S, "os", lg=8, haut=4, x=4.4)
    # tapis royal, palanquin et diadème
    v.peindre(lambda x, y, z: z > S.zc - 1 and -4 < y < 12, "turq", parties={"corps"})
    v.peindre(lambda x, y, z: z > S.zc - 1 and (int(y + 44) % 8 < 1 or z < S.zc + 1), "or", parties={"corps"}, de="turq")
    for s in G:
        for y in (-2, 4, 10):
            v.seg("corps", (s * 10.3, y, S.zc - 1), (s * 10.3, y, S.zc - 4), 1.2, 0.8, "or")
    z = S.zc + 9
    v.box("corps", (-6, -1, z), (6, 10, z + 3), "rouge")
    for x in (-5.5, 5.5):
        for y in (-0.5, 9.5):
            v.box("corps", (x - 0.7, y - 0.7, z), (x + 0.7, y + 0.7, z + 11), "or")
    for k in range(5):
        v.box("corps", (-7 + k * 1.4, -2 + k * 1.2, z + 11 + k), (7 - k * 1.4, 11 - k * 1.2, z + 12 + k), "violet" if k % 2 else "or")
    boule(v, "corps", (0, 4.5, z + 17), 1.6, "or")
    v.ell("tete", (0, S.T.y, S.T.z + 7), (7.5, 7, 2.6), "turq", p=2.4)
    v.box("tete", (-2, S.T.y - 8, S.T.z + 5.5), (2, S.T.y - 5, S.T.z + 9), "rouge")
    queue(v, S, "tombante", "acier", "acierf")


# ================================================================== 14 Steppe
@espece
def autruche(v):
    S = oiseau(v, "encre", None, corps=(8, 9, 7), haut=13, tete=(5, 5.2, 4.8), cou=12, avance=6, pat="peche", ecart=3.2, rp=1.2, rcou=2)
    v.peindre(lambda x, y, z: True, "peche", parties={"tete"}, de="encre")
    for k in range(9):
        a = math.radians(k * 40)
        v.seg("corps", (0, -3, S.zc + 4), (math.cos(a) * 5, -4 + math.sin(a) * 4, S.zc + 6.5), 2, 1, "blanc")
    v.ell("tete", (0, S.T.y - 5.5, S.T.z - 1), (3, 3.4, 1.4), "orange", p=2.6)
    visage(v, S, x=1, l=4, h=5)
    ailes(v, S, ["encre", "blanc"], env=13, h=12, y=2, z=S.zc - 3, genre="plumes")
    eventail(v, S, ["blanc", "grisc"], n=5, lg=10, ouvre=24, incl=0.6, r=2.6)
    houppe(v, S, ["brun"], n=3, h=4)
    lunettes(v, S, "cyan", "rouge")
    for s, q in ((1, "patte1"), (-1, "patte2")):
        v.box(q, (s * 3.2 - 2, -3.5, 0), (s * 3.2 + 2, 3, 2.5), "rouge")
        v.box(q, (s * 3.2 - 2, -3.5, 0), (s * 3.2 + 2, 3, 1), "blanc")


@espece
def cheval(v):
    S = quad(v, "brunc", None, corps=(7, 11.5, 7), haut=12, rx=2, pied="encre", tete=(6, 6.4, 6), cou=8, avance=4, rcou=4.6)
    v.peindre(lambda x, y, z: 2 < z < 6, "neige", parties={f"patte{n}" for n in range(1, 5)})
    museau(v, S, r=(3.8, 5, 3.3), coul="peche", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.4, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1.4), "brunf")
    tete_peinte(v, S, (0, 0.35), (0.22, 0.8), "neige")
    visage(v, S, x=2, l=3, h=5)
    oreilles(v, S, "droite", "brunc", "peche", h=5)
    for k in range(9):  # crinière au vent
        t = k / 8
        y, z = S.T.y - 2 + t * 9, S.T.z + 6 - t * 15
        chaine(v, "tete", [(0, y, z, 2.3), (3 + 2 * t, y + 4, z + 1.5, 2), (5 + 3 * t, y + 9, z + 2.5 + math.sin(k) * 1.5, 0.7)], "beurre" if k % 2 else "creme")
    q = [(0, S.yq - 1, S.zq + 1, 2), (2, S.yq + 6, S.zq + 4, 3), (5, S.yq + 14, S.zq + 2, 2.4), (7, S.yq + 20, S.zq + 4, 0.7)]
    chaine(v, "queue", q, "creme")
    v.peindre(lambda x, y, z: int(z * 0.8 + x + 40) % 4 == 0, "beurre", parties={"queue"})
    v.peindre(lambda x, y, z: z > S.zc + 2 and 0 < y < 9, "cielf", parties={"corps"})
    v.peindre(lambda x, y, z: z > S.zc + 2 and (0 < y < 1.5 or 7.5 < y < 9), "blanc", parties={"corps"}, de="cielf")


@espece
def bison(v):
    S = quad(v, "chocolat", None, corps=(9, 13, 8.5), haut=8, rx=2.6, pied="encre", tete=(9, 7.5, 8), avance=4, dy=0)
    v.ell("corps", (0, -3, S.zc + 4), (10, 9, 10), "brunf", p=2.2)
    # toison par grosses mèches
    for k in range(26):
        a = k * 2.4
        y = -9 + (k % 9) * 1.6
        x = math.cos(a) * 9
        v.seg("corps", (x * 0.8, y, S.zc + 4 + math.sin(a) * 6), (x * 1.08, y + 1.5, S.zc + 1 + math.sin(a) * 8), 2.4, 0.9, "brun" if k % 3 else "chocolat")
    v.ell("tete", (0, S.T.y + 1, S.T.z + 4.5), (8, 6.5, 5), "brun", p=2.2)
    museau(v, S, r=(5, 3.6, 3.4), coul="brunc", nl=4)
    visage(v, S, x=3, l=4, h=4, iris="ambre", joue=False, dk=-1)
    chaine(v, "tete", [(0, S.T.y - 5, S.T.z - 6, 3.4), (0, S.T.y - 5, S.T.z - 11, 2.2), (0, S.T.y - 5, S.T.z - 14, 0.8)], "brunf")
    cornes(v, S, "taureau", "encre", "os", h=10)
    chaine(v, "corps", [(0, -2, S.zc + 12, 1.6), (3, -2, S.zc + 17, 1.6), (-1, -2, S.zc + 19, 1.6), (3, -2, S.zc + 25, 0.8)], "soufre")
    v.motif("tete", -2, int(S.T.z + 6), [".jj.", "jj..", ".jj.", "jj.."], {"j": "soufre"})
    queue(v, S, "tombante", "chocolat", "brunf")


# ================================================================== 15 Taïga
@espece
def hermine(v):
    S = quad(v, "neige", None, corps=(4.8, 11, 4.8), haut=4.5, rx=1.5, tete=(6.6, 6, 5.6), cou=2, avance=1, rcou=4)
    museau(v, S, r=(2.9, 2.6, 2.1), coul="blanc", nez="rosef", nl=2)
    visage(v, S)
    oreilles(v, S, "ronde", "neige", "rosec", h=2.4)
    q = [(0, 13, S.zc, 2), (0, 19, S.zc + 1, 2.4), (0, 24, S.zc + 7, 2.4), (0, 24, S.zc + 14, 1.6)]
    chaine(v, "queue", q, "neige")
    v.peindre(lambda x, y, z: z > S.zc + 8, "encre", parties={"queue"})
    # écharpe tricotée et flocon
    anneau(v, "tete", (0, S.T.y + 2.5, S.T.z - 5.5), (5, 4.6), 1.5, "rouge")
    v.voile("tete", [(2, S.T.z - 5), (6, S.T.z - 5), (7, S.T.z - 14), (3, S.T.z - 14)], S.T.y - 3.5, 1.8, "rouge")
    v.peindre(lambda x, y, z: int(z) % 3 == 0 and y < S.T.y + 9, "blanc", parties={"tete"}, de="rouge")
    etoile(v, "tete", (0, S.T.y, S.T.z + 7.5), 2.8, "cyan")


@espece
def lynx(v):
    S = quad(v, "sable", "neige", corps=(6.8, 9.5, 6.5), haut=9, rx=2.2, pied="neige", tete=(8, 6.8, 6.8), avance=1)
    v.peindre(lambda x, y, z: True, "caramel+", de="sable")
    taches(v, "brun", n=18, r=1.2, parties=("corps",), de="caramel+")
    for s in G:
        chaine(v, "tete", [(s * 6, S.T.y, S.T.z - 1, 3), (s * 10, S.T.y + 1, S.T.z - 5, 2.2), (s * 11, S.T.y + 1, S.T.z - 9, 0.7)], "neige")
    museau(v, S, r=(3.8, 2.8, 2.6), coul="neige", nez="rosef")
    visage(v, S, iris="vert", x=2, l=4, h=5)
    oreilles(v, S, "pointe", "caramel+", "brun", h=7)
    for s in G:
        v.seg("tete", (s * 7.3, S.T.y + 1, S.T.z + 13), (s * 8.4, S.T.y + 1, S.T.z + 19), 1.2, 0.5, "encre")
    queue(v, S, "courte", "caramel+", lg=0.8)
    v.peindre(lambda x, y, z: y > S.yq + 2, "encre", parties={"queue"})
    # petit sapin posé sur le dos, sous la neige
    y = 5
    v.seg("corps", (0, y, S.zc + 5), (0, y, S.zc + 9), 1.1, 1.1, "chocolat")
    for k in range(4):
        v.seg("corps", (0, y, S.zc + 8 + k * 2.6), (0, y, S.zc + 11.5 + k * 2.6), 4.6 - k, 1.2 - k * 0.2, "vertf" if k < 3 else "neige")


@espece
def elan(v):
    S = quad(v, "chocolat", None, corps=(8.5, 11, 8), haut=13, rx=2.2, pied="encre", pattec="os", tete=(6.8, 6.6, 6.5), cou=5, avance=4, rcou=5.5)
    v.ell("corps", (0, -3, S.zc + 3), (7.5, 6.5, 8), "brun", p=2.2)
    y0 = S.T.y - 6
    v.ell("tete", (0, y0 - 2, S.T.z - 2), (4.8, 6, 4), "brunc", p=2.5)
    for s in G:
        v.box("tete", (s * 2 - 0.7, y0 - 8.4, S.T.z - 1.5), (s * 2 + 0.7, y0 - 6.5, S.T.z), "noir")
    S.m = type("M", (), dict(x=0, y=y0 - 8, z=S.T.z - 2))()
    visage(v, S, x=3, l=3, h=5, joue=True)
    oreilles(v, S, "cote", "chocolat", "peche", h=5)
    cornes(v, S, "palmes", "os", "caramel", h=13)
    chaine(v, "tete", [(0, S.T.y - 1, S.T.z - 6, 2), (0, S.T.y - 1, S.T.z - 13, 1)], "brunf")
    # lanternes et mousse accrochées aux bois
    for s in G:
        x = s * 15
        v.seg("tete", (x, S.T.y + 1, S.T.z + 5), (x, S.T.y + 1, S.T.z + 1), 0.6, 0.6, "encre")
        v.ell("tete", (x, S.T.y + 1, S.T.z - 1), (2, 2, 2.4), "soufre", p=3)
        v.tache((s * 13, S.T.y + 1, S.T.z + 8), (4, 3, 1.6), "mousse", parties={"tete"})
    v.peindre(lambda x, y, z: z > S.dos(y) - 1.5 and y > 0, "neige", parties={"corps"})
    queue(v, S, "courte", "os", lg=0.8)


# ================================================================== 16 Toundra
@espece
def renard_polaire(v):
    S = quad(v, "neige", None, corps=(6.4, 9, 6), haut=6.5, rx=1.8, pied="lavande", tete=(8, 6.6, 6.4))
    museau(v, S, r=(3, 3.4, 2.3), coul="blanc", nl=2)
    visage(v, S, iris="cielf", x=2, l=4, h=5)
    oreilles(v, S, "pointe", "neige", "lavande", h=6)
    for s in G:
        for z in (0, -3):
            v.seg("tete", (s * 6, S.T.y + 1, S.T.z - 1 + z), (s * 11, S.T.y + 2, S.T.z - 3 + z), 2.4, 0.5, "neige")
    queue(v, S, "panache", "neige", "lavande", lg=1.05)
    anneau(v, "corps", (0, -4, S.zc + 4), (5.6, 4.4), 1.1, "violet")
    etoile(v, "corps", (0, -9, S.zc + 1.5), 2.2, "cyan")
    fleur(v, "tete", (5, S.T.y - 1, S.T.z + 6), 1.9, "lavande", "soufre")


@espece
def harfang(v):
    S = oiseau(v, "neige", None, corps=(8, 7.5, 8.5), haut=4, tete=(9, 7.5, 7.5), avance=2, pat="encre")
    for z in range(int(S.zc - 5), int(S.zc + 6), 4):
        for x in ((-4, 0, 4) if z % 8 < 4 else (-2, 2)):
            v.motif("corps", x - 1, z, ["g.g", ".g."], {"g": "gris"})
    bec(v, S, "encre", l=2, w=1.8, h=1.8, crochu=True)
    visage(v, S, iris="soufre", x=2, l=5, h=5, joue=True, bord="grisc")
    taches(v, "gris", n=8, r=1, parties=("tete",), de="neige")
    ailes(v, S, ["neige", "grisc", "gris"], env=19, h=20, y=2, os="blanc")
    eventail(v, S, ["neige", "grisc"], n=3, lg=7, ouvre=26, incl=-0.2, r=2)
    aigrettes(v, S, "neige", h=4)
    v.motif("tete", -2, int(S.T.z + 6), ["c..c", ".cc.", "c..c"], {"c": "cyan"})


@espece
def boeuf_musque(v):
    S = quad(v, "brun", None, corps=(9.5, 12.5, 9), haut=6, rx=2.4, pied="os", tete=(8, 7, 7), avance=3)
    # longue toison jusqu'aux genoux
    for k in range(22):
        s = 1 if k % 2 else -1
        y = -8 + (k // 2) * 2.1
        v.seg("corps", (s * 7.5, y, S.zc + 1), (s * 9.6, y, 4 + (k * 7 % 4)), 2.5, 1.2, ("brun", "chocolat", "brunf")[k % 3])
    v.peindre(lambda x, y, z: z > S.dos(y) - 2.2, "caramel", parties={"corps"})
    museau(v, S, r=(4.6, 3.2, 3), coul="os", nl=3)
    visage(v, S, x=3, l=3, h=4)
    v.ell("tete", (0, S.T.y - 1, S.T.z + 6), (6, 5, 2.8), "os", p=2.5)
    for s in G:
        chaine(v, "tete", [(s * 4, S.T.y - 1, S.T.z + 6, 2.8), (s * 10, S.T.y - 1, S.T.z + 1, 2.4), (s * 12, S.T.y - 3, S.T.z - 3, 1.8), (s * 13.5, S.T.y - 4, S.T.z + 2, 0.6)], "os")
    v.peindre(lambda x, y, z: abs(x) > 11.5, "encre", parties={"tete"}, de="os")
    semis(v, ("caramel",), ("blanc", "cielc"), seuil=26, parties={"corps"})
    for x, y, h in ((0, 0, 11), (4, 5, 8), (-4, 6, 9)):
        cristal(v, "corps", (x, y, S.dos(y) - 2), (x * 1.6, y + 2, S.dos(y) + h), 2.4, "lavande", "blanc")
    queue(v, S, "courte", "brunf", lg=0.7)


# ================================================================== 17 Banquise
@espece
def pingouin(v):
    S = oiseau(v, "encre", "neige", corps=(7.2, 6.5, 9), haut=1.5, tete=(7.4, 6.6, 6.4), avance=2, pat="orange", palme=True)
    tete_peinte(v, S, (0.45, -0.1), (0.5, 0.6), "neige")
    tete_peinte(v, S, (0, -0.5), (0.7, 0.42), "neige")
    bec(v, S, "orange", l=3, w=1.8, h=1.5)
    visage(v, S)
    for s in G:
        v.tache((s * 6, -2, S.zc + 7), (3, 4, 2.4), "ambre", parties={"corps"}, de="encre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        chaine(v, n, [(s * 7, 1, S.zc + 4, 1.9), (s * 11, 1, S.zc - 2, 1.8), (s * 13, 0, S.zc - 6, 0.8)], "encre")
    y = -5.8
    for s in G:
        v.voile("corps", [(0, S.zc + 6.5), (s * 4, S.zc + 9), (s * 4, S.zc + 4)], y - 1.5, 2, "rouge")
    v.box("corps", (-1, y - 2.4, S.zc + 5.5), (1, y, S.zc + 7.5), "rougef")
    v.ell("queue", (0, 8, 3), (2.4, 2.5, 1.4), "encre")
    # haut-de-forme
    z = S.T.z + 5.6
    v.ell("tete", (0, S.T.y, z), (5.6, 5.2, 0.9), "ardoise", p=2.4)
    v.box("tete", (-3.5, S.T.y - 3.5, z), (3.5, S.T.y + 3.5, z + 6), "ardoise")
    v.box("tete", (-3.6, S.T.y - 3.6, z + 1), (3.6, S.T.y + 3.6, z + 2.6), "rouge")


@espece
def phoque(v):
    v.ell("corps", (0, 5, 7), (7.5, 11, 6.5), "grisc", p=2.3)
    chaine(v, "corps", [(0, -1, 8, 6), (0, -5, 13, 5)], "grisc")
    v.tache((0, -8, 7), (5.5, 5, 6), "neige", parties={"corps"})
    taches(v, "gris", n=10, r=1.6, parties=("corps",), de="grisc")
    v.ell("tete", (0, -7, 18), (7.4, 6.6, 6.2), "grisc", p=2.4)
    S = type("S", (), {})()
    S.T, S.r, S.c = type("T", (), dict(x=0, y=-7, z=18))(), (7.4, 6.6, 6.2), "grisc"
    museau(v, S, r=(3.8, 2.4, 2.4), coul="neige", nl=2)
    for s in G:
        v.seg("tete", (s * 3.4, S.m.y + 1, S.m.z), (s * 8, S.m.y + 1, S.m.z - 1), 0.6, 0.5, "blanc")
    visage(v, S, x=2, l=5, h=5)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.voile(n, [(s * 5, 7), (s * 12, 3), (s * 15, 0), (s * 9, 0), (s * 5, 3)], -3, 5, "gris")
    for s in G:
        v.seg("queue", (0, 14, 5), (s * 6, 21, 3.5), 2.6, 1.6, "gris")
    # ballon en équilibre
    boule(v, "tete", (0, -9, 28.5), 5, "rouge")
    v.peindre(lambda x, y, z: z > 23.6 and int(math.degrees(math.atan2(y + 9, x)) / 60 + 12) % 2 == 0, "blanc", parties={"tete"}, de="rouge")
    v.peindre(lambda x, y, z: z > 32.4, "jaune", parties={"tete"})


@espece
def ours_polaire(v):
    S = quad(v, "neige", None, corps=(9.5, 12.5, 9), haut=8, rx=3.4, tete=(8.8, 7.6, 7.4), avance=3, griffes="ardoise")
    museau(v, S, r=(4.4, 4, 3), coul="blanc", nl=4)
    visage(v, S, x=3, l=4, h=5, iris="cielf")
    oreilles(v, S, "ronde", "neige", "cielc", h=2.8)
    # armure de glace : épaulières, crinière de stalactites, collier
    for x, y, h in ((0, -2, 11), (0, 4, 9), (0, 9, 7), (4, 1, 7), (-4, 1, 7), (4, 7, 5), (-4, 7, 5)):
        cristal(v, "corps", (x, y, S.dos(y) - 2), (x * 2, y + 4, S.dos(y) + h), 2.3, "cyan" if x else "glace", "blanc")
    anneau(v, "corps", (0, -6, S.zc + 4), (8.4, 5.4), 1.5, "cielf")
    for k in range(6):
        a = math.radians(195 + k * 30)
        cristal(v, "corps", (math.cos(a) * 8, -6 + math.sin(a) * 5.5, S.zc + 4), (math.cos(a) * 10, -6 + math.sin(a) * 7.5, S.zc - 3), 1.5, "glace", "cyan")
    v.box("corps", (-2, -14, S.zc), (2, -11.5, S.zc + 5), "cyan")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 4 <= z < 6, "cielf", parties={f"patte{n}"})
    couronne(v, "tete", int(S.T.y), int(S.T.z + 6), 4, "cyan")
    v.peindre(lambda x, y, z: True, "glace", parties={"tete"}, de="or")
    queue(v, S, "pompon", "neige", lg=0.9)


# ================================================================== 18 Grotte
@espece
def chauve_souris(v):
    S = oiseau(v, "prune", None, corps=(5.8, 5.5, 6), haut=3, tete=(8, 7, 7), avance=1, pat="encre", ecart=2.4)
    v.peindre(lambda x, y, z: True, "violetf", de="prune")
    v.tache((0, -4, S.zc), (4, 4, 4.5), "lavande", parties={"corps"})
    visage(v, S, iris="soufre", x=2, l=4, h=5)
    v.box("tete", (-1, S.T.y - 8, S.T.z - 1), (1, S.T.y - 6, S.T.z + 0.5), "rose")
    v.motif("tete", -3, int(S.T.z - 2.5), ["nnnnnn", ".bnnb."], {"n": "encre", "b": "blanc"})
    oreilles(v, S, "pointe", "violetf", "rose", h=9)
    ailes(v, S, ["violet", "violetf", "indigo"], env=20, h=20, y=2, genre="cuir", os="encre", griffe="os")


@espece
def salamandre(v):
    S = lezard(v, "encre", None, corps=(5.4, 11, 4.4), haut=3, tete=(7.4, 6.8, 5.2), pied="encre", queue2="soufre")
    taches(v, "soufre", n=16, r=2, parties=("corps", "tete"), de="encre", graine=8)
    v.motif("tete", -4, int(S.T.z - 1), ["n......n", ".nnnnnn."], {"n": "ambre"})
    for s in G:
        boule(v, "tete", (s * 4.5, S.T.y - 2, S.T.z + 3.6), 3, "encre")
    visage(v, S, x=2, l=5, h=5, iris="soufre", dk=2, joue=False)
    # petite lanterne portée au bout de la queue
    b = S.yq + 19
    v.seg("queue", (0, b, S.zq - 1), (0, b + 1, S.zq + 6), 1, 0.8, "encre")
    v.seg("queue", (0, b + 1, S.zq + 6), (0, b - 3, S.zq + 8), 0.8, 0.8, "encre")
    v.box("queue", (-2.5, b - 5.5, S.zq + 6), (2.5, b - 0.5, S.zq + 7), "or")
    v.ell("queue", (0, b - 3, S.zq + 3.4), (2.6, 2.6, 3), "soufre", p=3)
    v.box("queue", (-2, b - 5, S.zq), (2, b - 1, S.zq + 1), "or")


@espece
def araignee(v):
    S = arachnide(v, "violetf", "magenta", corps=(7.5, 7, 6.2), abdomen=(9, 9.5, 8.5), haut=9, bout="rose", r=1.8, large=19)
    v.peindre(lambda x, y, z: True, "encre", parties={"corps"}, de="violetf")
    a = S.abd
    # sablier et motif lumineux sur l'abdomen
    v.peindre(lambda x, y, z: z > a[2] and abs(x) < 1 + abs(y - a[1]) * 0.6 and abs(y - a[1]) < 7, "magenta", parties={"corps"})
    v.peindre(lambda x, y, z: z > a[2] and abs(x) < abs(y - a[1]) * 0.6 - 1.2 and abs(y - a[1]) < 5.6, "soufre", parties={"corps"})
    taches(v, "violet", n=14, r=1.3, parties=("corps",), de="encre")
    oeil(v, 1, int(S.T.z + 4), l=5, h=5, iris="rose")
    for s in G:
        for x, z, r in ((6, 4, 1.6), (4, 6, 1.4)):
            boule(v, "tete", (s * x, S.T.y - 4.4, S.T.z + z), r, "rose")
            v.tache((s * x, S.T.y - 6, S.T.z + z), (0.9, 1, 0.9), "noir", parties={"tete"}, de="rose")
        chaine(v, "tete", [(s * 2.4, S.T.y - 6, S.T.z - 3, 1.7), (s * 2.6, S.T.y - 8, S.T.z - 6, 0.6)], "blanc")
    joues(v, 5, int(S.T.z - 1))
    couronne(v, "tete", int(S.T.y + 1), int(S.T.z + 5), 4, "magenta")
    chaine(v, "queue", [(0, S.yq - 2, S.zq, 2), (0, S.yq + 2, S.zq - 1, 1)], "magenta")
    # manteau de velours : franges
    for k in range(12):
        t = math.tau * k / 12
        v.seg("corps", (math.cos(t) * 6, a[1] + math.sin(t) * 6.5, a[2] + 6), (math.cos(t) * 9.5, a[1] + math.sin(t) * 10, a[2] + 6.5), 1.7, 0.7, "violet")


# ================================================================== 19 Caverne de cristal
@espece
def escargot_gemme(v):
    S = corps_escargot(v, "lavande", "turq", "cyan", r=8.5, yeux="blanc", ventre="violet")
    q = S.q
    for k in range(9):
        a = math.radians(-20 + k * 27)
        cristal(v, "corps", (0, q[1] + math.cos(a) * 6.5, q[2] + math.sin(a) * 6.5), (0, q[1] + math.cos(a) * (11 + (k % 2) * 3), q[2] + math.sin(a) * (11 + (k % 2) * 3)), 2.2,
                ("cyan", "violet", "rose")[k % 3], "blanc")
    for s in G:
        cristal(v, "corps", (s * 4, q[1], q[2] + 1), (s * 9, q[1] + 1, q[2] + 4), 2.2, "rose", "blanc")


@espece
def tortue_cristal(v):
    S = tortue(v, "turqf", "indigo", "or", corps=(11, 12, 6.5), haut=5, tete=(7, 6.6, 6), pied="turqf")
    v.peindre(lambda x, y, z: True, "ardoise", parties={"corps"}, de="indigo")
    couls = ("cyan", "violet", "magenta", "aurore", "rose")
    n = 0
    for y in (-4, 2, 8, 13):
        for x in (-7.5, -3, 2.5, 7):
            h = 12 - abs(x) * 0.7 - abs(y - 4) * 0.45
            z = S.dos(y) - 1 - x * x * 0.05
            cristal(v, "corps", (x, y, z - 1), (x * 1.7, y + (y - 4) * 0.35, z + h), 2.6, couls[n % 5], "blanc")
            n += 1
    semis(v, ("ardoise",), ("cyan", "violet", "blanc"), seuil=14, parties={"corps"})
    visage(v, S, x=2, l=4, h=5, iris="cyan")
    v.motif("tete", -3, int(S.T.z - 2.5), ["n....n", ".nnnn."], {"n": "noir"})
    v.box("tete", (-1.5, S.T.y - 7, S.T.z + 4), (1.5, S.T.y - 5, S.T.z + 7), "magenta")
    cornes(v, S, "cristal", "cyan", "blanc", h=6)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 2 <= z < 3.4, "or", parties={f"patte{n}"})


# ================================================================== 20 Volcan
@espece
def gecko_lave(v):
    S = lezard(v, "cendre", "braise", corps=(5.6, 10.5, 4.6), haut=3, tete=(7.6, 6.6, 5.6), pied="cendre", queue_lg=0.9)
    v.peindre(lambda x, y, z: (int(x * 1.3 + y * 0.8 + 100) % 7 == 0 or int(y - x * 0.7 + 100) % 8 == 0) and z > S.zc - 1, "soufre", parties={"corps", "tete"}, de="cendre")
    anneaux(v, "braise", pas=5, ep=2, de="cendre")
    v.motif("tete", -4, int(S.T.z - 1.5), ["s......s", ".ssssss."], {"s": "soufre"})
    visage(v, S, x=2, l=5, h=5, iris="soufre", joue=False, dk=1)
    crete(v, "corps", [(y, S.dos(y)) for y in (-3, 1, 5, 9)], "braise", "soufre", r=1.6, lg=4)
    flamme(v, "queue", (0, S.yq + 17, S.zq), 2.6)
    flamme(v, "tete", (0, S.T.y + 1, S.T.z + 5.6), 2)


@espece
def sanglier_braise(v):
    S = quad(v, "cendre", None, corps=(8, 11.5, 7.8), haut=6, rx=2.2, pied="braise", tete=(7.4, 7.4, 6.8), avance=3)
    v.peindre(lambda x, y, z: (int(x * 1.2 + y + 100) % 9 == 0 or int(z * 1.2 - y * 0.7 + 100) % 9 == 0), "braise", parties={"corps"}, de="cendre")
    v.ell("tete", (0, S.T.y - 7, S.T.z - 2.5), (4, 4.5, 3.4), "rouille", p=2.6)
    v.ell("tete", (0, S.T.y - 11.5, S.T.z - 2.2), (3.2, 1.2, 2.6), "braise", p=2.6)
    for s in G:
        v.box("tete", (s * 1.3 - 0.5, S.T.y - 13, S.T.z - 2.6), (s * 1.3 + 0.5, S.T.y - 11, S.T.z - 1), "cendre")
        chaine(v, "tete", [(s * 3.6, S.T.y - 8, S.T.z - 4.5, 1.6), (s * 6.6, S.T.y - 10, S.T.z - 3, 1.4), (s * 7, S.T.y - 10.5, S.T.z + 2, 0.5)], "blanc")
    visage(v, S, x=2, l=4, h=4, iris="soufre", joue=False, dk=1)
    oreilles(v, S, "pointe", "cendre", "braise", h=5)
    for k in range(9):  # crinière de feu
        t = k / 8
        y = S.T.y + t * 20
        z = S.T.z + 6 if t < 0.3 else S.dos(y)
        p = "tete" if t < 0.3 else "corps"
        h = 9 - abs(t - 0.35) * 8
        for dh, c, r in ((h * 0.55, "lave", 2.6), (h * 0.85, "braise", 1.9), (h * 1.15, "soufre", 1.1)):
            v.seg(p, (0, y, z - 1), (0, y + 3, z + dh), r, 0.5, c)
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.4), (0, S.yq + 5, S.zq + 3, 1.1)], "cendre")
    flamme(v, "queue", (0, S.yq + 6, S.zq + 4), 1.8)


# ================================================================== 21 Vallée des fleurs
@espece
def papillon(v):
    chaine(v, "corps", [(0, 6, 8, 2), (0, 2, 12, 3), (0, -1, 16, 3)], "violet")
    v.peindre(lambda x, y, z: int(z) % 4 < 2, "lavande", parties={"corps"}, de="violet")
    v.ell("tete", (0, -3, 21.5), (6.2, 5.6, 5.6), "violet", p=2.4)
    S = type("S", (), {})()
    S.T, S.r, S.corps, S.zc = type("T", (), dict(x=0, y=-3, z=21.5))(), (6.2, 5.6, 5.6), (3, 3, 6), 14
    visage(v, S, x=1, l=4, h=5)
    antennes(v, S, "violetf", "soufre", h=7)
    ailes(v, S, ["rosef", "rose", "rosec", "soufre"], env=21, h=25, z=6, y=2, genre="papillon", x0=1.5)
    for n, s in enumerate((1, -1, 1, -1), 1):
        v.seg(f"patte{n}", (s * 2, 0 if n < 3 else 5, 9), (s * 3.5, -2 if n < 3 else 6, 4), 0.8, 0.7, "violetf")
    v.ell("queue", (0, 7.5, 6), (1.6, 1.6, 2), "violetf")


@espece
def colibri(v):
    S = oiseau(v, "emeraude", "neige", corps=(5.2, 5.5, 6.5), haut=5, tete=(6.8, 6, 6), pat="encre", ecart=2, avance=2)
    v.tache((0, -4, S.zc + 4), (5, 3.5, 3.5), "magenta", parties={"corps"})
    v.seg("tete", (0, S.T.y - 5, S.T.z - 0.5), (0, S.T.y - 17, S.T.z + 0.5), 1.3, 0.6, "encre")
    visage(v, S)
    ailes(v, S, ["emeraude", "turq", "aqua"], env=18, h=18, y=2, z=S.zc - 1)
    eventail(v, S, ["turq", "magenta"], n=3, lg=11, ouvre=20, incl=-0.5, r=1.8)
    houppe(v, S, ["magenta", "turq"], n=3, h=4)
    # fleur-trompette au bout du bec
    y, z = S.T.y - 18, S.T.z + 0.5
    v.seg("tete", (0, y + 2, z), (0, y - 3, z), 1.2, 3, "rose")
    for k in range(6):
        a = k * math.tau / 6
        boule(v, "tete", (math.cos(a) * 3.4, y - 3.5, z + math.sin(a) * 3.4), 1.7, "rosec")
    boule(v, "tete", (0, y - 4.4, z), 1.4, "jaune")


@espece
def paon(v):
    S = oiseau(v, "paon", None, corps=(7, 7.5, 7), haut=7, tete=(5.6, 5.4, 5.2), cou=6, avance=5, pat="orange", rcou=2.8)
    v.peindre(lambda x, y, z: y < -1, "cielf", parties={"corps"})
    bec(v, S, "jaune", l=3, w=1.7, h=1.6)
    visage(v, S, x=1, l=4, h=4)
    for k in range(5):
        x = (k - 2) * 2.4
        v.seg("tete", (x * 0.3, S.T.y, S.T.z + 4), (x, S.T.y + 1, S.T.z + 10), 0.7, 0.6, "turq")
        boule(v, "tete", (x, S.T.y + 1, S.T.z + 11), 1.5, ("rose", "soufre", "magenta", "soufre", "rose")[k])
    ailes(v, S, ["paon", "turq"], env=11, h=9, y=2, z=S.zc - 4, genre="pliee")
    # roue : trois rangs de plumes terminées par des fleurs
    c = (0, 9, S.zc - 1)
    petales = ("rose", "soufre", "corail", "lavande", "blanc", "magenta")
    n = 0
    for rang, (R, nb, coul) in enumerate(((27, 11, "emeraude"), (20, 9, "turq"), (13, 7, "vert"))):
        for k in range(nb):
            a = math.radians(-8 + 196 * k / (nb - 1))
            f = (math.cos(a) * R, c[1] + 2 - rang * 1.6, c[2] + math.sin(a) * R)
            v.seg("queue", (c[0], c[1], c[2]), f, 1.4, 1.9, coul)
            fleur(v, "queue", (f[0], f[1] - 0.6, f[2]), 2.5, petales[n % 6], "cyan" if petales[n % 6] != "blanc" else "jaune", plan="y")
            n += 1


# ================================================================== 22 Cerisiers
@espece
def shiba(v):
    S = quad(v, "ambre", "creme", corps=(6.6, 9, 6.4), haut=6.5, rx=2, pied="creme", tete=(8.4, 6.8, 6.8))
    v.peindre(lambda x, y, z: True, "caramel+", de="ambre")
    tete_peinte(v, S, (0.62, -0.38), (0.55, 0.5), "creme")
    tete_peinte(v, S, (0.38, 0.62), (0.15, 0.14), "creme")
    museau(v, S, r=(3.4, 3, 2.5), coul="creme", nl=2)
    visage(v, S)
    oreilles(v, S, "pointe", "caramel+", "rosec", h=5)
    queue(v, S, "roulee", "caramel+", "creme")
    # bandana rose et mochi sur la tête
    anneau(v, "corps", (0, -4, S.zc + 4.5), (5.8, 4.4), 1.4, "rosef")
    v.voile("corps", [(-4.5, S.zc + 4.5), (4.5, S.zc + 4.5), (0, S.zc - 3)], -9.5, 1.6, "rosef")
    fleur(v, "corps", (0, -10.5, S.zc + 2), 1.4, "rosec", plan="y")
    v.ell("tete", (0, S.T.y - 1, S.T.z + 7.5), (3.6, 3.4, 2.4), "rosec", p=2.3)
    feuille(v, "tete", (0, S.T.y - 1, S.T.z + 9.5), (3, S.T.y - 1, S.T.z + 11), "vert", r=1.3)


@espece
def koi(v):
    S = poisson(v, "neige", None, corps=(6, 11, 7), z=11, nageoire="rosec", queuec="corail", caudale=11, dorsale=5, aile=11)
    for q in ((0, 6, 16), (-4, 0, 14), (4, -8, 16), (0, 11, 9), (3, 1, 6)):
        v.tache(q, (4.6, 3.8, 4.4), "corail", parties={"corps", "tete"}, de="neige")
    v.tache((0, -9, 18), (2.6, 2.6, 3), "encre", parties={"tete"})
    yeux_cote(v, S, r=2.8)
    v.ell("tete", (0, S.T.y - 6.6, S.T.z - 1), (2.4, 1.6, 1.8), "rosec")
    v.box("tete", (-1, S.T.y - 8.6, S.T.z - 1.5), (1, S.T.y - 7, S.T.z - 0.5), "rosef")
    for s in G:
        chaine(v, "tete", [(s * 2.4, S.T.y - 6, S.T.z - 2, 0.8), (s * 4, S.T.y - 8.5, S.T.z - 5, 0.6)], "ambre")
        joues_cote = (s * 4.5, S.T.y - 4.8, S.T.z - 1.6)
        v.tache(joues_cote, (1.7, 1.7, 1.2), "joue", parties={"tete"})
    for x, y, z in ((9, -8, 21), (-10, 4, 20), (8, 12, 3)):
        fleur(v, "corps", (x, y, z), 1.7, "rosec", "rose")


@espece
def grue(v):
    S = oiseau(v, "neige", None, corps=(6.5, 8.5, 6.5), haut=17, tete=(5, 5.4, 4.8), cou=14, avance=6, pat="encre", ecart=2.6, rp=0.8, rcou=2.2)
    v.peindre(lambda x, y, z: z < S.T.z - 3 and z > S.zc + 6, "encre", parties={"tete"})
    v.tache((0, S.T.y, S.T.z + 5), (4, 4, 3), "rouge", parties={"tete"})
    v.seg("tete", (0, S.T.y - 4.4, S.T.z - 0.5), (0, S.T.y - 14, S.T.z - 1), 1.7, 0.6, "olive")
    visage(v, S, x=1, l=4, h=4)
    ailes(v, S, ["neige", "rosec", "encre"], env=26, h=22, y=2, os="blanc")
    for k in range(5):
        x = (k - 2) * 2.4
        chaine(v, "queue", [(x * 0.4, 9, S.zc, 2), (x, 15, S.zc + 1, 2), (x * 1.6, 20, S.zc - 5, 0.8)], "encre")
    # kimono de pétales et soleil levant
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for t, u in ((0.35, 0.72), (0.55, 0.52), (0.25, 0.4)):
            fleur(v, n, (s * (5 + t * 26), 1, S.zc - 2 + u * 22), 2, "rose", "soufre", plan="y")
    aureole(v, "corps", (0, 6, S.zc + 14), 10, 1.2, "corail")
    anneau(v, "corps", (0, 0, S.zc + 4.5), (5.2, 6), 0.9, "corail")


# ================================================================== 23 Champignons géants
@espece
def escargot(v):
    S = corps_escargot(v, "sable", "rouge", "rougef", r=8, ventre="creme")
    q = S.q
    v.forme("corps", (-12, q[1] - 12, q[2]), (12, q[1] + 12, q[2] + 14),
            lambda x, y, z: z > q[2] + 5 and (x / 10.5) ** 2 + ((y - q[1]) / 11) ** 2 + ((z - q[2] - 5) / 7.5) ** 2 <= 1, "rouge")
    for k in range(8):
        a = k * 2.4
        e = 0.25 + 0.085 * k
        v.tache((math.cos(a) * 10.5 * e, q[1] + math.sin(a) * 11 * e, q[2] + 5 + 7.5 * math.sqrt(1 - e * e)), (2, 2, 2), "blanc", parties={"corps"}, de="rouge")


@espece
def champi(v):
    v.ell("corps", (0, 1, 9), (6.5, 6, 8), "creme", p=2.5)
    S = type("S", (), {})()
    S.T, S.r, S.c = type("T", (), dict(x=0, y=1, z=10))(), (6.5, 6, 8), "creme"
    k = 13
    oeil(v, 1, k, partie="corps", l=4, h=5)
    joues(v, 4, k - 5, partie="corps")
    v.motif("corps", -2, k - 5, ["n..n", ".nn."], {"n": "noir"})
    v.forme("tete", (-14, -13, 14), (14, 15, 32), lambda x, y, z: z > 14.5 and (x / 13) ** 2 + ((y - 1) / 13) ** 2 + ((z - 15) / 13) ** 2 <= 1, "magenta")
    v.peindre(lambda x, y, z: True, "rosef", parties={"tete"}, de="magenta")
    v.peindre(lambda x, y, z: z < 16, "creme", parties={"tete"})
    for j in range(14):
        a = j * 2.4
        e = 0.12 + 0.062 * j
        v.tache((math.cos(a) * 13 * e, 1 - math.sin(a) * 13 * e, 15 + 13 * math.sqrt(max(0, 1 - e * e))), (2.3, 2.3, 2.3), "rosec", parties={"tete"}, de="rosef")
    for n, (s, y) in enumerate(((1, -2), (-1, -2), (1, 4), (-1, 4)), 1):
        v.ell(f"patte{n}", (s * 3.6, y, 1.6), (2.2, 2.6, 1.9), "brunc", p=2.6)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        chaine(v, n, [(s * 6, 0, 8, 1.6), (s * 10, -2, 7, 1.6)], "creme")
    champignon(v, "tete", (5, 3, 26), 3, 2.6, chapeau="turq", point="blanc")


@espece
def crapaud(v):
    v.ell("corps", (0, 3, 10), (12, 11, 9), "mousse", p=2.3)
    v.tache((0, -7, 7), (9, 6, 7), "vertc", parties={"corps"})
    v.ell("tete", (0, -5, 18), (12, 8.5, 6.8), "mousse", p=2.6)
    v.tache((0, -13, 14), (12, 7, 3.4), "vertc", parties={"tete"})
    for s in G:
        boule(v, "tete", (s * 7, -7, 24), 4.6, "mousse")
    oeil(v, 4, 27, l=6, h=6, iris="ambre", bord="jaunec")
    v.motif("tete", -9, 17, ["n................n", ".nnnnnnnnnnnnnnnn."], {"n": "olivef"})
    joues(v, 9, 19)
    for n, s in ((1, 1), (2, -1)):
        chaine(v, f"patte{n}", [(s * 9, -6, 9, 3), (s * 11, -10, 2, 2.4)], "mousse")
        for d in (-3, 0, 3):
            v.seg(f"patte{n}", (s * 11, -10, 0.8), (s * 11 + d, -14, 0.8), 1.2, 1, "vertc")
    for n, s in ((3, 1), (4, -1)):
        v.ell(f"patte{n}", (s * 12.5, 6, 8), (4.4, 7.5, 6.5), "mousse")
        v.box(f"patte{n}", (s * 13 - 3.5, -2, 0), (s * 13 + 3.5, 9, 2.4), "mousse", dessous=True)
        for d in (-3, 0, 3):
            v.seg(f"patte{n}", (s * 13 + d, -2, 0.8), (s * 13 + d * 1.4, -5.5, 0.8), 1.2, 1, "vertc")
    taches(v, "olivef", n=12, r=2, parties=("corps", "tete", "patte3", "patte4"), de="mousse")
    # chapeau d'amanite géant et jardin de champignons
    v.seg("tete", (0, -2, 22), (0, -1, 28), 4, 3.4, "creme")
    v.forme("tete", (-15, -16, 26), (15, 14, 42), lambda x, y, z: z > 27 and (x / 14) ** 2 + ((y + 1) / 14) ** 2 + ((z - 27) / 11) ** 2 <= 1, "rouge")
    v.peindre(lambda x, y, z: z < 28 and z > 27, "creme", parties={"tete"}, de="rouge")
    for j in range(16):
        a, e = j * 2.4, 0.1 + 0.056 * j
        v.tache((math.cos(a) * 14 * e, -1 - math.sin(a) * 14 * e, 27 + 11 * math.sqrt(max(0, 1 - e * e))), (2.5, 2.5, 2.5), "blanc", parties={"tete"}, de="rouge")
    for x, y, h, c in ((-6, 9, 5, "ambre"), (5, 11, 4, "rouge"), (0, 12, 7, "violet"), (9, 7, 3, "turq")):
        champignon(v, "corps", (x, y, 15), h, 3, chapeau=c)
    boule(v, "queue", (0, 14, 6), 2.4, "olivef")


# ================================================================== 24 Préhistoire
@espece
def raptor(v):
    S = bipede(v, "turq", "beurre", corps=(5, 7.5, 5.5), haut=10, cuisse=3.1, tete=(5, 6.5, 4.6), cou=6, avance=7, qlg=1.1, queue2="turqf")
    rayures(v, "turqf", pas=5, ep=2, parties=("corps", "tete"), de="turq", zmin=S.zc)
    visage(v, S, x=1, l=4, h=4, iris="soufre", joue=False, dk=1)
    for k in range(7):
        t = k / 6
        y, z = S.T.y + 2 + t * 9, S.T.z + 4 - t * 9
        chaine(v, "tete", [(0, y, z, 1.6), (0, y + 4, z + 4 - t, 0.6)], ("corail", "orange", "soufre")[k % 3])
    for s, n in ((1, "aileG"), (-1, "aileD")):
        for k in range(3):
            v.seg(n, (s * 6, -4 + k, S.zc - 1), (s * (9 + k), 1 + k * 2, S.zc - 4 - k), 1.4, 0.6, ("corail", "orange", "soufre")[k])


@espece
def triceratops(v):
    S = quad(v, "mousse", "beurre", corps=(9, 12, 8), haut=7, rx=2.9, tete=(7.2, 7, 6.6), avance=4, griffes="os")
    taches(v, "vertf", n=14, r=2, parties=("corps",), de="mousse")
    T = S.T
    # collerette
    v.ell("tete", (0, T.y + 4, T.z + 5), (13, 1.8, 11.5), "corail", p=2.2)
    v.ell("tete", (0, T.y + 3, T.z + 4.5), (10.5, 1.6, 9), "ambre", p=2.2)
    for k in range(9):
        a = math.radians(-20 + k * 27.5)
        cristal(v, "tete", (math.cos(a) * 11.5, T.y + 4, T.z + 5 + math.sin(a) * 10.5), (math.cos(a) * 15.5, T.y + 4, T.z + 5 + math.sin(a) * 14.5), 1.7, "os", "blanc")
        boule(v, "tete", (math.cos(a) * 8.4, T.y + 1.8, T.z + 5 + math.sin(a) * 7), 1.5, "corail")
    v.ell("tete", (0, T.y, T.z), (7.2, 7, 6.6), "mousse", p=2.4)
    visage(v, S, x=2, l=4, h=4, iris="ambre")
    v.seg("tete", (0, T.y - 5, T.z - 2), (0, T.y - 11, T.z - 4.5), 4, 1.8, "olive")
    chaine(v, "tete", [(0, T.y - 7, T.z + 1, 1.8), (0, T.y - 10, T.z + 5.5, 0.5)], "os")
    for s in G:
        chaine(v, "tete", [(s * 4, T.y - 2, T.z + 5, 2), (s * 5.5, T.y - 9, T.z + 9, 1.5), (s * 5.5, T.y - 15, T.z + 14, 0.5)], "os")
    queue(v, S, "lezard", "mousse", "vertf", lg=0.8)


@espece
def trex(v):
    S = bipede(v, "rouille", "sable", corps=(9, 11, 10), haut=13, cuisse=5.2, tete=(9, 9.5, 8), cou=5, avance=10, qlg=1.15, queue2="brunf")
    rayures(v, "brunf", pas=7, ep=2.5, parties=("corps", "tete"), de="rouille", zmin=S.zc + 1)
    visage(v, S, x=3, l=5, h=5, iris="soufre", bord="brunf", joue=False, dk=1)
    for s in G:
        v.seg("tete", (s * 2, S.T.y - 9.5, S.oeil + 0.5), (s * 8.5, S.T.y - 7, S.oeil + 2.6), 1.6, 1.4, "brunf")
    crete(v, "corps", [(y, S.dos(y)) for y in (-5, 0, 5, 10)], "corail", "soufre", r=2.4, lg=6)
    crete(v, "tete", [(S.T.y + 4, S.T.z + 7), (S.T.y - 1, S.T.z + 8)], "corail", "soufre", r=2, lg=4)
    crete(v, "queue", [(S.yq + k * 5, S.zq + 6 - k * 2.4) for k in range(3)], "corail", "soufre", r=2, lg=4)
    # collier d'os, vieux chef
    anneau(v, "tete", (0, S.T.y + 9, S.T.z - 6), (7.5, 7), 1.1, "brunf")
    for k in range(5):
        a = math.radians(210 + k * 30)
        v.seg("tete", (math.cos(a) * 8, S.T.y + 9 + math.sin(a) * 7.5, S.T.z - 6), (math.cos(a) * 9, S.T.y + 9 + math.sin(a) * 8.6, S.T.z - 11), 1.4, 0.5, "blanc")


# ================================================================== 25 Âge de glace
@espece
def smilodon(v):
    S = quad(v, "glacef", "neige", corps=(7.5, 11, 7), haut=8, rx=2.5, pied="neige", tete=(8.4, 7, 7), avance=2, griffes="blanc")
    v.peindre(lambda x, y, z: True, "ciel", de="glacef")
    rayures(v, "cielf", pas=6, ep=2, parties=("corps",), de="ciel")
    museau(v, S, r=(4.4, 3.4, 3), coul="neige", nez="bleuf")
    visage(v, S, x=2, l=4, h=5, iris="cyan")
    for s in G:
        chaine(v, "tete", [(s * 3, S.m.y + 1.6, S.m.z - 1.5, 0.9), (s * 3, S.m.y + 1, S.m.z - 6, 0.9), (s * 3, S.m.y + 2, S.m.z - 9, 0.5)], "blanc")
    oreilles(v, S, "ronde", "ciel", "rosec", h=2.8)
    v.motif("tete", -3, int(S.T.z + 6), ["b.bb.b", "b.bb.b"], {"b": "cielf"})
    for x, y, h in ((0, -3, 7), (3, 1, 6), (-3, 1, 6), (0, 5, 6), (0, 10, 4)):
        cristal(v, "corps", (x, y, S.dos(y) - 1.5), (x * 1.8, y + 3, S.dos(y) + h), 1.8, "cyan", "blanc")
    queue(v, S, "courte", "ciel", lg=1.2)


@espece
def rhinoceros(v):
    S = quad(v, "brunc", None, corps=(9.5, 12.5, 8.6), haut=6, rx=3, pied="gris", pattec="gris", tete=(7.4, 8, 7), avance=4)
    for k in range(20):
        s = 1 if k % 2 else -1
        y = -8 + (k // 2) * 2.3
        v.seg("corps", (s * 7.8, y, S.zc + 2), (s * 9.8, y, 6 + (k * 5 % 3)), 2.4, 1.1, ("brunc", "caramel", "chocolat")[k % 3])
    v.peindre(lambda x, y, z: z > S.dos(y) - 1.8, "neige", parties={"corps"})
    visage(v, S, x=3, l=3, h=4, joue=False)
    joues(v, 4, int(S.T.z - 1))
    v.ell("tete", (0, S.T.y - 7, S.T.z - 1.5), (5.2, 5, 4.6), "gris", p=2.6)
    N["cristal"](v, "tete", (0, S.T.y - 9, S.T.z + 1.5), (0, S.T.y - 16, S.T.z + 15), 3, "cyan", "blanc")
    N["cristal"](v, "tete", (0, S.T.y - 4, S.T.z + 5), (0, S.T.y - 6, S.T.z + 12), 2.2, "glace", "blanc")
    for s in G:
        v.box("tete", (s * 2.4 - 0.6, S.T.y - 12.5, S.T.z - 1), (s * 2.4 + 0.6, S.T.y - 11, S.T.z + 0.4), "encre")
    oreilles(v, S, "pointe", "brunc", "rosec", h=5)
    houppe(v, S, ["caramel", "chocolat"], n=5, h=4)
    queue(v, S, "tombante", "brunc", "chocolat", lg=0.6)


@espece
def mammouth(v):
    S = quad(v, "chocolat", None, corps=(11, 13, 10.5), haut=8, rx=3.8, pied="os", tete=(10, 8.5, 9.5), avance=4)
    for k in range(26):
        s = 1 if k % 2 else -1
        y = -9 + (k // 2) * 2
        v.seg("corps", (s * 9, y, S.zc + 3), (s * 11.4, y, 6 + (k * 7 % 5)), 2.8, 1.2, ("chocolat", "brunc", "brun")[k % 3])
    v.ell("tete", (0, S.T.y + 1, S.T.z + 9), (6.5, 6, 6), "brun", p=2.2)
    for k in range(7):
        x = (k - 3) * 2.6
        chaine(v, "tete", [(x, S.T.y - 4, S.T.z + 10, 2.2), (x * 1.3, S.T.y - 7.5, S.T.z + 6.5 - abs(k - 3) * 0.4, 0.8)], "brunc" if k % 2 else "brun")
    oreilles(v, S, "ronde", "chocolat", "peche", h=4)
    visage(v, S, x=4, l=4, h=5, iris="cyan", dk=-1)
    trompe(v, S, "chocolat", lg=22, r=3.6, anneau_c="brun")
    for s in G:  # défenses en spirale
        y, z = S.T.y - 6, S.T.z - 5
        chaine(v, "tete", [(s * 5, y, z, 2.4), (s * 9, y - 6, z - 6, 2.2), (s * 10, y - 14, z - 4, 1.9), (s * 7, y - 19, z + 4, 1.4), (s * 4, y - 19, z + 9, 0.6)], "os")
        v.peindre(lambda a, b, d: abs(a) > 3 and b < y - 17, "cyan", parties={"tete"}, de="os")
    # glacier sur le dos
    v.peindre(lambda x, y, z: z > S.dos(y) - 2.4 + math.sin(x + y), "neige", parties={"corps"})
    for x, y, h in ((0, -2, 15), (5, 3, 11), (-5, 2, 12), (0, 8, 11), (4, 11, 7), (-4, 10, 8)):
        cristal(v, "corps", (x, y, S.dos(y) - 3), (x * 1.6, y + 2, S.dos(y) + h), 3, "cyan" if x else "glace", "blanc")
    queue(v, S, "tombante", "chocolat", "brun")


# ================================================================== 26 Île tropicale
@espece
def perroquet(v):
    S = oiseau(v, "rouge", None, corps=(6.6, 6.4, 8), haut=4, tete=(7, 6.4, 6.6), pat="gris")
    v.tache((0, -5, S.zc), (4.6, 3.6, 6), "ambre", parties={"corps"})
    tete_peinte(v, S, (0.5, -0.05), (0.5, 0.55), "blanc")
    visage(v, S, x=2, l=4, h=5, joue=True)
    bec(v, S, "encre", l=3.4, w=2.8, h=2.8, crochu=True, dz=-0.2)
    ailes(v, S, ["rouge", "jaune", "bleu"], env=17, h=18, y=2)
    eventail(v, S, ["rouge", "bleu"], n=3, lg=14, ouvre=12, incl=-0.35, r=1.9)
    # bandeau, cache-œil relevé et tricorne
    z = S.T.z + 5
    v.ell("tete", (0, S.T.y, z), (8.6, 7, 1.4), "encre", p=2.4)
    v.ell("tete", (0, S.T.y, z + 2.4), (5, 4.6, 3), "encre", p=2.4)
    v.peindre(lambda x, y, d: abs(d - z) < 1.6 and ((x / 8.6) ** 2 + ((y - S.T.y) / 7) ** 2) > 0.78, "or", parties={"tete"}, de="encre")
    v.motif("tete", -2, int(z + 4), ["b..b", ".bb.", "b..b"], {"b": "blanc"})


@espece
def crabe_coco(v):
    S = crustace(v, "corail", "rouge", corps=(9, 8, 5), haut=4, pince="corail", taille=1.0)
    visage(v, S, x=1, l=4, h=5, dk=2)
    v.motif("tete", -2, int(S.T.z - 1.5), ["n..n", ".nn."], {"n": "noir"})
    # noix de coco sur le dos, paille et ombrelle
    v.forme("corps", (-9, -5, S.zc), (9, 13, S.zc + 16), lambda x, y, z: z > S.zc + 1 and (x / 8) ** 2 + ((y - 4) / 8) ** 2 + ((z - S.zc - 2) / 10) ** 2 <= 1 and z < S.zc + 9.6, "chocolat")
    v.peindre(lambda x, y, z: z > S.zc + 8.6, "blanc", parties={"corps"}, de="chocolat")
    v.peindre(lambda x, y, z: z > S.zc + 8.6 and (x / 4.4) ** 2 + ((y - 4) / 4.4) ** 2 < 1, "aqua", parties={"corps"}, de="blanc")
    v.seg("corps", (2, 4, S.zc + 9), (6, 5, S.zc + 19), 0.8, 0.8, "jaune")
    v.seg("corps", (-2, 5, S.zc + 9), (-4, 5, S.zc + 18), 0.6, 0.6, "brunc")
    v.forme("corps", (-12, -3, S.zc + 14), (4, 13, S.zc + 22), lambda x, y, z: math.hypot(x + 4, y - 5) <= (S.zc + 20 - z) * 1.9 and S.zc + 16.5 < z < S.zc + 20, "rose")
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(y - 5, x + 4)) / 45 + 16) % 2 == 0, "soufre", parties={"corps"}, de="rose")


@espece
def varan(v):
    S = lezard(v, "emeraude", "lime", corps=(8, 13, 6), haut=5, tete=(8.5, 8, 6.4), queue_lg=1.0, queue2="turqf")
    rayures(v, "turqf", pas=6, ep=2, parties=("corps",), de="emeraude", zmin=S.zc)
    # masque de tiki
    y = S.T.y - 6
    v.box("tete", (-7.5, y - 2, S.T.z - 5), (7.5, y + 2, S.T.z + 9), "brunc")
    v.box("tete", (-7.5, y - 2.6, S.T.z + 6), (7.5, y - 1, S.T.z + 9), "rouge")
    v.box("tete", (-1.5, y - 4, S.T.z - 1), (1.5, y - 1, S.T.z + 5), "ambre")
    v.peindre(lambda a, b, d: b < y and int(a + 40) % 3 == 0 and d > S.T.z + 6, "soufre", parties={"tete"}, de="rouge")
    v.motif("tete", 2, int(S.T.z + 5), ["wwww", "wnnw", "wnnw", ".ww."], {"w": "blanc", "n": "noir"})
    v.motif("tete", -6, int(S.T.z + 5), ["wwww", "wnnw", "wnnw", ".ww."], {"w": "blanc", "n": "noir"})
    v.motif("tete", -5, int(S.T.z - 1), ["bbbbbbbbbb", "bnbnbnbnbn", "bbbbbbbbbb"], {"b": "blanc", "n": "rouge"})
    for k in range(9):  # couronne de plumes et de palmes
        a = math.radians(20 + k * 17.5)
        f = (math.cos(a) * 13, y + 2, S.T.z + 7 + math.sin(a) * 11)
        feuille(v, "tete", (math.cos(a) * 5, y + 1, S.T.z + 7), f, ("vert", "soufre", "corail")[k % 3], r=2)
    for x in (-6, 6):
        boule(v, "tete", (x, y - 2, S.T.z - 6), 1.6, "or")
    crete(v, "corps", [(q, S.dos(q)) for q in (-4, 1, 6, 11)], "corail", "soufre", r=2, lg=5)
    for n in range(1, 5):
        v.peindre(lambda a, b, d: 3 <= d < 5, "ambre", parties={f"patte{n}"})
    anneau(v, "corps", (0, -8, S.zc + 1), (6.5, 5), 1.2, "or")


# ================================================================== 27 Mangrove
@espece
def gobie(v):
    chaine(v, "corps", [(0, -2, 6, 5.4), (0, 6, 5, 4.6), (0, 13, 4, 3.2)], "olive")
    v.peindre(lambda x, y, z: z < 3.6, "vertc", parties={"corps"})
    taches(v, "cyan", n=12, r=1, parties=("corps",), de="olive")
    v.ell("tete", (0, -6, 8), (7, 5.6, 5.4), "olive", p=2.4)
    v.peindre(lambda x, y, z: z < 6, "vertc", parties={"tete"})
    for s in G:
        boule(v, "tete", (s * 3.6, -6, 14), 3.8, "olive", p=2.2)
    oeil(v, 1, 17, l=5, h=5)
    v.motif("tete", -5, 8, ["n........n", ".nnnnnnnn."], {"n": "noir"})
    joues(v, 4, 9)
    voile_y(v, "corps", [(0, 9), (0, 17), (5, 18), (9, 15), (11, 8)], -1, 2, "corail")
    v.peindre(lambda x, y, z: z > 10 and int(y) % 3 == 0, "soufre", parties={"corps"}, de="corail")
    voile_y(v, "queue", [(13, 3), (20, 0), (22, 4), (20, 9), (13, 6)], -1, 2, "corail")
    for s, n in ((1, 1), (-1, 2)):  # nageoires-pattes
        chaine(v, f"patte{n}", [(s * 5, -2, 5, 2), (s * 9, -4, 3, 1.8), (s * 9, -6, 0.8, 1.6)], "olive")
        for d in (-2, 0, 2):
            v.seg(f"patte{n}", (s * 9, -6, 0.6), (s * 9 + d, -9, 0.6), 0.8, 0.8, "corail")
    # il porte une palourde
    v.ell("corps", (0, 9, 0.8), (6, 8, 1), "brunc", p=2.4)


@espece
def martin_pecheur(v):
    S = oiseau(v, "cielf", "orange", corps=(6.4, 6.2, 7), haut=3, tete=(8, 6.8, 6.8), pat="corail", ecart=2.6)
    v.peindre(lambda x, y, z: z > S.T.z + 1.6, "ocean", parties={"tete"})
    taches(v, "cyan", n=10, r=0.9, parties=("tete",), de="ocean")
    tete_peinte(v, S, (0.6, -0.3), (0.35, 0.35), "orange")
    v.seg("tete", (0, S.T.y - 5, S.T.z - 1), (0, S.T.y - 17, S.T.z - 1), 2.4, 0.7, "encre")
    visage(v, S, x=2, l=4, h=5)
    ailes(v, S, ["ocean", "cielf", "cyan"], env=16, h=16, y=2)
    eventail(v, S, ["cielf"], n=3, lg=6, ouvre=22, incl=-0.1)
    houppe(v, S, ["ocean", "cielf"], n=3, h=5, dy=6)
    # poisson attrapé
    q = (0, S.T.y - 13, S.T.z - 4)
    v.ell("tete", q, (5, 1.8, 2.2), "argent")
    v.voile("tete", [(4, q[2]), (8, q[2] + 3), (8, q[2] - 3)], q[1] - 0.8, 1.8, "corail")
    v.box("tete", (-3.5, q[1] - 2.4, q[2]), (-2.5, q[1] - 0.5, q[2] + 1), "noir")


@espece
def python(v):
    S = corps_serpent(v, "emeraude", "vertc", tours=2, r=4.4, rayon=12, cou=13, tete=(7.6, 8, 5.2), motif="soufre-")
    v.peindre(lambda x, y, z: z > S.T.z + 1.5 and abs(x) < 3, "soufre-", parties={"tete"}, de="emeraude")
    visage(v, S, x=2, l=5, h=5, iris="ambre", bord="vertf", joue=False)
    for s in G:
        v.box("tete", (s * 3 - 0.5, S.T.y - 8, S.T.z - 5.6), (s * 3 + 0.5, S.T.y - 6.6, S.T.z - 2), "blanc")
    v.seg("tete", (0, S.T.y - 7, S.T.z - 2.6), (0, S.T.y - 12, S.T.z - 3.4), 0.8, 0.7, "rose")
    # enroulé autour d'une racine de palétuvier, avec lianes, fleurs et petites feuilles
    v.seg("corps", (0, 4, 4), (2, 6, S.z1 + 12), 3.4, 2, "chocolat", dessous=True)
    for a in (40, 140, 250, 320):
        x, y = math.cos(math.radians(a)) * 9, 4 + math.sin(math.radians(a)) * 9
        v.seg("corps", (x, y, S.z1 - 4), (x * 1.6, 4 + (y - 4) * 1.6, 0.5), 1.4, 1.2, "chocolat", dessous=True)
    for x, y, z in ((3, 9, S.z1 + 12), (6, 7, S.z1 + 9), (-1, 10, S.z1 + 14)):
        feuille(v, "corps", (2, 6, S.z1 + 11), (x * 1.8, y + 2, z + 3), "vert", r=2.4)
    fleur(v, "tete", (5.5, S.T.y, S.T.z + 5), 2.6, "rose", "soufre")
    fleur(v, "corps", (9, -5, S.z1 - 2), 2.4, "corail", "soufre")
    fleur(v, "corps", (-11, 0, 10), 2.2, "rosec", "soufre")


# ================================================================== 28 Lagon
@espece
def poisson_clown(v):
    S = poisson(v, "orange", None, corps=(5.4, 10, 7), z=10, nageoire="ambre", caudale=8, dorsale=6, aile=8)
    for y0 in (-5, 3, 10):
        v.peindre(lambda x, y, z: abs(y - y0 - 0.12 * abs(z - 10)) < 1.7, "blanc", parties={"corps", "tete"})
        v.peindre(lambda x, y, z: 1.7 <= abs(y - y0 - 0.12 * abs(z - 10)) < 2.6, "encre", parties={"corps", "tete"})
    for q in ("queue", "aileG", "aileD"):
        v.peindre(lambda x, y, z: y > 17 or abs(x) > 11, "encre", parties={q})
    yeux_cote(v, S, r=2.8)
    v.motif("tete", -2, int(S.T.z - 2), ["n..n", ".nn."], {"n": "noir"})
    # anémone
    for k in range(9):
        a = k * 0.7
        chaine(v, "corps", [(math.cos(a) * 2, 2 + math.sin(a) * 3, 0.8, 1.4), (math.cos(a) * 5, 2 + math.sin(a) * 6, 3.5, 1.2)], "rose" if k % 2 else "lavande", dessous=True)


@espece
def raie(v):
    v.forme("corps", (-9, -12, 5), (9, 14, 12), lambda x, y, z: (x / 9) ** 2 + ((y - 1) / 13) ** 2 + ((z - 7.5) / 3.6) ** 2 <= 1, "turq")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.forme(n, (min(s * 7, s * 24), -12, 5), (max(s * 7, s * 24), 12, 16),
                lambda x, y, z: abs(x) > 7 and abs(y - 1 - (abs(x) - 7) * 0.15) < 11.5 * (1 - (abs(x) - 7) / 17) ** 0.8 and abs(z - 7.5 - ((abs(x) - 7) / 17) ** 2 * 6) < 1.6 - (abs(x) - 7) * 0.04, "turq")
        v.peindre(lambda x, y, z: abs(x) > 19, "cyan", parties={n})
    v.ell("tete", (0, -9, 8.5), (7, 5.5, 4.4), "turq", p=2.4)
    v.peindre(lambda x, y, z: z < 6.4, "neige", parties={"corps", "tete"})
    for s in G:
        boule(v, "tete", (s * 4, -10, 12), 3, "turq", p=2.2)
    S = type("S", (), {})()
    S.T, S.r = type("T", (), dict(x=0, y=-9, z=10))(), (7, 5.5, 4.4)
    oeil(v, 2, 14, l=4, h=5)
    joues(v, 5, 9)
    v.motif("tete", -2, 8, ["n..n", ".nn."], {"n": "noir"})
    taches(v, "cyan", n=16, r=1.3, parties=("corps", "aileG", "aileD"), de="turq")
    chaine(v, "queue", [(0, 12, 7.5, 1.8), (0, 22, 8, 1.2), (0, 31, 11, 0.7)], "turqf")
    voile_y(v, "queue", [(20, 9), (23, 14), (27, 10)], -1, 2, "cyan")


@espece
def dauphin(v):
    # corps cambré, prêt à la pirouette
    pts = [(0, 17, 13, 1.8), (0, 11, 13, 4.6), (0, 3, 13, 6.6), (0, -5, 15, 6.6)]
    chaine(v, "corps", pts, "cielf")
    v.ell("tete", (0, -9, 18), (7.2, 7, 6.6), "cielf", p=2.4)
    v.seg("tete", (0, -14, 16), (0, -20, 16), 3, 1.9, "cielf")
    v.peindre(lambda x, y, z: z < 10.5 + max(0, -y) * 0.32, "neige", parties={"corps", "tete"})
    S = type("S", (), {})()
    S.T, S.r, S.corps, S.zc = type("T", (), dict(x=0, y=-9, z=18))(), (7.2, 7, 6.6), (6.6, 10, 6.6), 13
    yeux_cote(v, S, r=2.6, dy=-3, dz=0.6)
    for s in G:
        v.tache((s * 6.4, -12.5, 15), (1.6, 1.7, 1.2), "joue", parties={"tete"})
    v.peindre(lambda x, y, z: y < -14 and 15 < z < 16, "encre", parties={"tete"})
    voile_y(v, "corps", [(-1, 19), (6, 27), (7, 18)], -1.2, 2.4, "ocean")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.voile(n, [(s * 5, 12), (s * 14, 8), (s * 15, 5), (s * 6, 8)], -3, 3, "ocean")
        v.forme("queue", (min(0, s * 10), 15, 12), (max(0, s * 10), 26, 16), lambda x, y, z: 0 <= s * x < 10 and abs(z - 14) < 1.2 and 15.5 + abs(x) * 0.55 < y < 20 + abs(x) * 0.45, "ocean")
    v.seg("queue", (0, 15, 13), (0, 19, 14), 2, 1.6, "cielf")
    # cerceau de fleurs et gerbe d'eau
    for k in range(10):
        a = math.radians(k * 36)
        fleur(v, "corps", (math.cos(a) * 11, 3, 13 + math.sin(a) * 10.5), 2, ("rose", "soufre", "corail")[k % 3], "blanc", plan="y")
    for x, y, h in ((0, 8, 6), (5, 3, 5), (-5, 5, 5), (3, 12, 3), (-3, -2, 4)):
        chaine(v, "corps", [(x * 1.4, y, 0.6, 1.8), (x, y, h, 0.8)], "aqua", dessous=True)
    etoile(v, "tete", (0, -10, 26), 2.6, "soufre")


# ================================================================== 29 Récif
@espece
def hippocampe(v):
    pts = [(0, 0, 21, 4), (0, 2, 16, 5), (0, 2, 11, 4.4), (0, 4, 6, 3)]
    chaine(v, "corps", pts, "corail")
    v.tache((0, -4, 15), (3.4, 4, 7), "beurre", parties={"corps"})
    v.peindre(lambda x, y, z: int(z) % 3 == 0, "rouge", parties={"corps"}, de="corail")
    chaine(v, "queue", [(0, 4, 5, 2.6), (0, 3, 2.5, 2), (0, -1, 1.6, 1.6), (0, -4, 3, 1.4), (0, -3, 5.5, 1.1)], "corail")
    v.ell("tete", (0, -3, 26), (6.2, 6, 5.6), "corail", p=2.4)
    v.seg("tete", (0, -7, 24.5), (0, -14, 23), 2.2, 1.6, "corail")
    v.seg("tete", (0, -14, 23), (0, -15, 23), 2.2, 2.2, "beurre")
    S = type("S", (), {})()
    S.T, S.r, S.corps, S.zc = type("T", (), dict(x=0, y=-3, z=26))(), (6.2, 6, 5.6), (4, 5, 6), 15
    visage(v, S, x=2, l=4, h=5)
    for y, h in ((-3, 5), (0, 6), (3, 5)):
        v.seg("tete", (0, y, 30), (0, y + 1, 30 + h), 1.5, 0.6, "soufre")
    voile_y(v, "corps", [(5, 10), (12, 13), (11, 18), (4, 20)], -1, 2, "soufre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.voile(n, [(s * 4, 21), (s * 9, 25), (s * 11, 21), (s * 8, 18), (s * 4, 18)], 0, 2, "soufre")


@espece
def poisson_globe(v):
    boule(v, "corps", (0, 2, 12), 10, "ambre", p=2.1)
    v.peindre(lambda x, y, z: z < 10, "creme", parties={"corps"})
    for k in range(48):
        a, b = k * 2.399, math.acos(1 - 2 * (k + 0.5) / 48)
        d = (math.cos(a) * math.sin(b), math.sin(a) * math.sin(b), math.cos(b))
        if d[1] < -0.62:
            continue
        v.seg("corps", (d[0] * 9.5, 2 + d[1] * 9.5, 12 + d[2] * 9.5), (d[0] * 13, 2 + d[1] * 13, 12 + d[2] * 13), 1.1, 0.5, "corail" if d[2] > -0.2 else "peche")
    taches(v, "brunc", n=9, r=1.4, parties=("corps",), de="ambre")
    v.ell("tete", (0, -5, 12.5), (8.4, 4.6, 7.6), "ambre", p=2.4)
    v.peindre(lambda x, y, z: z < 10, "creme", parties={"tete"})
    oeil(v, 2, 17, l=5, h=6)
    joues(v, 5, 11)
    v.ell("tete", (0, -9.6, 9), (2.2, 1.4, 1.7), "rose")
    v.box("tete", (-1, -11.5, 8.5), (1, -10, 9.5), "rosef")
    voile_y(v, "queue", [(11, 10), (17, 6), (16, 12), (17, 18), (11, 14)], -1, 2, "corail")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.voile(n, [(s * 9, 14), (s * 16, 17), (s * 17, 12), (s * 15, 8), (s * 9, 10)], 0, 2, "corail")


@espece
def pieuvre(v):
    v.ell("tete", (0, 3, 22), (10.5, 10.5, 11), "magenta", p=2.2)
    v.peindre(lambda x, y, z: True, "rosef", parties={"tete"}, de="magenta")
    v.ell("corps", (0, 2, 11), (8, 8, 4), "rosef", p=2.3)
    tentacules(v, "rosef", "rosec", n=8, r=2.9, R=8, z=10, lg=9, ouvre=1.9, leve=4)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: z < 1.5 and int(x + y + 80) % 3 == 0, "rosec", parties={f"patte{n}"})
    taches(v, "violet", n=12, r=1.7, parties=("tete",), de="rosef", coeur="cyan")
    oeil(v, 2, 23, l=6, h=7)
    joues(v, 7, 16)
    v.motif("tete", -2, 16, ["n..n", ".nn."], {"n": "noir"})
    # couronne de corail, perles, coquillage et bulles
    for k in range(7):
        a = math.radians(k * 51)
        x, y = math.cos(a) * 6, 3 + math.sin(a) * 6
        chaine(v, "tete", [(x, y, 31, 1.7), (x * 1.3, 3 + (y - 3) * 1.3, 36, 1.3), (x * 1.2, 3 + (y - 3) * 1.4, 39, 0.8)], ("corail", "soufre", "cyan")[k % 3])
    etoile(v, "tete", (5, -5, 31), 3.2, "soufre", ep=1.2)
    for x, y, z, r in ((15, -5, 24, 2.4), (-15, 2, 30, 2), (13, 8, 33, 1.6), (-13, -6, 19, 1.5)):
        boule(v, "corps", (x, y, z), r, "aqua")
        v.box("corps", (x - 1, y - r, z + 0.5), (x, y - r + 1, z + 1.5), "blanc")
    anneau(v, "corps", (0, 2, 12), (8.6, 8.6), 1, "nacre")
    v.ell("queue", (0, 11, 11), (2, 2, 2), "violet")


# ================================================================== 30 Grand large
@espece
def poisson_volant(v):
    S = poisson(v, "bleu", "argent", corps=(4.4, 11, 5.2), z=11, nageoire="cyan", caudale=9, dorsale=4, aile=0)
    yeux_cote(v, S, r=2.6)
    v.motif("tete", -1, int(S.T.z - 1), ["nn"], {"n": "noir"})
    ailes(v, S, ["bleuf", "cielf", "cyan"], env=19, h=12, y=-1, z=S.zc, x0=3.4)
    for s in G:
        v.voile("corps", [(s * 3, 9), (s * 10, 7), (s * 9, 5), (s * 3, 7)], 7, 2, "cyan")
    lunettes(v, S, "soufre", "brunc")
    for x, y in ((0, 6), (4, 2), (-4, 9)):
        chaine(v, "corps", [(x, y, 0.6, 1.7), (x * 0.6, y, 4.5, 0.7)], "aqua", dessous=True)


@espece
def requin(v):
    S = poisson(v, "acier", "neige", corps=(7.5, 14, 7.5), z=13, nageoire="acierf", caudale=12, dorsale=11, aile=13)
    v.ell("tete", (0, -9, 13), (7.8, 8, 7), "acier", p=2.4)
    v.peindre(lambda x, y, z: z < 11, "neige", parties={"tete"})
    v.box("tete", (-5.5, -17.5, 7.5), (5.5, -9, 10), "rougef", dessous=False)
    for k in range(-5, 5, 2):
        v.box("tete", (k, -18, 9), (k + 1, -16, 10.4), "blanc")
        v.box("tete", (k + 1, -18, 7), (k + 2, -16, 8.4), "blanc")
    S.T.y, S.T.z = -9, 14
    yeux_cote(v, S, r=2.7, dy=-3, dz=1.5)
    for s in G:
        for k in range(3):
            v.box("corps", (s * 6.4 - 1, 0 + k * 2, 11), (s * 6.4 + 1, 1 + k * 2, 16), "acierf")
    # marinière et bonnet de mousse
    v.peindre(lambda x, y, z: 3 < y < 12 and int(y) % 3 == 0, "bleuf", parties={"corps"}, de="acier")
    z = 20.5
    v.ell("tete", (0, -8, z), (6.4, 5.6, 1.8), "blanc", p=2.5)
    v.ell("tete", (0, -8, z - 1.2), (6, 5.2, 1), "bleuf", p=2.5)
    boule(v, "tete", (0, -8, z + 2.4), 1.6, "rouge")


@espece
def orque(v):
    S = poisson(v, "encre", None, corps=(9, 15, 9), z=14, nageoire="encre", caudale=0, dorsale=0, aile=0)
    v.ell("tete", (0, -9, 14.5), (9, 9, 8.6), "encre", p=2.4)
    v.peindre(lambda x, y, z: z < 10.5, "neige", parties={"corps", "tete"})
    for s in G:
        v.tache((s * 8, -12.5, 17.6), (4, 4.6, 3.6), "blanc", parties={"tete"})
        v.tache((s * 8, 8, 12), (3, 5, 3), "blanc", parties={"corps"})
        v.ell("tete", (s * 7.6, -14, 16), (1.6, 1.8, 2), "noir")
        v.box("tete", (s * 8.4 - 0.5, -16, 16.5), (s * 8.4 + 0.5, -15, 17.5), "blanc")
        v.tache((s * 6.4, -16, 12), (1.8, 1.8, 1.3), "joue", parties={"tete"})
    v.peindre(lambda x, y, z: 10 < z < 11 and y < -10, "rougef", parties={"tete"})
    voile_y(v, "corps", [(0, 21), (6, 36), (8, 34), (9, 21)], -1.2, 2.6, "encre")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        v.voile(n, [(s * 7, 12), (s * 18, 9), (s * 19, 4), (s * 14, 3), (s * 7, 7)], -4, 4, "encre")
        v.forme("queue", (min(0, s * 14), 22, 14), (max(0, s * 14), 36, 19), lambda x, y, z: 0 <= s * x < 14 and abs(z - 16.5) < 1.5 and 24 + abs(x) * 0.45 < y < 29 + abs(x) * 0.35, "encre")
    chaine(v, "queue", [(0, 14, 14, 6), (0, 21, 15, 3.4), (0, 26, 16.5, 2.2)], "encre")
    # casquette de capitaine, barbe d'écume, ancre d'or, cicatrice de corde
    z = 22.6
    v.ell("tete", (0, -8, z), (7.4, 6.8, 1.6), "bleuf", p=2.5)
    v.ell("tete", (0, -8, z + 2.6), (8.2, 7.6, 2.2), "blanc", p=2.5)
    v.ell("tete", (0, -14.5, z - 0.4), (5.4, 3, 0.9), "encre", p=2.5)
    v.ell("tete", (0, -14.6, z + 2), (2, 1.6, 2), "or", p=2.2)
    for a in range(0, 360, 12):
        x, w = math.cos(math.radians(a)) * 9.4, math.sin(math.radians(a)) * 9.4
        v.ell("corps", (x, 2, 14 + w), (1.1, 1.3, 1.1), "sable" if a % 24 else "caramel")
    v.box("corps", (-0.9, -0.5, 1), (0.9, 1.5, 5), "or")


# ================================================================== 31 Abysses
@espece
def meduse(v):
    S = cloche(v, "bleu", "cyan", r=9, z=18, h=9, filets=("cyan", "bleuc", "violet"), lg=15)
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(y - 2, x)) / 22.5 + 32) % 2 == 0 and z > 20, "bleuc", parties={"tete"}, de="bleu")
    boule(v, "tete", (0, 2, 27), 3, "soufre")
    S.r, S.T.z = (9, 9, 6), 20
    visage(v, S, x=2, l=4, h=5)
    for k in range(3):
        chaine(v, "queue", [(k * 2 - 2, 4, 16, 2), (k * 3 - 3, 5, 9, 1.6), (k * 2 - 2, 4, 3, 0.8)], "blanc", dessous=True)


@espece
def baudroie(v):
    S = poisson(v, "abysse", None, corps=(8.5, 10, 9), z=11, nageoire="violetf", caudale=8, dorsale=0, aile=9)
    v.ell("tete", (0, -5, 11), (9.6, 7.5, 9), "abysse", p=2.4)
    v.box("tete", (-7.5, -14, 5), (7.5, -5, 10), "rougef")
    v.ell("tete", (0, -9, 3.8), (9, 6.5, 2.2), "abysse", p=2.8)
    for k in range(-7, 7, 2):
        v.seg("tete", (k + 0.5, -14, 10.5), (k + 0.5, -14, 7), 0.8, 0.5, "blanc")
        v.seg("tete", (k + 1.5, -15, 5), (k + 1.5, -15, 9), 0.8, 0.5, "cristal")
    S.T.y, S.T.z = -5, 13
    v.ell("tete", (0, -7, 14.5), (9, 6, 5), "abysse", p=2.4)
    oeil(v, 2, 18, l=5, h=5, iris="cyan", bord="nuitf")
    semis(v, ("abysse",), ("cyan", "bleuc", "aurore"), seuil=4)
    # réverbère de fer forgé en guise de leurre
    chaine(v, "tete", [(0, -4, 19, 1.5), (0, -4, 27, 1.2), (0, -9, 32, 1.1), (0, -15, 31, 1)], "or")
    v.box("tete", (-3, -18, 28.5), (3, -12, 30), "or")
    v.ell("tete", (0, -15, 25.5), (3, 3, 3.4), "soufre", p=3)
    v.box("tete", (-2.5, -17.5, 21.5), (2.5, -12.5, 22.5), "or")
    crete(v, "corps", [(y, 18 - abs(y - 2) * 0.35) for y in (1, 5, 9)], "violet", "cyan", r=1.7, lg=5)


@espece
def calmar(v):
    # manteau pointu dressé, deux longs bras-massues
    chaine(v, "tete", [(0, 4, 24, 8.4), (0, 6, 36, 7), (0, 8, 46, 1.4)], "rougef")
    v.peindre(lambda x, y, z: True, "prune", parties={"tete"}, de="rougef")
    for s in G:
        v.voile("tete", [(s * 4, 46), (s * 16, 40), (s * 13, 33), (s * 5, 32)], 6, 2.4, "magenta")
    v.ell("tete", (0, 1, 18), (9.4, 8.4, 7.6), "prune", p=2.3)
    v.ell("corps", (0, 3, 11), (7.5, 7.5, 4), "prune", p=2.3)
    oeil(v, 2, 22, l=6, h=7, iris="aurore", bord="violetf")
    tentacules(v, "prune", "magenta", n=8, r=2.8, R=8, z=10, lg=9, ouvre=1.8, leve=5)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        chaine(v, n, [(s * 7, 0, 12, 2.2), (s * 17, -4, 13, 1.9), (s * 21, -8, 22, 1.8)], "prune")
        v.ell(n, (s * 21, -9, 27), (3.6, 2.6, 5.4), "magenta", p=2.2)
        for z in (24, 27, 30):
            boule(v, n, (s * 21, -11.4, z), 1.2, "aurore")
    # lumières des profondeurs : bandes et lignes de points
    for z in (30, 36, 41):
        v.peindre(lambda x, y, d: abs(d - z) < 0.9, "aurore", parties={"tete"}, de="prune")
    semis(v, ("prune",), ("aurore", "cyan", "magenta"), seuil=3)
    anneau(v, "corps", (0, 2, 12.5), (8, 8), 1.1, "aurore")
    crete(v, "queue", [(0, 11, 11), (0, 11, 16)], "magenta", "aurore", r=2, lg=4, dy=5)


# ================================================================== 32 Atlantide
@espece
def tortue_temple(v):
    S = tortue(v, "turqf", "marbre", "or", corps=(9.5, 10.5, 5), haut=4, tete=(6.4, 6, 5.6), dessin="or")
    visage(v, S, x=1, l=4, h=5)
    v.motif("tete", -2, int(S.T.z - 2.5), ["n..n", ".nn."], {"n": "noir"})
    z = S.haut - 1.5
    v.box("corps", (-7, -3, z), (7, 10, z + 2), "marbre")
    for x in (-5.5, 0, 5.5):
        for y in (-1.5, 8.5):
            v.seg("corps", (x, y, z + 2), (x, y, z + 10), 1.3, 1.3, "blanc")
    v.box("corps", (-3, 1, z + 2), (3, 6, z + 10), "turq", dessous=True)
    v.box("corps", (-7, -3, z + 10), (7, 10, z + 12), "or")
    for k in range(5):
        v.box("corps", (-7 + k * 1.4, -3, z + 12 + k), (7 - k * 1.4, 10, z + 13 + k), "marbre")
    boule(v, "corps", (0, -3, z + 14), 1.5, "cyan")
    for x, y in ((8, 2), (-8, 8), (7, 11)):
        chaine(v, "corps", [(x, y, z - 1, 1.4), (x * 1.15, y, z + 4, 1.1), (x * 1.3, y + 1, z + 7, 0.8)], "corail")


@espece
def cheval_de_mer(v):
    S = quad(v, "turq", "cristal", corps=(6.8, 9, 7), haut=13, rx=1.9, pied="or", tete=(6, 6.4, 6), cou=8, avance=4, rcou=4.4)
    for q in ("patte3", "patte4"):
        for k in [c for c, d in v.c.items() if d[0] == q]:
            del v.c[k]
    museau(v, S, r=(3.7, 4.8, 3.2), coul="cristal", nez=None)
    for s in G:
        v.box("tete", (s * 1.8 - 0.5, S.m.y - 0.4, S.m.z), (s * 1.8 + 0.5, S.m.y + 1, S.m.z + 1.2), "turqf")
    visage(v, S, x=2, l=3, h=5)
    # arrière-train de poisson
    chaine(v, "queue", [(0, 9, S.zc - 1, 6), (0, 17, S.zc - 8, 4.6), (0, 24, S.zc - 9, 3.2), (0, 29, S.zc - 3, 2.2)], "cielf")
    v.peindre(lambda x, y, z: int(y + z * 0.6 + 60) % 4 == 0, "cyan", parties={"queue"}, de="cielf")
    for s in G:
        v.voile("queue", [(0, S.zc - 2), (s * 6, S.zc + 1), (s * 13, S.zc + 10), (s * 5, S.zc + 7), (0, S.zc + 4)], 28, 2.4, "cyan")
        v.voile("tete", [(s * 5, S.T.z + 1), (s * 12, S.T.z + 8), (s * 12, S.T.z + 2), (s * 10, S.T.z - 2), (s * 5, S.T.z - 1)], S.T.y + 2, 2, "cyan")
    for k in range(8):  # crinière d'écume
        t = k / 7
        y, z = S.T.y - 1 + t * 9, S.T.z + 6 - t * 14
        chaine(v, "tete", [(0, y, z, 2.6), (0, y + 5, z + 3, 2), (0, y + 9, z + 1, 0.8)], "blanc" if k % 2 else "cielc")
    v.voile("tete", [(-4, S.T.z + 5), (-5, S.T.z + 12), (-2, S.T.z + 8), (0, S.T.z + 14), (2, S.T.z + 8), (5, S.T.z + 12), (4, S.T.z + 5)], S.T.y - 1, 2, "or")
    anneau(v, "tete", (0, S.T.y + 5.5, S.T.z - 8), (5, 5), 1.1, "or")
    boule(v, "tete", (0, S.T.y, S.T.z - 9), 2, "corail")
    for n in (1, 2):
        v.peindre(lambda x, y, z: 2 <= z < 5, "cristal", parties={f"patte{n}"})


@espece
def kraken(v):
    v.ell("tete", (0, 4, 27), (13, 13, 14), "emeraude", p=2.2)
    v.peindre(lambda x, y, z: True, "turqf", parties={"tete"}, de="emeraude")
    v.ell("corps", (0, 3, 12), (10, 10, 5), "turqf", p=2.3)
    tentacules(v, "turqf", "corail", n=8, r=3.6, R=10, z=12, lg=12, ouvre=2.0, leve=12)
    for n in range(1, 5):
        v.peindre(lambda x, y, z: int(z * 0.8 + math.hypot(x, y) * 0.5) % 5 == 0, "aurore", parties={f"patte{n}"}, de="turqf")
    for s, n in ((1, "aileG"), (-1, "aileD")):  # deux bras dressés, l'un tient un trident, l'autre un coffre
        chaine(v, n, [(s * 9, -2, 14, 3.4), (s * 21, -6, 17, 3), (s * 24, -9, 28, 2.5), (s * 21, -10, 35, 1.9)], "turqf")
        v.peindre(lambda x, y, z: y < -7 and int(z) % 3 == 0, "corail", parties={n}, de="turqf")
    v.seg("aileG", (22, -11, 16), (22, -11, 46), 1.1, 1.1, "or")
    for x in (18, 22, 26):
        v.seg("aileG", (x, -11, 42), (x, -11, 50), 1.2, 0.5, "or")
    v.box("aileG", (17.5, -12, 41), (26.5, -10, 43), "or")
    v.box("aileD", (-26, -14, 34), (-16, -7, 40), "chocolat")
    v.box("aileD", (-26, -14, 37), (-16, -7, 38), "or")
    v.box("aileD", (-22, -15, 36), (-20, -13, 39), "or")
    for x, c in ((-24, "or"), (-21, "cyan"), (-18, "or")):
        boule(v, "aileD", (x, -10, 41), 1.8, c)
    taches(v, "aurore", n=16, r=1.8, parties=("tete",), de="turqf", coeur="cyan")
    oeil(v, 3, 29, l=7, h=7, iris="soufre", bord="ardoise")
    for s in G:
        v.seg("tete", (s * 2, -10, 30.5), (s * 11, -8, 34), 1.8, 1.4, "ardoise")
    v.motif("tete", -4, 19, ["nnnnnnnn", "b.b..b.b"], {"n": "noir", "b": "blanc"})
    couronne(v, "tete", 3, 39, 7, "corail")
    for x, z in ((-10, 36), (9, 38), (0, 42)):
        chaine(v, "tete", [(x, 8, z - 3, 1.8), (x * 1.3, 10, z + 3, 1.2), (x * 1.2, 11, z + 6, 0.7)], "corail")
    boule(v, "queue", (0, 14, 13), 3, "turqf")
