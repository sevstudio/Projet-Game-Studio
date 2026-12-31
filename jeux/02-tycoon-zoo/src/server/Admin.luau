--[[
	Rôle    : administration. Le créateur de la place est toujours admin et lui seul nomme ou retire les
	          autres ; la liste vit dans un DataStore à part, jamais envoyée aux autres joueurs. Un admin
	          nommé peut seulement donner argent et force, avec les limites de Reglages.ADMIN_*.
	          Tout est vérifié ici : cacher le bouton chez les autres joueurs ne protège rien.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Reglages = require(Shared.Reglages)

local CLE = "liste"

local Admin = {}

local store = nil
local liste: { [string]: string } = {} -- [UserId en texte] = pseudo

local function createur(userId: number): boolean
	return game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId
end

-- « createur », « admin » ou nil.
function Admin.rang(userId: number): string?
	return if createur(userId) then "createur" elseif liste[tostring(userId)] then "admin" else nil
end

local function appliquer(player: Player)
	player:SetAttribute("Admin", Admin.rang(player.UserId)) -- lu par client/Pseudos et client/Administration
end

-- À relire de temps en temps : un admin retiré depuis un autre serveur perd ses droits ici aussi.
function Admin.charger()
	local ok, r = pcall(function()
		store = store or DataStoreService:GetDataStore("TycoonZooAdmins_v1")
		return store:GetAsync(CLE)
	end)
	if ok then
		liste = r or {}
	end
	for _, player in Players:GetPlayers() do
		appliquer(player)
	end
end

local function ecrire(id: string, nom: string?): boolean
	local ok = pcall(function()
		liste = store:UpdateAsync(CLE, function(ancienne)
			local l = ancienne or {}
			l[id] = nom
			return l
		end)
	end)
	for _, player in Players:GetPlayers() do
		appliquer(player)
	end
	return ok
end

-- La liste des admins nommés, pour la fenêtre du créateur : { { id, nom } }.
function Admin.liste(player: Player)
	local l = {}
	if createur(player.UserId) then
		for id, nom in liste do
			table.insert(l, { id = tonumber(id), nom = nom })
		end
	end
	return l
end

function Admin.nommer(player: Player, pseudo: any): string?
	if not createur(player.UserId) or type(pseudo) ~= "string" or not pseudo:match("^[%w_]+$") or #pseudo > 20 then
		return if createur(player.UserId) then "Écris un pseudo Roblox" else nil
	end
	local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, pseudo)
	if not ok or not id then
		return "Aucun joueur ne s'appelle " .. pseudo
	elseif Admin.rang(id) then
		return pseudo .. " est déjà admin"
	end
	return if ecrire(tostring(id), pseudo) then pseudo .. " est maintenant admin" else "Liste des admins indisponible, réessaie"
end

function Admin.retirer(player: Player, id: any): string?
	if not createur(player.UserId) or type(id) ~= "number" or not liste[tostring(id)] then
		return nil
	end
	local nom = liste[tostring(id)]
	return if ecrire(tostring(id), nil) then nom .. " n'est plus admin" else "Liste des admins indisponible, réessaie"
end

-- Donne à un joueur du serveur. genre : « argent » (en $) ou « force » (celle qu'on lit à l'écran).
-- s, cible : sessions du donneur et du receveur ; jour : date du jour. Rend (réponse, texte pour le receveur).
function Admin.donner(player: Player, s, cible, genre: any, montant: any, jour: string): (string?, string?)
	local rang = Admin.rang(player.UserId)
	if not rang or not cible or (genre ~= "argent" and genre ~= "force") or type(montant) ~= "number" or not (montant >= 1 and montant <= Reglages.PLAFOND) then
		return if rang then "Écris un montant : 5000, 10M…" else nil
	end
	local p = cible.profil
	local niveaux = if genre == "force" then Progression.niveau(montant) else 0
	if rang == "admin" then
		if s.profil.donsJour ~= jour then
			s.profil.donsJour, s.profil.dons = jour, 0
		end
		if s.profil.dons >= Reglages.ADMIN_DONS then
			return ("Tu as fait tes %d dons du jour"):format(Reglages.ADMIN_DONS)
		end
		s.profil.dons += 1
		montant = math.min(montant, math.max(Reglages.ADMIN_ARGENT_MIN, Economie.revenu(p) * Reglages.ADMIN_ARGENT_SECONDES))
		niveaux = math.min(niveaux, Reglages.ADMIN_NIVEAUX)
	end
	local texte
	if genre == "argent" then
		montant = math.floor(montant)
		p.argent = Economie.borne(p.argent + montant)
		texte = "+" .. Format.argent(montant)
	else
		local avant = p.force
		p.force = math.min(p.force + niveaux, Progression.NIVEAU_MAX)
		texte = "+" .. Format.entier(Progression.force(p.force) - Progression.force(avant)) .. " de force"
	end
	return texte .. " donné" .. (if rang == "admin" then (" (encore %d dons aujourd'hui)"):format(Reglages.ADMIN_DONS - s.profil.dons) else ""),
		"Cadeau d'un admin : " .. texte
end

return Admin
