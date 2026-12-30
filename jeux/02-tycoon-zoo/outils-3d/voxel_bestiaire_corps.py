"""
Rôle    : gabarits de corps et décorations du bestiaire (lu par voxel_bestiaire.py ; V = module voxel.py,
          E = voxel_especes.py, N = voxel_nouveaux.py sont fournis). Mêmes repères : X largeur (+X = gauche),
          -Y devant, Z haut, sol à 0. Parties : corps, tete, patte1..4, aileG/aileD, queue.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
import math
from types import SimpleNamespace as NS

G = (1, -1)


# ------------------------------------------------------------------ petits outils
def voile_y(v, partie, pts, x, ep, coul, **kw):
    """Polygone du plan (y, z) épaissi de x à x + ep : nageoires, crêtes, éventails de profil."""
    def test(_, y, z):
        dedans = False
        for (a1, z1), (a2, z2) in zip(pts, pts[1:] + pts[:1]):
            if (z1 > z) != (z2 > z) and y < a1 + (z - z1) / (z2 - z1) * (a2 - a1):
                dedans = not dedans
        return dedans
    ys, zs = [p[0] for p in pts], [p[1] for p in pts]
    v.forme(partie, (x, min(ys), min(zs)), (x + ep, max(ys), max(zs)), test, coul, **kw)


def boule(v, partie, c, r, coul, p=2, **kw):
    v.ell(partie, c, (r, r, r), coul, p=p, **kw)


def rayures(v, coul, pas=5, ep=2, parties=("corps",), de=None, pente=0.5, zmin=0):
    """Bandes en chevrons sur le dos et les flancs."""
    v.peindre(lambda x, y, z: z > zmin and int(y + 40 + abs(x) * pente) % pas < ep, coul, parties=set(parties), de=de)


def anneaux(v, coul, pas=5, ep=2, parties=("queue",), de=None):
    v.peindre(lambda x, y, z: int(z + y * 0.5 + 40) % pas < ep, coul, parties=set(parties), de=de)


def taches(v, coul, n=9, r=2, parties=("corps",), de=None, coeur=None, graine=1):
    """Taches réparties sur la peau visible (toujours les mêmes pour une même graine)."""
    peau = [c for c, d in v.c.items() if d[0] in parties and (de is None or d[1] == de)
            and any((c[0] + a, c[1] + b, c[2] + e) not in v.c for a, b, e in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1)))]
    peau.sort(key=lambda c: (c[0] * 7919 + c[1] * 104729 + c[2] * 1299709 + graine * 15485863) % 1000003)
    pris = []
    for c in peau:
        if all(math.dist(c, q) > r * 2.5 for q in pris):
            pris.append(c)
            q = (c[0] + 0.5, c[1] + 0.5, c[2] + 0.5)
            v.tache(q, (r, r, r), coul, parties=set(parties), de=de)
            if coeur:
                v.tache(q, (r * 0.5,) * 3, coeur, parties=set(parties), de=coul)
            if len(pris) >= n:
                return


def semis(v, de, couls, seuil=4, parties=None):
    N["semer"](v, de, couls, seuil, parties=parties)


def fleur(v, p, c, r, petale, coeur="jaune", plan="z"):
    """Fleur à cinq pétales ; plan = axe vers lequel elle regarde (z = vers le haut, y = vers l'avant)."""
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        d = (math.cos(a) * r, math.sin(a) * r)
        q = (c[0] + d[0], c[1] + d[1], c[2]) if plan == "z" else (c[0] + d[0], c[1], c[2] + d[1])
        boule(v, p, q, r * 0.72, petale)
    q = (c[0], c[1], c[2] + r * 0.5) if plan == "z" else (c[0], c[1] - r * 0.5, c[2])
    boule(v, p, q, r * 0.62, coeur)


def feuille(v, p, a, b, coul, r=1.6):
    m = tuple((a[n] + b[n]) / 2 for n in range(3))
    v.seg(p, a, m, 0.6, r, coul)
    v.seg(p, m, b, r, 0.3, coul)


def champignon(v, p, c, h, r, chapeau="rouge", pied="creme", point="blanc"):
    v.seg(p, c, (c[0], c[1], c[2] + h), r * 0.42, r * 0.36, pied)
    haut = c[2] + h
    v.forme(p, (c[0] - r, c[1] - r, haut - 1), (c[0] + r, c[1] + r, haut + r),
            lambda x, y, z: z > haut - 1 and ((x - c[0]) / r) ** 2 + ((y - c[1]) / r) ** 2 + ((z - haut) / (r * 0.85)) ** 2 <= 1, chapeau)
    if point:
        for k in range(5):
            a = k * 2.4
            e = 0.35 + 0.12 * k
            v.tache((c[0] + math.cos(a) * r * e, c[1] - abs(math.sin(a)) * r * e, haut + r * 0.85 * math.sqrt(1 - e * e)), (r * 0.24 + 0.6,) * 3, point, parties={p}, de=chapeau)


def flamme(v, p, c, r, couls=("lave", "braise", "soufre"), dy=0):
    x, y, z = c
    for k, coul in enumerate(couls):
        e = r * (1 - k * 0.28)
        boule(v, p, (x, y + dy * k, z + k * r * 0.95), e, coul)
    v.seg(p, (x, y + dy * 2, z + 2 * r), (x, y + dy * 3.4, z + 3.4 * r), r * 0.4, 0.3, couls[-1])


def crete(v, p, pts, coul, pointe=None, r=1.9, lg=5, dy=2.5):
    """Pointes le long du dos : pts = [(y, z), ...] ou [(x, y, z), ...]."""
    for q in pts:
        x, y, z = q if len(q) == 3 else (0, *q)
        v.seg(p, (x, y, z - 1.5), (x, y + dy, z + lg), r, 0.4, coul)
        if pointe:
            v.tache((x, y + dy, z + lg), (1.6, 1.6, lg * 0.45), pointe, parties={p}, de=coul)


def lunettes(v, S, verre="cyan", monture="or"):
    """Lunettes d'aviateur relevées sur le front."""
    z = S.T.z + S.r[2] * 0.72
    y = S.T.y - S.r[1] * 0.8
    v.box("tete", (-S.r[0] * 0.98, S.T.y - 3, z - 1), (S.r[0] * 0.98, S.T.y + 1, z + 1), "chocolat", dessous=True)
    for s in G:
        boule(v, "tete", (s * 3.4, y, z + 0.5), 2.9, monture)
        v.tache((s * 3.4, y - 2.5, z + 0.5), (1.9, 2.2, 1.9), verre, parties={"tete"}, de=monture)


# ------------------------------------------------------------------ têtes
def joues(v, x, k, partie="tete"):
    """Joues en relief sur une face plate, simplement peintes là où la tête s'arrondit."""
    for i0 in (x, -x - 3):
        js = {(i, r): v.devant(i, r, partie) for i in range(i0, i0 + 3) for r in (k, k - 1)}
        vus = [j for j in js.values() if j is not None]
        if len(vus) == 6 and max(vus) - min(vus) <= 3:
            v.motif(partie, i0, k, ["jjj", "jjj"], {"j": "joue"})
        elif vus:
            for (i, r), j in js.items():
                if j is not None and j - min(vus) <= 4:
                    v.c[i, j, r][1] = "joue"


def visage(v, S, iris="noir", x=2, l=4, h=5, bord=None, joue=True, dk=0):
    """Yeux et joues sur la tête S (centre S.T, rayons S.r)."""
    k = round(S.T.z + S.r[2] * 0.22 + h / 2) + dk
    if iris != "noir" and joue and not bord:  # regard doux : œil noir, couleur en bas
        milieu = ["nb" + "n" * (l - 2)] + ["n" * l] * (h - 4)
        lignes = ["." + "n" * (l - 2) + ".", *milieu, "n" + "i" * (l - 2) + "n", "." + "i" * (l - 2) + "."]
        for i0 in (x, -x - l):
            v.motif("tete", i0, k, lignes, {"n": "noir", "b": "blanc", "i": iris})
    else:
        oeil(v, x, k, iris=iris, l=l, h=h, bord=bord)
    if joue:
        joues(v, x + l - 1, k - h)
    S.oeil = k
    return S


def museau(v, S, r=(4, 3, 2.8), coul=None, nez="noir", nl=3, dz=-0.42, bouche=None):
    """Museau arrondi et truffe."""
    c = (0, S.T.y - S.r[1] * 0.82, S.T.z + S.r[2] * dz)
    v.ell("tete", c, r, coul or S.c, p=2.4)
    S.m = NS(x=0, y=c[1] - r[1], z=c[2])
    if nez:
        v.box("tete", (-nl / 2, S.m.y - 1, c[2] + r[2] * 0.25), (nl / 2, S.m.y + 1.5, c[2] + r[2] * 0.25 + 2), nez)
    if bouche:
        v.motif("tete", -2, int(c[2] - r[2] * 0.2), ["n..n", ".nn."], {"n": bouche})
    return S


def bec(v, S, coul="orange", l=4, w=2.5, h=2.5, dz=-0.25, crochu=False, bas=None):
    y, z = S.T.y - S.r[1] * 0.85, S.T.z + S.r[2] * dz
    v.seg("tete", (0, y, z), (0, y - l, z - (1.5 if crochu else 0.5)), max(w, h), 0.8, coul)
    if crochu:
        v.seg("tete", (0, y - l, z - 1), (0, y - l + 0.5, z - 4), 1.2, 0.6, coul)
    if bas:
        v.seg("tete", (0, y, z - 2), (0, y - l * 0.6, z - 2.5), w * 0.7, 0.6, bas)
    S.m = NS(x=0, y=y - l, z=z)


def oreilles(v, S, genre, c, c2="joue", h=None):
    T, r = S.T, S.r
    haut = T.z + r[2]
    for s in G:
        if genre == "ronde":
            e = h or 3.4
            q = (s * r[0] * 0.78, T.y + 0.5, T.z + r[2] * 0.88)
            v.ell("tete", q, (e, 2, e), c)
            v.tache((q[0], q[1] - 2, q[2]), (e * 0.58, 1.6, e * 0.58), c2, parties={"tete"}, de=c)
        elif genre == "pointe":
            e = h or 8
            pts = [(s * r[0] * 0.2, T.z + r[2] * 0.6), (s * r[0] * 0.92, haut + e), (s * r[0] * 1.05, T.z + r[2] * 0.3)]
            v.voile("tete", pts, T.y - 0.5, 3, c)
            pts = [(s * r[0] * 0.46, T.z + r[2] * 0.75), (s * r[0] * 0.86, haut + e * 0.62), (s * r[0] * 0.92, T.z + r[2] * 0.5)]
            v.voile("tete", pts, T.y - 1.5, 1, c2)
        elif genre == "longue":
            e = h or 15
            v.ell("tete", (s * r[0] * 0.48, T.y + 1, haut + e * 0.36), (2.7, 1.7, e * 0.62), c, p=2.4)
            v.ell("tete", (s * r[0] * 0.48, T.y - 0.6, haut + e * 0.38), (1.5, 0.9, e * 0.46), c2, p=2.4)
        elif genre == "tombe":
            e = h or 8
            v.ell("tete", (s * (r[0] + 0.8), T.y + 0.5, T.z + r[2] * 0.35 - e * 0.32), (2, 3.2, e * 0.62), c, p=2.4)
        elif genre == "cote":  # feuilles à l'horizontale : vaches, cerfs, chevaux de trait
            e = h or 6
            z = T.z + r[2] * 0.55
            v.voile("tete", [(s * r[0] * 0.6, z + 1.5), (s * (r[0] + e * 0.6), z + 3), (s * (r[0] + e), z + 0.5), (s * (r[0] + e * 0.4), z - 2), (s * r[0] * 0.6, z - 2)],
                    T.y, 2, c)
            v.voile("tete", [(s * r[0], z + 0.6), (s * (r[0] + e * 0.6), z + 1.8), (s * (r[0] + e * 0.8), z + 0.4), (s * r[0], z - 1)], T.y - 1, 1, c2)
        elif genre == "droite":  # petites oreilles de cheval
            e = h or 6
            v.seg("tete", (s * r[0] * 0.55, T.y + 1, haut - 2), (s * r[0] * 0.7, T.y + 1, haut + e), 2, 0.6, c)
            v.seg("tete", (s * r[0] * 0.56, T.y - 0.6, haut), (s * r[0] * 0.68, T.y - 0.6, haut + e * 0.6), 0.8, 0.5, c2)
        elif genre == "elephant":
            e = h or 8
            v.ell("tete", (s * (r[0] + e * 0.62), T.y + 2, T.z), (e, 1.6, e * 1.15), c, p=2.6)
            v.ell("tete", (s * (r[0] + e * 0.62), T.y + 0.6, T.z - 0.5), (e * 0.68, 1, e * 0.8), c2, p=2.6)


def cornes(v, S, genre, c="os", c2=None, h=9):
    T, r = S.T, S.r
    z = T.z + r[2] * 0.75
    for s in G:
        x = r[0] * 0.55
        if genre == "droite":
            chaine(v, "tete", [(s * x, T.y + 1, z, 1.9), (s * (x + 1.5), T.y + 2, z + h, 0.5)], c)
        elif genre == "arriere":  # dragons, gazelles
            chaine(v, "tete", [(s * x, T.y + 1, z, 2.2), (s * (x + 2.5), T.y + 4, z + h * 0.6, 1.6), (s * (x + 3), T.y + 9, z + h * 0.9, 0.5)], c)
        elif genre == "taureau":
            chaine(v, "tete", [(s * r[0] * 0.7, T.y, z, 2.2), (s * (r[0] + 4), T.y, z + 1, 2), (s * (r[0] + h * 0.7), T.y - 1, z + h * 0.75, 0.5)], c)
        elif genre == "belier":
            q = (r[0] + 1.5, T.y + 3, T.z + 1)
            pts = []
            for k in range(8):
                a = math.radians(100 - k * 48)
                e = h * (0.85 - k * 0.07)
                pts.append((s * (q[0] - 2.5 + k * 0.75), q[1] - math.cos(a) * -e * 0.55, q[2] + math.sin(a) * e * 0.62, 2.6 - k * 0.26))
            chaine(v, "tete", pts, c)
        elif genre == "bouquetin":
            pts = [(s * (x + k * 0.55), T.y - 1 + 0.32 * k * k, z + h * (1 - (1 - k / 5) ** 2), 2.1 - k * 0.32) for k in range(6)]
            chaine(v, "tete", pts, c)
            if c2:
                v.peindre(lambda a, b, d: d > z + 1 and int(b * 0.7 + d) % 3 == 0, c2, parties={"tete"}, de=c)
        elif genre == "bois":  # cerfs : andouillers fins
            chaine(v, "tete", [(s * x, T.y + 1, z, 1.7), (s * (x + 3), T.y + 2, z + h * 0.45, 1.5), (s * (x + 9), T.y + 2, z + h * 0.7, 1.2), (s * (x + 10), T.y + 2, z + h * 1.15, 0.6)], c)
            for a, b in (((3, 0.45), (1, 0.95)), ((6, 0.57), (6.5, 1.1)), ((9, 0.7), (15, 0.85))):
                v.seg("tete", (s * (x + a[0]), T.y + 2, z + h * a[1]), (s * (x + b[0]), T.y + 2, z + h * b[1]), 1.2, 0.5, c)
        elif genre == "palmes":  # élan
            v.seg("tete", (s * x, T.y + 1, z), (s * (x + 6), T.y + 2, z + 3), 2, 1.8, c)
            pal = [(x + 4, z + 1), (x + 9, z + h), (x + 12, z + h * 0.75), (x + 15, z + h * 1.1), (x + 17, z + h * 0.7), (x + 21, z + h * 0.8), (x + 20, z + 2), (x + 12, z - 1)]
            v.voile("tete", [(s * a, b) for a, b in pal], T.y + 1, 2, c)
        elif genre == "cristal":
            N["cristal"](v, "tete", (s * x, T.y + 1, z), (s * (x + 4), T.y + 3, z + h), 2.2, c, c2 or "blanc")
    if c2 and genre not in ("bouquetin", "cristal"):
        lim = z + h * 0.66
        v.peindre(lambda a, b, d: d > lim, c2, parties={"tete"}, de=c)


def criniere(v, S, couls, r=None, lg=5, pas=30, y=2):
    """Couronne de mèches autour de la tête (lions)."""
    T = S.T
    R = r or S.r[0]
    for k, coul in enumerate(couls):
        dy, l = y + 2.6 * (len(couls) - 1 - k), lg * (1 - 0.3 * k)
        for a in range(-75, 256, pas):
            c, s = math.cos(math.radians(a + k * pas / 2)), math.sin(math.radians(a + k * pas / 2))
            v.seg("tete", (T.x + c * R * 0.65, T.y + dy, T.z + s * R * 0.6), (T.x + c * (R + l), T.y + dy + 1.5, T.z + s * (R + l) * 0.95), 3.3, 1.2, coul, dessous=True)


def houppe(v, S, couls, n=3, h=6, dy=3):
    """Plumes ou mèches dressées sur la tête."""
    z = S.T.z + S.r[2] * 0.8
    for k in range(n):
        x = (k - (n - 1) / 2) * 3
        coul = couls[k % len(couls)]
        chaine(v, "tete", [(x * 0.4, S.T.y, z, 1.7), (x, S.T.y + dy * 0.5, z + h * 0.65, 1.5), (x * 1.5, S.T.y + dy, z + h - abs(x) * 0.5, 0.6)], coul)


def aigrettes(v, S, c, h=7):
    for s in G:
        chaine(v, "tete", [(s * S.r[0] * 0.6, S.T.y, S.T.z + S.r[2] * 0.6, 2.4), (s * (S.r[0] + 1), S.T.y, S.T.z + S.r[2] + h, 0.6)], c)


def trompe(v, S, c, lg=16, r=3.2, anneau_c=None, bout=None, leve=False):
    T = S.T
    y = T.y - S.r[1] * 0.8
    z = T.z - S.r[2] * 0.1
    if leve:
        pts = [(0, y, z, r), (0, y - 5, z - 5, r * 0.85), (0, y - 10, z - 3, r * 0.72), (0, y - 12, z + 4, r * 0.6), (0, y - 10, z + 9, r * 0.52)]
    else:
        pts = [(0, y, z, r), (0, y - 4, z - lg * 0.35, r * 0.88), (0, y - 5, z - lg * 0.7, r * 0.72), (0, y - 8, z - lg, r * 0.6)]
    chaine(v, "tete", pts, c)
    if anneau_c:
        v.peindre(lambda a, b, d: b < y - 2.2 and int(d + 60) % 4 == 0, anneau_c, parties={"tete"}, de=c)
    if bout:
        q = pts[-1]
        v.tache(q[:3], (3, 3, 3), bout, parties={"tete"}, de=c)
    S.bout = pts[-1]


def defenses(v, S, c="os", lg=8, haut=5, x=3.5):
    y, z = S.T.y - S.r[1] * 0.75, S.T.z - S.r[2] * 0.45
    for s in G:
        chaine(v, "tete", [(s * x, y, z, 1.5), (s * (x + 1.5), y - lg * 0.7, z - 1, 1.3), (s * (x + 1), y - lg, z + haut, 0.5)], c)


# ------------------------------------------------------------------ queues
def queue(v, S, genre, c, c2=None, lg=1.0):
    y, z = S.yq, S.zq
    q = "queue"
    if genre == "pompon":
        boule(v, q, (0, y + 1.5, z), 3.2 * lg, c, p=2.3)
    elif genre == "courte":
        chaine(v, q, [(0, y - 1, z, 2), (0, y + 5 * lg, z + 2 * lg, 0.7)], c)
    elif genre == "fine":  # lion, vache : bout touffu
        chaine(v, q, [(0, y - 1, z, 1.3), (0, y + 5 * lg, z - 1, 1.1), (0, y + 7 * lg, z + 6 * lg, 1), (0, y + 6 * lg, z + 11 * lg, 0.9)], c)
        boule(v, q, (0, y + 6 * lg, z + 13 * lg), 2.6, c2 or c)
    elif genre == "tombante":
        chaine(v, q, [(0, y - 1, z, 1.2), (0, y + 3, z - 2, 1.1), (0, y + 4, z - 9 * lg, 0.9)], c)
        boule(v, q, (0, y + 4, z - 10 * lg), 2.1, c2 or c)
    elif genre == "panache":
        chaine(v, q, [(0, y - 1, z, 2.4), (0, y + 5 * lg, z + 3 * lg, 4.4 * lg), (0, y + 8 * lg, z + 10 * lg, 5.2 * lg), (0, y + 6 * lg, z + 17 * lg, 3.4 * lg), (0, y + 3 * lg, z + 20 * lg, 0.8)], c)
        if c2:
            v.peindre(lambda a, b, d: d > z + 13.5 * lg + (int(a * 7 + b * 13) % 3), c2, parties={q})
    elif genre == "ecureuil":
        chaine(v, q, [(0, y - 1, z, 2.6), (0, y + 6, z + 1, 4.4), (0, y + 9, z + 10, 5.6), (0, y + 6, z + 20, 5.4), (0, y + 11, z + 25, 3), (0, y + 14, z + 22, 1.4)], c)
        if c2:
            v.peindre(lambda a, b, d: abs(a) < 2 and b > y + 6, c2, parties={q})
    elif genre == "longue":
        chaine(v, q, [(0, y - 1, z, 1.9), (0, y + 6 * lg, z - 2, 1.8), (0, y + 10 * lg, z + 4 * lg, 1.7), (0, y + 9 * lg, z + 11 * lg, 1.6), (0, y + 12 * lg, z + 15 * lg, 1.2)], c)
        if c2:
            v.peindre(lambda a, b, d: d > z + 12 * lg, c2, parties={q})
    elif genre == "cheval":
        chaine(v, q, [(0, y - 1, z + 1, 1.8), (0, y + 4, z + 2, 2.6), (0, y + 7, z - 5, 2.9), (0, y + 6, z - 12 * lg, 1)], c)
        if c2:
            v.peindre(lambda a, b, d: int(a * 1.2 + d * 0.3 + 40) % 3 == 0, c2, parties={q})
    elif genre == "roulee":
        for k in range(9):
            a = math.radians(-30 + k * 42)
            v.ell(q, (0, y + 3 - math.cos(a) * 4 * (1 - k * 0.05), z + 5 + math.sin(a) * 4), (2.4, 2.1, 2.1), c)
        if c2:
            v.peindre(lambda a, b, d: b < y + 3 and d > z + 5, c2, parties={q})
    elif genre == "lezard":
        chaine(v, q, [(0, y - 3, z, S.rq), (0, y + 6 * lg, z - 3, S.rq * 0.7), (0, y + 13 * lg, z - 4, S.rq * 0.42), (0, y + 19 * lg, z - 1, 0.7)], c)
        if c2:
            anneaux(v, c2, de=c)
    elif genre == "spirale":  # caméléon
        chaine(v, q, [(0, y - 2, z, 2.6), (0, y + 5, z, 2)], c)
        for k in range(13):
            a = math.radians(-90 + k * 40)
            e = 5 * (1 - k * 0.065)
            v.ell(q, (0, y + 6 + math.cos(a) * e, z + 5 + math.sin(a) * e), (1.6, 1.4, 1.4), c2 if c2 and k % 3 == 2 else c)
    S.bq = (0, y + 6 * lg, z + 11 * lg)


# ------------------------------------------------------------------ gabarits
def quad(v, c, ventre=None, corps=(7, 10, 6.5), haut=8, rx=2.1, ex=0.6, pattec=None, pied=None, tete=(8.5, 7, 7), cou=0, avance=0, rcou=None,
         p=2.4, griffes=None, bracelet=None, tetec=None, dy=0):
    """Quatre pattes. Rend les points d'attache : T (centre de la tête), r, c, yq/zq (queue), dos(y)."""
    zc = haut + corps[2] * 0.62
    v.ell("corps", (0, 3, zc), corps, c, p=p)
    if ventre:
        v.tache((0, 3 - corps[1], zc - 1.5), (corps[0] * 0.72, corps[1] * 0.62, corps[2] * 0.85), ventre, parties={"corps"})
        v.peindre(lambda x, y, z: z < zc - corps[2] * 0.55, ventre, parties={"corps"})
    pattes(v, corps[0] * ex, 3 - corps[1] * 0.56, 3 + corps[1] * 0.56, zc, rx, pattec or c, pied or pattec or c, avant=1.2, griffes=griffes, bracelet=bracelet)
    for n in range(1, 5):  # la patte rejoint le corps : couleur du pelage en haut
        if pattec and pattec != c:
            v.peindre(lambda x, y, z: z > haut * 0.62, c, parties={f"patte{n}"})
    S = NS(c=c, zc=zc, corps=corps, r=tete, yq=3 + corps[1], zq=zc + corps[2] * 0.25, rq=corps[2] * 0.75)
    ty = 3 - corps[1] * 0.72 - avance + dy
    tz = zc + corps[2] * 0.72 + cou + tete[2] * 0.5
    if cou > 3 or avance > 3:
        r0 = rcou or corps[0] * 0.6
        chaine(v, "tete", [(0, 3 - corps[1] * 0.5, zc + corps[2] * 0.2, r0), (0, ty + 1.5, tz - tete[2] * 0.4, r0 * 0.78)], c)
    v.ell("tete", (0, ty, tz), tete, tetec or c, p=2.4)
    S.T = NS(x=0, y=ty, z=tz)
    S.dos = lambda y: zc + corps[2] * max(0, 1 - abs((y - 3) / corps[1]) ** p) ** (1 / p)
    return S


def oiseau(v, c, ventre=None, corps=(7, 7, 7.5), haut=6, tete=(7, 6.5, 6.5), cou=0, avance=2, pat="orange", ecart=3, rp=1, p=2.3, tetec=None, rcou=None, palme=False):
    zc = haut + corps[2] * 0.75
    v.ell("corps", (0, 2, zc), corps, c, p=p)
    if ventre:
        v.tache((0, 2 - corps[1], zc - 1), (corps[0] * 0.78, corps[1] * 0.7, corps[2] * 0.85), ventre, parties={"corps"})
    for n, s in ((1, 1), (2, -1)):
        q = f"patte{n}"
        v.box(q, (s * ecart - rp, 1 - rp, 0), (s * ecart + rp, 1 + rp, zc - 1), pat, dessous=True)
        if palme:
            v.voile(q, [(s * ecart - 2.5, 0), (s * ecart + 2.5, 0), (s * ecart + 2.5, 1), (s * ecart - 2.5, 1)], -4, 5, pat, dessous=True)
        else:
            for dx in (-2, 0, 2):
                v.seg(q, (s * ecart, 0, 0.5), (s * ecart + dx, -4, 0.5), 0.8, 0.8, pat, dessous=True)
            v.seg(q, (s * ecart, 1, 0.5), (s * ecart, 4, 0.5), 0.8, 0.8, pat, dessous=True)
    S = NS(c=c, zc=zc, corps=corps, r=tete, yq=2 + corps[1] * 0.8, zq=zc - 1)
    ty = 2 - avance
    tz = zc + corps[2] * 0.7 + cou + tete[2] * 0.55
    if cou > 2:
        r0 = rcou or corps[0] * 0.42
        ya = 2 - corps[1] * 0.6
        chaine(v, "tete", [(0, ya, zc + corps[2] * 0.2, r0 * 1.15), (0, ya - 2.5, zc + corps[2] * 0.5 + cou * 0.45, r0), (0, ty + 0.5, tz - 1, r0 * 0.9)], c)
    v.ell("tete", (0, ty, tz), tete, tetec or c, p=2.4)
    S.T = NS(x=0, y=ty, z=tz)
    return S


PLUMES = [(0, 0.45), (0.18, 0.85), (0.45, 1), (0.92, 1.04), (0.78, 0.8), (1, 0.72), (0.8, 0.55), (0.93, 0.4), (0.68, 0.33), (0.72, 0.12), (0.45, 0.17), (0.4, -0.08), (0.1, 0.08)]
CUIR = [(0, 0.42), (0.25, 0.88), (0.7, 1), (1, 0.62), (0.83, 0.55), (0.78, 0.2), (0.58, 0.38), (0.42, -0.02), (0.24, 0.28), (0.04, 0.02)]


def ailes(v, S, couls, env=20, h=22, z=None, y=3, genre="plumes", os=None, x0=None, ep=2.4, griffe=None):
    """Ailes ouvertes ; couls = du dos vers le bout (la première est l'os si « os » est absent)."""
    x0 = S.corps[0] * 0.8 if x0 is None else x0
    z = S.zc - h * 0.1 if z is None else z
    for s, n in ((1, "aileG"), (-1, "aileD")):
        if genre in ("plumes", "cuir"):
            pts = [(s * (x0 + a * env), z + b * h) for a, b in (PLUMES if genre == "plumes" else CUIR)]
            v.voile(n, pts, y, ep, couls[0])
            for k, coul in enumerate(couls[1:], 1):
                t = k / len(couls)
                v.peindre(lambda a, b, d: (abs(a) - x0) / env + (0.5 - (d - z) / h) * 0.55 > t, coul, parties={n})
            m = os or couls[0]
            q = [(0, 0.4, 2.2), (0.2, 0.84, 1.8), (0.66 if genre == "cuir" else 0.9, 1, 0.9)]
            chaine(v, n, [(s * (x0 + a * env), y + 0.8, z + b * h, r) for a, b, r in q], m)
            if genre == "cuir":
                for a, b in ((1, 0.62), (0.78, 0.2), (0.42, -0.02)):
                    v.seg(n, (s * (x0 + 0.2 * env), y + 0.8, z + 0.84 * h), (s * (x0 + a * env), y + 0.8, z + b * h), 1.1, 0.8, m)
                if griffe:
                    v.seg(n, (s * (x0 + 0.2 * env), y + 0.8, z + 0.84 * h), (s * (x0 + 0.2 * env), y - 0.5, z + 1.05 * h), 1.2, 0.5, griffe)
        elif genre == "papillon":
            for cx, cz, rx, rz in ((0.5, 0.68, 0.52, 0.42), (0.4, 0.14, 0.4, 0.28)):
                q = (s * (x0 + cx * env), y, z + cz * h)
                for k, coul in enumerate(couls[:3]):
                    e = 1 - k * 0.24
                    v.ell(n, (q[0] + s * k * 0.5, y + 0.8, q[2]), (rx * env * e, ep * 0.6 + k * 0.45, rz * h * e), coul, p=2.2)
            if len(couls) > 3:
                for a, b, e in ((0.62, 0.78, 0.085), (0.45, 0.12, 0.075), (0.84, 0.6, 0.055), (0.8, 0.9, 0.05)):
                    v.ell(n, (s * (x0 + a * env), y + 0.8, z + b * h), (e * env, ep, e * env), couls[3], p=2)
        elif genre == "insecte":
            for a, b, r in ((1, 0.75, 0.19), (0.75, 0.2, 0.14)):
                fin = (s * (x0 + a * env), y + 3, z + b * h)
                m = tuple((p + q) / 2 for p, q in zip((s * x0, y, z), fin))
                v.seg(n, (s * x0, y, z), m, 1, r * env, couls[0])
                v.seg(n, m, fin, r * env, r * env * 0.6, couls[min(1, len(couls) - 1)])
        elif genre == "pliee":
            v.ell(n, (s * (x0 + 1.4), y, z + h * 0.5), (2, env * 0.5, h * 0.5), couls[0], p=2.2)
            for k in range(3):
                v.seg(n, (s * (x0 + 1.6), y + k * 2.2 - 1, z + h * 0.4 - k), (s * (x0 + 2.2), y + env * 0.42 + k * 1.6, z + h * 0.05 + k * 1.4), 1.5, 0.8, couls[min(k + 1, len(couls) - 1)])
        elif genre == "nageoire":
            pts = [(0, 0.5), (0.45, 0.75), (1, 0.6), (0.85, 0.3), (0.5, 0.1), (0.05, 0)]
            v.voile(n, [(s * (x0 + a * env), z + b * h) for a, b in pts], y, ep, couls[0])
            for k, coul in enumerate(couls[1:], 1):
                v.peindre(lambda a, b, d: (abs(a) - x0) / env > k / len(couls), coul, parties={n})


def eventail(v, S, couls, n=5, lg=9, ouvre=26, incl=0.35, r=1.8, y=None, z=None):
    """Plumes de queue en éventail."""
    y = S.yq if y is None else y
    z = S.zq if z is None else z
    for k in range(n):
        a = math.radians((k - (n - 1) / 2) * ouvre)
        coul = couls[min(abs(k - (n - 1) // 2), len(couls) - 1)]
        m = (math.sin(a) * lg * 0.6, y + lg * 0.6 * math.cos(a), z + lg * 0.6 * incl)
        f = (math.sin(a) * lg, y + lg * math.cos(a), z + lg * incl)
        chaine(v, "queue", [(0, y - 1.5, z, r), (*m, r * 1.05), (*f, r * 0.55)], coul)


def poisson(v, c, ventre=None, corps=(5.5, 10, 7), z=9, nageoire=None, queuec=None, p=2.2, caudale=8, dorsale=6, tetec=None, aile=9):
    """Corps de poisson ; la tête est la moitié avant."""
    v.ell("corps", (0, 2, z), corps, c, p=p)
    v.ell("tete", (0, 2 - corps[1] * 0.52, z + 0.3), (corps[0] * 1.04, corps[1] * 0.6, corps[2] * 0.98), tetec or c, p=2.4)
    if ventre:
        v.peindre(lambda x, y, d: d < z - corps[2] * 0.3, ventre, parties={"corps", "tete"})
    nc = nageoire or c
    y1 = 2 + corps[1]
    if caudale:
        k = caudale
        v.seg("queue", (0, y1 - 3, z), (0, y1 + 2, z), corps[2] * 0.42, 1.8, c)
        voile_y(v, "queue", [(y1, z - 1.5), (y1 + k, z - k * 0.95), (y1 + k * 0.62, z), (y1 + k, z + k * 0.95), (y1, z + 1.5)], -1, 2, queuec or nc)
    if dorsale:
        k = dorsale
        haut = z + corps[2] * 0.82
        voile_y(v, "corps", [(-2, haut), (2, haut + k), (6, haut + k * 0.82), (10, haut - 1.5)], -1, 2, nc)
    for s, n in ((1, "aileG"), (-1, "aileD")):
        if aile:
            q = (s * corps[0] * 0.85, 1, z - corps[2] * 0.3)
            v.voile(n, [(q[0], q[2] + 2), (q[0] + s * aile, q[2] + 1), (q[0] + s * aile * 0.8, q[2] - 4), (q[0], q[2] - 2)], 1, 2, nc)
    return NS(c=c, zc=z, corps=corps, r=(corps[0] * 1.04, corps[1] * 0.6, corps[2] * 0.98), T=NS(x=0, y=2 - corps[1] * 0.52, z=z + 0.3), yq=y1, zq=z)


def yeux_cote(v, S, r=2.6, blanc="blanc", iris="noir", dx=0, dy=-1.5, dz=1.5, partie="tete"):
    """Gros yeux sur les côtés (poissons, insectes)."""
    for s in G:
        q = (s * (S.r[0] * 0.86 + dx), S.T.y + dy, S.T.z + dz)
        v.ell(partie, q, (r * 0.8, r, r), blanc, p=2.2)
        v.tache((q[0] + s * r * 0.6, q[1] - r * 0.7, q[2]), (r * 0.9, r * 0.8, r * 0.72), iris, parties={partie}, de=blanc)
        v.box(partie, (q[0] + s * r * 0.55 - 0.5, q[1] - r * 0.9 - 0.5, q[2] + r * 0.2), (q[0] + s * r * 0.55 + 0.5, q[1] - r * 0.9 + 0.5, q[2] + r * 0.2 + 1), "blanc")


def corps_serpent(v, c, ventre=None, tours=2, r=4, rayon=10, cou=14, tete=(6.5, 7, 5), p=2.4, motif=None):
    """Serpent lové : anneaux au sol, cou dressé."""
    pts = []
    n = 13 * tours
    for k in range(n + 1):
        t = k / n
        a = math.radians(90 + 360 * tours * t)
        e = rayon * (1.05 - 0.45 * t)
        pts.append((math.cos(a) * e, 4 + math.sin(a) * e, r * 0.9 + t * r * 1.6 * tours, r * (0.72 + 0.28 * min(1, t * 3))))
    z1 = pts[-1][2]
    chaine(v, "corps", pts, c)
    x0, y0 = pts[0][0], pts[0][1]
    chaine(v, "queue", [(x0, y0, r * 0.9, r * 0.72), (x0 + 6, y0 + 5, r * 0.8, r * 0.5), (x0 + 12, y0 + 5, r * 0.9 + 3, 0.7)], c)
    b = pts[-1]
    chaine(v, "corps", [b, (0, 4, z1 + r * 0.6, r), (0, 0, z1 + cou * 0.55, r * 0.95), (0, -2, z1 + cou, r * 0.92)], c)
    T = NS(x=0, y=-4, z=z1 + cou + tete[2] * 0.7)
    v.ell("tete", (0, T.y, T.z), tete, c, p=p)
    if ventre:
        v.peindre(lambda x, y, z: y < -1 and abs(x) < r * 0.62 and z > z1 + 2, ventre, parties={"corps"})
        v.peindre(lambda x, y, z: z < T.z - tete[2] * 0.4, ventre, parties={"tete"})
    if motif:
        v.peindre(lambda x, y, z: int(math.degrees(math.atan2(y - 4, x)) / 18 + 40) % 3 == 0 and z <= z1 + 2, motif, parties={"corps"}, de=c)
        v.peindre(lambda x, y, z: z > z1 + 2 and int(z) % 5 < 2, motif, parties={"corps"}, de=c)
        anneaux(v, motif, de=c)
    return NS(c=c, zc=z1, corps=(r + 1, rayon, r), r=tete, T=T, yq=4 + rayon, zq=r, z1=z1, cou=cou, rs=r)


def lezard(v, c, ventre=None, corps=(6, 11, 4.5), haut=4, tete=(6.5, 7, 4.8), pied=None, queue_lg=1.0, queue2=None, doigts=True, genre="lezard", ecart=1.25):
    """Pattes écartées, ventre bas."""
    zc = haut + corps[2] * 0.75
    v.ell("corps", (0, 3, zc), corps, c, p=2.3)
    if ventre:
        v.peindre(lambda x, y, z: z < zc - corps[2] * 0.4, ventre, parties={"corps"})
    for n, (s, y) in enumerate(((1, -3), (-1, -3), (1, 9), (-1, 9)), 1):
        q = f"patte{n}"
        x = corps[0]
        chaine(v, q, [(s * x * 0.7, y, zc, 2), (s * x * ecart, y - 0.5, zc + 0.5, 1.8), (s * x * (ecart + 0.18), y - 1.5, 0.8, 1.5)], pied or c, dessous=True)
        if doigts:
            for dx in (-2, 0, 2):
                v.seg(q, (s * x * (ecart + 0.18), y - 2, 0.6), (s * x * (ecart + 0.18) + dx, y - 5, 0.6), 0.8, 0.8, pied or c, dessous=True)
    T = NS(x=0, y=3 - corps[1] - tete[1] * 0.35, z=zc + corps[2] * 0.35 + tete[2] * 0.35)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.5)
    if ventre:
        v.peindre(lambda x, y, z: z < T.z - tete[2] * 0.42, ventre, parties={"tete"})
    S = NS(c=c, zc=zc, corps=corps, r=tete, T=T, yq=3 + corps[1], zq=zc, rq=corps[2] * 0.72)
    S.dos = lambda y: zc + corps[2] * max(0, 1 - abs((y - 3) / corps[1]) ** 2.3) ** (1 / 2.3)
    queue(v, S, genre, c, queue2, lg=queue_lg)
    return S


def corps_singe(v, c, face, corps=(6.5, 5.5, 7.5), haut=7, bras=(2.4, 3), tete=(8, 7, 7), pied=None, poing=None, large=1.0, gorille=False):
    """Primate assis debout, bras posés au sol (patte1 et patte2 = bras)."""
    zc = haut + corps[2] * 0.7
    v.ell("corps", (0, 3, zc), corps, c, p=2.5)
    x = corps[0] * 1.15 * large
    for n, s in ((1, 1), (2, -1)):
        q = f"patte{n}"
        v.ell(q, (s * x, 1, zc + corps[2] * 0.4), (bras[1] * 1.15,) * 3, c, p=2.4)
        chaine(v, q, [(s * x, 1, zc + corps[2] * 0.3, bras[0]), (s * (x + 2), -2, zc * 0.55, bras[0]), (s * (x + 1.5), -4, 2, bras[1])], c, dessous=True)
        v.ell(q, (s * (x + 1.5), -5, 2.2), (bras[1] * 1.05, bras[1] * 1.1, 2.4), poing or face, p=2.6)
    for n, s in ((3, 1), (4, -1)):
        q = f"patte{n}"
        v.ell(q, (s * corps[0] * 0.65, 5, haut * 0.55), (2.9, 3.6, haut * 0.6), c, p=2.4, dessous=True)
        v.box(q, (s * corps[0] * 0.65 - 2.5, 0, 0), (s * corps[0] * 0.65 + 2.5, 7, 2), pied or face, dessous=True)
    T = NS(x=0, y=0 if not gorille else -3, z=zc + corps[2] * (0.8 if not gorille else 0.65) + tete[2] * 0.65)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.4)
    S = NS(c=c, zc=zc, corps=corps, r=tete, T=T, yq=3 + corps[1], zq=haut, rq=2)
    # masque clair en cœur
    for s in G:
        v.tache((s * tete[0] * 0.36, T.y - tete[1], T.z + tete[2] * 0.12), (tete[0] * 0.5, 5, tete[2] * 0.52), face, parties={"tete"})
    v.tache((0, T.y - tete[1], T.z - tete[2] * 0.45), (tete[0] * 0.66, 5, tete[2] * 0.45), face, parties={"tete"})
    S.dos = lambda y: zc + corps[2]
    return S


def bipede(v, c, ventre=None, corps=(6.5, 8, 7), haut=11, cuisse=4, tete=(6.5, 8, 6), cou=5, gueule=True, queue2=None, bras=True, griffes="os", rq=None, qlg=1.0, avance=8):
    """Dinosaure sur deux pattes : corps penché, grosse queue, gueule carrée."""
    zc = haut + corps[2] * 0.55
    v.ell("corps", (0, 3, zc), corps, c, p=2.4)
    for n, s in ((1, 1), (2, -1)):
        q = f"patte{n}"
        x = corps[0] * 0.75
        v.ell(q, (s * x, 4, haut * 0.82), (cuisse * 0.8, cuisse * 1.25, cuisse * 1.35), c, p=2.3)
        chaine(v, q, [(s * x, 5, haut * 0.5, cuisse * 0.6), (s * x, 6, haut * 0.28, cuisse * 0.45), (s * x, 3, 1.5, cuisse * 0.5)], c, dessous=True)
        v.box(q, (s * x - cuisse * 0.7, -1, 0), (s * x + cuisse * 0.7, 5, 2), c, dessous=True)
        for dx in (-cuisse * 0.45, 0, cuisse * 0.45):
            v.box(q, (s * x + dx - 0.5, -3, 0), (s * x + dx + 0.5, -1, 1), griffes)
    T = NS(x=0, y=3 - corps[1] * 0.5 - avance, z=zc + corps[2] * 0.5 + cou + tete[2] * 0.4)
    chaine(v, "tete", [(0, 3 - corps[1] * 0.5, zc + 1, corps[0] * 0.68), (0, T.y + tete[1] * 0.4, T.z - 1, corps[0] * 0.58)], c)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.8)
    S = NS(c=c, zc=zc, corps=corps, r=tete, T=T, yq=3 + corps[1], zq=zc, rq=rq or corps[2] * 0.62)
    S.dos = lambda y: zc + corps[2] * max(0, 1 - abs((y - 3) / corps[1]) ** 2.4) ** (1 / 2.4)
    if gueule:
        y0 = T.y - tete[1]
        v.ell("tete", (0, y0 - 0.5, T.z - 0.8), (tete[0] * 0.82, 4.5, tete[2] * 0.62), c, p=2.8)
        v.ell("tete", (0, T.y - tete[1] * 0.6, T.z - tete[2] * 1.02), (tete[0] * 0.72, tete[1] * 0.85, 1.7), ventre or c, p=2.8)
        for x in range(-int(tete[0] * 0.7), int(tete[0] * 0.7) + 1, 2):
            v.box("tete", (x - 0.5, y0 - 4.6, T.z - tete[2] * 0.72 - 0.8), (x + 0.5, y0 - 3, T.z - tete[2] * 0.72 + 1), "blanc", dessous=True)
        for s in G:
            v.box("tete", (s * 2 - 0.5, y0 - 5.4, T.z + 1), (s * 2 + 0.5, y0 - 3.4, T.z + 2), "noir")
        S.m = NS(x=0, y=y0 - 4.5, z=T.z)
    if ventre:
        v.tache((0, 3 - corps[1], zc - 2), (corps[0] * 0.65, corps[1] * 0.75, corps[2] * 0.9), ventre, parties={"corps"})
    if bras:
        for s, n in ((1, "aileG"), (-1, "aileD")):
            chaine(v, n, [(s * corps[0] * 0.85, -2, zc + 1, 1.7), (s * (corps[0] + 1.5), -5, zc - 2, 1.4), (s * (corps[0] + 0.5), -8, zc - 1, 1.2)], c)
            for d in (-1, 1):
                v.box(n, (s * (corps[0] + 0.5) + d - 0.5, -10, zc - 2), (s * (corps[0] + 0.5) + d + 0.5, -8.5, zc - 1), griffes)
    queue(v, S, "lezard", c, queue2, lg=qlg)
    return S


def tortue(v, c, carapace, bord, corps=(9, 10, 6), haut=5, tete=(6, 6, 5.5), dessin=None, pied=None):
    zc = haut + 1
    v.forme("corps", (-corps[0], 3 - corps[1], zc), (corps[0], 3 + corps[1], zc + corps[2] * 1.4),
            lambda x, y, z: abs(x / corps[0]) ** 2.3 + abs((y - 3) / corps[1]) ** 2.3 + max(0, (z - zc) / (corps[2] * 1.35)) ** 2.1 <= 1, carapace)
    v.ell("corps", (0, 3, zc), (corps[0] * 1.08, corps[1] * 1.08, 1.6), bord, p=2.6)
    v.ell("corps", (0, 3, zc - 1.5), (corps[0] * 0.85, corps[1] * 0.85, 2), c, p=2.6, dessous=True)
    if dessin:  # écailles hexagonales
        def trait(x, y, z):
            a = int(y / 5 + 20)
            return z > zc + 1.6 and (abs((y + 100) % 5) < 1 or abs((x + 100 + (a % 2) * 3) % 6) < 1)
        v.peindre(trait, dessin, parties={"corps"}, de=carapace)
    for n, (s, y) in enumerate(((1, -4), (-1, -4), (1, 10), (-1, 10)), 1):
        q = f"patte{n}"
        v.ell(q, (s * corps[0] * 0.78, y, haut * 0.5), (2.8, 3, haut * 0.62), pied or c, p=2.8, dessous=True)
        for dx in (-1.5, 0.5):
            v.box(q, (s * corps[0] * 0.78 + dx, y - 4, 0), (s * corps[0] * 0.78 + dx + 1, y - 2.5, 1), "os")
    T = NS(x=0, y=3 - corps[1] - tete[1] * 0.75, z=zc + 2 + tete[2] * 0.6)
    chaine(v, "tete", [(0, 3 - corps[1] * 0.7, zc + 1, 3.2), (0, T.y + 2, T.z - 1.5, 3)], c)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.4)
    S = NS(c=c, zc=zc + corps[2] * 0.6, corps=corps, r=tete, T=T, yq=3 + corps[1], zq=zc - 0.5, rq=2, haut=zc + corps[2] * 1.35)
    chaine(v, "queue", [(0, S.yq - 1, S.zq, 1.9), (0, S.yq + 5, S.zq - 1, 0.6)], c)
    S.dos = lambda y: zc + corps[2] * 1.35 * max(0, 1 - abs((y - 3) / corps[1]) ** 2.3) ** (1 / 2.1)
    return S


