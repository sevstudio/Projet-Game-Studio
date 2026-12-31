"""
Rôle    : les modèles de la boutique payante et du calendrier : 6 animaux uniques (shared/Especes.luau, UNIQUES),
          leurs 6 œufs (oeuf_<id>) et les canons 101 à 103 -> assets/uniques.glb, assets/uniques_canons.glb,
          assets/apercu_uniques.png. Mêmes outils et mêmes repères que voxel_bestiaire.py et voxel_force.py.
          Usage : blender --background --factory-startup --python voxel_uniques.py -- <photos|packs> <dossier> [ids]
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-31
"""
import math, pathlib, re, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

ICI = pathlib.Path(__file__).resolve().parent
B = {"__file__": str(ICI / "voxel_bestiaire.py"), "__name__": "voxel_bestiaire"}
exec(compile((ICI / "voxel_bestiaire.py").read_text(encoding="utf-8"), B["__file__"], "exec"), B)
V, HD, FORMES = B["V"], B["HD"], B["FORMES"]
globals().update({k: f for k, f in B["C"].items() if callable(f) and not k.startswith("_")})
G = (1, -1)
HAUTS = {i: float(h) for i, h in re.findall(r'\{ "(u_\w+)", "[^"]+", ([\d.]+),', (ICI.parent / "src/shared/Especes.luau").read_text(encoding="utf-8"))}
assert len(HAUTS) == 6
OEUF = 5.6  # studs, comme un œuf de palier 5


def forme(f):
    FORMES[f.__name__] = f
    return f


# ------------------------------------------------------------------ animaux
@forme
def u_dodo(v):
    S = oiseau(v, "turq", "creme", corps=(9, 9.5, 9), haut=6, tete=(8, 7.4, 7.6), cou=2, avance=5, pat="orange", ecart=4, rp=1.4, palme=True)
    v.peindre(lambda x, y, z: z > S.zc + 3 + math.sin(x * 0.9 + y * 0.7), "turqf", parties={"corps"}, de="turq")
    # gros bec crochu
    c = (0, S.T.y - 8.5, S.T.z - 1.5)
    v.ell("tete", c, (4.4, 5.6, 3.8), "soufre", p=2.4)
    v.seg("tete", (0, c[1] - 4, c[2] - 0.5), (0, c[1] - 5.4, c[2] - 5), 2.6, 1, "orange")
    v.peindre(lambda x, y, z: y < c[1] - 2.5 and z > c[2] - 2, "orange", parties={"tete"}, de="soufre")
    v.peindre(lambda x, y, z: c[2] - 1.6 < z < c[2] - 0.4, "orf", parties={"tete"}, de="soufre")
    visage(v, S, iris="violet", x=3, l=4, h=5, dk=1)
    houppe(v, S, ["rose", "soufre", "cyan"], n=5, h=9, dy=5)
    ailes(v, S, ["turqf", "turq", "aqua", "soufre"], env=11, h=11, y=2, genre="pliee")
    for k, coul in enumerate(("rose", "soufre", "cyan", "violet", "rose")):  # plumet de la queue
        a = math.radians((k - 2) * 28)
        chaine(v, "queue", [(0, S.yq - 1, S.zq + 2, 2.4), (math.sin(a) * 5, S.yq + 5, S.zq + 8, 3), (math.sin(a) * 9, S.yq + 4, S.zq + 12 - abs(k - 2), 1)], coul)
    anneau(v, "corps", (0, -0.5, S.zc + 7.6), (7, 7), 1.2, "rouge")  # écharpe et médaille en cœur
    m = (0, -8.4, S.zc + 2.6)
    for s in G:
        boule(v, "corps", (s * 1.5, m[1], m[2] + 0.8), 2.1, "or")
    v.seg("corps", m, (0, m[1], m[2] - 3), 2.4, 0.5, "or")
    boule(v, "corps", (0, m[1] - 1.8, m[2] + 0.4), 1.2, "rouge")


