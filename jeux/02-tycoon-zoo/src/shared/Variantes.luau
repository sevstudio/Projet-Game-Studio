--[[
	Rôle    : variantes d'un animal : 4 tailles × 7 matières, combinables. mult = multiplicateur de revenu,
	          image = texture de la matière, posée sur l'animal entier (outils-3d/voxel_hd.py, atlas),
	          chance = poids de base sur 100 (un bel œuf favorise les plus rares : Economie.tirerAnimal).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local rgb = Color3.fromRGB

return {
	TAILLES = {
		normal = { nom = "Normal", echelle = 1, mult = 1, chance = 79.4 },
		grand = { nom = "Grand", echelle = 1.6, mult = 2, chance = 16 },
		petit = { nom = "Petit", echelle = 0.6, mult = 3, chance = 4 },
		enorme = { nom = "Énorme", echelle = 3, mult = 10, chance = 0.6 }, -- le plus rare
	},
	MATIERES = {
		normal = { nom = "Normal", couleur = rgb(255, 255, 255), mult = 1, chance = 78 },
		argent = { nom = "Argent", couleur = rgb(200, 212, 228), image = "rbxassetid://73206588655353", mult = 1.5, chance = 12 },
		["or"] = { nom = "Or", couleur = rgb(255, 196, 40), image = "rbxassetid://70767223176218", mult = 2, chance = 6 },
		emeraude = { nom = "Émeraude", couleur = rgb(30, 205, 110), image = "rbxassetid://114870522337917", mult = 3, chance = 2.4 },
		saphir = { nom = "Saphir", couleur = rgb(40, 110, 245), image = "rbxassetid://93229994212281", mult = 5, chance = 1 },
		rubis = { nom = "Rubis", couleur = rgb(235, 30, 70), image = "rbxassetid://112884260976759", mult = 8, chance = 0.45 },
		arcenciel = { nom = "Arc-en-ciel", couleur = rgb(255, 110, 220), image = "rbxassetid://82256426948730", mult = 15, chance = 0.15 },
	},
	-- Du plus courant au plus rare.
	ORDRE_TAILLES = { "normal", "grand", "petit", "enorme" },
	ORDRE_MATIERES = { "normal", "argent", "or", "emeraude", "saphir", "rubis", "arcenciel" },
}
