--!strict
--[[
	Rôle    : écran de félicitations à la victoire, dans le style brossé de l'interface (ElementsInterface) :
	          rouge très sombre, les bougies s'allument une à une (une par vie restante), le panneau se peint
	          (« Félicitations », temps, vies, mode, points et grade, rang au classement s'il arrive), de la
	          poussière flotte, puis les boutons « Rejouer » et « Retour au
	          lobby » et un décompte. Au clic : ChoixFin « Rejouer » ou « Lobby » et fondu au noir.
	          Il ne décide rien : le serveur (Vies.server) constate la victoire, mesure le temps, renvoie au
	          lobby au clic ou après Reglages.DELAI_RETOUR_LOBBY (téléportation, ou nouveau personnage dans
	          la cour sous Studio : l'écran se ferme alors au Respawn). Le rang vient de Classement.server
	          (RangClassement). Mouvement réduit : tout apparaît d'un coup, sans poussière.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-07 (modifié : 2026-12-14, félicitations et bougies, retour au lobby ; 2026-12-29, panneau brossé)
]]

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local Grades = require(ReplicatedStorage.Shared:WaitForChild("Grades"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))
local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local joueur = game:GetService("Players").LocalPlayer

-- ===== Réglages de l'animation (secondes) =====
local FONDU_ENTREE = 0.6
local PAS_BOUGIE = 0.45          -- entre deux bougies qui s'allument
local DUREE_BROSSE = 0.4         -- le panneau se peint d'un geste
local PAS_TEXTE = 0.15           -- entre deux lignes qui apparaissent
local NB_POUSSIERES = 28
local TEXTE_DEPART = "Retour au lobby..."

local function tween(objet: Instance, duree: number, proprietes: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), proprietes)
	t:Play()
	return t
end

local plein = E.pleinEcran("Victoire", 110) -- au dessus de l'écran noir (100) et de l'intro (60)

plein.groupe.BackgroundColor3 = Color3.fromRGB(40, 8, 8) -- rouge très sombre : le panneau noir s'y détache
E.toiles(plein.groupe, 0.16)

-- ===== Poussière d'or (sous le panneau) =====
type Grain = { cadre: Frame, x: number, y: number, vitesse: number, phase: number }
local grains: { Grain } = {}
local alea = Random.new()
for i = 1, NB_POUSSIERES do
	local g = Instance.new("Frame")
	g.Name = "Poussiere"
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	local taille = alea:NextInteger(2, 5)
	g.Size = UDim2.fromOffset(taille, taille)
	g.BackgroundColor3 = E.OR_TERNI
	g.BackgroundTransparency = alea:NextNumber(0.2, 0.6)
	g.BorderSizePixel = 0
	local rond = Instance.new("UICorner")
	rond.CornerRadius = UDim.new(0.5, 0)
	rond.Parent = g
	g.Parent = plein.groupe
	grains[i] = { cadre = g, x = alea:NextNumber(), y = alea:NextNumber(), vitesse = alea:NextNumber(0.02, 0.06), phase = alea:NextNumber(0, 6.28) }
end

-- ===== Bougies : une par vie de départ =====
local zoneBougies = Instance.new("Frame")
zoneBougies.Name = "Bougies"
zoneBougies.AnchorPoint = Vector2.new(0.5, 0.5)
zoneBougies.Position = UDim2.fromScale(0.5, 0.1)
zoneBougies.Size = UDim2.fromScale(0.3, 0.12)
zoneBougies.BackgroundTransparency = 1
zoneBougies.ZIndex = 2
zoneBougies.Parent = plein.groupe
local bougies = E.rangeeBougies(zoneBougies, Reglages.VIES_DEPART)

-- ===== Panneau brossé =====
local fenetre = Instance.new("Frame")
fenetre.Name = "Panneau"
fenetre.AnchorPoint = Vector2.new(0.5, 0.5)
fenetre.Position = UDim2.fromScale(0.5, 0.5)
fenetre.Size = UDim2.fromScale(0.72, 0.6)
fenetre.BackgroundTransparency = 1
fenetre.ZIndex = 2
fenetre.Parent = plein.groupe
local proportions = Instance.new("UIAspectRatioConstraint")
proportions.AspectRatio = 800 / 476
proportions.Parent = fenetre

local feuille = E.feuille(fenetre, "Feuille", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), true)

