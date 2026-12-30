"""
Rôle    : les dix animaux et les dix œufs en voxels fins -> assets/voxel/<id>.glb, oeuf_<id>.glb,
          pivots.json et la planche assets/apercu_voxel.png.
          Usage (Blender) : p = ".../outils-3d/voxel.py"; g = {"__file__": p}; exec(open(p, encoding="utf-8").read(), g)
          puis g["faire"](["renard"]) (quelques espèces) ou g["faire"]() puis g["planche"]().
          Ne travaille que dans la scène « Zoo » ; rien n'est enregistré dans un .blend.
          Construction : X = largeur (+X = gauche de l'animal), face vers -Y, Z = hauteur, sol à z = 0.
          Export GLB : face vers -Z (comme Creature.luau), Y en haut, gauche de l'animal = -X.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import json, math, pathlib
import bpy
import numpy as np
from mathutils import Vector

ASSETS = pathlib.Path(__file__).resolve().parent.parent / "assets"
VOXEL = ASSETS / "voxel"

COUL = {
    "noir": (24, 20, 34), "blanc": (255, 255, 255), "joue": (255, 128, 150), "creme": (255, 240, 206),
    "jaune": (255, 212, 52), "jaunec": (255, 238, 140), "orange": (255, 134, 28),
    "vert": (86, 196, 66), "vertf": (40, 128, 60), "vertc": (220, 246, 150),
    "roux": (240, 108, 30), "brun": (86, 48, 42),
    "neige": (242, 242, 250), "encre": (50, 46, 66), "violet": (170, 82, 250), "violetf": (108, 48, 180),
    "or": (255, 184, 30), "orf": (212, 128, 16), "rouge": (226, 58, 52), "rougef": (156, 32, 50),
    "ciel": (128, 204, 255), "cielf": (72, 148, 236), "cielc": (204, 240, 255),
    "turq": (52, 214, 190), "turqf": (26, 122, 140), "cristal": (184, 255, 246),
    "bleu": (72, 100, 214), "bleuf": (46, 52, 148), "bleuc": (142, 178, 252),
    "lilas": (236, 208, 255), "rose": (255, 112, 196), "cyan": (64, 222, 255),
    "nuit": (70, 40, 130), "nuitf": (40, 22, 82), "nuitc": (128, 86, 204), "magenta": (245, 52, 176),
}
# chaque couleur en trois tons : la fourrure est mouchetée par petits blocs, comme les références
TONS = {}
for _n, _c in COUL.items():
    TONS[_n] = _c
    TONS[_n + "-"] = tuple(int(v * 0.86) for v in _c)
    TONS[_n + "+"] = tuple(int(v + (255 - v) * 0.22) for v in _c)
NOMS = list(TONS)
LISSES = {"noir", "blanc", "joue", "cyan", "cristal", "jaunec"}  # yeux, gemmes : pas de mouchetures


def hasard(i, j, k):
    h = (i * 73856093) ^ (j * 19349663) ^ (k * 83492791)
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h ^ (h >> 16)) % 100


class Vox:
    """Grille de voxels. Chaque case appartient à une seule partie (celle qui l'a écrite en dernier)."""

    def __init__(self):
        self.c = {}

    # --- formes (coordonnées continues ; une case est prise si son centre est dedans) ---
    def forme(self, partie, lo, hi, test, coul, dessous=False):
        for i in range(math.floor(lo[0]), math.ceil(hi[0])):
            for j in range(math.floor(lo[1]), math.ceil(hi[1])):
                for k in range(max(0, math.floor(lo[2])), math.ceil(hi[2])):
                    if dessous and (i, j, k) in self.c:
                        continue
                    if test(i + 0.5, j + 0.5, k + 0.5):
                        self.c[i, j, k] = [partie, coul]

    def ell(self, partie, c, r, coul, p=2.3, **kw):
        def test(x, y, z):
            return abs((x - c[0]) / r[0]) ** p + abs((y - c[1]) / r[1]) ** p + abs((z - c[2]) / r[2]) ** p <= 1
        self.forme(partie, [c[n] - r[n] for n in range(3)], [c[n] + r[n] for n in range(3)], test, coul, **kw)

    def box(self, partie, lo, hi, coul, **kw):
        self.forme(partie, lo, hi, lambda x, y, z: lo[0] < x < hi[0] and lo[1] < y < hi[1] and lo[2] < z < hi[2], coul, **kw)

    def seg(self, partie, a, b, r0, r1, coul, **kw):
        """Cylindre conique arrondi de a vers b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        l2 = d.length_squared or 1

        def test(x, y, z):
            q = Vector((x, y, z)) - a
            t = min(1, max(0, q.dot(d) / l2))
            return (q - d * t).length <= max(0.75, r0 + (r1 - r0) * t)
        m = max(r0, r1) + 1
        self.forme(partie, [min(a[n], b[n]) - m for n in range(3)], [max(a[n], b[n]) + m for n in range(3)], test, coul, **kw)

    def voile(self, partie, pts, y, ep, coul, **kw):
        """Polygone du plan (x, z) épaissi de y à y + ep : ailes, nageoires, oreilles."""
        def test(x, _, z):
            dedans = False
            for (x1, z1), (x2, z2) in zip(pts, pts[1:] + pts[:1]):
                if (z1 > z) != (z2 > z) and x < x1 + (z - z1) / (z2 - z1) * (x2 - x1):
                    dedans = not dedans
            return dedans
        xs, zs = [p[0] for p in pts], [p[1] for p in pts]
        self.forme(partie, (min(xs), y, min(zs)), (max(xs), y + ep, max(zs)), test, coul, **kw)

    # --- peinture de l'existant ---
    def peindre(self, test, coul, parties=None, de=None):
        for (i, j, k), v in self.c.items():
            if (parties is None or v[0] in parties) and (de is None or v[1] == de) and test(i + 0.5, j + 0.5, k + 0.5):
                v[1] = coul

    def tache(self, c, r, coul, **kw):
        self.peindre(lambda x, y, z: ((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2 <= 1, coul, **kw)

    def devant(self, i, k, partie):
        js = [j for (a, j, c), v in self.c.items() if a == i and c == k and v[0] == partie]
        return min(js) if js else None

    def motif(self, partie, i0, k0, lignes, cle, relief=0):
        """Dessin en pixels plaqué sur la face avant : i0 = colonne de gauche, k0 = rangée du haut."""
        cases = []
        for r, ligne in enumerate(lignes):
            for n, ch in enumerate(ligne):
                if ch != ".":
                    cases.append((i0 + n, k0 - r, cle[ch], self.devant(i0 + n, k0 - r, partie)))
        # les yeux restent plats : même profondeur pour tout le dessin, comblée jusqu'à la surface
        js = [c[3] for c in cases if c[3] is not None]
        if not js:
            return
        plan = sorted(js)[len(js) // 4] - relief
        for i, k, coul, j in cases:
            for y in range(plan, (j if j is not None else plan) + 1):
                self.c[i, y, k] = [partie, coul]
            for y in range(plan - 6, plan):
                if self.c.get((i, y, k), [None])[0] == partie:
                    del self.c[i, y, k]

    def moucheter(self):
        for (i, j, k), v in self.c.items():
            if v[1] in COUL and v[1] not in LISSES:
                h = hasard(i // 2, (j + 1) // 2, (k + (i // 2)) // 2)
                v[1] += "-" if h < 17 else "+" if h < 27 else ""


# ------------------------------------------------------------------ maillage
def maillage(cases):
    """cases {(i,j,k): couleur} -> quadrilatères fusionnés des faces visibles [(4 coins, couleur)]."""
    quads = []
    for axe in range(3):
        u, v = (axe + 1) % 3, (axe + 2) % 3
        for sens in (1, -1):
            tranches = {}
            for c, coul in cases.items():
                n = list(c)
                n[axe] += sens
                if tuple(n) not in cases:
                    tranches.setdefault(c[axe], {})[c[u], c[v]] = coul
            for d, faces in tranches.items():
                for cle in sorted(faces):
                    if cle not in faces:
                        continue
                    a, b = cle
                    coul, w, h = faces[cle], 1, 1
                    while faces.get((a + w, b)) == coul:
                        w += 1
                    while all(faces.get((a + n, b + h)) == coul for n in range(w)):
                        h += 1
                    for x in range(w):
                        for y in range(h):
                            del faces[a + x, b + y]
                    coins = []
                    for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                        p = [0, 0, 0]
                        p[axe], p[u], p[v] = d + (sens > 0), a + du, b + dv
                        coins.append(p)
                    quads.append((coins if sens > 0 else coins[::-1], coul))
    return quads


def materiau_palette():
    cote = 128
    img = bpy.data.images.get("VoxPalette")
    if not img:
        img = bpy.data.images.new("VoxPalette", cote, cote, alpha=True)
    px = np.ones((cote, cote, 4), np.float32)
    for n, rgb in enumerate(TONS.values()):
        x, y = n % 16 * 8, n // 16 * 8
        px[cote - y - 8:cote - y, x:x + 8, :3] = np.array(rgb) / 255
    img.pixels.foreach_set(px.ravel())
    img.pack()
    m = bpy.data.materials.get("VoxPalette") or bpy.data.materials.new("VoxPalette")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.get("Palette") or nt.nodes.new("ShaderNodeTexImage")
    tex.name, tex.image, tex.interpolation = "Palette", img, "Closest"
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    return m, img


def materiau_apercu(img):
    """Ombrage « dessin animé » sans lumières (rendu léger) : teinte selon l'orientation de la face."""
    m = bpy.data.materials.get("VoxApercu") or bpy.data.materials.new("VoxApercu")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    geo, dot = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = Vector((-0.35, -0.55, 0.76)).normalized()
    rampe = nt.nodes.new("ShaderNodeMapRange")
    rampe.inputs[1].default_value, rampe.inputs[2].default_value = -0.3, 0.8
    rampe.inputs[3].default_value, rampe.inputs[4].default_value = 0.34, 1.08
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image, tex.interpolation = img, "Closest"
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "SCALE"
    em, out = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(geo.outputs["Normal"], dot.inputs[0])
    nt.links.new(dot.outputs["Value"], rampe.inputs[0])
    nt.links.new(tex.outputs["Color"], mul.inputs[0])
    nt.links.new(rampe.outputs[0], mul.inputs["Scale"])
    nt.links.new(mul.outputs[0], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


# ------------------------------------------------------------------ scène Zoo
def scene_zoo():
    sc = bpy.data.scenes.get("Zoo") or bpy.data.scenes.new("Zoo")
    vider(sc)
    return sc


def vider(sc):
    """N'enlève que les objets posés par les scripts du zoo (marqués « zoo ») et leurs données."""
    for ob in [o for o in sc.collection.objects if o.get("zoo")]:
        data = ob.data
        bpy.data.objects.remove(ob)
        if data and data.users == 0:
            for t, coll in ((bpy.types.Mesh, bpy.data.meshes), (bpy.types.Camera, bpy.data.cameras), (bpy.types.Light, bpy.data.lights)):
                if isinstance(data, t):
                    coll.remove(data)
                    break


def poser(sc, nom, data, parent=None, loc=(0, 0, 0)):
    if nom in bpy.data.objects:
        raise RuntimeError(f"Un objet « {nom} » existe déjà, rien n'est écrasé")
    ob = bpy.data.objects.new(nom, data)
    ob["zoo"] = True
    sc.collection.objects.link(ob)
    ob.parent, ob.location = parent, loc
    return ob


def roblox(v):
    """Point Blender de construction -> repère du GLB / Roblox (face -Z, Y en haut)."""
    return [round(-v[0], 3) + 0.0, round(v[2], 3) + 0.0, round(v[1], 3) + 0.0]


def pivot_auto(nom, lo, hi):
    c = (lo + hi) / 2
    if nom.startswith("patte"):
        return Vector((c.x, c.y, hi.z))
    if nom.startswith(("aile", "pince")):
        return Vector((lo.x if c.x > 0 else hi.x, c.y, c.z + (hi.z - lo.z) * 0.15))
    if nom == "queue":
        return Vector((c.x, lo.y + 1.5, lo.z + min(3, (hi.z - lo.z) / 2)))
    if nom == "tete":
        return Vector((c.x, c.y + (hi.y - lo.y) * 0.15, lo.z + 2))
    return c


def construire_objets(sc, ident, vox, hauteur, mat):
    """Vox -> racine + un objet par partie, à l'échelle en studs, centré au sol, face -Y."""
    xs, ys, zs = zip(*vox.c)
    u = hauteur / (max(zs) + 1 - min(zs))  # studs par voxel
    origine = Vector((0, (min(ys) + max(ys) + 1) / 2, min(zs)))
    parties = {}
    for c, (p, coul) in vox.c.items():
        parties.setdefault(p, {})[c] = coul
    racine = poser(sc, ident, None)
    infos, objets = {}, []
    for nom, cases in parties.items():
        quads = maillage(cases)
        lo = Vector([min(c[n] for c in cases) for n in range(3)])
        hi = Vector([max(c[n] for c in cases) + 1 for n in range(3)])
        pivot = (pivot_auto(nom, lo, hi) - origine) * u
        verts, faces, uvs, index = [], [], [], {}
        for coins, coul in quads:
            f = []
            for p in coins:
                p = tuple(p)
                if p not in index:
                    index[p] = len(verts)
                    verts.append((Vector(p) - origine) * u - pivot)
                f.append(index[p])
            faces.append(f)
            n = NOMS.index(coul)
            uvs.extend([((n % 16 + 0.5) / 16, 1 - (n // 16 + 0.5) / 16)] * 4)
        nomo = nom if nom.startswith("oeuf") else f"{ident}_{nom}"
        me = bpy.data.meshes.new(nomo)
        me.from_pydata(verts, [], faces)
        couche = me.uv_layers.new(name="UVMap")
        for i, uv in enumerate(uvs):
            couche.data[i].uv = uv
        me.materials.append(mat)
        objets.append(poser(sc, nomo, me, racine, pivot))
        tris = len(faces) * 2
        assert tris < 20000, (nomo, tris)
        taille = (hi - lo) * u
        centre = ((lo + hi) / 2 - origine) * u
        infos[nomo] = dict(taille=[round(taille.x, 3), round(taille.z, 3), round(taille.y, 3)],
                           centre=roblox(centre), pivot=roblox(pivot), triangles=tris)
    return racine, objets, infos


def exporter(sc, racine, objets, chemin):
    """Retourne le modèle de 180° (face +Y Blender = -Z dans le GLB), exporte, puis le remet."""
    avant = bpy.context.window.scene
    bpy.context.window.scene = sc
    memoire = [(o, o.location.copy()) for o in objets]
    try:
        for o, loc in memoire:
            o.location = (-loc.x, -loc.y, loc.z)
            for v in o.data.vertices:
                v.co.x, v.co.y = -v.co.x, -v.co.y
        for o in sc.collection.objects:
            o.select_set(o == racine or o in objets)
        bpy.ops.export_scene.gltf(filepath=str(chemin), export_format="GLB", use_selection=True,
                                  use_active_scene=True, export_yup=True, export_animations=False)
        for o, loc in memoire:
            o.location = loc
            for v in o.data.vertices:
                v.co.x, v.co.y = -v.co.x, -v.co.y
    finally:
        bpy.context.window.scene = avant


def photo(sc, objets, chemin, res=420, angle=30, elev=0.34, marge=1.12):
    """Rendu orthographique 3/4 face, fond transparent, cadré sur les objets."""
    a = math.radians(angle)
    direction = Vector((math.sin(a), -math.cos(a), elev)).normalized()
    quat = direction.to_track_quat("Z", "Y")
    inv = quat.to_matrix().inverted()
    pts = [inv @ (o.location + s.co) for o in objets for s in o.data.vertices]
    lo = Vector([min(p[n] for p in pts) for n in range(3)])
    hi = Vector([max(p[n] for p in pts) for n in range(3)])
    cam = bpy.data.cameras.new("VoxCam")
    cam.type, cam.ortho_scale = "ORTHO", max(hi.x - lo.x, hi.y - lo.y) * marge
    co = poser(sc, "VoxCam", cam, loc=quat.to_matrix() @ Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z + 50)))
    co.rotation_euler = quat.to_euler()
    sc.camera = co
    r = sc.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x = r.resolution_y = res
    r.resolution_percentage, r.film_transparent = 100, True
    r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
    r.filepath = str(chemin)
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 16
    bpy.ops.render.render(write_still=True, scene=sc.name)
    bpy.data.objects.remove(co)
    bpy.data.cameras.remove(cam)


def lire(chemin):
    img = bpy.data.images.load(str(chemin))
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(h, w, 4)


def ecrire(a, chemin):
    h, w = a.shape[:2]
    img = bpy.data.images.new("vox_tmp", w, h, alpha=True)
    img.pixels.foreach_set(a.astype(np.float32).ravel())
    img.filepath_raw, img.file_format = str(chemin), "PNG"
    img.save()
    bpy.data.images.remove(img)


# ------------------------------------------------------------------ programme
def charger():
    p = pathlib.Path(__file__).resolve().parent / "voxel_especes.py"
    g = {}
    exec(compile(p.read_text(encoding="utf-8"), str(p), "exec"), g)
    return g


def faire(lesquels=None, vignettes=None, oeufs=True, exporte=True):
    """Construit, exporte et photographie les espèces demandées, une à la fois."""
    e = charger()
    VOXEL.mkdir(parents=True, exist_ok=True)
    vignettes = pathlib.Path(vignettes)
    vignettes.mkdir(parents=True, exist_ok=True)
    fichier = VOXEL / "pivots.json"
    tout = json.loads(fichier.read_text(encoding="utf-8")) if fichier.exists() else {}
    bilan = {}
    for ident in lesquels or list(e["ESPECES"]):
        for egg in ((False, True) if oeufs else (False,)):
            nom = f"oeuf_{ident}" if egg else ident
            sc = scene_zoo()
            mat, img = materiau_palette()
            vox = Vox()
            (e["OEUFS"] if egg else e["ESPECES"])[ident](vox)
            vox.moucheter()
            hauteur = e["HAUTEUR_OEUF" if egg else "HAUTEUR"][ident]
            racine, objets, infos = construire_objets(sc, nom, vox, hauteur, mat)
            if exporte:
                exporter(sc, racine, objets, VOXEL / f"{nom}.glb")
            apercu = materiau_apercu(img)
            for o in objets:
                o.data.materials[0] = apercu
            photo(sc, objets, vignettes / f"{nom}.png")
            tout[nom] = dict(parties=infos, triangles=sum(i["triangles"] for i in infos.values()), voxels=len(vox.c))
            bilan[nom] = (tout[nom]["triangles"], max(i["triangles"] for i in infos.values()))
            vider(sc)
    ordre = [*e["ESPECES"], *(f"oeuf_{n}" for n in e["ESPECES"])]
    doc = {"_conventions": "Studs. Repère GLB/Roblox : face vers -Z, Y en haut, gauche de l'animal = -X. Origine au sol, "
                           "au centre du modèle. taille = Size du MeshPart (X, Y, Z) ; centre = position de sa boîte ; "
                           "pivot = articulation (origine de l'objet dans le GLB)."}
    doc.update({k: tout[k] for k in ordre if k in tout})
    doc.update({k: v for k, v in tout.items() if k not in doc})  # garde les espèces des autres scripts
    fichier.write_text(json.dumps(doc, indent=1, ensure_ascii=False), encoding="utf-8")
    return bilan


def planche(vignettes):
    """5 colonnes : animaux monde 1, monde 2, puis leurs œufs."""
    e = charger()
    ids = list(e["ESPECES"])
    noms = ids + [f"oeuf_{n}" for n in ids]
    t = 420
    fond = np.empty((4 * t, 5 * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for n, nom in enumerate(noms):
        a = lire(pathlib.Path(vignettes) / f"{nom}.png")
        y, x = (3 - n // 5) * t, n % 5 * t
        al = a[..., 3:4]
        fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    ecrire(fond, ASSETS / "apercu_voxel.png")
