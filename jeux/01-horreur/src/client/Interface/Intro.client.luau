--!strict
--[[
	Rôle    : intro à l'arrivée dans le manoir (après la cour d'attente), une seule fois par session.
	          Tant que le serveur n'a pas posé « DansLeManoir » (LobbyZones), seule l'ambiance de nuit
	          de la cour est appliquée, localement. Ensuite :
	          1. Écran titre : caméra lente dans le hall du manoir, titre « Nettoyer les tâches », bouton « Commencer ».
	          1 bis. Cinématique d'arrivée (7 s, bouton « Passer ») : le manoir de dehors la nuit, travelling
	             dans l'allée, la porte s'ouvre seule, on entre, fondu au noir. Décor, lumière, porte et sons :
	             module CinematiqueArrivee. Sautée si « mouvement réduit » est activé.
	          2. Tutoriel en fiches (panneau brossé, une capture du jeu par étape) : Précédent / Suivant / Jouer,
	             et « Passer » pour qui connaît déjà.
	          3. « Jouer » : rend la caméra et le personnage, réaffiche le HUD, envoie CommencerPartie
	             (le serveur lance le chrono, voir Partie.server).
	          Pendant le lobby : personnage immobilisé, autres ScreenGui du joueur masqués
	          (rétablis à la sortie, seulement ceux qu'on a masqués). Le serveur ne bloque rien : le monstre
	          n'apparaît qu'après le ramassage du balai, donc attendre dans le lobby est sans danger.
	          Souris, tactile (Activated), clavier (Entrée, flèches) et manette (sélection auto, A).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-10 (modifié : 2026-12-14, cinématique d'arrivée avec décor extérieur ;
	          2026-12-29, barre d'objets cachée, « Passer » plus grand)
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))
local CinematiqueArrivee = require(script.Parent:WaitForChild("CinematiqueArrivee"))

local joueur = Players.LocalPlayer

-- ===== Textes et images =====
local SURTITRE = "LE MANOIR · CHAPITRE I"
local TITRE = "Nettoyer les tâches"
local ACCROCHE = "Des taches. Une clé. Une seule porte. Et quelque chose qui écoute."

-- Une fiche par étape. image = capture du jeu (sources : assets/tuto).
type Etape = { titre: string, texte: string, tactile: string?, image: string }
local ETAPES: { Etape } = {
	{
		titre = "Prends le balai",
		texte = "Il brille à travers les murs dès ton arrivée. Suis la lueur et appuie sur E pour le ramasser.",
		tactile = "Il brille à travers les murs dès ton arrivée. Suis la lueur, puis touche « Prendre ».",
		image = "rbxassetid://114695352268573", -- assets/tuto
	},
	{
		titre = "Trouve les taches",
		texte = "Flaques sombres au sol, slime vert sur les murs, au rez-de-chaussée et à l'étage. Le compteur est en haut à droite.",
		image = "rbxassetid://88549352580754", -- assets/tuto
	},
	{
		titre = "Nettoie-les toutes",
		texte = "Vise une tache et garde le clic enfoncé jusqu'au bout. L'aspirateur nettoie deux fois plus vite que le balai.",
		tactile = "Approche-toi d'une tache et garde le doigt sur « Nettoyer » jusqu'au bout. L'aspirateur nettoie deux fois plus vite que le balai.",
		image = "rbxassetid://73017233638163", -- assets/tuto
	},
	{
		titre = "Ne te fais pas voir",
		texte = "Nettoyer et courir font du bruit, et il écoute. Trois bougies, trois vies. Quand les lustres vacillent, il est tout près : file dans une armoire, ou remonte une horloge pour l'attirer ailleurs.",
		image = "rbxassetid://87996993223887", -- assets/tuto
	},
	{
		titre = "Prends la clé, puis sors",
		texte = "Tout est propre ? Une clé dorée apparaît quelque part. Trouve-la, puis sors par la porte d'entrée.",
		image = "rbxassetid://94665532953106", -- assets/tuto
	},
}

-- Caméra du titre : lent travelling dans le grand hall, devant le spawn (le personnage reste derrière)
local CIBLE_CAMERA = Vector3.new(199.5, 12, 100)
local CAMERA_DEPART = Vector3.new(172, 18, 188)
local CAMERA_FIN = Vector3.new(227, 15, 188)
local DUREE_TRAVELLING = 40 -- secondes pour un aller ; puis retour (aller-retour sans fin)

-- Cinématique d'arrivée (après « Commencer », avant le tutoriel ; le chrono ne part qu'au « Jouer »).
-- Plans, durées, lumière et sons : en haut de CinematiqueArrivee.luau.

