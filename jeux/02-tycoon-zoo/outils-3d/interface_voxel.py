"""
Rôle    : dessine les images de l'interface voxel (assets/icones/) : l'écrou des paramètres, le contour en blocs,
          à découper en 9 parties, et le plot à répéter. Usage : python interface_voxel.py
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""
from pathlib import Path

from PIL import Image, ImageDraw

SORTIE = Path(__file__).parent.parent / "assets" / "icones"

# un plot vu de dessus, 64 px, blanc et noir transparents : il prend la couleur du fond
im=Image.new('RGBA',(64,64),(0,0,0,0)); d=ImageDraw.Draw(im)
d.rectangle((18,18,49,49),fill=(0,0,0,60))      # ombre portée, en bas à droite
d.rectangle((14,14,45,45),fill=(255,255,255,34)) # dessus
d.rectangle((14,14,45,17),fill=(255,255,255,90)); d.rectangle((14,14,17,45),fill=(255,255,255,90))
d.rectangle((14,42,45,45),fill=(0,0,0,50)); d.rectangle((42,14,45,45),fill=(0,0,0,50))
im.save(SORTIE / "plot.png")

# contour cranté en 9 parties (bord de 8 px, coins décalés d'un bloc), blanc : l'interface le teinte
im=Image.new('RGBA',(48,48),(255,255,255,0)); d=ImageDraw.Draw(im); B=(255,255,255,255)
d.rectangle((8,0,39,7),fill=B); d.rectangle((8,40,39,47),fill=B); d.rectangle((0,8,7,39),fill=B); d.rectangle((40,8,47,39),fill=B)
for x in (8,32):
    for y in (8,32): d.rectangle((x,y,x+7,y+7),fill=B)
im.save(SORTIE / "cran.png")

# écrou des paramètres : une roue dentée en blocs de 12 px, éclairée d'en haut à gauche, avec son épaisseur
N, PX = 22, 12
def plein(x, y):
    dx, dy = x - 10.5, y - 9.5
    r = (dx * dx + dy * dy) ** 0.5
    dent = r < 9.2 and (abs(dx) < 2 or abs(dy) < 2 or abs(abs(dx) - abs(dy)) < 2.1)
    return (r < 6.4 or dent) and r > 2.6
blocs = {}
for y in range(N):
    for x in range(N):
        if plein(x, y):
            clair = not plein(x - 1, y) or not plein(x, y - 1)
            blocs[x, y] = (244, 247, 255, 255) if clair else (196, 203, 222, 255)
for (x, y) in list(blocs):
    blocs.setdefault((x, y + 1), (120, 126, 150, 255))  # la tranche, dessous
contour = {(x + i, y + j) for (x, y) in blocs for i in (-1, 0, 1) for j in (-1, 0, 1)} - set(blocs)
im = Image.new('RGBA', (N * PX, N * PX), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for (x, y), c in [(p, (14, 14, 18, 255)) for p in contour] + list(blocs.items()):
    d.rectangle((x * PX, y * PX, x * PX + PX - 1, y * PX + PX - 1), fill=c)
im.save(SORTIE / "reglages.png")
