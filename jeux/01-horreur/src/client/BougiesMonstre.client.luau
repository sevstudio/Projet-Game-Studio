--!strict
--[[
	Rôle    : les lustres, chandeliers et autres flammes du manoir vacillent et faiblissent près du monstre, et les bougies du
	          HUD rougeoient quand il est près de NOUS (attribut local « Vacillement » du Player, 0 à 1, lu par HUD).
	          C'est un avertissement : on le voit venir avant de l'entendre. Purement visuel, chez chaque joueur.
	          Vacillement doux (bruit de Perlin, pas d'éclairs) ; « mouvement réduit » : elles baissent sans vaciller.
	          Chiffres : Shared/Reglages, VACILLE_*.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))

local PERIODE = 0.05
local MODELES = { Lustre = true, Chandelier = true, Cheminee = true, TableManger = true, Applique = true, LampeHuile = true }

local joueur = Players.LocalPlayer

-- 0 au bord de la portée, 1 tout contre lui ; la hauteur compte plus que la distance à plat
local function force(ecart: Vector3): number
	local distance = Vector3.new(ecart.X, ecart.Y * Reglages.VACILLE_ETAGE, ecart.Z).Magnitude
	return math.clamp(1 - distance / Reglages.VACILLE_PORTEE, 0, 1)
end
assert(force(Vector3.zero) == 1 and force(Vector3.new(0, 33, 0)) == 0 and force(Vector3.new(200, 0, 0)) == 0, "BougiesMonstre.force faux")

type Flamme = { base: number, graine: number, point: Vector3, basse: boolean }
local flammes: { [Light]: Flamme } = {}

local function suivre(objet: Instance)
	if not objet:IsA("Light") or flammes[objet] then
		return
	end
	local modele = objet:FindFirstAncestorWhichIsA("Model")
	local support = objet.Parent
	if modele and MODELES[modele.Name] and support then
		local point = if support:IsA("Attachment") then support.WorldPosition elseif support:IsA("BasePart") then support.Position else modele:GetPivot().Position
		flammes[objet] = { base = objet.Brightness, graine = math.random() * 1000, point = point, basse = false }
	end
end

local mobilier = workspace:WaitForChild("Mobilier")
mobilier.DescendantAdded:Connect(function(objet)
	task.defer(suivre, objet) -- le modèle complet d'abord (streaming)
end)
mobilier.DescendantRemoving:Connect(function(objet)
	flammes[objet :: any] = nil
end)
for _, objet in mobilier:GetDescendants() do
	suivre(objet)
end

while true do
	task.wait(PERIODE)
	local monstre = workspace:FindFirstChild("MonstreRodin")
	local racine = monstre and monstre:FindFirstChild("HumanoidRootPart")
	local ici = if racine and racine:IsA("BasePart") and monstre and monstre:GetAttribute("Present") == true then racine.Position else nil
	local t = os.clock() * Reglages.VACILLE_VITESSE
	for lumiere, f in flammes do
		local fo = if ici then force(ici - f.point) else 0
		if fo > 0 then
			-- le bruit va de 0 à 1 ; jamais éteinte : on doit pouvoir marcher
			local bruit = if GuiService.ReducedMotionEnabled then 0.6 else math.clamp(math.noise(t, f.graine) + 0.5, 0, 1)
			lumiere.Brightness = f.base * (1 - Reglages.VACILLE_BAISSE * math.sqrt(fo) * bruit)
			f.basse = true
		elseif f.basse then
			lumiere.Brightness = f.base
			f.basse = false
		end
	end

	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	local mienne = 0
	if ici and r and r:IsA("BasePart") and joueur:GetAttribute("EstMonstre") ~= true then
		mienne = force(ici - r.Position)
		if mienne > 0 and not GuiService.ReducedMotionEnabled then
			mienne *= 0.75 + 0.25 * math.noise(t, 7)
		end
	end
	mienne = math.floor(mienne * 20 + 0.5) / 20 -- par pas : le HUD n'est prévenu que d'un vrai changement
	if joueur:GetAttribute("Vacillement") ~= mienne then
		joueur:SetAttribute("Vacillement", mienne)
	end
end
