"""
Rôle    : meshes voxel du décor -> assets/decor_pack<n>.glb, assets/apercu_decor*.png et src/shared/DecorMesures.luau.
          Les plans sont dans src/shared/DecorModeles.luau (blocs) et DecorRecettes.luau (couleurs, places) : ce script
          les affine (toits et tours en pente douce, vrais ronds, feuillages et nuages arrondis, roche taillée, pales
          vrillées, lignes « fin » en plus). Néon et transparence restent des blocs en jeu (shared/Blocs).
          Usage : blender -b --factory-startup -P voxel_decor.py -- <dossier des essais> [tout | id id…]
          « tout » écrit les packs et les mesures ; des id (p_moulin, z1_repere…) ne font que leur image de contrôle.
          Blender séparé, en arrière-plan : la fenêtre ouverte n'est pas touchée, aucun .blend n'est enregistré.
          Repère du GLB = celui des modèles : face vers +Z, Y en haut, origine au sol.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math, pathlib, re, sys
import numpy as np

ICI = pathlib.Path(__file__).resolve().parent
SHARED = ICI.parent / "src" / "shared"
ASSETS = ICI.parent / "assets"

# côté : nombre de voxels sur la plus grande dimension ; triangles : plafond (le voxel grossit jusqu'à y tenir)
BUDGETS = {"r": (30, 1300), "f": (42, 2800), "repere": (64, 6500), "place": (54, 6000), "p_boutique": (96, 13000), "p_nuageBas": (26, 1400)}
PACK_MAX = 15e6  # octets estimés par pack (limite de l'importateur : 20 Mo)
OCTETS_PAR_QUAD = 4 * 32 + 6 * 4


# ------------------------------------------------------------------ lecture des tables Luau
class Luau:
    """Lit le « return { … } » d'un fichier de données : nombres, textes, noms, rgb(), tables."""
    JETON = re.compile(r'\s+|--[^\n]*|(?P<n>-?\d+\.?\d*)|"(?P<s>[^"]*)"|(?P<i>[A-Za-z_]\w*)|(?P<p>[{}(),=])')

    def __init__(self, chemin):
        texte = chemin.read_text(encoding="utf-8")
        texte = re.sub(r"--\[\[.*?\]\]", "", texte, flags=re.S)
        texte = texte[re.search(r"^return ", texte, flags=re.M).end():]
        self.j, i = [], 0
        while i < len(texte):
            m = self.JETON.match(texte, i)
            assert m, (chemin.name, texte[i:i + 60])
            i = m.end()
            if m.lastgroup:
                self.j.append((m.lastgroup, m[m.lastgroup]))
        self.k = 0

    def pris(self):
        self.k += 1
        return self.j[self.k - 1]

    def valeur(self):
        g, t = self.pris()
        if g == "n":
            return float(t)
        if g == "s":
            return t
        if g == "i":
            if t == "rgb":
                self.k += 1
                c = []
                while self.j[self.k][1] != ")":
                    g, t = self.pris()
                    if g == "n":
                        c.append(float(t) / 255)
                self.k += 1
                return tuple(c)
            return t == "true"
        assert t == "{", (g, t)
        liste, champs = [], {}
        while self.j[self.k][1] != "}":
            if self.j[self.k][0] == "i" and self.j[self.k + 1][1] == "=":
                nom = self.pris()[1]
                self.k += 1
                champs[nom] = self.valeur()
            else:
                liste.append(self.valeur())
            if self.j[self.k][1] == ",":
                self.k += 1
        self.k += 1
        champs.update(enumerate(liste, 1))
        return champs


def rangs(t):
    return [t[i] for i in range(1, 1 + sum(isinstance(k, int) for k in t))]


def palette_voxel():
    texte = (SHARED / "Voxel.luau").read_text(encoding="utf-8")
    bloc = texte[texte.index("Voxel.C = {"):]
    bloc = bloc[:bloc.index("\n}")]
    return {m[1]: tuple(int(x) / 255 for x in m[2].split(",")) for m in re.finditer(r"(\w+) = rgb\(([^)]*)\)", bloc)}