def corps_escargot(v, c, coquille_c, raie, r=9, tete=(5, 5, 4.6), yeux="blanc", ventre=None):
    v.ell("corps", (0, 3, 2.5), (5, 13, 3.2), c, p=2.5)
    if ventre:
        v.peindre(lambda x, y, z: z < 1.5, ventre, parties={"corps"})
    q = (0, 6, 4 + r * 0.85)

    def test(x, y, z):
        d = math.hypot((y - q[1]), (z - q[2]))
        return d <= r and abs(x) <= 5.5 * math.sqrt(max(0, 1 - (d / r) ** 2.4)) + 0.6
    v.forme("corps", (-7, q[1] - r, q[2] - r), (7, q[1] + r, q[2] + r), test, coquille_c)

    def spire(x, y, z):
        d, a = math.hypot(y - q[1], z - q[2]), math.atan2(z - q[2], y - q[1])
        return abs(x) > 1.5 and (d / r * 2.6 - a / math.tau) % 1 < 0.3
    v.peindre(spire, raie, parties={"corps"}, de=coquille_c)
    T = NS(x=0, y=-9, z=6.5)
    chaine(v, "tete", [(0, -5, 3, 4), (0, -8, 6, 4)], c)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.4)
    for s in G:
        v.seg("tete", (s * 2.6, T.y, T.z + 3), (s * 4, T.y - 1, T.z + 9), 1.2, 1, c)
        boule(v, "tete", (s * 4, T.y - 1, T.z + 11), 3, yeux, p=2.3)
        v.tache((s * 3.6, T.y - 4, T.z + 11), (1.7, 1.6, 1.9), "noir", parties={"tete"}, de=yeux)
        v.box("tete", (s * 3.6 - 0.5, T.y - 5, T.z + 11), (s * 3.6 + 0.5, T.y - 3, T.z + 12), "blanc")
    v.motif("tete", -2, int(T.z), ["n..n", ".nn."], {"n": "noir"})
    joues(v, 2, int(T.z) + 1)
    S = NS(c=c, zc=q[2], corps=(5.5, r, r), r=tete, T=T, yq=14, zq=2.5, rq=2.4, q=q, R=r)
    chaine(v, "queue", [(0, 12, 2.4, 2.8), (0, 20, 1.4, 0.8)], c)
    return S


