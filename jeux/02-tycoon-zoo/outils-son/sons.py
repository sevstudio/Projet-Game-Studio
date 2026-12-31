"""
Rôle    : fabrique les dix bruitages du lancer (canon, jauge, vol), par calcul : aucun son enregistré ni repris.
          Usage : python outils-son/sons.py  ->  assets/sons/*.ogg (il faut numpy et ffmpeg), et une
          bande d'écoute qui imite un lancer entier : preuves/2026-12/2026-12-31_zoo-sons-lancer.mp3
          Dix au plus : Roblox limite les envois de sons à dix par mois sans identité vérifiée.
Origine : ÉCRIT
Auteur  : Romain Lesur
Date    : 2026-12-31
"""
import subprocess
from pathlib import Path

import numpy as np

F = 44100
SORTIE = Path(__file__).resolve().parent.parent / "assets" / "sons"
hasard = np.random.default_rng(7)


def temps(duree):
    return np.arange(int(duree * F)) / F


def ton(frequences):  # fréquence qui varie : on additionne la phase
    return np.sin(2 * np.pi * np.cumsum(frequences) / F)


def souffle(n, bas, haut):  # bruit limité à une bande, bords adoucis
    spectre, f = np.fft.rfft(hasard.standard_normal(n)), np.fft.rfftfreq(n, 1 / F)
    b = np.fft.irfft(spectre / (1 + (bas / np.maximum(f, 1)) ** 4) / (1 + (f / haut) ** 4), n)
    return b / np.abs(b).max()


def frappe(duree, modes):  # objet frappé : (fréquence, force, extinction en secondes)
    t = temps(duree)
    return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in modes)


def poser(total, son, a):  # ajoute `son` à `a` secondes
    i = int(a * F)
    son = son[: len(total) - i]
    total[i : i + len(son)] += son


def barreau():  # « tok » de bois creux
    s = frappe(0.3, [(430, 1, 0.05), (1120, 0.45, 0.025), (2050, 0.2, 0.012), (190, 0.5, 0.04)])
    t = temps(0.3)
    return s + 0.25 * souffle(len(t), 800, 4000) * np.exp(-t / 0.006)


def glissade():  # sifflet qui descend dans le tube, puis « thoump » au fond
    total, t = np.zeros(int(1.15 * F)), temps(0.68)
    k = t / t[-1]
    f = 980 * (230 / 980) ** (k ** 1.25) * (1 + 0.018 * np.sin(2 * np.pi * 9 * t))
    forme = np.minimum(1, t / 0.03) * np.minimum(1, (t[-1] - t) / 0.06)
    poser(total, (ton(f) + 0.22 * ton(2 * f) + 0.1 * ton(3 * f)) * forme * 0.6, 0)
    poser(total, souffle(len(t), 500, 2600) * forme * k * 0.3, 0)
    u = temps(0.45)
    poser(total, ton(62 + 95 * np.exp(-u / 0.035)) * np.exp(-u / 0.11) * 1.1, 0.68)
    poser(total, frappe(0.45, [(172, 0.35, 0.12), (344, 0.15, 0.07)]), 0.68)
    return total


def pret():  # « clonk » du gros tube, puis deux notes gaies : prêt !
    total = np.zeros(int(1.1 * F))
    poser(total, frappe(0.7, [(146, 1, 0.16), (311, 0.6, 0.12), (523, 0.35, 0.09), (871, 0.22, 0.05), (1490, 0.12, 0.03)]), 0)
    u = temps(0.08)
    poser(total, 0.5 * souffle(len(u), 200, 2500) * np.exp(-u / 0.012), 0)
    for a, f in ((0.17, 659.3), (0.29, 987.8)):
        poser(total, 0.5 * frappe(0.7, [(f, 1, 0.16), (2 * f, 0.3, 0.09), (4 * f, 0.12, 0.03)]), a)
    return total


def armer():  # cliquet qui accélère pendant que le ressort se comprime
    total, t = np.zeros(int(1.2 * F)), temps(1.15)
    k = t / t[-1]
    f = 120 * (420 / 120) ** (k ** 1.6) * (1 + 0.03 * k * np.sin(2 * np.pi * 17 * t))
    poser(total, (ton(f) + 0.35 * ton(2 * f) + 0.2 * ton(3 * f)) * (0.12 + 0.4 * k) * np.minimum(1, (t[-1] - t) / 0.05), 0)
    a, ecart = 0.0, 0.14
    while a < 1.08:
        h = 1 + 0.5 * a
        poser(total, 0.6 * frappe(0.09, [(900 * h, 1, 0.012), (2300 * h, 0.5, 0.007), (310, 0.6, 0.018)]), a)
        a, ecart = a + ecart, max(0.04, ecart * 0.88)
    return total


def tic():  # lame de xylophone : le jeu la joue de plus en plus aigu quand la jauge monte
    return frappe(0.22, [(523.3, 1, 0.05), (1569.8, 0.4, 0.02), (2093, 0.25, 0.012)])


