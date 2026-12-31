--[[
	Rôle    : tout ce qui se vend en Robux, plus le calendrier gratuit. Le prix affiché vient toujours de
	          Roblox (client/Boutiques) ; `prix` sert à créer l'article et de repli à l'écran.
	          Pass = pour toujours, un seul achat ; produit = achetable plusieurs fois.
	          id = numéro de l'article sur Roblox (nil : pas en vente). Ne jamais en inventer.
	          hasard = l'article change des chances de tirage, ou donne de l'argent du jeu qui peut payer des
	          œufs au hasard : interdit dans certains pays (PolicyService).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local rgb = Color3.fromRGB

local Boutique = {}

-- Animaux uniques : jamais dans un œuf du jeu. L'achat donne CET animal. mult = son revenu, en fois celui du
-- meilleur animal normal du joueur (Economie.majUniques) : voir aussi Especes.UNIQUES.
Boutique.ANIMAUX = {
	{ cle = "u_axolotl", genre = "animal", prix = 99 },
	{ cle = "u_kitsune", genre = "animal", prix = 199 },
	{ cle = "u_ours", genre = "animal", prix = 349 },
	{ cle = "u_dragon", genre = "animal", prix = 499 },
	{ cle = "u_lion", genre = "animal", prix = 799 },
}

-- Chance pour toujours, sur tous les œufs. Elles se multiplient entre elles.
Boutique.CHANCES = {
	{ cle = "chance2", genre = "chance", pass = true, hasard = true, mult = 2, prix = 199, nom = "Chance ×2", couleur = rgb(76, 200, 60) },
	{ cle = "chance5", genre = "chance", pass = true, hasard = true, mult = 5, prix = 499, nom = "Chance ×5", couleur = rgb(46, 150, 255) },
	{ cle = "chance10", genre = "chance", pass = true, hasard = true, mult = 10, prix = 999, nom = "Chance ×10", couleur = rgb(226, 60, 160) },
}

-- Canons uniques : modèles canon_101 à canon_103. Seul le plus chanceux possédé compte, au canon seulement.
Boutique.CANONS = {
	{ cle = "canon101", genre = "canon", pass = true, hasard = true, rang = 101, mult = 3, prix = 299, nom = "Canon Porte-Bonheur", couleur = rgb(60, 190, 80) },
	{ cle = "canon102", genre = "canon", pass = true, hasard = true, rang = 102, mult = 7, prix = 599, nom = "Canon Phénix", couleur = rgb(240, 80, 40) },
	{ cle = "canon103", genre = "canon", pass = true, hasard = true, rang = 103, mult = 15, prix = 1299, nom = "Canon Stellaire", couleur = rgb(130, 70, 235) },
}

-- Offres du jour : la première est toujours là, deux autres changent chaque jour (minuit UTC).
-- duree : secondes de jeu (le temps s'arrête quand on quitte) ; secondes : secondes de revenu.
Boutique.OFFRES = {
	{ cle = "jour_c2_1h", genre = "temps", hasard = true, mult = 2, duree = 3600, prix = 19, nom = "Chance ×2 pendant 1 h", couleur = rgb(76, 200, 60) },
	{ cle = "jour_c2_3h", genre = "temps", hasard = true, mult = 2, duree = 3 * 3600, prix = 59, nom = "Chance ×2 pendant 3 h", couleur = rgb(20, 180, 170) },
	{ cle = "jour_argent2", genre = "argent", hasard = true, secondes = 2 * 3600, prix = 29, nom = "2 h de revenu", couleur = rgb(255, 170, 30) },
	{ cle = "jour_c5_1h", genre = "temps", hasard = true, mult = 5, duree = 3600, prix = 69, nom = "Chance ×5 pendant 1 h", couleur = rgb(46, 150, 255) },
	{ cle = "jour_argent8", genre = "argent", hasard = true, secondes = 8 * 3600, prix = 89, nom = "8 h de revenu", couleur = rgb(235, 70, 150) },
	{ cle = "jour_c10_30m", genre = "temps", hasard = true, mult = 10, duree = 1800, prix = 69, nom = "Chance ×10 pendant 30 min", couleur = rgb(160, 60, 235) },
}

-- Coffres d'argent : fixe = { montant des trois quarts du jeu, montant de la fin, dès la zone ARGENT_FIN_ZONE } ;
-- jamais moins que `secondes` de revenu, pour rester utile tout au bout (Economie.gainArgent).
-- Repères : haltère 73 à 1e41 $, 79 à 1e44, 85 à 1e47, 92 à 1e50, 98 à 1e53, 100 à 1e56.
Boutique.ARGENTS = {
	{ cle = "argent_1", genre = "argent", hasard = true, fixe = { 1e41, 1e50 }, secondes = 12 * 3600, prix = 99, nom = "Sac d'argent", couleur = rgb(76, 200, 60) },
	{ cle = "argent_2", genre = "argent", hasard = true, fixe = { 1e44, 1e53 }, secondes = 48 * 3600, prix = 249, nom = "Coffre d'argent", couleur = rgb(46, 150, 255) },
	{ cle = "argent_3", genre = "argent", hasard = true, fixe = { 1e47, 1e56 }, secondes = 120 * 3600, prix = 499, nom = "Montagne d'argent", couleur = rgb(255, 170, 30) },
}
-- Revenu du zoo multiplié ; le temps s'arrête quand on quitte, comme pour la chance.
Boutique.ARGENTS_TEMPS = {
	{ cle = "argent_x2", genre = "argentTemps", hasard = true, mult = 2, duree = 3600, prix = 19, nom = "Argent ×2 pendant 1 h", couleur = rgb(20, 180, 170) },
	{ cle = "argent_x5", genre = "argentTemps", hasard = true, mult = 5, duree = 1800, prix = 39, nom = "Argent ×5 pendant 30 min", couleur = rgb(235, 70, 150) },
	{ cle = "argent_x10", genre = "argentTemps", hasard = true, mult = 10, duree = 1800, prix = 69, nom = "Argent ×10 pendant 30 min", couleur = rgb(160, 60, 235) },
}

-- Force : celle qu'on lit à l'écran (FORCE_AFFICHEE au maximum, 100 000 = 7 zones). Du plus petit au plus gros.
Boutique.FORCES = {
	{ cle = "force_1", genre = "force", hasard = true, force = 1e5, prix = 99, nom = "Force +100K", couleur = rgb(76, 200, 60) },
	{ cle = "force_2", genre = "force", hasard = true, force = 5e5, prix = 399, nom = "Force +500K", couleur = rgb(46, 150, 255) },
	{ cle = "force_3", genre = "force", hasard = true, force = 1e6, prix = 699, nom = "Force +1M", couleur = rgb(235, 60, 50) },
}
-- Force en plus au canon seulement : on vole plus loin tant que le temps dure.
Boutique.FORCES_TEMPS = {
	{ cle = "force_t1", genre = "forceTemps", hasard = true, force = 1e5, duree = 900, prix = 19, nom = "+100K pendant 15 min", couleur = rgb(20, 180, 170) },
	{ cle = "force_t2", genre = "forceTemps", hasard = true, force = 2e5, duree = 900, prix = 39, nom = "+200K pendant 15 min", couleur = rgb(235, 70, 150) },
	{ cle = "force_t3", genre = "forceTemps", hasard = true, force = 5e5, duree = 900, prix = 69, nom = "+500K pendant 15 min", couleur = rgb(160, 60, 235) },
}

-- Calendrier de connexion, gratuit : sept cadeaux, puis il recommence. Un jour manqué ne fait rien perdre.
-- L'animal du jour 7 ne se gagne qu'une fois : ensuite, `secondes` de revenu.
Boutique.CALENDRIER = {
	{ secondes = 600 },
	{ mult = 2, duree = 900 },
	{ secondes = 1800 },
	{ mult = 2, duree = 1800 },
	{ secondes = 3600 },
	{ mult = 5, duree = 1800 },
	{ animal = "u_dodo", secondes = 3 * 3600 },
}

-- Numéros des articles créés sur Roblox (passes et produits de l'univers 10797176989).
local IDS: { [string]: number } = {
	-- pass
	chance2 = 2135426193,
	chance5 = 2136058569,
	chance10 = 2136058570,
	canon101 = 2135787125,
	canon102 = 2135372247,
	canon103 = 2135709094,
	-- produits
	u_axolotl = 3757032962,
	u_kitsune = 3757033318,
	u_ours = 3757033338,
	u_dragon = 3757033357,
	u_lion = 3757033387,
	jour_c2_1h = 3757033410,
	jour_c2_3h = 3757033428,
	jour_c5_1h = 3757033461,
	jour_c10_30m = 3757033483,
	jour_argent2 = 3757033503,
	jour_argent8 = 3757033530,
	argent_1 = 3757304503,
	argent_2 = 3757304883,
	argent_3 = 3757304908,
	argent_x2 = 3757304928,
	argent_x5 = 3757304958,
	argent_x10 = 3757304986,
	force_1 = 3757305015,
	force_2 = 3757305042,
	force_3 = 3757305071,
	force_t1 = 3757305085,
	force_t2 = 3757305113,
	force_t3 = 3757305138,
}

Boutique.parCle = {}
Boutique.parId = {} -- [« pass:<id> » ou « produit:<id> »]
for _, liste in { Boutique.ANIMAUX, Boutique.CHANCES, Boutique.CANONS, Boutique.OFFRES, Boutique.ARGENTS, Boutique.ARGENTS_TEMPS, Boutique.FORCES, Boutique.FORCES_TEMPS } do
	for _, o in liste :: { any } do
		o.id = IDS[o.cle]
		Boutique.parCle[o.cle] = o
		if o.id then
			Boutique.parId[(if o.pass then "pass:" else "produit:") .. o.id] = o
		end
	end
end

-- Les trois offres d'un jour (numéro : os.time() // 86400).
function Boutique.duJour(numero: number): { any }
	local autres = #Boutique.OFFRES - 1
	return { Boutique.OFFRES[1], Boutique.OFFRES[2 + numero * 2 % autres], Boutique.OFFRES[2 + (numero * 2 + 1) % autres] }
end

return Boutique
