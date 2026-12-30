"""
Rôle    : les 50 œufs du jeu : 10 familles de zones x 5 paliers de plus en plus riches -> assets/bestiaire_oeufs.glb,
          et la planche assets/apercu_bestiaire_oeufs.png (chaque famille aux couleurs d'une de ses zones).
          Sans texture : chaque œuf est découpé en rôles (base, fonce, clair, accent, orne, lueur) que
          shared/Creature.luau colorie avec la couleur de la zone. Objets : oeuf_<famille>_<palier>_<role>.
          Usage : blender --background --factory-startup --python voxel_bestiaire_oeufs.py -- <dossier des vignettes>
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib, re, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

ICI = pathlib.Path(__file__).resolve().parent
B = {"__file__": str(ICI / "voxel_bestiaire.py"), "__name__": "voxel_bestiaire"}
exec(compile((ICI / "voxel_bestiaire.py").read_text(encoding="utf-8"), B["__file__"], "exec"), B)
V, C = B["V"], B["C"]
chaine, anneau, coquille, bande, etoile, aureole, rayons, cristal = (C[n] for n in ("chaine", "anneau", "coquille", "bande", "etoile", "aureole", "rayons", "cristal"))
boule, feuille, fleur, flamme, voile_y, eclair, nuage, roue = (C[n] for n in ("boule", "feuille", "fleur", "flamme", "voile_y", "eclair", "nuage", "roue"))
G = (1, -1)
HAUTEURS = (3.4, 3.8, 4.4, 5.0, 5.8)  # studs, ornements compris
ROLES = {"vert": "base", "vertf": "fonce", "vertc": "clair", "rouge": "accent", "or": "orne", "cyan": "lueur"}
BASE, FONCE, CLAIR, ACCENT, ORNE, LUEUR = ROLES
# mêmes couleurs d'accent que Creature.luau (planche seulement)
ACCENTS = dict(terre=(96, 200, 72), desert=(214, 96, 52), glace=(236, 250, 255), roche=(74, 70, 84), eau=(255, 126, 112), ciel=(255, 255, 255),
               espace=(150, 84, 240), dragon=(190, 34, 48), mythe=(250, 244, 226), fantaisie=(255, 120, 190))
O = "oeuf"
R, H = 9, 23


def rayon(z):
    t = z / H * 2 - 1
    return R * math.sqrt(max(0, 1 - t * t)) * (1.06 - 0.16 * t)


def sur(a, z, d=0.0):
    """Point de la coquille ; a en degrés (0 = devant), d = distance à la surface."""
    a = math.radians(a)
    r = rayon(z) + d
    return (math.sin(a) * r, -math.cos(a) * r, z)


def tour(n, z, d=0.0, decal=0.0):
    return [sur(360 * (k + decal) / n, z, d) for k in range(n)]


def pois(v, coul, n, r, graine=0):
    for k in range(n):
        v.tache(sur(k * 137.5 + graine, 4 + (k * 7.3 + graine) % 15), (r, r, r), coul, de=BASE)


def gemme(v, z, r=2.2):
    c = sur(0, z)
    boule(v, O, c, r + 1.1, ORNE, p=2.4)
    boule(v, O, (c[0], c[1] - 1.4, z), r, LUEUR, p=1.6)


# ------------------------------------------------------------------ ornements par famille ; n = palier 2..5
def terre(v, n):
    bande(v, 0, 6, CLAIR, dents=3)
    for k, a in enumerate((-10, 120, 230)[:n]):  # feuilles au sommet
        q = sur(a, 21)
        feuille(v, O, (0, 0, 22), (q[0] * 1.9, q[1] * 1.9, 25 + k), ACCENT, r=1.8)
    if n >= 3:
        for a, z in ((-35, 12), (40, 9), (150, 14), (-130, 10)):
            fleur(v, O, sur(a, z, 0.4), 1.7, CLAIR if a < 0 else ACCENT, ORNE, plan="y")
    if n >= 4:  # liane qui grimpe
        for k in range(40):
            boule(v, O, sur(k * 22, 3 + k * 0.45, 0.4), 1, ACCENT)
        for k in range(4, 40, 6):
            q = sur(k * 22, 3 + k * 0.45, 0.6)
            feuille(v, O, q, (q[0] * 1.35, q[1] * 1.35, q[2] + 3), ACCENT, r=1.4)
        gemme(v, 12)
    if n == 5:
        for x, y, z, r in ((0, 0, 28, 3), (-6, -1, 26, 2.2), (6, -1, 26, 2.2)):
            fleur(v, O, (x, y, z), r, ORNE, LUEUR)
        for q in tour(8, 2.5, 3.5):
            feuille(v, O, (q[0] * 0.7, q[1] * 0.7, 1), (q[0] * 1.2, q[1] * 1.2, 5), ACCENT, r=2)


def desert(v, n):
    bande(v, 6, 9, CLAIR, dents=3, pas=8)
    bande(v, 12, 14, ACCENT, dents=3, pas=8)
    if n >= 3:  # soleil gravé et bandeau d'or
        anneau(v, O, (0, 0, 4), (rayon(4), rayon(4)), 1.1, ORNE)
        c = sur(0, 14)
        rayons(v, O, (0, c[1] - 0.3, 14), 2.5, 5.5, 8, ORNE, ORNE)
        boule(v, O, c, 2.8, ORNE)
    if n >= 4:
        for q in tour(8, 20, 0):
            v.seg(O, (q[0], q[1], 20), (q[0] * 1.25, q[1] * 1.25, 25), 1.2, 0.5, ORNE)
        gemme(v, 14)
        v.seg(O, (0, 0, 22), (0, 0, 27), 2, 0.5, ACCENT)
    if n == 5:  # ailes de scarabée, disque solaire
        for s in G:
            v.voile(O, [(s * 8, 8), (s * 14, 19), (s * 20, 21), (s * 19, 14), (s * 15, 9), (s * 8, 5)], 0, 2, ACCENT)
            v.peindre(lambda x, y, z: abs(x) > 9 and int(abs(x) + z * 0.4) % 4 == 0, ORNE, de=ACCENT)
        v.ell(O, (0, 0, 31), (4.4, 1.6, 4.4), LUEUR)
        aureole(v, O, (0, 0, 31), 5, 1, ORNE)


def glace(v, n):
    bande(v, 17, 30, ACCENT, dents=4, pas=7)
    if n >= 3:  # stalactites de givre, flocon
        for q in tour(9, 15, 0.2):
            v.seg(O, q, (q[0] * 1.02, q[1] * 1.02, 10), 1.2, 0.4, ACCENT)
        c = sur(0, 9)
        for k in range(3):
            a = math.pi * k / 3
            v.seg(O, (math.cos(a) * 3.4, c[1] - 0.3, 9 + math.sin(a) * 3.4), (-math.cos(a) * 3.4, c[1] - 0.3, 9 - math.sin(a) * 3.4), 0.8, 0.8, CLAIR)
    if n >= 4:
        for k, q in enumerate(tour(7, 3, 0)):
            cristal(v, O, (q[0] * 0.8, q[1] * 0.8, 1), (q[0] * 1.5, q[1] * 1.5, 8 + k % 2 * 3), 1.8, CLAIR, LUEUR)
        gemme(v, 9)
    if n == 5:
        for x, h in ((0, 12), (-4, 8), (4, 8), (-7, 4), (7, 4)):
            cristal(v, O, (x * 0.7, 0, 20), (x * 1.6, 0, 22 + h), 2, CLAIR, LUEUR)
        anneau(v, O, (0, 0, 20.5), (rayon(20.5) + 1, rayon(20.5) + 1), 1.1, ORNE)


def roche(v, n):
    v.peindre(lambda x, y, z: int(z * 0.45 + math.sin(math.atan2(x, y) * 3) * 1.2 + 20) % 3 == 0, FONCE, de=BASE)
    v.peindre(lambda x, y, z: abs((math.atan2(x, -y) * 4 + z * 0.8 + 2 * math.sin(z * 0.6) + 60) % 8) < 0.9, ACCENT)
    if n >= 3:  # plaques et veines qui luisent
        for q in tour(6, 5, 0) + tour(5, 13, 0, 0.5):
            v.ell(O, q, (2.8, 2.8, 2.2), ACCENT, p=4)
        v.peindre(lambda x, y, z: abs((math.atan2(x, -y) * 4 + z * 0.8 + 2 * math.sin(z * 0.6) + 64) % 8) < 0.8, LUEUR, de=BASE)
    if n >= 4:
        for k, (a, z) in enumerate(((-40, 17), (50, 15), (150, 18), (-120, 14))):
            p = sur(a, z)
            cristal(v, O, (p[0] * 0.8, p[1] * 0.8, z), (p[0] * 1.9, p[1] * 1.9, z + 8), 1.9, CLAIR, LUEUR)
        gemme(v, 9)
    if n == 5:
        for x, y, h in ((0, 0, 12), (-3.5, 1, 8), (3.5, -1, 9), (0, 4, 7)):
            cristal(v, O, (x * 0.6, y * 0.6, 20), (x * 1.8, y * 1.8, 21 + h), 2.2, CLAIR, LUEUR)
        for k in range(7):  # pierres en orbite
            a = math.tau * k / 7
            v.ell(O, (math.cos(a) * 15, math.sin(a) * 15, 6 + k % 3 * 3), (1.8, 1.8, 1.8), ACCENT if k % 2 else ORNE, p=4)


def eau(v, n):
    for z in (5, 10):
        v.peindre(lambda x, y, d: 0 <= d - z - 1.2 * math.sin(math.atan2(x, y) * 6) < 2, CLAIR)
    if n >= 3:  # nageoires et bulles
        for s in G:
            v.voile(O, [(s * 7, 14), (s * 14, 18), (s * 12, 12), (s * 14, 8), (s * 8, 8)], 0, 2, ACCENT)
        for a, z in ((-50, 16), (35, 17), (60, 5), (-30, 4), (170, 12)):
            boule(v, O, sur(a, z, 0.6), 1.5, CLAIR)
    if n >= 4:  # coquillage et crête
        voile_y(v, O, [(-4, 20), (-3, 28), (1, 26), (4, 27), (6, 20)], -1, 2, ACCENT)
        c = sur(0, 11)
        for k in range(5):
            a = math.radians(-60 + k * 30)
            v.seg(O, (0, c[1] - 0.5, 8.5), (math.sin(a) * 4.5, c[1] - 0.5, 8.5 + math.cos(a) * 4.8), 0.8, 1.3, ORNE)
        boule(v, O, (0, c[1] - 1.5, 8.5), 1.6, LUEUR)
    if n == 5:  # vagues au pied, trident
        for q in tour(10, 2, 3):
            boule(v, O, (q[0], q[1], 2), 3, CLAIR, dessous=True)
            boule(v, O, (q[0] * 1.12, q[1] * 1.12, 4.6), 1.6, LUEUR, dessous=True)
        v.seg(O, (0, 1, 20), (0, 1, 34), 1, 1, ORNE)
        for x in (-4, 0, 4):
            v.seg(O, (x, 1, 30), (x, 1, 36 + (x == 0) * 2), 1.1, 0.5, ORNE)
        v.box(O, (-4.8, 0, 29), (4.8, 2, 31), ORNE)


def ciel(v, n):
    v.peindre(lambda x, y, z: z < 6 + 1.6 * abs(math.sin(math.atan2(x, y) * 4)), ACCENT)
    pois(v, CLAIR, 5, 1.8, 40)
    if n >= 3:  # collerette de nuages
        for k, q in enumerate(tour(9, 3, 1.5)):
            boule(v, O, (q[0], q[1], 2.8 + k % 2), 3, ACCENT, dessous=True)
    if n >= 4:  # ailes
        for s in G:
            for k in range(4):
                a = math.radians(62 - k * 24)
                chaine(v, O, [(s * 7, 1, 13, 1.8), (s * (7 + math.cos(a) * 7), 2, 13 + math.sin(a) * 7, 1.9), (s * (7 + math.cos(a) * (13 - k)), 2, 13 + math.sin(a) * (13 - k), 0.7)], ACCENT)
            v.seg(O, (s * 7, 0.6, 13), (s * 13, 1, 22), 1.4, 0.8, ORNE)
        gemme(v, 13)
    if n == 5:
        aureole(v, O, (0, 1, 28), 5.4, 1, ORNE)
        etoile(v, O, (0, 0.6, 28), 3.4, LUEUR, ep=1.2)
        for s in G:
            eclair(v, O, (s * 15, -3, 12), 9, LUEUR, r=1.2, s=s)


def espace(v, n):
    for k in range(16):
        v.tache(sur(k * 137.5, 3 + k * 1.15), (0.9, 0.9, 0.9), CLAIR if k % 3 else LUEUR)
    bande(v, 10, 12, ACCENT)

    def orbite(r, coul, pente, z=11, ep=1.0):
        def test(x, y, d):
            return abs(math.hypot(x, y) - r) <= ep and abs(d - z - x * pente) <= 0.9
        v.forme(O, (-r - 2, -r - 2, 0), (r + 2, r + 2, z + r), test, coul, dessous=True)
    if n >= 3:
        orbite(13, ORNE, 0.25)
    if n >= 4:
        orbite(15.4, ACCENT, 0.25)
        gemme(v, 16, 1.8)
        for q, r in (((12.6, -3, 14.4), 2.4), ((-12.6, 3, 7.6), 2)):
            boule(v, O, q, r, CLAIR)
    if n == 5:
        orbite(16.5, LUEUR, -0.5, z=12, ep=0.9)
        for s in G:
            chaine(v, O, [(s * 2, 0, 21, 1), (s * 5, -1, 27, 0.9), (s * 6, -2, 30, 0.9)], ORNE)
            boule(v, O, (s * 6, -2, 32), 2.2, LUEUR)
        etoile(v, O, (0, 0, 29), 4, ORNE, ep=1.3)
        etoile(v, O, (0, 0, 29), 2.2, LUEUR, ep=1.6)


def dragon(v, n):
    # écailles en quinconce
    v.peindre(lambda x, y, z: int(z) % 4 == 0 or int(math.degrees(math.atan2(x, y)) / 20 + (int(z) // 4 % 2) * 0.5 + 40) != int(math.degrees(math.atan2(x, y)) / 20 + (int(z) // 4 % 2) * 0.5 + 40.12), FONCE, de=BASE)
    v.peindre(lambda x, y, z: z < 5, CLAIR)
    for s in G:  # cornes
        chaine(v, O, [(s * 4, 0, 18, 2), (s * 8, 1, 23, 1.6), (s * (8 + n * 0.5), 3, 25 + n, 0.5)], ACCENT if n < 4 else ORNE)
    if n >= 3:
        for y, z in ((2, 21), (6, 17), (8.4, 12), (9, 7)):  # crête dans le dos
            v.seg(O, (0, y, z), (0, y + 4, z + 4), 1.6, 0.4, ACCENT)
        for a in (-24, 0, 24):
            v.seg(O, sur(a, 4), sur(a, 1.4, 2.5), 1.4, 0.5, ORNE)
    if n >= 4:  # petites ailes
        for s in G:
            v.voile(O, [(s * 7, 12), (s * 13, 22), (s * 20, 23), (s * 18, 17), (s * 20, 12), (s * 15, 13), (s * 13, 8), (s * 7, 9)], 2, 2, ACCENT)
            v.seg(O, (s * 7, 3, 12), (s * 13, 3, 22), 1.4, 1.1, ORNE)
            v.seg(O, (s * 13, 3, 22), (s * 20, 3, 23), 1.1, 0.7, ORNE)
        gemme(v, 12, 2.6)
    if n == 5:  # queue enroulée, fissures de feu, flamme
        chaine(v, O, [(*sur(200, 2, 3), 3), (*sur(130, 2, 3.4), 2.8), (*sur(60, 2, 3.6), 2.4), (*sur(0, 2, 4), 1.8), (*sur(-40, 3, 4.4), 0.8)], ACCENT)
        v.peindre(lambda x, y, z: abs((math.atan2(x, -y) * 4 + z * 0.9 + 2 * math.sin(z * 0.8) + 60) % 9) < 0.9 and z > 5, LUEUR, de=BASE)
        flamme(v, O, (0, 0, 24), 2.8, couls=(ACCENT, ORNE, LUEUR))


def mythe(v, n):
    bande(v, 5, 7, ORNE)
    bande(v, 15, 17, ACCENT)
    if n >= 3:  # frise et laurier
        for q in tour(12, 11, 0.2):
            v.box(O, (q[0] - 1, q[1] - 1, 8), (q[0] + 1, q[1] + 1, 14), ACCENT)
        for s in G:
            for k in range(5):
                q = sur(s * (30 + k * 26), 19.5, 0.4)
                feuille(v, O, q, (q[0] * 1.3, q[1] * 1.3, 23), ORNE, r=1.2)
    if n >= 4:  # socle de marbre et couronne
        v.ell(O, (0, 0, 1.2), (12, 12, 1.6), ACCENT, p=4, dessous=True)
        anneau(v, O, (0, 0, 2.6), (11, 11), 0.9, ORNE, dessous=True)
        anneau(v, O, (0, 0, 22), (5, 5), 1.2, ORNE)
        for q in tour(6, 0, 0) and [(math.sin(k * math.tau / 6) * 5, -math.cos(k * math.tau / 6) * 5) for k in range(6)]:
            v.seg(O, (q[0], q[1], 22), (q[0] * 1.2, q[1] * 1.2, 27), 1.2, 0.6, ORNE)
        gemme(v, 11)
    if n == 5:
        aureole(v, O, (0, 5, 15), 16, 1, ORNE)
        rayons(v, O, (0, 5, 15), 17, 21, 16, ORNE, LUEUR)
        etoile(v, O, (0, 0, 28), 3.4, LUEUR, ep=1.2)


def fantaisie(v, n):
    v.peindre(lambda x, y, z: int(math.degrees(math.atan2(x, y)) / 30 + z * 0.35 + 40) % 3 == 0, CLAIR)
    if n >= 3:
        v.peindre(lambda x, y, z: int(math.degrees(math.atan2(x, y)) / 30 + z * 0.35 + 40) % 3 == 1, ACCENT)
        for q in tour(8, 5, 0.3):
            boule(v, O, q, 1.6, ORNE)
    if n >= 4:  # grand nœud
        c = sur(0, 13)
        for s in G:
            v.voile(O, [(0, 13), (s * 8, 17), (s * 8, 9)], c[1] - 2, 3, ACCENT)
            v.seg(O, (0, c[1] - 1, 12), (s * 5, c[1] - 1, 5), 1.4, 1.1, ACCENT)
        boule(v, O, (0, c[1] - 1.6, 13), 2.4, LUEUR)
        anneau(v, O, (0, 0, 13), (rayon(13), rayon(13)), 1.2, ACCENT, dessous=True)
    if n == 5:  # chapeau de fête et confettis
        v.seg(O, (0, 0, 20), (0, 0, 33), 5.4, 0.8, ORNE)
        v.peindre(lambda x, y, z: z > 21 and int(z + math.atan2(x, y) * 1.6 + 40) % 4 < 2, ACCENT, de=ORNE)
        boule(v, O, (0, 0, 34), 2.4, LUEUR)
        for k in range(12):
            a = k * 2.4
            v.box(O, (math.cos(a) * 14 - 1, math.sin(a) * 14 - 1, 3 + k * 2), (math.cos(a) * 14 + 1, math.sin(a) * 14 + 1, 5 + k * 2), (ACCENT, ORNE, LUEUR, CLAIR)[k % 4])


FAMILLES = dict(terre=terre, desert=desert, glace=glace, roche=roche, eau=eau, ciel=ciel, espace=espace, dragon=dragon, mythe=mythe, fantaisie=fantaisie)


def construire(sc, famille, n, mats):
    v = V["Vox"]()
    coquille(v, BASE, r=R, h=H)
    if n == 1:
        pois(v, CLAIR, 7, 2.2)
    else:
        FAMILLES[famille](v, n)
    for (i, j, k), c in v.c.items():  # moucheture : un rôle à part, il suit la couleur de la zone
        if c[1] == BASE and V["hasard"](i // 2, (j + 1) // 2, (k + (i // 2)) // 2) < 15:
            c[1] = FONCE
    zs = [c[2] for c in v.c]
    u = HAUTEURS[n - 1] / (max(zs) + 1 - min(zs))
    groupes = {}
    for coins, coul in V["maillage"]({c: d[1] for c, d in v.c.items()}):
        groupes.setdefault(ROLES[coul], []).append(coins)
    nom = f"oeuf_{famille}_{n}"
    racine = V["poser"](sc, nom, None)
    objets = []
    for role, quads in groupes.items():
        index, verts, faces = {}, [], []
        for coins in quads:
            f = []
            for p in map(tuple, coins):
                if p not in index:
                    index[p] = len(verts)
                    verts.append(((p[0]) * u, (p[1]) * u, (p[2] - min(zs)) * u))
                f.append(index[p])
            faces.append(f)
        me = bpy.data.meshes.new(f"{nom}_{role}")
        me.from_pydata(verts, [], faces)
        me.materials.append(mats[role])
        objets.append(V["poser"](sc, f"{nom}_{role}", me, racine))
        assert len(faces) * 2 < 20000, nom
    return racine, objets


def materiaux(zone=None, accent=None):
    """Couleurs de travail pour la planche, blanc neutre pour l'export."""
    base = zone or (200, 200, 200)

    def mel(a, b, t):
        return tuple(x + (y - x) * t for x, y in zip(a, b))
    couls = dict(base=base, fonce=mel(base, (0, 0, 0), 0.2), clair=mel(base, (255, 255, 255), 0.55), accent=accent or (255,) * 3, orne=(255, 196, 60), lueur=mel(base, (255, 255, 255), 0.75))
    mats = {}
    for role, c in couls.items():
        m = bpy.data.materials.get("Oeuf_" + role) or bpy.data.materials.new("Oeuf_" + role)
        m.use_nodes = True
        nt = m.node_tree
        if zone:  # ombrage sans lumière, comme voxel.materiau_apercu
            nt.nodes.clear()
            geo, dot = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeVectorMath")
            dot.operation = "DOT_PRODUCT"
            dot.inputs[1].default_value = Vector((-0.35, -0.55, 0.76)).normalized()
            rampe = nt.nodes.new("ShaderNodeMapRange")
            for i, x in enumerate((-0.3, 0.8, 0.34, 1.08), 1):
                rampe.inputs[i].default_value = x
            if role == "lueur":
                rampe.inputs[3].default_value = rampe.inputs[4].default_value = 1.1
            mul, em, out = nt.nodes.new("ShaderNodeVectorMath"), nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
            mul.operation = "SCALE"
            mul.inputs[0].default_value = [(x / 255) ** 2.2 for x in c]
            for a, b in ((geo.outputs["Normal"], dot.inputs[0]), (dot.outputs["Value"], rampe.inputs[0]), (rampe.outputs[0], mul.inputs["Scale"]), (mul.outputs[0], em.inputs["Color"]), (em.outputs[0], out.inputs["Surface"])):
                nt.links.new(a, b)
        mats[role] = m
    return mats


