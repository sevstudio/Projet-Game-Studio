"""
Rôle    : passe « HD » du bestiaire (lue par voxel_bestiaire.py ; V = module voxel.py).
          1. affiner() : grille deux fois plus fine, taches et yeux arrondis, orteils, relief de la peau, iris et
             creux ombrés, pour toutes les espèces d'un coup (arrondir aussi les marches coûtait six fois
             plus de triangles pour une différence à peine visible) ;
          2. quads() : maillage fusionné avec des UV qui se répètent tous les 12 petits voxels ;
          3. atlas() : une image 1024 x 1024, 16 x 16 cases (une par ton de la palette). La disposition est
             la même pour les 5 peaux et les 6 matières : changer de TextureID change la matière de
             l'animal entier, tête comprise, sans autre modèle.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import colorsys
import numpy as np

PX, UTILE, MARGE = 4, 48, 8  # une case = 12 petits voxels de 4 pixels, et une marge où le motif se répète
CASE = UTILE + 2 * MARGE  # sans marge, les cases voisines bavent de loin (lignes claires sur l'animal)
TOUR = UTILE // PX

PLUMES = """poussin toucan heron canard aigle condor flamant autruche harfang pingouin colibri paon grue perroquet
martin_pecheur macareux mouette albatros cigogne oiseau_tonnerre perruche griffon colombe oie_aviatrice phenix chouette
corbeau_ombre chouette_sage corbeau_runes cygne_miroir pigeon_envers hibou_horloge poussin_origine oiseau_aube pegase""".split()
ECAILLES = """cameleon grenouille crocodile pangolin tatou cobra scorpion salamandre crabe tortue_cristal gecko_lave koi crapaud
raptor triceratops trex crabe_coco varan gobie python poisson_clown hippocampe poisson_volant tortue_temple cheval_de_mer
anguille tortue_ile qilin scorpion_mars cameleon_neon hydre scarabee serpent_monde gecko_plafond dino_arcade serpent_pixel
coccinelle_solaire mante_alien leviathan""".split()
LISSE = """raie dauphin poisson_globe pieuvre requin orque meduse baudroie calmar kraken raie_celeste hippopotame phoque robochien
mecha_singe gelee poulpe_saturne baleine meduse_nebuleuse blob_alien oeil_volant plante_croque ourson_gelee lapin_chocolat
canard_bain fantome_pixel panthere_miroir cerf_miroir souris_ressort elephant_vapeur lanterne escargot escargot_gemme champi
ver_sables taupe_foreuse hamster_astro""".split()
ROCHE = "golem tatou_meteore minotaure sphinx cheval_bois elephant rhinoceros girafe_immeuble".split()


def peau(ident):
    if ident.startswith("dragon") or ident in ECAILLES:
        return "ecailles"
    return "plumes" if ident in PLUMES else "lisse" if ident in LISSE else "roche" if ident in ROCHE else "fourrure"


def h3(i, j, k):
    h = (np.asarray(i, np.int64) * 73856093) ^ (np.asarray(j, np.int64) * 19349663) ^ (np.asarray(k, np.int64) * 83492791)
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h ^ (h >> 16)) % 1000


# ------------------------------------------------------------------ grille fine
def _dec(a, axe, n, vide=-1):
    """a décalé : la case (i) reçoit la voisine (i + n)."""
    r = np.roll(a, -n, axe)
    s = [slice(None)] * 3
    s[axe] = slice(-n, None) if n > 0 else slice(None, -n)
    r[tuple(s)] = vide
    return r


def affiner(vox, ident, V):
    """Vox -> (couleurs, parties, noms des parties, coin) en petits voxels ; -1 = vide."""
    num = {n: i for i, n in enumerate(V["NOMS"])}
    cases = np.array(list(vox.c))
    coin = cases.min(0) - 2
    forme = cases.max(0) - coin + 3
    parties = list(dict.fromkeys(d[0] for d in vox.c.values()))
    C, P = np.full(forme, -1, np.int16), np.full(forme, -1, np.int16)
    t = tuple((cases - coin).T)
    C[t] = [num[d[1]] for d in vox.c.values()]
    P[t] = [parties.index(d[0]) for d in vox.c.values()]

    F, Q = np.full(forme * 2, -1, np.int16), np.full(forme * 2, -1, np.int16)
    vc = {(a, s): _dec(C, a, s) for a in range(3) for s in (1, -1)}
    plein = C >= 0
    for coin8 in np.ndindex(2, 2, 2):
        s = [1 if x else -1 for x in coin8]
        c = C.copy()
        for a, b in ((0, 1), (0, 2), (1, 2)):
            na = vc[a, s[a]]
            c = np.where(plein & (na >= 0) & (na == vc[b, s[b]]) & (na != C) & (vc[a, -s[a]] != na) & (vc[b, -s[b]] != na), na, c)
        F[coin8[0]::2, coin8[1]::2, coin8[2]::2], Q[coin8[0]::2, coin8[1]::2, coin8[2]::2] = c, P

    base = np.zeros(len(num) + 1, bool)
    for n in V["COUL"]:
        base[num[n]] = n not in V["LISSES"]
    _orteils(F, Q, parties)
    _iris(F, num, ident)
    _relief(F, Q, parties, base, peau(ident))
    _creux(F, base)
    return F, Q, parties, coin


def _orteils(F, Q, parties):
    for n, nom in enumerate(parties):
        if not nom.startswith("patte"):
            continue
        i, j, k = np.nonzero(Q == n)
        bas = k < k.min() + 3
        if not bas.any() or np.ptp(i[bas]) < 6 or np.ptp(k) < 5:
            continue
        x0, x1 = i[bas].min(), i[bas].max()
        pas = max(3, round((x1 - x0 + 1) / 3))
        for x in range(x0 + pas, x1 - 1, pas):
            y = j[bas & (i == x)]
            if len(y):
                for z in range(k.min(), k.min() + 3):
                    for d in (0, 1):
                        if Q[x, y.min() + d, z] == n:
                            F[x, y.min() + d, z] = Q[x, y.min() + d, z] = -1


def _iris(F, num, ident):
    """Yeux : un croissant coloré en bas des pupilles qui touchent un reflet blanc."""
    face = np.where((F >= 0) & (_dec(F, 1, -1) < 0), F, -1)
    noir, blanc = face == num["noir"], face == num["blanc"]
    teinte = num[("cielf", "vert", "violet", "ambre", "turq")[sum(map(ord, ident)) % 5]]
    vus = np.zeros_like(noir)
    for depart in zip(*np.nonzero(blanc)):
        i, j, k = depart
        pile = [(i + a, j, k + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if noir[i + a, j, k + b] and not vus[i + a, j, k + b]]
        tache = []
        while pile:
            q = pile.pop()
            if vus[q] or not noir[q]:
                continue
            vus[q] = True
            tache.append(q)
            pile += [(q[0] + a, q[1], q[2] + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        if len(tache) < 30:
            continue
        ens, zs = set(tache), [q[2] for q in tache]
        haut = min(zs) + (max(zs) - min(zs) + 1) * 0.42
        for q in tache:
            if q[2] < haut and all((q[0] + a, q[1], q[2] + b) in ens for a in (-1, 0, 1) for b in (-1, 0, 1)):
                F[q] = teinte


RELIEF = {"fourrure": (70, (1, 3)), "plumes": (55, (2, 2)), "ecailles": (60, (2, 2)), "roche": (45, (2, 1)), "lisse": (0, (1, 1))}


def _relief(F, Q, parties, base, matiere):
    """Mèches, plumes, écailles ou cailloux d'un petit voxel d'épaisseur, sur les deux couleurs principales, jamais
    sur le devant de la tête. RELIEF : densité sur 1000 cases, (largeur, hauteur) en petits voxels."""
    densite, (large, haut) = RELIEF[matiere]
    compte = np.bincount(F[F >= 0], minlength=len(base)) * base
    garde = np.isin(F, np.argsort(compte)[-2:]) & base[F]
    tete = np.isin(Q, [n for n, p in enumerate(parties) if p == "tete"])
    i, j, k = np.indices(F.shape)
    densite *= min(1, 26000 / max(1, np.count_nonzero((F >= 0) & (_dec(F, 2, 1) < 0)) * 6))  # les géants : même nombre de mèches
    # une seule amorce par carreau de 2 x 2 x 2, calée sur la grille : le relief reste net
    choisi = garde & (h3(i // 2, j // 2, k // 2) < densite) & (i % 2 == 0) & (j % 2 == 0) & (k % 2 == 1) & (k > 6)
    source, qui = F.copy(), Q.copy()
    for axe, sens in ((0, 1), (0, -1), (1, 1), (1, -1), (2, 1)):
        libre = _dec(source, axe, sens) < 0
        face = np.roll(choisi, 1, axe) if sens > 0 and axe < 2 else np.roll(choisi, 0, axe)
        for q in np.argwhere(face & (source >= 0) & libre & ~(tete & (axe == 1) & (sens < 0))).tolist():
            travers = 1 - axe if axe < 2 else 0
            for a in range(large):
                for b in range(haut):
                    n = list(q)
                    n[travers] += a
                    n[2 if axe < 2 else 1] += -b if axe < 2 else b
                    if min(n) < 1 or any(x >= y - 1 for x, y in zip(n, F.shape)) or source[tuple(n)] != source[tuple(q)]:
                        continue
                    n[axe] += sens
                    if source[tuple(n)] < 0:
                        F[tuple(n)], Q[tuple(n)] = source[tuple(q)] + (1 if b == haut - 1 and haut > 1 else 0), qui[tuple(q)]


def _creux(F, base):
    """Occlusion : les plis et les creux prennent le ton sombre (« couleur- », juste après la couleur)."""
    s = np.pad((F >= 0).astype(np.int32), 3).cumsum(0).cumsum(1).cumsum(2)
    a, b = slice(5, None), slice(None, -5)
    somme = sum((1 if (u + v + w) % 2 == 0 else -1) * s[(a, b)[u], (a, b)[v], (a, b)[w]] for u in (0, 1) for v in (0, 1) for w in (0, 1))
    n = [min(x, y) for x, y in zip(somme.shape, F.shape)]
    ombre = np.zeros(F.shape, bool)
    ombre[:n[0], :n[1], :n[2]] = somme[:n[0], :n[1], :n[2]] >= 94  # à plat : 75 sur 125
    F[ombre & (F >= 0) & base[F]] += 1


# ------------------------------------------------------------------ maillage et UV
def quads(F, masque):
    """[(4 coins, 4 uv)] des faces visibles d'une partie, coupées tous les 12 voxels pour que la texture se répète."""
    M = np.where(masque, F, -1)
    sortie = []
    for axe in range(3):
        u, v = ((1, 2), (0, 2), (0, 1))[axe]  # u, v = axes de la texture ; z est toujours vertical
        for sens in (1, -1):
            vis = (M >= 0) & (_dec(M, axe, sens) < 0)
            tranches = {}
            for c in np.argwhere(vis).tolist():
                tranches.setdefault(c[axe], {})[c[u], c[v]] = M[c[0], c[1], c[2]]
            for d, faces in tranches.items():
                for cle in sorted(faces):
                    if cle not in faces:
                        continue
                    a, b = cle
                    coul, w, h = faces[cle], 1, 1
                    while (a + w) % TOUR and faces.get((a + w, b)) == coul:
                        w += 1
                    while (b + h) % TOUR and all(faces.get((a + n, b + h)) == coul for n in range(w)):
                        h += 1
                    for x in range(w):
                        for y in range(h):
                            del faces[a + x, b + y]
                    coins, uv = [], []
                    x0, y0 = coul % 16 * CASE, coul // 16 * CASE
                    for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                        p = [0, 0, 0]
                        p[axe], p[u], p[v] = d + (sens > 0), a + du, b + dv
                        coins.append(p)
                        s = MARGE + (a % TOUR + du) * PX
                        t = MARGE + (b % TOUR + dv) * PX
                        uv.append(((x0 + s) / 1024, 1 - (y0 + CASE - t) / 1024))
                    if (sens > 0) == (axe == 1):
                        coins, uv = coins[::-1], uv[::-1]
                    sortie.append((coins, uv))
    return sortie


