"""
Rôle    : meshes voxel des enclos (3 biomes et le chantier), de la piste d'atterrissage, des boutons
          d'amélioration et du nid d'éclosion -> assets/enclos_pack<n>.glb, assets/apercu_enclos.png et
          src/shared/EnclosMesures.luau. Moteur et outils : voxel_village.py.
          Les pièces « s_ » (piste) n'ont pas de couleur à elles : une partie par rôle, teintée en jeu aux
          couleurs de la zone (client/DecorZones). Hauteurs sous 1,2 stud là où le joueur marche.
          Usage : blender -b --factory-startup -P voxel_enclos.py -- <dossier des essais> [tout | id id…]
          Repère : Y en haut, origine au sol, en studs. Enclos : 36 × 76, l'entrée est du côté -Z.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib, sys
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import voxel_village as A

C, Plan, melange, rgb = A.C, A.Plan, A.melange, A.rgb
GRIS = (0.6, 0.6, 0.6)  # pièces teintées en jeu
L, P = 36.0, 76.0

BIOMES = {
    "prairie": dict(sols=(rgb(96, 212, 52), rgb(122, 230, 66)), chemin=rgb(246, 218, 140), chemin2=rgb(232, 196, 116), bois=rgb(226, 134, 58),
                    bois2=rgb(186, 98, 42), pied="pierreF", fleurs=("rose", "jaune", "blanc", "rouge"), touffe=("feuille", "feuilleClaire"),
                    arbres=("pomme", "cerisier", "chene", "pomme", "cerisier"), toit=rgb(232, 62, 66), mur=rgb(240, 226, 204)),
    "foret": dict(sols=(rgb(50, 148, 62), rgb(66, 168, 70)), chemin=rgb(150, 108, 70), chemin2=rgb(128, 90, 58), bois=rgb(140, 88, 52),
                  bois2=rgb(98, 60, 38), pied="grisFonce", fleurs=("rouge", "blanc", "orange"), touffe=("sapin", "feuille"),
                  arbres=("sapin", "champignon", "sapin", "sapin", "champignon"), toit=rgb(34, 128, 78), mur=rgb(156, 100, 60)),
    "cristal": dict(sols=(rgb(116, 92, 214), rgb(136, 112, 232)), chemin=rgb(206, 196, 255), chemin2=rgb(176, 164, 244), bois=rgb(96, 210, 246),
                    bois2=rgb(62, 44, 124), pied=rgb(58, 40, 112), fleurs=("cyan", "rose", "blanc"), touffe=(rgb(170, 110, 255), rgb(110, 220, 255)),
                    arbres=("gemme", "gemme", "gemme", "gemme", "gemme"), toit=rgb(152, 74, 236), mur=rgb(92, 72, 176)),
}


# ------------------------------------------------------------------ petites pièces
def fleur(p, x, z, coul, y=0.3):
    p.b(x, y, z, 0.35, 0.9, 0.35, "feuille")
    p.b(x, y + 0.8, z, 1.1, 0.4, 0.4, coul)
    p.b(x, y + 0.8, z, 0.4, 0.4, 1.1, coul)
    p.b(x, y + 1.0, z, 0.45, 0.4, 0.45, "jaune" if coul != "jaune" else "orange")


def herbe(p, x, z, coul, y=0.2):
    for dx, dz, h in ((0, 0, 1.5), (0.5, 0.3, 1.0), (-0.5, 0.2, 1.1), (0.1, -0.5, 0.8)):
        p.b(x + dx, y, z + dz, 0.45, h * p.rng.uniform(0.8, 1.2), 0.45, coul)


def rocher(p, x, z, k, coul, mousse=None):
    p.b(x, 0, z, 3.4 * k, 2.2 * k, 2.8 * k, coul, "roche")
    p.b(x + 1.5 * k, 0, z + 0.8 * k, 1.9 * k, 1.3 * k, 1.8 * k, coul, "roche")
    if mousse:
        p.b(x, 2 * k, z, 2.4 * k, 0.5 * k, 2 * k, mousse, "touffe")


def gemme(p, x, z, k, a, b):
    """Bouquet de cristaux penchés."""
    for dx, dz, h, l, inc, c in ((0, 0, 6, 1.7, 0, a), (1.3, 0.3, 4.2, 1.3, -18, b), (-1.2, 0.5, 3.7, 1.2, 20, a), (0.3, -1.2, 2.8, 1.1, 8, b), (-0.4, 1.4, 2.2, 1, -10, a)):
        c = C.get(c, c) if isinstance(c, str) else c
        p.b(x + dx * k, 0, z + dz * k, l * k, h * k, l * k, c, r=(0, 20, inc))
        p.b(x + dx * k * 1.25, h * k * 0.86, z + dz * k, l * 0.55 * k, h * 0.24 * k, l * 0.55 * k, melange(c, (1, 1, 1), 0.45), r=(0, 20, inc))
    p.b(x, 0, z, 4.4 * k, 0.7 * k, 4 * k, rgb(58, 40, 112), "roche")


def arbre(p, x, z, k, essence):
    if essence == "gemme":
        return gemme(p, x, z, k * 1.15, "cyan" if p.rng.random() < 0.5 else rgb(196, 120, 255), "rose")
    if essence == "champignon":
        p.b(x, 0, z, 2 * k, 5.4 * k, 2 * k, "creme", "rond")
        p.b(x, 4.6 * k, z, 4 * k, 0.8 * k, 4 * k, "creme", "rond")
        p.b(x, 5.2 * k, z, 8 * k, 1.6 * k, 8 * k, "rouge", "rond")
        p.b(x, 6.8 * k, z, 6.2 * k, 1.3 * k, 6.2 * k, "rouge", "rond")
        p.b(x, 8.1 * k, z, 3.4 * k, 0.8 * k, 3.4 * k, "rouge", "rond")
        for dx, y, dz, t in ((2.6, 6.2, 2, 1.5), (-2.8, 6.2, 1.2, 1.6), (0.4, 8.5, 0.4, 1.5), (-1, 6.6, -2.9, 1.4), (3.2, 5.8, -1.8, 1.3), (-0.4, 6, 3.8, 1.3)):
            p.b(x + dx * k, y * k, z + dz * k, t * k, 0.9 * k, t * k, "blanc")
        return
    if essence == "sapin":
        p.b(x, 0, z, 1.6 * k, 3 * k, 1.6 * k, "boisFonce")
        for i, l in enumerate((8.4, 7, 5.6, 4.2, 2.6)):
            y = 2.4 + i * 1.9
            p.b(x, y * k, z, l * k, 1.3 * k, l * k, "sapin" if i % 2 == 0 else rgb(34, 146, 84), "rond")
            p.b(x, (y + 1.2) * k, z, l * 0.72 * k, 0.8 * k, l * 0.72 * k, rgb(44, 160, 92), "rond")
        p.b(x, 11.8 * k, z, 1 * k, 1.6 * k, 1 * k, rgb(70, 184, 100))
        return
    a, b = {"cerisier": ("cerisier", rgb(255, 172, 214)), "pomme": ("feuille", "feuilleClaire"), "chene": ("herbeFonce", "herbe")}[essence]
    p.b(x, 0, z, 1.7 * k, 5.4 * k, 1.7 * k, "bois")
    for dx, dz in ((0.9, 0), (-0.9, 0.2), (0, 0.9)):
        p.b(x + dx * k, 0, z + dz * k, 0.9 * k, 1.1 * k, 0.9 * k, "boisFonce")
    p.b(x + 1.4 * k, 3.6 * k, z, 2.4 * k, 0.7 * k, 0.7 * k, "bois", r=(0, 0, 28))
    p.b(x, 4.4 * k, z, 8 * k, 3.6 * k, 7.6 * k, a, "touffe")
    p.b(x - 1 * k, 7 * k, z + 0.4 * k, 6 * k, 3 * k, 5.6 * k, b, "touffe")
    p.b(x + 2.2 * k, 6.2 * k, z - 0.8 * k, 4 * k, 2.6 * k, 4 * k, b, "touffe")
    p.b(x - 0.6 * k, 9.4 * k, z, 3.2 * k, 1.5 * k, 3.2 * k, b, "touffe")
    if essence == "pomme":
        for dx, y, dz in ((3, 5.2, 2.6), (-2.8, 5.4, 3), (0.4, 6.4, 3.6), (3.8, 6, -0.6), (-3.6, 6.6, -0.6), (-1.6, 8.4, 2.6), (1, 5, -3.7)):
            p.b(x + dx * k, y * k, z + dz * k, 1.15 * k, 1.15 * k, 1.15 * k, "rouge", "boule")


# ------------------------------------------------------------------ enclos
def cloture(p, b, x0, z0, x1, z1):
    """Grosse barrière à deux barres, poteaux coiffés, fleurs au pied."""
    long = math.hypot(x1 - x0, z1 - z0)
    n = max(1, round(long / 6))
    enx = abs(x1 - x0) > abs(z1 - z0)
    for i in range(n + 1):
        t = i / n
        x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
        p.b(x, 0, z, 2.2, 0.9, 2.2, b["pied"])
        p.b(x, 0.9, z, 1.5, 3.7, 1.5, b["bois2"])
        p.b(x, 4.6, z, 2, 0.5, 2, b["bois"])
        p.b(x, 5.1, z, 1.2, 0.4, 1.2, melange(b["bois"], (1, 1, 1), 0.3))
        if i == n:
            break
        mx, mz, l = x + (x1 - x0) / n / 2, z + (z1 - z0) / n / 2, long / n - 1.5
        for y, e in ((1.35, 0.85), (3.05, 0.95)):
            c = melange(b["bois"], (1, 1, 1) if p.rng.random() < 0.5 else (0, 0, 0), p.rng.uniform(0, 0.1))
            p.b(mx, y, mz, l if enx else 0.75, e, 0.75 if enx else l, c)
            p.b(mx, y + e - 0.2, mz, l if enx else 0.5, 0.3, 0.5 if enx else l, melange(c, (1, 1, 1), 0.2))
        for s in (-1, 1):  # clous
            d = (l / 2 - 0.5) * s
            p.b(mx + (d if enx else 0), 3.3, mz + (0 if enx else d), 0.4 if enx else 0.95, 0.4, 0.95 if enx else 0.4, "ardoise")
        k = p.rng.uniform(-0.3, 0.3) * l
        for s in (0, 1.3):
            x2, z2 = mx + (k + s if enx else 0), mz + (0 if enx else k + s)
            if p.rng.random() < 0.55:
                fleur(p, x2, z2, p.rng.choice(b["fleurs"]), 0.1)
            else:
                herbe(p, x2, z2, p.rng.choice(b["touffe"]), 0)


def sol(nom):
    b = BIOMES[nom]
    p = Plan(3)
    nx, nz = 6, 13
    l, h = L / nx, P / nz
    for i in range(nx):
        for j in range(nz):
            p.b(-L / 2 + (i + 0.5) * l, 0, -P / 2 + (j + 0.5) * h, l, 0.3, h, melange(b["sols"][(i + j) % 2], (1, 1, 1), 0.0))
    # chemin de l'entrée jusqu'à une petite place ronde
    z, x = -P / 2, 0.0
    while z < -8:
        w = 7.4 + p.rng.uniform(-0.8, 0.8)
        p.b(x, 0, z + 1.5, w + 1.6, 0.36, 3, b["chemin2"])
        p.b(x, 0, z + 1.5, w, 0.42, 3, b["chemin"])
        z += 3
        x += p.rng.uniform(-0.5, 0.5)
    p.b(0, 0, 0, 20, 0.36, 20, b["chemin2"], "rond")
    p.b(0, 0, 0, 17.6, 0.42, 17.6, b["chemin"], "rond")
    p.b(0, 0, 0, 8, 0.46, 8, b["chemin2"], "rond")
    for _ in range(26):  # dalles et touffes rases
        x, z = p.rng.uniform(-16, 16), p.rng.uniform(-36, 36)
        p.b(x, 0, z, p.rng.choice((1, 2)), 0.42, p.rng.choice((1, 2)), melange(b["sols"][0], (0, 0, 0), 0.16) if p.rng.random() < 0.6 else melange(b["sols"][1], (1, 1, 1), 0.25))
    return p


def avant(nom):
    b = BIOMES[nom]
    p = Plan(5)
    for s in (-1, 1):
        cloture(p, b, 18 * s, 0, 7.4 * s, 0)
    # portail : deux piliers, une poutre, un petit toit et la patte
    for m in ("x",):
        p.b(5.2, 0, 0, 3.4, 1.2, 3.4, "pierreF", m=m)
        p.b(5.2, 1.2, 0, 2.9, 0.6, 2.9, "pierre", m=m)
        p.b(5.2, 1.8, 0, 2.1, 8.4, 2.1, b["bois"], m=m)
        for y in (3.4, 6.2):
            p.b(5.2, y, 0, 2.5, 0.6, 2.5, b["bois2"], m=m)
        p.b(3.4, 8.2, 0, 0.8, 2.6, 0.8, b["bois2"], m=m, r=(0, 0, 45))
    p.b(0, 10.2, 0, 15, 1.3, 2.4, b["bois2"])
    p.b(0, 11.5, 0, 16.4, 0.7, 3.6, b["toit"])
    p.b(0, 12.2, 0, 14.2, 0.7, 2.6, melange(b["toit"], (1, 1, 1), 0.14))
    p.b(0, 12.9, 0, 11.6, 0.7, 1.6, b["toit"])
    p.b(0, 9.4, -1.4, 5.4, 4.4, 0.8, "ardoise")
    p.b(0, 9.2, -1.3, 6, 0.6, 1.2, "orPur")
    p.b(0, 13.5, -1.3, 6, 0.6, 1.2, "orPur")
    p.b(2.8, 9.4, -1.3, 0.6, 4.4, 1.2, "orPur", m="x")
    p.patte(0, 9.95, -1.9, 0.95, "orPur")
    p.lanterne(7.2, 7, 0, m="x")
    p.b(6.9, 9.4, 0, 1.6, 0.4, 0.5, "ardoise", m="x")
    if nom == "cristal":
        for s in (-1, 1):
            gemme(p, 8.6 * s, -1.6, 0.55, "cyan", "rose")
    else:
        p.pot(8.6, 0, -1.8, 0.95)
        p.pot(-8.6, 0, -1.8, 0.95)
    return p


def cote(nom):
    p = Plan(6)
    cloture(p, BIOMES[nom], 0, -P / 2 + 1.1, 0, P / 2 - 1.1)
    return p


def fond(nom):
    b = BIOMES[nom]
    p = Plan(7)
    cloture(p, b, -L / 2, 0, L / 2, 0)
    for s in (-1, 1):  # talus fleuri des deux coins
        p.b(14.6 * s, 0, -2.6, 5.6, 1.4, 4, b["sols"][0], "touffe")
        p.b(15.4 * s, 1.2, -2.2, 3.4, 1.2, 2.8, b["sols"][1], "touffe")
    return p


def mare(p, x, z, b, eau, eau2):
    """Bassin en pierres irrégulières. L'eau animée est posée en jeu."""
    p.b(x, 0, z, 13, 0.5, 12, eau, "rond")
    p.b(x + 1.5, 0, z - 1, 7, 0.56, 6, eau2, "rond")
    for i in range(22):
        a = i / 22 * 2 * math.pi
        k = p.rng.uniform(1.5, 2.4)
        c = melange(C["pierreF"] if b is not BIOMES["cristal"] else rgb(74, 54, 140), (1, 1, 1), p.rng.uniform(0, 0.25))
        p.b(x + math.cos(a) * 6.9, 0, z + math.sin(a) * 6.4, k, p.rng.uniform(0.8, 1.6), k, c)
    for i in range(6):
        a = 0.3 + i * 0.24
        h = p.rng.uniform(2.6, 4.4)
        p.b(x - math.cos(a) * 5.6, 0.3, z + math.sin(a) * 5.4, 0.35, h, 0.35, "feuille")
        p.b(x - math.cos(a) * 5.6, h - 0.5, z + math.sin(a) * 5.4, 0.7, 1.3, 0.7, "boisFonce" if b is not BIOMES["cristal"] else "rose")
    for dx, dz in ((2.6, 2.4), (-1.8, -2.6), (3.4, -1.8)):
        p.b(x + dx, 0.5, z + dz, 2.2, 0.25, 2.2, "herbeClaire", "rond")
    p.b(x + 2.6, 0.75, z + 2.4, 1, 0.7, 1, "rose")