@forme
def u_axolotl(v):
    S = quad(v, "rose", "rosec", corps=(7.6, 11.5, 6), haut=5, rx=2.4, ex=0.8, pied="rosec", tete=(10.5, 8, 7.6), avance=2)
    # barbe à papa : trois grosses branchies de chaque côté
    for s in G:
        for k, (a, l) in enumerate(((42, 9), (8, 10), (-26, 8))):
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            coul = ("ciel", "rosec", "lavande")[k]
            for n in range(4):
                q = 9 + n * l / 3.4
                boule(v, "tete", (s * ca * q, S.T.y + 3 + n * 0.8, S.T.z + sa * q), 3.7 - n * 0.55, coul if n % 2 == 0 else "blanc", p=2)
    visage(v, S, iris="violet", x=4, l=4, h=5)
    v.motif("tete", -3, int(S.T.z - 2), ["n....n", ".nnnn."], {"n": "rosef"})
    # nuage de sucre sur le dos, piqué de perles
    for x, y, r in ((0, -1, 4.4), (-3, 4, 4.6), (3.4, 5, 4.4), (0, 9, 4.2), (0, 3.5, 5.6)):
        boule(v, "corps", (x, y, S.dos(3) + 0.6), r, "ciel" if (x + y) % 2 < 1 else "rosec", p=2)
    semis(v, ("ciel", "rosec"), ("soufre", "blanc", "neonrose", "menthe"), seuil=4)
    v.seg("corps", (0, 3.5, S.dos(3) + 4), (0, 5, S.dos(3) + 14), 1, 1, "blanc")  # bâtonnet
    for k in range(12):
        a = k * 1.3
        boule(v, "corps", (math.cos(a) * 3, 5 + math.sin(a) * 3, S.dos(3) + 8 + k * 0.7), 3.4 - k * 0.18, "neonrose" if k % 2 else "aqua", p=2)
    queue(v, S, "lezard", "rose", "rosec", lg=0.9)
    voile_y(v, "queue", [(S.yq - 1, S.zq + 2), (S.yq + 8, S.zq + 9), (S.yq + 19, S.zq + 7), (S.yq + 21, S.zq - 1), (S.yq + 12, S.zq - 7), (S.yq + 2, S.zq - 4)], -1, 2, "lavande")


@forme
def u_kitsune(v):
    S = quad(v, "neige", None, corps=(7, 11, 6.8), haut=10, rx=2, pied="lave", tete=(8.4, 7, 7), cou=2, avance=3, griffes="or")
    for n in range(1, 5):
        v.peindre(lambda x, y, z: 3.4 <= z < 5, "or", parties={f"patte{n}"})
    v.tache((0, -8, S.zc), (5.5, 5, 6), "blanc", parties={"corps"})
    museau(v, S, r=(3.6, 4.4, 2.8), coul="blanc", nez="encre")
    visage(v, S, x=2, l=5, h=5, iris="lave")
    oreilles(v, S, "pointe", "neige", "lave", h=10)
    v.peindre(lambda x, y, z: z > S.T.z + 13, "lave", parties={"tete"})
    for s in G:  # marques de joues et du front
        v.tache((s * 6.6, S.T.y - 5, S.T.z - 2), (2, 3, 0.8), "lave", parties={"tete"}, de="neige")
        chaine(v, "tete", [(s * 5.5, S.T.y + 1, S.T.z - 4, 3), (s * 9.5, S.T.y + 3, S.T.z - 7, 0.6)], "blanc")
    boule(v, "tete", (0, S.T.y - 6.4, S.T.z + 5), 1.6, "cyan")
    # neuf queues en éventail, une flamme au bout de chacune
    for k in range(9):
        a = math.radians((k - 4) * 21)
        l = 27 - abs(k - 4) * 0.8
        dx, dz = math.sin(a), math.cos(a)
        y = S.yq + (k % 2) * 3
        p = [(0, S.yq - 1, S.zq, 2.2), (dx * l * 0.35, y + 5, S.zq + dz * l * 0.35, 3.2), (dx * l * 0.72, y + 8, S.zq + 2 + dz * l * 0.72, 4), (dx * l, y + 7, S.zq + 3 + dz * l, 1.8)]
        chaine(v, "queue", p, "neige" if k % 2 else "blanc")
        f = p[-1]
        for coul, r in (("lave", 3.6), ("braise", 2.8), ("soufre", 1.9)) if k % 2 == 0 else (("ocean", 3.6), ("cyan", 2.8), ("blanc", 1.8)):
            q = (f[0] + dx * (3.6 - r) * 2.2, f[1] - (3.6 - r), f[2] + dz * (3.6 - r) * 2.2)
            boule(v, "queue", q, r, coul, p=2)
        v.seg("queue", f[:3], (f[0] + dx * 7.5, f[1] - 1, f[2] + dz * 7.5), 1.8, 0.4, "soufre" if k % 2 == 0 else "cyan")
    anneau(v, "tete", (0, S.T.y + 4.5, S.T.z - 7.5), (6, 5.6), 1.4, "lave")  # grelot
    boule(v, "tete", (0, S.T.y - 2.6, S.T.z - 9.4), 2.4, "or")
    v.box("tete", (-2.5, S.T.y - 5.4, S.T.z - 10), (2.5, S.T.y - 4, S.T.z - 9), "encre")
    for s, y, z in ((1, -3, 20), (-1, 6, 24)):  # feux follets
        flamme(v, "corps", (s * 13, y, z), 2.2, couls=("ocean", "cyan", "blanc"))


