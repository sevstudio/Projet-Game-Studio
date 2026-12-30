# Revue de la phase 2 : « Launch for Eggs » (30/12/2026, relecteur Opus)

## Note : 14,5 / 20 (phase 1 : 12,5)

Le serveur est solide, le rythme des 30 premières minutes est maintenant dans la cible, et le code des décors, de la salle de force et des lancers est propre. Trois défauts sont à corriger avant de publier : la sauvegarde du dernier joueur qui part, la fenêtre des gains hors ligne qui risque de ne jamais s'afficher, et la fenêtre « Réserve » beaucoup trop lourde. Le jeu s'arrête toujours net, vers 35 à 50 minutes.

| Critère | Note | Pourquoi |
|---|---|---|
| Boucle et rythme | 14 | Zone 2 vers 4 min, monde 2 vers 25 à 35 min : dans la cible. Plus rien après le dernier palier. |
| Sécurité serveur | 16,5 | Tout est décidé et borné par le serveur. Reste un robot de chasse environ 8 fois plus rapide qu'un humain. |
| Sauvegarde | 14 | Verrou, nettoyage et nouveaux essais bien faits. Un trou à la fermeture du serveur. |
| Mobile et performances | 11,5 | Fenêtre Réserve à plus de 20 000 instances, argent masqué pendant le tutoriel. Rien n'est mesuré. |
| Interface et mise en scène | 14,5 | Gabarit cohérent, HUD proche de l'exemple du coffre. Le verdict du nid est effacé aussitôt affiché. |
| Style voxel et décor | 15,5 | Plots, biomes, salle à 8 aspects : la demande est suivie. L'œuf du nid n'annonce pas l'animal. |
| Qualité du code | 15 | Modules clairs, formules testées, reconstruction partielle. |

**Méthode.** Revue faite en lisant tout le code, **sans lancer le jeu**. Repères : **[code]** établi par la lecture · **[calcul]** calculé avec les chiffres du dépôt · **[à confirmer]** dépend du comportement de Roblox. Les notes visuelles viennent du code, de l'aperçu des modèles et de l'exemple du coffre, pas de captures du jeu.

## 1. Problèmes, par gravité

### Critiques (avant toute publication)

**C1. La dernière sauvegarde peut être perdue quand le dernier joueur part** [code ; fréquence à confirmer]
`Main.server.luau:520-533` et `541-555`. `partir` retire la session **avant** d'écrire. Si le serveur ferme à ce moment, `BindToClose` ne voit plus aucune session et rend la main tout de suite, sans attendre l'écriture en cours ni ses nouveaux essais (2 s puis 4 s).
*Scénario* : un joueur seul attrape un Légendaire et quitte. Il peut perdre jusqu'à 60 s de jeu, et le verrou n'est pas rendu.
*Correction* : compter les écritures en cours dans `Profils.sauver` (+1 au début, −1 à la fin) et faire attendre `BindToClose` jusqu'à zéro.

**C2. La fenêtre « Pendant ton absence » risque de ne jamais s'afficher** [à confirmer]
`Cinematique.luau:525` et `Main.client.luau:101` écoutent tous les deux `Evenement`. D'après des développeurs du forum Roblox, les événements reçus avant toute écoute ne vont qu'à la **première** connexion. Ici c'est `Cinematique`, chargé avant, qui ignore tout sauf `jaugeFin`. `etat` est redemandé, mais pas `horsLigne`, ni l'alerte « Sauvegarde indisponible » (répétée toutes les 60 s seulement).
*Scénario* : le profil est prêt avant l'interface du client. L'argent est bien ajouté, mais le joueur ne sait pas pourquoi. Le hors-ligne n'a jamais été testé, donc cela a pu passer inaperçu.
*Correction* : une seule écoute, dans `Main`. `Cinematique` expose une fonction `jaugeFin(resultat)` que `Main` appelle.

### Graves

**G1. La fenêtre « Mes animaux » crée plus de 20 000 instances** [calcul]
`Ui.luau:81-97`, `201-207` et `Fenetres.luau:121`. Comme `Images.plot` vaut `nil`, chaque carte d'animal dessine 112 plots, soit **448 instances** de décor. Avec 46 animaux (26 posés, 20 en réserve) : **20 608 instances**, plus 46 vues 3D. Tout est détruit puis recréé à chaque nouvel état (`Ui.luau:379-394`) : un placement, une vente, un niveau de force. Une vente confirmée le fait même deux fois.
*Effet attendu* : gel net sur téléphone (non mesuré).
*Correction* : envoyer une tuile de plot et remplir `Images.plot` (une image par carte). En attendant, ne pas mettre de plots sur les cartes d'animaux. Ensuite, ne redessiner que les cartes changées.

