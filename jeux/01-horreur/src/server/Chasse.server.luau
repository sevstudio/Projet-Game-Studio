--!strict
--[[
	Rôle    : mode Chasse, jusqu'à 16 joueurs, manche après manche dans le manoir du serveur public (les groupes de
	          ménage, eux, partent sur leur propre serveur). Joue avec les inscrits : attribut « Chasse » du Player, posé
	          par LobbyZones (cercle rouge), retiré par Vies (« Quitter la chasse »). Dès 2 inscrits : compte à rebours
	          de PAUSE secondes, puis tous entrent dans le manoir. Inscrit pendant une manche : il reste au lobby en
	          spectateur (pas d'attribut EnJeu, client/Interface/SpectateurChasse) et entre à la suivante.
	          Une manche : un joueur devient le monstre (celui qui l'a acheté, sinon tirage au sort), cloué AVANCE
	          secondes ; des taches apparaissent au hasard ; chaque tache nettoyée remplit la jauge commune.
	          - Jauge pleine : les proies gagnent.
	          - Plus de vies d'équipe, ou temps écoulé : le monstre gagne.
	          Puis de nouveau le compte à rebours (monstre figé, tout le monde dans le hall), et on recommence.
	          Pas de clé ni de porte dans ce mode : workspace.TypePartie = « Chasse ». Chiffres et équilibre : Shared/ReglagesChasse.
	          Attributs de workspace lus par le client (Interface/AvisChasse, HUD, Chrono) :
	            ManchePhase (« attente » : il manque un joueur, « pause » : compte à rebours, « chasse »), MancheDebut
	            (le monstre peut bouger), MancheFin (fin de la manche ou du compte à rebours), MancheResultat
	            (« proies », « monstre », « annulee », nil avant la première), JaugeFaits, JaugeObjectif, ViesEquipe.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local R = require(Partage:WaitForChild("ReglagesChasse"))
local ReglagesTaches = require(Partage:WaitForChild("Taches"):WaitForChild("ReglagesTaches"))
local OUTIL_DE_DEPART = require(Partage:WaitForChild("Outils"):WaitForChild("DefinitionsOutils")).Reglages.OUTIL_DE_DEPART
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))
local PaiementStudio = require(script.Parent.Outils:WaitForChild("PaiementStudio"))
local Pilotage = require(script.Parent:WaitForChild("Monstre"):WaitForChild("Pilotage"))

local monstre = workspace:WaitForChild("MonstreRodin") :: Model
local racineMonstre = monstre:WaitForChild("HumanoidRootPart") :: BasePart
local evenementsOutils = EvenementsServeur.obtenir()

local alea = Random.new()
local facteur = 1             -- difficulté du ménage, suit les résultats de ce serveur
local dernier: Player? = nil  -- monstre de la manche précédente : pas deux fois de suite au tirage
local enChasse = false

local function inscrits(): { Player }
	local liste = {}
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("Chasse") == true then
			table.insert(liste, joueur)
		end
	end
	return liste
end

-- Les inscrits qui jouent la manche (pas les spectateurs)
local function presents(): { Player }
	local liste = {}
	for _, joueur in inscrits() do
		if joueur:GetAttribute("EnJeu") == true then
			table.insert(liste, joueur)
		end
	end
	return liste
end

local function annoncer(texte: string, sauf: Player?)
	for _, joueur in presents() do
		if joueur ~= sauf then
			Evenements.AnnonceMonstre:FireClient(joueur, texte)
		end
	end
end

local function assez(nombre: number): boolean
	return nombre >= R.JOUEURS_MIN or (nombre > 0 and PaiementStudio.estActif()) -- en test Studio (/gratuit), on chasse seul
end

-- Le balai à tous, retardataires compris ; le premier donné réveille le monstre (MonstreIA)
local function equiper()
	for _, joueur in presents() do
		if joueur:GetAttribute("Possede" .. OUTIL_DE_DEPART) ~= true then
			evenementsOutils.donnerOutil:Fire(joueur, OUTIL_DE_DEPART)
		end
	end
end

-- Les inscrits encore au lobby (compte à rebours fini, ou spectateurs de la manche d'avant) rejoignent le hall
local function entrer()
	local spawn = workspace:FindFirstChild("SpawnLocation")
	for rang, joueur in inscrits() do
		if joueur:GetAttribute("DansLeManoir") == true then
			continue
		end
		joueur:SetAttribute("PointsPartie", 0)
		joueur:SetAttribute("Invulnerable", false)
		joueur:SetAttribute("DebutPartie", workspace:GetServerTimeNow())
		joueur:SetAttribute("DansLeManoir", true) -- en train de réapparaître : LobbyZones le placera
		joueur:SetAttribute("EnJeu", true)
		if joueur.Character and spawn and spawn:IsA("BasePart") then
			joueur.Character:PivotTo(spawn.CFrame * R.place(rang))
		end
	end
end

-- Peut-il prendre le corps du monstre tout de suite ?
local function pret(joueur: Player): boolean
	local humanoid = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	return joueur:GetAttribute("EnJeu") == true and humanoid ~= nil and humanoid.Health > 0
		and joueur:GetAttribute("Cache") == nil and joueur:GetAttribute("Invulnerable") ~= true
end

-- Le prochain monstre, déjà dans son corps : l'acheteur s'il y en a un (MonstreJoueur lui retire son tour), sinon au sort
local function designer(): (Player?, boolean)
	local prochain = ServerStorage:WaitForChild("ProchainMonstre") :: BindableFunction
	local acheteur = prochain:Invoke("prendre")
	if acheteur then
		local limite = os.clock() + 8
		while os.clock() < limite and acheteur.Parent == Players do
			if pret(acheteur) and Pilotage.prendre(acheteur, racineMonstre) then
				return acheteur, true
			end
			task.wait(0.25)
		end
		prochain:Invoke("rendre", acheteur)
	end
	for _ = 1, 40 do
		local candidats = {}
		for _, joueur in presents() do
			if pret(joueur) and (joueur ~= dernier or #presents() == 1) then
				table.insert(candidats, joueur)
			end
		end
		local choisi = candidats[alea:NextInteger(1, math.max(1, #candidats))]
		if choisi and Pilotage.prendre(choisi, racineMonstre) then
			return choisi, false
		end
		task.wait(0.25)
	end
	return nil, false
end

evenementsOutils.termine.Event:Connect(function(_joueur, cible: unknown)
	if enChasse and typeof(cible) == "Instance" then
		local nomType = tostring((cible :: Instance):GetAttribute(ReglagesTaches.ATTRIBUT_TYPE))
		workspace:SetAttribute("JaugeFaits", (workspace:GetAttribute("JaugeFaits") :: number) + ((R.VALEUR :: any)[nomType] or 1))
	end
end)

-- Joue une manche ; rend le camp gagnant, ou nil si elle est annulée (monstre ou proies partis)
local function manche(chasseur: Player, tachesChasse: BindableEvent): string?
	local solo = #presents() == 1
	local e = R.equilibre(#presents() - 1, facteur)
	local debut = workspace:GetServerTimeNow()
	workspace:SetAttribute("JaugeFaits", 0)
	workspace:SetAttribute("JaugeObjectif", e.objectif)
	workspace:SetAttribute("ViesEquipe", e.vies)
	workspace:SetAttribute("MancheDebut", debut + R.AVANCE)
	workspace:SetAttribute("MancheFin", debut + R.DUREE)
	workspace:SetAttribute("ManchePhase", "chasse")
	enChasse = true
	Pilotage.clouer(R.AVANCE)
	tachesChasse:Fire("salir", e.depart)
	Evenements.AnnonceMonstre:FireClient(chasseur, "C'est toi le monstre ! Empêche-les de nettoyer.")
	annoncer(chasseur.DisplayName .. " est le monstre. Remplissez la jauge !", chasseur)
	print(("[Chasse] manche : %d joueurs, objectif %d, %d vies, une tache toutes les %.0f s, facteur %.2f"):format(
		#presents(), e.objectif, e.vies, e.intervalle, facteur))

	local prochaineTache = os.clock() + e.intervalle
	local gagnant: string? = nil
	while true do
		equiper()
		if (workspace:GetAttribute("JaugeFaits") :: number) >= e.objectif then
			gagnant = "proies"
			break
		elseif (workspace:GetAttribute("ViesEquipe") :: number) <= 0 or workspace:GetServerTimeNow() >= debut + R.DUREE then
			gagnant = "monstre"
			break
		elseif Pilotage.pilote() ~= chasseur or (#presents() < 2 and not solo) then
			break
		end
		if workspace.Taches:GetAttribute(ReglagesTaches.ATTRIBUT_RESTANTES) == 0 then -- tout est propre : pas de temps mort
			prochaineTache = math.min(prochaineTache, os.clock() + R.DELAI_VIDE)
		end
		if os.clock() >= prochaineTache then
			prochaineTache = os.clock() + e.intervalle * alea:NextNumber(1 - R.ECART_HASARD, 1 + R.ECART_HASARD)
			tachesChasse:Fire("salir", 1)
		end
		task.wait(0.25)
	end
	enChasse = false
	return gagnant
end

-- Tout le monde dans le hall, en rangs de quatre
local function rassembler()
	local spawn = workspace:FindFirstChild("SpawnLocation")
	if not (spawn and spawn:IsA("BasePart")) then
		return
	end
	for rang, joueur in presents() do
		if joueur.Character then
			joueur.Character:PivotTo(spawn.CFrame * R.place(rang))
		end
	end
end

-- Assez d'inscrits pour lancer ; en attendant, celui qui est resté dans le hall ne risque rien
local function attendreInscrits()
	while not assez(#inscrits()) do
		workspace:SetAttribute("ManchePhase", "attente")
		workspace:SetAttribute("MancheResultat", nil)
		if workspace:GetAttribute("TypePartie") == "Chasse" then
			workspace:SetAttribute("CinematiqueFin", workspace:GetServerTimeNow() + 2)
		end
		task.wait(0.5)
	end
	workspace:SetAttribute("TypePartie", "Chasse")
end

-- « Début de la chasse dans… » ; faux s'il ne reste plus assez d'inscrits
local function compterARebours(): boolean
	local fin = workspace:GetServerTimeNow() + R.PAUSE
	workspace:SetAttribute("CinematiqueFin", fin) -- le monstre est figé, personne n'est attrapé
	workspace:SetAttribute("MancheFin", fin)
	workspace:SetAttribute("ManchePhase", "pause") -- Cachettes.server ouvre les armoires
	while workspace:GetServerTimeNow() < fin do
		if not assez(#inscrits()) then
			return false
		end
		task.wait(0.25)
	end
	task.wait(0.3) -- MonstreIA quitte l'état « joueur »
	return true
end

local tachesChasse = ServerStorage:WaitForChild("TachesChasse") :: BindableEvent
local partieGagnee = ServerStorage:WaitForChild("PartieGagnee") :: BindableEvent
local chambre: CFrame? = nil -- où le monstre apparaît : il y revient à chaque manche

while true do
	attendreInscrits()
	tachesChasse:Fire("vider")
	if not compterARebours() then
		continue
	end
	entrer()
	equiper() -- la première fois, réveille le monstre
	while assez(#presents()) and monstre:GetAttribute("Present") ~= true do
		task.wait(0.1)
	end
	chambre = chambre or monstre:GetPivot()
	while assez(#presents()) and (monstre:GetAttribute("Etat") == "attente"
		or workspace:GetServerTimeNow() < (workspace:GetAttribute("CinematiqueFin") :: number? or 0)) do
		task.wait(0.1)
	end
	entrer() -- inscrits pendant le réveil du monstre
	if not assez(#presents()) then
		continue
	end
	local chasseur, paye = designer()
	if not chasseur then
		continue
	end
	dernier = chasseur
	local gagnant = manche(chasseur, tachesChasse)
	if gagnant then
		facteur = R.facteurSuivant(facteur, gagnant == "proies")
		for _, joueur in presents() do
			local achete = paye and joueur == chasseur -- un grade ne se paie pas
			if (joueur == chasseur) == (gagnant == "monstre") and not achete then
				partieGagnee:Fire(joueur, joueur == chasseur) -- points de grade
			end
		end
	elseif paye and chasseur:GetAttribute("EnJeu") == true then
		-- plus personne en face : son tour lui est rendu. S'il a quitté lui-même, non (il rejouerait sans fin).
		task.spawn(function()
			(ServerStorage:WaitForChild("ProchainMonstre") :: BindableFunction):Invoke("rendre", chasseur)
		end)
	end
	workspace:SetAttribute("MancheResultat", gagnant or "annulee")
	Pilotage.rendre()
	task.delay(1, function()
		rassembler()
		monstre:PivotTo(chambre :: CFrame)
	end)
end