def insecte(v, c, dos=None, corps=(7, 9, 6), haut=5, tete=(6, 5, 5), patte="noir", tetec=None, n=3):
    """Trois paires de pattes ; élytres en « dos »."""
    zc = haut + corps[2] * 0.5
    v.ell("corps", (0, 4, zc), corps, dos or c, p=2.3)
    v.peindre(lambda x, y, z: z < zc - corps[2] * 0.3, c, parties={"corps"})
    noms = {0: (1, 2), 1: (3, 4), 2: (3, 4)}
    for k in range(n):
        y = -1 + k * (corps[1] * 1.1 / max(1, n - 1))
        for s, q in zip(G, noms[k]):
            chaine(v, f"patte{q}", [(s * corps[0] * 0.7, y, zc - 1, 1.4), (s * (corps[0] + 3), y + (k - 1) * 1.5, zc + 1, 1.2), (s * (corps[0] + 5), y + (k - 1) * 3, 0.6, 0.9)], patte, dessous=True)
    T = NS(x=0, y=4 - corps[1] - tete[1] * 0.45, z=zc + 0.5)
    v.ell("tete", (0, T.y, T.z), tete, tetec or c, p=2.4)
    S = NS(c=c, zc=zc, corps=corps, r=tete, T=T, yq=4 + corps[1], zq=zc, rq=2)
    S.dos = lambda y: zc + corps[2] * max(0, 1 - abs((y - 4) / corps[1]) ** 2.3) ** (1 / 2.3)
    return S