**G2. « L'ŒUF EST À TOI ! » disparaît aussitôt** [code]
`Chasse.luau:187-192` et `Cinematique.luau:529-531`. Après une prise réussie, le serveur envoie `jaugeFin` puis `vol` dans la même image. `Cinematique.vol` ferme la scène du nid, donc le texte avec. `Jauge.verdict` n'affiche rien non plus au nid (`Jauge.luau:127`). Le moment le plus gratifiant du jeu n'a qu'un petit message.
*Correction* : attendre environ 1,2 s dans `Chasse.arreter`, après `reussite(...)` et avant `rentrer`, en revérifiant `vivante`.

**G3. Au tactile, le bandeau du tutoriel cache l'argent** [code]
`Decor.luau:208-220` et `Hud.luau:117-121`. Les deux sont en bas au centre (−10 px et −6 px), et le bandeau passe devant avec un fond presque opaque. Le joueur sur téléphone ne voit pas son argent pendant les 4 étapes, dont « Marche sur le bouton vert ».
*Correction* : au tactile, placer le bandeau en haut, sous la barre de force, ou le remonter de 60 px.

**G4. Un nouveau joueur peut être expulsé d'un serveur qui a de la place** [code]
`Main.server.luau:524-532`. Le terrain n'est libéré qu'**après** la sauvegarde, qui peut durer plusieurs secondes en cas d'échec. Le remplaçant arrivé entre-temps reçoit « Le serveur est complet » (`475-478`).
*Correction* : vider le zoo et libérer `occupes[i]` avant d'appeler `Profils.sauver`. Dans `arriver`, attendre quelques secondes qu'un terrain se libère avant d'expulser.

**G5. Le jeu se termine en 35 à 50 minutes** [calcul]
`Reglages.luau:62-73`. Une fois le monde 2 ouvert, les cinq derniers paliers (400 K$ à 150 M$) tombent en **10 à 13 minutes**. Il ne reste que l'Affiche. Voir la section 2.
*Correction* : la renaissance (déjà proposée dans la fiche) ; à défaut, multiplier par 5 à 10 les prix des trois derniers paliers.

### Moyens

**M1. Un script peut chasser environ 8 fois plus vite qu'un humain** [calcul]
`Chasse.luau:21, 38-43` et `111-116`. Le client reçoit le centre, la période et l'heure de départ de la jauge, et « passer » ramène chaque vol à 0,5 s. Une chasse automatisée dure 2,5 à 3 s, toujours parfaite, contre environ 22 s (13 s en passant les vols). Sans échange ni Robux, seul le classement du serveur en souffre.
*Correction* : refuser `lancer` moins de 8 s après le précédent. Un humain n'y perd rien.

