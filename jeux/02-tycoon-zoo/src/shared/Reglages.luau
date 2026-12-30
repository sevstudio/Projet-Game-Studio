--[[
	Rôle    : tous les chiffres du tycoon zoo (nom de travail « Launch for Eggs »).
	          Source : fiche Tycoon-Zoo-Equilibrage du coffre. « CHOIX DE NUIT » = chiffre absent
	          de la fiche, décidé par Claude et noté dans JOURNAL_NUIT.md.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

return {
	NOM_JEU = "Launch for Eggs",

	-- Raretés, de la moins bonne à la meilleure. chance = table du monde 1 (total 100).
	RARETES = {
		{ nom = "Commun", base = 1, chance = 60, couleur = Color3.fromRGB(200, 200, 200), taille = 1 },
		{ nom = "Peu commun", base = 4, chance = 25, couleur = Color3.fromRGB(90, 210, 90), taille = 1.15 },
		{ nom = "Rare", base = 16, chance = 10, couleur = Color3.fromRGB(70, 160, 255), taille = 1.3 },
		{ nom = "Épique", base = 64, chance = 4, couleur = Color3.fromRGB(180, 90, 255), taille = 1.5 },
		{ nom = "Légendaire", base = 256, chance = 1, couleur = Color3.fromRGB(255, 190, 40), taille = 1.8 },
	},
	MULT_MONDE = 500, -- monde n = 500^(n-1)
	POIDS_MIN = 0.8,
	POIDS_MAX = 1.5,
	VENTE_SECONDES = 60,

	FORCE_BASE = 50,
	FORCE_CROISSANCE = 1.6,

	-- CHOIX DE NUIT : prix des appareils d'entraînement et niveau maximum permis par chacun.
	APPAREILS = {
		{ nom = "Haltères", prix = 300, forceMax = 15 },
		{ nom = "Banc de musculation", prix = 25e3, forceMax = 30 },
		{ nom = "Grue à muscles", prix = 5e6, forceMax = 1000 },
	},

	JAUGE_NID_BASE = 0.40,
	JAUGE_NID_PAR_FORCE = 0.02,
	JAUGE_NID_MAX = 0.90,
	TEMPS_NID = 12,
	-- CHOIX DE NUIT : jauge de lancer.
	JAUGE_LANCER_LARGEUR = 0.30,
	PART_PARFAIT = 0.35, -- part centrale de la zone verte qui compte comme « parfait »
	TEMPS_LANCER = 10,
	PERIODE_LANCER = 1.8, -- aller-retour de l'aiguille, en secondes
	PERIODE_NID = { 1.8, 1.5 }, -- par monde
	DUREE_VOL = 3,
	COMPENSATION_MAX = 0.25, -- secondes de latence rendues au joueur, au plus (ping mesuré par le serveur)
	BONUS_PARFAIT = 2, -- un lancer parfait double les chances Rare et plus

	AFFICHE_BASE = 500, -- coût niveau n+1 = 500 × 2^n
	AFFICHE_BONUS = 0.10,
	AFFICHE_MAX = 40, -- CHOIX DE NUIT : garde les prix dans des nombres finis et lisibles

	OEUF_SECONDES = 120,
	OEUF_PRIX_MIN = { 500, 250e3 }, -- CHOIX DE NUIT : plancher par monde

	RESERVE_PLACES = 20,

	-- Paliers d'enclos : boutons au sol successifs. zone = emplacement, places = capacité après achat.
	CAPACITE_DEPART = 3,
	PALIERS = {
		{ prix = 100, zone = 1, places = 5 },
		{ prix = 500, zone = 2, places = 3 },
		{ prix = 2.5e3, zone = 2, places = 5 },
		{ prix = 12.5e3, zone = 1, places = 8 },
		{ prix = 60e3, zone = 2, places = 8 },
		{ prix = 50e3, zone = 1, places = 10, monde = 2 },
		{ prix = 250e3, zone = 2, places = 10, monde = 2 },
		{ prix = 1.25e6, zone = 1, places = 12, monde = 2 },
		{ prix = 6e6, zone = 2, places = 12, monde = 2 },
		{ prix = 30e6, zone = 1, places = 14, monde = 2 },
	},
	DECOR_PART = 0.20, -- changer le décor d'une zone coûte 20 % du dernier palier de cette zone
	DECOR_PRIX_MIN = 100, -- CHOIX DE NUIT

	HORS_LIGNE_PART = 0.5,
	HORS_LIGNE_MAX = 4 * 3600,

	QUOTIDIENNE_SECONDES = 600, -- CHOIX DE NUIT : cadeau du jour = 10 min de revenu
	QUOTIDIENNE_MIN = 500,

	PLAFOND = 1e300,
	SAUVEGARDE_INTERVALLE = 60,
	ACTIONS_PAR_SECONDE = 8,
	DISTANCE_INTERACTION = 16,
}
