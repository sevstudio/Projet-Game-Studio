--!strict
--[[
	Rôle    : HUD minimal en HAUT À DROITE (coin libre : le bruit est en bas à droite, l'endurance
	          en bas au centre, les messages au centre bas) :
	          - une bougie par vie (attribut « Vies » du Player, écrit par Vies.server) : une bougie
	            s'éteint quand on perd une vie ;
	          - « Tâches x/N » : x = taches faites = Total - Restantes (attributs de workspace.Taches,
	            écrits par Taches.server), petit sursaut quand une tache est finie.
	          Pas d'indication d'action : AffichageCible montre déjà l'action sur l'objet visé.
	          Rien n'est calculé ici à part l'affichage. ResetOnSpawn = false ; zones sûres
	          (CoreUISafeInsets : sous la barre Roblox et hors de l'encoche).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-28 (modifié : 2026-12-29, sans fond, flammes qui dansent et rougeoient)
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))
local Notification = require(script.Parent.Parent:WaitForChild("Outils"):WaitForChild("Notification") :: ModuleScript) :: any

local joueur = Players.LocalPlayer

-- Écran : sous les messages (Notification = 10), comme le bruit et l'endurance (5)
local ecran = Instance.new("ScreenGui")
ecran.Name = "HUD"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 5
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Pas de fond (29/12) : les bougies et le compte à même l'écran, comme les touches validées
local LARGEUR, HAUTEUR = 300, 84
local panneau = Instance.new("Frame")
panneau.Name = "Panneau"
panneau.AnchorPoint = Vector2.new(1, 0)
panneau.Size = UDim2.fromOffset(LARGEUR, HAUTEUR)
panneau.BackgroundTransparency = 1
panneau.Parent = ecran
local echelle = Instance.new("UIScale")
echelle.Parent = panneau

local zoneBougies = Instance.new("Frame")
zoneBougies.Name = "Vies"
zoneBougies.AnchorPoint = Vector2.new(1, 0)
zoneBougies.Position = UDim2.fromScale(1, 0)
zoneBougies.Size = UDim2.fromOffset(98, 50)
zoneBougies.BackgroundTransparency = 1
zoneBougies.Parent = panneau
local bougies = E.rangeeBougies(zoneBougies, Reglages.VIES_DEPART)

local compteur = Instance.new("TextLabel")
compteur.Name = "Taches"
compteur.Position = UDim2.fromOffset(0, 52)
compteur.Size = UDim2.new(1, 0, 0, 30)
compteur.TextWrapped = true -- l'objectif passe sur deux lignes
compteur.TextXAlignment = Enum.TextXAlignment.Right
compteur.TextStrokeColor3 = E.NOIR
compteur.TextStrokeTransparency = 0.45
compteur.BackgroundTransparency = 1
compteur.Font = E.POLICE_FORTE
compteur.TextColor3 = E.PAPIER
compteur.TextScaled = true
compteur.Text = "Tâches –/–"
E.limiterTexte(compteur, 14, 24)
compteur.Parent = panneau
local sursaut = Instance.new("UIScale")
sursaut.Parent = compteur

-- Mobile : les bougies et le compteur montent tout en haut (zone sûre de l'appareil seulement,
-- sans la marge de la barre Roblox), pour laisser de la place aux cartes d'achat dessous.
local function placerSelonAppareil()
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	ecran.ScreenInsets = if tactile then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.CoreUISafeInsets
	panneau.Position = if tactile then UDim2.new(0.985, 0, 0, 4) else UDim2.fromScale(0.985, 0.02)
	echelle.Scale = if tactile then 0.74 else 1
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placerSelonAppareil)
placerSelonAppareil()

ecran.Parent = joueur:WaitForChild("PlayerGui")

