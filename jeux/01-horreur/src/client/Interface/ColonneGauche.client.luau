--!strict
--[[
	Rôle    : colonne discrète à GAUCHE de l'écran pendant la partie (façon Monochrome) :
	          - « Touches » : rappel des touches selon l'appareil (clavier ou manette ; rien en
	            tactile, les boutons sont déjà à l'écran) ;
	          - « Réglages » : bouton qui ouvre le menu (touche P ou Y à la manette).
	          Menu Réglages : volume de la musique, volume des effets (SoundGroup Musique et Effets
	          créés par Audio/Lecteur), rappel des touches affiché ou caché. Le jeu continue derrière.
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
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer

local TOUCHES = {
	Clavier = { { "E", "Prendre" }, { "Clic", "Nettoyer" }, { "Maj", "Courir" } },
	Manette = { { "X", "Prendre" }, { "R2", "Nettoyer" }, { "L3", "Courir" } },
}
local HAUTEUR_LIGNE = 26
local TAILLE_DOIGT = Vector2.new(88, 44) -- en tactile : zone à toucher d'au moins 44 px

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
	case.Font = E.POLICE_TEXTE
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
	libelle.Font = E.POLICE_TITRE
	libelle.TextSize = 20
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
majTouches()

ecran.Parent = joueur:WaitForChild("PlayerGui")

-- ============ Menu Réglages ============
local menu = E.pleinEcran("MenuReglages", 20)
menu.ecran.Enabled = false
menu.groupe.BackgroundTransparency = 0.45 -- voile : on voit encore la partie derrière

local feuille = Instance.new("Frame")
feuille.Name = "Feuille"
feuille.AnchorPoint = Vector2.new(0.5, 0.5)
feuille.Position = UDim2.fromScale(0.5, 0.5)
feuille.Size = UDim2.fromScale(0.36, 0.5)
feuille.BackgroundTransparency = 1
feuille.SelectionGroup = true -- la manette reste dans le menu
feuille.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
feuille.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
feuille.Parent = menu.groupe
local proportions = Instance.new("UIAspectRatioConstraint")
proportions.AspectRatio = 800 / 476 -- panneau.png, comme Victoire
proportions.Parent = feuille
local tailleMini = Instance.new("UISizeConstraint")
tailleMini.MinSize = Vector2.new(330, 196)
tailleMini.Parent = feuille
E.image(feuille, "Parchemin", E.IMAGES.panneau, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1))

local titre = E.texteCentre(feuille, "Titre", 0.15, 0.13, E.POLICE_TITRE, 18, 36)
titre.Text = "Réglages"
titre.TextColor3 = E.BORDEAUX
titre.ZIndex = 2

-- Petit bouton parchemin (image bouton / boutonActif) avec son texte
local function bouton(nom: string, texte: string, x: number, y: number, largeur: number): ImageButton
	local b = Instance.new("ImageButton")
	b.Name = nom
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(x, y)
	b.Size = UDim2.fromScale(largeur, 0.13)
	b.BackgroundTransparency = 1
	b.Image = E.IMAGES.bouton
	b.HoverImage = E.IMAGES.boutonActif
	b.PressedImage = E.IMAGES.boutonActif
	b.ScaleType = Enum.ScaleType.Stretch
	b.ZIndex = 2
	local t = E.texteCentre(b, "Libelle", 0.5, 0.7, E.POLICE_TITRE, 12, 26)
	t.Text = texte
	t.TextColor3 = E.PAPIER
	t.ZIndex = 3
	b.Parent = feuille
	return b
end

local function intitule(texte: string, y: number): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Position = UDim2.fromScale(0.1, y)
	t.Size = UDim2.fromScale(0.42, 0.12)
	t.BackgroundTransparency = 1
	t.Font = E.POLICE_TITRE
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = E.ENCRE
	t.Text = texte
	t.ZIndex = 2
	E.limiterTexte(t, 12, 26)
	t.Parent = feuille
	return t
end

-- Volume : % du volume prévu dans Reglages, appliqué au SoundGroup du même nom
-- shortcut: les réglages ne sont pas sauvegardés entre deux sessions ; un DataStore si les joueurs le demandent
local function ligneVolume(nomGroupe: string, texte: string, base: number, y: number): ImageButton
	local pourcent = 100
	intitule(texte, y)
	local moins = bouton("Moins" .. nomGroupe, "−", 0.6, y, 0.09)
	local valeur = intitule("100 %", y)
	valeur.Position = UDim2.fromScale(0.66, y)
	valeur.Size = UDim2.fromScale(0.14, 0.12)
	valeur.TextXAlignment = Enum.TextXAlignment.Center
	local plus = bouton("Plus" .. nomGroupe, "+", 0.86, y, 0.09)
	local function appliquer(delta: number)
		pourcent = math.clamp(pourcent + delta, 0, 100)
		valeur.Text = pourcent .. " %"
		local groupe = SoundService:FindFirstChild(nomGroupe)
		if groupe and groupe:IsA("SoundGroup") then
			groupe.Volume = base * pourcent / 100
		end
	end
	moins.Activated:Connect(function()
		appliquer(-Reglages.REGLAGES_PAS_VOLUME)
	end)
	plus.Activated:Connect(function()
		appliquer(Reglages.REGLAGES_PAS_VOLUME)
	end)
	return moins
end

local premier = ligneVolume("Musique", "Musique", Reglages.VOLUME_MUSIQUE, 0.33)
ligneVolume("Effets", "Effets sonores", Reglages.VOLUME_EFFETS, 0.5)

intitule("Rappel des touches", 0.67)
local boutonTouches = bouton("Touches", "Affiché", 0.73, 0.67, 0.3)
boutonTouches.Activated:Connect(function()
	touchesAffichees = not touchesAffichees
	local libelle = boutonTouches:FindFirstChild("Libelle") :: TextLabel
	libelle.Text = if touchesAffichees then "Affiché" else "Caché"
	majTouches()
end)

local fermer = bouton("Fermer", "Fermer", 0.5, 0.86, 0.3)
fermer.Modal = true -- libère la souris si la caméra la bloque

local function ouvrir(visible: boolean)
	menu.ecran.Enabled = visible
	menu.groupe.GroupTransparency = 0
	if visible and appareil() == "Manette" then
		GuiService.SelectedObject = premier
	elseif not visible and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu.ecran) then
		GuiService.SelectedObject = nil
	end
end
fermer.Activated:Connect(function()
	ouvrir(false)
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
