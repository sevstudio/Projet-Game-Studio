--[[
	Rôle    : une nuit différente à chaque partie de Ménage (données : Shared/Nuits). Tire la nuit au
	          démarrage et à chaque remise en ordre du manoir (ServerStorage.ReinitialiserTaches),
	          jamais deux fois de suite la même, et l'écrit dans workspace « Nuit ». Pour les tests,
	          l'attribut workspace « NuitForcee » (nom d'une nuit) en impose une.
	          Orage : attribut « Tonnerre » vrai quelques secondes après chaque éclair.
	          Panne : les lustres d'un étage sont éteints (Light.Enabled seulement : BougiesMonstre
	          change la Brightness), rallumés à la fin de la partie. Rien en mode Chasse.
	          La durée et le bruit sont appliqués par Outils/Utilisations/Nettoyage.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nuits = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Nuits"))

local PERIODE = 0.5

local mobilier = workspace:WaitForChild("Mobilier")
local nuit: string? = nil
local eteintes: { [Light]: boolean } = {} -- lumières de la panne -> leur Enabled d'avant

local function tirer()
	local forcee = workspace:GetAttribute("NuitForcee")
	nuit = if type(forcee) == "string" and Nuits.NUITS[forcee] then forcee else Nuits.tirer(nuit)
	print("[Nuit] " .. tostring(nuit))
end

local function rallumer()
	for lumiere, avant in eteintes do
		lumiere.Enabled = avant
	end
	table.clear(eteintes)
end

-- Les lustres du rez-de-chaussée OU de l'étage ; chandeliers et appliques restent allumés
local function couper()
	local etage = mobilier:FindFirstChild(if math.random() < 0.5 then "RdC" else "Etage")
	if not etage then
		warn("Nuit : Workspace.Mobilier.RdC / Etage introuvable, pas de panne")
		return
	end
	for _, lumiere in etage:GetDescendants() do
		if lumiere:IsA("Light") then
			local modele = lumiere:FindFirstAncestorWhichIsA("Model")
			if modele and modele.Name == "Lustre" then
				eteintes[lumiere] = lumiere.Enabled
				lumiere.Enabled = false
			end
		end
	end
end

local reinitialiser = ServerStorage:FindFirstChild("ReinitialiserTaches")
if not (reinitialiser and reinitialiser:IsA("BindableEvent")) then
	reinitialiser = Instance.new("BindableEvent")
	reinitialiser.Name = "ReinitialiserTaches"
	reinitialiser.Parent = ServerStorage
end
;(reinitialiser :: BindableEvent).Event:Connect(tirer)
workspace:GetAttributeChangedSignal("NuitForcee"):Connect(tirer)
tirer()

local function enJeu(): boolean
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("EnJeu") == true then
			return true
		end
	end
	return false
end

local prochainEclair: number? = nil
local finTonnerre = 0

while true do
	local chasse = workspace:GetAttribute("TypePartie") == "Chasse"
	workspace:SetAttribute("Nuit", if chasse then nil else nuit)
	local encours = not chasse and enJeu()

	if encours and nuit == "Panne" then
		if next(eteintes) == nil then
			couper()
		end
	else
		rallumer()
	end

	local maintenant = os.clock()
	if encours and nuit == "Orage" then
		if not prochainEclair then
			prochainEclair = maintenant + math.random(Nuits.ECLAIR_MIN, Nuits.ECLAIR_MAX)
		elseif maintenant >= prochainEclair then
			finTonnerre = maintenant + Nuits.DUREE_TONNERRE
			prochainEclair = maintenant + math.random(Nuits.ECLAIR_MIN, Nuits.ECLAIR_MAX)
		end
	else
		prochainEclair, finTonnerre = nil, 0
	end
	workspace:SetAttribute("Tonnerre", if maintenant < finTonnerre then true else nil)
	task.wait(PERIODE)
end
