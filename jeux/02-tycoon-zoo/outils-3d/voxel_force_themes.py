"""
Rôle    : les 100 thèmes des haltères et des canons (chargé par voxel_force.py, qui fournit THEMES, G, ARC, math, hasard).
          Chaque fonction peint une Toile (rayon 1) : c'est le poids de l'haltère et la roue / la culasse du canon.
          T(nom, forme, barre, accent, couleurs du tube, motif du tube, "bouche:couleur", "accessoire:couleur ...",
            base, bois de l'affût). Forme : "disque" (extrudé le long de la barre), "volume" et "boule" (lisibles sur les
          4 faces), "face" (boule + cornes ou ailes plates), "croix" (étoile en deux plaques croisées).
          Ordre = progression : terre, ciel, espace, au-delà (5 thèmes par famille).
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""


def T(nom, forme, barre, accent, couleurs, motif, bouche, extras="", base="roues", bois="bois boisf", moyeu=None,
      eclat=None, profil="droit"):
    def pose(f):
        genre, cb = bouche.split(":")
        THEMES.append(dict(
            nom=nom, toile=f, forme=forme, arrondi=2.4 if forme in ("boule", "croix") else 4 if forme == "face" else 8,
            barre=barre.split(), accent=accent, eclat=eclat or accent, moyeu=moyeu,
            canon=dict(couleurs=couleurs.split(), motif=motif, bouche=genre, cb=cb, base=base, bois=bois.split(), profil=profil,
                       extras=[e.split(":") for e in extras.split()])))
        return f
    return pose


# ================================================================== 1-5 ferme et bois
@T("Rondin", "disque", "bois boisf", "ecorce", "ecorce bois boisf", "cotes", "anneau:boisc", "meche:feu*")
def _(t):
    t.rond(0, 0, 1, "ecorce")
    t.rond(0, 0, .82, "boisc")
    t.anneau(.46, .6, "bois")
    t.rond(0, 0, .2, "bois")


@T("Caisse", "volume", "bois boisf", "fer", "boisc bois boisf", "briques", "cubes:bois", "meche:feu*")
def _(t):
    t.rect(-.85, -.85, .85, .85, "boisc")
    t.trait(-.7, -.7, .7, .7, .13, "bois")
    t.trait(-.7, .7, .7, -.7, .13, "bois")
    t.pose(lambda u, w: max(abs(u), abs(w)) > .64, "boisf", dessus=True)


@T("Tonneau", "disque", "bois boisf", "ferf", "bois boisc ferf", "douves", "anneau:ferf", "meche:feu*", profil="bombe", moyeu="ferf")
def _(t):
    t.rond(0, 0, 1, "ferf")
    t.rond(0, 0, .84, lambda u, w: "boisc" if int((u + 2) * 4) % 2 else "bois")
    t.rect(-.75, -.12, .75, .12, "boisf")


@T("Botte de foin", "disque", "bois boisf", "rouge", "paille paillef rouge", "cotes", "evase:paille", "meche:feu*", bois="rougef creme")
def _(t):
    def paille(u, w):
        r, a = math.hypot(u, w), math.atan2(w, u) / math.tau
        return "paillef" if (r * 4 + a) % 1 < .34 else "paille"
    t.rond(0, 0, 1, paille)
    t.anneau(.88, 1.1, "paillef")


@T("Roue de chariot", "disque", "boisf bois", "fer", "boisf bois fer", "cercles", "anneau:fer", "meche:feu*", moyeu="fer")
def _(t):
    t.anneau(.72, 1, "bois")
    t.anneau(.92, 1.08, "ferf")
    for k in range(4):
        t.rayon(k / 8, -.8, .8, .09, "boisc")
    t.rond(0, 0, .3, "boisf", 1)


# ================================================================== 6-10 jardin
@T("Marguerite", "disque", "vert vertf", "jaune", "vert vertc blanc", "pois", "petales:blanc", "feuilles:vert", bois="vertf vert")
def _(t):
    for k in range(10):
        t.rayon(k / 10, .4, .92, .19, "blanc" if k % 2 else "neige-")
    t.rond(0, 0, .42, "jaune", 1)
    t.pose(lambda u, w: math.hypot(u, w) < .4 and w < -.12, "orange", 1, True)


@T("Tournesol", "disque", "vert vertf", "chocolat", "vert vertf jaune", "cotes", "petales:jaune", "feuilles:vert crete:jaune", bois="vertf vert")
def _(t):
    t.etoile(12, .6, 1.1, "orange")
    t.etoile(12, .55, 1.05, "jaune", rot=1 / 24)
    t.rond(0, 0, .55, lambda u, w: "ecorce" if (math.floor(u * 7) + math.floor(w * 7)) % 2 else "chocolat", 1)


@T("Amanite", "volume", "creme sable", "rouge", "creme sable rouge", "glacage", "evase:rouge", "cerise:rouge", bois="vertf vert")
def _(t):
    t.rect(-.42, -.95, .42, 0, "creme")
    t.pose(lambda u, w: w < -.7, "sable", dessus=True)
    t.pose(lambda u, w: (u / 1.05) ** 2 + ((w + .1) / 1.05) ** 2 <= 1 and w > -.12, "rouge")
    for x, y, r in ((0, .5, .24), (-.62, .2, .18), (.62, .2, .18), (-.3, .85, .1), (.4, .75, .12)):
        t.rond(x, y, r, "blanc", 0, True)


@T("Coccinelle", "disque", "noir charbon", "rouge", "rouge noir blanc", "pois", "anneau:noir", "yeux:noir antennes:noir", bois="charbon noir")
def _(t):
    t.rond(0, 0, 1, "rouge")
    t.pose(lambda u, w: w > .5, "noir", 0, True)
    t.trait(0, -1, 0, .5, .07, "noir", 0, True)
    for s in G:
        t.rond(s * .5, .15, .2, "noir", 0, True)
        t.rond(s * .42, -.48, .2, "noir", 0, True)
        t.rond(s * .4, .7, .17, "blanc", 1)


@T("Ruche", "boule", "jaune noir", "orange", "jaune orange braise*", "hexa", "anneau:noir", "ailes:cielc yeux:noir", bois="boisc bois")
def _(t):
    for k, l in enumerate((.72, .92, 1, .95, .8, .52)):
        t.rect(-l, -1 + k * .34, l, -.66 + k * .34, "orange" if k % 2 else "jaune")
    t.rond(0, -.4, .28, "noir")
    t.ell(.45, .35, .24, .17, lambda u, w: "noir" if int((u + 2) * 9) % 2 else "feu*")
    t.rond(.4, .58, .12, "blanc")


# ================================================================== 11-15 verger
@T("Pomme", "boule", "boisf bois", "vert", "rouge rougef corail", "cotes", "anneau:creme", "feuilles:vert", bois="vertf vert", profil="bombe")
def _(t):
    t.rond(-.32, 0, .72, "rouge")
    t.rond(.32, 0, .72, "rouge")
    t.ell(0, -.15, .85, .8, "rouge")
    t.rond(-.5, .3, .2, "corail+", 0, True)
    t.trait(0, .5, .08, 1.05, .08, "ecorce")
    t.ell(.38, .95, .28, .15, "vert")


@T("Pastèque", "boule", "vert vertf", "corail", "vert sapin vertc", "tigre", "evase:corail", "crete:vertf", bois="vertf vert", profil="bombe")
def _(t):
    t.rond(0, 0, 1, "vertf")
    t.rond(0, 0, .86, "vertc+")
    t.rond(0, 0, .72, "corail-")
    for k in range(7):
        t.rond(math.sin(k / 7 * math.tau) * .42, math.cos(k / 7 * math.tau) * .42, .09, "noir")


@T("Citron", "boule", "jaune paille", "jaunec", "jaune jaunec blanc", "cotes", "evase:jaune", "feuilles:vert", bois="vertf vert", profil="bombe")
def _(t):
    t.rond(0, 0, 1, "jaune")
    t.rond(0, 0, .74, "blanc")

    def quartier(u, w):
        a = (math.atan2(u, w) / math.tau * 8) % 1
        return math.hypot(u, w) < .66 and math.hypot(u, w) > .15 and abs(a - .5) * math.hypot(u, w) < .42 * math.hypot(u, w) - .05
    t.pose(quartier, "jaune")


@T("Kiwi", "boule", "boisf bois", "vertc", "bois boisf vertc", "etoiles", "anneau:vertc", "feuilles:vertf", bois="ecorce boisf")
def _(t):
    t.rond(0, 0, 1, "boisf")
    t.rond(0, 0, .85, "vert")
    t.rond(0, 0, .6, "vertc")
    for k in range(9):
        t.rayon(k / 9, .42, .5, .05, "noir")
    t.ell(0, 0, .26, .2, "creme", 1)


@T("Citrouille", "boule", "vertf vert", "vert", "orange orangef jaune", "cotes", "dents:orange", "feuilles:vertf yeux:orangef", bois="sapin vertf", profil="bombe")
def _(t):
    t.ell(0, -.1, 1, .85, lambda u, w: "orangef" if abs(abs(u) - .5) < .07 else "orange")
    t.rect(-.12, .7, .12, 1.05, "vertf")
    for s in G:
        t.poly([(s * .15, .1), (s * .65, .1), (s * .4, .5)], "noir", 0, True)
    t.poly([(-.65, -.2), (-.35, -.35), (-.15, -.2), (.15, -.35), (.35, -.2), (.65, -.2), (.35, -.65), (-.35, -.65)], "noir", 0, True)


# ================================================================== 16-20 plage
@T("Noix de coco", "boule", "boisc bois", "blanc", "boisf ecorce bois", "etoiles", "anneau:blanc", "feuilles:vert", bois="boisc bois", profil="bombe")
def _(t):
    t.rond(0, 0, .98, "boisf")
    t.pose(lambda u, w: hasard(int(u * 20 + 40), int(w * 7 + 20), 3) < 22, "bois", 0, True)
    for x, y in ((-.3, .25), (.3, .25), (0, -.2)):
        t.rond(x, y, .17, "noir", 0, True)


@T("Ballon de plage", "boule", "blanc ciel", "jaune", "rouge blanc bleu", "spirale3", "anneau:jaune", "", bois="ciel bleu")
def _(t):
    cs = ("rouge", "blanc", "jaune", "blanc", "bleu", "blanc")
    t.rond(0, 0, 1, lambda u, w: cs[int((math.atan2(u, w) / math.tau % 1) * 6)])
    t.rond(0, 0, .24, "blanc")


@T("Bouée", "disque", "ciel blanc", "rouge", "blanc rouge ciel", "cercles", "donut:rouge", "", bois="ciel bleu")
def _(t):
    t.anneau(.42, 1, lambda u, w: "rouge" if int((math.atan2(u, w) / math.tau % 1) * 8 + .5) % 2 else "blanc", 1)
    t.anneau(1, 1.1, "sablef")
    t.rond(0, 0, .3, "ciel")
    for k in range(4):
        t.rayon(k / 4, 0, .5, .08, "ciel")


@T("Coquillage", "disque", "sable sablef", "rose", "rosec rose sable", "cotes", "petales:rosec", "crete:rose", bois="sable sablef")
def _(t):
    t.pose(lambda u, w: math.hypot(u, w + .75) < 1.62 and w > -.8 and abs(u) < (w + 1.05) * .85,
           lambda u, w: "rose" if (math.atan2(u, w + 1) * 6 + 9) % 1 < .32 else "rosec")
    t.pose(lambda u, w: math.hypot(u, w + .75) > 1.4, "corail", 0, True)
    t.rect(-.4, -1, .4, -.7, "rose")


@T("Étoile de mer", "croix", "sable sablef", "corail", "corail orange creme", "pois", "soleil:corail", "yeux:noir", bois="sable sablef")
def _(t):
    t.etoile(5, .5, 1.12, "corail")
    for k in range(5):
        for r in (.3, .55, .78):
            t.rond(math.sin(k / 5 * math.tau) * r, math.cos(k / 5 * math.tau) * r, .07, "creme", 0, True)
    for s in G:
        t.rond(s * .17, .1, .1, "noir", 1)


# ================================================================== 21-25 océan
@T("Poisson-clown", "volume", "turq turqf", "orange", "orange blanc noir", "ventre_raye", "anneau:blanc", "yeux_cote:noir aileron:orangef", bois="turq turqf")
def _(t):
    t.ell(-.15, 0, .85, .72, "orange")
    t.poly([(.5, 0), (1.1, .65), (1.0, 0), (1.1, -.65)], "orangef")
    t.poly([(-.4, .5), (.1, 1), (.4, .5)], "orangef")
    for x in (-.35, .3):
        t.rect(x - .12, -1, x + .12, .9, "blanc", 0, True)
    t.rond(-.7, .18, .17, "blanc")
    t.rond(-.74, .18, .09, "noir")


@T("Ancre", "disque", "boisf bois", "or", "marine bleuf or", "cercles", "anneau:or", "", bois="boisf ecorce", moyeu=None)
def _(t):
    t.anneau(.85, 1, "boisf")
    t.rond(0, 0, .85, "bleu")
    t.trait(0, -.6, 0, .4, .1, "ferc", 1)
    t.trait(-.3, .22, .3, .22, .08, "ferc", 1)
    t.anneau(.08, .24, "ferc", 1, x=0, y=.55)
    t.pose(lambda u, w: .42 < math.hypot(u, w + .1) < .62 and w < -.25, "ferc", 1)


@T("Crabe", "face", "sablef sable", "rouge", "rouge rougef corail", "etoiles", "dents:rouge", "yeux:noir pinces:rouge", bois="sable sablef")
def _(t):
    for s in G:
        for y in (-.75, -.45):
            t.trait(s * .5, y, s * 1.1, y - .2, .08, "rougef")
        t.trait(s * .75, -.1, s * 1.0, .45, .11, "rougef")
        t.rond(s * .95, .72, .32, "rouge")
        t.rect(s * .95 - .07, .75, s * .95 + .07, 1.1, None)
    t.ell(0, -.2, .86, .72, "rouge")
    t.pose(lambda u, w: w < -.55 and abs(u) < .75, "corail", 0, True)
    for s in G:
        t.rond(s * .33, .2, .25, "blanc")
        t.rond(s * .33, .17, .13, "noir")
    t.rect(-.35, -.42, .35, -.28, "noir")


@T("Requin", "volume", "ferf fer", "blanc", "fer neige ferf", "ventre", "dents:ferf", "yeux_cote:noir aileron:ferf", bois="turqf turq")
def _(t):
    t.ell(0, 0, .95, .85, "fer")
    t.poly([(-.25, .7), (.1, 1.25), (.3, .7)], "ferf")
    t.pose(lambda u, w: w < -.15, "neige", 0, True)
    t.ell(0, -.3, .7, .32, "rougef", 0, True)
    for k in range(5):
        x = -.56 + k * .28
        t.poly([(x - .14, .02), (x + .14, .02), (x, -.26)], "blanc", 0, True)
        t.poly([(x - .14, -.62), (x + .14, -.62), (x, -.38)], "blanc", 0, True)
    t.yeux(.5, .35, .15)


@T("Pirate", "volume", "boisf bois", "or", "charbon noir os", "douves", "anneau:or", "crete:os meche:feu*", bois="boisf ecorce")
def _(t):
    t.ell(0, 0, .75, .7, "os")
    t.rect(-.45, -.95, .45, -.4, "os")
    for s in G:
        t.rond(s * .33, -.05, .22, "noir")
        t.rect(s * .2 - .05, -.95, s * .2 + .05, -.65, "noir")
    t.poly([(-.1, -.3), (.1, -.3), (0, -.12)], "noir")
    t.poly([(-1.05, .2), (1.05, .2), (.7, .65), (0, 1), (-.7, .65)], "charbon")
    t.rect(-1.05, .2, 1.05, .32, "or", 0, True)
    t.rond(0, .6, .14, "or", 0, True)


# ================================================================== 26-30 désert et jungle
@T("Cactus", "volume", "sablef sable", "rose", "vert vertf blanc", "cotes", "petales:rose", "crete:vertc", bois="sable orangef")
def _(t):
    t.ell(0, 0, .45, 1, "vert", p=3)
    for s, h in ((1, .55), (-1, .3)):
        t.trait(s * .4, h - .5, s * .8, h - .5, .17, "vert")
        t.trait(s * .8, h - .5, s * .8, h, .17, "vert")
    t.pose(lambda u, w: hasard(int(u * 9 + 40), int(w * 9 + 40), 5) < 14, "blanc", 0, True)
    t.rond(0, 1, .2, "rose")
    t.rect(-.6, -1.1, .6, -.75, "orangef")


@T("Scarabée", "face", "or orf", "turq", "bleuf bleu or", "cotes", "couronne:or", "pinces:or cornes:turq", bois="sablef orf")
def _(t):
    for s in G:
        for y in (-.5, 0, .45):
            t.trait(s * .4, y, s * 1.05, y + .12, .07, "or")
    t.ell(0, -.12, .75, .88, "bleu")
    t.ell(0, .62, .5, .32, "bleuf")
    t.trait(0, -1, 0, .35, .06, "or", 1, True)
    t.trait(-.6, .35, .6, .35, .06, "or", 1, True)
    t.rond(0, .95, .24, "lave", 1)


@T("Pyramide", "volume", "sable sablef", "or", "sable sablef or", "briques", "evase:sable", "yeux_cote:bleuf crete:or", bois="sablef orf")
def _(t):
    for k in range(6):
        t.rect(-1.05 + k * .17, -.95 + k * .3, 1.05 - k * .17, -.64 + k * .3, "sablef" if k % 2 else "sable")
    t.rect(-.3, .5, .3, 1.05, None)
    t.poly([(-.32, .5), (.32, .5), (0, 1.1)], "or*")
    t.rect(-.16, -.95, .16, -.4, "noir")


@T("Pharaon", "volume", "or orf", "bleuf", "or bleuf or", "cercles", "couronne:or", "crete:bleuf yeux:bleuf", bois="orf sablef")
def _(t):
    t.poly([(-1, -.9), (-.8, .5), (-.45, .95), (.45, .95), (.8, .5), (1, -.9)], lambda u, w: "bleuf" if int((w + 2) * 5) % 2 else "or")
    t.ell(0, .05, .5, .62, "boisc")
    t.rect(-.55, .5, .55, .66, "or")
    t.rond(0, .72, .13, "lave")
    t.yeux(.24, .15, .14)
    t.rect(-.17, -.3, .17, -.2, "rougef")
    t.rect(-.12, -.95, .12, -.5, "bleuf")


@T("Totem tiki", "volume", "bois boisf", "vertc", "bois boisf orange", "damier", "flammes:orange", "yeux:rouge feuilles:vert", bois="ecorce boisf")
def _(t):
    t.rect(-.75, -1, .75, .8, "bois")
    t.pose(lambda u, w: w > .5, lambda u, w: "vertc" if int((u + 2) * 5) % 2 else "vertf", 0, True)
    for s in G:
        t.poly([(s * .4, .8), (s * .75, .8), (s * .7, 1.2)], "orange")
        t.rond(s * .37, .2, .24, "blanc")
        t.rond(s * .37, .2, .12, "rouge")
    t.poly([(-.12, .1), (.12, .1), (.2, -.2), (-.2, -.2)], "boisf")
    t.rect(-.6, -.8, .6, -.32, "rougef")
    t.pose(lambda u, w: abs(u) < .55 and (-.45 < w < -.32 or -.8 < w < -.68) and int((u + 2) * 5) % 2 == 0, "blanc")


# ================================================================== 31-35 bonbons
@T("Sucette", "disque", "blanc rose", "rose", "rose blanc rosef", "spirale", "donut:blanc", "", bois="rosec rose")
def _(t):
    t.rond(0, 0, 1, lambda u, w: ("rosef", "blanc", "rose", "blanc")[int((math.atan2(u, w) / math.tau + math.hypot(u, w) * .75) * 8) % 4])
    t.rond(0, 0, .14, "rosef")


@T("Berlingot", "disque", "blanc menthe", "turq", "turq blanc violet", "spirale3", "evase:turq", "cerise:rosef", bois="rosec turq")
def _(t):
    for s in G:
        t.poly([(s * .55, 0), (s * 1.2, .5), (s * 1.05, 0), (s * 1.2, -.5)], "menthe")
    t.rond(0, 0, .75, lambda u, w: "blanc" if int((u + w * .6 + 3) * 4) % 2 else "turq", 1)


@T("Nounours gélifié", "face", "rosec rouge", "rouge", "rouge corail rougef", "facettes", "anneau:corail", "oreilles:rouge yeux:rougef", bois="rosec rose")
def _(t):
    for s in G:
        t.rond(s * .5, .72, .26, "rouge")
        t.rond(s * .5, .72, .12, "corail")
        t.rond(s * .62, -.35, .24, "corail")
        t.rond(s * .42, -.85, .24, "corail")
    t.rond(0, .35, .6, "rouge")
    t.ell(0, -.4, .6, .55, "rouge")
    t.ell(0, .15, .25, .18, "corail+")
    t.rond(0, .22, .08, "noir")
    for s in G:
        t.rond(s * .27, .5, .13, "noir")


@T("Menthe poivrée", "disque", "rouge blanc", "vert", "blanc rouge vert", "spirale", "petales:rouge", "bougies:rouge", bois="vertf vert")
def _(t):
    t.rond(0, 0, 1, lambda u, w: "rouge" if int((math.atan2(u, w) / math.tau + math.hypot(u, w) * .16) * 12) % 2 else "blanc")
    t.rond(0, 0, .2, "blanc")


@T("Cœur en sucre", "volume", "rosec rose", "rose", "rosec rose magenta", "pois", "petales:rose", "ailes:blanc", bois="rose rosef")
def _(t):
    for s in G:
        t.rond(s * .45, .38, .56, "rosef")
    t.poly([(-1, .28), (1, .28), (0, -1.05)], "rosef")
    for s in G:
        t.rond(s * .42, .36, .38, "rose", 1)
    t.poly([(-.78, .25), (.78, .25), (0, -.72)], "rose", 1)
    t.rond(-.45, .5, .14, "blanc", 1)


# ================================================================== 36-40 donuts et gourmandises
@T("Donut", "disque", "rosec blanc", "pate", "pate rose jaune", "glacage", "donut:rose", "cerise:rouge", bois="rose rosef")
def _(t):
    t.anneau(.34, 1, "pate")
    t.anneau(.42, .88, "rose", 1)
    for k in range(12):
        a, r = k / 12 * math.tau, .58 + .16 * (k % 2)
        t.rond(math.sin(a) * r, math.cos(a) * r, .07, ("jaune", "cyan", "blanc", "vert")[k % 4], 1)
    t.rond(0, 0, .22, "rosef")


@T("Cookie", "disque", "creme pate", "chocolat", "pate patef chocolat", "etoiles", "donut:pate", "crete:chocolat", bois="chocolat patef")
def _(t):
    t.rond(0, 0, 1, "patef")
    t.rond(0, 0, .9, "pate")
    for x, y in ((-.4, .45), (.35, .55), (.6, -.05), (.15, -.1), (-.6, -.1), (-.25, -.6), (.4, -.6)):
        t.rond(x, y, .17, "chocolat", 1)


@T("Cupcake", "volume", "rosec rose", "rouge", "rose rosec turq", "glacage", "nuage:rosec", "cerise:rouge bougies:cyan", bois="turq turqf")
def _(t):
    t.poly([(-.55, -1), (.55, -1), (.8, -.2), (-.8, -.2)], lambda u, w: "turq" if int((u + 2) * 5) % 2 else "turqf")
    t.ell(0, -.05, .95, .32, "rose")
    t.ell(0, .3, .72, .28, "rosec")
    t.ell(0, .6, .45, .24, "rose")
    t.rond(0, .92, .22, "rouge")
    for x, y in ((-.6, 0), (.5, .05), (-.2, .3), (.35, .4), (0, 0)):
        t.rond(x, y, .06, "jaune", 0, True)


@T("Pizza", "disque", "pate patef", "rouge", "patef jaune rouge", "glacage", "donut:patef", "feuilles:vert", bois="rouge blanc")
def _(t):
    t.rond(0, 0, 1, "patef")
    t.rond(0, 0, .84, "jaune")
    for k in range(6):
        t.rond(math.sin(k / 6 * math.tau) * .52, math.cos(k / 6 * math.tau) * .52, .19, "rouge", 1)
    t.rond(0, 0, .15, "rouge", 1)
    for k in range(5):
        t.rond(math.sin((k + .4) / 5 * math.tau) * .3, math.cos((k + .4) / 5 * math.tau) * .3, .08, "vertf", 1)


@T("Burger", "boule", "pate patef", "vert", "pate rougef vert", "tiers", "donut:pate", "bougies:jaune cerise:rouge", bois="rouge jaune")
def _(t):
    t.rect(-.92, -.85, .92, -.5, "pate")
    t.rect(-1, -.5, 1, -.2, "chocolat")
    t.rect(-1.02, -.2, 1.02, -.06, "jaune")
    t.rect(-.96, -.06, .96, .1, "rouge")
    t.rect(-1.05, .1, 1.05, .26, "vert")
    t.pose(lambda u, w: w > .26 and (u / .98) ** 2 + ((w - .2) / .75) ** 2 <= 1, "pate")
    for x, y in ((-.5, .55), (0, .75), (.45, .6), (-.2, .45), (.25, .42)):
        t.rond(x, y, .06, "creme", 0, True)


# ================================================================== 41-45 ville et sport
@T("Pneu", "disque", "fer ferf", "jaune", "charbon noir jaune", "damier", "donut:charbon", "", bois="jaune charbon", moyeu="ferc")
def _(t):
    t.pose(lambda u, w: .6 < math.hypot(u, w) <= (1.06 if int((math.atan2(u, w) / math.tau % 1) * 20) % 2 else .95), "charbon", 1)
    t.rond(0, 0, .6, "ferc")
    for k in range(5):
        t.rond(math.sin(k / 5 * math.tau) * .38, math.cos(k / 5 * math.tau) * .38, .13, "ferf")


@T("Basket", "boule", "orange noir", "blanc", "orange orangef noir", "cotes", "anneau:lave", "", bois="boisc bois")
def _(t):
    t.rond(0, 0, 1, "orange")
    t.trait(0, -1, 0, 1, .05, "noir", 0, True)
    t.trait(-1, 0, 1, 0, .05, "noir", 0, True)
    for s in G:
        t.anneau(.68, .8, "noir", 0, True, x=s * 1.2)


@T("Football", "boule", "vert blanc", "noir", "blanc noir vert", "hexa", "anneau:noir", "", bois="vertf blanc")
def _(t):
    t.rond(0, 0, 1, "blanc")
    t.etoile(5, .28, .34, "noir", 0, dessus=True)
    for k in range(5):
        a = (k + .5) / 5 * math.tau
        t.rond(math.sin(a) * .86, math.cos(a) * .86, .24, "noir", 0, True)
        t.rayon(k / 5, .3, .75, .04, "lunef", 0, True)


@T("Feu tricolore", "volume", "ferf fer", "vert", "charbon jaune noir", "cercles", "anneau:jaune", "antennes:rouge* yeux:vert", bois="jaune charbon")
def _(t):
    t.rect(-.55, -1.05, .55, 1.05, "charbon")
    t.pose(lambda u, w: max(abs(u) / .55, abs(w) / 1.05) > .84, "jaune", 0, True)
    for y, c in ((.62, "rouge*"), (0, "braise*"), (-.62, "vert*")):
        t.rond(0, y, .26, c)


@T("Vinyle", "disque", "noir magenta", "magenta", "noir charbon magenta", "cercles", "evase:magenta", "antennes:cyan*", bois="violetf violet")
def _(t):
    t.rond(0, 0, 1, lambda u, w: "charbon" if int(math.hypot(u, w) * 7) % 2 else "noir")
    t.pose(lambda u, w: abs(u) < abs(w) * .3 and math.hypot(u, w) < 1, "ferf", 0, True)
    t.rond(0, 0, .42, "magenta", 1)
    t.anneau(.22, .3, "jaune", 1)
    t.rond(0, 0, .12, "blanc", 1)


# ================================================================== 46-50 métal
@T("Fonte", "disque", "ferc fer", "rouge", "ferf charbon rouge", "douves", "anneau:charbon", "meche:feu*", bois="charbon ferf", moyeu="ferc")
def _(t):
    t.rond(0, 0, 1, "charbon", 1)
    t.anneau(.42, .8, "ferf")
    t.anneau(.56, .66, "rouge")
    t.rond(0, 0, .42, "charbon", 1)


@T("Engrenage", "disque", "fer ferf", "rouille", "rouille orf fer", "briques", "couronne:orf", "crete:rouille", bois="ferf charbon", moyeu="or")
def _(t):
    t.pose(lambda u, w: math.hypot(u, w) < (1.12 if (math.atan2(u, w) / math.tau * 10) % 1 < .5 else .86), "orf")
    t.anneau(.62, .74, "rouille")
    for k in range(5):
        t.rond(math.sin(k / 5 * math.tau) * .44, math.cos(k / 5 * math.tau) * .44, .15, None)
    t.rond(0, 0, .22, "ferc", 1)


@T("Écrou", "disque", "fer ferc", "bleu", "ferc fer bleu", "hexa", "cubes:fer", "anneaux:ferf", bois="bleu bleuf")
def _(t):
    t.etoile(3, 1.12, 1.12, "fer")
    t.rond(0, 0, .84, "ferc", 1)
    t.anneau(.4, .52, "ferf", 1)
    t.rond(0, 0, .4, None)
    t.rond(0, 0, .3, "charbon")


@T("Scie circulaire", "disque", "rouge noir", "rouge", "ferc fer rouge", "facettes", "dents:ferc", "aileron:rouge", bois="rouge rougef", moyeu="rouge")
def _(t):
    def scie(u, w):
        a = (math.atan2(u, w) / math.tau * 14) % 1
        return math.hypot(u, w) < .85 + .3 * a
    t.pose(scie, "ferc")
    t.rond(0, 0, .74, "fer")
    t.anneau(.3, .42, "ferf")
    t.rond(0, 0, .3, "rouge", 1)


@T("Robot", "volume", "fer ferf", "cyan*", "fer ferc cyan*", "circuit", "cubes:fer", "antennes:rouge* yeux:bleuf", bois="ferf charbon")
def _(t):
    t.rect(-.85, -.8, .85, .65, "fer")
    t.rect(-1.02, -.3, 1.02, .2, "ferf")
    t.rect(-.7, -.65, .7, .5, "ferc")
    t.rect(-.08, .65, .08, .95, "ferf")
    t.rond(0, 1.02, .17, "rouge*")
    for s in G:
        t.rect(s * .36 - .2, 0, s * .36 + .2, .36, "cyan*")
    t.pose(lambda u, w: abs(u) < .5 and -.5 < w < -.2, lambda u, w: "charbon" if int((u + 2) * 6) % 2 else "blanc")


# ================================================================== 51-55 glace
@T("Flocon", "croix", "glacef glace", "cyan", "glace glacef blanc", "etoiles", "pics:glace", "cristaux:cyan", "patins", "neige glacef")
def _(t):
    t.rond(0, 0, .3, "glacef")
    for k in range(6):
        t.rayon(k / 6, 0, 1.1, .09, "blanc")
        for d in G:
            a, b = k / 6 * math.tau, (k / 6 + d * .055) * math.tau
            t.trait(math.sin(a) * .5, math.cos(a) * .5, math.sin(b) * .92, math.cos(b) * .92, .07, "glace")
    t.rond(0, 0, .16, "cyan", 1)


@T("Glaçon", "volume", "glacef ciel", "blanc", "glace ciel blanc", "facettes", "cubes:glace", "cristaux:glace", "patins", "neige glacef")
def _(t):
    t.rect(-.85, -.85, .85, .85, "glace")
    t.pose(lambda u, w: max(abs(u), abs(w)) > .72, "glacef", 0, True)
    t.trait(-.5, .1, -.1, .5, .09, "blanc", 0, True)
    t.trait(-.5, -.25, .25, .5, .06, "blanc", 0, True)
    t.trait(.2, -.55, .5, -.25, .07, "ciel", 0, True)


@T("Bonhomme de neige", "boule", "boisf bois", "rouge", "neige glace rouge", "pois", "nuage:neige", "yeux:noir cornes:boisf", "patins", "rouge rougef")
def _(t):
    t.rond(0, -.1, .92, "neige")
    t.rect(-.75, .55, .75, .7, "noir")
    t.rect(-.48, .7, .48, 1.2, "noir")
    t.rect(-.48, .7, .48, .84, "rouge")
    for s in G:
        t.rond(s * .32, .2, .12, "noir")
    t.rond(0, -.05, .14, "orange")
    for k in range(5):
        t.rond((k - 2) * .2, -.42 + abs(k - 2) * .09, .06, "noir")


@T("Pingouin", "volume", "glacef glace", "orange", "bleuf neige orange", "ventre", "anneau:orange", "yeux:noir ailes:bleuf", "patins", "neige glacef")
def _(t):
    t.ell(0, .05, .8, .95, "bleuf", p=2.4)
    t.ell(0, -.3, .55, .55, "neige")
    for s in G:
        t.rond(s * .26, .3, .27, "neige")
        t.rond(s * .26, .3, .11, "noir")
        t.ell(s * .4, -.92, .3, .13, "orange")
        t.ell(s * .85, -.1, .15, .45, "bleuf")
    t.poly([(-.2, .12), (.2, .12), (0, -.16)], "orange")


@T("Couronne de givre", "croix", "glacef blanc", "cyan*", "glacef glace cyan*", "veines", "pics:glace", "cristaux:glace cornes:blanc", "patins", "glacef bleuf")
def _(t):
    for k in range(12):
        t.rayon(k / 12, .5, 1.15 if k % 2 == 0 else .9, .1, "glace" if k % 2 == 0 else "blanc")
    t.rond(0, 0, .72, "glacef")
    t.etoile(4, .2, .6, "cyan*", 1)
    t.rond(0, 0, .15, "blanc", 1)


# ================================================================== 56-60 lave
@T("Roche de lave", "volume", "basalte cendre", "lave*", "basalte lave* braise*", "veines", "anneau:basalte", "crete:basaltef", bois="basalte basaltef")
def _(t):
    t.ell(0, 0, .98, .95, "basalte", p=3)
    t.pose(lambda u, w: hasard(int(u * 6 + 30), int(w * 6 + 30), 9) < 20, "basaltef", 0, True)
    for pts in (((-.9, .3), (-.3, .1), (0, .5), (.3, 1)), ((-.3, .1), (-.1, -.4), (-.4, -.95)), ((-.1, -.4), (.5, -.3), (.95, -.5)), ((.5, -.3), (.6, .3), (.95, .4))):
        for a, b in zip(pts, pts[1:]):
            t.trait(*a, *b, .08, "braise*", 0, True)


@T("Flamme", "volume", "basalte lave", "feu*", "lave braise feu*", "flammes", "flammes:lave*", "meche:feu*", bois="basalte basaltef")
def _(t):
    t.poly([(-.85, -.4), (-.75, .35), (-.45, .05), (-.15, 1.2), (.25, .4), (.5, .75), (.85, -.4), (.5, -.95), (-.5, -.95)], "lave*")
    t.poly([(-.5, -.5), (-.35, 0), (-.05, .55), (.15, 0), (.4, .15), (.52, -.5), (.3, -.95), (-.3, -.95)], "braise*")
    t.ell(0, -.6, .27, .36, "feu*")


@T("Crâne ardent", "volume", "basaltef lave", "lave*", "basaltef os lave*", "tigre", "flammes:lave*", "cornes:os yeux:lave", bois="basalte basaltef")
def _(t):
    t.poly([(-.85, .3), (-.7, 1.1), (-.35, .7), (0, 1.25), (.35, .7), (.7, 1.1), (.85, .3)], "lave*")
    t.ell(0, .05, .82, .68, "os")
    t.rect(-.5, -.95, .5, -.4, "os")
    for s in G:
        t.rond(s * .36, .05, .25, "basaltef")
        t.rond(s * .36, .05, .12, "feu*")
    t.poly([(-.12, -.35), (.12, -.35), (0, -.12)], "basaltef")
    for x in (-.3, 0, .3):
        t.rect(x - .05, -.95, x + .05, -.62, "basaltef")


@T("Volcan", "volume", "basalte braise", "braise*", "cendre basalte lave*", "glacage", "flammes:lave*", "fusee:basaltef", bois="basalte basaltef")
def _(t):
    t.poly([(-1.05, -.9), (1.05, -.9), (.42, .5), (-.42, .5)], "cendre")
    t.pose(lambda u, w: w < -.55 and hasard(int(u * 5 + 30), int(w * 5 + 30)) < 40, "vertf", 0, True)
    t.poly([(-.42, .5), (.42, .5), (.6, 0), (.38, -.25), (.2, .05), (0, -.55), (-.2, .05), (-.4, -.1), (-.6, .1)], "lave*")
    t.poly([(-.35, .5), (.35, .5), (.5, .95), (.2, .8), (0, 1.25), (-.2, .8), (-.5, .95)], "braise*")


@T("Dragon de feu", "face", "rougef or", "or", "rouge rougef or", "ecailles", "dents:rougef", "cornes:or yeux:feu ailes:orange crete:or", bois="rougef orf")
def _(t):
    for s in G:
        t.poly([(s * .4, .5), (s * .75, .4), (s * 1.05, 1.15)], "or")
        t.poly([(s * .7, .1), (s * 1.15, .25), (s * .75, -.4)], "orange")
    t.ell(0, .15, .8, .62, "rouge")
    t.ell(0, -.45, .6, .5, "rougef")
    for s in G:
        t.poly([(s * .15, .1), (s * .65, .25), (s * .6, .5), (s * .3, .4)], "feu*")
        t.rect(s * .42 - .05, .1, s * .42 + .05, .42, "noir")
        t.rond(s * .22, -.3, .09, "noir")
    t.rect(-.5, -.72, .5, -.6, "noir")
    for x in (-.4, -.13, .13, .4):
        t.poly([(x - .1, -.6), (x + .1, -.6), (x, -.88)], "blanc")
    t.poly([(-.12, .5), (.12, .5), (0, 1.0)], "or")


# ================================================================== 61-65 hantée
@T("Chauve-souris", "face", "violetf noir", "violet", "nuit violetf violet", "nebuleuse", "dents:violetf", "ailes:violetf oreilles:nuit yeux:rouge", bois="nuit nuitf")
def _(t):
    for s in G:
        t.poly([(s * .2, .3), (s * .7, .9), (s * 1.3, .55), (s * 1.2, -.35), (s * .92, -.05), (s * .7, -.55), (s * .45, -.15), (s * .2, -.4)], "violetf")
        t.trait(s * .3, .2, s * .7, .85, .06, "violet", 0, True)
        t.poly([(s * .1, .4), (s * .42, .4), (s * .34, .85)], "nuit", 1)
    t.ell(0, 0, .45, .62, "nuit", 1)
    for s in G:
        t.rond(s * .17, .18, .12, "rouge*", 1)
        t.poly([(s * .06, -.12), (s * .22, -.12), (s * .14, -.35)], "blanc", 1)


@T("Toile d'araignée", "disque", "ferf blanc", "toxique*", "charbon lunef toxique*", "hexa", "soleil:charbon", "tentacules:noir yeux:rouge", bois="charbon noir")
def _(t):
    t.etoile(4, 1.05, 1.05, "charbon")
    for k in range(4):
        t.rayon(k / 8, -1.05, 1.05, .05, "blanc", 0, True)
    for r in (.45, .75, 1.02):
        t.pose(lambda u, w: abs(math.hypot(u, w) * (1 + .1 * math.cos(math.atan2(u, w) * 8)) - r) < .06, "blanc", 0, True)
    t.rond(0, 0, .27, "noir", 1)
    for s in G:
        t.rond(s * .12, .06, .07, "toxique*", 1)


@T("Fantôme", "volume", "lunef violetf", "lilas", "neige lilas violet", "nebuleuse", "nuage:neige", "yeux:noir halo:lilas*", "nuage", "lilas violet")
def _(t):
    t.pose(lambda u, w: abs(u) < .82 and (w < .2 and w > -.95 + .25 * (int((u + 3) * 3.6) % 2) or math.hypot(u / .82, (w - .2) / .85) <= 1 and w >= .2), "neige")
    t.pose(lambda u, w: w < -.6, "lilas", 0, True)
    for s in G:
        t.ell(s * .32, .3, .17, .25, "noir")
        t.rond(s * .6, -.02, .12, "rose")
    t.ell(0, -.15, .15, .2, "noir")


@T("Chaudron", "volume", "charbon ferf", "toxique*", "charbon noir toxique*", "glacage", "nuage:toxique*", "cristaux:violet meche:toxique*", bois="violetf nuit", profil="bombe")
def _(t):
    t.ell(0, -.2, .92, .78, "charbon")
    t.rect(-1.02, .3, 1.02, .52, "ferf")
    for x, y, r in ((-.45, .68, .22), (.1, .75, .28), (.55, .65, .18), (.2, 1.12, .12)):
        t.rond(x, y, r, "toxique*")
    t.poly([(-.7, .3), (.6, .3), (.45, -.05), (.3, .1), (.1, -.3), (-.1, .1), (-.35, -.05), (-.5, .1)], "toxique*", 0, True)
    for s in G:
        t.rect(s * .5 - .1, -1.1, s * .5 + .1, -.75, "ferf")


@T("Œil hanté", "boule", "rougef noir", "toxique*", "neige rouge toxique*", "veines", "dents:rougef", "tentacules:rougef yeux:toxique", bois="nuit violetf")
def _(t):
    t.rond(0, 0, 1, "neige")
    for k in range(8):
        t.rayon((k + .5) / 8, .62, .95, .05, "rouge", 0, True)
    t.rond(0, 0, .58, "vertf", 1)
    t.rond(0, 0, .46, "toxique*", 1)
    t.ell(0, 0, .13, .4, "noir", 1)
    t.rond(-.25, .25, .1, "blanc", 1)


# ================================================================== 66-70 or
@T("Pièce d'or", "disque", "or orf", "or", "or orc orf", "cercles", "anneau:orc", "crete:orc", bois="rougef or", moyeu=None)
def _(t):
    t.rond(0, 0, 1, "orf", 1)
    t.rond(0, 0, .82, "or")
    t.etoile(5, .26, .62, "orc", 1)


@T("Lingot", "volume", "orf or", "orc", "or orf orc", "briques", "cubes:or", "anneaux:orf", bois="charbon or")
def _(t):
    for x, y in ((-.52, -.55), (.52, -.55), (0, .15)):
        t.poly([(x - .52, y - .34), (x + .52, y - .34), (x + .36, y + .34), (x - .36, y + .34)], "or")
        t.rect(x - .4, y + .18, x + .4, y + .34, "orc", 0, True)
        t.rect(x - .2, y - .16, x + .2, y - .02, "orf", 0, True)


@T("Couronne", "volume", "rougef or", "or", "rougef or bleu", "damier", "couronne:or", "crete:or yeux:bleu", bois="rougef or")
def _(t):
    t.poly([(-.95, -.8), (.95, -.8), (1.05, .7), (.5, .05), (0, .95), (-.5, .05), (-1.05, .7)], "or")
    t.rect(-.95, -.8, .95, -.45, "orf")
    for x, c in ((-.55, "bleu*"), (0, "rouge*"), (.55, "bleu*")):
        t.rond(x, -.62, .13, c)
    for x, y in ((-1.02, .75), (0, 1.0), (1.02, .75)):
        t.rond(x, y, .16, "rouge*")
    t.rond(0, -.05, .2, "vert*")


@T("Trophée", "volume", "or orf", "orc", "or orf blanc", "cotes", "evase:or", "ailes:orc cerise:rouge", "socle", "bleuf or")
def _(t):
    for s in G:
        t.anneau(.2, .36, "orf", x=s * .72, y=.45)
    t.poly([(-.75, .95), (.75, .95), (.62, .1), (.2, -.3), (-.2, -.3), (-.62, .1)], "or")
    t.rect(-.75, .82, .75, .97, "orc")
    t.rect(-.13, -.65, .13, -.25, "orf")
    t.rect(-.55, -1, .55, -.65, "bleuf")
    t.etoile(5, .14, .33, "blanc", x=0, y=.4)


@T("Horloge royale", "disque", "orf or", "bleuf", "creme or bleuf", "damier", "couronne:or", "antennes:or halo:or", "socle", "bleuf or")
def _(t):
    t.rond(0, 0, 1.05, "or", 1)
    t.rond(0, 0, .85, "creme")
    for k in range(12):
        t.rayon(k / 12, .66, .76, .05, "bleuf")
    t.rayon(0, 0, .58, .07, "noir", 1)
    t.rayon(1 / 3, 0, .42, .07, "noir", 1)
    t.rond(0, 0, .13, "rouge", 1)


# ================================================================== 71-75 cristal
@T("Émeraude", "volume", "orf or", "vert*", "vert vertf menthe", "facettes", "couronne:vertf", "cristaux:menthe", "socle", "vertf or")
def _(t):
    t.pose(lambda u, w: abs(u) < .82 and abs(w) < 1.05 and abs(u) + abs(w) < 1.45, "vertf")
    t.pose(lambda u, w: abs(u) < .6 and abs(w) < .82 and abs(u) + abs(w) < 1.12, "vert")
    t.pose(lambda u, w: abs(u) < .38 and abs(w) < .58, "menthe")
    t.trait(-.55, .3, -.2, .8, .06, "blanc", 0, True)


@T("Rubis", "volume", "orf or", "rouge*", "rouge rougef corail", "facettes", "soleil:rougef", "cristaux:corail crete:rouge*", "socle", "rougef or")
def _(t):
    t.poly([(-.6, .8), (.6, .8), (1.05, .2), (0, -1.1), (-1.05, .2)], "rouge")
    t.poly([(-1.05, .2), (-.45, .2), (0, -1.1)], "rougef")
    t.poly([(1.05, .2), (.45, .2), (0, -1.1)], "rougef")
    t.poly([(-.55, .8), (0, .8), (-.45, .2), (-1.05, .2)], "corail")
    t.poly([(-.12, .68), (.35, .68), (.2, .35), (-.25, .35)], "rosec")


@T("Saphir", "disque", "ferc bleu", "cyan*", "bleu bleuf ciel", "facettes", "pics:bleu", "cristaux:ciel anneaux:ferc", "socle", "bleuf ferc")
def _(t):
    t.rond(0, 0, 1.05, "ferc", 1)
    t.etoile(4, .88, .88, "bleuf")
    t.etoile(4, .62, .85, "bleu", rot=1 / 16)
    t.etoile(4, .45, .5, "ciel", 1)
    t.rond(-.15, .15, .13, "blanc", 1)


@T("Diamant", "volume", "ferc cyan", "blanc", "glace cyan blanc", "facettes", "pics:cyan*", "cristaux:blanc", "socle", "glacef ferc")
def _(t):
    t.poly([(-.62, .85), (.62, .85), (1.1, .3), (0, -1.1), (-1.1, .3)], "glace")
    t.poly([(-1.1, .3), (-.42, .3), (0, -1.1)], "ciel")
    t.poly([(1.1, .3), (.42, .3), (0, -1.1)], "glacef")
    t.poly([(-.62, .85), (-.1, .85), (-.42, .3), (-1.1, .3)], "blanc")
    t.poly([(.1, .85), (.62, .85), (1.1, .3), (.42, .3)], "cyan*")
    t.trait(0, -.2, 0, -.65, .05, "blanc", 0, True)


@T("Géode d'améthyste", "disque", "violet lilas", "violet*", "pierre pierref violet*", "veines", "pics:violet", "cristaux:violet* crete:lilas", "socle", "pierref violetf")
def _(t):
    t.ell(0, 0, 1.05, 1, "pierref", 1, p=2.6)
    t.rond(0, 0, .88, "pierre", 1)
    t.rond(0, 0, .78, "neige")
    t.etoile(9, .42, .72, "violet")
    t.etoile(7, .22, .48, "violet*", rot=.05)
    t.rond(0, 0, .17, "nuit")


# ================================================================== 76-80 ciel
@T("Nuage", "volume", "ciel blanc", "jaune", "neige cielc ciel", "pois", "nuage:blanc", "ailes:blanc", "nuage", "blanc cielc")
def _(t):
    t.rond(-.55, -.15, .48, "blanc")
    t.rond(.55, -.15, .48, "blanc")
    t.rond(0, .2, .62, "blanc")
    t.rect(-.6, -.62, .6, -.1, "blanc")
    t.pose(lambda u, w: w < -.35, "cielc", 0, True)
    for s in G:
        t.rond(s * .25, .1, .1, "noir")
        t.rond(s * .5, -.12, .11, "rosec")
    t.rect(-.12, -.12, .12, -.02, "noir")


@T("Éclair", "face", "nuit jaune", "feu*", "nuit bleuf feu*", "tigre", "soleil:bleuf", "crete:feu* antennes:feu*", "nuage", "lunef nuit")
def _(t):
    t.rond(0, 0, 1, "nuit")
    t.anneau(.86, 1.02, "bleu")
    t.poly([(.15, 1.2), (-.6, -.1), (-.08, -.1), (-.25, -1.15), (.62, .25), (.1, .25), (.42, 1.2)], "feu*", 2)


@T("Soleil", "face", "orange jaune", "feu*", "jaune orange braise*", "flammes", "soleil:orange", "yeux:noir halo:feu*", "nuage", "blanc jaunec")
def _(t):
    for k in range(12):
        t.rayon(k / 12, .6, 1.25 if k % 2 == 0 else 1.05, .1, "orange" if k % 2 else "braise*")
    t.rond(0, 0, .82, "jaune")
    t.anneau(.72, .82, "feu*")
    for s in G:
        t.ell(s * .28, .12, .1, .16, "noir")
        t.rond(s * .5, -.12, .12, "corail")
    t.pose(lambda u, w: .2 < math.hypot(u, w + .08) < .34 and w < -.2, "noir")


@T("Lune", "disque", "nuit lune", "lune", "lune lunef nuit", "pois", "donut:lune", "oreilles:lunef halo:jaunec*", "nuage", "nuit bleuf")
def _(t):
    t.rond(0, 0, 1.02, "nuit")
    t.pose(lambda u, w: math.hypot(u, w) < 1.02 and math.hypot(u - .42, w - .12) > .72, "jaunec", 2)
    for x, y in ((-.75, .2), (-.6, -.45), (-.2, -.8)):
        t.rond(x, y, .11, "paille", 2, True)
    t.etoile(4, .1, .3, "blanc*", 1, x=.4, y=.15)
    t.rond(.62, -.35, .07, "blanc*", 1)
    t.rond(.1, .5, .07, "blanc*", 1)


@T("Arc-en-ciel", "disque", "blanc cielc", "rose", "rouge jaune violet", "arc", "nuage:blanc", "ailes:rosec cornes:or", "nuage", "blanc rosec")
def _(t):
    t.pose(lambda u, w: math.hypot(u, w + .4) < 1.3 and w > -.4 and math.hypot(u, w + .4) > .32,
           lambda u, w: ARC[min(6, int((1.3 - math.hypot(u, w + .4)) / .142))])
    for s in G:
        t.rond(s * .78, -.5, .36, "blanc", 2)
        t.rond(s * .42, -.58, .26, "neige-", 2)
        t.rond(s * 1.08, -.6, .22, "neige-", 2)


# ================================================================== 81-85 espace
@T("Planète Terre", "boule", "ferc blanc", "ciel", "bleu vert blanc", "nebuleuse", "anneau:blanc", "orbite:lunef fusee:rouge", "socle", "ferf ferc", eclat="ciel*")
def _(t):
    t.rond(0, 0, 1, "bleu")
    for x, y, a, b in ((-.45, .4, .38, .3), (-.25, -.35, .22, .42), (.5, .2, .34, .45), (.45, -.55, .2, .14), (0, .85, .3, .1)):
        t.ell(x, y, a, b, "vert", 0, True)
    t.ell(.5, .3, .15, .18, "sable", 0, True)
    t.pose(lambda u, w: abs(w) > .86, "blanc", 0, True)
    t.trait(-.8, .05, -.35, .1, .06, "blanc", 0, True)
    t.trait(.1, -.15, .5, -.2, .06, "blanc", 0, True)


@T("Planète rouge", "boule", "rouille ferc", "orange", "rouille orangef sable", "pois", "evase:orangef", "fusee:orange antennes:lave*", "socle", "rouille ferf", eclat="orange*")
def _(t):
    t.rond(0, 0, 1, lambda u, w: "orangef" if math.sin(w * 6 + math.sin(u * 3)) > .2 else "rouille+")
    for x, y, r in ((-.4, .4, .24), (.45, .15, .18), (-.1, -.45, .27), (.55, -.5, .12), (.2, .72, .12)):
        t.rond(x, y, r, "rouille", 0, True)
        t.rond(x + .04, y - .04, r * .55, "rougef", 0, True)


@T("Saturne", "boule", "violetf jaune", "jaune", "paille patef creme", "cercles", "anneau:creme", "orbite:rose* antennes:jaune", "socle", "violetf violet", eclat="rose*")
def _(t):
    cs = ("paille", "creme", "patef", "paille", "sable", "patef")
    t.rond(0, 0, .8, lambda u, w: cs[int((w + 1) * 5) % 6])
    t.pose(lambda u, w: abs(w) < .12 and abs(u) < 1.4, lambda u, w: "rose*" if w > 0 else "violet")


@T("Soucoupe", "volume", "ferc vertc", "toxique*", "ferc fer toxique*", "circuit", "evase:ferc", "orbite:toxique* antennes:toxique*", "socle", "ferf toxique")
def _(t):
    t.rond(0, .25, .55, "cyan*")
    t.ell(0, .35, .28, .3, "vert")
    for s in G:
        t.ell(s * .12, .4, .08, .12, "noir")
    t.ell(0, -.1, 1.15, .3, "ferc")
    t.ell(0, -.25, .85, .22, "fer")
    for k in range(5):
        t.rond((k - 2) * .42, -.1, .09, ("lave*", "feu*", "toxique*")[k % 3])
    t.poly([(-.35, -.42), (.35, -.42), (.6, -1), (-.6, -1)], "toxique*")


@T("Comète", "disque", "nuitf cyan", "cyan*", "nuit bleu cyan*", "flammes", "flammes:cyan*", "fusee:bleu crete:cyan*", "socle", "nuit bleu")
def _(t):
    for k, (a, l) in enumerate(((.03, 1.3), (.08, 1.05), (.14, 1.4), (.2, 1.05), (.25, 1.25))):
        t.rayon(a, 0, l, .2, "bleu" if k % 2 else "cyan*")
    t.rond(-.25, -.25, .74, "cyan*")
    t.rond(-.25, -.25, .62, "pierref", 1)
    for x, y, r in ((-.5, -.1, .16), (-.1, -.5, .18), (-.1, 0, .1)):
        t.rond(x, y, r, "nuit", 1)


# ================================================================== 86-90 extraterrestre et néon
@T("Extraterrestre", "volume", "violetf vertc", "toxique*", "vert vertc violet", "pois", "evase:violet", "yeux:noir antennes:toxique* tentacules:vert", "socle", "violetf nuit")
def _(t):
    t.ell(0, .2, .88, .8, "vert")
    t.poly([(-.8, 0), (.8, 0), (.3, -1), (-.3, -1)], "vert")
    for s in G:
        t.poly([(s * .1, -.15), (s * .35, .35), (s * .72, .4), (s * .6, -.05)], "noir")
        t.rond(s * .52, .24, .09, "blanc")
        t.trait(s * .4, .85, s * .55, 1.15, .06, "vertf")
        t.rond(s * .58, 1.2, .14, "toxique*")
    t.rect(-.18, -.62, .18, -.52, "vertf")


@T("Envahisseur 8 bits", "volume", "noir magenta", "magenta*", "noir magenta* cyan*", "damier", "cubes:magenta*", "yeux:magenta antennes:cyan*", "socle", "noir magenta")
def _(t):
    motif = ["..#.....#..", "...#...#...", "..#######..", ".##o###o##.", "###########", "#.#######.#", "#.#.....#.#", "...##.##..."]
    t.pose(lambda u, w: abs(u) < 1.1 and abs(w) < .92 and motif[min(7, int((.92 - w) / .23))][min(10, int((u + 1.1) / .2))] != ".",
           lambda u, w: "cyan*" if motif[min(7, int((.92 - w) / .23))][min(10, int((u + 1.1) / .2))] == "o" else "magenta*")


@T("Réacteur", "disque", "charbon cyan", "cyan*", "charbon cyan* blanc", "circuit", "anneau:cyan*", "anneaux:ferc antennes:cyan*", "socle", "charbon ferf")
def _(t):
    t.rond(0, 0, 1.05, "charbon", 1)
    t.anneau(.78, .92, "cyan*", 1)
    for k in range(3):
        t.pose(lambda u, w: .3 < math.hypot(u, w) < .7 and abs(((math.atan2(u, w) / math.tau - k / 3 + .5) % 1) - .5) < .11, "cyan*", 1)
    t.rond(0, 0, .2, "blanc*", 1)


@T("Hexagone néon", "disque", "noir cyan", "magenta*", "nuitf magenta* cyan*", "hexa", "couronne:magenta*", "crete:cyan* anneaux:magenta*", "socle", "nuitf magenta")
def _(t):
    for r, c, e in ((1.15, "magenta*", 1), (.98, "nuitf", 0), (.72, "cyan*", 1), (.55, "nuitf", 0), (.32, "feu*", 2)):
        t.etoile(3, r, r, c, e)


@T("Portail", "disque", "violetf cyan", "cyan*", "violetf cyan* magenta*", "spirale3", "donut:cyan*", "halo:magenta* tentacules:violet", "socle", "nuit violet")
def _(t):
    t.rond(0, 0, 1.08, "pierref", 1)
    t.rond(0, 0, .86, lambda u, w: ("violet*", "cyan*", "nuit", "magenta*")[int((math.atan2(u, w) / math.tau + math.hypot(u, w) * .9) * 8) % 4])
    t.rond(0, 0, .15, "blanc*")
    for k in range(6):
        t.rond(math.sin(k / 6 * math.tau) * .98, math.cos(k / 6 * math.tau) * .98, .13, "cyan*", 2)


# ================================================================== 91-95 cosmos
@T("Étoile filante", "croix", "nuit jaune", "feu*", "nuit bleuf feu*", "etoiles", "soleil:or", "ailes:feu* fusee:or", "socle", "nuit or")
def _(t):
    t.etoile(5, .62, 1.25, "orf")
    t.etoile(5, .5, 1.05, "feu*", 1)
    t.etoile(5, .22, .5, "blanc*", 2)


@T("Galaxie", "disque", "nuitf lilas", "lilas*", "nuitf violet lilas*", "nebuleuse", "nuage:violet", "orbite:lilas* cristaux:rose*", "socle", "nuitf violet", eclat="cyan*")
def _(t):
    def bras(u, w):
        r, a = math.hypot(u, w), math.atan2(u, w) / math.tau
        s = (a * 2 + r * 1.5) % 1
        return "lilas*" if s < .2 else "violet" if s < .42 else "blanc*" if hasard(int(u * 14 + 40), int(w * 14 + 40)) < 7 else "nuitf"
    t.rond(0, 0, 1.15, bras)
    t.rond(0, 0, .33, "rosec*", 1)
    t.rond(0, 0, .17, "blanc*", 2)


@T("Supernova", "face", "rougef feu", "braise*", "magenta braise* blanc*", "flammes", "soleil:braise*", "crete:feu* halo:magenta*", "socle", "nuit magenta", eclat="magenta*")
def _(t):
    t.etoile(8, .7, 1.35, "magenta*")
    t.etoile(8, .62, 1.1, "braise*", rot=1 / 16)
    t.rond(0, 0, .66, "feu*")
    t.rond(0, 0, .38, "blanc*")


@T("Nébuleuse", "volume", "nuit turq", "turq*", "nuit rosef turq*", "nebuleuse", "nuage:rose*", "ailes:turq* antennes:rose* orbite:violet*", "nuage", "violet rosef", eclat="rose*")
def _(t):
    for x, y, r, c in ((-.5, .3, .55, "rosef"), (.45, .4, .52, "violet"), (.5, -.35, .52, "turqf"), (-.4, -.45, .52, "violetf"), (0, 0, .5, "rose")):
        t.rond(x, y, r, c)
    t.pose(lambda u, w: math.sin(u * 5 + w * 3) + math.sin(w * 6 - u * 2) > 1.0, "turq*", 0, True)
    t.pose(lambda u, w: hasard(int(u * 12 + 40), int(w * 12 + 40), 2) < 9, "blanc*", 0, True)


@T("Trou noir", "disque", "noir orange", "braise*", "noir nuitf braise*", "spirale", "donut:braise*", "orbite:feu* tentacules:nuit", "socle", "noir braise")
def _(t):
    t.rond(0, 0, 1.1, lambda u, w: "feu*" if math.hypot(u, w) < .72 else "braise*" if math.hypot(u, w) < .9 else "lave*")
    t.pose(lambda u, w: math.hypot(u, w) < 1.1 and (math.atan2(u, w) / math.tau * 3 + math.hypot(u, w) * 1.2) % 1 < .25, "rougef", 0, True)
    t.rond(0, 0, .56, "noir", 1)
    t.pose(lambda u, w: abs(w) < .1 and .5 < abs(u) < 1.35, "blanc*", 1)


# ================================================================== 96-100 néant et au-delà
@T("Œil du néant", "face", "neantf magenta", "magenta*", "neant neantf magenta*", "veines", "dents:magenta*", "tentacules:neant yeux:magenta cornes:magenta* crete:magenta*", "socle", "neantf neant", eclat="magenta*")
def _(t):
    for k in range(8):
        t.rayon(k / 8, .7, 1.25, .13, "neant")
        t.rayon(k / 8, 1.1, 1.28, .1, "magenta*")
    t.rond(0, 0, .92, "neantf")
    t.pose(lambda u, w: math.hypot(u, abs(w) + .75) < 1.18, "blanc*", 1)
    t.rond(0, 0, .4, "magenta*", 1)
    t.ell(0, 0, .11, .38, "noir", 1)


@T("Séraphin", "face", "or blanc", "orc*", "blanc or orc*", "cotes", "couronne:or", "ailes:blanc halo:orc* crete:or", "nuage", "blanc orc", eclat="orc*")
def _(t):
    for s in G:
        for k, (a, l) in enumerate(((.09, 1.4), (.15, 1.45), (.21, 1.35), (.27, 1.15))):
            t.rayon(s * a, .2, l, .13, "blanc" if k % 2 else "cielc")
    t.anneau(.62, .78, "or", 1)
    t.rond(0, 0, .62, "blanc", 1)
    t.etoile(4, .2, .56, "orc*", 2)
    t.rond(0, 0, .15, "cyan*", 2)


@T("Dragon cosmique", "face", "nuitf cyan", "cyan*", "nuit violetf cyan*", "ecailles", "dents:violet", "cornes:cyan* yeux:cyan ailes:violet* crete:cyan*", "socle", "nuitf violet", eclat="violet*")
def _(t):
    for s in G:
        t.poly([(s * .35, .5), (s * .75, .35), (s * 1.2, 1.3)], "cyan*")
        t.poly([(s * .7, .2), (s * 1.3, .45), (s * 1.0, .05), (s * 1.25, -.25), (s * .7, -.35)], "violet")
    t.ell(0, .15, .82, .64, "nuit")
    t.ell(0, -.45, .62, .5, "violetf")
    t.pose(lambda u, w: hasard(int(u * 11 + 40), int(w * 11 + 40), 4) < 8 and w > -.1, "lilas*", 0, True)
    for s in G:
        t.poly([(s * .15, .08), (s * .68, .25), (s * .6, .52), (s * .3, .42)], "cyan*")
        t.rect(s * .42 - .05, .1, s * .42 + .05, .45, "noir")
        t.rond(s * .22, -.28, .09, "cyan*")
    t.rect(-.52, -.74, .52, -.6, "noir")
    for x in (-.4, -.13, .13, .4):
        t.poly([(x - .1, -.6), (x + .1, -.6), (x, -.9)], "blanc")
    t.poly([(-.13, .5), (.13, .5), (0, 1.15)], "magenta*")


@T("Prisme arc-en-ciel", "disque", "blanc magenta", "blanc*", "rouge jaune violet", "arc", "pics:blanc*", "cristaux:cyan* halo:feu* orbite:magenta*", "socle", "neige ferc", eclat="magenta*")
def _(t):
    t.etoile(6, .85, 1.3, lambda u, w: ARC[int((math.atan2(u, w) / math.tau % 1) * 7)])
    t.rond(0, 0, .72, lambda u, w: ARC[int((math.atan2(u, w) / math.tau % 1) * 7)] + "*", 1)
    t.etoile(4, .25, .62, "blanc*", 2)


@T("Infini", "disque", "blanc or", "orc*", "blanc neantf orc*", "spirale3", "soleil:orc*", "ailes:orc* cornes:magenta* halo:cyan* orbite:cyan* fusee:or", "socle", "neantf or", eclat="cyan*")
def _(t):
    t.etoile(12, 1.0, 1.35, "or")
    t.rond(0, 0, 1.05, "neantf", 1)
    t.anneau(.94, 1.06, "orc*", 2)
    for s in G:
        t.anneau(.24, .47, "cyan*" if s > 0 else "magenta*", 2, x=s * .4)
    t.trait(-.2, -.25, .2, .25, .1, "blanc*", 2)


# ================================================================== 101-103 canons uniques de la boutique (shared/Boutique.luau)
@T("Porte-Bonheur", "croix", "or orf", "or", "vert vertf or", "damier", "couronne:or", "trefles:vertc* halo:orc* crete:or", "roues", "vertf or", eclat="orc*")
def _(t):  # trèfle à quatre feuilles
    for k in range(4):
        a = (k + .5) / 4 * math.tau
        for d in (-.27, .27):
            t.rond(math.sin(a) * .62 + math.cos(a) * d, math.cos(a) * .62 - math.sin(a) * d, .36, "vertc" if d > 0 else "vert", 1)
    t.anneau(.98, 1.2, "or")
    t.rond(0, 0, .2, "orc*", 2)


@T("Phénix", "face", "or orf", "or", "rougef feu* or", "flammes", "flammes:lave*", "plumes:orange crete:feu* cornes:or yeux_cote:cyan*", "nuage", "lave braise", eclat="feu*")
def _(t):  # soleil et tête d'oiseau de feu
    t.etoile(10, .72, 1.4, "lave")
    t.etoile(10, .6, 1.15, "braise*", 1, rot=1 / 20)
    t.rond(0, 0, .55, "or", 1)
    t.poly([(-.28, .2), (.28, .2), (0, -.45)], "rougef", 2)
    t.rond(0, .1, .16, "cyan*", 2)


@T("Stellaire", "croix", "nuit cyan", "cyan*", "nuitf violet cyan*", "nebuleuse", "soleil:cyan*", "orbites:rose* etoiles:orc* ailes:cyan* halo:orc*", "socle", "nuitf violet", eclat="blanc*")
def _(t):
    t.rond(0, 0, 1.1, "nuitf")
    t.anneau(.95, 1.2, "or", 1)
    t.etoile(8, .3, 1.35, "violet", 1)
    t.etoile(4, .24, 1.3, "cyan*", 2)
    t.rond(0, 0, .25, "blanc*", 3)
