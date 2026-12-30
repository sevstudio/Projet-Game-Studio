# Plan v3 (retour de Romain sur la v2, 30/12/2026) : contrat commun

Lis aussi CONTRAT.md, PLAN_V2.md, et dans le coffre `C:\Users\user\OneDrive - Institut Catholique de Lille\Documents\Roblox-Game\` :
01-Conception/Tycoon-Zoo-Demande-v3.md (la demande), 04-Veille/Reference-oeuf-espace-debut-de-partie.md + medias/oeuf-espace/
(vidéo de référence découpée ; ffmpeg est installé : regarde les images utiles à ta part). Étude : le principe,
jamais leurs noms, images ou modèles. Le coffre a aussi des fiches de méthode (Roblox - Connaissances, Blender).
État de départ : v2 (boucle complète jouée dans Studio).

## Les 70 zones, dans l'ordre (rang = index)
1 Prairie, 2 Ferme, 3 Verger, 4 Forêt, 5 Jungle, 6 Marécage, 7 Savane, 8 Bambouseraie, 9 Rivière, 10 Montagne,
11 Désert, 12 Canyon, 13 Oasis, 14 Steppe, 15 Taïga, 16 Toundra, 17 Banquise, 18 Grotte, 19 Caverne de cristal,
20 Volcan, 21 Vallée des fleurs, 22 Cerisiers, 23 Champignons géants, 24 Préhistoire, 25 Âge de glace,
26 Île tropicale, 27 Mangrove, 28 Lagon, 29 Récif, 30 Grand large, 31 Abysses, 32 Atlantide,
33 Falaises aux oiseaux, 34 Nuages, 35 Orage, 36 Arc-en-ciel, 37 Aurore, 38 Îles flottantes, 39 Palais céleste,
40 Stratosphère, 41 Station orbitale, 42 Lune, 43 Mars, 44 Astéroïdes, 45 Saturne, 46 Soleil, 47 Nébuleuse,
48 Comètes, 49 Cité alien, 50 Jungle alien, 51 Trou noir, 52 Dragons des forêts, 53 Dragons des mers,
54 Dragons de glace, 55 Dragons de lave, 56 Dragons d'orage, 57 Dragons d'or, 58 Dragons du néant, 59 Olympe,
60 Valhalla, 61 Sables des dieux, 62 Jardin des esprits, 63 Bonbons, 64 Coffre à jouets, 65 Monde arcade,
66 Pays des rêves, 67 Monde des miroirs, 68 Ville à l'envers, 69 Rouages du temps, 70 Le Premier Œuf

## La demande, point par point
- Animaux PAR THÈME de zone (forêt : singe, gorille…), 3 par zone (commun, rare, légendaire de la zone), dragons
  en fin de partie. Chacun existe en variantes : tailles normal / grand / petit (petit le plus rare, grand aussi
  plus cher que normal) ; matières normal / argent / or / émeraude / saphir / rubis / arc-en-ciel (rareté croissante).
  Combinables (grand or, petit argent…), le revenu monte avec la rareté. Le tout documenté.
- Œufs : plusieurs par zone, plus stylés quand la chance est grande : l'œuf laisse deviner sans dire. Une maman
  endormie par zone garde ses œufs ; on arrive, on prend l'œuf, puis l'animation d'éclosion actuelle.
- Vol : la piste des zones est VISIBLE depuis le spawn (shared/Piste.luau). On traverse toutes les zones jusqu'à la
  plus loin, avec nom + emoji + couleur de la zone qui s'affichent au passage, et les gains de stats en couleurs.
  La chance de base monte avec la distance ; 3 cerceaux au plus, petit bonus relatif à la base.
- Entrée dans le canon à refaire image par image (video_capture ou captures serrées) : échelle DROITE, le canon se
  baisse sans que le personnage se retrouve au-dessus, il entre précisément DANS la bouche. Sortie en boule qui
  roule sur elle-même, puis déploiement (déjà bien).
- Atterrissage « super-héros » : un poing au sol, un bras levé, tête baissée, puis il lève la tête et regarde ;
  il marche vers l'œuf.
- Place : les 4 canons regroupés au milieu, vers l'avant, visibles du spawn ; derrière, un mur invisible et la piste
  des zones à perte de vue. Une plateforme « Aller au canon » : on marche dessus, écran noir, on est devant son
  canon et l'animation commence. Une grande BOUTIQUE / VENTE unique, bien repérable, face aux zoos. Moins de maisons.
  Plus de stands dispersés (pop-corn…). Maisons et décors en voxel Blender ; les éoliennes / moulins tournent mal :
  les modéliser dans Blender, plus détaillés, pales à part qui tournent sur le bon axe. Papillons : à garder.
- Plus de « réserve » : l'inventaire est une barre de cases en bas (1, 2, 3…). Touche ou tape une case : l'animal
  est dans la main, à sa TAILLE RÉELLE. Dans la zone vente on décide de le vendre ; on peut aussi le poser au zoo.
- Vente : mini-explosion de billets au milieu de l'écran (toujours à peu près le même nombre), ils s'ajoutent un à
  un et le compteur monte jusqu'au total exact.
- Interface : niveau / XP EN BAS (sous le personnage) ; argent à GAUCHE, un peu plus haut, les « +$ » apparaissent
  bien en vue ; « LANCER » en BAS À DROITE ; fenêtres plus centrées, comme dans la vidéo.
- Économie exponentielle, pensée : début rapide, pas de fin (au-delà de la dernière zone on gagne toujours plus),
  et PERSONNE ne doit atteindre la zone 70 en moins de 14 jours, même en jouant (ou AFK) sans arrêt : viser au moins
  500 heures pour le joueur idéal, et le prouver par une simulation.
- Haltères et canons : gardés.

## Qui écrit quoi (ne touche à rien d'autre ; besoin ailleurs = dis-le dans ton rapport)
- LOGIQUE : server/ sauf Carte.luau ; shared/Reglages, Economie, Progression, Verifications, Format, Variantes
  (nouveau) ; client/Main.client ; CONTRAT.md.
- BESTIAIRE : shared/Zones ({id, nom, emoji, couleur, famille} x70), Especes, Creature ; client/Animaux ;
  outils-3d/voxel_bestiaire*.py, assets/bestiaire* ; BESTIAIRE.md.
- DÉCOR : shared/Monde ; server/Carte ; client/DecorZones, DecorModeles, Decor ; DECOR_ZONES.md ;
  outils-3d/voxel_decor*.py, assets/decor*.
- CINÉMA : client/Cinematique, Canon, Vol, Jauge, Revelation, Entrainement.client, Scene, Poses, Modeles.
- INTERFACE : client/Hud, Fenetres, Ui, Inventaire (nouveau, require par Main.client).

## Interfaces
- Variantes : animal = { id, e = espèce, t = "normal"|"grand"|"petit", m = "normal"|"argent"|"or"|"emeraude"|
  "saphir"|"rubis"|"arcenciel" }. `shared/Variantes.luau` : TAILLES[t] = {nom, echelle, mult, chance},
  MATIERES[m] = {nom, couleur, mult, chance}.
- Especes : liste { id, nom, zone = 1..70, rang = 1..3 } (+ Especes.parId). Les 16 anciennes sont recasées dans les
  zones qui leur vont, ids inchangés (sauvegardes).
- Creature.creer(cf, espece, parent, taille?, matiere?) : garde la compatibilité avec les appels actuels (lis-les) ;
  Creature.oeuf(cf, zone, palier 1..5, parent). Modèles dans ReplicatedStorage.ModelesZoo, nommés par l'id de
  l'espèce ; repli en blocs si absent.
- Piste : shared/Piste.luau (déjà écrit, ne pas changer sans le dire). Carte.aire(i) disparaît au profit de Piste.
  DÉCOR pose un sol serveur sous chaque aire et nid. DecorZones.suivre(rang) construit autour de ce rang (et garde
  les premières zones visibles du spawn) ; il n'y a plus de décor caché à part.
- Repères posés par DÉCOR (CollectionService) : "AllerCanon" (plateforme), "ZoneVente" (volume de vente),
  "Boutique". LOGIQUE les lit.
- Serveur → client : événements actuels (CONTRAT.md), plus `tirage.oeuf` = palier 1..5, `vente{total}`.
  Client → serveur : `lancer`, `arreterJauge`, `diriger`, `tenir(id|nil)`, `vendre(id)`, `placer(id, enclos)`,
  achats actuels. 10 cases ; inventaire plein = pas de lancer (message). Attribut joueur `EnMain` = "e;t;m" ou "".
- Studio : la place est partagée, NE LA MODIFIE PAS. Essais dans ta propre fenêtre Studio sur un fichier temporaire
  hors dépôt, fermée ensuite (seulement ce que tu as lancé). Blender partagé : crée ta propre scène, remets-la
  active à chaque appel, ne touche pas aux autres, n'enregistre pas le .blend.
Règles habituelles : français, CONVENTIONS.md, serveur maître, pas de git, pas de publication, aucun ID inventé,
Ui.reduit(), petits écrans tactiles.
