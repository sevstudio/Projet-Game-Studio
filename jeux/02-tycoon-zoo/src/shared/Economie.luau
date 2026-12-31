--[[
	Rôle    : toutes les formules (revenus, prix, chances, jauges, hors ligne). Fonctions pures,
	          utilisées par le serveur pour décider et par le client pour afficher.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Reglages = require(script.Parent.Reglages)
local Especes = require(script.Parent.Especes)
local Progression = require(script.Parent.Progression)
local Variantes = require(script.Parent.Variantes)
local Boutique = require(script.Parent.Boutique)

local Economie = {}

function Economie.borne(n: number): number
	if n ~= n or n < 0 then
		return 0
	end
	return math.min(n, Reglages.PLAFOND)
end

-- Rareté d'un animal { e } : l'une des trois, ou Unique.
function Economie.rarete(a)
	return Reglages.RARETES[Especes.parId[a.e].rang] or Reglages.UNIQUE
end

-- Revenu/s d'un animal { e = espèce, t = taille, m = matière } ; un unique porte le sien (r : majUniques).
function Economie.revenuAnimal(a): number
	local espece = Especes.parId[a.e]
	if espece.mult then
		return a.r or 0
	end
	return Reglages.RARETES[espece.rang].base * Variantes.TAILLES[a.t].mult * Variantes.MATIERES[a.m].mult * Progression.multZone(espece.zone)
end

function Economie.prixVente(a): number
	return math.floor(Economie.revenuAnimal(a) * Reglages.VENTE_SECONDES)
end

-- Revenu qu'un unique multiplie : celui du meilleur animal normal obtenu depuis le dernier rebirth, même vendu.
function Economie.baseUnique(profil): number
	return math.max(profil.meilleurAnimal, Economie.revenuAnimal({ e = Economie.especeDe(1, 1), t = "normal", m = "normal" }))
end

function Economie.majUniques(profil)
	for _, a in profil.animaux do
		if not Especes.parId[a.e].mult then
			profil.meilleurAnimal = math.max(profil.meilleurAnimal, Economie.revenuAnimal(a))
		end
	end
	local base = Economie.baseUnique(profil)
	for _, a in profil.animaux do
		local mult = Especes.parId[a.e].mult
		if mult then
			a.r = Economie.borne(base * mult)
		end
	end
end

local function total(profil, places: boolean): number
	local somme = 0
	for _, a in profil.animaux do
		if a.z > 0 or not places then
			somme += Economie.revenuAnimal(a)
		end
	end
	return Economie.borne(somme * Reglages.AFFICHE_MULT ^ profil.affiche * Economie.multRebirth(profil.rebirths))
end

-- Seuls les animaux posés dans un enclos (z > 0) rapportent.
function Economie.revenu(profil): number
	return total(profil, true)
end

-- Ce que rapporteraient tous les animaux possédés. Le prix des œufs suit son record (profil.meilleurRevenu).
function Economie.revenuPossede(profil): number
	return total(profil, false)
end

------------------------------------------------------------------------------------- Rebirth

function Economie.multRebirth(n: number): number
	return Reglages.REBIRTH_MULT ^ n
end

-- Zone à atteindre pour le rebirth suivant quand on en a déjà n.
function Economie.zoneRebirth(n: number): number
	return math.min(Reglages.REBIRTH_ZONE + n * Reglages.REBIRTH_PAS, Progression.NB_ZONES)
end

function Economie.peutRebirth(profil): boolean
	return Progression.zoneMax(profil.force) >= Economie.zoneRebirth(profil.rebirths)
end

-- Repart de zéro. Restent : enclos et décors, canons, animaux uniques, index, achats, records, réglages.
function Economie.rebirth(profil)
	profil.rebirths += 1
	for _, champ in { "argent", "force", "forceXp", "haltereMis", "affiche", "meilleurRevenu", "meilleurAnimal" } do
		profil[champ] = 0
	end
	profil.haltere = 1
	for id, a in profil.animaux do
		if not Especes.parId[a.e].mult then
			profil.animaux[id] = nil
		end
	end
	Economie.majUniques(profil)
end

-- Multiplicateur d'xp des rebirths.
function Economie.bonusXp(profil): number
	return Reglages.REBIRTH_XP ^ profil.rebirths
end

-- Xp d'une levée, bonus des rebirths compris.
function Economie.gainLevee(profil): number
	return Progression.HALTERES[profil.haltere].gain * Economie.bonusXp(profil)
end

-- Cadeau compté en secondes de revenu.
function Economie.cadeau(profil, secondes: number): number
	return Economie.borne(math.floor(math.max(Reglages.CADEAU_MIN, Economie.revenu(profil) * secondes)))
end

-- Argent d'un article (coffre ou heures de revenu) pour ce revenu et cette force.
function Economie.gainArgent(revenu: number, force: number, o): number
	local fin = Progression.zoneMax(force) >= Reglages.ARGENT_FIN_ZONE
	local minimum = if o.fixe then o.fixe[if fin then 2 else 1] else Reglages.CADEAU_MIN
	return Economie.borne(math.floor(math.max(minimum, revenu * o.secondes)))
end

-- Meilleur haltère qu'on peut s'offrir avec cet argent, quand on a déjà l'haltère de ce rang.
function Economie.haltereAtteint(rang: number, argent: number): number
	while Progression.HALTERES[rang + 1] and argent >= Progression.HALTERES[rang + 1].prix do
		rang += 1
		argent -= Progression.HALTERES[rang].prix
	end
	return rang
end

-- Pourquoi ne pas vendre cette force : elle dépasserait le maximum et serait payée pour rien. nil : à vendre.
function Economie.inutile(force: number, o): string?
	if not o.force then
		return nil
	end
	local reste = Progression.NIVEAU_MAX - force
	if reste <= 0 then
		return "Force déjà au maximum"
	end
	for _, autre in if o.duree then Boutique.FORCES_TEMPS else Boutique.FORCES do
		if autre.force < o.force and Progression.niveau(autre.force) >= reste then
			return "Un plus petit te suffit"
		end
	end
	return nil
end

-- Ajoute de l'xp au profil et rend le nombre de niveaux gagnés.
function Economie.entrainer(profil, xp: number): number
	profil.forceXp += xp
	local n = 0
	local besoin = Progression.xpNiveau(profil.force)
	while profil.forceXp >= besoin and profil.force < Progression.NIVEAU_MAX do
		profil.forceXp -= besoin
		profil.force += 1
		n += 1
		besoin = Progression.xpNiveau(profil.force)
	end
	if profil.force >= Progression.NIVEAU_MAX then
		profil.forceXp = 0
	end
	return n
end

-- Visiteurs présents dans un zoo (cosmétique, client/Visiteurs) ; personne ne vient voir un zoo vide.
function Economie.visiteurs(affiche: number, animaux: number): number
	return if animaux == 0 then 0 else math.min(Reglages.VISITEURS_MIN + affiche, Reglages.VISITEURS_MAX)
end

local function unPose(p): boolean
	for _, a in p.animaux do
		if a.z > 0 then
			return true
		end
	end
	return false
end

-- Étape du tutoriel, déduite de l'état : rien à sauvegarder, et l'ordre du joueur est toujours respecté.
function Economie.etapeTuto(p, force: number, entraine: boolean): string?
	if p.lancers == 0 then
		return "lancer"
	elseif p.lancers == 1 then
		if next(p.animaux) and not unPose(p) then
			return "poser"
		elseif force < Reglages.FORCE_PAR_ZONE then -- jusqu'à la zone 2 : le deuxième lancer va vraiment plus loin
			return if entraine then "force" else "barre"
		end
		return if entraine then "arreter" else "relancer"
	end
	if p.rebirths > 0 then
		return nil
	end
	return if p.palier == 0 then "palier" elseif p.affiche == 0 then "affiche" else nil
end

-- Rang de l'haltère ou du canon que le joueur montre (genre : « haltere » ou « canon »). Seulement l'apparence :
-- l'xp, la chance et la vitesse viennent toujours du meilleur possédé.
function Economie.montre(profil, genre: string): number
	local choisi = profil[genre .. "Mis"]
	return if choisi > 0 then choisi else profil[genre]
end

function Economie.coutAffiche(niveau: number): number
	return Reglages.AFFICHE_BASE * Reglages.AFFICHE_CROISSANCE ^ niveau
end

function Economie.largeurNid(force: number): number
	local max, demi = Reglages.JAUGE_NID_MAX, Reglages.JAUGE_NID_DEMI
	return max - (max - Reglages.JAUGE_NID_BASE) * demi / (demi + force)
end

-- Décor d'enclos disponible avec cette force ?
function Economie.decorOuvert(theme: string, force: number): boolean
	return Especes.THEMES[theme].monde == 1 or Progression.zoneMax(force) >= Reglages.DECOR_CRISTAL_ZONE
end

-- Œuf de la boutique : il vient de la zone la plus loin atteinte.
function Economie.prixOeuf(profil): number
	local revenu = math.max(profil.meilleurRevenu or 0, Economie.revenuPossede(profil))
	return Economie.borne(math.floor(math.max(Reglages.OEUF_PRIX_MIN * Progression.multZone(Progression.zoneMax(profil.force)), revenu * Reglages.OEUF_SECONDES)))
end

----------------------------------------------------------------------------- Chance et tirage

-- Chance de base de la zone : elle monte pendant qu'on vole.
function Economie.chanceZone(zone: number): number
	return Reglages.CHANCE_ZONE ^ (zone - 1)
end

-- Chance ajoutée par les achats et les cadeaux. passes : [clé] = true ; chances : [« mult »] = secondes restantes ;
-- auCanon : les canons uniques comptent aussi (le meilleur seulement).
function Economie.chancePlus(passes, chances, auCanon: boolean): number
	local n, canon = Economie.tempsEnCours(chances), 1
	for _, o in Boutique.CHANCES do
		n *= if passes[o.cle] then o.mult else 1
	end
	for _, o in Boutique.CANONS do
		canon = if passes[o.cle] then math.max(canon, o.mult) else canon
	end
	return if auCanon then n * canon else n
end

-- Bonus temporaires du profil : « chances » et « argentTemps » (multiplicateurs), « forceTemps » (niveaux en plus).
-- Chacun est une liste [« valeur »] = secondes restantes.
Economie.TEMPORAIRES = { "chances", "argentTemps", "forceTemps" }

-- La plus forte valeur en cours d'une liste (elle seule s'use), et ses secondes restantes. Rien : 1 et 0.
function Economie.tempsEnCours(liste): (number, number)
	local valeur, reste = 1, 0
	for v, secondes in liste do
		if secondes > 0 and tonumber(v) > valeur then
			valeur, reste = tonumber(v), secondes
		end
	end
	return valeur, reste
end

function Economie.ajouterTemps(profil, champ: string, valeur: number, secondes: number)
	profil[champ][tostring(valeur)] = (profil[champ][tostring(valeur)] or 0) + secondes
end

-- Niveau de force au canon : la vraie, plus la temporaire.
function Economie.forceTir(profil): number
	local plus, reste = Economie.tempsEnCours(profil.forceTemps)
	return math.min(profil.force + (if reste > 0 then plus else 0), Progression.NIVEAU_MAX)
end

-- « chance ×N » d'un lancer : canon (rang), valeur de la jauge (1 à JAUGE_MAX), somme des bonus de cerceaux, zone,
-- plus = chancePlus.
function Economie.chanceLancer(canon: number, valeur: number, bonus: number, zone: number, plus: number): number
	return plus * Economie.chanceZone(zone) * Progression.CANONS[canon].chance * (1 + valeur / Reglages.JAUGE_MAX) * (1 + bonus)
end

local function parts(poids: { number }): { number } -- total 1
	local total = 0
	for _, p in poids do
		total += p
	end
	for i in poids do
		poids[i] /= total
	end
	return poids
end

local function choisir(chances: { number }, alea: number): number
	local cumul = 0
	for i, p in chances do
		cumul += p
		if alea < cumul then
			return i
		end
	end
	return #chances -- arrondi : alea tout près de 1
end

-- Part de chaque palier d'œuf (1 à 5) pour une chance donnée ; total 1.
function Economie.chancesOeufs(chance: number): { number }
	local poids = {}
	for i, o in Reglages.OEUFS do
		poids[i] = o.chance * chance ^ o.pente
	end
	return parts(poids)
end

-- CONTENU[palier] = parts de chaque rang, taille, matière dans un œuf de ce palier.
local CONTENU = {}
for palier, o in Reglages.OEUFS do
	local rangs, tailles, matieres = {}, {}, {}
	for i, r in Reglages.RARETES do
		rangs[i] = r.chance * o.rang ^ (i - 1)
	end
	for i, t in Variantes.ORDRE_TAILLES do
		tailles[i] = Variantes.TAILLES[t].chance * o.variante ^ (i - 1)
	end
	for i, m in Variantes.ORDRE_MATIERES do
		matieres[i] = Variantes.MATIERES[m].chance * o.variante ^ (i - 1)
	end
	CONTENU[palier] = { rangs = parts(rangs), tailles = parts(tailles), matieres = parts(matieres) }
end

function Economie.tirerOeuf(chance: number, alea: number): number
	return choisir(Economie.chancesOeufs(chance), alea)
end

-- L'animal d'un œuf : { e, t, m }. Trois tirages indépendants (0 à 1).
function Economie.tirerAnimal(zone: number, palier: number, a1: number, a2: number, a3: number): { e: string, t: string, m: string }
	local c = CONTENU[palier]
	return {
		e = Economie.especeDe(zone, choisir(c.rangs, a1)),
		t = Variantes.ORDRE_TAILLES[choisir(c.tailles, a2)],
		m = Variantes.ORDRE_MATIERES[choisir(c.matieres, a3)],
	}
end

-- Chances (en %) des trois rangs de la zone, tous œufs confondus. Total 100.
function Economie.chances(chance: number): { number }
	local c = { 0, 0, 0 }
	for palier, part in Economie.chancesOeufs(chance) do
		for rang, p in CONTENU[palier].rangs do
			c[rang] += 100 * part * p
		end
	end
	return c
end

-- Chances (en %) des tailles et des matières, tous œufs confondus. Deux listes dans l'ordre de Variantes.
function Economie.chancesVariantes(chance: number): ({ number }, { number })
	local tailles, matieres = {}, {}
	for palier, part in Economie.chancesOeufs(chance) do
		for i, p in CONTENU[palier].tailles do
			tailles[i] = (tailles[i] or 0) + 100 * part * p
		end
		for i, p in CONTENU[palier].matieres do
			matieres[i] = (matieres[i] or 0) + 100 * part * p
		end
	end
	return tailles, matieres
end

-- « 1 sur N » de cet animal précis { e, t, m }, avec les chances réellement utilisées.
function Economie.unSur(chance: number, a): number
	local total = 0
	local rang, t, m = Especes.parId[a.e].rang, table.find(Variantes.ORDRE_TAILLES, a.t), table.find(Variantes.ORDRE_MATIERES, a.m)
	for palier, part in Economie.chancesOeufs(chance) do
		local c = CONTENU[palier]
		total += part * c.rangs[rang] * c.tailles[t] * c.matieres[m]
	end
	return 1 / total
end

function Economie.especeDe(zone: number, rang: number): string
	return Especes[(zone - 1) * 3 + rang].id
end

------------------------------------------------------------------------------- Jauge et vol

-- Durée du vol jusqu'à la zone (secondes) : toutes les zones défilent dessous, plus vite avec un meilleur canon.
function Economie.dureeVol(zone: number, canon: number): number
	return math.max(Reglages.VOL_MIN, (Reglages.VOL_BASE + Reglages.VOL_PAR_ZONE * zone) / Progression.CANONS[canon].vitesse)
end

-- Zone où se pose un tir de cette valeur : la sienne, ou juste celle d'avant s'il est trop faible.
function Economie.zoneTir(zone: number, valeur: number): number
	return if valeur <= Reglages.JAUGE_FAIBLE then math.max(1, zone - 1) else zone
end

local PARTS_BONUS = {}
for i, b in Reglages.CERCEAU_BONUS do
	PARTS_BONUS[i] = b.poids
end
parts(PARTS_BONUS)

-- Bonus de chance d'un cerceau (0,05 à 0,25).
function Economie.tirerBonus(alea: number): number
	return Reglages.CERCEAU_BONUS[choisir(PARTS_BONUS, alea)].bonus
end

-- Valeur affichée par la jauge de lancer : 1 (en bas) à JAUGE_MAX (tout en haut).
function Economie.valeurJauge(position: number): number
	return math.clamp(math.ceil(position * Reglages.JAUGE_MAX), 1, Reglages.JAUGE_MAX)
end

-- Vol : avance la position latérale x (-1 à 1) vers la cible, à vitesse plafonnée. Même calcul des deux côtés.
function Economie.glisser(x: number, cible: number, dt: number): number
	local pas = Reglages.VOL_VITESSE * dt
	return math.clamp(x + math.clamp(cible - x, -pas, pas), -1, 1)
end

-- Aiguille de la jauge : aller-retour 0 → 1 → 0 sur une période.
function Economie.aiguille(temps: number, periode: number): number
	local x = (temps / periode) % 1
	return if x < 0.5 then x * 2 else 2 - x * 2
end

-- Résultat d'un arrêt : "parfait", "reussi" ou "rate".
function Economie.juger(position: number, centre: number, largeur: number): string
	local ecart = math.abs(position - centre)
	if ecart <= largeur * Reglages.PART_PARFAIT / 2 then
		return "parfait"
	end
	return if ecart <= largeur / 2 then "reussi" else "rate"
end

function Economie.gainHorsLigne(revenu: number, secondes: number): number
	local t = math.clamp(secondes, 0, Reglages.HORS_LIGNE_MAX)
	return Economie.borne(math.floor(revenu * Reglages.HORS_LIGNE_PART * t))
end

function Economie.compter(profil, zone: number): number
	local n = 0
	for _, a in profil.animaux do
		if a.z == zone then
			n += 1
		end
	end
	return n
end

-- Capacité d'un enclos d'après les achats (0 = pas encore ouvert). p : profil ou état { palier, enclos3 }.
function Economie.capacite(p, zone: number): number
	if zone == 3 then
		return if p.enclos3 then Reglages.ENCLOS3_PLACES else 0
	end
	local places = if zone == 1 then Reglages.CAPACITE_DEPART else 0
	for i = 1, p.palier do
		local achat = Reglages.PALIERS[i]
		if achat.zone == zone then
			places = achat.places
		end
	end
	return places
end

function Economie.prixDecor(p, zone: number): number
	local prix = if zone == 3 then Reglages.ENCLOS3_PRIX else 0
	for i = 1, p.palier do
		local achat = Reglages.PALIERS[i]
		if achat.zone == zone then
			prix = achat.prix
		end
	end
	return math.max(Reglages.DECOR_PRIX_MIN, math.floor(prix * Reglages.DECOR_PART))
end

-------------------------------------------------------------------------------- Sauvegarde

-- Les seize espèces des versions 1 et 2 : { monde, rareté 1 à 8 }.
local ANCIENNES = {
	poussin = { 1, 1 }, grenouille = { 1, 2 }, renard = { 1, 3 }, panda = { 1, 4 }, dragon = { 1, 5 }, tigre = { 1, 6 }, cerf = { 1, 7 }, phenix = { 1, 8 },
	gelee = { 2, 1 }, crabe = { 2, 2 }, chouette = { 2, 3 }, licorne = { 2, 4 }, leviathan = { 2, 5 }, baleine = { 2, 6 }, golem = { 2, 7 }, hydre = { 2, 8 },
}
local BASES_V2 = { 1, 4, 16, 64, 256, 800, 2500, 8000 } -- revenu/s de chaque ancienne rareté en zone 1
local ZONE_MONDE_2 = 7 -- v1 : le monde 2 (revenus × 500) valait cette zone de la v2

-- L'animal v3 qui rapporte au moins autant que « revenu » dans cette zone, au plus juste ; à défaut le meilleur.
local function equivalent(e: string, zone: number, revenu: number)
	local espece = Especes.parId[e]
	-- l'espèce reste la même, sauf si sa zone est moins riche que celle où l'animal était né
	local id = if espece.zone >= zone then e else Economie.especeDe(zone, espece.rang)
	local choix, mieux
	for t in Variantes.TAILLES do
		for m in Variantes.MATIERES do
			local a = { e = id, t = t, m = m, z = 0 }
			local r = Economie.revenuAnimal(a)
			if not choix or (r >= revenu and (mieux < revenu or r < mieux)) or (mieux < revenu and r > mieux) then
				choix, mieux = a, r
			end
		end
	end
	return choix
end

-- Sauvegardes v1 et v2 → v3 : même zone atteinte, mêmes haltères, canons, enclos et argent. Le poids et les huit
-- raretés deviennent une taille et une matière ; la réserve devient l'inventaire (au-delà de dix cases, rien ne
-- disparaît : les animaux en trop prennent les cases qui se libèrent).
function Economie.migrer(profil)
	local v1 = type(profil.v) ~= "number" or profil.v < 2
	local force = if type(profil.force) == "number" then Economie.borne(profil.force) else 0
	if v1 then
		force *= 9 * (ZONE_MONDE_2 - 1) / 15
		-- meilleur haltère au prix de la dernière amélioration payée (300 × 6^(n-2) pour le niveau n)
		local paye = if type(profil.zoneForce) == "number" and profil.zoneForce >= 2 then 300 * 6 ^ (math.min(profil.zoneForce, 8) - 2) else 0
		profil.haltere = 1
		while Progression.HALTERES[profil.haltere + 1].prix <= paye do
			profil.haltere += 1
		end
		profil.zoneForce = nil
		profil.appareils = nil
	end
	-- v2 : une zone tous les 9 niveaux, 50 zones
	profil.force = math.floor(math.min(force / 9, 49 + 8 / 9) * Reglages.FORCE_PAR_ZONE + 1e-6)
	profil.forceXp = 0
	profil.meilleurRevenu = 0 -- recalculé : l'ancienne échelle rendrait les œufs hors de prix
	if type(profil.animaux) == "table" then
		for id, a in profil.animaux do
			local ancien = type(a) == "table" and ANCIENNES[a.e]
			if ancien and Especes.parId[a.e] then
				local zone = if v1 then (if ancien[1] == 2 then ZONE_MONDE_2 else 1) elseif type(a.m) == "number" then math.clamp(a.m // 1, 1, 50) else 1
				local poids = if type(a.p) == "number" and a.p == a.p then math.clamp(a.p, 0.8, 1.5) else 1
				local nouveau = equivalent(a.e, zone, BASES_V2[ancien[2]] * poids * 3 ^ (zone - 1))
				nouveau.z = a.z
				profil.animaux[id] = nouveau
			end
		end
	end
	local index = {}
	if type(profil.index) == "table" then
		for e in profil.index do
			index[e .. ";normal;normal"] = true
		end
	end
	profil.index = index
	profil.v = 3
end

-- Retire d'un profil chargé ce qui ferait planter le serveur (champs déjà typés par Profils).
-- Un animal inconnu n'est pas jeté : il est mis de côté dans profil.ecartes.
function Economie.nettoyer(profil)
	local function entier(v: number, max: number): number
		return math.floor(math.min(Economie.borne(v), max))
	end
	profil.argent = Economie.borne(profil.argent)
	profil.force = entier(profil.force, Progression.NIVEAU_MAX) -- au-delà, un niveau n'apportait rien
	profil.forceXp = Economie.borne(profil.forceXp)
	profil.haltere = math.max(1, entier(profil.haltere, #Progression.HALTERES))
	profil.canon = math.max(1, entier(profil.canon, #Progression.CANONS))
	profil.haltereMis = entier(profil.haltereMis, profil.haltere) -- 0 : le meilleur
	if not Boutique.parCle["canon" .. tostring(profil.canonMis)] then -- canon unique : Main vérifie qu'il est à lui
		profil.canonMis = entier(profil.canonMis, profil.canon)
	end
	profil.rebirths = entier(profil.rebirths, 1000)
	profil.meilleurAnimal = Economie.borne(profil.meilleurAnimal)
	profil.recordArgent = Economie.borne(profil.recordArgent)
	profil.recordForce = entier(profil.recordForce, Progression.NIVEAU_MAX)
	profil.calendrier = entier(profil.calendrier, 1e9)
	profil.dons = entier(profil.dons, 1e9)
	for _, champ in Economie.TEMPORAIRES do
		local liste = profil[champ]
		for valeur, secondes in liste do
			if type(valeur) ~= "string" or not tonumber(valeur) or type(secondes) ~= "number" then
				liste[valeur] = nil
			else
				liste[valeur] = Economie.borne(secondes)
			end
		end
	end
	profil.lancers = entier(profil.lancers, 1e12)
	profil.objectif = math.max(1, entier(profil.objectif, 1e12))
	profil.objectifFait = entier(profil.objectifFait, 1e12)
	profil.meilleurRevenu = Economie.borne(profil.meilleurRevenu)
	profil.affiche = entier(profil.affiche, Reglages.AFFICHE_MAX)
	profil.palier = entier(profil.palier, #Reglages.PALIERS)
	profil.horodatage = entier(profil.horodatage, 1e12)
	profil.musique = math.min(Economie.borne(profil.musique or 1), 1)
	for z = 1, Reglages.ENCLOS do
		if not Especes.THEMES[profil.themes[z]] then
			profil.themes[z] = "prairie"
		end
	end
	local places = table.create(Reglages.ENCLOS, 0)
	for id, a in profil.animaux do
		-- le prochain identifiant ne doit réutiliser aucun ancien, même écarté
		local n = tonumber(tostring(id):match("^a(%d+)$"))
		if n and n >= profil.prochainId then
			profil.prochainId = n + 1
		end
		if type(id) ~= "string" or type(a) ~= "table" or not Especes.parId[a.e] then
			profil.ecartes[tostring(id)] = a
			profil.animaux[id] = nil
			continue
		end
		a.t = if Variantes.TAILLES[a.t] then a.t else "normal"
		a.m = if Variantes.MATIERES[a.m] then a.m else "normal"
		if places[a.z] and places[a.z] < Economie.capacite(profil, a.z) then
			places[a.z] += 1
		else
			a.z = 0
		end
	end
	Economie.majUniques(profil)
	return profil
end

return Economie
