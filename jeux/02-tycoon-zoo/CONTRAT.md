# Contrat client / serveur : tycoon zoo v3 (« Launch for Eggs », nom de travail)

Le serveur décide de tout : argent, xp, achats, zone, jauge, position en vol, cerceaux, tirages, revenus, vente.
Code : `src/server/Main.server.luau` (demandes), `Chasse.luau` (canon → jauge → vol → œuf), `Entrainement.luau`
(haltère), `Profils.luau` (sauvegarde). Chiffres : `shared/Reglages`, `Variantes`, `Progression`, `Economie`.

## L'animal
`{ e, t, m }` : espèce (`Especes.parId[e]` : nom, zone, rang 1 à 3), taille (`normal`, `grand`, `petit`, `enorme`), matière
(`normal`, `argent`, `or`, `emeraude`, `saphir`, `rubis`, `arcenciel`). Dans le profil et dans `etat.animaux[id]` : plus
`z` = 0 (inventaire), 1, 2 ou 3 (enclos). **`m` n'est plus une zone et il n'y a plus de poids `p`.**
Revenu/s = `RARETES[rang].base` (1, 5, 25) × `TAILLES[t].mult` × `MATIERES[m].mult` × 3^(zone − 1) × 1,1^affiche × 1,5^rebirths
× coup de pouce du début (×5 en zone 1, plus rien dès la zone 15). Un animal **unique** (`u_…`, champ `r` = son revenu, posé par
`Economie.majUniques`) rapporte `mult` fois le meilleur animal normal obtenu ; il ne se vend pas.
Vente = 60 s de son revenu (sans l'affiche).

## `ReplicatedStorage.Action` (client → serveur)
Limite : 8 demandes par seconde et par joueur. `diriger` a sa propre limite : 20 par seconde (le client en envoie
15 au plus). Types et bornes vérifiés ; demande inconnue ignorée.

| Demande | Arguments | Vérifications du serveur |
|---|---|---|
| `demanderEtat` | | |
| `lancer` | | moins de 10 animaux en inventaire ; pas en chasse. De partout. Zone = `zoneMax(force)`. Toute première chasse (`lancers` = 0) : œuf 2, animal Rare garanti |
| `arreterJauge` | | phase en cours ; instant mesuré par le serveur (ping rendu ≤ 0,25 s) |
| `diriger` | x | en vol seulement ; x = **position latérale visée**, -1 (gauche) à 1 (droite), 0 = axe |
| `tenir` | id ou nil | animal de l'inventaire (z = 0) ; pas en chasse. nil : ranger |
| `vendre` | id | animal possédé, pas unique ; pas en chasse. En inventaire : joueur dans un volume `ZoneVente`. Posé dans un enclos : de partout (fenêtre Zoo) |
| `placer` | id, enclos 0 à 3 | animal possédé ; capacité (0 : dix cases) ; pas en chasse |
| `placerMeilleurs` | | pas en chasse ; les autres tiennent dans les dix cases |
| `acheterHaltere` / `acheterCanon` | | le suivant dans la liste ; argent ; pas en chasse |
| `x2` | | pendant l'entraînement et tant que l'offre `X2Offre` court : XP doublée `X2_DUREE` s |
| `arreterHaltere` | | repose l'haltère ; on reprend en ressortant puis en revenant sur le tapis |
| `remplacerZone` | enclos, décor | enclos ouvert ; pas en chasse ; décor débloqué ; prix. Les animaux restent dans l'enclos |
| `acheterOeuf` | | de partout ; inventaire ; prix ; pas en chasse ; refusé si `restreint` (l'argent du jeu s'achète en Robux, donc hasard payant). Œuf de la zone atteinte |
| `equiper` | genre, rang | genre = `haltere` ou `canon` ; rang entier de 1 au meilleur possédé, ou 101 à 103 pour un canon unique acheté ; pas en chasse. **Apparence seulement** : gain, chance et vitesse restent ceux du meilleur. Acheter un objet le remet en avant |
| `quotidienne` | | une fois par jour (date UTC) : cadeau suivant de `Boutique.CALENDRIER` ; le premier est prêt dès la première visite |
| `acheterRobux` | clé | clé de `shared/Boutique` en vente ; offre du jour seulement si elle est du jour ; pass pas déjà possédé ; article à hasard refusé si `restreint`. N'ouvre que la fenêtre d'achat de Roblox |
| `rebirth` | | force de la zone 10, puis 5 zones de plus à chaque fois ; pas en chasse |
| `adminListe` | | créateur seulement : reçoit `admins` |
| `adminNommer` / `adminRetirer` | pseudo / id | créateur seulement |
| `adminDonner` | id, `argent` ou `force`, montant | admin ; joueur présent ; nombre fini et positif. Admin nommé : 20 dons par jour, 6 h de revenu ou une zone de force au plus |
| `reglage` | nom, valeur | `musique` : nombre, ramené entre 0 et 1 ; `voirAutres` : vrai ou faux. Tout autre nom ou type ignoré. Préférence d'écran, gardée dans le profil et renvoyée dans `etat` |

Supprimés : `vendreGroupe`, `premierOeuf`.
Achats au sol (`palier`, `enclos3`, `affiche`, `haltere`, `canon`) : **aucune demande du client**. Le serveur regarde qui
marche sur les boutons de son propre terrain (un achat par passage).

## Repères de la carte (CollectionService, bloc ou modèle, posés par `shared/Monde`)
- `AllerCanon` : marcher dessus = `lancer` (un départ par passage).
- `ZoneVente` : volume où `vendre` est accepté (8 studs de marge en hauteur, aucune sur les côtés).
- `ZoneRayon` : cercle devant un étal, attribut `Rayon` (1 haltères, 2 canons, 3 œufs). Client seulement (`Marche.client`) :
  ouvre la boutique (ou la boutique d'œufs) en entrant, la ferme en sortant. Aucun achat n'en dépend.
- `Vendeur` : personnage d'un étal, animé par `Marche.client`.

## `ReplicatedStorage.PasserVol` (client → serveur)
Sans argument : « passer ». Raccourcit seulement l'attente en cours (entrée dans le canon, marche, tirage, écran
d'adoption). **Sans effet pendant l'écran noir et le vol**. N'y gagne rien d'autre.

## Une chasse, dans l'ordre (`ReplicatedStorage.Evenement`, serveur → client)
Tous les temps `debut` sont en `workspace:GetServerTimeNow()`. Dernière colonne : fonction appelée.

| Événement | Données | Appel fait par `Main.client` |
|---|---|---|
| `versCanon` | `duree` (0,6 s). `EnChasse` vient de passer à vrai | écran noir fait dans `Main.client` ; il s'ouvre en 0,4 s à `entreeCanon` |
| `entreeCanon` | `canon` (1-100, celui que le joueur **montre**), `zone` (rang), `zoneId`, `nom`, `duree` (4,4 s), `pied` (Vector3 au sol), `bouche` (CFrame de la racine dans le tube, regard = sens du tir), `origine` (= `Piste.aire(zone)`) | `Canon.entrer(data)` |
| `jauge` | `phase = "lancer"`, `debut`, `periode`, `max = 20`, `duree`, `faible` (vrai : un tir trop bas fait reculer d'une zone, trait rouge à 5) | `Jauge.montrer(data)` |
| `jaugeFin` | `valeur` (1-20), `chance` (**au départ**, en zone 1), `court` (nom de la zone d'avant si le tir est trop faible, sinon nil) | `Jauge.fin(data)` |
| `vol` | `depart` (racine dans le canon), `arrivee` (racine sur l'aire de la zone), `debut` (**dans le futur** : coup de feu), `duree`, `zone`, `zoneId`, `nom`, `origine`, `largeur` (studs), `rayon` (studs), `vitesse`, `canon`, `valeur`, `chance` (à l'arrivée, sans cerceau), `cerceaux = {{t, x, bonus}}` (trois) | `Vol.demarrer(data)` |
| `cerceau` | `i`, `bonus` (somme depuis le départ), `chance` (à l'arrivée, avec ces cerceaux). Seulement si passé | `Vol.cerceau(data)` |
| `atterrissage` | `aire`, `nid` (Vector3 au sol), `zone`, `zoneId`, `nom`, `chance`, `duree` (7 s, marche comprise), `premiere` (bool : expliquer), **`oeuf` (palier 1 à 5, déjà tiré)** ; l'animal n'est pas envoyé ici | `Cinematique.atterrissage(data)` |
| `tirage` | `oeuf` (le même), `e`, `t`, `m`, `chance`, `duree`, `ici`, `nid`, `zone`, `premiere` | `Cinematique.tirage(data)` |
| `revelation` | `id`, `e`, `t`, `m`, `oeuf`, `zone`, `chance` (nil : œuf offert), `chasse` | `Revelation.ajouter(data)` |
| `finChasse` | rien | `Cinematique.fin()`, `Revelation.finChasse()` |
| `arrivee` | position au zoo | `Cinematique.arrivee(position)` |

Un module ou une fonction absente est ignoré : le serveur avance seul, la chasse se termine toujours.

- **Qui bouge le personnage** : pendant `entreeCanon`, `vol` et la marche, la racine n'est **pas ancrée** et le
  client l'anime (à lui de couper les contrôles). Pendant la jauge, le tirage et la révélation le serveur l'ancre
  (dans le tube à `bouche`, puis devant le nid). Le serveur repose lui-même le joueur à la fin de chaque étape.
- **Trajectoire** : un seul vol continu au-dessus de la piste (`shared/Piste`), sans coupe. À l'instant t (secondes
  depuis `debut`), avancée = `t / duree` de `depart` à `arrivee`, vers -Z. `duree` = `Economie.dureeVol(zone, canon)` =
  (6 + 0,3 × zone) / (1 + 0,02 × (canon − 1)), 6 s au moins (zone 70 : 27 s au canon 1, 9 s au canon 100). La hauteur (arc) est libre côté client. Décalage latéral en studs
  = `x * largeur`, par rapport à la droite `depart` → `arrivee` ; droite de l'écran = +X.
- **Zones traversées** : `Piste.zoneA(position.Z)` ; nom, emoji, couleur dans `Progression.zone(i)`. Chance à montrer
  au-dessus de la zone k : `Economie.chanceLancer(canon, valeur, bonus, k)` (`bonus` : 0, puis celui du dernier `cerceau`).
- **Latéral** : même calcul des deux côtés, `Economie.glisser(x, cible, dt)` (vitesse plafonnée `vitesse`, en
  largeurs par seconde). x part de 0. Au clavier : viser ±1 tant que la touche est tenue, viser **sa position
  actuelle** quand elle est lâchée. Au toucher : un joystick (il se place sous le doigt), même règle ; penché à moitié, on glisse plus lentement.
- **Zone visée** : `Economie.zoneTir(zone, valeur)` : jauge à 5 ou moins sur 20 = une zone avant, une seule. Jamais au tout
  premier lancer ni en zone 1.
- **Cerceaux** : trois, à 30 %, 55 % et 80 % du vol. Bonus tiré par le serveur (`Economie.tirerBonus`) : +5 % (40 fois sur 100),
  +10 % (27), +15 % (17), +20 % (10), +25 % (6). Une couleur par valeur. Passé si l'écart
  latéral à l'instant t est ≤ `rayon`. Le serveur valide avec les `diriger` reçus (ping rendu).
- **Zone** : aire `Piste.aire(i)`, nid `Piste.nid(i)`. Il faut un sol **posé par le serveur** (DÉCOR) sous chaque aire
  et nid. Une zone est partagée : deux joueurs peuvent être au même nid.
- `Reglages.NID_JAUGE = false` : la jauge du nid est coupée. À `true`, un second `jauge` (`phase = "nid"`, `centre`,
  `largeur`, `oeuf`, `e`, `t`, `m`, `nid`, `maman`) suit le tirage, et `jaugeFin` porte `resultat`.

Autres événements : `etat`, `message`, `horsLigne`, **`vente` {`total`}** → `Hud.vente(data)`,
`achat` (`palier`, `affiche`, `haltere`, `canon`, `oeuf`, `cadeau`, `objectif`).
`etat` : `animaux`, `palier`, `themes`, `index`, `force`, `haltere`, `canon`, `haltereMontre`, `canonMontre`, `affiche`, `meilleurRevenu`,
`lancers`, `quotidienne`, `calendrier` (cadeaux déjà pris), `enclos3`, `rebirths`, `baseUnique` (revenu qu'un animal unique multiplie), `passes[clé]`, `restreint`. `index["e;t;m"] = true` pour chaque variante déjà obtenue.

Attribut `Affiche` du joueur (niveau) : lu par `client/Visiteurs` pour le nombre de visiteurs de son propre zoo
(ceux des autres ne sont pas créés),
`Economie.visiteurs(affiche, animaux posés)` = 2 + niveau, 20 au plus, 0 si le zoo est vide. Cosmétique : aucun gain n'en dépend.
Tutoriel : `Economie.etapeTuto(etat, force, entraine)`, déduit de l'état, rien n'est sauvegardé.

## Œufs, chance, tirage (`shared/Economie`)
1. `chance = chanceZone(zone) × canon × (1 + jauge / 20) × (1 + bonus des cerceaux) × chance achetée` (attribut `ChanceCanon`, ou `ChanceOeuf` pour un œuf de l'étal), `chanceZone(i)` = 1,04^(i − 1).
2. Le palier de l'œuf (1 à 5) est tiré : poids de `Reglages.OEUFS` × chance^pente. Il est montré dès l'atterrissage.
3. Dans l'œuf : rang de l'espèce, taille et matière, trois tirages. Plus le palier est haut, plus les rares pèsent.
   Un bel œuf promet donc sans garantir.

| Œuf | chance ×1 | ×2,4 (premier lancer parfait) | ×100 | ×10 000 | légendaire dedans | variante dedans |
|---|---|---|---|---|---|---|
| 1 Simple | 60,0 % | 51,4 % | 12,9 % | 0,4 % | 1,0 % | 22,4 % |
| 2 Joli | 25,0 % | 26,7 % | 17,0 % | 1,6 % | 5,0 % | 38,0 % |
| 3 Brillant | 10,0 % | 13,3 % | 21,5 % | 6,5 % | 14,3 % | 53,9 % |
| 4 Royal | 4,0 % | 6,6 % | 27,2 % | 26,1 % | 28,0 % | 65,0 % |
| 5 Légende | 1,0 % | 2,1 % | 21,5 % | 65,3 % | 45,0 % | 74,6 % |

Fonctions : `chancesOeufs(chance)` (parts, total 1), `chances(chance)` (% des trois rangs, total 100),
`unSur(chance, animal)` (« 1 sur N » de `{e, t, m}`), `especeDe(zone, rang)`, `tirerOeuf`, `tirerAnimal`.
`Reglages.RARETES` a **trois** entrées (rangs). `DUREE_TIRAGE` et `DUREE_ADOPTION` ont **cinq** entrées (palier d'œuf) ;
l'éclosion dure `ECLOSION_BASE + ECLOSION_PAS × oeuf`. Supprimés : `famille`, `tirerRarete`, `tirerPoids`.
Chance achetée = pass à vie multipliés entre eux × meilleure chance temporaire × (au canon) meilleur canon unique.
**La chance se paie donc en Robux** : les % exacts, avant et après, sont montrés avant l'achat (`client/Boutiques`), et la vente est
fermée dans les pays où `PolicyService` interdit les objets au hasard payants. Même règle pour les œufs du marché, l'argent et la force (elle change la zone, donc les chances).
Le marché montre toutes les issues (animal × matière × taille) avant l'achat ; `Format.pourcent` garde 5 chiffres significatifs, avec `Format.ARRONDI` à côté. À déclarer dans le questionnaire de maturité.

## Boutique Robux (`shared/Boutique`, `server/Achats`)
29 articles en vente sur l'univers 10797176989 : 6 pass (chance ×2, ×5, ×10 ; canons 101 à 103), 23 produits (5 animaux uniques,
6 offres du jour, 3 coffres d'argent, 3 multiplicateurs d'argent, 3 forces, 3 forces temporaires). Numéros dans `Boutique.IDS`. Un produit est livré et **sauvegardé** avant de répondre à Roblox ; un reçu déjà
livré ne donne rien de plus. Les pass sont relus chez Roblox à l'arrivée, jamais écrits dans la sauvegarde. Dans Studio, les pass
du créateur ne sont pas comptés (Roblox les lui donne tous : chance ×1 500) ; `TestStudio` les simule.
Bonus temporaires du profil : `chances`, `argentTemps`, `forceTemps`, chacun `{[« valeur »] = secondes}` ; seule la plus forte valeur compte
et s'use, en jeu seulement (`Economie.tempsEnCours`). La force temporaire ne sert qu'au canon (`Economie.forceTir`) ; `argentTemps` ne
multiplie que le revenu de chaque seconde. Le serveur refuse une force qui dépasserait le maximum (`Economie.inutile`).
Événements : `boost {genre, valeur, duree?, zone?}` (argent ou force achetés), `chance {mult, duree?}` (sans durée = à vie), `rebirth {n}`, `admins {{id, nom}}`, `horsLigne {gain, secondes}`.

## Classements (`server/Records`)
`TycoonZooTopArgent_v1` et `TycoonZooTopForce_v1` (OrderedDataStore) : le plus d'argent et la plus grande force jamais atteints, tous
serveurs réunis, admins exclus. Liste des admins : `TycoonZooAdmins_v1`.

## Coin haltère (devant le zoo, à gauche)
Enfants directs de `workspace.Zoo<terrain>` :
- `ZoneForce` : tapis (BasePart), tag `ZoneForce`, attributs `Terrain`, `Haltere` (1-100).
- `PlaceHaltere` : repère invisible, tag `PlaceHaltere`, attributs `Terrain`, `Haltere`. Son CFrame = centre de la
  barre posée sur son support ; l'axe long de la barre suit X. Le client y pose `ModelesZoo.haltere_<i>` (ou son
  repli en blocs), le cache quand le propriétaire s'entraîne et le met dans ses mains.
- `VitrineCanon` : repère à droite de l'entrée du zoo, mêmes attributs que `PlaceCanon`. Cliquable par son propriétaire
  (`client/Canon`) : même demande `lancer`, mêmes vérifications.
- `PlaceCanon` : repère invisible, tag `PlaceCanon`, attributs `Terrain`, `Canon`. CFrame = `Carte.canon(terrain)`, au
  sol, regard = sens du tir (-Z).

Entraînement : aucune demande. Quand la racine du propriétaire est sur le tapis (vivant, hors chasse), une levée dure
`Reglages.DUREE_LEVEE` et rapporte `ForceGain` xp **à la fin de la levée**. Phase de l'animation :
`((GetServerTimeNow() - EntraineDebut) / DUREE_LEVEE) % 1` (le temps écoulé dans un ×2 compte double : l'haltère accélère).
×2 : le serveur pose `X2Offre` (heure limite) toutes les `X2_ATTENTE` s, puis `X2Fin` si le joueur touche le rond.

## Attributs du joueur
`Argent`, `Revenu`, `Force` (**niveau** 0 à 690 ; à l'écran : `Progression.force(niveau)`, 0 à 1 000 000), `ForceXp`, `ForceBesoin` (0 au maximum), `ForceGain` (xp par levée), `Haltere`, `Canon`,
`Zone` (la plus loin atteinte), `Rebirths`, `Admin` (`createur`, `admin` ou rien), `ChanceCanon`, `ChanceOeuf`, `ChanceTemps`, `ChanceReste` (secondes de jeu), `ArgentTemps`, `ArgentReste`, `ForceTemps` (force affichée), `ForceReste`, `ZoneTir` (zone du canon, force temporaire comprise), `Entraine`, `EntraineDebut`, `Terrain` (1 à 4), `EnChasse`, **`EnMain`** (« e;t;m » ou « »),
`ObjectifGenre`, `ObjectifFait`, `ObjectifTotal`, `ObjectifPrix`.
Boutons (tag `BoutonAchat`, galet rond, achat à 5,2 studs du centre) : `Achat`, `Nom`, `Prix`, `Bloque`. La carte au-dessus
(nom et prix) est dessinée par `client/Decor` ; un clic dessus envoie `acheterHaltere` ou `acheterCanon`. Animaux (tag `Animal`) : `Id`, `Min`, `Max`.
Supprimés des zoos : stand à œufs, point de vente, invite du canon.

## Objectifs courts
`Reglages.OBJECTIFS`, en boucle sans fin (lancer 1, gagner 5 niveaux, acheter 1 objet, passer 2 cerceaux ; au maximum, « niveau » et « achat » deviennent un lancer) : comptés et
payés par le serveur (15 s de revenu, 40 $ au moins), affichés par le HUD avec les attributs `Objectif…`.

## Progression (`shared/Progression.luau`)
`HALTERES[1..100] = {id, nom, gain, prix}`, `CANONS[1..100] = {id, nom, chance, vitesse, prix}`, `zone(i)`, `forceZone(i)`,
`multZone(i)`, `xpNiveau(n)`, `zoneMax(force)`. Force : `NIVEAU_MAX` = 690 (zone 70), montrée de 0 à 1 000 000 en ligne droite : une zone = 14 493.
Argent sans plafond de jeu (1e300 : limite technique).
Formules (chiffres dans `Reglages`) : xp du niveau n = 20 × 1,027^n × (1 + n / 47)^2,82 ; gain = 10 × 1,2^(i-1) par levée
d'une seconde ; prix = base (40 ou 150) × 2,9^(i-2) × (i-1)^3,35 ; canon : chance × 1,08^(i-1) ; zone i au niveau
10 × (i-1), revenus × 3^(i-1). Affiche : revenu × 1,1 à chaque niveau, prix 500 × 1,6^n, sans fin : c'est elle qui fait
encore monter le revenu après la zone 70.

## Temps **simulés** (`python outils-economie/simulation.py` ; calcul, à vérifier avec de vrais joueurs)
Temps de jeu effectif. « Borne » : personne ne peut faire mieux (animaux parfaits dès l'arrivée dans chaque zone,
argent jamais dépensé, entraînement sans arrêt et un lancer toutes les 13 s en même temps). « Idéal » : 24 h sur 24,
toujours 20 à la jauge, trois cerceaux, toutes les scènes passées, la meilleure de 400 façons de jouer.

| Zone | Borne (chance parfaite) | Idéal (médiane) | Idéal le plus rapide | Normal (médiane) |
|---|---|---|---|---|
| 2 | 8 s | 33 s | 20 s | 20 s |
| 3 | 19 s | 2 min | 82 s | 2 min |
| 5 | 63 s | 6 min | 4 min | 7 min |
| 7 | 3 min | 16 min | 12 min | 19 min |
| 10 | 7 min | 46 min | 36 min | 57 min |
| 15 | 27 min | 2,8 h | 2,2 h | 3,0 h |
| 20 | 78 min | 6,5 h | 5,7 h | 7,4 h |
| 25 | 3,0 h | 13 h | 13 h | 16 h |
| 30 | 6,2 h | 25 h | 24 h | 29 h |
| 40 | 19 h | 69 h | 67 h | 82 h |
| 50 | 52 h | 165 h | 164 h | 195 h |
| 60 | 122 h | 357 h | 352 h | 430 h |
| 65 | 180 h | 512 h | 504 h | 615 h |
| 70 | 261 h | 726 h | 717 h | 866 h |

Premier achat au bout de 1 s, premier œuf du canon à 30 s (idéal) ou 80 s (normal). La borne (261 h) tient en 11 jours sans
dormir ; l'idéal en demande 30. Un joueur normal à 2 h par jour atteint la zone 20 en 4 jours et la zone 30 en 15 jours. Sans plafond : en restant à la
zone 70, le revenu fait ×3 en 100 h, ×5 en 300 h et ×12 en 1000 h.

## Sauvegarde
DataStore `TycoonZoo_v1`, clé `User_<id>`, **version 3**. Toutes les 60 s, au départ (3 essais) et à la fermeture.
Verrou de session (`session`, `verrou`) : un autre serveur attend qu'il soit rendu ou périmé (90 s), 4 essais.
Migration v1 et v2 → v3 (`Economie.migrer`) : même zone atteinte (force convertie), mêmes haltère, canon, affiche,
enclos et argent. Chaque animal garde son espèce, sauf si elle vit maintenant dans une zone moins riche que celle où il
était né : il devient alors l'animal de même rang de cette zone. Sa taille et sa matière sont choisies pour rapporter au
moins autant qu'avant (au mieux ×1125 : un ancien Divin ou Cosmique peut perdre). La réserve (20) devient
l'inventaire (10) : les animaux en trop restent dans le profil et prennent les cases qui se libèrent.
Profil nettoyé au chargement (`Economie.nettoyer`) ; les animaux inconnus sont gardés dans `ecartes`.
Chargement raté en jeu publié : profil provisoire, rien n'est écrit, le joueur est prévenu.

## Test (Studio seulement)
`game.ServerStorage.TestStudio:Invoke(joueur, champ, valeur)`, champ = `argent`, `lancers`, `restreint` (vrai/faux), `force`, `palier`, `haltere`,
`canon`, `rebirths`, `calendrier` ; `"article", clé` simule un achat payé ; `"demain"` fait revenir le cadeau du jour.

## Codes de triche (tchat, `server/Triche`)
Pour essayer le jeu. Réservés au créateur de la place (dans Studio : tout le monde), vérifiés par le serveur ; refusés pendant une chasse.
L'effet est gardé dans la sauvegarde.

| Code | Effet |
|---|---|
| `/codes` | rappelle la liste |
| `/max` | force 1 000 000 (zone 70), haltère 100, canon 100, tous les enclos, affiche 18 (20 visiteurs), 1e60 $, tutoriel passé |
| `/force 100000` | ajoute 100 000 de force (1 000 000 au plus en tout, un niveau au moins) |
| `/argent 10M` | ajoute 10 millions ; accepte `5000`, `2,5K`, `10M`, `1e12` |
