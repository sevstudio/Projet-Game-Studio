--[[
	Rôle    : pose un modèle de shared/DecorModeles : le mesh voxel du pack ReplicatedStorage.ModelesZoo
	          s'il y est (outils-3d/voxel_decor.py), sinon les blocs. Néon, transparence et animations
	          restent des blocs dans les deux cas. Sert au serveur (Monde) et au client (DecorZones).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Voxel = require(script.Parent.Voxel)
local Modeles = require(script.Parent.DecorModeles) :: any
local Mesures = table.clone(require(script.Parent.DecorMesures) :: any)
local Neons = {}
for _, lot in { require(script.Parent.VillageMesures) :: any, require(script.Parent.EnclosMesures) :: any } do
	for id, m in lot.meshes do
		Mesures[id] = m
	end
	for id, n in lot.neon do
		Neons[id] = n
	end
end

local Blocs = {}

local V, rad = Vector3.new, math.rad
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()

-- c = Color3, nom de Voxel.C, « sol » « mur » « accent » (zone) ou « a » « b » « c » (modèle), puis + ou -.
function Blocs.couleur(c: any, zone: any, modele: any): Color3
	if typeof(c) == "Color3" then
		return c
	end
	local signe = c:match("[+-]$")
	local nom = if signe then c:sub(1, -2) else c
	local rang = if nom == "a" then 2 elseif nom == "b" then 3 elseif nom == "c" then 4 else nil
	local base = if rang then modele and modele[rang] else zone and zone[nom] or Voxel.C[nom]
	assert(base, "couleur inconnue : " .. c)
	base = Blocs.couleur(base, zone)
	return if signe then base:Lerp(if signe == "+" then BLANC else NOIR, 0.25) else base
end

local PLEIN = { V(1, 1, 1) }
local ROND = { V(1, 1, 0.68), V(0.68, 1, 1) }
local BOULE = { V(1, 0.6, 0.6), V(0.6, 1, 0.6), V(0.6, 0.6, 1), V(0.84, 0.84, 0.5), V(0.84, 0.5, 0.84), V(0.5, 0.84, 0.84) }

local function angles(r: { number }?, sx: number, sz: number): CFrame
	return if r then CFrame.Angles(rad(r[1] * sz), rad(r[2] * sx * sz), rad(r[3] * sx)) else CFrame.identity
end

-- Appelle poser(cframe, taille, ligne) pour chaque bloc ; cf = point au sol, k = échelle.
-- Même calcul que `boites` de outils-3d/voxel_decor.py : changer les deux ensemble.
local function parcourir(modele, cf: CFrame, k: number, poser)
	for _, l in modele do
		local x, y, z, taille = l[1], l[2], l[3], V(l[4], l[5], l[6])
		local formes = if l.boule then BOULE elseif l.rond then ROND else PLEIN
		local function pose(rel: CFrame, t: Vector3)
			for _, f in formes do
				poser(cf * (rel.Rotation + rel.Position * k), t * f * k, l)
			end
		end
		if l.arc then
			local rayon, n, a0, a1 = l.arc[1], l.arc[2], l.arc[3], l.arc[4]
			local pas = (a1 - a0) / (if a1 - a0 == 360 then n else math.max(1, n - 1))
			for i = 0, n - 1 do
				local a = rad(a0 + pas * i)
				local dx, dy = rayon * math.cos(a), rayon * math.sin(a)
				if l.plan == "h" then
					pose(CFrame.new(x + dx, y + taille.Y / 2, z + dy) * CFrame.Angles(0, math.pi / 2 - a, 0), taille)
				else
					pose(CFrame.new(x + dx, y + dy, z) * CFrame.Angles(0, 0, a - math.pi / 2), taille)
				end
			end
			continue
		end
		local pas, dt, miroir = l.pas or { 0, 0, 0 }, l.dt or { 0, 0, 0 }, l.m or ""
		for i = 0, (l.n or 1) - 1 do
			local t = taille + V(dt[1], dt[2], dt[3]) * i
			local px, py, pz = x + pas[1] * i, y + pas[2] * i + t.Y / 2, z + pas[3] * i
			for _, sx in if miroir:find("x") then { 1, -1 } else { 1 } do
				for _, sz in if miroir:find("z") then { 1, -1 } else { 1 } do
					pose(CFrame.new(px * sx, py, pz * sz) * angles(l.r, sx, sz), t)
				end
			end
		end
	end
end

-- L'importateur a tourné les meshes d'un demi-tour (comme les animaux, voir Creature.luau).
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)

function Blocs.pack(): boolean
	local pack = ReplicatedStorage:FindFirstChild("ModelesZoo")
	return pack ~= nil and pack:FindFirstChild("p_boutique") ~= nil
end

local connus: { [string]: any } = {}
local function meshes(id: string?): { [string]: MeshPart }?
	local pack = id and Mesures[id] and ReplicatedStorage:FindFirstChild("ModelesZoo")
	local source = pack and pack:FindFirstChild(id)
	if not source then
		return nil
	end
	if not connus[id] then
		local t = {}
		for _, p in source:GetDescendants() do
			if p:IsA("MeshPart") then
				t[p.Name:match("_(%a+)$") or ""] = p
			end
		end
		connus[id] = t
	end
	for partie in Mesures[id] do
		if not connus[id][partie] then
			connus[id] = nil -- pack incomplet (envoi en cours) : blocs, et on relira
			return nil
		end
	end
	return connus[id]
end

-- Modèle du quartier ou des enclos (outils-3d/voxel_village.py, voxel_enclos.py) : meshes et pièces lumineuses.
-- cf = point au sol, face vers +Z. teintes = { [partie] = couleur } : pièces de la piste, aux couleurs de la zone.
-- shortcut: pas de repli en blocs si le pack manque, seulement un avertissement ; le pack est dans la place.
function Blocs.village(parent: Instance, id: string, cf: CFrame, ombre: boolean?, k: number?, teintes: { [string]: Color3 }?): Model
	local e = k or 1
	local m = Voxel.modele(parent, id, cf.Position)
	local pieces = meshes(id)
	if not pieces then
		warn("[Blocs] absent de ModelesZoo : " .. id)
		return m
	end
	for partie, t in Mesures[id] do
		local p = pieces[partie]:Clone()
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = ombre ~= false
		p.Size = V(t[4], t[5], t[6]) * e
		p.CFrame = cf * CFrame.new(t[1] * e, t[2] * e, t[3] * e) * DEMI_TOUR
		if teintes then
			p.TextureID, p.Color = "", teintes[partie]
			if partie == "lueur" then
				p.Material = Enum.Material.Neon
			end
		end
		p.Parent = m
	end
	for _, l in Neons[id] or {} do
		Voxel.neon(m, "Lueur", V(l[4], l[5], l[6]) * e, cf * CFrame.new(l[1] * e, l[2] * e, l[3] * e), Color3.fromRGB(l[7], l[8], l[9]))
	end
	return m
end

-- Bloc invisible qu'on ne traverse pas.
function Blocs.mur(parent: Instance, taille: Vector3, cf: CFrame)
	local p = Voxel.brique(parent, "Mur", taille, cf, BLANC)
	p.Transparency, p.CastShadow, p.CanQuery = 1, false, false
end

-- Texte posé devant une planche de mesh : la planche est dans le mesh, ceci n'est que l'écriture.
function Blocs.texte(parent: Instance, taille: Vector3, cf: CFrame): Part
	local p = Voxel.deco(parent, "Texte", taille, cf, NOIR)
	p.Transparency, p.TopSurface = 1, Enum.SurfaceType.Smooth
	return p
end

export type Options = {
	id: string?, -- nom du mesh dans le pack
	zone: any?, -- couleurs « sol », « mur », « accent »
	ombre: boolean?,
	solide: boolean?, -- on ne passe pas au travers
	phase: number?,
	anime: string?, -- anime tout le modèle (nuages)
	max: number?, -- repli allégé : seulement les plus gros blocs
}

-- e = { nom du modèle, a, b, c }. Rend le nombre de parties posées.
function Blocs.poser(parent: Instance, e: any, cf: CFrame, k: number, options: Options?): number
	local o: Options = options or {}
	local modele = assert(Modeles[e[1]], "modèle inconnu : " .. tostring(e[1]))
	local phase = o.phase or 0
	local pieces = meshes(o.id)
	local n = 0

	local function animer(p: BasePart, genre: string, l: any)
		local axe = l.axe and cf * CFrame.new(V(l.axe[1], l.axe[2], 0) * k)
		Voxel.anime(p, genre, phase, { Ampleur = l.amp and l.amp * k, Axe = axe })
	end

	if pieces then
		for partie, m in Mesures[o.id :: string] do
			local p = pieces[partie]:Clone()
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.CastShadow = o.ombre == true
			p.Size = V(m[4], m[5], m[6]) * k
			p.CFrame = cf * CFrame.new(V(m[1], m[2], m[3]) * k) * DEMI_TOUR
			if o.anime then
				animer(p, o.anime, {})
			elseif partie ~= "corps" then
				for _, l in modele do -- pales : Tourne ; flotte : Flotte
					if l.anime == (if partie == "pales" then "Tourne" else "Flotte") and not l.neon and not l.t then
						animer(p, l.anime, l)
						break
					end
				end
			end
			p.Parent = parent
			n += 1
			if o.solide and partie == "corps" then
				local mur = Voxel.brique(parent, "Mur", p.Size * V(0.86, 1, 0.86), cf * CFrame.new(V(m[1], m[2], m[3]) * k), BLANC)
				mur.Transparency, mur.CastShadow = 1, false
			end
		end
	end

	local liste = {}
	parcourir(modele, cf, k, function(cframe, taille, l)
		if pieces and not (l.neon or l.t) or not pieces and l.fin then
			return
		end
		table.insert(liste, { cframe, taille, l })
	end)
	if o.max and not pieces and #liste > o.max then
		table.sort(liste, function(x, y)
			return x[2].X * x[2].Y * x[2].Z > y[2].X * y[2].Y * y[2].Z
		end)
	end
	for i, b in liste do
		if o.max and i > o.max then
			break
		end
		local taille, l = b[2], b[3]
		local p = (if l.neon then Voxel.neon else Voxel.deco)(parent, e[1], taille, b[1], Blocs.couleur(l[7], o.zone, e))
		if l.t then
			p.Transparency = l.t
		end
		if o.solide and not l.neon then
			p.CanCollide = true
		end
		p.CastShadow = o.ombre == true and not l.neon and math.max(taille.X, taille.Y, taille.Z) >= 8
		local genre = l.anime or o.anime
		if genre then
			animer(p, genre, l)
		end
		n += 1
	end
	return n
end

return Blocs
