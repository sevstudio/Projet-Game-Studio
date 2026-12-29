--[[
	Rôle    : IA du monstre du jeu 1 (horreur), machine à états côté serveur.
	          attente   : absent (rangé sous sa chambre, ancré, attribut Present = false) tant qu'aucun joueur EnJeu n'a
	                      reçu d'outil de ménage (balai ou aspirateur) ni nettoyé de tache ; à ce moment le serveur le
	                      remet dans la chambre 1 (Present = true), puis il part DELAI_DEPART secondes plus tard. Un joueur
	                      qui entre avec son outil déjà acheté le réveille DELAI_OUTIL_DEJA_POSSEDE s après. Une seule fois.
	          patrouille: va de point en point (rez-de-chaussée et étage), évite les derniers visités
	          soupcon   : il a entrevu quelqu'un : il s'arrête, fixe l'endroit, la tête penchée ;
	                      si le joueur reste visible -> alerte, s'il se cache -> il va voir (enquete)
	          ecoute    : il vient d'entendre un bruit : il s'arrête, la tête tournée vers lui (le client l'anime
	                      comme « soupcon »), puis il va voir (enquete). Durée selon le STADE du bruit et sa
	                      distance (nettoyage : 0,3 à 0,5 s ; marche : 1,2 à 2 s, voir Reglages). Un bruit
	                      plus fort pendant l'écoute raccourcit l'attente. Le joueur qui fait le bruit est
	                      averti (attribut MonstreAttire sur son Player, affiché par Taches/AvertissementBruit).
	          enquete   : va vers un bruit (marche, ramassage, course, nettoyage) à la vitesse de son stade,
	                      ou vers ce qu'il a entrevu ; un bruit plus faible ailleurs ne le détourne pas
	          alerte    : il vient de repérer un joueur, se fige et se tourne vers lui
	                      (laisse au joueur une fraction de seconde pour réagir)
	          poursuite : court vers le joueur tant qu'il le voit ; sinon vers sa position estimée,
	                      et suit les bruits qu'il fait en fuyant (il ne connaît pas sa position en direct)
	          recherche : regarde autour, fouille les points proches dans la direction de fuite, repatrouille
	          fouille   : devant une armoire où quelqu'un se cache (Cachettes.server), il ouvre les portes
	          joueur    : un joueur le dirige (Monstre/Pilotage, achat « Devenir le monstre ») : l'IA est en pause,
	                      le serveur applique sa direction ; sa vue continue pour prévenir ceux qu'il voit
	          attaque   : il a attrapé un joueur : courte attaque, puis il le lâche et s'éloigne
	          Sens : Monstre/Perception. Chemin : Monstre/Deplacement. Chiffres : Monstre/Reglages
	          (modifiables par attributs sur Workspace.MonstreRodin, ex. DELAI_DEPART, DEBUG).
	          Modes (Shared/Modes) : en Normal et Difficile, un bruit de tâche hors de sa portée est un « appel »
	          (il écoute tempsReaction puis y va en marchant) ; en Difficile il patrouille autour d'un joueur.
	          Rythme (Ménage) : en patrouille, s'il n'est passé près d'aucun joueur depuis Modes.delaiPassage s, son
	          prochain but est un point de la zone d'un joueur, à PASSAGE_BUT_MIN..MAX studs (jamais sa position).
	          Prise : hors poursuite engagée ou fouille, un contact passe d'abord par « alerte »
	          (DELAI_REACTION_CONTACT s sans prise). Attribut CauseReperage du Player : pourquoi il l'a repéré.
	          Émet MonstreContact (BindableEvent, ReplicatedStorage) au contact : Vies.server retire une vie.
	          Écoute MonstreBruit (BindableEvent, ServerStorage) : MonstreBruit:Fire(position, portee, joueur?, stade?, cause?, attenuation?).
	          attenuation (0 à 1) réduit aussi l'écoute lointaine (rayonEcouteTache x attenuation) ; sous
	          ATTENUATION_SANS_APPEL (Doucement, tonnerre), pas d'appel lointain du tout, même en Difficile.
	          Server/Bruit en émet pour les pas et les actions (avec le stade) ; tout nettoyage en émet un
	          (Outils/Utilisations/Nettoyage, sans stade = stade max). Validation et portées : Monstre/ReactionBruit.
	          Il va voir avec l'imprécision de Perception.entendre. Le client ne peut pas en envoyer.
	          Attributs lus par le client : Present (false tant qu'il est rangé), Etat, Allure, CibleId (UserId poursuivi, 0 sinon),
	          Regard (Vector3 que la tête fixe, absent sinon).
	          À l'apparition : workspace.CinematiqueFin (figé DUREE_CINEMATIQUE_MONSTRE s) et MonstreApparu (position de la
	          tête, regard) aux joueurs en jeu : cinématique « le monstre est là » (client/CinematiqueMonstre).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-18 (refonte en modules : 2026-11-24 ; écoute et bruits de nettoyage, apparition au balai,
	          réaction par stade de bruit : 2026-11-25 ; envoi de MonstreVuJoueur à l'entrée en alerte : modifié : 2026-11-28 ;
	          réveil à tout outil de ménage, rythme garanti, alerte avant toute prise, CauseReperage : modifié : 2026-12-29)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local dossierModules = script.Parent:WaitForChild("Monstre")
local Reglages = require(dossierModules:WaitForChild("Reglages"))
local Terrain = require(dossierModules:WaitForChild("Terrain"))
local Perception = require(dossierModules:WaitForChild("Perception"))
local Deplacement = require(dossierModules:WaitForChild("Deplacement"))
local ReactionBruit = require(dossierModules:WaitForChild("ReactionBruit"))
local Pilotage = require(dossierModules:WaitForChild("Pilotage"))
local Endurance = require(script.Parent:WaitForChild("Sprint"):WaitForChild("Endurance"))
local Partage = ReplicatedStorage:WaitForChild("Shared")
-- nom de l'attribut d'avertissement du joueur : partagé avec le client (Taches/AvertissementBruit)
local ATTRIBUT_AVERTISSEMENT = require(Partage:WaitForChild("Taches"):WaitForChild("ReglagesTaches")).ATTRIBUT_AVERTISSEMENT
-- nombre de stades de bruit : le même que celui calculé par Server/Bruit et affiché par Client/Bruit
local STADE_MAX = require(Partage:WaitForChild("Bruit"):WaitForChild("ReglagesBruit")).STADE_MAX

-- mode de difficulté du manoir (Facile ne change rien au monstre)
local Modes = require(Partage:WaitForChild("Modes"))
local Cachettes = require(Partage:WaitForChild("Cachettes"))
local OUTILS = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils")).Definitions
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))

-- RemoteEvents serveur -> client (MonstreVuJoueur : le client joue le cri et la secousse de détection)
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local ReglagesPartages = require(Partage:WaitForChild("Reglages"))
local ReglagesSprint = require(Partage:WaitForChild("Sprint"):WaitForChild("ReglagesSprint"))

