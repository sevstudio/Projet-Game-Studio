--[[
	Rôle    : bouton écrou en haut de l'écran, à côté des boutons de Roblox, et fenêtre « Paramètres » :
	          volume de la musique et interrupteur des animaux des autres. Les choix sont appliqués ici
	          tout de suite, puis gardés par le serveur (demande « reglage »).
	          L'attribut local VoirAutres est lu par Animaux et Inventaire.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)

local Parametres = {}

local BLANC = Color3.new(1, 1, 1)
local PAS = 0.1

local choix = { musique = 1, voirAutres = true }
local volumeAvant = 1 -- remis quand on rallume la musique

------------------------------------------------------------------------------- Appliquer, garder

local envois = {} -- [nom] = numéro du dernier changement : on n'envoie que le dernier d'une glissade

local function appliquer(nom: string, valeur: any)
	choix[nom] = valeur
	if nom == "musique" then
		if valeur > 0 then
			volumeAvant = valeur
		end
		Audio.regler(valeur)
	else
		Ui.joueur:SetAttribute("VoirAutres", valeur)
	end
end

local function changer(nom: string, valeur: any)
	appliquer(nom, valeur)
	envois[nom] = (envois[nom] or 0) + 1
	local moi = envois[nom]
	task.delay(0.4, function()
		if envois[nom] == moi then
			Ui.envoyer("reglage", nom, valeur)
		end
	end)
end

-- Choix gardés par le serveur : lus une fois, à l'arrivée ; ensuite c'est l'écran qui décide.
local recu = false
function Parametres.etat(etat)
	if not recu then
		recu = true
		appliquer("musique", etat.musique)
		appliquer("voirAutres", etat.voirAutres)
	end
end

---------------------------------------------------------------------------------------- Fenêtre

local function ligne(c: Instance, ordre: number, titre: string, detail: string, hauteur: number): Frame
	local carte = Ui.carte(c, Ui.CASE, 100, hauteur)
	carte.Size, carte.LayoutOrder = UDim2.new(1, 0, 0, hauteur), ordre
	for _, l in { { titre, 22, 9, BLANC }, { detail, 15, 37, Color3.fromRGB(200, 204, 230) } } do
		local t = Ui.texte(carte, l[1] :: string, l[2] :: number, l[4] :: Color3)
		t.AutomaticSize = Enum.AutomaticSize.None
		t.Position, t.Size = UDim2.fromOffset(16, l[3] :: number), UDim2.new(1, -140, 0, (l[2] :: number) + 6)
		t.TextScaled = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		Ui.nouveau("UITextSizeConstraint", { MaxTextSize = l[2] }, t)
	end
	return carte
end

-- Interrupteur : un bloc blanc qui glisse, vert à droite (oui), gris à gauche (non). Rend mettre(valeur).
local function interrupteur(carte: Frame, valeur: boolean, surChange: (boolean) -> ()): (boolean) -> ()
	local b = Ui.nouveau("TextButton", { Name = "Interrupteur", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 13), Size = UDim2.fromOffset(92, 44), BorderSizePixel = 0, ZIndex = 3 }, carte)
	Ui.contour(b)
	local mot = Ui.texte(b, "", 17)
	mot.AutomaticSize = Enum.AutomaticSize.None
	mot.Size = UDim2.new(1, -44, 1, 0)
	local bloc = Ui.nouveau("Frame", { Size = UDim2.new(0, 40, 1, 0), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 3 }, b)
	Ui.contour(bloc)
	Ui.relief(bloc, 0.14)
	local function mettre(v: boolean)
		valeur = v
		b.BackgroundColor3 = if v then Ui.VERT else Ui.GRIS
		mot.Text = if v then "OUI" else "NON"
		mot.Position = UDim2.fromOffset(if v then 2 else 42, 0)
		local place = UDim2.new(if v then 1 else 0, if v then -40 else 0, 0, 0)
		if Ui.reduit() or not b:IsDescendantOf(Ui.gui) then
			bloc.Position = place
		else
			bloc:TweenPosition(place, Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.14, true)
		end
	end
	mettre(valeur)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		mettre(not valeur)
		surChange(valeur)
	end)
	return mettre
end