**M2. La force ne se sent pas au nid, puis ne sert plus à rien** [calcul]
`Reglages.luau:37-39`. Avec une imprécision de 50 à 80 ms, un joueur réussit déjà le nid **98 à 100 % du temps à force 0**. L'élargissement est donc invisible. Après la force 25, plus aucun effet, alors que le plafond est à 1 000. Le bouton vend encore les zones de force 7 et 8 (2,3 M$ et 14 M$), et passer de 15 à 25 demande **67 minutes** même en zone 8.
*Correction* : partir de 0,18 à 0,22 au lieu de 0,40, et donner à la force un effet durable (chances, poids de l'animal ou revenu, +1 % par niveau par exemple). À tester avec de vrais joueurs.

**M3. Le stand à œufs reste un mauvais achat** [calcul]
`Reglages.luau:55`. Un œuf coûte 120 s du **meilleur** revenu, réserve comprise. À 3 M$/s, l'œuf du monde 2 coûte environ 360 M$ pour 2 900 $/s en moyenne : **34 heures** pour le rembourser, alors que la chasse est gratuite.
*Correction* : 20 à 30 s de revenu, ou des œufs que la chasse ne donne pas.

**M4. L'œuf du nid ment sur son contenu** [code]
`Monde.luau:471-472` : l'œuf a toujours l'aspect panda (monde 1) ou léviathan (monde 2), alors que le plan demande des couleurs qui annoncent l'animal et que les 10 œufs sont déjà modélisés. De plus, le halo de rareté (`Jauge.luau:155-168`) n'est jamais retiré : au vol suivant, le joueur voit celui de la chasse **précédente** jusqu'à la nouvelle jauge.
*Correction* : côté client, remplacer le modèle par `oeuf_<espèce>` quand la jauge du nid arrive, et retirer le halo à `finChasse`.

**M5. Les nouveaux modèles ont perdu une partie de leur vie** [calcul sur `pivots.json`]
`Animaux.luau:145-150` et `Creature.luau:54-57`. La tête est repérée par sa position : **6 espèces sur 10 ne tournent plus la tête** (poussin, grenouille, panda, gelée, crabe, chouette). Aucune partie ne s'appelle « Oeil », donc plus aucun clignement.
*Correction* : donner le rôle « Tete » aux meshs dont le nom contient `tete`, et tester ce rôle au lieu de la position.

**M6. Le coût du décor n'est pas mesuré** [estimation à la main]
`default.project.json` coupe le streaming, et `Decor.luau:406-423` parcourt toutes les parties animées à chaque image. J'estime la carte à environ 6 000 parties fixes, plus 700 environ par zoo, avec plusieurs centaines de parties animées déplacées à chaque image près des stands (portée « Flotte » : 350 studs). S'y ajoutent 3 700 à 13 900 triangles par animal, jusqu'à 26 animaux par zoo.
*Correction* : mesurer sur un vrai téléphone avant d'optimiser. Premières pistes : « Flotte » à 120 studs, animation une image sur deux, streaming activé.

**M7. Une partie du jeu n'existe que dans la place Studio** [code]
Le pack `ModelesZoo` n'est pas géré par Rojo (`Creature.luau:19`). Un `rojo build`, comme le conseille `RAPPORT_MATIN.md`, redonne les animaux en cubes **sans avertissement**. De même, `Carte.luau:36` garde la carte déjà posée, même si `Monde.luau` a changé depuis.
*Correction* : enregistrer le pack en `.rbxm` dans le dépôt et l'ajouter au projet Rojo ; mettre un attribut de version sur `workspace.Monde` et avertir s'il diffère.

**M8. Deux situations de sauvegarde restent muettes** [code]
- `Profils.luau:119-127` : si un autre serveur a repris le profil, l'écriture est refusée mais la fonction rend `true`. Le joueur continue sans savoir que rien n'est gardé.
- `Profils.luau:71-105` : après un plantage, l'attente du verrou dure environ 14 s sans message ; le joueur est dans la rue, sans zoo. Si le joueur part pendant le chargement (`Main.server.luau:481-486`), le verrou n'est pas rendu non plus.

*Correction* : rendre `false` et prévenir le joueur ; afficher « Chargement de ton zoo… » ; rendre le verrou dans ce cas.

**M9. La compensation du ping est peut-être doublée** [à confirmer]
`Chasse.luau:165`. L'aiguille suit l'heure du serveur, donc seul le trajet **aller** du message est à compenser. Le forum est partagé : `GetNetworkPing()` rendrait l'aller simple ou l'aller-retour. Dans le second cas, à 200 ms de ping, l'aiguille est jugée 0,11 trop tôt, soit deux fois la demi-largeur du « parfait » (0,05).
*Correction* : mesurer avec le simulateur réseau de Studio, puis diviser par deux si besoin.

### Mineurs

- **m1.** `Fenetres.luau:112` : « Oui, vendre » redessine la fenêtre avec l'ancien état, puis encore à la réponse du serveur.
- **m2.** `Main.server.luau:387-389` : « Placer les meilleurs » échoue sans message si la réserve débordait.
- **m3.** `Main.server.luau:249` : `placer` reste permis en chasse ; un client modifié peut finir à 21 animaux en réserve.
- **m4.** `Decor.luau:226-235` : la surbrillance montre l'achat **le moins cher**, souvent l'Affiche, pas le plus utile.
- **m5.** `Decor.luau:296` dit « Va au portail », mais l'objet s'appelle « Canon à œufs ».
- **m6.** `Main.server.luau:428` : « 1 animaux ».
- **m7.** `Reglages.luau:47` : `DUREE_VOL` ne sert plus ; les vraies durées sont dans `Chasse.luau:19-20`.
- **m8.** Toujours ni musique ni ambiance sonore.
- **m9.** `RAPPORT_MATIN.md` et la fiche `Tycoon-Zoo` du coffre parlent encore des haltères et du banc payants ; `Tycoon-Zoo-Equilibrage` garde l'ancien prix de la force.

## 2. Rythme calculé

60 parties simulées par profil avec les chiffres de `Reglages.luau`. Hypothèses : 95 % de réussite au nid, 50 % de lancers parfaits, achats immédiats. Un vrai débutant sera plus lent. Médianes en minutes :

| Étape | Cible | Moitié chasse, moitié salle | 30 % en salle | Moitié-moitié, vols passés | Toujours en salle |
|---|---|---|---|---|---|
| 1er achat (100 $) | 20 à 30 s | 0,2 | 0,2 | 0,2 | 0,2 |
| Zone 2 (5 K$) | 3 à 5 | **4,4** | 4,2 | 3,9 | 6,8 |
| Palier 5 (120 K$) | | 21 | 18 | 16 | 147 |
| Force 15, monde 2 | 30 à 45 | **27** (22 à 31) | **35** (29 à 41) | 25 | 22 |
| Dernier palier (150 M$) | sans fin | **41** (33 à 49) | 49 | 36 | jamais en 4 h |

- **Le début est réussi** : le changement de prix de la zone 2 et la force gratuite ont corrigé le « deux fois trop vite » de la phase 1.
- **Les niveaux sont bien de plus en plus durs** : 10 xp pour le premier, 3 857 xp en tout jusqu'à 15, puis 108 601 xp de 15 à 25.
- **Rester en salle sans jouer ouvre le monde 2 plus tôt (22 min) que jouer normalement (27 min).** C'est acceptable, car le revenu reste alors minuscule, mais la salle ne demande aucune action.
- **La fin s'effondre** : le revenu est multiplié par 500 au monde 2, pas les prix.

## 3. Triche : ce qui a été vérifié

Aucune demande du client ne donne d'argent, d'animal ou de force sans contrôle du serveur. Types, bornes, NaN, propriété, distance, capacité et fréquence sont vérifiés. Achats au sol et entraînement ne passent par aucune demande. `PasserVol` ne fait que raccourcir un vol en cours. L'achat d'œufs pour la revente perd de l'argent en moyenne (352 $ pour 500 $ au monde 1). Se téléporter dans son propre zoo reste possible, sans gain notable hors M1.

Fuites : rien de notable. Les connexions des cinématiques, des œufs tournants et de la révélation sont bien coupées, et la caméra est rendue en cas de mort ou d'erreur.

## 4. Suivi de la revue précédente

- **Corrigés** : P1, P2, P3, P5, P6, P7, P8, P11, P15, P16, P17, P19 ; P12 par le verrouillage en paysage.
- **En partie** : P9 (« Placer les meilleurs » et ventes groupées ajoutés, mais fenêtre plus lourde qu'avant), P14 (reste C1 et M8), P18 (la révélation s'abrège, le choix final demande toujours un clic), P20, P21.
- **Toujours là** : P4 (fin du jeu), P10 (stand), P13 (robot).

## 5. Axes d'amélioration, par rapport effet / effort

| # | Action | Effet | Effort |
|---|---|---|---|
| 1 | C1, C2, G4 : sauvegarde à la fermeture, écoute unique, terrain libéré plus tôt | vital | faible |
| 2 | G2, G3 : pause après la prise, bandeau déplacé | fort | très faible |
| 3 | G1 : tuile de plot en image | fort sur mobile | faible |
| 4 | M4, M5 : œuf à l'image de l'animal, têtes et yeux animés | fort | faible |
| 5 | M2, M3 : jauge du nid plus étroite, force utile, œufs moins chers | fort | faible, à tester |
| 6 | G5 : renaissance | très fort | moyen |
| 7 | M6 : mesures sur un vrai téléphone, puis réglage des portées | fort | moyen |
| 8 | Rendre la salle active : un toucher en rythme donne un bonus d'xp | moyen | moyen |
| 9 | Musique et ambiance par monde | moyen | faible |

## 6. Ce que je n'ai pas vérifié

- Rien n'a été lancé : ni Studio, ni téléphone, ni manette, ni partie à plusieurs.
- Le rendu réel (couleurs, chevauchements, cadrages des cinématiques) reste à contrôler par captures.
- La sauvegarde demande une place publiée avec l'accès API ; C1 et M8 viennent de la lecture du code.
- Le nombre de parties est une estimation : `Monde.construire()` affiche le chiffre exact dans la console.
