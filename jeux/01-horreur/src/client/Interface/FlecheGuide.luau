--!strict
--[[
	Rôle    : traînée de flèches au sol, du joueur jusqu'à une cible (cercle du lobby, clé retombée, porte, dernière
	          tache). Elles forment une seule courbe, avancent en continu et suivent le vrai chemin : portes, couloirs, escalier.
	          Purement visuel : c'est l'appelant qui décide quand les montrer.
	          API : viser(cible: (() -> Vector3?)?) ; nil = cacher.
	          La fonction cible est relue à chaque image : si elle renvoie nil, les flèches se cachent.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-14 (modifié : 2026-12-29, flèches au sol à la place de celle au-dessus de la tête)
]]

local GuiService = game:GetService("GuiService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer
local ECART, PORTEE = Reglages.FLECHES_ECART, Reglages.FLECHES_PORTEE
local MARGE = 3        -- studs laissés libres devant le joueur
local HORS_CHEMIN = 9  -- studs : au-delà, le joueur a pris une autre route, on recalcule
local HORS_VUE = CFrame.new(0, -500, 0)

-- ===== Le chemin : une suite de points, avec la distance parcourue à chacun =====
type Chemin = { points: { Vector3 }, cumul: { number }, but: Vector3 }

local function mesurer(points: { Vector3 }, but: Vector3): Chemin
	local cumul = { 0 }
	for i = 2, #points do
		cumul[i] = cumul[i - 1] + (points[i] - points[i - 1]).Magnitude
	end
	return { points = points, cumul = cumul, but = but }
end

-- Où en est le joueur : distance parcourue sur le chemin, et écart avec lui
local function situer(chemin: Chemin, position: Vector3): (number, number)
	local s, ecart = 0, math.huge
	for i = 2, #chemin.points do
		local a, b = chemin.points[i - 1], chemin.points[i]
		local ab = b - a
		local t = if ab.Magnitude > 0 then math.clamp((position - a):Dot(ab) / ab:Dot(ab), 0, 1) else 0
		local d = (a + ab * t - position).Magnitude
		if d < ecart then
			s, ecart = chemin.cumul[i - 1] + ab.Magnitude * t, d
		end
	end
	return s, ecart
end

-- Le chemin calculé zigzague d'une case à l'autre : on le redécoupe en petits pas, puis chaque point se rapproche de
-- ses voisins, plusieurs fois. Reste une courbe douce, et une pente régulière dans l'escalier.
local PAS = 2
local LISSAGES = 8 -- plus : la courbe couperait les coins de mur
local MARCHE = 0.8 -- studs : dans l'escalier, au-dessus du nez des marches
local function adoucir(points: { Vector3 }): { Vector3 }
	local fins: { Vector3 } = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local n = math.max(1, math.round((b - a).Magnitude / PAS))
		for k = 0, n - 1 do
			table.insert(fins, a:Lerp(b, k / n))
		end
	end
	table.insert(fins, points[#points])
	for _ = 1, LISSAGES do
		local avant = table.clone(fins)
		for i = 2, #fins - 1 do
			fins[i] = (avant[i - 1] + avant[i] * 2 + avant[i + 1]) / 4
		end
	end
	local poses = table.clone(fins)
	for i = 2, #fins - 1 do
		local d = fins[i + 1] - fins[i - 1]
		local pente = math.abs(d.Y) / math.max(0.1, Vector3.new(d.X, 0, d.Z).Magnitude)
		poses[i] += Vector3.yAxis * MARCHE * math.min(1, pente * 3)
	end
	return poses
end

local lisse = adoucir({ Vector3.zero, Vector3.new(4, 0, 3), Vector3.new(8, 0, -3), Vector3.new(12, 0, 3), Vector3.new(16, 0, 0) })
assert(lisse[1] == Vector3.zero and lisse[#lisse] == Vector3.new(16, 0, 0) and math.abs(lisse[#lisse // 2].Z) < 1, "FlecheGuide : courbe non lissée")
local essai = mesurer({ Vector3.zero, Vector3.new(10, 0, 0), Vector3.new(10, 0, 10) }, Vector3.zero)
local sEssai, ecartEssai = situer(essai, Vector3.new(12, 0, 5))
assert(essai.cumul[3] == 20 and sEssai == 15 and ecartEssai == 2, "FlecheGuide : mesure du chemin fausse")

local rayon = RaycastParams.new()
rayon.RespectCanCollide = true
local function auSol(p: Vector3): Vector3
	local touche = workspace:Raycast(p + Vector3.yAxis * 2, -Vector3.yAxis * 12, rayon)
	return (if touche then touche.Position else p) + Vector3.yAxis * 0.25 -- au-dessus des tapis, que le rayon traverse
end

local function calculer(depart: Vector3, but: Vector3): Chemin
	local exclus: { Instance } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	rayon.FilterDescendantsInstances = exclus
	-- AgentCanJump : sans lui, l'escalier n'est pas franchissable
	local trajet = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
	local ok = pcall(trajet.ComputeAsync, trajet, depart, but)
	local points: { Vector3 } = {}
	if ok and trajet.Status == Enum.PathStatus.Success then
		for _, etape in trajet:GetWaypoints() do
			table.insert(points, auSol(etape.Position))
		end
	end
	trajet:Destroy()
	if #points < 2 then -- pas de chemin connu : au moins la bonne direction
		local pied = auSol(depart)
		points = { pied, Vector3.new(but.X, pied.Y, but.Z) }
	end
	return mesurer(adoucir(points), but)
end

-- ===== Les flèches : une tige et deux demi-pointes posées à plat, vers -Z =====
local dossier = Instance.new("Folder")
dossier.Name = "FlechesGuide"
local A_PLAT = {
	CFrame.new(0, 0, 0.6),
	CFrame.new(0.4, 0, -0.55) * CFrame.Angles(0, 0, -math.pi / 2),
	CFrame.new(-0.4, 0, -0.55) * CFrame.Angles(0, 0, math.pi / 2),
}
local TAILLES = { Vector3.new(0.5, 0.06, 1.2), Vector3.new(0.06, 0.8, 1.1), Vector3.new(0.06, 0.8, 1.1) }
local NOMBRE = math.floor(PORTEE / ECART)
local pieces: { BasePart } = {}
for _ = 1, NOMBRE do
	for i, taille in TAILLES do
		local p: BasePart = if i == 1 then Instance.new("Part") else Instance.new("WedgePart")
		p.Name = "Fleche"
		p.Size = taille
		p.Color = E.CRAIE
		p.Material = Enum.Material.Neon -- lisible dans le noir, comme une craie qui luit
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Parent = dossier
		table.insert(pieces, p)
	end
end
local places: { CFrame } = table.create(#pieces, HORS_VUE)

local cibleCourante: (() -> Vector3?)? = nil
local chemin: Chemin? = nil
local lien: RBXScriptConnection? = nil
local occupe = false
local prochain = 0 -- os.clock() du prochain calcul permis

local function pied(): Vector3?
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	return if racine and racine:IsA("BasePart") then racine.Position - Vector3.yAxis * 3 else nil
end

local function poser(c: Chemin, s: number)
	local total = c.cumul[#c.cumul]
	-- comptées depuis l'arrivée : un nouveau calcul ne les fait pas sauter
	local avance = if GuiService.ReducedMotionEnabled then 0 else (os.clock() * Reglages.FLECHES_VITESSE) % ECART
	local d = total - avance
	d -= math.max(0, math.floor((d - s - PORTEE) / ECART) + 1) * ECART -- les plus proches du joueur d'abord
	local segment = #c.points
	for n = 0, NOMBRE - 1 do
		local place, voile = HORS_VUE, 1
		if d > s + MARGE and segment >= 2 then
			while segment > 2 and c.cumul[segment - 1] > d do
				segment -= 1
			end
			local a, b = c.points[segment - 1], c.points[segment]
			local longueur = c.cumul[segment] - c.cumul[segment - 1]
			if longueur > 0.01 then
				local p = a:Lerp(b, (d - c.cumul[segment - 1]) / longueur)
				place = CFrame.lookAt(p, p + (b - a))
				voile = 0.15 + 0.6 * math.clamp((d - s) / PORTEE, 0, 1) -- s'effacent au loin
			end
		end
		for i = 1, 3 do
			local k = n * 3 + i
			places[k] = place * A_PLAT[i]
			if math.abs(pieces[k].Transparency - voile) > 0.02 then
				pieces[k].Transparency = voile
			end
		end
		d -= ECART
	end
	workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function chaqueImage()
	local position = pied()
	local but = cibleCourante and cibleCourante()
	if not (position and but) then
		dossier.Parent = nil
		return
	end
	local s, ecart = 0, math.huge
	if chemin then
		s, ecart = situer(chemin, position)
	end
	if not occupe and os.clock() >= prochain and (not chemin or ecart > HORS_CHEMIN or (chemin.but - but).Magnitude > 3) then
		occupe = true
		task.spawn(function()
			local nouveau = calculer(position + Vector3.yAxis, but)
			chemin, occupe, prochain = nouveau, false, os.clock() + 0.7
		end)
	end
	if chemin then
		poser(chemin, s)
		dossier.Parent = workspace.CurrentCamera
	end
end

local FlecheGuide = {}

function FlecheGuide.viser(cible: (() -> Vector3?)?)
	cibleCourante = cible
	chemin = nil
	if cible then
		lien = lien or RunService.RenderStepped:Connect(chaqueImage)
	elseif lien then
		lien:Disconnect()
		lien = nil
		dossier.Parent = nil
	end
end

return FlecheGuide
