--!strict
--[[
	Rôle    : mesure où les nouveaux joueurs s'arrêtent (entonnoir « première partie » de Roblox, visible dans
	          Creator Hub > Analytics). Une étape par moment clé, dans l'ordre. Roblox ne compte chaque étape
	          qu'une fois par joueur, et ignore tout ce qui vient de Studio : visible seulement en jeu publié.
	          Aucune donnée personnelle : seulement le numéro et le nom de l'étape.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Definitions = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Outils"):WaitForChild("DefinitionsOutils"))
local evenements = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur")).obtenir()

if RunService:IsStudio() then
	return
end

local function etape(joueur: Player, numero: number, nom: string)
	local ok, err = pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, joueur, numero, nom)
	if not ok then
		warn("Statistiques : " .. tostring(err))
	end
end

local function suivre(joueur: Player)
	etape(joueur, 1, "Arrivee au lobby")
	joueur:GetAttributeChangedSignal("EnJeu"):Connect(function()
		if joueur:GetAttribute("EnJeu") == true then
			etape(joueur, 2, "Partie commencee")
		end
	end)
	joueur:GetAttributeChangedSignal("Cle"):Connect(function()
		if joueur:GetAttribute("Cle") == true then
			etape(joueur, 5, "Cle ramassee")
		end
	end)
end
Players.PlayerAdded:Connect(suivre)
for _, joueur in Players:GetPlayers() do
	task.spawn(suivre, joueur)
end

evenements.outilDonne.Event:Connect(function(joueur: Player, idOutil: string)
	if idOutil == Definitions.Reglages.OUTIL_DE_DEPART then -- l'aspirateur acheté est redonné dès le lobby
		etape(joueur, 3, "Balai pris")
	end
end)
evenements.termine.Event:Connect(function(joueur: Player)
	etape(joueur, 4, "Premiere tache nettoyee")
end)
workspace:GetAttributeChangedSignal("PorteOuverte"):Connect(function()
	if workspace:GetAttribute("PorteOuverte") == true then
		for _, joueur in Players:GetPlayers() do
			if joueur:GetAttribute("EnJeu") == true and joueur:GetAttribute("EstMonstre") ~= true then
				etape(joueur, 6, "Victoire")
			end
		end
	end
end)