local function ligne(nom: string, y: number, h: number, couleur: Color3, mini: number, maxi: number, police: Enum.Font?): TextLabel
	local t = E.texteCentre(feuille, nom, y, h, police or E.POLICE_TEXTE, mini, maxi)
	t.Size = UDim2.fromScale(0.7, h)
	t.TextColor3 = couleur
	return t
end
local titre = ligne("Titre", 0.16, 0.19, E.SANG, 30, 96, E.POLICE_TITRE)
titre.Text = "Félicitations"
local sousTitre = ligne("SousTitre", 0.3, 0.08, E.PAPIER, 14, 32)
sousTitre.Text = "Tu as survécu au manoir"
local filet = Instance.new("Frame")
filet.Name = "Filet"
filet.AnchorPoint = Vector2.new(0.5, 0.5)
filet.Position = UDim2.fromScale(0.5, 0.38)
filet.Size = UDim2.fromScale(0.36, 0.006)
filet.BackgroundColor3 = E.SANG
filet.BorderSizePixel = 0
filet.Parent = feuille
local temps = ligne("Temps", 0.47, 0.085, E.PAPIER, 14, 32)
local vies = ligne("Vies", 0.56, 0.085, E.PAPIER, 14, 32)
local mode = ligne("Mode", 0.65, 0.085, E.PAPIER, 14, 32)
local grade = ligne("Grade", 0.765, 0.085, E.OR_CLAIR, 14, 34, E.POLICE_FORTE)
local rang = ligne("Rang", 0.865, 0.08, E.OR_CLAIR, 14, 30)
local lignes = { titre, sousTitre, temps, vies, mode, grade }

-- ===== Bouton et décompte =====
local boutonLobby = E.bouton(plein.groupe, "RetourLobby", "Retour au lobby", UDim2.fromScale(0.64, 0.86), UDim2.fromScale(0.22, 0.09))
boutonLobby.ZIndex = 2
local tailleMini = Instance.new("UISizeConstraint")
tailleMini.MinSize = Vector2.new(170, 48) -- grand au doigt même sur petit téléphone
tailleMini.Parent = boutonLobby
local boutonRejouer = E.bouton(plein.groupe, "Rejouer", "Rejouer", UDim2.fromScale(0.36, 0.86), UDim2.fromScale(0.22, 0.09), "principal")
boutonRejouer.ZIndex = 2
tailleMini:Clone().Parent = boutonRejouer

local decompte = E.texteCentre(plein.groupe, "Decompte", 0.965, 0.045, E.POLICE_TEXTE, 12, 24)
decompte.TextColor3 = E.OR_TERNI

-- Noir du départ, par-dessus tout
local depart = Instance.new("Frame")
depart.Name = "Depart"
depart.Size = UDim2.fromScale(1, 1)
depart.BackgroundColor3 = E.NOIR
depart.BorderSizePixel = 0
depart.ZIndex = 10
depart.Parent = plein.groupe
local texteDepart = E.texteCentre(depart, "Texte", 0.5, 0.06, E.POLICE_TITRE, 16, 36)
texteDepart.Text = TEXTE_DEPART
texteDepart.ZIndex = 11

