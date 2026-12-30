# Rapport du matin, 30/12/2026 : « Launch for Eggs » (nom de travail), phase 2

## 1. Voir le jeu
Il est **dans ta place Studio « Lieu de horor_mommy : 12302026_1 »**, enregistrée (version 7), **non publiée**.
Ouvre-la et lance Play. Le décor (`Workspace.Monde`, `Workspace.Carte`) se voit aussi sans Play.

Rojo n'est pas connecté à cette place (ton écran était verrouillé) : le code y a été envoyé comme un modèle.
Pour la suite : `rojo serve jeux/02-tycoon-zoo`, puis « Connect » dans le plugin.
Les animaux voxel sont dans `ReplicatedStorage.ModelesZoo`, **absent d'un `rojo build`** (on y verrait des cubes).

## 2. Ce qui a changé
- Style voxel à plots : monde décoré (rue, falaises, cascade, maisons, arbres), zoo à 3 biomes, façades, stands.
- Force **gratuite** : on se tient sur la zone, l'haltère s'anime ; on améliore la zone (8 niveaux), et les
  niveaux de force coûtent de plus en plus d'XP.
- Cinématiques de lancer, de nid et de retour, avec bouton « passer » ; révélation de l'œuf.
- Interfaces refaites d'après les images du coffre.
- 10 animaux et 10 œufs voxel, 8 icônes, envoyés sur ton compte Roblox (avec 3 envois du code).

## 3. État
**Essayé dans Studio (1 joueur)** : aucune erreur de script ; force sur zone et amélioration ; chasses ratées et
réussies, monde 2 ; achats d'œufs ; changement de zone ; ouverture des fenêtres ; fenêtre « Pendant ton absence ».

**Jamais vu à l'écran** : les interfaces et les cinématiques. Le PC était verrouillé, Studio ne dessinait rien.
Le décor n'a été contrôlé que par un rendu Blender des briques. **C'est la première chose à regarder.**

**Non vérifié** : vraie sauvegarde (accès API coupé dans cette place), téléphone, manette, plusieurs joueurs avec
le nouveau code, fluidité (environ 6 000 parties de décor).

## 4. Notes d'Opus
Phase 1 : 12,5 / 20. Phase 2 : **14,5 / 20**, avant les corrections qui ont suivi (`REVUE_OPUS.md`), la note
n'a pas été refaite. Corrigés : sauvegarde à la fermeture, gains hors ligne jamais affichés, terrain libéré,
jauge du nid (la force compte à tous les niveaux), délai de 8 s entre lancers, halo de rareté, têtes des animaux.

## 5. À toi de décider
1. **Durée** : le jeu se finit en 35 à 50 min (calcul). Renaissance, ou prix de fin 5 à 10 fois plus hauts ?
2. **Stand à œufs** : en fin de partie, un œuf du monde 2 met environ 34 h à se rembourser (calcul).
3. **Coffre** : la fiche Équilibrage garde la force payante, remplacée à ta demande. À mettre à jour chez toi ?

## 6. Restes connus
Pas de renaissance, mine, mutations ni musique. Les animaux voxel ne clignent pas des yeux. Activer « Studio
Access to API Services » (Paramètres du jeu → Sécurité) pour essayer la sauvegarde.

## 7. Git
Rien n'est poussé, aucun commit depuis ta demande : tout est à commiter par toi (branche `nuit/tycoon-zoo`,
deux commits locaux plus anciens). `jeux/01-horreur/` n'a pas été modifié.