def antennes(v, S, c, bout, h=8, x=2.5, ecart=3, r=1.6):
    z = S.T.z + S.r[2] * 0.8
    for s in G:
        chaine(v, "tete", [(s * x, S.T.y - 1, z, 0.9), (s * (x + ecart * 0.6), S.T.y - 2, z + h * 0.6, 0.8), (s * (x + ecart), S.T.y - 4, z + h, 0.8)], c)
        boule(v, "tete", (s * (x + ecart), S.T.y - 4, z + h), r, bout)


def arachnide(v, c, c2, corps=(7, 7, 6), abdomen=(8, 9, 8), haut=8, bout=None, r=1.5, large=17):
    """Huit pattes groupées en quatre parties."""
    zc = haut + 2
    v.ell("tete", (0, -5, zc + 1), corps, c, p=2.3)
    v.ell("corps", (0, 9, zc + 3), abdomen, c, p=2.2)
    v.ell("corps", (0, 1, zc), (4, 4, 3.5), c, p=2.2, dessous=True)
    for k, y in enumerate((-6, -2, 2, 6)):
        for s in G:
            q = f"patte{(1 if s > 0 else 2) + (2 if k > 1 else 0)}"
            dy = (k - 1.5) * 5
            chaine(v, q, [(s * 4, y * 0.6 - 1, zc, r), (s * large * 0.55, y + dy * 0.5, zc + 8, r), (s * large * 0.85, y + dy * 0.8, zc + 1, r * 0.9), (s * large, y + dy, 0.6, r * 0.6)], c, dessous=True)
            v.peindre(lambda x, a, z: abs(x) > large * 0.42 and int(z + 40) % 5 < 2, c2, parties={q}, de=c)
            if bout:
                v.peindre(lambda x, a, z: z < 3, bout, parties={q})
    return NS(c=c, zc=zc, corps=corps, r=corps, T=NS(x=0, y=-5, z=zc + 1), yq=9 + abdomen[1], zq=zc + 3, abd=(0, 9, zc + 3), ra=abdomen)


