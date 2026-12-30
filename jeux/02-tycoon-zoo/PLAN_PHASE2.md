# Phase 2 (30/12, 02 h 30 → 09 h 00) : objectif « jeu pro »

## Demande de Romain (mot pour mot, résumé)
Regarder vraiment le coffre ; décor autour ; respecter le style voxel ; refaire toutes les interfaces
d'après les exemples ; décors complets et zones plus attrayantes ; lancers « limite cinématiques » ;
haltères gratuits : on se met sur une zone et on les utilise, on améliore la zone pour monter plus vite,
mais chaque niveau coûte plus cher ; tout visible dans Studio. Aucun commit.

## Cible visuelle (images du coffre `06-Styles-valides/images/`)
- Monde en **blocs à plots** : `Material = Plastic` + `TopSurface = Enum.SurfaceType.Studs` (vérifié dans
  Studio : les plots s'affichent, sans image). Vert vif, falaises en terrasses (strates brunes/violettes),
  arbres en cubes, rochers, fleurs, eau, nuages en blocs, ciel bleu franc.
  Référence : `GUI/gui-oeufs-ecran-de-jeu-complet.png`, `Miniature/`.
- Fenêtres : bandeau de couleur à plots avec titre blanc à contour noir + croix rouge, corps gris foncé,
  contour noir épais (`GUI/gui-six-panneaux-...webp`). HUD : grosses icônes avec libellé à contour sur les
  côtés, argent en bas à gauche, centre libre, pas de panneaux au milieu.
- Animaux en petits blocs détaillés (`Creatures/`), œufs voxel dont les couleurs annoncent l'animal
  (`Steal-An-Egg/`). Inspiration seulement : aucun nom ni modèle copié.
- Pas de dégradés « flous », pas de style « généré par IA ».

## Contrat commun (ne pas changer sans le dire dans le rapport)
- `shared/Voxel.luau` (agent MONDE) : palette et briques à plots réutilisables.
- `shared/Monde.luau` (agent MONDE) : `Monde.construire()` crée `workspace.Monde` (décor et structure fixes).
  Le serveur ne reconstruit pas si `workspace.Monde` existe : la carte est posée en dur dans la place.
- Zone de force : dans chaque terrain, une `BasePart` nommée `ZoneForce` (taille X et Z = surface d'effet),
  attribut `Terrain` (1 à 4), tag CollectionService `ZoneForce`. Construite par MONDE/Zoo, son aspect
  dépend de `profil.zoneForce` (1 à 8). Bouton au sol d'amélioration : tag `BoutonAchat`, `Achat = "zoneForce"`.
- Joueur, attributs posés par le serveur : `Force` (niveau), `ForceXp`, `ForceBesoin`, `ForceGain` (xp/s),
  `ZoneForce` (niveau de zone), `Entraine` (bool : sur sa zone, en train de soulever).
- Profil : `forceXp`, `zoneForce` ; les appareils payants disparaissent.
- Décors de zone : `prairie`, `foret`, `cristal` (+ nouveaux si utile), chacun un vrai biome.
- Assets envoyés : `shared/Images.luau` (table nom → `rbxassetid` ou nil) et `shared/Modeles.luau`
  (rempli par le chef après envoi). Toujours un repli si nil. Ne jamais inventer d'ID.

## Fichiers par agent (personne ne touche ceux des autres)
| Agent | Fichiers |
|---|---|
| MONDE | `shared/Voxel.luau`, `shared/Monde.luau`, `server/Carte.luau`, `server/Zoo.luau`, `shared/Construction.luau`, `client/Decor.luau`, `default.project.json` |
| FORCE | `server/Entrainement.luau` (nouveau), `server/Main.server.luau`, `server/Profils.luau`, `shared/Economie.luau`, `shared/Reglages.luau`, `shared/Verifications.luau`, `CONTRAT.md`, `client/Entrainement.client.luau` |
| INTERFACE | `client/Ui.luau`, `Hud.luau`, `Fenetres.luau`, `Jauge.luau`, `Main.client.luau`, `shared/Images.luau` (lecture) |
| CINÉMA | `client/Cinematique.luau` (nouveau), `client/Revelation.luau`, `server/Chasse.luau`, `shared/Sons.luau` |
| MODÈLES | `outils-3d/`, `assets/` (Blender, scène « Zoo » seulement : ne pas toucher la scène du jeu 1) |

`Main.client.luau` appartient à INTERFACE : il appelle `Cinematique` pour `vol`, `jauge`, `arrivee`,
`finChasse` (CINÉMA publie `Cinematique.vol(donnees)`, `.nid(donnees)`, `.fin(donnees)`, `.arrivee(donnees)`).
`Reglages.luau` appartient à FORCE : les autres gardent leurs chiffres en tête de leur module.

## Ordre
1. Quatre agents de code + modèles en parallèle. 2. Intégration, `rojo build`, test Studio, pose du monde.
3. Envoi des modèles et icônes. 4. Passe visuelle avec captures comparées aux images du coffre.
5. Revue Opus, corrections. 6. Après 8 h 30 : stabilisation, coffre, rapport.