-- ===== Dans la cour : nuit et brume, pour ce joueur seulement =====
if joueur:GetAttribute("DansLeManoir") ~= true then
	local Lighting = game:GetService("Lighting")
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local heure = Lighting.ClockTime
	local densite = atmosphere and atmosphere.Density
	local couleur = atmosphere and atmosphere.Color
	Lighting.ClockTime = 0
	if atmosphere then
		atmosphere.Density = 0.38
		atmosphere.Color = Color3.fromRGB(70, 78, 96)
	end
	while joueur:GetAttribute("DansLeManoir") ~= true do
		joueur:GetAttributeChangedSignal("DansLeManoir"):Wait()
	end
	Lighting.ClockTime = heure
	if atmosphere then
		atmosphere.Density = densite :: number
		atmosphere.Color = couleur :: Color3
	end
end

-- Mode Chasse : d'autres règles (jauge, vies communes, pas de clé). Mêmes images, vraies captures du jeu.
if workspace:GetAttribute("TypePartie") == "Chasse" then
	ETAPES = {
		{
			titre = "Remplissez la jauge",
			texte = "Des taches apparaissent au hasard dans le manoir. Garde le clic enfoncé pour nettoyer. Jauge pleine : vous gagnez.",
			tactile = "Des taches apparaissent au hasard dans le manoir. Garde le doigt sur « Nettoyer ». Jauge pleine : vous gagnez.",
			image = "rbxassetid://73017233638163", -- assets/tuto
		},
		{
			titre = "L'un de vous est le monstre",
			texte = "À chaque prise, l'équipe perd une vie. Plus de vies, ou temps écoulé : le monstre gagne. Les armoires te cachent, mais il peut les ouvrir.",
			image = "rbxassetid://87996993223887", -- assets/tuto
		},
	}
end

-- ===== Écran =====
local ecran = Instance.new("ScreenGui")
ecran.Name = "Intro"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.DisplayOrder = 60 -- au dessus du HUD, sous l'écran noir (100) et la victoire (110)
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local racine = Instance.new("CanvasGroup") -- un seul fondu pour tout le lobby
racine.Name = "Racine"
racine.Size = UDim2.fromScale(1, 1)
racine.BackgroundTransparency = 1
racine.Parent = ecran

-- Voile noir uni : le texte reste lisible, le manoir se devine derrière
local vignette = Instance.new("Frame")
vignette.Name = "Vignette"
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundColor3 = E.NOIR
vignette.BackgroundTransparency = 0.45
vignette.BorderSizePixel = 0
vignette.Parent = racine
E.toiles(racine, 0.16)

-- Zone utile (hors encoche) : tout le contenu est dedans
local zone = Instance.new("Frame")
zone.Name = "Zone"
zone.AnchorPoint = Vector2.new(0.5, 0.5)
zone.Position = UDim2.fromScale(0.5, 0.5)
zone.Size = UDim2.fromScale(0.94, 0.9)
zone.BackgroundTransparency = 1
zone.Parent = racine

local bouton = E.bouton

-- ----- 1. Écran titre -----
local titre = Instance.new("Frame")
titre.Name = "Titre"
titre.Size = UDim2.fromScale(1, 1)
titre.BackgroundTransparency = 1
titre.Parent = zone

local function texteTitre(nom: string, texte: string, y: number, h: number, mini: number, maxi: number, couleur: Color3): TextLabel
	local t = E.texteCentre(titre, nom, y, h, E.POLICE_TITRE, mini, maxi)
	t.Text = texte
	t.TextColor3 = couleur
	t.TextStrokeColor3 = E.NOIR
	t.TextStrokeTransparency = 0.3
	return t
