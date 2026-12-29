--!strict
--[[
	Rôle    : petites pièces communes à l'interface du manoir (HUD, écran noir, écran de fin,
	          briefing) : couleurs de la DA (bois sombre, or terni, papier vieilli, bordeaux passé),
	          polices, une bougie dessinée avec des Frames (une vie = une bougie) et un écran
	          plein écran qui sait faire un fondu. Images de l'interface dans E.IMAGES (2026-12-07).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-28
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local E = {}

-- Couleurs : les mêmes bruns que Notification et IndicateurBruit, plus l'or terni et le papier
E.FOND = Color3.fromRGB(20, 14, 10)          -- brun très sombre (comme Notification)
E.TRANSPARENCE_FOND = 0.45                   -- comme IndicateurBruit
E.OR_TERNI = Color3.fromRGB(176, 140, 72)
E.PAPIER = Color3.fromRGB(226, 220, 206)     -- texte : blanc sale, très contrasté sur le noir
E.BORDEAUX = Color3.fromRGB(92, 22, 28)
E.NOIR = Color3.new(0, 0, 0)
E.ENCRE = Color3.fromRGB(48, 30, 22)         -- texte sur le parchemin

-- Images de l'interface (sources : jeux/01-horreur/assets/interface, générées avec Gemini)
E.IMAGES = table.freeze({
	bougieAllumee = "rbxassetid://128363451135723",
	bougieEteinte = "rbxassetid://130704981100043",
	toile = "rbxassetid://136043929542618",
	table = "rbxassetid://73516883611553",
	fumee = "rbxassetid://88306773801697",
})

E.OR_CLAIR = Color3.fromRGB(246, 208, 122)   -- l'or qui accroche l'œil : choix actif, bouton principal
E.ROUGE = Color3.fromRGB(214, 48, 44)        -- réservé au danger et à la Chasse

E.CRAIE = Color3.fromRGB(214, 208, 194)      -- blanc sale : étiquettes, choix fait
E.CHARBON = Color3.fromRGB(17, 16, 16)       -- fond de tous les panneaux
E.SANG = Color3.fromRGB(190, 34, 30)         -- titres au marqueur

-- Polices (29/12) : marqueur pour les titres, machine à écrire pour les boutons et les compteurs, écriture à la
-- main pour les consignes. Toutes contrôlées avec les accents français.
E.POLICE_TITRE = Enum.Font.PermanentMarker
E.POLICE_FORTE = Enum.Font.SpecialElite
E.POLICE_TEXTE = Enum.Font.PatrickHand

-- Où mettre l'interface : PlayerGui en jeu, StarterGui pour un aperçu en Edit
function E.parent(): Instance
	local joueur = Players.LocalPlayer
	if joueur then
		return joueur:WaitForChild("PlayerGui")
	end
	return StarterGui
end

-- Limite la taille du texte (TextScaled seul devient illisible sur petit écran ou énorme sur 4K)
function E.limiterTexte(texte: TextLabel | TextButton, mini: number, maxi: number)
	local limite = Instance.new("UITextSizeConstraint")
	limite.MinTextSize = mini
	limite.MaxTextSize = maxi
	limite.Parent = texte
end

export type Bougie = {
	cadre: Frame,
	allumer: (allumee: boolean, anime: boolean) -> (),
}

-- Une image posée dans « parent » (étirée sur « taille », centrée sur « position »)
function E.image(parent: Instance, nom: string, id: string, position: UDim2, taille: UDim2): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = nom
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = position
	image.Size = taille
	image.BackgroundTransparency = 1
	image.Image = id
	image.Parent = parent
	return image
end

-- Toiles d'araignée dans les deux coins du haut (la droite est le miroir de la gauche)
function E.toiles(parent: Instance, largeur: number, gaucheSeule: boolean?)
	for _, droite in (if gaucheSeule then { false } else { false, true }) do
		local toile = E.image(parent, "Toile", E.IMAGES.toile, UDim2.fromScale(if droite then 1 else 0, 0), UDim2.fromScale(largeur, largeur))
		toile.AnchorPoint = Vector2.new(if droite then 1 else 0, 0)
		toile.SizeConstraint = Enum.SizeConstraint.RelativeXX
		toile.Size = UDim2.fromScale(largeur, largeur * 107 / 140) -- l'image fait 140 x 107
		if droite then
			toile.ImageRectSize = Vector2.new(-140, 107) -- miroir
			toile.ImageRectOffset = Vector2.new(140, 0)
		end
	end
end

-- ===== Coups de pinceau et boutons (29/12) =====
-- Direction : fiche « Anime and Horror UI Style Recipes » du coffre et les exemples de Romain (GUI Horor) : charbon,
-- blanc sale, bords arrachés, titres rouges au marqueur ; le rouge plein est gardé pour l'action à faire. Pas de cadre
-- doré, pas de dégradé, pas de coins ronds (demandes de Romain). En partie, les compteurs sont à même l'écran.
-- L'écran doit être en ZIndexBehavior.Sibling.

local function coins(parent: Instance, rayon: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, rayon)
	c.Parent = parent
end
E.coins = coins

local function bloc(parent: Instance, nom: string, couleur: Color3, transparence: number): Frame
	local f = Instance.new("Frame")
	f.Name = nom
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- Coup de pinceau : des bandes horizontales collées, chacune avec ses bouts irréguliers, et (« dents ») des poils qui
-- dépassent en haut et en bas. Dessiné en Frames : net partout, rien à importer.
local alea = Random.new()
local function bout(maxi: number): number
	return maxi * alea:NextNumber() ^ 2.2 -- beaucoup de petits écarts, quelques longs
end
function E.brosse(parent: Instance, bandes: number, ecart: number, dents: number?): Frame
	local fond = bloc(parent, "Brosse", E.CHARBON, 1)
	fond.ZIndex = 0
	for i = 0, bandes - 1 do
		local g, d = bout(ecart), bout(ecart)
		local b = bloc(fond, "Bande", E.CHARBON, 0)
		b.AnchorPoint = Vector2.zero
		b.Position = UDim2.new(0, g - ecart * 0.4, i / bandes, 0)
		b.Size = UDim2.new(1, ecart * 0.8 - g - d, 1 / bandes, 1) -- 1 px de recouvrement : pas de fente entre deux bandes
	end
	for i = 0, (dents or 0) - 1 do
		for _, bas in { 0, 1 } do
			local b = bloc(fond, "Bande", E.CHARBON, 0)
			b.AnchorPoint = Vector2.new(0, 1 - bas)
			b.Position = UDim2.new(i / (dents :: number), 0, bas, if bas == 0 then 1 else -1)
			b.Size = UDim2.new(1 / (dents :: number), 1, 0, 1 + bout(ecart * 0.8))
		end
	end
	return fond
end
local function teindreBrosse(fond: Instance, couleur: Color3)
	for _, b in fond:GetChildren() do
		(b :: Frame).BackgroundColor3 = couleur
	end
end
-- Le coup de pinceau se fait sous les yeux du joueur, de gauche à droite
function E.peindre(fond: Instance, duree: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	for _, b in fond:GetChildren() do
		local bande = b :: Frame
		local taille = bande:GetAttribute("Taille") or bande.Size -- la vraie taille, même si on repeint en cours de route
		bande:SetAttribute("Taille", taille)
		bande.Size = UDim2.new(0, 0, taille.Y.Scale, taille.Y.Offset)
		TweenService:Create(bande, TweenInfo.new(duree * (0.6 + 0.8 * alea:NextNumber()), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = taille }):Play()
	end
end

-- Panneau : charbon brossé aux bords arrachés ; « griffe » : trois coups de griffes rouges dans un coin
function E.feuille(parent: Instance, nom: string, position: UDim2, taille: UDim2, griffe: boolean?): Frame
	local cadre = Instance.new("Frame")
	cadre.Name = nom
	cadre.AnchorPoint = Vector2.new(0.5, 0.5)
	cadre.Position = position
	cadre.Size = taille
	cadre.BackgroundTransparency = 1
	E.brosse(cadre, 72, 20, 96)
	if griffe then
		for i = 0, 2 do
			local g = bloc(cadre, "Griffe", E.SANG, 0.1)
			g.Position = UDim2.new(1, -34 + i * 11, 0, 20 + i * 3)
			g.Size = UDim2.fromOffset(3, 58 - math.abs(i - 1) * 16)
			g.Rotation = 24
			g.ZIndex = 3
		end
	end
	cadre.Parent = parent
	return cadre
end

-- Barre de progression à plat ; renvoie le rail et une fonction (0 à 1) qui la fait glisser
function E.barre(parent: Instance, nom: string, position: UDim2, taille: UDim2, couleur: Color3): (Frame, (part: number) -> ())
	local rail = bloc(parent, nom, E.NOIR, 0.65)
	rail.AnchorPoint = Vector2.zero
	rail.Position = position
	rail.Size = taille
	local plein = bloc(rail, "Plein", couleur, 0)
	plein.AnchorPoint = Vector2.zero
	plein.Position = UDim2.new()
	plein.Size = UDim2.fromScale(0, 1)
	return rail, function(part: number)
		plein.Size = UDim2.fromScale(math.clamp(part, 0, 1), 1)
	end
end

-- ===== Mouvements (29/12) : courts, un seul par action, rien si le joueur a choisi « mouvement réduit » =====
function E.animer(objet: Instance, duree: number, but: { [string]: any }, style: Enum.EasingStyle?): Tween?
	if GuiService.ReducedMotionEnabled then
		for propriete, valeur in but do
			(objet :: any)[propriete] = valeur
		end
		return nil
	end
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), but)
	t:Play()
	return t