-- Barre à faire glisser (souris, doigt), avec − et + pour la manette. Rend mettre(valeur).
local function glissiere(carte: Frame, valeur: number, surChange: (number) -> ()): (number) -> ()
	local fond, regler = Ui.barre(carte, Ui.VERT, 34)
	fond.Position, fond.Size = UDim2.fromOffset(74, 76), UDim2.new(1, -148, 0, 34)
	local curseur = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 46), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 4 }, fond)
	Ui.contour(curseur)
	Ui.relief(curseur, 0.14)
	local function mettre(v: number)
		valeur = v
		regler(v, if v > 0 then math.floor(v * 100 + 0.5) .. " %" else "Coupée")
		curseur.Position = UDim2.fromScale(v, 0.5)
	end
	mettre(valeur)
	local function vers(v: number)
		v = math.clamp(math.floor(v / 0.05 + 0.5) * 0.05, 0, 1)
		if v ~= valeur then
			mettre(v)
			surChange(v)
		end
	end
	for _, e in { { "−", 0, -PAS }, { "+", 1, PAS } } do
		local b = Ui.bouton(carte, e[1] :: string, Ui.BLEU, function()
			vers(valeur + (e[3] :: number))
		end)
		b.AnchorPoint, b.Position, b.Size = Vector2.new(e[2] :: number, 0), UDim2.new(e[2] :: number, if e[2] == 0 then 14 else -14, 0, 71), UDim2.fromOffset(44, 44)
		b.TextSize, b.ZIndex = 30, 3
	end
	local prise = Ui.nouveau("TextButton", { Name = "Glissiere", Text = "", BackgroundTransparency = 1, Selectable = false, Position = UDim2.fromOffset(-10, -8), Size = UDim2.new(1, 20, 1, 16), ZIndex = 6 }, fond)
	prise.InputBegan:Connect(function(debut)
		if debut.UserInputType ~= Enum.UserInputType.MouseButton1 and debut.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local function suivre(entree: InputObject)
			if not fond:IsDescendantOf(Ui.gui) then
				return -- fenêtre fermée ou redessinée pendant la glissade
			end
			vers((entree.Position.X - fond.AbsolutePosition.X) / fond.AbsoluteSize.X)
		end
		suivre(debut)
		local bouge, fin
		bouge = UserInputService.InputChanged:Connect(function(entree)
			if entree == debut or (debut.UserInputType == Enum.UserInputType.MouseButton1 and entree.UserInputType == Enum.UserInputType.MouseMovement) then
				suivre(entree)
			end
		end)
		fin = UserInputService.InputEnded:Connect(function(entree)
			if entree == debut or entree.UserInputType == debut.UserInputType then
				bouge:Disconnect()
				fin:Disconnect()
			end
		end)
	end)
	return mettre
end

function Parametres.ouvrir()
	Ui.ouvrir("Paramètres", function(c)
		local son = ligne(c, 1, "Musique", "Les bruitages restent", 128)
		local mettreVolume, mettreSon
		mettreSon = interrupteur(son, choix.musique > 0, function(oui)
			changer("musique", if oui then volumeAvant else 0)
			mettreVolume(choix.musique)
		end)
		mettreVolume = glissiere(son, choix.musique, function(v)
			if (v > 0) ~= (choix.musique > 0) then
				mettreSon(v > 0)
			end
			changer("musique", v)
		end)
		interrupteur(ligne(c, 2, "Animaux des autres", "Non : le jeu est plus fluide", 72), choix.voirAutres, function(oui)
			changer("voirAutres", oui)
		end)
	end, false, Ui.BLEU, "reglages")
end

------------------------------------------------------------------------------- Bouton du haut

local COTE = 44 -- comme les boutons de Roblox
local bouton = Ui.nouveau("TextButton", { Name = "Reglages", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(COTE, COTE), BackgroundColor3 = Ui.CASE, BorderSizePixel = 0 }, Hud.cadre)
Ui.contour(bouton)
Ui.relief(bouton, 0.1)
Ui.icone(bouton, "reglages", 34)
Ui.animer(bouton)
bouton.Activated:Connect(function()
	Ui.son("CLIC", 1)
	Parametres.ouvrir()
end)

-- TopbarInset : la place que Roblox laisse libre dans sa barre ; elle commence après ses propres boutons.
local function placer()
	local libre = GuiService.TopbarInset -- compté depuis le haut de l'écran, l'interface depuis le bas de la barre
	local coin = Ui.gui.AbsolutePosition + GuiService:GetGuiInset()
	bouton.Position = UDim2.fromOffset(libre.Min.X + 10 - coin.X, libre.Max.Y - COTE - 2 - coin.Y) -- aligné sur ceux de Roblox
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placer)
Ui.gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(placer)
placer()

return Parametres