def tout(dossier, t=300):
    dossier = pathlib.Path(dossier)
    dossier.mkdir(parents=True, exist_ok=True)
    zones = re.findall(r'nom = "([^"]+)".*?rgb\((\d+), (\d+), (\d+)\), famille = "(\w+)"', (ICI.parent / "src/shared/Zones.luau").read_text(encoding="utf-8"))
    assert len(zones) == 70 and {z[4] for z in zones} == set(FAMILLES)
    # export d'abord, avec des matières neutres (jamais passées par l'ombrage de la planche)
    sc = B["scene"]()
    mats, tris = materiaux(), 0
    for f, famille in enumerate(FAMILLES):
        for n in range(1, 6):
            racine, objets = construire(sc, famille, n, mats)
            for o in objets:
                o.data.transform(Matrix.Diagonal((-1, -1, 1, 1)))  # demi-tour, comme les animaux
                tris += len(o.data.polygons) * 2
            racine.location = (n * 10, f * 10, 0)
    B["exporter"](sc, V["ASSETS"] / "bestiaire_oeufs.glb")
    print("OEUFS", tris, "triangles", flush=True)
    fond = np.empty((5 * t, 10 * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for f, famille in enumerate(FAMILLES):
        z = [z for z in zones if z[4] == famille]
        coul = tuple(map(int, z[len(z) // 2][1:4]))
        for n in range(1, 6):
            sc = B["scene"]()
            _, objets = construire(sc, famille, n, materiaux(coul, ACCENTS[famille]))
            chemin = dossier / f"oeuf_{famille}_{n}.png"
            V["photo"](sc, objets, chemin, res=t)
            a = V["lire"](chemin)
            y, x = (5 - n) * t, f * t
            al = a[..., 3:4]
            fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    V["ecrire"](fond, V["ASSETS"] / "apercu_bestiaire_oeufs.png")


tout(sys.argv[sys.argv.index("--") + 1])