def crustace(v, c, c2, corps=(10, 8, 5), haut=5, pince=None, taille=1.0, dard=None):
    """Crabe ou scorpion : pinces en aileG/aileD, pattes groupées en quatre."""
    zc = haut + corps[2] * 0.5
    v.ell("corps", (0, 3, zc), corps, c, p=2.4)
    v.peindre(lambda x, y, z: z < zc - corps[2] * 0.35, c2, parties={"corps"})
    T = NS(x=0, y=3 - corps[1] * 0.72, z=zc + 0.5)
    v.ell("tete", (0, T.y, T.z), (corps[0] * 0.72, corps[1] * 0.5, corps[2] * 0.9), c, p=2.5)
    pc = pince or c
    for s, n in ((1, "aileG"), (-1, "aileD")):
        x = corps[0]
        t = taille
        chaine(v, n, [(s * x * 0.85, -2, zc, 2.2 * t), (s * (x + 5 * t), -6, zc, 2 * t), (s * (x + 5 * t), -10, zc + 3, 2.2 * t)], c2)
        q = (s * (x + 5 * t), -13, zc + 6 * t)
        v.ell(n, q, (4.6 * t, 3.6 * t, 5.6 * t), pc, p=2.3)
        for k in list(v.c):
            a, b, d = (e + 0.5 for e in k)
            if v.c[k][0] == n and v.c[k][1] == pc and d > q[2] and abs(a - q[0]) < (d - q[2]) * 0.42:
                del v.c[k]
    for k in range(3):
        for s in G:
            q = f"patte{(1 if s > 0 else 2) + (0 if k == 0 else 2)}"
            y = 1 + k * 4
            chaine(v, q, [(s * corps[0] * 0.8, y, zc, 1.6), (s * (corps[0] + 4), y + k - 1, zc + 2, 1.5), (s * (corps[0] + 6), y + (k - 1) * 2, 0.6, 0.8)], c2, dessous=True)
    S = NS(c=c, zc=zc, corps=corps, r=(corps[0] * 0.72, corps[1] * 0.5, corps[2] * 0.9), T=T, yq=3 + corps[1], zq=zc, rq=3)
    if dard:
        pts = [(0, S.yq - 2, zc, 3.4), (0, S.yq + 6, zc + 3, 3), (0, S.yq + 9, zc + 11, 2.7), (0, S.yq + 5, zc + 18, 2.4), (0, S.yq - 2, zc + 20, 2.8)]
        chaine(v, "queue", pts, c)
        v.peindre(lambda x, y, z: int(y * 0.6 + z * 0.8 + 40) % 4 == 0, c2, parties={"queue"}, de=c)
        v.seg("queue", (0, S.yq - 3, zc + 19), (0, S.yq - 7, zc + 14), 1.9, 0.4, dard)
    S.dos = lambda y: zc + corps[2] * max(0, 1 - abs((y - 3) / corps[1]) ** 2.4) ** (1 / 2.4)
    return S


