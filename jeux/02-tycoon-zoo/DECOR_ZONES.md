# Décor des 50 zones : spécification pour `client/DecorZones.luau`

Direction artistique décidée ici ; il reste à coder le **moteur** qui la construit. Rien à inventer : les recettes sont
dans `src/shared/Zones.luau`, les modèles au § 9, les dimensions aux § 3 à 6.
Prévisualisé hors de Roblox (rendu 3D maison, 50 zones, vol et atterrissage) ; **pas encore vu dans Studio**.

## 1. L'idée
On vole dans une grande allée droite, vers un **repère géant** (tour, pyramide, vaisseau, œuf…) dressé derrière le nid.
Chaque zone se reconnaît à cinq choses, dans cet ordre : le repère, la couleur du ciel, le type de bord de l'allée,
les grands bâtiments, les petits objets. Tout est en cubes à plots, couleurs franches, aucun texte, aucune texture.
Progression : Terre (26 lieux connus) → ciel (8, le sol disparaît) → espace (10, ciel noir, néons) → au-delà (6, absurde).

## 2. Fichiers et interface
| Fichier | Contenu |
|---|---|
| `shared/Zones.luau` | fait, ne pas modifier : liste ordonnée des zones |
| `client/DecorModeles.luau` | à créer : `return { … }` avec le bloc du § 9 copié tel quel (commande au § 9) |
| `client/DecorZones.luau` | à écrire : le moteur (environ 350 lignes) |

```lua
DecorZones.montrer(zone, origine: CFrame) -- rend la main tout de suite, construit par étapes
DecorZones.cacher()                       -- détruit tout et rend l'éclairage d'avant
```
- `zone` : l'`id` (texte) ou l'index. `Zones[zone]`, sinon chercher par `id` ; inconnue : `warn` et zone 1.
- Même zone, même origine, déjà montrée : ne rien refaire. Autre zone : `cacher()` puis construire.
- Un numéro de construction (`jeton`) est relu après chaque attente ; s'il a changé, détruire ce qui restait et sortir.
- Tout va dans un seul `Folder` « DecorZone » dans `workspace`. Jamais d'erreur vers l'appelant.

