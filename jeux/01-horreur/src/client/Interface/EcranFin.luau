--!strict
--[[
	Rôle    : écran de fin (plus aucune vie) : noir avec un voile bordeaux, le message
	          Reglages.MESSAGE_GAME_OVER, trois bougies éteintes et une ligne qui annonce la relance.
	          Il ne décide rien : la séquence screamer (Client/Screamer, agent B3) l'affiche à la
	          réception de PartieTerminee et le masque au Respawn suivant (le serveur renvoie alors au lobby).
	          Utilisation :
	            EcranFin.afficher()          -- ou afficher(message) : fin du joueur devenu le monstre, sans bougies
	            EcranFin.masquer(Reglages.DUREE_FONDU_SORTIE)
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-28
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local DISPLAY_ORDER = 110 -- au dessus de l'écran noir (100)
local TEXTE_RELANCE = "Retour au lobby..."

local EcranFin = {}

local plein: E.PleinEcran? = nil

local function creer(): E.PleinEcran
	local p = E.pleinEcran("EcranFin", DISPLAY_ORDER)

	E.toiles(p.groupe, 0.16)

	local titre = E.texteCentre(p.groupe, "Titre", 0.4, 0.16, E.POLICE_TITRE, 34, 100)
	titre.TextColor3 = E.SANG
	titre.Text = Reglages.MESSAGE_GAME_OVER

	-- filet sous le titre
	local filet = Instance.new("Frame")
	filet.Name = "Filet"
	filet.AnchorPoint = Vector2.new(0.5, 0.5)
	filet.Position = UDim2.fromScale(0.5, 0.5)
	filet.Size = UDim2.fromScale(0.3, 0.003)
	filet.BackgroundColor3 = E.SANG
	filet.BorderSizePixel = 0
	filet.Parent = p.groupe

	-- toutes les bougies éteintes
	local zone = Instance.new("Frame")
	zone.Name = "Vies"
	zone.AnchorPoint = Vector2.new(0.5, 0.5)
	zone.Position = UDim2.fromScale(0.5, 0.6)
	zone.Size = UDim2.fromScale(0.5, 0.1)
	zone.BackgroundTransparency = 1
	zone.Parent = p.groupe
	for _, bougie in E.rangeeBougies(zone, Reglages.VIES_DEPART) do
		bougie.allumer(false, false)
	end

	local relance = E.texteCentre(p.groupe, "Relance", 0.72, 0.05, E.POLICE_TEXTE, 14, 24)
	relance.TextColor3 = E.PAPIER
	relance.Text = TEXTE_RELANCE
	return p
end

-- Noir immédiat avec le message de fin
function EcranFin.afficher(message: string?)
	if not plein or not plein.ecran.Parent then
		plein = creer()
	end
	local p = plein :: E.PleinEcran
	;(p.groupe:FindFirstChild("Titre") :: TextLabel).Text = message or Reglages.MESSAGE_GAME_OVER
	;(p.groupe:FindFirstChild("Vies") :: Frame).Visible = message == nil
	p.montrer()
end

-- Fondu vers le jeu (dureeFondu en secondes, 0 = disparition immédiate)
function EcranFin.masquer(dureeFondu: number)
	if plein then
		plein.cacher(dureeFondu)
	end
end

return EcranFin
