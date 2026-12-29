--!strict
--[[
	Rôle    : utilisation de l'outil équipé par le joueur local (clic maintenu).
	          - détecte la cible visible (DetecteurVisibilite) et l'affiche avec sa progression
	          - clic maintenu (Activated) ou bouton tactile « Nettoyer » maintenu -> demande « debut » au serveur ; relâché -> « arret »
	          Le client ne fait que DEMANDER : le serveur décide de la durée, de la validité
	          et du résultat. L'animation est gérée ailleurs (AnimationOutils.client).
	          La notification de fin n'est pas affichée ici (c'est Ramassage.client qui le fait).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24 (modifié : 2026-12-29, bouton tactile habillé, « Doucement », visée ratée)
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Outils")
local Definitions = require(Partage:WaitForChild("DefinitionsOutils") :: ModuleScript)
local Remotes = require(Partage:WaitForChild("Remotes") :: ModuleScript)
local Types = require(Partage:WaitForChild("Types") :: ModuleScript)
local DetecteurVisibilite = require(script.Parent:WaitForChild("DetecteurVisibilite") :: ModuleScript)
local BoutonTactile = require(script.Parent.Parent:WaitForChild("Interface"):WaitForChild("BoutonTactile") :: ModuleScript)
local AffichageCible = require(script.Parent:WaitForChild("AffichageCible") :: ModuleScript)
local Notification = require(script.Parent:WaitForChild("Notification") :: ModuleScript) :: any
local MessagesOutils = require(script.Parent:WaitForChild("MessagesOutils") :: ModuleScript) :: any
local ReglagesTaches = require(ReplicatedStorage.Shared:WaitForChild("Taches"):WaitForChild("ReglagesTaches") :: ModuleScript) :: any
local DOUX = ReglagesTaches.DOUX

type DefinitionOutil = Types.DefinitionOutil

local Reglages = Definitions.Reglages
local joueurLocal = Players.LocalPlayer
local remotes = Remotes.obtenir()
local affichage = AffichageCible.nouveau() -- un seul affichage pour tout le script

-- ===== État de l'outil équipé =====
local outilCourant: Tool? = nil
local appuye = false                       -- le bouton est maintenu
local derniereCibleDemandee: Instance? = nil
local cibleVisee: Instance? = nil
local detecteurCourant: Types.Detecteur? = nil
local doux = false                         -- « Doucement », gardé d'un outil à l'autre
local derniereBascule = -math.huge
local generationOutil = 0                  -- change à chaque (dé)équipement : arrête la boucle
local connexionsOutil: { RBXScriptConnection } = {}

-- ===== État du personnage =====
local generationPerso = 0
local connexionsPerso: { RBXScriptConnection } = {}
local persoCourant: Model? = nil

-- Mobile : bouton « Nettoyer » à maintenir, présent seulement quand un outil de nettoyage est en main
-- (le toucher de l'écran ne suffit pas : il sert à la caméra et au joystick).
local NOM_ACTION_NETTOYER = "NettoyerTache"

local NOM_ACTION_DOUX = "NettoyerDoucement"
local PLACE_DOUX = { x = -168, y = -30, taille = 70 } -- autour du saut (voir BoutonTactile), libre
local SAUT = 70

-- Appui sans tache visée alors qu'une tache est là : on le dit
local function appuyer()
	appuye = true
	local d = detecteurCourant
	if not cibleVisee and d and d.aPortee() then
		Notification.echec(MessagesOutils.texte("vise_tache"))
	end
end

-- BoutonTactile n'a pas de place pour ce bouton : on prend son habillage, puis on change le mot et la place
local function habillerBoutonDoux()
	BoutonTactile.habiller(NOM_ACTION_DOUX, "Prendre")
	task.spawn(function()
		local fin = os.clock() + 15
		local bouton: any, mot: any = nil, nil
		repeat
			bouton = ContextActionService:GetButton(NOM_ACTION_DOUX)
			mot = bouton and bouton:FindFirstChild("Mot", true)
			if not mot then
				if os.clock() > fin then
					return -- pas d'écran tactile, ou outil rangé
				end
				task.wait(0.1)
			end
		until mot
		mot.Text = "Doucement"
		BoutonTactile.allumer(NOM_ACTION_DOUX, doux)
		local function placer()
			local gui = joueurLocal:FindFirstChildOfClass("PlayerGui")
			local tactile = gui and gui:FindFirstChild("TouchGui")
			local saut = tactile and tactile:FindFirstChild("JumpButton", true)
			local parent = bouton.Parent
			if not (saut and saut:IsA("GuiObject") and saut.AbsoluteSize.X > 0 and parent and parent:IsA("GuiObject")) then
				return
			end
			local k = saut.AbsoluteSize.X / SAUT
			local centre = saut.AbsolutePosition + saut.AbsoluteSize / 2
				+ Vector2.new(PLACE_DOUX.x, PLACE_DOUX.y) * k - parent.AbsolutePosition
			bouton.AnchorPoint = Vector2.new(0.5, 0.5)
			bouton.Position = UDim2.fromOffset(centre.X, centre.Y)
			bouton.Size = UDim2.fromOffset(PLACE_DOUX.taille * k, PLACE_DOUX.taille * k)
		end
		-- habiller replace le bouton après coup : on reprend la main à chaque déplacement
		bouton:GetPropertyChangedSignal("Position"):Connect(placer)
		bouton:GetPropertyChangedSignal("Size"):Connect(placer)
		placer()
	end)
end

local function basculerDoux(_nom: string, etat: Enum.UserInputState)
	if etat ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if os.clock() - derniereBascule >= DOUX.DELAI_BASCULE then
		derniereBascule = os.clock()
		doux = not doux
		BoutonTactile.allumer(NOM_ACTION_DOUX, doux)
		if derniereCibleDemandee then
			remotes.DemanderUtilisation:FireServer("doux", doux)
		end
	end
	return Enum.ContextActionResult.Sink
end

local function lierBoutonNettoyer()
	ContextActionService:BindAction(NOM_ACTION_DOUX, basculerDoux, true, DOUX.CLAVIER, DOUX.MANETTE)
	habillerBoutonDoux()
	ContextActionService:BindAction(NOM_ACTION_NETTOYER, function(_nom: string, etat: Enum.UserInputState)
		if etat == Enum.UserInputState.Begin then
			appuyer()
		elseif etat == Enum.UserInputState.End or etat == Enum.UserInputState.Cancel then
			appuye = false
		end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.ButtonR2)
	BoutonTactile.habiller(NOM_ACTION_NETTOYER, "Nettoyer", true)
end

local function deconnecter(liste: { RBXScriptConnection })
	for _, c in liste do
		c:Disconnect()
	end
	table.clear(liste)
end

-- Déséquipement, mort ou changement de personnage : on prévient le serveur et on nettoie
local function arreterOutil()
	generationOutil += 1 -- la boucle en cours s'arrête à son prochain tour
	ContextActionService:UnbindAction(NOM_ACTION_NETTOYER)
	ContextActionService:UnbindAction(NOM_ACTION_DOUX)
	cibleVisee = nil
	detecteurCourant = nil
	deconnecter(connexionsOutil)
	if derniereCibleDemandee then
		remotes.DemanderUtilisation:FireServer("arret")
	end
	derniereCibleDemandee = nil
	appuye = false
	outilCourant = nil
	affichage.masquer()
end

local function pourcentage(cible: Instance): number
	local p = cible:GetAttribute(Reglages.ATTRIBUT_PROGRESSION)
	if type(p) ~= "number" then
		return 0
	end
	return math.floor(math.clamp(p, 0, 1) * 100 + 0.5)
end

local function equiper(tool: Tool)
	if tool == outilCourant then
		return
	end
	local definition = Definitions.obtenir(tool:GetAttribute(Reglages.ATTRIBUT_OUTIL))
	if not definition then
		return -- outil sans définition (lampe, etc.) : pas notre affaire
	end
	arreterOutil() -- au cas où un autre outil était considéré comme équipé

	outilCourant = tool
	appuye = false
	derniereCibleDemandee = nil
	local maGeneration = generationOutil
	local def: DefinitionOutil = definition

	lierBoutonNettoyer()
	table.insert(connexionsOutil, tool.Activated:Connect(appuyer))
	table.insert(connexionsOutil, tool.Deactivated:Connect(function()
		appuye = false
	end))

	local detecteur = DetecteurVisibilite.nouveau({
		tag = def.tagCible,
		portee = def.porteeUtilisation,
		-- on ignore ce qui est déjà propre, et ce qui exige un autre outil
		filtre = function(objet: Instance): boolean
			if objet:GetAttribute(Reglages.ATTRIBUT_NETTOYE) == true then
				return false
			end
			local requis = objet:GetAttribute(Reglages.ATTRIBUT_OUTIL_REQUIS)
			return requis == nil or requis == def.id
		end,
	})

	detecteurCourant = detecteur

	task.spawn(function()
		while generationOutil == maGeneration do
			local cible = detecteur.chercher()
			if generationOutil ~= maGeneration then
				break
			end

			cibleVisee = cible
			if cible then
				local entree = UserInputService.PreferredInput
				local tactile = entree == Enum.PreferredInput.Touch
				local consigne = (if tactile then "Maintiens « Nettoyer »" else "Maintiens le clic")
					.. " · " .. (if doux then "Doucement" else "Normal")
					.. (if tactile then "" elseif entree == Enum.PreferredInput.Gamepad then " [L2]" else " [X]")
				affichage.afficher(cible, consigne .. " (" .. pourcentage(cible) .. " %)")
			else
				affichage.masquer()
			end

			-- Anti-spam : « debut » n'est renvoyé que si la cible change ou après un
			-- relâchement (pas de renvoi en boucle si le serveur a refusé).
			if appuye and cible and cible ~= derniereCibleDemandee then
				remotes.DemanderUtilisation:FireServer("debut", cible, doux)
				derniereCibleDemandee = cible
			elseif (not appuye or cible == nil) and derniereCibleDemandee then
				remotes.DemanderUtilisation:FireServer("arret")
				derniereCibleDemandee = nil
			end

			task.wait(Reglages.PERIODE_DETECTION)
		end
	end)
end

-- Un « utilisation_fini » du serveur n'appelle aucune réponse : la cible nettoyée
-- porte l'attribut Nettoye, le filtre du détecteur l'écarte, et la boucle envoie « arret ».

local function lierPersonnage(personnage: Model)
	-- Garde avant le nettoyage : un appel périmé ne doit pas défaire une liaison actuelle
	if joueurLocal.Character ~= personnage or persoCourant == personnage then
		return
	end
	-- nettoyage de l'ancien personnage
	generationPerso += 1
	arreterOutil()
	deconnecter(connexionsPerso)
	persoCourant = personnage
	local maGeneration = generationPerso

	local humanoide = personnage:WaitForChild("Humanoid", 10)
	-- un respawn pendant l'attente rend cet appel périmé
	if generationPerso ~= maGeneration or not humanoide or not humanoide:IsA("Humanoid") then
		return
	end

	table.insert(connexionsPerso, humanoide.Died:Connect(function()
		if generationPerso == maGeneration then
			arreterOutil()
		end
	end))
	table.insert(connexionsPerso, personnage.ChildAdded:Connect(function(enfant: Instance)
		if generationPerso == maGeneration and enfant:IsA("Tool") then
			equiper(enfant)
		end
	end))
	table.insert(connexionsPerso, personnage.ChildRemoved:Connect(function(enfant: Instance)
		if generationPerso == maGeneration and enfant == outilCourant then
			arreterOutil()
		end
	end))

	-- outil déjà dans les mains à la création de la liaison
	local deja = personnage:FindFirstChildOfClass("Tool")
	if deja then
		equiper(deja)
	end
end

joueurLocal.CharacterRemoving:Connect(function(personnage: Model)
	if persoCourant == personnage then
		generationPerso += 1
		arreterOutil()
		deconnecter(connexionsPerso)
		persoCourant = nil
	end
end)
joueurLocal.CharacterAdded:Connect(lierPersonnage)
if joueurLocal.Character then
	task.defer(lierPersonnage, joueurLocal.Character)
end