C = palette_voxel()
MODELES = Luau(SHARED / "DecorModeles.luau").valeur()
RECETTES = Luau(SHARED / "DecorRecettes.luau").valeur()
ZONES = [dict(couleur=tuple(int(x) / 255 for x in m.split(","))) for m in
         re.findall(r"couleur = rgb\(([^)]*)\)", (SHARED / "Zones.luau").read_text(encoding="utf-8"))]


def melange(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def couleur(c, zone, e):
    """Même règle que Blocs.couleur."""
    if isinstance(c, tuple):
        return c
    signe = c[-1] if c[-1] in "+-" else ""
    nom = c[:-1] if signe else c
    if nom in ("a", "b", "c"):
        base = e["abc".index(nom) + 2]
    else:
        base = zone.get(nom) or C[nom]
    base = couleur(base, zone, None)
    return melange(base, (1, 1, 1) if signe == "+" else (0, 0, 0), 0.25) if signe else base


# ------------------------------------------------------------------ des lignes aux solides
FEUILLAGES = {"arbre", "pommier", "arbreGeant", "baobab", "acacia", "buisson", "cerisierPot", "racines", "ile", "P_chene", "P_cerisier",
              "R_cabaneArbre", "R_baobab", "R_mangrove", "R_ileCascade"}
TRONCS = {C["bois"], C["boisFonce"]}
NUAGES = {"nuageBas", "grosNuage", "nuageOrage"}
ROCHES = {"rocher", "mesa", "iceberg", "montVolcan", "recif", "stalagmite", "pierreDressee", "asteroide", "grosAsteroide", "tourGlace", "ile",
          "R_pic", "R_volcan", "R_arcRoche", "R_grotte", "R_comete", "R_foreuse", "R_ileCascade", "R_aurore", "R_corail"}
FLOTTANTS = {"asteroide", "grosAsteroide", "petitePlanete", "ile", "dirigeable", "module", "ailettes", "montgolfiere", "immeubleInverse",
             "quai", "soucoupe", "nuageOrage", "nuageBas", "grosNuage"}


def rot(rx, ry, rz):
    """CFrame.Angles(rx, ry, rz) de Roblox : Rx · Ry · Rz."""
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    return (np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
            @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]))


def solides(nom, zone, e):
    """Même calcul que `parcourir` de shared/Blocs.luau : changer les deux ensemble.
    Rend [{partie, c centre, t taille, R rotation, coul, genre, pile}]."""
    liste = []
    for l in rangs(MODELES[nom]):
        if l.get("neon") or l.get("t"):
            continue
        x, y, z, *t = (l[i] for i in range(1, 7))
        t = np.array(t)
        coul = couleur(l[7], zone, e)
        anime = l.get("anime")
        partie = {"Tourne": "pales", "Flotte": "flotte"}.get(anime, "corps")
        genre = "rond" if l.get("rond") else "boule" if l.get("boule") else "bloc"
        lettre = l[7].rstrip("+-") if isinstance(l[7], str) else ""
        if genre == "bloc" and not l.get("r") and min(t) > 1.5:
            if nom in FEUILLAGES and coul not in TRONCS and coul[1] + coul[0] > 0.5 and lettre in ("b", "c", "feuille", "feuilleClaire", "herbeFonce", "cerisier", "rose") \
                    and not (nom == "ile" and lettre == "b"):
                genre = "touffe"
            elif nom in NUAGES:
                genre = "nuage"
            elif nom in ROCHES:
                genre = "roche"
        elif genre == "bloc" and nom in ROCHES and l.get("r") and min(t) > 1.5:
            genre = "roche"

        def ajoute(c, taille, R=None, **plus):
            liste.append(dict(partie=partie, c=np.array(c, float), t=np.array(taille, float), R=R, coul=coul, genre=genre, **plus))

        if "arc" in l:
            rayon, n, a0, a1 = rangs(l["arc"])
            n = int(n)
            pas = (a1 - a0) / (n if a1 - a0 == 360 else max(1, n - 1))
            for i in range(n):
                a = math.radians(a0 + pas * i)
                dx, dy = rayon * math.cos(a), rayon * math.sin(a)
                if l.get("plan") == "h":
                    ajoute((x + dx, y + t[1] / 2, z + dy), t, rot(0, math.pi / 2 - a, 0))
                elif partie == "pales" and n == 3 and t[1] > 12:
                    pale(ajoute, (x, y, z), rayon, t, a)
                else:
                    ajoute((x + dx, y + dy, z), t, rot(0, 0, a - math.pi / 2))
            continue
        pas, dt = (np.array(rangs(l.get(k, {1: 0., 2: 0., 3: 0.}))) for k in ("pas", "dt"))
        n, miroir = int(l.get("n", 1)), l.get("m", "")
        r = [math.radians(v) for v in rangs(l["r"])] if "r" in l else None
        # une pile de blocs qui rétrécissent (toit, tour, pyramide) devient une pente
        pile = n >= 3 and not r and pas[0] == 0 and abs(pas[1] - t[1]) < 0.01 and dt[1] == 0 and (dt != 0).any()
        for i in range(1 if pile else n):
            ti = t + dt * i
            p = np.array((x, y, z)) + pas * i
            p[1] += ti[1] / 2
            plus = {}
            if pile:
                plus = dict(pile=(t.copy(), dt / pas[1], pas[2] / pas[1], y))
                ti = np.array((t[0], pas[1] * n, t[2] + abs(pas[2]) * 2 * n))
                p[1] = y + ti[1] / 2
            for sx in (1, -1) if "x" in miroir else (1,):
                for sz in (1, -1) if "z" in miroir else (1,):
                    ajoute((p[0] * sx, p[1], p[2] * sz), ti, rot(r[0] * sz, r[1] * sx * sz, r[2] * sx) if r else None, **plus)
    for s in liste:  # un quart de tour reste dans la grille
        if s["R"] is not None and np.abs(s["R"] - np.round(s["R"])).max() < 1e-6:
            s["t"], s["R"] = np.abs(np.round(s["R"])) @ s["t"], None
    return liste


