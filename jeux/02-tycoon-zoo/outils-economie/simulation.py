"""
Rôle    : simulation de l'économie du tycoon zoo, hors du jeu : temps pour atteindre chaque zone.
          Lit les chiffres dans src/shared/Reglages.luau et Variantes.luau. Les formules sont recopiées
          de Progression.luau et Economie.luau : les changer aux deux endroits.
Usage   : python outils-economie/simulation.py            (tableau, quelques minutes)
          python outils-economie/simulation.py controle   (valeurs à comparer avec Verifications.luau)
Joueurs :
  borne   : majorant de toute stratégie. Animaux parfaits (légendaire énorme arc-en-ciel) dès l'arrivée dans une
            zone, argent jamais dépensé (chaque prix est seulement « atteint »), entraînement sans arrêt ET un
            lancer toutes les 13 s, vendu au meilleur prix, avec les objectifs. Personne ne peut aller plus vite.
  idéal   : ne s'arrête jamais (24 h/24), jauge à 20, trois cerceaux, passe toutes les scènes, achète et vend
            aussitôt. Le plus rapide de nombreuses façons de jouer.
  normal  : jauge et cerceaux moyens, scènes regardées. Temps de jeu effectif, sans les gains hors ligne.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-30
"""

import random
import re
import statistics
import sys
from math import floor
from multiprocessing import Pool
from pathlib import Path

SHARED = Path(__file__).resolve().parent.parent / "src" / "shared"
NB_ZONES, NB_OBJETS = 70, 100
H = 3600


def lire():
    texte = re.sub(r"--[^\n]*", "", (SHARED / "Reglages.luau").read_text(encoding="utf8"))
    p = {k: float(v) for k, v in re.findall(r"^\t([A-Z_0-9]+) = ([\d.e]+)(?=,)", texte, re.M)}

    def blocs(nom, motif):
        corps = re.search(r"^\t" + nom + r" = \{(.*?)^\t\}|^\t" + nom + r" = (\{.*?)$", texte, re.M | re.S)
        return [tuple(float(x) for x in t) for t in re.findall(motif, corps[1] or corps[2])]

    n = r"([\d.e]+)"
    p["RARETES"] = blocs("RARETES", rf"base = {n}, chance = {n}")
    p["OEUFS"] = blocs("OEUFS", rf"chance = {n}, pente = {n}, rang = {n}, variante = {n}")
    p["PALIERS"] = blocs("PALIERS", rf"prix = {n}, zone = {n}, places = {n}")
    p["PRIX_DEBUT"] = [float(x) for x in re.search(r"PRIX_DEBUT = \{([^}]*)\}", texte)[1].split(",") if x.strip()]
    p["CERCEAU_BONUS"] = blocs("CERCEAU_BONUS", rf"bonus = {n}, poids = {n}")
    variantes = (SHARED / "Variantes.luau").read_text(encoding="utf8")
    for nom, fin in (("TAILLES", "MATIERES = {"), ("MATIERES", "ORDRE_TAILLES")):
        corps = variantes.split(nom + " = {", 1)[1].split(fin, 1)[0]
        p[nom] = [tuple(map(float, t)) for t in re.findall(rf"mult = {n}, chance = {n}", corps)]
    assert [len(p[k]) for k in ("RARETES", "TAILLES", "MATIERES", "OEUFS", "PALIERS", "CERCEAU_BONUS")] == [3, 4, 7, 5, 10, 5]
    return p


