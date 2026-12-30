--[[
	Rôle    : sauvegarde versionnée des profils (DataStore), avec verrou de session.
	          Sans accès à l'API (Studio), tout reste en mémoire et un warn le dit.
	          Si le chargement échoue pour de vrai, on n'écrit JAMAIS par-dessus la sauvegarde.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local VERSION = 1
local NOM_STORE = "TycoonZoo_v1"
local JETON = if game.JobId ~= "" then game.JobId else "studio-" .. tostring(os.time()) .. "-" .. tostring(math.random(1, 1e9))

local store = nil
do
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(NOM_STORE)
		s:GetAsync("test_acces")
		return s
	end)
	if ok then
		store = result
	else
		warn("[TycoonZoo] DataStore indisponible, sauvegarde en mémoire seulement : " .. tostring(result))
	end
end

local memoire = {}
local Profils = {}

local function neuf()
	return {
		v = VERSION, argent = 0, force = 0, appareils = 0, affiche = 0, palier = 0,
		themes = { "prairie", "prairie" }, animaux = {}, prochainId = 1,
		premierOeuf = false, index = {}, quotidienne = "", horodatage = 0, session = JETON,
	}
end

-- Remet les champs manquants (anciennes sauvegardes) sans toucher au reste.
local function completer(data)
	for champ, valeur in neuf() do
		if data[champ] == nil or type(data[champ]) ~= type(valeur) then
			data[champ] = valeur
		end
	end
	return data
end

local function cle(player: Player): string
	return "User_" .. player.UserId
end

-- Rend (profil, peutSauver).
function Profils.charger(player: Player): (any, boolean)
	if not store then
		return memoire[player.UserId] or neuf(), true
	end
	for essai = 1, 3 do
		local tropRecent = false
		local data
		local ok, err = pcall(function()
			store:UpdateAsync(cle(player), function(old)
				data = old or neuf()
				if type(data.v) == "number" and data.v > VERSION then
					tropRecent = true
					return nil
				end
				data = completer(data)
				data.session = JETON -- l'ancien serveur ne pourra plus écrire
				return data, { player.UserId }
			end)
		end)
		if ok and data then
			return data, not tropRecent
		end
		warn(("[TycoonZoo] chargement %d/3 raté : %s"):format(essai, tostring(err)))
		task.wait(2 ^ essai)
	end
	return neuf(), false
end

function Profils.sauver(player: Player, profil): boolean
	profil.horodatage = os.time()
	if not store then
		memoire[player.UserId] = profil
		return true
	end
	local ok, err = pcall(function()
		store:UpdateAsync(cle(player), function(old)
			if old and old.session ~= JETON then
				return nil -- un autre serveur a repris ce profil
			end
			return profil, { player.UserId }
		end)
	end)
	if not ok then
		warn("[TycoonZoo] sauvegarde ratée : " .. tostring(err))
	end
	return ok
end

Profils.enStudio = RunService:IsStudio()

return Profils