def pale(ajoute, axe, rayon, t, a):
    """Pale d'éolienne : tranches de plus en plus étroites et de moins en moins inclinées."""
    n, base = 12, rayon - t[1] / 2
    R = rot(0, 0, a - math.pi / 2)
    for i in range(n):
        f = i / (n - 1)
        l = t[0] * (1.35 - 0.8 * f) if i else t[0] * 0.8
        centre = np.array((-(l - t[0] * 0.6) / 2, base + (i + 0.5) * t[1] / n, 0))
        ajoute(np.array(axe) + R @ centre, (l, t[1] / n + 0.02, t[2] * (1.2 - 0.5 * f)), R @ rot(0, math.radians(24 * (1 - f) + 4), 0), net=True)


# ------------------------------------------------------------------ voxels
def hasard(i, j, k):
    h = (i.astype(np.int64) * 73856093) ^ (j.astype(np.int64) * 19349663) ^ (k.astype(np.int64) * 83492791)
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) % 1000) / 1000


def graduations(bords, u):
    """Bords exacts des blocs, puis intervalles découpés en cases d'environ u."""
    pts = []
    for b in sorted(bords):
        if not pts or b - pts[-1] > min(0.22 * u, 0.25):
            pts.append(b)
    sortie = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, round((b - a) / u))
        sortie += [a + (b - a) * (i + 1) / n for i in range(n)]
    return np.array(sortie)


class Teintes:
    """Couleurs d'un pack -> cases d'une image."""

    def __init__(self):
        self.index, self.liste = {}, []

    def __call__(self, c):
        c = tuple(min(255, max(0, round(v * 255))) for v in c)
        if c not in self.index:
            self.index[c] = len(self.liste)
            self.liste.append(c)
        return self.index[c]


def tons(c, teintes):
    sombre, clair = melange(c, (0, 0, 0), 0.11), melange(c, (1, 1, 1), 0.16)
    return np.array([teintes(c), teintes(sombre), teintes(clair)])


