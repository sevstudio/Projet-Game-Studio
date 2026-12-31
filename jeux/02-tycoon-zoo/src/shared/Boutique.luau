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
	{ cle = "jour_c2_1h", genre = "temps", hasard = true, mult = 2, duree = 3600, prix = 29, nom = "Chance ×2 pendant 1 h", couleur = rgb(76, 200, 60) },
	{ cle = "jour_c2_3h", genre = "temps", hasard = true, mult = 2, duree = 3 * 3600, prix = 69, nom = "Chance ×2 pendant 3 h", couleur = rgb(20, 180, 170) },
	{ cle = "jour_argent2", genre = "argent", hasard = true, secondes = 2 * 3600, prix = 39, nom = "2 h de revenu", couleur = rgb(255, 170, 30) },
	{ cle = "jour_c5_1h", genre = "temps", hasard = true, mult = 5, duree = 3600, prix = 79, nom = "Chance ×5 pendant 1 h", couleur = rgb(46, 150, 255) },
	{ cle = "jour_argent8", genre = "argent", hasard = true, secondes = 8 * 3600, prix = 99, nom = "8 h de revenu", couleur = rgb(235, 70, 150) },
	{ cle = "jour_c10_30m", genre = "temps", hasard = true, mult = 10, duree = 1800, prix = 79, nom = "Chance ×10 pendant 30 min", couleur = rgb(160, 60, 235) },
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
}

Boutique.parCle = {}
Boutique.parId = {} -- [« pass:<id> » ou « produit:<id> »]
for _, liste in { Boutique.ANIMAUX, Boutique.CHANCES, Boutique.CANONS, Boutique.OFFRES } do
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
