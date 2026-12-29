--!strict
--[[
	Rôle    : aide quand il reste peu de taches. S'il en reste au plus Reglages.SEUIL_AIDE_TACHES, qu'aucune
	          n'est finie pendant Reglages.DELAI_AIDE_TACHE secondes et que le mode le permet
	          (Modes.aideDerniereTache), le serveur pose l'attribut « PositionDerniereTache » (Vector3) sur
	          workspace : la tache restante la plus proche d'un joueur ; le client (Taches/VisibiliteTaches) montre alors les flèches au sol.
	          Retiré dès que le compteur change (tache nettoyée, partie relancée).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-14 (modifié : 2026-12-29, dès 3 taches restantes, dans tous les modes)
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Modes = require(Partage:WaitForChild("Modes"))
local ReglagesTaches = require(Partage:WaitForChild("Taches"):WaitForChild("ReglagesTaches"))
local DefinitionsOutils = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils"))

local ATTRIBUT = "PositionDerniereTache"
local taches = workspace:WaitForChild(ReglagesTaches.NOM_DOSSIER)
local generation = 0

-- Tache encore sale la plus proche d'un joueur du manoir (l'étage compte double, comme pour le monstre)
local function tacheProche(): Vector3?
	local meilleure: Vector3?, distance = nil, math.huge
	for _, tache in CollectionService:GetTagged(DefinitionsOutils.Reglages.TAG_NETTOYABLE) do
		if tache:IsA("Model") and tache:IsDescendantOf(taches) then
			local position = tache:GetPivot().Position
			meilleure = meilleure or position
			for _, joueur in Players:GetPlayers() do
				local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
				if racine and racine:IsA("BasePart") and joueur:GetAttribute("EnJeu") == true and joueur:GetAttribute("EstMonstre") ~= true then
					local d = ((position - racine.Position) * Vector3.new(1, 2, 1)).Magnitude
					if d < distance then
						meilleure, distance = position, d
					end
				end
			end
		end
	end
	return meilleure
end

local function surCompteur()
	generation += 1
	local moi = generation
	workspace:SetAttribute(ATTRIBUT, nil)
	local restantes = taches:GetAttribute(ReglagesTaches.ATTRIBUT_RESTANTES)
	if workspace:GetAttribute("TypePartie") == "Chasse" or type(restantes) ~= "number" or restantes < 1 or restantes > Reglages.SEUIL_AIDE_TACHES then
		return
	end
	task.delay(Reglages.DELAI_AIDE_TACHE, function()
		if moi == generation and Modes.courant().aideDerniereTache then
			workspace:SetAttribute(ATTRIBUT, tacheProche())
		end
	end)
end

taches:GetAttributeChangedSignal(ReglagesTaches.ATTRIBUT_RESTANTES):Connect(surCompteur)
surCompteur()
