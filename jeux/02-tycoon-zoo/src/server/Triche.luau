--[[
	Rôle    : codes de triche à écrire dans le tchat pour essayer le jeu (« /codes » les liste). Réservés au
	          créateur de la place (dans Studio : tout le monde) ; le serveur vérifie qui écrit, pour les
	          autres il ne se passe rien. Même principe que CommandesTest du jeu 1.
	          Attention : l'effet est gardé dans la sauvegarde du joueur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Reglages = require(Shared.Reglages)

local FORCE_MAX = 1e4
local ARGENT_MAX = 1e60 -- de quoi tout payer, encore lisible à l'écran (« 1Nod »)

local Triche = {}

local function autorise(player: Player): boolean
	return RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
end

-- [code] = action(profil, montant) → réponse
local codes = {}

function codes.codes()
	return "/max  •  /force 50  •  /argent 10M"
end

function codes.max(p)
	p.force, p.forceXp = math.max(p.force, Progression.forceZone(Progression.NB_ZONES)), 0
	p.haltere, p.canon, p.palier = #Progression.HALTERES, #Progression.CANONS, #Reglages.PALIERS
	p.affiche = math.max(p.affiche, Reglages.VISITEURS_MAX - Reglages.VISITEURS_MIN)
	p.argent = math.max(p.argent, ARGENT_MAX)
	p.lancers = math.max(p.lancers, 2) -- le tutoriel est passé, tous les menus s'affichent
	return "Tout est au maximum !"
end

function codes.force(p, montant)
	if not montant then
		return "Écris un nombre : /force 50"
	end
	local avant = p.force
	p.force = math.min(avant + math.floor(montant), math.max(avant, FORCE_MAX))
	return "+" .. Format.nombre(p.force - avant) .. " de force"
end

function codes.argent(p, montant)
	if not montant then
		return "Écris un nombre : /argent 5000 ou /argent 10M"
	end
	p.argent = Economie.borne(p.argent + math.floor(montant))
	return "+" .. Format.argent(montant)
end

-- sessions, changer et message : ceux de Main.
function Triche.brancher(sessions: { [Player]: any }, changer: (Player) -> (), message: (Player, string) -> ())
	local dossier = Instance.new("Folder")
	dossier.Name = "Triche"
	for nom, faire in codes do
		local commande = Instance.new("TextChatCommand")
		commande.Name, commande.PrimaryAlias = nom, "/" .. nom
		commande.AutocompleteVisible = RunService:IsStudio() -- en ligne, les joueurs ne les voient pas proposés
		commande.Triggered:Connect(function(source: TextSource, texte: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			local s = player and sessions[player]
			if not player or not s or not autorise(player) then
				return
			elseif player:GetAttribute("EnChasse") then
				message(player, "Pas pendant un lancer : réécris le code au zoo")
				return
			end
			message(player, faire(s.profil, Format.lire(texte:match("^%S+%s+(%S+)") or "")))
			changer(player)
		end)
		commande.Parent = dossier
	end
	dossier.Parent = game:GetService("TextChatService")
end

return Triche
