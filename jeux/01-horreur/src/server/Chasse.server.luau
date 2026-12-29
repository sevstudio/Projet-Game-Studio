--!strict
--[[
	Rôle    : mode Chasse, jusqu'à 16 joueurs, manche après manche dans le même serveur. Activé par
	          workspace.TypePartie = « Chasse », posé par LobbyZones.server à l'arrivée d'un groupe d'un cercle rouge.
	          Une manche : un joueur devient le monstre (celui qui l'a acheté, sinon tirage au sort), cloué AVANCE
	          secondes ; des taches apparaissent au hasard ; chaque tache nettoyée remplit la jauge commune.
	          - Jauge pleine : les proies gagnent.
	          - Plus de vies d'équipe, ou temps écoulé : le monstre gagne.
	          Puis PAUSE secondes (monstre figé, tout le monde dans le hall) et on recommence.
	          Pas de clé ni de porte dans ce mode. Chiffres et équilibre : Shared/ReglagesChasse.
	          Attributs de workspace lus par le client (Interface/AvisChasse, HUD, Chrono) :
	            ManchePhase (« attente », « pause », « chasse »), MancheDebut (le monstre peut bouger), MancheFin,
	            MancheResultat (« proies », « monstre » ou nil), JaugeFaits, JaugeObjectif, ViesEquipe.
	          Groupe trop petit à l'arrivée (un seul joueur) : partie de ménage normale, avec le monstre du jeu.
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

local function presents(): { Player }
	local liste = {}
	for _, joueur in Players:GetPlayers() do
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

-- Tout le groupe est prêt, ou on a assez attendu les retardataires depuis le premier prêt
local function attendreGroupe(): number
	local premier: number? = nil
	while true do
		local nombre = #presents()
		local attendus = workspace:GetAttribute("JoueursAttendus")
		if nombre > 0 then
			premier = premier or os.clock()
			if (type(attendus) == "number" and nombre >= attendus) or os.clock() - (premier :: number) > R.ATTENTE then
				return nombre
			end
		end
		task.wait(0.5)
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

local function jouer()
	if not assez(attendreGroupe()) then
		workspace:SetAttribute("TypePartie", nil)
		annoncer("Pas assez de joueurs pour la chasse : le monstre rôde tout seul.")
		return
	end
	local tachesChasse = ServerStorage:WaitForChild("TachesChasse") :: BindableEvent
	local partieGagnee = ServerStorage:WaitForChild("PartieGagnee") :: BindableEvent
	tachesChasse:Fire("vider")
	workspace:SetAttribute("ManchePhase", "attente")
	equiper()
	while monstre:GetAttribute("Present") ~= true do
		task.wait(0.1)
	end
	local chambre = monstre:GetPivot() -- il y revient à chaque manche
	while monstre:GetAttribute("Etat") == "attente" or workspace:GetServerTimeNow() < (workspace:GetAttribute("CinematiqueFin") :: number? or 0) do
		task.wait(0.1)
	end

	while true do
		while not assez(#presents()) do -- les autres sont partis : on attend, ou on rentre au lobby (AvisChasse)
			workspace:SetAttribute("ManchePhase", "attente")
			workspace:SetAttribute("CinematiqueFin", workspace:GetServerTimeNow() + 2)
			task.wait(1)
		end
		local chasseur, paye = designer()
		if not chasseur then
			task.wait(1)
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
		elseif paye and chasseur.Parent == Players then -- plus personne en face : son tour lui est rendu
			(ServerStorage:WaitForChild("ProchainMonstre") :: BindableFunction):Invoke("rendre", chasseur)
		end

		local fin = workspace:GetServerTimeNow() + R.PAUSE
		workspace:SetAttribute("CinematiqueFin", fin) -- le monstre est figé, personne n'est attrapé
		workspace:SetAttribute("MancheResultat", gagnant)
		workspace:SetAttribute("MancheFin", fin)
		workspace:SetAttribute("ManchePhase", "pause") -- Cachettes.server ouvre les armoires
		tachesChasse:Fire("vider")
		Pilotage.rendre()
		task.wait(1)
		rassembler()
		monstre:PivotTo(chambre)
		task.wait(math.max(0, fin - workspace:GetServerTimeNow()) + 0.3) -- 0,3 s : MonstreIA quitte l'état « joueur »
	end
end

while workspace:GetAttribute("TypePartie") ~= "Chasse" do
	workspace:GetAttributeChangedSignal("TypePartie"):Wait()
end
jouer()
