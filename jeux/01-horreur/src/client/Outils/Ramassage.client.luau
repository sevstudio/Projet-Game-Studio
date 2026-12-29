--!strict
--[[
	Rôle    : ramassage / achat des outils côté joueur.
	          - cherche toutes les 0,1 s l'objet « Ramassable » regardé (DetecteurVisibilite) ;
	          - le met en surbrillance avec un texte (« [E] Prendre le balai ») ;
	          - touche E / bouton X / bouton tactile (seulement quand une cible existe) ;
	          - affiche les messages renvoyés par le serveur (RetourOutil).
	          Le client ne décide rien : il demande, le serveur vérifie tout.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24 (modifié : 2026-12-29, visée tolérante, outil payant déjà pris)
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Outils")
local Definitions = require(Partage:WaitForChild("DefinitionsOutils"))
local Remotes = require(Partage:WaitForChild("Remotes"))

local DetecteurVisibilite = require(script.Parent:WaitForChild("DetecteurVisibilite"))
local BoutonTactile = require(script.Parent.Parent:WaitForChild("Interface"):WaitForChild("BoutonTactile") :: ModuleScript)
local AffichageCible = require(script.Parent:WaitForChild("AffichageCible"))
local Notification = require(script.Parent:WaitForChild("Notification"))
local MessagesOutils = require(script.Parent:WaitForChild("MessagesOutils"))

local Reglages = Definitions.Reglages

local NOM_ACTION = "RamasserOutil"
local DELAI_ANTI_REPETITION = 0.4 -- secondes entre deux demandes

local remotes = Remotes.obtenir()

-- Détecteur et affichage sont créés ici puis utilisés seulement par leur interface
-- L'outil est-il déjà dans le sac ou en main ?
local function dansLeSac(id: unknown): boolean
	local joueur = Players.LocalPlayer
	local sac = joueur:FindFirstChildOfClass("Backpack")
	for _, conteneur in { sac, joueur.Character } do
		if conteneur then
			for _, enfant in conteneur:GetChildren() do
				if enfant:IsA("Tool") and enfant:GetAttribute(Reglages.ATTRIBUT_OUTIL) == id then
					return true
				end
			end
		end
	end
	return false
end

local detecteur = DetecteurVisibilite.nouveau({
	tag = Reglages.TAG_RAMASSABLE,
	portee = Reglages.PORTEE_RAMASSAGE,
	filtre = function(objet: Instance): boolean
		local definition = Definitions.obtenir(objet:GetAttribute(Reglages.ATTRIBUT_OUTIL))
		-- un outil gratuit déjà pris n'est plus proposé ; un payant le reste, pour répondre « tu l'as déjà »
		return definition ~= nil and (definition.payant or not dansLeSac(definition.id))
	end,
	penalite = function(objet: Instance): number
		local definition = Definitions.obtenir(objet:GetAttribute(Reglages.ATTRIBUT_OUTIL))
		if not definition or not definition.payant then
			return 0
		elseif dansLeSac(definition.id) then
			return 2 * Reglages.PENALITE_ACHAT
		end
		-- « Possede<Outil> » : écrit par le serveur quand le pass a déjà donné l'outil
		return if Players.LocalPlayer:GetAttribute("Possede" .. definition.id) == true then 0 else Reglages.PENALITE_ACHAT
	end,
})
local affichage = AffichageCible.nouveau()

local cibleActuelle: Instance? = nil
local texteActuel = ""
local actionLiee = false
local derniereDemande = 0

-- Touche affichée selon le dernier périphérique utilisé
local function nomTouche(): string
	local dernier = UserInputService:GetLastInputType()
	if dernier == Enum.UserInputType.Gamepad1 or dernier == Enum.UserInputType.Gamepad2 then
		return "[X]"
	elseif dernier == Enum.UserInputType.Touch then
		return "Toucher"
	end
	return "[E]"
end

local function construireTexte(cible: Instance): string
	local definition = Definitions.obtenir(cible:GetAttribute(Reglages.ATTRIBUT_OUTIL))
	if not definition then
		return ""
	end
	if dansLeSac(definition.id) then
		return nomTouche() .. " Tu as déjà " .. definition.article
	end
	local aAcheter = definition.payant and Players.LocalPlayer:GetAttribute("Possede" .. definition.id) ~= true
	local verbe = if aAcheter then "Acheter " else "Prendre "
	local suffixe = if aAcheter then " (Robux)" else ""
	return nomTouche() .. " " .. verbe .. definition.article .. suffixe
end

local function gererAction(_nom: string, etat: Enum.UserInputState, _entree: InputObject): Enum.ContextActionResult
	if etat ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local cible = cibleActuelle
	if not cible then
		return Enum.ContextActionResult.Pass
	end
	local maintenant = os.clock()
	if maintenant - derniereDemande < DELAI_ANTI_REPETITION then
		return Enum.ContextActionResult.Sink
	end
	derniereDemande = maintenant
	remotes.DemanderRamassage:FireServer(cible) -- le serveur vérifie tout
	return Enum.ContextActionResult.Sink
end

local function lierAction()
	if actionLiee then
		return
	end
	actionLiee = true
	ContextActionService:BindAction(NOM_ACTION, gererAction, true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	BoutonTactile.habiller(NOM_ACTION, "Prendre")
end

local function delierAction()
	if not actionLiee then
		return
	end
	actionLiee = false
	ContextActionService:UnbindAction(NOM_ACTION)
end

-- Boucle de détection : met à jour l'affichage seulement quand quelque chose change
task.spawn(function()
	while true do
		local cible = detecteur.chercher()
		local texte = if cible then construireTexte(cible) else ""
		if cible and texte == "" then
			cible = nil
		end

		if cible ~= cibleActuelle or texte ~= texteActuel then
			if cible then
				affichage.afficher(cible, texte)
				lierAction()
			else
				affichage.masquer()
				delierAction()
			end
			cibleActuelle = cible
			texteActuel = texte
		end
		task.wait(Reglages.PERIODE_DETECTION)
	end
end)

-- E ou X sans cible alors qu'un outil est là : on le dit (sans cible, l'action n'est pas liée)
UserInputService.InputBegan:Connect(function(entree: InputObject, traitee: boolean)
	if traitee or cibleActuelle or Players.LocalPlayer:GetAttribute("EnJeu") ~= true then
		return
	end
	if (entree.KeyCode == Enum.KeyCode.E or entree.KeyCode == Enum.KeyCode.ButtonX) and detecteur.aPortee() then
		Notification.echec(MessagesOutils.texte("tourne_objet"))
	end
end)

-- Seul écouteur qui affiche les messages du serveur
remotes.RetourOutil.OnClientEvent:Connect(function(code: unknown, idOutil: unknown)
	if type(code) ~= "string" then
		return
	end
	local definition = Definitions.obtenir(idOutil) -- renvoie nil si ce n'est pas un texte connu
	Notification.afficher(MessagesOutils.texte(code, definition))
end)