local monstre = workspace:WaitForChild("MonstreRodin")
local humanoid = monstre:FindFirstChildOfClass("Humanoid")
local racine = monstre:FindFirstChild("HumanoidRootPart")
assert(humanoid and racine, "MonstreRodin doit avoir un Humanoid et un HumanoidRootPart")
monstre.PrimaryPart = racine

local R = Reglages.charger(monstre)

-- Absent au début : rangé sous sa chambre et ancré (donc immobile, hors de vue, sans collision avec les joueurs).
-- Le modèle reste dans Workspace : AnimationMonstre et les autres scripts le retrouvent toujours, avec ses Motor6D.
local pivotChambre = monstre:GetPivot()
local ancrageOrigine = racine.Anchored
local ancrageAvantPause: boolean? = nil -- cinématique : ancrage à remettre à la fin (nil = pas en pause)
local apparu = false
local debutApparition = 0
racine.Anchored = true
racine.AssemblyLinearVelocity = Vector3.zero
monstre:PivotTo(pivotChambre - Vector3.new(0, R.PROFONDEUR_CACHE, 0))
monstre:SetAttribute("Present", false)

local tete = monstre:FindFirstChild("Tete") or monstre:FindFirstChild("Crane") or monstre:FindFirstChild("Head")
if tete and not tete:IsA("BasePart") then
	tete = nil
end

-- Un monstre ne s'assoit pas sur les chaises du manoir et ne trébuche pas
for _, etatHumanoid in { Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll } do
	humanoid:SetStateEnabled(etatHumanoid, false)
end

-- Le serveur décide de ses déplacements. Re-vérifié régulièrement : la propriété réseau
-- peut repasser automatiquement à un client proche (et SetNetworkOwner échoue si la racine est ancrée).
local function garderProprieteServeur()
	pcall(function()
		if racine:GetNetworkOwner() ~= nil then
			racine:SetNetworkOwner(nil)
		end
	end)
end
pcall(function()
	racine:SetNetworkOwner(nil)
end)
task.spawn(function()
	while monstre.Parent do
		task.wait(2)
		garderProprieteServeur()
	end
end)

-- Points de patrouille : les pièces du dossier Workspace.PointsPatrouille.
-- Si le dossier est vide ou absent, le monstre reste sur place.
local POINTS = {}
local dossierPoints = workspace:FindFirstChild("PointsPatrouille")
if dossierPoints then
	for _, p in dossierPoints:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(POINTS, p.Position)
		end
	end
end
if #POINTS == 0 then
	warn("MonstreIA : aucun point dans Workspace.PointsPatrouille, le monstre ne patrouille pas")
	POINTS = { racine.Position }
end

-- Ce que ses rayons ignorent : lui-même et les repères invisibles
local exclus = { monstre }
if dossierPoints then table.insert(exclus, dossierPoints) end
local repereBas, repereHaut = workspace:FindFirstChild("EscalierBas"), workspace:FindFirstChild("EscalierHaut")
if repereBas then table.insert(exclus, repereBas) end
if repereHaut then table.insert(exclus, repereHaut) end

local terrain = Terrain.nouveau(exclus)
local reaction = ReactionBruit.nouveau(R, STADE_MAX)
local perception = Perception.nouveau({
	reglages = R, racine = racine, tete = tete, terrain = terrain, exclusVue = exclus, reaction = reaction,
})
local deplacement = Deplacement.nouveau({
	reglages = R, humanoid = humanoid, racine = racine, terrain = terrain,
})
local memoire = perception.memoire

-- Événements (trouver ou créer, sans attente entre les deux : même motif que EvenementsServeur)
local contact = ReplicatedStorage:FindFirstChild("MonstreContact")
if not contact then
	contact = Instance.new("BindableEvent")
	contact.Name = "MonstreContact"
	contact.Parent = ReplicatedStorage
end
-- BindableEvent dans ServerStorage : le client ne peut ni le voir ni le déclencher
local evenementBruit = ServerStorage:FindFirstChild("MonstreBruit")
if not evenementBruit then
	evenementBruit = Instance.new("BindableEvent")
	evenementBruit.Name = "MonstreBruit"
	evenementBruit.Parent = ServerStorage
end

local etat = nil -- défini par changerEtat
local dernierPassage = os.clock() -- dernière fois qu'il était près d'un joueur (rythme garanti)

-- Apparition : le serveur le remet dans sa chambre. Le délai de départ compte à partir d'ici.
local function apparaitre()
	if apparu then
		return
	end
	apparu = true
	monstre:PivotTo(pivotChambre)
	racine.AssemblyLinearVelocity = Vector3.zero
	if ancrageAvantPause ~= nil then
		ancrageAvantPause = ancrageOrigine -- pendant une cinématique : libéré à la fin de la pause
	else
		racine.Anchored = ancrageOrigine
	end
	pcall(function()
		racine:SetNetworkOwner(nil)
	end)
	debutApparition = os.clock()
	dernierPassage = debutApparition + R.DELAI_DEPART
	monstre:SetAttribute("Present", true)
	-- Cinématique « le monstre est là » (client/CinematiqueMonstre) : figé, personne n'est attrapé (enPause)
	local fin = workspace:GetServerTimeNow() + ReglagesPartages.DUREE_CINEMATIQUE_MONSTRE
	local actuelle = workspace:GetAttribute("CinematiqueFin")
	workspace:SetAttribute("CinematiqueFin", if type(actuelle) == "number" then math.max(actuelle, fin) else fin)
	local tete = monstre:FindFirstChild("Tete")
	local position = if tete and tete:IsA("BasePart") then tete.Position else racine.Position + Vector3.new(0, 4, 0)
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("EnJeu") == true then
			Evenements.MonstreApparu:FireClient(j, position, monstre:GetPivot().LookVector)
		end
	end
	if R.DEBUG then
		print(("[Monstre] %.2f  apparition dans la chambre"):format(debutApparition))
	end
end

-- Réveil : BindableEvent de ServerStorage, seul le serveur les déclenche. Un outil acheté est redonné dès le
-- lobby : il ne compte qu'une fois le joueur EnJeu.
local evenementsOutils = EvenementsServeur.obtenir()
local function reveiller(joueur)
	if typeof(joueur) == "Instance" and joueur:IsA("Player") and joueur:GetAttribute("EnJeu") == true then
		apparaitre()
	end
end
evenementsOutils.outilDonne.Event:Connect(reveiller)
evenementsOutils.termine.Event:Connect(reveiller) -- première tache nettoyée

