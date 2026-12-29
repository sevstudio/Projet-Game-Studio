"""
Rôle    : fabrique la texture commune des 27 objets de décor (assets/decor/atlas_decor.png, 1024 x 1024).
          Matières peintes par le calcul (bois, velours, pierre...) et motifs découpés dans les planches de Romain
          (Gemini) : portraits, tapisserie, paravent, papier peint, globe. Une seule image pour tout : léger sur téléphone.
          Usage : python outils-3d/atlas.py "<dossier 06-Styles-valides/images>"
Origine : ÉCRIT PAR CLAUDE
Auteur  : Romain Lesur
Date    : 2026-12-29
"""
import pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = pathlib.Path(sys.argv[1])
SORTIE = pathlib.Path(__file__).resolve().parent.parent / "assets" / "decor" / "atlas_decor.png"
N, T = 1024, 128  # atlas, case
rng = np.random.default_rng(7)
atlas = Image.new("RGB", (N, N), (60, 40, 28))

def bruit(w, h, ex, ey):
    """Bruit doux 0..1, étiré (ex, ey = taille des taches en pixels)."""
    petit = rng.random((max(2, h // ey + 2), max(2, w // ex + 2)))
    im = Image.fromarray((petit * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
    return np.asarray(im, dtype=float) / 255

def matiere(base, ex, ey, force, grain=0.05, haut=None):
    b = np.array(base, dtype=float)
    v = 1 + force * (bruit(T, T, ex, ey) - 0.5) * 2 + force * 0.6 * (bruit(T, T, max(2, ex // 3), max(2, ey // 3)) - 0.5) * 2
    v += grain * (rng.random((T, T)) - 0.5) * 2
    # lumière peinte : un peu plus claire en haut de la case, plus sombre en bas
    v *= np.linspace(1.12, 0.86, T)[:, None]
    return Image.fromarray(np.clip(b[None, None, :] * v[..., None], 0, 255).astype("uint8"))

def bois(base):
    im = matiere(base, 60, 4, 0.28, 0.05)       # veines horizontales
    d = ImageDraw.Draw(im)
    for _ in range(7):
        y = int(rng.integers(4, T - 4)); x = int(rng.integers(0, T - 30))
        d.line([(x, y), (x + int(rng.integers(20, 60)), y + int(rng.integers(-1, 2)))], fill=tuple(int(c * 0.55) for c in base), width=1)
    return im

def poser(im, col, lig, w=1, h=1):
    atlas.paste(im.resize((T * w, T * h), Image.LANCZOS), (col * T, lig * T))

# --- ligne 0 et 1 : matières ---
poser(bois((74, 45, 29)), 0, 0)             # bois
poser(bois((106, 69, 45)), 1, 0)            # boisclair
poser(matiere((100, 28, 38), 18, 24, 0.16, 0.07), 2, 0)   # velours
poser(matiere((126, 40, 52), 30, 30, 0.16, 0.06), 3, 0)   # veloursclair
poser(matiere((198, 184, 152), 26, 26, 0.13, 0.05), 4, 0) # ivoire
poser(matiere((128, 121, 114), 22, 18, 0.20, 0.10), 5, 0) # pierre
poser(matiere((166, 130, 66), 20, 40, 0.24, 0.05), 6, 0)  # or
poser(matiere((86, 82, 78), 24, 14, 0.18, 0.08), 7, 0)    # fer

poser(matiere((40, 36, 34), 20, 40, 0.20, 0.06), 0, 1)    # noir (manteau, suie, feutre)
poser(matiere((48, 62, 48), 24, 24, 0.18, 0.05), 1, 1)    # vert (reliures)
poser(matiere((112, 88, 54), 10, 8, 0.24, 0.10), 2, 1)    # feuille morte
poser(matiere((236, 138, 52), 30, 30, 0.22, 0.02), 3, 1)  # flamme
vitre = matiere((44, 56, 74), 40, 40, 0.30, 0.03); d = ImageDraw.Draw(vitre)
for x0 in (18, 60, 96): d.line([(x0, 128), (x0 + 40, 0)], fill=(78, 92, 112), width=6)
poser(vitre.filter(ImageFilter.GaussianBlur(1.5)), 4, 1)  # vitre
miroir = matiere((142, 152, 154), 50, 50, 0.16, 0.03); d = ImageDraw.Draw(miroir)
d.line([(0, 40), (52, 62), (70, 58), (128, 96)], fill=(70, 76, 78), width=2); d.line([(52, 62), (44, 128)], fill=(70, 76, 78), width=2); d.line([(70, 58), (104, 0)], fill=(70, 76, 78), width=2)
poser(miroir, 5, 1)                                       # miroir
osier = Image.new("RGB", (T, T), (70, 48, 28)); d = ImageDraw.Draw(osier)
for j in range(16):
    for i in range(9):
        x = i * 16 - (8 if j % 2 else 0); c = int(rng.integers(-14, 15))
        d.ellipse([x, j * 8, x + 15, j * 8 + 7], fill=(146 + c, 108 + c, 66 + c), outline=(66, 44, 26))
poser(osier, 6, 1)                                        # osier
pages = matiere((206, 190, 152), 60, 3, 0.10, 0.03); d = ImageDraw.Draw(pages)
for y in range(4, T, 5): d.line([(0, y), (T, y)], fill=(160, 142, 104), width=1)
poser(pages, 7, 1)                                        # pages (tranche d'un livre)

# --- ligne 2 : matières à motif ---
capiton = matiere((116, 34, 46), 40, 40, 0.10, 0.05); d = ImageDraw.Draw(capiton)
for j in range(-1, 6):
    for i in range(-1, 6):
        x, y = i * 26 + (13 if j % 2 else 0), j * 26
        d.line([(x, y), (x + 13, y + 26)], fill=(70, 16, 26), width=2); d.line([(x, y), (x - 13, y + 26)], fill=(70, 16, 26), width=2)
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(58, 12, 20)); d.ellipse([x - 2, y - 3, x + 1, y], fill=(176, 84, 94))
poser(capiton, 0, 2)                                      # capiton
reliures = Image.new("RGB", (T, T), (28, 18, 14)); d = ImageDraw.Draw(reliures); x = 0
while x < T:
    l = int(rng.integers(9, 17)); h = int(rng.integers(0, 22))
    c = [(104, 32, 38), (88, 58, 36), (50, 64, 48), (72, 44, 32), (120, 88, 52), (70, 24, 32)][int(rng.integers(0, 6))]
    d.rectangle([x, h, x + l - 2, T], fill=c); d.line([(x + 1, h), (x + 1, T)], fill=tuple(int(v * 1.35) for v in c), width=2)
    for y in (h + 14, T - 18): d.line([(x, y), (x + l - 2, y)], fill=(168, 134, 70), width=2)
    x += l
poser(reliures, 1, 2)                                     # reliures (rangée de livres)
brique = Image.new("RGB", (T, T), (34, 30, 28)); d = ImageDraw.Draw(brique)
for j in range(8):
    for i in range(-1, 5):
        x = i * 32 + (16 if j % 2 else 0); c = int(rng.integers(-10, 11))
        d.rectangle([x + 1, j * 16 + 1, x + 30, j * 16 + 14], fill=(72 + c, 62 + c, 56 + c))
poser(brique, 2, 2)                                       # brique du foyer
toit = Image.new("RGB", (T, T), (36, 34, 36)); d = ImageDraw.Draw(toit)
for j in range(11):
    for i in range(-1, 11):
        x = i * 13 + (6 if j % 2 else 0); c = int(rng.integers(-10, 11))
        d.rectangle([x + 1, j * 12, x + 11, j * 12 + 10], fill=(84 + c, 78 + c, 78 + c))
poser(toit, 3, 2)                                         # ardoises
lettre = matiere((206, 190, 152), 40, 40, 0.08, 0.03); d = ImageDraw.Draw(lettre)
for y in range(16, 112, 10):
    x = 12
    while x < 108:
        l = int(rng.integers(5, 16)); d.line([(x, y), (x + l // 2, y - 3), (x + l, y)], fill=(74, 58, 44), width=1); x += l + 4
poser(lettre, 4, 2)                                       # texte (illisible)
poser(matiere((150, 122, 82), 6, 6, 0.16, 0.10), 5, 2)    # toile de jute
poser(matiere((128, 92, 42), 40, 30, 0.22, 0.03), 6, 2)   # ambre (bocaux)
poser(matiere((150, 160, 156), 40, 40, 0.10, 0.03), 7, 2) # verre

# --- lignes 3 à 7 : motifs des planches de Romain (x1, y1, x2, y2 sur 1024) ---
P1, P2, P3 = (Image.open(SRC / "decor-vivant" / f).convert("RGB") for f in (
    "planche-1-salon-et-salle-a-manger.png", "planche-2-decor-et-accessoires.png", "planche-3-chambre-enfant-et-reserve.png"))
DA = Image.open(SRC / "da-mobilier-manoir.png").convert("RGB")
poser(P2.crop((452, 742, 572, 920)), 0, 3, 2, 3)          # lion de la tapisserie
poser(P2.crop((753, 752, 798, 934)), 2, 3, 1, 3)          # paravent, panneau 1
poser(P2.crop((821, 752, 866, 934)), 3, 3, 1, 3)          # paravent, panneau 2
poser(P2.crop((893, 752, 938, 934)), 4, 3, 1, 3)          # paravent, panneau 3
poser(P2.crop((168, 744, 212, 816)), 5, 3, 1, 1)          # portraits : homme, femme, dame, vieil homme
poser(P2.crop((256, 784, 294, 838)), 6, 3, 1, 1)
poser(P2.crop((168, 872, 212, 938)), 7, 3, 1, 1)
poser(P2.crop((84, 806, 130, 876)), 5, 4, 1, 1)
poser(P2.crop((486, 436, 556, 496)), 6, 4, 1, 1)          # carte du globe
poser(P1.crop((174, 54, 198, 80)), 7, 4, 1, 1)            # cadran
poser(DA.crop((60, 720, 220, 880)), 5, 5, 1, 1)           # papier peint
poser(P3.crop((746, 146, 902, 212)), 6, 5, 2, 1)          # pièces de la maison de poupée (étage)
poser(P3.crop((746, 214, 902, 284)), 6, 6, 2, 1)          # ... et rez-de-chaussée
SORTIE.parent.mkdir(parents=True, exist_ok=True)
atlas.save(SORTIE, optimize=True)
print(SORTIE, SORTIE.stat().st_size)