def parfait():  # arpège de victoire, tout en haut de la jauge
    total = np.zeros(int(1.45 * F))
    for a, f in ((0, 523.3), (0.09, 659.3), (0.18, 784), (0.27, 1046.5), (0.27, 1318.5), (0.27, 1568)):
        poser(total, frappe(1.15, [(f, 1, 0.28), (2 * f, 0.35, 0.14), (3 * f, 0.15, 0.07)]), a)
    t = temps(1.1)
    poser(total, 0.18 * souffle(len(t), 5000, 12000) * np.exp(-t / 0.3), 0.27)
    return total


def bien():  # deux notes : arrêt correct
    total = np.zeros(int(0.65 * F))
    for a, f in ((0, 523.3), (0.1, 784)):
        poser(total, frappe(0.5, [(f, 1, 0.12), (2 * f, 0.3, 0.07), (3 * f, 0.12, 0.03)]), a)
    return total


def vent():  # air qui file, en boucle : tout est périodique sur 6 s, sans couture
    n, duree = 6 * F, 6
    t = temps(duree)
    grave, aigu = souffle(n, 120, 500), souffle(n, 600, 2200)
    vague = 0.5 + 0.5 * np.sin(2 * np.pi * t * 3 / duree)
    return grave * (0.8 + 0.2 * np.sin(2 * np.pi * t * 2 / duree)) + aigu * (0.15 + 0.35 * vague)


def passage():  # « fouu » : une zone franchie, ou le corps qui s'ouvre d'un coup
    t = temps(0.5)
    k = t / t[-1]
    forme = np.sin(np.pi * k ** 0.6) ** 2
    grave, aigu = souffle(len(t), 250, 900), souffle(len(t), 1200, 4500)
    return forme * (grave * (1 - 0.6 * k) + aigu * 0.9 * k)


def cerceau():  # anneau de cristal : note, quinte et octave en cascade
    total = np.zeros(int(1.0 * F))
    for a, f in ((0, 1046.5), (0.05, 1568), (0.1, 2093)):
        poser(total, frappe(0.85, [(f, 1, 0.2), (2.76 * f, 0.25, 0.06)]), a)
    return total


def adoucir(s):  # même niveau pour tous, sans saturer
    s = np.tanh(1.3 * s / np.abs(s).max())
    return s * 0.85 / np.abs(s).max()


def convertir(s, chemin, *reglages):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", *reglages, str(chemin)],
                   input=s.astype("<f4").tobytes(), check=True)


def ecoute(sons):  # un lancer entier, aux instants, volumes et hauteurs du jeu (client/Canon, Jauge, Vol)
    bande = np.zeros(20 * F)

    def jouer(nom, a, volume, vitesse=1.0):
        s = sons[nom]
        poser(bande, volume * np.interp(np.arange(0, len(s) - 1, vitesse), np.arange(len(s)), s), a)

    for i in range(6):
        jouer("barreau", 0.2 + i * 0.2, 0.22, 0.55)
    for i in range(3):
        jouer("barreau", 1.55 + i * 0.29, 0.4, 0.9 + 0.12 * i)
    jouer("glissade", 2.95, 0.5)
    jouer("pret", 3.75, 0.5)
    for v in range(2, 21, 2):  # montée de la jauge : 1,1 s
        jouer("tic", 5 + 1.1 * v / 20, 0.3, 2 ** (v / 20))
    jouer("barreau", 6.12, 0.5, 1.6)
    jouer("parfait", 6.2, 0.55)
    jouer("armer", 6.25, 0.45)
    debut = 7.6
    jouer("vent", debut, 0.3)
    jouer("vent", debut + 6, 0.3)
    jouer("passage", debut + 1.5, 0.5, 0.75)
    for i in range(6):
        jouer("passage", debut + 2.4 + i * 1.1, 0.35, 0.9 + 0.08 * i)
    for i in range(3):
        jouer("cerceau", debut + 3 + i * 2.4, 0.5, 0.9 + 0.12 * (i + 1))
    return bande


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    sons = {}
    for f in (barreau, glissade, pret, armer, tic, parfait, bien, vent, passage, cerceau):
        s = f()
        if f is not vent:  # bords nets, sauf la boucle
            n = int(0.002 * F)
            s[:n] *= np.linspace(0, 1, n)
            s[-4 * n :] *= np.linspace(1, 0, 4 * n)
        s = sons[f.__name__] = adoucir(s)
        assert np.isfinite(s).all() and 0.1 < len(s) / F <= 6
        convertir(s, SORTIE / f"{f.__name__}.ogg", "-c:a", "libvorbis", "-q:a", "6")
        print(f"{f.__name__}: {len(s) / F:.2f} s, moyenne {20 * np.log10(np.sqrt((s**2).mean())):.1f} dB")
    v = sons["vent"]
    assert abs(v[0] - v[-1]) < 5 * np.abs(np.diff(v)).max(), "couture audible dans la boucle du vent"
    convertir(adoucir(ecoute(sons)), SORTIE.parents[3] / "preuves/2026-12/2026-12-31_zoo-sons-lancer.mp3", "-q:a", "3")
