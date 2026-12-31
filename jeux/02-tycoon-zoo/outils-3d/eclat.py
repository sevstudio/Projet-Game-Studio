"""
Rôle    : l'éclat derrière les grandes annonces (rebirth, chance à vie) : une animation de 16 images où des
          blocs à plots jaillissent du centre en rayons, avec une onde de cubes. Quatre planches 1024×1024
          (assets/eclat/eclat<1-4>.png), quatre images de 512 chacune, dans l'ordre de lecture.
          Tout est blanc et gris : le jeu teinte avec ImageColor3 (client/Boutiques).
          Usage (Blender) : g = {"__file__": p}; exec(open(p, encoding="utf-8").read(), g); g["eclat"](dossier_temp, range(16)),
          puis g["planches"](dossier_temp). Travaille dans la scène « Zoo » seulement.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-31
"""
import math, pathlib
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

I = {"__file__": str(pathlib.Path(__file__).resolve().parent / "icones.py")}
exec(compile(pathlib.Path(I["__file__"]).read_text(encoding="utf-8"), I["__file__"], "exec"), I)
V, SORTIE = I["V"], I["V"]["ASSETS"] / "eclat"
IMAGES, COTE, CHAMP = 16, 1024, 23.6  # CHAMP : largeur vue, en unités Blender
BLANC, CLAIR, GRIS, FONCE = (255, 255, 255), (232, 232, 232), (168, 168, 168), (146, 146, 146)
RAYONS = 14  # sept longs, sept courts


def sortie(t, duree, exces=1.9):
    """0 → 1 en dépassant un peu (« back »)."""
    k = min(max(t / duree, 0), 1) - 1
    return 1 + (exces + 1) * k ** 3 + exces * k * k


