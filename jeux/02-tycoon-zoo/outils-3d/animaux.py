"""
Rôle    : construit les dix animaux du tycoon zoo dans la scène Blender « Zoo », puis écrit assets/animaux.glb,
          assets/animaux_pivots.json et le rendu assets/apercu_animaux.png. Une seule texture palette.
          Usage (Blender) : p = ".../outils-3d/animaux.py"; exec(open(p, encoding="utf-8").read(), {"__file__": p})
          Les autres scènes du fichier ne sont pas touchées ; rien n'est enregistré dans un .blend.
          1 unité = 1 stud, sol à z = 0, la face regarde vers -Y (dans le GLB : +Z). Gauche de l'animal = +X.
          La taille de la rareté (Reglages.RARETES.taille) est déjà dans les modèles : importer à l'échelle 1.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import json, math, pathlib
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

ASSETS = pathlib.Path(__file__).resolve().parent.parent / "assets"

COULEURS = {
    "noir": (28, 24, 36), "blanc": (255, 255, 255), "joue": (255, 130, 150), "creme": (255, 244, 214),
    "jaune": (255, 220, 70), "jaunec": (255, 240, 150), "orange": (255, 140, 40),
    "vert": (90, 196, 80), "vertf": (52, 140, 66), "vertc": (226, 248, 168),
    "roux": (236, 114, 42), "rouxf": (170, 70, 36), "brun": (78, 46, 42),
    "neige": (246, 246, 250), "gris": (208, 210, 224), "encre": (44, 42, 54), "violet": (178, 92, 250), "violetf": (116, 54, 186),
    "or": (255, 188, 36), "orf": (214, 134, 20), "rouge": (212, 62, 54), "rougef": (148, 36, 48),
    "ciel": (146, 216, 255), "cielf": (86, 168, 238), "cielc": (214, 244, 255),
    "turq": (84, 226, 200), "turqf": (38, 128, 142), "cristal": (176, 255, 246),
    "bleu": (80, 100, 204), "bleuf": (50, 60, 146), "bleuc": (140, 170, 250),
    "lilas": (240, 200, 255), "prisme": (142, 90, 255), "rose": (255, 120, 200), "cyan": (110, 232, 255),
    "nuit": (62, 32, 112), "nuitf": (38, 18, 74), "nuitc": (112, 70, 180), "magenta": (255, 70, 178),
}
NOMS = list(COULEURS)
ECHELLE = 0.85  # pour rester proche de la hauteur des anciens animaux en cubes


class Partie:
    def __init__(self, nom, pivot):
        self.nom, self.pivot, self.bm = nom, Vector(pivot), bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def boite(self, c, t, coul, r=(0, 0, 0), b=None, seg=1):
        """Cube biseauté : centre, taille, couleur, rotation en degrés. b = 0 : arêtes vives (petits détails)."""
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1)
        for v in tmp.verts:
            v.co = Vector((v.co.x * t[0], v.co.y * t[1], v.co.z * t[2]))
        if b is None:  # les petites pièces restent à arêtes vives (budget de triangles)
            b = min(t) * 0.18 if min(t) >= 0.42 else 0
        if b:
            bmesh.ops.bevel(tmp, geom=tmp.edges[:], offset=b, segments=seg, affect="EDGES", profile=0.5)
        M = Matrix.Translation(c) @ Euler([math.radians(a) for a in r]).to_matrix().to_4x4()
        i = NOMS.index(coul)
        uv = ((i % 8 + 0.5) / 8, 1 - (i // 8 + 0.5) / 8)
        tmp.verts.index_update()
        verts = [self.bm.verts.new(M @ v.co) for v in tmp.verts]
        for f in tmp.faces:
            face = self.bm.faces.new([verts[v.index] for v in f.verts])
            for boucle in face.loops:
                boucle[self.uv].uv = uv
        tmp.free()
        return self

    def rond(self, c, t, coul, r=(0, 0, 0)):
        """Gros volume bien arrondi (corps, têtes)."""
        return self.boite(c, t, coul, r, b=min(t) * 0.24, seg=2)


class Animal:
    def __init__(self, nom, taille):
        self.nom, self.taille, self.parties = nom, taille * ECHELLE, {}

    def partie(self, suffixe, pivot=(0, 0, 0)):
        if suffixe not in self.parties:
            self.parties[suffixe] = Partie(f"{self.nom}_{suffixe}", pivot)
        return self.parties[suffixe]

    def pattes(self, x, yav, yar, t, coul, pied=None, tar=None):
        """4 pattes : 1 avant gauche (+X), 2 avant droite, 3 arrière gauche, 4 arrière droite."""
        for n, (sx, y) in enumerate(((1, yav), (-1, yav), (1, yar), (-1, yar)), 1):
            d = tar if tar and n > 2 else t
            p = self.partie(f"patte{n}", (sx * x, y, d[2]))
            p.boite((sx * x, y, d[2] / 2), d, coul)
            if pied:
                p.boite((sx * x, y - 0.12, 0.14), (d[0] + 0.14, d[1] + 0.22, 0.28), pied)


def yeux(p, y, z, x, w=0.44, h=0.56, joue=True, fond=None):
    """Deux grands yeux brillants sur la face à la profondeur y (plus une joue dessous)."""
    for s in (-1, 1):
        if fond:
            p.boite((s * x, y - 0.03, z), (w + 0.18, 0.1, h + 0.18), fond, b=0.04)
        p.boite((s * x, y - 0.09, z), (w, 0.12, h), "noir", b=0.05)
        p.boite((s * x + w * 0.17, y - 0.16, z + h * 0.2), (w * 0.38, 0.06, h * 0.3), "blanc", b=0)
        p.boite((s * x - w * 0.2, y - 0.16, z - h * 0.24), (w * 0.18, 0.06, h * 0.13), "blanc", b=0)
        if joue:
            p.boite((s * (x + w * 0.62), y - 0.04, z - h * 0.72), (0.34, 0.1, 0.2), "joue", b=0.04)


# ==================== Monde 1 ====================
def poussin():
    a = Animal("poussin", 1.0)
    c = a.partie("corps", (0, 0, 1.3))
    c.rond((0, 0.1, 1.3), (2.1, 2.1, 1.7), "jaune")
    c.boite((0, -0.98, 1.1), (1.3, 0.12, 0.9), "jaunec")
    t = a.partie("tete", (0, -0.3, 2.1))
    t.rond((0, -0.35, 2.85), (2.3, 1.9, 1.8), "jaune")
    yeux(t, -1.3, 2.95, 0.55)
    t.boite((0, -1.45, 2.55), (0.7, 0.4, 0.22), "orange")
    t.boite((0, -1.37, 2.35), (0.46, 0.25, 0.18), "orange")
    for x, h, ang, z in ((0, 0.6, 0, 3.95), (0.32, 0.42, 30, 3.85), (-0.32, 0.42, -30, 3.85)):
        t.boite((x, -0.35, z), (0.26, 0.3, h), "orange" if x else "jaunec", (0, ang, 0))
    for s, n in ((1, "aileG"), (-1, "aileD")):
        w = a.partie(n, (s * 1.05, 0.1, 1.75))
        w.boite((s * 1.2, 0.2, 1.4), (0.36, 1.2, 0.85), "jaunec", (0, -s * 12, 0))
        w.boite((s * 1.32, 0.45, 1.1), (0.3, 0.8, 0.4), "jaune", (0, -s * 18, 0))
    q = a.partie("queue", (0, 1.1, 1.6))
    q.boite((0, 1.25, 1.75), (0.8, 0.45, 0.55), "jaunec", (25, 0, 0))
    a.pattes(0.6, -0.45, 0.6, (0.4, 0.4, 0.65), "orange", "orange")
    return a

def grenouille():
    a = Animal("grenouille", 1.15)
    c = a.partie("corps", (0, 0.2, 1.1))
    c.rond((0, 0.3, 1.15), (2.3, 2.1, 1.35), "vert")
    c.boite((0, -0.73, 0.9), (1.5, 0.14, 0.75), "vertc")
    for x in (-0.55, 0.55):  # les « picots » de brique
        for y in (0.25, 0.95):
            c.boite((x, y, 1.9), (0.55, 0.5, 0.24), "vertf")
    t = a.partie("tete", (0, -0.2, 1.7))
    t.rond((0, -0.55, 2.3), (2.7, 1.8, 1.3), "vert")
    t.boite((0, -1.43, 1.95), (1.9, 0.12, 0.14), "noir", b=0)
    t.boite((0, -1.42, 1.78), (1.7, 0.1, 0.2), "vertc", b=0.03)
    for s in (-1, 1):
        t.rond((s * 0.78, -0.75, 3.1), (1.05, 0.95, 1.0), "vert")
        t.boite((s * 0.78, -1.22, 3.12), (0.82, 0.14, 0.78), "blanc")
        t.boite((s * 0.74, -1.3, 3.08), (0.44, 0.12, 0.52), "noir", b=0.05)
        t.boite((s * 0.74 + 0.09, -1.37, 3.2), (0.17, 0.06, 0.17), "blanc", b=0)
        t.boite((s * 1.05, -1.47, 2.2), (0.36, 0.1, 0.22), "joue", b=0.04)
    t.boite((0, -0.45, 3.0), (0.34, 0.5, 0.2), "vertf")
    a.pattes(0.95, -0.55, 0.75, (0.6, 0.65, 0.65), "vert", "vertc", tar=(0.8, 1.15, 0.85))
    return a

def renard():
    a = Animal("renard", 1.3)
    c = a.partie("corps", (0, 0.2, 1.35))
    c.rond((0, 0.35, 1.35), (1.8, 2.3, 1.4), "roux")
    c.boite((0, -0.76, 1.25), (1.2, 0.28, 1.0), "creme")
    c.boite((0, -0.86, 0.85), (0.65, 0.22, 0.4), "creme", (0, 45, 0))
    t = a.partie("tete", (0, -0.5, 1.95))
    t.rond((0, -0.8, 2.7), (2.2, 1.7, 1.6), "roux")
    for s in (-1, 1):
        t.boite((s * 0.82, -1.38, 2.3), (0.65, 0.7, 0.55), "creme")
        t.boite((s * 0.72, -0.7, 3.62), (0.9, 0.5, 0.6), "roux", (0, s * 8, 0))
        t.boite((s * 0.78, -0.7, 4.08), (0.66, 0.45, 0.5), "roux", (0, s * 10, 0))
        t.boite((s * 0.84, -0.7, 4.42), (0.38, 0.38, 0.32), "brun", (0, s * 12, 0))
        t.boite((s * 0.75, -0.97, 3.82), (0.4, 0.1, 0.6), "creme", (0, s * 9, 0))
    t.boite((0, -1.75, 2.38), (0.85, 0.55, 0.52), "creme")
    t.boite((0, -2.04, 2.56), (0.36, 0.2, 0.24), "noir")
    t.boite((0, -1.66, 3.2), (0.34, 0.1, 0.55), "creme", b=0.04)
    yeux(t, -1.65, 2.85, 0.55, 0.4, 0.5)
    q = a.partie("queue", (0, 1.45, 1.5))
    q.rond((0, 1.95, 1.75), (1.05, 1.2, 0.95), "roux", (30, 0, 0))
    q.rond((0, 2.55, 2.4), (1.3, 1.2, 1.25), "roux", (45, 0, 0))
    q.rond((0, 2.8, 3.15), (1.05, 0.95, 0.95), "creme", (60, 0, 0))
    q.boite((0, 2.82, 3.7), (0.5, 0.5, 0.45), "creme", (60, 0, 0))
    a.pattes(0.6, -0.45, 1.1, (0.55, 0.6, 0.85), "rouxf", "brun")
    return a

def panda():
    a = Animal("panda", 1.5)
    c = a.partie("corps", (0, 0.2, 1.4))
    c.rond((0, 0.3, 1.4), (2.3, 2.2, 1.7), "neige")
    c.boite((0, -0.35, 1.55), (2.45, 0.85, 1.6), "encre")
    c.boite((0, -0.72, 2.0), (2.5, 0.5, 0.42), "violet")          # écharpe de la rareté Épique
    c.boite((0.55, -1.05, 1.55), (0.45, 0.2, 0.75), "violet", (0, -8, 0))
    c.boite((0.62, -1.08, 1.1), (0.45, 0.18, 0.22), "violetf", (0, -8, 0))
    t = a.partie("tete", (0, -0.4, 2.2))
    t.rond((0, -0.6, 3.15), (2.6, 2.0, 1.95), "neige")
    for s in (-1, 1):
        t.rond((s * 1.1, -0.5, 4.2), (0.85, 0.6, 0.8), "encre")
        t.boite((s * 1.1, -0.82, 4.2), (0.4, 0.1, 0.36), "violetf")
        t.boite((s * 0.66, -1.62, 3.2), (0.82, 0.14, 0.95), "encre", (0, -s * 24, 0))
        t.boite((s * 0.6, -1.7, 3.24), (0.46, 0.1, 0.54), "blanc", b=0.05)
        t.boite((s * 0.57, -1.77, 3.21), (0.34, 0.1, 0.42), "noir", b=0.05)
        t.boite((s * 0.57 + 0.07, -1.83, 3.31), (0.14, 0.05, 0.14), "blanc", b=0)
        t.boite((s * 1.05, -1.62, 2.62), (0.36, 0.1, 0.22), "joue", b=0.04)
    t.boite((0, -1.68, 2.58), (0.95, 0.3, 0.6), "gris")
    t.boite((0, -1.86, 2.74), (0.38, 0.14, 0.24), "noir")
    t.boite((0, -1.84, 2.43), (0.3, 0.08, 0.09), "noir", b=0)
    t.boite((0.35, -0.9, 4.2), (0.3, 0.3, 0.3), "vertf")
    t.boite((0.75, -0.95, 4.35), (0.75, 0.45, 0.16), "vert", (0, -20, 15))
    t.boite((0.05, -1.0, 4.4), (0.6, 0.4, 0.16), "vert", (0, 30, -20))
    q = a.partie("queue", (0, 1.4, 1.5))
    q.rond((0, 1.55, 1.6), (0.75, 0.55, 0.65), "encre")
    a.pattes(0.82, -0.55, 0.95, (0.85, 0.9, 0.85), "encre", "encre")
    for n in (1, 2):
        s = 1 if n == 1 else -1
        for dx in (-0.22, 0.22):
            a.partie(f"patte{n}").boite((s * 0.82 + dx, -1.25, 0.14), (0.2, 0.1, 0.16), "violet", b=0.03)
    return a

def dragon():
    a = Animal("dragon", 1.8)
    c = a.partie("corps", (0, 0.2, 1.5))
    c.rond((0, 0.25, 1.5), (2.2, 2.3, 1.8), "or")
    for i, z in enumerate((1.95, 1.48, 1.02)):
        c.boite((0, -0.95, z), (1.35 - i * 0.12, 0.2, 0.4), "creme")
    for y, h in ((0.15, 0.75), (0.75, 0.6), (1.2, 0.42)):
        c.boite((0, y, 2.4 + h / 4), (0.34, 0.45, h), "rouge", (-20, 0, 0))
    c.boite((0, -0.6, 2.35), (2.0, 1.0, 0.3), "rouge")             # collier
    c.boite((0, -1.15, 2.32), (0.45, 0.2, 0.45), "cyan", (0, 45, 0))
    t = a.partie("tete", (0, -0.55, 2.4))
    t.rond((0, -0.75, 3.35), (2.35, 1.85, 1.75), "or")
    t.rond((0, -1.8, 2.95), (1.45, 0.75, 0.8), "or")
    t.boite((0, -2.0, 2.55), (1.15, 0.5, 0.22), "creme")
    for s in (-1, 1):
        t.boite((s * 0.34, -2.2, 3.2), (0.2, 0.1, 0.16), "brun", b=0.03)
        t.boite((s * 0.42, -2.19, 2.54), (0.16, 0.14, 0.26), "blanc", b=0.03)
        t.boite((s * 0.62, -1.62, 4.05), (0.82, 0.18, 0.2), "orf", (0, -s * 12, 0))
        t.boite((s * 0.85, -0.45, 4.45), (0.5, 0.55, 0.65), "creme", (-15, s * 18, 0))
        t.boite((s * 1.02, -0.25, 4.95), (0.36, 0.4, 0.55), "creme", (-30, s * 24, 0))
        t.boite((s * 1.16, 0.02, 5.32), (0.22, 0.26, 0.42), "rouge", (-42, s * 26, 0))
        t.boite((s * 1.32, -0.55, 3.25), (0.4, 0.7, 0.35), "rouge", (0, -s * 30, 0))
        t.boite((s * 1.35, -0.45, 2.85), (0.34, 0.55, 0.3), "rouge", (0, -s * 40, 0))
    yeux(t, -1.68, 3.55, 0.64, 0.42, 0.54, joue=False)
    for s in (-1, 1):
        t.boite((s * 1.0, -1.7, 3.0), (0.3, 0.1, 0.2), "joue", b=0.04)
    for x, h in ((0, 0.55), (0.34, 0.4), (-0.34, 0.4)):            # petite couronne
        t.boite((x, -1.05, 4.25 + h / 2), (0.24, 0.24, h), "jaunec")
    t.boite((0, -1.05, 4.25), (1.0, 0.35, 0.22), "orf")
    for s, n in ((1, "aileG"), (-1, "aileD")):
        w = a.partie(n, (s * 1.0, 0.35, 2.2))
        w.boite((s * 1.55, 0.45, 2.65), (1.3, 0.34, 0.34), "orf", (0, -s * 32, 0))
        w.boite((s * 2.55, 0.45, 3.2), (1.3, 0.3, 0.3), "orf", (0, -s * 20, 0))
        for x, z, lz in ((1.45, 2.1, 1.05), (2.1, 2.45, 1.35), (2.75, 2.75, 1.2), (3.3, 3.0, 0.85)):
            w.boite((s * x, 0.5, z), (0.68, 0.2, lz), "rouge")
            w.boite((s * x, 0.5, z - lz / 2 - 0.12), (0.34, 0.18, 0.28), "rougef")
        w.boite((s * 3.3, 0.45, 3.62), (0.24, 0.24, 0.45), "creme", (0, s * 25, 0))
    q = a.partie("queue", (0, 1.3, 1.3))
    q.boite((0, 1.7, 1.15), (0.95, 0.85, 0.8), "or")
    q.boite((0, 2.35, 1.1), (0.7, 0.75, 0.6), "or")
    q.boite((0, 2.9, 1.3), (0.52, 0.65, 0.48), "or", (30, 0, 0))
    q.boite((0, 3.3, 1.72), (0.42, 0.5, 0.5), "orf", (45, 0, 0))
    q.boite((0, 3.55, 2.1), (0.3, 0.75, 0.75), "rouge", (45, 0, 0))
    for y, z in ((1.7, 1.65), (2.35, 1.5)):
        q.boite((0, y, z), (0.26, 0.34, 0.36), "rouge", (-20, 0, 0))
    a.pattes(0.82, -0.55, 0.9, (0.75, 0.85, 0.9), "or", "orf")
    for n, (sx, y) in enumerate(((1, -0.55), (-1, -0.55), (1, 0.9), (-1, 0.9)), 1):
        for dx in (-0.26, 0, 0.26):
            a.partie(f"patte{n}").boite((sx * 0.82 + dx, y - 0.68, 0.1), (0.18, 0.22, 0.2), "creme", b=0.04)
    return a

# ==================== Monde 2 ====================
def gelee():
    a = Animal("gelee", 1.0)
    c = a.partie("corps", (0, 0, 0.9))
    c.rond((0, 0, 0.8), (2.8, 2.6, 1.15), "cielf")
    c.rond((0, 0, 1.45), (2.55, 2.35, 1.1), "ciel")
    for x, y in ((1.35, -0.9), (-1.4, 0.3), (0.6, 1.25)):
        c.boite((x, y, 0.42), (0.5, 0.5, 0.55), "cielf")
    t = a.partie("tete", (0, 0, 1.9))
    t.rond((0, -0.05, 2.35), (2.25, 2.1, 1.6), "ciel")
    yeux(t, -1.1, 2.3, 0.52, 0.46, 0.6)
    t.boite((0, -1.13, 1.82), (0.34, 0.1, 0.12), "noir", b=0)
    t.boite((0.6, -0.55, 3.14), (0.5, 0.6, 0.14), "cielc")
    t.boite((0.95, -0.2, 3.14), (0.22, 0.25, 0.12), "blanc")
    t.boite((0, 0.05, 3.4), (0.28, 0.28, 0.6), "cielc")
    t.boite((0, 0.05, 3.95), (0.62, 0.62, 0.62), "blanc", (0, 0, 0))
    t.boite((0, 0.05, 3.95), (0.82, 0.3, 0.3), "jaunec")
    t.boite((0, 0.05, 3.95), (0.3, 0.3, 0.82), "jaunec")
    a.pattes(0.8, -0.85, 0.85, (0.65, 0.7, 0.4), "cielc")
    return a

def crabe():
    a = Animal("crabe", 1.15)
    c = a.partie("corps", (0, 0.2, 1.15))
    c.rond((0, 0.25, 1.15), (2.8, 1.9, 1.15), "turq")
    c.boite((0, 0.25, 0.65), (2.4, 1.6, 0.35), "turqf")
    for x, y, h, ry, coul in ((0, 0.5, 1.25, 0, "cristal"), (0.65, 0.35, 0.85, 28, "cyan"), (-0.65, 0.35, 0.85, -28, "cyan"),
                              (0.3, 0.95, 0.6, 15, "cyan"), (-0.35, 0.9, 0.7, -12, "cristal")):
        c.boite((x, y, 1.6 + h / 2), (0.42, 0.42, h), coul, (0, ry, 45))
    t = a.partie("tete", (0, -0.5, 1.4))
    t.rond((0, -0.75, 1.5), (2.0, 0.8, 1.1), "turq")
    for s in (-1, 1):
        t.boite((s * 0.55, -0.85, 2.2), (0.3, 0.3, 0.55), "turqf")
        t.rond((s * 0.55, -0.9, 2.75), (0.85, 0.7, 0.85), "blanc")
        t.boite((s * 0.52, -1.28, 2.73), (0.46, 0.12, 0.54), "noir", b=0.05)
        t.boite((s * 0.52 + 0.1, -1.35, 2.86), (0.18, 0.06, 0.18), "blanc", b=0)
        t.boite((s * 0.72, -1.18, 1.38), (0.34, 0.1, 0.2), "joue", b=0.04)
    t.boite((0, -1.18, 1.42), (0.5, 0.08, 0.12), "noir", b=0)
    for s, n in ((1, "pinceG"), (-1, "pinceD")):
        p = a.partie(n, (s * 1.35, -0.45, 1.2))
        p.boite((s * 1.55, -0.65, 1.2), (0.6, 0.55, 0.45), "turqf", (0, 0, s * -30))
        p.rond((s * 2.0, -1.0, 1.45), (1.1, 0.9, 0.85), "turq")
        p.boite((s * 2.3, -1.15, 2.12), (0.45, 0.65, 0.65), "turq", (0, s * 20, 0))
        p.boite((s * 1.68, -1.15, 2.05), (0.34, 0.55, 0.5), "cristal", (0, s * -15, 0))
        p.boite((s * 2.42, -1.15, 2.55), (0.24, 0.45, 0.35), "cristal", (0, s * 30, 0))
    for n, (sx, y) in enumerate(((1, -0.1), (-1, -0.1), (1, 0.85), (-1, 0.85)), 1):
        p = a.partie(f"patte{n}", (sx * 1.3, y, 0.9))
        p.boite((sx * 1.55, y, 0.9), (0.75, 0.42, 0.36), "turq", (0, sx * 22, 0))
        p.boite((sx * 1.92, y, 0.42), (0.38, 0.42, 0.84), "turqf")
    return a

def chouette():
    a = Animal("chouette", 1.3)
    c = a.partie("corps", (0, 0.1, 1.35))
    c.rond((0, 0.15, 1.4), (2.1, 1.8, 1.85), "bleu")
    c.boite((0, -0.75, 1.25), (1.45, 0.14, 1.35), "bleuc")
    for x, z in ((-0.4, 1.6), (0.35, 1.35), (-0.15, 0.9)):
        c.boite((x, -0.85, z), (0.24, 0.08, 0.24), "jaunec", (0, 45, 0), b=0)
    t = a.partie("tete", (0, -0.05, 2.3))
    t.rond((0, -0.15, 3.15), (2.6, 1.9, 1.8), "bleu")
    for s in (-1, 1):
        t.rond((s * 0.63, -1.08, 3.15), (1.2, 0.24, 1.3), "jaunec")
        t.boite((s * 0.95, -0.3, 4.15), (0.55, 0.6, 0.5), "bleuf", (0, s * 25, 0))
        t.boite((s * 1.22, -0.3, 4.5), (0.32, 0.42, 0.45), "bleuf", (0, s * 35, 0))
        t.boite((s * 1.38, -0.3, 4.82), (0.2, 0.28, 0.28), "jaune", (0, s * 40, 0))
    yeux(t, -1.18, 3.18, 0.6, 0.62, 0.72, joue=False)
    t.boite((0, -1.3, 2.68), (0.34, 0.3, 0.42), "orange", (0, 45, 0))
    for s in (-1, 1):
        t.boite((s * 1.05, -1.16, 2.58), (0.32, 0.12, 0.18), "joue", b=0.03)
    t.boite((0, -1.12, 3.85), (0.34, 0.1, 0.34), "jaune", (0, 45, 0), b=0)   # étoile au front
    t.boite((0, -1.13, 3.85), (0.16, 0.1, 0.6), "jaune", b=0)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        w = a.partie(n, (s * 1.05, 0.15, 2.05))
        w.boite((s * 1.18, 0.15, 1.6), (0.45, 1.35, 1.25), "bleuf", (0, -s * 14, 0))
        w.boite((s * 1.42, 0.35, 1.12), (0.38, 1.1, 0.7), "bleuc", (0, -s * 24, 0))
        w.boite((s * 1.55, 0.6, 0.8), (0.3, 0.75, 0.4), "jaunec", (0, -s * 30, 0))
        w.boite((s * 1.45, -0.15, 1.85), (0.1, 0.32, 0.32), "jaune", (45, -s * 14, 0), b=0)
    q = a.partie("queue", (0, 1.0, 1.1))    # queue de comète
    q.boite((0, 1.3, 1.15), (1.1, 0.7, 0.55), "bleuf", (15, 0, 0))
    q.boite((0, 1.85, 1.35), (0.8, 0.65, 0.45), "bleuc", (30, 0, 0))
    q.boite((0, 2.3, 1.7), (0.55, 0.55, 0.4), "jaunec", (42, 0, 0))
    q.boite((0, 2.7, 2.15), (0.42, 0.42, 0.42), "jaune", (45, 45, 0))
    a.pattes(0.55, -0.55, 0.55, (0.5, 0.55, 0.6), "orange", "orange")
    return a

def licorne():
    a = Animal("licorne", 1.5)
    c = a.partie("corps", (0, 0.35, 1.7))
    c.rond((0, 0.45, 1.75), (1.9, 2.4, 1.5), "lilas")
    c.boite((0, 0.45, 2.52), (1.2, 1.1, 0.25), "prisme")           # tapis de selle
    c.boite((0, 0.45, 2.66), (0.8, 0.75, 0.16), "cyan")
    for s in (-1, 1):
        c.boite((s * 0.96, 0.9, 1.9), (0.1, 0.42, 0.42), "rose", (45, 0, 0), b=0)
    t = a.partie("tete", (0, -0.45, 2.3))
    t.boite((0, -0.6, 2.45), (1.15, 0.9, 1.1), "lilas", (25, 0, 0))
    t.rond((0, -0.85, 3.3), (2.05, 1.65, 1.6), "lilas")
    t.rond((0, -1.8, 2.93), (1.3, 0.65, 0.75), "creme")
    for s in (-1, 1):
        t.boite((s * 0.3, -2.14, 3.02), (0.16, 0.08, 0.14), "violetf", b=0.02)
        t.boite((s * 0.82, -0.55, 4.25), (0.45, 0.35, 0.65), "lilas", (0, s * 20, 0))
        t.boite((s * 0.84, -0.76, 4.25), (0.22, 0.1, 0.4), "rose", (0, s * 20, 0))
    yeux(t, -1.68, 3.45, 0.56, 0.42, 0.56)
    for i, (w, coul) in enumerate(((0.52, "jaunec"), (0.42, "cyan"), (0.32, "rose"), (0.2, "blanc"))):
        t.boite((0, -1.32 - i * 0.12, 4.22 + i * 0.36), (w, w, 0.42), coul, (18, 0, i * 30))
    for x, y, z, tx, coul in ((0.3, -1.25, 4.12, 0.7, "rose"), (-0.35, -0.7, 4.22, 0.8, "prisme"), (0.2, -0.15, 4.0, 0.9, "cyan"),
                              (-0.1, 0.15, 3.45, 0.85, "rose"), (0.15, 0.2, 2.85, 0.75, "prisme"), (-1.0, -0.4, 3.75, 0.45, "cyan")):
        t.boite((x, y, z), (tx, 0.65, 0.6), coul, (15, 0, 0))
    q = a.partie("queue", (0, 1.6, 2.0))
    for y, z, w, coul in ((1.9, 2.15, 0.65, "prisme"), (2.3, 2.0, 0.8, "rose"), (2.55, 1.5, 0.75, "cyan"), (2.6, 0.98, 0.55, "jaunec")):
        q.boite((0, y, z), (w, w * 0.85, w), coul, (25, 0, 0))
    a.pattes(0.6, -0.45, 1.3, (0.6, 0.65, 1.15), "lilas", "prisme")
    for n, (sx, y) in enumerate(((1, -0.45), (-1, -0.45), (1, 1.3), (-1, 1.3)), 1):
        a.partie(f"patte{n}").boite((sx * 0.6, y, 0.42), (0.68, 0.73, 0.16), "cyan", b=0.04)
    return a

def leviathan():
    a = Animal("leviathan", 1.8)
    c = a.partie("corps", (0, 0.5, 1.7))
    c.rond((0, 0.55, 1.75), (2.8, 2.9, 2.1), "nuit")
    for i, y in enumerate((-0.35, 0.35, 1.05, 1.65)):
        c.boite((0, y, 0.7), (1.9 - i * 0.15, 0.55, 0.3), "nuitc")
    for y, h in ((0.1, 1.05), (0.75, 0.9), (1.4, 0.7)):
        c.boite((0, y, 2.75 + h / 2), (0.34, 0.5, h), "magenta", (-22, 0, 0))
        c.boite((0, y + 0.25, 2.8 + h), (0.24, 0.3, 0.3), "rose", (-22, 0, 0))
    for s in (-1, 1):
        for y, z, d, coul in ((0.0, 2.1, 0.28, "cyan"), (0.75, 1.55, 0.2, "blanc"), (1.45, 2.2, 0.24, "magenta"), (0.45, 2.55, 0.16, "jaunec")):
            c.boite((s * 1.42, y, z), (0.08, d, d), coul, (45, 0, 0), b=0)
    t = a.partie("tete", (0, -0.6, 2.3))
    t.rond((0, -1.45, 2.95), (3.0, 2.1, 1.9), "nuit")
    t.rond((0, -1.7, 1.72), (2.5, 1.8, 0.6), "nuitc")          # mâchoire
    t.boite((0, -2.5, 2.03), (2.2, 0.16, 0.14), "noir", b=0)
    for s in (-1, 1):
        t.boite((s * 0.8, -2.55, 1.9), (0.22, 0.16, 0.34), "blanc", b=0.04)
        t.boite((s * 0.35, -2.55, 1.96), (0.18, 0.14, 0.22), "blanc", b=0.03)
        t.boite((s * 0.82, -2.52, 3.88), (1.05, 0.2, 0.24), "nuitf", (0, -s * 14, 0))
        t.boite((s * 1.05, -1.15, 4.0), (0.8, 0.8, 0.7), "nuitc", (0, s * 20, 0))
        t.boite((s * 1.32, -1.15, 4.5), (0.6, 0.6, 0.65), "violet", (0, s * 30, 0))
        t.boite((s * 1.55, -1.15, 4.92), (0.38, 0.4, 0.5), "magenta", (0, s * 36, 0))
        t.boite((s * 1.58, -1.25, 3.0), (0.3, 0.8, 0.9), "violet", (0, -s * 12, 0))      # nageoire de joue
        t.boite((s * 1.76, -1.15, 2.95), (0.24, 0.55, 0.6), "magenta", (0, -s * 18, 0))
        t.boite((s * 1.18, -2.3, 2.0), (0.32, 0.32, 0.6), "violet", (0, -s * 14, 0))     # barbillon
        t.boite((s * 1.28, -2.3, 1.6), (0.24, 0.24, 0.32), "cyan", (0, -s * 14, 0))
    yeux(t, -2.5, 3.2, 0.72, 0.62, 0.7, joue=False, fond="cyan")
    for s in (-1, 1):
        t.boite((s * 1.2, -2.52, 2.55), (0.32, 0.1, 0.2), "magenta", b=0.04)
    t.boite((0, -2.52, 3.72), (0.34, 0.14, 0.34), "cyan", (0, 45, 0))      # gemme frontale
    for x, h in ((0, 0.85), (0.45, 0.55), (-0.45, 0.55)):                  # couronne d'étoiles
        t.boite((x, -1.55, 3.85 + h / 2), (0.28, 0.34, h), "jaune")
        t.boite((x, -1.55, 4.0 + h), (0.2, 0.2, 0.2), "jaunec", (0, 45, 0))
    q = a.partie("queue", (0, 1.9, 1.7))
    q.rond((0, 2.3, 1.65), (1.9, 1.2, 1.5), "nuit")
    q.rond((0, 3.1, 1.85), (1.3, 1.1, 1.05), "nuit", (20, 0, 0))
    q.boite((0, 3.75, 1.95), (0.85, 0.9, 0.7), "nuitc", (40, 0, 0))
    q.boite((0, 4.15, 2.2), (0.55, 0.65, 0.65), "nuitc", (55, 0, 0))
    for s in (-1, 1):
        q.boite((s * 0.5, 4.4, 2.4), (0.95, 0.42, 0.75), "violet", (0, -s * 30, 0))
        q.boite((s * 1.0, 4.45, 2.8), (0.65, 0.36, 0.55), "magenta", (0, -s * 40, 0))
    for y, z, h in ((2.25, 2.55, 0.6), (3.05, 2.55, 0.5)):
        q.boite((0, y, z), (0.28, 0.4, h), "magenta", (-15, 0, 0))
    for n, (sx, y) in enumerate(((1, -0.35), (-1, -0.35), (1, 1.45), (-1, 1.45)), 1):
        k = 1.0 if n < 3 else 0.75
        p = a.partie(f"patte{n}", (sx * 1.3, y, 1.3))
        p.boite((sx * 1.55, y, 0.85), (0.9 * k, 1.0 * k, 0.9), "nuitc", (0, sx * 30, 0))
        p.boite((sx * 1.95, y, 0.25), (1.15 * k, 1.25 * k, 0.5), "violet")
        p.boite((sx * (1.95 + 0.6 * k), y, 0.18), (0.3, 1.0 * k, 0.36), "magenta")
    return a


FABRIQUES = [poussin, grenouille, renard, panda, dragon, gelee, crabe, chouette, licorne, leviathan]


def materiau():
    img = bpy.data.images.get("ZooPalette") or bpy.data.images.new("ZooPalette", 128, 128, alpha=False)
    px = [0.0, 0.0, 0.0, 1.0] * (128 * 128)
    for i, rgb in enumerate(COULEURS.values()):
        for y in range(16):
            for x in range(16):
                k = ((127 - (i // 8 * 16 + y)) * 128 + i % 8 * 16 + x) * 4
                px[k:k + 3] = [v / 255 for v in rgb]
    img.pixels = px
    img.pack()
    m = bpy.data.materials.get("ZooPalette") or bpy.data.materials.new("ZooPalette")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.get("Palette") or nt.nodes.new("ShaderNodeTexImage")
    tex.name, tex.image, tex.interpolation = "Palette", img, "Closest"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.75
    return m


def poser(sc, nom, data, parent=None, loc=(0, 0, 0)):
    """Crée un objet dans la scène Zoo ; refuse de prendre le nom d'un objet qui n'est pas à nous."""
    if nom in bpy.data.objects:
        raise RuntimeError(f"Un objet « {nom} » existe déjà hors de la scène Zoo, rien n'est écrasé")
    ob = bpy.data.objects.new(nom, data)
    ob["zoo"] = True
    sc.collection.objects.link(ob)
    ob.parent, ob.location = parent, loc
    return ob


def construire(sc):
    for ob in [o for o in sc.collection.objects if o.get("zoo")]:  # seulement ce que ce script a posé
        data = ob.data
        bpy.data.objects.remove(ob)
        if data and data.users == 0:
            {bpy.types.Mesh: bpy.data.meshes, bpy.types.Camera: bpy.data.cameras}.get(type(data), bpy.data.lights).remove(data)
    mat = materiau()
    animaux = []
    for fab in FABRIQUES:
        a = fab()
        s = a.taille
        ys = [v.co.y for p in a.parties.values() for v in p.bm.verts]
        zmin = min(v.co.z for p in a.parties.values() for v in p.bm.verts)
        centre = Vector((0, (min(ys) + max(ys)) / 2, zmin))
        racine = poser(sc, a.nom, None)
        objets, pivots, tris, coins = [], {}, {}, []
        for p in a.parties.values():
            pivot = (p.pivot - centre) * s
            for v in p.bm.verts:
                v.co = (v.co - p.pivot) * s
                coins.append(v.co + pivot)
            bmesh.ops.recalc_face_normals(p.bm, faces=p.bm.faces[:])
            bmesh.ops.triangulate(p.bm, faces=p.bm.faces[:])
            me = bpy.data.meshes.new(p.nom)
            tris[p.nom] = len(p.bm.faces)
            p.bm.to_mesh(me)
            p.bm.free()
            me.materials.append(mat)
            objets.append(poser(sc, p.nom, me, racine, pivot))
            pivots[p.nom] = [round(x, 3) for x in pivot]
        dim = [round(max(v[i] for v in coins) - min(v[i] for v in coins), 2) for i in range(3)]
        total = sum(tris.values())
        assert total < 2500, (a.nom, total)
        assert {f"{a.nom}_{n}" for n in ("corps", "tete", "patte1", "patte2", "patte3", "patte4")} <= set(tris), a.nom
        animaux.append(dict(nom=a.nom, racine=racine, objets=objets, pivots=pivots, triangles=total, dim=dim))
    return animaux


def rendre(sc, animaux):
    """Planche 5 x 2, les animaux empilés en hauteur et vus de trois quarts, pour le rendu seulement."""
    dx, dz = 11.0, 10.0
    for i, a in enumerate(animaux):
        a["racine"].location = ((i % 5 - 2) * dx, 0, (1 - i // 5) * dz)
        a["racine"].rotation_euler.z = math.radians(32)
    cible, direction = Vector((0, 0, dz / 2 + 3.4)), Vector((0, -1, 0.32)).normalized()
    cam = bpy.data.cameras.new("ZooCam")
    cam.type, cam.ortho_scale = "ORTHO", 5 * dx + 5
    co = poser(sc, "ZooCam", cam, loc=cible + direction * 100)
    co.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    sc.camera = co
    for nom, energie, rot in (("ZooSoleil", 2.6, (48, 0, -32)), ("ZooDebouche", 0.8, (65, 0, 55))):
        l = bpy.data.lights.new(nom, "SUN")
        l.energy, l.angle = energie, math.radians(20)
        poser(sc, nom, l).rotation_euler = [math.radians(v) for v in rot]
    w = bpy.data.worlds.get("ZooMonde") or bpy.data.worlds.new("ZooMonde")
    w.use_nodes = True
    nt = w.node_tree
    fond = next(n for n in nt.nodes if n.type == "BACKGROUND")
    # fond gris-bleu à la caméra, lumière ambiante blanche sur les objets
    chemin = nt.nodes.get("Chemin") or nt.nodes.new("ShaderNodeLightPath")
    chemin.name = "Chemin"
    mix = nt.nodes.get("Mix") or nt.nodes.new("ShaderNodeMix")
    mix.name, mix.data_type = "Mix", "RGBA"
    nt.links.new(chemin.outputs["Is Camera Ray"], mix.inputs["Factor"])
    mix.inputs[6].default_value = (0.62, 0.66, 0.75, 1)
    mix.inputs[7].default_value = (0.19, 0.24, 0.36, 1)
    nt.links.new(mix.outputs[2], fond.inputs["Color"])
    fond.inputs["Strength"].default_value = 1.0
    sc.world = w
    r = sc.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = 2400, 1000, 100
    r.image_settings.file_format = "PNG"
    r.filepath = str(ASSETS / "apercu_animaux.png")
    sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True, scene=sc.name)


def exporter(sc, animaux):
    """Grille au sol (12 studs d'écart) pour que les modèles ne se chevauchent pas à l'import."""
    for i, a in enumerate(animaux):
        a["racine"].location = ((i % 5 - 2) * 12, (i // 5) * 14, 0)
        a["racine"].rotation_euler.z = 0
    bpy.context.window.scene = sc
    obs = {o for a in animaux for o in [a["racine"], *a["objets"]]}
    for o in sc.collection.objects:
        o.select_set(o in obs)
    bpy.ops.export_scene.gltf(filepath=str(ASSETS / "animaux.glb"), export_format="GLB", use_selection=True,
                              use_active_scene=True, export_yup=True, export_animations=False)


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    origine = bpy.context.window.scene
    sc = bpy.data.scenes.get("Zoo") or bpy.data.scenes.new("Zoo")
    try:
        animaux = construire(sc)
        rendre(sc, animaux)
        exporter(sc, animaux)
    finally:
        bpy.context.window.scene = origine
    infos = {a["nom"]: dict(triangles=a["triangles"], taille_xyz=a["dim"], pivots=a["pivots"]) for a in animaux}
    (ASSETS / "animaux_pivots.json").write_text(json.dumps(infos, indent=1), encoding="utf-8")
    return {n: (i["triangles"], i["taille_xyz"], [p.split("_", 1)[1] for p in i["pivots"]]) for n, i in infos.items()}


bilan = main()
