--!strict
--[[
	Rôle    : grades de ménage : barème des points, seuils et couleurs. Aucun avantage en jeu : un titre au-dessus
	          de la tête dans le lobby et une lueur sur le balai.
	          Lu par server/Grades.server (points, sauvegarde) et les écrans du client.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

export type Grade = { nom: string, seuil: number, couleur: Color3 }

-- Une partie gagnée à deux en Normal rapporte environ 200 points : les seuils s'espacent peu à peu.
local LISTE: { Grade } = {
	{ nom = "Apprenti balayeur", seuil = 0, couleur = Color3.fromRGB(176, 164, 148) },
	{ nom = "Valet de pied", seuil = 150, couleur = Color3.fromRGB(196, 140, 92) },
	{ nom = "Domestique", seuil = 500, couleur = Color3.fromRGB(120, 176, 140) },
	{ nom = "Intendant", seuil = 1200, couleur = Color3.fromRGB(110, 160, 214) },
	{ nom = "Majordome", seuil = 2500, couleur = Color3.fromRGB(176, 128, 220) },
	{ nom = "Maître des clés", seuil = 5000, couleur = Color3.fromRGB(240, 192, 92) },
	{ nom = "Légende du manoir", seuil = 10000, couleur = Color3.fromRGB(236, 78, 72) },
}

local Grades = {
	LISTE = LISTE,
	ATTRIBUT_POINTS = "PointsMenage", -- sur le Player : total
	ATTRIBUT_PARTIE = "PointsPartie", -- sur le Player : gagnés dans cette partie
	POINTS_TACHE = 10,
	POINTS_VICTOIRE = table.freeze({ Facile = 50, Normal = 100, Difficile = 200 }),
	POINTS_CHASSE_PROIE = 60,   -- manche de Chasse gagnée (4 min) : jauge pleine
	POINTS_CHASSE_MONSTRE = 60, -- manche gagnée par le monstre
	PERIODE_SAUVEGARDE = 60,
}

-- Rang du grade atteint avec ces points (1 = le premier)
function Grades.rang(points: number): number
	local rang = 1
	for i, g in LISTE do
		if points >= g.seuil then
			rang = i
		end
	end
	return rang
end
assert(Grades.rang(0) == 1 and Grades.rang(149) == 1 and Grades.rang(150) == 2 and Grades.rang(1e9) == #LISTE, "Grades.rang faux")

-- Avancement vers le grade suivant (0 à 1 ; 1 au dernier grade) et points qui manquent
function Grades.progression(points: number): (number, number)
	local rang = Grades.rang(points)
	local suivant = LISTE[rang + 1]
	if not suivant then
		return 1, 0
	end
	local base = LISTE[rang].seuil
	return (points - base) / (suivant.seuil - base), suivant.seuil - points
end
do
	local part, manque = Grades.progression(325)
	assert(part == 0.5 and manque == 175, "Grades.progression faux")
end

return table.freeze(Grades)
