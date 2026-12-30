"""
Rôle    : meshes voxel du quartier -> assets/village_pack<n>.glb, assets/apercu_village.png et
          src/shared/VillageMesures.luau : panneaux, façades des zoos (5 rangs), étals du marché, mobilier,
          fontaine, montagnes et cascade. Réutilise le moteur de voxel_decor.py (voxeliser, quads, en_mesh).
          Les pièces lumineuses sont écrites dans les mesures (« neon ») et posées en blocs par shared/Blocs.
          Usage : blender -b --factory-startup -P voxel_village.py -- <dossier des essais> [tout | id id…]
          Repère : face vers +Z, Y en haut, origine au sol, en studs. Montagnes : coordonnées du monde.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib, random, sys
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import voxel_decor as D

C, rot, melange = D.C, D.rot, D.melange
OCTETS = D.OCTETS_PAR_QUAD


def rgb(r, g, b):
    return (r / 255, g / 255, b / 255)


C = dict(C, brique=rgb(214, 84, 66), briqueF=rgb(176, 60, 56), pierre=rgb(214, 218, 232), pierreF=rgb(168, 174, 196),
         ardoise=rgb(44, 42, 62), vert=rgb(92, 206, 56), chaume=rgb(232, 178, 74), chaumeF=rgb(204, 146, 56))


class Plan:
    """Une liste de solides. b() : x, z au centre, y en bas ; m = miroirs « x », « z »."""

    def __init__(self, graine=1):
        self.l, self.neon, self.rng = [], [], random.Random(graine)

    def b(self, x, y, z, lx, ly, lz, coul, genre="bloc", m="", r=None, partie=None):
        coul = C[coul] if isinstance(coul, str) else coul
        for sx in (1, -1) if "x" in m else (1,):
            for sz in (1, -1) if "z" in m else (1,):
                R = rot(math.radians(r[0] * sz), math.radians(r[1] * sx * sz), math.radians(r[2] * sx)) if r else None
                self.l.append(dict(partie=partie, c=np.array((x * sx, y + ly / 2, z * sz), float), t=np.array((lx, ly, lz), float),
                                   R=R, coul=coul, genre=genre))

    def lueur(self, x, y, z, lx, ly, lz, coul, m=""):
        coul = C[coul] if isinstance(coul, str) else coul
        for sx in (1, -1) if "x" in m else (1,):
            self.neon.append((x * sx, y + ly / 2, z, lx, ly, lz, *(round(v * 255) for v in coul)))

    # --- petites pièces communes
    def planches(self, x0, x1, y0, y1, z, ep, coul, pas=1.1, debout=True):
        """Mur de planches de teintes voisines, avec un jour entre elles."""
        coul = C[coul] if isinstance(coul, str) else coul
        a, b = (x0, x1) if debout else (y0, y1)
        n = max(1, round((b - a) / pas))
        for i in range(n):
            t = melange(coul, (0, 0, 0) if i % 2 else (1, 1, 1), self.rng.uniform(0.02, 0.13))
            p, l, e = a + (b - a) * (i + 0.5) / n, (b - a) / n, ep + 0.2 * (i % 2)
            if debout:
                self.b(p, y0, z, l, y1 - y0, e, t)
            else:
                self.b((x0 + x1) / 2, p - l / 2, z, x1 - x0, l, e, t)

    def lanterne(self, x, y, z, m=""):
        self.b(x, y + 1.6, z, 1.7, 0.4, 1.7, "ardoise", m=m)
        self.b(x, y + 2, z, 1, 0.4, 1, "ardoise", m=m)
        self.b(x, y - 0.3, z, 1.5, 0.3, 1.5, "ardoise", m=m)
        self.lueur(x, y, z, 1.1, 1.6, 1.1, "jaune", m=m)

    def tonneau(self, x, y, z, k=1.0):
        for i, l in enumerate((2.2, 2.6, 2.7, 2.6, 2.2)):
            self.b(x, y + i * 0.66 * k, z, l * k, 0.66 * k, l * k, "ardoise" if i in (1, 3) else "bois", "rond")
        self.b(x, y + 3.3 * k, z, 1.8 * k, 0.15, 1.8 * k, "boisFonce", "rond")

    def caisse(self, x, y, z, l=2.6):
        self.b(x, y, z, l, l * 0.8, l, "bois")
        for d in (0.1, 0.62):
            self.b(x, y + l * d, z, l + 0.3, 0.4, l + 0.3, "paille")
        self.b(x, y, z, l + 0.4, l * 0.8 + 0.1, 0.4, "boisFonce", r=None)

    def pot(self, x, y, z, k=1.0):
        self.b(x, y, z, 1.8 * k, 1.4 * k, 1.8 * k, "terreRouge", "rond")
        self.b(x, y + 1.3 * k, z, 2.2 * k, 0.4 * k, 2.2 * k, "terre", "rond")
        self.b(x, y + 1.7 * k, z, 2.6 * k, 1.8 * k, 2.6 * k, "feuille", "touffe")
        for i, c in enumerate(("rose", "jaune", "blanc", "rouge")):
            a = i * 1.57 + 0.6
            self.b(x + math.cos(a) * k, y + (2.6 + 0.4 * (i % 2)) * k, z + math.sin(a) * k, 0.8 * k, 0.8 * k, 0.8 * k, c)

    def oeuf(self, x, y, z, k, fond, motif):
        self.b(x, y, z, 3 * k, 2.7 * k, 3 * k, fond, "boule")
        self.b(x, y + 0.7 * k, z, 2.5 * k, 3.3 * k, 2.5 * k, fond, "boule")
        for a in range(5):
            self.b(x + math.cos(a * 1.257) * 1.3 * k, y + (1 + 0.9 * (a % 2)) * k, z + math.sin(a * 1.257) * 1.3 * k, 0.7 * k, 0.7 * k, 0.7 * k, motif, "boule")

    def patte(self, x, y, z, k, coul):
        self.b(x, y, z, 2 * k, 1.5 * k, 0.5, coul)
        self.b(x, y + 1.3 * k, z, 1.2 * k, 0.6 * k, 0.5, coul)
        for dx, dy in ((-1.5, 1.4), (-0.6, 2.3), (0.6, 2.3), (1.5, 1.4)):
            self.b(x + dx * k, y + dy * k, z, 0.7 * k, 0.9 * k, 0.5, coul)


# ------------------------------------------------------------------ panneaux
def cadre_bois(p, l, h, y, z=0.0, corde=True):
    """Planche sombre l × h (bas à y), cadre de rondins liés aux coins. Le texte se pose en z + 0.75."""
    p.b(0, y, z, l, h, 0.9, "ardoise")
    p.b(0, y + 0.15, z + 0.4, l - 0.3, h - 0.3, 0.25, melange(C["ardoise"], (1, 1, 1), 0.06))
    for yy in (y - 0.6, y + h - 0.3):
        p.b(0, yy, z, l + 1.8, 0.9, 1.5, "bois")
        p.b(0, yy + 0.25, z, l + 2.2, 0.4, 1.1, "boisFonce")
    p.b(l / 2 + 0.2, y - 0.3, z, 0.9, h + 0.6, 1.4, "bois", m="x")
    if corde:
        for yy in (y - 0.8, y + h - 0.5):
            p.b(l / 2 + 0.2, yy, z, 1.2, 0.35, 1.9, "paille", m="x")
            p.b(l / 2 + 0.2, yy + 0.7, z, 1.2, 0.35, 1.9, "paille", m="x")


def pieds(p, x, h, z=0.0, e=1.0):
    p.b(x, 0, z, e, h, e, "bois", m="x")
    p.b(x, 0, z, e + 0.9, 0.8, e + 0.9, "pierreF", m="x")
    p.b(x, 0.8, z, e + 0.4, 0.5, e + 0.4, "pierre", m="x")
    for i in range(3):
        p.b(x + (i - 1) * 0.7, 0, z + 1.1, 0.35, 0.8 + 0.4 * (i % 2), 0.35, "feuilleClaire", m="x")


def panneau_haltere():
    p = Plan(2)
    pieds(p, 2.7, 3.2, e=0.7)
    cadre_bois(p, 6.4, 2.3, 2.6)
    p.b(0, 5.6, 0, 2.6, 0.45, 0.45, "pierreF")
    for x, l in ((1.2, 1.5), (1.75, 1.1)):
        p.b(x, 5.83 - l / 2, 0, 0.5, l, l, "rouge" if x < 1.5 else "ardoise", m="x")
    return p


def panneau_enclos():
    p = Plan(3)
    pieds(p, 6.2, 9.2, e=1.2)
    cadre_bois(p, 14, 4.6, 8.7)
    p.b(6.2, 7, 0, 0.7, 3.4, 0.7, "boisFonce", m="x", r=(0, 0, 38))
    p.b(0, 13.6, 0, 7, 0.8, 1.4, "bois")
    p.b(0, 14.4, 0, 4.4, 0.7, 1.2, "boisFonce")
    p.patte(0, 14.6, 0.5, 0.9, "orPur")
    for x in (4.5, 5.6, 6.8):
        p.b(x, 13.6, 0, 1.6, 1.1, 1.8, "feuille" if x != 5.6 else "feuilleClaire", "touffe", m="x")
    p.b(5.6, 14.3, 0.4, 0.7, 0.7, 0.7, "rose", m="x")
    p.lanterne(8.7, 9.4, 0, m="x")
    p.b(8.2, 11.7, 0, 1.8, 0.35, 0.35, "ardoise", m="x")
    return p


def panneau_chantier():
    p = Plan(4)
    pieds(p, 6, 4, e=1)
    cadre_bois(p, 14, 6, 3, corde=False)
    for i in range(8):
        p.b(-6.6 + i * 1.9, 9.6, 0.1, 1.0, 1.1, 1.7, "jaune" if i % 2 == 0 else "ardoise")
    p.b(0, 10.7, 0, 3, 1.6, 2.4, "jaune", "boule")   # casque
    p.b(0, 10.6, 0.3, 3.8, 0.4, 3.2, "orange", "rond")
    p.b(7.4, 0, 1.6, 1.8, 0.4, 1.8, "orange", m="x")  # cônes
    for i in range(4):
        p.b(7.4, 0.4 + i * 0.6, 1.6, 1.3 - i * 0.27, 0.6, 1.3 - i * 0.27, "blanc" if i % 2 else "orange", "rond", m="x")
    return p


def panneau_classement():
    p = Plan(5)
    p.b(12, 0, 0, 2.2, 6, 2.2, "bois", m="x")
    p.b(12, 0, 0, 3.4, 1.4, 3.4, "pierreF", m="x")
    p.b(0, 5, 0, 30, 14, 1, "ardoise")
    for y in (3.8, 19):
        p.b(0, y, 0, 33, 1.3, 2, "orPur")
        p.b(0, y + 0.45, 0, 34, 0.4, 2.4, "chaumeF")
    p.b(15.6, 4.4, 0, 1.4, 15, 1.9, "orPur", m="x")
    for i in range(6):
        p.lueur(-12.5 + i * 5, 20.3, 0.4, 0.9, 0.9, 0.9, "jaune" if i % 2 else "rose")
    # trophée
    p.b(0, 20.2, 0, 4, 1, 3, "boisFonce")
    p.b(0, 21.2, 0, 1.2, 1.4, 1.2, "orPur")
    p.b(0, 22.4, 0, 3.6, 2.8, 2.6, "orPur", "rond")
    p.b(0, 25.2, 0, 4.2, 0.5, 3, "jaune", "rond")
    p.b(2.4, 23, 0, 0.6, 1.8, 0.6, "orPur", m="x")
    p.b(2, 24.4, 0, 1, 0.5, 0.6, "orPur", m="x")
    p.patte(0, 23, 1.4, 0.55, "rouge")
    for i in range(4):
        p.b(17, 8 + i * 2.6, 0, 1.4, 1.2, 1.6, "feuille" if i % 2 else "feuilleClaire", "touffe", m="x")
    return p


def arche_quartier():
    p = Plan(6)
    for y, l, c in ((0, 7, "pierreF"), (1.6, 6, "pierre"), (3, 4.6, "violet"), (12, 5.2, "orPur"), (13, 4.6, "violet"), (20, 5.8, "orPur"), (21.2, 6.6, "pierre")):
        h = {0: 1.6, 1.6: 1.4, 3: 9, 12: 1, 13: 7, 20: 1.2, 21.2: 1}[y]
        p.b(21, y, 0, l, h, l, c, m="x")
    for y in (4.6, 7.4, 14.6, 17.2):
        p.b(21, y, 0, 4.9, 1.1, 3, "violet", m="x")
    p.b(21, 5.4, 2.4, 2, 5, 0.4, "orPur", m="x")
    p.b(21, 5.9, 2.6, 1.3, 4, 0.4, "cyan", m="x")
    for k in range(4):
        p.b(21, 22.2 + k * 1.3, 0, 6.4 - k * 1.7, 1.3, 6.4 - k * 1.7, "orange" if k % 2 else "rouge", m="x")
    p.lueur(21, 27.4, 0, 1.4, 1.4, 1.4, "jaune", m="x")
    p.lanterne(17.4, 11, 0, m="x")
    p.b(18, 13.4, 0, 2, 0.4, 0.4, "ardoise", m="x")
    p.b(0, 17, 0, 36, 6, 1, "bleu")
    for y in (16, 23):
        p.b(0, y, 0, 38, 1.1, 2.2, "orPur")
    for i in range(10):
        p.b(-16.6 + i * 3.7, 24.1, 0, 2, 1.1, 1.4, "blanc" if i % 2 else "cyan")
    p.oeuf(0, 24, 0, 1.6, "creme", "rose")
    for i in range(13):  # fanions
        y = 14.6 - 1.6 * (1 - ((i - 6) / 6) ** 2)
        p.b(-16.8 + i * 2.8, y, 0, 1.6, 1.4, 0.35, ("rouge", "jaune", "bleu", "vert")[i % 4])
        p.b(-16.8 + i * 2.8, y - 0.7, 0, 0.8, 0.7, 0.35, ("rouge", "jaune", "bleu", "vert")[i % 4])
        p.b(-16.8 + i * 2.8, y + 1.4, 0, 2.8, 0.25, 0.25, "ardoise")
    return p


# ------------------------------------------------------------------ façades (89 × ~25, entrée de 16 au milieu)
def morceau(x):
    return "gauche" if x < -13 else "droite" if x > 13 else "centre"


def enseigne(p, haut, bois, clous):
    y = haut - 4.2
    p.b(0, y, 0.6, 18, 5.4, 1, "ardoise")
    for yy in (y - 0.9, y + 5.3):
        p.b(0, yy, 0.6, 20, 1.1, 2, bois)
    p.b(9.4, y - 0.4, 0.6, 1.1, 6.2, 2, bois, m="x")
    for i in range(8):
        p.lueur(-8.05 + i * 2.3, y + 5.5, 1.75, 0.6, 0.6, 0.4, clous[i % len(clous)])
        p.lueur(-8.05 + i * 2.3, y - 0.65, 1.75, 0.6, 0.6, 0.4, clous[(i + 1) % len(clous)])


def facade1():
    """Palissade de rondins, porche de chaume."""
    p = Plan(11)
    x, i = 12.6, 0
    while x < 44:
        h = 4.6 + 0.9 * ((i * 7) % 3) / 2
        t = melange(C["bois"], (0, 0, 0) if i % 2 else (1, 1, 1), 0.09)
        p.b(x, 0, 0, 2.05, h, 2.05, t, "rond", m="x")
        p.b(x, h, 0, 1.4, 0.6, 1.4, t, "rond", m="x")
        p.b(x, h + 0.6, 0, 0.7, 0.5, 0.7, "paille", "rond", m="x")
        if i % 3 == 1:
            p.b(x, 0, 1.6, 1.6, 1 + 0.4 * (i % 2), 1.4, "feuille", "touffe", m="x")
            p.b(x + 0.4, 1, 2, 0.6, 0.6, 0.6, ("rose", "jaune", "blanc")[i % 3], m="x")
        x, i = x + 2.1, i + 1
    for y in (1.2, 3.2):
        p.b(28, y, 1.1, 33, 0.7, 0.6, "boisFonce", m="x")
        for k in range(5):
            p.b(15 + k * 6.3, y - 0.15, 1.2, 0.8, 1, 0.8, "paille", m="x")
    for x in (20, 36):  # boucliers peints d'une patte
        p.b(x, 1.6, 1.7, 3.4, 3, 0.5, "creme", m="x")
        p.b(x, 1.3, 1.6, 4, 3.6, 0.4, "boisFonce", m="x")
        p.patte(x, 1.9, 1.9, 0.75, "orange")
        p.patte(-x, 1.9, 1.9, 0.75, "orange")
    p.b(11, 0, 0, 3.4, 12, 3.4, "bois", "rond", m="x")
    for dx, dz in ((1.4, 1.4), (-1.4, 1.4)):
        p.b(11 + dx, 0, dz, 1.4, 10.5, 1.4, "boisFonce", "rond", m="x")
    for y in (0, 4, 8.4):
        p.b(11, y, 0, 4.4, 1, 4.4, "pierreF" if y == 0 else "paille", "rond", m="x")
    enseigne(p, 12, "bois", ("jaune",))
    for k in range(7):  # toit de chaume à deux pans
        p.b(0, 13.4 + k * 0.75, 0, 30 - k * 4, 0.75, 6.4 - k * 0.35, "chaume" if k % 2 else "chaumeF")
        for i in range(0, 12, 2):
            x = 14.6 - k * 2 - i * 0.7
            if x > 0:
                p.b(x, 13 + k * 0.75, 3.1 - k * 0.17, 0.5, 0.7, 0.5, "chaumeF", m="x")
    p.oeuf(0, 17.6, 1.8, 0.9, "creme", "orange")
    p.lanterne(11, 9.2, 3, m="x")
    p.tonneau(15.5, 0, 3)
    p.caisse(-15.8, 0, 3.2)
    p.pot(-13, 0, 4.2)
    p.pot(41, 0, 2.6, 1.1)
    p.pot(-41, 0, 2.6, 1.1)
    return p


STYLES = {
    2: dict(haut=13, bas=5, mur="brique", joint="briqueF", lis="creme", toit="briqueF", vitre="cyan", store=("rouge", "blanc")),
    3: dict(haut=15, bas=6, mur=rgb(150, 92, 214), joint=rgb(122, 70, 186), lis="cyan", toit=rgb(92, 48, 156), vitre=rgb(190, 250, 255), store=("violet", "cyan")),
    4: dict(haut=18, bas=7, mur=rgb(74, 134, 240), joint=rgb(54, 106, 214), lis="blanc", toit=rgb(112, 70, 206), vitre="jaune", store=("bleu", "blanc")),
    5: dict(haut=20, bas=8, mur=rgb(255, 204, 62), joint=rgb(240, 174, 36), lis="blanc", toit="rouge", vitre="cyan", store=("rouge", "orPur")),
}


def facade(rang):
    if rang == 1:
        return facade1()
    s, p = STYLES[rang], Plan(10 + rang)
    haut, bas = s["haut"], s["bas"]
    bout = 44.5 if rang < 4 else 39.4
    lm = (12.7 + bout) / 2
    L = bout - 12.7
    p.b(lm, 0, 0, L, bas, 1.6, s["mur"], m="x")
    p.b(lm, 0, 0, L + 0.2, 1, 2.6, "pierreF", m="x")
    p.b(lm, 1, 0, L + 0.2, 0.4, 2.2, "pierre", m="x")
    for r in range(int((bas - 1.6) / 0.95)):  # briques en quinconce
        x = 13.4 + 1.3 * (r % 2)
        while x < bout - 0.6:
            if p.rng.random() < 0.72:
                p.b(x, 1.5 + r * 0.95, 0.85, 2.2, 0.75, 0.3, s["mur"] if p.rng.random() < 0.55 else s["joint"], m="x")
            x += 2.6
    p.b(lm, bas, 0, L, 0.8, 2.6, s["lis"], m="x")
    p.b(lm, bas + 0.8, 0, L, 0.4, 2, s["joint"], m="x")
    n = 7
    for k in range(n):  # créneaux coiffés
        x = 14.6 + (bout - 16.4) * k / (n - 1)
        p.b(x, bas + 1.2, 0, 2.6, 1.7, 1.9, s["mur"], m="x")
        p.b(x, bas + 2.9, 0, 3.1, 0.5, 2.4, s["lis"], m="x")
        if rang >= 4:
            p.b(x, bas + 3.4, 0, 0.9, 0.9, 0.9, "orPur", m="x")
    for x in (18.6, 26, 33.4):  # fenêtres : arc, croisée, store, jardinière
        p.b(x, 2.4, 0.9, 4.2, bas - 2.8, 0.5, s["lis"], m="x")
        p.b(x, 2.7, 1.1, 3.3, bas - 3.5, 0.4, s["vitre"], m="x")
        p.b(x, 2.7, 1.3, 0.35, bas - 3.5, 0.25, s["lis"], m="x")
        p.b(x, 2.5 + (bas - 3.2) / 2, 1.3, 3.3, 0.35, 0.25, s["lis"], m="x")
        for i in range(5):
            c = s["store"][i % 2]
            for j in range(3):
                p.b(x - 2 + i, bas - 0.5 - j * 0.35, 1.5 + j * 0.6, 1, 0.45, 0.7, c, m="x")
            p.b(x - 2 + i, bas - 1.7, 3, 0.8, 0.6, 0.3, c, m="x")
        p.b(x, 1.7, 1.8, 4.4, 0.9, 1.3, "boisFonce", m="x")
        for i in range(5):
            p.b(x - 1.7 + i * 0.85, 2.5, 1.8, 0.9, 0.8, 1, "feuille" if i % 2 else "feuilleClaire", "touffe", m="x")
            p.b(x - 1.7 + i * 0.85, 3.1, 2.1, 0.5, 0.5, 0.5, ("rose", "jaune", "blanc")[i % 3], m="x")
    for x in (14.6, 22.3, 29.7, 37.1):  # pilastres
        p.b(x, 0.6, 0.9, 1.3, bas - 0.4, 0.9, s["lis"], m="x")
        p.b(x, 0.6, 1, 1.9, 0.7, 1.2, "pierreF", m="x")
    # colonnes de l'entrée
    p.b(11, 0, 0, 3.4, haut, 3.4, s["mur"], m="x")
    p.b(11, 0, 0, 5, 1.2, 5, "pierreF", m="x")
    p.b(11, 1.2, 0, 4.4, 0.6, 4.4, "pierre", m="x")
    for y in np.arange(3, haut - 2, 1.5):
        p.b(11, y, 0, 3.8, 0.8, 2, s["joint"], m="x")
        p.b(11, y + 0.75, 0, 2, 0.8, 3.8, s["joint"], m="x")
    for y in (haut * 0.55, haut - 0.4):
        p.b(11, y, 0, 4.4, 0.8, 4.4, s["lis"], m="x")
        p.b(11, y + 0.8, 0, 3.9, 0.4, 3.9, "orPur", m="x")
    if rang == 2:
        p.b(11, haut + 0.8, 0, 3, 3, 3, "orPur", "boule", m="x")
    else:
        for x in (11, -11):
            p.oeuf(x, haut + 0.8, 0, 1.05, "blanc", s["store"][0])
    p.lanterne(11, haut * 0.55 - 3.4, 2.7, m="x")
    enseigne(p, haut, "bois" if rang == 2 else "orPur", ("jaune",) if rang == 2 else ("jaune", "rose", "cyan"))
    # fronton
    for k in range(5):
        p.b(0, haut + 2 + k * 0.8, 0.3, 17 - k * 3.4, 0.8, 1.9, s["lis"] if k % 2 else s["mur"])
    p.patte(0, haut + 2.6, 1.4, 0.75, "orPur")
    if rang == 3:
        for x, k in ((16.5, 1), (42.6, 1.25)):
            for dx, h, a in ((0, 4.4, 0), (0.9, 3, -16), (-0.9, 2.6, 18)):
                p.b(x + dx * k, 0, 3, 1.1 * k, h * k, 1.1 * k, "cyan" if dx else "rose", m="x", r=(0, 20, a))
    if rang >= 4:  # tours d'angle
        p.b(42, 0, 0, 6, haut, 6, s["mur"], m="x")
        p.b(42, 0, 0, 7.4, 1.4, 7.4, "pierreF", m="x")
        p.b(42, 1.4, 0, 6.8, 0.6, 6.8, "pierre", m="x")
        for y in np.arange(3, haut - 2, 1.9):
            p.b(42, y, 0, 6.3, 0.8, 3, s["joint"], m="x")
            p.b(42, y + 0.95, 0, 3, 0.8, 6.3, s["joint"], m="x")
        for y in (bas, haut - 0.6):
            p.b(42, y, 0, 7, 0.9, 7, s["lis"], m="x")
        for y in (3, haut - 6):
            p.b(42, y, 3.1, 2.8, 4, 0.5, s["lis"], m="x")
            p.b(42, y + 0.4, 3.35, 1.9, 3.1, 0.4, s["vitre"], m="x")
            p.b(42, y + 0.4, 3.55, 0.3, 3.1, 0.2, s["lis"], m="x")
        for dx in (-2.8, 0, 2.8):
            p.b(42 + dx, haut + 0.3, 2.9, 1.4, 1.2, 1, s["lis"], m="x")
        for k in range(7):
            l = 7.8 - k * 1.1
            p.b(42, haut + 0.3 + k * 1.15, 0, l, 1.15, l, s["toit"] if k % 2 else melange(C.get(s["toit"], s["toit"]) if isinstance(s["toit"], str) else s["toit"], (1, 1, 1), 0.14), m="x")
        p.b(42, haut + 8.3, 0, 0.5, 2, 0.5, "orPur", m="x")
        p.lueur(42, haut + 10.2, 0, 1, 1, 1, "jaune", m="x")
    if rang == 5:
        for x in (18.6, 26, 33.4):  # gemmes
            p.b(x, bas + 0.1, 1.5, 1.2, 1.2, 0.5, "rouge" if x != 26 else "bleu", m="x", r=(0, 0, 45))
        for k, c in enumerate(("rouge", "orange", "jaune", "vert", "bleu", "violet")):
            y, l = haut + 13 - k * 0.8, 13 - k * 0.8
            p.lueur(0, y, 0, l * 1.5, 0.8, 0.8, c)
            p.lueur(l * 0.88, y - 2.4, 0, l * 0.28, 2.4 + 0.8, 0.8, c, m="x")
            p.lueur(l - 0.4, haut + 0.8, 0, 0.8, y - haut - 3.2, 0.8, c, m="x")
        for x in (14, -14):
            p.b(x, 0, 5, 6, 0.8, 6, "pierreF")
            p.b(x, 0.8, 5, 5.2, 1.6, 5.2, "blanc")
            p.b(x, 2.4, 5, 5.8, 0.6, 5.8, "orPur")
    return p


# ------------------------------------------------------------------ marché
def etal(a, produit):
    """Étal en bois, auvent rayé, comptoir. Le vendeur se tient en z = 0, le client devant, en +Z."""
    p = Plan(sum(map(ord, produit)))
    p.b(0, 0, 0, 17, 0.5, 11, "boisFonce")
    p.planches(-8.4, 8.4, 0.3, 0.7, 0, 10.8, "bois", 1.4)
    for z in (4, -4.2):
        p.b(7.8, 0.5, z, 1.1, 11.2 if z < 0 else 9.4, 1.1, "boisFonce", m="x")
        p.b(7.8, 0.5, z, 1.7, 0.9, 1.7, "pierreF", m="x")
        p.b(7.8, 8.4, z, 1.5, 0.5, 1.5, "paille", m="x")
    p.b(6.4, 7.6, 4, 0.6, 2.8, 0.6, "bois", m="x", r=(0, 0, 45))
    # comptoir et nappe à festons
    p.planches(-7.3, 7.3, 0.7, 3.5, 4, 0.8, "bois", 1.0)
    p.b(0, 3.5, 3.6, 16, 0.5, 2.6, "paille")
    p.b(0, 3.2, 4.9, 16, 0.4, 0.3, "boisFonce")
    for i in range(9):
        c = a if i % 2 == 0 else "blanc"
        p.b(-4.4 + i * 1.1, 4, 3.6, 1.1, 0.15, 2.7, c)
        p.b(-4.4 + i * 1.1, 2.5, 5.05, 1.1, 1.6, 0.25, c)
        p.b(-4.4 + i * 1.1, 2, 5.05, 0.6, 0.5, 0.25, c)
    # fond et étagères
    p.planches(-7.4, 7.4, 0.7, 10.6, -4.6, 0.5, "boisFonce", 1.2)
    for y in (4.6, 7.4):
        p.b(0, y, -3.7, 14.4, 0.4, 1.8, "bois")
        for x in (-5.5, 0, 5.5):
            p.b(x, y - 0.7, -4.1, 0.4, 0.7, 0.9, "boisFonce")
    # auvent : 9 bandes en pente douce, bord festonné
    for i in range(9):
        c, x = (C[a] if i % 2 == 0 else C["blanc"]), -8.4 + i * 2.1
        for j in range(12):
            z = -5.2 + j * 1.05
            y = 12.6 - 0.027 * j * j
            p.b(x, y, z, 2.1, 0.5, 1.08, c if j % 4 else melange(c, (0, 0, 0), 0.07))
        p.b(x, 8, 6.9, 2.1, 1.5, 0.4, c)
        p.b(x, 7.4, 6.9, 1.3, 0.6, 0.4, c)
    p.b(0, 9.3, 6.9, 19.2, 0.4, 0.7, "orPur")
    # enseigne posée sur l'auvent (texte en z = 5.5)
    p.b(5, 11, 4.4, 0.7, 2, 0.7, "boisFonce", m="x")
    p.b(0, 12.2, 4.4, 14, 3.6, 0.9, a)
    for y in (11.6, 15.6):
        p.b(0, y, 4.4, 15.6, 0.8, 1.5, "orPur")
    p.b(7.3, 11.8, 4.4, 0.9, 4.2, 1.5, "orPur", m="x")
    p.b(7.3, 16.4, 4.4, 1.4, 1.4, 1.4, "blanc", "boule", m="x")
    for i in range(7):
        p.lueur(-6 + i * 2, 16.35, 4.7, 0.6, 0.6, 0.6, "jaune" if i % 2 == 0 else "blanc")
    p.lanterne(6.2, 6, 5.9, m="x")
    p.b(6.2, 8.4, 5.9, 0.2, 1, 0.2, "ardoise", m="x")
    p.tonneau(-10.4, 0, 3.4)
    p.tonneau(-10.6, 0, 0, 0.85)
    p.caisse(10.4, 0, 3.2, 3)
    p.caisse(10.6, 0, -0.4, 2.4)
    if produit == "oeufs":
        teintes = (("creme", "orange"), ("cyan", "bleu"), ("rose", "blanc"), ("feuilleClaire", "jaune"), ("violet", "cyan"))
        for r, y in enumerate((5, 7.8)):
            for i in range(5):
                p.oeuf(-5.6 + i * 2.8, y, -3.6, 0.52, *teintes[(i + r * 2) % 5])
        p.b(-10.4, 3.3, 3.4, 2.4, 0.3, 2.4, "paille", "rond")
        p.oeuf(-10.4, 3.4, 3.4, 0.6, "rose", "blanc")
        p.oeuf(10.4, 2.5, 3.2, 0.75, "jaune", "orange")
        p.b(5.8, 4, 3.6, 2.6, 0.5, 1.8, "ardoise")       # balance
        p.b(5.8, 4.5, 3.6, 0.5, 1.6, 0.5, "pierreF")
        p.b(5.8, 6, 3.6, 3, 0.25, 0.4, "orPur")
        p.b(4.6, 5.2, 3.6, 1.2, 0.3, 1.2, "orPur", "rond")
        p.b(7, 5.2, 3.6, 1.2, 0.3, 1.2, "orPur", "rond")
        for i in range(4):
            p.b(-6.2 + (i % 2) * 0.9, 4 + (i // 2) * 0.35, 3.6, 1, 0.35, 1, "orPur", "rond")
    elif produit == "halteres":
        def haltere(x, y, z, k, c, l=1.5):
            p.b(x, y + 0.9 * k - 0.2 * k, z, l * 2 * k, 0.4 * k, 0.4 * k, "pierre")
            for d, h in ((l * 0.72, 1.8), (l, 1.35)):
                p.b(x - d * k, y + (0.9 - h / 2) * k, z, 0.55 * k, h * k, h * k, c if h > 1.5 else "ardoise")
                p.b(x + d * k, y + (0.9 - h / 2) * k, z, 0.55 * k, h * k, h * k, c if h > 1.5 else "ardoise")
        for r, y in enumerate((5, 7.8)):
            for i in range(4):
                haltere(-5.2 + i * 3.5, y, -3.6, 0.95, ("rouge", "bleu", "vert", "orPur", "violet")[(i + r) % 5])
        haltere(10.4, 2.5, 3.2, 1.2, "rouge")
        haltere(6, 4, 3.6, 0.9, "orPur")
        for i in range(3):  # disques empilés
            p.b(-6.3, 4 + i * 0.45, 3.6, 2 - i * 0.35, 0.45, 2 - i * 0.35, ("ardoise", "rouge", "ardoise")[i], "rond")
        p.b(-10.4, 3.3, 3.4, 0.5, 2.4, 0.5, "pierre", r=(0, 0, 14))
    else:
        def canon(x, y, z, k, c):
            p.b(x, y + 0.7 * k, z, 1.1 * k, 1.1 * k, 2.6 * k, c, r=(-24, 0, 0))
            p.b(x, y + 1.25 * k, z + 1.1 * k, 1.35 * k, 1.35 * k, 0.4 * k, "orPur", r=(-24, 0, 0))
            for s in (-0.8, 0.8):
                p.b(x + s * k, y, z - 0.2 * k, 0.4 * k, 1.5 * k, 1.5 * k, "boisFonce")
                p.b(x + s * 1.2 * k, y + 0.5 * k, z - 0.2 * k, 0.3 * k, 0.5 * k, 0.5 * k, "orPur")
        for i, c in enumerate(("rouge", "bleu", "violet", "orange")):
            canon(-5.2 + i * 3.5, 5, -3.6, 0.8, c)
        for i in range(6):
            p.b(-5.6 + i * 2.2, 7.8, -3.6, 1.4, 1.4, 1.4, "ardoise" if i % 2 else "pierreF", "boule")
        canon(10.4, 2.5, 3, 1.2, "bleu")
        canon(6, 4, 3.6, 0.8, "orPur")
        for dx, dy in ((-0.8, 0), (0.8, 0), (0, 1.2)):
            p.b(-6.2 + dx, 4 + dy, 3.6, 1.5, 1.5, 1.5, "ardoise", "boule")
        p.b(-10.4, 3.3, 3.4, 1.8, 1.8, 1.8, "ardoise", "boule")
    return p


def mur_marche():
    """Mur de briques et de bois derrière les étals, 76 de long, avec lierre, fanions et lampes."""
    p = Plan(31)
    p.b(0, 0, 0, 76, 13, 2, "brique", partie="corps")
    p.b(0, 0, 0, 77, 1.6, 3.4, "pierreF")
    for r in range(9):
        x = -37 + 1.6 * (r % 2)
        while x < 37:
            if p.rng.random() < 0.6:
                p.b(x, 2 + r * 1.2, 1, 2.8, 0.95, 0.4, "brique" if p.rng.random() < 0.5 else "briqueF")
            x += 3.2
    p.b(0, 13, 0, 77, 1, 3.2, "pierre")
    for x in np.linspace(-37, 37, 5):
        p.b(x, 0, 0, 3.4, 16, 3.8, "bois")
        p.b(x, 0, 0, 4.6, 2, 4.8, "pierreF")
        p.b(x, 16, 0, 4.6, 0.9, 4.8, "boisFonce")
        for k in range(3):
            p.b(x, 16.9 + k * 0.9, 0, 3.6 - k * 1.1, 0.9, 3.6 - k * 1.1, "rouge" if k % 2 == 0 else "orange")
        p.lueur(x, 19.6, 0, 1.2, 1.2, 1.2, "jaune")
    for s in range(4):  # guirlandes
        x0 = -37 + s * 18.5
        for i in range(9):
            t = i / 8
            y = 15 - 3 * (1 - (2 * t - 1) ** 2)
            c = ("rouge", "jaune", "bleu", "vert", "rose")[i % 5]
            p.b(x0 + 1.6 + t * 15.3, y, 2.2, 1.5, 1.2, 0.3, c)
            p.b(x0 + 1.6 + t * 15.3, y - 0.6, 2.2, 0.7, 0.6, 0.3, c)
    for _ in range(26):  # lierre
        x, y = p.rng.uniform(-36, 36), p.rng.choice((11.4, 12.4, 13.2, 0.6))
        p.b(x, y, 1.3, p.rng.uniform(1.6, 3.4), p.rng.uniform(1.2, 2.2), 1.4, "feuille" if p.rng.random() < 0.5 else "feuilleClaire", "touffe")
    return p


# ------------------------------------------------------------------ mobilier
def lampadaire():
    p = Plan(41)
    p.b(0, 0, 0, 2.4, 0.7, 2.4, "pierreF", "rond")
    p.b(0, 0.7, 0, 1.7, 0.8, 1.7, "ardoise", "rond")
    p.b(0, 1.5, 0, 0.8, 8.6, 0.8, "ardoise")
    p.b(0, 4.6, 0, 1.2, 0.4, 1.2, "orPur")
    p.b(0, 9.4, 0, 1.4, 0.5, 1.4, "orPur")
    p.b(1.4, 10, 0, 3.6, 0.5, 0.5, "ardoise")
    p.b(0.9, 9, 0, 0.35, 1.6, 0.35, "ardoise", r=(0, 0, -45))
    p.b(2.6, 9.4, 0, 0.3, 0.7, 0.3, "ardoise")
    p.lanterne(2.6, 7.2, 0)
    p.b(-0.9, 5.2, 0, 1.2, 0.3, 0.3, "ardoise")
    p.b(-1.4, 3.6, 0, 1.5, 1.2, 1.5, "feuille", "touffe")
    p.b(-1.6, 4.2, 0.5, 0.5, 0.5, 0.5, "rose")
    p.b(-1.1, 4.3, -0.4, 0.5, 0.5, 0.5, "jaune")
    return p


def banc():
    p = Plan(42)
    for i in range(3):
        p.b(0, 1.5, -0.7 + i * 0.75, 7, 0.4, 0.6, melange(C["bois"], (1, 1, 1), 0.06 * i))
    for i in range(2):
        p.b(0, 2.5 + i * 0.9, -1.25, 7, 0.65, 0.35, melange(C["bois"], (1, 1, 1), 0.08 * i))
    p.b(2.9, 0, 0, 0.5, 1.5, 1.9, "ardoise", m="x")
    p.b(2.9, 1.5, -1.45, 0.5, 2.7, 0.4, "ardoise", m="x")
    p.b(3.2, 2.5, 0, 0.4, 0.35, 1.9, "orPur", m="x")
    p.b(3.2, 1.7, 0.8, 0.4, 0.8, 0.4, "ardoise", m="x")
    return p


def bac_fleurs():
    p = Plan(43)
    p.b(0, 0, 0, 6.4, 0.5, 3.2, "pierreF")
    p.b(0, 0.5, 0, 6, 1.4, 2.8, "bois")
    for i in range(6):
        p.b(-2.5 + i, 0.6, 1.4, 0.85, 1.2, 0.3, melange(C["bois"], (1, 1, 1), 0.1 * (i % 2)))
    p.b(0, 1.8, 0, 6.4, 0.4, 3.2, "boisFonce")
    for i in range(5):
        p.b(-2.4 + i * 1.2, 2, 0, 1.8, 1.3 + 0.5 * (i % 2), 2.2, "feuille" if i % 2 else "feuilleClaire", "touffe")
    for i in range(12):
        p.b(p.rng.uniform(-2.7, 2.7), 2.9 + p.rng.random() * 0.8, p.rng.uniform(-1, 1), 0.65, 0.65, 0.65, ("rose", "jaune", "blanc", "rouge", "violet")[i % 5])
    return p


def fontaine():
    p = Plan(44)
    p.b(0, 0, 0, 29, 0.6, 29, "pierreF", "rond")
    p.b(0, 0.6, 0, 27, 1.6, 27, "pierre", "rond")
    p.b(0, 2.2, 0, 27.8, 0.6, 27.8, "blanc", "rond")
    p.b(0, 2.25, 0, 24, 0.56, 24, "eau", "rond")
    for i in range(16):
        a = i * math.pi / 8
        p.b(math.cos(a) * 13.3, 0.6, math.sin(a) * 13.3, 1.6, 1.8, 1.6, "orPur" if i % 4 == 0 else "pierreF", "rond")
        p.b(math.cos(a + 0.2) * 9, 2.8, math.sin(a + 0.2) * 9, 1.8, 0.06, 0.8, "eauClaire")
    for y, l, h, c in ((2.4, 11, 2.6, "pierre"), (5, 12.4, 0.7, "blanc"), (5.1, 10.4, 0.7, "eau"), (5.6, 6.4, 2.6, "pierre"), (8.2, 7.8, 0.7, "blanc"), (8.3, 6, 0.7, "eau"), (8.8, 3.6, 1.6, "orPur")):
        p.b(0, y, 0, l, h, l, c, "rond")
    for i in range(8):
        a = i * math.pi / 4
        for r, y0, h in ((6, 2.6, 3), (3.7, 5.8, 2.9)):
            p.b(math.cos(a) * r, y0, math.sin(a) * r, 0.9, h, 0.9, "eauClaire" if i % 2 else "cyan")
    return p


def medaillon():
    """Point d'arrivée : grande rosace de pierre, patte dorée au centre."""
    p = Plan(45)
    for k, (l, c) in enumerate(((22, "pierreF"), (20.4, "pierre"), (18, "orPur"), (17, "bleu"), (13, "cyan"), (12, "blanc"))):
        p.b(0, 0, 0, l, 0.3 + k * 0.08, l, c, "rond")
    for i in range(12):
        a = i * math.pi / 6
        p.b(math.cos(a) * 7.5, 0, math.sin(a) * 7.5, 1.3, 0.72, 1.3, "jaune" if i % 2 else "blanc", "rond")
    q = 1.7
    p.b(0, 0, 1.6, 2.6 * q, 0.85, 2 * q, "orange", "rond")
    for dx, dz in ((-1.7, -0.5), (-0.6, -1.5), (0.6, -1.5), (1.7, -0.5)):
        p.b(dx * q, 0, dz * q, 0.95 * q, 0.85, 1.15 * q, "orange", "rond")
    return p


