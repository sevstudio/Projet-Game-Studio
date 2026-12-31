--[[
	Rôle    : achats en Robux (shared/Boutique). Seul endroit qui donne un achat :
	          - produits : ProcessReceipt, donné une seule fois par reçu, puis sauvegardé AVANT de dire à
	            Roblox que c'est livré ; sinon Roblox nous le redemande à la prochaine visite ;
	          - pass : la possession est demandée à Roblox à chaque arrivée, jamais gardée dans le profil.
	          Les fenêtres d'achat s'ouvrent d'ici : le serveur refuse ce qui n'a pas à être vendu.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Boutique = require(Shared.Boutique)
local Economie = require(Shared.Economie)
local Progression = require(Shared.Progression)
local Profils = require(script.Parent.Profils)

local RECUS_GARDES = 200 -- un reçu pas encore livré revient vite : inutile de garder toute l'histoire

local Achats = {}

local sessions, livrer, message, changer -- donnés par Main

local function essayer(faire: () -> any): (boolean, any)
	local ok, r
	for k = 1, 3 do
		ok, r = pcall(faire)
		if ok then
			break
		end
		task.wait(k)
	end
	return ok, r
end

-- À l'arrivée : pass possédés et règles du pays. Peut durer, à lancer à part.
function Achats.arriver(player: Player, s)
	local ok, regles = essayer(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- dans le doute, pas de vente liée au hasard
	s.restreint = not ok or regles.ArePaidRandomItemsRestricted == true
	for _, o in Boutique.parId do
		-- Roblox donne au créateur tous ses pass (chance ×1 500) : pas dans Studio, pour y voir le jeu normal
		if o.pass and not RunService:IsStudio() then
			local lu, aLui = essayer(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, o.id)
			end)
			if lu and aLui then
				s.passes[o.cle] = true
			elseif not lu then
				warn("[Achats] pass illisible : " .. tostring(aLui))
			end
		end
	end
	s.passesLus = true
end

-- Ouvre la fenêtre d'achat de Roblox. jour : numéro du jour, pour les offres du jour.
function Achats.proposer(player: Player, cle: any, jour: number)
	local s, o = sessions[player], Boutique.parCle[cle]
	if not o then
		return
	elseif not o.id then
		message(player, "Pas encore en vente : reviens bientôt !")
	elseif o.hasard and s.restreint ~= false then
		message(player, "Cet article n'est pas vendu dans ton pays")
	elseif not s.peutSauver then
		message(player, "Sauvegarde indisponible : achat bloqué pour ne rien te faire perdre")
	elseif o.pass and s.passes[cle] then
		message(player, "Tu l'as déjà !")
	elseif table.find(Boutique.OFFRES, o) and not table.find(Boutique.duJour(jour), o) then
		message(player, "Cette offre est finie")
	elseif Economie.inutile(s.profil.force, o) then
		message(player, Economie.inutile(s.profil.force, o))
	elseif o.pass then
		MarketplaceService:PromptGamePassPurchase(player, o.id)
	else
		MarketplaceService:PromptProductPurchase(player, o.id)
	end
end

-- Met le contenu d'un produit dans le profil, sans jamais attendre. Rend l'argent ou la force vraiment gagnés.
local function donner(player: Player, profil, o): number?
	if o.genre == "animal" then
		livrer(player, o.cle)
	elseif o.genre == "temps" then
		Economie.ajouterTemps(profil, "chances", o.mult, o.duree)
	elseif o.genre == "argentTemps" then
		Economie.ajouterTemps(profil, "argentTemps", o.mult, o.duree)
	elseif o.genre == "forceTemps" then
		Economie.ajouterTemps(profil, "forceTemps", Progression.niveau(o.force), o.duree)
	elseif o.genre == "argent" then
		local gain = Economie.gainArgent(Economie.revenu(profil), profil.force, o)
		profil.argent = Economie.borne(profil.argent + gain)
		return gain
	elseif o.genre == "force" then
		local avant = profil.force
		profil.force = math.min(avant + Progression.niveau(o.force), Progression.NIVEAU_MAX)
		return Progression.force(profil.force) - Progression.force(avant)
	end
	return nil
end

local function traiter(recu): Enum.ProductPurchaseDecision
	local plusTard = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(recu.PlayerId)
	local s = player and sessions[player]
	local o = Boutique.parId["produit:" .. recu.ProductId]
	if not player or not s or not s.peutSauver then
		return plusTard
	elseif not o then
		warn("[Achats] produit inconnu : " .. recu.ProductId)
		return plusTard
	end
	if not table.find(s.profil.recus, recu.PurchaseId) then
		table.insert(s.profil.recus, recu.PurchaseId)
		if #s.profil.recus > RECUS_GARDES then
			table.remove(s.profil.recus, 1)
		end
		changer(player, o, donner(player, s.profil, o))
	end
	-- pas écrit : le reçu revient ; s'il revient ici, l'achat est déjà dans le profil et on réessaie d'écrire
	return if Profils.sauver(player, s.profil) then Enum.ProductPurchaseDecision.PurchaseGranted else plusTard
end

local function obtenir(player: Player, o)
	local s = sessions[player]
	if s and not s.passes[o.cle] then
		s.passes[o.cle] = true
		changer(player, o)
	end
end

-- Studio seulement (outil TestStudio de Main) : comme si l'achat venait d'être payé.
function Achats.simuler(player: Player, cle: string): boolean
	local o = Boutique.parCle[cle]
	if o and o.pass then
		obtenir(player, o)
	elseif o and o.id then
		return traiter({ PlayerId = player.UserId, ProductId = o.id, PurchaseId = "test-" .. os.clock() }) == Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return o ~= nil
end

-- fonctions : livrer(player, espèce), message(player, texte), changer(player, article acheté, argent ou force gagnés).
function Achats.brancher(lesSessions, fonctions)
	sessions, livrer, message, changer = lesSessions, fonctions.livrer, fonctions.message, fonctions.changer
	MarketplaceService.ProcessReceipt = traiter
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, achete: boolean)
		local o = Boutique.parId["pass:" .. id]
		if achete and o then
			obtenir(player, o)
		end
	end)
end

return Achats
