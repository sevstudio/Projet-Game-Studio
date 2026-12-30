# Journal de la nuit du 30/12/2026 : tycoon zoo (« Launch for Eggs »)

Heures lues sur le PC (fuseau Romance Standard Time = Paris, UTC+1).

## Décisions

| Heure | Décision | Alternative écartée |
|---|---|---|
| 01:18 | Branche `nuit/tycoon-zoo`, dossier `jeux/02-tycoon-zoo/` (aucun `jeux/02-*` n'existait) | `02b-` |
| 01:20 | Relance automatique toutes les 30 min (tâche de session), demandée par Romain | rien |
| 01:20 | `StreamingEnabled = false` (petite carte, évite les trous lors du vol vers un monde) | streaming avec gestion de chargement |
| 01:20 | Prix des appareils (300, 25 K, 5 M) et niveaux permis (15, 30, sans limite) : absents de la fiche | un seul appareil |
| 01:20 | Paliers : 2 zones, 10 achats successifs reprenant les prix 100 → 60 K puis 50 K → 30 M (monde 2) | 5 zones séparées (la v1 en demande 2) |
| 01:20 | « Tir parfait » = lancer parfait : chances Rare et plus doublées | parfait au nid |
| 01:20 | Vente au prix de 60 × revenu de l'animal, sans le bonus Affiche | avec bonus |
| 01:20 | Monde 2 : même table de chances que le monde 1 | table propre |
| 01:20 | Renaissance non faite (v2, et la fiche ne dit pas si les animaux sont gardés) | la coder en devinant |
| 01:20 | Tout l'argent, les animaux et les tirages sont sur le serveur ; les animaux se promènent côté client (cosmétique) | physique serveur |

## Problèmes et tests

- 01:34 : testé en jeu (Studio, 1 joueur) : bienvenue, premier oeuf, placement, revenus, achat du palier, chasse ratée et réussie (lancer parfait), achat des haltères, 3 entraînements.
- À la demande de Romain : code confié à un sous-agent Sonnet (effort moyen), tests et relecture par la session principale ; revue finale par un agent Opus (note, problèmes, axes d'amélioration) après recherche sur le genre.
- 01:41 : testé en jeu : stand, placement, remplacement de zone, vente (refusée de loin), cadeau unique, monde 2, caméra du nid, créatures détaillées dans les enclos.
- Demande de Romain : plus de commit (il s'en charge). Deux commits avaient été faits avant : 096bd86 et c0a6a4d (locaux, rien poussé).
- Demande de Romain : modèles Blender et envoi sur son compte autorisés. Envoi bloqué : les droits Open Cloud exigent une place publiée, et publier n'est pas autorisé. Modèles préparés dans assets/, envoi à faire au réveil.
- 01:57 : modèles Blender faits (assets/animaux.glb, non envoyés). Revue Opus : 12,5/20 (REVUE_OPUS.md, DOC_GENRE.md). Corrections confiées au sous-agent Sonnet, sans toucher aux chiffres de la fiche.
- Après la revue Opus : choix de nuit ajustés. Grue à muscles retirée et banc limité à la force 25 (aucun effet au-delà) ; cadeau du jour = 2 min de revenu au lieu de 10. Prix des œufs calculé sur tous les animaux possédés. Chiffres de la fiche inchangés.
- 02:06 : essai à 2 joueurs et iPhone simulé. Jeu verrouillé en paysage (portrait débordant ; alternative écartée : refaire l'interface). Rapport, JOURNAL.md et coffre écrits.

## Phase 2 (demande de 02:20, voir PLAN_PHASE2.md)

- Décisions : style voxel à plots ; force gratuite sur une zone qu'on améliore (la fiche Équilibrage garde la force payante : remplacée à la demande de Romain) ; besoin d'XP = 10 × 1,40^n, gain 1,6^(zone−1) par seconde, amélioration 300 × 6^(zone−1) ; prix de l'œuf gardé à 120 s de revenu (la revue proposait 30 à 45 s).
- Modèles voxel et icônes envoyés sur le compte Roblox (autorisé). Pack `ModelesZoo` posé dans la place.
- Écran verrouillé : Rojo non connecté, code envoyé par un modèle `rbxm` ; aucune capture Studio possible, contrôle du décor par rendu Blender des briques exportées.
- 02:52 : 27 scripts compilent ; en jeu : force sur zone, amélioration, chasse aux 2 mondes, achats, changement de zone, fenêtres : aucune erreur de script. Place enregistrée (version 6), non publiée.
- (non vérifié) : rendu des interfaces et des cinématiques, téléphone, sauvegarde (accès API coupé dans cette place).

Ce journal s'arrête à la phase 2 (nuit du 30/12). La suite (V2 à V7, réglages) est dans `JOURNAL.md`, à la racine.