def abri(p, nom, b, x, z):
    """Maison ouverte sur l'avant, toit en pente, litière et lanterne."""
    p.b(x, 0, z, 15, 0.6, 11.6, "pierreF")
    p.b(x, 0.6, z, 14.2, 0.3, 10.8, "paille")
    p.planches(x - 6.8, x + 6.8, 0.6, 7.6, z + 4.9, 0.7, b["mur"], 1.4)
    for s in (-1, 1):
        for k in range(5):
            t = melange(b["mur"], (0, 0, 0) if k % 2 else (1, 1, 1), 0.07)
            p.b(x + 6.8 * s, 0.6, z - 3.6 + k * 1.9, 0.7, 4 if k < 2 else 7, 1.9, t)
        p.b(x + 6.8 * s, 0.6, z - 5, 1.3, 7.4, 1.3, b["bois2"])
        p.b(x + 6.8 * s, 0.6, z + 4.9, 1.3, 7.4, 1.3, b["bois2"])
        p.b(x + 5.2 * s, 6, z - 5, 0.7, 2.8, 0.7, b["bois2"], r=(0, 0, 45 * s))
    p.b(x, 7.6, z - 5, 15.4, 1, 1.2, b["bois2"])
    n = 8
    for k in range(n):  # rangées de tuiles
        l = 18 - k * 2.2
        c = b["toit"] if k % 2 == 0 else melange(b["toit"], (1, 1, 1), 0.13)
        p.b(x, 8 + k * 0.85, z, l, 0.9, 13.4, c)
        p.b(x, 8 + k * 0.85, z, l - 1.6, 0.9, 12.2, b["mur"])
    p.b(x, 8 + n * 0.85, z, 1.8, 0.6, 14, "orPur")
    p.b(x, 9.2, z - 6.7, 3, 3, 0.4, "ardoise", "rond")
    p.b(x, 9.7, z - 6.9, 2, 2, 0.4, "jaune", "rond")
    p.lanterne(x, 5, z - 4.2)
    for dx, dz, k in ((-4, 2.6, 1.1), (-1.2, 3, 0.9), (4, 2.4, 1)):  # bottes de foin ou coussins
        c = "paille" if nom != "cristal" else rgb(196, 170, 255)
        p.b(x + dx, 0.9, z + dz, 3 * k, 2 * k, 2.2 * k, c)
        p.b(x + dx, 0.9, z + dz, 0.4, 2 * k + 0.12, 2.2 * k + 0.12, "rouge" if nom != "cristal" else "cyan")