end

-- Un panneau qui apparaît : il est brossé d'un geste, en glissant à peine
function E.poser(objet: GuiObject, position: UDim2, angle: number, delai: number?)
	objet.Rotation = angle
	local brosse = objet:FindFirstChild("Brosse")
	if GuiService.ReducedMotionEnabled then
		objet.Position = position
		return
	end
	objet.Position = position + UDim2.fromOffset(-26, 0)
	task.delay(delai or 0, function()
		if brosse then
			E.peindre(brosse, 0.3)
		end
		E.animer(objet, 0.3, { Position = position })
	end)
end

-- Petit rebond : un choix fait, un nombre qui change
function E.rebond(objet: GuiObject, force: number?)
	local echelle = objet:FindFirstChild("Rebond")
	if not (echelle and echelle:IsA("UIScale")) then
		local neuve = Instance.new("UIScale")
		neuve.Name = "Rebond"
		neuve.Parent = objet
		echelle = neuve
	end
	if not GuiService.ReducedMotionEnabled then
		(echelle :: UIScale).Scale = force or 1.12
	end
	E.animer(echelle :: UIScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Boutons : un coup de pinceau. Rouge = l'action à faire, blanc sale = le choix fait, gris = le reste.
type Style = { fond: Color3, survol: Color3, texte: Color3 }
local STYLES: { [string]: Style } = {
	principal = { fond = Color3.fromRGB(138, 20, 20), survol = Color3.fromRGB(176, 28, 26), texte = Color3.fromRGB(240, 232, 216) },
	secondaire = { fond = Color3.fromRGB(52, 50, 48), survol = Color3.fromRGB(84, 80, 76), texte = E.PAPIER },
	actif = { fond = E.CRAIE, survol = Color3.fromRGB(236, 230, 216), texte = E.CHARBON },
}

function E.styler(b: TextButton, nomStyle: string)
	local s = STYLES[nomStyle]
	local survole = b.GuiState == Enum.GuiState.Hover or b.GuiState == Enum.GuiState.Press
	local change = b:GetAttribute("Style") ~= nomStyle
	b:SetAttribute("Style", nomStyle)
	teindreBrosse(b:FindFirstChild("Brosse") :: Frame, if survole then s.survol else s.fond)
	;(b:FindFirstChild("Libelle") :: TextLabel).TextColor3 = s.texte
	if change and nomStyle == "actif" then
		E.peindre(b:FindFirstChild("Brosse") :: Frame, 0.18)
	end
end

local clic: Sound? = nil
local function sonClic()
	if not clic and Players.LocalPlayer then
		local Lecteur = require(script.Parent.Parent:WaitForChild("Audio"):WaitForChild("Lecteur")) :: any
		clic = Lecteur.creer("CLIC", Lecteur.Effets, game:GetService("SoundService"), { Volume = 0.5 })
	end
	if clic then
		clic:Play()
	end
end

-- Bouton : repeint au survol, se tasse à l'appui (doigt, souris, manette). Le texte est l'enfant « Libelle ».
function E.bouton(parent: Instance, nom: string, texte: string, position: UDim2, taille: UDim2, nomStyle: string?): TextButton
	local b = Instance.new("TextButton")
	b.Name = nom
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = position
	b.Size = taille
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	E.brosse(b, 17, 16)
	local libelle = Instance.new("TextLabel")
	libelle.Name = "Libelle"
	libelle.AnchorPoint = Vector2.new(0.5, 0.5)
	libelle.Position = UDim2.fromScale(0.5, 0.52)
	libelle.Size = UDim2.new(1, -24, 0.5, 0)
	libelle.BackgroundTransparency = 1
	libelle.Font = E.POLICE_FORTE
	libelle.TextScaled = true
	libelle.Text = texte
	libelle.ZIndex = 2
	E.limiterTexte(libelle, 12, 22)
	libelle.Parent = b
	local appui = Instance.new("UIScale")
	appui.Name = "Appui"
	appui.Parent = b
	b:GetPropertyChangedSignal("GuiState"):Connect(function()
		local etat = b.GuiState
		E.animer(appui, 0.09, { Scale = if etat == Enum.GuiState.Press then 0.93 else 1 })
		if etat == Enum.GuiState.Hover then
			E.peindre(b:FindFirstChild("Brosse") :: Frame, 0.14)
		end
		E.styler(b, b:GetAttribute("Style") :: string)
	end)
	E.styler(b, nomStyle or "secondaire")
	b.Activated:Connect(sonClic)
	b.Parent = parent
	return b
end

-- Réduit « objet » d'un bloc si la place est plus petite que largeur x hauteur (pixels de dessin).
-- Mesure l'écran lui-même : sous la barre Roblox et hors de l'encoche, il est plus petit que l'image.
function E.adapter(objet: GuiObject, largeur: number, hauteur: number)
	local echelle = Instance.new("UIScale")
	echelle.Parent = objet
	local ecran = objet:FindFirstAncestorWhichIsA("ScreenGui") :: ScreenGui
	local function ajuster()
		local place = if ecran.AbsoluteSize.X > 0 then ecran.AbsoluteSize else workspace.CurrentCamera.ViewportSize
		echelle.Scale = math.min(1, place.X / largeur, place.Y / hauteur)
	end
	ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
	ajuster()
end

-- Une bougie (image). Éteinte = plus de flamme : la différence se voit à la forme,
-- pas seulement à la couleur (lisible pour les daltoniens).
function E.bougie(parent: Instance, ordre: number): Bougie
	local cadre = Instance.new("Frame")
	cadre.Name = "Bougie" .. ordre
	cadre.LayoutOrder = ordre
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.BackgroundTransparency = 1
	local proportions = Instance.new("UIAspectRatioConstraint")
	proportions.AspectRatio = 60 / 130
	proportions.Parent = cadre

	local centre, plein = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	local eteinte = E.image(cadre, "Eteinte", E.IMAGES.bougieEteinte, centre, plein)
	local allumeeImage = E.image(cadre, "Allumee", E.IMAGES.bougieAllumee, centre, plein)
	cadre.Parent = parent

	local tween: Tween? = nil
	local function allumer(allumee: boolean, anime: boolean)
		if tween then
			tween:Cancel()
			tween = nil
		end
		eteinte.Visible = true
		local cible = if allumee then 0 else 1
		eteinte.ImageTransparency = if allumee then 1 else 0
		if anime and not GuiService.ReducedMotionEnabled then
			local t = TweenService:Create(allumeeImage, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = cible })
			tween = t
			t:Play()
		else
			allumeeImage.ImageTransparency = cible
		end
	end

	return { cadre = cadre, allumer = allumer }
