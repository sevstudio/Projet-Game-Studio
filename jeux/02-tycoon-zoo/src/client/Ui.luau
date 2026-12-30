--[[
	Rôle    : boîte à outils de l'interface : style à plat, boutons, fenêtre unique, messages
	          courts, miniatures 3D, sons, et l'état reçu du serveur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Sons = require(Shared:WaitForChild("Sons"))

local rgb = Color3.fromRGB

local Ui = {}

Ui.joueur = Players.LocalPlayer
Ui.action = ReplicatedStorage:WaitForChild("Action") :: RemoteEvent
Ui.evenement = ReplicatedStorage:WaitForChild("Evenement") :: RemoteEvent
Ui.etat = nil :: any -- dernier « etat » envoyé par le serveur

Ui.FOND = rgb(34, 37, 56)
Ui.CASE = rgb(50, 54, 80)
Ui.VERT = rgb(60, 190, 90)
Ui.BLEU = rgb(60, 130, 230)
Ui.ROUGE = rgb(225, 80, 80)
Ui.ORANGE = rgb(240, 150, 40)
Ui.GRIS = rgb(105, 108, 130)
Ui.OR = rgb(255, 210, 70)

function Ui.envoyer(nom: string, a: any, b: any)
	Ui.action:FireServer(nom, a, b)
end

function Ui.reduit(): boolean
	return GuiService.ReducedMotionEnabled
end

function Ui.son(nom: string, duree: number?)
	local s = Instance.new("Sound")
	s.SoundId = Sons[nom]
	s.Volume = 0.5
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, duree or 3)
end

function Ui.nouveau(classe: string, proprietes: { [string]: any }, parent: Instance?): any
	local o = Instance.new(classe)
	for k, v in proprietes do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

function Ui.coin(o: Instance, rayon: number?)
	Ui.nouveau("UICorner", { CornerRadius = UDim.new(0, rayon or 12) }, o)
end

Ui.gui = Ui.nouveau("ScreenGui", {
	Name = "Zoo",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Ui.joueur:WaitForChild("PlayerGui"))

function Ui.texte(parent: Instance, texte: string, taille: number, couleur: Color3?): TextLabel
	local t = Ui.nouveau("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = texte,
		TextSize = taille,
		TextColor3 = couleur or Color3.new(1, 1, 1),
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, taille + 4),
	}, parent)
	Ui.nouveau("UIStroke", { Thickness = 1.5, Color = rgb(20, 20, 30) }, t)
	return t
end

