--[[
	Rôle    : point d'entrée du serveur : terrains, profils, revenus, achats et demandes du client.
	          Le serveur décide de tout ; chaque demande est revérifiée ici.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Carte = require(script.Parent.Carte)
local Zoo = require(script.Parent.Zoo)
local Chasse = require(script.Parent.Chasse)
local Profils = require(script.Parent.Profils)

if RunService:IsStudio() then
	require(Shared.Verifications)()
	print("[TycoonZoo] vérifications des formules : OK")
end

local action = Instance.new("RemoteEvent")
action.Name = "Action"
local evenement = Instance.new("RemoteEvent")
evenement.Name = "Evenement"
action.Parent = ReplicatedStorage
evenement.Parent = ReplicatedStorage

Carte.construire()

local dossiers = {}
for i = 1, 4 do
	dossiers[i] = Instance.new("Folder")
	dossiers[i].Name = "Zoo" .. i
	dossiers[i].Parent = workspace
end

-- sessions[player] = { profil, terrain, peutSauver, surBouton, jetons }
local sessions: { [Player]: any } = {}
local occupes: { [number]: Player } = {}
local alea = Random.new()

local function envoyer(player: Player, genre: string, data: any)
	if player.Parent then
		evenement:FireClient(player, genre, data)
	end
end

local function message(player: Player, texte: string)
	envoyer(player, "message", texte)
end

local function racine(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function pres(player: Player, position: Vector3): boolean
	local r = racine(player)
	return r ~= nil and (r.Position - position).Magnitude <= Reglages.DISTANCE_INTERACTION
end

local function jour(): string
	return os.date("!%Y-%m-%d")
end

local function majAttributs(player: Player)
	local p = sessions[player].profil
	player:SetAttribute("Argent", p.argent)
	player:SetAttribute("Force", p.force)
	player:SetAttribute("Revenu", Economie.revenu(p))
end

local function envoyerEtat(player: Player)
	local p = sessions[player].profil
	majAttributs(player)
	envoyer(player, "etat", {
		animaux = p.animaux, palier = p.palier, themes = p.themes, index = p.index,
		force = p.force, affiche = p.affiche, appareils = p.appareils, premierOeuf = p.premierOeuf,
		quotidienne = p.quotidienne ~= jour(),
	})
end

local agir -- défini plus bas

local function reconstruire(player: Player)
	local s = sessions[player]
	Zoo.construire(dossiers[s.terrain], s.terrain, s.profil, player, agir)
end

-- Après tout changement du profil.
local function changer(player: Player)
	reconstruire(player)
	envoyerEtat(player)
end

local function payer(player: Player, prix: number): boolean
	local p = sessions[player].profil
	if p.argent < prix then
		message(player, "Il te manque " .. Format.argent(prix - p.argent))
		return false
	end
	p.argent -= prix
	return true
end

local function reservePleine(profil): boolean
	return Economie.compter(profil, 0) >= Reglages.RESERVE_PLACES
end

local function ajouterAnimal(player: Player, espece: string, premier: boolean?)
	local p = sessions[player].profil
	local id = "a" .. p.prochainId
	p.prochainId += 1
	local a = { e = espece, p = math.floor(alea:NextNumber(Reglages.POIDS_MIN, Reglages.POIDS_MAX) * 100) / 100, z = 0 }
	p.animaux[id] = a
	p.index[espece] = true
	changer(player)
	envoyer(player, "revelation", { id = id, e = a.e, p = a.p, premier = premier })
end

Chasse.brancher(envoyer, function(player: Player, monde: number, mode: string)
	if sessions[player] then
		ajouterAnimal(player, Economie.especeDe(monde, Economie.tirerRarete(mode, alea:NextNumber())))
	end
end)

----------------------------------------------------------------------- Achats au sol et appareils

local function acheterBouton(player: Player, achat: string)
	local p = sessions[player].profil
	if achat == "palier" then
		local palier = Reglages.PALIERS[p.palier + 1]
		if not palier then
			return
		end
		if palier.monde == 2 and Economie.mondeMax(p.force) < 2 then
			message(player, "Il faut 15 de force pour ce palier")
			return
		end
		if not payer(player, palier.prix) then
			return
		end
		p.palier += 1
	elseif achat == "appareil" then
		local appareil = Reglages.APPAREILS[p.appareils + 1]
		if not appareil or not payer(player, appareil.prix) then
			return
		end
		p.appareils += 1
		message(player, appareil.nom .. " : entraîne-toi pour gagner de la force !")
	elseif achat == "affiche" then
		if p.affiche >= Reglages.AFFICHE_MAX or not payer(player, Economie.coutAffiche(p.affiche)) then
			return
		end
		p.affiche += 1
		message(player, "Plus de visiteurs ! Revenu +" .. math.floor(Reglages.AFFICHE_BONUS * 100 * p.affiche) .. " %")
	else
		return
	end
	envoyer(player, "achat", achat)
	changer(player)
end

local function entrainer(player: Player, k: number)
	local p = sessions[player].profil
	local info = Reglages.APPAREILS[k]
	if not info or k > p.appareils then
		return
	end
	local max = math.max(info.forceMax, 0)
	if p.force >= max then
		message(player, if p.appareils < #Reglages.APPAREILS then "Maximum ici : achète l'appareil suivant" else "Force maximale !")
		return
	end
	if not payer(player, Economie.coutForce(p.force)) then
		return
	end
	local avant = Economie.mondeMax(p.force)
	p.force += 1
	envoyer(player, "achat", "force")
	if Economie.mondeMax(p.force) > avant then
		message(player, "NOUVEAU MONDE : " .. Especes.MONDES[2].nom .. " ! Décor Cristal débloqué")
	else
		message(player, ("Force %d : la zone de capture du nid fait %d %%"):format(p.force, math.floor(Economie.largeurNid(p.force) * 100 + 0.5)))
	end
	changer(player)
end

--------------------------------------------------------------------------------- Invites (E)

function agir(genre: string, player: Player, k: number?)
	local s = sessions[player]
	if not s or player:GetAttribute("EnChasse") then
		return
	end
	-- seul le propriétaire du terrain agit : l'invite ne passe que si elle est dans SON zoo
	local o = Carte.origine(s.terrain)
	local r = racine(player)
	if not r or math.abs(r.Position.X - o.X) > Carte.LARGEUR / 2 + 4 then
		message(player, "Ce n'est pas ton zoo !")
		return
	end
	if genre == "portail" and pres(player, Carte.portail(s.terrain)) then
		envoyer(player, "ouvrir", "portail")
	elseif genre == "stand" and pres(player, o + Zoo.STAND) then
		envoyer(player, "ouvrir", "stand")
	elseif genre == "vente" and pres(player, o + Zoo.VENTE) then
		envoyer(player, "ouvrir", "reserve")
	elseif genre == "entrainer" and k then
		entrainer(player, k)
	end
end

----------------------------------------------------------------------------- Demandes du client

local function animal(player: Player, id: any)
	return if type(id) == "string" then sessions[player].profil.animaux[id] else nil
end

local function entier(v: any, min: number, max: number): boolean
	return type(v) == "number" and v == math.floor(v) and v >= min and v <= max
end

local demandes = {}

function demandes.demanderEtat(player)
	envoyerEtat(player)
end

function demandes.premierOeuf(player)
	local p = sessions[player].profil
	if p.premierOeuf then
		return
	end
	p.premierOeuf = true
	ajouterAnimal(player, Economie.especeDe(1, 3), true) -- garanti Rare
end

function demandes.placer(player, id, zone)
	local p = sessions[player].profil
	local a = animal(player, id)
	if not a or not entier(zone, 0, 2) or a.z == zone then
		return
	end
	if zone == 0 then
		if reservePleine(p) then
			message(player, "Réserve pleine : vends un animal")
			return
		end
	elseif Economie.compter(p, zone) >= Economie.capacite(p.palier, zone) then
		message(player, "Zone " .. zone .. " pleine ou fermée")
		return
	end
	a.z = zone
	changer(player)
end

function demandes.vendre(player, id)
	local s = sessions[player]
	local a = animal(player, id)
	if not a then
		return
	end
	if not pres(player, Carte.origine(s.terrain) + Zoo.VENTE) then
		message(player, "Va au point de vente de ton zoo")
		return
	end
	local prix = Economie.prixVente(a)
	s.profil.argent = Economie.borne(s.profil.argent + prix)
	s.profil.animaux[id] = nil
	envoyer(player, "achat", "vente")
	message(player, "Vendu : +" .. Format.argent(prix))
	changer(player)
end

-- Une seule transaction, sans attente : les animaux passent en réserve puis le décor change.
function demandes.remplacerZone(player, zone, theme)
	local p = sessions[player].profil
	if not entier(zone, 1, 2) or type(theme) ~= "string" then
		return
	end
	local t = Especes.THEMES[theme]
	if not t or p.themes[zone] == theme or Economie.capacite(p.palier, zone) == 0 then
		return
	end
	if t.monde > Economie.mondeMax(p.force) then
		message(player, "Décor débloqué avec le monde " .. t.monde)
		return
	end
	local dedans = Economie.compter(p, zone)
	if Economie.compter(p, 0) + dedans > Reglages.RESERVE_PLACES then
		message(player, "Pas assez de place en réserve pour les " .. dedans .. " animaux de cette zone")
		return
	end
	if not payer(player, Economie.prixDecor(p.palier, zone)) then
		return
	end
	for _, a in p.animaux do
		if a.z == zone then
			a.z = 0
		end
	end
	p.themes[zone] = theme
	message(player, "Nouvelle zone " .. t.nom .. " ! Tes animaux t'attendent en réserve")
	changer(player)
end

function demandes.acheterOeuf(player, monde)
	local s = sessions[player]
	local p = s.profil
	if not entier(monde, 1, 2) or monde > Economie.mondeMax(p.force) or player:GetAttribute("EnChasse") then
		return
	end
	if not pres(player, Carte.origine(s.terrain) + Zoo.STAND) then
		message(player, "Retourne au stand de ton zoo")
		return
	end
	if reservePleine(p) then
		message(player, "Réserve pleine : place ou vends un animal")
		return
	end
	if payer(player, Economie.prixOeuf(p, monde)) then
		envoyer(player, "achat", "oeuf")
		ajouterAnimal(player, Economie.especeDe(monde, Economie.tirerRarete("achat", alea:NextNumber())))
	end
end

function demandes.lancer(player, monde)
	local s = sessions[player]
	if not entier(monde, 1, 2) or monde > Economie.mondeMax(s.profil.force) then
		return
	end
	if not pres(player, Carte.portail(s.terrain)) then
		message(player, "Retourne au portail de ton zoo")
	elseif reservePleine(s.profil) then
		message(player, "Réserve pleine : place ou vends un animal")
	else
		Chasse.lancer(player, s.terrain, monde)
	end
end

function demandes.arreterJauge(player)
	Chasse.arreter(player, sessions[player].profil.force)
end

function demandes.quotidienne(player)
	local p = sessions[player].profil
	if p.quotidienne == jour() then
		return
	end
	p.quotidienne = jour()
	local gain = math.floor(math.max(Reglages.QUOTIDIENNE_MIN, Economie.revenu(p) * Reglages.QUOTIDIENNE_SECONDES))
	p.argent = Economie.borne(p.argent + gain)
	message(player, "Cadeau du jour : +" .. Format.argent(gain))
	envoyer(player, "achat", "cadeau")
	envoyerEtat(player)
end

action.OnServerEvent:Connect(function(player: Player, nom: any, a: any, b: any)
	local s = sessions[player]
	if not s or type(nom) ~= "string" or not demandes[nom] then
		return
	end
	-- limite de fréquence : un seau qui se remplit avec le temps
	local t = os.clock()
	s.jetons = math.min(Reglages.ACTIONS_PAR_SECONDE, s.jetons + (t - s.dernier) * Reglages.ACTIONS_PAR_SECONDE)
	s.dernier = t
	if s.jetons < 1 then
		return
	end
	s.jetons -= 1
	demandes[nom](player, a, b)
end)

--------------------------------------------------------------------------- Arrivée et départ

local function versSonZoo(player: Player, personnage: Model)
	local s = sessions[player]
	if not s then
		return
	end
	-- un court délai : le moteur place encore le personnage sur le point de départ
	task.delay(0.2, function()
		if personnage.Parent then
			personnage:PivotTo(CFrame.lookAlong(Carte.origine(s.terrain) + Vector3.new(0, 4, -18), Vector3.zAxis))
		end
	end)
end

local function arriver(player: Player)
	local terrain
	for i = 1, 4 do
		if not occupes[i] then
			terrain = i
			break
		end
	end
	if not terrain then
		player:Kick("Le serveur est complet (4 zoos).")
		return
	end
	occupes[terrain] = player
	local profil, peutSauver = Profils.charger(player)
	if not player.Parent then
		if occupes[terrain] == player then
			occupes[terrain] = nil
		end
		return
	end
	sessions[player] = { profil = profil, terrain = terrain, peutSauver = peutSauver, surBouton = {}, jetons = Reglages.ACTIONS_PAR_SECONDE, dernier = os.clock() }
	player:SetAttribute("Terrain", terrain)
	player:SetAttribute("EnChasse", false)
	if not peutSauver then
		message(player, "Sauvegarde indisponible : ta progression de cette session ne sera pas gardée")
	end

	-- revenus hors ligne
	if profil.horodatage > 0 then
		local absence = os.time() - profil.horodatage
		local gain = Economie.gainHorsLigne(Economie.revenu(profil), absence)
		if gain > 0 and absence > 60 then
			profil.argent = Economie.borne(profil.argent + gain)
			envoyer(player, "horsLigne", { gain = gain, secondes = math.min(absence, Reglages.HORS_LIGNE_MAX) })
		end
		profil.horodatage = os.time()
	end

	reconstruire(player)
	envoyerEtat(player)
	player.CharacterAdded:Connect(function(c)
		versSonZoo(player, c)
	end)
	if player.Character then
		versSonZoo(player, player.Character)
	end
end

local function partir(player: Player)
	Chasse.terminer(player)
	local s = sessions[player]
	sessions[player] = nil
	for i = 1, 4 do
		if occupes[i] == player then
			if s and s.peutSauver then
				Profils.sauver(player, s.profil)
			end
			dossiers[i]:ClearAllChildren()
			occupes[i] = nil
		end
	end
end

Players.PlayerAdded:Connect(arriver)
Players.PlayerRemoving:Connect(partir)
for _, player in Players:GetPlayers() do
	task.spawn(arriver, player)
end

game:BindToClose(function()
	local restants = 0
	for player, s in sessions do
		if s.peutSauver then
			restants += 1
			task.spawn(function()
				Profils.sauver(player, s.profil)
				restants -= 1
			end)
		end
	end
	while restants > 0 do
		task.wait()
	end
end)

-------------------------------------------------------------------------------- Boucles

-- Boutons au sol : le serveur regarde qui marche dessus.
task.spawn(function()
	while true do
		task.wait(0.15)
		for player, s in sessions do
			local r = racine(player)
			if r and not player:GetAttribute("EnChasse") then
				local touche = nil
				for _, b in dossiers[s.terrain]:GetChildren() do
					if b.Name == "Bouton" then
						local d = r.Position - b.Position
						if math.abs(d.X) <= 3.8 and math.abs(d.Z) <= 3.8 and math.abs(d.Y) < 7 then
							touche = b:GetAttribute("Achat")
							break
						end
					end
				end
				-- un achat par passage : il faut redescendre du bouton pour racheter
				if touche and s.surBouton ~= touche then
					s.surBouton = touche
					acheterBouton(player, touche)
				elseif not touche then
					s.surBouton = nil
				end
			end
		end
	end
end)

-- Revenus, classement, sauvegarde régulière.
local dernier = os.clock()
local depuisSauvegarde = 0
while true do
	task.wait(1)
	local t = os.clock()
	local dt = t - dernier
	dernier = t
	local lignes = {}
	for player, s in sessions do
		local revenu = Economie.revenu(s.profil)
		s.profil.argent = Economie.borne(s.profil.argent + revenu * dt)
		majAttributs(player)
		table.insert(lignes, { nom = player.DisplayName, revenu = revenu })
	end
	table.sort(lignes, function(a, b)
		return a.revenu > b.revenu
	end)
	local texte = "Classement des zoos"
	for rang, l in lignes do
		texte ..= ("\n%d. %s : %s $/s"):format(rang, l.nom, Format.nombre(l.revenu))
	end
	Carte.ecrireClassement(texte)

	depuisSauvegarde += dt
	if depuisSauvegarde >= Reglages.SAUVEGARDE_INTERVALLE then
		depuisSauvegarde = 0
		for player, s in sessions do
			local enseigne = dossiers[s.terrain]:FindFirstChild("Enseigne")
			if enseigne then
				enseigne.SurfaceGui.Revenu.Text = "Zoo de " .. player.DisplayName .. "\n" .. Format.nombre(Economie.revenu(s.profil)) .. " $/s"
			end
			if s.peutSauver then
				task.spawn(Profils.sauver, player, s.profil)
			end
		end
	end
end
