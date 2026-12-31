--[[
	Rôle    : une chasse à l'œuf : écran noir, entrée dans le canon, jauge, vol dirigeable avec cerceaux au-dessus
	          de la piste des zones,
	          atterrissage, marche vers le nid, tirage, retour. Le serveur mesure le temps, calcule la
	          position latérale et décide ; le client anime et envoie seulement « stop » et une direction.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Economie = require(Shared.Economie)
local Piste = require(Shared.Piste)
local Progression = require(Shared.Progression)
local Carte = require(script.Parent.Carte)

local alea = Random.new()
local DEBOUT = Vector3.new(0, 3, 0) -- du sol à la racine du personnage

local Chasse = {}

local envoyer: (Player, string, any) -> ()
local reussite: (Player, any, number, number) -> () -- animal { e, t, m }, palier de l'œuf, chance
local cerceauPasse: (Player) -> ()

function Chasse.brancher(envoi, gain, cerceau)
	envoyer, reussite, cerceauPasse = envoi, gain, cerceau
end

local enCours: { [Player]: any } = {}

-- « Passer » : le client demande, le serveur raccourcit seulement une attente en cours.
local passerVol = Instance.new("RemoteEvent")
passerVol.Name = "PasserVol"
passerVol.Parent = ReplicatedStorage
passerVol.OnServerEvent:Connect(function(player)
	local c = enCours[player]
	if c and c.attente then
		c.passe = true
	end
end)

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

-- Attend la mise en scène ; « passer » ramène ce qui reste à « reste » secondes au plus (nil : impossible).
-- Rend false si la chasse s'est arrêtée entre-temps.
local function patienter(player: Player, c, duree: number, reste: number?): boolean
	c.passe, c.attente = false, reste ~= nil
	local debut = os.clock()
	local fin = debut + duree
	repeat
		task.wait()
		if c.passe and reste then
			c.passe = false
			fin = math.min(fin, math.max(os.clock() + reste, debut + Reglages.PASSAGE_MIN))
		end
	until os.clock() >= fin or not vivante(player, c)
	c.attente = false
	return vivante(player, c)
end

-- ancre = false : le client propriétaire anime le personnage à partir d'ici.
local function poser(player: Player, c, cf: CFrame, ancre: boolean)
	player.Character:PivotTo(cf)
	c.racine.AssemblyLinearVelocity = Vector3.zero
	c.racine.Anchored = ancre
end

local function latence(player: Player): number
	return math.clamp(player:GetNetworkPing(), 0, Reglages.COMPENSATION_MAX)
end

local function rentrer(player: Player, c)
	-- devant l'entrée du zoo
	local ici = Carte.origine(c.terrain) + Vector3.new(0, 4, -12)
	poser(player, c, CFrame.lookAlong(ici, Vector3.zAxis), false)
	Chasse.terminer(player)
	envoyer(player, "arrivee", ici)
end

-------------------------------------------------------------------------------- Le vol

local function semerCerceaux(duree: number): { any }
	local liste, x = {}, 0
	for i, part in Reglages.CERCEAUX do
		local avant = x
		repeat -- toujours un vrai déplacement, toujours à portée (1,5 s au moins entre deux cerceaux)
			x = alea:NextNumber(-0.85, 0.85)
		until math.abs(x - avant) >= 0.3
		liste[i] = { t = part * duree, x = x, bonus = Economie.tirerBonus(alea:NextNumber()) }
	end
	return liste
end

-- Avance le vol jusqu'à l'instant t (secondes depuis le tir) et juge chaque cerceau à son passage.
local function avancerVol(player: Player, c, t: number)
	local v = c.vol
	t = math.min(t, v.duree)
	while v.t < t do
		local cerceau = v.cerceaux[v.prochain]
		local jusque = if cerceau then math.min(t, cerceau.t) else t
		v.x = Economie.glisser(v.x, v.cible, jusque - v.t)
		v.t = jusque
		if cerceau and jusque == cerceau.t then
			if math.abs(v.x - cerceau.x) <= Reglages.CERCEAU_RAYON + Reglages.CERCEAU_TOLERANCE then
				c.bonus += cerceau.bonus
				envoyer(player, "cerceau", { i = v.prochain, bonus = c.bonus, chance = Economie.chanceLancer(c.canon, c.valeur, c.bonus, c.zone, c.plus) })
				cerceauPasse(player)
			end
			v.prochain += 1
		end
	end
end

-- x = position latérale visée. Datée de l'instant où le joueur a bougé (arrivée moins son ping).
function Chasse.diriger(player: Player, x: any)
	local c = enCours[player]
	if not c or not c.vol or type(x) ~= "number" or x ~= x then
		return
	end
	local maintenant = os.clock()
	if maintenant - (c.dirige or 0) < 1 / Reglages.DIRIGER_PAR_SECONDE then
		-- trop rapproché : gardé pour l'image suivante, sinon le dernier ordre du joueur serait perdu
		c.vol.enAttente = x
		return
	end
	c.dirige = maintenant
	c.vol.enAttente = nil
	avancerVol(player, c, workspace:GetServerTimeNow() - latence(player) - c.vol.debut)
	c.vol.cible = math.clamp(x, -1, 1)
end

-------------------------------------------------------------------------------- Le nid

local jauge: (Player, any, string, any) -> ()

local function prendre(player: Player, c)
	c.phase = "retour"
	-- Le gain est donné tout de suite : une déconnexion ne le perd pas.
	reussite(player, c.animal, c.oeuf, c.chance)
	local scene = Reglages.PAUSE_PRISE + Reglages.ECLOSION_BASE + Reglages.ECLOSION_PAS * c.oeuf
		+ Reglages.DUREE_ADOPTION[c.oeuf] + Reglages.DUREE_SAUTILLE + 1
	if patienter(player, c, scene, Reglages.DUREE_SAUTILLE) then
		rentrer(player, c)
	end
end

local function rater(player: Player, c, raison: string)
	c.phase = "retour"
	envoyer(player, "jaugeFin", { resultat = "rate" })
	envoyer(player, "message", raison .. " La maman s'est réveillée : retour au zoo !")
	if patienter(player, c, 1.5) then
		rentrer(player, c)
	end
end

local function volPuisNid(player: Player, c)
	local aire, nid = Piste.aire(c.zone), Piste.nid(c.zone)
	local zone = Progression.zone(c.zone)
	c.bonus = 0
	c.chance = Economie.chanceLancer(c.canon, c.valeur, 0, c.zone, c.plus)
	envoyer(player, "jaugeFin", { valeur = c.valeur, chance = Economie.chanceLancer(c.canon, c.valeur, 0, 1, c.plus), court = if c.court then zone.nom else nil })

	local duree = Economie.dureeVol(c.zone, c.canon)
	local cerceaux = semerCerceaux(duree)
	local debut = workspace:GetServerTimeNow() + Reglages.PAUSE_TIR
	envoyer(player, "vol", {
		depart = Carte.bouche(c.terrain).Position, arrivee = aire.Position + DEBOUT, debut = debut, duree = duree,
		zone = c.zone, zoneId = zone.id, nom = zone.nom, origine = aire, canon = c.canon, valeur = c.valeur, chance = c.chance, plus = c.plus,
		cerceaux = cerceaux, largeur = Reglages.VOL_LARGEUR, rayon = Reglages.CERCEAU_RAYON * Reglages.VOL_LARGEUR, vitesse = Reglages.VOL_VITESSE,
	})
	c.racine.Anchored = false
	c.vol = { debut = debut, duree = duree, t = 0, x = 0, cible = 0, prochain = 1, cerceaux = cerceaux }
	if not patienter(player, c, Reglages.PAUSE_TIR + duree + 0.1) then
		return
	end
	avancerVol(player, c, duree)
	c.vol = nil
	c.chance = Economie.chanceLancer(c.canon, c.valeur, c.bonus, c.zone, c.plus)

	-- l'œuf d'abord, selon la chance ; son contenu ensuite. Le nid montre l'œuf dès l'arrivée
	c.oeuf = Economie.tirerOeuf(c.chance, alea:NextNumber())
	c.animal = Economie.tirerAnimal(c.zone, c.oeuf, alea:NextNumber(), alea:NextNumber(), alea:NextNumber())
	if c.premiere then -- la toute première chasse : un Rare garanti
		c.oeuf, c.animal = 2, { e = Economie.especeDe(c.zone, 2), t = "normal", m = "normal" }
	end

	-- atterrissage, puis marche jusqu'au nid
	local ici = CFrame.lookAlong(nid.Position + DEBOUT + Vector3.new(0, 0, 12), -Vector3.zAxis)
	poser(player, c, CFrame.lookAlong(aire.Position + DEBOUT, -Vector3.zAxis), false)
	envoyer(player, "atterrissage", {
		aire = aire.Position, nid = nid.Position, zone = c.zone, zoneId = zone.id, nom = zone.nom, chance = c.chance,
		duree = Reglages.DUREE_MARCHE, premiere = c.premiere, oeuf = c.oeuf, -- pas l'animal : il se découvre au tirage
	})
	if not patienter(player, c, Reglages.DUREE_MARCHE, 0) then
		return
	end
	poser(player, c, ici, true)

	local tirage = Reglages.DUREE_TIRAGE[c.oeuf]
	envoyer(player, "tirage", {
		oeuf = c.oeuf, e = c.animal.e, t = c.animal.t, m = c.animal.m, chance = c.chance, duree = tirage,
		ici = ici.Position, nid = nid.Position, zone = c.zone, premiere = c.premiere,
	})
	if not patienter(player, c, tirage, Reglages.TIRAGE_RESTE) then
		return
	end
	if Reglages.NID_JAUGE then
		local largeur = Economie.largeurNid(c.force)
		jauge(player, c, "nid", {
			periode = Reglages.PERIODE_NID, duree = Reglages.TEMPS_NID, largeur = largeur,
			centre = alea:NextNumber(largeur / 2, 1 - largeur / 2), oeuf = c.oeuf, e = c.animal.e, t = c.animal.t, m = c.animal.m,
			nid = nid.Position, maman = nid.Position - Vector3.new(0, 0, 16),
		})
	else
		prendre(player, c)
	end
end

------------------------------------------------------------------------------ Les jauges

local function tirer(player: Player, c, valeur: number)
	c.phase = "vol"
	c.valeur = valeur
	if not c.premiere then -- le tout premier lancer ne punit pas
		local zone = Economie.zoneTir(c.zone, valeur)
		c.court, c.zone = zone < c.zone, zone
	end
	task.spawn(volPuisNid, player, c)
end

function jauge(player: Player, c, phase: string, data)
	c.phase = phase
	c.jauge = data
	data.phase, data.debut = phase, workspace:GetServerTimeNow()
	envoyer(player, "jauge", data)
	task.delay(data.duree + Reglages.COMPENSATION_MAX, function()
		if vivante(player, c) and c.phase == phase then
			if phase == "lancer" then
				tirer(player, c, 1)
			else
				rater(player, c, "Trop lent !")
			end
		end
	end)
end

function Chasse.arreter(player: Player)
	local c = enCours[player]
	if not c or (c.phase ~= "lancer" and c.phase ~= "nid") or not vivante(player, c) then
		return
	end
	-- Instant où le joueur a vu le curseur : arrivée du message moins son ping, mesuré ici.
	local temps = math.max(0, workspace:GetServerTimeNow() - latence(player) - c.jauge.debut)
	local position = Economie.aiguille(temps, c.jauge.periode)
	if c.phase == "lancer" then
		tirer(player, c, Economie.valeurJauge(position))
		return
	end
	local resultat = Economie.juger(position, c.jauge.centre, c.jauge.largeur)
	if resultat == "rate" then
		task.spawn(rater, player, c, "Raté !")
	else
		envoyer(player, "jaugeFin", { resultat = resultat })
		task.spawn(prendre, player, c)
	end
end

-------------------------------------------------------------------------------- Le départ

-- La zone est la plus loin permise par la force (une de moins si le tir est trop faible).
-- canon : le meilleur possédé, il donne chance et vitesse ; montre : celui qu'on voit ; plus : chance des achats.
function Chasse.lancer(player: Player, terrain: number, force: number, canon: number, montre: number, plus: number, premiere: boolean): boolean
	local r = racine(player)
	if enCours[player] or not r then
		return false
	end
	local c = { terrain = terrain, racine = r, force = force, canon = canon, plus = plus, premiere = premiere, zone = Progression.zoneMax(force), phase = "entree" }
	enCours[player] = c
	player:SetAttribute("EnChasse", true)
	envoyer(player, "versCanon", { duree = Reglages.DUREE_NOIR })
	task.spawn(function()
		if not patienter(player, c, Reglages.DUREE_NOIR + 0.1) then
			return
		end
		local zone, pied, bouche = Progression.zone(c.zone), Carte.pied(terrain), Carte.bouche(terrain)
		poser(player, c, CFrame.lookAlong(pied + DEBOUT, -Vector3.zAxis), false)
		envoyer(player, "entreeCanon", {
			canon = montre, zone = c.zone, zoneId = zone.id, nom = zone.nom, duree = Reglages.DUREE_ENTREE,
			pied = pied, bouche = bouche, origine = Piste.aire(c.zone),
		})
		if patienter(player, c, Reglages.DUREE_ENTREE, 0) then
			poser(player, c, bouche, true)
			jauge(player, c, "lancer", { periode = Reglages.PERIODE_LANCER, duree = Reglages.TEMPS_LANCER, max = Reglages.JAUGE_MAX, faible = c.zone > 1 and not premiere })
		end
	end)
	return true
end

RunService.Heartbeat:Connect(function()
	for player, c in enCours do
		if racine(player) ~= c.racine then
			Chasse.terminer(player) -- mort, réapparition ou départ en pleine chasse
			continue
		end
		if c.vol then
			if c.vol.enAttente then
				Chasse.diriger(player, c.vol.enAttente)
			end
			avancerVol(player, c, workspace:GetServerTimeNow() - latence(player) - c.vol.debut)
		end
	end
end)

return Chasse
