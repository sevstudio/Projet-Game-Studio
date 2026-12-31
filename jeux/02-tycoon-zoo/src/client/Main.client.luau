--[[
	Rôle    : point d'entrée du client : charge l'interface et les effets, puis répartit les
	          événements du serveur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Boutiques = require(script.Parent.Boutiques)
local Administration = require(script.Parent.Administration)
local Jauge = require(script.Parent.Jauge)
local Revelation = require(script.Parent.Revelation)
local Decor = require(script.Parent.Decor)
local Cinematique = require(script.Parent.Cinematique)
local Inventaire = require(script.Parent.Inventaire)
require(script.Parent.Animaux)
require(script.Parent.Visiteurs)
require(script.Parent.Tutoriel)
require(script.Parent.Pseudos)
local Parametres = require(script.Parent.Parametres)

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Mise en scène de la chasse. Une fonction absente est sautée : le serveur avance seul.
local function jouer(nom: string, fonction: string, data: any)
	local module = script.Parent:FindFirstChild(nom)
	local f = module and require(module)[fonction]
	if f then
		f(data)
	else
		warn(("[TycoonZoo] mise en scène absente : %s.%s"):format(nom, fonction))
	end
end

local evenements = {}

function evenements.etat(data)
	Ui.etat = data
	Parametres.etat(data)
	Hud.etat()
	Inventaire.etat()
	Ui.rafraichir()
end

function evenements.message(texte)
	-- pendant la chasse, attendre le retour : la bannière cachait l'animal révélé
	while game:GetService("Players").LocalPlayer:GetAttribute("EnChasse") do
		task.wait(0.5)
	end
	Ui.message(texte)
end

-- Écran noir entre le quartier et le pied du canon.
local noir = Ui.nouveau("ScreenGui", { Name = "Noir", IgnoreGuiInset = true, DisplayOrder = 50, ResetOnSpawn = false }, Ui.joueur.PlayerGui)
local voile = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0 }, noir)

local function noircir(transparence: number, duree: number)
	TweenService:Create(voile, TweenInfo.new(duree), { BackgroundTransparency = transparence }):Play()
end

-- Une chasse, dans l'ordre (contrat : CONTRAT.md)
function evenements.versCanon(data)
	Ui.enChasse = true
	Ui.fermer(true)
	noircir(0, data.duree * 0.8)
end

function evenements.entreeCanon(data)
	noircir(1, 0.4)
	jouer("Canon", "entrer", data)
end

function evenements.jauge(data)
	Jauge.montrer(data)
end

function evenements.jaugeFin(data)
	jouer("Jauge", "fin", data)
end

function evenements.vol(data)
	jouer("Vol", "demarrer", data)
end

function evenements.cerceau(data)
	jouer("Vol", "cerceau", data)
end

function evenements.atterrissage(data)
	jouer("Cinematique", "atterrissage", data)
end

function evenements.tirage(data)
	Cinematique.tirage(data)
end

function evenements.finChasse()
	noircir(1, 0.3) -- mort ou départ pendant le noir
	Jauge.cacher()
	Cinematique.fin()
	-- les événements arrivent dans l'ordre : la révélation gagnée en chasse attend celui-ci
	Ui.enChasse = false
	Revelation.finChasse()
end

function evenements.arrivee(position)
	Cinematique.arrivee(position)
end

function evenements.revelation(data)
	Revelation.ajouter(data)
end

function evenements.horsLigne(data)
	Hud.horsLigne(data)
end

function evenements.chance(data)
	Boutiques.chance(data)
end

function evenements.boost(data)
	Boutiques.boost(data)
end

function evenements.rebirth(data)
	Boutiques.faitRebirth(data)
end

function evenements.admins(liste)
	Administration.liste(liste)
end

function evenements.vente(data)
	Hud.vente(data)
end

function evenements.achat(genre)
	Decor.achat(genre)
	if genre == "cadeau" or genre == "objectif" then
		Hud.pluieDePieces()
	end
end

Ui.evenement.OnClientEvent:Connect(function(genre: string, data: any)
	if evenements[genre] then
		evenements[genre](data)
	end
end)

-- Manette : B ferme la fenêtre.
UserInputService.InputBegan:Connect(function(entree)
	if entree.KeyCode == Enum.KeyCode.ButtonB then
		Ui.fermer()
	end
end)

-- Le serveur ignore les demandes tant que le profil charge : on redemande.
while not Ui.etat do
	Ui.envoyer("demanderEtat")
	task.wait(1)
end
