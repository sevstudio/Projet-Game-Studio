--!strict
--[[
	Rôle    : affiche un court message en bas de l'écran (« Tu as ramassé le balai. »), juste au-dessus de la
	          jauge de course (même repère en pixels : ils ne se recouvrent à aucune taille d'écran).
	          Une seule ScreenGui, créée au premier appel. Un nouveau message remplace
	          l'ancien. Un compteur de génération empêche un ancien délai d'effacer un
	          message plus récent.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReglagesSprint = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sprint"):WaitForChild("ReglagesSprint"))

local DUREE_DEFAUT = 2.5
local DUREE_FONDU = 0.25
local BAS = ReglagesSprint.JAUGE_DECALAGE_BAS + 18 + 10 -- hauteur de la jauge (JaugeEndurance) + un peu d'air
local MARGE_TEXTE = 12 -- entre le bord du parchemin et le texte
local INFO_FONDU = TweenInfo.new(DUREE_FONDU, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local DUREE_MAX_TACTILE = 3 -- mobile : un message ne reste pas plus longtemps à l'écran

local Notification = {}

local ecran: ScreenGui? = nil
local etiquette: TextLabel? = nil
local generation = 0
local tweenEnCours: Tween? = nil

local function creerInterface(): (ScreenGui, TextLabel)
	local gui = Instance.new("ScreenGui")
	gui.Name = "NotificationOutils"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- comme la jauge
	gui.DisplayOrder = 10

	-- petit parchemin (9-slice) derrière le texte ; son opacité suit celle du texte
	local texte = Instance.new("TextLabel")
	texte.Name = "Message"
	texte.AnchorPoint = Vector2.new(0.5, 1)
	texte.Position = UDim2.new(0.5, 0, 1, -BAS - MARGE_TEXTE)
	texte.Size = UDim2.fromScale(0.4, 0.07)
	texte.BackgroundTransparency = 1
	texte.TextTransparency = 1
	texte.TextColor3 = Color3.fromRGB(48, 30, 22)
	texte.Font = Enum.Font.Garamond
	texte.ZIndex = 2
	texte.TextScaled = true
	texte.Text = ""
	texte.Parent = gui

	local contrainte = Instance.new("UISizeConstraint")
	contrainte.MinSize = Vector2.new(200, 32)
	contrainte.MaxSize = Vector2.new(560, 56)
	contrainte.Parent = texte

	local fond = Instance.new("ImageLabel")
	fond.Name = "Fond"
	fond.AnchorPoint = Vector2.new(0.5, 1)
	fond.BackgroundTransparency = 1
	fond.Image = "rbxassetid://75709046270365"
	fond.ImageTransparency = 1
	fond.ScaleType = Enum.ScaleType.Slice
	fond.SliceCenter = Rect.new(70, 40, 312, 81)
	fond.SliceScale = 0.55
	-- frère du texte (et non enfant : un enfant serait dessiné par-dessus lui)
	fond.Position = UDim2.new(0.5, 0, 1, -BAS)
	fond.Size = UDim2.new(0.4, 56, 0.07, 2 * MARGE_TEXTE)
	local bornes = Instance.new("UISizeConstraint")
	bornes.MinSize = Vector2.new(256, 56)
	bornes.MaxSize = Vector2.new(616, 80)
	bornes.Parent = fond
	fond.Parent = gui

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, texte
end

-- Mobile : le parchemin au milieu de l'écran masque le jeu. On ne garde que le texte, plus petit,
-- avec un contour, en haut au centre. Sur PC, mise en page d'origine.
local function mettreEnPage(texte: TextLabel)
	local fond = texte.Parent and texte.Parent:FindFirstChild("Fond") :: ImageLabel?
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if tactile then
		texte.AnchorPoint = Vector2.new(0.5, 0)
		texte.Position = UDim2.new(0.5, 0, 0, 6)
		texte.Size = UDim2.fromScale(0.5, 0.075)
		texte.TextColor3 = Color3.fromRGB(245, 232, 205)
		texte.TextStrokeColor3 = Color3.new(0, 0, 0)
		texte.TextStrokeTransparency = 0.2
		if fond then
			fond.Visible = false
		end
	else
		texte.AnchorPoint = Vector2.new(0.5, 1)
		texte.Position = UDim2.new(0.5, 0, 1, -BAS - MARGE_TEXTE)
		texte.Size = UDim2.fromScale(0.4, 0.07)
		texte.TextColor3 = Color3.fromRGB(48, 30, 22)
		texte.TextStrokeTransparency = 1
		if fond then
			fond.Visible = true
		end
	end
end

-- Fondu vers une transparence donnée (annule le fondu précédent)
local function fondu(texte: TextLabel, texteDest: number)
	if tweenEnCours then
		tweenEnCours:Cancel()
	end
	local fond = texte.Parent and texte.Parent:FindFirstChild("Fond")
	if fond then
		TweenService:Create(fond, INFO_FONDU, { ImageTransparency = texteDest }):Play()
	end
	local tween = TweenService:Create(texte, INFO_FONDU, { TextTransparency = texteDest })
	tweenEnCours = tween
	tween:Play()
end

function Notification.afficher(message: string, duree: number?)
	if message == "" then
		return
	end
	-- recrée l'interface si elle a disparu (ex. détruite)
	if not ecran or not etiquette or not ecran.Parent then
		ecran, etiquette = creerInterface()
	end
	local texte = etiquette :: TextLabel

	generation += 1
	local maGeneration = generation

	mettreEnPage(texte)
	texte.Text = message
	fondu(texte, 0)

	local delai = duree or DUREE_DEFAUT
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		delai = math.min(delai, DUREE_MAX_TACTILE)
	end
	task.delay(delai, function()
		-- un message plus récent est arrivé : on ne touche à rien
		if maGeneration ~= generation then
			return
		end
		fondu(texte, 1)
	end)
end

return Notification
