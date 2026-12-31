--[[
	Rôle    : sauvegarde versionnée des profils (DataStore), avec verrou de session.
	          Dans Studio sans accès à l'API : mémoire seulement, avec un warn. En jeu publié, jamais
	          de repli silencieux : sans chargement réussi, on n'écrit RIEN et le joueur est prévenu.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Economie = require(ReplicatedStorage.Shared.Economie)

local VERSION = 3
local NOM_STORE = "TycoonZoo_v1"
local VERROU = 90 -- secondes ; rafraîchi à chaque sauvegarde (toutes les 60 s)
local ESSAIS = 4
local JETON = if game.JobId ~= "" then game.JobId else "studio-" .. tostring(os.time()) .. "-" .. tostring(math.random(1, 1e9))

local studio = RunService:IsStudio()
local store = nil
do
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(NOM_STORE)
		if studio then
			s:GetAsync("test_acces")
		end
		return s
	end)
	if ok then
		store = result
	else
		warn("[TycoonZoo] DataStore indisponible : " .. tostring(result))
	end
end

local memoire = {} -- Studio seulement
local Profils = {}
local ecritures = 0 -- sauvegardes en cours : BindToClose les attend

local function neuf()
	return {
		v = VERSION, argent = 0, force = 0, forceXp = 0, haltere = 1, canon = 1, haltereMis = 0, canonMis = 0, affiche = 0, palier = 0, meilleurRevenu = 0,
		rebirths = 0, enclos3 = false, meilleurAnimal = 0, recordArgent = 0, recordForce = 0,
		chances = {}, argentTemps = {}, forceTemps = {}, recus = {}, calendrier = 0, dons = 0, donsJour = "", -- voir shared/Boutique, server/Achats et server/Admin
		themes = { "prairie", "prairie", "prairie" }, animaux = {}, ecartes = {}, prochainId = 1,
		lancers = 0, objectif = 1, objectifFait = 0, index = {}, quotidienne = "", horodatage = 0, musique = 1, voirAutres = true, session = JETON, verrou = 0,
	}
end

-- Remet les champs manquants (anciennes sauvegardes), puis retire les valeurs abîmées.
local function completer(data)
	if type(data.v) ~= "number" or data.v < VERSION then
		Economie.migrer(data)
	end
	for champ, valeur in neuf() do
		if data[champ] == nil or type(data[champ]) ~= type(valeur) then
			data[champ] = valeur
		end
	end
	return Economie.nettoyer(data)
end

local function cle(player: Player): string
	return "User_" .. player.UserId
end

-- Rend (profil, peutSauver). peutSauver = false : profil provisoire, jamais écrit.
function Profils.charger(player: Player): (any, boolean)
	if not store then
		if studio then
			return memoire[player.UserId] or neuf(), true
		end
		return neuf(), false
	end
	for essai = 1, ESSAIS do
		local data, tropRecent, occupe
		local ok, err = pcall(function()
			store:UpdateAsync(cle(player), function(old)
				data, tropRecent, occupe = nil, false, false
				local d = old or neuf()
				if type(d.v) == "number" and d.v > VERSION then
					tropRecent = true
					data = completer(d)
					return nil
				end
				-- un autre serveur écrit encore ce profil : on attend qu'il le rende
				if essai < ESSAIS and d.session ~= JETON and type(d.verrou) == "number" and os.time() - d.verrou < VERROU then
					occupe = true
					return nil
				end
				data = completer(d)
				data.session = JETON -- l'ancien serveur ne pourra plus écrire
				data.verrou = os.time()
				return data, { player.UserId }
			end)
		end)
		if ok and data then
			return data, not tropRecent
		end
		if not occupe then
			warn(("[TycoonZoo] chargement %d/%d raté : %s"):format(essai, ESSAIS, tostring(err)))
		end
		if essai < ESSAIS then
			task.wait(2 ^ essai)
		end
		if not player.Parent then
			break
		end
	end
	return neuf(), false
end

local function ecrire(player: Player, profil, liberer: boolean?): (boolean, boolean?)
	if not store then
		memoire[player.UserId] = profil
		return true
	end
	for essai = 1, if liberer then 3 else 1 do
		local repris = false
		local ok, err = pcall(function()
			store:UpdateAsync(cle(player), function(old)
				repris = false
				if old and old.session ~= JETON then
					repris = true
					return nil -- un autre serveur a repris ce profil
				end
				profil.verrou = if liberer then 0 else os.time()
				return profil, { player.UserId }
			end)
		end)
		if ok then
			return not repris, repris
		end
		warn("[TycoonZoo] sauvegarde ratée : " .. tostring(err))
		if liberer and essai < 3 then
			task.wait(2 ^ essai)
		end
	end
	return false
end

-- liberer : le joueur part, le verrou est rendu et on insiste si l'écriture rate.
-- horodatage : pour rendre un profil jamais joué sans effacer ses gains hors ligne.
-- Rend (écrit, repris) ; repris : un autre serveur tient ce profil, plus rien ne sera gardé ici.
function Profils.sauver(player: Player, profil, liberer: boolean?, horodatage: number?): (boolean, boolean?)
	profil.horodatage = horodatage or os.time()
	ecritures += 1
	local ok, ecrit, repris = pcall(ecrire, player, profil, liberer)
	ecritures -= 1
	if not ok then
		warn("[TycoonZoo] sauvegarde : " .. tostring(ecrit))
		return false
	end
	return ecrit, repris
end

function Profils.enEcriture(): boolean
	return ecritures > 0
end

return Profils
