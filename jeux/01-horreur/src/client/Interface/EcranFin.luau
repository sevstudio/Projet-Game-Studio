--!strict
--[[
	Rôle    : écran de fin (plus aucune vie) : noir avec un voile bordeaux, le message
	          Reglages.MESSAGE_GAME_OVER, le bilan (temps, taches nettoyées, points), la cause et un conseil,
	          « Rejouer » (Ménage) et « Retour au lobby », et un décompte.
	          La séquence screamer (Client/Screamer) l'affiche à la réception de PartieTerminee et le masque au
	          Respawn suivant. Il ne décide rien : les boutons envoient ChoixFin, revérifié par Vies.server,
	          qui renvoie au lobby tout seul après DUREE_GAME_OVER.
	          Utilisation :
	            EcranFin.afficher(nil, conseil)  -- ou (message) : fin du joueur devenu le monstre, sans bilan
	            EcranFin.masquer(Reglages.DUREE_FONDU_SORTIE)
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-28 (modifié : 2026-12-29, bilan, conseil, « Rejouer »)
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local Grades = require(ReplicatedStorage.Shared:WaitForChild("Grades"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local DISPLAY_ORDER = 110 -- au dessus de l'écran noir (100)

local EcranFin = {}

local plein: E.PleinEcran? = nil
local titre: TextLabel, bilan: TextLabel, conseilTexte: TextLabel, decompte: TextLabel
local rejouer: TextButton, lobby: TextButton
local generation = 0
local sacAvant: boolean? = nil -- la barre d'objets de Roblox passerait sur les boutons

local function choisir(choix: string)
	generation += 1
	rejouer.Active, lobby.Active = false, false
	decompte.Text = if choix == "Rejouer" then "Nouvelle partie : on attend les autres..." else "Retour au lobby..."
	local evenements = ReplicatedStorage:WaitForChild("Evenements")
	;(evenements:WaitForChild("ChoixFin") :: RemoteEvent):FireServer(choix)
end

local function creer(): E.PleinEcran
	local p = E.pleinEcran("EcranFin", DISPLAY_ORDER)

	E.toiles(p.groupe, 0.16)

	titre = E.texteCentre(p.groupe, "Titre", 0.17, 0.18, E.POLICE_TITRE, 30, 90)
	titre.TextColor3 = E.SANG

	local filet = Instance.new("Frame")
	filet.Name = "Filet"
	filet.AnchorPoint = Vector2.new(0.5, 0.5)
	filet.Position = UDim2.fromScale(0.5, 0.29)
	filet.Size = UDim2.fromScale(0.3, 0.003)
	filet.BackgroundColor3 = E.SANG
	filet.BorderSizePixel = 0
	filet.Parent = p.groupe

	bilan = E.texteCentre(p.groupe, "Bilan", 0.39, 0.1, E.POLICE_FORTE, 14, 28)
	conseilTexte = E.texteCentre(p.groupe, "Conseil", 0.54, 0.15, E.POLICE_TEXTE, 16, 30)
	conseilTexte.Size = UDim2.fromScale(0.76, 0.15)

	rejouer = E.bouton(p.groupe, "Rejouer", "Rejouer", UDim2.fromScale(0.36, 0.73), UDim2.fromScale(0.22, 0.11), "principal")
	lobby = E.bouton(p.groupe, "RetourLobby", "Retour au lobby", UDim2.fromScale(0.64, 0.73), UDim2.fromScale(0.22, 0.11))
	for _, b in { rejouer, lobby } do
		local tailleMini = Instance.new("UISizeConstraint")
		tailleMini.MinSize = Vector2.new(170, 48)
		tailleMini.Parent = b
	end
	lobby.Modal = true -- libère la souris si la caméra la bloque
	rejouer.Activated:Connect(function()
		choisir("Rejouer")
	end)
	lobby.Activated:Connect(function()
		choisir("Lobby")
	end)

	decompte = E.texteCentre(p.groupe, "Decompte", 0.88, 0.07, E.POLICE_TEXTE, 14, 24)
	decompte.TextColor3 = E.OR_TERNI
	return p
end

-- Temps, taches et points, lus sur les attributs écrits par le serveur
local function texteBilan(): string
	local joueur = Players.LocalPlayer
	local debut = joueur:GetAttribute("DebutPartie")
	local duree = if type(debut) == "number" then math.max(0, workspace:GetServerTimeNow() - debut) else 0
	local taches = workspace:FindFirstChild("Taches")
	local total = taches and taches:GetAttribute("Total")
	local restantes = taches and taches:GetAttribute("Restantes")
	local faites = if type(total) == "number" and type(restantes) == "number" then total - restantes else 0
	local points = joueur:GetAttribute(Grades.ATTRIBUT_PARTIE)
	return ("%d min %02d s  ·  Taches : %d sur %d  ·  +%d points"):format(duree // 60, math.floor(duree % 60),
		faites, if type(total) == "number" then total else 0, if type(points) == "number" then points else 0)
end

-- Noir immédiat avec le message de fin. message : seulement pour le joueur devenu le monstre.
function EcranFin.afficher(message: string?, conseil: string?)
	if not plein or not plein.ecran.Parent then
		plein = creer()
	end
	local p = plein :: E.PleinEcran
	local chasse = workspace:GetAttribute("TypePartie") == "Chasse"
	titre.Text = message or Reglages.MESSAGE_GAME_OVER
	bilan.Text = if message then "" else texteBilan()
	conseilTexte.Text = if message then "" else conseil or ""
	rejouer.Visible = not chasse
	lobby.Position = UDim2.fromScale(if chasse then 0.5 else 0.64, 0.73)
	rejouer.Active, lobby.Active = true, true

	generation += 1
	local moi = generation
	local fin = os.clock() + Reglages.DUREE_GAME_OVER
	task.spawn(function()
		while generation == moi do
			decompte.Text = ("Retour au lobby dans %d s"):format(math.max(0, math.ceil(fin - os.clock())))
			task.wait(0.25)
		end
	end)

	if sacAvant == nil then
		sacAvant = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end
	p.montrer()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if chasse then lobby else rejouer
	end
end

-- Fondu vers le jeu (dureeFondu en secondes, 0 = disparition immédiate)
function EcranFin.masquer(dureeFondu: number)
	if not plein then
		return
	end
	generation += 1
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(plein.ecran) then
		GuiService.SelectedObject = nil
	end
	if sacAvant ~= nil then
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, sacAvant)
		sacAvant = nil
	end
	plein.cacher(dureeFondu)
end

return EcranFin
