# Plan v2 (demande de Romain, 30/12/2026 après-midi) : contrat commun

Lis aussi CONTRAT.md, et dans le coffre `C:\Users\user\OneDrive - Institut Catholique de Lille\Documents\Roblox-Game\` :
04-Veille/Reference-oeuf-espace-debut-de-partie.md (+ medias/oeuf-espace/, ffmpeg est installé pour extraire des images)
et 04-Veille/Reference-lancer-et-oeuf.md. Étude : on reprend le principe, jamais les noms, images ou modèles.

## La demande (résumée)
1. Supprimer l'amélioration de « zone de force ». À la place : un petit coin devant le zoo avec une barre d'haltère,
   comme dans le jeu de référence. On marche dessus, on soulève tout seul (animation), barre d'XP, « +XP », niveau
   supérieur fêté, bouton ARRÊTER. On achète de meilleures haltères (plus d'XP par levée). Une centaine d'haltères.
2. Une centaine de canons aussi (on en achète de meilleurs).
3. Niveaux, argent : exponentiels, sans limite, proportionnés. Début très rapide ; après une heure sur la même
   haltère les niveaux deviennent durs ; l'haltère suivante relance le rythme.
4. Canon : plus de choix de monde. On part automatiquement vers la zone la plus loin que la force permet.
5. Cinématique, dès l'entrée dans le canon : le personnage grimpe et se glisse dans le tube (très soigné).
6. Puis jauge verticale arrondie et brillante, graduée jusqu'à 20 : le curseur monte et descend, il faut taper
   TOUT EN HAUT (pas au milieu). Le chiffre atteint s'affiche.
7. Tir : le personnage en boule qui tourne sur lui-même, puis d'un coup s'ouvre, bras et jambes étendus.
8. Vol = JOUABLE, pas une cinématique : le joueur se déplace seulement à gauche / à droite pour passer dans des
   cerceaux qui augmentent sa chance (facultatif). La trajectoire et le point d'atterrissage sont fixés d'avance.
9. Atterrissage sur une aire dédiée (pas pile sur le nid) ; puis cinématique discrète : il marche jusqu'à la
   maman / l'œuf ; puis la cinématique de l'œuf (tremble, éclate, silhouettes de raretés qui défilent, révélation)
   et une courte explication la première fois.
10. Environ 50 zones, chacune avec sa direction artistique : d'abord des lieux de la Terre, puis de plus en plus
    loin (ciel, espace, mondes étranges). Décor en blocs, simple.
11. Rétention (vidéo de référence) : récompense en moins de 15 s, objectifs courts à l'écran, XP et niveau visibles,
    retour à chaque action, couleurs saturées, gros boutons.

Choix de Claude : la jauge « au milieu » du nid disparaît (Reglages.NID_JAUGE = false, on garde le code) ; la maman
reste comme décor animé. Les 16 espèces sont gardées ; une zone plus loin multiplie leurs revenus.

## Données partagées
`shared/Zones.luau` (auteur : agent DÉCOR) : liste ordonnée de ~50 zones
`{ id, nom, palier = "terre"|"ciel"|"espace"|"au-dela", sol, mur, accent, ciel (Color3), heure (ClockTime),
   blocs = {...description du décor...} }`. La logique n'utilise que `id`, `nom`, ordre.
`shared/Progression.luau` (auteur : agent LOGIQUE) : `HALTERES[1..100] = {id, nom, gain, prix}`,
`CANONS[1..100] = {id, nom, chance, prix}`, `forceZone(i)`, `multZone(i)`, `xpNiveau(n)`, `zoneMax(force)`.
Modèles 3D (agent MODÈLES) : `ReplicatedStorage.ModelesZoo.haltere_<i>` et `.canon_<i>` (i = 1..100), mêmes
conventions que les animaux (Model de MeshParts, voir Creature.meshs). Sans modèle : repli en blocs, jamais d'erreur.

## Client/serveur
Le serveur décide tout : force, xp, argent, achats, zone, tirage, chance, cerceaux comptés.
- `Action` : `lancer` (sans argument : ouvre la séquence, zone = zoneMax) ; `arreterJauge` ; `diriger(x)` pendant le
  vol (x de -1 à 1, au plus 15 fois par seconde) ; `acheterHaltere` / `acheterCanon` (le suivant) ; `arreterHaltere`.
- `Evenement` : `entreeCanon{canon}` ; `jauge{phase="lancer",debut,periode,max=20}` ; `jaugeFin{valeur,chance}` ;
  `vol{depart,arrivee,duree,debut,zone,cerceaux={{t,x,bonus}},largeur}` ; `cerceau{i,chance}` ; `atterrissage{aire,
  nid,zone}` puis le flux existant d'œuf (`tirage`, `revelation`, `finChasse`).
- Position latérale : le serveur la calcule à partir des `diriger` reçus, avec une vitesse latérale plafonnée, et
  valide lui-même chaque cerceau à son instant t.

## Propriétés des fichiers (ne touche à RIEN d'autre ; besoin ailleurs = le dire dans ton rapport)
- LOGIQUE : server/*, shared/Reglages, Economie, Verifications, Progression, Format ; client/Main.client, Hud,
  Fenetres ; CONTRAT.md.
- CINÉMA : client/Cinematique, Jauge, Revelation, Entrainement.client, Ui, nouveaux client/Vol, client/Canon.
- DÉCOR : shared/Zones, client/DecorZones (nouveau), DECOR_ZONES.md.
- ANIMAUX : client/Animaux.
- MODÈLES : outils-3d/, assets/.
Interfaces entre clients : `DecorZones.montrer(zoneId, origine: CFrame)` et `DecorZones.cacher()` (appelées par
CINÉMA) ; l'aire d'atterrissage est à `origine`, le nid à `origine * CFrame.new(0,0,-60)`, couloir de vol vers -Z.
Règles : en-têtes et noms en français (CONVENTIONS.md), chiffres dans Reglages/Progression, pas de git, pas de
publication, aucun ID d'asset inventé, Ui.reduit() respecté, petits écrans tactiles, tout nettoyer (mort, départ).