@forme
def u_ours(v):
    S = quad(v, "nuit", None, corps=(10.5, 11.5, 9.6), haut=8, rx=3.7, pied="violet", tete=(10.2, 8.4, 8.6), griffes="cyan")
    # bras de galaxie sur la fourrure
    v.peindre(lambda x, y, z: math.sin(math.atan2(z - S.zc, y - 3) * 2 + math.hypot(y - 3, z - S.zc) * 0.55) > 0.45, "violet", parties={"corps"}, de="nuit")
    v.peindre(lambda x, y, z: math.sin(math.atan2(z - S.zc, y - 3) * 2 + math.hypot(y - 3, z - S.zc) * 0.55 - 0.9) > 0.8, "magenta", parties={"corps"}, de="nuit")
    v.peindre(lambda x, y, z: z > S.T.z + 4 + 1.6 * math.sin(x * 0.8 + y * 0.5), "violet", parties={"tete"}, de="nuit")
    museau(v, S, r=(4.8, 3.6, 3.4), coul="lilas", nl=4, bouche="nuitf")
    visage(v, S, x=3, l=5, h=5, iris="cyan")
    oreilles(v, S, "ronde", "nuit", "rose", h=4.2)
    for s in G:  # croissant de lune sur la poitrine
        chaine(v, "corps", [(0, -9.4, S.zc - 3, 1.7), (s * 4, -9, S.zc - 1, 1.5), (s * 5.6, -8, S.zc + 3.4, 0.6)], "soufre")
    semis(v, ("nuit", "violet"), ("blanc", "cyan", "soufre"), seuil=4)
    # planète à anneau sur le dos, comètes en orbite
    p = (0, 7, S.dos(7) + 6)
    boule(v, "corps", p, 6.4, "corail", p=2)
    v.peindre(lambda x, y, z: z > S.dos(7) + 1 and int(z + 0.3 * x) % 5 < 2, "soufre", parties={"corps"}, de="corail")
    anneau_incline(v, "corps", p, 10, "cyan", ep=1.5, pente=0.3, haut=0.8)
    anneau_incline(v, "corps", p, 12.6, "lilas", ep=0.8, pente=0.3, haut=0.7)
    for x, y, z, r, c in ((14, -4, S.zc + 12, 2, "or"), (-14, 2, S.zc + 7, 2.2, "aurore")):
        etoile(v, "corps", (x, y, z), r * 1.9, c, ep=1.1)
    queue(v, S, "pompon", "magenta")
    for s in G:
        cristal(v, "corps", (s * 6.5, -2, S.zc + 7), (s * 11, 0, S.zc + 14), 2, "violet", "cyan")