# ------------------------------------------------------------------ montagnes : relief en terrasses, cases de 5 studs
PAS = 5.0
BORD, FOND = 330.0, 300.0
ROCHE = [rgb(118, 74, 82), rgb(140, 84, 78), rgb(164, 98, 78), rgb(186, 116, 82), rgb(204, 136, 92)]
LOIN = [rgb(84, 86, 146), rgb(98, 102, 164), rgb(114, 122, 184)]


def bruit2(x, z, l, graine):
    """Bruit lissé en deux dimensions, de période l."""
    xi, zi = np.floor(x / l), np.floor(z / l)
    fx, fz = x / l - xi, z / l - zi
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    h = lambda a, b: D.hasard(a, b, np.full_like(a, graine))
    return ((h(xi, zi) * (1 - fx) + h(xi + 1, zi) * fx) * (1 - fz) + (h(xi, zi + 1) * (1 - fx) + h(xi + 1, zi + 1) * fx) * fz)


def relief(X, Z):
    """Hauteur du sol au point (x, z) du monde, en studs ; 0 = pas de roche."""
    d = np.maximum(np.abs(X) - BORD, Z - FOND)          # distance au bord de la zone de jeu
    d = d + (bruit2(X, Z, 46, 5) - 0.5) * 34 + (bruit2(X, Z, 15, 6) - 0.5) * 16
    fond = Z - FOND > np.abs(X) - BORD
    premier = 34 + 34 * bruit2(X, Z, 90, 1)
    # trois murs successifs, chacun à sa distance ; une petite terrasse devant
    h = np.where(d > 0, premier * 0.42, 0)
    h = np.where(d > 12 + 14 * bruit2(X, Z, 40, 2), premier, h)
    h = np.where(d > 42 + 24 * bruit2(X, Z, 60, 3), premier + 30 + 26 * bruit2(X, Z, 70, 4), h)
    pic = np.maximum(0, bruit2(X, Z, 110, 7) - 0.28) * 2.1
    h = np.where(d > 84, np.maximum(h, 78 + pic * 128 * np.clip((d - 70) / 60, 0, 1) + 16 * bruit2(X, Z, 26, 8)), h)
    # un grand sommet derrière la cascade
    h = np.maximum(h, np.where(Z > FOND + 84, 215 * np.exp(-((X - 14) / 88) ** 2 - ((Z - FOND - 165) / 70) ** 2) + 14 * bruit2(X, Z, 22, 13), 0))
    # la cascade : deux chutes et un canal
    ax = np.abs(X)
    chute = np.where(Z < FOND + 4, 0, np.where(Z < FOND + 36, 60, np.where(Z < FOND + 74, 115, h)))
    h = np.where(fond & (ax < 21), chute, h)
    # berges : elles descendent en gradins irréguliers en s'éloignant de l'eau
    e = ax - 21 + (bruit2(X, Z, 13, 9) - 0.5) * 16
    recul = Z - FOND + (bruit2(X, Z, 17, 10) - 0.5) * 18
    berge = np.where(recul < -4, 0, np.where(recul < 26, 72, np.where(recul < 84, 134, 0))) - np.maximum(0, e) * 1.5 - 12 * bruit2(X, Z, 9, 11)
    h = np.where(fond & (ax >= 21) & (ax < 62), np.maximum(h, berge), h)
    return np.round(h / PAS) * PAS