class Jeu:
    def __init__(self, p):
        self.p = p
        self.xp = [floor(p["XP_BASE"] * p["XP_CROISSANCE"] ** n * (1 + n / p["XP_DEMI"]) ** p["XP_PUISSANCE"]) for n in range(800)]
        x2 = 1 + p["X2_DUREE"] / p["X2_ATTENTE"]  # rond ×2 touché à chaque fois
        self.gain = [p["HALTERE_GAIN"] * p["HALTERE_CROISSANCE"] ** i * x2 for i in range(NB_OBJETS)]
        self.halteres = [self.prix(p["HALTERE_PRIX"], i) for i in range(1, NB_OBJETS + 1)]
        self.canons = [self.prix(p["CANON_PRIX"], i) for i in range(1, NB_OBJETS + 1)]
        axes = [p[k] for k in ("RARETES", "TAILLES", "MATIERES")]
        self.mults = [[m for m, _ in axe] for axe in axes]
        self.parfait = self.mults[0][-1] * max(self.mults[1]) * max(self.mults[2])
        self.contenu = [
            [[c * boost**k for k, (_, c) in enumerate(axe)] for axe, boost in zip(axes, (o[2], o[3], o[3]))] for o in p["OEUFS"]
        ]

    def prix(self, base, i):
        if i == 1:
            return 0
        debut = self.p["PRIX_DEBUT"]
        rabais = debut[i - 2] if i - 2 < len(debut) else 1
        return base * self.p["PRIX_CROISSANCE"] ** (i - 2) * (i - 1) ** self.p["PRIX_PUISSANCE"] * rabais

    # revenu d'une zone, coup de pouce du début compris (Progression.multZone)
    def valeur(self, zone):
        d = self.p["DEBUT_BONUS"] ** (1 - (zone - 1) / (self.p["DEBUT_ZONES"] - 1))
        return self.p["ZONE_REVENU"] ** (zone - 1) * max(1, d)

    def capacite(self, palier, enclos3=False):
        places = [self.p["CAPACITE_DEPART"], 0, self.p["ENCLOS3_PLACES"] * enclos3]
        for _, z, n in self.p["PALIERS"][:palier]:
            places[int(z) - 1] = n
        return int(sum(places))

    def affiche(self, n):
        return self.p["AFFICHE_BASE"] * self.p["AFFICHE_CROISSANCE"] ** n

    def prix_oeuf(self, zone, record):
        return max(self.p["OEUF_PRIX_MIN"] * self.p["ZONE_REVENU"] ** (zone - 1), record * self.p["OEUF_SECONDES"])

    def zone(self, force):
        return min(NB_ZONES, int(force // self.p["FORCE_PAR_ZONE"]) + 1)

    # cerceaux : somme des bonus attrapés
    def chance(self, zone, canon, jauge, cerceaux):
        c = round(self.p["CANON_CHANCE"] ** (canon - 1), 2)
        return self.p["CHANCE_ZONE"] ** (zone - 1) * c * (1 + jauge / self.p["JAUGE_MAX"]) * (1 + cerceaux)

    def vol(self, zone, canon):
        return max(self.p["VOL_MIN"], (self.p["VOL_BASE"] + self.p["VOL_PAR_ZONE"] * zone) / (1 + self.p["CANON_VITESSE"] * (canon - 1)))

    def borne(self):
        p, t, argent, force, xp, zone = self.p, 0.0, 0.0, 0, 0.0, 1
        passage, h, aff, palier = {1: 0.0}, 0, 0, 0
        while zone < NB_ZONES:
            while palier < len(p["PALIERS"]) and argent >= p["PALIERS"][palier][0]:
                palier += 1
            while h < NB_OBJETS - 1 and argent >= self.halteres[h + 1]:
                h += 1
            while argent >= self.affiche(aff):
                aff += 1
            animal = self.parfait * self.valeur(zone)
            objectifs = 4 * p["OBJECTIF_SECONDES"] / 13
            revenu = animal * (self.capacite(palier, argent >= p["ENCLOS3_PRIX"]) * p["AFFICHE_MULT"] ** aff * (1 + objectifs) + p["VENTE_SECONDES"] / 13)
            d = max(0.5, min((self.xp[force] - xp) / self.gain[h], 30 if t > H else 1))
            t, argent, xp = t + d, argent + revenu * d, xp + self.gain[h] * d
            while xp >= self.xp[force]:
                xp, force = xp - self.xp[force], force + 1
                if self.zone(force) > zone:
                    zone = self.zone(force)
                    passage[zone] = t
        return passage

    # style : serie (lancers rapprochés en arrivant dans une zone), serie_zone, court et long (secondes d'entraînement
    # entre deux lancers, pendant puis après la série), canon, affiche et oeufs (part de l'argent qu'on y met ; oeufs : ceux de la boutique, posés ou vendus aussitôt), scene
    # (secondes d'un lancer hors vol), jauge et cerceaux (tirages).
    def jouer(self, style, graine, limite, continuer=False, rebirths=0, garde=None, but=NB_ZONES):
        # rebirths : tours déjà faits ; garde : (canon, palier, enclos 3) gardés du tour d'avant ; but : zone où s'arrêter
        p, hasard = self.p, random.Random(graine)
        s = dict(t=0.0, argent=0.0, force=0, xp=0.0, zone=1, h=0, c=0, aff=0, palier=0, objectif=0, fait=0, record=0.0, oeufs=0, e3=False)
        s["c"], s["palier"], s["e3"] = garde or (0, 0, False)
        bonus, gain = p["REBIRTH_MULT"] ** rebirths, [g * p["REBIRTH_XP"] ** rebirths for g in self.gain]
        animaux, passage, premiers, dans_zone, lancers = [p["RARETES"][1][0] * self.valeur(1)], {1: 0.0}, {}, 0, 0
        objectifs = (("lancer", 1), ("niveau", 5), ("achat", 1), ("cerceau", 2))

        def revenu():
            return sum(animaux) * p["AFFICHE_MULT"] ** s["aff"] * bonus

        def adopter(chance):
            oeuf = hasard.choices(self.contenu, [o[0] * chance ** o[1] for o in p["OEUFS"]])[0]
            valeur = self.valeur(s["zone"])
            for poids, mults in zip(oeuf, self.mults):
                valeur *= hasard.choices(mults, poids)[0]
            animaux.append(valeur)
            s["record"] = max(s["record"], revenu())
            animaux.sort(reverse=True)
            while len(animaux) > self.capacite(s["palier"], s["e3"]):
                s["argent"] += animaux.pop() * p["VENTE_SECONDES"]

        def progresser(genre, n):
            nom, total = objectifs[s["objectif"] % 4]
            if nom == genre:
                s["fait"] += n
                if s["fait"] >= total:
                    s["objectif"], s["fait"] = s["objectif"] + 1, 0
                    s["argent"] += max(p["OBJECTIF_MIN"], revenu() * p["OBJECTIF_SECONDES"])

        def acheter():
            while True:
                a = s["argent"]
                if s["palier"] < len(p["PALIERS"]) and a >= p["PALIERS"][s["palier"]][0]:
                    s["argent"] -= p["PALIERS"][s["palier"]][0]
                    s["palier"] += 1
                    continue
                if not s["e3"] and a >= p["ENCLOS3_PRIX"]:
                    s["argent"], s["e3"] = a - p["ENCLOS3_PRIX"], True
                    premiers["enclos3"] = (s["zone"], s["t"])
                    continue
                if s["h"] < NB_OBJETS - 1 and a >= self.halteres[s["h"] + 1]:
                    s["h"] += 1
                    s["argent"] -= self.halteres[s["h"]]
                elif s["c"] < NB_OBJETS - 1 and a * style["canon"] >= self.canons[s["c"] + 1]:
                    s["c"] += 1
                    s["argent"] -= self.canons[s["c"]]
                elif a * style["affiche"] >= self.affiche(s["aff"]):
                    s["argent"] -= self.affiche(s["aff"])
                    s["aff"] += 1
                    continue
                elif style["oeufs"] and a * style["oeufs"] >= self.prix_oeuf(s["zone"], max(s["record"], revenu())):
                    s["argent"] -= self.prix_oeuf(s["zone"], max(s["record"], revenu()))
                    s["oeufs"] += 1
                    adopter(p["CHANCE_ZONE"] ** (s["zone"] - 1) * p["CHANCE_ACHAT"])
                    continue
                else:
                    return
                premiers.setdefault("achat", s["t"])
                progresser("achat", 1)

        def passer(duree, entraine):
            nonlocal dans_zone
            while duree > 1e-9:
                d, r = duree, revenu()
                if entraine:
                    d = min(d, max(1, (self.xp[s["force"]] - s["xp"]) / gain[s["h"]]))
                if s["h"] < NB_OBJETS - 1 and self.halteres[s["h"] + 1] > s["argent"]:
                    d = min(d, max(1, (self.halteres[s["h"] + 1] - s["argent"]) / r))
                s["t"] += d
                s["argent"] += r * d
                duree -= d
                if entraine:
                    s["xp"] += gain[s["h"]] * d
                    while s["xp"] >= self.xp[s["force"]]:
                        s["xp"] -= self.xp[s["force"]]
                        s["force"] += 1
                        progresser("niveau", 1)
                        if self.zone(s["force"]) > s["zone"]:
                            s["zone"], dans_zone = self.zone(s["force"]), 0
                            passage[s["zone"]] = s["t"]
                acheter()
                if s["zone"] >= but and not continuer:
                    return

        releves = []
        while s["t"] < limite and (s["zone"] < but or continuer):
            en_serie = dans_zone < style["serie"] + style["serie_zone"] * s["zone"]
            passer(style["court"] if en_serie else style["long"] * (1 + 0.3 * s["zone"]), True)
            if s["zone"] >= but and not continuer:
                break
            passer(style["scene"] + self.vol(s["zone"], s["c"] + 1), False)
            dans_zone, lancers = dans_zone + 1, lancers + 1
            premiers.setdefault("oeuf", s["t"])
            cerceaux = style["cerceaux"](hasard)
            chance = self.chance(s["zone"], s["c"] + 1, style["jauge"](hasard), sum(hasard.choices(*zip(*p["CERCEAU_BONUS"]), k=cerceaux)))
            adopter(chance)
            progresser("lancer", 1)
            if cerceaux:
                progresser("cerceau", cerceaux)
            acheter()
            releves.append((s["t"], revenu()))
        return dict(s, passage=passage, premiers=premiers, lancers=lancers, revenu=revenu(), releves=releves)


def toujours_20(_):
    return 20


def trois(_):
    return 3


def jauge_normale(h):
    return h.randint(6, 20)


def cerceaux_normaux(h):
    return h.choice((0, 1, 1, 2, 3))


NORMAL = dict(serie=10, serie_zone=0.3, court=40, long=150, canon=0.4, affiche=0.3, oeufs=0, scene=34, jauge=jauge_normale, cerceaux=cerceaux_normaux)


def style_ideal(h):
    return dict(
        serie=h.uniform(1, 25), serie_zone=h.uniform(0, 2), court=h.uniform(1, 25), long=10 ** h.uniform(1.5, 3.3),
        canon=h.uniform(0.02, 1), affiche=h.uniform(0.02, 1), oeufs=h.choice((0, h.uniform(0.02, 1))), scene=7, jauge=toujours_20, cerceaux=trois,
    )


def essai(args):
    style, graine, limite = args
    r = Jeu(lire()).jouer(style, graine, limite)
    r.pop("releves")
    return style, r


def heures(s):
    if s is None:
        return "-"
    return f"{s:.0f} s" if s < 90 else f"{s / 60:.0f} min" if s < 5400 else f"{s / H:.1f} h" if s < 36000 else f"{s / H:.0f} h"


def tableau():
    jeu, h = Jeu(lire()), random.Random(70)
    borne = jeu.borne()
    with Pool() as pool:
        essais = pool.map(essai, [(style_ideal(h), 1, 4000 * H) for _ in range(400)], chunksize=4)
        essais.sort(key=lambda e: e[1]["passage"].get(NB_ZONES, 1e12))
        # le meilleur style, puis d'autres tirages : la médiane évite de garder un coup de chance
        styles = [e[0] for e in essais[:5]]
        suites = pool.map(essai, [(st, g, 4000 * H) for st in styles for g in range(2, 11)])
        normaux = [r for _, r in pool.map(essai, [(NORMAL, g, 8000 * H) for g in range(9)])]
    groupes = [[r for st, r in suites[k * 9 : k * 9 + 9]] for k in range(5)]
    ideal = min(groupes, key=lambda g: statistics.median(r["passage"][NB_ZONES] for r in g))
    print("meilleur style :", {k: round(v, 2) for k, v in styles[groupes.index(ideal)].items() if not callable(v)})
    print("zone | borne | idéal | idéal le plus rapide | normal")
    for z in (2, 3, 5, 7, 10, 15, 20, 25, 30, 40, 50, 60, 65, 70):
        i = sorted(r["passage"][z] for r in ideal)
        plus_vite = min([i[0]] + [r["passage"].get(z, 1e12) for _, r in essais])
        n = [r["passage"].get(z, 1e12) for r in normaux]
        print(z, "|", " | ".join(map(heures, (borne[z], statistics.median(i), plus_vite, statistics.median(n)))))
    for nom, groupe in (("idéal", ideal), ("normal", normaux)):
        r = groupe[0]
        print(nom, ": 1er achat", heures(r["premiers"]["achat"]), "; 1er œuf du canon", heures(r["premiers"]["oeuf"]),
              f"; à la fin haltère {r['h'] + 1}, canon {r['c'] + 1}, affiche {r['aff']}, enclos {r['palier']}, {r['lancers']} lancers, {r['oeufs']} œufs achetés, revenu {r['revenu']:.1e} $/s")
    fin = ideal[0]["passage"][NB_ZONES]
    suite = jeu.jouer(styles[groupes.index(ideal)], 2, fin + 1000 * H, True)
    for plus in (1, 100, 300, 1000):
        ici = [r for t, r in suite["releves"] if t <= fin + plus * H][-1]
        print(f"zone 70 + {plus} h : revenu {ici:.2e} $/s")


# Un joueur normal qui fait tous ses rebirths dès qu'il peut : durée de chaque tour.
def tours(graine):
    jeu, garde, total, lignes = Jeu(lire()), None, 0.0, []
    for n in range(8):
        but = min(NB_ZONES, int(jeu.p["REBIRTH_ZONE"] + n * jeu.p["REBIRTH_PAS"]))
        r = jeu.jouer(NORMAL, graine + n, 8000 * H, rebirths=n, garde=garde, but=but)
        garde, total = (r["c"], r["palier"], r["e3"]), total + r["t"]
        lignes.append((but, r["t"], total, r["premiers"].get("enclos3"), r["argent"]))
    return lignes


def controle():
    jeu = Jeu(lire())
    print("xpNiveau(0, 100, 690) =", jeu.xp[0], jeu.xp[100], jeu.xp[690])
    print("prix haltère 2, 50, 100 =", *(f"{jeu.halteres[i - 1]:.6e}" for i in (2, 50, 100)))
    for c in (1, 2.4, 1e4):
        poids = [o[0] * c ** o[1] for o in jeu.p["OEUFS"]]
        print("œufs à chance", c, [round(100 * x / sum(poids), 3) for x in poids])


if __name__ == "__main__":
    if sys.argv[1:] == ["controle"]:
        controle()
    elif sys.argv[1:] == ["rebirths"]:
        for but, t, total, e3, argent in tours(1):
            print("zone", but, ": tour", heures(t), "; total", heures(total), "; enclos 3", e3, f"; argent {argent:.1e}")
    else:
        tableau()
