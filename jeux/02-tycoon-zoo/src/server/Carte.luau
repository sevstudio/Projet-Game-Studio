--[[
	Rôle    : accès au décor fixe (shared/Monde) : positions des terrains, canons, zones et
	          classement. Garde le monde posé dans la place, sauf s'il date d'une autre version.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Monde = require(ReplicatedStorage.Shared.Monde)

local Carte = {}

Carte.LARGEUR = Monde.LARGEUR
Carte.LONGUEUR = Monde.LONGUEUR
Carte.origine = Monde.origine
Carte.portail = Monde.portail

-- Canon : tube incliné de 40°, bouche vers -Z (assets/halteres_canons.json).
function Carte.canon(i: number): CFrame -- point au sol, regard = sens du tir
	return CFrame.new(Monde.canon(i))
end

function Carte.pied(i: number): Vector3 -- au sol, derrière le canon
	return Carte.canon(i) * Vector3.new(0, 0, 10)
end

function Carte.bouche(i: number): CFrame -- racine du personnage dans le tube
	return Carte.canon(i) * CFrame.new(0, 4.25, 0) * CFrame.Angles(math.rad(40), 0, 0) * CFrame.new(0, 0, -1) -- axe des modèles canon_<i>
end

local tableau: TextLabel

function Carte.ecrireClassement(texte: string)
	tableau.Text = texte
end

-- Tableau de tous les serveurs : genre = « Argent » ou « Force », lignes = { { nom, valeur } }.
function Carte.ecrireTop(genre: string, lignes: { { nom: string, valeur: string } })
	local cadre = workspace.Monde["Top" .. genre]:FindFirstChildOfClass("SurfaceGui")
	for i = 1, 10 do
		local l = lignes[i]
		cadre["Nom" .. i].Text = i .. ". " .. (if l then l.nom else "…")
		cadre["Valeur" .. i].Text = if l then l.valeur else ""
	end
end

function Carte.construire()
	local pose = workspace:FindFirstChild("Monde")
	if not pose or not workspace:FindFirstChild("Carte") or pose:GetAttribute("Version") ~= Monde.signature() then
		Monde.construire()
	end
	tableau = workspace.Monde.Classement:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel")
end

return Carte