def mangeoire(p, x, z, b, nom):
    p.b(x, 0, z - 3, 2.6, 1, 0.8, b["bois2"])
    p.b(x, 0, z + 3, 2.6, 1, 0.8, b["bois2"])
    p.b(x, 0.8, z, 3.4, 0.5, 8, b["bois2"])
    p.b(x + 1.5, 0.8, z, 0.6, 1.7, 8, b["bois"], m="")
    p.b(x - 1.5, 0.8, z, 0.6, 1.7, 8, b["bois"])
    p.b(x, 0.8, z - 3.8, 3.4, 1.7, 0.6, b["bois"])
    p.b(x, 0.8, z + 3.8, 3.4, 1.7, 0.6, b["bois"])
    p.b(x, 1.2, z, 2.6, 0.8, 7, "paille" if nom != "cristal" else "cyan")
    for i, c in enumerate(("rouge", "orange", "feuilleClaire", "rouge", "jaune")):
        p.b(x + (0.4 if i % 2 else -0.4), 1.9, z - 2.6 + i * 1.3, 1.1, 1.1, 1.1, c if nom != "cristal" else ("rose", "blanc")[i % 2], "boule")


def decor(nom):
    b = BIOMES[nom]
    p = Plan({"prairie": 11, "foret": 12, "cristal": 13}[nom])
    abri(p, nom, b, 8.4, 28)
    if nom == "cristal":
        mare(p, -9, 25, b, rgb(70, 220, 240), rgb(170, 250, 255))
    else:
        mare(p, -9, 25, b, "eau", rgb(86, 186, 255))
    mangeoire(p, 14, 2, b, nom)
    for (x, z, k), e in zip(((-13.4, -27, 0.95), (13.2, -24, 0.9), (-14, -8, 0.8), (14, 14.5, 0.7), (-14, 9, 0.85)), b["arbres"]):
        arbre(p, x, z, k, e)
    roche = "pierreF" if nom != "cristal" else rgb(86, 56, 154)
    mousse = b["touffe"][1] if nom != "cristal" else None
    for x, z, k in ((-13.5, -18, 0.8), (14, -14, 0.65), (-15, 1.5, 0.6), (14.6, 20, 0.6)):
        rocher(p, x, z, k, roche, mousse)
    for _ in range(26):  # bords fleuris : le milieu reste aux animaux
        s = p.rng.choice((-1, 1))
        x, z = s * p.rng.uniform(10.5, 16.4), p.rng.uniform(-35, 17)
        if p.rng.random() < 0.5:
            fleur(p, x, z, p.rng.choice(b["fleurs"]))
        else:
            herbe(p, x, z, p.rng.choice(b["touffe"]))
    if nom == "prairie":
        for x, z, y in ((13.6, -6, 0.3), (13.6, -9, 0.3), (13.6, -7.5, 2.6)):  # bottes rondes
            p.b(x, y, z, 3.6, 2.4, 2.6, "paille")
            p.b(x, y, z, 0.4, 2.5, 2.7, "rouge")
        p.b(-13.6, 0.3, 16.4, 4.6, 0.7, 3, "bois")  # brouette
        p.b(-13.6, 1, 16.4, 3.8, 1.4, 2.6, rgb(60, 150, 240))
        p.b(-13.6, 2.2, 16.4, 3, 0.9, 2, "terre", "touffe")
        p.b(-11.2, 0.3, 16.4, 1.6, 1.6, 0.6, "ardoise")
    elif nom == "foret":
        for x, z in ((13.4, -7), (-13.6, 16.6)):  # souches et tronc creux
            p.b(x, 0, z, 3.6, 2, 3.6, "boisFonce", "rond")
            p.b(x, 2, z, 2.9, 0.25, 2.9, "creme", "rond")
            p.b(x, 2, z, 1.4, 0.35, 1.4, "bois", "rond")
        p.b(-13.4, 0.2, -1.8, 2.4, 2.4, 6.6, "bois")
        p.b(-13.4, 0.7, -1.8, 1.5, 1.5, 6.9, "noir")
        p.b(-13.4, 2.5, -2.4, 2, 0.5, 4, "feuilleClaire", "touffe")
        for x, z, k in ((11.6, -10, 0.3), (15.4, -11.4, 0.24), (-11.6, 13, 0.3)):
            arbre(p, x, z, k, "champignon")
    else:
        for x, z, k in ((13.6, -7, 0.7), (-13.6, 15.6, 0.7), (-15.6, 36, 0.9), (0.4, 34.5, 0.7)):
            gemme(p, x, z, k, rgb(196, 120, 255), "cyan")
    return p


