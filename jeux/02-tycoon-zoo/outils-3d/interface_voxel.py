"""
Rôle    : dessine les deux images de l'interface voxel (assets/icones/) : le contour en blocs,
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