def tentacules(v, c, bout, n=8, r=2.4, R=7, z=8, lg=8, ouvre=1.8, leve=3):
    """Bras rayonnants : avant dans patte1/2, arrière dans patte3/4."""
    for k in range(n):
        a = math.tau * (k + 0.5) / n
        dx, dy = math.sin(a), -math.cos(a)
        q = f"patte{(1 if dx > 0 else 2) + (0 if dy < 0 else 2)}"
        b = (dx * R * ouvre, 2 + dy * R * ouvre)
        chaine(v, q, [(dx * R * 0.6, 2 + dy * R * 0.6, z, r), (dx * R * 1.15, 2 + dy * R * 1.15, z * 0.35, r * 0.95), (*b, r * 0.7, r * 0.8), (b[0] + dx * lg * 0.5, b[1] + dy * lg * 0.5, leve, 0.8)], c, dessous=True)
        v.tache((b[0] + dx * lg * 0.4, b[1] + dy * lg * 0.4, leve), (3, 3, 3), bout, parties={q}, de=c)


def cloche(v, c, bord, r=9, z=16, h=8, filets=("rose",), lg=14, tete=True):
    """Méduse : cloche (tete) et filaments (patte1..4)."""
    v.forme("tete", (-r, 2 - r, z - 2), (r, 2 + r, z + h),
            lambda x, y, d: d > z - 1.5 and (x / r) ** 2 + ((y - 2) / r) ** 2 + (max(0, d - z) / h) ** 2.2 <= 1, c)
    v.forme("corps", (-r - 1, 1 - r, z - 3), (r + 1, 3 + r, z - 0.5),
            lambda x, y, d: (r * 0.62) <= math.hypot(x, y - 2) <= r * 1.04 + 0.6 * math.cos(math.atan2(y - 2, x) * 10), bord)
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        dx, dy = math.sin(a), -math.cos(a)
        q = f"patte{(1 if dx > 0 else 2) + (0 if dy < 0 else 2)}"
        coul = filets[k % len(filets)]
        e = r * 0.72
        pts = [(dx * e + math.sin(t * 1.9 + k) * 1.3, 2 + dy * e, z - 2 - lg * t / 4 * (1 if k % 2 else 0.8), 1.5 - t * 0.22) for t in range(5)]
        chaine(v, q, pts, coul, dessous=True)
    return NS(c=c, zc=z, corps=(r, r, h), r=(r, r, h), T=NS(x=0, y=2, z=z + h * 0.3), yq=2 + r, zq=z)