**Repère de coordonnées** (tout est multiplié par `origine`, unités en studs) : `y = 0` au sol, vol vers **-Z**.
`origine` est un point **au sol** (l'appelant pose la racine du personnage 3 studs au-dessus) et **sans rotation**
(l'animation `Tourne` de `client/Decor` tourne autour de l'axe Z du monde).

| z | contenu |
|---|---|
| +490 → 0 | couloir de vol ; **volume libre : \|x\| ≤ 42, y de 9 à 400** |
| 0 | aire d'atterrissage (30 × 30) |
| -20 → -38 | chemin |
| -60 | nid (rayon 8, place libre 36 × 36 ; la maman tient jusqu'à z = -78) |
| -165 | repère |
| -430 et +620 | murs du ciel |

La zone occupe une boîte de 840 × 1060 × 570 (x ±420, z de -430 à +620, y de -165 à 405). L'origine doit donc être loin du
quartier. **À choisir par CINÉMA/LOGIQUE** ; conseil : `CFrame.new(0, 0, -4000)`. Comme le décor est local, tous les joueurs
peuvent avoir la même. Le ciel est une boîte fermée : le vol doit **commencer dedans** (z ≤ +480), par une coupe cachée sous
le flash blanc du tir. `Cinematique.luau` ne doit plus toucher à `Lighting.ClockTime` : c'est DecorZones qui règle et rend.

## 3. Règles des parties
- Ancrées, `Material.Plastic`, `TopSurface = Studs`, `CanTouch = false` : passer par `Voxel.brique` / `deco` / `neon`.
- `Voxel.brique` (solide) seulement pour : sol, socles, aire, chemin, bords. Tout le reste `Voxel.deco` ou `Voxel.neon`.
- Ombre : `CastShadow = true` si la plus grande dimension est ≥ 8 et que la partie est un modèle de rive, de fond ou de
  repère non néon. `false` partout ailleurs (sol, bords, ciel, lointain, air).
- Transparence : `t` dans la ligne du modèle. Ciel, étoiles, astre, lointain, air : `CanCollide` et `CanQuery` à `false`.
- Hasard : `Random.new(index de la zone)`, pour que la zone soit la même à chaque visite.
- **Couleur** : un `Color3`, ou un nom : `a` `b` `c` (couleurs données par la recette), `sol` `mur` `accent` (la zone), sinon
  `Voxel.C`. Suffixe `+` : 25 % vers le blanc ; `-` : 25 % vers le noir.

### Lire une ligne de modèle : `{ x, y, z, l, h, p, couleur, options }`
`x, z` = centre ; **`y` = dessous** du bloc (0 = posé au sol) ; `l, h, p` = largeur X, hauteur Y, profondeur Z.
**La face avant d'un modèle regarde +Z** (vers le joueur qui arrive).

| Option | Effet |
|---|---|
| `m = "x"`, `"z"`, `"xz"` | copie en miroir de l'autre côté (x) , (z), ou aux quatre coins |
| `n, pas = {x,y,z}, dt = {l,h,p}` | n blocs ; à chaque pas on avance de `pas` et la taille change de `dt` (escalier, toit, tour) |
| `r = {x,y,z}` | rotation en degrés autour du centre du bloc |
| `rond = true` | 2 boîtes croisées : faux cylindre |
| `boule = true` | 6 boîtes croisées : fausse sphère |
| `arc = {rayon, n, a0, a1}` | n blocs sur un cercle vertical ; ici **`y` = centre du cercle** ; `plan = "h"` : cercle à plat |
| `neon`, `t` | `Voxel.neon`, transparence |
| `anime, amp, axe` | `Voxel.anime(p, genre, phase, { Ampleur = amp, Axe = axe })` ; une seule phase par modèle posé ; `axe` = `{x, y}` local, à convertir en position monde |

Ce cœur a été exécuté dans Studio et donne les mêmes positions que ma maquette ; le reprendre tel quel :
```lua
local V, rad = Vector3.new, math.rad
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()

local function couleur(c: any, zone, palette): Color3
	if typeof(c) == "Color3" then
		return c
	end
	local signe = c:match("[+-]$")
	local nom = if signe then c:sub(1, -2) else c
	local base = palette and palette[nom] or (nom == "sol" or nom == "mur" or nom == "accent") and zone[nom] or Voxel.C[nom]
	assert(base, "couleur inconnue : " .. c)
	base = couleur(base, zone)
	return if signe then base:Lerp(if signe == "+" then BLANC else NOIR, 0.25) else base
end

local PLEIN = { V(1, 1, 1) }
local ROND = { V(1, 1, 0.68), V(0.68, 1, 1) }
local BOULE = { V(1, 0.6, 0.6), V(0.6, 1, 0.6), V(0.6, 0.6, 1), V(0.84, 0.84, 0.5), V(0.84, 0.5, 0.84), V(0.5, 0.84, 0.84) }

local function angles(r: { number }?, sx: number, sz: number): CFrame
	return if r then CFrame.Angles(rad(r[1] * sz), rad(r[2] * sx * sz), rad(r[3] * sx)) else CFrame.identity
end

-- Appelle poser(cframe, taille, ligne) pour chaque bloc du modèle ; cf = point au sol, k = échelle.
local function parcourir(modele, cf: CFrame, k: number, poser)
	for _, l in modele do
		local x, y, z, taille = l[1], l[2], l[3], V(l[4], l[5], l[6])
		local formes = if l.boule then BOULE elseif l.rond then ROND else PLEIN
		local function pose(rel: CFrame, t: Vector3)
			for _, f in formes do
				poser(cf * (rel.Rotation + rel.Position * k), t * f * k, l)
			end
		end
		if l.arc then
			local rayon, n, a0, a1 = l.arc[1], l.arc[2], l.arc[3], l.arc[4]
			local pas = (a1 - a0) / (if a1 - a0 == 360 then n else math.max(1, n - 1))
			for i = 0, n - 1 do
				local a = rad(a0 + pas * i)
				local dx, dy = rayon * math.cos(a), rayon * math.sin(a)
				if l.plan == "h" then
					pose(CFrame.new(x + dx, y, z + dy) * CFrame.Angles(0, math.pi / 2 - a, 0), taille)
				else
					pose(CFrame.new(x + dx, y + dy, z) * CFrame.Angles(0, 0, a - math.pi / 2), taille)
				end
			end
			continue
		end
		local pas, dt, miroir = l.pas or { 0, 0, 0 }, l.dt or { 0, 0, 0 }, l.m or ""
		for i = 0, (l.n or 1) - 1 do
			local t = taille + V(dt[1], dt[2], dt[3]) * i
			local px, py, pz = x + pas[1] * i, y + pas[2] * i + t.Y / 2, z + pas[3] * i
			for _, sx in if miroir:find("x") then { 1, -1 } else { 1 } do
				for _, sz in if miroir:find("z") then { 1, -1 } else { 1 } do
					pose(CFrame.new(px * sx, py, pz * sz) * angles(l.r, sx, sz), t)
				end
			end
		end
	end
end
```

## 4. Le fond commun (même construction pour les 50 zones)
Notation : `boîte(centre, taille, couleur)`. `ciel`, `sol`, `mur`, `accent` viennent de la zone ;
`horizon` = `zone.horizon` ou `ciel:Lerp(BLANC, 0.45)`. `B` = `zone.blocs`.

**Ciel, 14 parties** en néon lisse (couleur unie, sans ombre : les coins de la boîte ne se voient pas). Trois bandes :
y -160→70 `horizon`, 70→150 `horizon:Lerp(ciel, 0.5)`, 150→400 `ciel`. Par bande : deux murs en x = ±420 (4 × h × 1054,
z = 95) et deux murs en z = -430 et 620 (840 × h × 4). Plafond (840 × 4 × 1050) à y = 402 `ciel`, plancher à y = -162 `horizon`.
`(non vérifié)` : si le néon éblouit ou bave (Bloom) dans Studio, passer ces 14 parties en `SmoothPlastic`.
- `B.etoiles` : 40 cubes néon blancs de 2 ou 3,5, y 110→380 ; la moitié sur z = -425, le reste sur x = ±414.
- `B.astre = { modèle, k, x, y, a, b, c }` : modèle posé en (x, y, -405), angle 0.

**Sol** selon `B.bord` :
| bord | sol |
|---|---|
| terrasses, facades, plat, dunes, parois | `boîte((0,-3,95), (836,6,1046), sol)` |
| eau | allée `((0,-3,185), (124,6,610), sol)`, socle du repère `((0,-3,-168), (180,6,100), sol)`, eau `((0,-2.5,95), (836,2,1046), B.eau)` |
| vide | allée `((0,-3,185), (92,6,610), sol)`, socle du repère `((0,-3,-168), (176,6,96), mur)`, rien dessous |
| nuages | comme vide, socle couleur `nuage`, et mer de nuages `((0,-16,95), (836,4,1046), nuage)` ; `nuage` = `B.nuage` ou blanc |

**Piste** : bande `((0,0.1,185), (40,0.2,610), piste[1])`, puis pour i = 1 à 30, z = 490 - 20 i :
- 2 couleurs : dalle 20 × 0,2 × 20 de `piste[2]` en x = +10 (i impair) ou -10 (i pair), y = 0,2 : un damier ;
- plus de 2 : dalle 40 × 0,2 × 20 de `piste[i % n + 1]`, sauf quand c'est `piste[1]` (arc-en-ciel).
- `B.grille` (Arcade) : traits néon `accent` : 88 × 0,2 × 0,8 tous les 40 en z, et 0,8 × 0,2 × 610 en x = ±20 et ±44, y = 0,4.

**Aire d'atterrissage** (12 parties) : quatre carrés centrés empilés, dessous à y = 0,2 : côté 30 h 0,3 blanc ; 26 h 0,5 `accent` ;
18 h 0,7 blanc ; 10 h 0,9 `accent`. Aux coins (±17, ±17), un mât blanc 0,8 × 8 × 0,8 et un fanion `accent` 3 × 2,4 × 0,3
à y = 6,6, décalé de x + 1,9. Rien d'autre : c'est la cible que l'on voit de loin.

**Chemin** (11 parties) : trois dalles 10 × 0,5 × 5 en z = -22, -29, -36 (blanc, `accent`, blanc), y = 0,35 ; quatre bornes
`mur` 1,6 × 2,4 × 1,6 en (±8, z -22 et -36) coiffées d'un cube néon `accent` 1,4 × 1,2 × 1,4 à y = 3.

**Nid** (51 parties) : tapis 36 × 0,4 × 36 couleur `paille` en (0, 0.3, -60), puis `Voxel.nid(parent, (0,0.5,-60), 8, Voxel.C.paille, rng)`.
DecorZones ne pose **ni l'œuf ni la maman**. `Voxel` travaille en coordonnées monde : convertir le point par `origine`.

**Repère** : `B.repere = { modèle, a, b, c }` en (0, 0, -165), angle 0, **échelle 1,25**.

## 5. Les bords de l'allée
Dix travées de 60 de long, centres `zc = 450, 390, … , -90` (t = 0 à 9), de chaque côté (`cote` = -1 gauche, +1 droite).
`q` = t % 2 à gauche, (t + 1) % 2 à droite : il fait alterner les hauteurs. Une plaque `[x1→x2, y1→y2]` couvre la travée
(60 en z) en `cote * x`. « rive » et « fond » donnent où poser les modèles : (x, y, décalages en z).

| bord | plaques | rive | fond |
|---|---|---|---|
| `terrasses` | h1 = 9 + 2q, h2 = 23 + 4q. `[45→66, 0→h1] mur`, `[44→66, h1→h1+1,6] chapeau`, `[66→120, 0→h2] mur-`, `[65→120, h2→h2+1,6] chapeau` ; `chapeau` = `B.chapeau` ou `sol` | 55,5 ; h1+1,6 ; ±15 | 90 ; h2+1,6 ; 0 |
| `facades` | trottoir `[40→56, 0→0,6] sol+` | 48 ; 0,6 ; 0 | 67 ; 0 ; ±15 |
| `plat` | muret `[44→46, 0→2] mur` | 56 ; 0 ; ±15 | 88 ; 0 ; 0 |
| `dunes` | `[47→84, 0→4] sol:Lerp(mur, 0.35)`, `[74→130, 0→10+3q] sol:Lerp(mur, 0.7)` | 58 ; 4 ; ±15 | 94 ; 10+3q ; 0 |
| `eau` | écume `[62→65, -1,6→-1,2] blanc`, îlot `[78→116, -1,6→2] sol` (44 en z) | 53 ; 0 ; ±15 | 97 ; 2 ; 0 |
| `parois` | h = 44 + 14q. `[45→62, 0→5] mur+`, `[62→96, 0→h] mur`, `[92→130, 0→h+30] mur-` | 53,5 ; 5 ; ±15 | 78 ; h ; 0 |
| `vide` | rail néon `[45→46,4, 0→1,4] accent` | 62 ; {-4, 3, 8} ; ±15 | 104 ; {-14, 2, 16} ; 0 |
| `nuages` | `[44→78, -8→4] nuage` (54 en z), `[74→124, -12→6+4q] nuage:Lerp(ciel, 0.12)` (58), touffe `[46→58, 4→7] nuage` (16, à zc-26) | 60 ; 4 ; -13 et +15 | 98 ; 6+4q ; 0 |

Pour `vide`, hauteur = liste[(t + q) % 3 + 1] ; la seconde place de rive prend l'élément suivant (t + q + 1).

**Quel modèle à quelle place** : `P` = nombre de places de la rangée par travée (1 ou 2), `j` = 0 ou 1 (la seconde a le plus grand z) :
`liste[(t * P + j + (droite ? 1 + #liste // 2 : 0)) % #liste + 1]`. Entrée : `{ modèle, a, b, c, échelle (1 si absente) }`.
- Échelle × hasard entre 0,92 et 1,12 (pas pour le `fond` de `facades` : les immeubles se touchent).
- Angle Y : **+90° à gauche, -90° à droite** : les façades regardent l'allée.

Exceptions, à mettre dans de petites tables :
- `moulin` et bateaux (`barque`, `voilier`) : angle 0.
- Bateau en rive : bord `facades` → x = 30, y = 0,4 (sur le canal), et rien si zc < 60 ; bord `eau` → x = 71, y = -1,4.
- `immeubleInverse` : y = 0 (il pend déjà en hauteur). `montgolfiere` en fond : y + {0, 10, 24}[(t + q) % 3 + 1].
- Bord `vide` : sous chaque modèle, un socle `mur` : rive 17 × 3 × 17 (centre y - 1,5), fond 32 × 5 × 32 (centre y - 2,5).
  Pas de socle pour ceux qui flottent : asteroide, grosAsteroide, petitePlanete, ile, dirigeable, module, ailettes,
  montgolfiere, immeubleInverse, quai, soucoupe, nuageOrage.

**Semis** : si `B.semis` n'est pas vide, 2 petits cubes par travée et par côté : |x| 23→41, z = zc ± 28, côtés 1,2→2,6,
hauteur 0,8→2,2, posés au sol, couleur prise à tour de rôle.

## 6. Le ciel habité et le lointain
**Air** : `B.air = { modèle, nombre, a, b, c }`. Pour i = 0 à n - 1 : côté alterné, |x| 75→170, y 105→170,
z = 430 - 560 i / n, angle 0. `nuageBas` : échelle 1,2→2,2 et chaque partie animée en « Nuage » (même phase) ; sinon échelle 1.

**Lointain** : 19 silhouettes sans détail. Positions : (x, -350) pour x de -330 à 330 par 110, puis (±320, z) pour z de 400 à -200
par 120. `c1 = mur:Lerp(horizon, 0.45)`, `c2 = mur:Lerp(horizon, 0.62)` : plus c'est loin, plus c'est pâle. H = hasard 0,8→1,3.
Colonnes : décalage x ; y du **centre** ; taille ; couleur.

| `B.lointain` | boîtes |
|---|---|
| monts | 0 ; 30H ; 118×60H×60 ; c1 / +6 ; 75H ; 76×30H×44 ; c2 / +2 ; 100H ; 38×20H×28 ; c2:Lerp(blanc, 0.5) |
| tours | -28 ; 50H ; 40×100H×36 ; c1 / +20 (z+6) ; 36H ; 48×72H×36 ; c2 / -28 ; 108H ; 16×16H×16 ; c1 |
| dunes | 0 ; 9H ; 118×18H×60 ; c1 / +10 ; 23H ; 70×10H×44 ; c2 |
| pics | -20 ; 60H ; 30×120H×30 ; c1, angles (0, 30, 8)° / +24 ; 40H ; 26×80H×26 ; c2, angles (0, 10, -10)° |
| nuages | 0 ; 10H ; 110×30H×50 ; nuage:Lerp(horizon, 0.35) / -10 ; 34H ; 64×22H×40 ; nuage:Lerp(horizon, 0.2) |
| ilots | Y = 20 + 18 × ((7i) % 5). 0 ; Y ; 46H×18×34H ; c1 / +4 ; Y-16 ; 26H×16×20H ; c2 |
| aucun | rien |

## 7. Ambiance
Avant la première zone, mémoriser les valeurs de `Lighting` et de son `Atmosphere` ; `cacher()` les rend toutes.
`nuit` = heure < 6 ou heure > 18,5.

| Réglage | jour | nuit |
|---|---|---|
| `ClockTime` | `zone.heure` | `zone.heure` |
| `Brightness` | 2,2 | 1,2 |
| `Ambient` | (120, 122, 150) | `ciel:Lerp(BLANC, 0.45)` |
| `OutdoorAmbient` | (150, 158, 182) | `horizon:Lerp(BLANC, 0.5)` |
| `Atmosphere.Color`, `Decay` | `horizon` | `horizon` |
| `Atmosphere.Density` | `B.brume` ou 0,24 | `B.brume` ou 0,18 |

La nuit doit rester **lisible** : personnage et œuf se voient toujours. Si c'est trop sombre, monter `OutdoorAmbient`.

**Particules** (`B.particules`, aucune si absent ou si `Ui.reduit()`) : un `ParticleEmitter` avec la texture par défaut (aucun ID
d'asset) dans deux parties invisibles 90 × 1 × 160 en (0, 75, -20) et (0, 75, 200) ; à y = 1 pour celles qui montent.
Débit donné par émetteur.

| nom | couleur | taille | vitesse | débit | vie | sens |
|---|---|---|---|---|---|---|
| neige | blanc | 0,7 | 9 | 40 | 8 | bas, dispersion 25° |
| pluie | (170, 200, 255) | 0,35 | 70 | 90 | 1,2 | bas |
| feuilles | (120, 210, 70) | 0,9 | 7 | 14 | 10 | bas, 40°, rotation |
| petales | (255, 160, 205) | 0,8 | 6 | 26 | 11 | bas, 40°, rotation |
| sable | `sol+` | 0,6 | 5 | 24 | 6 | bas, `Acceleration` (14, 0, 0) |
| cendres | (255, 140, 50) | 0,6 | 7 | 26 | 8 | **haut**, 30°, `LightEmission` 1 |
| bulles | (190, 240, 255) | 1 | 8 | 18 | 9 | **haut**, 15°, transparence 0,4 |
| etincelles | `accent` | 0,5 | 3 | 20 | 7 | bas, 60°, `LightEmission` 1 |

## 8. Construction par étapes et budget
1. Tout de suite : ambiance, ciel, sol, piste, aire, chemin (le joueur peut déjà atterrir).
2. Puis nid, repère, les dix travées de t = 0 à t = 9 (ordre du vol), lointain, air, particules.
3. Chaque morceau (une travée d'un côté, un repère…) est un `Model` bâti **hors du workspace**, puis parenté, suivi d'un
   `task.wait()`. Au plus une soixantaine de parties par image ; environ 30 images, soit une demi-seconde.
4. Appeler `montrer` dès l'entrée dans le canon : tout est prêt avant la fin de la jauge.

Total calculé : **535 à 892 parties** selon la zone (tableau § 10), effets de vol non compris. Garde-fou : compter les parties à la
fin et faire un `warn` si le total atteint 900. Ne pas ajouter de décor aux zones déjà au-dessus de 850.

### À vérifier avant de dire « fini »
- [ ] Une boucle sur les 50 zones se construit sans erreur, avec le nombre de parties du § 10 (± 5).
- [ ] Aucune partie de bord, d'air ou de fond dans le volume libre du § 2, sauf aire, chemin, nid et barques.
- [ ] `cacher()` juste après `montrer()`, deux `montrer()` d'affilée, mort en plein vol : il ne reste rien, l'éclairage est rendu.
- [ ] Captures dans Studio d'au moins une zone par type de bord : (0,62,170) vers (0,28,-110), et (6,12,34) vers (0,22,-90).
- [ ] Les façades regardent l'allée, les horloges et le robot regardent le joueur qui arrive.
- [ ] Téléphone : pas de saccade pendant la construction.

## 9. Bibliothèque de modèles
Préfixe `R_` : repère, `A_` : astre. Extraire le bloc sans le retaper (Git Bash, dans `jeux/02-tycoon-zoo`) :
```bash
{ printf -- '--[[\n\tRôle    : modèles de décor des zones, en listes de blocs (lecture : DECOR_ZONES.md, § 3)\n\tOrigine : ÉCRIT\n\tAuteur  : Romain Lesur\n\tDate    : 2026-12-30\n]]\n\nreturn {\n'
  sed -n '/^-- DEBUT MODELES/,/^-- FIN MODELES/p' DECOR_ZONES.md; echo '}'; } > src/client/DecorModeles.luau
```
```lua
-- DEBUT MODELES
-- PETITS (rangée « rive » : emprise 16 × 16 au plus, 9 parties au plus)
arbre = { {0,0,0,1.8,7,1.8,"a"}, {0,6,0,9,5,9,"b"}, {0.5,11,-0.5,5.5,3,5.5,"b+"}, {4,6.5,3,4,3,4,"b-"} },
sapin = { {0,0,0,1.8,4,1.8,"a"}, {0,3.6,0,10,3,10,"b",n=4,pas={0,3,0},dt={-2.4,0,-2.4}}, {0,15.6,0,1.8,1.8,1.8,"c"} },
palmier = { {0,0,0,1.8,5,1.8,"a",n=3,pas={0.8,4.8,0}}, {2,14.4,0,13,0.9,2.8,"b"}, {2,14.6,0,2.8,0.9,13,"b+"}, {-4.8,12.8,0,2,1.8,2.4,"b-"}, {8.8,12.8,0,2,1.8,2.4,"b-"}, {2,13,0,2.6,1.4,2.6,"c"} },
cactus = { {0,0,0,2.6,12,2.6,"b"}, {3,4.5,0,3.6,2,2,"b"}, {4.2,6,0,2,4.5,2,"b+"}, {-3,3,0,3.6,2,2,"b"}, {-4.2,4.5,0,2,4,2,"b+"}, {0,12,0,1.6,1,1.6,"c"} },
acacia = { {0,0,0,1.8,9,1.8,"a"}, {2.4,6.5,0,3.6,1.2,1.2,"a"}, {0,9,0,16,1.8,12,"b"}, {0.5,10.8,0,10,1.6,8,"b+"} },
champiLueur = { {0,0,0,2,7,2,"a"}, {0,6.4,0,9,1.8,9,"b",neon=true}, {0,8.2,0,6,1.6,6,"b-"}, {4.5,0,3,1,3,1,"a"}, {4.5,3,3,3.6,1,3.6,"b",neon=true} },
cristal = { {0,0,0,6,1.2,6,"a"}, {0,0.8,0,2.4,11,2.4,"b",neon=true,t=0.1,r={4,20,5}}, {2.2,0.6,0.6,1.7,7,1.7,"b+",neon=true,t=0.1,r={6,40,-16}}, {-2,0.6,-0.8,1.6,5.5,1.6,"c",neon=true,t=0.1,r={-8,10,18}} },
rocher = { {0,0,0,8,4,6.5,"a",r={0,20,0}}, {2,4,0.5,4.5,2.4,4.5,"a+",r={0,20,0}}, {-4.5,0,3,3,2,3,"a-"} },
buisson = { {0,0,0,5,3,5,"b"}, {1,3,-0.5,3,1.8,3,"b+"}, {-2,1,2.6,1.2,1.2,0.4,"c"}, {1.6,1.6,2.6,1.2,1.2,0.4,"c"} },
corail = { {0,0,0,5,1.4,5,"a-"}, {0,1.4,0,1.6,9,1.6,"a"}, {2.4,5,0,3.4,1.6,1.6,"a"}, {3.6,6.4,0,1.6,4.6,1.6,"a+"}, {-2.4,3.4,0,3.4,1.6,1.6,"a"}, {-3.6,4.8,0,1.6,4.4,1.6,"a+"}, {0,10.2,0,3,1.2,3,"b"} },
algue = { {-1.6,0,0,1.2,4,1.2,"b",n=3,pas={0.5,4,0},anime="Fleur"}, {2,0,1,1.2,3.4,1.2,"b+",n=3,pas={-0.5,3.4,0},anime="Fleur"} },
bulles = { {0,2,0,1.8,1.8,1.8,"a",t=0.35,n=4,pas={0.9,4,-0.6},dt={0.4,0.4,0.4},anime="Flotte",amp=1.5} },
ble = { {0,0,0,14,3,10,"a"}, {0,3,0,13,1.2,9,"a+"} },
foin = { {-2.6,0,0,5,4,4,"a"}, {2.8,0,0.4,5,4,4,"a-"}, {0,4,0,5,4,4,"a+"}, {-2.6,1.6,0,5.2,0.6,4.2,"b"} },
tulipes = { {0,0,0,15,1,11,"herbe-"}, {0,1,-4,14,1.6,2,"a"}, {0,1,0,14,1.6,2,"b"}, {0,1,4,14,1.6,2,"c"} },
lampadaire = { {0,0,0,2,1,2,"a"}, {0,1,0,0.9,11,0.9,"a"}, {0,12,0,2.4,2.6,2.4,"b",neon=true}, {0,14.6,0,3.2,0.7,3.2,"a"} },
lanterne = { {0,0,0,1,12,1,"a"}, {0,11,1.5,1,0.8,5,"a"}, {0,6.6,3.4,3,3.8,3,"b",neon=true,anime="Flotte",amp=0.25}, {0,10.4,3.4,2.2,0.6,2.2,"c"}, {0,6,3.4,2.2,0.6,2.2,"c"} },
drapeau = { {0,0,0,0.8,15,0.8,"a"}, {0,15,0,1.4,1.4,1.4,"c"}, {2.4,10.6,0,4,3.8,0.4,"b",anime="Drapeau",amp=0.3}, {5.6,11,0,2.6,3,0.4,"b+",anime="Drapeau",amp=0.6} },
tonneaux = { {-2,0,0,3.4,4.4,3.4,"a",rond=true}, {2.4,0,1,3.4,4.4,3.4,"a+",rond=true}, {0.4,4.4,0.4,3.4,4,3.4,"a-"} },
banc = { {0,1.4,0,8,0.7,2.4,"a"}, {0,2.6,-1.2,8,2,0.6,"a"}, {3,0,0,0.8,1.4,2,"b",m="x"} },
parasol = { {0,0,0,0.6,8,0.6,"blanc"}, {0,7.6,0,9,1,9,"a"}, {0,8.6,0,6,1,6,"b"}, {0,9.6,0,3,0.8,3,"a"}, {5,0.8,1,3,0.7,7,"b"}, {5,1.4,-2.2,3,2,0.7,"b"} },
voiture = { {0,1,0,11,2.6,5.4,"a"}, {-0.4,3.6,0,6,2.2,4.8,"b"}, {-0.4,5.8,0,6.2,0.5,5,"a"}, {3.4,0,2.4,2.2,2.2,1,"noir",m="xz"}, {5.5,1.8,0,0.3,0.9,4.4,"jaune",neon=true} },
bus = { {0,1.2,0,17,5,6,"a"}, {0,6.2,0,17,4.6,6,"a"}, {0,3.4,0,15,1.8,6.3,"b"}, {0,7.6,0,15,1.8,6.3,"b"}, {5.4,0,2.6,2.6,2.6,1.2,"noir",m="xz"} },
cabine = { {0,0,0,4.6,0.8,4.6,"a-"}, {0,0.8,0,4,8,4,"a"}, {0,2.4,0,3,5.4,4.3,"b"}, {0,2.4,0,4.3,5.4,3,"b"}, {0,8.8,0,4.6,1.2,4.6,"a"} },
barque = { {0,0,0,5,1.6,15,"a"}, {0,1.2,8,3,2.4,2.4,"a"}, {0,1.2,-8,3,2.4,2.4,"a"}, {0,1.7,0,3.4,0.6,10,"b"}, {0,3.4,8.6,1,2.6,1,"c"} },
voilier = { {0,0,0,6,2.2,14,"a"}, {0,2.2,0,4.4,0.6,11,"b"}, {0,2.2,1,0.8,18,0.8,"b"}, {0,5,-2.8,0.5,5,6.4,"c",n=3,pas={0,5,1},dt={0,0,-2}}, {0,1,8,3.6,1.8,2.4,"a"} },
tente = { {0,0,0,12,2.6,11,"a",n=4,pas={0,2.4,0},dt={-3.2,0,0}}, {0,0,5.5,3.4,5.4,0.5,"b"}, {0,9.6,0,1,3,1,"c"} },
hutte = { {0,0,0,10,6.4,10,"a",rond=true}, {0,6.4,0,14,2,14,"b"}, {0,8.4,0,10,2,10,"b+"}, {0,10.4,0,5,2.4,5,"b"}, {0,0,5,3,5,0.5,"c"} },
igloo = { {0,0,0,13,3.6,13,"a",rond=true}, {0,3.6,0,10,3,10,"a+",rond=true}, {0,6.6,0,5.4,1.6,5.4,"a"}, {0,0,7.4,5,4.6,4,"a-"}, {0,0,9.3,2.8,3.4,0.4,"b"} },
torii = { {5,0,0,1.6,13,1.6,"a",m="x"}, {0,9.4,0,12,1.2,1.2,"a"}, {0,12.6,0,16,1.6,2.4,"a"}, {0,14.2,0,17.6,1,3,"noir"}, {0,10.6,0,2.4,2,0.8,"c"} },
colonne = { {0,0,0,5,1.2,5,"a"}, {0,1.2,0,3.2,13,3.2,"a+",rond=true}, {0,14.2,0,4.8,1.2,4.8,"a"}, {0,15.4,0,2.6,2.6,2.6,"b",neon=true} },
colonneCassee = { {0,0,0,5,1.2,5,"a"}, {0,1.2,0,3.2,7,3.2,"a+",rond=true}, {5.6,0,3,7,3,3,"a-",r={0,30,0}} },
statue = { {0,0,0,6,3,6,"a"}, {0,3,0,3.4,6,2.6,"b"}, {0,9,0,3,3,3,"b+"}, {2.6,4.6,0.6,1.4,4.4,1.8,"b",m="x"}, {0,12,0,3.6,1,3.6,"c"} },
totem = { {0,0,0,4.6,4.6,4.6,"a"}, {0,4.6,0,4.2,4.2,4.2,"b"}, {0,8.8,0,4,4,4,"c"}, {0,10.4,0,12,1.4,1.4,"a"}, {1,6.4,2.2,0.9,0.9,0.4,"noir",m="x"}, {1,10.6,2.2,0.9,0.9,0.4,"noir",m="x"} },
cerisierPot = { {0,0,0,5,2,5,"c"}, {0,2,0,1.6,4,1.6,"a"}, {0.6,5,0,9,2.4,7,"b"}, {-1.6,7.4,0,5,2,5,"b+"} },
caisses = { {-2.4,0,0,4.6,4.6,4.6,"a"}, {2.8,0,0.6,4.2,4.2,4.2,"b"}, {-0.4,4.6,0.2,4,4,4,"a+",r={0,18,0}} },
sucette = { {0,0,0,1,10,1,"blanc"}, {0,9,0,9,9,2,"a"}, {0,10.5,0,6,6,2.3,"b"}, {0,12,0,3,3,2.6,"a"} },
sucreOrge = { {0,0,0,2.4,2.6,2.4,"a",n=3,pas={0,5.2,0}}, {0,2.6,0,2.4,2.6,2.4,"b",n=3,pas={0,5.2,0}}, {2.6,15.6,0,7.6,2.4,2.4,"a"}, {5.2,12.6,0,2.4,3,2.4,"b"} },
glace = { {0,0,0,3,3,3,"a-"}, {0,3,0,4.6,4,4.6,"a"}, {0,7,0,8,4,8,"b"}, {0,11,0,6.4,3.4,6.4,"c"}, {0,14.4,0,2,2,2,"rouge"} },
briques = { {-2,0,0,8,4,5,"a"}, {3.4,0,0,3,4,5,"b"}, {0.6,4,0,8,4,5,"c"}, {-3.4,4,1.2,1.6,1,1.6,"a+"}, {2.6,8,0,1.8,1,1.8,"c+",m="x"} },
cubeLettre = { {0,0,0,8,8,8,"a",r={0,14,0}}, {0,1.2,0,5.6,5.6,8.6,"b",r={0,14,0}}, {0,1.2,0,8.6,5.6,5.6,"b",r={0,14,0}}, {1,8,0,5,5,5,"c",r={0,-12,0}} },
fusee = { {0,0,0,5,2,5,"c"}, {0,2,0,5,11,5,"a",rond=true}, {0,13,0,3.6,3,3.6,"b"}, {0,16,0,1.8,2.4,1.8,"b"}, {3.4,1,0,2.4,5,1,"b",m="x"}, {0,8,2.6,2.2,2.2,0.5,"cyan",neon=true} },
rover = { {0,2.4,0,10,2,6,"a"}, {-1,4.4,0,5,2.6,4.6,"b"}, {3.8,4.4,1.4,0.6,5,0.6,"gris"}, {3.8,9.2,1.6,2.6,1.6,1,"blanc"}, {3.6,0,2.8,2.8,2.8,1.4,"noir",m="xz"} },
antenne = { {0,0,0,4,2,4,"a"}, {0,2,0,1,8,1,"a"}, {0,9,1,9,9,1,"b",r={-25,0,0}}, {0,11.6,2.4,3,3,1.2,"b+",r={-25,0,0}}, {0,12.6,4,0.9,0.9,3,"c",neon=true,r={-25,0,0}} },
panneaux = { {0,0,0,3.4,3.4,3.4,"a"}, {0,3.4,0,1,5,1,"a"}, {0,7,0,16,0.6,7,"b",r={35,0,0}}, {0,7.4,0,16.4,0.6,1,"c",r={35,0,0}} },
module = { {0,0,0,8,8,12,"a",rond=true}, {0,2.4,6.2,4,4,0.6,"b",neon=true}, {0,8,0,3,2,3,"c"}, {10,3.6,0,10,0.5,6,"bleu",m="x"}, {5.4,3.6,0,2,1,1,"gris",m="x"} },
serre = { {0,0,0,14,2,14,"a",rond=true}, {0,2,0,12.6,5,12.6,"b",t=0.45,rond=true}, {0,7,0,8.6,2.6,8.6,"b",t=0.45}, {0,2,0,2,4,2,"bois"}, {0,5,0,5,3,5,"feuille"} },
asteroide = { {0,0,0,11,8,9,"a",r={14,20,10},anime="Flotte",amp=1.2}, {4,3,2,6,6,6,"a-",r={30,10,24},anime="Flotte",amp=1.2}, {-3,5.6,1,3.4,2,3.4,"b",r={14,20,10},anime="Flotte",amp=1.2} },
soucoupe = { {0,6,0,15,1.8,15,"a",rond=true,anime="Flotte",amp=1.4}, {0,7.8,0,7,3.4,7,"b",t=0.25,anime="Flotte",amp=1.4}, {0,5,0,6,1,6,"c",neon=true,anime="Flotte",amp=1.4} },
pylone = { {0,0,0,4,3,4,"a"}, {0,3,0,1.8,12,1.8,"a+"}, {0,6,0,3.4,0.8,3.4,"b",neon=true,n=3,pas={0,3.4,0},dt={-0.6,0,-0.6}} },
borneArcade = { {0,0,0,7,9,6,"a"}, {0,9,-0.6,7,5,4.8,"a"}, {0,8.6,1.9,5.6,4.6,0.5,"b",neon=true}, {0,14,0,7.4,2.2,6,"c",neon=true}, {0,6.4,3.8,7,1.2,2.6,"noir"}, {1.6,7.6,4,1,1,1,"c",neon=true,m="x"} },
engrenage = { {0,8,0,11,11,2,"a"}, {0,8,0,4,4,2.8,"b"}, {0,13.5,0,3,3.2,2,"a-",arc={7,6,0,360}}, {0,0,0,3,8,3,"b-"} },
sablier = { {0,0,0,8,1.4,8,"a"}, {0,1.4,0,6,3,6,"b"}, {0,4.4,0,2.4,3,2.4,"b"}, {0,7.4,0,6,3.4,6,"c",t=0.4}, {0,10.8,0,8,1.4,8,"a"}, {3.2,1.4,3.2,0.8,9.4,0.8,"a-",m="xz"} },
nuageBas = { {0,0,0,14,5,11,"blanc"}, {5,1,4,8,5,7,"blanc"}, {-3,4,-1,8,4,7,"blanc"} },
eclairSol = { {0,0,0,5,2,5,"a"}, {0,2,0,1.4,12,1.4,"a+"}, {0,14,0,3.4,3.4,3.4,"b",neon=true}, {1.4,17,0,1.4,5,1.4,"b",neon=true,r={0,0,-28}}, {0.6,21,0,1.4,5,1.4,"b",neon=true,r={0,0,28}} },
oeufDecor = { {0,0,0,5,1.6,5,"a",rond=true}, {0,1.6,0,7.4,3,7.4,"b",rond=true}, {0,4.6,0,6.6,2.6,6.6,"a",rond=true}, {0,7.2,0,4.4,1.8,4.4,"b"} },
-- GRANDS (rangée « fond » : 28 de large au plus, 18 parties au plus ; face avant = +Z)
maison = { {0,0,0,20,13,14,"a"}, {0,13,0,23,2.6,17,"b",n=4,pas={0,2.6,0},dt={-5.6,0,0}}, {0,0,7,4,7,0.8,"c"}, {6.4,5,7,4,4.4,0.8,"eauClaire",m="x"}, {6.4,4,7.4,4.8,0.9,1.4,"blanc",m="x"}, {5.6,17,-2,2.6,7,2.6,"b-"} },
grange = { {0,0,0,22,13,18,"a"}, {0,13,0,25,3,20,"b",n=4,pas={0,3,0},dt={-6,0,0}}, {0,0,9,8,9,0.8,"blanc"}, {0,0.8,9.3,6.6,7.4,0.8,"a-"}, {0,14,9.8,4,4,0.8,"blanc"} },
moulin = { {0,0,0,13,8,13,"a",n=4,pas={0,8,0},dt={-1.8,0,-1.8}}, {0,32,0,9.4,3.6,9.4,"b"}, {0,35.6,0,5.4,2.4,5.4,"b"}, {0,0,6.6,4,6.4,0.6,"b"}, {0,27,5,2.6,2.6,4,"noir"}, {0,28.3,7.4,2.8,16,0.6,"c",arc={10.5,4,0,360},anime="Tourne",axe={0,28.3}} },
haussmann = { {0,0,0,28,7,20,"a-"}, {0,7,0,28,19,19,"a"}, {0,13,9.6,28,0.8,1.6,"noir",n=2,pas={0,8,0}}, {0,26,0,29,1.2,21,"a+"}, {0,27.2,0,27,6,17,"b"}, {0,33.2,0,22,2,12,"b-"}, {0,8.6,9.7,24,4,0.4,"eau-",n=3,pas={0,5.9,0}}, {0,28.4,8.4,20,3.4,1.4,"blanc"}, {0,0.6,10,20,4.6,0.5,"c"}, {-9,33,0,3,5,4,"terreRouge"} },
immeuble = { {0,0,0,28,22,20,"a"}, {0,22,0,29,1.6,21,"b"}, {9,3,10,4,3.6,0.5,"c",n=3,pas={0,6,0},m="x"}, {0,9,10,4,3.6,0.5,"c",n=2,pas={0,6,0}}, {0,0,10,5,6.4,1,"b"}, {7,23.6,-3,5,4,5,"b-"} },
gratteCiel = { {0,0,0,27,30,22,"a"}, {0,30,0,20,26,17,"a+"}, {0,56,0,12,14,11,"a"}, {0,70,0,1.4,14,1.4,"c"}, {0,4,11,23,2.6,0.5,"b",neon=true,n=4,pas={0,6.8,0}}, {0,33,8.6,16,2.6,0.5,"b",neon=true,n=3,pas={0,7.4,0}} },
tourNeon = { {0,0,0,26,44,20,"a"}, {0,44,0,18,8,14,"a+"}, {-8,8,10.4,4,28,1,"b",neon=true}, {4,12,10.2,14,2,0.5,"c",neon=true,n=5,pas={0,5.6,0}}, {8,2,10.6,9,6,1.4,"c",neon=true}, {0,42,10.4,24,1.4,1,"b",neon=true} },
chalet = { {0,0,0,22,5,18,"gris"}, {0,5,0,22,9,18,"a"}, {0,14,0,29,2.4,22,"b",n=4,pas={0,2.4,0},dt={-6.6,0,0}}, {0,8,10,20,1,3,"a-"}, {0,9,9,5,4.6,0.6,"jaune",neon=true}, {7,9,9,3.4,3.4,0.6,"jaune",neon=true,m="x"}, {0,1,9,4,4,0.6,"a-"}, {-7,17,0,2.6,8,2.6,"gris-"} },
maisonBlanche = { {0,0,0,22,11,16,"a"}, {-4,11,-2,13,8,11,"a+"}, {-4,19,-2,9,2.6,9,"b",rond=true}, {-4,21.6,-2,5.4,2,5.4,"b"}, {6,0,8,3.4,6.4,0.6,"b"}, {-5,4,8,3,3.4,0.6,"b"}, {1,5,8,3,3.4,0.6,"b"}, {7,11,4,7,2.4,0.8,"c"} },
palazzo = { {0,0,0,28,24,18,"a"}, {0,24,0,29.4,1.6,19,"blanc"}, {0,25.6,0,24,2,14,"b"}, {8,1,9,4,7,0.6,"c",m="x"}, {0,1,9,4,7,0.6,"c"}, {8,11,9,4,8,0.6,"blanc",m="x"}, {0,11,9,4,8,0.6,"blanc"}, {8,12,9.3,2.6,6,0.6,"c",m="x"}, {0,12,9.3,2.6,6,0.6,"c"} },
tourGuet = { {0,0,0,16,26,16,"a",rond=true}, {0,26,0,20,3,20,"a+"}, {7.4,29,7.4,4,3.4,4,"a",m="xz"}, {0,29,0,12,3,12,"b",n=3,pas={0,3,0},dt={-3.6,0,-3.6}}, {0,16,8,2,6,0.5,"noir"}, {0,8,8.2,5,10,0.4,"c"} },
rempart = { {0,0,0,28,18,8,"a"}, {0,18,3.4,4,3.6,1.6,"a+",n=1}, {9.4,18,3.4,4,3.6,1.6,"a+",m="x"}, {0,3,4.1,28,1.4,0.4,"a-",n=2,pas={0,8,0}}, {0,6,4.3,6,10,0.4,"c"}, {0,16,4.4,7,0.8,0.8,"b"} },
saloon = { {0,0,0,26,12,16,"a"}, {0,12,7,26,8,1.4,"a+"}, {0,20,7,18,3,1.4,"a+"}, {0,14,7.9,17,4,0.5,"c"}, {0,9,11,27,0.9,6,"b"}, {11,0,13,1.2,9,1.2,"b",m="x"}, {0,0,8.2,5,6.4,0.5,"b-"}, {8,3,8.2,4,4,0.5,"jaune",m="x"}, {0,0,11,27,0.8,6,"a-"} },
pagodeMaison = { {0,0,0,18,9,14,"blanc"}, {0,9,0,25,1.6,20,"b"}, {0,10.6,0,19,1.6,14,"b-"}, {0,12.2,0,12,6,10,"blanc"}, {0,18.2,0,19,1.6,16,"b"}, {0,19.8,0,12,1.8,9,"b-"}, {7.4,0,7.2,1,9,0.6,"a",m="x"}, {0,0,7.2,6,7,0.5,"a"}, {0,13.4,5.2,6,3,0.4,"c",neon=true} },
rizieres = { {0,0,0,28,4,24,"a",n=4,pas={0,4,-2.6},dt={-3,0,-4}}, {0,4,10.4,26,0.4,3,"c",n=4,pas={0,4,-4.5},dt={-3,0,0}}, {6,16,-8,1.6,6,1.6,"bois"}, {6,21,-8,7,4,7,"b"} },
ruine = { {0,0,0,24,5,20,"a"}, {0,5,-1,18,5,14,"a+"}, {0,10,-2,12,8,9,"a"}, {0,18,-2,15,2,12,"a-"}, {0,10,2.6,4,5.6,0.6,"noir"}, {0,0,10.4,6,1.7,2.4,"a+",n=5,pas={0,1.7,-1.4}}, {6,20,-2,3,5,3,"b"}, {-9,5,6,2,7,1,"b-"} },
arbreGeant = { {0,0,0,7,26,7,"a",rond=true}, {0,0,0,12,3,12,"a-"}, {0,22,0,26,10,24,"b"}, {3,32,-2,18,8,17,"b+"}, {-9,18,6,10,7,10,"b-"}, {8,20,-6,12,7,10,"b-"}, {0,40,0,9,4,9,"b"}, {-7,6,6,0.8,14,0.8,"c",m="x"} },
baobab = { {0,0,0,9,20,9,"a",rond=true}, {0,18,0,24,2.4,3,"a"}, {0,18,0,3,2.4,20,"a"}, {10,20,0,10,4,9,"b",m="x"}, {0,20.4,0,11,5,18,"b+"} },
mesa = { {0,0,0,28,12,26,"a"}, {-1,12,0,23,9,21,"a+"}, {0,21,-1,20,8,18,"b"}, {0,29,-1,21,2.4,19,"a-"}, {11,0,11,8,6,6,"a-"} },
dune = { {0,0,0,28,3,26,"a"}, {-1,3,-1,22,3,19,"a+"}, {-2,6,-2,15,3,12,"a"}, {-3,9,-3,8,2,6,"a+"} },
iceberg = { {0,0,0,26,9,20,"a"}, {-3,9,-1,18,10,14,"a+"}, {-5,19,-2,10,9,8,"blanc"}, {8,9,3,8,6,8,"blanc"}, {5,3,10.1,5,8,0.4,"b"} },
tourGlace = { {0,0,0,18,14,16,"a"}, {0,14,0,13,16,12,"a+"}, {0,30,0,8,12,8,"blanc"}, {0,42,0,3,8,3,"b",neon=true}, {8,0,5,7,18,7,"a-"}, {-8,0,4,6,24,6,"a+"} },
montVolcan = { {0,0,0,28,10,26,"a"}, {0,10,0,21,10,20,"a+"}, {0,20,0,14,9,13,"a"}, {0,29,0,8,1,8,"b",neon=true}, {2,0,13.2,3.4,10,0.6,"b",neon=true}, {1,10,10.2,3,10,0.6,"b",neon=true}, {1,20,6.8,2.4,9,0.6,"b",neon=true} },
manege = { {0,0,0,24,2,24,"a",rond=true}, {0,2,0,4,12,4,"b"}, {0,14,0,26,3,26,"a",rond=true}, {0,17,0,16,3,16,"b"}, {0,20,0,7,3,7,"a"}, {0,23,0,2,4,2,"c",neon=true}, {8,4,5,2.4,4,5,"blanc",m="xz"}, {8,2,5,0.6,12,0.6,"c",m="xz"} },
recif = { {0,0,0,26,8,20,"a-"}, {-4,8,0,15,7,13,"a"}, {6,8,3,4,12,4,"b"}, {6,20,3,9,3,9,"b+"}, {-7,15,0,3,10,3,"c"}, {-3,15,2,3,7,3,"c+"}, {-11,8,5,5,3,5,"b"} },
galerie = { {10,0,0,3,24,4,"a",m="x"}, {0,24,0,28,3.4,5,"a+"}, {0,0,-5,18,22,1,"noir"}, {0,14,2.4,2.6,3,2.6,"jaune",neon=true}, {0,0,4,8,4,6,"c"}, {0,4,4,6,2.4,4.6,"b",neon=true} },
montgolfiere = { {0,24,0,16,4,16,"a",rond=true,anime="Flotte",amp=1.5}, {0,28,0,22,12,22,"a",rond=true,anime="Flotte",amp=1.5}, {0,40,0,15,5,15,"b",rond=true,anime="Flotte",amp=1.5}, {0,32,0,22.6,4,22.6,"c",rond=true,anime="Flotte",amp=1.5}, {0,20,0,9,4,9,"b",anime="Flotte",amp=1.5}, {0,8,0,7,5,7,"bois",anime="Flotte",amp=1.5}, {3,13,3,0.5,8,0.5,"boisFonce",m="xz",anime="Flotte",amp=1.5} },
ile = { {0,0,0,26,4,22,"a"}, {0,-7,0,20,7,16,"b"}, {0,-13,0,13,6,10,"b-"}, {0,-18,0,6,5,5,"b"}, {-5,4,-2,2,8,2,"bois"}, {-5,10,-2,11,6,10,"c"}, {-4,16,-2,6,3,6,"c+"}, {8,4,5,5,3,5,"gris"} },
temple = { {0,0,0,28,2,22,"a"}, {0,2,0,25,2,19,"a+"}, {10.4,4,7.4,2.6,14,2.6,"blanc",m="xz"}, {3.4,4,7.4,2.6,14,2.6,"blanc",m="x"}, {0,4,-1,17,14,11,"a"}, {0,18,0,27,2.4,20,"b"}, {0,20.4,0,21,2.4,19,"blanc",n=3,pas={0,2.4,0},dt={-7,0,0}} },
grosNuage = { {0,0,0,28,10,22,"a"}, {-5,10,0,17,8,15,"a+"}, {8,8,3,12,7,12,"a+"}, {-3,18,0,9,5,9,"a+"} },
nuageOrage = { {0,26,0,28,9,22,"a"}, {-4,35,0,18,8,15,"a+"}, {8,34,2,12,6,12,"a"}, {2,16,2,2.6,11,2.6,"b",neon=true,r={0,0,-24}}, {1,7,2,2.4,11,2.4,"b",neon=true,r={0,0,24}}, {3.4,-1,2,2,10,2,"b",neon=true,r={0,0,-24}} },
dirigeable = { {0,20,0,14,14,26,"a",anime="Flotte",amp=1.2}, {0,22,0,10,10,32,"a+",anime="Flotte",amp=1.2}, {0,26,0,14.6,2,26.4,"c",anime="Flotte",amp=1.2}, {0,11,0,6,6,13,"b",anime="Flotte",amp=1.2}, {0,13,0,6.4,2,10,"jaune",neon=true,anime="Flotte",amp=1.2}, {0,24,-16,1,18,6,"c",anime="Flotte",amp=1.2}, {0,26,-16,18,1,6,"c",anime="Flotte",amp=1.2} },
quai = { {0,0,0,28,3,20,"a"}, {0,-14,0,8,14,8,"a-"}, {8,3,-4,4,26,4,"b"}, {0,27,-4,22,3,3,"b+"}, {-8,14,-4,0.6,13,0.6,"noir"}, {-8,9,-4,6,5,6,"c"}, {-8,3,5,6,5,6,"bois"} },
pontLumiere = { {0,0,0,26,3,18,"a"}, {0,3,0,3,30,3,"a+"}, {0,33,0,14,3,14,"b",neon=true}, {0,10,0,9,1.4,9,"b",neon=true,n=3,pas={0,7,0},dt={-2,0,-2}}, {0,36,0,1,10,1,"c"} },
ailettes = { {0,4,0,9,24,9,"a",rond=true}, {0,8,4.7,4,2,0.6,"b",neon=true,n=4,pas={0,5,0}}, {0,28,0,5,4,5,"c"}, {13,12,0,14,0.8,9,"bleu",m="x"}, {13,11.6,0,14.4,0.6,1,"blanc",m="x"}, {0,0,0,5,4,5,"gris"} },
cratere = { {0,0,0,5,4,4,"a",arc={11,12,0,360},plan="h"}, {0,0,0,15,0.6,15,"a-"}, {3,0.6,2,4,2,4,"a+"} },
domeBase = { {0,0,0,24,4,24,"a",rond=true}, {0,4,0,20,7,20,"b",t=0.4,rond=true}, {0,11,0,13,4,13,"b",t=0.4}, {0,4,0,6,6,6,"c"}, {0,0,13,7,6,6,"a+"}, {0,0.6,16.1,4,4.4,0.4,"c"}, {0,15,0,1,7,1,"a"} },
grosAsteroide = { {0,0,0,24,17,19,"a",r={10,20,8},anime="Flotte",amp=1.5}, {-6,12,2,13,10,12,"a+",r={20,10,24},anime="Flotte",amp=1.5}, {9,4,3,11,12,11,"a-",r={12,34,16},anime="Flotte",amp=1.5}, {3,16,3,4,8,4,"b",neon=true,r={10,0,-14},anime="Flotte",amp=1.5}, {-8,2,9,4,5,5,"b",neon=true,r={40,0,10},anime="Flotte",amp=1.5} },
petitePlanete = { {0,0,0,20,20,20,"a",boule=true,anime="Flotte",amp=1.5}, {0,9,0,6,1.6,4,"b",arc={17,16,0,360},plan="h",anime="Flotte",amp=1.5} },
tourSolaire = { {0,0,0,22,8,20,"a"}, {0,8,0,14,18,13,"a+"}, {0,26,0,18,3,17,"b"}, {0,29,0,8,8,8,"c",neon=true}, {0,2,10.2,16,2,0.4,"c",neon=true}, {0,10,6.8,3,14,0.4,"c",neon=true}, {8,29,0,2,12,2,"b",m="x"} },
portail = { {0,16,0,7,3,3,"a",arc={13,14,0,360}}, {0,16,0,5.6,1.4,3.6,"b",neon=true,arc={11,14,0,360}}, {0,0,0,12,3,8,"a-"} },
tourAlien = { {0,0,0,12,10,12,"a",rond=true}, {0,10,0,8,22,8,"a+",rond=true}, {0,32,0,20,4,20,"a",rond=true}, {0,36,0,12,5,12,"b",t=0.3,neon=true}, {0,33,0,20.6,1.2,20.6,"c",neon=true}, {0,14,4.3,2.4,14,0.4,"b",neon=true}, {0,41,0,1,8,1,"c"} },
maisonBonbon = { {0,0,0,22,12,16,"a"}, {0,12,0,26,3,19,"b",n=4,pas={0,3,0},dt={-6.4,0,0}}, {0,24,0,4,4,4,"rouge"}, {0,0,8,5,7,0.8,"c"}, {7,4,8,4,4,0.8,"cyan",m="x"}, {10.4,0,8.4,2,12,2,"blanc",m="x"}, {5,13,9.6,2.4,2.4,0.6,"jaune",m="x"}, {-6,18.6,6,2,2,2,"rose",m="x"} },
tourBriques = { {0,0,0,20,8,16,"a"}, {-2,8,0,16,8,16,"b"}, {1,16,0,14,8,14,"c"}, {0,24,0,10,8,10,"a"}, {2.4,32,2.4,3,1.6,3,"a+",m="xz"}, {7.6,8,4,3,1.6,3,"a+"}, {0,2,8.1,10,4,0.4,"blanc"} },
blocArcade = { {0,0,0,24,20,18,"a"}, {0,20,0,16,16,13,"a"}, {0,20,0,24.6,0.9,18.6,"b",neon=true}, {0,36,0,16.6,0.9,13.6,"c",neon=true}, {11.8,0,8.8,0.9,20,0.9,"b",neon=true,m="x"}, {0,4,9.1,16,1.4,0.4,"c",neon=true,n=3,pas={0,5,0}} },
immeubleInverse = { {0,70,0,26,50,20,"a"}, {0,58,0,18,12,14,"a+"}, {0,48,0,6,10,6,"c"}, {0,74,10.2,20,2.4,0.4,"b",neon=true,n=5,pas={0,7,0}}, {0,61,7.2,13,2,0.4,"b",neon=true} },
tourHorlogeP = { {0,0,0,16,30,16,"a"}, {0,30,0,20,16,18,"a+"}, {0,33,9.2,10,10,0.6,"blanc"}, {0,38,9.6,1.2,4.6,0.6,"noir"}, {1.6,37.6,9.6,4,1.2,0.6,"noir"}, {0,46,0,15,4,14,"b",n=3,pas={0,4,0},dt={-4.6,0,-4.6}}, {0,6,8.2,8,8,1,"b"}, {0,8.6,8.8,3,3,1,"c",neon=true} },
obelisqueOr = { {0,0,0,18,4,18,"a"}, {0,4,0,12,4,12,"a+"}, {0,8,0,7,26,7,"b"}, {0,34,0,5,5,5,"c",neon=true}, {0,14,0,11,1.2,11,"c",neon=true,anime="Flotte",amp=2}, {0,24,0,11,1.2,11,"c",neon=true,anime="Flotte",amp=2} },
-- REPÈRES (un par zone, posé en z = -165 : 130 de large, 60 de profondeur, 130 de haut au plus)
R_mairie = { {0,0,0,84,26,34,"a"}, {0,26,0,88,3,38,"blanc"}, {0,29,0,80,6,30,"b",n=3,pas={0,6,0},dt={-14,0,-7}}, {0,0,17,28,30,8,"a+"}, {0,30,17,32,3,11,"blanc"}, {10,4,21.4,3,24,3,"blanc",m="x"}, {4,4,21.4,3,24,3,"blanc",m="x"}, {0,47,0,18,28,18,"a+"}, {0,75,0,22,3,22,"blanc"}, {0,78,0,17,6,17,"b",n=3,pas={0,6,0},dt={-5,0,-5}}, {0,54,9.2,13,13,0.8,"creme",neon=true}, {0,60,9.8,1.4,6,0.6,"noir"}, {2,59.6,9.8,5,1.4,0.6,"noir"}, {24,6,17.2,6,12,0.6,"c",m="x"}, {36,6,17.2,6,12,0.6,"c",m="x"}, {0,0,24,34,1.4,10,"creme",n=3,pas={0,1.4,-2.4},dt={-3,0,0}} },
R_ferme = { {-14,0,0,56,30,38,"a"}, {-14,30,0,62,8,42,"b",n=4,pas={0,8,0},dt={-15,0,0}}, {-14,0,19.2,20,22,0.8,"blanc"}, {-14,1.4,19.6,17,19,0.8,"a-"}, {-14,1.4,20,2,22,0.6,"blanc",r={0,0,40}}, {-14,1.4,20,2,22,0.6,"blanc",r={0,0,-40}}, {-14,36,21,10,10,0.8,"blanc"}, {-14,37.4,21.4,7,7,0.6,"noir"}, {32,0,-4,20,50,20,"gris",rond=true}, {32,50,-4,16,6,16,"c",rond=true}, {32,56,-4,8,4,8,"c"}, {32,12,-4,20.8,1.6,20.8,"gris-",rond=true,n=3,pas={0,14,0}}, {-56,0,6,16,8,12,"paille"}, {-54,8,6,10,7,10,"paille+"}, {50,0,14,12,7,9,"paille"} },
R_moulinGeant = { {0,0,0,46,14,46,"c",rond=true}, {0,14,0,38,16,38,"a",rond=true,n=4,pas={0,16,0},dt={-5,0,-5}}, {0,78,0,26,8,26,"b",n=3,pas={0,7,0},dt={-7,0,-7}}, {0,12,23,48,2,8,"blanc"}, {0,0,23.4,10,12,0.8,"b"}, {0,74,18,6,6,16,"noir"}, {0,76,27,7,40,1,"blanc",arc={24,4,0,360},anime="Tourne",axe={0,76}}, {0,76,28,2,42,1,"b",arc={24,4,0,360},anime="Tourne",axe={0,76}}, {0,30,18.4,7,8,0.8,"eauClaire",n=2,pas={0,18,-3.6}} },
R_tourFer = { {17,0,17,13,12,13,"b",m="xz"}, {14.5,12,14.5,10,13,10,"a",m="xz"}, {0,25,0,42,4,42,"a+"}, {10.6,29,10.6,8,14,8,"a",m="xz"}, {7.8,43,7.8,6.4,11,6.4,"a",m="xz"}, {0,54,0,25,3.4,25,"a+"}, {0,57.4,0,12,17,12,"a"}, {0,74.4,0,8.4,17,8.4,"a"}, {0,91.4,0,5.4,17,5.4,"a"}, {0,108.4,0,9,3,9,"a+"}, {0,111.4,0,3.6,6,3.6,"a"}, {0,117.4,0,1.4,9,1.4,"c",neon=true}, {0,4,20,8,4,3,"a+",arc={15,7,0,180}}, {0,29,21,40,1.2,0.8,"c",neon=true}, {0,57.4,12.6,24,1.2,0.8,"c",neon=true} },
R_tourHorloge = { {24,0,0,20,72,20,"a"}, {24,72,0,24,22,24,"a+"}, {24,75,12.2,17,17,0.8,"creme",neon=true}, {24,83,12.8,1.6,8,0.6,"noir"}, {27,82.6,12.8,6,1.6,0.6,"noir"}, {24,94,0,26,3,26,"c"}, {24,97,0,20,7,20,"b",n=3,pas={0,7,0},dt={-6,0,-6}}, {24,118,0,2,8,2,"c"}, {24,6,10.2,3,62,0.6,"a-"}, {-26,0,-4,76,30,22,"a"}, {-26,30,-4,78,2,24,"a+"}, {-26,32,-4,72,8,14,"b"}, {-60,0,-4,9,46,26,"a+"}, {-60,46,-4,6,10,16,"b"}, {-26,6,7.4,4,18,0.6,"creme",n=5,pas={-6.4,0,0}}, {6,6,7.4,4,18,0.6,"creme",n=4,pas={-6.4,0,0}} },
R_phare = { {0,0,0,64,8,50,"gris"}, {4,8,-2,44,8,36,"gris+"}, {0,16,0,24,14,24,"a",rond=true,n=5,pas={0,14,0},dt={-2.4,0,-2.4}}, {0,22,0,24.4,7,24.4,"b",rond=true,n=4,pas={0,14,0},dt={-2.4,0,-2.4}}, {0,86,0,24,3,24,"noir",rond=true}, {0,89,0,12,10,12,"c",neon=true}, {0,99,0,17,5,17,"b"}, {0,104,0,9,4,9,"b"}, {0,90,0,90,3,5,"c",neon=true,t=0.65,r={0,28,0}}, {-24,16,8,18,11,12,"blanc"}, {-24,27,8,21,3,15,"b"}, {-24,30,8,13,3,15,"b"}, {0,16,12.4,6,9,0.8,"b"} },
R_cabaneArbre = { {0,0,0,22,60,22,"a",rond=true}, {0,0,0,40,8,14,"a-"}, {0,0,0,14,8,40,"a-"}, {0,58,0,84,20,56,"b"}, {8,78,-4,60,16,44,"b+"}, {-28,48,8,34,18,30,"b-"}, {32,50,4,30,16,30,"b-"}, {0,94,0,30,10,26,"b"}, {0,30,14,40,2.4,30,"bois"}, {0,32.4,16,20,13,16,"bois+"}, {0,45,16,26,3,22,"c"}, {0,48,16,16,3,18,"c+"}, {0,32.4,24.4,5,9,0.6,"boisFonce"}, {7,36,24.4,4,4,0.6,"jaune",neon=true,m="x"}, {0,2,29,6,1,1,"bois+",n=8,pas={0,3.8,0}}, {18,32.4,28,1,5,1,"boisFonce",m="x"} },
R_pic = { {0,0,0,130,20,60,"a"}, {-4,20,-2,100,18,50,"a+"}, {-2,38,-4,74,18,40,"a"}, {2,56,-4,52,16,32,"b"}, {0,72,-4,36,16,24,"b"}, {4,88,-5,22,14,16,"b"}, {7,102,-5,11,12,9,"b"}, {-30,38,16,14,8,8,"b"}, {24,38,14,12,14,8,"b"}, {-6,48,14.6,8,8,4,"b"}, {-44,20,20,24,8,14,"c"}, {44,20,18,20,8,14,"c"} },
R_campanile = { {-34,0,0,20,76,20,"a"}, {-34,76,0,24,3,24,"blanc"}, {-34,79,0,17,14,17,"blanc"}, {-34,82,0,18,9,10,"noir"}, {-34,93,0,20,3,20,"a+"}, {-34,96,0,16,7,16,"b",n=3,pas={0,7,0},dt={-5,0,-5}}, {-34,117,0,3,4,3,"orPur",neon=true}, {24,0,0,66,28,34,"creme"}, {24,28,0,70,2.4,38,"blanc"}, {24,30.4,0,28,9,28,"creme",rond=true}, {24,39.4,0,26,8,26,"c",rond=true}, {24,47.4,0,18,6,18,"c",rond=true}, {24,53.4,0,3,7,3,"orPur"}, {24,30.4,0,14,9,14,"c",n=2,pas={-22,0,8}}, {46,30.4,8,14,9,14,"c"}, {24,2,17.2,9,17,0.6,"b"}, {8,2,17.2,7,13,0.6,"b",n=2,pas={-10,0,0}}, {40,2,17.2,7,13,0.6,"b",n=2,pas={10,0,0}} },
R_chateau = { {0,0,0,96,28,16,"a"}, {4,28,7,5,5,2.4,"a+",n=5,pas={9,0,0},m="x"}, {48,0,2,22,48,22,"a+",rond=true,m="x"}, {48,48,2,26,4,26,"a",rond=true,m="x"}, {48,52,2,20,8,20,"b",n=3,pas={0,8,0},dt={-6,0,-6},m="x"}, {0,0,-16,46,58,28,"a+"}, {0,58,-16,50,4,32,"a"}, {17,62,-16,12,18,12,"a+",m="x"}, {17,80,-16,14,8,14,"b",n=3,pas={0,7,0},dt={-4.4,0,-4.4},m="x"}, {0,62,-16,20,34,18,"a"}, {0,96,-16,24,8,22,"b",n=3,pas={0,8,0},dt={-7.4,0,-7}}, {0,0,8.4,20,24,2,"a-"}, {0,0,9.6,15,20,1,"boisFonce"}, {24,8,8.4,9,16,0.6,"c",m="x"}, {0,40,-1.6,5,10,0.6,"jaune",neon=true}, {12,40,-1.6,5,10,0.6,"jaune",neon=true,m="x"} },
R_villageBlanc = { {0,0,0,124,14,56,"c"}, {4,14,-6,98,14,42,"c+"}, {8,28,-12,66,14,28,"c"}, {-44,14,16,22,13,16,"a"}, {-16,14,17,20,10,15,"a"}, {14,14,17,22,14,15,"a"}, {42,14,14,20,11,14,"a"}, {-30,28,4,22,12,16,"a"}, {26,28,2,24,11,16,"a"}, {-44,27,16,16,7,14,"b",rond=true}, {42,25,14,14,6,13,"b",rond=true}, {6,42,-12,34,20,24,"a"}, {6,62,-12,28,8,24,"b",rond=true}, {6,70,-12,18,7,16,"b",rond=true}, {6,77,-12,2,9,2,"a"}, {6,81,-12,7,2,2,"a"}, {-20,42,-12,8,28,8,"a"}, {-20,60,-7.8,4,6,0.6,"b"}, {14,14,24.8,5,8,0.6,"b"}, {-44,14,24.4,5,8,0.6,"b"}, {6,42,0.4,6,11,0.6,"b"}, {0,0,29,16,1.8,4,"a",n=7,pas={0,2,-1.6}} },
R_pyramide = { {8,0,-4,108,11,60,"a",n=9,pas={0,11,0},dt={-11.4,0,-6}}, {8,99,-4,7,7,6,"b",neon=true}, {-34,0,22,14,9,34,"a-"}, {-34,9,14,11,7,18,"a"}, {-34,9,30,11,13,10,"a+"}, {-34,10,30,17,11,7,"b"}, {-34,12,30,17.4,2,7.4,"c",n=3,pas={0,3.4,0}}, {-34,22,30,12,2,9,"b"}, {-31.6,17,35.2,2,2,0.6,"noir"}, {-36.4,17,35.2,2,2,0.6,"noir"}, {-29.6,0,42,3.4,3.4,14,"a+"}, {-38.4,0,42,3.4,3.4,14,"a+"} },
R_gratteCiel = { {0,0,0,50,26,44,"a"}, {0,26,0,40,36,34,"a+"}, {0,62,0,30,26,26,"a"}, {0,88,0,20,14,18,"a+"}, {0,102,0,11,10,11,"a"}, {0,112,0,2.4,18,2.4,"c",neon=true}, {0,8,22.2,42,2.6,0.6,"b",neon=true,n=3,pas={0,6,0}}, {0,32,17.2,32,2.6,0.6,"b",neon=true,n=5,pas={0,6,0}}, {0,66,13.2,23,2.6,0.6,"b",neon=true,n=4,pas={0,5.6,0}}, {-46,0,-8,34,64,30,"a-"}, {-46,8,7.2,26,2.6,0.6,"b",neon=true,n=6,pas={0,9,0}}, {46,0,-8,34,50,30,"c-"}, {46,8,7.2,26,2.6,0.6,"b",neon=true,n=5,pas={0,8,0}}, {46,50,-8,22,12,20,"c-"} },
R_arcRoche = { {-44,0,0,40,26,40,"a"}, {-42,26,0,32,24,32,"a+"}, {-38,50,0,28,18,28,"b"}, {44,0,0,38,30,40,"a"}, {42,30,0,30,22,32,"b"}, {36,52,0,28,16,28,"a+"}, {-16,66,0,38,14,24,"a"}, {16,68,0,34,13,24,"b"}, {0,79,0,84,6,28,"a-"}, {-50,68,0,26,6,30,"a-"}, {0,0,-16,30,16,14,"bois"}, {0,16,-10,30,9,1.6,"bois+"}, {0,18,-9,20,5,0.6,"creme"}, {0,0,-8.8,6,9,0.6,"boisFonce"}, {9,4,-8.8,5,6,0.6,"jaune",neon=true,m="x"} },
R_pagode = { {0,0,0,64,5,52,"gris"}, {0,5,0,50,4,42,"gris+"}, {0,9,0,34,11,30,"creme",n=5,pas={0,18,0},dt={-4.6,0,-4}}, {0,20,0,54,2.4,44,"b",n=5,pas={0,18,0},dt={-6,0,-5}}, {0,22.4,0,44,2.4,36,"b-",n=5,pas={0,18,0},dt={-6,0,-5}}, {0,24.8,0,36,2.2,30,"b",n=5,pas={0,18,0},dt={-5,0,-4.4}}, {0,99,0,3,18,3,"c"}, {0,103,0,6,1.6,6,"c",n=3,pas={0,4,0},dt={-1,0,-1}}, {15,9,15.4,2,11,1,"a",m="x"}, {5,9,15.4,2,11,1,"a",m="x"}, {0,0,27,16,1.6,4,"gris-",n=5,pas={0,1.8,-2}} },
R_templeMaya = { {0,0,0,96,13,60,"a",n=5,pas={0,13,-1.6},dt={-14,0,-9}}, {0,12,1,97,1.6,61,"b",n=4,pas={0,13,-1.6},dt={-14,0,-9}}, {0,65,-8,32,15,20,"a+"}, {0,80,-8,38,4,24,"a-"}, {0,84,-8,24,8,14,"a"}, {0,65,2.4,8,11,0.6,"noir"}, {0,84,-0.6,8,7,1,"c",neon=true}, {0,0,34,20,5.4,6,"a+",n=12,pas={0,5.4,-2.8}}, {13,0,30,5,8,5,"c",m="x",n=2,pas={0,26,-13}}, {-34,26,16,8,5,8,"b"}, {36,13,20,10,5,8,"b"} },
R_baobab = { {0,0,0,32,54,28,"a",rond=true}, {0,0,0,50,8,18,"a-"}, {0,0,0,18,8,46,"a-"}, {0,50,0,92,8,12,"a"}, {0,50,0,12,8,52,"a"}, {-44,56,0,40,13,34,"b"}, {44,56,0,40,13,34,"b"}, {0,58,0,54,18,48,"b+"}, {-22,72,-4,38,11,32,"b"}, {24,74,2,36,10,30,"b-"}, {30,48,10,8,9,8,"c",m="x",anime="Flotte",amp=0.5}, {0,12,14.4,9,14,0.8,"noir"}, {56,0,14,10,4,8,"b-",m="x"} },
R_muraille = { {0,0,0,130,34,20,"a"}, {0,34,8.4,130,4,3,"a+"}, {4,38,8.4,5,4.4,3,"a+",n=8,pas={8,0,0},m="x"}, {0,0,2,46,46,34,"a+"}, {0,46,2,50,3,38,"a"}, {0,49,2,36,15,24,"b"}, {0,64,2,56,3,42,"c"}, {0,67,2,44,3,32,"c-"}, {0,70,2,24,11,16,"b"}, {0,81,2,42,3,30,"c"}, {0,84,2,30,4,18,"c-"}, {0,88,2,18,3,6,"orPur"}, {0,0,19.2,17,26,0.8,"noir"}, {0,30,19.4,24,7,0.8,"b"}, {13,49,14.4,2.4,15,1,"orPur",m="x"}, {16,50,22,5,7,5,"rouge",neon=true,m="x",anime="Flotte",amp=0.4} },
R_palaisMarbre = { {0,0,0,120,7,58,"a-"}, {0,7,0,62,34,40,"a"}, {0,41,0,66,3,44,"a+"}, {0,44,0,32,9,32,"a",rond=true}, {0,53,0,38,14,38,"b",rond=true}, {0,67,0,30,9,30,"b",rond=true}, {0,76,0,16,7,16,"b",rond=true}, {0,83,0,3,13,3,"c",neon=true}, {22,44,6,13,7,13,"a",m="x"}, {22,51,6,15,7,15,"b",m="x"}, {22,58,6,7,5,7,"b",m="x"}, {0,7,20.2,22,30,1.6,"a+"}, {0,7,21.2,14,23,0.8,"c-"}, {21,9,20.2,10,12,0.8,"c-",m="x",n=2,pas={0,15,0}}, {52,7,16,8,56,8,"a",m="xz"}, {52,40,16,11,2,11,"a+",m="xz"}, {52,63,16,10,6,10,"b",m="xz"} },
R_coupoles = { {0,0,0,86,12,50,"creme"}, {0,12,0,60,20,40,"a"}, {0,32,0,24,28,24,"a+"}, {0,60,0,18,9,18,"c",n=3,pas={0,9,0},dt={-5,0,-5}}, {0,87,0,10,6,10,"orPur"}, {0,93,0,2,9,2,"orPur"}, {30,12,8,15,34,15,"a",m="x"}, {30,46,8,20,6,20,"b",rond=true,m="x"}, {30,52,8,20,5,20,"blanc",rond=true,m="x"}, {30,57,8,13,6,13,"b",rond=true,m="x"}, {30,63,8,2,7,2,"orPur",m="x"}, {13,12,20,12,24,12,"creme",m="x"}, {13,36,20,16,6,16,"c",rond=true,m="x"}, {13,42,20,11,6,11,"jaune",rond=true,m="x"}, {13,48,20,2,6,2,"orPur",m="x"}, {0,0,25.4,14,18,1.4,"b"} },
R_palaisGlace = { {0,0,0,92,20,44,"a"}, {0,20,-4,64,24,34,"a+"}, {40,0,8,18,54,18,"b",m="x"}, {40,54,8,12,18,12,"blanc",m="x"}, {40,72,8,5,14,5,"c",neon=true,m="x"}, {0,44,-6,26,32,22,"b"}, {0,76,-6,17,20,14,"blanc"}, {0,96,-6,8,18,7,"c",neon=true}, {20,44,-4,10,24,10,"blanc",m="x"}, {0,0,22.4,20,22,1.4,"blanc"}, {0,0,23.2,14,17,0.8,"c",neon=true}, {24,6,22.4,6,10,0.6,"c",neon=true,m="x"}, {58,0,14,12,24,12,"a+",m="x",r={0,20,0}} },
R_volcan = { {0,0,0,130,18,60,"a"}, {0,18,-2,104,18,52,"a+"}, {0,36,-3,80,18,44,"a"}, {0,54,-4,58,16,36,"a+"}, {0,70,-4,42,12,28,"a"}, {0,82,-4,30,1.4,18,"b",neon=true}, {0,83,-4,9,16,9,"b",neon=true,anime="Flotte",amp=2}, {0,97,-4,5,12,5,"c",neon=true,anime="Flotte",amp=3}, {-6,70,10.4,9,12.4,1.4,"b",neon=true}, {-8,54,14.6,11,16.4,1.4,"b",neon=true}, {-4,36,19.6,13,18.4,1.4,"b",neon=true}, {-10,18,24.6,16,18.4,1.4,"b",neon=true}, {-6,0,30.6,22,18.4,1.4,"b",neon=true}, {20,54,14.6,6,16.4,1.4,"c",neon=true}, {24,36,19.6,8,18.4,1.4,"c",neon=true}, {8,104,-8,40,12,26,"gris",anime="Nuage"}, {-14,114,-8,30,10,22,"gris+",anime="Nuage"} },
R_tourTokyo = { {16,0,12,10,20,10,"a",m="xz"}, {12,20,9,8,18,8,"a+",m="xz"}, {0,38,0,38,5,30,"blanc"}, {7,43,6,7,20,7,"a",m="xz"}, {0,63,0,24,6,22,"blanc"}, {0,65,0,24.6,2,22.6,"b",neon=true}, {0,69,0,9,16,9,"a"}, {0,85,0,6,14,6,"blanc"}, {0,99,0,3,20,3,"a",neon=true}, {0,40,15.4,38,1.6,0.8,"b",neon=true}, {-46,0,-6,36,54,30,"noir"}, {-46,8,9.4,28,18,0.8,"c",neon=true}, {-46,30,9.4,28,4,0.8,"b",neon=true,n=3,pas={0,7,0}}, {46,0,-6,36,66,30,"noir"}, {38,10,9.4,8,46,1,"b",neon=true}, {52,10,9.4,16,3,0.8,"c",neon=true,n=6,pas={0,8,0}} },
R_grandeRoue = { {0,62,0,16,3,3,"a",arc={50,20,0,360},anime="Tourne",axe={0,62}}, {0,62,0,1.6,48,1.6,"blanc",arc={25,10,0,360},anime="Tourne",axe={0,62}}, {0,62,0,9,8,8,"b",neon=true,arc={50,10,18,378},anime="Tourne",axe={0,62}}, {0,57,0,10,10,8,"c",neon=true}, {15,0,-6,4,64,4,"a-",m="x",r={0,0,0}}, {0,58,-6,34,5,5,"a-"}, {0,0,0,70,5,30,"c"}, {0,5,15.4,64,3,1,"jaune",neon=true}, {-46,0,8,22,12,18,"blanc"}, {-46,12,8,26,4,22,"a",n=3,pas={0,4,0},dt={-8,0,-7}}, {46,0,8,22,12,18,"blanc"}, {46,12,8,26,4,22,"b",n=3,pas={0,4,0},dt={-8,0,-7}} },
R_galion = { {0,4,0,94,12,26,"a",r={0,0,-7}}, {0,16,0,100,8,30,"a+",r={0,0,-7}}, {-40,22,0,30,16,28,"a",r={0,0,-7}}, {-40,38,0,34,3,31,"b",r={0,0,-7}}, {-14,22,0,4,64,4,"a-",r={0,0,-10}}, {22,14,0,4,56,4,"a-",r={0,0,-10}}, {-10,46,3,34,24,1.2,"c",r={0,0,-10}}, {-6,74,3,24,12,1.2,"c",r={0,0,-10}}, {26,40,3,28,20,1.2,"c",r={0,0,-10}}, {58,8,0,30,4,4,"a-",r={0,0,14}}, {-40,26,14.6,5,6,0.8,"jaune",neon=true,n=2,pas={11,-1.2,0}}, {0,8,13.6,6,6,0.8,"noir",n=4,pas={12,-1.4,0}}, {-30,0,22,18,10,14,"sable"}, {40,0,20,22,7,16,"sable"}, {14,0,26,11,7,8,"bois"}, {14,7,26,10,3,7,"orPur",neon=true} },
R_grotte = { {0,0,0,40,14,34,"a"}, {0,8,0,18,92,18,"b",neon=true,t=0.12,r={4,20,3}}, {-18,4,4,13,62,13,"b+",neon=true,t=0.12,r={0,30,18}}, {19,4,2,13,54,13,"c",neon=true,t=0.12,r={0,10,-20}}, {-34,2,8,9,34,9,"c",neon=true,t=0.12,r={0,40,30}}, {34,2,8,9,30,9,"b",neon=true,t=0.12,r={0,20,-32}}, {8,2,16,8,30,8,"b+",neon=true,t=0.12,r={16,0,-8}}, {-54,0,0,22,70,44,"a-"}, {54,0,0,22,78,44,"a-"}, {0,112,0,130,16,50,"a-"}, {-54,70,0,34,44,46,"a"}, {54,78,0,34,36,46,"a"}, {-30,94,6,8,20,8,"a+"}, {26,90,8,9,24,9,"a+"}, {38,102,14,5,12,5,"a"} },
R_ballonGeant = { {0,42,0,34,8,34,"a",rond=true,anime="Flotte",amp=2}, {0,50,0,52,12,52,"b",rond=true,anime="Flotte",amp=2}, {0,62,0,60,12,60,"a",rond=true,anime="Flotte",amp=2}, {0,74,0,60,12,60,"c",rond=true,anime="Flotte",amp=2}, {0,86,0,52,12,52,"a",rond=true,anime="Flotte",amp=2}, {0,98,0,36,9,36,"b",rond=true,anime="Flotte",amp=2}, {0,107,0,16,5,16,"a",anime="Flotte",amp=2}, {0,10,0,19,11,19,"bois",anime="Flotte",amp=2}, {0,20,0,22,2.4,22,"boisFonce",anime="Flotte",amp=2}, {9,22,9,1,21,1,"boisFonce",m="xz",anime="Flotte",amp=2}, {0,30,0,6,8,6,"orange",neon=true,anime="Flotte",amp=2}, {10.4,6,0,4,7,5,"sable",m="x",anime="Flotte",amp=2} },
R_ileCascade = { {0,46,0,96,10,56,"a"}, {0,32,0,76,14,46,"b"}, {4,18,0,50,14,34,"b-"}, {2,4,0,26,14,20,"b"}, {0,-6,0,10,10,9,"b-"}, {-18,56,-8,40,16,30,"b"}, {-18,72,-8,42,4,32,"a"}, {-24,76,-10,7,20,7,"bois"}, {-24,92,-10,32,16,28,"c"}, {-20,108,-10,18,8,16,"c+"}, {-10,56,8.4,12,18,2,"eau"}, {-10,56,20,12,0.8,24,"eau"}, {-10,0,29,12,56,2,"eau",t=0.1}, {-14,0,30.4,2,56,0.6,"eauClaire"}, {-7,6,30.4,2,50,0.6,"eauClaire"}, {28,56,0,20,12,16,"creme"}, {28,68,0,25,4,20,"rouge",n=3,pas={0,4,0},dt={-7,0,0}}, {28,56,8.2,4,7,0.6,"bois"} },
R_palaisNuages = { {0,0,0,126,12,60,"blanc"}, {-44,12,10,34,10,30,"blanc"}, {46,12,8,32,9,30,"blanc"}, {0,12,0,74,4,46,"a"}, {0,16,0,68,3,42,"b"}, {30,19,16,5,34,5,"a",m="xz"}, {18,19,16,5,34,5,"a",m="x"}, {7,19,16,5,34,5,"a",m="x"}, {0,19,-4,48,34,22,"a-"}, {0,53,0,76,4,48,"b"}, {0,57,0,64,6,42,"a",n=3,pas={0,6,0},dt={-19,0,0}}, {0,75,0,14,12,14,"b",rond=true}, {0,87,0,9,9,9,"c",neon=true}, {0,19,7.4,14,24,1,"c",neon=true}, {0,8,30,28,2,5,"a",n=5,pas={0,2,-2.4}} },
R_arcEnCiel = { {0,0,0,17,7,16,"rouge",arc={70,16,0,180}}, {0,0,0,15.4,7,16,"orange",arc={63,16,0,180}}, {0,0,0,13.8,7,16,"jaune",arc={56,16,0,180}}, {0,0,0,12.2,7,16,"feuilleClaire",arc={49,16,0,180}}, {0,0,0,10.6,7,16,"bleu",arc={42,14,0,180}}, {0,0,0,9.6,7,16,"violet",arc={35,12,0,180}}, {52,-4,4,48,16,36,"blanc",m="x"}, {46,12,6,30,10,24,"blanc",m="x"}, {0,0,0,16,12,14,"noir"}, {0,12,0,19,3,17,"noir"}, {0,14,0,14,5,12,"orPur",neon=true} },
R_citadelleOrage = { {0,0,0,80,16,46,"a"}, {0,16,0,30,54,26,"a+"}, {0,70,0,38,6,34,"a"}, {0,76,0,8,14,8,"a+"}, {0,90,0,14,14,14,"b",neon=true,boule=true}, {30,16,4,15,34,15,"a+",m="x"}, {30,50,4,5,12,5,"a",m="x"}, {30,62,4,9,9,9,"b",neon=true,m="x"}, {8,98,0,16,2.4,2.4,"b",neon=true,m="x",r={0,0,-30}}, {19,88,0,14,2.4,2.4,"b",neon=true,m="x",r={0,0,-75}}, {25,76,2,12,2.4,2.4,"b",neon=true,m="x",r={0,0,-40}}, {0,0,23.4,16,20,1,"noir"}, {0,30,13.4,6,24,0.8,"b",neon=true}, {0,112,-6,100,14,40,"c"}, {-14,126,-6,60,9,30,"c+"} },
R_grandDirigeable = { {0,52,0,104,30,30,"a",anime="Flotte",amp=1.5}, {0,48,0,84,38,24,"a+",anime="Flotte",amp=1.5}, {0,55,0,84,24,38,"a+",anime="Flotte",amp=1.5}, {0,58,0,122,18,18,"a",anime="Flotte",amp=1.5}, {24,47,0,4,40,40,"b",m="x",anime="Flotte",amp=1.5}, {0,30,0,46,13,16,"bois",anime="Flotte",amp=1.5}, {0,28,0,50,3,19,"b",anime="Flotte",amp=1.5}, {0,35,8.2,40,4,0.8,"jaune",neon=true,anime="Flotte",amp=1.5}, {17,42,0,2,9,2,"boisFonce",m="x",anime="Flotte",amp=1.5}, {-56,44,0,16,46,3,"b",anime="Flotte",amp=1.5}, {-56,65,0,16,3,44,"b",anime="Flotte",amp=1.5}, {0,0,-4,60,6,34,"gris-"}, {-22,6,-4,8,18,8,"gris"}, {22,6,-4,8,18,8,"gris"} },
R_aurore = { {0,0,0,130,16,50,"a"}, {-34,16,0,46,26,34,"a+"}, {-32,42,0,26,20,22,"blanc"}, {30,16,-2,56,34,36,"a+"}, {32,50,-2,34,20,24,"blanc"}, {34,70,-2,14,14,12,"blanc"}, {-84,60,-26,21,66,1.4,"b",neon=true,t=0.3,n=5,pas={21,5,3},anime="Flotte",amp=2}, {21,80,-14,21,62,1.4,"b+",neon=true,t=0.35,n=4,pas={21,-5,-4},anime="Flotte",amp=2}, {-90,100,-32,24,44,1.4,"c",neon=true,t=0.4,n=8,pas={24,3,2},anime="Flotte",amp=3} },
R_pasDeTir = { {0,0,0,90,6,56,"gris"}, {0,6,0,26,5,26,"noir"}, {0,11,0,20,52,20,"a",rond=true}, {0,63,0,16,18,16,"a",rond=true}, {0,81,0,12,10,12,"b",rond=true}, {0,91,0,7,8,7,"b"}, {0,99,0,2,8,2,"b"}, {0,30,0,20.6,4,20.6,"b",rond=true}, {15,11,0,9,34,9,"b",m="x"}, {15,45,0,6,8,6,"a",m="x"}, {0,66,8.4,6,6,0.8,"c",neon=true}, {0,6,0,14,5,14,"orange",neon=true}, {-34,6,-6,12,84,12,"gris-"}, {-34,12,0.4,14,2,1,"b",n=7,pas={0,11,0}}, {-20,56,-4,18,4,5,"gris"}, {-20,76,-4,18,4,5,"gris"}, {36,6,6,18,14,16,"blanc"}, {36,12,14.4,14,4,0.6,"c",neon=true} },
R_station = { {0,60,0,17,9,12,"a",arc={46,18,0,360}}, {0,60,6.4,15,2.4,0.8,"b",neon=true,arc={46,18,0,360}}, {0,60,0,5,40,5,"a-",arc={24,4,45,405}}, {0,46,0,26,28,34,"a+",rond=true}, {0,52,17.4,14,16,1,"b",neon=true}, {58,58,0,20,3,3,"gris",m="x"}, {0,0,0,40,5,30,"a-"}, {0,5,0,8,12,8,"gris"} },
R_moduleLune = { {0,18,0,34,14,34,"orPur",rond=true}, {0,32,0,26,18,24,"a"}, {0,50,0,14,5,14,"a+"}, {0,55,0,2,10,2,"gris"}, {0,64,0,10,1.4,10,"blanc"}, {17,2,17,4,20,4,"gris-",m="xz",r={0,45,0}}, {19,0,19,10,2.4,10,"gris",m="xz"}, {0,36,12.4,12,10,0.8,"c",neon=true}, {0,8,0,14,10,14,"noir"}, {0,2,20,8,1,1,"gris",n=5,pas={0,3.4,-0.6}}, {42,0,8,1.4,36,1.4,"blanc"}, {51,24,8,17,11,0.8,"b"}, {51,28,8.6,8,4,0.6,"c"}, {-44,0,6,26,7,22,"b-"}, {-44,7,6,18,5,15,"b-"} },
R_baseMars = { {0,0,0,54,9,46,"a",rond=true}, {0,9,0,48,18,44,"b",t=0.4,rond=true}, {0,27,0,36,12,32,"b",t=0.4,rond=true}, {0,39,0,18,6,16,"b",t=0.4}, {0,9,0,5,18,5,"bois"}, {0,24,0,20,11,18,"feuille"}, {46,0,4,28,8,28,"a",rond=true,m="x"}, {46,8,4,24,11,24,"b",t=0.4,rond=true,m="x"}, {46,19,4,13,5,13,"b",t=0.4,m="x"}, {30,1,4,16,8,8,"a-",m="x"}, {0,0,25,14,13,10,"a+"}, {0,1,30.2,9,10,0.6,"c",neon=true}, {0,45,0,2,36,2,"a"}, {0,81,0,5,5,5,"c",neon=true}, {46,8,4,9,7,9,"feuille",m="x"} },
R_foreuse = { {0,20,0,64,40,50,"a",r={8,20,6}}, {-26,30,4,34,34,34,"a+",r={24,10,20}}, {28,14,6,34,30,32,"a-",r={12,34,-14}}, {0,58,0,24,10,24,"gris",rond=true}, {0,68,0,16,30,16,"b",rond=true}, {0,98,0,26,5,26,"gris-",rond=true}, {0,103,0,3,14,3,"b"}, {0,74,8.4,6,18,0.8,"c",neon=true}, {16,60,0,4,26,4,"jaune",m="x",r={0,0,24}}, {-20,34,24,8,14,8,"c",neon=true,r={30,0,20}}, {22,28,24,7,12,7,"c",neon=true,r={30,0,-20}}, {4,14,26,6,10,6,"c",neon=true,r={50,0,10}} },
R_saturne = { {0,30,0,66,66,58,"a",boule=true}, {0,56,0,58,7,59,"b"}, {0,68,0,56,5,58,"a+"}, {0,63,0,17,2,9,"c",arc={48,20,0,360},plan="h"}, {0,63,0,21,1.4,7,"b+",arc={58,20,0,360},plan="h"}, {0,0,0,40,6,30,"c-"}, {0,6,0,12,26,12,"c"} },
R_forgeSolaire = { {0,38,0,46,46,46,"b",neon=true,boule=true}, {0,61,0,15,7,9,"a",arc={42,18,0,360}}, {0,61,5,12,2,1,"c",neon=true,arc={42,18,0,360}}, {48,0,0,16,54,18,"a",m="x"}, {48,54,0,20,18,22,"a+",m="x"}, {48,8,9.4,7,40,0.8,"c",neon=true,m="x"}, {0,0,0,112,8,40,"a-"}, {0,8,0,30,8,24,"a"}, {0,8,12.4,20,5,0.8,"b",neon=true} },
R_porteNebuleuse = { {0,58,0,18,10,12,"a",arc={50,18,0,360}}, {0,58,0,14,3,13,"b",neon=true,arc={43,18,0,360}}, {0,58,-4,12,12,1,"c",neon=true,t=0.35,arc={34,16,0,360}}, {0,58,-6,10,12,1,"b",neon=true,t=0.45,arc={22,12,0,360}}, {0,48,-8,20,20,1,"blanc",neon=true,t=0.2,r={0,0,45}}, {0,0,0,64,8,30,"a-"}, {38,8,0,12,14,14,"a+",m="x"}, {0,102,0,12,16,14,"c",neon=true,r={0,0,45}} },
R_comete = { {0,26,0,58,52,46,"a",r={18,24,12}}, {-18,18,8,34,34,34,"a+",r={30,10,30}}, {18,40,10,30,28,28,"blanc",r={12,36,16}}, {30,66,-6,46,16,16,"b",neon=true,t=0.25,r={0,0,32}}, {48,80,-8,54,10,10,"b+",neon=true,t=0.4,r={0,0,32}}, {24,82,-8,50,8,8,"c",neon=true,t=0.4,r={0,0,32}}, {-12,58,18,8,16,8,"b",neon=true,r={20,0,20}}, {10,34,28,8,14,8,"c",neon=true,r={50,0,-10}}, {-30,30,22,7,12,7,"b",neon=true,r={50,0,30}}, {0,0,0,44,10,30,"a-"}, {-30,0,10,20,18,14,"a"}, {32,0,8,18,14,14,"a"} },
R_trouNoir = { {0,34,0,54,54,54,"noir",boule=true}, {0,61,0,15,3.4,11,"a",neon=true,arc={42,18,0,360},plan="h"}, {0,61,0,18,2,9,"b",neon=true,t=0.15,arc={53,18,0,360},plan="h"}, {0,61,0,21,1.2,8,"c",neon=true,t=0.35,arc={62,18,0,360},plan="h"}, {0,61,-6,12,3.4,3,"a",neon=true,arc={32,18,0,360}}, {0,61,-8,13,2,2,"b",neon=true,t=0.3,arc={36,18,0,360}}, {0,0,0,40,5,26,"sol"}, {17,5,8,5,20,5,"mur",m="x"}, {17,25,8,6,3,6,"a",neon=true,m="x"} },
R_vaisseauMere = { {0,62,0,120,8,60,"a",rond=true,anime="Flotte",amp=2}, {0,70,0,84,9,44,"a+",rond=true,anime="Flotte",amp=2}, {0,79,0,44,14,34,"b",t=0.3,neon=true,rond=true,anime="Flotte",amp=2}, {0,56,0,58,6,34,"a-",rond=true,anime="Flotte",amp=2}, {0,54,0,30,3,20,"c",neon=true,rond=true,anime="Flotte",amp=2}, {0,65,30.4,6,2.6,1,"c",neon=true,n=1,anime="Flotte",amp=2}, {12,65,30.4,6,2.6,1,"c",neon=true,n=2,pas={11,0,0},m="x",anime="Flotte",amp=2}, {0,0,0,22,54,16,"c",neon=true,t=0.7}, {0,0,0,40,4,34,"a-",rond=true}, {42,0,6,14,34,14,"a",rond=true,m="x"}, {42,34,6,20,5,20,"a+",rond=true,m="x"}, {42,39,6,12,7,12,"b",neon=true,t=0.3,m="x"} },
R_gateau = { {0,0,0,96,6,58,"blanc",rond=true}, {0,6,0,78,22,50,"a",rond=true}, {0,28,0,82,5,53,"b",rond=true}, {0,33,0,54,20,40,"c",rond=true}, {0,53,0,58,5,43,"b",rond=true}, {0,58,0,32,18,28,"a",rond=true}, {0,76,0,35,4,31,"b",rond=true}, {0,80,0,4,16,4,"blanc"}, {11,80,0,3,12,3,"cyan",m="x"}, {0,96,0,4,7,4,"jaune",neon=true}, {11,92,0,3,5,3,"jaune",neon=true,m="x"}, {8,21,25.6,6,8,2,"b",m="x",n=2,pas={15,2,0}}, {8,47,20.6,5,7,2,"b",m="x"}, {28,33,14,7,7,7,"rouge",m="x"}, {15,12,25.6,4,4,1,"jaune",m="x"} },
R_robotJouet = { {13,0,2,17,9,24,"b",m="x"}, {13,9,0,11,17,12,"gris",m="x"}, {0,26,0,48,36,28,"a"}, {0,32,14.4,28,18,1,"c"}, {-7,40,15.2,5,5,1,"rouge",neon=true,n=3,pas={7,0,0}}, {0,34,15.2,20,3,1,"jaune",neon=true}, {31,34,0,13,24,13,"gris",m="x"}, {31,22,4,16,13,17,"b",m="x"}, {0,62,0,18,4,14,"gris"}, {0,66,0,40,28,28,"a+"}, {9.6,76,14.4,10,10,1,"c",neon=true,m="x"}, {9.6,79,15,4,4,1,"noir",m="x"}, {0,69,14.4,20,4,1,"noir"}, {0,94,0,3,10,3,"gris"}, {0,104,0,7,7,7,"rouge",neon=true}, {22,76,0,5,10,10,"b",m="x"}, {-52,0,6,18,18,18,"jaune",r={0,14,0}}, {52,0,6,20,12,18,"rouge"}, {52,12,6,14,12,14,"bleu"} },
R_arcade = { {0,0,0,66,54,46,"a"}, {0,54,-8,66,46,30,"a"}, {0,100,-2,72,16,42,"b",neon=true}, {0,103,19.4,56,10,1,"noir"}, {-20,105,20,6,6,1,"c",neon=true,n=5,pas={10,0,0}}, {0,56,7.4,54,42,1,"noir"}, {-16,62,8,6,6,1,"c",neon=true,n=3,pas={16,0,0}}, {-22,82,8,6,6,1,"b",neon=true,n=4,pas={14.6,0,0}}, {0,70,8,8,8,1,"jaune",neon=true}, {0,46,24,66,6,18,"a+"}, {-18,52,26,3,9,3,"gris"}, {-18,60,26,7,7,7,"rouge",neon=true}, {6,52,26,6,2.4,6,"c",neon=true,n=3,pas={9,0,0}}, {33.6,0,0,1.6,100,30,"c",neon=true,m="x"}, {0,8,23.4,44,3,1,"b",neon=true,n=3,pas={0,10,0}} },
R_villeInversee = { {0,118,0,130,10,58,"sol"}, {0,64,0,30,54,26,"a"}, {0,46,0,20,18,18,"a+"}, {0,30,0,9,16,9,"a"}, {0,22,0,2,8,2,"c",neon=true}, {0,68,13.4,22,3,0.8,"b",neon=true,n=6,pas={0,8,0}}, {-38,78,2,28,40,24,"a-"}, {-38,82,14.4,20,3,0.8,"c",neon=true,n=4,pas={0,8,0}}, {-38,66,2,16,12,14,"a"}, {38,72,2,28,46,24,"c-"}, {38,76,14.4,20,3,0.8,"b",neon=true,n=5,pas={0,8,0}}, {38,58,2,14,14,12,"c-"}, {60,94,4,14,24,18,"a+",m="x"}, {0,0,0,44,6,34,"a-"}, {0,6,0,16,2,16,"b",neon=true} },
R_horlogeTemps = { {0,60,-2,18,10,8,"a",arc={50,18,0,360}}, {0,18,-3,84,84,2,"b"}, {0,60,1,4,10,2,"c",neon=true,arc={40,12,0,360}}, {0,60,3,5,34,2,"noir",arc={16,1,90,90}}, {0,60,3.6,5,26,2,"noir",arc={12,1,20,20}}, {0,55,4,10,10,3,"a+"}, {-50,20,8,22,22,4,"a-"}, {-50,31,8,6,7,4,"a-",arc={14,8,0,360}}, {52,22,8,18,18,4,"a+"}, {52,31,8,5,6,4,"a+",arc={11.6,8,0,360}}, {0,0,0,100,8,40,"a-"} },
R_oeufOriginel = { {0,0,0,96,5,56,"a-",rond=true}, {0,5,0,68,5,48,"b"}, {0,10,0,28,6,28,"a",rond=true}, {0,16,0,42,8,42,"a",rond=true}, {0,24,0,52,10,52,"a",rond=true}, {0,34,0,58,9,58,"b",rond=true}, {0,43,0,59,12,59,"a",rond=true}, {0,55,0,55,11,55,"a",rond=true}, {0,66,0,49,8,49,"b",rond=true}, {0,74,0,41,9,41,"a",rond=true}, {0,83,0,31,8,31,"a",rond=true}, {0,91,0,19,6,19,"a",rond=true}, {12,46,28,8,8,4,"c",neon=true}, {-10,56,26,7,7,4,"c",neon=true}, {4,76,19,6,6,4,"c",neon=true}, {-13,27,23,6,6,4,"c",neon=true}, {0,110,0,11,3,4,"b",neon=true,arc={20,12,0,360},plan="h",anime="Flotte",amp=2}, {40,5,14,6,40,6,"a",m="x"}, {40,45,14,10,10,10,"c",neon=true,m="x",anime="Flotte",amp=1} },
-- ASTRES (posés dans le ciel derrière le repère, sans collision ni ombre)
A_soleil = { {0,0,0,40,40,4,"a",neon=true,boule=true} },
A_terre = { {0,0,0,60,60,14,"a",neon=true,boule=true}, {-12,30,8,18,14,2,"b",neon=true}, {-4,16,8,10,14,2,"b",neon=true}, {14,34,8,14,9,2,"b",neon=true}, {4,46,8,20,5,2,"c",neon=true}, {8,10,8,16,4,2,"c",neon=true} },
A_planete = { {0,0,0,54,54,14,"a",neon=true,boule=true}, {0,18,8,48,6,2,"b",neon=true}, {0,34,8,44,4,2,"b",neon=true}, {0,27,6,92,3,2,"c",neon=true,r={0,0,14}} },
-- FIN MODELES
```

## 10. Les 50 zones
Couleurs et listes complètes dans `shared/Zones.luau`. Ce tableau sert à vérifier : ce qu'on doit reconnaître, et le nombre de parties.

| # | Zone | Bord | Repère | Grands éléments | Petits éléments | Parties |
|---|---|---|---|---|---|---|
| 1 | Rue des Tilleuls | terrasses | mairie | maison | arbre, lampadaire, buisson | 727 |
| 2 | Ferme du Coq | plat | ferme | grange, arbre, maison, ble | ble, foin, tonneaux | 535 |
| 3 | Plaine des Moulins | plat | moulinGeant | moulin, tulipes, maison | tulipes | 587 |
| 4 | Baie du Phare | eau | phare | ile, voilier, maison | parasol, palmier, voilier | 695 |
| 5 | Forêt des Bûcherons | terrasses | cabaneArbre | sapin, chalet | sapin, tonneaux, tente | 724 |
| 6 | Paris | facades | tourFer | haussmann | lampadaire, arbre, banc | 888 |
| 7 | Londres | facades | tourHorloge | immeuble | bus, cabine, lampadaire | 886 |
| 8 | Sommets des Alpes | terrasses | pic | chalet, sapin | sapin, drapeau | 703 |
| 9 | Venise | facades | campanile | palazzo | barque, lampadaire, drapeau | 836 |
| 10 | Château du Dragon | terrasses | chateau | tourGuet, rempart, arbre | drapeau, statue, tente | 724 |
| 11 | Île Blanche | eau | villageBlanc | maisonBlanche, temple | cerisierPot, colonne, voilier, colonneCassee | 650 |
| 12 | Vallée des Pyramides | dunes | pyramide | temple, dune, obelisqueOr | palmier, statue, colonneCassee, obelisqueOr | 672 |
| 13 | New York | facades | gratteCiel | gratteCiel, immeuble | voiture, lampadaire, caisses | 852 |
| 14 | Far West | plat | arcRoche | saloon, mesa | cactus, tonneaux, rocher | 622 |
| 15 | Jardin des Cerisiers | terrasses | pagode | pagodeMaison, arbre | arbre, torii, lanterne | 659 |
| 16 | Savane des Baobabs | dunes | baobab | baobab, acacia, mesa | acacia, hutte, ble, totem | 587 |
| 17 | Temple de la Jungle | terrasses | templeMaya | arbreGeant, ruine, palmier | palmier, totem, buisson, colonneCassee | 779 |
| 18 | Grande Muraille | terrasses | muraille | rizieres, rempart, pagodeMaison | lanterne, cerisierPot, statue | 736 |
| 19 | Palais de Marbre | terrasses | palaisMarbre | maisonBlanche, temple, tourGuet | cerisierPot, colonne, tente, palmier | 803 |
| 20 | Place des Coupoles | facades | coupoles | palazzo, tourGuet | sapin, lampadaire, statue, sucreOrge | 892 |
| 21 | Banquise | eau | palaisGlace | iceberg, tourGlace | igloo, cristal, drapeau, barque | 599 |
| 22 | Volcan Furieux | parois | volcan | montVolcan, mesa | rocher, cristal, arbre | 560 |
| 23 | Nuit de Néons | facades | tourTokyo | tourNeon | borneArcade, lanterne, voiture, pylone | 833 |
| 24 | Fête Foraine | plat | grandeRoue | manege, tente | tente, glace, lampadaire | 803 |
| 25 | Récif Englouti | terrasses | galion | recif, algue | corail, algue, bulles | 691 |
| 26 | Grotte aux Cristaux | parois | grotte | galerie, cristal, champiLueur | cristal, champiLueur, caisses | 541 |
| 27 | Route des Ballons | nuages | ballonGeant | montgolfiere | drapeau, caisses | 779 |
| 28 | Îles Flottantes | vide | ileCascade | ile | arbre, rocher | 618 |
| 29 | Palais des Nuages | nuages | palaisNuages | temple, grosNuage, obelisqueOr | colonne, statue | 681 |
| 30 | Pont Arc-en-ciel | nuages | arcEnCiel | portail, grosNuage | arbre | 866 |
| 31 | Cœur de l'Orage | nuages | citadelleOrage | nuageOrage, pontLumiere | eclairSol, antenne | 636 |
| 32 | Port des Dirigeables | vide | grandDirigeable | dirigeable, quai | caisses, lampadaire, engrenage, tonneaux | 646 |
| 33 | Aurore Boréale | terrasses | aurore | tourGlace, sapin, igloo | sapin, cristal | 701 |
| 34 | Pas de Tir | plat | pasDeTir | fusee, domeBase, antenne | antenne, caisses, fusee, lampadaire | 652 |
| 35 | Station Orbitale | vide | station | module, ailettes | panneaux, pylone, antenne | 665 |
| 36 | La Lune | dunes | moduleLune | cratere, domeBase, fusee | rover, rocher, drapeau, panneaux | 732 |
| 37 | Colonie de Mars | dunes | baseMars | domeBase, mesa, fusee | serre, rover, panneaux, rocher | 659 |
| 38 | Champ d'Astéroïdes | vide | foreuse | grosAsteroide | asteroide, pylone | 558 |
| 39 | Anneaux de Saturne | vide | saturne | petitePlanete, asteroide | asteroide, cristal | 781 |
| 40 | Forge du Soleil | parois | forgeSolaire | tourSolaire, montVolcan | cristal, colonne, engrenage | 697 |
| 41 | Nébuleuse Rose | nuages | porteNebuleuse | grosNuage, petitePlanete, portail | cristal, champiLueur | 852 |
| 42 | Comète de Glace | parois | comete | tourGlace, iceberg | cristal, rocher | 567 |
| 43 | Cité des Aliens | plat | vaisseauMere | tourAlien, soucoupe | champiLueur, soucoupe, algue, pylone | 659 |
| 44 | Bord du Trou Noir | vide | trouNoir | grosAsteroide, ruine, ailettes | pylone, asteroide, colonneCassee | 745 |
| 45 | Planète Bonbon | terrasses | gateau | maisonBonbon, glace, sucette | sucette, sucreOrge, glace | 750 |
| 46 | Coffre à Jouets | terrasses | robotJouet | tourBriques, fusee, cubeLettre | cubeLettre, briques, voiture | 705 |
| 47 | Monde Arcade | plat | arcade | blocArcade | borneArcade, pylone | 746 |
| 48 | Ville à l'Envers | vide | villeInversee | immeubleInverse, maison | lampadaire, cubeLettre, banc | 645 |
| 49 | Rouages du Temps | parois | horlogeTemps | tourHorlogeP, engrenage | engrenage, sablier, lampadaire, caisses | 770 |
| 50 | Le Premier Œuf | nuages | oeufOriginel | obelisqueOr, oeufDecor, portail | oeufDecor, colonne, cerisierPot | 835 |
