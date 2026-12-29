--!strict
--[[
	Rôle    : aides de la première partie de Ménage, une ligne chacune, au bon moment et une seule fois par joueur
	          (réglage gardé par TeleportService ; aucune pour qui a déjà des points de grade) : partir vers le
	          balai, nettoyer, combien il reste de taches, se cacher quand le monstre approche. La clé est déjà
	          annoncée par EffetCle. Elles attendent que le message en cours soit effacé ; « se cacher » passe devant.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Grades = require(Partage:WaitForChild("Grades"))
local ATTRIBUT_OUTIL = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils")).Reglages.ATTRIBUT_OUTIL
local Notification = require(script.Parent.Parent:WaitForChild("Outils"):WaitForChild("Notification") :: ModuleScript) :: any

local joueur = Players.LocalPlayer
local REGLAGE = "AidesVues"

local garde = TeleportService:GetTeleportSetting(REGLAGE)
local vues: { [string]: boolean } = if type(garde) == "table" then garde else {}
-- A déjà des points en entrant dans sa toute première partie de la session : pas d'aides. Décidé à la première
-- aide (les points sont alors chargés), une seule fois : ses premiers points du jour ne les coupent pas.
local veteran: boolean? = nil

-- Le sous-titre de Notification est-il effacé ?
local function libre(): boolean
	local ecran = (joueur :: any).PlayerGui:FindFirstChild("NotificationOutils")
	local message = ecran and ecran:FindFirstChild("Message")
	return not message or message.TextTransparency > 0.95
end

local function permises(): boolean
	return joueur:GetAttribute("EnJeu") == true and joueur:GetAttribute("EstMonstre") ~= true
		and workspace:GetAttribute("TypePartie") ~= "Chasse"
end

local function aider(cle: string, urgent: boolean?, valeur: number?)
	if vues[cle] or not permises() then
		return
	end
	if veteran == nil then
		local points = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
		veteran = garde == nil and type(points) == "number" and points > 0
	end
	if veteran then
		return
	end
	vues[cle] = true
	task.spawn(function()
		if not urgent then
			while not libre() or workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable do
				task.wait(0.3)
			end
		end
		if permises() then
			local texte = (Reglages.AIDES :: any)[cle] :: string
			Notification.afficher(if valeur then texte:format(valeur) else texte, Reglages.DUREE_AIDE)
			TeleportService:SetTeleportSetting(REGLAGE, vues)
		else
			vues[cle] = nil
		end
	end)
end

local function depart()
	if permises() then
		aider("depart")
	end
end
joueur:GetAttributeChangedSignal("EnJeu"):Connect(depart)
depart()

local function suivre(personnage: Model)
	personnage.ChildAdded:Connect(function(enfant)
		if enfant:IsA("Tool") and enfant:GetAttribute(ATTRIBUT_OUTIL) ~= nil then
			aider("outil")
		end
	end)
end
joueur.CharacterAdded:Connect(suivre)
if joueur.Character then
	suivre(joueur.Character)
end

joueur:GetAttributeChangedSignal("Vacillement"):Connect(function()
	local force = joueur:GetAttribute("Vacillement")
	if type(force) == "number" and force > Reglages.AIDE_PROXIMITE and joueur:GetAttribute("Cache") == nil then
		aider("monstre", true)
	end
end)

local dossier = workspace:WaitForChild("Taches")
local avant = dossier:GetAttribute("Restantes")
dossier:GetAttributeChangedSignal("Restantes"):Connect(function()
	local restantes = dossier:GetAttribute("Restantes")
	if type(restantes) == "number" and type(avant) == "number" and restantes < avant and restantes > 0 then
		aider("tache", false, restantes)
	end
	avant = restantes
end)