-- caché dans la cour et pendant l'intro ; à l'entrée en partie, un rappel de l'objectif
-- (drapeau à part : l'intro rallume elle-même l'écran juste avant que EnJeu passe à vrai)
local etaitEnJeu = false
local function majVisibilite()
	-- en Chasse, AvisChasse montre la jauge et les vies de l'équipe
	local enJeu = joueur:GetAttribute("EnJeu") == true and workspace:GetAttribute("TypePartie") ~= "Chasse"
	if enJeu and not etaitEnJeu then
		Notification.afficher(Reglages.MESSAGE_DEBUT_PARTIE, 4)
	end
	etaitEnJeu = enJeu
	ecran.Enabled = enJeu
end
joueur:GetAttributeChangedSignal("EnJeu"):Connect(majVisibilite)
workspace:GetAttributeChangedSignal("TypePartie"):Connect(majVisibilite)
majVisibilite()

-- Vies : on allume autant de bougies que de vies ; on anime seulement une vraie perte ou un gain
local viesAffichees: number? = nil
local function majVies()
	local valeur = joueur:GetAttribute("Vies")
	local vies = if type(valeur) == "number" then valeur else Reglages.VIES_DEPART
	for i, bougie in bougies do
		local avant = viesAffichees ~= nil and i <= (viesAffichees :: number)
		local maintenant = i <= vies
		if viesAffichees == nil or avant ~= maintenant then
			bougie.allumer(maintenant, viesAffichees ~= nil)
		end
	end
	viesAffichees = vies
end
joueur:GetAttributeChangedSignal("Vies"):Connect(majVies)
majVies()

-- Les flammes dansent un peu, chacune à son rythme
if not GuiService.ReducedMotionEnabled then
	for i, bougie in bougies do
		local flamme = bougie.cadre:FindFirstChild("Allumee")
		if flamme then
			flamme.Rotation = -1.5
			TweenService:Create(flamme, TweenInfo.new(0.7 + i * 0.17, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 1.5 }):Play()
		end
	end
end

-- Les flammes des bougies faiblissent quand le monstre approche (attribut local posé par BougiesMonstre, 0 à 1)
joueur:GetAttributeChangedSignal("Vacillement"):Connect(function()
	local force = joueur:GetAttribute("Vacillement")
	for i, bougie in bougies do
		local flamme = bougie.cadre:FindFirstChild("Allumee")
		if flamme and flamme:IsA("ImageLabel") and i <= (viesAffichees or 0) then
			local teinte = 1 - 0.65 * (if type(force) == "number" then force else 0)
			flamme.ImageColor3 = Color3.new(1, teinte, teinte) -- elles rougeoient : lisible sans être un clignotement
		end
	end
end)

-- Taches : workspace.Taches et ses attributs peuvent arriver plus tard (on attend sans bloquer)
local faitesAffichees: number? = nil
local function majTaches(dossier: Instance)
	local total = dossier:GetAttribute("Total")
	local restantes = dossier:GetAttribute("Restantes")
	if type(total) ~= "number" or type(restantes) ~= "number" then
		compteur.Text = "Tâches –/–"
		return
	end
	local faites = math.clamp(total - restantes, 0, total)
	compteur.Text = ("Tâches %d/%d"):format(faites, total)
	if total > 0 and faites >= total then
		compteur.Text = if joueur:GetAttribute("Cle") == true then "Ouvre la porte, clé en main" else "Trouve la clé"
	end
	-- tout est propre : le compteur passe à l'or terni
	compteur.TextColor3 = if total > 0 and faites >= total then E.OR_CLAIR else E.PAPIER
	-- une tache de plus : petit sursaut du texte (sauf si le joueur a demandé moins de mouvement)
	if faitesAffichees ~= nil and faites > (faitesAffichees :: number) and not GuiService.ReducedMotionEnabled then
		sursaut.Scale = 1.2
		TweenService:Create(sursaut, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	faitesAffichees = faites
end

task.spawn(function()
	local dossier = workspace:WaitForChild("Taches")
	dossier:GetAttributeChangedSignal("Total"):Connect(function()
		majTaches(dossier)
	end)
	dossier:GetAttributeChangedSignal("Restantes"):Connect(function()
		majTaches(dossier)
	end)
	joueur:GetAttributeChangedSignal("Cle"):Connect(function()
		majTaches(dossier)
	end)
	majTaches(dossier)
end)