@forme
def u_dragon(v):
    S = corps_dragon(v, "nacre", "beurre", ["magenta", "neonrose", "rosec"], "or", ["or", "jaunec"], "magenta", corps=(8.6, 11, 8.6), haut=9, cou=9, tete=(9, 7.6, 7.2),
                     rx=3, env=30, h=30, iris="magenta", griffes="or", ch=9, queue_g=None, bracelet="or", crete_lg=5, gemme=None)
    # vraie couronne : cercle, pointes, gemmes, velours
    z = S.T.z + 6.4
    v.ell("tete", (0, S.T.y, z + 2.4), (4.6, 4.6, 3.4), "rouge", p=2.4)
    anneau(v, "tete", (0, S.T.y, z + 1), (6, 6), 1.5, "or")
    for k in range(8):
        a = k / 8 * math.tau
        x, y = math.sin(a) * 6, S.T.y - math.cos(a) * 6
        v.seg("tete", (x, y, z + 1), (x * 1.18, S.T.y - math.cos(a) * 7, z + 8 - 2 * (k % 2)), 1.7, 0.7, "or")
        boule(v, "tete", (x * 1.18, S.T.y - math.cos(a) * 7, z + 8.6 - 2 * (k % 2)), 1.3, "cyan" if k % 2 else "neonrose")
    boule(v, "tete", (0, S.T.y - 6.8, z + 1.4), 1.8, "rouge")
    # collier et gemme royale, orbe au bout de la queue
    anneau(v, "corps", (0, -3.6, S.zc + 7), (7.4, 7), 1.4, "or")
    boule(v, "corps", (0, -9.6, S.zc + 2), 3.4, "or")
    boule(v, "corps", (0, -11.6, S.zc + 2), 2.4, "neonrose", p=1.6)
    b = S.bq
    boule(v, "queue", (b[0], b[1], b[2] + 3), 4, "or")
    boule(v, "queue", (b[0], b[1], b[2] + 3.4), 4.2, "cyan", p=1.6)
    v.seg("queue", (b[0], b[1], b[2] + 6), (b[0], b[1], b[2] + 11), 1.3, 0.5, "or")
    semis(v, ("magenta", "neonrose"), ("jaunec",), seuil=2, parties={"aileG", "aileD"})
    v.peindre(lambda x, y, z: z > S.zc + 2 and (int(y + 60) + int(z)) % 4 == 0 and int(x + 60) % 3 == 0, "or", parties={"corps", "queue"}, de="nacre")


@forme
def u_lion(v):
    S = quad(v, "ambre", "beurre", corps=(9, 12.5, 8.4), haut=11, rx=3, pied="lave", tete=(9.4, 7.6, 8.6), cou=3, avance=4, griffes="blanc")
    # crinière : trois couronnes de feu, du rouge au blanc
    criniere(v, S, ["lave", "braise", "soufre"], r=11, lg=9, pas=24, y=1.5)
    museau(v, S, r=(4.6, 3.8, 3.2), coul="beurre", nez="cendre", nl=4, bouche="cendre")
    visage(v, S, x=2, l=5, h=5, iris="cyan", dk=1)
    # disque solaire et rayons derrière la tête
    aureole(v, "tete", (0, S.T.y + 9, S.T.z), 22, 1.4, "or")
    rayons(v, "tete", (0, S.T.y + 9, S.T.z), 23, 30, 16, "soufre", "blanc")
    etoile(v, "tete", (0, S.T.y - 6.8, S.T.z + 7), 3.4, "cyan", ep=1)
    # fissures de lumière et flammes sur les pattes
    v.peindre(lambda x, y, z: abs((y * 0.8 + z * 0.9 + 3 * math.sin(z * 0.5 + x * 0.3) + 60) % 9) < 1.2 and z > S.zc - 5, "soufre", parties={"corps"}, de="ambre")
    for n, (s, y) in enumerate(((1, -4), (-1, -4), (1, 10), (-1, 10)), 1):
        for d, c in ((-2.6, "lave"), (0, "braise"), (2.6, "soufre")):
            v.seg(f"patte{n}", (s * 6.4 + d * 0.6, y + 2, 4), (s * 7 + d, y + 4.6, 10 - abs(d)), 1.6, 0.4, c)
    # ailes de plasma
    ailes(v, S, ["lave", "braise", "soufre", "blanc"], env=26, h=26, y=6, os="or")
    crete(v, "corps", [(y, S.dos(y)) for y in (2, 7, 12)], "braise", pointe="soufre", r=2.4, lg=7)
    queue(v, S, "fine", "ambre", "lave", lg=1.4)
    flamme(v, "queue", (S.bq[0], S.bq[1] + 2, S.bq[2] + 4), 4.4)
    for x, y, z, r, c in ((17, -8, 14, 2.2, "magenta"), (-17, -4, 20, 1.9, "cyan")):  # petites planètes
        boule(v, "corps", (x, y, z), r, c, p=2)
        anneau_incline(v, "corps", (x, y, z), r + 2, "or", ep=0.6, haut=0.6)


