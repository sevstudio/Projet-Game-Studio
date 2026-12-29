--!strict
--[[
	Rôle    : « Devenir le monstre » : achat (developer product) et départ du pilotage (Monstre/Pilotage).
	          Un achat donne un TOUR, sauvegardé avec le numéro du reçu dans la même écriture (DataStore
	          « ToursMonstre ») : un reçu livré deux fois ne donne qu'un tour, et un tour acheté au mauvais moment est
	          gardé. Le tour est retiré au départ et vaut jusqu'à la fin de la partie. Attribut du Player « ToursMonstre » : tours en réserve (affichage).
	          Mode Chasse : le tour réserve la manche suivante (BindableFunction ServerStorage.ProchainMonstre).
	          Le client n'envoie que « je veux » (DevenirMonstre) et une direction (PiloterMonstre) ; la course arrive
	          par la même demande que le sprint normal (RemoteSprint).
	          Test dans Studio sans payer ni être deux : même attribut que les outils (Outils/PaiementStudio).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local Reglages = require(Partage:WaitForChild("Reglages"))
local RemoteSprint = require(Partage:WaitForChild("Sprint"):WaitForChild("RemoteSprint"))
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local Pilotage = require(script.Parent:WaitForChild("Monstre"):WaitForChild("Pilotage"))
local LimiteDebit = require(script.Parent:WaitForChild("Outils"):WaitForChild("LimiteDebit"))
local PaiementStudio = require(script.Parent.Outils:WaitForChild("PaiementStudio"))

local RECUS_GARDES = 150 -- dernières opérations mémorisées par joueur (reçus, départs, remboursements)
local ESSAIS = 3
local ESSAIS_RECU = 6 -- environ 30 s : Roblox ne représente un reçu raté qu'à la prochaine connexion ou au prochain achat

local monstre = workspace:WaitForChild("MonstreRodin")
local racineMonstre = monstre:WaitForChild("HumanoidRootPart") :: BasePart

-- ============ Tours achetés ============
type Fiche = { tours: number, recus: { string } }

-- Nouvelle fiche après « delta » tours, ou nil si c'est impossible. Une opération déjà connue ne change rien :
-- une écriture peut réussir ET renvoyer une erreur, on doit pouvoir la refaire sans compter deux fois.
local function appliquer(ancienne: unknown, delta: number, recu: string): Fiche?
	local a = ancienne :: any
	local fiche: Fiche = if type(a) == "table" and type(a.tours) == "number" and type(a.recus) == "table"
		then { tours = a.tours, recus = table.clone(a.recus) } else { tours = 0, recus = {} }
	if table.find(fiche.recus, recu) then
		return fiche
	end
	table.insert(fiche.recus, recu)
	while #fiche.recus > RECUS_GARDES do
		table.remove(fiche.recus, 1)
	end
	fiche.tours += delta
	return if fiche.tours >= 0 then fiche else nil
end
do -- auto-vérification
	local f = appliquer(nil, 1, "A") :: Fiche
	assert(f.tours == 1 and (appliquer(f, 1, "A") :: Fiche).tours == 1, "MonstreJoueur : un reçu livré deux fois donne deux tours")
	assert((appliquer(f, 1, "B") :: Fiche).tours == 2 and appliquer(nil, -1, "C") == nil, "MonstreJoueur : compte des tours faux")
	local depart = appliquer(appliquer(f, 1, "B"), -1, "D")
	assert((appliquer(depart, -1, "D") :: Fiche).tours == 1, "MonstreJoueur : un départ refait retire deux tours")
end

local okMagasin, magasin = pcall(DataStoreService.GetDataStore, DataStoreService,
	"ToursMonstre" .. (if RunService:IsStudio() then "_Studio" else ""))

local function publierTours(userId: number, tours: number)
	local joueur = Players:GetPlayerByUserId(userId)
	if joueur then
		joueur:SetAttribute("ToursMonstre", tours)
	end
end

-- Vrai seulement si c'est écrit pour de bon. « recu » : numéro unique de l'opération.
local function modifierTours(userId: number, delta: number, recu: string, essais: number): boolean
	if not okMagasin then
		return false
	end
	for essai = 1, essais do
		local avant, refuse = 0, false
		local ok, fiche = pcall(function()
			return (magasin :: DataStore):UpdateAsync("Joueur_" .. userId, function(ancienne)
				local nouvelle = appliquer(ancienne, delta, recu)
				refuse = nouvelle == nil
				avant = if type(ancienne) == "table" and type(ancienne.tours) == "number" then ancienne.tours else 0
				if nouvelle then
					return nouvelle, { userId }
				end
				return nil
			end)
		end)
		if ok then
			if refuse then
				publierTours(userId, avant) -- pas assez de tours : l'affichage était faux, il pourra racheter
				return false
			end
			publierTours(userId, fiche.tours)
			return true
		end
		warn(("MonstreJoueur : écriture des tours ratée (essai %d) : %s"):format(essai, tostring(fiche)))
		if essai < essais then
			task.wait(essai * 2)
		end
	end
	return false
end

-- Pose ToursMonstre. Tant que la lecture n'a pas réussi, l'attribut est absent et l'achat est refusé (voir tenter) :
-- on ne fait pas repayer quelqu'un qui a déjà un tour.
local function chargerTours(joueur: Player)
	if not okMagasin or Reglages.PRODUIT_MONSTRE == 0 then
		return
	end
	for essai = 1, ESSAIS do
		local ok, fiche = pcall(function()
			return (magasin :: DataStore):GetAsync("Joueur_" .. joueur.UserId)
		end)
		if not joueur.Parent or joueur:GetAttribute("ToursMonstre") ~= nil then
			return -- parti, ou un reçu traité entre-temps a publié un compte plus récent
		elseif ok then
			joueur:SetAttribute("ToursMonstre", if type(fiche) == "table" and type(fiche.tours) == "number" then fiche.tours else 0)
			return
		end
		warn(("MonstreJoueur : lecture des tours ratée (essai %d) : %s"):format(essai, tostring(fiche)))
		task.wait(essai * 2)
	end
end

-- ============ Départ ============
local enCours: { [Player]: boolean } = {}
local departs: { [Player]: string } = {} -- numéro du départ en attente : réessayer ne retire pas un second tour
local demandesEnCours = 0 -- le serveur attend qu'elles finissent avant de fermer

local function annoncer(joueur: Player, texte: string)
	Evenements.AnnonceMonstre:FireClient(joueur, texte)
end

-- Pourquoi ce joueur ne peut pas devenir le monstre maintenant (nil = il peut)
local function refus(joueur: Player): string?
	local humanoid = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return "Pas maintenant."
	elseif joueur:GetAttribute("Cache") ~= nil then
		return "Sors d'abord de l'armoire."
	end
	local finCinematique = workspace:GetAttribute("CinematiqueFin")
	if joueur:GetAttribute("EnJeu") ~= true or workspace:GetAttribute("PorteOuverte") == true
		or (type(finCinematique) == "number" and workspace:GetServerTimeNow() < finCinematique) then
		return "Pas maintenant."
	elseif joueur:GetAttribute("Cle") == true then
		return "Tu portes la clé : ton équipe a besoin de toi." -- sinon personne ne peut ouvrir la porte
	elseif monstre:GetAttribute("Present") ~= true or monstre:GetAttribute("Etat") == "attente" then
		return "Le monstre dort encore : prends d'abord un balai ou un aspirateur."
	elseif Pilotage.pilote() then
		return "Quelqu'un est déjà le monstre."
	elseif joueur:GetAttribute("Invulnerable") == true then
		return "Pas maintenant."
	elseif monstre:GetAttribute("CibleId") == joueur.UserId then
		return "Pas pendant qu'il te poursuit." -- ce n'est pas une sortie de secours payante
	end
	local enJeu = 0
	for _, autre in Players:GetPlayers() do
		if autre:GetAttribute("EnJeu") == true then
			enJeu += 1
		end
	end
	if enJeu < Reglages.MONSTRE_JOUEURS_MIN and not PaiementStudio.estActif() then
		return ("Il faut être au moins %d dans le manoir."):format(Reglages.MONSTRE_JOUEURS_MIN)
	end
	return nil
end

local function partir(joueur: Player): boolean
	if not Pilotage.prendre(joueur, racineMonstre) then
		return false
	end
	for _, autre in Players:GetPlayers() do
		annoncer(autre, if autre == joueur then "Tu es le monstre jusqu'à la fin. Attrape-les tous !"
			else joueur.DisplayName .. " est devenu le monstre !")
	end
	return true
end

-- Mode Chasse : le tour acheté sert à la manche suivante, dans l'ordre des demandes. Il n'est retiré qu'au départ.
local file: { Player } = {}
local function numeroter()
	for rang, j in file do
		j:SetAttribute("MonstreReserve", rang) -- affichage (Boutique, AvisChasse)
	end
end
local function sortirDeLaFile(joueur: Player)
	local rang = table.find(file, joueur)
	if rang then
		table.remove(file, rang)
		joueur:SetAttribute("MonstreReserve", nil)
		numeroter()
	end
end
local function reserver(joueur: Player)
	if not table.find(file, joueur) then
		table.insert(file, joueur)
		numeroter()
	end
	local rang = table.find(file, joueur) :: number
	annoncer(joueur, if rang == 1 then "Réservé : tu es le monstre à la prochaine manche."
		else ("Réservé : tu es le monstre dans %d manches."):format(rang))
end

-- Appelée par Chasse.server : « prendre » rend le prochain acheteur, son tour retiré ; « rendre » lui redonne
local prochainMonstre = Instance.new("BindableFunction")
prochainMonstre.Name = "ProchainMonstre"
prochainMonstre.OnInvoke = function(ordre: string, concerne: Player?): Player?
	if ordre == "rendre" and concerne then
		if PaiementStudio.estActif() then
			return nil
		end
		local rendu = modifierTours(concerne.UserId, 1, HttpService:GenerateGUID(false), ESSAIS_RECU)
		if not rendu then
			warn("MonstreJoueur : tour non rendu à " .. concerne.UserId)
		elseif concerne.Parent then
			annoncer(concerne, "La manche n'a pas pu se jouer : ton tour est gardé.")
		end
		return nil
	end
	while file[1] do
		local joueur = file[1]
		sortirDeLaFile(joueur)
		if joueur.Parent == Players and joueur:GetAttribute("EnJeu") == true then
			if PaiementStudio.estActif() or modifierTours(joueur.UserId, -1, HttpService:GenerateGUID(false), 1) then
				return joueur
			end
			annoncer(joueur, "Impossible pour le moment. Ton tour est gardé.")
		end
	end
	return nil
end
prochainMonstre.Parent = ServerStorage

local function tenter(joueur: Player)
	local chasse = workspace:GetAttribute("TypePartie") == "Chasse"
	local motif = if not chasse then refus(joueur) elseif joueur:GetAttribute("EnJeu") ~= true then "Pas maintenant." else nil
	local tours = joueur:GetAttribute("ToursMonstre")
	local enReserve = type(tours) == "number" and tours > 0
	if chasse and not motif and (enReserve or PaiementStudio.estActif()) then
		reserver(joueur)
	elseif motif then
		annoncer(joueur, if enReserve then motif .. " Ton tour est gardé." else motif)
	elseif PaiementStudio.estActif() then
		partir(joueur)
	elseif enReserve then
		departs[joueur] = departs[joueur] or HttpService:GenerateGUID(false)
		if not modifierTours(joueur.UserId, -1, departs[joueur], ESSAIS) then
			annoncer(joueur, "Impossible pour le moment, réessaie.")
			return
		end
		departs[joueur] = nil
		-- l'écriture a pris du temps : on revérifie, et on rend le tour si ce n'est plus possible
		motif = refus(joueur)
		if motif or not partir(joueur) then
			local rendu = modifierTours(joueur.UserId, 1, HttpService:GenerateGUID(false), ESSAIS_RECU)
			if not rendu then
				warn("MonstreJoueur : tour non rendu à " .. joueur.UserId)
			end
			if joueur.Parent then
				annoncer(joueur, (motif or "Pas maintenant.") .. (if rendu then " Ton tour est gardé." else ""))
			end
		end
	elseif Reglages.PRODUIT_MONSTRE == 0 then
		annoncer(joueur, "Devenir le monstre : bientôt en vente !")
	elseif type(tours) ~= "number" then
		annoncer(joueur, "Réessaie dans un instant.") -- réserve pas encore lue
		task.spawn(chargerTours, joueur)
	else
		local ok, err = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, joueur, Reglages.PRODUIT_MONSTRE)
		if not ok then
			warn("MonstreJoueur : PromptProductPurchase a échoué : " .. tostring(err))
			annoncer(joueur, "Achat indisponible pour le moment.")
		end
	end
end

local function essayer(joueur: Player)
	if enCours[joueur] then
		return
	end
	enCours[joueur] = true
	demandesEnCours += 1
	local ok, err = pcall(tenter, joueur)
	demandesEnCours -= 1
	enCours[joueur] = nil
	if not ok then
		warn("MonstreJoueur : " .. tostring(err))
	end
end

-- Seul ProcessReceipt du jeu (un seul est permis) : un futur developer product s'ajoute ici.
-- Le game pass de l'aspirateur n'y passe pas.
MarketplaceService.ProcessReceipt = function(recu)
	if Reglages.PRODUIT_MONSTRE == 0 or recu.ProductId ~= Reglages.PRODUIT_MONSTRE then
		warn("MonstreJoueur : reçu d'un produit inconnu : " .. tostring(recu.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	demandesEnCours += 1
	local ecrit = modifierTours(recu.PlayerId, 1, tostring(recu.PurchaseId), ESSAIS_RECU)
	demandesEnCours -= 1
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	if not ecrit then
		if joueur then
			annoncer(joueur, "Achat reçu ! Ton tour arrivera à ta prochaine connexion.")
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox le représentera
	end
	if joueur and joueur:GetAttribute("EnJeu") == true then
		task.spawn(essayer, joueur)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

game:BindToClose(function()
	local limite = os.clock() + 25 -- Roblox coupe à 30 s
	while demandesEnCours > 0 and os.clock() < limite do
		task.wait(0.2)
	end
end)

-- ============ Demandes du client ============
local limiteDemande = LimiteDebit.nouveau(3, 1)
local limitePilotage = LimiteDebit.nouveau(40, 30) -- le client envoie 20 fois par seconde au plus

Evenements.DevenirMonstre.OnServerEvent:Connect(function(joueur: Player)
	if limiteDemande.consommer(joueur) then
		essayer(joueur)
	end
end)

Evenements.PiloterMonstre.OnServerEvent:Connect(function(joueur: Player, direction: unknown, lacet: unknown)
	if joueur == Pilotage.pilote() and limitePilotage.consommer(joueur) then
		Pilotage.diriger(joueur, direction, lacet)
	end
end)

RemoteSprint.obtenir().OnServerEvent:Connect(Pilotage.courir)

local function arrivee(joueur: Player)
	joueur:GetAttributeChangedSignal("Chasse"):Connect(function()
		if joueur:GetAttribute("Chasse") ~= true then
			sortirDeLaFile(joueur) -- il quitte la chasse ; son tour n'était pas encore retiré
		end
	end)
	chargerTours(joueur)
end
Players.PlayerAdded:Connect(arrivee)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	sortirDeLaFile(joueur)
	limiteDemande.oublier(joueur)
	limitePilotage.oublier(joueur)
	enCours[joueur] = nil
	departs[joueur] = nil
end)
