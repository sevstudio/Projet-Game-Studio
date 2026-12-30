--[[
	Rôle    : toutes les formules (revenus, prix, chances, jauges, hors ligne). Fonctions pures,
	          utilisées par le serveur pour décider et par le client pour afficher.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Reglages = require(script.Parent.Reglages)
local Especes = require(script.Parent.Especes)

local Economie = {}

function Economie.borne(n: number): number
	if n ~= n or n < 0 then
		return 0
	end
	return math.min(n, Reglages.PLAFOND)
end

-- Revenu/s d'un animal { e = espèce, p = poids }
function Economie.revenuAnimal(a): number
	local espece = Especes.ANIMAUX[a.e]
	return Reglages.RARETES[espece.rarete].base * Reglages.MULT_MONDE ^ (espece.monde - 1) * a.p
end

function Economie.prixVente(a): number
	return math.floor(Economie.revenuAnimal(a) * Reglages.VENTE_SECONDES)
end

-- Seuls les animaux posés dans une zone (z > 0) rapportent.
function Economie.revenu(profil): number
	local total = 0
	for _, a in profil.animaux do
		if a.z > 0 then
			total += Economie.revenuAnimal(a)
		end
	end
	return Economie.borne(total * (1 + Reglages.AFFICHE_BONUS * profil.affiche))
end

function Economie.coutForce(force: number): number
	return math.floor(Reglages.FORCE_BASE * Reglages.FORCE_CROISSANCE ^ force)
end

function Economie.forceMax(appareils: number): number
	local a = Reglages.APPAREILS[appareils]
	return if a then a.forceMax else 0
end

function Economie.coutAffiche(niveau: number): number
	return Reglages.AFFICHE_BASE * 2 ^ niveau
end

function Economie.largeurNid(force: number): number
	return math.min(Reglages.JAUGE_NID_MAX, Reglages.JAUGE_NID_BASE + Reglages.JAUGE_NID_PAR_FORCE * force)
end

-- Monde le plus haut ouvert : monde 2 dès force 15.
function Economie.mondeMax(force: number): number
	return if force >= 15 then 2 else 1
end

function Economie.prixOeuf(profil, monde: number): number
	return math.floor(math.max(Reglages.OEUF_PRIX_MIN[monde], Economie.revenu(profil) * Reglages.OEUF_SECONDES))
end

-- Chances (en %) par rareté. mode : "chasse", "parfait" ou "achat". Le total fait toujours 100.
function Economie.chances(mode: string): { number }
	local mult = if mode == "parfait" then Reglages.BONUS_PARFAIT elseif mode == "achat" then 0.5 else 1
	local c = {}
	local hautes = 0
	for i = 3, #Reglages.RARETES do
		c[i] = Reglages.RARETES[i].chance * mult
		hautes += c[i]
	end
	local c1, c2 = Reglages.RARETES[1].chance, Reglages.RARETES[2].chance
	c[1] = (100 - hautes) * c1 / (c1 + c2)
	c[2] = (100 - hautes) * c2 / (c1 + c2)
	return c
end

function Economie.tirerRarete(mode: string, alea: number): number
	local cumul = 0
	for i, chance in Economie.chances(mode) do
		cumul += chance
		if alea * 100 < cumul then
			return i
		end
	end
	return 1
end

function Economie.especeDe(monde: number, rarete: number): string
	for _, id in Especes.ORDRE do
		local e = Especes.ANIMAUX[id]
		if e.monde == monde and e.rarete == rarete then
			return id
		end
	end
	error("pas d'espèce pour " .. monde .. "/" .. rarete)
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

-- Capacité d'une zone d'après les paliers achetés (0 = zone pas encore ouverte).
function Economie.capacite(palier: number, zone: number): number
	local places = if zone == 1 then Reglages.CAPACITE_DEPART else 0
	for i = 1, palier do
		local p = Reglages.PALIERS[i]
		if p.zone == zone then
			places = p.places
		end
	end
	return places
end

function Economie.prixDecor(palier: number, zone: number): number
	local prix = 0
	for i = 1, palier do
		local p = Reglages.PALIERS[i]
		if p.zone == zone then
			prix = p.prix
		end
	end
	return math.max(Reglages.DECOR_PRIX_MIN, math.floor(prix * Reglages.DECOR_PART))
end

return Economie