-- CauseReperage (lu par l'interface pour expliquer la mort) et dernier bruit de chacun
local ATTRIBUT_CAUSE = "CauseReperage"
local bruitDe = {} -- [joueur] = { cause, instant }

local function marquerCause(joueur)
	local b = bruitDe[joueur]
	local r = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	local cause = if b and os.clock() - b.instant < R.MEMOIRE_CAUSE then b.cause
		elseif r and (r.Position - racine.Position).Magnitude < R.PORTEE_PROXIMITE * Modes.courant().vue then "proximite"
		else "vue"
	joueur:SetAttribute(ATTRIBUT_CAUSE, cause)
end

-- Outil déjà en main au départ (aspirateur acheté, ou donné avant d'entrer) : aucun « OutilDonne » ne viendra
local function suivre(joueur)
	local function entre()
		if joueur:GetAttribute("EnJeu") ~= true then
			return
		end
		for id in OUTILS do
			if joueur:GetAttribute("Possede" .. id) == true then
				task.delay(R.DELAI_OUTIL_DEJA_POSSEDE, reveiller, joueur)
				return
			end
		end
	end
	joueur:GetAttributeChangedSignal("EnJeu"):Connect(entre)
	joueur:GetAttributeChangedSignal("DebutPartie"):Connect(function() -- partie recommencée
		joueur:SetAttribute(ATTRIBUT_CAUSE, nil)
		bruitDe[joueur] = nil
	end)
	entre()
end
Players.PlayerAdded:Connect(suivre)
for _, joueur in Players:GetPlayers() do
	task.spawn(suivre, joueur)
end
workspace:GetAttributeChangedSignal("ManchePhase"):Connect(function()
	if workspace:GetAttribute("ManchePhase") == "chasse" then
		for _, joueur in Players:GetPlayers() do
			joueur:SetAttribute(ATTRIBUT_CAUSE, nil)
		end
	end
end)

local dernierAppel = -math.huge -- dernier bruit de nettoyage entendu de loin (Modes : delaiAppels)
evenementBruit.Event:Connect(function(position, portee, source, stade, cause, attenuation)
	if etat == "attente" or etat == "joueur" then
		return
	end
	-- validation, stade et portée d'écoute : ReactionBruit (source gardée seulement si c'est un vrai joueur présent)
	local bruit = reaction.normaliser(position, portee, source, stade, attenuation)
	if not bruit or (bruit.source and bruit.source:GetAttribute("EnJeu") ~= true) then
		return -- invalide, ou fait par un joueur encore dans la cour ou le tutoriel
	end
	local mode = Modes.courant()
	local appelPermis = bruit.nettoyage and os.clock() - dernierAppel >= mode.delaiAppels
	local a = if type(attenuation) == "number" and attenuation >= 0 then math.min(attenuation, 1) else 1
	local rayonAppel = if appelPermis and a >= R.ATTENUATION_SANS_APPEL then mode.rayonEcouteTache * a else 0
	local entendu = perception.entendre(bruit.position, bruit.portee, bruit.source, bruit.stade, rayonAppel)
	if entendu and bruit.source then
		bruitDe[bruit.source] = {
			cause = if cause == "armoire" then "armoire" elseif bruit.nettoyage then "bruit_menage"
				elseif bruit.stade == 3 then "bruit_course" else "bruit_autre",
			instant = os.clock(),
		}
	end
	if entendu and memoire.bruit.appel then
		dernierAppel = os.clock()
	end
	if R.DEBUG then
		print(("[Monstre] %.2f  bruit stade %d (portée %.0f) : %s"):format(
			os.clock(), bruit.stade, bruit.portee, entendu and "entendu" or "trop loin"))
	end
end)

-- Attributs lus par le client : envoyés seulement quand ils changent
local function definirAttribut(nom, valeur)
	if monstre:GetAttribute(nom) ~= valeur then
		monstre:SetAttribute(nom, valeur)
	end
end

local function racineDe(joueur)
	local perso = joueur and joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart")
end

-- Avertissement du joueur dont le bruit attire le monstre (états ecoute et enquete) :
-- un attribut booléen sur son Player, répliqué au client qui l'affiche (pas de RemoteEvent).
-- Un seul joueur à la fois : celui du dernier bruit entendu.
local joueurPrevenu = nil
local function prevenir(joueur)
	if joueur == joueurPrevenu then
		return
	end
	if joueurPrevenu and joueurPrevenu.Parent then
		joueurPrevenu:SetAttribute(ATTRIBUT_AVERTISSEMENT, nil)
	end
	joueurPrevenu = joueur
	if joueur then
		joueur:SetAttribute(ATTRIBUT_AVERTISSEMENT, true)
	end
end

---------------------------------------------------------------------------
-- Contact : vérifié en parallèle, plus souvent que la décision
---------------------------------------------------------------------------

local dernierContact = {}
local contactsEnAttente = {} -- joueurs attrapés, traités par la machine à états
local aPrevenir = nil      -- touché hors poursuite : il passe d'abord par « alerte »
local finReaction = -math.huge -- avant cette heure (os.clock), personne n'est pris en poursuite
local finFouille = -math.huge
local alerteContact = false

-- Cinématique en cours (workspace.CinematiqueFin, posé par Cle.server) : le monstre est figé et n'attrape personne
local function enPause(): boolean
	local fin = workspace:GetAttribute("CinematiqueFin")
	return type(fin) == "number" and workspace:GetServerTimeNow() < fin
end

task.spawn(function()
	while true do
		if etat ~= "attente" and etat ~= "attaque" and not enPause() then
			local maintenant = os.clock()
			for _, joueur in Players:GetPlayers() do
				local perso = joueur.Character
				local r = perso and perso:FindFirstChild("HumanoidRootPart")
				local h = perso and perso:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 and not perception.estIgnore(joueur, maintenant) then
					local ecart = r.Position - racine.Position
					-- distance à plat : sauter au dessus de lui ne permet pas d'esquiver
					if Vector3.new(ecart.X, 0, ecart.Z).Magnitude < R.PORTEE_CONTACT and math.abs(ecart.Y) < R.HAUTEUR_CONTACT then
						local arrache = etat == "fouille" or maintenant - finFouille < 1
						local engage = arrache or etat == "joueur" or (etat == "poursuite" and maintenant >= finReaction)
						if not engage then
							if etat ~= "alerte" and maintenant >= finReaction then
								aPrevenir = { joueur = joueur, position = r.Position }
							end
						elseif not dernierContact[joueur] or maintenant - dernierContact[joueur] > R.DELAI_CONTACT then
							dernierContact[joueur] = maintenant
							dernierPassage = maintenant
							-- l'armoire a déjà posé sa cause (Cachettes.server)
							if not arrache and (etat == "joueur" or joueur ~= memoire.cible or joueur:GetAttribute(ATTRIBUT_CAUSE) == nil) then
								marquerCause(joueur)
							end
							-- répit posé tout de suite : pas de second contact avant que la décision passe
							perception.ignorer(joueur, maintenant + R.REPIT_APRES_CONTACT)
							table.insert(contactsEnAttente, { joueur = joueur, position = r.Position })
							contact:Fire(joueur)
						end
					end
				end
			end
		end
		task.wait(R.PERIODE_CONTACT)
	end
end)

Players.PlayerRemoving:Connect(function(joueur)
	perception.oublier(joueur)
	dernierContact[joueur] = nil
	bruitDe[joueur] = nil
	if joueur == joueurPrevenu then
		joueurPrevenu = nil
	end
end)

---------------------------------------------------------------------------
-- Machine à états
---------------------------------------------------------------------------

-- calme : bruits et soupçons peuvent l'interrompre. chasse : il est sur un joueur.
-- publie : nom d'état envoyé au client à la place du vrai (le client anime « soupcon » : figé, tête penchée).
local ETATS = {
	attente    = { vitesse = 0,                    allure = "repos" },
	patrouille = { vitesse = R.VITESSE_PATROUILLE, allure = "marche", calme = true },
	soupcon    = { vitesse = 0,                    allure = "repos" },
	ecoute     = { vitesse = 0,                    allure = "repos", calme = true, publie = "soupcon" },
	enquete    = { vitesse = R.VITESSE_ENQUETE,    allure = "marche", calme = true },
	alerte     = { vitesse = 0,                    allure = "course", chasse = true },
	poursuite  = { vitesse = R.VITESSE_POURSUITE,  allure = "course", chasse = true },
	recherche  = { vitesse = R.VITESSE_RECHERCHE,  allure = "marche", calme = true },
	attaque    = { vitesse = 0,                    allure = "course", chasse = true },
	fouille    = { vitesse = 0,                    allure = "repos", publie = "soupcon" }, -- il ouvre une armoire (Cachettes.server)
	joueur     = { vitesse = 0,                    allure = "marche", chasse = true, publie = "patrouille" },
}

local debutEtat = 0
local regard = nil            -- point que la tête fixe (attribut Regard)

-- données des états
local butPatrouille, cheminPret = nil, false
local visites = {}            -- derniers points de patrouille visités
local loinDe = nil            -- après une prise : patrouiller loin de cette position
-- stade : stade du bruit suivi (0 pour une silhouette entrevue) ; instant : dernière fois qu'il l'a entendu
local enquete = { estime = nil, brut = nil, essaiBrut = false, stade = 0, instant = -math.huge, appel = false }
local ecoute = { estime = nil, brut = nil, source = nil, duree = 0, stade = 0, appel = false } -- bruit entendu, avant d'aller voir
local dernierBruitSuivi = { brut = nil, instant = -math.huge } -- dernier endroit où il est allé voir (bruit ou silhouette)
local finSoupcon = -math.huge
local perduDepuis = nil       -- poursuite : moment où il a perdu le joueur de vue
local piste = nil             -- poursuite : meilleure idée de là où est le joueur
local dernierCalcul = 0
local recherche = { buts = {}, index = 0, phase = "regard", debutPhase = 0, lacetBase = 0 }
local attaque = { position = nil }
local pilotage = { endurance = Endurance.nouvelEtat(), dernier = 0, finGriffe = 0, dernierCri = -math.huge }

-- Seul endroit où la vitesse est écrite : le mode la multiplie
local function avancerA(vitesse)
	humanoid.WalkSpeed = vitesse * Modes.courant().vitesse
end

-- Seul endroit où l'état change : sortie commune, puis entrée du nouvel état.
-- Les entrées ne rappellent jamais changerEtat (pas de ré-entrée).
local function changerEtat(nouveau)
	if nouveau == etat then
		return
	end
	if R.DEBUG then
		print(("[Monstre] %.2f  %s -> %s"):format(os.clock(), tostring(etat), nouveau))
	end
	if etat == "soupcon" then
		finSoupcon = os.clock()
	end
	if etat == "fouille" then
		finFouille = os.clock()
	end
	deplacement.repartir()
	deplacement.vider()
	cheminPret = false
	regard = nil
	etat = nouveau
	debutEtat = os.clock()

	-- le joueur n'est averti que tant que le monstre vient à cause de son bruit (ecoute, puis enquete)
	if nouveau ~= "ecoute" and nouveau ~= "enquete" then
		prevenir(nil)
	end

	local def = ETATS[nouveau]
	avancerA(def.vitesse)
	definirAttribut("Allure", def.allure)
	definirAttribut("Etat", def.publie or nouveau)

	-- une seule fois par poursuite : la reprise directe en « poursuite » ne passe pas par « alerte »
	if nouveau == "alerte" then
		alerteContact = false
		finReaction = os.clock() + R.DELAI_REACTION_CONTACT
	end
	if nouveau == "patrouille" then -- il a perdu tout le monde pour de bon (un joueur attrapé garde sa cause)
		for _, j in Players:GetPlayers() do
			if j:GetAttribute("Invulnerable") ~= true then
				j:SetAttribute(ATTRIBUT_CAUSE, nil)
			end
		end
	end
	if nouveau == "alerte" and memoire.cible then
		marquerCause(memoire.cible)
		Evenements.MonstreVuJoueur:FireClient(memoire.cible)
		for _, autre in game:GetService("Players"):GetPlayers() do
			if autre ~= memoire.cible then
				Evenements.CriLointain:FireClient(autre, "CRI_DETECTION")
			end
		end
	end

	if nouveau == "attente" or nouveau == "alerte" or nouveau == "soupcon" or nouveau == "ecoute" or nouveau == "attaque" or nouveau == "joueur" or nouveau == "fouille" then
		deplacement.arreter()
	elseif nouveau == "patrouille" then
		butPatrouille = nil
		memoire.cible = nil
	elseif nouveau == "poursuite" then
		perduDepuis = nil
		piste = nil
		dernierCalcul = 0
	end
end

-- Vitesse d'enquête : celle du stade du bruit (plus il est fort, plus il se presse), ou la vitesse
-- normale pour une silhouette entrevue (stade 0)
local function vitesseEnquete(stade)
	if stade and stade >= 1 then
		return reaction.vitesseEnquete(stade)
	end
	return R.VITESSE_ENQUETE
end

-- Va voir un endroit (bruit ou silhouette entrevue). source : le joueur dont le bruit l'attire (ou nil).
-- stade : stade du bruit (nil ou 0 pour une silhouette).
local function commencerEnquete(estime, brut, source, stade, appel)
	changerEtat("enquete")
	enquete.appel = appel == true
	enquete.estime, enquete.brut, enquete.essaiBrut = estime, brut, false
	enquete.stade, enquete.instant = stade or 0, os.clock()
	-- un appel (bruit de tâche hors de sa portée) : il y va en marchant
	avancerA(if appel then Modes.courant().vitesseAppel else vitesseEnquete(stade))
	dernierBruitSuivi.brut, dernierBruitSuivi.instant = brut, os.clock()
	cheminPret = false
	prevenir(source)
end

-- Vient d'entendre un bruit : il s'arrête un instant, la tête tournée vers lui, avant d'aller voir.
-- Plus le bruit est fort (stade) et proche, plus il réagit vite (ReactionBruit.dureeEcoute).
-- C'est le temps de réaction laissé au joueur : il voit sa tête tourner et reçoit l'avertissement.
local function commencerEcoute(bruit)
	changerEtat("ecoute")
	ecoute.estime, ecoute.brut, ecoute.source, ecoute.stade = bruit.estime, bruit.brut, bruit.source, bruit.stade
	ecoute.appel = bruit.appel
	ecoute.duree = if bruit.appel then Modes.courant().tempsReaction else reaction.dureeEcoute(bruit.stade, bruit.intensite)
	prevenir(bruit.source)
end

-- Pendant l'écoute : un bruit au moins aussi fort remplace le précédent (le plus récent est le mieux
-- situé). S'il est plus fort, l'attente raccourcit (sans jamais s'allonger).
local function reecouter(bruit, dansEtat)
	if bruit.appel and not ecoute.appel then
		return -- un appel lointain ne détourne pas d'un bruit proche
	end
	local procheApresAppel = ecoute.appel and not bruit.appel -- un bruit proche passe avant, même plus faible
	if bruit.stade < ecoute.stade and not procheApresAppel then
		return -- plus faible : il reste tourné vers le gros bruit
	end
	if bruit.stade > ecoute.stade or procheApresAppel then
		ecoute.appel = bruit.appel
		ecoute.duree = math.min(ecoute.duree, dansEtat + reaction.dureeEcoute(bruit.stade, bruit.intensite))
	end
	ecoute.estime, ecoute.brut, ecoute.source, ecoute.stade = bruit.estime, bruit.brut, bruit.source, bruit.stade
	prevenir(bruit.source)
end

-- Pendant l'enquête. Même endroit (le balai refait du bruit toutes les 1,2 s) : il continue, et se
-- presse si le bruit est devenu plus fort. Autre endroit : il change de but sans s'arrêter, sauf si le
-- nouveau bruit est plus faible que celui qu'il suit encore (le nettoyage l'attire plus que des pas).
-- Renvoie true si l'enquête a été relancée vers un autre endroit.
local function reorienterEnquete(bruit, maintenant)
	local memeEndroit = (bruit.brut - enquete.brut).Magnitude <= R.ECART_NOUVEAU_BRUIT
	if memeEndroit then
		enquete.instant = maintenant
		if bruit.stade > enquete.stade then
			enquete.stade, enquete.appel = bruit.stade, false
			avancerA(vitesseEnquete(bruit.stade))
		end
		return false
	end
	local suitEncore = enquete.stade > 0 and maintenant - enquete.instant < R.DUREE_VIE_BRUIT
	-- un appel lointain ne détourne ni d'un bruit encore frais ni d'une silhouette entrevue (stade 0) ;
	-- un bruit proche détourne toujours d'un appel
	if (bruit.appel and (suitEncore or enquete.stade == 0)) or (suitEncore and bruit.stade < enquete.stade and not enquete.appel) then
		return false
	end
	commencerEnquete(bruit.estime, bruit.brut, bruit.source, bruit.stade, bruit.appel)
	return true
