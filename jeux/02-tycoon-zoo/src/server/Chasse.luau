--[[
	Rôle    : une chasse à l'œuf : jauge de lancer, vol, jauge du nid, retour. Le serveur mesure le
	          temps et décide ; le client ne fait qu'afficher et demander « stop ».
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Economie = require(Shared.Economie)
local Carte = require(script.Parent.Carte)

local alea = Random.new()

local Chasse = {}

local envoyer: (Player, string, any) -> ()
local reussite: (Player, number, string) -> ()

function Chasse.brancher(envoi, gain)
	envoyer, reussite = envoi, gain
end

local enCours: { [Player]: any } = {}

local function racine(player: Player): BasePart?
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if h and h.Health > 0 then c:FindFirstChild("HumanoidRootPart") else nil
end

-- La chasse c est-elle toujours la bonne (même joueur, même personnage) ?
local function vivante(player: Player, c): boolean
	return enCours[player] == c and racine(player) == c.racine
end

function Chasse.terminer(player: Player)
	local c = enCours[player]
	if not c then
		return
	end
	enCours[player] = nil
	if c.racine.Parent then
		c.racine.Anchored = false
	end
	if player.Parent then
		player:SetAttribute("EnChasse", false)
		envoyer(player, "finChasse", nil)
	end
end

local function voler(player: Player, c, arrivee: Vector3, duree: number): boolean
	envoyer(player, "vol", { duree = duree })
	local depart = c.racine.Position
	local t = 0
	while t < duree do
		t += RunService.Heartbeat:Wait()
		if not vivante(player, c) then
			return false
		end
		local x = math.min(t / duree, 1)
		local position = depart:Lerp(arrivee, x) + Vector3.new(0, math.sin(x * math.pi) * 130, 0)
		local regard = Vector3.new(arrivee.X - depart.X, 0, arrivee.Z - depart.Z).Unit
		player.Character:PivotTo(CFrame.lookAlong(position, regard))
	end
	return true
end

local function rentrer(player: Player, c)
	if voler(player, c, Carte.origine(c.terrain) + Vector3.new(0, 4, 12), Reglages.DUREE_VOL * 0.7) then
		Chasse.terminer(player)
	end
end

local rater: (Player, any, string) -> ()

local function jauge(player: Player, c, phase: string, largeur: number, periode: number, duree: number)
	c.phase = phase
	c.largeur = largeur
	c.periode = periode
	c.centre = alea:NextNumber(largeur / 2, 1 - largeur / 2)
	c.debut = workspace:GetServerTimeNow()
	c.tour = (c.tour or 0) + 1
	envoyer(player, "jauge", { phase = phase, debut = c.debut, periode = periode, centre = c.centre, largeur = largeur, duree = duree })
	local tour = c.tour
	task.delay(duree + Reglages.COMPENSATION_MAX, function()
		if vivante(player, c) and c.tour == tour and c.phase == phase then
			if phase == "lancer" then
				Chasse.terminer(player)
			else
				rater(player, c, "Trop lent !")
			end
		end
	end)
end

function rater(player: Player, c, raison: string)
	c.phase = "retour"
	local nid = Carte.nid(c.monde, c.terrain)
	nid.zzz.Text = "HÉ !"
	local avant = nid.maman:GetPivot()
	nid.maman:PivotTo(avant * CFrame.new(0, 4, -5))
	envoyer(player, "message", raison .. " La maman s'est réveillée : retour au zoo !")
	task.delay(2, function()
		nid.maman:PivotTo(avant)
		nid.zzz.Text = "Zzz…"
	end)
	task.wait(1.5)
	if vivante(player, c) then
		rentrer(player, c)
	end
end

function Chasse.lancer(player: Player, terrain: number, monde: number)
	local r = racine(player)
	if enCours[player] or not r then
		return
	end
	local c = { terrain = terrain, monde = monde, racine = r }
	enCours[player] = c
	player:SetAttribute("EnChasse", true)
	r.Anchored = true
	jauge(player, c, "lancer", Reglages.JAUGE_LANCER_LARGEUR, Reglages.PERIODE_LANCER, Reglages.TEMPS_LANCER)
end

function Chasse.arreter(player: Player, force: number)
	local c = enCours[player]
	if not c or (c.phase ~= "lancer" and c.phase ~= "nid") or not vivante(player, c) then
		return
	end
	-- Instant où le joueur a vu l'aiguille : arrivée du message moins son ping, mesuré ici.
	local latence = math.clamp(player:GetNetworkPing(), 0, Reglages.COMPENSATION_MAX)
	local temps = math.max(0, workspace:GetServerTimeNow() - latence - c.debut)
	local resultat = Economie.juger(Economie.aiguille(temps, c.periode), c.centre, c.largeur)
	local phase = c.phase
	c.phase = "vol"
	task.spawn(function()
		if phase == "lancer" then
			c.parfait = resultat == "parfait"
			envoyer(player, "message", if c.parfait then "LANCER PARFAIT ! Meilleures chances" elseif resultat == "reussi" then "Beau lancer !" else "Lancer moyen")
			if not voler(player, c, Carte.atterrissage(c.monde, c.terrain), Reglages.DUREE_VOL) then
				return
			end
			task.wait(0.5)
			if vivante(player, c) then
				jauge(player, c, "nid", Economie.largeurNid(force), Reglages.PERIODE_NID[c.monde], Reglages.TEMPS_NID)
			end
		elseif resultat == "rate" then
			rater(player, c, "Raté !")
		else
			c.phase = "retour"
			local monde, parfait = c.monde, c.parfait
			envoyer(player, "message", "Tu as l'œuf ! Retour au zoo")
			-- Le gain est donné tout de suite : une déconnexion en vol ne le perd pas.
			reussite(player, monde, if parfait then "parfait" else "chasse")
			rentrer(player, c)
		end
	end)
end

-- Sécurité : mort, réapparition ou départ en pleine chasse.
RunService.Heartbeat:Connect(function()
	for player, c in enCours do
		if racine(player) ~= c.racine then
			Chasse.terminer(player)
		end
	end
end)

return Chasse