-- Petit rebond d'apparition.
function Ui.rebond(o: GuiObject, depart: number?)
	if Ui.reduit() then
		return
	end
	local e = o:FindFirstChildOfClass("UIScale") or Ui.nouveau("UIScale", {}, o)
	e.Scale = depart or 0.6
	TweenService:Create(e, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Ui.bouton(parent: Instance, texte: string, couleur: Color3, surClic: () -> ()): TextButton
	local b = Ui.nouveau("TextButton", {
		BackgroundColor3 = couleur,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Font = Enum.Font.FredokaOne,
		Text = texte,
		TextSize = 18,
		TextWrapped = true,
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(0, 120, 0, 48),
	}, parent)
	Ui.coin(b, 10)
	Ui.nouveau("UIStroke", { Thickness = 1.5, Color = rgb(20, 20, 30), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		Ui.rebond(b, 0.9)
		surClic()
	end)
	return b
end

-- Rangée de boutons de même largeur.
function Ui.rangee(parent: Instance, hauteur: number?): Frame
	local f = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, hauteur or 48) }, parent)
	Ui.nouveau("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		HorizontalFlex = Enum.UIFlexAlignment.Fill,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, f)
	return f
end

function Ui.bloc(parent: Instance): Frame
	local f = Ui.nouveau("Frame", { BackgroundColor3 = Ui.CASE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	Ui.coin(f)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	Ui.nouveau("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, f)
	return f
end

-- Miniature 3D d'une espèce (silhouette noire si inconnue).
function Ui.miniature(parent: Instance, espece: string, inconnu: boolean?): ViewportFrame
	local v = Ui.nouveau("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(72, 72),
		Ambient = rgb(170, 170, 180),
		LightDirection = Vector3.new(-1, -2, 1),
	}, parent)
	local m = Creature.creer(espece, 1, CFrame.new(), v)
	if inconnu then
		for _, p in m:GetChildren() do
			(p :: BasePart).Color = rgb(10, 10, 15)
			;(p :: BasePart).Material = Enum.Material.SmoothPlastic
		end
		v.Ambient, v.LightColor = Color3.new(), Color3.new()
	end
	local centre, taille = m:GetBoundingBox()
	local camera = Ui.nouveau("Camera", { FieldOfView = 35 }, v)
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0.7, 0.4, -1).Unit * taille.Magnitude * 1.55, centre.Position)
	v.CurrentCamera = camera
	return v
end

------------------------------------------------------------------------------------- Fenêtre

local fenetre: Frame? = nil
local contenu: ScrollingFrame? = nil
local remplissage: ((ScrollingFrame) -> ())? = nil
local fermable = true

function Ui.ouverte(): boolean
	return fenetre ~= nil
end

function Ui.fermer(force: boolean?)
	local f = fenetre
	if not f or (not fermable and not force) then
		return
	end
	fenetre, contenu, remplissage = nil, nil, nil
	GuiService.SelectedObject = nil
	f:Destroy()
end

local function selectionner()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and contenu then
		for _, d in contenu:GetDescendants() do
			if d:IsA("TextButton") then
				GuiService.SelectedObject = d
				return
			end
		end
	end
end

-- Redessine la fenêtre ouverte (après un nouvel état).
function Ui.rafraichir()
	local c, f = contenu, remplissage
	if not c or not f then
		return
	end
	local position = c.CanvasPosition
	for _, o in c:GetChildren() do
		if o:IsA("GuiObject") then
			o:Destroy()
		end
	end
	f(c)
	c.CanvasPosition = position
	selectionner()
end

function Ui.ouvrir(titre: string, remplir: (ScrollingFrame) -> (), bloquante: boolean?)
	-- la fenêtre du premier œuf ne se laisse pas remplacer
	if fenetre and not fermable and not bloquante then
		return
	end
	Ui.fermer(true)
	fermable = not bloquante
	local f = Ui.nouveau("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.92, 0.88),
		BackgroundColor3 = Ui.FOND,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 5,
	}, Ui.gui)
	Ui.coin(f, 16)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(560, 460) }, f)
	local t = Ui.texte(f, titre, 26, Ui.OR)
	t.Position = UDim2.fromOffset(56, 14)
	t.Size = UDim2.new(1, -112, 0, 30)
	if fermable then
		local x = Ui.bouton(f, "X", Ui.ROUGE, function()
			Ui.fermer()
		end)
		x.Size = UDim2.fromOffset(44, 44)
		x.Position = UDim2.new(1, -52, 0, 8)
	end
	local c = Ui.nouveau("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 60),
		Size = UDim2.new(1, -24, 1, -72),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, f)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, c)
	Ui.nouveau("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, c)
	fenetre, contenu, remplissage = f, c, remplir
	remplir(c)
	Ui.rebond(f, 0.7)
	selectionner()
end

------------------------------------------------------------------------------ Messages courts

local pile = Ui.nouveau("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 92),
	Size = UDim2.new(0.55, 0, 0, 120),
	ZIndex = 20,
}, Ui.gui)
Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, pile)
local numero = 0

function Ui.message(texte: string)
	numero += 1
	local t = Ui.texte(pile, texte, 18)
	t.LayoutOrder = numero
	t.BackgroundTransparency = 0.15
	t.BackgroundColor3 = Ui.FOND
	Ui.coin(t, 8)
	Ui.rebond(t)
	local messages = {}
	for _, o in pile:GetChildren() do
		if o:IsA("TextLabel") then
			table.insert(messages, o)
		end
	end
	table.sort(messages, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #messages - 3 do
		messages[i]:Destroy()
	end
	Debris:AddItem(t, 3.5)
end

return Ui