def montagnes(teintes):
    """-> {id: (g, grille, vide)} et les replats où planter des arbres."""
    xs = np.arange(-500, 500, PAS) + PAS / 2
    zs = np.arange(-430, 510, PAS) + PAS / 2
    X, Z = np.meshgrid(xs, zs, indexing="ij")
    H = relief(X, Z)
    H[(np.abs(X) < BORD - 14) & (Z < FOND - 14)] = 0
    n = int(H.max() / PAS) + 1
    K = np.arange(n)[None, :, None]
    plein = (K + 0.5) * PAS < H[:, None, :]
    d = np.maximum(np.abs(X) - BORD, Z - FOND)
    loin = (d > 78)[:, None, :]
    I, KK, J = np.meshgrid(np.arange(len(xs)), np.arange(n), np.arange(len(zs)), indexing="ij")
    b1 = D.hasard(I // 2, KK, J // 2)
    # strates ondulées : la couche change de teinte avec l'altitude
    onde = (bruit2(X, Z, 60, 12) * 3).astype(int)[:, None, :]
    couche = (KK + onde) // 3
    r = np.array([teintes(c) for c in ROCHE])
    rf = np.array([teintes(melange(c, (0, 0, 0), 0.12)) for c in ROCHE])
    l = np.array([teintes(c) for c in LOIN])
    lf = np.array([teintes(melange(c, (1, 1, 1), 0.1)) for c in LOIN])
    coul = np.where(b1 < 0.16, rf[np.minimum(couche % 7, 4)], r[np.minimum(couche % 7, 4)])
    coul = np.where(loin & (KK * PAS > 60), np.where(b1 < 0.15, lf[couche % 3], l[couche % 3]), coul)
    prof = (H / PAS)[:, None, :] - KK  # 1 = case du dessus
    herbe, herbe2 = teintes(C["herbe"]), teintes(C["herbeClaire"])
    neige, neige2 = teintes(C["blanc"]), teintes(rgb(214, 228, 255))
    haut = prof <= 1.01
    coulure = (prof <= 2.01) & (D.hasard(I, KK * 0, J) < 0.42)
    enneige = (H[:, None, :] > 150)
    coul = np.where((haut | coulure) & ~enneige & ~(loin & (H[:, None, :] > 118)), np.where(b1 < 0.3, herbe2, herbe), coul)
    coul = np.where(enneige & ((prof <= 2.01) | (coulure & (prof <= 4))), np.where(b1 < 0.25, neige2, neige), coul)
    grille = np.where(plein, coul + 1, 0).astype(np.int32)
    vide = np.pad(grille, 1) == 0
    vide[:, 0, :] = False            # posé au sol
    # dos des montagnes et bord extérieur : jamais vus
    vide[0], vide[-1], vide[:, :, -1] = False, False, False
    morceaux = {}
    gx, gy, gz = np.append(xs - PAS / 2, xs[-1] + PAS / 2), np.arange(n + 1) * PAS, np.append(zs - PAS / 2, zs[-1] + PAS / 2)

    def coupe(ident, x0, x1, z0, z1):
        i0, i1 = np.searchsorted(xs, (x0, x1))
        j0, j1 = np.searchsorted(zs, (z0, z1))
        g = grille[i0:i1, :, j0:j1]
        if g.any():
            morceaux[ident] = ([gx[i0:i1 + 1], gy, gz[j0:j1 + 1]], g, vide[i0:i1 + 2, :, j0:j1 + 2])

    for k in range(5):
        coupe(f"mont_fond{k + 1}", -500 + 200 * k, -300 + 200 * k, 285, 510)
    for nom, x0, x1 in (("ouest", -500, -300), ("est", 300, 500)):
        for k, (z0, z1) in enumerate(((-430, -310), (-310, -190), (-190, -30), (-30, 130), (130, 285))):
            coupe(f"mont_{nom}{k + 1}", x0, x1, z0, z1)
    # murs invisibles : le premier bloc de roche, par tranches de 20 studs { x, z, longueur x, longueur z }
    murs, roche = [], H > 0
    for j in range(0, len(zs) - 4, 4):
        for sens in (-1, 1):
            c = [abs(xs[i]) for jj in range(j, j + 4) for i in np.nonzero(roche[:, jj] & (np.sign(xs) == sens))[0]]
            if c and zs[j] < FOND + 20:
                murs.append((sens * (min(c) - PAS / 2 + 15), float(zs[j] + 1.5 * PAS), 30, 20))
    for i in range(0, len(xs) - 4, 4):
        c = [zs[j] for ii in range(i, i + 4) for j in np.nonzero(roche[ii] & (zs > FOND - 40))[0]]
        if c and abs(xs[i]) < BORD:
            murs.append((float(xs[i] + 1.5 * PAS), min(c) - PAS / 2 + 15, 20, 30))
    # replats herbeux, bien visibles
    rng, arbres = random.Random(8), []
    for _ in range(4000):
        i, j = rng.randrange(2, len(xs) - 2), rng.randrange(2, len(zs) - 2)
        h = H[i, j]
        if 10 < h < 112 and (H[i - 1:i + 2, j - 1:j + 2] == h).all() and d[i, j] < 90 and not (abs(xs[i]) < 45 and zs[j] > 250):
            if all((xs[i] - a[0]) ** 2 + (zs[j] - a[2]) ** 2 > 24 ** 2 for a in arbres):
                arbres.append((float(xs[i]), float(h), float(zs[j])))
    return morceaux, arbres[:70], murs


def cascade_eau():
    """Nappes d'eau en relief, dans les coordonnées du monde (le fond est à z = FOND)."""
    p = Plan(51)
    teinte = [C["eau"], rgb(70, 178, 255), rgb(118, 206, 255), C["eauClaire"], C["blanc"]]
    for bas, haut, z in ((0, 60, FOND + 4), (60, 115, FOND + 36)):
        for i in range(21):
            x = -20 + i * 2
            y, k = bas, i % 3
            while y < haut:
                h = min(haut - y, p.rng.choice((4, 7, 10, 14)))
                e = p.rng.choice((1.6, 2.2, 3))
                p.b(x, y, z - e / 2, 2, h, e, teinte[(k + p.rng.randrange(3)) % 4])
                y, k = y + h, k + 1
            p.b(x, haut - 1, z - 1.6, 2, 1.8 + 0.6 * (i % 2), 3.4, teinte[4])        # lèvre d'écume
            p.b(x, bas, z - 3.6, 2, p.rng.choice((1.4, 2.2, 3.2)), p.rng.choice((3, 4.4, 6)), teinte[4 if i % 3 else 3])
    p.b(0, 59.8, FOND + 20, 42, 1, 32, "eau")
    p.b(0, 114.8, FOND + 55, 42, 1, 38, "eau")
    for x, z, s in ((-23, FOND - 2, 5), (24, FOND - 1, 6), (-15, FOND - 5, 3.4), (12, FOND - 6, 3), (22, FOND + 6, 4), (-22, FOND + 7, 4.4)):
        p.b(x, 0, z, s * 1.6, s * 1.5, s * 1.4, "pierreF", "roche")
        p.b(x, s * 1.4, z, s * 1.2, s * 0.35, s, "herbeClaire", "touffe")
    return p


# ------------------------------------------------------------------ catalogue
# id: (plan, taille d'un voxel, plafond de triangles par morceau, découpe éventuelle)
CATALOGUE = {
    "v_panneau_haltere": (panneau_haltere, 0.2, 5000, None),
    "v_panneau_enclos": (panneau_enclos, 0.3, 6000, None),
    "v_panneau_chantier": (panneau_chantier, 0.3, 5000, None),
    "v_panneau_classement": (panneau_classement, 0.45, 7000, None),
    "v_arche": (arche_quartier, 0.45, 9000, None),
    **{f"v_facade{r}": (lambda r=r: facade(r), 0.4, 9000, morceau) for r in range(1, 6)},
    "v_etal_oeufs": (lambda: etal("bleu", "oeufs"), 0.28, 15000, None),
    "v_etal_halteres": (lambda: etal("rouge", "halteres"), 0.28, 15000, None),
    "v_etal_canons": (lambda: etal("violet", "canons"), 0.28, 15000, None),
    "v_mur": (mur_marche, 0.5, 15000, None),
    "v_lampadaire": (lampadaire, 0.22, 2200, None),
    "v_banc": (banc, 0.25, 1500, None),
    "v_bac": (bac_fleurs, 0.3, 2600, None),
    "v_fontaine": (fontaine, 0.5, 14000, None),
    "v_medaillon": (medaillon, 0.4, 9000, None),
    "v_cascade": (cascade_eau, 1.0, 12000, None),
}


def modele(ident, teintes, catalogue=CATALOGUE):
    """-> ({partie: quads}, neon)"""
    faire, u, plafond, coupe = catalogue[ident]
    p = faire()
    parties = {}
    for s in p.l:
        parties.setdefault(coupe(s["c"][0]) if coupe else s["partie"] or "corps", []).append(s)
    sortie = {}
    for nom, l in parties.items():
        v = u
        while True:
            q = D.quads(*D.voxeliser(l, v, teintes), sol=min(s["c"][1] - s["t"][1] / 2 for s in l) < 0.01)
            if len(q) * 2 <= plafond:
                break
            v *= 1.12
        sortie[nom] = q
    return sortie, p.neon


def executer(essais, lesquels, catalogue=CATALOGUE, nom="village", directs=None):
    """directs : {id: quads} déjà faits, sans passer par les voxels."""
    import bpy
    V = {"__file__": str(D.ICI / "voxel.py")}
    exec(compile((D.ICI / "voxel.py").read_text(encoding="utf-8"), V["__file__"], "exec"), V)
    essais = pathlib.Path(essais)
    essais.mkdir(parents=True, exist_ok=True)
    sc = bpy.data.scenes.new("Village")
    bpy.context.window.scene = sc
    tout = lesquels == ["tout"]
    teintes, lot, neons, arbres, murs = D.Teintes(), {}, {}, [], []
    for ident in catalogue if tout else [i for i in lesquels if i in catalogue]:
        lot[ident], neons[ident] = modele(ident, teintes, catalogue)
    for ident, q in (directs or {}).items():
        lot[ident] = {"corps": q}
    if nom == "village" and (tout or "monts" in lesquels):
        morceaux, arbres, murs = montagnes(teintes)
        for ident, (g, grille, vide) in morceaux.items():
            lot[ident] = {"corps": D.quads(g, grille, False, vide)}

    img = D.image_palette(teintes, "VillagePalette")
    mat = bpy.data.materials.new("Village")
    mat.use_nodes = True
    nt = mat.node_tree
    b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image, tex.interpolation = img, "Closest"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    apercu = V["materiau_apercu"](img)

    mesures, objets, packs, poids = {}, [], [[]], 0
    for ident, parties in lot.items():
        racine = V["poser"](sc, ident, None)
        miens = []
        for partie, q in parties.items():
            assert len(q) * 2 < 20000, (ident, partie, len(q) * 2)
            me, centre, taille = D.en_mesh(f"{ident}_{partie}", q, mat)
            miens.append(V["poser"](sc, f"{ident}_{partie}", me, racine, (centre[0], -centre[2], centre[1])))
            mesures.setdefault(ident, {})[partie] = [*centre, *taille]
        n = sum(map(len, parties.values()))
        print(f"  {ident} : {n * 2} triangles, {len(neons.get(ident, []))} lueurs")
        if poids + n * OCTETS > 13e6:
            packs.append([])
            poids = 0
        poids += n * OCTETS
        packs[-1].append((racine, miens))
        objets.append((racine, miens))
    if tout:
        for k, pack in enumerate(packs, 1):
            bpy.ops.object.select_all(action="DESELECT")
            for racine, miens in pack:
                for o in (racine, *miens):
                    o.select_set(True)
            f = D.ASSETS / f"{nom}_pack{k}.glb"
            bpy.ops.export_scene.gltf(filepath=str(f), export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True, export_animations=False)
            print(f"{f.name} : {len(pack)} modèles, {f.stat().st_size / 1e6:.1f} Mo")
        nb = lambda v: f"{round(float(v), 2) + 0.0:g}"
        lignes = [f"-- Généré par outils-3d/voxel_{nom}.py : ne pas modifier à la main.",
                  "-- meshes[id] = { partie = { centre x, y, z, taille x, y, z } } ; neon[id] = { { x, y, z, taille x, y, z, r, g, b } } ;",
                  "-- arbres = replats des montagnes où en planter { x, y, z } ; murs = arrêtent le joueur au pied des falaises { x, z, longueur x, longueur z }.", "return {", "\tmeshes = {"]
        for ident, parties in mesures.items():
            lignes.append(f"\t\t{ident} = {{ " + ", ".join(f"{p} = {{ {', '.join(map(nb, m))} }}" for p, m in parties.items()) + " },")
        lignes += ["\t},", "\tneon = {"]
        for ident, l in neons.items():
            if l:
                lignes.append(f"\t\t{ident} = {{ " + ", ".join("{ " + ", ".join(map(nb, e)) + " }" for e in l) + " },")
        lignes += ["\t},", "\tarbres = { " + ", ".join("{ " + ", ".join(map(nb, a)) + " }" for a in arbres) + " },",
                   "\tmurs = { " + ", ".join("{ " + ", ".join(map(nb, a)) + " }" for a in murs) + " },", "}", ""]
        (D.SHARED / f"{nom.capitalize()}Mesures.luau").write_text("\n".join(lignes), encoding="utf-8")
    for _, miens in objets:
        for o in miens:
            o.data.materials[0] = apercu
    vues = [o for o in objets if not o[0].name.startswith("mont_") and o[0].name != "v_cascade"]
    if vues:
        grande(V, sc, vues, (D.ASSETS if tout else essais) / f"apercu_{nom}.png")
    monts = [o for o in objets if o not in vues]
    if monts:
        paysage(V, sc, objets, monts, essais / "apercu_monts.png")


def rendu(sc, chemin, l, h):
    import bpy
    r = sc.render
    r.engine, r.film_transparent, r.resolution_percentage = "BLENDER_EEVEE", False, 100
    r.resolution_x, r.resolution_y = l, h
    r.image_settings.file_format, r.filepath = "PNG", str(chemin)
    sc.world = sc.world or bpy.data.worlds.new("Ciel")
    sc.world.color = (0.22, 0.34, 0.48)
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 8
    bpy.ops.render.render(write_still=True, scene=sc.name)


def grande(V, sc, objets, chemin):
    """Planche à grandes cases (420 px) : on y juge les détails."""
    import bpy
    from mathutils import Matrix, Vector
    col = min(4, len(objets))
    vue = Matrix.Rotation(math.radians(12), 3, "X") @ Matrix.Rotation(math.radians(24), 3, "Z")
    for o in sc.collection.objects:
        o.hide_render = True
    memoire = [o[0].matrix_world.copy() for o in objets]
    for n, (racine, miens) in enumerate(objets):
        pts = np.concatenate([np.array([vue @ (o.location + v.co) for v in o.data.vertices]) for o in miens])
        lo, hi = pts.min(0), pts.max(0)
        k = 0.95 / max(hi[0] - lo[0], hi[2] - lo[2])
        racine.matrix_world = Matrix.Translation((n % col, 0, -(n // col))) @ Matrix.Scale(k, 4) @ vue.to_4x4()
        racine.location -= Vector((k * (lo[0] + hi[0]) / 2, 0, k * (lo[2] + hi[2]) / 2))
        for o in miens:
            o.hide_render = False
    rangs = -(-len(objets) // col)
    cam = bpy.data.cameras.new("Cam")
    cam.type, cam.ortho_scale = "ORTHO", max(col, rangs)
    co = V["poser"](sc, "Cam", cam, loc=((col - 1) / 2, -20, -(rangs - 1) / 2))
    co.rotation_euler = (math.pi / 2, 0, 0)
    sc.camera = co
    rendu(sc, chemin, col * 420, rangs * 420)
    for (racine, _), m in zip(objets, memoire):
        racine.matrix_world = m


def paysage(V, sc, objets, monts, chemin):
    """Les montagnes vues depuis le quartier (repère Blender : x, -z, y)."""
    import bpy
    from mathutils import Vector
    for _, miens in objets:
        for o in miens:
            o.hide_render = True
    for _, miens in monts:
        for o in miens:
            o.hide_render = False
    cam = bpy.data.cameras.new("Cam2")
    cam.lens, cam.clip_end = 20, 3000
    co = V["poser"](sc, "Cam2", cam, loc=(-60, 160, 60))
    co.rotation_euler = (Vector((30, -300, 60)) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    rendu(sc, chemin, 1500, 700)


if __name__ == "__main__" and "--" in sys.argv:
    args = sys.argv[sys.argv.index("--") + 1:]
    executer(args[0], args[1:])
