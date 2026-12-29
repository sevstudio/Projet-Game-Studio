--!strict
--[[
	Rôle    : envoie un groupe dans un serveur réservé neuf de la même place : son manoir, ses taches et son
	          monstre sont à lui. Pose l'attribut « Depart » des membres et les données de téléportation
	          (partie, mode, chef = premier de la liste, membres, chasse), lues à l'arrivée par LobbyZones.
	          Utilisé par LobbyZones (départ d'un cercle) et Vies (« Rejouer »).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

export type Partie = { partie: boolean?, mode: string, chef: number, membres: { number }, chasse: boolean? }

local DepartGroupe = {}

-- surEchec : appelé si la demande de téléportation est refusée (les échecs tardifs passent par TeleportInitFailed)
function DepartGroupe.envoyer(membres: { Player }, mode: string, chasse: boolean, surEchec: (() -> ())?): Partie
	assert(#membres > 0, "DepartGroupe : groupe vide")
	local ids = {}
	for _, joueur in membres do
		table.insert(ids, joueur.UserId)
		joueur:SetAttribute("Depart", true)
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	local partie: Partie = { partie = true, mode = mode, chef = ids[1], membres = ids, chasse = chasse }
	options:SetTeleportData(partie)
	task.spawn(function()
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, membres, options)
		if not ok then
			warn("DepartGroupe : départ impossible : " .. tostring(err))
			for _, joueur in membres do
				joueur:SetAttribute("Depart", nil)
			end
			if surEchec then
				surEchec()
			end
		end
	end)
	return partie
end

return DepartGroupe
