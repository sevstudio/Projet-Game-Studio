"""
Rôle    : images des articles en Robux (assets/articles/<cle>.png, 512×512) : fond à plots, œuf, canon ou icône,
          et la puissance en gros. Usage : python articles.py <dossier des photos de voxel_uniques.py>
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-31
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ASSETS = Path(__file__).parent.parent / "assets"
PHOTOS, SORTIE = Path(sys.argv[1]), ASSETS / "articles"
SORTIE.mkdir(exist_ok=True)
# clé : image, couleur du fond, texte (mêmes clés que shared/Boutique.luau)
ARTICLES = {
    "u_axolotl": ("oeuf_u_axolotl", (110, 200, 255), ""), "u_kitsune": ("oeuf_u_kitsune", (90, 60, 160), ""), "u_ours": ("oeuf_u_ours", (60, 170, 230), ""),
    "u_dragon": ("oeuf_u_dragon", (150, 60, 220), ""), "u_lion": ("oeuf_u_lion", (60, 40, 120), ""),
    "chance2": ("chance", (255, 206, 40), "x2"), "chance5": ("chance5", (46, 150, 255), "x5"), "chance10": ("chance10", (226, 60, 160), "x10"),
    "canon101": ("canon_101", (40, 110, 70), "x3"), "canon102": ("canon_102", (70, 40, 90), "x7"), "canon103": ("canon_103", (90, 60, 190), "x15"),
    "jour_c2_1h": ("chance", (20, 180, 170), "x2 1h"), "jour_c2_3h": ("chance", (20, 140, 200), "x2 3h"), "jour_c5_1h": ("chance5", (46, 150, 255), "x5 1h"),
    "jour_c10_30m": ("chance10", (160, 60, 235), "x10 30min"), "jour_argent2": ("argent", (255, 170, 30), "2h"), "jour_argent8": ("argent", (235, 70, 150), "8h"),
    "argent_1": ("argent", (76, 200, 60), "SAC"), "argent_2": ("argent", (46, 150, 255), "COFFRE"), "argent_3": ("argent", (255, 170, 30), "MÉGA"),
    "argent_x2": ("argent", (20, 180, 170), "x2 1h"), "argent_x5": ("argent", (235, 70, 150), "x5 30min"), "argent_x10": ("argent", (160, 60, 235), "x10 30min"),
    "force_1": ("force", (76, 200, 60), "+100K"), "force_2": ("force", (46, 150, 255), "+500K"), "force_3": ("force", (235, 60, 50), "+1M"),
    "force_t1": ("force", (20, 180, 170), "+100K 15min"), "force_t2": ("force", (235, 70, 150), "+200K 15min"), "force_t3": ("force", (160, 60, 235), "+500K 15min"),
}
plot = Image.open(ASSETS / "icones/plot.png").convert("RGBA")
for cle, (nom, fond, texte) in ARTICLES.items():
    im = Image.new("RGBA", (512, 512), (*fond, 255))
    for x in range(0, 512, 64):
        for y in range(0, 512, 64):
            im.alpha_composite(plot, (x, y))
    f = PHOTOS / f"{nom}.png"
    objet = Image.open(f if f.exists() else ASSETS / f"icones/{nom}.png").convert("RGBA")
    objet = objet.crop(objet.getbbox())
    k = min(430 / objet.width, (400 if texte else 440) / objet.height)
    objet = objet.resize((round(objet.width * k), round(objet.height * k)), Image.LANCZOS)
    im.alpha_composite(objet, ((512 - objet.width) // 2, (430 if texte else 512) // 2 - objet.height // 2 + (20 if texte else 0)))
    if texte:
        taille = 150 if len(texte) < 4 else 118 if len(texte) < 6 else 84 if len(texte) < 10 else 68
        ImageDraw.Draw(im).text((256, 490), texte, font=ImageFont.truetype("ariblk.ttf", taille), anchor="mb", fill="white", stroke_width=12, stroke_fill=(14, 14, 18))
    im.convert("RGB").save(SORTIE / f"{cle}.png")
