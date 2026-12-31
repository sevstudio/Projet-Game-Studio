"""
Rôle    : les 100 haltères et les 100 canons en voxels -> assets/halteres_pack<n>.glb, canons_pack<n>.glb,
          halteres_canons.json (noms, axes, tailles) et les planches apercu_halteres.png / apercu_canons.png.
          Les thèmes (dessins, couleurs, accessoires) sont dans voxel_force_themes.py : l'haltère i et le canon i
          partagent le même thème.
          Usage (Blender) : p = ".../outils-3d/voxel_force.py"; g = {"__file__": p}
          exec(open(p, encoding="utf-8").read(), g)
          g["apercus"]("haltere", range(1, 101), dossier); g["planche"]("haltere", dossier); g["exporter_packs"]("haltere")
          Ne travaille que dans la scène « HalteresCanons » ; rien n'est enregistré dans un .blend.
          Repère de construction : celui du GLB vu par Blender (+Y Blender = -Z Roblox, Z = hauteur, sol à 0).
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import json, math, pathlib
import bpy
import numpy as np

_ICI = pathlib.Path(__file__).resolve().parent
# le générateur commun, avec sa propre scène et son propre matériau d'aperçu
V = {"__file__": str(_ICI / "voxel.py")}
_src = (_ICI / "voxel.py").read_text(encoding="utf-8").replace('"Zoo"', '"HalteresCanons"').replace("VoxApercu", "ForceApercu")
exec(compile(_src, V["__file__"], "exec"), V)
ASSETS, hasard = V["ASSETS"], V["hasard"]
G = (1, -1)

# ------------------------------------------------------------------ couleurs
# "nom", "nom+" (plus clair), "nom-" (plus foncé), "nom*" (lumineux : part dans le mesh _lueur)
C = {n: tuple(int(h[k:k + 2], 16) for k in (0, 2, 4)) for n, h in (x.split("=") for x in """
noir=1c1826 blanc=ffffff creme=fff0ce os=f0e6cc bois=a8683a boisf=74432a boisc=d69a5c ecorce=5c3826 paille=f2c84c
paillef=c8962e fer=8a93a6 ferf=525a6c ferc=c8d0de charbon=343848 rouille=b4562c rouge=e63a34 rougef=a0202e corail=ff7a5c
orange=ff8a1e orangef=d85c10 jaune=ffd634 jaunec=fff08a vert=4cc83c vertf=22783a vertc=a8f04c menthe=8af0c0 sapin=145a40
bleu=2f7cf0 bleuf=1c3c9c ciel=7cccff cielc=ccf0ff turq=2cd8c0 turqf=128090 marine=1a2460 violet=a04cf4 violetf=5c28a8
lilas=d8b0ff rose=ff74c0 rosef=d83890 rosec=ffc4e4 magenta=f42cb0 cyan=3ce4ff glace=a8e8ff glacef=5cb0ec neige=f0f6ff
lave=ff4a14 braise=ffa01e feu=ffe63c basalte=463240 basaltef=2a1e2a cendre=6a5a62 or=ffc420 orf=d08a10 orc=ffea80
sable=f0d490 sablef=cca45c pierre=8c8a94 pierref=5e5c6c chocolat=6a3820 pate=e8a850 patef=c07c30 nuit=2a2060 nuitf=140e38
neant=3c1a5c neantf=1c0c30 toxique=8cff30 nacre=ffe8f6 lune=dcdce8 lunef=a4a4bc""".split())}
ARC = ("rouge", "orange", "jaune", "vert", "cyan", "bleu", "violet")
CASES = [n + s for n in C for s in ("", "+", "-")]  # 32 cases par rangée de la palette
INDEX = {n: k for k, n in enumerate(CASES)}


def rgb(nom):
    c = C[nom.rstrip("+-")]
    return tuple(int(v * 0.84) for v in c) if nom[-1] == "-" else tuple(int(v + (255 - v) * 0.25) for v in c) if nom[-1] == "+" else c


def materiau():
    cote = 256
    img = bpy.data.images.get("ForcePalette") or bpy.data.images.new("ForcePalette", cote, cote, alpha=True)
    px = np.ones((cote, cote, 4), np.float32)
    for n, nom in enumerate(CASES):
        x, y = n % 32 * 8, n // 32 * 8
        px[cote - y - 8:cote - y, x:x + 8, :3] = np.array(rgb(nom)) / 255
    img.pixels.foreach_set(px.ravel())
    img.pack()
    m = bpy.data.materials.get("ForcePalette") or bpy.data.materials.new("ForcePalette")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.get("Palette") or nt.nodes.new("ShaderNodeTexImage")
    tex.name, tex.image, tex.interpolation = "Palette", img, "Closest"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    return m, img


# ------------------------------------------------------------------ outils de dessin
class Toile:
    """Dessin 2D d'un thème (u à droite, w en haut, rayon 1) : disque de l'haltère, roue et culasse du canon."""

    def __init__(self, R):
        self.R, self.px = R, {}
        m = math.ceil(1.5 * R)
        self.cases = [(a, b, (a + 0.5) / R, (b + 0.5) / R) for a in range(-m, m) for b in range(-m, m)]

    def pose(self, test, coul, ep=0, dessus=False):
        for a, b, u, w in self.cases:
            if (not dessus or (a, b) in self.px) and test(u, w):
                c = coul(u, w) if callable(coul) else coul
                if c is None:
                    self.px.pop((a, b), None)
                else:
                    self.px[a, b] = (c, ep)

    def ell(self, x, y, rx, ry, coul, ep=0, dessus=False, p=2):
        rx, ry = max(rx, 0.75 / self.R), max(ry, 0.75 / self.R)
        self.pose(lambda u, w: abs((u - x) / rx) ** p + abs((w - y) / ry) ** p <= 1, coul, ep, dessus)

    def rond(self, x, y, r, coul, ep=0, dessus=False):
        self.ell(x, y, r, r, coul, ep, dessus)

    def anneau(self, r0, r1, coul, ep=0, dessus=False, x=0, y=0):
        self.pose(lambda u, w: r0 <= math.hypot(u - x, w - y) <= r1, coul, ep, dessus)

    def rect(self, x0, y0, x1, y1, coul, ep=0, dessus=False):
        self.pose(lambda u, w: x0 <= u <= x1 and y0 <= w <= y1, coul, ep, dessus)

    def poly(self, pts, coul, ep=0, dessus=False):
        def test(u, w):
            d = False
            for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
                if (y1 > w) != (y2 > w) and u < x1 + (w - y1) / (y2 - y1) * (x2 - x1):
                    d = not d
            return d
        self.pose(test, coul, ep, dessus)

    def trait(self, x0, y0, x1, y1, l, coul, ep=0, dessus=False):
        l, dx, dy = max(l, 0.6 / self.R), x1 - x0, y1 - y0
        n = dx * dx + dy * dy or 1

        def test(u, w):
            t = min(1, max(0, ((u - x0) * dx + (w - y0) * dy) / n))
            return math.hypot(u - x0 - dx * t, w - y0 - dy * t) <= l
        self.pose(test, coul, ep, dessus)

    def rayon(self, a, r0, r1, l, coul, ep=0, dessus=False):
        """Trait partant du centre, a en tours (0 = haut)."""
        s, c = math.sin(a * math.tau), math.cos(a * math.tau)
        self.trait(s * r0, c * r0, s * r1, c * r1, l, coul, ep, dessus)

    def etoile(self, n, r0, r1, coul, ep=0, x=0, y=0, rot=0, dessus=False):
        pts = [(x + math.sin((k / (2 * n) + rot) * math.tau) * r, y + math.cos((k / (2 * n) + rot) * math.tau) * r)
               for k in range(2 * n) for r in ((r0, r1)[k % 2 == 0],)]
        self.poly(pts, coul, ep, dessus)

    def yeux(self, x, y, r, blanc="blanc", pupille="noir"):
        for s in G:
            self.rond(s * x, y, r, blanc, 1)
            self.rond(s * x, y - r * 0.15, r * 0.5, pupille, 1)


class Grille(V["Vox"]):
    """Vox sans plancher à z = 0 ; une seule partie (la valeur est directement la couleur)."""

    def forme(self, partie, lo, hi, test, coul, dessous=False):
        for i in range(math.floor(lo[0]), math.ceil(hi[0])):
            for j in range(math.floor(lo[1]), math.ceil(hi[1])):
                for k in range(math.floor(lo[2]), math.ceil(hi[2])):
                    if not (dessous and (i, j, k) in self.c) and test(i + 0.5, j + 0.5, k + 0.5):
                        self.c[i, j, k] = coul

    def moucheter(self):
        """Petits blocs plus clairs ou plus foncés, comme les animaux (plus rares, pour rester léger)."""
        for (i, j, k), c in self.c.items():
            if c[-1] not in "+-*" and c not in ("noir", "blanc"):
                h = hasard(i // 2, (j + 1) // 2, (k + (i // 2)) // 2)
                self.c[i, j, k] = c + ("-" if h < 11 else "+" if h < 18 else "")


THEMES = []
_g = {"THEMES": THEMES, "G": G, "ARC": ARC, "math": math, "hasard": lambda i, j, k=0: hasard(i, j, k)}
exec(compile((_ICI / "voxel_force_themes.py").read_text(encoding="utf-8"), "voxel_force_themes.py", "exec"), _g)
assert len(THEMES) == 103 and len({t["nom"] for t in THEMES}) == 103, len(THEMES)


# ------------------------------------------------------------------ haltères
UH = 0.15  # studs par voxel


def haltere(i):
    """Barre le long de X, centrée sur (0, 0, 0) ; renvoie la grille."""
    th, f = THEMES[i - 1], (i - 1) / 99
    L, R, v = round(20 + 10 * f), 8.5 + 4.5 * f, Grille()
    c1, c2 = th["barre"]
    acc = th["accent"]
    for x in range(-L + 3, L - 3):
        prise = abs(x + 0.5) < 8
        for y in range(-2, 2):
            for z in range(-2, 2):
                if not (y in (-2, 1) and z in (-2, 1)):
                    v.c[x, y, z] = c2 if (prise and (x + y + z) % 4 < 2) or (not prise and x % 3 == 0) else c1
    for s in G:  # bagues au bord de la prise
        v.seg("", (s * 9, 0, 0), (s * 9.9, 0, 0), 0.1, 0.1, acc)
        v.forme("", (min(s * 8, s * 10), -3, -3), (max(s * 8, s * 10), 3, 3), lambda x, y, z: math.hypot(y, z) <= 3.1, acc)
    t = Toile(R)
    th["toile"](t)
    if th["forme"] == "disque":
        e = 3 + round(2 * f)
        c = L - e - 1
        for (y, z), (coul, ep) in t.px.items():
            for x in range(c - e - ep, c + e + ep):
                v.c[x, y, z] = v.c[-1 - x, y, z] = coul
        bord = c - e
        if th["moyeu"]:
            for s in G:
                v.forme("", (min(s * c, s * L), -4, -4), (max(s * c, s * L), 4, 4), lambda x, y, z: math.hypot(y, z) <= 3.1, th["moyeu"])
    else:
        demi = min(R, (L - 9) / 2)  # demi-largeur disponible à côté de la prise
        hx = demi * R / max(R, max(abs(a + 0.5) + 0.5 for a, _ in t.px))
        c = L - demi
        # « face » et « croix » : un cœur en volume, le reste (cornes, ailes, rayons) en plaques fines
        rc = {"face": 0.86, "croix": 0.3}.get(th["forme"], 9) * R
        coeur = {k: v0 for k, v0 in t.px.items() if (abs(k[0] + 0.5) / rc) ** 3 + (abs(k[1] + 0.5) / rc) ** 3 <= 1}
        larg = {}
        for a, b in coeur:
            larg[b] = max(larg.get(b, 0), abs(a + 0.5) + 0.5)
        p = th["arrondi"]
        for (y, z), (coul, _) in coeur.items():
            w = larg[z]
            for x in range(math.floor(c - hx * w / R), math.ceil(c + hx * w / R)):
                ux = (x + 0.5 - c) * R / hx
                vu = t.px.get((math.floor(ux), z))
                if vu and abs(ux / w) ** p + abs((y + 0.5) / w) ** p <= 1.08:
                    v.c[x, y, z] = v.c[-1 - x, y, z] = coul if abs(ux) > abs(y + 0.5) else vu[0]
        if rc < R:
            for x in range(math.floor(c - demi), math.ceil(c + demi)):
                for z in range(-math.ceil(1.5 * R), math.ceil(1.5 * R)):
                    vu = t.px.get((math.floor((x + 0.5 - c) * R / hx), z))
                    for y in range(-2, 2):
                        if vu and (x, y, z) not in v.c:
                            v.c[x, y, z] = v.c[-1 - x, y, z] = vu[0]
            if th["forme"] == "croix":
                for (y, z), (coul, _) in t.px.items():
                    for x in range(round(c) - 2, round(c) + 2):
                        if (x, y, z) not in v.c:
                            v.c[x, y, z] = v.c[-1 - x, y, z] = coul
        bord = c - demi
    # disques d'appoint : un, puis deux quand l'haltère monte en gamme
    for seuil, ray, ep in ((-1, 4.2, 1), (0.3, R * 0.66, 3), (0.62, R * 0.46, 2)):
        if f > seuil and bord - ep >= 10:
            for s in G:
                a, b = s * (bord - ep), s * bord
                v.forme("", (min(a, b), -ray, -ray), (max(a, b), ray, ray),
                        lambda x, y, z: math.hypot(y, z) <= ray, acc if ray < 5 else c1, dessous=True)
                v.peindre_anneau(min(a, b), max(a, b), ray - 1.3, ray, acc) if ray > 5 else None
            bord -= ep
    if f > 0.55:  # éclats flottants au-dessus des poids, puis demi-auréole
        haut = max(k for _, _, k in v.c)
        for s in G:
            for n in range(3 + int(6 * (f - 0.55))):
                a = math.tau * (n / 5 + 0.06)
                x, y, z = s * (c + math.cos(a) * 4), round(math.sin(a) * (R + 1)), R * 0.9 + 2 + n % 3 * 2
                x = math.floor(x)
                v.box("", (x, y, z), (x + 2, y + 2, z + 2), th["eclat"], dessous=True)
            if f > 0.79:
                r = haut + 2.5
                v.forme("", (s * c - 1, -r - 1, 2), (s * c + 1, r + 1, r + 1),
                        lambda x, y, z: abs(math.hypot(y, z) - r) <= 0.9 and z > r * 0.42, th["eclat"], dessous=True)
    return v


def _peindre_anneau(self, x0, x1, r0, r1, coul):
    for (i, j, k) in self.c:
        if x0 <= i + 0.5 <= x1 and r0 < math.hypot(j + 0.5, k + 0.5) <= r1:
            self.c[i, j, k] = coul


Grille.peindre_anneau = _peindre_anneau

# ------------------------------------------------------------------ canons
UC, INCL = 0.25, math.radians(40)
LG, ESSIEU, HAUT, AME, RO = 34, 14, 17, 9, 11  # voxels : longueur, axe des roues, sa hauteur, rayon intérieur, extérieur
COS, SIN = math.cos(INCL), math.sin(INCL)


def motif(genre, a, t, x, z, cs):
    """Couleur du tube : a = angle en tours (0 = dessus), t = position de la culasse (0) à la bouche (34)."""
    c0, c1, c2 = cs
    h = lambda p, q, m=1: hasard(int(p), int(q), 7 * m)
    if genre == "douves":
        return c2 if t in (5, 6, 25, 26) else c1 if int(a * 14) % 2 else c0
    if genre == "cercles":
        return c1 if t // 4 % 2 else c0
    if genre == "spirale":
        return (c0, c1)[int(a * 4 + t / 9) % 2]
    if genre == "spirale3":
        return cs[int(a * 6 + t / 7) % 3]
    if genre == "pois":
        r = t // 6
        s = (a * 9 + r % 2 / 2) % 1
        return (c1 if r % 2 else c2) if math.hypot((s - 0.5) * 8, t % 6 - 2.5) < 2.1 else c0
    if genre == "damier":
        return (c0, c1)[(int(a * 12) + t // 5) % 2]
    if genre == "ecailles":
        r = t // 4
        s = (a * 14 + r % 2 / 2) % 1
        return c1 if t % 4 == 0 or (t % 4 == 1 and abs(s - 0.5) > 0.3) else c2 if h(a * 14 + r % 2 / 2, r) < 12 else c0
    if genre == "briques":
        r = t // 5
        s = (a * 9 + r % 2 / 2) % 1
        return c1 if t % 5 == 0 or s < 0.12 else c2 if h(a * 9 + r % 2 / 2, r) < 14 else c0
    if genre == "veines":
        n = math.sin(a * math.tau * 3 + t * 0.35) + math.sin(a * math.tau * 5 - t * 0.5 + 1) + math.sin(t * 0.9 + a * math.tau)
        return c2 if abs(n) < 0.16 else c1 if abs(n) < 0.42 else c0
    if genre == "flammes":
        d = t - 17 - 6 * abs((a * 7) % 1 * 2 - 1) - 3 * abs((a * 3) % 1 * 2 - 1)
        return c2 if d > 5 else c1 if d > 0 else c0
    if genre == "glacage":
        d = t - 15 - 3 * math.sin(a * math.tau * 6) - 2 * math.sin(a * math.tau * 3 + 1)
        return c0 if d < 0 else c2 if h(a * 34, t // 2) < 9 else c1
    if genre == "etoiles":
        n = h(a * 30, t // 2)
        return c1 if n < 6 else c2 if n < 11 else c0
    if genre == "tiers":
        return cs[min(2, t // 12)]
    if genre == "arc":
        return ARC[min(6, t // 5)]
    if genre == "circuit":
        s = int(a * 32)
        return c1 if (s % 8 == 0 and t % 16 < 11) or (t % 16 == 10 and s % 16 < 9) else c2 if s % 8 == 4 and t % 8 == 3 else c0
    if genre == "hexa":
        r = t // 5
        s = (a * 11 + r % 2 / 2) % 1
        return c1 if t % 5 == 0 or s < 0.14 else c2 if h(a * 11 + r % 2 / 2, r) < 30 else c0
    if genre == "ventre":
        return c1 if math.cos(a * math.tau) < -0.15 else c0
    if genre == "ventre_raye":
        return c1 if math.cos(a * math.tau) < -0.15 else c2 if t % 9 < 3 else c0
    if genre == "cotes":
        return c1 if (a * 12) % 1 < 0.2 else c0
    if genre == "tigre":
        return c1 if math.sin(t * 0.8 + 1.6 * math.sin(a * math.tau * 4)) > 0.55 else c0
    if genre == "facettes":
        return (c0, c0 + "+" if "*" not in c0 else c0, c1, c0)[(int(a * 8) + t // 9 * 3) % 4]
    if genre == "nebuleuse":
        n = math.sin(a * math.tau * 2 + t * 0.22) + math.sin(a * math.tau * 3 - t * 0.31)
        return c2 if h(a * 30, t) < 4 else c1 if n > 0.5 else c0
    return c0  # uni


def tube(i):
    """Repère du tube : x, t (vers la bouche), z (dessus), origine sur l'axe à la culasse."""
    th, v = THEMES[i - 1], Grille()
    k = th["canon"]
    cs, acc = k["couleurs"], th["accent"]
    bombe = k["profil"] == "bombe"
    for t in range(LG):
        ro = RO + (2 * math.sin(math.pi * t / LG) if bombe else 1 if t > LG - 6 else 0)
        if t < 4:
            ro = RO - 3 + t
        m = math.ceil(ro)
        for x in range(-m, m):
            for z in range(-m, m):
                r = math.hypot(x + 0.5, z + 0.5)
                if r <= ro and not (t >= 4 and r < AME):
                    v.c[x, t, z] = "noir" if t == 3 and r < AME else motif(k["motif"], math.atan2(x + 0.5, z + 0.5) / math.tau % 1, t, x, z, cs)
    toile = Toile(8)
    th["toile"](toile)
    for (a, b), (coul, ep) in toile.px.items():
        for t in range(-2 - ep, 1):
            v.c[-1 - a, t, b] = coul
    bouche(v, k["bouche"], k["cb"], acc)
    for nom, coul in k["extras"]:
        EXTRAS[nom](v, coul)
    f = (i - 1) / 99
    if f > 0.6:  # haut de gamme : éclats qui flottent autour de la bouche
        for n in range(4 + int(10 * (f - 0.6))):
            a = (n / (4 + int(10 * (f - 0.6))) - 0.5) * 0.8 * math.tau
            x, z, t = round(math.sin(a) * 18), round(math.cos(a) * 18), 27 + n * 5 % 9
            v.box("", (x - 1, t, z - 1), (x + 1, t + 2, z + 1), th["eclat"], dessous=True)
    for c in [c for c in v.c if c[1] >= 4 and math.hypot(c[0] + 0.5, c[2] + 0.5) < AME]:
        del v.c[c]  # rien ne gêne le passage du personnage
    for (x, t, z) in v.c:  # paroi sombre : on voit que le tube est creux
        if 4 <= t < LG - 1 and math.hypot(x + 0.5, z + 0.5) < AME + 0.9:
            v.c[x, t, z] = "charbon-"
    for c in [c for c in v.c if (c[1] - ESSIEU) * SIN + c[2] * COS + HAUT < 0]:
        del v.c[c]  # rien sous le sol
    return v


