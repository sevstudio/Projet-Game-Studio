--[[
	Rôle    : la progression sans plafond : 100 haltères, 100 canons, force demandée et revenu de
	          chaque zone, xp de chaque niveau. Chiffres réglés par outils-economie/simulation.py
	          (temps obtenus dans CONTRAT.md).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Reglages = require(script.Parent.Reglages)
local ZONES = require(script.Parent.Zones)

local Progression = {}

local NOMBRE = 100

-- Noms des modèles voxel (assets/halteres_canons.json) : haltère i et canon i ont le même thème.
local THEMES = {
	"Rondin", "Caisse", "Tonneau", "Botte de foin", "Roue de chariot",
	"Marguerite", "Tournesol", "Amanite", "Coccinelle", "Ruche",
	"Pomme", "Pastèque", "Citron", "Kiwi", "Citrouille",
	"Noix de coco", "Ballon de plage", "Bouée", "Coquillage", "Étoile de mer",
	"Poisson-clown", "Ancre", "Crabe", "Requin", "Pirate",
	"Cactus", "Scarabée", "Pyramide", "Pharaon", "Totem tiki",
	"Sucette", "Berlingot", "Nounours gélifié", "Menthe poivrée", "Cœur en sucre",
	"Donut", "Cookie", "Cupcake", "Pizza", "Burger",
	"Pneu", "Basket", "Football", "Feu tricolore", "Vinyle",
	"Fonte", "Engrenage", "Écrou", "Scie circulaire", "Robot",
	"Flocon", "Glaçon", "Bonhomme de neige", "Pingouin", "Couronne de givre",
	"Roche de lave", "Flamme", "Crâne ardent", "Volcan", "Dragon de feu",
	"Chauve-souris", "Toile d'araignée", "Fantôme", "Chaudron", "Œil hanté",
	"Pièce d'or", "Lingot", "Couronne", "Trophée", "Horloge royale",
	"Émeraude", "Rubis", "Saphir", "Diamant", "Géode d'améthyste",
	"Nuage", "Éclair", "Soleil", "Lune", "Arc-en-ciel",
	"Planète Terre", "Planète rouge", "Saturne", "Soucoupe", "Comète",
	"Extraterrestre", "Envahisseur 8 bits", "Réacteur", "Hexagone néon", "Portail",
	"Étoile filante", "Galaxie", "Supernova", "Nébuleuse", "Trou noir",
	"Œil du néant", "Séraphin", "Dragon cosmique", "Prisme arc-en-ciel", "Infini",
}

-- Deux chiffres significatifs : des prix faciles à lire (« 4,2K »).
local function rond(n: number): number
	local pas = 10 ^ math.max(0, math.floor(math.log10(n)) - 1)
	return math.floor(n / pas + 0.5) * pas
end

local function prix(base: number, i: number): number
	return if i == 1 then 0 else rond(base * Reglages.PRIX_CROISSANCE ^ (i - 2) * (i - 1) ^ Reglages.PRIX_PUISSANCE * (Reglages.PRIX_DEBUT[i - 1] or 1))
end

Progression.HALTERES = {}
Progression.CANONS = {}
for i = 1, NOMBRE do
	Progression.HALTERES[i] = {
		id = "haltere_" .. i,
		nom = "Haltère " .. THEMES[i],
		gain = rond(Reglages.HALTERE_GAIN * Reglages.HALTERE_CROISSANCE ^ (i - 1)), -- xp par levée
		prix = prix(Reglages.HALTERE_PRIX, i),
	}
	Progression.CANONS[i] = {
		id = "canon_" .. i,
		nom = "Canon " .. THEMES[i],
		chance = math.floor(Reglages.CANON_CHANCE ^ (i - 1) * 100 + 0.5) / 100,
		vitesse = 1 + Reglages.CANON_VITESSE * (i - 1), -- le vol dure d'autant moins longtemps
		prix = prix(Reglages.CANON_PRIX, i),
	}
end

Progression.NB_ZONES = #ZONES

-- { id, nom, emoji, couleur, famille } de la zone de rang i.
function Progression.zone(i: number): any
	return ZONES[i]
end

-- Force (niveau) demandée par la zone i.
function Progression.forceZone(i: number): number
	return Reglages.FORCE_PAR_ZONE * (i - 1)
end

-- Dernier niveau utile : la zone 70 est ouverte, l'entraînement s'arrête là.
Progression.NIVEAU_MAX = Progression.forceZone(Progression.NB_ZONES)

-- Force montrée au joueur pour ce niveau : proportionnelle, FORCE_AFFICHEE au dernier.
function Progression.force(niveau: number): number
	return math.floor(math.min(niveau / Progression.NIVEAU_MAX, 1) * Reglages.FORCE_AFFICHEE + 0.5)
end

-- L'inverse (codes de triche) : le niveau qui donne au moins cette force.
function Progression.niveau(force: number): number
	return math.min(math.ceil(force * Progression.NIVEAU_MAX / Reglages.FORCE_AFFICHEE), Progression.NIVEAU_MAX)
end

-- Multiplicateur de revenu des animaux de la zone i.
function Progression.multZone(i: number): number
	local debut = Reglages.DEBUT_BONUS ^ (1 - (i - 1) / (Reglages.DEBUT_ZONES - 1)) -- fond jusqu'à × 1
	return Reglages.ZONE_REVENU ^ (i - 1) * math.max(1, debut)
end

-- Xp pour passer du niveau n au suivant.
function Progression.xpNiveau(n: number): number
	return math.min(math.floor(Reglages.XP_BASE * Reglages.XP_CROISSANCE ^ n * (1 + n / Reglages.XP_DEMI) ^ Reglages.XP_PUISSANCE), Reglages.PLAFOND)
end

-- Rang de la zone la plus loin permise par cette force.
function Progression.zoneMax(force: number): number
	return math.clamp(force // Reglages.FORCE_PAR_ZONE + 1, 1, Progression.NB_ZONES)
end

return Progression
