--!strict
--[[
	Rôle    : commandes de tchat pour TESTER le jeu (« /aide » les liste). Réservées au créateur de la place ; dans
	          Studio, tout le monde. Le serveur vérifie qui parle : pour les autres joueurs, rien ne se passe.
	          Elles passent par les mêmes événements que le jeu (outil donné, tache finie, contact du monstre).
	          Une partie où l'une d'elles a servi (workspace.PartieTest) n'entre pas au classement (Vies.server).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23 (modifié : 2026-12-29, /nuit, /monstre réveille toujours)
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TextChatService = game:GetService("TextChatService")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local Modes = require(Partage:WaitForChild("Modes"))
local Nuits = require(Partage:WaitForChild("Nuits"))
local Definitions = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils"))
local Outils = script.Parent:WaitForChild("Outils")
local evenementsOutils = require(Outils:WaitForChild("EvenementsServeur")).obtenir()
local Nettoyage = require(Outils:WaitForChild("Utilisations"):WaitForChild("Nettoyage"))
local PaiementStudio = require(Outils:WaitForChild("PaiementStudio"))
local Evenements = require(script.Parent:WaitForChild("Evenements")) :: any
local Pilotage = require(script.Parent:WaitForChild("Monstre"):WaitForChild("Pilotage"))

local monstre = workspace:WaitForChild("MonstreRodin")
local racineMonstre = monstre:WaitForChild("HumanoidRootPart") :: BasePart
local balai = Definitions.obtenir(Definitions.Reglages.OUTIL_DE_DEPART) :: any

local PAS_EN_PARTIE = "Lance d'abord la partie (/manoir, puis Commencer)."

local function autorise(joueur: Player): boolean
	return RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and joueur.UserId == game.CreatorId)
end

local function dire(joueur: Player, texte: string)
	Evenements.MessageTchat:FireClient(joueur, texte)
end

-- Son corps, s'il est en partie et libre de bouger ; sinon pourquoi pas
local function corps(joueur: Player): (BasePart?, string)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	if joueur:GetAttribute("EnJeu") ~= true then
		return nil, PAS_EN_PARTIE
	elseif joueur:GetAttribute("EstMonstre") == true then
		return nil, "Reprends d'abord ton corps (/monstre)."
	elseif not (racine and racine:IsA("BasePart") and humanoid and humanoid.Health > 0) or racine.Anchored then
		return nil, "Pas maintenant."
	end
	return racine, ""
end

local function deplacer(joueur: Player, position: Vector3)
	pcall(joueur.RequestStreamAroundAsync, joueur, position, 5) -- le sol d'abord, sinon il tombe à travers
	if joueur.Character then
		joueur.Character:PivotTo(CFrame.new(position))
	end
end

local function attendre(limite: number, condition: () -> boolean): boolean
	local fin = os.clock() + limite
	while not condition() and os.clock() < fin do
		task.wait(0.1)
	end
	return condition()
end

local function finCinematique(): boolean
	local fin = workspace:GetAttribute("CinematiqueFin")
	return type(fin) ~= "number" or workspace:GetServerTimeNow() >= fin
end

-- Nettoie « combien » taches, les plus proches d'abord ; renvoie le nombre fait
local function nettoyer(joueur: Player, combien: number): number
	local ici = if joueur.Character then joueur.Character:GetPivot().Position else Vector3.zero
	local sales = {}
	for _, tache in CollectionService:GetTagged(Definitions.Reglages.TAG_NETTOYABLE) do
		if tache:IsA("PVInstance") and tache:IsDescendantOf(workspace) then
			table.insert(sales, tache)
		end
	end
	table.sort(sales, function(a, b)
		return (a:GetPivot().Position - ici).Magnitude < (b:GetPivot().Position - ici).Magnitude
	end)
	local fait = math.min(combien, #sales)
	for i = 1, fait do
		Nettoyage.finirTache(evenementsOutils, joueur, sales[i], balai)
	end
	return fait
end

-- Tout propre et la clé dans son sac ; renvoie un message seulement si c'est raté
local function donnerCle(joueur: Player): string?
	local racine, raison = corps(joueur)
	if not racine then
		return raison
	elseif joueur:GetAttribute("Cle") == true then
		return nil
	end
	nettoyer(joueur, math.huge)
	-- on laisse la clé apparaître et sa cinématique finir, comme en jeu
	if not attendre(3, function() return workspace:FindFirstChild("CleDuManoir") ~= nil end) then
		return "La clé n'est pas apparue (un équipier l'a déjà ?)."
	end
	attendre(10, finCinematique)
	local cle = workspace:FindFirstChild("CleDuManoir")
	if not cle or joueur:GetAttribute("EnJeu") ~= true then
		return "La clé n'est plus là."
	end
	joueur:SetAttribute("Cle", true) -- Cle.server donne l'outil et ne refait pas apparaître la clé
	cle:Destroy()
	return nil
end

local function sansAccent(texte: string): string
	return (texte:lower():gsub("[éèê]", "e"):gsub("[%s_%-]", ""))
end

type Commande = { nom: string, autre: string?, aide: string, action: (Player, string) -> string? }
local commandes: { Commande } = {
	{ nom = "manoir", aide = "va au manoir sans attendre le lobby", action = function(joueur)
		local spawn = workspace:FindFirstChild("SpawnLocation")
		if joueur:GetAttribute("DansLeManoir") == true or not (spawn and spawn:IsA("BasePart")) then
			return "Tu es déjà au manoir."
		end
		joueur:SetAttribute("DansLeManoir", true)
		deplacer(joueur, spawn.Position + Vector3.yAxis * 4)
		return nil
	end },
	{ nom = "chasse", aide = "lance une partie en mode Chasse (seul : tape /gratuit avant)", action = function(joueur)
		local spawn = workspace:FindFirstChild("SpawnLocation")
		if joueur:GetAttribute("DansLeManoir") == true or not (spawn and spawn:IsA("BasePart")) then
			return "La Chasse se lance depuis le lobby."
		end
		workspace:SetAttribute("JoueursAttendus", 1)
		workspace:SetAttribute("TypePartie", "Chasse")
		joueur:SetAttribute("DansLeManoir", true)
		deplacer(joueur, spawn.Position + Vector3.yAxis * 4)
		return nil
	end },
	{ nom = "monstre", aide = "deviens le monstre, même seul (encore /monstre : reprends ton corps)", action = function(joueur)
		if Pilotage.pilote() == joueur then
			Pilotage.rendre()
			return "Tu as repris ton corps."
		elseif Pilotage.pilote() then
			return "Quelqu'un est déjà le monstre."
		end
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		if monstre:GetAttribute("Present") ~= true then
			dire(joueur, "Le monstre se réveille : tu prends sa place dans quelques secondes.")
			evenementsOutils.donnerOutil:Fire(joueur, balai.id) -- prendre le balai le réveille, comme en jeu
			evenementsOutils.outilDonne:Fire(joueur, balai.id) -- et s'il l'avait déjà, rien n'aurait été donné
		end
		local pret = attendre(25, function()
			return monstre:GetAttribute("Present") == true and monstre:GetAttribute("Etat") ~= "attente" and finCinematique()
		end)
		racine, raison = corps(joueur)
		if not pret or not racine or not Pilotage.prendre(joueur, racineMonstre) then
			return if raison ~= "" then raison else "Impossible pour le moment."
		end
		return "Tu es le monstre jusqu'à la fin de la partie."
	end },
	{ nom = "balai", aide = "prends le balai (réveille le monstre)", action = function(joueur)
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		evenementsOutils.donnerOutil:Fire(joueur, balai.id)
		return "Balai dans ton sac."
	end },
	{ nom = "aspirateur", aide = "prends l'aspirateur sans payer", action = function(joueur)
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		evenementsOutils.donnerOutil:Fire(joueur, "Aspirateur")
		return "Aspirateur dans ton sac."
	end },
	{ nom = "tache", autre = "/tâche", aide = "nettoie la tache la plus proche (/tache 3 : les trois)", action = function(joueur, reste)
		if joueur:GetAttribute("EnJeu") ~= true then
			return PAS_EN_PARTIE
		end
		local n = tonumber(reste)
		return nettoyer(joueur, if n and n == n then math.max(1, math.floor(n)) else 1) .. " tache(s) nettoyée(s)."
	end },
	{ nom = "taches", autre = "/tâches", aide = "nettoie tout : la clé apparaît", action = function(joueur)
		if joueur:GetAttribute("EnJeu") ~= true then
			return PAS_EN_PARTIE
		end
		return nettoyer(joueur, math.huge) .. " tache(s) nettoyée(s)."
	end },
	{ nom = "salir", aide = "remet toutes les taches", action = function(joueur)
		(ServerStorage:WaitForChild("ReinitialiserTaches") :: BindableEvent):Fire(joueur)
		return "Le manoir est de nouveau sale."
	end },
	{ nom = "cle", autre = "/clé", aide = "nettoie tout et te donne la clé", action = function(joueur)
		return donnerCle(joueur) or "Clé dans ton sac."
	end },
	{ nom = "victoire", aide = "te met devant la porte, clé en main : il reste à l'ouvrir", action = function(joueur)
		local rate = donnerCle(joueur)
		local porte = workspace:GetAttribute("PositionPorte")
		local spawn = workspace:FindFirstChild("SpawnLocation")
		if rate then
			return rate
		elseif typeof(porte) ~= "Vector3" or not (spawn and spawn:IsA("BasePart")) then
			return "Porte introuvable."
		end
		local vers = (spawn.Position - porte) * Vector3.new(1, 0, 1)
		deplacer(joueur, Vector3.new(porte.X, spawn.Position.Y + 4, porte.Z) + vers.Unit * 6)
		local sac = joueur:FindFirstChildOfClass("Backpack")
		local perso = joueur.Character
		local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
		attendre(2, function() return sac ~= nil and sac:FindFirstChild("CleManoir") ~= nil end)
		local outil = sac and sac:FindFirstChild("CleManoir")
		if humanoid and outil and outil:IsA("Tool") then
			humanoid:EquipTool(outil)
		end
		return "Ouvre la porte pour gagner."
	end },
	{ nom = "vies", aide = "règle tes vies (/vies 1 à 3)", action = function(joueur, reste)
		local n = tonumber(reste) or Reglages.VIES_DEPART
		n = if n == n then math.clamp(math.floor(n), 1, Reglages.VIES_DEPART) else Reglages.VIES_DEPART
		joueur:SetAttribute("Vies", n)
		return n .. " vie(s)."
	end },
	{ nom = "attrape", aide = "le monstre t'attrape : screamer (avec /vies 1 avant : écran de fin)", action = function(joueur)
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		joueur:SetAttribute("Invulnerable", false);
		(ReplicatedStorage:WaitForChild("MonstreContact") :: BindableEvent):Fire(joueur)
		return nil
	end },
	{ nom = "invincible", aide = "le monstre t'ignore (encore /invincible : il te revoit)", action = function(joueur)
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		local actif = joueur:GetAttribute("Invulnerable") ~= true
		joueur:SetAttribute("Invulnerable", actif)
		return if actif then "Invincible. Pour prendre la clé : /cle." else "Le monstre te voit de nouveau."
	end },
	{ nom = "bruit", aide = "attire le monstre vers toi", action = function(joueur)
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		evenementsOutils.bruitMonstre:Fire(racine.Position, 500, joueur)
		return "Il t'a entendu."
	end },
	{ nom = "mode", aide = "change la difficulté (/mode facile, normal ou difficile)", action = function(_, reste)
		for _, nom in Modes.ORDRE do
			if nom:lower() == reste:lower() then
				workspace:SetAttribute(Modes.ATTRIBUT, nom)
				return "Mode " .. nom .. "."
			end
		end
		return "Écris /mode facile, /mode normal ou /mode difficile."
	end },
	{ nom = "nuit", aide = "impose la nuit (/nuit calme, orage, panne ou poussiere)", action = function(_, reste)
		for _, nom in Nuits.ORDRE do
			if sansAccent(nom) == sansAccent(reste) then
				workspace:SetAttribute("NuitForcee", nom) -- Nuit.server l'applique aussitôt
				return "Nuit " .. nom .. "."
			end
		end
		return "Écris /nuit calme, orage, panne ou poussiere."
	end },
	{ nom = "aller", aide = "va dans une pièce (/aller seul : la liste)", action = function(joueur, reste)
		local noms = {}
		local cherche = sansAccent(reste)
		local cible: BasePart? = nil
		for _, point in workspace:WaitForChild("PointsPatrouille"):GetChildren() do
			table.insert(noms, point.Name)
			if cherche ~= "" and point:IsA("BasePart") and sansAccent(point.Name):find(cherche, 1, true) then
				cible = cible or point
			end
		end
		if not cible then
			table.sort(noms)
			return "Pièces : " .. table.concat(noms, ", ")
		end
		local racine, raison = corps(joueur)
		if not racine then
			return raison
		end
		deplacer(joueur, cible.Position + Vector3.yAxis * 4)
		return cible.Name
	end },
	{ nom = "gratuit", aide = "Studio seulement : les boutons d'achat marchent sans payer (encore : arrêt)", action = function()
		if not RunService:IsStudio() then
			return "Seulement dans Studio."
		end
		local actif = not PaiementStudio.estActif()
		ServerScriptService:SetAttribute(PaiementStudio.ATTRIBUT, actif)
		return if actif then "Achats gratuits : essaie B et T." else "Achats normaux."
	end },
}
table.insert(commandes, 1, { nom = "aide", aide = "cette liste", action = function()
	local lignes = {}
	for _, c in commandes do
		table.insert(lignes, ("/%s : %s"):format(c.nom, c.aide))
	end
	return table.concat(lignes, "\n")
end })

local enCours: { [Player]: boolean } = {}
Players.PlayerRemoving:Connect(function(joueur)
	enCours[joueur] = nil
end)

local dossier = Instance.new("Folder")
dossier.Name = "CommandesTest"
for _, c in commandes do
	local commande = Instance.new("TextChatCommand")
	commande.Name = c.nom
	commande.PrimaryAlias = "/" .. c.nom
	commande.SecondaryAlias = c.autre or ""
	commande.AutocompleteVisible = RunService:IsStudio() -- en ligne, les joueurs ne les voient pas proposées
	commande.Triggered:Connect(function(source: TextSource, texte: string)
		local joueur = Players:GetPlayerByUserId(source.UserId)
		if not joueur or not autorise(joueur) then
			return
		elseif enCours[joueur] then
			dire(joueur, "Une commande est déjà en cours.")
			return
		end
		enCours[joueur] = true
		if c.nom ~= "aide" then
			workspace:SetAttribute("PartieTest", true)
		end
		local ok, reponse = pcall(c.action, joueur, texte:match("^%S+%s+(.-)%s*$") or "")
		enCours[joueur] = nil
		if not ok then
			warn("CommandesTest : /" .. c.nom .. " : " .. tostring(reponse))
			dire(joueur, "Erreur, voir la Sortie.")
		elseif reponse then
			dire(joueur, reponse)
		end
	end)
	commande.Parent = dossier
end
dossier.Parent = TextChatService