def bouche(v, genre, c1, acc):
    L = LG

    def tour(t0, t1, r1, test, coul):
        v.forme("", (-r1, t0, -r1), (r1, t1, r1), lambda x, t, z: AME <= math.hypot(x, z) <= r1 and test(x, t, z), coul)

    def angle(x, z):
        return math.atan2(x, z) / math.tau % 1
    if genre in ("anneau", "couronne", "dents", "flammes", "evase"):
        tour(L - 4, L, 13.2, lambda *_: True, c1)
    if genre == "anneau":
        tour(L - 3, L - 1, 14, lambda *_: True, acc)
    elif genre == "evase":
        for n in range(4):
            tour(L - 4 + n, L + 1 - (3 - n), 13 + n, lambda *_: True, acc if n == 3 else c1)
    elif genre == "couronne":
        tour(L, L + 5, 12.6, lambda x, t, z: t - L < 5 * (1 - abs((angle(x, z) * 8) % 1 * 2 - 1)) + 1, c1)
        for n in range(8):
            a = (n + 0.5) / 8 * math.tau
            v.ell("", (math.sin(a) * 13, L - 2, math.cos(a) * 13), (1.6,) * 3, acc)
    elif genre == "dents":
        tour(L, L + 5, 11.8, lambda x, t, z: t - L < 5.5 * (1 - abs((angle(x, z) * 10) % 1 * 2 - 1)), acc if "*" in acc else "blanc")
    elif genre == "flammes":
        tour(L, L + 8, 12.8, lambda x, t, z: t - L < 8 * (1 - abs((angle(x, z) * 7) % 1 * 2 - 1)) * (0.6 + 0.4 * (int(angle(x, z) * 7) % 2)), c1)
        tour(L, L + 4, 11.5, lambda x, t, z: t - L < 4 * (1 - abs((angle(x, z) * 7) % 1 * 2 - 1)), acc)
    elif genre == "petales":
        for n in range(10):
            a = n / 10 * math.tau
            d = (math.sin(a), math.cos(a))
            v.seg("", (d[0] * 12, L - 2, d[1] * 12), (d[0] * 16, L, d[1] * 16), 2.6, 2.4, c1)
        tour(L - 3, L + 1, 11.6, lambda *_: True, acc)
    elif genre == "soleil":
        tour(L - 4, L, 13, lambda *_: True, c1)
        for n in range(12):
            a = n / 12 * math.tau
            d, r = (math.sin(a), math.cos(a)), 19 if n % 2 == 0 else 16.5
            v.seg("", (d[0] * 12, L - 2, d[1] * 12), (d[0] * r, L - 1, d[1] * r), 1.9, 0.6, acc)
    elif genre == "pics":
        for n in range(11):
            a = (n + 0.5) / 11 * math.tau
            d, r, s = (math.sin(a), math.cos(a)), 15 + n * 3 % 4, n * 5 % 4
            v.seg("", (d[0] * 11, L - 6, d[1] * 11), (d[0] * r, L + 2 + s, d[1] * r), 2.6, 0.5, c1 if n % 2 else acc)
    elif genre == "donut":
        def test(x, t, z):
            return math.hypot(math.hypot(x, z) - 12, t - L + 1.5) <= 3.7
        tour(L - 6, L + 3, 16, test, c1)
        for (x, t, z) in list(v.c):
            if v.c[x, t, z] == c1 and t >= L - 2 and hasard(x // 2, t // 2, z // 2) < 14:
                v.c[x, t, z] = acc
    elif genre == "nuage":
        for n in range(9):
            a = n / 9 * math.tau
            r = 4.6 if n % 2 else 3.6
            v.ell("", (math.sin(a) * 13, L - 2, math.cos(a) * 13), (r,) * 3, c1 if n % 3 else acc, p=2)
    elif genre == "cubes":
        for n in range(8):
            a = (n + 0.5) / 8 * math.tau
            x, z = math.sin(a) * 13, math.cos(a) * 13
            v.box("", (x - 3, L - 5, z - 3), (x + 3, L + 1, z + 3), c1 if n % 2 else acc)


EXTRAS = {}


def extra(f):
    EXTRAS[f.__name__.strip("_")] = f
    return f


@extra
def meche(v, c):
    v.seg("", (0, 5, 10), (0, 3, 15), 1, 1, "ecorce")
    v.seg("", (0, 3, 15), (0, 0, 17), 1, 1, "ecorce")
    v.ell("", (0, -1, 18), (1.8,) * 3, c)


@extra
def yeux(v, c):
    for s in G:
        v.ell("", (s * 5.5, 26, 13), (4, 3.5, 4), "blanc")
        v.box("", (s * 5 - 1.6, 28, 12), (s * 5 + 1.6, 31, 16), c)
        v.box("", (s * 5 - 1.6, 24, 15.5), (s * 5 + 1.6, 30, 18), c)


@extra
def yeux_cote(v, c):
    for s in G:
        v.ell("", (s * 10.5, 26, 5), (2.6, 3.2, 3.2), "blanc")
        v.ell("", (s * 12.5, 26.6, 5), (1.6, 1.7, 1.7), c)


@extra
def aileron(v, c):
    v.forme("", (-1.5, 6, 9), (1.5, 22, 22), lambda x, t, z: abs(x) < 1.5 and t - 6 > (z - 10) * -0.1 and t < 21 - (z - 10) * 0.95 and t > 6 + (z - 10) * 0.3, c)


@extra
def crete(v, c):
    for n, t in enumerate(range(6, 32, 5)):
        v.seg("", (0, t, 9), (0, t - 2, 16 + 2 * (n % 2)), 2.2, 0.6, c)


@extra
def cristaux(v, c):
    for x, t, h, r in ((0, 8, 21, 2.6), (-5, 12, 17, 2), (5, 11, 18, 2), (0, 18, 18, 2.2), (-4, 22, 16, 1.8), (4, 24, 16, 1.8)):
        v.seg("", (x, t, 8), (x * 1.6, t - 2, h), r, 0.8, c)


@extra
def ailes(v, c):
    for s in G:
        v.voile("", [(s * 8, 5), (s * 13, 13), (s * 24, 21), (s * 22, 14), (s * 25, 11), (s * 19, 9), (s * 19, 5)], 11, 2, c)


@extra
def cornes(v, c):
    for s in G:
        v.seg("", (s * 6, 27, 9), (s * 11, 23, 16), 2.6, 1.8, c)
        v.seg("", (s * 11, 23, 16), (s * 10, 15, 21), 1.8, 0.5, c)


@extra
def oreilles(v, c):
    for s in G:
        v.seg("", (s * 6, 24, 9), (s * 9, 22, 18), 3.4, 0.8, c)


@extra
def antennes(v, c):
    for s in G:
        v.seg("", (s * 4, 26, 10), (s * 8, 28, 20), 0.8, 0.8, "charbon")
        v.ell("", (s * 8, 28, 21), (2.2,) * 3, c)


@extra
def feuilles(v, c):
    v.seg("", (0, 3, 9), (0, 1, 16), 1.6, 1.4, "ecorce")
    for s in G:
        v.ell("", (s * 6, 5, 13.5), (5.5, 3.2, 1.6), c, p=1.6)


@extra
def orbite(v, c):
    v.forme("", (-19, 18, -19), (19, 23, 19), lambda x, t, z: 15.5 <= math.hypot(x, z) <= 18.8 and abs(t - 20.5) < 1, c)


@extra
def anneaux(v, c):
    for t0 in (9, 18, 26):
        v.forme("", (-13, t0, -13), (13, t0 + 2, 13), lambda x, t, z: 10 <= math.hypot(x, z) <= 12.8, c)


@extra
def pinces(v, c):
    for s in G:
        v.seg("", (s * 10, 24, 2), (s * 18, 27, 5), 2, 2, c)
        v.ell("", (s * 19, 31, 6), (4, 5, 3.4), c)
        v.box("", (s * 19 - 1, 33, 1), (s * 19 + 1, 38, 11), "noir")
        for k in [k for k in v.c if k[1] >= 33 and abs(k[0] + 0.5 - s * 19) < 1 and k[2] > 0]:
            del v.c[k]


@extra
def tentacules(v, c):
    for n, (x, z) in enumerate(((-11, 3), (11, 3), (-7, 9), (7, 9))):
        s = 1 if x > 0 else -1
        v.seg("", (x, 26, z), (x + s * 5, 34, z + 3), 2.4, 2, c)
        v.seg("", (x + s * 5, 34, z + 3), (x + s * (3 + n % 2 * 5), 40, z + 7), 2, 0.8, c)


@extra
def fusee(v, c):
    for s in G:
        v.seg("", (s * 11, 2, 9), (s * 11, 14, 9), 3, 3, c)
        v.seg("", (s * 11, 14, 9), (s * 11, 19, 9), 2.6, 0.5, "blanc")
        v.seg("", (s * 11, 1, 9), (s * 11, -5, 9), 2.2, 0.6, "feu*")


@extra
def halo(v, c):
    v.forme("", (-10, 4, 14), (10, 24, 17), lambda x, t, z: 6.6 <= math.hypot(x, t - 14) <= 9 and 15 < z < 17, c)


@extra
def cerise(v, c):
    v.ell("", (0, 9, 14), (4.4,) * 3, c)
    v.seg("", (0, 9, 17), (2, 8, 23), 0.8, 0.8, "vertf")


@extra
def bougies(v, c):
    for t in (8, 15, 22):
        v.box("", (-1.5, t, 10), (1.5, t + 3, 16), c)
        v.ell("", (0, t + 1.5, 17.5), (1.2, 1.2, 2), "feu*")


# accessoires des trois canons uniques de la boutique
@extra
def trefles(v, c):
    for s in G:
        for t in (10, 21):
            for k in range(4):
                a = (k + 0.5) / 4 * math.tau
                v.ell("", (s * 12, t + math.sin(a) * 2.6, 3 + math.cos(a) * 2.6), (1.6, 2.3, 2.3), c, p=2)
            v.ell("", (s * 13.4, t, 3), (1.2,) * 3, "or")


@extra
def plumes(v, c):
    for s in G:
        for k, (l, coul) in enumerate(((22, "lave"), (20, c), (17, "braise*"), (13, "feu*"))):  # ailes en éventail
            a = math.radians(66 - k * 24)
            v.seg("", (s * 8, 14 - k * 1.5, 5), (s * (8 + math.cos(a) * l), 9 - k * 2, 5 + math.sin(a) * l), 2.6, 0.8, coul)
    for k in (-1, 0, 1):  # queue
        v.seg("", (k * 4, 2, 6), (k * 9, -9, 13 + 3 * (k == 0)), 2.4, 0.6, "feu*" if k == 0 else c)


@extra
def orbites(v, c):
    for pente, coul in ((0.45, c), (-0.45, "cyan*")):
        v.forme("", (-20, 4, -20), (20, 34, 20), lambda x, t, z, p=pente: 16.5 <= math.hypot(x, z) <= 18.6 and abs(t - 19 - p * x) < 1, coul)
    for x, z, r, coul in ((15, 9.5, 3.2, "or"), (-14, 11, 2.6, "turq")):
        v.ell("", (x, 19 + x * 0.45, z), (r,) * 3, coul)


@extra
def etoiles(v, c):
    for x, t, z, r in ((0, 6, 19, 3.4), (-7, 13, 16, 2.2), (7, 13, 16, 2.2)):
        for k in range(5):
            a = k / 5 * math.tau
            v.seg("", (x, t, z), (x + math.sin(a) * r * 1.7, t, z + math.cos(a) * r * 1.7), r * 0.5, 0.5, c)


def affut(i):
    """Support, repère du sol : roues décorées, nuage, patins ou socle volant."""
    th, v = THEMES[i - 1], Grille()
    k = th["canon"]
    c1, c2 = k["bois"]
    acc, genre = th["accent"], k["base"]
    w = Toile(10)
    th["toile"](w)
    bas = min(b for _, b in w.px)

    def disque(x0, ep0, dy, dz):
        for (a, b), (coul, ep) in w.px.items():
            for x in range(x0, x0 + ep0 + ep):
                v.c[x, a + dy, b + dz] = v.c[-1 - x, a + dy, b + dz] = coul
    for s in G:  # flasques, toujours là : ils portent le tube
        def pan(pts, coul, x0=13, x1=15):
            t2 = Toile(1)
            t2.cases = [(a, b, a + 0.5, b + 0.5) for a in range(-24, 24) for b in range(0, 26)]
            t2.poly(pts, coul)
            for (a, b), (cc, _) in t2.px.items():
                for x in range(x0, x1):
                    v.c[x if s > 0 else -1 - x, a, b] = cc
        if genre == "roues":
            pan([(-21, 0), (-21, 5), (-6, 20), (6, 20), (12, 10), (12, 3), (4, 3), (-14, 0)], c1)
            pan([(-21, 0), (-21, 2), (-8, 6), (11, 6), (12, 3), (4, 3), (-14, 0)], c2)
        elif genre == "socle":
            pan([(-9, 4), (-5, 21), (5, 21), (9, 4)], c1)
            pan([(-2, 4), (-2, 19), (2, 19), (2, 4)], acc)
        else:
            pan([(-13, 3), (-5, 20), (5, 20), (13, 3)], c1)
            pan([(-13, 3), (-11.5, 6), (11.5, 6), (13, 3)], c2)
    if genre == "roues":
        v.box("", (-15, 7, 3), (15, 11, 7), c2)
        v.box("", (-15, -20, 0), (15, -16, 3), c2)
        disque(15, 4, 0, -bas)
        # l'axe du tube est plus haut que la roue : tourillon à part
        v.forme("", (-17, -3, 14), (17, 3, 20), lambda x, y, z: abs(x) > 13 and math.hypot(y, z - HAUT) <= 2.6, acc, dessous=True)
    elif genre == "socle":
        for z0, r, c in ((0, 19, c2), (1, 20, acc), (2, 20, c1), (3, 18, c2)):
            v.forme("", (-r, -r, z0), (r, r, z0 + 1), lambda x, y, z: abs(x / r) ** 3 + abs(y / r) ** 3 <= 1, c)
        disque(15, 3, 0, HAUT)
    elif genre == "nuage":
        for x, y, r, c in ((14, 0, 7, c1), (14, 9, 5.5, c1), (14, -10, 6, c2), (15, 15, 3.5, c2), (13, -16, 4, c1), (6, 13, 5, c2), (5, -17, 3.4, c1), (0, 15, 4, c1)):
            for s in G:
                v.ell("", (s * x, y, r * 0.8), (r, r, r * 0.85), c, p=2.2)
        disque(15, 3, 0, HAUT)
    elif genre == "patins":
        for s in G:
            x = s * 14
            v.box("", (x - 2, -20, 0), (x + 2, 16, 2), acc)
            v.box("", (x - 2, 16, 1), (x + 2, 19, 4), acc)
            v.box("", (x - 2, 18, 3), (x + 2, 20, 7), acc)
            for y in (-11, 9):
                v.box("", (x - 1, y, 2), (x + 1, y + 2, 4), c2)
        v.box("", (-13, 9, 2), (13, 12, 5), c2)
        disque(15, 3, 0, HAUT)
    for c in [c for c in v.c if c[2] < 0]:
        del v.c[c]
    # le tube incliné passe entre les flasques : on libère sa place
    for (x, y, z) in list(v.c):
        dy, dz = y + 0.5, z + 0.5 - HAUT
        t, h = dy * COS + dz * SIN + ESSIEU, -dy * SIN + dz * COS
        if -4 < t and math.hypot(x + 0.5, h) < 12.4:
            del v.c[x, y, z]
    return v


# ------------------------------------------------------------------ meshes
def en_mesh(nom, cases, place, mat):
    """place : tableau (n, 3) de coins en voxels -> points en studs."""
    quads = V["maillage"](cases)
    index, verts, faces, uvs = {}, [], [], []
    for coins, coul in quads:
        face = []
        for p in map(tuple, coins):
            if p not in index:
                index[p] = len(verts)
                verts.append(p)
            face.append(index[p])
        faces.append(face)
        n = INDEX[coul]
        uvs.extend([(n % 32 + 0.5) / 32, 1 - (n // 32 + 0.5) / 32] * 4)
    pts = place(np.array(verts, float))
    me = bpy.data.meshes.new(nom)
    me.from_pydata(pts.tolist(), [], faces)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uvs)
    me.materials.append(mat)
    assert len(faces) * 2 < 20000, (nom, len(faces) * 2)
    return me, pts, len(faces) * 2


def separer(v):
    """Le mesh normal et le mesh lumineux."""
    corps = {k: c for k, c in v.c.items() if "*" not in c}
    lueur = {k: c.replace("*", "") for k, c in v.c.items() if "*" in c}
    return corps, lueur


def rx(v):  # point Blender -> repère Roblox
    return [round(float(v[0]), 3), round(float(v[2]), 3), round(float(-v[1]), 3) + 0.0]


def construire(genre, i, sc, mat, pos=(0, 0, 0)):
    """Racine vide haltere_<i> / canon_<i> et ses 1 à 3 meshes ; renvoie (objets, fiche)."""
    ident, th = f"{genre}_{i}", THEMES[i - 1]
    racine = V["poser"](sc, ident, None, loc=pos)
    lots, fiche = [], {}
    if genre == "haltere":
        v = haltere(i)
        v.moucheter()
        h = -min(k for _, _, k in v.c) * UH
        corps, lueur = separer(v)
        pivot = (0, 0, h)
        lots = [(n, c, lambda p: p * UH, pivot) for n, c in (("corps", corps), ("lueur", lueur)) if c]
        fiche = dict(nom=th["nom"], barre=[0, round(h, 3), 0], prise=round(16 * UH, 2))
    else:
        a, t = affut(i), tube(i)
        a.moucheter()
        t.moucheter()

        def incliner(p):
            y, z = p[:, 1] - ESSIEU, p[:, 2]
            return np.stack([p[:, 0], y * COS - z * SIN, y * SIN + z * COS], 1) * UC
        tc, tl = separer(t)
        lots = [("affut", {k: c.replace("*", "") for k, c in a.c.items()}, lambda p: p * UC, (0, 0, 0)),
                ("tube", tc, incliner, (0, 0, HAUT * UC))]
        if tl:
            lots.append(("lueur", tl, incliner, (0, 0, HAUT * UC)))
        fiche = dict(nom=th["nom"])
    objets, tous, tris = [], [], 0
    for n, cases, place, pivot in lots:
        me, pts, nb = en_mesh(f"{ident}_{n}", cases, place, mat)
        objets.append(V["poser"](sc, f"{ident}_{n}", me, racine, pivot))
        tous.append(pts + np.array(pivot))
        tris += nb
    tous = np.concatenate(tous)
    lo, hi = tous.min(0), tous.max(0)
    assert lo[2] > -0.02, (ident, lo[2])
    fiche.update(taille=[round(float(x), 2) for x in (hi - lo)[[0, 2, 1]]], centre=rx((lo + hi) / 2), triangles=tris,
                 meshes=[o.name for o in objets])
    return objets, fiche


BOUCHE = rx((0, (LG - ESSIEU) * COS * UC, (HAUT + (LG - ESSIEU) * SIN) * UC))
FOND = rx((0, (4 - ESSIEU) * COS * UC, (HAUT + (4 - ESSIEU) * SIN) * UC))


# ------------------------------------------------------------------ programme
def apercus(genre, lesquels, dossier, res=300, angles=None):
    dossier = pathlib.Path(dossier)
    dossier.mkdir(parents=True, exist_ok=True)
    sc = V["scene_zoo"]()
    mat, img = materiau()
    ap = V["materiau_apercu"](img)
    if genre == "canon":  # photographié côté bouche (+Y) : la lumière d'aperçu aussi
        next(n for n in ap.node_tree.nodes if n.type == "VECT_MATH" and n.operation == "DOT_PRODUCT").inputs[1].default_value = (0.36, 0.5, 0.79)
    bilan = {}
    for i in lesquels:
        objets, fiche = construire(genre, i, sc, mat)
        bilan[i] = fiche["triangles"]
        for o in objets:
            o.data.materials[0] = ap
        bpy.context.view_layer.update()
        for n, a in enumerate(angles or ((28,) if genre == "haltere" else (142,))):
            V["photo"](sc, objets, dossier / f"{genre}_{i}{'_' + str(n) if n else ''}.png", res=res, angle=a, elev=0.42)
        V["vider"](sc)
    return bilan


def planche(genre, dossier, lesquels=range(1, 101), colonnes=10, chemin=None, suffixe=""):
    a0 = [V["lire"](pathlib.Path(dossier) / f"{genre}_{i}{suffixe}.png") for i in lesquels]
    t, rangs = a0[0].shape[0], math.ceil(len(a0) / colonnes)
    fond = np.empty((rangs * t, colonnes * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for n, a in enumerate(a0):
        y, x = (rangs - 1 - n // colonnes) * t, n % colonnes * t
        al = a[..., 3:4]
        fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    V["ecrire"](fond, chemin or ASSETS / f"apercu_{genre}s.png")


def exporter_packs(genre, taille):
    """Packs de <taille> modèles, 10 par rangée, espacés de 16 studs ; met à jour halteres_canons.json."""
    fichier = ASSETS / "halteres_canons.json"
    doc = json.loads(fichier.read_text(encoding="utf-8")) if fichier.exists() else {}
    doc["_conventions"] = (
        "Studs, repère Roblox/GLB (Y en haut, avant = -Z), origine de chaque modèle au sol. Haltère : barre le long de X, "
        "`barre` = son centre, `prise` = largeur libre pour les mains. Canon : `bouche` et `fond` = centres des deux bouts "
        "de l'âme, les mêmes pour les 100 ; pivot des meshes _tube et _lueur = `essieu`. "
        "`centre` et `taille` = boîte englobante ; `pack` = position de la racine dans son fichier GLB.")
    doc["canon_commun"] = dict(bouche=BOUCHE, fond=FOND, essieu=[0, HAUT * UC, 0], inclinaison=40,
                               direction=[0, round(SIN, 4), round(-COS, 4)], diametre=2 * AME * UC, profondeur=(LG - 4) * UC)
    sortie = {}
    avant = bpy.context.window.scene
    for n, debut in enumerate(range(1, 101, taille), 1):
        sc = V["scene_zoo"]()
        mat, _ = materiau()
        nom = f"{genre}s_pack{n}.glb"
        for i in range(debut, min(101, debut + taille)):
            k = i - debut
            pos = (k % 10 * 16, -(k // 10) * 16, 0)
            _, fiche = construire(genre, i, sc, mat, pos)
            fiche["pack"] = [nom, *rx(pos)]
            doc[f"{genre}_{i}"] = fiche
        bpy.context.window.scene = sc
        try:
            for o in sc.collection.objects:
                o.select_set(bool(o.get("zoo")))
            bpy.ops.export_scene.gltf(filepath=str(ASSETS / nom), export_format="GLB", use_selection=True,
                                      use_active_scene=True, export_yup=True, export_animations=False)
        finally:
            bpy.context.window.scene = avant
            V["vider"](sc)
        sortie[nom] = round((ASSETS / nom).stat().st_size / 1e6, 2)
    fichier.write_text(json.dumps(doc, indent=1, ensure_ascii=False), encoding="utf-8")
    return sortie