end
texteTitre("Surtitre", SURTITRE, 0.1, 0.05, 12, 24, E.PAPIER).Font = E.POLICE_FORTE
local grandTitre = texteTitre("GrandTitre", TITRE, 0.24, 0.2, 36, 100, E.SANG)
local filetOr = Instance.new("UIStroke")
filetOr.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
filetOr.Color = E.NOIR
filetOr.Thickness = 2
filetOr.Parent = grandTitre
texteTitre("Accroche", ACCROCHE, 0.38, 0.05, 13, 24, E.PAPIER).Font = E.POLICE_TEXTE

local boutonCommencer = bouton(titre, "Commencer", "Commencer", UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.22, 0.11), "principal")
local tailleMini = Instance.new("UISizeConstraint")
tailleMini.MinSize = Vector2.new(170, 56) -- grand au doigt même sur petit téléphone
tailleMini.Parent = boutonCommencer

-- ----- 2. Tutoriel en fiches -----
local tuto = Instance.new("Frame")
tuto.Name = "Tutoriel"
tuto.Size = UDim2.fromScale(1, 1)
tuto.BackgroundTransparency = 1
tuto.Visible = false
tuto.Parent = zone

local fiche = Instance.new("Frame")
fiche.Name = "Fiche"
fiche.AnchorPoint = Vector2.new(0.5, 0.5)
fiche.Position = UDim2.fromScale(0.5, 0.41)
fiche.Size = UDim2.fromScale(0.9, 0.76)
fiche.BackgroundTransparency = 1
fiche.Parent = tuto
local proportionsFiche = Instance.new("UIAspectRatioConstraint")
proportionsFiche.AspectRatio = 800 / 520
proportionsFiche.Parent = fiche
E.feuille(fiche, "Fond", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), true)

local interieur = Instance.new("Frame")
interieur.Name = "Interieur"
interieur.AnchorPoint = Vector2.new(0.5, 0.5)
interieur.Position = UDim2.fromScale(0.5, 0.5)
interieur.Size = UDim2.fromScale(0.92, 0.88)
interieur.BackgroundTransparency = 1
interieur.ZIndex = 2
interieur.Parent = fiche

-- Gauche : la capture, comme une photo collée
local cadrePhoto = Instance.new("Frame")
cadrePhoto.Name = "CadrePhoto"
cadrePhoto.AnchorPoint = Vector2.new(0, 0.5)
cadrePhoto.Position = UDim2.fromScale(0, 0.5)
cadrePhoto.Size = UDim2.fromScale(0.54, 0.9)
cadrePhoto.BackgroundColor3 = E.CRAIE -- bord blanc d'un tirage
cadrePhoto.Rotation = -1.5
cadrePhoto.Parent = interieur
cadrePhoto.BorderSizePixel = 0
local photo = E.image(cadrePhoto, "Capture", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.95))
photo.ScaleType = Enum.ScaleType.Crop

-- Droite : numéro, titre, texte
local numero = E.texteCentre(interieur, "Numero", 0.12, 0.1, E.POLICE_FORTE, 12, 20)
numero.AnchorPoint = Vector2.new(0, 0.5)
numero.Position = UDim2.fromScale(0.59, 0.1)
numero.Size = UDim2.fromScale(0.41, 0.1)
numero.TextXAlignment = Enum.TextXAlignment.Left
numero.TextColor3 = E.PAPIER
local titreEtape = E.texteCentre(interieur, "TitreEtape", 0.27, 0.18, E.POLICE_TITRE, 18, 38)
titreEtape.AnchorPoint = Vector2.new(0, 0.5)
titreEtape.Position = UDim2.fromScale(0.59, 0.27)
titreEtape.Size = UDim2.fromScale(0.41, 0.18)
titreEtape.TextXAlignment = Enum.TextXAlignment.Left
titreEtape.TextColor3 = E.SANG
local texteEtape = E.texteCentre(interieur, "TexteEtape", 0.62, 0.46, E.POLICE_TEXTE, 16, 32)
texteEtape.AnchorPoint = Vector2.new(0, 0.5)
texteEtape.Position = UDim2.fromScale(0.59, 0.62)
texteEtape.Size = UDim2.fromScale(0.41, 0.46)
texteEtape.TextXAlignment = Enum.TextXAlignment.Left
texteEtape.TextYAlignment = Enum.TextYAlignment.Top
texteEtape.TextColor3 = E.PAPIER

