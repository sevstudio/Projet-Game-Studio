--!strict
--[[
	Rôle    : zones d'attente du lobby (Workspace.Lobby.Zones, construit par outils-studio/ConstruireLobbyManoir).
	          Le serveur seul décide : il regarde qui est dans chaque cercle (4 au plus, premiers arrivés),
	          lance un décompte dès qu'il y a un joueur, écrit les panneaux (répliqués à tous), puis envoie
	          le groupe dans son propre serveur réservé de la même place (TeleportService) : les parties
	          sont simultanées et séparées. Les serveurs publics font la cour et la Chasse.
	          Dans le serveur réservé, ce même script place les arrivants dans le hall du manoir et pose
	          l'attribut « DansLeManoir » du Player ; le client enchaîne sur l'écran titre et le tutoriel
	          (Interface/Intro).
	          Le premier joueur entré dans un cercle choisit la taille du groupe (1 à 4, au-delà on ne rentre
	          pas) et le mode de difficulté (Shared/Modes) : RemoteEvents ChoisirJoueurs et ChoisirMode,
	          revérifiés ici ; attributs « ChoixJoueurs » et « ChoixMode » du Player.
	          Le panneau porte le nom de ce créateur. Cercle complet : un mur transparent se lève, personne
	          n'entre ni ne sort jusqu'au départ (baisser puis remonter la taille l'ouvre).
	          Le groupe voyage avec son mode et son créateur (données de téléportation, posées par le serveur) :
	          à l'arrivée, mode = attribut « Mode » de workspace, « ChefGroupe » = UserId du créateur (c'est lui
	          qui figure au classement). Une téléportation ratée laisse le joueur dans le cercle : nouvel essai.
	          Cercles rouges (attribut Jeu = « Chasse », bibliothèque, outils-studio/ConstruireCoinChasse) : pas de
	          groupe ni de téléportation. Y entrer inscrit à la Chasse de ce serveur, même en cours de manche
	          (attribut « Chasse » du Player, 16 au plus) ; Chasse.server fait le reste. Un inscrit n'est pas pris
	          par un cercle de ménage : le client lui demande d'abord s'il quitte (Interface/SelecteurGroupe).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-10
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Modes = require(Partage:WaitForChild("Modes"))
local ReglagesChasse = require(Partage:WaitForChild("ReglagesChasse"))

local DepartGroupe = require(script.Parent:WaitForChild("DepartGroupe"))

local MAX = Reglages.LOBBY_MAX_JOUEURS
local DELAI = Reglages.LOBBY_DELAI

-- Membres d'une zone : ceux qui y étaient et y sont encore (dans l'ordre), puis les nouveaux, MAX au plus
local function composer<T>(anciens: { T }, presents: { T }, maximum: number): { T }
	local membres: { T } = {}
	for _, liste in { anciens, presents } do
		for _, j in liste do
			if #membres < maximum and table.find(presents, j) and not table.find(membres, j) then
				table.insert(membres, j)
			end
		end
	end
	return membres
end
do -- auto-vérification
	local r = composer({ "b", "parti" }, { "a", "b", "c", "d", "e" }, 4)
	assert(table.concat(r, "") == "bacd", "LobbyZones.composer : ordre ou limite faux")
	assert(#composer({ "a" }, {}, 4) == 0, "LobbyZones.composer : un sorti reste dans la zone")
end

local function hall(): BasePart?
	local s = workspace:FindFirstChild("SpawnLocation")
	return if s and s:IsA("BasePart") then s else nil
end

local function placerDansLeManoir(personnage: Model, rang: number)
	local spawn = hall()
	if spawn then
		personnage:PivotTo(spawn.CFrame * ReglagesChasse.place(rang))
	end
end

local lobby = workspace:FindFirstChild("Lobby")
local dossierZones = lobby and lobby:FindFirstChild("Zones")

type Partie = DepartGroupe.Partie

-- Les données d'un groupe parti d'une cour, ou nil (arrivée ordinaire dans un serveur public)
local function lirePartie(donnees: unknown): Partie?
	local d = donnees :: any
	if type(d) ~= "table" or d.partie ~= true or not Modes.existe(d.mode) or type(d.chef) ~= "number" or type(d.membres) ~= "table" then
		return nil
	end
	return d
end
assert(lirePartie(nil) == nil and lirePartie({ partie = true, mode = "?" }) == nil, "LobbyZones.lirePartie : accepte n'importe quoi")
assert(lirePartie({ partie = true, mode = Modes.DEFAUT, chef = 1, membres = { 1 } }), "LobbyZones.lirePartie : refuse un groupe valable")

-- Serveur réservé = serveur de partie (un serveur privé payant a un propriétaire : il garde la cour).
-- Dans Studio les identifiants de serveur ne disent rien : on s'en remet aux données reçues.
local serveurDePartie = not RunService:IsStudio() and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

local function accueillir(joueur: Player)
	local partie = lirePartie(joueur:GetJoinData().TeleportData)
	if partie then
		serveurDePartie = true
		workspace:SetAttribute(Modes.ATTRIBUT, partie.mode) -- le monstre le lit en direct
		joueur:SetAttribute("ChefGroupe", partie.chef)
	end
	local rang = (partie and table.find(partie.membres, joueur.UserId)) or 2
	local function arriver(personnage: Model)
		-- arrivée du groupe, ou réapparition pendant la partie : au manoir, pas dans la cour
		if joueur:GetAttribute("DansLeManoir") == true then
			personnage:WaitForChild("HumanoidRootPart", 5)
			task.defer(placerDansLeManoir, personnage, rang)
		end
	end
	joueur.CharacterAdded:Connect(arriver)
	if serveurDePartie or not dossierZones then -- pas de cour dans la place : on joue directement
		joueur:SetAttribute("DansLeManoir", true)
		if joueur.Character then
			task.spawn(arriver, joueur.Character)
		end
	end
end
Players.PlayerAdded:Connect(accueillir)
for _, joueur in Players:GetPlayers() do
	accueillir(joueur)
end

if not dossierZones then
	warn("LobbyZones : Workspace.Lobby.Zones introuvable, les joueurs commencent dans le manoir")
	return
end

type Zone = { anneau: BasePart, joueurs: TextLabel, etat: TextLabel, membres: { Player }, depart: number?, mode: string, taille: number, chef: TextLabel, mur: Model }
type ZoneChasse = { anneau: BasePart, joueurs: TextLabel, etat: TextLabel, chef: TextLabel }

local SEGMENTS, HAUTEUR_MUR, EPAISSEUR = 24, 24, 0.4

-- Le mur d'un cercle complet : construit une fois, posé dans la zone seulement quand il faut
local function batirMur(anneau: BasePart): Model
	local mur = Instance.new("Model")
	mur.Name = "Mur"
	local rayon = anneau.Size.Y / 2 + 0.3
	for i = 1, SEGMENTS do
		local angle = 2 * math.pi * i / SEGMENTS
		local dehors = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = anneau.Position + dehors * rayon
		local p = Instance.new("Part")
		p.Name = "Pan"
		p.Anchored = true
		p.Size = Vector3.new(2 * rayon * math.tan(math.pi / SEGMENTS) + 0.1, HAUTEUR_MUR, EPAISSEUR)
		p.CFrame = CFrame.lookAt(base, base + dehors) + Vector3.yAxis * (HAUTEUR_MUR / 2)
		p.Material = Enum.Material.ForceField
		p.Color = Color3.fromRGB(232, 190, 110)
		p.Transparency = 0.4 -- au-delà de 0,25 la caméra passe au travers
		p.CastShadow = false
		p.Parent = mur
	end
	return mur
end

local zones: { Zone } = {}
local zonesChasse: { ZoneChasse } = {}
for _, modele in dossierZones:GetChildren() do
	local anneau = modele:FindFirstChild("Anneau")
	local cadre = modele:FindFirstChild("Cadre", true)
	if anneau and anneau:IsA("BasePart") and cadre then
		local joueurs = cadre:FindFirstChild("Joueurs") :: TextLabel
		local etat = cadre:FindFirstChild("Etat") :: TextLabel
		local chef = cadre:FindFirstChild("Chef") :: TextLabel
		if modele:GetAttribute("Jeu") == "Chasse" then
			table.insert(zonesChasse, { anneau = anneau, joueurs = joueurs, etat = etat, chef = chef })
		else
			table.insert(zones, {
				anneau = anneau,
				joueurs = joueurs,
				etat = etat,
				chef = chef,
				mur = batirMur(anneau),
				membres = {},
				mode = Modes.DEFAUT,
				taille = MAX,
			})
		end
	end
end

-- enferme : membre d'un cercle dont le mur est levé
local function dansAnneau(anneau: BasePart, joueur: Player, enferme: boolean): boolean
	if joueur:GetAttribute("Depart") == true then
		return false -- téléportation en route
	end
	local personnage = joueur.Character
	local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if not (humanoide and humanoide.Health > 0 and racine and racine:IsA("BasePart")) then
		return false
	end
	local ecart = racine.Position - anneau.Position
	-- mur levé : un membre garde sa place avec de la marge (en sautant contre le mur on peut passer
	-- par-dessus ; il est alors ramené dedans par « degager » au lieu de faire tomber le mur)
	local rayon = anneau.Size.Y / 2 + (if enferme then 6 else 0)
	return Vector2.new(ecart.X, ecart.Z).Magnitude <= rayon and ecart.Y > 0 and ecart.Y < (if enferme then 40 else 14)
end
local function dansLeCercle(zone: Zone, joueur: Player): boolean
	return joueur:GetAttribute("Chasse") ~= true -- inscrit à la Chasse : il doit d'abord la quitter
		and dansAnneau(zone.anneau, joueur, zone.mur.Parent ~= nil and table.find(zone.membres, joueur) ~= nil)
end

local function evenement(nom: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end

-- Le cercle dont ce joueur est le premier entré (seul lui a la main), ou nil
local function zoneMenee(joueur: Player): Zone?
	for _, zone in zones do
		if zone.membres[1] == joueur then
			return zone
		end
	end
	return nil
end

evenement("ChoisirMode").OnServerEvent:Connect(function(joueur: Player, nom: unknown)
	local zone = zoneMenee(joueur)
	if zone and Modes.existe(nom) then
		zone.mode = nom :: string
		joueur:SetAttribute("ChoixMode", zone.mode)
	end
end)

evenement("ChoisirJoueurs").OnServerEvent:Connect(function(joueur: Player, n: unknown)
	local zone = zoneMenee(joueur)
	-- NaN, décimales, hors bornes : refusés (math.floor(NaN) ~= NaN)
	if zone and type(n) == "number" and n == math.floor(n) and n >= 1 and n <= MAX then
		zone.taille = n
		joueur:SetAttribute("ChoixJoueurs", n)
	end
end)

-- « Jouer maintenant » : seul le créateur du groupe peut avancer le départ, et seulement s'il est
-- déjà dans un cercle avec un décompte en cours (le départ a lieu au prochain tour de boucle)
evenement("LancerGroupe").OnServerEvent:Connect(function(joueur: Player)
	local zone = zoneMenee(joueur)
	if zone and zone.depart then
		zone.depart = math.min(zone.depart, workspace:GetServerTimeNow())
	end
end)

-- « Non, je reste dans la Chasse » sur un cercle de ménage : retour au point d'apparition du lobby
evenement("RevenirAuSpawn").OnServerEvent:Connect(function(joueur: Player)
	local spawn = lobby and lobby:FindFirstChild("SpawnLobby")
	if joueur:GetAttribute("Chasse") == true and joueur:GetAttribute("DansLeManoir") ~= true
		and joueur.Character and spawn and spawn:IsA("BasePart") then
		joueur.Character:PivotTo(spawn.CFrame + Vector3.yAxis * 4)
	end
end)

-- Au moment où le mur est là : les membres un peu trop au bord sont rentrés, les autres sont mis dehors
local function degager(zone: Zone)
	local rayon = zone.anneau.Size.Y / 2
	for _, joueur in Players:GetPlayers() do
		local personnage = joueur.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		if not (personnage and racine and racine:IsA("BasePart")) or joueur:GetAttribute("Depart") == true then
			continue
		end
		local ecart = racine.Position - zone.anneau.Position
		local aPlat = Vector3.new(ecart.X, 0, ecart.Z)
		local distance = aPlat.Magnitude
		local membre = table.find(zone.membres, joueur) ~= nil
		local voulue: number? = nil
		if membre and distance > rayon - 1.5 then
			voulue = rayon - 2.5
		elseif not membre and distance < rayon + 1.5 then
			voulue = rayon + 3
		end
		if voulue then
			local sens = if distance > 0.1 then aPlat.Unit else Vector3.zAxis
			personnage:PivotTo(personnage:GetPivot() + sens * (voulue - distance))
		end
	end
end

local enRoute: { [Player]: Partie } = {}
Players.PlayerRemoving:Connect(function(joueur)
	enRoute[joueur] = nil
end)

TeleportService.TeleportInitFailed:Connect(function(joueur: Player, _, message: string)
	local partie = enRoute[joueur]
	enRoute[joueur] = nil
	joueur:SetAttribute("Depart", nil)
	if not (RunService:IsStudio() and partie) then
		warn("LobbyZones : départ raté pour " .. joueur.Name .. " : " .. message)
		return
	end
	-- shortcut: le test Studio à plusieurs fenêtres ne sait pas téléporter, le groupe joue dans ce
	-- serveur (un seul manoir pour tous les groupes). Le jeu publié ne passe jamais ici.
	warn("LobbyZones : Studio ne peut pas téléporter, " .. joueur.Name .. " joue dans ce serveur")
	workspace:SetAttribute(Modes.ATTRIBUT, partie.mode)
	if workspace:GetAttribute("TypePartie") == "Chasse" then -- une chasse a eu lieu ici : le ménage est à refaire
		workspace:SetAttribute("TypePartie", nil)
		;(ServerStorage:WaitForChild("ReinitialiserTaches") :: BindableEvent):Fire(joueur)
	end
	joueur:SetAttribute("ChefGroupe", partie.chef)
	joueur:SetAttribute("DansLeManoir", true)
	if joueur.Character then
		placerDansLeManoir(joueur.Character, table.find(partie.membres, joueur.UserId) or 2)
	end
end)

local function envoyer(membres: { Player }, mode: string)
	local partie = DepartGroupe.envoyer(membres, mode)
	for _, joueur in membres do
		enRoute[joueur] = partie
	end
end

-- ===== Cercles rouges : s'inscrire à la Chasse =====
local dansRouge: { [Player]: boolean } = {} -- il faut ressortir du cercle pour s'inscrire de nouveau après avoir quitté
Players.PlayerRemoving:Connect(function(joueur)
	dansRouge[joueur] = nil
end)

local function tenirChasse(maintenant: number)
	local inscrits = 0
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("Chasse") == true then
			inscrits += 1
		end
	end
	for _, joueur in Players:GetPlayers() do
		local dedans = false
		for _, zone in zonesChasse do
			dedans = dedans or dansAnneau(zone.anneau, joueur, false)
		end
		if dedans and not dansRouge[joueur] and joueur:GetAttribute("Chasse") ~= true and inscrits < ReglagesChasse.JOUEURS_MAX then
			joueur:SetAttribute("Chasse", true)
			inscrits += 1
		end
		dansRouge[joueur] = dedans or nil
	end

	local phase, fin = workspace:GetAttribute("ManchePhase"), workspace:GetAttribute("MancheFin")
	local reste = if type(fin) == "number" then math.max(0, math.ceil(fin - maintenant)) else 0
	local etat = if inscrits >= ReglagesChasse.JOUEURS_MAX then "Complet pour l'instant"
		elseif inscrits == 0 then "Entre dans le cercle"
		elseif phase == "chasse" then ("En cours, encore %d:%02d"):format(reste // 60, reste % 60)
		elseif phase == "pause" and reste == 0 then "Ça commence"
		elseif phase == "pause" then ("Début dans %d s"):format(reste)
		else "Il manque un joueur"
	for _, zone in zonesChasse do
		zone.chef.Text = if phase == "chasse" and inscrits > 0 then "Tu joueras à la prochaine" else ""
		zone.joueurs.Text = if inscrits > 1 then inscrits .. " joueurs" elseif inscrits == 1 then "1 joueur" else "Ouvert à tous"
		zone.etat.Text = etat
	end
end

while not serveurDePartie do
	local maintenant = workspace:GetServerTimeNow()
	tenirChasse(maintenant)
	for _, zone in zones do
		local presents = {}
		for _, joueur in Players:GetPlayers() do
			if dansLeCercle(zone, joueur) then
				table.insert(presents, joueur)
			end
		end
		zone.membres = composer(zone.membres, presents, zone.taille)

		if #zone.membres == 0 then
			zone.depart = nil
			zone.mode = Modes.DEFAUT
			zone.taille = MAX
		elseif not zone.depart then
			zone.depart = maintenant + DELAI
		elseif maintenant >= zone.depart then
			envoyer(zone.membres, zone.mode)
			zone.membres = {}
			zone.depart = nil
			zone.mode, zone.taille = Modes.DEFAUT, MAX -- le suivant choisit à son tour
		end

		local complet = #zone.membres >= zone.taille
		zone.mur.Parent = if complet then zone.anneau.Parent else nil
		if complet then
			degager(zone)
		end
		local createur = zone.membres[1]
		zone.chef.Text = if createur then "Groupe de " .. createur.DisplayName else ""

		zone.joueurs.Text = ("%d / %d · %s"):format(#zone.membres, zone.taille, zone.mode)
		zone.etat.Text = if zone.depart
			then (if complet then "Complet · départ dans %d s" else "Départ dans %d s"):format(math.ceil(zone.depart - maintenant))
			else "Entre dans le cercle"
	end

	-- qui a la main sur le mode (le client affiche alors le sélecteur)
	for _, joueur in Players:GetPlayers() do
		local zone = zoneMenee(joueur)
		joueur:SetAttribute("ChoixJoueurs", if zone then zone.taille else nil)
		joueur:SetAttribute("ChoixMode", if zone then zone.mode else nil)
	end
	task.wait(0.1) -- lecture rapide : la cour doit réagir tout de suite, surtout sur téléphone
end