def chantier():
    """Enclos pas encore ouvert : barrières de travaux, terre, grue, planches."""
    p = Plan(17)
    for x0, z0, x1, z1 in ((-18, -37.5, 18, -37.5), (-18, 37.5, 18, 37.5), (-18, -37.5, -18, 37.5), (18, -37.5, 18, 37.5)):
        long = abs(x1 - x0) + abs(z1 - z0)
        enx = x1 != x0
        n = round(long / 7.4)
        for i in range(n + 1):
            x, z = x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n
            p.b(x, 0, z, 1.7, 0.7, 1.7, "ardoise")
            p.b(x, 0.7, z, 0.9, 3.4, 0.9, "grisFonce")
            if i % 2 == 0:
                p.b(x, 4.1, z, 1.3, 0.9, 1.3, "orange")
            if i < n:
                pas = long / n
                for j in range(5):  # bandes rouges et blanches
                    d = 0.45 + (j + 0.5) * (pas - 0.9) / 5
                    c = "orange" if j % 2 == 0 else "blanc"
                    p.b(x + (d if enx else 0), 2.6, z + (0 if enx else d), (pas - 0.9) / 5 if enx else 0.6, 1.2, 0.6 if enx else (pas - 0.9) / 5, c)
    p.b(0, 0, 4, 28, 0.6, 50, "terre", "touffe")
    p.b(1, 0, 6, 22, 0.8, 38, melange(C["terre"], (0, 0, 0), 0.14), "touffe")
    p.b(-9, 0.5, 20, 11, 3.4, 9, "terre", "touffe")
    p.b(-9, 3.4, 20, 6, 2, 5, melange(C["terre"], (1, 1, 1), 0.12), "touffe")
    for k in range(4):  # planches empilées
        for j in range(4):
            p.b(-9.6 + j * 1.6, 0.7 + k * 0.6, -6, 1.4, 0.55, 11 - k, melange(C["bois"], (1, 1, 1), 0.07 * ((j + k) % 3)))
    p.caisse(-10, 0.6, -20, 4)
    p.caisse(-5.6, 0.6, -21, 3.2)
    p.caisse(-9.4, 3.9, -20.2, 2.8)
    for x, z in ((9, -24), (12, -20), (4, -26), (13, -8)):  # cônes
        p.b(x, 0.4, z, 2.2, 0.4, 2.2, "ardoise")
        for k, l in enumerate((1.6, 1.2, 0.8)):
            p.b(x, 0.8 + k * 0.8, z, l, 0.8, l, "blanc" if k == 1 else "orange")
    # grue
    p.b(10, 0.4, 4, 6, 1.2, 6, "pierreF")
    for x in (-1.1, 1.1):
        for z in (-1.1, 1.1):
            p.b(10 + x, 1.6, 4 + z, 0.6, 21, 0.6, "jaune")
    for y in range(2, 22, 3):
        p.b(10, y, 4, 2.8, 0.5, 2.8, "jaune")
        p.b(10, y + 1.5, 2.9, 0.4, 2.8, 0.4, "orange", r=(0, 0, 45))
    p.b(10, 22.4, 4, 3.4, 3, 3.4, "jaune")
    p.b(10, 23, 2.4, 2.4, 1.6, 0.5, "cyan")
    p.b(3, 24.4, 4, 24, 1, 1, "jaune")
    for k in range(8):
        p.b(-7 + k * 2.4, 25.3, 4, 0.5, 1.2, 0.5, "orange")
    p.b(2, 26.3, 4, 20, 0.5, 0.6, "jaune")
    p.b(15, 22.6, 4, 3, 2.4, 2.4, "pierreF")
    # petit rouleau
    p.b(4, 0.8, -12, 3.4, 3.4, 3.4, "ardoise", "boule")
    p.b(4, 1.6, -15, 3.6, 2.2, 4, "jaune")
    p.b(4, 3.8, -15.4, 2.8, 2.2, 2.6, "cyan")
    p.b(4, 6, -15.4, 3.6, 0.5, 3.4, "jaune")
    p.b(5.7, 0.4, -16, 0.7, 2.2, 2.2, "ardoise", m="")
    p.b(2.3, 0.4, -16, 0.7, 2.2, 2.2, "ardoise")
    return p


