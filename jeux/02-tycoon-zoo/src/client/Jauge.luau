--[[
	Rôle    : jauge de lancer et du nid. L'aiguille suit l'heure du serveur ; « STOP » (bouton,
	          Espace ou manette, via l'Input Action System) demande l'arrêt. Le serveur juge.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Economie = require(Shared.Economie)
local Ui = require(script.Parent.Ui)

local Jauge = {}

local cadre = Ui.nouveau("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.66),
	Size = UDim2.new(0.6, 0, 0, 158),
	BackgroundColor3 = Ui.FOND,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 8,
}, Ui.gui)
Ui.coin(cadre, 16)
Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(480, 158), MinSize = Vector2.new(280, 158) }, cadre)
local titre = Ui.texte(cadre, "", 22, Ui.OR)
titre.Position = UDim2.fromOffset(0, 6)

local barre = Ui.nouveau("Frame", { Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 0, 32), BackgroundColor3 = Ui.CASE, BorderSizePixel = 0 }, cadre)
local function zone(couleur)
	return Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = couleur, BorderSizePixel = 0 }, barre)
end
local verte = zone(Ui.VERT)
local parfaite = zone(Ui.OR)
local aiguille = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 46), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2 }, barre)

local jauge = nil -- données envoyées par le serveur
local arrete = false
local connexion: RBXScriptConnection? = nil

local contexte = Ui.nouveau("InputContext", { Name = "Jauge", Enabled = false }, Ui.gui)
local arret = Ui.nouveau("InputAction", { Name = "Stop" }, contexte)
for _, touche in { Enum.KeyCode.Space, Enum.KeyCode.ButtonX } do
	Ui.nouveau("InputBinding", { KeyCode = touche }, arret)
end

local function stop()
	if not jauge or arrete then
		return
	end
	arrete = true
	Ui.son("ACCORD", 2)
	Ui.envoyer("arreterJauge")
	Ui.rebond(aiguille, 1.8)
end
arret.Pressed:Connect(stop)

local bouton = Ui.bouton(cadre, "STOP", Ui.ROUGE, stop)
bouton.AnchorPoint = Vector2.new(0.5, 0)
bouton.Position = UDim2.new(0.5, 0, 0, 86)
bouton.Size = UDim2.fromOffset(180, 62)
bouton.TextSize = 28

function Jauge.cacher()
	jauge = nil
	contexte.Enabled = false
	cadre.Visible = false
	if GuiService.SelectedObject == bouton then
		GuiService.SelectedObject = nil
	end
	if connexion then
		connexion:Disconnect()
		connexion = nil
	end
end

function Jauge.montrer(data)
	Jauge.cacher()
	Ui.fermer()
	jauge, arrete = data, false
	verte.Position, verte.Size = UDim2.fromScale(data.centre, 0), UDim2.fromScale(data.largeur, 1)
	parfaite.Position, parfaite.Size = UDim2.fromScale(data.centre, 0), UDim2.fromScale(data.largeur * Reglages.PART_PARFAIT, 1)
	cadre.Visible, contexte.Enabled = true, true
	Ui.rebond(cadre)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = bouton
	end
	connexion = RunService.RenderStepped:Connect(function()
		local temps = workspace:GetServerTimeNow() - data.debut
		local reste = math.max(0, math.ceil(data.duree - temps))
		titre.Text = (if data.phase == "lancer" then "Lance-toi !" else "Attrape l'œuf !") .. "  " .. reste .. " s"
		if not arrete then
			aiguille.Position = UDim2.fromScale(Economie.aiguille(math.max(0, temps), data.periode), 0.5)
		end
	end)
end

return Jauge
