--!strict
--[[
	Rôle    : colonne discrète à GAUCHE de l'écran pendant la partie (façon Monochrome) :
	          - « Touches » : rappel des touches selon l'appareil (clavier ou manette ; rien en
	            tactile, les boutons sont déjà à l'écran) ;
	          - « Réglages » : bouton qui ouvre le menu (touche P ou Y à la manette).
	          Menu Réglages : volume de la musique et des effets (SoundGroup Musique et Effets créés par
	          Audio/Lecteur), luminosité, sensibilité de la souris (souris seulement : la propriété ne
	          touche ni le doigt ni la manette), flashs réduits (attribut local FlashsReduits), rappel des
	          touches ; en Chasse, « Quitter la chasse » (ChoixFin, décidé par Vies.server). Le jeu continue derrière.
	          En bas à gauche sur ordinateur ; en tactile, sous le chrono (le bas gauche est au
	          joystick). Les achats sont à droite (Boutique). Caché au lobby et pendant l'intro (attribut EnJeu). Ne décide rien.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-21 (modifié : 2026-12-29, bouton « Réglages » plus grand au doigt)
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer

local TOUCHES = {
	Clavier = { { "E", "Prendre" }, { "Clic", "Nettoyer" }, { "X", "Doucement" }, { "Maj", "Courir" } },
	Manette = { { "X", "Prendre" }, { "R2", "Nettoyer" }, { "L2", "Doucement" }, { "L3", "Courir" } },
}
local HAUTEUR_LIGNE = 26
local TAILLE_DOIGT = Vector2.new(104, 44) -- en tactile : zone à toucher d'au moins 44 px

local function appareil(): string
	local prefere = UserInputService.PreferredInput
	if prefere == Enum.PreferredInput.Touch then
		return "Tactile"
	elseif prefere == Enum.PreferredInput.Gamepad or prefere == Enum.PreferredInput.MicroGamepad then
		return "Manette"
	end
	return "Clavier"
end

-- ============ Colonne ============
local ecran = Instance.new("ScreenGui")
ecran.Name = "ColonneGauche"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 5 -- comme le HUD, sous les messages (10)
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local colonne = Instance.new("Frame")
colonne.Name = "Colonne"
colonne.AutomaticSize = Enum.AutomaticSize.XY
colonne.BackgroundTransparency = 1
colonne.Parent = ecran
local liste = Instance.new("UIListLayout")
liste.SortOrder = Enum.SortOrder.LayoutOrder
liste.Padding = UDim.new(0, 4)
liste.Parent = colonne
colonne.BackgroundColor3 = E.NOIR
local marge = Instance.new("UIPadding")
marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)

local zoneTouches = Instance.new("Frame")
zoneTouches.Name = "Touches"
zoneTouches.LayoutOrder = 2
zoneTouches.AutomaticSize = Enum.AutomaticSize.XY
zoneTouches.BackgroundTransparency = 1
zoneTouches.Parent = colonne
liste:Clone().Parent = zoneTouches

-- Une ligne : [touche] libellé (petite case brun sombre à filet d'or, texte papier)
local function ligne(parent: Instance, classe: string, touche: string, texte: string): (GuiObject, TextLabel)
	local cadre = Instance.new(classe) :: any
	cadre.AutomaticSize = Enum.AutomaticSize.X
	cadre.Size = UDim2.fromOffset(0, HAUTEUR_LIGNE)
	cadre.BackgroundTransparency = 1
	if classe == "TextButton" then
		cadre.Text = ""
		cadre.AutoButtonColor = false
	end
	local disposition = Instance.new("UIListLayout")
	disposition.SortOrder = Enum.SortOrder.LayoutOrder
	disposition.FillDirection = Enum.FillDirection.Horizontal
	disposition.VerticalAlignment = Enum.VerticalAlignment.Center
	disposition.Padding = UDim.new(0, 8)
	disposition.Parent = cadre

	local case = Instance.new("TextLabel")
	case.Name = "Touche"
	case.LayoutOrder = 1
	case.Size = UDim2.fromOffset(42, HAUTEUR_LIGNE - 2)
	case.BackgroundColor3 = E.FOND
	case.BackgroundTransparency = E.TRANSPARENCE_FOND
	case.Font = Enum.Font.GothamMedium
	case.TextSize = 14
	case.TextColor3 = E.PAPIER
	case.Text = touche
	local coins = Instance.new("UICorner")
	coins.CornerRadius = UDim.new(0, 4)
	coins.Parent = case
	local filet = Instance.new("UIStroke")
	filet.Color = E.OR_TERNI
	filet.Transparency = 0.4
	filet.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	filet.Parent = case
	case.Parent = cadre

	local libelle = Instance.new("TextLabel")
	libelle.Name = "Libelle"
	libelle.LayoutOrder = 2
	libelle.AutomaticSize = Enum.AutomaticSize.X
	libelle.Size = UDim2.fromOffset(0, HAUTEUR_LIGNE)
	libelle.BackgroundTransparency = 1
	libelle.Font = E.POLICE_TEXTE
	libelle.TextSize = 21
	libelle.TextColor3 = E.PAPIER
	libelle.TextStrokeColor3 = E.NOIR
	libelle.TextStrokeTransparency = 0.5
	libelle.Text = texte
	libelle.Parent = cadre

	cadre.Parent = parent
	return cadre, libelle
end

local boutonReglages = ligne(colonne, "TextButton", "P", "Réglages") :: TextButton
boutonReglages.Name = "BoutonReglages"
boutonReglages.LayoutOrder = 3
local zoneDoigt = Instance.new("UISizeConstraint")
zoneDoigt.Parent = boutonReglages
-- au doigt : un fond sombre pour voir où toucher (à la souris, la case « P » suffit)
boutonReglages.BackgroundColor3 = E.NOIR
E.coins(boutonReglages, 4)
;(boutonReglages:FindFirstChildOfClass("UIListLayout") :: UIListLayout).HorizontalAlignment = Enum.HorizontalAlignment.Center

local toucheReglages = boutonReglages:FindFirstChild("Touche") :: TextLabel
local touchesAffichees = true

local function majTouches()
	for _, enfant in zoneTouches:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	local quoi = appareil()
	local tactile = quoi == "Tactile"
	-- tactile : sous le chrono, en haut à gauche ; sinon en bas à gauche
	colonne.AnchorPoint = if tactile then Vector2.new(0, 0) else Vector2.new(0, 1)
	colonne.Position = if tactile then UDim2.new(0, 16, 0.07, 40) else UDim2.new(0, 16, 1, -24)
	toucheReglages.Visible = not tactile
	-- fond sombre derrière les lignes : les flèches au sol passaient sous « P Réglages » et le brouillaient
	colonne.BackgroundTransparency = if tactile then 1 else 0.4
	boutonReglages.BackgroundTransparency = if tactile then 0.5 else 1
	zoneDoigt.MinSize = if tactile then TAILLE_DOIGT else Vector2.zero
	toucheReglages.Text = if quoi == "Manette" then "Y" else "P"
	zoneTouches.Visible = touchesAffichees and not tactile
	for i, t in TOUCHES[quoi] or {} do
		if joueur:GetAttribute("EstMonstre") == true and t[2] ~= "Courir" then
			continue -- le monstre ne prend rien et ne nettoie pas
		end
		local cadre = ligne(zoneTouches, "Frame", t[1], t[2])
		cadre.LayoutOrder = i
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(majTouches)
joueur:GetAttributeChangedSignal("Cache"):Connect(function() -- dans une armoire : rien que la vue
	colonne.Visible = joueur:GetAttribute("Cache") == nil
end)
majTouches()

marge.Parent = colonne
ecran.Parent = joueur:WaitForChild("PlayerGui")

-- ============ Menu Réglages ============
local menu = E.pleinEcran("MenuReglages", 20)
menu.ecran.Enabled = false
menu.groupe.BackgroundTransparency = 0.45 -- voile : on voit encore la partie derrière

local feuille = Instance.new("Frame")
feuille.Name = "Feuille"
feuille.AnchorPoint = Vector2.new(0.5, 0.5)
feuille.Position = UDim2.fromScale(0.5, 0.5)
feuille.Size = UDim2.fromOffset(680, 330) -- deux colonnes : tient sur un téléphone de 705 x 338
feuille.BackgroundTransparency = 1
feuille.SelectionGroup = true -- la manette reste dans le menu
feuille.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
feuille.Parent = menu.groupe
E.feuille(feuille, "Fond", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), true).ZIndex = 0
E.adapter(feuille, 700, 336)

local titre = E.texteCentre(feuille, "Titre", 0.11, 0.14, E.POLICE_TITRE, 18, 40)
titre.Text = "Réglages"
titre.TextColor3 = E.SANG

local HAUTEUR = 48
local function bouton(parent: Instance, nom: string, texte: string, x: number, largeur: number): TextButton
	return E.bouton(parent, nom, texte, UDim2.fromOffset(x, HAUTEUR / 2), UDim2.fromOffset(largeur, HAUTEUR))
end

local function texteLigne(parent: Instance, texte: string, x: number, largeur: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromOffset(x, 0)
	t.Size = UDim2.fromOffset(largeur, HAUTEUR)
	t.BackgroundTransparency = 1
	t.Font = E.POLICE_TEXTE
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = E.PAPIER
	t.Text = texte
	t.ZIndex = 2
	E.limiterTexte(t, 14, 24)
	t.Parent = parent
	return t
end

-- Une ligne de 310 px : colonne 1 ou 2, rang 1 à 3
local function rangee(colonneMenu: number, rang: number, texte: string): Frame
	local f = Instance.new("Frame")
	f.Name = texte
	f.Position = UDim2.fromOffset(if colonneMenu == 1 then 22 else 348, 74 + (rang - 1) * 62)
	f.Size = UDim2.fromOffset(310, HAUTEUR)
	f.BackgroundTransparency = 1
	f.Parent = feuille
	texteLigne(f, texte, 0, 130)
	return f
end

-- « − valeur + » : « montrer » reçoit le cran, l'applique et renvoie le texte
local function ligneCrans(f: Frame, mini: number, maxi: number, depart: number, montrer: (number) -> string): TextButton
	local cran = depart
	local moins = bouton(f, "Moins", "−", 162, 52)
	local valeur = texteLigne(f, "", 191, 66)
	valeur.TextXAlignment = Enum.TextXAlignment.Center
	local plus = bouton(f, "Plus", "+", 284, 52)
	local function changer(delta: number)
		cran = math.clamp(cran + delta, mini, maxi)
		valeur.Text = montrer(cran)
	end
	valeur.Text = montrer(depart)
	moins.Activated:Connect(function()
		changer(-1)
	end)
	plus.Activated:Connect(function()
		changer(1)
	end)
	return moins
end

-- Oui / non
local function ligneChoix(f: Frame, texte: string, basculer: () -> string)
	local b = bouton(f, "Choix", texte, 230, 160)
	b.Activated:Connect(function()
		(b:FindFirstChild("Libelle") :: TextLabel).Text = basculer()
	end)
end

-- Volume : % du volume prévu dans Reglages, appliqué au SoundGroup du même nom
-- shortcut: les réglages ne sont pas sauvegardés entre deux sessions ; un DataStore si les joueurs le demandent
local PAS = Reglages.REGLAGES_PAS_VOLUME
local function ligneVolume(nomGroupe: string, texte: string, base: number, rang: number): TextButton
	local f = rangee(1, rang, texte)
	local moins = ligneCrans(f, 0, 100 // PAS, 100 // PAS, function(cran)
		local groupe = SoundService:FindFirstChild(nomGroupe)
		if groupe and groupe:IsA("SoundGroup") then
			groupe.Volume = base * cran * PAS / 100
		end
		return cran * PAS .. " %"
	end)
	return moins
end

local premier = ligneVolume("Musique", "Musique", Reglages.VOLUME_MUSIQUE, 1)
ligneVolume("Effets", "Effets sonores", Reglages.VOLUME_EFFETS, 2)

-- Luminosité : une correction à part, pour ne pas se battre avec le fondu d'Eclairage
local lumiere = Instance.new("ColorCorrectionEffect")
lumiere.Name = "Luminosite"
lumiere.Parent = Lighting
ligneCrans(rangee(1, 3, "Luminosité"), -Reglages.LUMINOSITE_CRANS, Reglages.LUMINOSITE_CRANS, 0, function(cran)
	lumiere.Brightness = cran * Reglages.LUMINOSITE_PAS
	return if cran > 0 then "+" .. cran else tostring(cran)
end)

local zoneSouris = rangee(2, 1, "Souris (vitesse)")
local SENS = Reglages.SENSIBILITE_PAS
local cran1 = math.round(1 / SENS)
ligneCrans(zoneSouris, math.round(Reglages.SENSIBILITE_MIN / SENS), math.round(Reglages.SENSIBILITE_MAX / SENS), cran1, function(cran)
	UserInputService.MouseDeltaSensitivity = cran * SENS
	return ("x%.1f"):format(cran * SENS)
end)

ligneChoix(rangee(2, 2, "Flashs réduits"), "Non", function()
	local reduits = joueur:GetAttribute("FlashsReduits") ~= true
	joueur:SetAttribute("FlashsReduits", reduits)
	return if reduits then "Oui" else "Non"
end)

ligneChoix(rangee(2, 3, "Rappel des touches"), "Affiché", function()
	touchesAffichees = not touchesAffichees
	majTouches()
	return if touchesAffichees then "Affiché" else "Caché"
end)

local fermer = E.bouton(feuille, "Fermer", "Fermer", UDim2.fromOffset(340, 291), UDim2.fromOffset(200, HAUTEUR), "principal")
fermer.Modal = true -- libère la souris si la caméra la bloque
local quitter = E.bouton(feuille, "QuitterChasse", "Quitter la chasse", UDim2.fromOffset(177, 291), UDim2.fromOffset(310, HAUTEUR))

local function ouvrir(visible: boolean)
	menu.ecran.Enabled = visible
	menu.groupe.GroupTransparency = 0
	zoneSouris.Visible = appareil() == "Clavier" -- la sensibilité ne concerne que la souris
	quitter.Visible = joueur:GetAttribute("Chasse") == true
	fermer.Position = UDim2.fromOffset(if quitter.Visible then 503 else 340, 291)
	fermer.Size = UDim2.fromOffset(if quitter.Visible then 310 else 200, HAUTEUR)
	if visible and appareil() == "Manette" then
		GuiService.SelectedObject = premier
	elseif not visible and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu.ecran) then
		GuiService.SelectedObject = nil
	end
end
fermer.Activated:Connect(function()
	ouvrir(false)
end)
quitter.Activated:Connect(function()
	ouvrir(false)
	;(ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("ChoixFin") :: RemoteEvent):FireServer("Lobby")
end)
boutonReglages.Activated:Connect(function()
	ouvrir(not menu.ecran.Enabled)
end)

local function surTouche(_: string, etat: Enum.UserInputState): Enum.ContextActionResult
	if etat == Enum.UserInputState.Begin then
		ouvrir(not menu.ecran.Enabled)
	end
	return Enum.ContextActionResult.Sink
end

-- caché au lobby et pendant l'intro ; la touche n'est active qu'en partie
local function majVisibilite()
	local enJeu = joueur:GetAttribute("EnJeu") == true
	ecran.Enabled = enJeu
	if enJeu then
		ContextActionService:BindAction("OuvrirReglages", surTouche, false,
			Reglages.REGLAGES_TOUCHE_CLAVIER, Reglages.REGLAGES_TOUCHE_MANETTE)
	else
		ContextActionService:UnbindAction("OuvrirReglages")
		ouvrir(false)
	end
end
joueur:GetAttributeChangedSignal("EnJeu"):Connect(majVisibilite)
joueur:GetAttributeChangedSignal("EstMonstre"):Connect(majTouches)
majVisibilite()