def voxeliser(liste, u, teintes):
    """-> (graduations x y z, grille de couleurs + 1 ; 0 = vide)"""
    bords = [[], [], []]
    for s in liste:
        if s["R"] is None:
            demi = s["t"] / 2
        else:
            demi = np.abs(s["R"]) @ s["t"] / 2
        for k in range(3):
            bords[k] += [s["c"][k] - demi[k], s["c"][k] + demi[k]]
    g = [graduations(b, u) for b in bords]
    m = [(a[1:] + a[:-1]) / 2 for a in g]
    grille = np.zeros([len(a) for a in m], np.int32)
    for s in liste:
        t, R = s["t"], s["R"]
        demi = (t if R is None else np.abs(R) @ t) / 2 + (0 if R is None else u)
        zone = [slice(*np.searchsorted(m[k], (s["c"][k] - demi[k], s["c"][k] + demi[k]))) for k in range(3)]
        for k in range(3):  # plus mince qu'une case : la case la plus proche
            if zone[k].start >= zone[k].stop:
                i = min(len(m[k]) - 1, int(np.abs(m[k] - s["c"][k]).argmin()))
                zone[k] = slice(i, i + 1)
        X, Y, Z = np.meshgrid(*(m[k][zone[k]] for k in range(3)), indexing="ij")
        x, y, z = X - s["c"][0], Y - s["c"][1], Z - s["c"][2]
        h = np.maximum(t / 2, 0.5 * u if R is not None else 0.01)
        if R is not None:
            x, y, z = (R[0, i] * x + R[1, i] * y + R[2, i] * z for i in range(3))
        case = max(2 * u, 0.6)
        ij = [np.floor(v / case + 0.01) for v in (X, Y, Z)]
        bruit = hasard(*ij)
        genre = s["genre"]
        if "pile" in s:
            t0, dt, glisse, bas = s["pile"]
            # demi-marche d'avance : la pente passe par le milieu des marches du plan
            haut = np.maximum(0, Y - bas - t0[1] / 2)
            hx, hz = np.maximum(0.3, t0[0] + dt[0] * haut) / 2, np.maximum(0.3, t0[2] + dt[2] * haut) / 2
            z = z - glisse * haut
            if genre == "rond":
                plein = np.abs(x / hx) ** 2.3 + np.abs(z / hz) ** 2.3 <= 1
            else:
                plein = (np.abs(x) <= hx + 1e-6) & (np.abs(z) <= hz + 1e-6)
        elif genre == "rond":
            plein = np.abs(x / h[0]) ** 2.3 + np.abs(z / h[2]) ** 2.3 <= 1
        elif genre == "boule":
            plein = (x / h[0]) ** 2 + (y / h[1]) ** 2 + (z / h[2]) ** 2 <= 1
        elif genre == "nuage":
            # plat dessous, bombé dessus
            plein = np.abs(x / h[0]) ** 2.6 + np.abs((y + h[1]) / (2 * h[1])) ** 2.6 + np.abs(z / h[2]) ** 2.6 <= 1
        elif genre == "touffe":
            plein = np.abs(x / h[0]) ** 3 + np.abs(y / h[1]) ** 3 + np.abs(z / h[2]) ** 3 <= 1.35 - 0.6 * bruit
        elif genre == "roche":
            plein = np.abs(x / h[0]) ** 7 + np.abs(y / h[1]) ** 9 + np.abs(z / h[2]) ** 7 <= 1.5 - 0.9 * bruit
        else:
            plein = (np.abs(x) <= h[0] + 1e-6) & (np.abs(y) <= h[1] + 1e-6) & (np.abs(z) <= h[2] + 1e-6)
            if 1 in plein.shape:
                plein[:] = True if R is None else plein
        if not plein.any() and R is None:
            plein[tuple(n // 2 for n in plein.shape)] = True
        trois = tons(s["coul"], teintes)
        ton = np.zeros(plein.shape, int)
        if min(t) > 1.2 and max(s["coul"]) - min(s["coul"]) > 0.02 or genre in ("roche", "touffe"):
            force = 1.6 if genre in ("roche", "touffe") else 1
            b2 = hasard(ij[2] + 7, ij[0], ij[1])
            ton[b2 < 0.09 * force] = 1
            ton[b2 > 1 - 0.06 * force] = 2
        if "pile" in s and genre == "bloc":  # rangées de tuiles
            ton[np.floor((Y - s["pile"][3]) / max(1.2, 2 * u)) % 2 == 1] = 1
        coin = grille[zone[0], zone[1], zone[2]]
        coin[plein] = trois[ton][plein] + 1
    return g, grille


def quads(g, grille, sol, vide=None):
    """Faces visibles fusionnées : [(4 coins, couleur)]. sol : les faces posées par terre sont omises.
    vide : voisinage déjà connu (grille + 1 case autour), pour un morceau d'un plus grand relief."""
    sortie = []
    vide = np.pad(grille, 1) == 0 if vide is None else vide
    for axe in range(3):
        u, v = (axe + 1) % 3, (axe + 2) % 3
        G = np.moveaxis(grille, (axe, u, v), (0, 1, 2))
        P = np.moveaxis(vide, (axe, u, v), (0, 1, 2))
        for sens in (1, -1):
            libre = P[2:, 1:-1, 1:-1] if sens > 0 else P[:-2, 1:-1, 1:-1]
            for d in range(G.shape[0]):
                if sol and axe == 1 and sens < 0 and d == 0:
                    continue
                F = np.where(libre[d], G[d], 0)
                pos = g[axe][d + (sens > 0)]
                for a, b in zip(*np.nonzero(F)):
                    c = F[a, b]
                    if c == 0:
                        continue
                    ligne = F[a:, b]
                    w = 1
                    while w < len(ligne) and ligne[w] == c:
                        w += 1
                    h = 1
                    while b + h < F.shape[1] and (F[a:a + w, b + h] == c).all():
                        h += 1
                    F[a:a + w, b:b + h] = 0
                    coins = []
                    for i, j in ((a, b), (a + w, b), (a + w, b + h), (a, b + h)):
                        p = [0, 0, 0]
                        p[axe], p[u], p[v] = pos, g[u][i], g[v][j]
                        coins.append(p)
                    sortie.append((coins if sens > 0 else coins[::-1], int(c) - 1))
    return sortie


def boite_nette(s, teintes):
    """Boîte tournée, posée telle quelle (pales inclinées)."""
    i = teintes(s["coul"])
    sortie = []
    for axe in range(3):
        u, v = (axe + 1) % 3, (axe + 2) % 3
        for sens in (1, -1):
            coins = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = np.zeros(3)
                p[axe], p[u], p[v] = sens, a, b
                coins.append(list(s["c"] + s["R"] @ (p * s["t"] / 2)))
            sortie.append((coins if sens > 0 else coins[::-1], i))
    return sortie


def modele(ident, nom, zone, e, teintes):
    """-> {partie: quadrilatères}, au plus fin que le budget permet."""
    genre = ident if ident in BUDGETS else "place" if ident.startswith("p_") else "repere" if ident.endswith("repere") else ident.split("_")[1][0]
    cote, plafond = BUDGETS[genre]
    liste = solides(nom, zone, e)
    if not liste:
        return {}
    lo = np.min([s["c"] - s["t"] / 2 for s in liste], 0)
    hi = np.max([s["c"] + s["t"] / 2 for s in liste], 0)
    u = max(hi - lo) / cote
    while True:
        parties = {}
        for partie in ("corps", "pales", "flotte"):
            droits = [s for s in liste if s["partie"] == partie and not s.get("net") and (partie != "pales" or s["R"] is None)]
            nets = [s for s in liste if s["partie"] == partie and (s.get("net") or partie == "pales" and s["R"] is not None)]
            q = quads(*voxeliser(droits, u, teintes), sol=partie == "corps" and nom not in FLOTTANTS and abs(lo[1]) < 0.01) if droits else []
            for s in nets:
                q += boite_nette(s, teintes)
            if q:
                parties[partie] = q
        if sum(map(len, parties.values())) * 2 <= plafond:
            return parties
        u *= 1.15


def inventaire():
    """{id lu par le jeu: (modèle, zone, entrée)} : place, puis chaque zone."""
    tout = {}
    for ident, e in RECETTES["place"].items():
        tout[ident] = (e[1], {}, e)
        if "icone" in e:
            tout["p_" + e["icone"]] = (e["icone"], {}, {1: e["icone"]})
    tout["p_nuageBas"] = ("nuageBas", {}, {1: "nuageBas"})
    for i, r in enumerate(rangs(RECETTES), 1):
        zone = dict(sol=r["sol"], mur=r["mur"], accent=ZONES[i - 1]["couleur"])
        for rangee in ("rive", "fond"):
            for k, e in enumerate(rangs(r[rangee]), 1):
                tout[f"z{i}_{rangee[0]}{k}"] = (e[1], zone, e)
        tout[f"z{i}_repere"] = (r["repere"][1], zone, r["repere"])
        air = r.get("air")
        assert not air or "p_" + air[1] in tout or not solides(air[1], zone, air), air
    return tout


# ------------------------------------------------------------------ Blender
def image_palette(teintes, nom):
    import bpy
    cote = 512  # 64 × 64 cases de 8 pixels
    assert len(teintes.liste) <= 4096, len(teintes.liste)
    px = np.ones((cote, cote, 4), np.float32)
    for n, c in enumerate(teintes.liste):
        x, y = n % 64 * 8, n // 64 * 8
        px[cote - y - 8:cote - y, x:x + 8, :3] = np.array(c) / 255
    img = bpy.data.images.new(nom, cote, cote, alpha=True)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    return img


def en_mesh(nom, q, mat):
    """Mesh centré sur sa boîte ; rend aussi centre et taille (repère Roblox)."""
    import bpy
    pts = np.array([c for c, _ in q])  # n × 4 × 3
    lo, hi = pts.min((0, 1)), pts.max((0, 1))
    centre = (lo + hi) / 2
    p = pts.reshape(-1, 3) - centre
    coords, inverse = np.unique(np.round(np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1), 4), axis=0, return_inverse=True)
    me = bpy.data.meshes.new(nom)
    me.from_pydata(coords.tolist(), [], inverse.reshape(-1, 4).tolist())
    n = np.array([c for _, c in q])
    uv = np.stack([(n % 64 + 0.5) / 64, 1 - (n // 64 + 0.5) / 64], 1).repeat(4, 0)
    couche = me.uv_layers.new(name="UVMap")
    assert len(couche.data) == len(uv), nom
    couche.data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.materials.append(mat)
    return me, centre, hi - lo


def executer(vignettes, lesquels):
    import bpy
    V = {"__file__": str(ICI / "voxel.py")}
    exec(compile((ICI / "voxel.py").read_text(encoding="utf-8"), V["__file__"], "exec"), V)
    vignettes = pathlib.Path(vignettes)
    vignettes.mkdir(parents=True, exist_ok=True)
    sc = bpy.data.scenes.new("Decor")
    bpy.context.window.scene = sc
    inv = inventaire()
    tout = lesquels == ["tout"]
    ids = list(inv) if tout else lesquels

    packs, teintes, poids = [], Teintes(), 0
    lot = {}
    for ident in ids:
        parties = modele(ident, *inv[ident], teintes)
        if not parties:
            continue  # tout en néon : le jeu garde les blocs
        p = sum(map(len, parties.values())) * OCTETS_PAR_QUAD
        if poids + p > PACK_MAX:
            packs.append((lot, teintes))
            # les couleurs déjà notées par ce modèle appartiennent au pack fermé : on le refait dans le nouveau
            lot, teintes, poids = {}, Teintes(), 0
            parties = modele(ident, *inv[ident], teintes)
        lot[ident] = parties
        poids += p
    packs.append((lot, teintes))

    mesures, bilan = {}, []
    for n, (lot, teintes) in enumerate(packs, 1):
        img = image_palette(teintes, f"DecorPalette{n}")
        mat = bpy.data.materials.new(f"Decor{n}")
        mat.use_nodes = True
        nt = mat.node_tree
        b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image, tex.interpolation = img, "Closest"
        nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.8
        old = bpy.data.materials.get("VoxApercu")
        if old:
            bpy.data.materials.remove(old)
        apercu = V["materiau_apercu"](img)
        objets, tris = [], 0
        for k, (ident, parties) in enumerate(lot.items()):
            racine = V["poser"](sc, ident, None, loc=(k % 20 * 160, k // 20 * 160, 0))
            miens = []
            for partie, q in parties.items():
                assert len(q) * 2 < 20000, (ident, partie, len(q) * 2)
                me, centre, taille = en_mesh(f"{ident}_{partie}", q, mat)
                miens.append(V["poser"](sc, f"{ident}_{partie}", me, racine, (centre[0], -centre[2], centre[1])))
                mesures.setdefault(ident, {})[partie] = [*centre, *taille]
                tris += len(q) * 2
            objets.append((racine, miens))
            print(f"  {ident} : {sum(map(len, parties.values())) * 2} triangles")
        if tout:
            for o in sc.collection.objects:
                o.select_set(True)
            fichier = ASSETS / f"decor_pack{n}.glb"
            bpy.ops.export_scene.gltf(filepath=str(fichier), export_format="GLB", use_selection=True, use_active_scene=True,
                                      export_yup=True, export_animations=False)
            octets = fichier.stat().st_size
            assert octets < 19e6, (fichier.name, octets)
            bilan.append(f"{fichier.name} : {len(lot)} modèles ({next(iter(lot))} à {list(lot)[-1]}), {tris} triangles, {octets / 1e6:.1f} Mo")
        noms = {"place": [], "reperes": [], "zones": []} if tout else {"vues": []}
        for racine, miens in objets:
            for o in miens:
                o.data.materials[0] = apercu
            i = racine.name
            noms["vues" if not tout else "place" if i.startswith("p_") else "reperes" if i.endswith("repere") else "zones"].append((racine, miens))
        for nom, liste in noms.items():
            if liste:
                planche(V, sc, liste, (ASSETS if tout else vignettes) / f"apercu_decor_{nom}{n if tout else ''}.png")
        V["vider"](sc)

    if tout:
        lignes = ["-- Généré par outils-3d/voxel_decor.py : ne pas modifier à la main.",
                  "-- [id] = { partie = { centre x, y, z, taille x, y, z } }, en studs, depuis le point au sol du modèle.", "return {"]
        for ident, parties in mesures.items():
            corps = ", ".join(f"{p} = {{ {', '.join(f'{round(float(v), 3) + 0.0:g}' for v in m)} }}" for p, m in parties.items())
            lignes.append(f"\t{ident} = {{ {corps} }},")
        (SHARED / "DecorMesures.luau").write_text("\n".join(lignes + ["}", ""]), encoding="utf-8")
        print("\n".join(bilan))


def planche(V, sc, objets, chemin):
    """Une seule image : tous les modèles à la même taille, en rangées, vus de trois quarts."""
    import bpy
    from mathutils import Matrix, Vector
    colonnes = min(12, len(objets))
    vue = Matrix.Rotation(math.radians(17), 3, "X") @ Matrix.Rotation(math.radians(28), 3, "Z")
    for o in sc.collection.objects:
        o.hide_render = True
    visibles = []
    for n, (racine, miens) in enumerate(objets):
        pts = np.concatenate([np.array([vue @ (o.location + v.co) for v in o.data.vertices]) for o in miens])
        lo, hi = pts.min(0), pts.max(0)
        k = 0.9 / max(hi[0] - lo[0], hi[2] - lo[2])
        racine.matrix_world = (Matrix.Translation((n % colonnes, 0, -(n // colonnes))) @ Matrix.Scale(k, 4) @ vue.to_4x4())
        racine.location -= Vector((k * (lo[0] + hi[0]) / 2, 0, k * (lo[2] + hi[2]) / 2))
        for o in miens:
            o.hide_render = False
        visibles += miens
    rangees = -(-len(objets) // colonnes)
    cam = bpy.data.cameras.new("DecorCam")
    cam.type, cam.ortho_scale = "ORTHO", max(colonnes, rangees)
    co = V["poser"](sc, "DecorCam", cam, loc=((colonnes - 1) / 2, -20, -(rangees - 1) / 2))
    co.rotation_euler = (math.pi / 2, 0, 0)
    sc.camera = co
    r = sc.render
    r.engine, r.film_transparent, r.resolution_percentage = "BLENDER_EEVEE", False, 100
    r.resolution_x, r.resolution_y = colonnes * 200, rangees * 200
    r.image_settings.file_format, r.filepath = "PNG", str(chemin)
    sc.world = sc.world or bpy.data.worlds.new("DecorCiel")
    sc.world.color = (0.22, 0.34, 0.48)
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 8
    bpy.ops.render.render(write_still=True, scene=sc.name)
    bpy.data.objects.remove(co)


if __name__ == "__main__" and "--" in sys.argv:
    args = sys.argv[sys.argv.index("--") + 1:]
    executer(args[0], args[1:])
