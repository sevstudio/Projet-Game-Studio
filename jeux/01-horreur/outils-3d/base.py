"""
Rôle    : boîte à outils des modèles de décor (Blender) : formes simples posées dans un seul mesh par objet, chaque
          face prend sa matière dans l'atlas commun (assets/decor/atlas_decor.png, fait par atlas.py).
          1 unité Blender = 1 stud. Sol à z = 0, l'avant de l'objet regarde vers -Y.
Origine : ÉCRIT PAR CLAUDE
Auteur  : Romain Lesur
Date    : 2026-12-29
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
from mathutils.noise import noise

TUILES = {  # nom : colonne, ligne, largeur, hauteur (cases de 128 px sur 1024)
    "bois": (0, 0), "boisclair": (1, 0), "velours": (2, 0), "veloursclair": (3, 0), "ivoire": (4, 0), "pierre": (5, 0), "or": (6, 0), "fer": (7, 0),
    "noir": (0, 1), "vert": (1, 1), "feuille": (2, 1), "flamme": (3, 1), "vitre": (4, 1), "miroir": (5, 1), "osier": (6, 1), "pages": (7, 1),
    "capiton": (0, 2), "reliures": (1, 2), "brique": (2, 2), "toit": (3, 2), "texte": (4, 2), "jute": (5, 2), "ambre": (6, 2), "verre": (7, 2),
    "lion": (0, 3, 2, 3), "paravent1": (2, 3, 1, 3), "paravent2": (3, 3, 1, 3), "paravent3": (4, 3, 1, 3),
    "portrait1": (5, 3), "portrait2": (6, 3), "portrait3": (7, 3), "portrait4": (5, 4), "carte": (6, 4), "cadran": (7, 4),
    "papier": (5, 5), "pieces1": (6, 5, 2, 1), "pieces2": (6, 6, 2, 1),
}
MARGE = 3 / 1024

def rot(rx=0, ry=0, rz=0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix().to_4x4()

def pose(c=(0, 0, 0), r=(0, 0, 0), s=(1, 1, 1)):
    return Matrix.Translation(Vector(c)) @ rot(*r) @ Matrix.Diagonal((*s, 1))

class Objet:
    def __init__(self, nom):
        self.nom, self.bm = nom, bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.alea = random.Random(nom)

    def uv_tuile(self, mat, u, v):
        c, l, w, h = (*TUILES[mat], 1, 1)[:4]
        u0, u1 = c / 8 + MARGE, (c + w) / 8 - MARGE
        v1, v0 = 1 - l / 8 - MARGE, 1 - (l + h) / 8 + MARGE
        return (u0 + (u1 - u0) * min(1, max(0, u)), v0 + (v1 - v0) * min(1, max(0, v)))

    def ajouter(self, verts, faces, mat, M=None, lisse=False, uvs=None, ech=5.0, orienter=True):
        """verts : points locaux ; uvs : (u, v) 0..1 par sommet, sinon projection par la face dominante (fil du bois en long)."""
        verts = [Vector(v) for v in verts]
        M = M or Matrix.Identity(4)
        mn = [min(v[i] for v in verts) for i in range(3)]
        dim = [max(v[i] for v in verts) - mn[i] for i in range(3)]
        grand = max(max(dim), 1e-4)
        k = min(1, grand / ech) / grand
        long = dim.index(max(dim))
        bv = [self.bm.verts.new(M @ v) for v in verts]
        nouvelles = []
        for f in faces:
            try:
                face = self.bm.faces.new([bv[i] for i in f])
            except ValueError:
                continue
            face.smooth = lisse
            nouvelles.append(face)
            if uvs:
                for l, i in zip(face.loops, f):
                    l[self.uv].uv = self.uv_tuile(mat, *uvs[i])
                continue
            n = Vector((0, 0, 0))
            p = [verts[i] for i in f]
            for a, b in zip(p, p[1:] + p[:1]):
                n += a.cross(b)
            axe = max(range(3), key=lambda i: abs(n[i]))
            a, b = [i for i in range(3) if i != axe]
            if b == long:
                a, b = b, a
            ou, ov = self.alea.random() * (1 - dim[a] * k), self.alea.random() * (1 - dim[b] * k)
            for l, i in zip(face.loops, f):
                v = verts[i]
                l[self.uv].uv = self.uv_tuile(mat, ou + (v[a] - mn[a]) * k, ov + (v[b] - mn[b]) * k)
        if orienter:
            bmesh.ops.recalc_face_normals(self.bm, faces=nouvelles)
        return self

    # ---------- formes ----------
    def boite(self, c, t, mat, r=(0, 0, 0), arrondi=0.06, seg=1, lisse=False, ech=5.0, M=None):
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=1)
        for v in b.verts:
            v.co = Vector((v.co.x * t[0], v.co.y * t[1], v.co.z * t[2]))
        if arrondi > 0:
            bmesh.ops.bevel(b, geom=b.edges[:], offset=min(arrondi, min(t) * 0.45), segments=seg, affect="EDGES", profile=0.5)
        b.verts.index_update()
        vs, fs = [v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces]
        b.free()
        return self.ajouter(vs, fs, mat, (M or Matrix.Identity(4)) @ pose(c, r), lisse, ech=ech)

    def coussin(self, c, t, mat, r=(0, 0, 0), ech=5.0):
        return self.boite(c, t, mat, r, arrondi=min(t) * 0.42, seg=3, lisse=True, ech=ech)

    def tour(self, profil, c, mat, seg=10, r=(0, 0, 0), s=(1, 1, 1), M=None, facettes=False):
        """Solide de révolution autour de z : profil = [(rayon, hauteur), ...] de bas en haut."""
        vs, fs, uv = [], [], []
        h0, h1 = min(p[1] for p in profil), max(p[1] for p in profil)
        ou = self.alea.random() * 0.4
        for (ra, h) in profil:
            for i in range(seg):
                a = 2 * math.pi * i / seg
                vs.append((ra * math.cos(a), ra * math.sin(a), h))
                uv.append((ou + 0.6 * (h - h0) / max(h1 - h0, 1e-4), abs(2 * i / seg - 1)))
        for j in range(len(profil) - 1):
            for i in range(seg):
                k = (i + 1) % seg
                fs.append([j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i])
        for j in (0, len(profil) - 1):
            if profil[j][0] > 1e-3:
                fs.append([j * seg + i for i in range(seg)])
        return self.ajouter(vs, fs, mat, (M or Matrix.Identity(4)) @ pose(c, r, s), not facettes, uv)

    def tube(self, pts, ray, mat, seg=7, M=None, ferme=False):
        """Tige qui suit des points ; ray = un rayon ou un par point."""
        pts = [Vector(p) for p in pts]
        n = len(pts)
        rs = ray if isinstance(ray, (list, tuple)) else [ray] * n
        vs, fs, uv = [], [], []
        ref = Vector((0, 0, 1))
        for i, p in enumerate(pts):
            d = (pts[(i + 1) % n] - pts[i - 1]) if ferme else (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
            d.normalize()
            if i == 0:
                ref = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
            cote = d.cross(ref).normalized()
            ref = cote.cross(d).normalized()
            for j in range(seg):
                a = 2 * math.pi * j / seg
                vs.append(p + (cote * math.cos(a) + ref * math.sin(a)) * rs[i])
                uv.append((i / max(n - 1, 1), abs(2 * j / seg - 1) * 0.5))
        for i in range(n if ferme else n - 1):
            for j in range(seg):
                k, s = (j + 1) % seg, (i + 1) % n
                fs.append([i * seg + j, i * seg + k, s * seg + k, s * seg + j])
        if not ferme:
            fs += [list(range(seg)), [(n - 1) * seg + j for j in range(seg)]]
        return self.ajouter(vs, fs, mat, M, True, uv)

    def decoupe(self, contour, ep, c, mat, r=(0, 0, 0), M=None, ech=5.0, lisse=False):
        """Planche découpée : contour en (x, z), épaisseur ep selon y, centrée."""
        n = len(contour)
        vs = [(x, -ep / 2, z) for x, z in contour] + [(x, ep / 2, z) for x, z in contour]
        fs = [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
        return self.ajouter(vs, fs, mat, (M or Matrix.Identity(4)) @ pose(c, r), lisse, ech=ech)

    def tissu(self, f, nu, nv, mat, ep=0.08, M=None, uv=None):
        """Drap : f(u, v) -> point, u et v de 0 à 1 ; un peu épais pour être visible des deux côtés."""
        P = [[Vector(f(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
        vs, uvs = [], []
        for cote in (1, -1):
            for j in range(nv + 1):
                for i in range(nu + 1):
                    du = P[j][min(i + 1, nu)] - P[j][max(i - 1, 0)]
                    dv = P[min(j + 1, nv)][i] - P[max(j - 1, 0)][i]
                    n = du.cross(dv)
                    n = n.normalized() if n.length > 1e-6 else Vector((0, 1, 0))
                    vs.append(P[j][i] + n * cote * ep / 2)
                    uvs.append(uv(i / nu, j / nv) if uv else (i / nu, j / nv))
        L, B = nu + 1, (nu + 1) * (nv + 1)
        fs = []
        for j in range(nv):
            for i in range(nu):
                q = [j * L + i, j * L + i + 1, (j + 1) * L + i + 1, (j + 1) * L + i]
                fs += [q, [B + x for x in reversed(q)]]
        bord = [i for i in range(L)] + [j * L + nu for j in range(1, nv + 1)] + [nv * L + i for i in range(nu - 1, -1, -1)] + [j * L for j in range(nv - 1, 0, -1)]
        for a, b in zip(bord, bord[1:] + bord[:1]):
            fs.append([a, b, B + b, B + a])
        return self.ajouter(vs, fs, mat, M, True, uvs)

    def image(self, c, w, h, mat, r=(0, 0, 0), M=None, rond=False, seg=16):
        """Motif à plat, face vers -Y."""
        if rond:
            vs = [(w / 2 * math.cos(2 * math.pi * i / seg), 0, h / 2 * math.sin(2 * math.pi * i / seg)) for i in range(seg)]
        else:
            vs = [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)]
        uvs = [(v[0] / w + 0.5, v[2] / h + 0.5) for v in vs]
        return self.ajouter(vs, [list(range(len(vs)))], mat, (M or Matrix.Identity(4)) @ pose(c, r), uvs=uvs, orienter=False)

    def boule(self, c, s, mat, seg=10, ann=6, bosse=0.0, r=(0, 0, 0)):
        vs, fs, uv = [], [], []
        for j in range(ann + 1):
            t = math.pi * j / ann
            for i in range(seg):
                a = 2 * math.pi * i / seg
                p = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
                p *= 1 + bosse * noise(p * 1.7 + Vector(c))
                vs.append((p.x * s[0], p.y * s[1], p.z * s[2]))
                uv.append((abs(2 * i / seg - 1), 1 - j / ann))
        for j in range(ann):
            for i in range(seg):
                k = (i + 1) % seg
                fs.append([j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i])
        return self.ajouter(vs, fs, mat, pose(c, r), True, uv)

    # ---------- morceaux qui reviennent ----------
    def pied_galbe(self, x, y, h, mat="bois", ra=0.32, dx=0, dy=-1, galbe=0.45):
        """Pied Louis XV : genou en avant, cheville fine, pied qui repart (dx, dy = vers l'extérieur)."""
        d = Vector((dx, dy, 0)).normalized() * galbe
        prof = [(0.0, 1.0, 1.25), (0.55, 0.86, 1.2), (0.6, 0.66, 0.85), (0.1, 0.4, 0.58), (-0.15, 0.2, 0.5), (0.2, 0.06, 0.62), (0.75, 0.0, 0.8)]
        self.tube([(x + d.x * a, y + d.y * a, h * z) for a, z, _ in prof], [ra * k for _, _, k in prof], mat)

    def pied_tourne(self, c, h, mat="bois", ra=0.25, r=(0, 0, 0), M=None, seg=8):
        prof = [(.55, 0), (.75, .04), (.6, .1), (.85, .16), (.6, .22), (.8, .45), (1, .62), (.6, .68), (1.05, .74), (.7, .8), (1.05, .84), (1.05, 1)]
        self.tour([(ra * a, h * z) for a, z in prof], c, mat, seg, r, M=M)

    def bougie(self, c, h, ra=0.16, flammes=None):
        x, y, z = c
        self.tour([(ra * 1.7, 0), (ra * 1.5, .06), (ra * 1.05, .14), (ra, h * .5), (ra * 1.05, h - .05), (ra * .7, h)], c, "ivoire", 7)
        self.boite((x + ra * .8, y - ra * .3, z + h * .7), (ra * .5, ra * .5, h * .45), "ivoire", arrondi=.03)
        self.boite((x, y, z + h + .06), (.04, .04, .14), "noir", arrondi=0)
        if flammes:
            flammes.flamme((x, y, z + h + .08), .42)

    def flamme(self, c, h):
        self.tour([(0, 0), (h * .2, h * .16), (h * .24, h * .32), (h * .13, h * .66), (0, h)], c, "flamme", 6)

    def livre(self, c, t, mat, r=(0, 0, 0)):
        """Livre à plat : t = (longueur x, largeur y, épaisseur z), dos vers -Y."""
        M = pose(c, r)
        L, l, e = t
        self.boite((0, .04, 0), (L * .94, l * .92, e * .78), "pages", arrondi=0, M=M)
        for s in (-1, 1):
            self.boite((0, 0, s * e * .44), (L, l, e * .12), mat, arrondi=.02, M=M)
        self.boite((0, -l * .49, 0), (L, e * .16, e), mat, arrondi=.03, M=M)

    def fin(self, collection, materiau):
        bmesh.ops.triangulate(self.bm, faces=self.bm.faces[:])
        me = bpy.data.meshes.new(self.nom)
        self.bm.to_mesh(me); self.bm.free()
        me.materials.append(materiau)
        me.set_sharp_from_angle(angle=math.radians(50))
        ob = bpy.data.objects.new(self.nom, me)
        collection.objects.link(ob)
        return ob