-- Pendant la téléportation, Roblox affiche ceci au lieu de son écran de chargement
local ecranTeleport = Instance.new("ScreenGui")
ecranTeleport.Name = "RetourLobby"
ecranTeleport.IgnoreGuiInset = true
local noirTeleport = depart:Clone()
noirTeleport.BackgroundTransparency = 0
;(noirTeleport:FindFirstChild("Texte") :: TextLabel).TextTransparency = 0
;(noirTeleport:FindFirstChild("Texte") :: TextLabel).Text = "La porte se referme..." -- lobby ou nouvelle partie
noirTeleport.Parent = ecranTeleport
-- posé seulement en fin de partie : sinon il s'afficherait aussi au départ de la cour vers le manoir
local function preparerTeleport()
	TeleportService:SetTeleportGui(ecranTeleport)
end
;(Evenements:WaitForChild("PartieTerminee") :: RemoteEvent).OnClientEvent:Connect(preparerTeleport)

-- ===== Séquence =====
local choixFin = Evenements:WaitForChild("ChoixFin") :: RemoteEvent
local generation = 0 -- une nouvelle victoire ou un Respawn arrête la séquence en cours
local choisi = false
local battement: RBXScriptConnection? = nil

local function partir(rejouer: boolean?)
	if choisi then
		return
	end
	choisi = true
	boutonLobby.Active, boutonRejouer.Active = false, false
	texteDepart.Text = if rejouer then "Nouvelle partie..." else TEXTE_DEPART
	decompte.Text = texteDepart.Text
	tween(depart, 0.5, { BackgroundTransparency = 0 })
	tween(texteDepart, 0.5, { TextTransparency = 0 })
end
boutonLobby.Activated:Connect(function()
	if not choisi then
		choixFin:FireServer("Lobby") -- le serveur revérifie que ce joueur est bien sur l'écran de félicitations
		partir()
	end
end)
boutonRejouer.Activated:Connect(function()
	if not choisi then
		choixFin:FireServer("Rejouer") -- le serveur attend les autres un instant, puis repart avec ceux qui l'ont choisi
		partir(true)
	end
end)

-- Manette : le bouton est sélectionné d'office (à la souris, le cadre de sélection gênerait)
local function selectionnerBouton()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = boutonRejouer
	end
end

-- La barre d'outils de Roblox passe au-dessus de tout écran : masquée pendant les félicitations
local sacAvant: boolean? = nil
local function masquerSac()
	if sacAvant == nil then
		sacAvant = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end
end
local function rendreSac()
	if sacAvant ~= nil then
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, sacAvant)
		sacAvant = nil
	end
end

local function arreterPoussiere()
	if battement then
		battement:Disconnect()
		battement = nil
	end
end

local function lancerPoussiere()
	arreterPoussiere()
	local t = 0
	battement = RunService.RenderStepped:Connect(function(dt)
		t += dt
		for _, g in grains do
			g.y -= g.vitesse * dt
			if g.y < -0.02 then
				g.y, g.x = 1.02, alea:NextNumber()
			end
			g.cadre.Position = UDim2.fromScale(g.x + 0.01 * math.sin(t * 0.8 + g.phase), g.y)
		end
	end)
end

-- Attend « duree » s ; faux si la séquence a été remplacée entre-temps
local function attendre(duree: number, maGeneration: number): boolean
	task.wait(duree)
	return generation == maGeneration
end

local function etatInitial(reduit: boolean)
	local visible = if reduit then 0 else 1
	for _, b in bougies do
		b.allumer(false, false)
	end
	feuille.Visible = reduit
	for _, t in lignes do
		t.TextTransparency = visible
	end
	rang.TextTransparency = 1
	filet.BackgroundTransparency = visible
	boutonLobby.Visible, boutonRejouer.Visible = reduit, reduit
	boutonLobby.Active, boutonRejouer.Active = true, true
	texteDepart.Text = TEXTE_DEPART
	decompte.Text = ""
	depart.BackgroundTransparency = 1
	texteDepart.TextTransparency = 1
	for _, g in grains do
		g.cadre.Visible = not reduit
	end
end