# ------------------------------------------------------------------ œufs : même coquille que ceux des zones, un décor par animal
def oeuf(v, base, tons=None):
    coquille(v, base)
    for (i, j, k), c in v.c.items():
        c[0] = "corps"
        if tons and V["hasard"](i // 2, (j + 1) // 2, (k + i // 2) // 2) < 16:
            c[1] = tons
    return "corps"


def rayon(z):
    t = min(1, z / 23 * 2 - 1)
    return 9 * math.sqrt(max(0, 1 - t * t)) * (1.06 - 0.16 * t)


def sur(a, z, d=0.0):
    a, r = math.radians(a), rayon(z) + d
    return (math.sin(a) * r, -math.cos(a) * r, z)


@forme
def oeuf_u_dodo(v):
    p = oeuf(v, "turq", "turqf")
    v.peindre(lambda x, y, z: z < 6 + 1.5 * abs(math.sin(math.atan2(x, y) * 4)), "creme")
    for k, c in enumerate(("rose", "soufre", "cyan", "violet", "rose")):
        a = math.radians((k - 2) * 24)
        chaine(v, p, [(0, 0, 21, 2), (math.sin(a) * 6, 1, 27, 2.4), (math.sin(a) * 11, 2, 31 - abs(k - 2) * 1.5, 0.7)], c)
    for q in (0, 90):  # ruban de cadeau
        v.peindre(lambda x, y, z, q=q: abs(x if q == 0 else y) < 1.6 and math.hypot(x, y) <= rayon(z) + 0.1, "rouge")
    c = sur(0, 13)
    for s in G:
        v.voile(p, [(0, 13), (s * 8, 17.5), (s * 8, 8.5)], c[1] - 2, 3, "rouge")
    for s in G:
        boule(v, p, (s * 1.5, c[1] - 2.4, 13.8), 2.1, "or")
    v.seg(p, (0, c[1] - 2.4, 13), (0, c[1] - 2.4, 10), 2.3, 0.5, "or")


@forme
def oeuf_u_axolotl(v):
    p = oeuf(v, "rosec", "rose")
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(x, y)) / 30 + z * 0.35 + 40) % 3 == 0, "ciel")
    for k in range(11):  # barbe à papa au pied et au sommet
        a = k / 11 * math.tau
        boule(v, p, (math.sin(a) * 10.5, -math.cos(a) * 10.5, 2.6 + k % 2), 3.4, ("neonrose", "aqua", "blanc")[k % 3], dessous=True, p=2)
    for k in range(14):
        a = k * 1.25
        boule(v, p, (math.cos(a) * (4.6 - k * 0.3), math.sin(a) * (4.6 - k * 0.3), 21 + k * 0.8), 3.4 - k * 0.15, "neonrose" if k % 2 else "aqua", p=2)
    for s in G:
        for k, h in enumerate((17, 13, 9)):
            boule(v, p, (s * 11, 0, h), 2.7, ("ciel", "blanc", "lavande")[k], p=2)
            boule(v, p, (s * 14, 1, h + 1.6 - k * 1.4), 1.9, ("blanc", "neonrose", "blanc")[k], p=2)
    semis(v, ("rosec", "ciel"), ("soufre", "blanc", "menthe"), seuil=5)


@forme
def oeuf_u_kitsune(v):
    p = oeuf(v, "neige", "blanc")
    v.peindre(lambda x, y, z: z < 7 + 3 * abs(math.sin(math.atan2(x, y) * 3.5)), "lave")
    v.peindre(lambda x, y, z: z < 4.5 + 2.6 * abs(math.sin(math.atan2(x, y) * 3.5)), "braise")
    for k in range(9):  # neuf flammes en couronne
        a = math.radians((k - 4) * 38)
        q = (math.sin(a) * 12.5, 1 + math.cos(a) * 9, 5)
        b = ("lave", "braise", "soufre") if k % 2 == 0 else ("ocean", "cyan", "blanc")
        chaine(v, p, [(math.sin(a) * 8, math.cos(a) * 6, 3, 2.6), (*q, 2.8), (q[0] * 1.15, q[1] * 1.1, 14, 2.2), (q[0], q[1], 20, 0.5)], b[0], dessous=True)
        chaine(v, p, [(q[0] * 1.1, q[1] - 1, 8, 2.2), (q[0] * 1.16, q[1] - 0.6, 14, 1.4)], b[1])
        boule(v, p, (q[0] * 1.1, q[1] - 2, 8), 1.5, b[2])
    for s in G:  # oreilles
        v.voile(p, [(s * 2, 18), (s * 8, 29), (s * 9, 15)], -1, 3, "neige")
        v.voile(p, [(s * 4, 19), (s * 7.4, 26), (s * 8, 17)], -2, 1, "lave")
        v.tache(sur(s * 40, 14), (1.2, 3, 0.9), "lave", de="neige")
    c = sur(0, 14)
    boule(v, p, c, 3, "or")
    boule(v, p, (0, c[1] - 1.8, 14), 2, "cyan", p=1.6)


