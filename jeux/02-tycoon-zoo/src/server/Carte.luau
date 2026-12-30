--[[
	Rôle    : construit le décor fixe : rue, 4 terrains collés, portails, point de départ, mondes
	          d'œufs (un nid par terrain) et panneau de classement.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Especes = require(ReplicatedStorage.Shared.Especes)
local Construction = require(ReplicatedStorage.Shared.Construction)
local Creature = require(ReplicatedStorage.Shared.Creature)

local bloc = Construction.bloc
local rgb = Color3.fromRGB

local Carte = {}

Carte.LARGEUR = 90
Carte.LONGUEUR = 160

-- Origine d'un terrain : milieu de sa façade, au sol. +Z va vers le fond.
function Carte.origine(i: number): Vector3
	return Vector3.new((i - 2.5) * Carte.LARGEUR, 0, 0)
end

function Carte.portail(i: number): Vector3
	return Carte.origine(i) + Vector3.new(24, 4, -12)
end

local function centreMonde(monde: number, i: number): Vector3
	return Vector3.new((i - 2.5) * 90, 0, -700 * monde)
end

function Carte.atterrissage(monde: number, i: number): Vector3
	return centreMonde(monde, i) + Vector3.new(0, 4, 18)
end

local mondes = {} -- [monde][terrain] = { maman, oeuf }

function Carte.nid(monde: number, i: number)
	return mondes[monde][i]
end

local tableau: TextLabel

function Carte.ecrireClassement(texte: string)
	tableau.Text = texte
end

local function arbre(parent, p: Vector3, feuille: Color3)
	bloc(parent, "Tronc", Vector3.new(2, 8, 2), p + Vector3.new(0, 4, 0), rgb(110, 75, 45))
	bloc(parent, "Feuilles", Vector3.new(8, 6, 8), p + Vector3.new(0, 10, 0), feuille)
	bloc(parent, "Feuilles", Vector3.new(5, 3, 5), p + Vector3.new(0, 14, 0), feuille)
end

local function construireMonde(dossier, monde: number)
	local lune = monde == 2
	local sol = if lune then rgb(150, 145, 190) else rgb(125, 195, 90)
	mondes[monde] = {}
	for i = 1, 4 do
		local c = centreMonde(monde, i)
		bloc(dossier, "Ile", Vector3.new(74, 4, 74), c + Vector3.new(0, -2, 0), sol)
		bloc(dossier, "Dessous", Vector3.new(60, 14, 60), c + Vector3.new(0, -11, 0), if lune then rgb(80, 70, 130) else rgb(125, 90, 60))
		-- murs invisibles : on ne tombe pas de l'île
		for _, m in { { 0, 37, 74, 1 }, { 0, -37, 74, 1 }, { 37, 0, 1, 74 }, { -37, 0, 1, 74 } } do
			local mur = bloc(dossier, "Mur", Vector3.new(m[3], 30, m[4]), c + Vector3.new(m[1], 15, m[2]), sol)
			mur.Transparency = 1
		end
		for _, d in { Vector3.new(-29, 0, -26), Vector3.new(29, 0, -20), Vector3.new(-28, 0, 24), Vector3.new(30, 0, 27) } do
			if lune then
				bloc(dossier, "Cristal", Vector3.new(4, 12, 4), CFrame.new(c + d + Vector3.new(0, 5, 0)) * CFrame.Angles(0.2, 0.7, 0.15), rgb(150, 240, 250), Enum.Material.Neon).Transparency = 0.2
			else
				arbre(dossier, c + d, rgb(60, 140, 60))
			end
		end
		-- le nid et la maman
		local n = c + Vector3.new(0, 0, -6)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			bloc(dossier, "Brindille", Vector3.new(4, 1.6, 2), CFrame.new(n + Vector3.new(math.cos(a) * 7, 0.8, math.sin(a) * 7)) * CFrame.Angles(0, -a + math.pi / 2, 0),
				if lune then rgb(90, 80, 140) else rgb(150, 110, 60))
		end
		local oeuf = Creature.oeuf(CFrame.new(n), if lune then rgb(140, 120, 255) else rgb(255, 180, 70), 1.4, dossier)
		local maman = Creature.creer(if lune then "leviathan" else "panda", if lune then 2.4 else 2.8,
			CFrame.new(n + Vector3.new(0, 0, -16)) * CFrame.Angles(0, math.pi, 0), dossier)
		maman.Name = "Maman"
		local zzz = Construction.etiquette(maman.PrimaryPart, "Zzz…", 9, 200)
		mondes[monde][i] = { maman = maman, oeuf = oeuf, zzz = zzz }
	end
	local panneau = bloc(dossier, "Panneau", Vector3.new(40, 8, 1), Vector3.new(0, 26, -700 * monde - 46), rgb(40, 40, 60))
	Construction.ecrire(panneau, Enum.NormalId.Back, Especes.MONDES[monde].nom)
end

function Carte.construire()
	local ancien = workspace:FindFirstChild("Baseplate")
	if ancien then
		ancien:Destroy()
	end
	for _, c in workspace:GetChildren() do
		if c:IsA("SpawnLocation") then
			c:Destroy()
		end
	end
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = rgb(150, 150, 160)

	local dossier = Instance.new("Folder")
	dossier.Name = "Carte"
	dossier.Parent = workspace

	bloc(dossier, "Herbe", Vector3.new(460, 4, 300), Vector3.new(0, -2.2, 60), rgb(100, 165, 80))
	bloc(dossier, "Rue", Vector3.new(380, 0.4, 36), Vector3.new(0, -0.1, -22), rgb(95, 95, 105))
	for x = -180, 180, 24 do
		bloc(dossier, "Ligne", Vector3.new(10, 0.1, 1), Vector3.new(x, 0.15, -26), rgb(240, 220, 120))
	end

	for i = 1, 4 do
		local o = Carte.origine(i)
		bloc(dossier, "Terrain", Vector3.new(Carte.LARGEUR - 1, 0.4, Carte.LONGUEUR), o + Vector3.new(0, 0, Carte.LONGUEUR / 2), rgb(130, 190, 90))
		bloc(dossier, "Allee", Vector3.new(10, 0.1, 150), o + Vector3.new(0, 0.22, 74), rgb(215, 195, 150))
		-- haies entre voisins (basses : on se compare)
		for _, x in { -Carte.LARGEUR / 2, Carte.LARGEUR / 2 } do
			bloc(dossier, "Haie", Vector3.new(1, 3, Carte.LONGUEUR), o + Vector3.new(x, 1.5, Carte.LONGUEUR / 2), rgb(60, 120, 60))
		end
		bloc(dossier, "HaieFond", Vector3.new(Carte.LARGEUR, 3, 1), o + Vector3.new(0, 1.5, Carte.LONGUEUR), rgb(60, 120, 60))
		-- portail de lancement
		local p = Carte.portail(i)
		for _, x in { -5, 5 } do
			bloc(dossier, "Montant", Vector3.new(2, 12, 2), p + Vector3.new(x, 2, 0), rgb(90, 70, 160))
		end
		bloc(dossier, "Linteau", Vector3.new(14, 2, 2), p + Vector3.new(0, 9, 0), rgb(90, 70, 160))
		arbre(dossier, o + Vector3.new(-40, 0, 6), rgb(70, 150, 70))
		arbre(dossier, o + Vector3.new(40, 0, 154), rgb(70, 150, 70))
	end

	local depart = Instance.new("SpawnLocation")
	depart.Anchored = true
	depart.Size = Vector3.new(12, 1, 12)
	depart.Position = Vector3.new(0, 0.3, -30)
	depart.Color = rgb(255, 210, 90)
	depart.Duration = 0
	depart.Parent = dossier

	local panneau = bloc(dossier, "Classement", Vector3.new(30, 14, 1), Vector3.new(0, 12, -48), rgb(35, 35, 50))
	for _, x in { -12, 12 } do
		bloc(dossier, "Pied", Vector3.new(1.5, 6, 1.5), Vector3.new(x, 2.5, -48), rgb(60, 60, 70))
	end
	tableau = Construction.ecrire(panneau, Enum.NormalId.Back, "Classement des zoos")

	construireMonde(dossier, 1)
	construireMonde(dossier, 2)
end

return Carte
