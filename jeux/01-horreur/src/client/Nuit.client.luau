--[[
	Rôle    : annonce la nuit de la partie (un seul message) et montre l'orage : éclair (correction de
	          couleur locale), tonnerre et message. « FlashsReduits », mouvement réduit ou
	          REDUIRE_EFFETS : une montée de lumière douce au lieu du flash.
	          Le serveur (Nuit.server) décide de tout ; ici on affiche seulement.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Nuits = require(Partage:WaitForChild("Nuits"))
local Reglages = require(Partage:WaitForChild("Reglages"))
local Notification = require(script.Parent:WaitForChild("Outils"):WaitForChild("Notification"))
local Lecteur = require(script.Parent:WaitForChild("Audio"):WaitForChild("Lecteur"))

local joueur = Players.LocalPlayer
local annoncee: string? = nil

local function annoncer()
	if joueur:GetAttribute("EnJeu") ~= true then
		annoncee = nil
		return
	end
	local nom = workspace:GetAttribute("Nuit")
	if type(nom) ~= "string" or nom == annoncee or not Nuits.NUITS[nom] then
		return
	end
	annoncee = nom
	task.delay(Nuits.DELAI_ANNONCE, function()
		if annoncee == nom and joueur:GetAttribute("EnJeu") == true then
			Notification.afficher(Nuits.NUITS[nom].texte, Nuits.DUREE_ANNONCE)
		end
	end)
end

local function eclair()
	if workspace:GetAttribute("Tonnerre") ~= true or joueur:GetAttribute("EnJeu") ~= true then
		return
	end
	local doux = joueur:GetAttribute("FlashsReduits") == true or GuiService.ReducedMotionEnabled or Reglages.REDUIRE_EFFETS
	local effet = Instance.new("ColorCorrectionEffect")
	effet.Name = "Eclair"
	effet.Brightness = if doux then 0 else 0.4 -- un seul flash, jamais répété (épilepsie)
	effet.Parent = Lighting
	local info = if doux
		then TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true)
		else TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(effet, info, { Brightness = if doux then 0.08 else 0 }):Play()
	Debris:AddItem(effet, 3)
	local son = Lecteur.creer("TONNERRE", Lecteur.Effets, SoundService)
	if son then
		son:Play()
		Debris:AddItem(son, 10)
	end
	Notification.afficher(Nuits.MESSAGE_TONNERRE, Nuits.DUREE_TONNERRE)
end

workspace:GetAttributeChangedSignal("Nuit"):Connect(annoncer)
joueur:GetAttributeChangedSignal("EnJeu"):Connect(annoncer)
workspace:GetAttributeChangedSignal("Tonnerre"):Connect(eclair)
annoncer()
