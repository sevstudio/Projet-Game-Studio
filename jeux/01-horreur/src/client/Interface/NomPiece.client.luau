--!strict
--[[
	Rôle    : le nom de la pièce (Shared/Pieces), petit et discret, quand on entre dans une autre pièce.
	          Rien pendant une cinématique, caché dans une armoire ou avec une poursuite proche ; pas de
	          répétition en faisant l'aller-retour. Purement visuel.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Pieces = require(Partage:WaitForChild("Pieces"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer
local CHASSE = { alerte = true, poursuite = true, attaque = true }

local ecran = Instance.new("ScreenGui")
ecran.Name = "NomPiece"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 4
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local texte = E.texteCentre(ecran, "Nom", 0.24, 0.06, E.POLICE_TITRE, 16, 28)
texte.Size = UDim2.fromScale(0.5, 0.06)
texte.TextStrokeColor3 = E.NOIR
texte.TextTransparency, texte.TextStrokeTransparency = 1, 1
ecran.Parent = joueur:WaitForChild("PlayerGui")

local FONDU = TweenInfo.new(0.4)
local generation = 0
local function montrer(visible: boolean)
	TweenService:Create(texte, FONDU, { TextTransparency = if visible then 0 else 1, TextStrokeTransparency = if visible then 0.4 else 1 }):Play()
end
local function afficher(nom: string)
	generation += 1
	local moi = generation
	texte.Text = nom
	montrer(true)
	task.delay(Reglages.PIECE_DUREE, function()
		if moi == generation then
			montrer(false)
		end
	end)
end

local function permis(position: Vector3): boolean
	if workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable or joueur:GetAttribute("Cache") ~= nil
		or joueur:GetAttribute("Invulnerable") == true then
		return false
	end
	local debut = workspace:GetAttribute("MancheDebut")
	if joueur:GetAttribute("Chasse") == true and (workspace:GetAttribute("ManchePhase") ~= "chasse"
		or (type(debut) == "number" and workspace:GetServerTimeNow() < debut)) then
		return false -- la consigne de la Chasse occupe cette place (AvisChasse)
	end
	local monstre = workspace:FindFirstChild("MonstreRodin")
	local racine = monstre and monstre:FindFirstChild("HumanoidRootPart")
	return not (monstre and CHASSE[monstre:GetAttribute("Etat") :: string] and racine and racine:IsA("BasePart")
		and (racine.Position - position).Magnitude < Reglages.PIECE_POURSUITE_PROCHE)
end

local actuelle: string? = nil
local vue: { [string]: number } = {} -- dernière fois qu'on y était
while true do
	task.wait(0.25)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if joueur:GetAttribute("EnJeu") ~= true or not (racine and racine:IsA("BasePart")) then
		actuelle = nil
		continue
	end
	local nom = Pieces.nom(racine.Position)
	if not nom then
		continue
	end
	if nom ~= actuelle and os.clock() - (vue[nom] or -math.huge) >= Reglages.PIECE_REPETITION and permis(racine.Position) then
		afficher(nom)
	end
	actuelle = nom
	vue[nom] = os.clock()
end