-- Sous la fiche, sur une seule ligne et alignés sur ses bords : Précédent, les points, Suivant
-- Points de progression (forme pleine/vide : lisible sans la couleur)
local points = Instance.new("Frame")
points.Name = "Points"
points.AnchorPoint = Vector2.new(0.5, 0.5)
points.Position = UDim2.new(0.5, 0, 1, 36)
points.Size = UDim2.new(0.3, 0, 0, 9)
points.BackgroundTransparency = 1
points.Parent = fiche
local rangee = Instance.new("UIListLayout")
rangee.FillDirection = Enum.FillDirection.Horizontal
rangee.HorizontalAlignment = Enum.HorizontalAlignment.Center
rangee.Padding = UDim.new(0, 9)
rangee.Parent = points
local pastilles: { Frame } = {}
for i = 1, #ETAPES do
	local p = Instance.new("Frame")
	p.Name = "Point" .. i
	p.LayoutOrder = i
	p.Size = UDim2.fromScale(1, 1)
	p.SizeConstraint = Enum.SizeConstraint.RelativeYY
	p.BackgroundColor3 = E.PAPIER
	local rond = Instance.new("UICorner")
	rond.CornerRadius = UDim.new(0.5, 0)
	rond.Parent = p
	local contour = Instance.new("UIStroke")
	contour.Color = E.PAPIER
	contour.Thickness = 1.5
	contour.Parent = p
	p.Parent = points
	pastilles[i] = p
end

local boutonPrecedent = bouton(fiche, "Precedent", "Précédent", UDim2.new(0, 0, 1, 12), UDim2.new(0.34, 0, 0, 48))
boutonPrecedent.AnchorPoint = Vector2.new(0, 0)
local boutonSuivant = bouton(fiche, "Suivant", "Suivant", UDim2.new(1, 0, 1, 12), UDim2.new(0.34, 0, 0, 48), "principal")
boutonSuivant.AnchorPoint = Vector2.new(1, 0)

local passer = Instance.new("TextButton")
passer.Name = "Passer"
passer.AnchorPoint = Vector2.new(1, 0)
passer.Position = UDim2.fromScale(1, 0)
passer.Size = UDim2.fromScale(0.12, 0.05)
passer.BackgroundTransparency = 1
passer.Font = E.POLICE_FORTE
passer.Text = "Passer ›"
passer.TextColor3 = E.PAPIER
passer.TextStrokeTransparency = 0.4
passer.TextScaled = true
E.limiterTexte(passer, 14, 22)
local zonePasser = Instance.new("UISizeConstraint")
zonePasser.MinSize = Vector2.new(96, 44) -- au doigt
zonePasser.Parent = passer
passer.Parent = tuto

-- ----- 1 bis. Cinématique d'arrivée : bandes noires, voile du fondu, « Passer » -----
local arrivee = Instance.new("Frame")
arrivee.Name = "Arrivee"
arrivee.Size = UDim2.fromScale(1, 1)
arrivee.BackgroundTransparency = 1
arrivee.Visible = false
arrivee.Parent = racine
local function bandeArrivee(nom: string, ancre: number): Frame
	local f = Instance.new("Frame")
	f.Name = nom
	f.AnchorPoint = Vector2.new(0, ancre)
	f.Position = UDim2.fromScale(0, ancre)
	f.Size = UDim2.fromScale(1, 0)
	f.BackgroundColor3 = E.NOIR
	f.BorderSizePixel = 0
	f.Parent = arrivee
	return f
