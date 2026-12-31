--[[
	Rôle    : les deux classements de tous les serveurs réunis : le plus d'argent jamais eu et la plus
	          grande force jamais atteinte (OrderedDataStore, un nombre entier par joueur). Les admins n'y
	          sont pas. Dans Studio sans accès aux données : seulement les joueurs présents.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Admin = require(script.Parent.Admin)
local Carte = require(script.Parent.Carte)

local LIGNES = 10
local LUS = 50 -- de quoi remplir le tableau même si des admins sont devant

local Records = {}

-- L'argent monte jusqu'à 1e300, un classement ne garde que des entiers : on range son logarithme.
-- La force : le niveau, puis les rebirths pour départager.
local GENRES = {
	Argent = {
		store = "TycoonZooTopArgent_v1",
		valeur = function(p): number
			return math.floor(math.log10(math.max(p.recordArgent, 1)) * 1e12)
		end,
		texte = function(v: number): string
			return Format.argent(10 ^ (v / 1e12))
		end,
	},
	Force = {
		store = "TycoonZooTopForce_v1",
		valeur = function(p): number
			return p.recordForce * 1000 + math.min(p.rebirths, 999)
		end,
		texte = function(v: number): string
			return Format.entier(Progression.force(v // 1000))
		end,
	},
}

local memoire = { Argent = {}, Force = {} } -- [clé] = valeur, joueurs vus par ce serveur
local noms: { [number]: string } = {}

local function magasin(g): OrderedDataStore
	return DataStoreService:GetOrderedDataStore(g.store)
end

-- Avec la sauvegarde du profil. N'écrit que si le record a changé.
function Records.ecrire(player: Player, profil)
	noms[player.UserId] = player.DisplayName
	if Admin.rang(player.UserId) then
		return
	end
	for nom, g in GENRES do
		local cle, v = "User_" .. player.UserId, g.valeur(profil)
		if memoire[nom][cle] == v then
			continue
		end
		-- hors ligne (Studio), le record sert quand même au tableau de ce serveur
		local ok = pcall(function()
			magasin(g):SetAsync(cle, v)
		end)
		if ok or RunService:IsStudio() then
			memoire[nom][cle] = v
		end
	end
end

local function nomDe(id: number): string
	if not noms[id] then
		local ok, r = pcall(Players.GetNameFromUserIdAsync, Players, id)
		if not ok then
			return "Joueur" -- pas gardé : on redemandera
		end
		noms[id] = r
	end
	return noms[id]
end

-- Relit les deux tableaux et les affiche au milieu du quartier.
function Records.afficher()
	for nom, g in GENRES do
		local ok, page = pcall(function()
			return magasin(g):GetSortedAsync(false, LUS):GetCurrentPage()
		end)
		if not ok then
			page = {}
			for cle, v in memoire[nom] do
				table.insert(page, { key = cle, value = v })
			end
			table.sort(page, function(a, b)
				return a.value > b.value
			end)
		end
		local lignes = {}
		for _, e in page do
			local id = tonumber(e.key:match("^User_(%-?%d+)$"))
			if id and not Admin.rang(id) and #lignes < LIGNES then
				table.insert(lignes, { nom = nomDe(id), valeur = g.texte(e.value) })
			end
		end
		Carte.ecrireTop(nom, lignes)
	end
end

return Records
