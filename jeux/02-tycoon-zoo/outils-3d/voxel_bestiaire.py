"""
Rôle    : les 194 nouvelles espèces de shared/Especes.luau en voxels -> assets/bestiaire1.glb, bestiaire2.glb…
          (moins de 19 Mo chacun), assets/bestiaire.json (tailles, triangles, pack) et les planches
          assets/apercu_bestiaire_<n>.png. Les œufs : voxel_bestiaire_oeufs.py -> assets/bestiaire_oeufs.glb.
          Réutilise voxel.py (grille, maillage), voxel_especes.py et voxel_nouveaux.py (outils, palette).
          Usage, dans un Blender à part (aucune fenêtre, aucun .blend) :
            blender --background --factory-startup --python voxel_bestiaire.py -- photos <dossier> [ids ou zones 1-10]
            blender --background --factory-startup --python voxel_bestiaire.py -- packs <dossier>
          Repères et conventions : ceux de voxel.py (parties <id>_corps, _tete, _patte1..4, _aileG/D, _queue).
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import json, pathlib, re, sys, traceback
import bpy
import numpy as np
from mathutils import Matrix

ICI = pathlib.Path(__file__).resolve().parent
N = {"__file__": str(ICI / "voxel_nouveaux.py")}
exec(compile((ICI / "voxel_nouveaux.py").read_text(encoding="utf-8"), N["__file__"], "exec"), N)
V, E = N["V"], N["E"]
ASSETS = V["ASSETS"]
SCENE = "Bestiaire"

# à la suite de la palette existante (les index des anciennes couleurs ne bougent pas) ; 85 couleurs au plus
NEUVES = {
    "gris": (150, 150, 164), "grisc": (208, 210, 220), "grisf": (92, 94, 110), "chocolat": (122, 72, 44), "caramel": (200, 130, 70),
    "sable": (238, 202, 138), "peche": (255, 190, 140), "rosec": (255, 200, 222), "rosef": (206, 58, 128), "corail": (255, 108, 92),
    "olive": (132, 142, 50), "olivef": (80, 92, 38), "mousse": (108, 164, 58), "menthe": (164, 242, 204), "emeraude": (18, 170, 98),
    "acier": (122, 142, 172), "acierf": (68, 82, 112), "cuivre": (206, 114, 62), "rouille": (166, 74, 40), "glace": (176, 224, 255),
    "glacef": (92, 158, 228), "argent": (216, 224, 236), "brunc": (156, 102, 64), "brunf": (56, 34, 32), "lavande": (184, 164, 255),
    "prune": (112, 40, 92), "lime": (184, 232, 60), "neonrose": (255, 56, 160), "ambre": (255, 160, 24),
    "marbre": (238, 232, 222), "beurre": (255, 226, 132), "paon": (18, 112, 172), "os": (242, 228, 198), "ardoise": (60, 68, 92),
    "aqua": (110, 234, 234), "indigo": (62, 50, 172),
}
for _n, _c in NEUVES.items():
    assert _n not in V["COUL"], _n
    V["COUL"][_n] = _c
    for _s, _t in (("", _c), ("-", tuple(int(x * 0.86) for x in _c)), ("+", tuple(int(x + (255 - x) * 0.22) for x in _c))):
        V["TONS"][_n + _s] = _t
        V["NOMS"].append(_n + _s)
V["LISSES"] |= {"neonrose"}
assert len(V["NOMS"]) <= 256


def lire_fichier(nom, **extra):
    g = dict(N=N, V=V, E=E) | {k: E[k] for k in ("oeil", "joues", "chaine", "anneau", "couronne", "pattes", "coquille", "bande")}
    g |= {k: N[k] for k in ("etoile", "aureole", "rayons", "cristal", "semer")} | extra
    exec(compile((ICI / nom).read_text(encoding="utf-8"), str(ICI / nom), "exec"), g)
    return g


C = lire_fichier("voxel_bestiaire_corps.py")
FORMES = {**E["ESPECES"], **{i: N[i] for i in N["IDS"]}}  # les 16 anciennes : aperçus seulement, déjà dans tous_voxel et nouveaux_voxel
for _f in ("voxel_bestiaire_terre.py", "voxel_bestiaire_ciel.py", "voxel_bestiaire_mythes.py"):
    if (ICI / _f).exists():
        _g = lire_fichier(_f, **{k: x for k, x in C.items() if not k.startswith("_") and k not in ("N", "V", "E")})
        FORMES.update(_g["ESPECES"])
        C.update({k: x for k, x in _g.items() if callable(x) and k not in _g["ESPECES"]})  # outils partagés avec le fichier suivant

# Source unique des hauteurs et des zones : Especes.luau
_texte = (ICI.parent / "src/shared/Especes.luau").read_text(encoding="utf-8")
LISTE = []
for _z, _ligne in enumerate(re.findall(r"^\t\{ (\{ \".*?\} )\}", _texte, re.M), 1):
    for _r, (_i, _nom, _h, _a) in enumerate(re.findall(r'\{ "(\w+)", "([^"]+)", ([\d.]+), "(\w+)" \}', _ligne), 1):
        LISTE.append((_i, _nom, _z, _r, float(_h)))
assert len(LISTE) == 210, len(LISTE)
ANCIENNES = {*E["ORDRE"], *N["IDS"]}


def scene():
    sc = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    V["vider"](sc)
    bpy.context.window.scene = sc
    return sc


def construire(sc, ident, haut, mat):
    vox = V["Vox"]()
    FORMES[ident](vox)
    # seuls les tons de base sont mouchetés : les formes peuvent déjà avoir choisi un ton (« or- »)
    vox.moucheter()
    faux = {c[1] for c in vox.c.values()} - V["TONS"].keys()  # une couleur None ferait boucler maillage()
    assert not faux, (ident, faux)
    return vox, *V["construire_objets"](sc, ident, vox, haut, mat)


def photos(dossier, choix=None, res=360):
    dossier = pathlib.Path(dossier)
    dossier.mkdir(parents=True, exist_ok=True)
    bilan = {}
    for ident, nom, zone, rang, haut in LISTE:
        if ident not in FORMES or (choix and not choix(ident, zone)):
            continue
        sc = scene()
        mat, img = V["materiau_palette"]()
        try:
            vox, racine, objets, infos = construire(sc, ident, haut, mat)
        except Exception:
            print("RATE", ident, traceback.format_exc()[-400:], flush=True)
            continue
        apercu = V["materiau_apercu"](img)
        for o in objets:
            o.data.materials[0] = apercu
        V["photo"](sc, objets, dossier / f"{ident}.png", res=res)
        xs, ys, zs = zip(*vox.c)
        u = haut / (max(zs) + 1 - min(zs))
        bilan[ident] = dict(tris=sum(i["triangles"] for i in infos.values()), parties=len(objets), h=max(zs) - min(zs) + 1,
                            studs=[round((max(a) - min(a) + 1) * u, 1) for a in (xs, ys, zs)])
        print("BILAN", ident, json.dumps(bilan[ident]), flush=True)
    return bilan


def planche(dossier, chemin, choix, colonnes=6, t=360):
    """Une planche : trois espèces par zone, dans l'ordre."""
    ids = [e[0] for e in LISTE if choix(e[0], e[2]) and (pathlib.Path(dossier) / f"{e[0]}.png").exists()]
    lignes = -(-len(ids) // colonnes)
    fond = np.empty((lignes * t, colonnes * t, 4), np.float32)
    fond[:] = (0.50, 0.55, 0.65, 1)
    for n, ident in enumerate(ids):
        a = V["lire"](pathlib.Path(dossier) / f"{ident}.png")
        y, x = (lignes - 1 - n // colonnes) * t, n % colonnes * t
        al = a[..., 3:4]
        fond[y:y + t, x:x + t, :3] = a[..., :3] * al + fond[y:y + t, x:x + t, :3] * (1 - al)
    V["ecrire"](fond, chemin)


def packs(limite=17.5e6):
    """Remplit les GLB l'un après l'autre ; un modèle ne coûte que ~75 octets par triangle."""
    groupes, courant, poids = [], [], 0
    infos_json = {}
    for ident, nom, zone, rang, haut in LISTE:
        if ident in ANCIENNES:
            continue
        sc = scene()
        mat, _ = V["materiau_palette"]()
        vox, racine, objets, infos = construire(sc, ident, haut, mat)
        tris = sum(i["triangles"] for i in infos.values())
        octets = tris * 78 + 4000
        if poids + octets > limite:
            groupes.append(courant)
            courant, poids = [], 0
        courant.append((ident, haut))
        poids += octets
        infos_json[ident] = dict(nom=nom, zone=zone, rang=rang, triangles=tris, parties=infos)
    groupes.append(courant)
    for n, groupe in enumerate(groupes, 1):
        sc = scene()
        mat, _ = V["materiau_palette"]()
        for k, (ident, haut) in enumerate(groupe):
            _, racine, objets, _ = construire(sc, ident, haut, mat)
            for o in objets:  # demi-tour, comme voxel.exporter
                o.location = (-o.location.x, -o.location.y, o.location.z)
                o.data.transform(Matrix.Diagonal((-1, -1, 1, 1)))
            racine.location = (k % 8 * 30, k // 8 * 30, 0)
            infos_json[ident]["pack"] = f"bestiaire{n}.glb"
        exporter(sc, ASSETS / f"bestiaire{n}.glb")
    (ASSETS / "bestiaire.json").write_text(json.dumps(infos_json, indent=1, ensure_ascii=False), encoding="utf-8")


def exporter(sc, chemin):
    for o in sc.collection.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(chemin), export_format="GLB", use_selection=True, use_active_scene=True, export_yup=True, export_animations=False)
    print("PACK", chemin.name, round(chemin.stat().st_size / 1e6, 2), "Mo", flush=True)


def selection(mots):
    if not mots:
        return lambda i, z: True
    plages = [tuple(map(int, m.split("-"))) for m in mots if re.fullmatch(r"\d+-\d+", m)]
    return lambda i, z: i in mots or any(a <= z <= b for a, b in plages)


if __name__ == "__main__" and "--" in sys.argv:
    quoi, dossier, *mots = sys.argv[sys.argv.index("--") + 1:]
    if quoi == "photos":
        photos(dossier, selection(mots))
    elif quoi == "planche":
        planche(dossier, pathlib.Path(mots[0]), selection(mots[1:]))
    elif quoi == "packs":
        packs()
