# Le genre « tycoon de créatures à œufs » (état fin décembre 2026)

Étude pour « Launch for Eggs ». On étudie des méthodes, on ne recopie ni nom, ni modèle, ni code.
Repères : **[officiel]** documentation Roblox · **[guide]** site de joueurs, peut dater ou se tromper · **[coffre]** notes de veille de Romain · **[avis]** ma déduction, non mesurée.

## 1. La boucle

Obtenir un œuf → révélation → poser la créature → elle rapporte par seconde → dépenser → atteindre un œuf plus rare.

| Jeu | Comment on obtient l'œuf | Ce qui bloque la suite | Prix d'un échec |
|---|---|---|---|
| Steal An Egg [guide][1] | le prendre au nid et rentrer avant le gardien | la vitesse (0, 900, 10 000, 40 000, 170 000, 700 000 selon le biome) | œuf perdu, « seulement du temps » |
| Soyez un éclair pour les œufs [coffre] | propulsion, choix d'un nid, retour poursuivi | vitesse et endurance | œuf perdu |
| Snipe For Animals [coffre] | tir à distance, jet de dés | la portée (entraînement) et la place dans l'enclos | tir raté |
| Build a Zoo [guide][2] | achat sur un tapis roulant | l'argent, les cases, le niveau du tapis | aucun |
| **Launch for Eggs** | lancer puis jauge du nid | la force (15 pour le monde 2) | un aller-retour perdu |

Points communs : la créature **est** l'économie, une statistique entraînée ouvre les zones, la place est limitée, l'échec coûte du temps et jamais un animal déjà gagné.

## 2. Les 10 premières minutes

- Roblox conseille d'amener le joueur au plaisir en **5 minutes ou moins**, avec un tutoriel court, et de fêter la première réussite. [officiel][3]
- L'accueil doit finir sur des **objectifs visibles** à court, moyen et long terme. [officiel][4]
- Vidéo de « Soyez un éclair » : une boucle entière tient en 75 s, avec des flèches au sol et de gros textes d'objectif. [coffre]

Cible proposée [avis], à mesurer avec de vrais joueurs :

| Moment | Ce que le joueur doit vivre |
|---|---|
| 0 à 30 s | premier œuf, animal posé, argent qui monte |
| 30 à 60 s | premier achat, changement visible dans le zoo |
| 1 à 3 min | première chasse, premier raté compris |
| 3 à 5 min | première zone ouverte |
| 5 à 10 min | premier animal Épique vu (chez soi ou chez un voisin), monde 2 annoncé |

## 3. Rétention

- **J1** dépend de l'accueil, de la clarté de la boucle et de la performance ; **J7** des objectifs et de la variété ; **J30** du contenu ajouté et du social. Rythme conseillé : petites mises à jour toutes les 2 à 4 semaines, grosses tous les 2 à 3 mois. [officiel][3]
- Il n'existe pas de taux de référence public fiable propre au genre : les chiffres trouvés se contredisent. Utiliser la comparaison avec des jeux similaires du tableau de bord Roblox (à partir de 100 joueurs par jour). **(non vérifié : seuil lu dans un résultat de recherche)**
- Leviers vus dans le genre : revenus hors ligne plafonnés, récompenses quotidiennes sur 7 jours, index à compléter, mutations, renaissance, événements. [coffre]
- Se comparer (façades, classement, visite) est le seul contenu qui ne coûte rien à produire : il faut que les voisins soient **vus**. [avis]

## 4. Économie exponentielle

- Modèle classique : les **coûts montent en exponentielle**, la production plus lentement ; des multiplicateurs relancent la production. Prix du suivant = `base × taux^(nombre possédé)`, taux de 1,07 pour la limonade d'AdVenture Capitalist. [article][5]
- La **renaissance** (prestige) permet d'aller plus loin sur la courbe à chaque tour. [article][5] C'est elle qui rend le « sans fin » possible avec peu de contenu.
- Steal An Egg : exemples de revenus de 1 $/s (poule), 180 $/s (renard), 1,8 K$/s ; mutations ×1,2, ×2,5, ×3,5. [guide][1]
- Conséquences pour nous [avis] :
  1. Un saut ×500 entre deux mondes exige des prix qui sautent d'autant **par rapport au revenu réel du joueur**, pas par rapport au prix précédent.
  2. **Toutes** les sources comptent : revenu passif, vente d'animaux et cadeaux. Il faut les simuler ensemble. Dans notre cas la vente des animaux en trop change peu le rythme ; c'est la qualité des animaux chassés qui le fixe (voir REVUE_OPUS.md).
  3. Un prix calculé sur le revenu courant se contourne si le joueur peut faire baisser ce revenu. Le calculer sur le **meilleur revenu atteint**.
