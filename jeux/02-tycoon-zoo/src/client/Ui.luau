--[[
	Rôle    : boîte à outils de l'interface, en voxel comme le monde : blocs aux coins crantés, plots,
	          arêtes nettes sans dégradé, couleurs vives, gros contour noir, fenêtres bleu nuit au
	          bandeau qui dépasse (d'après la veille « œuf dans l'espace » du coffre),
	          boutons, icônes, fenêtre unique, messages, miniatures 3D, sons, état.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creature = require(Shared:WaitForChild("Creature"))
local Economie = require(Shared:WaitForChild("Economie"))
local Reglages = require(Shared:WaitForChild("Reglages"))
local Variantes = require(Shared:WaitForChild("Variantes"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Images = require(Shared:WaitForChild("Images"))

local rgb = Color3.fromRGB

local Ui = {}

Ui.joueur = Players.LocalPlayer
Ui.action = ReplicatedStorage:WaitForChild("Action") :: RemoteEvent
Ui.evenement = ReplicatedStorage:WaitForChild("Evenement") :: RemoteEvent
Ui.etat = nil :: any -- dernier « etat » envoyé par le serveur
Ui.enChasse = false -- tenu par Main d'après les événements de chasse
Ui.bas = 100 -- pixels pris en bas au centre par les cases, l'xp et le panneau au-dessus (tenu par Hud à chaque image)

Ui.FOND = rgb(38, 36, 58) -- corps des fenêtres
Ui.CASE = rgb(66, 64, 96)
Ui.NOIR = rgb(14, 14, 18)
Ui.VERT = rgb(98, 226, 40)
Ui.BLEU = rgb(46, 150, 255)
Ui.ROUGE = rgb(226, 40, 52)
Ui.ORANGE = rgb(255, 170, 30)
Ui.VIOLET = rgb(160, 60, 235)
Ui.TURQUOISE = rgb(20, 180, 170)
Ui.ROSE = rgb(235, 70, 150)
Ui.GRIS = rgb(140, 142, 160)
Ui.OR = rgb(255, 206, 40)

function Ui.envoyer(nom: string, a: any, b: any, c: any)
	Ui.action:FireServer(nom, a, b, c)
end

function Ui.reduit(): boolean
	return GuiService.ReducedMotionEnabled
end

function Ui.son(nom: string, duree: number?, volume: number?, vitesse: number?, boucle: boolean?)
	Audio.jouer(nom, duree, volume, vitesse, boucle)
end

-- string.upper ne connaît pas les accents.
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["à"] = "À", ["â"] = "Â", ["ç"] = "Ç", ["ô"] = "Ô", ["î"] = "Î", ["ï"] = "Ï", ["û"] = "Û", ["ù"] = "Ù", ["œ"] = "Œ" }
function Ui.majuscules(texte: string): string
	return (texte:upper():gsub(utf8.charpattern, ACCENTS))
end

function Ui.nouveau(classe: string, proprietes: { [string]: any }, parent: Instance?): any
	local o = Instance.new(classe)
	for k, v in proprietes do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

-- Arrondi : seulement pour les ronds (×2, jauge, cartes au sol). Sans lui, une forme est un bloc cranté.
function Ui.coin(o: Instance, rayon: number)
	Ui.nouveau("UICorner", { CornerRadius = UDim.new(0, rayon) }, o)
end

-- Plots vus de dessus sur toute la forme : ils prennent sa couleur.
function Ui.plots(o: Instance, pas: number?)
	Ui.nouveau("ImageLabel", { Name = "Plots", Image = Images.plot, ImageTransparency = 0.4, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(pas or 28, pas or 28), ZIndex = 0 }, o)
end

-- Bande de reflet blanche et arrondie, à poser sur une forme pour la rendre brillante.
function Ui.reflet(parent: Instance, position: UDim2, taille: UDim2, rotation: number, force: number?): Frame
	local f = Ui.nouveau("Frame", { Name = "Reflet", Position = position, Size = taille, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 }, parent)
	Ui.nouveau("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	Ui.nouveau("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(1 - (force or 0.6), 1) }, f)
	return f
end

-- Contour noir épais autour d'un cadre : cranté aux coins (bloc), lisse si la forme est arrondie.
function Ui.contour(o: Instance, epaisseur: number?, couleur: Color3?)
	local e = epaisseur or 3
	if not o:FindFirstChildOfClass("UICorner") then
		return Ui.nouveau("ImageLabel", { Name = "Contour", Image = Images.cran, ImageColor3 = couleur or Ui.NOIR, BackgroundTransparency = 1, ResampleMode = Enum.ResamplerMode.Pixelated, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(16, 16, 32, 32), SliceScale = e / 8, Position = UDim2.fromOffset(-e, -e), Size = UDim2.new(1, 2 * e, 1, 2 * e) }, o)
	end
	return Ui.nouveau("UIStroke", { Thickness = epaisseur or 3, Color = couleur or Ui.NOIR, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- Arêtes d'un bloc : liseré clair en haut, face unie, tranche sombre en bas. Il multiplie la couleur de
-- fond : elle peut changer ensuite. tranche : part sombre en bas (l'épaisseur d'un bouton).
function Ui.relief(o: GuiObject, tranche: number?)
	local h = if o.Size.Y.Offset > 0 then o.Size.Y.Offset else 60
	local haut, bas = 4 / h, 1 - (tranche or 5 / h)
	local function gris(n: number): Color3
		return Color3.new(n, n, n)
	end
	Ui.nouveau("UIGradient", { Name = "Relief", Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, gris(1)), ColorSequenceKeypoint.new(haut, gris(1)),
		ColorSequenceKeypoint.new(haut + 0.001, gris(0.88)), ColorSequenceKeypoint.new(bas, gris(0.88)),
		ColorSequenceKeypoint.new(bas + 0.001, gris(0.52)), ColorSequenceKeypoint.new(1, gris(0.52)),
	}) }, o)
end

Ui.gui = Ui.nouveau("ScreenGui", {
	Name = "Zoo",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Ui.joueur:WaitForChild("PlayerGui"))

-- Taille des grands textes selon la hauteur de l'écran : 1 sur ordinateur, la moitié sur téléphone.
function Ui.echelle(): number
	return math.clamp(Ui.gui.AbsoluteSize.Y / 700, 0.5, 1)
end

-- Texte blanc à gros contour noir.
function Ui.texte(parent: Instance, texte: string, taille: number, couleur: Color3?): TextLabel
	local t = Ui.nouveau("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.MontserratBlack,
		Text = texte,
		TextSize = taille,
		TextColor3 = couleur or Color3.new(1, 1, 1),
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, taille + 4),
		ZIndex = 2,
	}, parent)
	Ui.nouveau("UIStroke", { Thickness = math.clamp(taille / 9, 1.5, 3.5), Color = Ui.NOIR }, t)
	return t