@forme
def oeuf_u_ours(v):
    p = oeuf(v, "nuit", "nuitf")
    v.peindre(lambda x, y, z: math.sin(math.atan2(x, y) * 2 + z * 0.5) > 0.5, "violet")
    v.peindre(lambda x, y, z: math.sin(math.atan2(x, y) * 2 + z * 0.5 - 1) > 0.85, "magenta")
    semis(v, ("nuit", "violet", "nuitf"), ("blanc", "cyan", "soufre"), seuil=6)
    for r, c, e in ((13, "cyan", 1.2), (16, "lilas", 0.8)):
        anneau_incline(v, p, (0, 0, 11), r, c, ep=e, pente=0.32, haut=0.9)
    boule(v, p, (13, -4, 15.4), 2.8, "corail", p=2)
    boule(v, p, (-12.6, 5, 7), 2.2, "aurore", p=2)
    for s in G:
        v.ell(p, (s * 6, 0, 20), (3.4, 2, 3.4), "nuit")
        v.tache((s * 6, -2, 20), (2, 1.6, 2), "rose", de="nuit")
    etoile(v, p, (0, 0, 28), 5, "soufre", ep=1.4)
    etoile(v, p, (0, 0, 28), 2.6, "blanc", ep=1.8)


@forme
def oeuf_u_dragon(v):
    p = oeuf(v, "nacre", "blanc")
    v.peindre(lambda x, y, z: int(z) % 4 == 0 and (int(math.degrees(math.atan2(x, y)) / 12 + z) % 2 == 0), "rosec")
    v.peindre(lambda x, y, z: z < 4.5, "or")
    for s in G:
        v.voile(p, [(s * 7, 11), (s * 13, 23), (s * 22, 25), (s * 20, 18), (s * 22, 12), (s * 16, 13), (s * 13, 7), (s * 7, 8)], 2, 2, "neonrose")
        v.seg(p, (s * 7, 3, 11), (s * 13, 3, 23), 1.5, 1.2, "or")
        v.seg(p, (s * 13, 3, 23), (s * 22, 3, 25), 1.2, 0.7, "or")
        v.seg(p, (s * 13, 3, 23), (s * 20, 3, 14), 0.9, 0.7, "magenta")
    v.ell(p, (0, 0, 22.5), (4.8, 4.8, 3.4), "rouge", p=2.4)
    anneau(v, p, (0, 0, 21), (6.4, 6.4), 1.5, "or")
    for k in range(8):
        a = k / 8 * math.tau
        x, y = math.sin(a) * 6.4, -math.cos(a) * 6.4
        v.seg(p, (x, y, 21), (x * 1.2, y * 1.2, 29 - 2 * (k % 2)), 1.7, 0.7, "or")
        boule(v, p, (x * 1.2, y * 1.2, 29.6 - 2 * (k % 2)), 1.4, "cyan" if k % 2 else "neonrose")
    c = sur(0, 11)
    boule(v, p, c, 3.6, "or")
    boule(v, p, (0, c[1] - 1.8, 11), 2.6, "neonrose", p=1.6)
    for a in (-55, 55, 180, 120, -120):
        boule(v, p, sur(a, 4.5, 0.4), 1.5, "cyan", p=1.6)


