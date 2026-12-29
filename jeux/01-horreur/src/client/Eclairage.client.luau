--!strict
--[[
	Rôle    : ambiance sombre du manoir. Dès que le joueur entre dans le manoir (attribut DansLeManoir,
	          écrit par le serveur), applique Reglages.ECLAIRAGE_MANOIR à Lighting et ajoute une
	          correction de couleur (contraste, couleurs ternies, teinte froide), en fondu de 2 s.
	          Local et purement visuel : la cour d'attente garde l'éclairage de la place. Retour à la cour sans
	          téléportation (fin de partie dans Studio) : la lumière d'avant revient, la correction disparaît.
	          Les chiffres sont dans Shared/Reglages (réglés d'après 06-Styles-valides).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-14 (modifié : 2026-12-14, lumière rendue au retour dans la cour)
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))

local joueur = Players.LocalPlayer
local FONDU = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

-- lumière du lobby, relevée une fois au chargement : plus tard, on tomberait au milieu d'un fondu (allers-retours en Chasse)
local avant: { [string]: any } = {}
for cle in Reglages.ECLAIRAGE_MANOIR do
	avant[cle] = (Lighting :: any)[cle]
end
local applique = false

local function appliquer()
	applique = true
	TweenService:Create(Lighting, FONDU, Reglages.ECLAIRAGE_MANOIR :: any):Play()
	local correction = Lighting:FindFirstChild("AmbianceManoir") :: ColorCorrectionEffect?
		or Instance.new("ColorCorrectionEffect")
	assert(correction)
	correction.Name = "AmbianceManoir"
	correction.Parent = Lighting
	TweenService:Create(correction, FONDU, Reglages.CORRECTION_MANOIR :: any):Play()
end

local function quitter()
	applique = false
	TweenService:Create(Lighting, FONDU, avant :: any):Play()
	local correction = Lighting:FindFirstChild("AmbianceManoir")
	if correction then
		correction:Destroy()
	end
end

local function suivre()
	local dedans = joueur:GetAttribute("DansLeManoir") == true
		or joueur:GetAttribute("Regarde") == true -- spectateur de la Chasse, resté au lobby (SpectateurChasse)
	if dedans and not applique then
		appliquer()
	elseif not dedans and applique then
		quitter()
	end
end
joueur:GetAttributeChangedSignal("DansLeManoir"):Connect(suivre)
joueur:GetAttributeChangedSignal("Regarde"):Connect(suivre)
suivre()