- Suivre les entrées et sorties d'argent avant de toucher aux prix. [officiel][6]

## 5. Lisibilité sur téléphone

- Le mobile représente environ 80 % des sessions Roblox au premier trimestre 2026. **(chiffre d'agrégateurs, non vérifié à la source)** [7]
- Règles à tenir [avis, d'après la mission et les skills du dépôt] : cibles d'au moins 44 px, rien d'important sous le pouce gauche (déplacement) ni en bas à droite (saut), une seule fenêtre à la fois, un objectif à l'écran, nombres abrégés avec « $/s ».
- Le monde aussi est une interface : prix lisible à 30 studs, prochain achat repérable, étiquettes qui ne se superposent pas.
- Performance : peu de pièces animées par image, pas de reconstruction complète d'un terrain pour un petit changement.

## 6. Équité et règles

- Les chances affichées doivent être vraies et totaliser 100 %. C'est **obligatoire** dès que des Robux (ou une monnaie achetée en Robux) influencent un tirage, avec vérification de `PolicyService`. [officiel][8] Le jeu n'a aucun achat Robux ; les afficher quand même est un bon choix.
- À ne pas copier : fausse rareté, fausse urgence, récompense contre un « j'aime » (règle à vérifier avant tout usage).

## 7. Erreurs fréquentes du genre

1. Tout devient gratuit après un gros cadeau ou un nouveau monde.
2. L'action vedette (ici la chasse) devient inutile, ou la seule chose utile.
3. Une statistique continue de coûter cher alors qu'elle n'apporte plus rien.
4. Plus d'objectif après la dernière zone.
5. Gestion pénible quand la collection grandit (pas de « meilleurs animaux » en un clic).
6. Sauvegarde perdue sans message : la pire raison de ne pas revenir.
7. Animation répétée cent fois sans pouvoir la passer.

## 8. Limites de cette étude

- Aucun de ces jeux n'a été joué ici. Les pages de guides changent avec les mises à jour.
- Le guide Build a Zoo le plus détaillé et une page de taux de rétention ont refusé la lecture : seuls leurs résumés de recherche ont été vus.

## Sources

[1]: https://games.gg/roblox/guides/steal-an-egg-beginner-guide/
[2]: https://commonsensegamer.com/build-a-zoo-guide/
[3]: https://create.roblox.com/docs/production/analytics/retention
[4]: https://create.roblox.com/docs/production/game-design/onboarding
[5]: https://gamedeveloper.com/design/the-math-of-idle-games-part-i
[6]: https://create.roblox.com/docs/production/game-design/balance-virtual-economies
[7]: https://icon-era.com/statistics/roblox-player-count/
[8]: https://create.roblox.com/docs/production/monetization/paid-random-items

1. [Steal An Egg, guide débutant (mis à jour le 23/12/2026)][1], page lue
2. [Build a Zoo, guide][2], résumé de recherche seulement
3. [Roblox, rétention][3], page lue
4. [Roblox, accueil des nouveaux joueurs][4], page lue
5. [The Math of Idle Games, partie I][5], page lue
6. [Roblox, équilibrer une économie][6], page lue
7. [Part du mobile][7], résumé de recherche seulement
8. [Roblox, objets aléatoires payants][8], d'après la fiche du coffre

Coffre : `Tycoon-Zoo`, `Tycoon-Zoo-Equilibrage`, `Snipe-For-Animals`, `Soyez-un-eclair-pour-les-oeufs`, `Tycoons`, `Paid Random Items and RNG Policy`.
