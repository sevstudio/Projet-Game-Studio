--!strict
--[[
	Rôle    : à l'arrivée au lobby, présentation courte des deux jeux : Ménage (hall) et Chasse (bibliothèque).
	          « Y aller » ferme et montre les flèches jusqu'au cercle. Une seule fois par session (réglage gardé par
	          TeleportService : pas de nouveau panneau au retour d'une partie) ; le bouton « Les modes » le rouvre.
	          La croix ferme sans choisir (Échap n'est pas pris) ; manette : B ferme. Purement visuel : le cercle fait tout le reste (LobbyZones).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local E = require(script.Parent:WaitForChild("ElementsInterface"))
local FlecheGuide = require(script.Parent:WaitForChild("FlecheGuide"))

local REGLAGE_VU = "PresentationModesVue"
while workspace.CurrentCamera.ViewportSize.Y < 100 do
	task.wait() -- la taille de l'écran n'est pas connue aux toutes premières images
end
-- téléphone couché : photo plus basse, pour garder un texte lisible et un bouton assez grand au doigt
local PHOTO = if workspace.CurrentCamera.ViewportSize.Y < 450 then 78 else 168
local LARGEUR, HAUTEUR = 700, PHOTO + 300

local joueur = Players.LocalPlayer
if joueur:GetAttribute("DansLeManoir") == true then
	return
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "PresentationModes"
ecran.ResetOnSpawn = false
ecran:SetAttribute("Lobby", true)
ecran.DisplayOrder = 30
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- ===== Bouton pour rouvrir : bas à droite sur ordinateur, en haut à droite au doigt (le saut est en bas) =====
local rouvrir = E.bouton(ecran, "LesModes", "Les modes", UDim2.new(), UDim2.fromOffset(150, 50))
local function placer()
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	rouvrir.AnchorPoint = Vector2.new(1, if tactile then 0 else 1)
	rouvrir.Position = if tactile then UDim2.new(1, -12, 0, 6) else UDim2.new(1, -16, 1, -16)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
placer()

-- ===== Panneau =====
local voile = Instance.new("Frame")
voile.Name = "Voile"
voile.Size = UDim2.fromScale(2, 2) -- déborde des marges de sécurité
voile.AnchorPoint = Vector2.new(0.5, 0.5)
voile.Position = UDim2.fromScale(0.5, 0.5)
voile.BackgroundColor3 = E.NOIR
voile.BackgroundTransparency = 0.18
voile.BorderSizePixel = 0
voile.Active = true
voile.Visible = false
voile.ZIndex = 5
voile.Parent = ecran

local cadre = Instance.new("Frame")
cadre.Name = "Cadre"
cadre.AnchorPoint = Vector2.new(0.5, 0.5)
cadre.Position = UDim2.fromScale(0.5, 0.5)
cadre.Size = UDim2.fromOffset(LARGEUR, HAUTEUR)
cadre.BackgroundTransparency = 1
cadre.Parent = voile
E.adapter(cadre, LARGEUR + 40, HAUTEUR + 16)

local titre = E.texteCentre(cadre, "Titre", 0, 0.1, E.POLICE_TITRE, 20, 34)
titre.Position = UDim2.new(0.5, 0, 0, 20)
titre.Text = "Que fais-tu cette nuit ?"
titre.TextColor3 = E.PAPIER

local fermer: () -> ()

type Avis = { feuille: Frame, repos: UDim2, angle: number }
local avis: { Avis } = {}

local function carte(nom: string, x: number, angle: number, image: string, accroche: string, lignes: { string }, zone: string, griffe: boolean): TextButton
	local repos = UDim2.new(x, 0, 0.5, 24)
	local c = E.feuille(cadre, nom, repos, UDim2.new(0.46, 0, 1, -56), griffe)
	c.Rotation = angle
	table.insert(avis, { feuille = c, repos = repos, angle = angle })
	local tirage = Instance.new("Frame") -- bord blanc sale d'un vieux tirage
	tirage.Name = "Tirage"
	tirage.AnchorPoint = Vector2.new(0.5, 0.5)
	tirage.Position = UDim2.new(0.5, 0, 0, 20 + PHOTO / 2)
	tirage.Size = UDim2.new(1, -28, 0, PHOTO + 8)
	tirage.BackgroundColor3 = E.CRAIE
	tirage.BorderSizePixel = 0
	tirage.Parent = c
	local photo = E.image(c, "Photo", image, UDim2.new(0.5, 0, 0, 20 + PHOTO / 2), UDim2.new(1, -36, 0, PHOTO))
	photo.ZIndex = 2
	photo.ScaleType = Enum.ScaleType.Crop
	photo.BorderSizePixel = 0
	local t = E.texteCentre(c, "Nom", 0, 0, E.POLICE_TITRE, 22, 40)
	t.Position = UDim2.new(0.5, 0, 0, PHOTO + 42)
	t.Size = UDim2.new(1, -36, 0, 42)
	t.Text = nom
	t.TextColor3 = E.SANG
	for i, ligne in { accroche, table.unpack(lignes) } do
		local l = E.texteCentre(c, "Ligne" .. i, 0, 0, E.POLICE_TEXTE, 15, 24)
		l.Position = UDim2.new(0.5, 0, 0, PHOTO + 50 + 25 * i)
		l.Size = UDim2.new(1, -40, 0, 25)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = if i == 1 then ligne else "– " .. ligne
		l.TextColor3 = E.PAPIER
	end
	local b = E.bouton(c, "YAller", "Y aller", UDim2.new(0.5, 0, 1, -42), UDim2.new(1, -36, 0, 54), "principal")
	b.Activated:Connect(function()
		fermer()
		FlecheGuide.viser(function()
			local lobby = workspace:FindFirstChild("Lobby")
			local anneau = lobby and lobby:FindFirstChild(zone, true)
			local cible = anneau and anneau:FindFirstChild("Anneau")
			if joueur:GetAttribute("ChoixJoueurs") ~= nil or joueur:GetAttribute("Chasse") == true or joueur:GetAttribute("DansLeManoir") == true then
				task.defer(FlecheGuide.viser, nil) -- arrivé
				return nil
			end
			return if cible and cible:IsA("BasePart") then cible.Position else nil
		end)
	end)
	return b
end

-- Croix : fermer sans choisir, on visite le lobby librement
local croix = E.bouton(cadre, "Croix", "X", UDim2.new(1, -28, 0, 24), UDim2.fromOffset(64, 64)) -- 45 px sur un petit téléphone
croix.ZIndex = 4
croix.Activated:Connect(function()
	fermer()
end)

local boutonMenage = carte("Ménage", 0.25, -0.8, "rbxassetid://114695352268573", "De 1 à 4 joueurs, tous ensemble.", {
	"Nettoie les taches, trouve la clé, sors.",
	"Un monstre rôde : le bruit l'attire.",
	"Cache-toi, ou détourne-le.",
}, "Zone2", false)
carte("Chasse", 0.75, 0.8, "rbxassetid://87996993223887", "De 2 à 16 joueurs, un monstre contre tous.", {
	"L'un de vous devient le monstre.",
	"Nettoyez pour remplir la jauge.",
	"Rejoins ou quitte quand tu veux.",
}, "Chasse1", true)

local function majRouvrir() -- dans un cercle, son panneau prend la place ; inscrit à la Chasse, son bandeau
	rouvrir.Visible = joueur:GetAttribute("ChoixJoueurs") == nil and joueur:GetAttribute("Chasse") ~= true and not voile.Visible
end
function fermer()
	voile.Visible = false
	majRouvrir()
	GuiService.SelectedObject = nil
	ContextActionService:UnbindAction("FermerPresentation")
end
local function ouvrir()
	TeleportService:SetTeleportSetting(REGLAGE_VU, true)
	voile.Visible = true
	rouvrir.Visible = false
	for i, a in avis do
		E.poser(a.feuille, a.repos, a.angle, 0.12 * (i - 1)) -- l'une après l'autre
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = boutonMenage
	end
	ContextActionService:BindAction("FermerPresentation", function(_, etat: Enum.UserInputState)
		if etat == Enum.UserInputState.Begin then
			fermer()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonB)
end
rouvrir.Activated:Connect(ouvrir)

joueur:GetAttributeChangedSignal("DansLeManoir"):Connect(function()
	local dedans = joueur:GetAttribute("DansLeManoir") == true
	if dedans then
		fermer()
	end
	ecran.Enabled = not dedans -- on revient de la Chasse sans changer de serveur
end)
joueur:GetAttributeChangedSignal("ChoixJoueurs"):Connect(majRouvrir)
joueur:GetAttributeChangedSignal("Chasse"):Connect(fermer) -- inscrit : il a choisi ; désinscrit : « Les modes » revient
ecran.Parent = joueur:WaitForChild("PlayerGui")

-- Serveur de partie : DansLeManoir arrive dans la première seconde, on ne montre rien
task.wait(1.5)
if joueur:GetAttribute("DansLeManoir") ~= true and TeleportService:GetTeleportSetting(REGLAGE_VU) ~= true then
	ouvrir()
end