end

local function glisser(o: Instance, duree: number, proprietes, style: Enum.EasingStyle?)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), proprietes):Play()
end

-- Petit rebond d'apparition.
-- arrivee : échelle finale, pour ce qui est déjà réduit (fenêtres sur téléphone).
function Ui.rebond(o: GuiObject, depart: number?, arrivee: number?)
	if Ui.reduit() then
		return
	end
	local e = o:FindFirstChildOfClass("UIScale") or Ui.nouveau("UIScale", {}, o)
	local fin = arrivee or 1
	e.Scale = (depart or 0.6) * fin
	glisser(e, 0.28, { Scale = fin }, Enum.EasingStyle.Back)
end

-- Grossit au survol (souris ou manette), s'enfonce à l'appui.
function Ui.animer(b: GuiButton)
	local e = Ui.nouveau("UIScale", {}, b)
	local function vers(n: number)
		if not Ui.reduit() then
			glisser(e, 0.1, { Scale = n })
		end
	end
	b.MouseEnter:Connect(function()
		vers(1.07)
	end)
	b.MouseLeave:Connect(function()
		vers(1)
	end)
	b.SelectionGained:Connect(function()
		vers(1.08)
	end)
	b.SelectionLost:Connect(function()
		vers(1)
	end)
	b.MouseButton1Down:Connect(function()
		vers(0.92)
	end)
	b.MouseButton1Up:Connect(function()
		vers(1)
	end)