# ------------------------------------------------------------------ piste : une partie par rôle
def r_(p, role, x, y, z, lx, ly, lz, genre="bloc", m="", r=None):
    p.b(x, y, z, lx, ly, lz, GRIS, genre, m=m, r=r, partie=role)


def dalle():
    """Travée de piste 40 × 30 : pavés de hauteurs voisines, bande rayée sur les bords, chevron vers l'arrivée (-Z)."""
    p = Plan(21)
    chevron = lambda x, z: 3 <= abs(z - (abs(x) * 0.8 - 6)) * 2 + 3 <= 7 and abs(x) < 9
    for j in range(10):
        z, x = -13.5 + j * 3, -17.5
        while x < 17.4:
            l = min(p.rng.choice((2.5, 5, 5, 7.5)), 17.5 - x)
            c = x + l / 2
            role = p.rng.choices(("base", "fonce", "clair"), (5, 3, 2))[0]
            p_h = {"base": 0.42, "fonce": 0.34, "clair": 0.5}[role]
            r_(p, role, c, 0, z, l - 0.35, p_h, 2.65)
            if l >= 5 and p.rng.random() < 0.35:  # plots
                for dx in (-1.25, 1.25):
                    r_(p, role, c + dx, 0, z, 1.2, p_h + 0.16, 1.2, "rond")
            x += l
    for k in range(6):
        z = -12.5 + k * 5
        for s in (-1, 1):
            r_(p, "accent" if k % 2 == 0 else "blanc", 18.8 * s, 0, z, 2.2, 0.6, 4.8)
    for k in range(5):  # chevron
        for s in (-1, 1):
            if k or s > 0:
                r_(p, "blanc", s * k * 1.8, 0, -5 + k * 1.8, 1.8, 0.62, 3)
                r_(p, "accent", s * k * 1.8, 0, 0.4 + k * 1.8, 1.8, 0.62, 2)
    return p


