--!strict
--[[
	Rôle    : intro à l'arrivée dans le manoir (après la cour d'attente), une seule fois par session.
	          Tant que le serveur n'a pas posé « DansLeManoir » (LobbyZones), seule l'ambiance de nuit
	          de la cour est appliquée, localement. Ensuite :
	          1. Écran titre : caméra lente dans le hall du manoir, titre « Nettoyer les tâches », bouton « Commencer ».
	          1 bis. Cinématique d'arrivée (7 s, bouton « Passer ») : le manoir de dehors la nuit, travelling
	             dans l'allée, la porte s'ouvre seule, on entre, fondu au noir. Décor, lumière, porte et sons :
	             module CinematiqueArrivee. Sautée si « mouvement réduit » est activé.
	          2. Une seule fiche (but en une phrase, une capture) et « Jouer ». La suite est dite en jeu (Aides).
	          3. « Jouer » : rend la caméra et le personnage, réaffiche le HUD, envoie CommencerPartie
	             (le serveur lance le chrono, voir Partie.server).
	          Qui a déjà joué (réglage gardé par TeleportService, ou points de grade) : écran titre très court,
	          puis le jeu, sans cinématique ni fiche.
	          Pendant le lobby : personnage immobilisé, autres ScreenGui du joueur masqués
	          (rétablis à la sortie, seulement ceux qu'on a masqués). Le serveur ne bloque rien : le monstre
	          n'apparaît qu'après le ramassage du balai, donc attendre dans le lobby est sans danger.
	          Souris, tactile (Activated), clavier (Entrée, flèches) et manette (sélection auto, A).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-10 (modifié : 2026-12-14, cinématique d'arrivée avec décor extérieur ;
	          2026-12-29, barre d'objets cachée, « Passer » plus grand, une seule fiche)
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

local TeleportService = game:GetService("TeleportService")
local Grades = require(ReplicatedStorage.Shared:WaitForChild("Grades"))
local REGLAGE_VU = "TutoVu"

local function dejaJoue(): boolean
	local points = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
	return TeleportService:GetTeleportSetting(REGLAGE_VU) == true or (type(points) == "number" and points > 0)
end

-- ===== Textes et images =====
local SURTITRE = "LE MANOIR · CHAPITRE I"
local TITRE = "Nettoyer les taches"
local ACCROCHE = "Des taches. Une clé. Une seule porte. Et quelque chose qui écoute."

-- La seule fiche avant de jouer. image = capture du jeu (sources : assets/tuto).
local FICHE = {
	titre = "Cette nuit",
	texte = "Nettoie les taches, prends la clé et sors, sans te faire attraper.",
	image = "rbxassetid://94665532953106",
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
	FICHE = {
		titre = "Un contre tous",
		texte = "L'un de vous est le monstre. Les autres nettoient pour remplir la jauge avant la fin, sans se faire attraper.",
		image = "rbxassetid://87996993223887",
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
E.toiles(racine, 0.16, true) -- à droite, elle passait sous « Passer »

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

-- ----- 2. La fiche -----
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

-- Droite : titre, texte
local titreEtape = E.texteCentre(interieur, "TitreEtape", 0.22, 0.2, E.POLICE_TITRE, 18, 38)
titreEtape.AnchorPoint = Vector2.new(0, 0.5)
titreEtape.Position = UDim2.fromScale(0.59, 0.22)
titreEtape.Size = UDim2.fromScale(0.41, 0.2)
titreEtape.TextXAlignment = Enum.TextXAlignment.Left
titreEtape.TextColor3 = E.SANG
local texteEtape = E.texteCentre(interieur, "TexteEtape", 0.66, 0.6, E.POLICE_TEXTE, 16, 34)
texteEtape.AnchorPoint = Vector2.new(0, 0.5)
texteEtape.Position = UDim2.fromScale(0.59, 0.66)
texteEtape.Size = UDim2.fromScale(0.41, 0.6)
texteEtape.TextXAlignment = Enum.TextXAlignment.Left
texteEtape.TextYAlignment = Enum.TextYAlignment.Top
texteEtape.TextColor3 = E.PAPIER

local boutonJouer = bouton(fiche, "Jouer", "Jouer", UDim2.new(0.5, 0, 1, 12), UDim2.new(0.4, 0, 0, 48), "principal")
boutonJouer.AnchorPoint = Vector2.new(0.5, 0)

local passer = Instance.new("TextButton") -- « Passer » de la cinématique
passer.Name = "Passer"
passer.AnchorPoint = Vector2.new(1, 0)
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
local passerArrivee = passer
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

local function jouer()
	if fini then
		return
	end
	fini = true
	TeleportService:SetTeleportSetting(REGLAGE_VU, true)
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
	titreEtape.Text = FICHE.titre
	texteEtape.Text = FICHE.texte
	photo.Image = FICHE.image
	E.poser(cadrePhoto, UDim2.fromScale(0, 0.5), -1.5)
	selectionner(boutonJouer)
end

-- Cinématique d'arrivée, puis la fiche. Une seule fois ; « Passer » coupe vers le fondu au noir.
local arriveeLancee = false
local function lancerArrivee()
	if arriveeLancee or fini then
		return
	end
	if dejaJoue() then
		jouer()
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

boutonCommencer.Activated:Connect(lancerArrivee)
boutonJouer.Activated:Connect(jouer)

-- Clavier : Entrée
UserInputService.InputBegan:Connect(function(entree, traite)
	if fini or traite then
		return
	end
	if entree.KeyCode == Enum.KeyCode.Return or entree.KeyCode == Enum.KeyCode.KeypadEnter then
		if tuto.Visible then
			jouer()
		else
			lancerArrivee()
		end
	end
end)

-- Déjà joué : le titre passe tout seul (les points de grade arrivent juste après le joueur)
task.delay(Reglages.TITRE_COURT, function()
	if dejaJoue() and not arriveeLancee then
		jouer()
	end
end)

selectionner(boutonCommencer)