end

-- Bouton : un bloc avec sa tranche sombre et un éclat de deux pixels. Le texte vit dans un enfant
-- (au-dessus du décor) qui suit les propriétés du bouton. rond : pilule lisse (cartes au sol, ×2).
function Ui.bouton(parent: Instance, texte: string, couleur: Color3, surClic: () -> (), rond: boolean?): TextButton
	local b = Ui.nouveau("TextButton", {
		BackgroundColor3 = couleur,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Font = Enum.Font.MontserratBlack,
		Text = texte,
		TextSize = 18,
		TextTransparency = 1,
		Size = UDim2.new(0, 120, 0, 48),
	}, parent)
	if rond then
		Ui.nouveau("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	end
	Ui.contour(b)
	Ui.relief(b, 0.13)
	if not rond then
		for _, x in { { 6, 12 }, { 21, 5 } } do
			Ui.nouveau("Frame", { Position = UDim2.fromOffset(x[1], 7), Size = UDim2.fromOffset(x[2], 4), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, b)
		end
	end
	local t = Ui.nouveau("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 1, -8), Font = Enum.Font.MontserratBlack, Text = texte, TextColor3 = Color3.new(1, 1, 1), TextScaled = true, ZIndex = 2 }, b)
	local limite = Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 18 }, t)
	Ui.nouveau("UIStroke", { Thickness = 2.2, Color = Ui.NOIR }, t)
	b:GetPropertyChangedSignal("Text"):Connect(function()
		t.Text = b.Text
	end)
	b:GetPropertyChangedSignal("TextSize"):Connect(function()
		limite.MaxTextSize = b.TextSize
	end)
	Ui.animer(b)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		surClic()
	end)
	return b
end

-- Pastille rouge au coin d'un bouton : « 1 » (un cadeau attend), « ! ».
function Ui.pastille(b: Instance, texte: string): TextLabel
	local p = Ui.texte(b, texte, 18)
	p.AutomaticSize = Enum.AutomaticSize.None
	p.Position = UDim2.new(1, -17, 0, -9)
	p.Size = UDim2.fromOffset(26, 26)
	p.BackgroundTransparency = 0
	p.BackgroundColor3 = Ui.ROUGE
	p.ZIndex = 21
	Ui.contour(p, 2)
	return p
end

-- Carte colorée (rareté, biome…) : une brique à plots, contour noir.
function Ui.carte(parent: Instance, couleur: Color3, largeur: number, hauteur: number): Frame
	local f = Ui.nouveau("Frame", { BackgroundColor3 = couleur, BorderSizePixel = 0, Size = UDim2.fromOffset(largeur, hauteur) }, parent)
	Ui.plots(f)
	Ui.contour(f)
	Ui.relief(f)
	return f
end