def corps_dragon(v, c, ventre, aile, os, corne, crete_c, corps=(8, 10, 8), haut=8, cou=8, tete=(8, 7, 6.5), rx=2.8, env=20, h=20, iris="soufre", griffes="blanc",
           cornes_g="arriere", ch=8, queue_g="fleche", bracelet=None, pied=None, gemme=None, y_aile=5, crete_lg=5, museau_c=None, yeux=None, qlg=1.0, sans_ailes=False, cuir="cuir"):
    """Dragon ailé à quatre pattes."""
    S = quad(v, c, corps=corps, haut=haut, rx=rx, cou=cou, avance=3 if cou > 5 else 1.5, tete=tete, griffes=griffes, bracelet=bracelet, pied=pied, rcou=corps[0] * 0.62)
    zc = S.zc
    for n, (s, y) in enumerate(((1, 3 - corps[1] * 0.56), (-1, 3 - corps[1] * 0.56), (1, 3 + corps[1] * 0.56), (-1, 3 + corps[1] * 0.56)), 1):
        v.ell(f"patte{n}", (s * corps[0] * 0.78, y, zc - corps[2] * 0.3), (rx * 1.25, rx * 1.5, rx * 1.6), c, p=2.3)
    # plastron rayé
    v.peindre(lambda x, y, z: y < 3 - corps[1] * 0.35 and abs(x) < corps[0] * 0.62 and z < zc + corps[2] * 0.6, ventre, parties={"corps"})
    v.peindre(lambda x, y, z: y < S.T.y + 2 and abs(x) < corps[0] * 0.4 and z < S.T.z - tete[2] * 0.5, ventre, parties={"tete"}, de=c)
    v.peindre(lambda x, y, z: int(z) % 3 == 0, ventre + "-", parties={"corps"}, de=ventre)
    museau(v, S, r=(tete[0] * 0.62, 4.2, tete[2] * 0.5), coul=museau_c or c, nez=None, dz=-0.35)
    v.box("tete", (-tete[0] * 0.45, S.m.y + 1, S.m.z - tete[2] * 0.55 - 1), (tete[0] * 0.45, S.T.y - 2, S.m.z - tete[2] * 0.42), ventre)
    for s in G:
        v.box("tete", (s * 2.5 - 0.5, S.m.y - 0.6, S.m.z + 1), (s * 2.5 + 0.5, S.m.y + 1, S.m.z + 2), "noir")
        v.box("tete", (s * tete[0] * 0.42 - 0.5, S.m.y - 0.2, S.m.z - tete[2] * 0.42 - 1), (s * tete[0] * 0.42 + 0.5, S.m.y + 1.5, S.m.z - tete[2] * 0.42 + 0.6), "blanc")
        v.seg("tete", (s * tete[0] * 0.75, S.T.y + 1, S.T.z - 1), (s * (tete[0] + 5), S.T.y + 5, S.T.z), 2, 0.5, crete_c or c)
    visage(v, S, iris=iris, **(yeux or dict(x=2, l=5 if tete[0] >= 7.5 else 4, h=5)))
    if cornes_g:
        cornes(v, S, cornes_g, corne[0], corne[1] if len(corne) > 1 else None, h=ch)
    if crete_c and crete_lg:
        ys = [3 - corps[1] * 0.35 + k * 5 for k in range(max(2, int(corps[1] * 1.3 / 5) + 1))]
        crete(v, "corps", [(y, S.dos(y)) for y in ys], crete_c, lg=crete_lg)
        if cou > 5:
            for t in (0.35, 0.8):
                y = 3 - corps[1] * 0.5 + (S.T.y - 3 + corps[1] * 0.5) * t + corps[0] * 0.5
                z = zc + corps[2] * 0.2 + (S.T.z - zc) * t
                v.seg("tete", (0, y, z), (0, y + 4, z + 2.5), 1.6, 0.4, crete_c)
    if not sans_ailes:
        ailes(v, S, aile, env=env, h=h, z=zc - h * 0.05, y=y_aile, genre=cuir, os=os, griffe=corne[0])
    y, z, r = S.yq, zc - 1, corps[2] * 0.55
    q = [(0, y - 2, z, r), (0, y + 6 * qlg, z - 5, r * 0.74), (0, y + 13 * qlg, z - 4, r * 0.52), (0, y + 16 * qlg, z + 4 * qlg, r * 0.36), (0, y + 14 * qlg, z + 10 * qlg, 1.1)]
    q = [(a, b, max(d, e * 0.9), e) for a, b, d, e in q]
    chaine(v, "queue", q, c)
    S.bq = q[-1]
    b = S.bq
    if queue_g == "fleche":
        v.voile("queue", [(-5, b[2] - 1), (0, b[2] + 8), (5, b[2] - 1), (0, b[2] + 1)], b[1] - 1, 2, crete_c)
    elif queue_g == "massue":
        boule(v, "queue", b[:3], 3.6, crete_c or c, p=2.4)
        for d in ((4, 0, 1), (-4, 0, 1), (0, 4, 2), (0, 0, 5)):
            v.seg("queue", b[:3], (b[0] + d[0] * 1.5, b[1] + d[1] * 1.5, b[2] + d[2] * 1.5), 1.6, 0.4, corne[0])
    elif queue_g == "flamme":
        flamme(v, "queue", b[:3], 3.4)
    if gemme:
        N["etoile"](v, "corps", (0, 3 - corps[1] - 0.5, zc + 1), 3, gemme, ep=1.2)
    return S