local victoire = Evenements:WaitForChild("Victoire") :: RemoteEvent
victoire.OnClientEvent:Connect(function(duree: number, nomMode: string, viesRestantes: number?)
	generation += 1
	local maGeneration = generation
	choisi = false
	local reduit = GuiService.ReducedMotionEnabled or Reglages.REDUIRE_EFFETS == true
	local restantes = math.clamp(viesRestantes or 0, 0, #bougies)
	temps.Text = ("Temps : %d min %02d s"):format(duree // 60, math.floor(duree % 60))
	vies.Text = ("Vies restantes : %d sur %d"):format(restantes, #bougies)
	mode.Text = "Mode " .. nomMode
	local gagnes, total = joueur:GetAttribute(Grades.ATTRIBUT_PARTIE), joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
	grade.Text = if type(gagnes) == "number" and type(total) == "number"
		then ("+%d points · %s"):format(gagnes, Grades.LISTE[Grades.rang(total)].nom) else ""
	rang.Text = ""
	etatInitial(reduit)
	preparerTeleport()
	masquerSac()
	plein.montrer()
	local fin = os.clock() + Reglages.DELAI_RETOUR_LOBBY

	-- décompte affiché (le serveur décide seul du départ)
	task.spawn(function()
		while generation == maGeneration and not choisi do
			local reste = math.max(0, math.ceil(fin - os.clock()))
			decompte.Text = if reste > 0 then ("Départ dans %d s"):format(reste) else TEXTE_DEPART
			if reste == 0 then
				partir()
				break
			end
			task.wait(0.25)
		end
	end)

	if reduit then
		for i = 1, restantes do
			bougies[i].allumer(true, false)
		end
		selectionnerBouton()
		return
	end

	lancerPoussiere()
	plein.groupe.GroupTransparency = 1
	tween(plein.groupe, FONDU_ENTREE, { GroupTransparency = 0 })
	if not attendre(FONDU_ENTREE, maGeneration) then
		return
	end
	for i = 1, restantes do
		bougies[i].allumer(true, true)
		if not attendre(PAS_BOUGIE, maGeneration) then
			return
		end
	end
	feuille.Visible = true
	E.poser(feuille, UDim2.fromScale(0.5, 0.5), 0)
	if not attendre(DUREE_BROSSE, maGeneration) then
		return
	end
	for _, t in lignes do
		tween(t, 0.4, { TextTransparency = 0 })
		if t == sousTitre then
			tween(filet, 0.4, { BackgroundTransparency = 0 })
		end
		if not attendre(PAS_TEXTE, maGeneration) then
			return
		end
	end
	if rang.Text ~= "" then
		tween(rang, 0.4, { TextTransparency = 0 })
	end
	if not attendre(0.4, maGeneration) then
		return
	end
	boutonLobby.Visible, boutonRejouer.Visible = true, true
	selectionnerBouton()
end)

-- Rang de l'équipe au tableau de son mode (peut arriver avant ou après la fin de l'animation)
local rangClassement = Evenements:WaitForChild("RangClassement") :: RemoteEvent
rangClassement.OnClientEvent:Connect(function(place: number, nomMode: string)
	if type(place) ~= "number" or not plein.ecran.Enabled then
		return
	end
	rang.Text = ("%s au classement %s"):format(if place == 1 then "1er" else place .. "e", tostring(nomMode))
	if boutonLobby.Visible then -- animation déjà finie : on le montre tout de suite
		tween(rang, 0.4, { TextTransparency = 0 })
	end
end)

-- Retour dans la cour sans téléportation (Studio) : le serveur envoie Respawn
local respawn = Evenements:WaitForChild("Respawn") :: RemoteEvent
respawn.OnClientEvent:Connect(function()
	if plein.ecran.Enabled then
		generation += 1
		arreterPoussiere()
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(plein.ecran) then
			GuiService.SelectedObject = nil
		end
		plein.cacher(Reglages.DUREE_FONDU_SORTIE)
		rendreSac()
	end
end)
