--!strict
--[[
	Rôle    : ce que le joueur devenu le monstre reçoit en plus (Chasse et Ménage). Le serveur seul décide.
	          - Direction des bruits : course et ménage d'une proie à portée -> position approximative, à lui seul.
	          - Hurlement (Hurler) : les proies proches sont prévenues et entendent son cri ; après
	            HURLEMENT_AVERTISSEMENT s, celles qui BOUGENT (ni immobiles, ni dans une armoire) lui sont révélées.
	            Recharge : attribut « HurlementPret » (heure serveur) sur son Player.
	          - Prise : nom de la proie et vies qui restent à l'équipe.
	          Chiffres : Shared/ReglagesChasse. Affichage : client/PouvoirsMonstre et client/RetourMonstre.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local R = require(Partage:WaitForChild("ReglagesChasse"))
local Cachettes = require(Partage:WaitForChild("Cachettes"))
local STADE_COURSE = require(Partage:WaitForChild("Bruit"):WaitForChild("ReglagesBruit")).STADE_COURSE
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))
local Pilotage = require(script.Parent:WaitForChild("Monstre"):WaitForChild("Pilotage"))

local monstre = workspace:WaitForChild("MonstreRodin")
local racineMonstre = monstre:WaitForChild("HumanoidRootPart") :: BasePart
local alea = Random.new()
local signale: { [Player]: number } = {}

local function racineDe(joueur: Player): BasePart?
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	return if racine and racine:IsA("BasePart") then racine else nil
end

-- La distance verticale compte double, comme pour l'ouïe du monstre
local function distance(position: Vector3): number
	local e = position - racineMonstre.Position
	return Vector3.new(e.X, e.Y * 2, e.Z).Magnitude
end

-- Direction des bruits. Sans stade avec un joueur : un nettoyage (Outils/Utilisations/Nettoyage).
EvenementsServeur.obtenir().bruitMonstre.Event:Connect(function(position: unknown, _portee, source: unknown, stade: unknown, _cause, attenuation: unknown)
	local pilote = Pilotage.pilote()
	if not pilote or typeof(position) ~= "Vector3" or typeof(source) ~= "Instance" or not source:IsA("Player")
		or source == pilote or source:GetAttribute("EnJeu") ~= true
		or (type(stade) == "number" and stade < STADE_COURSE)
		or distance(position) > R.BRUIT_PORTEE * (if type(attenuation) == "number" then attenuation else 1) then
		return
	end
	if os.clock() - (signale[source] or -math.huge) < R.BRUIT_PERIODE then
		return
	end
	signale[source] = os.clock()
	local angle, ecart = alea:NextNumber(0, 2 * math.pi), alea:NextNumber(R.BRUIT_DECALAGE_MIN, R.BRUIT_DECALAGE_MAX)
	Evenements.BruitProie:FireClient(pilote, position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ecart)
end)

-- Racine d'une proie que le hurlement peut atteindre
local function exposee(joueur: Player, pilote: Player): BasePart?
	local racine = racineDe(joueur)
	if joueur == pilote or not racine or joueur:GetAttribute("EnJeu") ~= true or joueur:GetAttribute(Cachettes.ATTRIBUT) ~= nil
		or joueur:GetAttribute("Invulnerable") == true or distance(racine.Position) > R.HURLEMENT_PORTEE then
		return nil
	end
	return racine
end

Evenements.Hurler.OnServerEvent:Connect(function(pilote: Player)
	local maintenant = workspace:GetServerTimeNow()
	local pret, fige, debut = pilote:GetAttribute("HurlementPret"), workspace:GetAttribute("CinematiqueFin"), workspace:GetAttribute("MancheDebut")
	if pilote ~= Pilotage.pilote() or (type(pret) == "number" and maintenant < pret)
		or (type(fige) == "number" and maintenant < fige)
		or (workspace:GetAttribute("TypePartie") == "Chasse" and type(debut) == "number" and maintenant < debut) then
		return
	end
	pilote:SetAttribute("HurlementPret", maintenant + R.HURLEMENT_RECHARGE)
	local prevenues = {}
	for _, joueur in Players:GetPlayers() do
		if joueur ~= pilote and joueur:GetAttribute("EnJeu") == true then
			Evenements.CriLointain:FireClient(joueur, "CRI_DETECTION")
			if exposee(joueur, pilote) then
				table.insert(prevenues, joueur)
				Evenements.AnnonceMonstre:FireClient(joueur, "Il hurle : ne bouge plus !")
			end
		end
	end
	task.wait(R.HURLEMENT_AVERTISSEMENT - 0.25)
	local avant: { [Player]: Vector3 } = {}
	for _, joueur in prevenues do
		local racine = racineDe(joueur)
		if racine then
			avant[joueur] = racine.Position
		end
	end
	task.wait(0.25)
	if pilote ~= Pilotage.pilote() then
		return
	end
	local vues = {}
	for joueur, position in avant do
		local racine = exposee(joueur, pilote)
		if racine and (racine.Position - position).Magnitude > R.HURLEMENT_MOUVEMENT then
			table.insert(vues, joueur)
		end
	end
	Evenements.Revelation:FireClient(pilote, vues)
end)

-- Prise : Vies.server écoute le même évènement, on le laisse décompter avant de lire
;(ReplicatedStorage:WaitForChild("MonstreContact") :: BindableEvent).Event:Connect(function(proie: Player)
	local pilote = Pilotage.pilote()
	if not pilote then
		return
	end
	task.wait(0.2)
	local vies = 0
	if workspace:GetAttribute("TypePartie") == "Chasse" then
		vies = workspace:GetAttribute("ViesEquipe") or 0
	else
		for _, joueur in Players:GetPlayers() do
			if joueur ~= pilote and joueur:GetAttribute("EnJeu") == true then
				vies += joueur:GetAttribute("Vies") or 0
			end
		end
	end
	Evenements.PriseMonstre:FireClient(pilote, proie.DisplayName, vies)
end)

Players.PlayerRemoving:Connect(function(joueur)
	signale[joueur] = nil
end)
