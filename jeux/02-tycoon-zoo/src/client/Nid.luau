--[[
	Rôle    : la maman endormie et ses œufs. Œuf d'un palier (modèle de Creature, doublé de voxels pour se
	          fissurer et éclater) ; légendaire de la zone, couchée derrière le nid, qui respire. Chez ce
	          joueur seulement, du décollage au retour au zoo.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Creature = require(Shared.Creature) :: any
local Economie = require(Shared.Economie)
local Piste = require(Shared.Piste)
local Progression = require(Shared.Progression)
local Ui = require(script.Parent.Ui)

local Nid = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local BLANC = Color3.new(1, 1, 1)
local HAUT = Vector3.yAxis

------------------------------------------------------------------------------------ L'œuf

local PAS = 0.42
local RAYON = V(1.5, 1.95, 1.5)

local function dedans(v: Vector3): boolean
	local n = v / RAYON
	return n:Dot(n) <= 1
end

-- Couleurs des voxels par palier ; la zone donne l'autre couleur.
local CORPS = { rgb(255, 246, 226), rgb(255, 246, 226), rgb(190, 235, 255), rgb(255, 204, 60), rgb(255, 120, 220) }

-- Œuf de `palier` (1 à 5) de la zone, au centre du monde : Nid.poser le place. 3,9 studs de haut à l'échelle 1.
-- Rend { voxels = { p, repos (depuis le centre), vu } , modele?, rel }.
function Nid.oeuf(parent: Instance, zone: number, palier: number): any
	local teinte = Progression.zone(zone).couleur
	local corps = CORPS[palier]
	local oeuf = { voxels = {} } :: any
	if Creature.oeuf then
		local ok, m = pcall(Creature.oeuf, CFrame.identity, zone, palier, parent)
		if ok and m then
			local boite, dim = m:GetBoundingBox()
			m:ScaleTo(m:GetScale() * 2 * RAYON.Y / dim.Y)
			boite, dim = m:GetBoundingBox()
			oeuf.modele = m
			oeuf.rel = CFrame.new(-(boite.Position - HAUT * (dim.Y / 2))) * m:GetPivot()
			oeuf.taille = m:GetScale()
		else
			warn("Nid, œuf : " .. tostring(m))
		end
	end
	for ix = -4, 4 do
		for iy = -5, 5 do
			for iz = -4, 4 do
				local v = V(ix, iy, iz) * PAS
				local bord = dedans(v) and not (
					dedans(v + Vector3.xAxis * PAS) and dedans(v - Vector3.xAxis * PAS)
					and dedans(v + HAUT * PAS) and dedans(v - HAUT * PAS)
					and dedans(v + Vector3.zAxis * PAS) and dedans(v - Vector3.zAxis * PAS))
				if bord then
					local bande = math.abs(iy - math.abs((ix + iz) % 4 - 2) + 1) < 1
					local tache = (ix * 7 + iy * 13 + iz * 5) % 11 == 0
					local p = Ui.nouveau("Part", {
						Anchored = true,
						CanCollide = false,
						CanQuery = false,
						CanTouch = false,
						CastShadow = false,
						Material = if palier == 5 and bande then Enum.Material.Neon else Enum.Material.Plastic,
						TopSurface = Enum.SurfaceType.Studs,
						Size = Vector3.one * PAS,
						Color = if bande then teinte elseif tache then teinte:Lerp(BLANC, 0.3) else corps,
						Transparency = if oeuf.modele then 1 else 0, -- doublure du modèle : n'apparaît qu'à la casse
					}, parent)
					table.insert(oeuf.voxels, { p = p, repos = v, vu = not oeuf.modele, gonfle = 1 })
				end
			end
		end
	end
	return oeuf
end

-- pied : point au sol (l'œuf bascule autour).
function Nid.poser(oeuf, pied: CFrame, echelle: number)
	if oeuf.modele then
		if oeuf.echelle ~= echelle then
			oeuf.modele:ScaleTo(oeuf.taille * echelle)
		end
		oeuf.modele:PivotTo(pied * (oeuf.rel.Rotation + oeuf.rel.Position * echelle))
	end
	oeuf.echelle = echelle
	for _, v in oeuf.voxels do
		if v.vu then
			v.p.Size = Vector3.one * PAS * echelle * v.gonfle
			v.p.CFrame = pied * CFrame.new((v.repos * v.gonfle + HAUT * RAYON.Y) * echelle)
		end
	end
	oeuf.pied = pied
end

-- Fissure en zigzag, qui descend à chaque craquement. face : -1 ou 1, côté Z tourné vers la caméra.
function Nid.fissurer(oeuf, etage: number, face: number)
	for _, v in oeuf.voxels do
		local r = v.repos
		if r.Z * face > 0.4 and r.Y > 1.4 - etage * 0.9 and math.abs(r.X - 0.35 * math.sin(r.Y * 5)) < PAS * 0.6 then
			v.p.Color, v.p.Transparency, v.vu = rgb(35, 25, 30), 0, true
			if oeuf.modele then
				v.gonfle = 1.08 -- juste au-dessus de la coquille
			end
		end
	end
end

-- Lance les éclats ; Nid.eclats les déplace (t = secondes depuis l'éclatement).
function Nid.eclater(oeuf, force: number)
	if oeuf.modele then
		oeuf.modele:Destroy()
		oeuf.modele = nil
	end
	for _, v in oeuf.voxels do
		v.vu, v.p.Transparency = true, 0
	end
	Nid.poser(oeuf, oeuf.pied, oeuf.echelle)
	for _, v in oeuf.voxels do
		v.vitesse = ((v.repos * V(1, 0.6, 1)).Unit * math.random(9, 16) + V(0, math.random(3, 11), 0)) * force
		v.depart, v.taille = v.p.Position, v.p.Size
		v.tour = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
	end
end

function Nid.eclats(oeuf, t: number)
	for _, v in oeuf.voxels do
		v.p.CFrame = CFrame.new(v.depart + v.vitesse * t + V(0, -16 * t * t, 0)) * angles(v.tour.X * t, v.tour.Y * t, v.tour.Z * t)
		v.p.Size = v.taille * math.max(0.02, 1 - t / 1.2)
	end
end

function Nid.detruire(oeuf)
	if oeuf.modele then
		oeuf.modele:Destroy()
	end
	for _, v in oeuf.voxels do
		v.p:Destroy()
	end
	oeuf.voxels, oeuf.modele = {}, nil
end

--------------------------------------------------------------------------------- La maman

-- Couche un animal debout : pattes repliées sous lui, corps posé, tête basse et penchée. Rend { p, cf, taille }.
local function coucher(m: Model): { any }
	local pieces, ventre, tete = {}, math.huge, math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local bas = p.Position.Y - p.Size.Y / 2
			table.insert(pieces, { p = p, cf = p.CFrame, taille = p.Size, bas = bas })
			if p.Name == "Tete" then
				tete = math.min(tete, bas)
			elseif p.Name ~= "Patte" and p.Name ~= "Aile" and p.Name ~= "Queue" then
				ventre = math.min(ventre, bas)
			end
		end
	end
	local chute = if ventre < math.huge then math.max(0, ventre - 0.15) else 0
	local chuteTete = if tete < math.huge then math.max(chute, tete - 0.4) else chute
	for _, d in pieces do
		local nom = d.p.Name
		if nom == "Patte" then
			local h = math.max(d.taille.Y - math.max(0, chute - d.bas), d.taille.Y * 0.3)
			d.taille = V(d.taille.X * 1.1, h, d.taille.Z * 1.1)
			d.cf = d.cf.Rotation + V(d.cf.X * 1.12, math.max(0, d.bas - chute) + h / 2, d.cf.Z)
		elseif nom == "Tete" then
			d.cf = CFrame.new(d.cf.X, tete - chuteTete, d.cf.Z) * angles(rad(-5), 0, rad(9)) * CFrame.new(0, d.cf.Y - tete, 0) * d.cf.Rotation
			d.tete = true
		else
			d.cf = d.cf.Rotation + V(d.cf.X, math.max(d.cf.Y - chute, d.taille.Y / 2), d.cf.Z)
		end
	end
	return pieces
end

-- La légendaire de la zone, agrandie. base : point au sol, regard = là où elle regarde. Rend image(t).
local function maman(parent: Instance, zone: number, base: CFrame): (number) -> ()
	local m = Creature.creer(Economie.especeDe(zone, 3), 1, CFrame.identity, parent)
	local _, dim = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * math.clamp(math.min(13 / dim.Y, 20 / math.max(dim.X, dim.Z)), 1, 3.2))
	local pieces = coucher(m)
	local gueule, haut = Vector3.zero, 0
	for _, d in pieces do
		haut = math.max(haut, d.cf.Y + d.taille.Y / 2)
		if d.tete then
			gueule = V(d.cf.X, d.cf.Y + d.taille.Y / 2, d.cf.Z)
		end
	end
	if gueule == Vector3.zero then
		gueule = V(0, haut, 0)
	end
	-- « Z » qui montent de sa tête
	local ancre = Ui.nouveau("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = base * CFrame.new(gueule) }, parent)
	local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromScale(9, 9), StudsOffsetWorldSpace = V(0, 4.5, 0), LightInfluence = 0 }, ancre)
	local z = {}
	for i = 1, 3 do
		z[i] = Ui.nouveau("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = Enum.Font.MontserratBlack, Text = "Z", TextScaled = true, TextColor3 = BLANC }, gui)
		Ui.nouveau("UIStroke", { Thickness = 3, Color = rgb(40, 60, 120) }, z[i])
	end
	return function(t: number)
		local calme = Ui.reduit()
		local souffle = if calme then 0 else math.sin(t * 1.9)
		for _, d in pieces do
			local k = if d.p.Name == "Patte" then 0 elseif d.tete then 0.012 else 0.035
			d.p.Size = d.taille * V(1 + k * 0.4 * souffle, 1 + k * souffle, 1)
			d.p.CFrame = base * (d.cf.Rotation + d.cf.Position * V(1, 1 + k * souffle, 1))
		end
		for i, l in z do
			local x = if calme then i / 3 else (t * 0.42 + i / 3) % 1
			l.Position = UDim2.fromScale(0.3 + 0.45 * x + 0.06 * math.sin(x * 9), 0.95 - 0.85 * x)
			l.Size = UDim2.fromScale(0.16 + 0.26 * x, 0.16 + 0.26 * x)
			l.TextTransparency = if calme then 0 else 1 - math.sin(x * math.pi) ^ 0.6
			l.UIStroke.Transparency = l.TextTransparency
		end
	end
end

Nid.CREUX = 1.2 -- fond du nid, au-dessus du sol
Nid.BORD = V(0, 2.7, 8.2) -- l'œuf du joueur, posé sur le bord, de son côté (repère du nid)

local actuel: Folder? = nil

-- Installe la maman et ses deux petits œufs au nid de la zone, jusqu'à la fin de la chasse (s.restes).
function Nid.installer(s, zone: number)
	if actuel then
		return
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "NidEndormi"
	actuel = dossier
	local nid = Piste.nid(zone)
	local ok, vivre = pcall(maman, dossier, zone, nid * CFrame.new(1, 0.4, -12) * angles(0, rad(78), 0))
	if not ok then
		warn("Nid, maman : " .. tostring(vivre))
		vivre = nil
	end
	for i, x in { -3.6, 3.4 } do
		Nid.poser(Nid.oeuf(dossier, zone, 1), nid * CFrame.new(x, Nid.CREUX, 0.5 - i) * angles(0.12, i, 0.1 * (3 - 2 * i)), 0.8)
	end
	dossier.Parent = workspace
	local connexion = if vivre then RunService.RenderStepped:Connect(function()
		(vivre :: any)(os.clock())
	end) else nil
	table.insert(s.restes, function()
		if connexion then
			connexion:Disconnect()
		end
		dossier:Destroy()
		actuel = nil
	end)
end

return Nid