end
local bandeHaut = bandeArrivee("Haut", 0)
local bandeBas = bandeArrivee("Bas", 1)
local voile = bandeArrivee("Voile", 0)
voile.Size = UDim2.fromScale(1, 1)
voile.BackgroundTransparency = 1
local passerArrivee = passer:Clone()
passerArrivee.Position = UDim2.fromScale(0.97, 0.13) -- sous la bande du haut
passerArrivee.ZIndex = 2
passerArrivee.Parent = arrivee

ecran.Parent = joueur:WaitForChild("PlayerGui")

-- ===== Pendant le lobby : caméra, commandes, autres écrans =====
local masques: { ScreenGui } = {}
local function masquerAutres()
	for _, g in joueur.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= ecran and g.Enabled then
			g.Enabled = false
			table.insert(masques, g)
		end
	end
end
masquerAutres()
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) -- elle recouvrait « Commencer » sur téléphone
-- les écrans créés juste après nous (scripts qui démarrent plus tard) sont masqués aussi
local connexionNouveaux = joueur.PlayerGui.ChildAdded:Connect(function(g)
	if g:IsA("ScreenGui") and g ~= ecran then
		task.defer(function()
			if g.Enabled then
				g.Enabled = false
				table.insert(masques, g)
			end
		end)
	end
end)

local debutTravelling = os.clock()
local cameraArrivee: (() -> CFrame)? = nil -- vrai pendant la cinématique d'arrivée
RunService:BindToRenderStep("LobbyCamera", Enum.RenderPriority.Camera.Value + 1, function()
	-- aller-retour doux (cosinus) entre les deux points, toujours tourné vers le fond du hall
	local t = (os.clock() - debutTravelling) / DUREE_TRAVELLING
	local camera = workspace.CurrentCamera -- relue à chaque image : la caméra peut être remplacée au chargement
	local personnage = joueur.Character
	local pied = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if pied and pied:IsA("BasePart") then
		pied.Anchored = true -- personnage immobile pendant le lobby (clavier, manette, tactile)
	end
	local alpha = if GuiService.ReducedMotionEnabled then 0.5 else (1 - math.cos(t * math.pi)) / 2
	local position = CAMERA_DEPART:Lerp(CAMERA_FIN, alpha)
	camera.CameraType = Enum.CameraType.Scriptable -- Roblox remet Custom à l'apparition du personnage
	camera.CFrame = if cameraArrivee then cameraArrivee() else CFrame.lookAt(position, CIBLE_CAMERA)
end)

-- ===== Navigation =====
local etape = 1
local fini = false

local function selectionner(objet: GuiObject)
	local prefere = UserInputService.PreferredInput
	if prefere == Enum.PreferredInput.Gamepad or prefere == Enum.PreferredInput.MicroGamepad then
		task.defer(function()
			if objet.Visible and ecran.Parent then
				GuiService.SelectedObject = objet
			end
		end)
	end
end

