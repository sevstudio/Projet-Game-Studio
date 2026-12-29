--!strict
--[[
	Rôle    : petite boutique flottante à DROITE de l'écran pendant la partie. Deux cartes à tour de rôle
	          (BOUTIQUE_PERIODE s chacune) :
	          - l'aspirateur, avec un « x2 » qui surgit et bat par-dessus, et « Nettoie x2 ! » dessous (touche B,
	            croix gauche) ; elle disparaît une fois l'aspirateur possédé ;
	          - le monstre, « Devenir le monstre » dessous (touche T, croix droite).
	          En mode Chasse, elle réserve le monstre de la prochaine manche.
	          Cachée aussi pendant une poursuite, un nettoyage, une cinématique, quand le monstre est près, sur
	          les écrans de prise et de fin et un moment après une prise ; elle revient en fondu.
	          En Ménage, « Devenir le monstre » n'est pas proposé à un joueur seul.
	          Cachée pour celui qui est devenu le monstre : il l'est jusqu'à la fin de la partie.
	          Cliquables et touchables. Les images 3D sont des copies des vrais modèles (rien à importer). Prix lu
	          chez Roblox. Ne décide rien : le serveur vérifie tout (ServiceRamassage, MonstreJoueur).
	          Mouvement réduit : pas de flottement ni de rebond, les cartes s'échangent d'un coup.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Definitions = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils"))
local Remotes = require(Partage.Outils:WaitForChild("Remotes"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer
local interfaceJoueur = joueur:WaitForChild("PlayerGui")
local aspirateur = Definitions.obtenir("Aspirateur") :: any
local devenirMonstre = ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("DevenirMonstre") :: RemoteEvent
local OR_VIF = Color3.fromRGB(255, 206, 92) -- le « x2 » doit se lire d'un coup d'œil

local ecran = Instance.new("ScreenGui")
ecran.Name = "Boutique"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 5 -- comme le HUD, sous les messages (10)
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local groupe = Instance.new("CanvasGroup") -- un seul fondu pour les deux cartes
groupe.Name = "Groupe"
groupe.Size = UDim2.fromScale(1, 1)
groupe.BackgroundTransparency = 1
groupe.Parent = ecran

type Carte = { bouton: TextButton, echelle: UIScale, icone: ViewportFrame, nom: TextLabel, detail: TextLabel }

local function texte(parent: Instance, nom: string, y: number, hauteur: number, mini: number, maxi: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.fromScale(0.88, hauteur)
	t.BackgroundTransparency = 1
	t.Font = E.POLICE_FORTE
	t.TextScaled = true
	t.TextColor3 = E.PAPIER
	t.TextStrokeColor3 = E.NOIR
	t.ZIndex = 3
	E.limiterTexte(t, mini, maxi)
	t.Parent = parent
	return t
end

local function creerCarte(nom: string, demander: () -> ()): Carte
	local bouton = Instance.new("TextButton")
	bouton.Name = nom
	bouton.AnchorPoint = Vector2.new(1, 0.5)
	bouton.Size = UDim2.fromScale(0.25, 0.25)
	bouton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	bouton.BackgroundTransparency = 1
	bouton.Text = ""
	bouton.Selectable = false -- à la manette, c'est la croix qui achète
	bouton.Visible = false
	local bornes = Instance.new("UISizeConstraint")
	bornes.MinSize = Vector2.new(96, 96)
	bornes.MaxSize = Vector2.new(190, 190)
	bornes.Parent = bouton
	-- coup de pinceau noir sous l'objet : c'est là qu'on touche
	local pastille = Instance.new("Frame")
	pastille.Name = "Pastille"
	pastille.AnchorPoint = Vector2.new(0.5, 0)
	pastille.Position = UDim2.fromScale(0.5, 0.62)
	pastille.Size = UDim2.fromScale(1.25, 0.36)
	pastille.BackgroundTransparency = 1
	E.brosse(pastille, 12, 14)
	pastille.Parent = bouton
	local echelle = Instance.new("UIScale")
	echelle.Parent = bouton
	bouton.Activated:Connect(demander)

	local icone = Instance.new("ViewportFrame")
	icone.Name = "Icone"
	icone.AnchorPoint = Vector2.new(0.5, 0.5)
	icone.Position = UDim2.fromScale(0.5, 0.33)
	icone.Size = UDim2.fromScale(0.66, 0.66)
	icone.ZIndex = 2
	icone.BackgroundTransparency = 1
	icone.Ambient = Color3.fromRGB(200, 185, 160)
	icone.LightColor = Color3.fromRGB(255, 235, 200)
	icone.Parent = bouton
	if not GuiService.ReducedMotionEnabled then -- flotte doucement
		TweenService:Create(icone, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(0.5, 0.28), Rotation = 4 }):Play()
	end

	bouton.Parent = groupe
	local detail = texte(bouton, "Detail", 0.8, 0.15, 13, 22)
	detail.Font = E.POLICE_TEXTE
	detail.TextColor3 = E.OR_CLAIR
	local nomCarte = texte(bouton, "Nom", 0.645, 0.17, 12, 26)
	nomCarte.TextColor3 = E.PAPIER
	nomCarte.Font = E.POLICE_TEXTE
	nomCarte.Size = UDim2.fromScale(1.18, 0.17)
	return {
		bouton = bouton, echelle = echelle, icone = icone,
		nom = nomCarte,
		detail = detail,
	}
end

local function demanderAspirateur()
	if joueur:GetAttribute("Invulnerable") == true or workspace:GetAttribute("PorteOuverte") == true
		or joueur:GetAttribute("Possede" .. aspirateur.id) == true then
		return -- déjà à lui, ou écran d'attrapage ou de victoire : pas de fenêtre d'achat par-dessus
	end
	Remotes.obtenir().AcheterOutil:FireServer(aspirateur.id)
end
local OUTIL_DE_DEPART = Definitions.Reglages.OUTIL_DE_DEPART -- « Balai » : le monstre dort tant qu'on ne l'a pas pris
-- « Devenir le monstre » n'est proposé qu'une fois le balai pris (le serveur refuse de toute façon avant)
local function monstreProposable(): boolean
	if workspace:GetAttribute("TypePartie") ~= "Chasse" and #Players:GetPlayers() < Reglages.MONSTRE_JOUEURS_MIN then
		return false -- seul : personne à chasser
	end
	return joueur:GetAttribute("MonstreReserve") == nil -- Chasse : déjà réservé pour une prochaine manche
		and joueur:GetAttribute("Possede" .. OUTIL_DE_DEPART) == true
end
local function demanderMonstre()
	if not monstreProposable() then
		return
	end
	devenirMonstre:FireServer()
end
local carteAspirateur = creerCarte("AcheterAspirateur", demanderAspirateur)
local carteMonstre = creerCarte("DevenirMonstre", demanderMonstre)
-- aucune carte au départ : afficher() montre celle qui est proposable (balai pris pour le monstre)
carteAspirateur.bouton.Visible = false
carteMonstre.bouton.Visible = false

-- Le « x2 », par-dessus l'aspirateur
local fois2 = texte(carteAspirateur.bouton, "Fois2", 0.02, 0.34, 22, 64)
fois2.Text = "x2"
fois2.AnchorPoint = Vector2.new(0.5, 0.5)
fois2.Position = UDim2.fromScale(0.78, 0.2)
fois2.Size = UDim2.fromScale(0.42, 0.3)
fois2.Rotation = -10
fois2.TextColor3 = OR_VIF
fois2.TextStrokeColor3 = E.BORDEAUX
fois2.TextStrokeTransparency = 0
local echelleFois2 = Instance.new("UIScale")
echelleFois2.Parent = fois2
local battement = TweenService:Create(echelleFois2,
	TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true, 0.35), { Scale = 1.22 })
local passage = 0
local function surgirFois2()
	passage += 1
	local moi = passage
	battement:Cancel()
	echelleFois2.Scale = 0
	task.delay(0.35, function()
		if moi ~= passage then
			return
		end
		local entree = TweenService:Create(echelleFois2, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		entree.Completed:Once(function()
			if moi == passage then
				battement:Play()
			end
		end)
		entree:Play()
	end)
end

-- ============ Images 3D ============
-- « centre » et « rayon » : ce qu'on cadre (tout le modèle par défaut)
local function remplirIcone(icone: ViewportFrame, modele: Model, direction: Vector3, centre: Vector3?, rayon: number?)
	local copie = Instance.new("Model")
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local p = d:Clone()
			for _, enfant in p:GetChildren() do
				if not (enfant:IsA("SpecialMesh") or enfant:IsA("SurfaceAppearance") or enfant:IsA("Decal")) then
					enfant:Destroy()
				end
			end
			p.LocalTransparencyModifier = 0
			p.Parent = copie
		end
	end
	local cadre, taille = copie:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local milieu = centre or cadre.Position
	local r = rayon or math.max(taille.X, taille.Y, taille.Z) / 2 * 1.2
	camera.CFrame = CFrame.lookAt(milieu + direction.Unit * (r / math.tan(math.rad(15))), milieu)
	camera.Parent = icone
	copie.Parent = icone
	icone.CurrentCamera = camera
end

-- ============ Textes et prix ============
local prix = { aspirateur = "bientôt", monstre = "bientôt" }

local function touche(clavier: Enum.KeyCode, manette: string): string
	local prefere = UserInputService.PreferredInput
	if prefere == Enum.PreferredInput.Touch then
		return ""
	elseif prefere == Enum.PreferredInput.Gamepad or prefere == Enum.PreferredInput.MicroGamepad then
		return "[" .. manette .. "]  "
	end
	return "[" .. clavier.Name .. "]  "
end

local function placer()
	-- tactile : à gauche, sous « Réglages » et au-dessus du joystick : le pouce droit a déjà tous les boutons d'action
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	for _, carte in { carteAspirateur, carteMonstre } do
		carte.bouton.AnchorPoint = if tactile then Vector2.zero else Vector2.new(1, 0.5)
		carte.bouton.Position = if tactile then UDim2.new(0, 30, 0.07, 88) else UDim2.new(1, -48, 0.47, 0)
	end
end

local function majTextes()
	carteAspirateur.nom.Text = ("Nettoie x%d !"):format(aspirateur.vitesseNettoyage)
	carteAspirateur.detail.Text = touche(Reglages.ACHAT_ASPIRATEUR_CLAVIER, "◄") .. prix.aspirateur
	local tours = joueur:GetAttribute("ToursMonstre")
	carteMonstre.nom.Text = if workspace:GetAttribute("TypePartie") == "Chasse" then "Être le prochain monstre" else "Devenir le monstre"
	carteMonstre.detail.Text = touche(Reglages.ACHAT_MONSTRE_CLAVIER, "►")
		.. (if type(tours) == "number" and tours > 0 then tours .. " en réserve" else prix.monstre)
end

-- Prix réel, lu chez Roblox (jamais écrit à la main) ; ID à 0 = pas encore en vente
local function lirePrix(cle: "aspirateur" | "monstre", id: number, genre: Enum.InfoType)
	if id == 0 then
		return
	end
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, genre)
	local montant = if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then info.PriceInRobux .. " Robux" else ""
	if cle == "aspirateur" then
		prix.aspirateur = montant
	else
		prix.monstre = montant
	end
	majTextes()
end
task.spawn(lirePrix, "aspirateur", aspirateur.idGamePass or 0, Enum.InfoType.GamePass)
task.spawn(lirePrix, "monstre", Reglages.PRODUIT_MONSTRE, Enum.InfoType.Product)

-- ============ L'une après l'autre ============
local affichee: Carte? = nil

local function afficher(carte: Carte?)
	local avant = affichee
	if avant == carte then
		return
	end
	affichee = carte
	if avant then
		avant.bouton.Visible = false
	end
	if not carte then
		return -- rien à proposer pour l'instant
	end
	carte.bouton.Visible = true
	if not GuiService.ReducedMotionEnabled then
		carte.echelle.Scale = 0.3
		TweenService:Create(carte.echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if carte == carteAspirateur then
			surgirFois2()
		end
	end
end

-- L'aspirateur n'a sa carte que s'il est à vendre à ce joueur, et une fois son image arrivée (streaming)
local function aspirateurProposable(): boolean
	return carteAspirateur.icone.CurrentCamera ~= nil and joueur:GetAttribute("Possede" .. aspirateur.id) ~= true
end
-- Carte à montrer maintenant (nil = aucune) ; si les deux sont proposables, on alterne
local function prochaineCarte(): Carte?
	local monstreOk, aspirateurOk = monstreProposable(), aspirateurProposable()
	if monstreOk and aspirateurOk then
		return if affichee == carteMonstre then carteAspirateur else carteMonstre
	elseif monstreOk then
		return carteMonstre
	elseif aspirateurOk then
		return carteAspirateur
	end
	return nil
end
local function maj()
	majTextes()
	if affichee == nil or (affichee == carteMonstre and not monstreProposable())
		or (affichee == carteAspirateur and not aspirateurProposable()) then
		afficher(prochaineCarte())
	end
end
for _, nom in { "Possede" .. aspirateur.id, "Possede" .. OUTIL_DE_DEPART, "ToursMonstre", "MonstreReserve" } do
	joueur:GetAttributeChangedSignal(nom):Connect(maj)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	placer()
	majTextes()
end)
placer()
maj()
task.spawn(function()
	while true do
		task.wait(Reglages.BOUTIQUE_PERIODE)
		afficher(prochaineCarte())
	end
end)

task.spawn(function()
	local monstre = workspace:WaitForChild("MonstreRodin") :: Model
	local tete = monstre:WaitForChild("Tete") :: BasePart
	local icone = carteMonstre.icone
	icone.Ambient = Color3.fromRGB(255, 240, 225)
	icone.LightColor = Color3.new(1, 1, 1)
	remplirIcone(icone, monstre, tete.CFrame.LookVector * 3 + tete.CFrame.RightVector + Vector3.yAxis * 0.2,
		tete.Position - Vector3.yAxis * 0.6, 3.9)
	-- éclairé de face : il est noir, son visage doit ressortir sur les murs sombres
	icone.LightDirection = (icone.CurrentCamera :: Camera).CFrame.LookVector - Vector3.yAxis * 0.4
end)

-- L'aspirateur du décor peut arriver plus tard (streaming)
local function iconeAspirateur(objet: Instance)
	if not objet:IsA("Model") or objet:GetAttribute(Definitions.Reglages.ATTRIBUT_OUTIL) ~= aspirateur.id then
		return
	end
	if not objet:FindFirstChildWhichIsA("BasePart", true) then
		objet.DescendantAdded:Wait() -- le modèle arrive avant ses pièces
	end
	if not carteAspirateur.icone.CurrentCamera then
		remplirIcone(carteAspirateur.icone, objet, Vector3.new(1, 0.7, 1))
	end
end
CollectionService:GetInstanceAddedSignal(Definitions.Reglages.TAG_RAMASSABLE):Connect(function(objet)
	task.defer(iconeAspirateur, objet)
end)
for _, objet in CollectionService:GetTagged(Definitions.Reglages.TAG_RAMASSABLE) do
	task.spawn(iconeAspirateur, objet)
end

ecran.Parent = interfaceJoueur

-- ============ Touches, en partie seulement ============
local function lier(nom: string, demander: () -> (), clavier: Enum.KeyCode, manette: Enum.KeyCode)
	ContextActionService:BindAction(nom, function(_, etat: Enum.UserInputState)
		local menu = interfaceJoueur:FindFirstChild("MenuReglages")
		if menu and menu:IsA("ScreenGui") and menu.Enabled then
			return Enum.ContextActionResult.Pass -- menu ouvert : la croix sert à s'y déplacer
		end
		if etat == Enum.UserInputState.Begin then
			demander()
		end
		return Enum.ContextActionResult.Sink
	end, false, clavier, manette)
end

local reposJusqua = 0
;(ReplicatedStorage.Evenements:WaitForChild("JoueurAttrape") :: RemoteEvent).OnClientEvent:Connect(function()
	reposJusqua = os.clock() + Reglages.BOUTIQUE_REPOS_APRES_PRISE
end)

-- Le joueur est poursuivi, a attiré le monstre, ou nettoie : pas de publicité maintenant
local function occupe(): boolean
	local monstre = workspace:FindFirstChild("MonstreRodin")
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildWhichIsA("Tool")
	local force = joueur:GetAttribute("Vacillement")
	local etat = monstre and monstre:GetAttribute("Etat")
	return joueur:GetAttribute("Cache") ~= nil -- dans une armoire : rien que la vue
		or workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable -- cinématique
		or (type(force) == "number" and force > 0)
		or etat == "alerte" or etat == "poursuite" or etat == "attaque"
		or joueur:GetAttribute("Invulnerable") == true -- écrans de prise et de fin
		or os.clock() < reposJusqua
		or (monstre ~= nil and monstre:GetAttribute("CibleId") == joueur.UserId)
		or joueur:GetAttribute("MonstreAttire") == true
		or (outil ~= nil and outil:GetAttribute(Definitions.Reglages.ATTRIBUT_EN_UTILISATION) == true)
end

local dejaVisible: boolean? = nil
local function majVisibilite()
	local visible = joueur:GetAttribute("EnJeu") == true and joueur:GetAttribute("EstMonstre") ~= true and not occupe()
	if visible == dejaVisible then
		return
	end
	dejaVisible = visible
	ecran.Enabled = visible
	if visible then
		groupe.GroupTransparency = if GuiService.ReducedMotionEnabled then 0 else 1
		TweenService:Create(groupe, TweenInfo.new(0.5), { GroupTransparency = 0 }):Play()
		lier("AcheterAspirateur", demanderAspirateur, Reglages.ACHAT_ASPIRATEUR_CLAVIER, Reglages.ACHAT_ASPIRATEUR_MANETTE)
		lier("DevenirMonstre", demanderMonstre, Reglages.ACHAT_MONSTRE_CLAVIER, Reglages.ACHAT_MONSTRE_MANETTE)
	else
		ContextActionService:UnbindAction("AcheterAspirateur")
		ContextActionService:UnbindAction("DevenirMonstre")
	end
end
joueur:GetAttributeChangedSignal("EnJeu"):Connect(majVisibilite)
joueur:GetAttributeChangedSignal("EstMonstre"):Connect(majVisibilite)
majVisibilite()
task.spawn(function() -- l'outil en main et le personnage changent : un relevé suffit, sans suivre chaque signal
	while true do
		task.wait(0.25)
		maj() -- un joueur arrive ou part : le monstre devient proposable, ou plus
		majVisibilite()
	end
end)
