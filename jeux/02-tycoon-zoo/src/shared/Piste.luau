--[[
	Rôle    : géométrie de la piste visible des zones (le canon tire vers -Z, zone après zone).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Piste = {}

Piste.DEBUT_Z = -600 -- entrée de la zone 1, devant les canons
Piste.LONGUEUR = 240 -- studs par zone
Piste.LARGEUR = 80 -- couloir de vol
Piste.NB = 70

-- Zone de rang i : z d'entrée (le plus proche des canons).
function Piste.entree(i: number): number
	return Piste.DEBUT_Z - (i - 1) * Piste.LONGUEUR
end

-- Aire d'atterrissage, au sol, sans rotation.
function Piste.aire(i: number): CFrame
	return CFrame.new(0, 0, Piste.entree(i) - 120)
end

-- Nid de la maman endormie, au sol.
function Piste.nid(i: number): CFrame
	return Piste.aire(i) * CFrame.new(0, 0, -60)
end

-- Rang de la zone à la profondeur z (0 : avant la piste).
function Piste.zoneA(z: number): number
	if z > Piste.DEBUT_Z then
		return 0
	end
	return math.min(Piste.NB, math.floor((Piste.DEBUT_Z - z) / Piste.LONGUEUR) + 1)
end

return Piste
