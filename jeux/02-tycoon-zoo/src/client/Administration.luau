--[[
	Rôle    : fenêtre des admins : donner de l'argent ou de la force à un joueur du serveur ; pour le
	          créateur seulement, nommer et retirer des admins. Le serveur revérifie tout (server/Admin) :
	          cette fenêtre ne donne aucun droit.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Reglages = require(Shared.Reglages)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Fenetres = require(script.Parent.Fenetres)

local O = Fenetres.outils
local TITRE = "Administration"

local Administration = {}

local admins: { { id: number, nom: string } } = {}
local vise = 0 -- UserId du joueur choisi
local textes = { montant = "", pseudo = "" } -- gardés quand la fenêtre est redessinée

local function champ(parent: Instance, cle: string, invite: string): TextBox
	local t = Ui.nouveau("TextBox", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Font = Enum.Font.MontserratBlack, Text = textes[cle], PlaceholderText = invite, PlaceholderColor3 = Ui.GRIS, TextColor3 = Ui.NOIR, TextSize = 20, ClearTextOnFocus = false, Size = UDim2.new(0.2, 0, 1, 0) }, parent)
	Ui.contour(t)
	t:GetPropertyChangedSignal("Text"):Connect(function()
		textes[cle] = t.Text
	end)
	return t
end

local function donner(genre: string)
	local montant = Format.lire((textes.montant:gsub("%s", "")))
	if not Players:GetPlayerByUserId(vise) then
		Ui.message("Choisis d'abord un joueur")
	elseif not montant then
		Ui.message("Écris un montant : 5000, 10M…")
	else
		Ui.envoyer("adminDonner", vise, genre, montant)
	end
end

function Administration.ouvrir()
	Ui.envoyer("adminListe")
	Ui.ouvrir(TITRE, function(c)
		local createur = Ui.joueur:GetAttribute("Admin") == "createur"
		if not createur then
			Ui.texte(c, ("%d dons par jour. Au plus : %d h de revenu, ou une zone de force."):format(Reglages.ADMIN_DONS, Reglages.ADMIN_ARGENT_SECONDES // 3600), 16).LayoutOrder = 1
		end
		local joueurs = O.grille(c, UDim2.new(0.5, -5, 0, 58), 2)
		for _, p in Players:GetPlayers() do
			local b = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = if p.UserId == vise then Ui.BLEU else Ui.CASE, BorderSizePixel = 0 }, joueurs)
			Ui.contour(b, if p.UserId == vise then 4 else 3, if p.UserId == vise then Ui.OR else nil)
			O.etiquette(b, p.DisplayName .. (if p:GetAttribute("Admin") then "  (admin)" else ""), 19, UDim2.fromOffset(10, 5), UDim2.new(1, -20, 0, 24)).TextXAlignment = Enum.TextXAlignment.Left
			O.etiquette(b, ("%s   Force %s"):format(Format.argent(p:GetAttribute("Argent") or 0), Format.nombre(Progression.force(p:GetAttribute("Force") or 0))), 15, UDim2.fromOffset(10, 31), UDim2.new(1, -20, 0, 20), Ui.OR).TextXAlignment = Enum.TextXAlignment.Left
			b.Activated:Connect(function()
				vise = p.UserId
				Ui.rafraichir()
			end)
		end
		local dons = Ui.rangee(c, 50)
		dons.LayoutOrder = 3
		champ(dons, "montant", "Montant : 5000, 10M…").LayoutOrder = 1
		Ui.bouton(dons, "Donner l'argent", Ui.VERT, function()
			donner("argent")
		end).LayoutOrder = 2
		Ui.bouton(dons, "Donner la force", Ui.ORANGE, function()
			donner("force")
		end).LayoutOrder = 3
		if not createur then
			return
		end
		Ui.texte(c, "Admins", 24, Ui.OR).LayoutOrder = 4
		local nommer = Ui.rangee(c, 50)
		nommer.LayoutOrder = 5
		champ(nommer, "pseudo", "Pseudo Roblox").LayoutOrder = 1
		Ui.bouton(nommer, "Nommer admin", Ui.BLEU, function()
			local pseudo = textes.pseudo
			O.confirmer("Nommer un admin ?", pseudo .. " pourra donner de l'argent et de la force, avec une limite par jour.", "Nommer", function()
				Ui.envoyer("adminNommer", pseudo)
				textes.pseudo = ""
			end, Administration.ouvrir, Ui.BLEU)
		end).LayoutOrder = 2
		for i, a in admins do
			local ligne = Ui.carte(c, Ui.CASE, 100, 54)
			ligne.Size, ligne.LayoutOrder = UDim2.new(1, 0, 0, 54), 5 + i
			O.etiquette(ligne, a.nom, 20, UDim2.fromOffset(12, 12), UDim2.new(1, -150, 0, 28)).TextXAlignment = Enum.TextXAlignment.Left
			local b = Ui.bouton(ligne, "Retirer", Ui.ROUGE, function()
				Ui.envoyer("adminRetirer", a.id)
			end)
			b.AnchorPoint, b.Position, b.Size, b.ZIndex = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(120, 44), 2
		end
	end, false, Ui.OR, "admin")
end

-- Événement « admins » : la liste à jour (vide pour un admin nommé).
function Administration.liste(liste)
	admins = liste
	if Ui.ouverte() == TITRE then
		Ui.rafraichir()
	end
end

Hud.brancher({ admin = Administration.ouvrir })

return Administration