def long_dragon(v, c, ventre, crete_c, criniere_c, corne, r=4.2, tete=(7.5, 7, 6.5), haut=1.0, iris="soufre", griffe="or", perle=None, ondes=2, pattec=None, cornes_g="bois", ch=9, lg=1.0, moustache=None):
    """Dragon serpentin (sans ailes) qui ondule en l'air ; tout le corps est « corps », la queue suit."""
    pts = []
    n = round(9 * ondes) + 6
    H = 24 * haut
    for k in range(n + 1):
        t = k / n
        x = math.sin(t * math.pi * ondes * 1.05 + 0.4) * 9 * lg * (1 - t * 0.55)
        y = 20 * lg - 26 * lg * t
        z = r + 2 + H * (t ** 1.7) + math.sin(t * math.pi * ondes) * 2
        pts.append((x, y, z, r * (0.62 + 0.38 * min(1, t * 2.2))))
    coupe = len(pts) // 4
    chaine(v, "corps", pts[coupe:], c)
    a = pts[0]
    chaine(v, "queue", [(a[0] * 1.3, a[1] + 8, a[2] + 5, 0.9)] + pts[:coupe + 1], c)
    # ventre strié et crête, le long du corps
    for p0, p1 in zip(pts, pts[1:]):
        for t in (0, 0.5):
            q = [p0[i] + (p1[i] - p0[i]) * t for i in range(4)]
            v.tache((q[0], q[1] - q[3] * 0.4, q[2] - q[3] * 0.85), (q[3] * 0.75, q[3] * 0.7, q[3] * 0.62), ventre, de=c)
    for k, q in enumerate(pts[1:-1]):
        partie = "queue" if k + 1 < coupe else "corps"
        if k % 2 == 0:
            v.seg(partie, (q[0], q[1], q[2] + q[3] - 1), (q[0], q[1] + 2.5, q[2] + q[3] + 3.4), 1.5, 0.4, crete_c)
    boule(v, "queue", (a[0] * 1.3, a[1] + 9, a[2] + 6), 2.6, criniere_c)
    v.seg("queue", (a[0] * 1.3, a[1] + 9, a[2] + 6), (a[0] * 1.5, a[1] + 14, a[2] + 11), 2.2, 0.4, criniere_c)
    f = pts[-1]
    T = NS(x=0, y=f[1] - 3, z=f[2] + tete[2] * 0.7)
    chaine(v, "corps", [f, (0, T.y + 3, T.z - 2, r)], c)
    v.ell("tete", (0, T.y, T.z), tete, c, p=2.5)
    S = NS(c=c, zc=f[2], corps=(r + 1, 20, r), r=tete, T=T, yq=a[1], zq=a[2], rq=2, pts=pts)
    museau(v, S, r=(tete[0] * 0.66, 4.8, tete[2] * 0.48), nez=None, dz=-0.38)
    v.box("tete", (-tete[0] * 0.46, S.m.y + 1.5, S.m.z - tete[2] * 0.55 - 1), (tete[0] * 0.46, T.y - 2, S.m.z - tete[2] * 0.42), ventre)
    for s in G:
        boule(v, "tete", (s * 2.4, S.m.y + 0.4, S.m.z + 1.6), 1.6, criniere_c)
        v.box("tete", (s * tete[0] * 0.45 - 0.5, S.m.y - 0.2, S.m.z - tete[2] * 0.42 - 1), (s * tete[0] * 0.45 + 0.5, S.m.y + 1.5, S.m.z - tete[2] * 0.42 + 0.6), "blanc")
        chaine(v, "tete", [(s * 3.6, S.m.y + 1, S.m.z + 0.5, 0.9), (s * 9, S.m.y - 3, S.m.z - 2, 0.8), (s * 13, S.m.y - 1, S.m.z + 3, 0.7)], moustache or criniere_c)
        for z, l in ((3, 6), (-1, 7), (-5, 5)):
            v.seg("tete", (s * tete[0] * 0.7, T.y + 2, T.z + z), (s * (tete[0] + l), T.y + 6, T.z + z + 1.5), 2.3, 0.5, criniere_c)
    for k in range(4):
        v.seg("tete", (0, T.y + 1 + k * 1.6, T.z + tete[2] * 0.8 - k * 1.5), (0, T.y + 6 + k * 2, T.z + tete[2] + 3 - k * 2.2), 2.4, 0.5, criniere_c)
    visage(v, S, iris=iris, x=2, l=5, h=5)
    cornes(v, S, cornes_g, corne, h=ch)
    for n, (k, s) in enumerate(((0.8, 1), (0.8, -1), (0.35, 1), (0.35, -1)), 1):
        q = pts[int(k * (len(pts) - 1))]
        b = (q[0] + s * (q[3] + 4), q[1] - 3, max(2, q[2] - q[3] - 3))
        chaine(v, f"patte{n}", [(q[0] + s * q[3] * 0.8, q[1], q[2], 2.1), (b[0], b[1] + 2, b[2] + 3, 1.8), (*b, 1.7)], pattec or c, dessous=True)
        for d in (-1.8, 0, 1.8):
            v.seg(f"patte{n}", b, (b[0] + d, b[1] - 3.2, b[2] - 1), 0.8, 0.6, griffe)
    if perle:
        boule(v, "corps", (0, S.m.y - 6, S.m.z - 9), 3.4, perle)
        for d in G:
            boule(v, "corps", (d * 4.5, S.m.y - 6, S.m.z - 9), 1.2, crete_c)
    return S


def fantome(v, c, bas, r=8, h=20, z=4, bras=True, pointes=6):
    """Drapé flottant : tête et corps d'une pièce, bas en vagues."""
    def test(x, y, d):
        a = math.atan2(y - 2, x)
        fond = z + 2.2 * math.cos(a * pointes) + 2
        t = max(0, (d - (z + h - r)) / r)
        return d > fond and math.hypot(x, y - 2) <= r * (1 + 0.1 * math.cos(a * pointes) * max(0, 1 - (d - z) / 7)) * math.sqrt(max(0, 1 - t * t))
    v.forme("tete", (-r - 1, 1 - r, z), (r + 1, 3 + r, z + h), test, c)
    v.peindre(lambda x, y, d: d < z + 5, bas, parties={"tete"})
    v.ell("corps", (0, 2, z + 5), (r * 0.7, r * 0.7, 4), c, dessous=True)
    if bras:
        for s, n in ((1, "aileG"), (-1, "aileD")):
            chaine(v, n, [(s * r * 0.85, 1, z + h * 0.45, 2.4), (s * (r + 4), -2, z + h * 0.5, 2.2), (s * (r + 5), -4, z + h * 0.62, 1.8)], c)
    return NS(c=c, zc=z + h * 0.4, corps=(r, r, h / 2), r=(r, r, r), T=NS(x=0, y=2, z=z + h - r), yq=2 + r, zq=z + 4, rq=3)


def robot(v, c, c2, lueur, corps=(9, 6.5, 8), haut=9, tete=(7, 6, 5.5), poing=4.2, accent="or"):
    """Humanoïde massif : golem, minotaure, mécha (patte1/2 = bras, patte3/4 = jambes)."""
    zc = haut + corps[2] * 0.85
    v.ell("corps", (0, 2, zc), corps, c, p=3.6)
    v.ell("corps", (0, 2, haut), (corps[0] * 0.62, corps[1] * 0.8, 3.4), c2, p=3)
    for n, s in ((1, 1), (2, -1)):
        q = f"patte{n}"
        x = corps[0] + 3
        v.ell(q, (s * x, 1, zc + corps[2] * 0.45), (4.6, 4.6, 4.4), c, p=3)
        chaine(v, q, [(s * (x + 0.6), 1, zc, 2.4), (s * (x + 1.6), -2, zc * 0.55, 2.4)], c2, dessous=True)
        v.ell(q, (s * (x + 2), -3, max(poing, zc * 0.32)), (poing, poing * 1.1, poing * 1.1), c, p=3.2)
    for n, s in ((3, 1), (4, -1)):
        q = f"patte{n}"
        x = corps[0] * 0.5
        v.box(q, (s * x - 2.6, 0, 0), (s * x + 2.6, 5, haut), c2, dessous=True)
        v.box(q, (s * x - 3.4, -3, 0), (s * x + 3.4, 6, 3), c, dessous=True)
        v.box(q, (s * x - 3.4, -3, 3), (s * x + 3.4, -2, 4), accent, dessous=True)
    T = NS(x=0, y=-0.5, z=zc + corps[2] + tete[2] * 0.75)
    v.ell("tete", (0, T.y, T.z), tete, c, p=3)
    return NS(c=c, zc=zc, corps=corps, r=tete, T=T, yq=2 + corps[1], zq=haut, rq=2, lueur=lueur)


def arbre(v, p, c, h, r, tronc="brun", feuilles=("vert", "vertf"), fruits=None):
    v.seg(p, c, (c[0], c[1], c[2] + h), r * 0.3, r * 0.24, tronc)
    for k, (dx, dy, dz, e) in enumerate(((0, 0, 0, 1), (0.6, 0.1, -0.35, 0.68), (-0.6, -0.1, -0.3, 0.72), (0.1, 0.5, 0.35, 0.6))):
        v.ell(p, (c[0] + dx * r, c[1] + dy * r, c[2] + h + r * 0.5 + dz * r), (r * e, r * e, r * e * 0.85), feuilles[k % len(feuilles)], p=2.3)
    if fruits:
        for k in range(6):
            a = k * 1.9
            boule(v, p, (c[0] + math.cos(a) * r * 0.9, c[1] - abs(math.sin(a)) * r * 0.9, c[2] + h + r * (0.2 + 0.12 * k)), 1.3, fruits)