end

-- Recherche autour d'un endroit : regarder autour, puis fouiller les 2 points de patrouille
-- les plus proches de l'endroit où le joueur allait (centre + direction de fuite)
local function commencerRecherche(centre, directionFuite)
	changerEtat("recherche")
	local vise = centre
	local fuite = directionFuite and Vector3.new(directionFuite.X, 0, directionFuite.Z)
	if fuite and fuite.Magnitude > 1 then
		vise = centre + fuite.Unit * R.AVANCE_RECHERCHE
	end
	local function distance(p)
		local e = p - vise
		return Vector3.new(e.X, e.Y * R.FACTEUR_ETAGE, e.Z).Magnitude
	end
	local tries = table.clone(POINTS)
	table.sort(tries, function(a, b)
		return distance(a) < distance(b)
	end)
	recherche.buts = { tries[1], tries[2] }
	recherche.index = 0
	recherche.phase = "regard"
	recherche.debutPhase = os.clock()
	recherche.lacetBase = deplacement.lacetDe(racine.CFrame.LookVector)
	deplacement.arreter()
end

-- Mode avec rôde : les points à moins de rayonRode d'un joueur en jeu tiré au hasard (nil sinon)
local function pointsAutourDunJoueur()
	local rayon = Modes.courant().rayonRode
	if rayon <= 0 then
		return nil
	end
	local racines = {}
	for _, joueur in Players:GetPlayers() do
		local r = racineDe(joueur)
		if r and not perception.estIgnore(joueur, os.clock()) then
			table.insert(racines, r)
		end
	end
	if #racines == 0 then
		return nil
	end
	local centre = terrain.auSol(racines[math.random(#racines)].Position)
	local proches = {}
	for _, p in POINTS do
		local e = p - centre
		if Vector3.new(e.X, e.Y * R.FACTEUR_ETAGE, e.Z).Magnitude <= rayon then
			table.insert(proches, p)
		end
	end
	return if #proches >= 2 then proches else nil
end

-- Rythme garanti : près de l'un de ces joueurs ?
local function noterPassage(maintenant)
	local ici = terrain.auSol(racine.Position)
	for _, joueur in Players:GetPlayers() do
		local r = racineDe(joueur)
		if r and joueur:GetAttribute("EnJeu") == true and joueur:GetAttribute("EstMonstre") ~= true then
			local e = terrain.auSol(r.Position) - ici
			if Vector3.new(e.X, e.Y * R.FACTEUR_ETAGE, e.Z).Magnitude < R.PASSAGE_DISTANCE then
				dernierPassage = maintenant
				return
			end
		end
	end
end

-- Un endroit de la zone d'un joueur, à PASSAGE_BUT_MIN..MAX studs de lui. Les points de patrouille sont espacés de
-- 60 studs et plus : à défaut, un endroit sur la ligne entre le joueur et l'un d'eux.
local function butRythme()
	local mode = Modes.courant()
	if workspace:GetAttribute("TypePartie") == "Chasse" or loinDe or os.clock() - dernierPassage < mode.delaiPassage then
		return nil
	end
	local racines = {}
	for _, joueur in Players:GetPlayers() do
		local r = racineDe(joueur)
		if r and not perception.estIgnore(joueur, os.clock()) then
			table.insert(racines, r)
		end
	end
	if #racines == 0 then
		return nil
	end
	local sol = terrain.auSol(racines[math.random(#racines)].Position)
	local zone = terrain.zoneDe(sol)
	if zone == "escalier" then
		return nil
	end
	local reels, entre = {}, {}
	for _, p in POINTS do
		if terrain.zoneDe(p) == zone and p ~= visites[#visites] then
			local e = Vector3.new(p.X - sol.X, 0, p.Z - sol.Z)
			if e.Magnitude > R.PASSAGE_BUT_MAX then
				local rayon = R.PASSAGE_BUT_MIN + math.random() * (R.PASSAGE_BUT_MAX - R.PASSAGE_BUT_MIN)
				local q = terrain.auSol(sol + e.Unit * rayon + Vector3.new(0, 3, 0))
				if math.abs(q.Y - sol.Y) < 2 then
					table.insert(entre, q)
				end
			elseif e.Magnitude >= R.PASSAGE_BUT_MIN then
				table.insert(reels, p)
			end
		end
	end
	local choix = if #reels > 0 then reels else entre
	return if #choix > 0 then choix[math.random(#choix)] else nil
end

-- Choisit un point de patrouille : pas un des derniers visités, et loin du joueur
-- qu'il vient d'attraper s'il y en a un
local function choisirPointPatrouille()
	if #POINTS == 1 then
		return POINTS[1]
	end
	local rythme = butRythme()
	if rythme then
		if R.DEBUG then
			print("[Monstre] rythme garanti : il va dans la zone d'un joueur")
		end
		return rythme
	end
	-- juste après une prise (loinDe), il s'éloigne d'abord : pas de rôde
	local autour = not loinDe and pointsAutourDunJoueur()
	local choix = autour or POINTS
	local candidats = {}
	for _, p in choix do
		local recent = table.find(visites, p) ~= nil
		local tropPres = loinDe and (p - loinDe).Magnitude < R.DISTANCE_FUITE_MIN
		if not recent and not tropPres then
			table.insert(candidats, p)
		end
	end
	if #candidats == 0 then
		for _, p in choix do
			if p ~= visites[#visites] then
				table.insert(candidats, p)
			end
		end
	end
	return candidats[math.random(#candidats)]
end

local function noterVisite(p)
	table.insert(visites, p)
	while #visites > math.min(R.MEMOIRE_PATROUILLE, #POINTS - 1) do
		table.remove(visites, 1)
	end
end

-- Laissé par un joueur dans un coin sans chemin : le point du même étage le plus proche, rejoint tout droit
local ECHECS_AVANT_SECOURS = 3
local echecsPatrouille = 0
local function pointLePlusProche(ici)
	local meilleur, distance = POINTS[1], math.huge
	for _, p in POINTS do
		local d = (p - ici).Magnitude + (if math.abs(p.Y - ici.Y) > 10 then 1000 else 0)
		if d < distance then
			meilleur, distance = p, d
		end
	end
	return meilleur
end

local MAJ = {}

function MAJ.attente(maintenant)
	-- absent tant que personne n'a d'outil de ménage ; le compte à rebours part de son apparition
	if not apparu then
		return
	end
	if maintenant - debutApparition >= R.DELAI_DEPART then
		changerEtat("patrouille")
	end
end

-- la clé prise (attribut posé par Cle.server), la tension monte : il rôde plus vite
local function vitessePatrouille(): number
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("Cle") == true then
			return R.VITESSE_PATROUILLE_CLE
		end
	end
	return R.VITESSE_PATROUILLE
end

function MAJ.patrouille()
	avancerA(vitessePatrouille())
	if not butPatrouille then
		butPatrouille = choisirPointPatrouille()
		cheminPret = false
	end
	if not cheminPret then
		if deplacement.calculer(butPatrouille) then
			cheminPret = true
			echecsPatrouille = 0
		elseif echecsPatrouille >= ECHECS_AVANT_SECOURS then
			echecsPatrouille = 0
			butPatrouille = pointLePlusProche(terrain.auSol(racine.Position))
			deplacement.direct(butPatrouille)
			cheminPret = true
		else
			echecsPatrouille += 1
			noterVisite(butPatrouille) -- inaccessible : on ne le retente pas tout de suite
			butPatrouille = nil
			return
		end
	end
	if not deplacement.suivre() then
		noterVisite(butPatrouille) -- point atteint (ou bloqué) : on en choisira un autre
		butPatrouille = nil
		cheminPret = false
		loinDe = nil
	end
end

function MAJ.soupcon(maintenant, dansEtat)
	-- figé, il fixe l'endroit suspect ; la perception continue (le joueur est maintenant au centre de sa vue)
	if memoire.indice then
		deplacement.faireFace(memoire.indice, 0.2)
		regard = memoire.indice + Vector3.new(0, 3, 0)
	end
	local perdu = not memoire.indiceVu and maintenant - debutEtat > 0.6
	if perdu or dansEtat > R.DUREE_SOUPCON_MAX then
		if memoire.indice then
			commencerEnquete(memoire.indice, memoire.indice) -- il a vu quelque chose : il va voir
		else
			changerEtat("patrouille")
		end
	end
end

function MAJ.ecoute(_maintenant, dansEtat)
	-- figé, la tête tournée vers le bruit : le joueur voit qu'il a été entendu et peut s'arrêter ou fuir
	deplacement.faireFace(ecoute.brut, 0.3)
	regard = ecoute.brut + Vector3.new(0, 3, 0)
	if dansEtat >= ecoute.duree then
		commencerEnquete(ecoute.estime, ecoute.brut, ecoute.source, ecoute.stade, ecoute.appel)
	end
end

function MAJ.enquete()
	if not cheminPret then
		if deplacement.calculer(enquete.estime) then
			cheminPret = true
		elseif not enquete.essaiBrut and deplacement.calculer(
			if enquete.appel and Modes.courant().imprecisionAppelMax > 0 then pointLePlusProche(enquete.estime) else enquete.brut) then
			-- la position estimée est dans un mur : il va vers le vrai endroit (ou, pour un appel imprécis,
			-- vers le point de patrouille voisin : le vrai endroit le mènerait droit sur le joueur)
			enquete.essaiBrut = true
			cheminPret = true
		else
			changerEtat("patrouille") -- endroit inaccessible
			return
		end
	end
	if not deplacement.suivre() then
		commencerRecherche(enquete.estime, nil) -- arrivé : il fouille du regard
	end
end

function MAJ.alerte(_maintenant, dansEtat)
	-- figé, il se tourne vers le joueur : le joueur a le temps de comprendre et de fuir
	if memoire.dernierePosition then
		deplacement.faireFace(memoire.dernierePosition, 0.35)
		regard = memoire.dernierePosition + Vector3.new(0, 3, 0)
	end
	if dansEtat >= (if alerteContact then R.DELAI_REACTION_CONTACT else R.DUREE_ALERTE) then
		changerEtat("poursuite")
	end
end

function MAJ.poursuite(maintenant, dansEtat)
	local r = racineDe(memoire.cible)
	if memoire.voitCible and r then
		-- il le voit : il va vers sa position réelle
		perduDepuis = nil
		perception.prendreBruit() -- inutile : il le voit
		local cibleP = memoire.dernierePosition or terrain.auSol(r.Position)
		piste = cibleP
		regard = cibleP + Vector3.new(0, 3, 0)
		local ecart = cibleP - racine.Position
		if Vector3.new(ecart.X, 0, ecart.Z).Magnitude < R.DISTANCE_DIRECTE
			and terrain.zoneDe(cibleP) == terrain.zoneDe(racine.Position) then
			deplacement.foncer(cibleP) -- tout près : droit sur lui, sans calcul de chemin
		else
			local fini = deplacement.estFini()
			local but = deplacement.but()
			if maintenant - dernierCalcul > R.PERIODE_RECALCUL
				and (fini or not but or (cibleP - but).Magnitude > R.DEPLACEMENT_RECALCUL) then
				dernierCalcul = maintenant
				if not deplacement.calculer(cibleP)
					and (fini or terrain.zoneDe(cibleP) == terrain.zoneDe(racine.Position)) then
					deplacement.direct(cibleP) -- calcul raté : il fonce droit au lieu de s'arrêter
				end
			end
			deplacement.suivre()
		end
		return
	end

	-- il ne le voit plus : il va là où il pense le trouver, sans tricher
	regard = nil
	if not memoire.dernierePosition then
		changerEtat("patrouille") -- aucune idée d'où il est (ne devrait pas arriver)
		return
	end
	if not perduDepuis then
		perduDepuis = maintenant
		local v = memoire.derniereVitesse
		local estimee = terrain.auSol(memoire.dernierePosition + Vector3.new(v.X, 0, v.Z) * R.ANTICIPATION)
		piste = estimee
		if not deplacement.calculer(estimee) and not deplacement.calculer(memoire.dernierePosition) then
			deplacement.direct(memoire.dernierePosition)
		end
	end
	-- le joueur fait du bruit en fuyant : il suit le bruit (et prolonge la traque)
	local bruit = perception.prendreBruit()
	if bruit and not bruit.appel then -- une tâche à l'autre bout du manoir n'interrompt pas la traque
		perduDepuis = maintenant
		piste = bruit.estime
		if not deplacement.calculer(bruit.estime) and not deplacement.calculer(bruit.brut) then
			deplacement.direct(bruit.brut)
		end
	end
	if (not deplacement.suivre() and dansEtat > 0.4) or maintenant - perduDepuis > R.TEMPS_POURSUITE_AVEUGLE then
		memoire.finPoursuite = maintenant
		commencerRecherche(piste or memoire.dernierePosition, memoire.derniereVitesse)
	end
end

local function dureeRecherche(): number
	return R.DUREE_RECHERCHE_MAX * Modes.courant().recherche
end

function MAJ.recherche(maintenant, dansEtat)
	if dansEtat > dureeRecherche() then
		changerEtat("patrouille")
		return
	end
	if recherche.phase == "regard" then
		-- il tourne le corps à gauche puis à droite
		local t = maintenant - recherche.debutPhase
		deplacement.orienter(recherche.lacetBase + math.sin(t * 1.6) * math.rad(70), 0.25)
		if t >= R.DUREE_REGARD then
			deplacement.repartir()
			recherche.index += 1
			local but = recherche.buts[recherche.index]
			if not but then
				changerEtat("patrouille")
			elseif deplacement.calculer(but) then
				recherche.phase = "marche"
			else
				recherche.debutPhase = maintenant -- point inaccessible : il regarde encore, puis passe au suivant
				humanoid.AutoRotate = false
			end
		end
	elseif not deplacement.suivre() then
		recherche.phase = "regard"
		recherche.debutPhase = maintenant
		recherche.lacetBase = deplacement.lacetDe(racine.CFrame.LookVector)
		deplacement.arreter()
	end
end

-- Devant une armoire occupée : figé, tourné vers elle, tant que Cachettes.server laisse l'attribut
function MAJ.fouille()
	local armoire = monstre:GetAttribute(Cachettes.ATTRIBUT_FOUILLE)
	if typeof(armoire) == "Vector3" then
		deplacement.faireFace(armoire, 0.3)
		regard = armoire
	else
		memoire.finPoursuite = -math.huge
		commencerRecherche(terrain.auSol(racine.Position), nil)
	end
end

function MAJ.attaque(_maintenant, dansEtat)
	if attaque.position then
		deplacement.faireFace(attaque.position, 0.5)
		regard = attaque.position + Vector3.new(0, 2, 0)
	end
	if dansEtat >= R.DUREE_ATTAQUE then
		-- il lâche sa proie et part patrouiller loin d'elle
		memoire.cible = nil
		memoire.voitCible = false
		memoire.finPoursuite = -math.huge
		loinDe = attaque.position
		attaque.position = nil
		changerEtat("patrouille")
	end
end

-- Les chemins de l'IA évitent les murs et les meubles, un joueur non : il lui faut un corps solide, qui ne grimpe pas
-- Aussi large que lui (tête 2,3 studs devant) : sinon, collé à un mur, il verrait et attraperait de l'autre côté
local RAYON_CORPS_PILOTE = 2.6
local corpsPilote = nil
local function corpsDePilote(actif)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, not actif)
	if corpsPilote then
		corpsPilote:Destroy()
		corpsPilote = nil
	end
	if actif then
		local corps = Instance.new("Part")
		corps.Name = "CorpsPilote"
		corps.Shape = Enum.PartType.Cylinder
		corps.Size = Vector3.new(3, RAYON_CORPS_PILOTE * 2, RAYON_CORPS_PILOTE * 2)
		corps.CFrame = racine.CFrame * CFrame.Angles(0, 0, math.rad(90)) -- l'axe du cylindre est X : on le met debout
		corps.Transparency = 1
		corps.Massless = true
		corps.CanQuery = false
		corps.CanTouch = false
		corps.CastShadow = false
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0, soudure.Part1 = racine, corps
		soudure.Parent = corps
		corps.Parent = monstre
		corpsPilote = corps
	end
end

-- Un joueur le dirige : le serveur applique sa direction, avec ses propres vitesses et sa propre endurance
function MAJ.joueur(maintenant)
	local dt = math.min(maintenant - pilotage.dernier, 0.25)
	pilotage.dernier = maintenant
	dernierPassage = maintenant
	if not Pilotage.verifier() then
		humanoid:Move(Vector3.zero)
		corpsDePilote(false)
		table.clear(contactsEnAttente)
		memoire.voitCible = false -- sinon il repart en alerte sans prévenir sa cible
		loinDe = Pilotage.positionRetour() -- il s'éloigne de celui qui vient de reprendre son corps
		changerEtat("patrouille")
		return
	end
	local pilote = Pilotage.pilote()
	if table.remove(contactsEnAttente, 1) then
		table.clear(contactsEnAttente)
		pilotage.finGriffe = maintenant + R.DUREE_ATTAQUE -- il s'arrête le temps de l'attaque
	end
	local commande = Pilotage.commande()
	local griffe = maintenant < pilotage.finGriffe
	local avance = not griffe and commande.direction.Magnitude > 0.1
	local e = pilotage.endurance
	Endurance.avancer(e, ReglagesPartages.MONSTRE_ENDURANCE, dt, maintenant, commande.courir, avance)
	avancerA(if e.court then ReglagesPartages.MONSTRE_VITESSE_COURSE else ReglagesPartages.MONSTRE_VITESSE_MARCHE)
	humanoid:Move(if avance then commande.direction else Vector3.zero)
	deplacement.orienter(commande.lacet, 0.5)

	-- celui qu'il voit est prévenu comme d'habitude : cri, musique et image de poursuite
	definirAttribut("Allure", if e.court then "course" else "marche")
	definirAttribut("Etat", if griffe then "attaque" elseif memoire.voitCible then "poursuite" else "patrouille")
	if memoire.voitCible and memoire.cible and maintenant - pilotage.dernierCri > ReglagesPartages.MONSTRE_DELAI_CRI then
		pilotage.dernierCri = maintenant
		Evenements.MonstreVuJoueur:FireClient(memoire.cible)
	end
	-- sa jauge, affichée par la jauge d'endurance normale (ServiceSprint se tait pendant ce temps)
	pilote:SetAttribute(ReglagesSprint.ATTRIBUT_ENDURANCE, math.floor(e.endurance * 100 + 0.5) / 100)
	pilote:SetAttribute(ReglagesSprint.ATTRIBUT_EPUISE, e.epuise)
	pilote:SetAttribute(ReglagesSprint.ATTRIBUT_COURT, e.court)
end

local function decider(maintenant)
	if Pilotage.pilote() and etat ~= "attente" and etat ~= "joueur" then
		changerEtat("joueur")
		corpsDePilote(true)
		pilotage.endurance, pilotage.dernier, pilotage.finGriffe = Endurance.nouvelEtat(), maintenant, 0
	end
	local def = ETATS[etat]

	local touche = aPrevenir
	aPrevenir = nil

	if etat ~= "attente" and etat ~= "joueur" then
		-- 0. il vient de buter sur quelqu'un sans le poursuivre : il le montre avant de pouvoir le prendre
		if touche and etat ~= "attaque" and #contactsEnAttente == 0 then
			memoire.cible = touche.joueur
			memoire.voitCible = false
			memoire.dernierePosition = terrain.auSol(touche.position)
			memoire.derniereVitesse = Vector3.zero
			changerEtat("alerte")
			alerteContact = true
			return
		end

		-- 1. il vient d'attraper quelqu'un (priorité sur tout)
		local prise = table.remove(contactsEnAttente, 1)
		if prise and etat ~= "attaque" then
			table.clear(contactsEnAttente) -- une prise à la fois ; les autres joueurs sont déjà en répit
			changerEtat("attaque")
			attaque.position = prise.position
			return
		end

		-- 2. il voit un joueur
		if memoire.voitCible and not def.chasse then
			if maintenant - memoire.finPoursuite < R.REPRISE_SANS_ALERTE then
				changerEtat("poursuite") -- il vient de le perdre : il reprend tout de suite
			else
				changerEtat("alerte")
			end
			return
		end

		-- armoire à ouvrir : Cachettes.server a décidé, il est devant
		if monstre:GetAttribute(Cachettes.ATTRIBUT_FOUILLE) and not memoire.voitCible
			and (def.calme or etat == "poursuite" or etat == "alerte" or etat == "soupcon") then
			changerEtat("fouille")
			return
		end

		-- 3. il entrevoit quelqu'un
		if def.calme and memoire.indiceVu and memoire.soupcon >= R.SEUIL_SOUPCON
			and maintenant - finSoupcon > R.PAUSE_ENTRE_SOUPCONS then
			changerEtat("soupcon")
			return
		end

		-- 4. il entend un bruit
		if def.calme then
			local bruit = perception.prendreBruit()
			if bruit then
				if etat == "ecoute" then
					-- il écoute encore : le temps d'écoute ne repart pas (il peut raccourcir)
					reecouter(bruit, maintenant - debutEtat)
				elseif etat == "enquete" then
					if reorienterEnquete(bruit, maintenant) then
						return
					end
				elseif etat == "recherche" and dernierBruitSuivi.brut
					and maintenant - dernierBruitSuivi.instant < dureeRecherche()
					and (bruit.brut - dernierBruitSuivi.brut).Magnitude <= R.ECART_NOUVEAU_BRUIT
					and (bruit.brut - terrain.auSol(racine.Position)).Magnitude <= R.DISTANCE_SUR_PLACE then
					-- il fouille déjà cet endroit et il est encore tout près : le même bruit (le balai en refait
					-- toutes les 1,2 s) ne le fait pas se remettre à écouter. Pas de va-et-vient, pas de nouvel
					-- avertissement ; tant que le bruit dure, il garde sa recherche active.
					dernierBruitSuivi.instant = maintenant
					debutEtat = maintenant
				else
					commencerEcoute(bruit) -- patrouille, ou recherche ailleurs : il s'arrête pour écouter
					return
				end
			end
		end
	end

	MAJ[etat](maintenant, maintenant - debutEtat)
end

---------------------------------------------------------------------------
-- Attributs pour le client et débogage
---------------------------------------------------------------------------

local function publierAttributs()
	local cibleId = 0
	if (etat == "alerte" or etat == "poursuite" or (etat == "joueur" and memoire.voitCible)) and memoire.cible then
		cibleId = memoire.cible.UserId
	end
	definirAttribut("CibleId", cibleId)
	-- le regard n'est renvoyé que s'il a bougé de plus de 1,5 stud (moins de trafic réseau)
	local actuel = monstre:GetAttribute("Regard")
	if regard == nil then
		definirAttribut("Regard", nil)
	elseif typeof(actuel) ~= "Vector3" or (actuel - regard).Magnitude > 1.5 then
		monstre:SetAttribute("Regard", regard)
	end
end

local etiquetteDebug = nil
if R.DEBUG then
	local panneau = Instance.new("BillboardGui")
	panneau.Name = "DebugEtat"
	panneau.Size = UDim2.fromOffset(220, 40)
	panneau.StudsOffset = Vector3.new(0, 4, 0)
	panneau.AlwaysOnTop = true
	etiquetteDebug = Instance.new("TextLabel")
	etiquetteDebug.Size = UDim2.fromScale(1, 1)
	etiquetteDebug.BackgroundTransparency = 0.4
	etiquetteDebug.BackgroundColor3 = Color3.new(0, 0, 0)
	etiquetteDebug.TextColor3 = Color3.new(1, 1, 1)
	etiquetteDebug.TextScaled = true
	etiquetteDebug.Parent = panneau
	panneau.Adornee = tete or racine
	panneau.Parent = monstre
end

local function afficherDebug()
	if etiquetteDebug then
		local vigilanceMax = 0
		for _, joueur in Players:GetPlayers() do
			vigilanceMax = math.max(vigilanceMax, perception.vigilanceDe(joueur))
		end
		etiquetteDebug.Text = ("%s  vigilance %.2f"):format(etat, vigilanceMax)
	end
end

---------------------------------------------------------------------------
-- Boucle principale : perception ~6 fois par seconde, décision et marche 20 fois par seconde
---------------------------------------------------------------------------

changerEtat("attente")
local derniereVision = os.clock()
while true do
	if enPause() then
		if ancrageAvantPause == nil then
			ancrageAvantPause = racine.Anchored
			racine.AssemblyLinearVelocity = Vector3.zero
			racine.Anchored = true
		end
		task.wait(R.PERIODE_DECISION)
		continue
	elseif ancrageAvantPause ~= nil then
		racine.Anchored = ancrageAvantPause
		ancrageAvantPause = nil
		if not racine.Anchored then
			pcall(function()
				racine:SetNetworkOwner(nil) -- comme à l'apparition : le serveur garde la main sur le monstre
			end)
		end
		derniereVision = os.clock() -- la pause ne compte pas comme du temps passé à regarder
		dernierPassage = derniereVision
	end
	local maintenant = os.clock()
	if etat == "attente" then
		derniereVision = maintenant
	elseif maintenant - derniereVision >= R.PERIODE_VISION then
		-- dt plafonné : un calcul de chemin long ne doit pas remplir la vigilance d'un coup
		local dt = math.min(maintenant - derniereVision, 0.5)
		perception.percevoir(dt, maintenant, ETATS[etat].chasse == true)
		noterPassage(maintenant)
		derniereVision = maintenant
	end
	decider(maintenant)
	publierAttributs()
	afficherDebug()
	task.wait(R.PERIODE_DECISION)
end
