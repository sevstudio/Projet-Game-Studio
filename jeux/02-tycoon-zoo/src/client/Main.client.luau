--[[
	Rôle    : point d'entrée du client : charge l'interface et les effets, puis répartit les
	          événements du serveur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Fenetres = require(script.Parent.Fenetres)
local Jauge = require(script.Parent.Jauge)
local Revelation = require(script.Parent.Revelation)
local Decor = require(script.Parent.Decor)
require(script.Parent.Animaux)

local UserInputService = game:GetService("UserInputService")

local accueilFait = false
local evenements = {}

function evenements.etat(data)
	Ui.etat = data
	Hud.etat()
	if not accueilFait then
		accueilFait = true
		if not data.premierOeuf then
			Fenetres.premierOeuf()
			return
		end
	end
	Ui.rafraichir()
end

function evenements.message(texte)
	Ui.message(texte)
end

function evenements.ouvrir(quoi)
	if Ui.etat and Fenetres[quoi] then
		Fenetres[quoi]()
	end
end

function evenements.jauge(data)
	Jauge.montrer(data)
end

function evenements.vol(data)
	Jauge.cacher()
	Ui.fermer()
	Decor.vol(data.duree)
end

function evenements.finChasse()
	Jauge.cacher()
	Decor.finVol()
	Revelation.suivante()
end

function evenements.revelation(data)
	Revelation.ajouter(data)
end

function evenements.horsLigne(data)
	Fenetres.horsLigne(data)
end

function evenements.achat(genre)
	Decor.achat(genre)
	if genre == "vente" or genre == "cadeau" then
		Hud.pluieDePieces()
	end
end

Ui.evenement.OnClientEvent:Connect(function(genre: string, data: any)
	if evenements[genre] then
		evenements[genre](data)
	end
end)

-- L'attribut change après « finChasse » ou avec : la révélation gagnée en chasse attend ici.
Ui.joueur:GetAttributeChangedSignal("EnChasse"):Connect(function()
	if not Ui.joueur:GetAttribute("EnChasse") then
		Revelation.suivante()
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
