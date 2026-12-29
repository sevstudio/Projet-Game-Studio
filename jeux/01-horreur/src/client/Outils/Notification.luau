--!strict
--[[
	Rôle    : affiche un court message (« Tu as ramassé le balai. ») comme un sous-titre, tapé lettre par lettre.
	          Ordinateur et manette : en bas, juste au-dessus de la jauge de course (même repère en pixels : ils ne
	          se recouvrent à aucune taille d'écran). Tactile : plus petit, en haut au centre, hors des boutons.
	          Une seule ScreenGui, créée au premier appel. Un nouveau message remplace l'ancien ; un compteur
	          de génération empêche un ancien délai d'effacer un message plus récent.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24 (modifié : 2026-12-29, sous-titre tapé à la machine)
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReglagesSprint = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sprint"):WaitForChild("ReglagesSprint"))
local E = require(script.Parent.Parent:WaitForChild("Interface"):WaitForChild("ElementsInterface"))

local DUREE_DEFAUT = 2.5
local DUREE_MAX_TACTILE = 3 -- mobile : un message ne reste pas plus longtemps à l'écran
local BAS = ReglagesSprint.JAUGE_DECALAGE_BAS + 18 + 12 -- hauteur de la jauge (JaugeEndurance) + un peu d'air
local FONDU = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local LETTRES = 45 -- par seconde

local Notification = {}

local ecran: ScreenGui? = nil
local texte: TextLabel = nil :: any
local repos = UDim2.new()
local bornes: UISizeConstraint = nil :: any
local generation = 0
local DELAI_ECHEC = 3 -- secondes entre deux « vise mieux »
local dernierEchec = -math.huge
local tweens: { Tween } = {}

local function creerInterface(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "NotificationOutils"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- comme la jauge
	gui.DisplayOrder = 10

	texte = Instance.new("TextLabel")
	texte.Name = "Message"
	texte.AutomaticSize = Enum.AutomaticSize.XY
	texte.BackgroundTransparency = 1
	texte.TextTransparency = 1
	texte.TextColor3 = E.PAPIER
	texte.TextStrokeColor3 = E.NOIR
	texte.TextStrokeTransparency = 1
	texte.Font = E.POLICE_FORTE
	texte.TextWrapped = true
	texte.Text = ""
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 9), UDim.new(0, 9)
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	marge.Parent = texte
	bornes = Instance.new("UISizeConstraint")
	bornes.Parent = texte
	texte.Parent = gui

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function mettreEnPage()
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	texte.AnchorPoint = Vector2.new(0.5, if tactile then 0 else 1)
	local chasse = workspace:GetAttribute("TypePartie") == "Chasse" -- le haut est pris par la jauge (AvisChasse)
	repos = if tactile then UDim2.new(0.5, 0, if chasse then 0.46 else 0, 4) else UDim2.new(0.5, 0, 1, -BAS)
	texte.TextSize = if tactile then 16 else 22
	-- largeur : jamais sous le chrono (à gauche) ni les bougies (à droite) sur téléphone
	bornes.MaxSize = Vector2.new(if tactile then math.min(340, workspace.CurrentCamera.ViewportSize.X * 0.42) else 620, math.huge)
end

local function fondre(visible: boolean)
	for _, t in tweens do
		t:Cancel()
	end
	texte.Position = repos
	tweens = { TweenService:Create(texte, FONDU, { TextTransparency = if visible then 0 else 1, TextStrokeTransparency = if visible then 0.25 else 1 }) }
	if visible then
		local lettres = utf8.len(texte.Text) or #texte.Text
		texte.MaxVisibleGraphemes = if GuiService.ReducedMotionEnabled then -1 else 0
		if not GuiService.ReducedMotionEnabled then
			table.insert(tweens, TweenService:Create(texte, TweenInfo.new(lettres / LETTRES, Enum.EasingStyle.Linear), { MaxVisibleGraphemes = lettres }))
		end
	end
	for _, t in tweens do
		t:Play()
	end
end

function Notification.afficher(message: string, duree: number?)
	if message == "" then
		return
	end
	if not ecran or not ecran.Parent then -- premier appel, ou interface détruite
		ecran = creerInterface()
	end
	generation += 1
	local maGeneration = generation
	mettreEnPage()
	texte.Text = message
	fondre(true)

	local delai = duree or DUREE_DEFAUT
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		delai = math.min(delai, DUREE_MAX_TACTILE)
	end
	task.delay(delai, function()
		if maGeneration == generation then -- sinon un message plus récent est affiché
			fondre(false)
		end
	end)
end

-- Message d'action ratée : au plus un toutes les DELAI_ECHEC secondes
function Notification.echec(message: string)
	if os.clock() - dernierEchec >= DELAI_ECHEC then
		dernierEchec = os.clock()
		Notification.afficher(message)
	end
end

return Notification