end

-- Une rangée de bougies centrée dans « parent » (une par vie de départ)
function E.rangeeBougies(parent: Instance, nombre: number): { Bougie }
	local liste = Instance.new("UIListLayout")
	liste.FillDirection = Enum.FillDirection.Horizontal
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.VerticalAlignment = Enum.VerticalAlignment.Center
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Padding = UDim.new(0.04, 0)
	liste.Parent = parent
	local bougies = {}
	for i = 1, nombre do
		bougies[i] = E.bougie(parent, i)
	end
	return bougies
end

export type PleinEcran = {
	ecran: ScreenGui,
	groupe: CanvasGroup,
	montrer: () -> (),                 -- instantané
	cacher: (dureeFondu: number) -> (), -- fondu de sortie, puis désactivé
}

-- Un écran noir qui couvre TOUT (encoche et barre du haut compris), au dessus du reste
function E.pleinEcran(nom: string, ordre: number): PleinEcran
	local ecran = Instance.new("ScreenGui")
	ecran.Name = nom
	ecran.ResetOnSpawn = false
	ecran.DisplayOrder = ordre
	ecran.ScreenInsets = Enum.ScreenInsets.None -- le noir déborde sous l'encoche et la barre du haut
	ecran.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None -- pas de bande non couverte (vérifié : la propriété existe)
	ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ecran.Enabled = false

	-- CanvasGroup : un seul fondu pour le fond et tout le texte
	local groupe = Instance.new("CanvasGroup")
	groupe.Name = "Contenu"
	groupe.Size = UDim2.fromScale(1, 1)
	groupe.BackgroundColor3 = E.NOIR
	groupe.BorderSizePixel = 0
	groupe.Active = true -- absorbe les clics : rien ne passe à travers le noir
	groupe.Parent = ecran

	ecran.Parent = E.parent()

	local tween: Tween? = nil
	local generation = 0

	local function montrer()
		generation += 1
		if tween then
			tween:Cancel()
			tween = nil
		end
		if not ecran.Parent then
			ecran.Parent = E.parent()
		end
		groupe.GroupTransparency = 0
		ecran.Enabled = true
	end

	local function cacher(dureeFondu: number)
		generation += 1
		local maGeneration = generation
		if tween then
			tween:Cancel()
			tween = nil
		end
		if dureeFondu <= 0 then
			ecran.Enabled = false
			return
		end
		local t = TweenService:Create(groupe, TweenInfo.new(dureeFondu, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 })
		tween = t
		t.Completed:Once(function(etat)
			-- un nouvel « afficher » pendant le fondu : on ne coupe rien
			if etat == Enum.PlaybackState.Completed and maGeneration == generation then
				ecran.Enabled = false
			end
		end)
		t:Play()
	end

	return { ecran = ecran, groupe = groupe, montrer = montrer, cacher = cacher }
end

-- Un texte centré (titre ou message) dans un écran plein
function E.texteCentre(parent: Instance, nom: string, hautY: number, hauteur: number, police: Enum.Font, mini: number, maxi: number): TextLabel
	local texte = Instance.new("TextLabel")
	texte.Name = nom
	texte.AnchorPoint = Vector2.new(0.5, 0.5)
	texte.Position = UDim2.fromScale(0.5, hautY)
	texte.Size = UDim2.fromScale(0.86, hauteur)
	texte.BackgroundTransparency = 1
	texte.Font = police
	texte.TextColor3 = E.PAPIER
	texte.TextScaled = true
	texte.TextWrapped = true
	texte.Text = ""
	E.limiterTexte(texte, mini, maxi)
	texte.Parent = parent
	return texte
end

return E
