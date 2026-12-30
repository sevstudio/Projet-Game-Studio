--[[
	Rôle    : les dix animaux (deux mondes × cinq raretés) et les décors de zone.
	          Créatures originales faites de cubes ; formes dans Creature.luau.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local rgb = Color3.fromRGB

local ANIMAUX = {
	-- Monde 1
	poussin = { nom = "Poussin Carré", monde = 1, rarete = 1, corps = rgb(255, 224, 90), accent = rgb(255, 140, 40), trait = "bec" },
	grenouille = { nom = "Grenouille Brique", monde = 1, rarete = 2, corps = rgb(90, 190, 80), accent = rgb(230, 250, 170), trait = "yeux" },
	renard = { nom = "Renard Pixel", monde = 1, rarete = 3, corps = rgb(235, 115, 45), accent = rgb(250, 245, 235), trait = "oreilles" },
	panda = { nom = "Panda Bloc", monde = 1, rarete = 4, corps = rgb(245, 245, 245), accent = rgb(35, 35, 40), trait = "oreilles" },
	dragon = { nom = "Dragon Doré", monde = 1, rarete = 5, corps = rgb(255, 190, 40), accent = rgb(210, 70, 50), trait = "ailes" },
	-- Monde 2
	gelee = { nom = "Gelée Lunaire", monde = 2, rarete = 1, corps = rgb(150, 220, 255), accent = rgb(255, 255, 255), trait = "antenne" },
	crabe = { nom = "Crabe Cristal", monde = 2, rarete = 2, corps = rgb(90, 230, 200), accent = rgb(40, 130, 140), trait = "pinces" },
	chouette = { nom = "Chouette Comète", monde = 2, rarete = 3, corps = rgb(80, 100, 200), accent = rgb(255, 230, 120), trait = "ailes" },
	licorne = { nom = "Licorne Prisme", monde = 2, rarete = 4, corps = rgb(240, 200, 255), accent = rgb(140, 90, 255), trait = "corne" },
	leviathan = { nom = "Léviathan Nébuleux", monde = 2, rarete = 5, corps = rgb(60, 30, 110), accent = rgb(255, 80, 180), trait = "crete" },
}

-- monde = monde qui débloque le décor
local THEMES = {
	prairie = { nom = "Prairie", monde = 1, sol = rgb(110, 190, 80), cloture = rgb(150, 100, 60), decor = rgb(255, 120, 160) },
	foret = { nom = "Forêt", monde = 1, sol = rgb(60, 120, 55), cloture = rgb(100, 70, 45), decor = rgb(35, 90, 45) },
	cristal = { nom = "Cristal", monde = 2, sol = rgb(120, 110, 200), cloture = rgb(130, 240, 240), decor = rgb(200, 120, 255) },
}

return {
	ANIMAUX = ANIMAUX,
	ORDRE = { "poussin", "grenouille", "renard", "panda", "dragon", "gelee", "crabe", "chouette", "licorne", "leviathan" },
	THEMES = THEMES,
	ORDRE_THEMES = { "prairie", "foret", "cristal" },
	MONDES = { { nom = "Vallée des Nids" }, { nom = "Lune de Cristal" } },
}