local function afficherEtape(n: number)
	etape = math.clamp(n, 1, #ETAPES)
	local e = ETAPES[etape]
	numero.Text = ("Consigne %d sur %d"):format(etape, #ETAPES)
	titreEtape.Text = e.titre
	texteEtape.Text = if e.tactile and UserInputService.PreferredInput == Enum.PreferredInput.Touch then e.tactile else e.texte
	photo.Image = e.image
	for i, p in pastilles do
		p.BackgroundTransparency = if i == etape then 0 else 1
	end
	boutonPrecedent.Visible = etape > 1
	local libelle = boutonSuivant:FindFirstChild("Libelle") :: TextLabel
	libelle.Text = if etape == #ETAPES then "Jouer" else "Suivant"
	-- la photo est recollée et le texte glisse ; la feuille et les boutons ne bougent pas sous le doigt
	E.poser(cadrePhoto, UDim2.fromScale(0, 0.5), if etape % 2 == 0 then 1.5 else -1.5)
	for i, t in { numero, titreEtape, texteEtape } do
		if not GuiService.ReducedMotionEnabled then
			t.TextTransparency = 1
		end
		task.delay(0.05 * i, E.animer, t, 0.25, { TextTransparency = 0 })
	end
end

local function jouer()
	if fini then
		return
	end
	fini = true
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(ecran) then
		GuiService.SelectedObject = nil
	end
	connexionNouveaux:Disconnect()
	RunService:UnbindFromRenderStep("LobbyCamera")
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	local personnage = joueur.Character
	local pied = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if pied and pied:IsA("BasePart") then
		pied.Anchored = false
	end
	for _, g in masques do
		if g.Parent and g:GetAttribute("Lobby") ~= true then -- les écrans du lobby ne reviennent jamais en partie
			g.Enabled = true
		end
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
	local commencer = ReplicatedStorage:WaitForChild("CommencerPartie", 10)
	if commencer and commencer:IsA("RemoteEvent") then
		commencer:FireServer()
	end
	local fondu = TweenService:Create(racine, TweenInfo.new(Reglages.DUREE_FONDU_SORTIE), { GroupTransparency = 1 })
	fondu.Completed:Once(function()
		ecran:Destroy()
	end)
	fondu:Play()
end

local function ouvrirTutoriel()
	titre.Visible = false
	tuto.Visible = true
	afficherEtape(1)
	selectionner(boutonSuivant)
end

-- Cinématique d'arrivée, puis le tutoriel. Une seule fois ; « Passer » coupe vers le fondu au noir.
local arriveeLancee = false
local function lancerArrivee()
	if arriveeLancee or fini then
		return
	end
	arriveeLancee = true
	titre.Visible = false
	if GuiService.ReducedMotionEnabled then
		ouvrirTutoriel()
		return
	end

	-- décor extérieur, nuit, effets, porte et sons (tout est remis par sequence.finir())
	local sequence = CinematiqueArrivee.demarrer()

	local bandes = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	arrivee.Visible = true
	TweenService:Create(bandeHaut, bandes, { Size = UDim2.fromScale(1, 0.11) }):Play()
	TweenService:Create(bandeBas, bandes, { Size = UDim2.fromScale(1, 0.11) }):Play()
	selectionner(passerArrivee)

	cameraArrivee = sequence.camera

	local termine = false
	local function finir()
		if termine then
			return
		end
		termine = true
		passerArrivee.Visible = false
		local noir = TweenService:Create(voile, TweenInfo.new(CinematiqueArrivee.FONDU, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 0 })
		noir:Play()
		noir.Completed:Wait()
		-- dans le noir : la porte se referme, lumière du manoir rendue, décor détruit, retour au hall
		cameraArrivee = nil
		sequence.finir()
		bandeHaut.Size = UDim2.fromScale(1, 0)
		bandeBas.Size = UDim2.fromScale(1, 0)
		ouvrirTutoriel()
		local jour = TweenService:Create(voile, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
		jour:Play()
		jour.Completed:Wait()
		arrivee.Visible = false
	end
	passerArrivee.Activated:Once(function()
		task.spawn(finir)
	end)
	task.delay(math.max(CinematiqueArrivee.DUREE - CinematiqueArrivee.FONDU, 0), finir)
end

local function suivant()
	if etape >= #ETAPES then
		jouer()
	else
		afficherEtape(etape + 1)
	end
end

boutonCommencer.Activated:Connect(lancerArrivee)
boutonSuivant.Activated:Connect(suivant)
boutonPrecedent.Activated:Connect(function()
	afficherEtape(etape - 1)
	selectionner(if etape > 1 then boutonPrecedent else boutonSuivant)
end)
passer.Activated:Connect(jouer)

-- Clavier : Entrée / flèche droite = suivant, flèche gauche = précédent
UserInputService.InputBegan:Connect(function(entree, traite)
	if fini or traite then
		return
	end
	local touche = entree.KeyCode
	if not tuto.Visible then
		if touche == Enum.KeyCode.Return or touche == Enum.KeyCode.KeypadEnter then
			lancerArrivee()
		end
	elseif touche == Enum.KeyCode.Return or touche == Enum.KeyCode.KeypadEnter or touche == Enum.KeyCode.Right then
		suivant()
	elseif touche == Enum.KeyCode.Left then
		afficherEtape(etape - 1)
	end
end)

selectionner(boutonCommencer)