def bordure():
    """Muret de 30 studs le long de la piste ; il borde le côté +X (x = 0 au milieu du muret)."""
    p = Plan(22)
    for k in range(6):
        z = -12.5 + k * 5
        h = p.rng.choice((1.5, 1.8, 2.1))
        r_(p, "mur", 0, 0, z, 3, h, 4.7)
        r_(p, "murClair", 0, h, z, 3.4, 0.45, 5)
        r_(p, "mur", 1.9, 0, z + p.rng.uniform(-1, 1), 1.6, h * 0.55, 2.6)
    for z in (-15, 0):
        r_(p, "mur", 0, 0, z, 3.8, 3.4, 3.4)
        r_(p, "murClair", 0, 3.4, z, 4.4, 0.6, 4)
        r_(p, "accent", 0, 4, z, 2.4, 0.5, 2.4)
        r_(p, "lueur", 0, 4.5, z, 1.7, 1.9, 1.7)
        r_(p, "accent", 0, 6.4, z, 2.6, 0.5, 2.6)
        r_(p, "accent", 0, 6.9, z, 1.4, 0.4, 1.4)
    for k in range(9):  # le sol de la zone déborde : herbe, neige, sable ou mousse
        z = -13 + k * 3.2
        if abs(z) > 2.6:
            l = p.rng.uniform(2.2, 3.6)
            r_(p, "sol", p.rng.uniform(0.6, 1.6), 1.2, z, l, p.rng.uniform(1.1, 1.8), l, "touffe")
            r_(p, "sol", 2.6, 0, z + 1, l * 0.9, 1.3, l, "touffe")
    return p


