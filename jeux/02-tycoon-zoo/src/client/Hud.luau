--[[
	Rôle    : barre du haut (argent qui défile, $/s, force) et boutons Réserve, Index, Cadeau.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.Format)
local Ui = require(script.Parent.Ui)
local Fenetres = require(script.Parent.Fenetres)

local Hud = {}

local joueur = Ui.joueur

local haut = Ui.nouveau("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(230, 78),
	BackgroundColor3 = Ui.FOND,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
}, Ui.gui)
Ui.coin(haut)
Ui.nouveau("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, haut)
Ui.nouveau("UIPadding", { PaddingTop = UDim.new(0, 4) }, haut)
local argent = Ui.texte(haut, "0 $", 30, Ui.OR)
local details = Ui.texte(haut, "", 17)

local colonne = Ui.nouveau("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(8, 6),
	Size = UDim2.fromOffset(104, 160),
}, Ui.gui)
Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, colonne)

local function bouton(texte, couleur, ordre, f)
	local b = Ui.bouton(colonne, texte, couleur, f)
	b.Size = UDim2.new(1, 0, 0, 46)
	b.LayoutOrder = ordre
	return b
end
bouton("Réserve", Ui.BLEU, 1, Fenetres.reserve)
bouton("Index", Ui.ORANGE, 2, Fenetres.index)
local cadeau = bouton("Cadeau du jour", Ui.VERT, 3, function()
	Ui.envoyer("quotidienne")
end)
cadeau.TextSize = 15
cadeau.Visible = false

function Hud.etat()
	local dispo = Ui.etat.quotidienne
	if dispo and not cadeau.Visible then
		Ui.rebond(cadeau, 0.3)
	end
	cadeau.Visible = dispo
end

-- Pièces qui volent du centre de l'écran vers l'argent.
function Hud.pluieDePieces()
	if Ui.reduit() then
		return
	end
	for i = 1, 10 do
		local p = Ui.nouveau("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.random(-90, 90), 0.55, math.random(-50, 50)),
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = Ui.OR,
			BorderSizePixel = 0,
			ZIndex = 30,
		}, Ui.gui)
		Ui.coin(p, 9)
		local t = TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0, false, i * 0.04), { Position = UDim2.new(0.5, 0, 0, 24) })
		t.Completed:Once(function()
			p:Destroy()
			Ui.rebond(argent, 1.25)
		end)
		t:Play()
	end
end

-- L'argent affiché glisse vers la vraie valeur (attribut du serveur).
local montre = 0
RunService.RenderStepped:Connect(function(dt)
	local vrai = joueur:GetAttribute("Argent") or 0
	montre += (vrai - montre) * math.min(1, dt * 6)
	if math.abs(vrai - montre) < 1 then
		montre = vrai
	end
	argent.Text = Format.argent(montre)
	details.Text = ("%s $/s   •   Force %d"):format(Format.nombre(joueur:GetAttribute("Revenu") or 0), joueur:GetAttribute("Force") or 0)
end)

return Hud
