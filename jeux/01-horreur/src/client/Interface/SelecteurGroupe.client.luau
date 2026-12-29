--!strict
--[[
	Rôle    : panneau affiché au premier joueur d'un cercle du lobby : combien de joueurs, quel mode (Facile,
	          Normal, Difficile), et « Jouer maintenant » pour partir sans attendre la fin du décompte
	          (LancerGroupe, revérifié par le serveur). Les cercles rouges (Chasse) n'ont pas de panneau.
	          Joueur inscrit à la Chasse qui entre dans un cercle de ménage : on lui demande d'abord s'il la quitte.
	          Oui : le serveur le désinscrit et ce panneau s'ouvre ; non : il revient au point d'apparition du lobby.
	          Le serveur (LobbyZones) pose les attributs « ChoixJoueurs » et « ChoixMode » ; un clic envoie
	          ChoisirJoueurs ou ChoisirMode, revérifiés côté serveur, et le bouton allumé ne suit que sa réponse.
	          Souris, tactile (Activated) et manette (bouton Select pour naviguer dans l'interface).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-10 (modifié : 2026-12-23, ouverture immédiate dans le cercle ; 2026-12-29, Chasse, nouveau style)
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Modes = require(Partage:WaitForChild("Modes"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local LARGEUR, HAUTEUR = 500, 330 -- pixels de dessin, réduits d'un bloc sur petit écran

local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "SelecteurGroupe"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 20 -- par-dessus la jauge de sprint, inutile dans le lobby
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Enabled = false
ecran:SetAttribute("Lobby", true) -- le mode se choisit avant de partir : l'intro ne le rallume pas

local panneau = E.feuille(ecran, "Panneau", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(LARGEUR, 0), true)
panneau.AnchorPoint = Vector2.new(0.5, 1)
panneau.AutomaticSize = Enum.AutomaticSize.Y
E.adapter(panneau, LARGEUR + 40, HAUTEUR * 1.3)

local contenu = Instance.new("Frame")
contenu.Name = "Contenu"
contenu.AutomaticSize = Enum.AutomaticSize.Y
contenu.Size = UDim2.fromScale(1, 0)
contenu.BackgroundTransparency = 1
contenu.Parent = panneau
local marge = Instance.new("UIPadding")
marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 18), UDim.new(0, 20)
marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 26), UDim.new(0, 26)
marge.Parent = contenu
local pile = Instance.new("UIListLayout")
pile.SortOrder = Enum.SortOrder.LayoutOrder
pile.Padding = UDim.new(0, 8)
pile.Parent = contenu

local function texte(nom: string, ordre: number, valeur: string, police: Enum.Font, taille: number, couleur: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.LayoutOrder = ordre
	t.Size = UDim2.new(1, 0, 0, taille + 4)
	t.BackgroundTransparency = 1
	t.Font = police
	t.TextSize = taille
	t.TextColor3 = couleur
	t.Text = valeur
	t.Parent = contenu
	return t
end

-- Rangée de boutons de largeur égale
local function rangee(nom: string, ordre: number, valeurs: { any }, envoyer: (valeur: any) -> ()): { [any]: TextButton }
	local cadre = Instance.new("Frame")
	cadre.Name = nom
	cadre.LayoutOrder = ordre
	cadre.Size = UDim2.new(1, 0, 0, 52)
	cadre.BackgroundTransparency = 1
	cadre.Parent = contenu
	local liste = Instance.new("UIListLayout")
	liste.FillDirection = Enum.FillDirection.Horizontal
	liste.HorizontalFlex = Enum.UIFlexAlignment.Fill
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Padding = UDim.new(0, 10)
	liste.Parent = cadre
	local boutons: { [any]: TextButton } = {}
	for rang, valeur in valeurs do
		local b = E.bouton(cadre, tostring(valeur), tostring(valeur), UDim2.new(), UDim2.new(0, 60, 1, 0))
		b.LayoutOrder = rang
		b.Activated:Connect(function()
			envoyer(valeur)
		end)
		boutons[valeur] = b
	end
	return boutons
end

local choisirJoueurs = ReplicatedStorage:WaitForChild("ChoisirJoueurs") :: RemoteEvent
local choisirMode = ReplicatedStorage:WaitForChild("ChoisirMode") :: RemoteEvent
local lancerGroupe = ReplicatedStorage:WaitForChild("LancerGroupe") :: RemoteEvent

local nombres: { number } = {}
for n = 1, Reglages.LOBBY_MAX_JOUEURS do
	table.insert(nombres, n)
end

texte("Titre", 1, "Ménage", E.POLICE_TITRE, 36, E.SANG)
texte("TitreJoueurs", 2, "Combien de joueurs ?", E.POLICE_TEXTE, 24, E.PAPIER)
local boutonsJoueurs = rangee("Joueurs", 3, nombres, function(n)
	choisirJoueurs:FireServer(n)
end)
texte("Consigne", 4, "Quel mode ?", E.POLICE_TEXTE, 24, E.PAPIER)
local boutonsMode = rangee("Modes", 5, Modes.ORDRE :: any, function(nom)
	choisirMode:FireServer(nom)
end)
E.styler(rangee("Lancer", 6, { "Jouer maintenant" }, function()
	lancerGroupe:FireServer()
end)["Jouer maintenant"], "principal")

-- Le choix actif se voit à la coche et à l'or, pas seulement à la couleur
local function marquer(boutons: { [any]: TextButton }, choix: any)
	for valeur, b in boutons do
		local actif = valeur == choix
		E.styler(b, if actif then "actif" else "secondaire")
		;(b:FindFirstChild("Libelle") :: TextLabel).Text = if actif then "✓ " .. tostring(valeur) else tostring(valeur)
	end
end

-- ===== « Quitter la chasse ? » =====
local question = Instance.new("ScreenGui")
question.Name = "QuestionChasse"
question.ResetOnSpawn = false
question.DisplayOrder = 21
question.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
question.Enabled = false
question:SetAttribute("Lobby", true)
local voile = Instance.new("Frame") -- éteint le bandeau et le panneau du cercle derrière la question
voile.Name = "Voile"
voile.AnchorPoint = Vector2.new(0.5, 0.5)
voile.Position = UDim2.fromScale(0.5, 0.5)
voile.Size = UDim2.fromScale(2, 2) -- déborde des marges de sécurité
voile.BackgroundColor3 = E.NOIR
voile.BackgroundTransparency = 0.2
voile.BorderSizePixel = 0
voile.Active = true
voile.Parent = question
local REPOS_QUESTION = UDim2.fromScale(0.5, 0.5)
local demande = E.feuille(question, "Demande", REPOS_QUESTION, UDim2.fromOffset(500, 190), true)
demande.ZIndex = 2
E.adapter(demande, 540, 230)
local titreQuestion = E.texteCentre(demande, "Titre", 0.24, 0.22, E.POLICE_TITRE, 18, 32)
titreQuestion.Text = "Quitter le mode Chasse ?"
titreQuestion.TextColor3 = E.SANG
E.texteCentre(demande, "Detail", 0.46, 0.15, E.POLICE_TEXTE, 14, 24).Text = "Ce cercle lance une partie de Ménage."
E.bouton(demande, "Oui", "Oui, quitter", UDim2.fromScale(0.27, 0.77), UDim2.fromOffset(210, 58), "principal").Activated:Connect(function()
	(ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("ChoixFin") :: RemoteEvent):FireServer("Lobby")
end)
local rester = E.bouton(demande, "Non", "Non, rester", UDim2.fromScale(0.73, 0.77), UDim2.fromOffset(210, 58))
rester.Activated:Connect(function()
	(ReplicatedStorage:WaitForChild("RevenirAuSpawn") :: RemoteEvent):FireServer()
end)
question:GetPropertyChangedSignal("Enabled"):Connect(function()
	if question.Enabled then
		E.poser(demande, REPOS_QUESTION, 0)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = rester
		end
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(question) then
		GuiService.SelectedObject = nil
	end
end)

-- Le cercle de ménage où se trouve notre personnage (nil sinon)
local dossierZones = workspace:WaitForChild("Lobby"):WaitForChild("Zones")
local function cercle(): Instance?
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not (racine and racine:IsA("BasePart")) or joueur:GetAttribute("Depart") == true
		or joueur:GetAttribute("DansLeManoir") == true then
		return nil
	end
	for _, zone in dossierZones:GetChildren() do
		local anneau = zone:FindFirstChild("Anneau")
		if anneau and anneau:IsA("BasePart") and zone:GetAttribute("Jeu") ~= "Chasse" then
			local ecart = racine.Position - anneau.Position
			if Vector2.new(ecart.X, ecart.Z).Magnitude <= anneau.Size.Y / 2 and ecart.Y > 0 and ecart.Y < 14 then
				return zone
			end
		end
	end
	return nil
end

-- la feuille se pose à l'ouverture
local REPOS = UDim2.new(0.5, 0, 1, -16)
ecran:GetPropertyChangedSignal("Enabled"):Connect(function()
	if ecran.Enabled then
		E.poser(panneau, REPOS, 0)
	end
end)

local function afficher()
	local n = joueur:GetAttribute("ChoixJoueurs")
	ecran.Enabled = n ~= nil and joueur:GetAttribute("DansLeManoir") ~= true
	marquer(boutonsJoueurs, n)
	marquer(boutonsMode, joueur:GetAttribute("ChoixMode"))
end
for _, attribut in { "ChoixJoueurs", "ChoixMode" } do
	joueur:GetAttributeChangedSignal(attribut):Connect(afficher)
end

-- Affichage immédiat : le serveur ne confirme qu'après un aller-retour réseau (long sur téléphone).
-- Dès que notre personnage est dans un cercle, le panneau s'ouvre ; les boutons s'allument quand le
-- serveur répond. Le serveur reste seul juge : si le cercle est refusé, le panneau se referme.
local dedans: Instance? = nil
local dernier = 0
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	if t - dernier < 0.1 then
		return
	end
	dernier = t
	local maintenant = cercle()
	local inscrit = joueur:GetAttribute("Chasse") == true
	question.Enabled = maintenant ~= nil and inscrit
	if maintenant ~= dedans then
		dedans = maintenant
		if dedans and not inscrit then
			ecran.Enabled = true -- le serveur confirmera ou fermera le panneau
		else
			afficher() -- sorti du cercle : le serveur décide (attribut nil = fermé)
		end
	end
end)
ecran.Parent = joueur:WaitForChild("PlayerGui")
question.Parent = ecran.Parent
afficher()
