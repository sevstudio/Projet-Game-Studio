# Contrat commun : vies, screamer, audio, interface (28/11/2026)

**Chiffres** : `src/shared/Reglages.luau` (vies, durées, volumes, tremblements, messages). Les chiffres du monstre restent dans `server/Monstre/Reglages.luau`. Les sous-agents ne modifient pas `Reglages.luau` : ils demandent une valeur à l'orchestrateur.
**Sons** : `src/shared/Sons.luau`, une clé par son, `nil` tant que le son n'est pas uploadé (le code ne joue rien et écrit un `warn`).

**Ce qui existe déjà et ne change pas de nom**
- Attributs du monstre `workspace.MonstreRodin` écrits par le serveur : `Etat` (attente, patrouille, soupcon, enquete, alerte, poursuite, recherche, attaque), `Allure` (repos, marche, course), `CibleId`, `Present`, `Regard`. « En chasse » = `Etat` vaut alerte, poursuite ou attaque.
- Attributs du joueur (Player) écrits par `Vies.server` : `Vies` (nombre, la seule source pour le HUD, remplace l'événement ViesChangees), `Invulnerable` (booléen).
- Attribut du joueur `Cle` : vrai quand il porte la clé de la porte d'entrée. Donné par `Cle.server` seulement ; retiré par `Cle.server` (ménage à refaire, porteur devenu le monstre) et par `Vies.server` (capture, relance, victoire). Une seule clé à la fois : au sol ou portée. `Cle.server` donne et reprend l'outil `CleManoir` d'après cet attribut.
- Porteur de la clé : son bruit (`NiveauBruit`) ne descend jamais sous `STADE_CLE_IMMOBILE` (2), ni sous `STADE_CLE_MARCHE` (3) s'il se déplace, dans tous les modes (`server/Bruit/CalculNiveau`, champ `cle` de `Mesure`). Chaque client joue le tintement 3D sur le porteur, d'après `Cle` (`client/EffetCle`, sans RemoteEvent).
- La clé posée porte le tag `CleManoir` (posé par `Cle.server`) : `client/EffetCle` y ajoute les effets dorés.
- Taches : attributs `Total` et `Restantes` sur `workspace.Taches`. `Total` = taches tirées pour cette partie (`ReglagesTaches.PART_ACTIVES`, 7 sur les 10 de la place), nouveau tirage à chaque remise à zéro. Une tache pas tirée est propre dès le départ (`Nettoye` = true, sans tag `Nettoyable`).
- Attributs de `workspace` écrits par le serveur (14/12/2026) : `CinematiqueFin` (`GetServerTimeNow()` de fin de la cinématique de la clé, posé par `Cle.server` ; MonstreIA est figé jusque-là, personne ne peut être attrapé) et `PositionPorte` (Vector3 de la porte d'entrée, posé par `Vies.server`, visé par les flèches au sol de `client/Interface/FlecheGuide`) ; `PorteOuverte` (vrai pendant l'ouverture de la porte d'entrée, `Vies.server` ; le client joue `PORTE_SERRURE`). `PositionDerniereTache` (Vector3, posé par `Taches/AideDerniereTache` quand il reste au plus SEUIL_AIDE_TACHES taches et qu'aucune n'est finie depuis DELAI_AIDE_TACHE s, dans tous les modes : la tache restante la plus proche d'un joueur ; flèche d'aide du client). `PositionCle` (Vector3, posé par `Cle.server` seulement quand la clé est retombée après une perte ; absent dès qu'elle est reprise ; message et flèche du client).
- `ReplicatedStorage.MonstreContact` (BindableEvent, serveur) : MonstreIA -> Vies.

- Attributs du joueur `EnJeu` (vrai après le lobby) et `DebutPartie` (`GetServerTimeNow()` du départ), écrits par `Partie.server` ; `Vies.server` remet `DebutPartie` à chaque relance ; rejoindre une partie en cours donne le `DebutPartie` de l'équipe. Un groupe qui entre dans un manoir vide le retrouve sale. Tant que `EnJeu` n'est pas vrai : le monstre ignore le joueur, qui ne peut ni ramasser ni nettoyer.

- Attribut du joueur `DansLeManoir` (écrit par `LobbyZones.server`) : vrai après le décompte d'un cercle de la cour. `CommencerPartie` n'est accepté qu'ensuite.

- Mode de difficulté : attribut `Mode` de `workspace` (Facile, Normal, Difficile ; absent = Facile), écrit par `LobbyZones.server` à l'arrivée du groupe dans son serveur réservé (un serveur par groupe, données de téléportation `partie`, `mode`, `chef`, `membres`). Réglages : `src/shared/Modes.luau`. Un « appel » est un bruit de nettoyage hors de sa portée normale mais dans `rayonEcouteTache` : `delaiAppels` (temps minimum entre deux), `imprecisionAppelMin` / `Max` (il va fouiller à côté) ; `vue` multiplie la vue et la proximité, `recherche` la durée des fouilles. Valeurs neutres (0, 0, 0, 1, 1) en Facile et Difficile. Attributs du premier joueur d'un cercle : `ChoixJoueurs` (taille du groupe, 1 à 4), `ChoixMode` ; `Depart` pendant la téléportation. À l'arrivée chaque membre reçoit `ChefGroupe` (UserId du créateur) : au classement, un groupe est inscrit une fois, au nom du créateur.

- `ServerStorage.TempsVictoire` (BindableEvent, serveur : userId, mode, secondes) : Vies -> Classement.server, qui tient les OrderedDataStore `Temps_<mode>` (suffixe `_Studio` en Studio) et remplit `Workspace.Lobby.Tableaux`.

**RemoteEvent client -> serveur** : `ReplicatedStorage.CommencerPartie` (aucun argument), envoyé par le lobby, sans effet après la première fois. `ReplicatedStorage.ChoisirMode` (nom du mode) et `ChoisirJoueurs` (1 à 4), acceptés seulement du premier joueur d'un cercle (le mode : manoir vide). `ReplicatedStorage.LancerGroupe` (aucun argument) : le premier joueur d'un cercle avance le départ à maintenant, seulement si un décompte est en cours.

**RemoteEvents serveur -> client** : `ReplicatedStorage.Evenements`, créés par `server/Evenements.luau`. Quatre vont du client au serveur, revérifiés là-bas : ChoixFin, DevenirMonstre, PiloterMonstre, SortirCachette.
| Nom | Envoyé à | Arguments | Quand |
|---|---|---|---|
| MonstreVuJoueur | le joueur vu | aucun | une fois au début d'une poursuite (entrée en `alerte`) |
| JoueurAttrape | le joueur pris | viesRestantes, clePerdue (booléen : il portait la clé) | au contact, s'il n'est pas invulnérable |
| CriLointain | tous les autres joueurs | clé du son (CRI_DETECTION ou CRI_ATTRAPAGE) | quand le monstre repère ou attrape quelqu'un d'autre |
| Respawn | ce joueur | aucun | fin de l'écran noir : il a été téléporté et reprend la main |
| PartieTerminee | ce joueur | aucun, ou message (texte) pour le joueur devenu le monstre | après le screamer quand il n'a plus de vie ; pour le monstre : les autres se sont échappés, ou il ne reste personne. Puis retour au lobby après DUREE_GAME_OVER |
| CleApparue | chaque joueur `EnJeu` | position de la clé (Vector3, vérifiée côté client) | la clé apparaît pour la première fois : cinématique `client/EffetCle` (pas quand elle retombe après une perte : voir `PositionCle`) |
| Victoire | chaque joueur `EnJeu` sauf le monstre (victoire d'équipe) | durée de la partie (s), nom du mode, vies restantes | toutes les taches propres et un joueur ouvre `PorteEntree` (invite « Ouvrir la porte ») avec l'outil `CleManoir` EN MAIN ; écran jusqu'à `ChoixFin` ou DELAI_CHOIX_FIN, puis relance (`Respawn`) |
| MonstreApparu | chaque joueur `EnJeu` | position de la tête (Vector3), regard (Vector3) | premier balai ramassé : le monstre apparaît dans sa chambre ; cinématique `client/CinematiqueMonstre` ; `CinematiqueFin` le fige DUREE_CINEMATIQUE_MONSTRE s |
| PorteRefusee | le joueur qui a essayé | message (texte) | porte essayée sans la clé (« La porte est fermée à clé. ») ou clé pas en main (« Il te faut la clé en main. ») |
| ChoixFin (client -> serveur) | — | « Lobby » | accepté d'un joueur sur l'écran de victoire, ou d'un inscrit à la Chasse à tout moment (encore au lobby : il est seulement désinscrit) ; retour au lobby (TeleportAsync vers un serveur public, `SpawnLobby` dans Studio) |
| LeurreSonne | tous les joueurs | l'objet, son type | un leurre se met à sonner (`client/Leurres` joue le son) |
| SortirCachette (client -> serveur) | — | aucun | sort de l'armoire où le serveur a mis ce joueur |
| AnnonceMonstre | un joueur ou tous | message (texte) | un joueur devient le monstre, ou refus expliqué |
| DevenirMonstre (client -> serveur) | — | aucun | bouton ou touche T : `MonstreJoueur.server` décide (conditions, tour en réserve, achat) |
| PiloterMonstre (client -> serveur) | — | direction (Vector3), angle (radians) | 20 fois/s au plus, accepté seulement du pilote ; vitesse et murs restent au serveur |

**Devenir le monstre (23/12/2026)** : `server/MonstreJoueur.server.luau` (achat, tours, départ), `server/Monstre/Pilotage.luau` (pilote en cours), état `joueur` de `MonstreIA` (IA en pause), `client/PiloteMonstre.client.luau` (caméra, commandes).
- Attributs du joueur écrits par le serveur : `EstMonstre` (jusqu'à la fin de la partie), `ToursMonstre` (tours achetés en réserve), `PossedeAspirateur` (outil donné). `ToursMonstre` absent = réserve pas encore lue, achat refusé. Pendant le pilotage le corps est ancré 250 studs plus bas et `Invulnerable`, ses outils sont hors de l'inventaire (rendus par `Pilotage.rendre`) ; MonstreIA publie l'endurance du monstre dans `Endurance`, `Epuise`, `Court` (ServiceSprint se tait).
- `workspace.MonstreRodin` publie `Etat` = patrouille, poursuite ou attaque comme d'habitude : le client n'a rien de spécial à gérer.
- `MarketplaceService.ProcessReceipt` est posé une seule fois, dans `MonstreJoueur.server` : tout futur developer product s'ajoute là. DataStore `ToursMonstre` (suffixe `_Studio` en Studio). Chaque écriture (achat, départ, remboursement) porte un numéro unique : la refaire ne compte pas deux fois.
- `MonstreRodin.CorpsPilote` : cylindre solide invisible, présent seulement pendant le pilotage (ni vue ni prise à travers les murs).
- **Commandes de test (tchat)** : `server/CommandesTest.server.luau`, créateur de la place seulement (tout le monde dans Studio). Réponses par `Evenements.MessageTchat` (serveur -> client). `workspace.PartieTest` = true dès la première : Vies.server n'envoie plus le temps au classement. `ServerStorage.DonnerOutil` (joueur, idOutil) donne un outil sans achat.
- `Remotes.AcheterOutil` (dossier des outils, client -> serveur, id de l'outil) : achat depuis le bouton, mêmes contrôles que le ramassage.

**Chronologie d'une prise (t = envoi de JoueurAttrape)** : le serveur fige le joueur et met `Invulnerable` = true. S'il portait la clé, `Cle` est retiré (sauf porte déjà en train de s'ouvrir) : dans la seconde, `Cle.server` reprend l'outil et la pose sur un autre point de `POINTS_CLE`, sans cinématique ni monstre figé, et l'écran noir dit `MESSAGE_CLE_PERDUE`. De t à t + DUREE_SCREAMER : screamer. Ensuite, écran noir avec message. À + DELAI_TELEPORTATION dans le noir : PivotTo au `workspace.SpawnLocation`. À t + DUREE_SCREAMER + DUREE_ECRAN_NOIR : le joueur reprend la main, envoi de `Respawn`, fondu de sortie, `Invulnerable` reste vrai encore INVINCIBILITE_APRES_RETOUR. Pas de mort du Humanoid : le joueur garde ses outils et la progression.
**0 vie** : `PartieTerminee` à la place de l'écran noir, écran de fin DUREE_GAME_OVER, puis relance : 3 vies, plus de clé, spawn, `Respawn`. Les taches ne sont remises à zéro (`ServerStorage.ReinitialiserTaches`, BindableEvent écouté par Taches.server) que si aucun autre joueur n'est `EnJeu`, ou après une victoire.
**MonstreIA** ignore (ni vue, ni contact) un joueur dont l'attribut `Invulnerable` est vrai.

**Propriété des fichiers** (un seul auteur par fichier)
- A2 : `server/Vies.server.luau`, `server/Taches/Taches.server.luau` (remise à zéro), `server/MonstreIA.server.luau` + `server/Monstre/Perception.luau` (ignorer Invulnerable). En phase B, B2 reprend MonstreIA.
- A4 : `client/Interface/*` (API : `EcranNoir.afficher(message, vies)`, `EcranNoir.masquer(fondu)`, `EcranFin.afficher()`, `EcranFin.masquer(fondu)`). B1 : `client/Audio/*` sauf `Lecteur.luau`, branchement des sons de nettoyage. B2 : `client/SonsMonstre.client.luau`, `client/RetourMonstre.client.luau`, MonstreIA (envoi de MonstreVuJoueur). B3 : `client/Screamer/*` (dont le cri d'attrapage).
- Orchestrateur : `shared/Reglages.luau`, `shared/Sons.luau`, `server/Evenements.luau`, `client/Audio/Lecteur.luau` (création des sons, `nil` + warn si l'ID est vide), ce fichier.

**Mode Chasse (29/12/2026)** : `server/Chasse.server.luau` (manches), chiffres dans `shared/ReglagesChasse.luau`.
- La Chasse se joue dans le manoir du serveur public ; seuls les groupes de ménage partent sur un serveur réservé. Attribut `Chasse` du joueur = inscrit (posé par `LobbyZones.server` à l'entrée d'un cercle dont l'attribut `Jeu` vaut « Chasse », retiré par `Vies.server`). Inscrit sans `EnJeu` = au lobby, ou spectateur pendant une manche ; `Chasse.server` lui pose `DansLeManoir` et `EnJeu` à la fin du compte à rebours.
- `workspace.TypePartie` = « Chasse » (posé par `Chasse.server` dès qu'il y a assez d'inscrits ; absent = ménage). Attribut LOCAL `Regarde` : ce client regarde la manche (`client/Interface/SpectateurChasse`).
- `ReplicatedStorage.RevenirAuSpawn` (client -> serveur, aucun argument) : un inscrit resté au lobby revient à `SpawnLobby` (réponse « Non » à « Quitter le mode Chasse ? »).
- Écrits par `Chasse.server` sur `workspace` : `ManchePhase` (attente : il manque un joueur ; pause : compte à rebours ; chasse), `MancheDebut` (le monstre peut avancer), `MancheFin` (fin de la manche ou de la pause), `MancheResultat` (proies, monstre, annulee ; absent avant la première manche), `JaugeFaits`, `JaugeObjectif`, `ViesEquipe` (`Vies.server` la baisse à chaque prise). L'attribut `Vies` du joueur ne bouge pas dans ce mode.
- `ServerStorage.TachesChasse` (BindableEvent : « vider », ou « salir » et un nombre) : Chasse -> Taches. `ServerStorage.ProchainMonstre` (BindableFunction : « prendre » rend le prochain acheteur, son tour retiré ; « rendre », joueur) : Chasse -> MonstreJoueur. `MonstreReserve` (joueur) = son rang dans la file.
- Pas de clé, de porte ni de flèche d'aide dans ce mode. Pause : `CinematiqueFin` fige le monstre, les armoires s'ouvrent, tout le monde revient dans le hall.

**Leurres, armoires, grades (29/12/2026)**
- `server/Leurres.server` (chiffres `shared/Leurres`) : objets sonores qui attirent le monstre par le même événement de bruit que le nettoyage.
- `server/Cachettes.server` (chiffres `shared/Cachettes`) : attributs du joueur `Cache` (CFrame des yeux, absent = pas caché) et `CacheFin` (heure serveur où l'air manque) ; `Secouee` sur l'armoire, `Fouille` sur `MonstreRodin`. `Monstre/Perception` ignore un joueur caché.
- `server/Grades.server` (`shared/Grades`) : attributs `PointsMenage` (total) et `PointsPartie`, DataStore `GradesMenage` (suffixe `_Studio` en Studio), `ServerStorage.PartieGagnee` (joueur, monstre ?).
- `Vacillement` (0 à 1) est un attribut LOCAL du joueur, posé par `client/BougiesMonstre` et lu par le HUD : le serveur ne le lit jamais.

**Ajouts du 29/12 (soir)**
- Attributs du joueur (serveur) : `CauseReperage` (vue, proximite, bruit_course, bruit_menage, bruit_autre, armoire), `HurlementPret` (heure serveur). Local au client : `FlashsReduits`.
- Attributs de workspace (serveur) : `Nuit`, `Tonnerre` ; `NuitForcee` pour les tests. Attribut `Doux` sur l'outil et la tache pendant un nettoyage doux.
- `MonstreBruit:Fire(position, portee, joueur?, stade?, cause?, attenuation?)` : une portée donnée avec un stade est respectée ; l'atténuation (0 à 1) réduit aussi l'écoute lointaine.
- `DemanderUtilisation` : `("debut", tache, doux)` et `("doux", booléen)`.
- `JoueurAttrape` : 3e argument, la cause. `ChoixFin` : « Lobby » ou « Rejouer » (accepté seulement depuis un écran de fin, hors Chasse).
- Monstre joueur : `BruitProie`, `Revelation`, `PriseMonstre` (serveur vers lui), `Hurler` (de lui vers le serveur, qui vérifie pilote, recharge et cinématique).
- Durées : écran noir 4 s, écran de défaite 15 s.
