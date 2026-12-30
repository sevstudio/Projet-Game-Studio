--[[
	Rôle    : entraînement gratuit : le propriétaire debout sur le tapis de son coin haltère soulève
	          tout seul, une levée toutes les DUREE_LEVEE secondes. Le serveur seul décide (position,
	          chasse, gain) ; le client ne fait qu'animer d'après EntraineDebut.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Economie = require(Shared.Economie)
local Progression = require(Shared.Progression)

local Entrainement = {}

local HAUTEUR = 10 -- au-dessus ou en dessous du tapis : on n'y est plus

local function surTapis(player: Player, tapis: BasePart?): boolean
	local c = player.Character
	local racine = c and c:FindFirstChild("HumanoidRootPart")
	local humain = c and c:FindFirstChildOfClass("Humanoid")
	if not tapis or not racine or not humain or humain.Health <= 0 or player:GetAttribute("EnChasse") then
		return false
	end
	local p = tapis.CFrame:PointToObjectSpace(racine.Position)
	return math.abs(p.X) <= tapis.Size.X / 2 and math.abs(p.Z) <= tapis.Size.Z / 2 and math.abs(p.Y) < HAUTEUR
end

-- « ARRÊTER » : on ne reprend qu'après être ressorti du tapis.
function Entrainement.arreter(player: Player, s)
	if s.levee then
		s.levee, s.repos = nil, true
		player:SetAttribute("Entraine", false)
	end
end

-- Rond « ×2 » touché : accepté seulement pendant l'entraînement et tant que l'offre du serveur court.
function Entrainement.x2(player: Player, s)
	local t = workspace:GetServerTimeNow()
	if not s.levee or t > (player:GetAttribute("X2Offre") or 0) + Reglages.COMPENSATION_MAX then
		return
	end
	player:SetAttribute("X2Offre", 0)
	player:SetAttribute("X2Fin", t + Reglages.X2_DUREE)
end

-- À appeler souvent. s = session du joueur (s.levee : début de la levée en cours). Rend les niveaux gagnés.
function Entrainement.pas(player: Player, s, tapis: BasePart?): number
	if not surTapis(player, tapis) then
		s.repos = false
		if s.levee then
			s.levee = nil
			player:SetAttribute("Entraine", false)
		end
		return 0
	end
	if s.repos then
		return 0
	end
	local t = workspace:GetServerTimeNow()
	if not s.levee then
		s.levee = t
		s.x2Prochain = math.max(s.x2Prochain or 0, t + 5) -- le premier arrive vite
		player:SetAttribute("EntraineDebut", t)
		player:SetAttribute("Entraine", true)
		return 0
	end
	if t >= s.x2Prochain then
		player:SetAttribute("X2Offre", t + Reglages.X2_OFFRE)
		s.x2Prochain = t + Reglages.X2_ATTENTE
	end
	local levees = (t - s.levee) // Reglages.DUREE_LEVEE
	if levees < 1 then
		return 0
	end
	s.levee += levees * Reglages.DUREE_LEVEE -- le rythme ne dérive pas de celui du client
	local double = if t <= (player:GetAttribute("X2Fin") or 0) then 2 else 1
	return Economie.entrainer(s.profil, Progression.HALTERES[s.profil.haltere].gain * math.min(levees, 3) * double)
end

return Entrainement
