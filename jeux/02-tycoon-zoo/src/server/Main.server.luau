--[[
	Rôle    : point d'entrée du serveur : terrains, profils, revenus, achats et demandes du client.
	          Le serveur décide de tout ; chaque demande est revérifiée ici.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Boutique = require(Shared.Boutique)
local Carte = require(script.Parent.Carte)
local Zoo = require(script.Parent.Zoo)
local Chasse = require(script.Parent.Chasse)
local Entrainement = require(script.Parent.Entrainement)
local Profils = require(script.Parent.Profils)
local Triche = require(script.Parent.Triche)
local Achats = require(script.Parent.Achats)
local Admin = require(script.Parent.Admin)
local Records = require(script.Parent.Records)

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

-- sessions[player] = { profil, terrain, peutSauver, surBouton, surPlateforme, tenu, jetons, levee, repos, passes, restreint }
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

-- Le joueur est-il dans un volume (bloc ou modèle) portant ce repère de shared/Monde ? marge = studs autour.
-- 8 studs de plus en hauteur : le volume peut n'être qu'un tapis (même calcul dans client/Inventaire).
local function dans(player: Player, repere: string, marge: number): boolean
	local r = racine(player)
	if r then
		for _, p in CollectionService:GetTagged(repere) do
			if p:IsA("PVInstance") and p:IsDescendantOf(workspace) then
				local cf, taille
				if p:IsA("Model") then
					cf, taille = p:GetBoundingBox()
				else
					cf, taille = p.CFrame, p.Size
				end
				local d, demi = cf:PointToObjectSpace(r.Position), taille / 2
				if math.abs(d.X) <= demi.X + marge and math.abs(d.Z) <= demi.Z + marge and math.abs(d.Y) <= demi.Y + 8 then
					return true
				end
			end
		end
	end
	return false
end

local function jour(): string
	return os.date("!%Y-%m-%d")
end

local function objectif(profil)
	local but = Reglages.OBJECTIFS[(profil.objectif - 1) % #Reglages.OBJECTIFS + 1]
	-- au maximum, plus de niveau à gagner ni d'objet à acheter : on demande un lancer à la place
	local fini = (but.genre == "niveau" and profil.force >= Progression.NIVEAU_MAX)
		or (but.genre == "achat" and profil.haltere >= #Progression.HALTERES and profil.canon >= #Progression.CANONS)
	return if fini then Reglages.OBJECTIFS[1] else but
end

local function prixObjectif(profil): number
	return math.floor(math.max(Reglages.OBJECTIF_MIN, Economie.revenu(profil) * Reglages.OBJECTIF_SECONDES))
end

local function majAttributs(player: Player)
	local s = sessions[player]
	local p = s.profil
	local but = objectif(p)
	local temps, reste = Economie.tempsEnCours(p.chances)
	local argentTemps, argentReste = Economie.tempsEnCours(p.argentTemps)
	local forceTemps, forceReste = Economie.tempsEnCours(p.forceTemps)
	for nom, valeur in {
		Argent = p.argent, Revenu = Economie.revenu(p),
		Force = p.force, ForceXp = p.forceXp, ForceBesoin = if p.force < Progression.NIVEAU_MAX then Progression.xpNiveau(p.force) else 0, ForceGain = Economie.gainLevee(p),
		Haltere = p.haltere, Canon = p.canon, Zone = Progression.zoneMax(p.force), Affiche = p.affiche,
		ObjectifGenre = but.genre, ObjectifFait = p.objectifFait, ObjectifTotal = but.total, ObjectifPrix = prixObjectif(p),
		-- chance des achats et cadeaux : au canon, sur les œufs de la boutique, puis la part temporaire
		ChanceCanon = Economie.chancePlus(s.passes, p.chances, true), ChanceOeuf = Economie.chancePlus(s.passes, p.chances, false),
		ChanceTemps = temps, ChanceReste = math.ceil(reste), Rebirths = p.rebirths,
		-- Revenu est sans le multiplicateur temporaire ; ForceTemps est la force affichée, ZoneTir la zone du canon
		ArgentTemps = argentTemps, ArgentReste = math.ceil(argentReste),
		ForceTemps = if forceReste > 0 then Progression.force(forceTemps) else 0, ForceReste = math.ceil(forceReste), ZoneTir = Progression.zoneMax(Economie.forceTir(p)),
	} do
		player:SetAttribute(nom, valeur) -- n'envoie rien si la valeur n'a pas changé
	end
	p.meilleurRevenu = math.max(p.meilleurRevenu, Economie.revenuPossede(p))
	p.recordArgent, p.recordForce = math.max(p.recordArgent, p.argent), math.max(p.recordForce, p.force)
end

local function envoyerEtat(player: Player)
	local s = sessions[player]
	local p = s.profil
	majAttributs(player)
	s.jour = jour()
	envoyer(player, "etat", {
		animaux = p.animaux, palier = p.palier, themes = p.themes, index = p.index,
		force = p.force, haltere = p.haltere, canon = p.canon, haltereMontre = Economie.montre(p, "haltere"), canonMontre = Economie.montre(p, "canon"), affiche = p.affiche, meilleurRevenu = p.meilleurRevenu,
		lancers = p.lancers,
		quotidienne = p.quotidienne ~= jour(), calendrier = p.calendrier, enclos3 = p.enclos3, rebirths = p.rebirths, baseUnique = Economie.baseUnique(p),
		passes = s.passes, restreint = s.restreint ~= false, -- true : ni chance, ni canon, ni argent, ni œuf du marché à vendre
		musique = p.musique, voirAutres = p.voirAutres,
	})
end

-- Objectif court en cours : le joueur vient de faire n fois « genre ».
local function progresser(player: Player, genre: string, n: number)
	local p = sessions[player].profil
	local but = objectif(p)
	if but.genre ~= genre then
		return
	end
	p.objectifFait += n
	if p.objectifFait >= but.total then
		local prix = prixObjectif(p)
		p.argent = Economie.borne(p.argent + prix)
		p.objectif += 1
		p.objectifFait = 0
		envoyer(player, "achat", "objectif")
		message(player, "Objectif réussi : +" .. Format.argent(prix))
	end
	majAttributs(player)
end

local function reconstruire(player: Player)
	local s = sessions[player]
	-- un modèle qui se construit mal ne doit bloquer ni l'achat, ni la chasse en cours, ni l'envoi de l'état
	local ok, err = pcall(Zoo.construire, dossiers[s.terrain], s.terrain, s.profil, player)
	if not ok then
		warn("[TycoonZoo] zoo : " .. tostring(err))
	end
end

-- Animal montré dans les mains (id de l'inventaire, ou nil). Chaque client l'affiche d'après EnMain.
local function tenir(player: Player, id: string?)
	local s = sessions[player]
	local a = id and s.profil.animaux[id]
	s.tenu = if a and a.z == 0 then id else nil
	player:SetAttribute("EnMain", if s.tenu then table.concat({ a.e, a.t, a.m }, ";") else "")
end

-- Après tout changement du profil.
local function changer(player: Player)
	tenir(player, sessions[player].tenu) -- vendu ou posé : plus rien en main
	Economie.majUniques(sessions[player].profil)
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

local function inventairePlein(profil): boolean
	return Economie.compter(profil, 0) >= Reglages.INVENTAIRE_PLACES
end

-- animal = { e, t, m } ; oeuf = palier ; chance = « ×N » réellement utilisé pour le tirage (nil : œuf offert) ;
-- chasse : adopté au nid.
local function ajouterAnimal(player: Player, animal, oeuf: number, chance: number?, chasse: boolean?)
	local p = sessions[player].profil
	local id = "a" .. p.prochainId
	p.prochainId += 1
	local a = { e = animal.e, t = animal.t, m = animal.m, z = 0 }
	p.animaux[id] = a
	-- shortcut: tout l'index repart dans chaque « etat » (110 Ko au pire), n'envoyer que les nouveautés s'il pèse
	p.index[table.concat({ a.e, a.t, a.m }, ";")] = true
	changer(player)
	envoyer(player, "revelation", { id = id, e = a.e, t = a.t, m = a.m, r = a.r, oeuf = oeuf, zone = Especes.parId[a.e].zone, chance = chance, chasse = chasse })
end

Chasse.brancher(envoyer, function(player: Player, animal, oeuf: number, chance: number)
	local s = sessions[player]
	if s then
		s.profil.lancers += 1
		ajouterAnimal(player, animal, oeuf, chance, true)
		progresser(player, "lancer", 1)
	end
end, function(player: Player)
	if sessions[player] then
		progresser(player, "cerceau", 1)
	end
end)

------------------------------------------------------------------------------- Achats en Robux

Achats.brancher(sessions, {
	message = message,
	livrer = function(player: Player, espece: string)
		-- jamais refusé, même inventaire plein : c'est payé
		ajouterAnimal(player, { e = espece, t = "normal", m = "normal" }, #Reglages.OEUFS)
	end,
	changer = function(player: Player, o, gain: number?)
		local p = sessions[player].profil
		if o.genre == "canon" then
			p.canonMis = o.rang -- le nouveau se montre aussitôt
			message(player, o.nom .. " : " .. o.mult .. "x plus de chance !")
			envoyer(player, "achat", "canon")
		elseif o.genre == "argentTemps" or o.genre == "forceTemps" then
			envoyer(player, "boost", { genre = if o.force then "force" else "argent", valeur = o.force or o.mult, duree = o.duree })
		elseif o.genre == "argent" or o.genre == "force" then
			envoyer(player, "boost", { genre = o.genre, valeur = gain, zone = Progression.zoneMax(p.force) })
			if o.genre == "argent" then
				envoyer(player, "achat", "cadeau")
			end
		elseif o.mult and o.genre ~= "animal" then
			envoyer(player, "chance", { mult = o.mult, duree = o.duree }) -- sans durée : pour toujours
		else
			envoyer(player, "achat", "cadeau")
		end
		changer(player)
	end,
})

----------------------------------------------------------------------- Achats au sol

local function acheterBouton(player: Player, achat: string)
	local p = sessions[player].profil
	if achat == "palier" then
		local palier = Reglages.PALIERS[p.palier + 1]
		if not palier or not payer(player, palier.prix) then
			return
		end
		p.palier += 1
	elseif achat == "enclos3" then
		if p.enclos3 or not payer(player, Reglages.ENCLOS3_PRIX) then
			return
		end
		p.enclos3 = true
		message(player, "Troisième enclos ouvert : +" .. Reglages.ENCLOS3_PLACES .. " places !")
	elseif achat == "haltere" then
		local suivant = Progression.HALTERES[p.haltere + 1]
		if not suivant or not payer(player, suivant.prix) then
			return
		end
		p.haltere += 1
		p.haltereMis = 0 -- le nouveau se montre aussitôt
		message(player, suivant.nom .. " : +" .. Format.nombre(suivant.gain * Economie.bonusXp(p)) .. " XP par levée !")
	elseif achat == "canon" then
		local suivant = Progression.CANONS[p.canon + 1]
		if not suivant or not payer(player, suivant.prix) then
			return
		end
		p.canon += 1
		p.canonMis = 0
		message(player, suivant.nom .. " : +" .. math.floor((Reglages.CANON_CHANCE - 1) * 100 + 0.5) .. " % de chance, et tu voles plus vite !")
	elseif achat == "affiche" then
		if p.affiche >= Reglages.AFFICHE_MAX or not payer(player, Economie.coutAffiche(p.affiche)) then
			return
		end
		p.affiche += 1
		message(player, "Plus de visiteurs ! Revenu ×" .. Format.nombre(Reglages.AFFICHE_MULT ^ p.affiche))
	else
		return
	end
	envoyer(player, "achat", achat)
	if achat == "haltere" or achat == "canon" then
		progresser(player, "achat", 1)
	end
	changer(player)
end

---------------------------------------------------------------------- Outil de test (Studio)

-- game.ServerStorage.TestStudio:Invoke(player, "argent", 1e6). N'existe pas en jeu publié.
if RunService:IsStudio() then
	local BORNES = {
		argent = { 0, Reglages.PLAFOND }, force = { 0, Progression.NIVEAU_MAX }, palier = { 0, #Reglages.PALIERS },
		haltere = { 1, #Progression.HALTERES }, canon = { 1, #Progression.CANONS }, rebirths = { 0, 1000 }, calendrier = { 0, 1e6 }, lancers = { 0, 1e6 },
	}
	local outil = Instance.new("BindableFunction")
	outil.Name = "TestStudio"
	outil.OnInvoke = function(player: Player, champ: string, valeur: any): boolean
		local s = sessions[player]
		if s and champ == "article" then -- un article de shared/Boutique, comme s'il était payé
			return Achats.simuler(player, valeur)
		elseif s and champ == "demain" then -- le cadeau du calendrier revient
			s.profil.quotidienne = ""
			changer(player)
			return true
		elseif s and champ == "restreint" then -- comme dans un pays où le hasard payant est interdit
			s.restreint = valeur == true
			changer(player)
			return true
		end
		if not s or not BORNES[champ] or type(valeur) ~= "number" or valeur ~= valeur then
			return false
		end
		valeur = math.clamp(valeur, BORNES[champ][1], BORNES[champ][2])
		s.profil[champ] = if champ == "argent" then valeur else math.floor(valeur)
		if champ == "force" then
			s.profil.forceXp = 0
		end
		changer(player)
		return true
	end
	outil.Parent = game:GetService("ServerStorage")
end

Triche.brancher(sessions, changer, message)

----------------------------------------------------------------------------- Demandes du client

local demandes = {}

local function animal(player: Player, id: any)
	return if type(id) == "string" then sessions[player].profil.animaux[id] else nil
end

local function entier(v: any, min: number, max: number): boolean
	return type(v) == "number" and v == math.floor(v) and v >= min and v <= max
end

function demandes.demanderEtat(player)
	envoyerEtat(player)
end

function demandes.placer(player, id, zone)
	local p = sessions[player].profil
	local a = animal(player, id)
	if player:GetAttribute("EnChasse") or not a or not entier(zone, 0, Reglages.ENCLOS) or a.z == zone then
		return
	end
	if zone == 0 then
		if inventairePlein(p) then
			message(player, "Inventaire plein : vends un animal")
			return
		end
	elseif Economie.compter(p, zone) >= Economie.capacite(p, zone) then
		message(player, "Enclos " .. zone .. " plein ou fermé")
		return
	end
	a.z = zone
	changer(player)
end

-- L'animal à montrer dans les mains ; nil : ranger.
function demandes.tenir(player, id)
	if not player:GetAttribute("EnChasse") and (id == nil or animal(player, id)) then
		tenir(player, id)
	end
end

function demandes.vendre(player, id)
	local p = sessions[player].profil
	local a = animal(player, id)
	if player:GetAttribute("EnChasse") or not a then
		return
	elseif Especes.parId[a.e].mult then
		message(player, "Un animal unique ne se vend pas")
		return
	end
	-- posé dans un enclos : vendu depuis la fenêtre « Mon zoo » ; dans les mains : au marché
	if a.z == 0 and not dans(player, "ZoneVente", 0) then
		message(player, "Va dans la zone de vente")
		return
	end
	local total = Economie.prixVente(a)
	p.argent = Economie.borne(p.argent + total)
	p.animaux[id] = nil
	envoyer(player, "vente", { total = total })
	changer(player)
end

-- Le décor change autour des animaux : ils restent dans leur enclos.
function demandes.remplacerZone(player, zone, theme)
	local p = sessions[player].profil
	if player:GetAttribute("EnChasse") or not entier(zone, 1, Reglages.ENCLOS) or type(theme) ~= "string" then
		return
	end
	local t = Especes.THEMES[theme]
	if not t or p.themes[zone] == theme or Economie.capacite(p, zone) == 0 then
		return
	end
	if not Economie.decorOuvert(theme, p.force) then
		message(player, "Décor débloqué à la zone " .. Reglages.DECOR_CRISTAL_ZONE)
		return
	end
	if not payer(player, Economie.prixDecor(p, zone)) then
		return
	end
	p.themes[zone] = theme
	message(player, "Nouveau décor " .. t.nom .. " !")
	changer(player)
end

function demandes.acheterOeuf(player)
	local p = sessions[player].profil
	if player:GetAttribute("EnChasse") then
		return
	end
	if sessions[player].restreint ~= false then -- achat au hasard : interdit dans certains pays
		message(player, "Les œufs du marché ne sont pas vendus dans ton pays. Au canon, ils sont gratuits !")
		return
	end
	if inventairePlein(p) then
		message(player, "Inventaire plein : place ou vends un animal")
		return
	end
	if payer(player, Economie.prixOeuf(p)) then
		envoyer(player, "achat", "oeuf")
		local zone = Progression.zoneMax(p.force)
		local chance = Economie.chanceZone(zone) * Reglages.CHANCE_ACHAT * Economie.chancePlus(sessions[player].passes, p.chances, false)
		local oeuf = Economie.tirerOeuf(chance, alea:NextNumber())
		ajouterAnimal(player, Economie.tirerAnimal(zone, oeuf, alea:NextNumber(), alea:NextNumber(), alea:NextNumber()), oeuf, chance)
	end
end

-- Bouton LANCER (de partout) ou plateforme « Aller au canon » : écran noir, puis le joueur est devant son canon.
function demandes.lancer(player)
	local s = sessions[player]
	local p = s.profil
	if inventairePlein(p) then
		message(player, "Inventaire plein : place ou vends un animal")
	elseif Chasse.lancer(player, s.terrain, Economie.forceTir(p), p.canon, Economie.montre(p, "canon"), Economie.chancePlus(s.passes, p.chances, true), p.lancers == 0) then
		tenir(player, nil)
	end
end

function demandes.arreterJauge(player)
	Chasse.arreter(player)
end

function demandes.acheterHaltere(player)
	if not player:GetAttribute("EnChasse") then
		acheterBouton(player, "haltere")
	end
end

function demandes.acheterCanon(player)
	if not player:GetAttribute("EnChasse") then
		acheterBouton(player, "canon")
	end
end

-- Remet un ancien haltère ou canon (genre : « haltere » ou « canon »). L'apparence seulement : Economie.montre.
function demandes.equiper(player, genre, rang)
	local p = sessions[player].profil
	local unique = genre == "canon" and Boutique.parCle["canon" .. tostring(rang)]
	if player:GetAttribute("EnChasse") or (genre ~= "haltere" and genre ~= "canon")
		or not (entier(rang, 1, p[genre]) or (unique and sessions[player].passes[unique.cle])) then
		return
	end
	p[genre .. "Mis"] = if rang == p[genre] then 0 else rang
	changer(player)
end

function demandes.x2(player)
	Entrainement.x2(player, sessions[player])
end

function demandes.arreterHaltere(player)
	Entrainement.arreter(player, sessions[player])
end

-- Fenêtre Paramètres : gardé pour la prochaine visite, sans effet sur le jeu.
function demandes.reglage(player, nom, valeur)
	local p = sessions[player].profil
	if nom == "musique" and type(valeur) == "number" and valeur == valeur then
		p.musique = math.clamp(valeur, 0, 1)
	elseif nom == "voirAutres" and type(valeur) == "boolean" then
		p.voirAutres = valeur
	end
end

-- Cadeau suivant du calendrier, un par jour (UTC).
function demandes.quotidienne(player)
	local p = sessions[player].profil
	if player:GetAttribute("EnChasse") or p.quotidienne == jour() then
		return
	end
	local cadeau = Boutique.CALENDRIER[p.calendrier % #Boutique.CALENDRIER + 1]
	p.quotidienne = jour()
	p.calendrier += 1
	if cadeau.animal and not p.index[cadeau.animal .. ";normal;normal"] then
		ajouterAnimal(player, { e = cadeau.animal, t = "normal", m = "normal" }, #Reglages.OEUFS)
	elseif cadeau.mult then
		Economie.ajouterTemps(p, "chances", cadeau.mult, cadeau.duree)
		envoyer(player, "chance", { mult = cadeau.mult, duree = cadeau.duree })
	else
		local gain = Economie.cadeau(p, cadeau.secondes)
		p.argent = Economie.borne(p.argent + gain)
		message(player, "Cadeau du jour : +" .. Format.argent(gain))
		envoyer(player, "achat", "cadeau")
	end
	envoyerEtat(player)
end

function demandes.acheterRobux(player, cle)
	Achats.proposer(player, cle, os.time() // 86400)
end

function demandes.rebirth(player)
	local p = sessions[player].profil
	if player:GetAttribute("EnChasse") or not Economie.peutRebirth(p) then
		return
	end
	Entrainement.arreter(player, sessions[player])
	Economie.rebirth(p)
	envoyer(player, "rebirth", { n = p.rebirths })
	changer(player)
end

------------------------------------------------------------------------------ Administration

local function repondre(player: Player, texte: string?)
	if texte then
		message(player, texte)
	end
	envoyer(player, "admins", Admin.liste(player))
end

function demandes.adminListe(player)
	if Admin.rang(player.UserId) then
		repondre(player)
	end
end

function demandes.adminNommer(player, pseudo)
	if Admin.rang(player.UserId) then
		repondre(player, Admin.nommer(player, pseudo))
	end
end

function demandes.adminRetirer(player, id)
	if Admin.rang(player.UserId) then
		repondre(player, Admin.retirer(player, id))
	end
end

function demandes.adminDonner(player, id, genre, montant)
	local cible = type(id) == "number" and Players:GetPlayerByUserId(id)
	if cible and cible:GetAttribute("EnChasse") then
		message(player, cible.DisplayName .. " est en plein lancer, réessaie après")
		return
	end
	local texte, recu = Admin.donner(player, sessions[player], cible and sessions[cible], genre, montant, jour())
	if texte then
		message(player, texte)
	end
	if recu then
		envoyer(cible, "achat", "cadeau")
		message(cible, recu)
		changer(cible)
	end
end

-- Les meilleurs animaux dans les enclos ouverts, les autres dans l'inventaire.
function demandes.placerMeilleurs(player)
	local p = sessions[player].profil
	if player:GetAttribute("EnChasse") then
		return
	end
	local ids = {}
	for id in p.animaux do
		table.insert(ids, id)
	end
	table.sort(ids, function(i, j)
		local x, y = Economie.revenuAnimal(p.animaux[i]), Economie.revenuAnimal(p.animaux[j])
		if x ~= y then
			return x > y
		end
		return i < j
	end)
	local places, total = {}, 0
	for z = 1, Reglages.ENCLOS do
		places[z] = Economie.capacite(p, z)
		total += places[z]
	end
	if #ids - total > Reglages.INVENTAIRE_PLACES then
		message(player, "Trop d'animaux pour ton inventaire : vends-en d'abord")
		return
	end
	local rang = 1
	for z = 1, Reglages.ENCLOS do
		for _ = 1, places[z] do
			if ids[rang] then
				p.animaux[ids[rang]].z = z
				rang += 1
			end
		end
	end
	for k = rang, #ids do
		p.animaux[ids[k]].z = 0
	end
	changer(player)
end

action.OnServerEvent:Connect(function(player: Player, nom: any, a: any, b: any, c: any)
	local s = sessions[player]
	if nom == "diriger" then
		Chasse.diriger(player, a) -- sa propre limite de fréquence, pour ne pas vider le seau des autres
		return
	end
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
	demandes[nom](player, a, b, c)
end)

--------------------------------------------------------------------------- Arrivée et départ

local SANS_SAUVEGARDE = "Sauvegarde indisponible : rien ne sera gardé. Reviens plus tard !"

local function versSonZoo(player: Player, personnage: Model)
	local s = sessions[player]
	if not s then
		return
	end
	local humain = personnage:WaitForChild("Humanoid", 5) :: Humanoid?
	if humain then
		humain.WalkSpeed = Reglages.VITESSE_MARCHE
	end
	-- un court délai : le moteur place encore le personnage sur le point de départ
	task.delay(0.2, function()
		if personnage.Parent then
			local ici = Carte.origine(s.terrain) + Vector3.new(0, 4, -18)
			personnage:PivotTo(CFrame.lookAlong(ici, Vector3.zAxis))
			envoyer(player, "arrivee", ici) -- le client tourne sa caméra vers le zoo
		end
	end)
end

local function arriver(player: Player)
	-- un partant libère son zoo aussitôt, mais il peut arriver juste après son remplaçant
	local terrain
	local limite = os.clock() + Reglages.ATTENTE_TERRAIN
	repeat
		for i = 1, 4 do
			if not occupes[i] then
				terrain = i
				break
			end
		end
		if not terrain then
			task.wait(0.2)
		end
	until terrain or os.clock() > limite or not player.Parent
	if not player.Parent then
		return
	end
	if not terrain then
		player:Kick("Le serveur est complet (4 zoos).")
		return
	end
	occupes[terrain] = player
	-- attente du verrou après un plantage : une quinzaine de secondes, à ne pas laisser muettes
	local charge = false
	task.spawn(function()
		while task.wait(2) and not charge and player.Parent do
			message(player, "Chargement de ton zoo…")
		end
	end)
	local profil, peutSauver = Profils.charger(player)
	charge = true
	if not player.Parent then
		if peutSauver then
			Profils.sauver(player, profil, true, profil.horodatage) -- rend le verrou
		end
		if occupes[terrain] == player then
			occupes[terrain] = nil
		end
		return
	end
	sessions[player] = { profil = profil, terrain = terrain, peutSauver = peutSauver, jetons = Reglages.ACTIONS_PAR_SECONDE, dernier = os.clock(), passes = {} }
	player:SetAttribute("Terrain", terrain)
	player:SetAttribute("EnChasse", false)
	player:SetAttribute("EnMain", "")
	player:SetAttribute("Admin", Admin.rang(player.UserId))
	task.spawn(function() -- Roblox répond quand il peut : le zoo n'attend pas
		local s = sessions[player]
		Achats.arriver(player, s)
		if sessions[player] ~= s then
			return
		end
		local mis = Boutique.parCle["canon" .. tostring(s.profil.canonMis)]
		if mis and not s.passes[mis.cle] then
			s.profil.canonMis = 0
		end
		changer(player)
	end)
	if not peutSauver then
		message(player, SANS_SAUVEGARDE)
	end

	-- jour 1 du calendrier : dès la première visite, tant qu'aucun cadeau n'a été pris
	if profil.calendrier == 0 then
		profil.quotidienne = ""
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
	-- le zoo est libéré avant l'écriture, qui peut durer plusieurs secondes
	for i = 1, 4 do
		if occupes[i] == player then
			Zoo.vider(dossiers[i])
			occupes[i] = nil
		end
	end
	if s and s.peutSauver then
		Profils.sauver(player, s.profil, true)
		Records.ecrire(player, s.profil)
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
				Profils.sauver(player, s.profil, true)
				restants -= 1
			end)
		end
	end
	-- aussi les écritures des joueurs déjà partis
	while restants > 0 or Profils.enEcriture() do
		task.wait()
	end
end)

-------------------------------------------------------------------------------- Boucles

-- Boutons au sol et plateforme du canon : le serveur regarde qui marche dessus.
task.spawn(function()
	while true do
		task.wait(0.15)
		local function surveiller(player: Player, s)
			local r = racine(player)
			if r and not player:GetAttribute("EnChasse") then
				local touche = nil
				for _, b in dossiers[s.terrain]:GetChildren() do
					if b.Name == "Bouton" then
						local d = r.Position - b.Position
						if Vector2.new(d.X, d.Z).Magnitude <= 3.8 and math.abs(d.Y) < 7 then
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
				-- « Aller au canon » : un départ par passage, il faut en redescendre
				local dessus = dans(player, "AllerCanon", 0)
				if dessus and not s.surPlateforme then
					demandes.lancer(player)
				end
				s.surPlateforme = dessus
			end
		end
		for player, s in sessions do
			local ok, err = pcall(surveiller, player, s)
			if not ok then
				warn("[TycoonZoo] bouton : " .. tostring(err))
			end
		end
	end
end)

-- Entraînement : le serveur regarde qui se tient sur son tapis.
task.spawn(function()
	while true do
		task.wait(0.1)
		for player, s in sessions do
			local ok, err = pcall(function()
				local zone = Progression.zoneMax(s.profil.force)
				local avant = s.profil.forceXp
				local niveaux = Entrainement.pas(player, s, dossiers[s.terrain]:FindFirstChild("ZoneForce"))
				if niveaux > 0 then
					progresser(player, "niveau", niveaux)
				end
				if niveaux > 0 or s.profil.forceXp ~= avant then
					majAttributs(player)
				end
				local nouvelle = Progression.zoneMax(s.profil.force)
				if nouvelle > zone then
					message(player, "NOUVELLE ZONE : " .. Progression.zone(nouvelle).nom .. " ! Ton canon t'y emmène")
					envoyerEtat(player)
				end
			end)
			if not ok then
				warn("[TycoonZoo] entraînement : " .. tostring(err))
			end
		end
	end
end)

-- Classements de tous les serveurs et liste des admins, une fois par minute.
task.spawn(function()
	while true do
		Admin.charger()
		Records.afficher()
		task.wait(Reglages.SAUVEGARDE_INTERVALLE)
	end
end)

-- Revenus, bonus temporaires, classement, sauvegarde régulière.
local FINIS = { chances = "Ta chance ×%d est finie", argentTemps = "Ton argent ×%d est fini", forceTemps = "Ta force en plus est finie" }
local dernier = os.clock()
local depuisSauvegarde = 0
while true do
	task.wait(1)
	local t = os.clock()
	local dt = t - dernier
	dernier = t
	local lignes = {}
	for player, s in sessions do
		local ok, err = pcall(function() -- une erreur chez un joueur ne fige pas les autres
			local revenu = Economie.revenu(s.profil)
			s.profil.argent = Economie.borne(s.profil.argent + revenu * Economie.tempsEnCours(s.profil.argentTemps) * dt)
			for _, champ in Economie.TEMPORAIRES do -- ne s'usent qu'en jeu
				local valeur, reste = Economie.tempsEnCours(s.profil[champ])
				if reste > 0 then
					s.profil[champ][tostring(valeur)] = math.max(0, reste - dt)
					if reste <= dt then
						message(player, FINIS[champ]:format(valeur))
					end
				end
			end
			majAttributs(player)
			table.insert(lignes, { nom = player.DisplayName, revenu = revenu })
		end)
		if not ok then
			warn("[TycoonZoo] revenu : " .. tostring(err))
		end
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
			if s.peutSauver then
				task.spawn(function()
					local _, repris = Profils.sauver(player, s.profil)
					Records.ecrire(player, s.profil)
					if repris then
						s.peutSauver = false
						message(player, SANS_SAUVEGARDE)
					end
				end)
			else
				message(player, SANS_SAUVEGARDE)
			end
			if s.jour and s.jour ~= jour() then
				task.spawn(envoyerEtat, player) -- le cadeau du jour réapparaît après minuit (UTC)
			end
		end
	end
end
