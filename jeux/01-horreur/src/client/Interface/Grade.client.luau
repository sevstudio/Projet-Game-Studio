--!strict
--[[
	Rôle    : grade de ménage du joueur (Shared/Grades, attribut « PointsMenage » posé par Grades.server) :
	          - lobby : petit panneau en bas à gauche, avec la barre jusqu'au grade suivant ;
	          - partout : un message quand on monte en grade.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Grades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Grades"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))
local Notification = require(script.Parent.Parent:WaitForChild("Outils"):WaitForChild("Notification"))

local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "Grade"
ecran.ResetOnSpawn = false
ecran:SetAttribute("Lobby", true)
ecran.DisplayOrder = 5
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local plaque = E.feuille(ecran, "Plaque", UDim2.new(0, 16, 1, -16), UDim2.fromOffset(280, 88))
E.adapter(plaque, 800, 400)
local function texte(nom: string, y: number, taille: number, police: Enum.Font, couleur: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.Position = UDim2.fromOffset(18, y)
	t.Size = UDim2.new(1, -36, 0, taille + 4)
	t.BackgroundTransparency = 1
	t.Font = police
	t.TextSize = taille
	t.TextColor3 = couleur
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = plaque
	return t
end
local nom = texte("Nom", 12, 22, E.POLICE_FORTE, E.PAPIER)
local _, remplir = E.barre(plaque, "Avancement", UDim2.fromOffset(18, 42), UDim2.new(1, -36, 0, 6), E.SANG)
local suite = texte("Suite", 56, 19, E.POLICE_TEXTE, E.PAPIER)

-- tactile : le bas gauche est au joystick, la plaque monte en haut à gauche
local function placer()
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	plaque.AnchorPoint = Vector2.new(0, if tactile then 0 else 1)
	plaque.Position = if tactile then UDim2.fromOffset(16, 8) else UDim2.new(0, 16, 1, -16)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
placer()

local rangConnu: number? = nil
local function maj()
	local points = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
	ecran.Enabled = type(points) == "number" and joueur:GetAttribute("DansLeManoir") ~= true
		and joueur:GetAttribute("Chasse") ~= true -- sur téléphone, le bandeau de la Chasse passe au même endroit
	if type(points) ~= "number" then
		return
	end
	local rang = Grades.rang(points)
	local grade, suivant = Grades.LISTE[rang], Grades.LISTE[rang + 1]
	local part, manque = Grades.progression(points)
	nom.Text = grade.nom
	remplir(part)
	suite.Text = if suivant then ("Encore %d points : %s"):format(manque, suivant.nom) else ("%d points"):format(points)
	-- pas à la première lecture (ni à la seconde, qui rattrape la partie d'avant) : seulement en gagnant
	if rangConnu and rang > rangConnu and joueur:GetAttribute("EnJeu") == true then
		Notification.afficher("Nouveau grade : " .. grade.nom .. " !", 4)
	end
	rangConnu = rang
end
joueur:GetAttributeChangedSignal(Grades.ATTRIBUT_POINTS):Connect(maj)
joueur:GetAttributeChangedSignal("DansLeManoir"):Connect(maj)
joueur:GetAttributeChangedSignal("Chasse"):Connect(maj)
ecran.Parent = joueur:WaitForChild("PlayerGui")
maj()