def aire():
    """Cible d'atterrissage de 34 studs, presque plate : le joueur s'y pose et y marche."""
    p = Plan(23)
    r_(p, "fonce", 0, 0, 0, 36, 0.36, 36, "rond")
    n = 0.8
    g = np.arange(-17.6, 17.6, n) + n / 2
    for x in g:
        for z in g:
            d = math.hypot(x, z)
            if d > 17.2:
                continue
            a = math.degrees(math.atan2(z, x)) % 30
            if d > 14.8:
                role = "accent" if a < 15 else "blanc"
            elif d > 13.6:
                role = "fonce"
            elif d > 9.4:
                role = "blanc"
            elif d > 5.6:
                role = "accent"
            elif d > 2.4:
                role = "blanc"
            else:
                role = "accent"
            if role != "fonce":
                r_(p, role, x, 0, z, n, 0.66 if d <= 14.8 else 0.8, n)
    return p


def chemin():
    """De l'aire au nid : grandes dalles et chevrons. z = 0 au milieu, 26 de long."""
    p = Plan(24)
    for j in range(5):
        z = -10.4 + j * 5.2
        for i, l in enumerate((4.4, 5.4, 4.4)):
            r_(p, ("base", "clair", "fonce")[(i + j) % 3], (i - 1) * 5.1, 0, z, l, 0.55, 4.7)
        r_(p, "accent", 8.6, 0, z, 1.2, 0.8, 4.7, m="x")
    for j in range(2):
        for k in range(3):
            for s in (-1, 1):
                if k or s > 0:
                    r_(p, "blanc", s * k * 1.4, 0, -7 + j * 11 + k * 1.4, 1.4, 0.72, 2.4)
    return p


def mats():
    """Quatre mâts autour de l'aire et six lanternes le long du chemin (repère : centre de l'aire, nid vers -Z)."""
    p = Plan(25)
    for sx in (-1, 1):
        for z in (-15.4, 15.4):
            x = 15.4 * sx
            r_(p, "mur", x, 0, z, 3.6, 1.6, 3.6)
            r_(p, "murClair", x, 1.6, z, 2.8, 0.6, 2.8)
            r_(p, "blanc", x, 2.2, z, 1, 10.4, 1)
            r_(p, "accent", x, 5.6, z, 1.5, 0.6, 1.5)
            r_(p, "lueur", x, 12.6, z, 1.7, 1.7, 1.7)
            for k in range(4):  # fanion en escalier
                r_(p, "accent" if k % 2 == 0 else "blanc", x + sx * (1.1 + k * 1.1), 8.6 + k * 0.4, z, 1.1, 3.2 - k * 0.8, 0.5)
        for z in (-21, -30, -39):
            x = 11 * sx
            r_(p, "mur", x, 0, z, 2.6, 1.2, 2.6)
            r_(p, "murClair", x, 1.2, z, 1.4, 2.2, 1.4)
            r_(p, "lueur", x, 3.4, z, 1.6, 1.6, 1.6)
            r_(p, "accent", x, 5, z, 2.4, 0.5, 2.4)
            r_(p, "accent", x, 5.5, z, 1.2, 0.5, 1.2)
            r_(p, "sol", x + sx * 1.6, 0, z + 1, 2.2, 1.3, 2.2, "touffe")
    return p


