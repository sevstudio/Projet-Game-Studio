--[[
	Rôle    : la maman endormie et ses œufs. Œuf d'un palier (modèle de Creature, doublé de voxels pour se
	          fissurer, s'ouvrir et éclater) ; animal en boule qui se redresse ; légendaire de la zone, couchée derrière le nid, qui respire. Chez ce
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
local Especes = require(Shared.Especes)
local Piste = require(Shared.Piste)
local Ui = require(script.Parent.Ui)

local Nid = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local BLANC = Color3.new(1, 1, 1)
local HAUT = Vector3.yAxis

------------------------------------------------------------------------------------ L'œuf

local PAS = 0.32 -- taille d'un voxel de coquille
local HAUTEUR = 3.9

-- Œuf de `palier` (1 à 5) de la zone, au centre du monde : Nid.poser le place. 3,9 studs de haut à l'échelle 1.
-- unique : l'œuf de cet animal unique, à la place de celui de la zone.
-- coquille : il va éclore ; on le double de voxels à ses couleurs, invisibles jusqu'à la casse.
-- Rend { voxels = { p, repos (depuis le pied), n (-1 à 1 dans la coquille), vu }, modele, rel }.
function Nid.oeuf(parent: Instance, zone: number, palier: number, coquille: boolean?, unique: string?): any
	local m = unique and Creature.oeufUnique(CFrame.identity, unique, parent) or Creature.oeuf(CFrame.identity, zone, palier, parent)
	local boite, dim = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * HAUTEUR / dim.Y)
	boite, dim = m:GetBoundingBox()
	local pied = boite.Position - HAUT * (dim.Y / 2)
	local oeuf = { voxels = {}, modele = m, rel = CFrame.new(-pied) * m:GetPivot(), taille = m:GetScale() } :: any
	if not coquille then
		return oeuf
	end
	local roles = {}
	for _, p in m:GetChildren() do
		roles[p:GetAttribute("Role") or "autre"] = p
	end
	local corps = roles.base or m.PrimaryPart
	local clair, fonce = if roles.clair then roles.clair.Color else corps.Color, if roles.fonce then roles.fonce.Color else corps.Color
	local rayon, centre = corps.Size / 2, corps.Position - pied
	local base = corps.Color
	if unique then -- un seul mesh, avec ses ailes et sa couronne : coquille aux couleurs de l'animal, à sa taille
		local e = Especes.parId[unique]
		base, clair, fonce = e.couleur, e.accent, e.accent
		rayon, centre = V(1.4, 1.8, 1.4), V(0, 1.8, 0)
	end
	local function dedans(v: Vector3): boolean
		local n = v / rayon
		return n:Dot(n) <= 1
	end
	local nb = rayon / PAS
	for ix = -math.ceil(nb.X), math.ceil(nb.X) do
		for iy = -math.ceil(nb.Y), math.ceil(nb.Y) do
			for iz = -math.ceil(nb.Z), math.ceil(nb.Z) do
				local v = V(ix, iy, iz) * PAS
				if dedans(v) and not (dedans(v + V(math.sign(ix), 0, 0) * PAS) and dedans(v + V(0, math.sign(iy), 0) * PAS) and dedans(v + V(0, 0, math.sign(iz)) * PAS)) then
					local n = v / rayon
					local bas = n.Y < -0.3 + 0.14 * (if (ix + iz) % 4 < 2 then 1 else -1)
					local p = Ui.nouveau("Part", {
						Anchored = true,
						CanCollide = false,
						CanQuery = false,
						CanTouch = false,
						CastShadow = false,
						Material = Enum.Material.Plastic,
						Size = Vector3.one * PAS,
						Color = if bas then clair elseif (ix * 7 + iy * 13 + iz * 5) % 11 == 0 then fonce else base,
						Transparency = 1,
					}, parent)
					table.insert(oeuf.voxels, { p = p, repos = centre + v, n = n, vu = false })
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
		if v.vu and not v.vitesse then
			v.p.Size = Vector3.one * PAS * echelle
			v.p.CFrame = pied * CFrame.new((v.repos + (if v.haut then HAUT * (oeuf.leve or 0) else Vector3.zero)) * echelle)
		end
	end
	oeuf.pied = pied
end

-- Hauteur de la fente autour de la coquille : elle en fait le tour en dents de scie. n : de -1 à 1.
local function dents(n: Vector3): number
	local a = math.atan2(n.X, n.Z) * 9 / math.pi
	return 0.22 + 0.34 * (math.abs(a % 2 - 1) - 0.5)
end

-- Fissure d'un cran de plus (1 à 5). face : -1 ou 1, côté Z tourné vers la caméra : elle part de là.
function Nid.fissurer(oeuf, etage: number, face: number)
	for _, v in oeuf.voxels do
		local n = v.n
		local tour = math.abs(math.atan2(n.X, n.Z * face)) / math.pi -- 0 devant, 1 derrière
		local ceinture = math.abs(n.Y - dents(n)) < 0.1 and tour < etage * 0.24
		local branche = etage >= 2 and n.Z * face > 0 and n.Y < 0.2 and n.Y > 0.55 - etage * 0.3
			and math.abs(math.abs(n.X) - 0.42 - 0.16 * math.sin(n.Y * 9)) < 0.09
		if (ceinture or branche) and not v.fendu and not v.vitesse then
			v.fendu = true
			v.p.Color, v.p.Transparency, v.vu = rgb(35, 25, 30), 0, true
		end
	end
end

-- La calotte se détache : le modèle laisse la place aux voxels, les fentes laissent passer la lumière.
function Nid.ouvrir(oeuf)
	if oeuf.modele then
		oeuf.modele:Destroy()
		oeuf.modele = nil
	end
	oeuf.ouvert = true
	for _, v in oeuf.voxels do
		v.vu, v.haut, v.p.Transparency = true, v.n.Y > dents(v.n), 0
		if v.fendu then
			v.p.Color, v.p.Material = rgb(255, 236, 150), Enum.Material.Neon
		end
	end
end

local function lacher(v, force: number)
	v.vitesse = ((v.n * V(1, 0.6, 1) + V(0, 0.01, 0)).Unit * math.random(6, 12) + V(0, math.random(4, 11), 0)) * force
	v.depart, v.taille, v.parti = v.p.Position, v.p.Size, os.clock()
	v.tour = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
end

-- Quelques morceaux tombent autour de la fente.
function Nid.ecailler(oeuf, nombre: number)
	for _ = 1, nombre * 6 do
		local v = oeuf.voxels[math.random(#oeuf.voxels)]
		if nombre > 0 and not v.vitesse and math.abs(v.n.Y - dents(v.n)) < 0.35 then
			lacher(v, 0.7)
			nombre -= 1
		end
	end
end

-- Tout éclate, sauf le fond de la coquille qui reste dans le nid. Nid.eclats fait voler les morceaux.
function Nid.eclater(oeuf, force: number)
	Nid.ouvrir(oeuf)
	oeuf.leve = 0
	Nid.poser(oeuf, oeuf.pied, oeuf.echelle)
	for _, v in oeuf.voxels do
		if not v.vitesse and v.n.Y > dents(v.n) - 0.8 then
			lacher(v, force)
		end
	end
end

function Nid.eclats(oeuf)
	for _, v in oeuf.voxels do
		local t = v.vitesse and os.clock() - v.parti
		if t and t < 1.3 then
			v.p.CFrame = CFrame.new(v.depart + v.vitesse * t + V(0, -16 * t * t, 0)) * angles(v.tour.X * t, v.tour.Y * t, v.tour.Z * t)
			v.p.Size = v.taille * math.max(0.02, 1 - t / 1.2)
		elseif t then
			v.p.Transparency = 1
		end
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

-- Animal en boule qui se redresse. m : posé debout, pieds à l'origine. Rend pose(base, k, souffle, echelle) :
-- k = 0 couché, 1 debout.
function Nid.lever(m: Model): (CFrame, number, number, number) -> ()
	local debout = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			debout[p] = { p.CFrame, p.Size }
		end
	end
	local pieces = coucher(m)
	return function(base, k, souffle, echelle)
		for _, d in pieces do
			local o = debout[d.p]
			local cf = d.cf:Lerp(o[1], k)
			local gonfle = if d.p.Name == "Patte" then 0 else 0.03 * souffle
			d.p.Size = d.taille:Lerp(o[2], k) * echelle * V(1, 1 + gonfle, 1)
			d.p.CFrame = base * (cf.Rotation + cf.Position * echelle * V(1, 1 + gonfle, 1))
		end
	end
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
