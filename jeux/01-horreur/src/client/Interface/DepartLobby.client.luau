--!strict
--[[
	Rôle    : retour immédiat au départ de la cour vers le manoir. Le serveur (LobbyZones) pose l'attribut
	          « Depart » sur chaque membre du groupe dès qu'il lance la téléportation ; ce script affiche
	          aussitôt un écran « Direction le manoir… » avec des points qui bougent, et le confie aussi à
	          Roblox (SetTeleportGui) pour qu'il reste jusqu'à l'arrivée. Créer un serveur de partie neuf
	          prend une dizaine de secondes : sans cet écran on croit que le jeu est figé.
	          Si la téléportation rate, « Depart » repasse à nil et l'écran disparaît.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "DepartLobby"
ecran.IgnoreGuiInset = true
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 100
ecran.Enabled = false

local fond = Instance.new("Frame")
fond.Name = "Fond"
fond.Size = UDim2.fromScale(1, 1)
fond.BackgroundColor3 = E.NOIR
fond.BorderSizePixel = 0
fond.Active = true -- avale les clics pendant le départ
fond.Parent = ecran

local titre = E.texteCentre(fond, "Titre", 0.38, 0.12, E.POLICE_TITRE, 22, 44)
titre.TextColor3 = E.PAPIER
local sousTitre = E.texteCentre(fond, "SousTitre", 0.52, 0.07, E.POLICE_TEXTE, 14, 20)
sousTitre.TextColor3 = E.OR_TERNI
sousTitre.Text = "Le manoir se prépare, ça peut durer une vingtaine de secondes."

local function ouvrir(parent: Instance)
	ecran.Parent = parent
end
ouvrir(joueur:WaitForChild("PlayerGui"))

-- Copie pour Roblox : elle reste affichée pendant tout le changement de serveur
local copie = ecran:Clone()
copie.Enabled = true
local titreCopie = copie:FindFirstChild("Titre", true) :: TextLabel?

local fin = 0
local function maj()
	if joueur:GetAttribute("Depart") == true then
		ecran.Enabled = true
		TeleportService:SetTeleportGui(copie)
		local debut = os.clock()
		local mon = os.clock()
		fin = mon
		task.spawn(function()
			while joueur:GetAttribute("Depart") == true and fin == mon do
				local points = string.rep(".", math.floor((os.clock() - debut) * 2) % 4)
				local texte = "Direction le manoir" .. points
				titre.Text = texte
				if titreCopie then
					titreCopie.Text = texte
				end
				task.wait(0.25)
			end
		end)
	else
		fin = 0
		ecran.Enabled = false
	end
end
joueur:GetAttributeChangedSignal("Depart"):Connect(maj)
maj()