def bloc(sc, nom, l, L, rgb, plots=1):
    """Brique de l × L vue de dessus, avec ses plots en file le long de y."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((l, L, 1, 1)))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.13, segments=1, affect="EDGES")
    for i in range(plots):
        x = (i - (plots - 1) / 2) * l / plots
        p = bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((x, 0, 0.6)) @ Matrix.Diagonal((0.52, 0.52, 0.4, 1)))
        bmesh.ops.bevel(bm, geom=list({e for v in p["verts"] for e in v.link_edges}), offset=0.1, segments=1, affect="EDGES")
    bm.normal_update()
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(I["mat"](rgb))
    return V["poser"](sc, nom, me)


def construire(sc):
    """Rend les couches (du fond vers l'avant) : [(objet, place(t) → (rayon, angle, tour, échelle))]."""
    onde, courts, longs, coeur = [], [], [], []

    def rayon(couche, a, n, pointe, tons, depart):
        """n briques : chacune remplit sa part du cercle, sauf les dernières, qui font la pointe de l'étoile."""
        for k in range(n):
            r = 3 + 1.3 * k
            l = 2 * r * math.tan(math.pi / RAYONS) * pointe.get(n - 1 - k, 1.04)
            ob = bloc(sc, f"ecl{a:.0f}_{k}", l, 1.28, tons[k % 2], max(1, round(l / 1.15)))

            def place(t, r=r, k=k):
                s = sortie(t - depart - 0.045 * k, 0.4, 1.4)
                return r * s, a, 0, max(0.0, min(1.0, s))
            couche.append((ob, place))

    for i in range(RAYONS):  # un nombre impair de pointes : six faisaient un flocon de neige
        a = i * 360 / RAYONS
        if i % 2 == 0:
            rayon(longs, a, 6, {0: 0.26, 1: 0.62}, (BLANC, CLAIR), 0.05)
        else:
            rayon(courts, a, 5, {0: 0.36, 1: 0.8}, (GRIS, FONCE), 0.14)
    for i in range(14):  # l'onde part du centre, tourne sur elle-même et s'efface avant le bord
        ob = bloc(sc, f"onde{i}", 1.0, 1.0, BLANC)

        def place(t, i=i):
            k = min(max((t - 0.1) / 0.75, 0), 1)
            return 2 + 8.2 * (1 - (1 - k) ** 2), i * 360 / 14 + 360 / 28, 200 * k, 0 if k in (0, 1) else 1.1 * (1 - k) ** 0.6
        onde.append((ob, place))
    for x in range(-3, 4):  # disque en blocs, sous l'icône
        for y in range(-3, 4):
            if math.hypot(x, y) < 3.3:
                ob = bloc(sc, f"coeur{x}_{y}", 1.0, 1.0, BLANC if (x + y) % 2 else CLAIR)

                def place(t, x=x, y=y):
                    s = sortie(t + 0.07, 0.3, 2.6)
                    return math.hypot(x, y) * s, math.degrees(math.atan2(y, x)) - 90, None, s
                coeur.append((ob, place))
    return [courts, longs, onde, coeur]


def eclat(temp, images):
    temp = pathlib.Path(temp)
    temp.mkdir(parents=True, exist_ok=True)
    sc = V["scene_zoo"]()
    couches = construire(sc)
    cam = bpy.data.cameras.new("EclatCam")
    cam.type, cam.ortho_scale = "ORTHO", CHAMP
    sc.camera = V["poser"](sc, "EclatCam", cam, loc=(0, 0, 30))
    r = sc.render
    r.engine, r.film_transparent = "BLENDER_EEVEE", True
    r.resolution_x = r.resolution_y = COTE
    r.resolution_percentage = 100
    r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 8
    noir = np.array((0.06, 0.04, 0.10), np.float32)
    for n in images:
        t = n / (IMAGES - 1)
        for c in couches:
            for ob, place in c:
                d, a, tour, s = place(t)
                a = math.radians(a)
                ob.location = (-math.sin(a) * d, math.cos(a) * d, 0)
                ob.rotation_euler = (0, 0, 0 if tour is None else a + math.radians(tour))
                ob.scale = (max(s, 0.001),) * 3
                ob["cache"] = s < 0.03
        final, silhouette = np.zeros((COTE, COTE, 4), np.float32), np.zeros((COTE, COTE), np.float32)
        for c in couches:
            for d in couches:
                for ob, _ in d:
                    ob.hide_render = d is not c or ob["cache"]
            r.filepath = str(temp / "couche.png")
            bpy.ops.render.render(write_still=True, scene=sc.name)
            img = V["lire"](r.filepath)
            silhouette = np.maximum(silhouette, img[..., 3])
            I["dessus"](final, noir, I["dilater"](img[..., 3], 5))
            I["dessus"](final, img[..., :3], img[..., 3])
        fond = np.zeros_like(final)
        fond[..., :3], fond[..., 3] = noir, I["dilater"](silhouette, 11)
        I["dessus"](fond, final[..., :3], final[..., 3])
        gros = fond.reshape(512, 2, 512, 2, 4)
        al = gros[..., 3:].mean((1, 3))
        rgb = (gros[..., :3] * gros[..., 3:]).mean((1, 3)) / np.maximum(al, 1e-6)
        assert np.concatenate([al[0], al[-1], al[:, 0], al[:, -1]]).max() < 0.01, ("éclat coupé par le bord", n)
        np.save(temp / f"image{n}.npy", np.concatenate([rgb, al], axis=2))
    V["vider"](sc)


def planches(temp):
    temp = pathlib.Path(temp)
    SORTIE.mkdir(parents=True, exist_ok=True)
    for p in range(IMAGES // 4):
        a = np.zeros((1024, 1024, 4), np.float32)
        for k in range(4):  # la ligne 0 d'une image Blender est en bas
            y, x = (1 - k // 2) * 512, k % 2 * 512
            a[y:y + 512, x:x + 512] = np.load(temp / f"image{p * 4 + k}.npy")
        V["ecrire"](a, SORTIE / f"eclat{p + 1}.png")
    vue = np.zeros((2048, 2048, 4), np.float32)  # contrôle : les 16 images teintées, sur fond sombre
    vue[:] = (0.12, 0.12, 0.2, 1)
    for n in range(IMAGES):
        i = np.load(temp / f"image{n}.npy")
        y, x = (3 - n // 4) * 512, n % 4 * 512
        I["dessus"](vue[y:y + 512, x:x + 512], i[..., :3] * np.array((0.72, 0.42, 1), np.float32), i[..., 3])
    V["ecrire"](vue, temp / "controle.png")