-- Barre de progression à contour noir ; renvoie regler(part 0..1, texte).
function Ui.barre(parent: Instance, couleur: Color3, hauteur: number): (Frame, (number, string) -> ())
	local fond = Ui.nouveau("Frame", { BackgroundColor3 = Ui.NOIR, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, hauteur) }, parent)
	Ui.contour(fond)
	local plein = Ui.nouveau("Frame", { BackgroundColor3 = couleur, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, fond)
	Ui.relief(plein, 0.18)
	local t = Ui.texte(fond, "", math.floor(hauteur * 0.75))
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Size = UDim2.fromScale(1, 1)
	return fond, function(part: number, texte: string)
		plein.Visible = part > 0.005
		plein.Size = UDim2.fromScale(math.clamp(part, 0, 1), 1)
		t.Text = texte
	end
end

------------------------------------------------------------------------------------- Icônes

-- Dessins sur une grille de 100×100 : { x, y, l, h, couleur, rond (0 à 0.5), angle }
local BRUN, CREME, BLANC = rgb(150, 84, 40), rgb(255, 240, 205), rgb(255, 255, 255)
local DESSINS = {
	argent = {
		{ 8, 40, 76, 42, rgb(40, 140, 50), 0.12, -8 }, { 12, 28, 76, 42, rgb(60, 175, 60), 0.12, -8 },
		{ 16, 16, 76, 42, rgb(120, 220, 80), 0.12, -8 }, { 44, 26, 22, 22, rgb(40, 140, 50), 0.5 }, { 42, 14, 24, 46, rgb(255, 214, 60), 0.05, -8 },
	},
	index = {
		{ 18, 10, 68, 80, rgb(150, 84, 40), 0.12, -6 }, { 70, 22, 22, 14, rgb(90, 210, 90), 0.2, -6 },
		{ 70, 42, 22, 14, rgb(70, 160, 255), 0.2, -6 }, { 70, 62, 22, 14, rgb(235, 70, 80), 0.2, -6 },
		{ 34, 48, 32, 27, CREME, 0.45 }, { 27, 34, 14, 16, CREME, 0.5 }, { 43, 27, 14, 16, CREME, 0.5 }, { 59, 33, 14, 16, CREME, 0.5 },
	},
	reserve = {
		{ 34, 4, 32, 30, BRUN, 0.4 }, { 16, 20, 68, 74, rgb(205, 125, 50), 0.22 }, { 16, 20, 68, 32, rgb(235, 150, 60), 0.3 },
		{ 28, 58, 44, 30, rgb(170, 96, 40), 0.15 }, { 41, 42, 18, 20, rgb(255, 214, 60), 0.15 },
	},
	cadeau = {
		{ 16, 42, 68, 50, rgb(235, 60, 80), 0.06 }, { 10, 28, 80, 20, rgb(255, 90, 105), 0.1 },
		{ 42, 28, 16, 64, rgb(255, 214, 60), 0 }, { 24, 8, 28, 20, rgb(255, 214, 60), 0.45, 25 }, { 48, 8, 28, 20, rgb(255, 214, 60), 0.45, -25 },
	},
	oeuf = {
		{ 22, 6, 56, 88, rgb(255, 214, 60), 0.5 }, { 14, 34, 72, 60, rgb(255, 214, 60), 0.5 }, { 30, 22, 14, 24, rgb(255, 245, 180), 0.5, 20 },
		{ 46, 62, 18, 18, rgb(255, 160, 30), 0.5 }, { 64, 44, 10, 10, rgb(255, 160, 30), 0.5 },
	},
	patte = {
		{ 24, 48, 52, 42, rgb(255, 130, 120), 0.45 }, { 6, 30, 22, 26, rgb(255, 130, 120), 0.5 }, { 28, 10, 22, 28, rgb(255, 130, 120), 0.5 },
		{ 52, 10, 22, 28, rgb(255, 130, 120), 0.5 }, { 74, 30, 22, 26, rgb(255, 130, 120), 0.5 },
	},
	force = {
		{ 20, 42, 60, 16, rgb(190, 195, 210), 0.2 }, { 14, 22, 18, 56, rgb(60, 130, 235), 0.25 }, { 68, 22, 18, 56, rgb(60, 130, 235), 0.25 },
		{ 2, 32, 14, 36, rgb(30, 90, 190), 0.3 }, { 84, 32, 14, 36, rgb(30, 90, 190), 0.3 },
	},
	boutique = {
		{ 28, 8, 44, 46, rgb(36, 160, 230), 0.4 }, { 38, 20, 24, 30, BLANC, 0.4 }, { 14, 46, 72, 44, rgb(235, 60, 110), 0.18 },
		{ 8, 38, 84, 18, rgb(255, 100, 140), 0.25 }, { 30, 62, 10, 20, rgb(180, 30, 80), 0.4 }, { 45, 62, 10, 20, rgb(180, 30, 80), 0.4 }, { 60, 62, 10, 20, rgb(180, 30, 80), 0.4 },
	},
}

function Ui.icone(parent: Instance, nom: string, taille: number): GuiObject
	local props = { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(taille, taille), ZIndex = 2 }
	if Images[nom] then
		local image = Ui.nouveau("ImageLabel", props, parent)
		image.Image = Images[nom]
		return image
	end
	local f = Ui.nouveau("Frame", props, parent)
	for i, d in DESSINS[nom] do
		local m = Ui.nouveau("Frame", {
			Position = UDim2.fromScale(d[1] / 100, d[2] / 100),
			Size = UDim2.fromScale(d[3] / 100, d[4] / 100),
			BackgroundColor3 = d[5],
			BorderSizePixel = 0,
			Rotation = d[7] or 0,
			ZIndex = i,
		}, f)
		Ui.nouveau("UICorner", { CornerRadius = UDim.new(d[6], 0) }, m)
		Ui.contour(m, math.max(1.5, taille / 24))
	end
	return f
end

-- Rangée de boutons de même largeur.
function Ui.rangee(parent: Instance, hauteur: number?): Frame
	local f = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, hauteur or 48) }, parent)
	Ui.nouveau("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		HorizontalFlex = Enum.UIFlexAlignment.Fill,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, f)
	return f
end

------------------------------------------------------------------------------------- Animaux

-- Couleur d'un animal { e, t, m } : sa matière, sinon son rang.
function Ui.couleurAnimal(a): Color3
	return if a.m ~= "normal" then Variantes.MATIERES[a.m].couleur else Economie.rarete(a).couleur
end

-- « Légendaire • Grand • Or » ; la taille est toujours dite, même « Normal »
function Ui.varianteAnimal(a): string
	if Economie.rarete(a) == Reglages.UNIQUE then
		return "Unique"
	end
	local mots = { Economie.rarete(a).nom, Variantes.TAILLES[a.t].nom }
	if a.m ~= "normal" then
		table.insert(mots, Variantes.MATIERES[a.m].nom)
	end
	return table.concat(mots, " • ")
end

-- Miniature 3D d'une espèce (silhouette noire si inconnue). Construite une fois, puis clonée.
local modeles = {}

local function construireMiniature(espece: string, inconnu: boolean?, taille: string?, matiere: string?): ViewportFrame
	local v = Ui.nouveau("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(72, 72),
		Ambient = rgb(170, 170, 180),
		LightDirection = Vector3.new(-1, -2, 1),
	})
	local m = Creature.creer(espece, 1, CFrame.new(), v, taille, matiere)
	if inconnu then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = rgb(10, 10, 15)
				p.Material = Enum.Material.SmoothPlastic
				if p:IsA("MeshPart") then
					p.TextureID = "" -- une texture n'est pas teintée par Color
				end
			end
		end
		v.Ambient, v.LightColor = Color3.new(), Color3.new()
	end
	local centre, boite = m:GetBoundingBox()
	local camera = Ui.nouveau("Camera", { FieldOfView = 35 }, v)
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0.7, 0.4, -1).Unit * boite.Magnitude * 1.55, centre.Position)
	v.CurrentCamera = camera
	return v
