"""
Rôle    : les icônes d'interface (assets/icones/<nom>.png, 512×512, fond transparent) : formes low-poly
          en ombrage « dessin animé », rendues couche par couche, puis cernées d'un gros contour noir.
          Usage (Blender) : g = {"__file__": p}; exec(open(p, encoding="utf-8").read(), g); g["icones"](dossier_temp)
          Travaille dans la scène « Zoo » seulement.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector, Euler

V = {"__file__": str(pathlib.Path(__file__).resolve().parent / "voxel.py")}
exec(compile(pathlib.Path(V["__file__"]).read_text(encoding="utf-8"), V["__file__"], "exec"), V)
SORTIE = V["ASSETS"] / "icones"
COTE = 1024  # rendu double taille puis réduit : contours lisses


def lineaire(c):
    return tuple(((v / 255 + 0.055) / 1.055) ** 2.4 if v > 10 else v / 3294.6 for v in c)


def mat(rgb):
    """Trois aplats : clair, moyen, ombre."""
    nom = "Ico%02x%02x%02x" % rgb
    m = bpy.data.materials.get(nom) or bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    geo, dot = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = Vector((-0.45, -0.6, 0.66)).normalized()
    rampe = nt.nodes.new("ShaderNodeValToRGB")
    cr = rampe.color_ramp
    cr.interpolation = "CONSTANT"
    ombre = tuple(int(v * f) for v, f in zip(rgb, (0.68, 0.6, 0.72)))
    moyen = tuple(int(v * 0.9) for v in rgb)
    clair = tuple(int(v + (255 - v) * 0.16) for v in rgb)
    cr.elements[0].position, cr.elements[0].color = 0, (*lineaire(ombre), 1)
    cr.elements[1].position, cr.elements[1].color = 0.22, (*lineaire(moyen), 1)
    e = cr.elements.new(0.55)
    e.color = (*lineaire(rgb), 1)
    e = cr.elements.new(0.9)
    e.color = (*lineaire(clair), 1)
    em, out = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(geo.outputs["Normal"], dot.inputs[0])
    nt.links.new(dot.outputs["Value"], rampe.inputs[0])
    nt.links.new(rampe.outputs[0], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


class Icone:
    """couches[i] = objets rendus ensemble ; chaque couche reçoit son contour et recouvre les précédentes."""

    def __init__(self, sc, rot=(0, 0, 0)):
        self.sc, self.couches, self.n = sc, [[]], 0
        self.R = Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()

    def couche(self):
        self.couches.append([])

    def _poser(self, bm, rgb, M, lisse=False):
        self.n += 1
        me = bpy.data.meshes.new(f"ico{self.n}")
        bm.transform(self.R @ M)
        bm.normal_update()
        for f in bm.faces:
            f.smooth = lisse
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat(rgb))
        self.couches[-1].append(V["poser"](self.sc, f"ico{self.n}", me))

    @staticmethod
    def M(c, r=(0, 0, 0)):
        return Matrix.Translation(c) @ Euler([math.radians(a) for a in r]).to_matrix().to_4x4()

    def boite(self, c, t, rgb, r=(0, 0, 0), b=0.18, haut=1.0):
        """haut : largeur du dessus par rapport au dessous (sac, panier)."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = haut if v.co.z > 0 else 1
            v.co = Vector((v.co.x * t[0] * k, v.co.y * t[1], v.co.z * t[2]))
        if b:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(b, min(t) * 0.35), segments=3, affect="EDGES", profile=0.5)
        self._poser(bm, rgb, self.M(c, r))

    def boule(self, c, t, rgb, r=(0, 0, 0), oeuf=0.0):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1)
        for v in bm.verts:
            k = 1 - oeuf * v.co.z
            v.co = Vector((v.co.x * t[0] / 2 * k, v.co.y * t[1] / 2 * k, v.co.z * t[2] / 2))
        self._poser(bm, rgb, self.M(c, r), lisse=True)

    def cylindre(self, c, rayon, long, rgb, r=(0, 0, 0), cotes=32, b=0.12):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=cotes, radius1=rayon, radius2=rayon, depth=long)
        if b:
            aretes = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle() > 0.8]
            bmesh.ops.bevel(bm, geom=aretes, offset=min(b, long * 0.3, rayon * 0.3), segments=3, affect="EDGES", profile=0.5)
        self._poser(bm, rgb, self.M(c, r))

    def tore(self, c, R, ep, rgb, r=(0, 0, 0), ecrase=1.0, arc=math.tau):
        bm = bmesh.new()
        n, m = 48, 12
        ferme = arc >= math.tau - 0.01
        anneaux = [[bm.verts.new(((R + ep * math.cos(b)) * math.cos(a), ep * math.sin(b), (R + ep * math.cos(b)) * math.sin(a) * ecrase))
                    for b in (math.tau * j / m for j in range(m))]
                   for a in (arc * i / (n if ferme else n - 1) for i in range(n))]
        for i in range(n if ferme else n - 1):
            for j in range(m):
                bm.faces.new((anneaux[i][j], anneaux[(i + 1) % n][j], anneaux[(i + 1) % n][(j + 1) % m], anneaux[i][(j + 1) % m]))
        if not ferme:
            bm.faces.new(anneaux[0])
            bm.faces.new(anneaux[-1][::-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        self._poser(bm, rgb, self.M(c, r), lisse=True)

    def patte(self, c, e, rgb):
        """Empreinte : un coussin et quatre doigts, à plat face à la caméra."""
        x, y, z = c
        self.boule((x, y, z - 0.45 * e), (1.7 * e, 0.6 * e, 1.35 * e), rgb)
        self.boule((x - 0.45 * e, y, z - 0.7 * e), (0.9 * e, 0.62 * e, 0.8 * e), rgb)
        self.boule((x + 0.45 * e, y, z - 0.7 * e), (0.9 * e, 0.62 * e, 0.8 * e), rgb)
        for dx, dz, a in ((-1.05, 0.3, 28), (-0.4, 0.88, 9), (0.4, 0.88, -9), (1.05, 0.3, -28)):
            self.boule((x + dx * e, y, z + dz * e), (0.58 * e, 0.55 * e, 0.8 * e), rgb, r=(0, -a, 0))

    def plaque(self, pts, ep, rgb, M, b=0.12):
        """Contour (x, z) face à la caméra, épaissi vers l'avant (-y), arête de devant arrondie."""
        bm = bmesh.new()
        fond = [bm.verts.new((x, 0, z)) for x, z in pts]
        devant = [bm.verts.new((x, -ep, z)) for x, z in pts]
        bm.faces.new(fond)
        face = bm.faces.new(devant[::-1])
        for k in range(len(pts)):
            bm.faces.new((fond[k], fond[k - 1], devant[k - 1], devant[k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bmesh.ops.bevel(bm, geom=face.edges[:], offset=b, segments=3, affect="EDGES", profile=0.5)
        self._poser(bm, rgb, M)

    def eclat(self, c, t, r=(0, -35, 0)):
        self.boule(c, (t[0], t[1], t[2]), (255, 255, 255), r=r)


# ------------------------------------------------------------------ les icônes
VERT, VERTC, OR, ORC = (58, 196, 76), (150, 232, 120), (255, 190, 28), (255, 224, 80)
ROUGE, ROUGEF, BLEU, BLANC = (232, 54, 56), (178, 34, 48), (48, 138, 240), (250, 250, 255)
BRUN, BRUNF, GRIS, ENCRE = (196, 124, 58), (132, 76, 38), (176, 188, 212), (62, 66, 86)


def argent(i):
    for n, (z, rz) in enumerate(((-0.85, 7), (0.0, -5), (0.85, 4))):
        if n:
            i.couche()
        i.boite((0, 0.2, z), (4.0, 2.2, 0.72), VERT, r=(0, 0, rz), b=0.14)
        i.boite((0, 0.2, z), (1.15, 2.3, 0.8), ORC, r=(0, 0, rz), b=0.1)
    i.boite((-1.35, 0.2, 1.24), (0.75, 1.3, 0.08), VERTC, r=(0, 0, 4), b=0.03)
    i.boite((1.35, 0.2, 1.24), (0.75, 1.3, 0.08), VERTC, r=(0, 0, 4), b=0.03)
    i.couche()
    i.cylindre((1.25, -1.6, -0.6), 1.2, 0.45, OR, r=(90, 0, 0))
    i.tore((1.25, -1.84, -0.6), 0.88, 0.1, ORC)
    i.boite((1.25, -1.88, -0.6), (0.24, 0.2, 1.15), ORC, b=0.06)
    i.tore((1.25, -1.88, -0.36), 0.26, 0.11, ORC, arc=math.pi * 1.5)
    i.tore((1.25, -1.88, -0.84), 0.26, 0.11, ORC, r=(0, 180, 0), arc=math.pi * 1.5)


def index(i):
    i.boite((0.14, 0.42, -0.1), (3.2, 0.3, 4.0), BLEU)          # dos de couverture
    i.boite((0.14, 0, -0.04), (3.0, 0.7, 3.8), BLANC, b=0.05)   # pages
    for z in (-1.2, -0.4, 0.4, 1.2):
        i.boite((1.66, 0, z), (0.06, 0.5, 0.07), GRIS, b=0)
    i.boite((0, -0.46, 0), (3.2, 0.34, 4.0), BLEU)
    i.boite((-1.55, -0.1, 0), (0.45, 1.25, 4.05), (32, 96, 200))
    i.couche()
    i.patte((0.2, -0.75, -0.05), 0.82, ORC)
    i.couche()
    i.boite((0.95, -0.2, -2.15), (0.5, 0.2, 1.0), ROUGE, b=0.05)


def reserve(i):
    i.boite((0, 0, 0), (3.0, 3.0, 3.0), BRUN, b=0.12)
    i.couche()
    for s in (-1, 1):
        i.boite((s * 1.36, -1.55, 0), (0.5, 0.28, 3.2), BRUNF, b=0.08)
        i.boite((0, -1.55, s * 1.36), (3.2, 0.3, 0.5), BRUNF, b=0.08)
        i.boite((1.55, s * 1.36, 0), (0.28, 0.5, 3.2), BRUNF, b=0.08)
        i.boite((1.55, 0, s * 1.36), (0.3, 3.2, 0.5), BRUNF, b=0.08)
        i.boite((s * 1.36, 0, 1.55), (0.5, 3.2, 0.28), BRUNF, b=0.08)
        i.boite((0, s * 1.36, 1.55), (3.2, 0.5, 0.3), BRUNF, b=0.08)
    i.boite((0, -1.52, 0), (0.5, 0.22, 3.0), (164, 100, 46), r=(0, 45, 0), b=0.06)
    i.couche()
    for x in (-1.36, 1.36):
        for z in (-1.36, 1.36):
            i.boule((x, -1.72, z), (0.24, 0.2, 0.24), GRIS)


def cadeau(i):
    i.boite((0, 0, -0.55), (3.0, 3.0, 2.3), ROUGE)
    i.boite((0, -1.52, -0.55), (0.65, 0.12, 2.32), ORC, b=0.03)
    i.boite((1.52, 0, -0.55), (0.12, 0.65, 2.32), ORC, b=0.03)
    i.couche()
    i.boite((0, 0, 0.9), (3.45, 3.45, 0.8), (246, 74, 74))
    i.boite((0, -1.75, 0.9), (0.68, 0.14, 0.84), ORC, b=0.03)
    i.boite((1.75, 0, 0.9), (0.14, 0.68, 0.84), ORC, b=0.03)
    i.boite((0, 0, 1.32), (0.68, 3.5, 0.1), ORC, b=0.03)
    i.boite((0, 0, 1.33), (3.5, 0.68, 0.1), ORC, b=0.03)
    i.couche()
    for s in (-1, 1):
        i.tore((s * 0.66, -0.2, 1.95), 0.6, 0.25, ORC, r=(0, -s * 28, 0), ecrase=0.72)
    i.boule((0, -0.3, 1.7), (0.8, 0.8, 0.75), OR)


def oeuf(i):
    i.boule((0, 0, 0), (3.3, 3.3, 4.2), (255, 232, 190), oeuf=0.14)

    def sur(az, z, t, rgb):
        a, w = math.radians(az), math.sqrt(1 - (z / 2.1) ** 2) * 1.65 * (1 - 0.14 * z / 2.1)
        i.boule((w * math.sin(a), -w * math.cos(a), z), (t, 0.36, t), rgb, r=(0, 0, az))
    for az, z, t, rgb in ((-18, -0.55, 1.25, (255, 132, 40)), (38, 0.75, 0.85, (64, 190, 255)), (-52, 0.85, 0.7, (170, 82, 250)),
                          (55, -0.9, 0.75, VERT), (10, 1.45, 0.45, (255, 112, 196))):
        sur(az, z, t, rgb)
    i.eclat((-0.75, -1.5, 0.5), (0.26, 0.2, 0.75), r=(0, 28, -22))


def patte(i):
    i.patte((0, 0, 0), 1.6, (255, 148, 44))
    i.couche()
    i.boule((0, -0.55, -0.85), (1.6, 0.3, 1.15), (255, 190, 100))
    for dx, dz in ((-1.05, 0.3), (-0.4, 0.88), (0.4, 0.88), (1.05, 0.3)):
        i.boule((dx * 1.6, -0.5, dz * 1.6), (0.5, 0.3, 0.68), (255, 190, 100), r=(0, -dx * 24, 0))


def force(i):
    def disque(x, rayon, ep, rgb):
        i.cylindre((x, 0, 0), rayon, ep, rgb, r=(0, 90, 0), b=0.2)
    disque(2.3, 0.5, 0.5, GRIS)
    i.cylindre((0, 0, 0), 0.34, 4.6, GRIS, r=(0, 90, 0), b=0.08)
    for s in (1, -1):
        for x, rayon, ep, rgb in ((1.35, 1.45, 0.62, ROUGE), (1.98, 1.05, 0.55, ENCRE)):
            i.couche()
            disque(s * x, rayon, ep, rgb)
    i.couche()
    disque(-2.38, 0.42, 0.3, GRIS)


def boutique(i):
    i.tore((0, 0.55, 0.9), 0.95, 0.19, ENCRE, ecrase=1.15, arc=math.pi)
    i.couche()
    i.boite((0, 0, -0.55), (3.5, 1.8, 3.0), ROUGE, b=0.14, haut=0.88)
    i.boite((0, 0, 0.86), (3.16, 1.9, 0.24), ROUGEF, b=0.07)
    i.couche()
    i.tore((0, -1.05, 0.9), 0.95, 0.2, ENCRE, ecrase=1.15, arc=math.pi)
    for x in (-0.95, 0.95):
        i.boule((x, -1.05, 0.88), (0.5, 0.36, 0.5), ORC)
    i.couche()
    i.cylindre((0, -1.02, -0.7), 0.95, 0.3, OR, r=(90, 0, 0))
    i.patte((0, -1.22, -0.68), 0.46, BLANC)


def gemme(i):  # boutique en Robux
    for k, (r0, r1, z0, z1, rgb) in enumerate(((0.15, 1.95, -2.0, 0.5, (190, 70, 250)), (1.95, 1.25, 0.5, 1.45, (222, 140, 255)))):
        if k:
            i.couche()
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=r0, radius2=r1, depth=z1 - z0)
        i._poser(bm, rgb, i.M((0, 0, (z0 + z1) / 2), (0, 0, 22.5)))
    i.eclat((-0.85, -1.75, -0.1), (0.24, 0.2, 0.8), r=(0, 24, 0))


def coeur(e):
    """Contour d'un cœur, pointe à l'origine, lobes vers +z, hauteur ≈ 2,2 × e."""
    n = 400
    pts = [Vector((e * 1.12 * math.sin(t) ** 3 * 16 / 13, e * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 17) / 13))
           for t in (math.tau * (k + 0.5) / n for k in range(n))]
    loin, garde = 0.0, []  # points à pas égal : sinon l'arrondi se froisse au creux et à la pointe
    for k, p in enumerate(pts):
        loin += (p - pts[k - 1]).length
        if loin >= 0.16 * e and 0.05 * n < k < 0.95 * n:
            garde.append((p.x, p.y))
            loin = 0.0
    return garde


def trefle(i, rgb, clair, fonce):
    """Quatre feuilles en cœur, épaisses, avec un cœur clair et des plots : le « Server Luck » de la veille."""
    i.tore((1.5, 0.2, -1.5), 1.5, 0.27, fonce, r=(0, 180, 0), arc=math.pi / 2)
    for k in range(4):
        i.couche()
        M = Matrix.Rotation(math.radians(45 + 90 * k), 4, "Y")
        i.plaque(coeur(1.0), 0.7, rgb, M @ Matrix.Translation((0, 0, 0.1)), b=0.13)
        i.plaque(coeur(0.66), 0.16, clair, M @ Matrix.Translation((0, -0.66, 0.46)), b=0.06)
        for x, z in ((-0.42, 1.42), (0.42, 1.42), (0, 0.98)):
            i.plaque([(x + a, z + b) for a, b in ((-0.17, -0.17), (0.17, -0.17), (0.17, 0.17), (-0.17, 0.17))], 0.14, rgb, M @ Matrix.Translation((0, -0.8, 0)), b=0.04)
    for x, z, r in ((-1.95, 1.05, 45), (0.72, 2.0, 62)):
        i.boule((x, -0.8, z), (0.22, 0.14, 0.62), (255, 255, 255), r=(0, r, 0))


def chance(i):
    trefle(i, (44, 180, 66), (128, 236, 96), (24, 116, 52))


def chance5(i):
    trefle(i, (150, 62, 236), (214, 138, 255), (92, 34, 160))


def chance10(i):
    trefle(i, (255, 176, 20), (255, 236, 110), (206, 104, 16))


def canon(i):
    i.cylindre((0.35, 0, 0.55), 1.0, 3.6, (70, 84, 128), r=(0, 58, 0), b=0.3)
    i.boule((-1.2, 0, -0.42), (2.1, 2.0, 2.1), (70, 84, 128))
    i.couche()
    i.cylindre((1.72, 0, 1.41), 1.28, 0.75, ORC, r=(0, 58, 0), b=0.18)
    i.cylindre((2.03, 0, 1.6), 0.86, 0.12, ENCRE, r=(0, 58, 0), b=0)
    i.cylindre((-0.1, 0, 0.27), 1.1, 0.42, OR, r=(0, 58, 0), b=0.1)
    i.couche()
    i.cylindre((-0.55, -1.25, -1.05), 1.3, 0.5, ROUGE, r=(90, 0, 0), b=0.16)
    i.couche()
    i.cylindre((-0.55, -1.6, -1.05), 0.62, 0.3, ORC, r=(90, 0, 0), b=0.1)
    i.eclat((0.3, -1.05, 1.35), (1.1, 0.12, 0.24), r=(0, -32, 0))


def offre(i):  # étiquette de prix
    i.tore((-1.35, 0.1, 2.05), 0.62, 0.12, BLANC, r=(0, 20, 0))
    i.couche()
    M = Matrix.Rotation(math.radians(-32), 4, "Y")
    i.plaque([(-1.5, -2.1), (1.5, -2.1), (1.5, 1.1), (0.65, 2.2), (-0.65, 2.2), (-1.5, 1.1)], 0.7, ROUGE, M, b=0.18)
    i.couche()
    for x, z in ((-0.62, 0.35), (0.62, -1.05)):
        i.plaque([(x + 0.46 * math.cos(a), z + 0.46 * math.sin(a)) for a in (math.tau * k / 20 for k in range(20))], 0.2, ORC, M @ Matrix.Translation((0, -0.65, 0)), b=0.06)
    i.plaque([(-0.82, -1.35), (-0.45, -1.55), (0.82, 0.65), (0.45, 0.85)], 0.2, ORC, M @ Matrix.Translation((0, -0.65, 0)), b=0.06)
    i.plaque([(0.3 * math.cos(a), 1.5 + 0.3 * math.sin(a)) for a in (math.tau * k / 20 for k in range(20))], 0.1, ENCRE, M @ Matrix.Translation((0, -0.65, 0)), b=0.02)


def calendrier(i):
    i.boite((0, 0, -0.2), (3.7, 0.6, 3.6), BLANC, b=0.14)
    i.boite((0, -0.06, 1.15), (3.8, 0.72, 1.05), ROUGE, b=0.14)
    i.couche()
    for x in (-1.0, 1.0):
        i.cylindre((x, -0.1, 1.75), 0.22, 1.0, GRIS)
    i.couche()
    for n in range(6):
        i.boite(((n % 3 - 1) * 1.05, -0.36, -0.2 - (n // 3) * 1.0), (0.72, 0.2, 0.68), VERT if n < 4 else (206, 212, 230), b=0.06)
    i.couche()
    i.boite((1.05, -0.5, -1.2), (0.95, 0.24, 0.9), OR, b=0.08)


def rebirth(i):  # deux flèches qui tournent
    for k in range(2):
        if k:
            i.couche()
        rgb = ((190, 70, 250), (70, 190, 255))[k]
        n, r0, r1 = 14, 1.15, 1.95
        for j in range(n):
            a = math.radians(180 * k + 20 + j * 9.2)
            i.boite((math.cos(a) * 1.55, 0, math.sin(a) * 1.55), (0.8, 0.6, 0.4), rgb, r=(0, -math.degrees(a), 0), b=0)
        a = math.radians(180 * k + 20 + n * 9.2 + 4)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=3, radius1=1.05, radius2=1.05, depth=0.7)
        c, t = Vector((math.cos(a) * 1.55, 0, math.sin(a) * 1.55)), Vector((-math.sin(a), 0, math.cos(a)))
        y = Vector((0, 1, 0))
        m = Matrix((t.cross(y), t, y.copy())).transposed().to_4x4()
        i._poser(bm, rgb, Matrix.Translation(c + t * 0.35) @ m)
    i.couche()
    i.boule((0, -0.1, 0), (1.15, 0.6, 1.45), ORC, oeuf=0.14)


def admin(i):  # couronne
    i.boite((0, 0, -1.2), (3.6, 1.6, 0.9), OR, b=0.14)
    for x, h, r in ((-1.45, 2.0, -14), (0, 2.6, 0), (1.45, 2.0, 14)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=1.0, radius2=0.1, depth=h)
        i._poser(bm, OR, i.M((x, 0, -0.8 + h / 2), (0, r, 0)) @ Matrix.Rotation(math.radians(45), 4, "Z"))
    i.couche()
    for x, z in ((-1.75, 1.3), (0, 2.0), (1.75, 1.3)):
        i.boule((x, 0, z), (0.72, 0.72, 0.72), ORC)
    for x, rgb in ((-1.1, BLEU), (0, ROUGE), (1.1, BLEU)):
        i.boule((x, -0.85, -1.2), (0.6, 0.36, 0.56), rgb)


ICONES = dict(argent=argent, index=index, reserve=reserve, cadeau=cadeau, oeuf=oeuf, patte=patte, force=force, boutique=boutique,
              gemme=gemme, chance=chance, chance5=chance5, chance10=chance10, canon=canon, offre=offre, calendrier=calendrier, rebirth=rebirth, admin=admin)
# lacet, tangage de caméra
VUES = dict(argent=(22, 0.62), index=(-18, 0.22), reserve=(30, 0.5), cadeau=(30, 0.45), oeuf=(0, 0.15), patte=(14, 0.12),
            force=(24, 0.3), boutique=(-16, 0.25), gemme=(10, 0.3), chance=(12, 0.16), chance5=(12, 0.16), chance10=(12, 0.16), canon=(-14, 0.3), offre=(14, 0.16), calendrier=(-16, 0.22), rebirth=(0, 0.12), admin=(12, 0.3))
ROTATIONS = dict(index=(0, 8, 0), force=(0, -32, 0), patte=(0, 12, 0), oeuf=(0, 14, 0), argent=(0, -8, 0))


def dilater(a, r):
    for n in range(r):
        b = a.copy()
        for axe in (0, 1):
            b = np.maximum(b, np.maximum(np.roll(a, 1, axe), np.roll(a, -1, axe)))
        if n % 2:  # un pas sur deux en diagonale : contour rond plutôt que carré ou losange
            for dy in (1, -1):
                for dx in (1, -1):
                    b = np.maximum(b, np.roll(a, (dy, dx), (0, 1)))
        a = b
    return a


def dessus(fond, rgb, alpha):
    """Compose (rgb, alpha) sur fond RGBA, couleurs non prémultipliées."""
    al = alpha[..., None]
    a = al + fond[..., 3:] * (1 - al)
    fond[..., :3] = (rgb * al + fond[..., :3] * fond[..., 3:] * (1 - al)) / np.maximum(a, 1e-6)
    fond[..., 3:] = a


def rendre(sc, nom, temp):
    V["vider"](sc)
    ico = Icone(sc, ROTATIONS.get(nom, (0, 0, 0)))
    ICONES[nom](ico)
    lacet, elev = VUES[nom]
    a = math.radians(lacet)
    q = Vector((math.sin(a), -math.cos(a), elev)).normalized().to_track_quat("Z", "Y")
    inv = q.to_matrix().inverted()
    pts = np.array([inv @ s.co for c in ico.couches for o in c for s in o.data.vertices])
    lo, hi = pts.min(0), pts.max(0)
    cam = bpy.data.cameras.new("IcoCam")
    cam.type, cam.ortho_scale = "ORTHO", float(max(hi[0] - lo[0], hi[1] - lo[1])) * 1.14
    co = V["poser"](sc, "IcoCam", cam, loc=q.to_matrix() @ Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, hi[2] + 30)))
    co.rotation_euler = q.to_euler()
    sc.camera = co
    r = sc.render
    r.engine, r.film_transparent = "BLENDER_EEVEE", True
    r.resolution_x = r.resolution_y = COTE
    r.resolution_percentage = 100
    r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 8
    final = np.zeros((COTE, COTE, 4), np.float32)
    noir = np.array((0.06, 0.04, 0.10), np.float32)
    silhouette = np.zeros((COTE, COTE), np.float32)
    for n, couche in enumerate(ico.couches):
        for c in ico.couches:
            for o in c:
                o.hide_render = c is not couche
        r.filepath = str(temp / f"c_{nom}.png")
        bpy.ops.render.render(write_still=True, scene=sc.name)
        img = V["lire"](r.filepath)
        silhouette = np.maximum(silhouette, img[..., 3])
        dessus(final, noir, dilater(img[..., 3], 9))  # trait intérieur entre les pièces
        dessus(final, img[..., :3], img[..., 3])
    # gros contour extérieur, sous le dessin
    fond = np.zeros_like(final)
    fond[..., :3] = noir
    fond[..., 3] = dilater(silhouette, 24)
    dessus(fond, final[..., :3], final[..., 3])
    petit = fond.reshape(512, 2, 512, 2, 4)
    al = petit[..., 3:].mean((1, 3))
    rgb = (petit[..., :3] * petit[..., 3:]).mean((1, 3)) / np.maximum(al, 1e-6)
    V["ecrire"](np.concatenate([rgb, al], axis=2), SORTIE / f"{nom}.png")
    bord = np.concatenate([al[0], al[-1], al[:, 0], al[:, -1]]).max()
    V["vider"](sc)
    return float(bord)


def icones(temp, lesquelles=None):
    temp = pathlib.Path(temp)
    temp.mkdir(parents=True, exist_ok=True)
    SORTIE.mkdir(parents=True, exist_ok=True)
    sc = V["scene_zoo"]()
    bords = {n: rendre(sc, n, temp) for n in lesquelles or ICONES}
    assert max(bords.values()) < 0.01, ("icône coupée par le bord", bords)
    # planche de contrôle sur fond gris
    planche = np.zeros((2560, 2048, 4), np.float32)
    planche[:] = (0.45, 0.48, 0.56, 1)
    for n, nom in enumerate(ICONES):
        f = SORTIE / f"{nom}.png"
        if f.exists():
            a = V["lire"](f)
            y, x = (4 - n // 4) * 512, n % 4 * 512
            dessus(planche[y:y + 512, x:x + 512], a[..., :3], a[..., 3])
    V["ecrire"](planche, temp / "planche_icones.png")
    return bords
