--!strict
--[[
	Rôle    : les pièces du manoir (zones au sol, en studs) : Pieces.nom(position) donne le nom de la pièce.
	          Rez-de-chaussée sous Y_ETAGE, étage au-dessus. nil hors du manoir.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Y_ETAGE = 32

-- { nom, x1, x2, z1, z2 }
type Zone = { any }
local REZ: { Zone } = {
	{ "Salon", 0, 89, 0, 79 },
	{ "Cuisine", 89, 160, 0, 79 },
	{ "Réserve", 160, 213, 0, 79 },
	{ "Escalier", 213, 255, 0, 79 },
	{ "Garage", 255, 362, 0, 79 },
	{ "Couloir", 0, 362, 79, 139 },
	{ "Salle à manger", 0, 144, 139, 220 },
	{ "Hall d'entrée", 144, 255, 139, 223 },
	{ "Toilettes", 255, 312, 139, 207 },
	{ "Salle de bains", 312, 362, 139, 207 },
}
local ETAGE: { Zone } = {
	{ "Chambre du maître", 0, 142, 0, 79 },
	{ "Couloir de l'étage", 142, 213, 0, 79 },
	{ "Couloir de l'étage", 0, 362, 79, 139 },
	{ "Escalier", 213, 255, 0, 79 },
	{ "Salle de billard", 255, 362, 0, 79 },
	{ "Salle d'eau", 0, 63, 139, 220 },
	{ "Toilettes de l'étage", 63, 144, 139, 220 },
	{ "Grenier", 144, 255, 139, 223 },
	{ "Chambre des invités", 255, 312, 139, 207 },
	{ "Chambre d'enfant", 312, 362, 139, 207 },
}

local Pieces = {}

function Pieces.nom(position: Vector3): string?
	for _, z in if position.Y < Y_ETAGE then REZ else ETAGE do
		if position.X >= z[2] and position.X < z[3] and position.Z >= z[4] and position.Z < z[5] then
			return z[1]
		end
	end
	return nil
end

assert(Pieces.nom(Vector3.new(10, 5, 10)) == "Salon" and Pieces.nom(Vector3.new(10, 40, 10)) == "Chambre du maître", "Pieces : étage faux")
assert(Pieces.nom(Vector3.new(199, 5, 200)) == "Hall d'entrée" and Pieces.nom(Vector3.new(-5, 5, 10)) == nil, "Pieces : zone fausse")

return table.freeze(Pieces)