# ------------------------------------------------------------------ textures
def _motif(nom):
    """Relief d'une case (48 x 48, se répète), autour de 0 ; ligne 0 = haut."""
    y, x = np.mgrid[0:UTILE, 0:UTILE]
    g = np.random.default_rng(7)
    vx, vy = x // PX, y // PX
    bloc = g.choice([-0.11, 0, 0, 0, 0.09], (3, 3))[vy // 4, vx // 4]  # les mouchetures d'avant, sans un triangle
    grain = g.normal(0, 0.022, (UTILE, UTILE))
    arete = np.where((x % PX == 0) | (y % PX == PX - 1), -0.035, 0) + np.where(y % PX == 0, 0.03, 0)
    if nom == "fourrure":
        m = g.random((UTILE, UTILE // 2)).repeat(2, 1)
        poil = sum(np.roll(m, n, 0) for n in range(9)) / 9
        return bloc + grain + arete + (poil - poil.mean()) * 1.1
    if nom == "plumes":
        rang = y // 16
        a = (x + rang % 2 * 8) % 16 - 7.5
        b = y % 16 - (15 - a * a * 0.16)
        return bloc * 0.6 + grain + np.where(np.abs(b) < 1.3, -0.2, 0) + np.where(np.abs(a) < 0.8, -0.07, 0) + (y % 16) / 16 * 0.1 - 0.03
    if nom == "ecailles":
        rang = y // 8
        a = (x + rang % 2 * 4) % 8 - 3.5
        r = np.hypot(a, y % 8 - 1)
        return bloc * 0.7 + grain + np.where(r > 4.6, -0.24, np.where((r < 2.4) & (a < 0), 0.13, 0.02))
    if nom == "roche":
        gros = g.choice([-0.12, -0.05, 0, 0.06], (6, 6)).repeat(8, 0).repeat(8, 1)
        fente = np.where(np.abs((x + 6 * np.sin(y / 24 * 2 * np.pi)) % 24 - 12) < 1, -0.2, 0)
        return bloc * 0.6 + gros + grain * 2 + fente
    if nom == "lisse":
        return bloc * 0.45 + grain * 0.4 + arete * 1.4 + np.where((x - y) % 24 < 3, 0.09, 0)
    if nom == "metal":  # brossé, avec des reflets en biais et des bords de blocs nets
        m = g.random((UTILE // 2, UTILE)).repeat(2, 0)
        brosse = sum(np.roll(m, n, 1) for n in range(12)) / 12
        lueur = np.clip(1 - np.abs((x + y) % 48 - 24) / 9, 0, 1)
        return (brosse - brosse.mean()) * 0.7 + bloc * 0.8 + arete * 2.2 + lueur * 0.24
    # gemme : facettes triangulaires de 16 pixels
    a, b = x % 16, y % 16
    face = np.where(a > b, np.where(a + b > 15, 0, 1), np.where(a + b > 15, 2, 3))
    clair = np.array([0.02, 0.2, -0.2, -0.04])[face] + g.choice([-0.07, 0, 0.09], (3, 3))[y // 16, x // 16]
    return clair + np.where((a == b) | (a + b == 15), 0.13, 0) + np.where((a == 0) | (b == 0), -0.12, 0)


RAMPES = {  # du plus sombre au plus clair
    "argent": ((52, 60, 80), (138, 152, 178), (206, 218, 234), (255, 255, 255)),
    "or": ((96, 48, 6), (214, 132, 10), (255, 196, 36), (255, 246, 172)),
    "emeraude": ((2, 54, 36), (6, 138, 78), (38, 214, 124), (190, 255, 214)),
    "saphir": ((8, 20, 88), (22, 74, 204), (62, 140, 255), (200, 230, 255)),
    "rubis": ((76, 0, 24), (182, 10, 50), (244, 48, 86), (255, 204, 214)),
}
PEAUX = ("fourrure", "plumes", "ecailles", "lisse", "roche")


def atlas(nom, V):
    """Image (1024, 1024, 3) de 0 à 1, ligne 0 = haut. nom = une peau ou une matière."""
    img = np.ones((1024, 1024, 3), np.float32)
    motif = _motif(nom if nom in PEAUX else "metal" if nom in ("argent", "or") else "gemme" if nom in RAMPES else "metal")
    y, x = np.mgrid[0:UTILE, 0:UTILE]
    for n, (ton, rgb) in enumerate(V["TONS"].items()):
        c = np.array(rgb, np.float32) / 255
        lum = float(c @ (0.30, 0.55, 0.15))
        oeil = ton in ("noir", "blanc", "noir+", "noir-")
        if nom in PEAUX:
            force = 0.12 if ton.rstrip("+-") in V["LISSES"] else 1
            m = (motif * force)[..., None]
            case = np.where(m < 0, c * (1 + m), c + (1 - c) * m)
        elif nom == "arcenciel":
            bandes = np.array([colorsys.hsv_to_rgb(t / TOUR, 0.62, 1) for t in range(TOUR)])
            vif = bandes[(UTILE - 1 - y) // PX]  # bandes horizontales : un arc-en-ciel tous les 12 petits voxels
            clair = 0.62 + 0.42 * lum ** 0.6
            m = (motif * 0.35)[..., None]
            if ton == "blanc":  # pétales, reflets des yeux : pastel
                oeil, c = True, 0.6 + 0.4 * vif
            case = c + m * 0.1 if oeil else np.clip(vif * clair + max(0, lum - 0.75) * 0.9, 0, 1)
            case = case if oeil else np.where(m < 0, case * (1 + m), case + (1 - case) * m)
        else:
            v = np.clip(lum ** 0.62 * (0.92 if oeil else 0.8) + (0 if oeil else 0.14) + motif * (0.15 if oeil else 0.75), 0, 1)
            case = np.stack([np.interp(v, (0, 0.38, 0.72, 1), [r[k] / 255 for r in RAMPES[nom]]) for k in range(3)], -1)
        a, b = n // 16 * CASE, n % 16 * CASE
        img[a:a + CASE, b:b + CASE] = np.pad(np.clip(case, 0, 1), ((MARGE, MARGE), (MARGE, MARGE), (0, 0)), mode="wrap")
    return img


def materiau(nom, V, bpy):
    """Matériau et image Blender de l'atlas `nom` (compatible avec V["materiau_apercu"])."""
    cle = "Atlas_" + nom
    img = bpy.data.images.get(cle)
    if not img:
        img = bpy.data.images.new(cle, 1024, 1024, alpha=True)
        px = np.ones((1024, 1024, 4), np.float32)
        px[..., :3] = atlas(nom, V)[::-1]
        img.pixels.foreach_set(px.ravel())
        img.pack()
    m = bpy.data.materials.get(cle) or bpy.data.materials.new(cle)
    m.use_nodes = True
    nt = m.node_tree
    if not nt.nodes.get("Atlas"):
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.name, tex.image, tex.interpolation = "Atlas", img, "Closest"
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.8
    return m, img


def construire_objets(sc, ident, vox, hauteur, mat, V, bpy, Vector):
    """Comme voxel.construire_objets, en HD : même origine, mêmes parties, mêmes pivots."""
    F, Q, parties, coin = affiner(vox, ident, V)
    cases = np.array(list(vox.c))
    bas, haut = cases.min(0), cases.max(0) + 1
    u = hauteur / (haut[2] - bas[2])
    origine = Vector((0, (bas[1] + haut[1]) / 2, bas[2]))
    racine, infos, objets = V["poser"](sc, ident, None), {}, []
    for n, nom in enumerate(parties):
        masque = (Q == n) & (F >= 0)
        ou = np.argwhere(masque)
        if not len(ou):
            continue
        lo, hi = Vector((ou.min(0) / 2 + coin).tolist()), Vector(((ou.max(0) + 1) / 2 + coin).tolist())
        pivot = (V["pivot_auto"](nom, lo, hi) - origine) * u
        verts, faces, uvs, index = [], [], [], {}
        for coins, uv in quads(F, masque):
            f = []
            for p in map(tuple, coins):
                if p not in index:
                    index[p] = len(verts)
                    verts.append((Vector([p[a] / 2 + coin[a] for a in range(3)]) - origine) * u - pivot)
                f.append(index[p])
            faces.append(f)
            uvs += uv
        nomo = f"{ident}_{nom}"
        me = bpy.data.meshes.new(nomo)
        me.from_pydata(verts, [], faces)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uvs, np.float32).ravel())
        me.materials.append(mat)
        objets.append(V["poser"](sc, nomo, me, racine, pivot))
        taille, centre = (hi - lo) * u, ((lo + hi) / 2 - origine) * u
        infos[nomo] = dict(taille=[round(taille.x, 3), round(taille.z, 3), round(taille.y, 3)], centre=V["roblox"](centre),
                           pivot=V["roblox"](pivot), triangles=len(faces) * 2)
    return racine, objets, infos
