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