end

function Ui.miniature(parent: Instance, espece: string, inconnu: boolean?, taille: string?, matiere: string?): ViewportFrame
	local cle = table.concat({ espece, tostring(inconnu == true), taille or "normal", matiere or "normal" }, ";")
	modeles[cle] = modeles[cle] or construireMiniature(espece, inconnu, taille, matiere)
	local v = modeles[cle]:Clone()
	v.CurrentCamera = v:FindFirstChildOfClass("Camera")
	v.Parent = parent
	return v
end

------------------------------------------------------------------------------------- Fenêtre

local fenetre: Frame? = nil
local voile: TextButton? = nil -- assombrit le jeu derrière la fenêtre ; le toucher la ferme
local contenu: ScrollingFrame? = nil
local remplissage: ((ScrollingFrame) -> ())? = nil
local colonne: Frame? = nil -- onglets à gauche du contenu (Boutique)
local remplirColonne: ((Frame) -> ())? = nil
local fermable = true
local titreOuvert: string? = nil
local LARGEUR, HAUTEUR = 760, 540 -- au plus
local ONGLETS = 98 -- largeur de la colonne d'onglets

-- Écran bas (téléphone) : la fenêtre entière est réduite, juste assez pour que des cartes entières tiennent à l'écran.
local HAUTEUR_CARTES = 460 -- bandeau, titre et une rangée de cartes de la boutique
function Ui.echelleFenetre(): number
	return math.clamp(Ui.gui.AbsoluteSize.Y * 0.96 / HAUTEUR_CARTES, 0.6, 1)