@forme
def oeuf_u_lion(v):
    p = oeuf(v, "ambre", "orange")
    v.peindre(lambda x, y, z: abs((math.atan2(x, -y) * 4 + z * 0.9 + 2 * math.sin(z * 0.7) + 60) % 7) < 1.3, "soufre")
    v.peindre(lambda x, y, z: z < 4 + 2 * abs(math.sin(math.atan2(x, y) * 5)), "lave")
    aureole(v, p, (0, 4, 13), 17, 1.4, "or")  # soleil derrière, crinière de feu autour
    rayons(v, p, (0, 4, 13), 18, 23, 16, "soufre", "blanc")
    for k in range(18):
        a = k / 18 * math.tau
        l = 14 if k % 2 else 12
        v.seg(p, (math.sin(a) * 7, 3, 13 + math.cos(a) * 9), (math.sin(a) * l, 3.6, 13 + math.cos(a) * (l + 1.4)), 2.4, 0.6, "lave" if k % 2 else "braise", dessous=True)
    c = sur(0, 13)
    etoile(v, p, (0, c[1] - 0.6, 13), 5, "blanc", ep=1.3)
    boule(v, p, (0, c[1] - 1, 13), 2.3, "cyan", p=1.6)
    for a in (-70, -35, 35, 70):
        flamme(v, p, sur(a, 3, 1.6), 1.8)


IDENTS = [*HAUTS, *(f"oeuf_{i}" for i in HAUTS)]
CANONS = (101, 102, 103)


def haut(ident):
    return HAUTS.get(ident, OEUF)


def photos(dossier, choix, t=420):
    dossier = pathlib.Path(dossier)
    dossier.mkdir(parents=True, exist_ok=True)
    for ident in IDENTS:
        if choix and ident not in choix:
            continue
        sc = B["scene"]()
        mat, img = HD["materiau"](peau(ident), V, bpy)
        _, _, objets, infos = B["construire"](sc, ident, haut(ident), mat)
        apercu = V["materiau_apercu"](img)
        for o in objets:
            o.data.materials[0] = apercu
        V["photo"](sc, objets, dossier / f"{ident}.png", res=t)
        print("BILAN", ident, len(objets), sum(i["triangles"] for i in infos.values()), max(i["triangles"] for i in infos.values()), flush=True)


def peau(ident):
    return {"u_dodo": "plumes", "u_dragon": "ecailles", "u_axolotl": "lisse"}.get(ident, "lisse" if ident.startswith("oeuf") else "fourrure")


def canons():
    f = {"__file__": str(ICI / "voxel_force.py")}
    exec(compile((ICI / "voxel_force.py").read_text(encoding="utf-8"), f["__file__"], "exec"), f)
    return f


def planche(dossier, t=420):
    noms = [*IDENTS, *(f"canon_{i}" for i in CANONS)]
    fond = np.empty((3 * t, 6 * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for n, nom in enumerate(noms):
        a = V["lire"](pathlib.Path(dossier) / f"{nom}.png")
        y, x = (2 - n // 6) * t, n % 6 * t
        al = a[..., 3:4]
        fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    V["ecrire"](fond, V["ASSETS"] / "apercu_uniques.png")


def packs():
    sc = B["scene"]()
    vide = bpy.data.materials.new("Peau")
    vide.use_nodes = True
    tex = vide.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.new("peau", 8, 8)
    vide.node_tree.links.new(tex.outputs["Color"], next(n for n in vide.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    tout = []
    for n, ident in enumerate(IDENTS):
        _, racine, objets, _ = B["construire"](sc, ident, haut(ident), vide)
        for o in objets:
            o.location = (-o.location.x, -o.location.y, o.location.z)  # demi-tour, comme voxel_bestiaire.packs
            o.data.transform(Matrix.Diagonal((-1, -1, 1, 1)))
        racine.location = (n % 6 * 30, n // 6 * 30, 0)
        tout += [racine, *objets]
    B["exporter"](sc, V["ASSETS"] / "uniques.glb", tout)
    f = canons()
    sc = f["V"]["scene_zoo"]()
    bpy.context.window.scene = sc
    mat, _ = f["materiau"]()
    for k, i in enumerate(CANONS):
        f["construire"]("canon", i, sc, mat, (k * 20, 0, 0))
    B["exporter"](sc, V["ASSETS"] / "uniques_canons.glb", [o for o in sc.collection.objects if o.get("zoo")])


if __name__ == "__main__" and "--" in sys.argv:
    quoi, dossier, *mots = sys.argv[sys.argv.index("--") + 1:]
    if quoi == "photos":
        photos(dossier, mots)
        if not mots or "canons" in mots:
            print(canons()["apercus"]("canon", CANONS, dossier, res=420))
        if not mots:
            planche(dossier)
    else:
        packs()