# ------------------------------------------------------------------ boutons et éclosion
def bouton():
    """Petite dalle de 7 studs, coins coupés. La plaque colorée (5,2 × 5,2) est posée en jeu ; la flèche est dessus."""
    p = Plan(26)
    p.b(0, 0, 0, 7.2, 0.4, 5.6, "ardoise")
    p.b(0, 0, 0, 5.6, 0.4, 7.2, "ardoise")
    for s in (-1, 1):
        p.b(2.9 * s, 0, 0, 0.6, 0.8, 5.6, "blanc")
        p.b(0, 0, 2.9 * s, 5.6, 0.8, 0.6, "blanc")
        for t in (-1, 1):
            p.b(2.7 * s, 0, 2.7 * t, 1, 1.1, 1, "orPur")
    for k in range(4):  # flèche vers le haut de l'écran (+Z : le joueur vient de la rue)
        p.b(0, 1, 1.5 - k * 0.4, 0.6 + k * 0.8, 0.25, 0.4, "blanc")
    p.b(0, 1, -0.7, 1.1, 0.25, 1.9, "blanc")
    return p


def nid():
    """Nid de blocs où l'œuf éclôt : couronne de briques de bois et litière jaune. Creux à 0,9 stud."""
    p = Plan(27)
    p.b(0, 0, 0, 9.4, 0.7, 9.4, "boisFonce", "rond")
    p.b(0, 0.5, 0, 7, 0.5, 7, "paille", "rond")
    for rang, (r, n, y) in enumerate(((4.6, 22, 0), (4.1, 20, 0.9), (3.9, 17, 1.7))):
        for i in range(n):
            if rang == 2 and p.rng.random() < 0.35:
                continue
            a = (i + 0.5 * rang) / n * 2 * math.pi + p.rng.uniform(-0.05, 0.05)
            c = melange(p.rng.choice((rgb(178, 98, 50), rgb(150, 78, 42), rgb(204, 122, 62))), (1, 1, 1), p.rng.uniform(0, 0.12))
            r = r + p.rng.uniform(-0.12, 0.12)
            p.b(math.cos(a) * r, y, math.sin(a) * r, p.rng.uniform(1, 1.6), p.rng.uniform(0.8, 1.2), p.rng.uniform(1, 1.6), c)
    for i in range(16):
        a = i / 16 * 2 * math.pi
        p.b(math.cos(a) * 3, 0.8, math.sin(a) * 3, 0.9, p.rng.uniform(0.4, 1), 0.9, "paille" if i % 3 else "jaune")
    for i in range(5):  # feuilles
        a = i * 1.3
        p.b(math.cos(a) * 5.2, 0.3, math.sin(a) * 5.2, 0.8, 0.6, 0.8, "feuilleClaire")
    return p


def anneau(teintes):
    """Fin cercle lisse de rayon 1, couché (axe Y) : les anneaux de lumière de l'éclosion."""
    i, n, m, e, q = teintes(C["blanc"]), 96, 6, 0.012, []
    pt = lambda a, b: [math.cos(a) * (1 + e * math.cos(b)), e * math.sin(b), math.sin(a) * (1 + e * math.cos(b))]
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        for j in range(m):
            b0, b1 = 2 * math.pi * j / m, 2 * math.pi * (j + 1) / m
            q.append(([pt(a0, b0), pt(a0, b1), pt(a1, b1), pt(a1, b0)], i))
    return q


CATALOGUE = {
    **{f"e_{piece.__name__}_{b}": (lambda piece=piece, b=b: piece(b), u, plafond, coupe) for b in BIOMES for piece, u, plafond, coupe in (
        (sol, 1.0, 9000, None), (avant, 0.4, 12000, None), (cote, 0.5, 12000, None), (fond, 0.5, 8000, None),
        (decor, 0.45, 18000, lambda x: "droite" if x > 0 else "gauche"))},
    "e_chantier": (chantier, 0.5, 18000, None),
    "s_dalle": (dalle, 0.6, 5000, None),
    "s_bordure": (bordure, 0.6, 3500, None),
    "s_aire": (aire, 0.8, 5000, None),
    "s_chemin": (chemin, 0.6, 2500, None),
    "s_mats": (mats, 0.5, 5000, None),
    "v_bouton": (bouton, 0.2, 2500, None),
    "v_nid": (nid, 0.35, 9000, None),
}

if __name__ == "__main__" and "--" in sys.argv:
    args = sys.argv[sys.argv.index("--") + 1:]
    # la case blanche est la première de la palette : l'anneau peut être fait avant elle
    blanc = A.D.Teintes()
    A.executer(args[0], args[1:], CATALOGUE, "enclos", {"v_anneau": anneau(blanc)} if args[1:] == ["tout"] else None)