end

-- Titre de la fenêtre ouverte, nil sinon.
function Ui.ouverte(): string?
	return if fenetre then titreOuvert else nil
end

function Ui.fermer(force: boolean?)
	local f = fenetre
	if not f or (not fermable and not force) then
		return
	end
	fenetre, contenu, remplissage, colonne = nil, nil, nil, nil
	GuiService.SelectedObject = nil
	GuiService.TouchControlsEnabled = true
	f:Destroy()
	if voile then
		voile:Destroy()
		voile = nil
	end
end

-- Manette : on garde le même bouton sélectionné quand la fenêtre est redessinée.
local function boutons(): { GuiObject }
	local liste = {}
	for _, partie in { contenu :: Instance?, colonne :: Instance? } do
		for _, d in partie:GetDescendants() do
			if d:IsA("TextButton") then
				table.insert(liste, d)
			end
		end
	end
	return liste
end

local function selectionner(rang: number?)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		local liste = boutons()
		GuiService.SelectedObject = liste[math.clamp(rang or 1, 1, math.max(1, #liste))]
	end
end

-- Redessine la fenêtre ouverte (après un nouvel état). haut : revient en haut (autre onglet).
function Ui.rafraichir(haut: boolean?)
	local c, f = contenu, remplissage
	if not c or not f or UserInputService:GetFocusedTextBox() then -- on n'efface pas un champ en cours de frappe
		return
	end
	local rang = table.find(boutons(), GuiService.SelectedObject)
	local position = c.CanvasPosition
	for _, o in c:GetChildren() do
		if o:IsA("GuiObject") then
			o:Destroy()
		end
	end
	f(c)
	if colonne and remplirColonne then
		colonne:ClearAllChildren()
		remplirColonne(colonne)
	end
	c.CanvasPosition = if haut then Vector2.zero else position
	selectionner(rang)
end

function Ui.ouvrir(titre: string, remplir: (ScrollingFrame) -> (), bloquante: boolean?, couleur: Color3?, icone: string?, onglets: ((Frame) -> ())?)
	-- la fenêtre du premier œuf ne se laisse pas remplacer
	if Ui.enChasse or (fenetre and not fermable and not bloquante) then
		return
	end
	Ui.fermer(true)
	fermable = not bloquante
	titreOuvert = titre
	local teinte, reduction = couleur or Ui.BLEU, Ui.echelleFenetre()
	-- déborde du cadre pour couvrir aussi la barre du haut
	local v = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = false, Selectable = false, Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 4 }, Ui.gui)
	v.Activated:Connect(function()
		Ui.fermer()
	end)
	voile = v
	local f = Ui.nouveau("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.94),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 5,
	}, Ui.gui)
	local borne = Ui.nouveau("UISizeConstraint", {}, f)
	local echelle = Ui.nouveau("UIScale", { Scale = reduction }, f)
	-- le bandeau dépasse du corps de chaque côté
	local corps = Ui.nouveau("Frame", { Position = UDim2.fromOffset(20, 30), Size = UDim2.new(1, -40, 1, -34), BackgroundColor3 = Ui.FOND, BorderSizePixel = 0 }, f)
	Ui.plots(corps, 40)
	Ui.contour(corps, 6)
	local bandeau = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = teinte, BorderSizePixel = 0, ZIndex = 2 }, f)
	-- la brique du titre, vue de face : ses plots dépassent en haut
	for k = 1, 6 do
		local plot = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.12 + 0.76 * k / 6.6, 0, 0, 0), Size = UDim2.fromOffset(34, 15), BackgroundColor3 = teinte, BorderSizePixel = 0, ZIndex = 0 }, bandeau)
		Ui.contour(plot, 4)
	end
	Ui.plots(bandeau)
	Ui.contour(bandeau, 5)
	Ui.relief(bandeau, 0.12)
	local t = Ui.texte(bandeau, titre, 32)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position = UDim2.fromOffset(if icone then 78 else 18, 0)
	t.Size = UDim2.new(1, if icone then -138 else -78, 1, -4)
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 32 }, t)
	if icone then -- grosse icône qui dépasse du bandeau
		local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(-10, -16), Size = UDim2.fromOffset(82, 82), Rotation = -10, ZIndex = 3 }, bandeau)
		Ui.icone(cadre, icone, 80)
	end
	if fermable then
		local x = Ui.bouton(bandeau, "X", Ui.ROUGE, function()
			Ui.fermer()
		end)
		x.Size = UDim2.fromOffset(if reduction < 0.8 then 54 else 44, if reduction < 0.8 then 54 else 44) -- au doigt
		x.AnchorPoint = Vector2.new(1, 0.5)
		x.Position = UDim2.new(1, -8, 0.5, 0)
		x.TextSize = 28
		x.ZIndex = 3
	end
	local c = Ui.nouveau("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(if onglets then 30 + ONGLETS else 30, 66),
		Size = UDim2.new(1, if onglets then -60 - ONGLETS else -60, 1, -76),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Ui.NOIR,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 2,
	}, f)
	local liste = Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, c)
	Ui.nouveau("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }, c)
	fenetre, contenu, remplissage, remplirColonne = f, c, remplir, onglets
	if onglets then
		colonne = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 66), Size = UDim2.new(0, ONGLETS - 6, 1, -76), ZIndex = 2 }, f)
	end
	GuiService.TouchControlsEnabled = false -- joystick et saut passaient devant les boutons d'achat
	-- hauteur ajustée au contenu (les longues listes défilent)
	local function ajuster()
		if reduction ~= Ui.echelleFenetre() then -- l'écran a changé de taille (à l'arrivée, il n'a pas encore la sienne)
			reduction = Ui.echelleFenetre()
			echelle.Scale = reduction
			Ui.rebond(f, 1, reduction)
			task.defer(Ui.rafraichir)
		end
		borne.MaxSize = Vector2.new((LARGEUR + (if onglets then ONGLETS else 0)) / reduction, HAUTEUR)
		local hauteur = liste.AbsoluteContentSize.Y / echelle.Scale + 92
		local place = Ui.gui.AbsoluteSize.Y
		hauteur = math.min(if onglets then HAUTEUR else hauteur, HAUTEUR, place * 0.96 / reduction) -- à onglets : taille fixe
		f.Size = UDim2.new(0.92 / reduction, 0, 0, hauteur)
		-- au milieu de l'écran entier, pas seulement de la zone sous la barre du haut
		f.Position = UDim2.new(0.5, 0, 0.5, -math.min(Ui.gui.AbsolutePosition.Y / 2, (place - hauteur * reduction) / 2))
	end
	liste:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ajuster)
	v:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster) -- le voile suit la taille de l'écran
	remplir(c)
	if onglets then
		onglets(colonne :: Frame)
	end
	ajuster()
	if not Ui.reduit() then
		Ui.rebond(f, 0.6, reduction)
		f.Rotation = -4
		glisser(f, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
	end
	selectionner()
end

------------------------------------------------------------------------------ Messages courts

local pile = Ui.nouveau("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 88), -- sous l'objectif et la bannière d'achat
	Size = UDim2.new(0.6, 0, 0, 130),
	ZIndex = 20,
}, Ui.gui)
Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, pile)

function Ui.message(texte: string)
	-- un seul à la fois : le nouveau remplace l'ancien
	for _, o in pile:GetChildren() do
		if o:IsA("TextLabel") then
			o:Destroy()
		end
	end
	local t = Ui.texte(pile, texte, math.max(13, 17 * Ui.echelle()))
	t.AutomaticSize = Enum.AutomaticSize.XY
	t.Size = UDim2.fromOffset(0, 0)
	t.BackgroundTransparency = 0
	t.BackgroundColor3 = if texte:find("+", 1, true) then rgb(60, 190, 40) else Ui.FOND
	-- trait simple : une image de contour compterait dans la taille automatique du message
	Ui.nouveau("UIStroke", { Thickness = 3, Color = Ui.NOIR, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter }, t)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(440, 90) }, t)
	Ui.nouveau("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, t)
	Ui.rebond(t)
	Debris:AddItem(t, 2.8)
end

return Ui
