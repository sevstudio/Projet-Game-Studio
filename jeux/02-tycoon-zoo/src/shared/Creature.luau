--[[
	Rôle    : construit un animal (ou un œuf) avec des cubes. Pour les remplacer plus tard par de
	          vrais modèles, seule cette fabrique change.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Especes = require(Shared.Especes)
local Reglages = require(Shared.Reglages)
local Construction = require(script.Parent.Construction)

local NOIR = Color3.fromRGB(20, 20, 25)

local Creature = {}

-- cf = point au sol, l'animal regarde vers -Z du repère.
function Creature.creer(espece: string, echelle: number, cf: CFrame, parent: Instance): Model
	local e = Especes.ANIMAUX[espece]
	local rarete = Reglages.RARETES[e.rarete]
	local s = rarete.taille * echelle
	local modele = Instance.new("Model")
	modele.Name = espece

	local function cube(tx, ty, tz, x, y, z, couleur, materiau)
		local p = Construction.bloc(modele, "Cube", Vector3.new(tx, ty, tz) * s, cf * CFrame.new(x * s, y * s, z * s), couleur, materiau)
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		return p
	end

	local brillant = if e.rarete >= 5 then Enum.Material.Neon else nil
	modele.PrimaryPart = cube(2, 1.6, 2.6, 0, 1.4, 0, e.corps) -- corps
	cube(1.6, 1.4, 1.4, 0, 2.6, -1.4, e.corps) -- tête
	for _, x in { -0.4, 0.4 } do
		cube(0.3, 0.35, 0.1, x, 2.8, -2.11, NOIR)
	end
	for _, x in { -0.65, 0.65 } do
		for _, z in { -0.85, 0.85 } do
			cube(0.55, 0.6, 0.55, x, 0.3, z, e.accent)
		end
	end

	local t = e.trait
	if t == "bec" then
		cube(0.7, 0.35, 0.6, 0, 2.3, -2.3, e.accent)
		cube(0.3, 0.6, 0.3, 0, 3.6, -1.4, e.accent)
	elseif t == "yeux" then
		for _, x in { -0.5, 0.5 } do
			cube(0.6, 0.6, 0.6, x, 3.5, -1.5, e.accent)
			cube(0.25, 0.25, 0.1, x, 3.55, -1.82, NOIR)
		end
	elseif t == "oreilles" then
		for _, x in { -0.6, 0.6 } do
			cube(0.5, 0.7, 0.4, x, 3.6, -1.2, e.accent)
		end
		cube(0.6, 0.6, 1.2, 0, 1.7, 1.8, e.accent)
	elseif t == "ailes" then
		for _, x in { -1.6, 1.6 } do
			cube(1.4, 0.25, 1.4, x, 2.1, 0.2, e.accent, brillant)
		end
		cube(0.5, 0.5, 1.4, 0, 1.5, 1.9, e.corps)
	elseif t == "antenne" then
		cube(0.15, 0.9, 0.15, 0, 3.7, -1.4, e.accent)
		cube(0.45, 0.45, 0.45, 0, 4.3, -1.4, e.accent, Enum.Material.Neon)
	elseif t == "pinces" then
		for _, x in { -1.5, 1.5 } do
			cube(0.8, 0.8, 1, x, 1.6, -1.4, e.accent, Enum.Material.Glass)
		end
	elseif t == "corne" then
		cube(0.35, 1.2, 0.35, 0, 3.8, -1.6, e.accent, Enum.Material.Neon)
		cube(0.4, 1.2, 1.6, 0, 2.7, -0.4, e.accent)
	elseif t == "crete" then
		for i = 0, 3 do
			cube(0.3, 0.9 - i * 0.12, 0.45, 0, 2.6 - i * 0.12, -0.6 + i * 0.6, e.accent, Enum.Material.Neon)
		end
		cube(1, 0.8, 1.6, 0, 1.3, 2.1, e.corps)
	end
	modele.Parent = parent
	return modele
end

function Creature.oeuf(cf: CFrame, couleur: Color3, echelle: number, parent: Instance): Model
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"
	local tranches = { { 1.8, 0.5, 0.25 }, { 2.6, 0.9, 0.95 }, { 2.8, 0.9, 1.85 }, { 2.3, 0.8, 2.7 }, { 1.4, 0.6, 3.4 } }
	for i, t in tranches do
		local p = Construction.bloc(modele, "Coquille", Vector3.new(t[1], t[2], t[1]) * echelle, cf * CFrame.new(0, t[3] * echelle, 0),
			if i % 2 == 0 then couleur else Color3.fromRGB(250, 245, 230))
		p.CanCollide = false
		if i == 3 then
			modele.PrimaryPart = p
		end
	end
	modele.Parent = parent
	return modele
end

return Creature
