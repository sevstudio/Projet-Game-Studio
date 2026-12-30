--[[
	Rôle    : détail des 70 zones de la piste, posé autour du joueur seulement : bords, décors, aire,
	          chemin et nid de la zone, repères géants, particules et lumière. Le sol, les arches et le
	          lointain sont fixes (shared/Monde). Tout est local au joueur, posé par petites tranches.
	          Spécification : DECOR_ZONES.md ; données dans shared/DecorRecettes et DecorModeles.
	          Interface : suivre(rang) = zone visée (la caméra est suivie toute seule).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Voxel = require(Shared:WaitForChild("Voxel"))
local Zones = require(Shared:WaitForChild("Zones"))
local Piste = require(Shared:WaitForChild("Piste"))
local Blocs = require(Shared:WaitForChild("Blocs"))
local Recettes = require(Shared:WaitForChild("DecorRecettes")) :: any
local Ui = require(script.Parent:WaitForChild("Ui"))

local DecorZones = {}

local V, rgb = Vector3.new, Color3.fromRGB
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()

local TRANCHE = 0.003 -- secondes de pose par image, au plus
local AU_REPOS = 2 -- zones détaillées quand le joueur est au quartier

local dossier = Instance.new("Folder")
dossier.Name = "DecorZones"
dossier.Parent = workspace

local function fiche(i: number)
	local r, z = Recettes[i], Zones[i]
	return {
		rang = i, id = z.id, B = r, sol = r.sol, mur = r.mur, accent = z.couleur, couleur = z.couleur, ciel = r.ciel,
		horizon = r.horizon or r.ciel:Lerp(BLANC, 0.45),
		nuage = r.nuage or BLANC,
		origine = Piste.aire(i),
	}
end

-- Boîte simple dans le repère de la zone (centre local), sans ombre.
local function boite(z, parent: Instance, fab, centre: Vector3, taille: Vector3, c: Color3): Part
	local p = fab(parent, "Bloc", taille, z.origine * CFrame.new(centre), c)
	p.CastShadow = false
	return p
end

------------------------------------------------------------------------- Aire, chemin et nid

-- Piste, bordures, aire, chemin et mâts : meshes de outils-3d/voxel_enclos.py, teintés par partie.
local function aire(z, parent)
	local accent, piste = z.accent, z.B.piste
	local couleurs = {}
	for i, c in piste do
		couleurs[i] = Blocs.couleur(c, z)
	end
	local base = {
		accent = accent, blanc = BLANC, mur = z.mur, murClair = z.mur:Lerp(BLANC, 0.28), sol = z.sol,
		lueur = accent:Lerp(BLANC, 0.35),
	}
	local function pieces(id: string, x: number, y: number, pz: number, tour: number, rang: number)
		local t = table.clone(base)
		t.base = couleurs[rang % #couleurs + 1]
		t.clair = if #couleurs == 2 then couleurs[2] else t.base:Lerp(BLANC, 0.2)
		t.fonce = t.base:Lerp(NOIR, 0.16)
		Blocs.village(parent, id, z.origine * CFrame.new(x, y, pz) * CFrame.Angles(0, tour, 0), false, 1, t)
	end
	for i = 0, 7 do -- la piste fait 240 studs : 8 travées de 30
		local pz = 105 - 30 * i
		pieces("s_dalle", 0, 0.1, pz, 0, if #couleurs > 2 then i else 0)
		pieces("s_bordure", 21.6, 0, pz, 0, 0)
		pieces("s_bordure", -21.6, 0, pz, math.pi, 0)
	end
	pieces("s_chemin", 0, 0.45, -30.5, 0, 0)
	pieces("s_aire", 0, 0.5, 0, 0, 0)
	pieces("s_mats", 0, 0.3, 0, 0, 0)
	-- nid : la maman et l'œuf sont posés par la chasse, le décor laisse 36 × 36 libres autour
	Blocs.poser(parent, Recettes.place.p_nid, z.origine * CFrame.new(0, 0.1, -60), 1, { id = "p_nid" })
	if z.B.grille then
		for pz = -120, 80, 40 do
			boite(z, parent, Voxel.neon, V(0, 0.4, pz), V(88, 0.2, 0.8), accent)
		end
		for _, x in { -44, -20, 20, 44 } do
			boite(z, parent, Voxel.neon, V(x, 0.4, 0), V(0.8, 0.2, 240), accent)
		end
	end
end

--------------------------------------------------------------------------- Bords de l'allée

local FLOTTANTS = {
	asteroide = true, grosAsteroide = true, petitePlanete = true, ile = true, dirigeable = true, module = true,
	ailettes = true, montgolfiere = true, immeubleInverse = true, quai = true, soucoupe = true, nuageOrage = true,
}

-- Une travée d'un côté : plaques, places « rive » et « fond » (x, y ou liste de y, décalages en z).
local function plan(z, t: number, q: number)
	local bord, mur, solC = z.B.bord, z.mur, z.sol
	local function p(x1, x2, y1, y2, c, profondeur, dz, fab)
		return { x1, x2, y1, y2, c, profondeur or 60, dz or 0, fab or Voxel.deco }
	end
	local quinze = { -15, 15 }
	if bord == "terrasses" then
		local h1, h2 = 9 + 2 * q, 23 + 4 * q
		local chapeau = z.B.chapeau or solC
		return {
			p(46, 66, -1, h1, mur), p(45, 66, h1, h1 + 1.6, chapeau),
			p(66, 120, -1, h2, mur:Lerp(NOIR, 0.25)), p(65, 120, h2, h2 + 1.6, chapeau),
		}, { 55.5, h1 + 1.6, quinze }, { 90, h2 + 1.6, { 0 } }
	elseif bord == "plat" then
		return { p(44, 46, 0, 2, mur) }, { 56, -1.4, quinze }, { 88, -1.4, { 0 } }
	elseif bord == "dunes" then
		local h = 10 + 3 * q
		return { p(47, 84, -1, 4, solC:Lerp(mur, 0.35)), p(74, 130, -1, h, solC:Lerp(mur, 0.7)) }, { 58, 4, quinze }, { 94, h, { 0 } }
	elseif bord == "eau" then
		return { p(46, 62, -2, 0, solC), p(62, 65, -2, -1, BLANC), p(78, 116, -2, 2, solC, 44) }, { 54, 0, quinze }, { 97, 2, { 0 } }
	elseif bord == "parois" then
		local h = 44 + 14 * q
		return {
			p(46, 62, -1, 5, mur:Lerp(BLANC, 0.25)), p(62, 96, -1, h, mur), p(92, 130, -1, h + 30, mur:Lerp(NOIR, 0.25)),
		}, { 53.5, 5, quinze }, { 78, h, { 0 } }
	elseif bord == "vide" then
		local function y(liste, i)
			return liste[i % 3 + 1]
		end
		local rive = { 1, 5, 9 }
		return { p(46, 47.4, -1, 1.4, z.accent, 60, 0, Voxel.neon) },
			{ 62, { y(rive, t + q), y(rive, t + q + 1) }, quinze },
			{ 104, y({ 4, 12, 24 }, t + q), { 0 } }
	elseif bord == "nuages" then
		local h = 6 + 4 * q
		return {
			p(46, 78, -3, 4, z.nuage, 54), p(74, 124, -3, h, z.nuage:Lerp(z.ciel, 0.12), 58),
			p(47, 58, 4, 7, z.nuage, 16, -26),
		}, { 60, 4, { -13, 15 } }, { 98, h, { 0 } }
	end
	error("bord inconnu : " .. tostring(bord))
end

local function travee(z, parent, t: number, cote: number)
	local rng, B, bord = z.rng, z.B, z.B.bord
	local zc = 90 - 60 * t
	local q = (t + (if cote > 0 then 1 else 0)) % 2
	local plaques, rive, fond = plan(z, t, q)

	for _, p in plaques do
		boite(z, parent, p[8], V(cote * (p[1] + p[2]) / 2, (p[3] + p[4]) / 2, zc + p[7]), V(p[2] - p[1], p[4] - p[3], p[6]), p[5])
	end

	local function rangee(liste, places, prefixe: string)
		local decalages = places[3]
		for j, dz in decalages do
			local i = t * #decalages + j - 1 + (if cote > 0 then 1 + #liste // 2 else 0)
			local rang = i % #liste + 1
			local e = liste[rang]
			local nom = e[1]
			local x, y = places[1], if type(places[2]) == "table" then places[2][j] else places[2]
			local k = (e[5] or 1) * rng:NextNumber(0.92, 1.12)
			local bateau = nom == "barque" or nom == "voilier"
			if bateau and prefixe == "r" and bord == "eau" then
				x, y = 71, -1.4
			elseif nom == "immeubleInverse" then
				y = 0
			elseif nom == "montgolfiere" then
				y += ({ 0, 10, 24 })[(t + q) % 3 + 1]
			end
			if bord == "vide" and not FLOTTANTS[nom] then
				local l, h = if prefixe == "r" then 17 else 32, if prefixe == "r" then 3 else 5
				boite(z, parent, Voxel.deco, V(cote * x, y - h / 2, zc + dz), V(l, h, l), z.mur)
			end
			-- face tournée vers l'allée, un peu vers le joueur qui arrive
			local angle = if bateau or nom == "P_moulin" then 0 else -cote * (math.pi / 2 - 0.35)
			Blocs.poser(parent, e, z.origine * CFrame.new(cote * x, y, zc + dz) * CFrame.Angles(0, angle, 0), k, {
				id = "z" .. z.rang .. "_" .. prefixe .. rang, zone = z, ombre = true, phase = rng:NextNumber(0, 6),
			})
		end
	end
	rangee(B.rive, rive, "r")
	rangee(B.fond, fond, "f")

	for _, dz in if B.semis then { -28, 28 } else {} do
		local l, h = rng:NextNumber(1.2, 2.6), rng:NextNumber(0.8, 2.2)
		z.seme += 1
		boite(z, parent, Voxel.deco, V(cote * rng:NextNumber(23, 41), h / 2, zc + dz), V(l, h, l), Blocs.couleur(B.semis[z.seme % #B.semis + 1], z))
	end
end

local function air(z, parent)
	local a, astre = z.B.air, z.B.astre
	for i = 1, if a then a[2] else 0 do
		local x = (if i % 2 == 0 then -1 else 1) * z.rng:NextNumber(90, 180)
		local cf = z.origine * CFrame.new(x, z.rng:NextNumber(120, 170), 110 - 220 * (i - 1) / a[2])
		Blocs.poser(parent, { a[1] }, cf, z.rng:NextNumber(1.6, 2.6), { id = "p_" .. a[1], anime = "Nuage", phase = i })
	end
	if astre then
		Blocs.poser(parent, { astre[1], astre[4], astre[5], astre[6] }, z.origine * CFrame.new(astre[3] * 210, 170, -90), astre[2], { id = "z" .. z.rang .. "_astre", zone = z })
	end
end

-- couleur, taille, vitesse, débit, vie, dispersion ; haut : monte depuis le sol
local PARTICULES = {
	neige = { c = BLANC, taille = 0.7, vitesse = 9, debit = 40, vie = 8, angle = 25 },
	pluie = { c = rgb(170, 200, 255), taille = 0.35, vitesse = 70, debit = 90, vie = 1.2, angle = 0 },
	feuilles = { c = rgb(120, 210, 70), taille = 0.9, vitesse = 7, debit = 14, vie = 10, angle = 40, tourne = true },
	petales = { c = rgb(255, 160, 205), taille = 0.8, vitesse = 6, debit = 26, vie = 11, angle = 40, tourne = true },
	sable = { c = "sol+", taille = 0.6, vitesse = 5, debit = 24, vie = 6, angle = 0, vent = V(14, 0, 0) },
	cendres = { c = rgb(255, 140, 50), taille = 0.6, vitesse = 7, debit = 26, vie = 8, angle = 30, haut = true, lumiere = 1 },
	bulles = { c = rgb(190, 240, 255), taille = 1, vitesse = 8, debit = 18, vie = 9, angle = 15, haut = true, transparence = 0.4 },
	etincelles = { c = "accent", taille = 0.5, vitesse = 3, debit = 20, vie = 7, angle = 60, lumiere = 1 },
}

local function particules(z, parent)
	local r = PARTICULES[z.B.particules]
	if not r or Ui.reduit() then
		return
	end
	local source = boite(z, parent, Voxel.deco, V(0, if r.haut then 1 else 75, 0), V(90, 1, 200), BLANC)
	source.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(Blocs.couleur(r.c, z))
	e.Size = NumberSequence.new(r.taille)
	e.Speed = NumberRange.new(r.vitesse)
	e.Rate = r.debit
	e.Lifetime = NumberRange.new(r.vie)
	e.SpreadAngle = Vector2.new(r.angle, r.angle)
	e.EmissionDirection = if r.haut then Enum.NormalId.Top else Enum.NormalId.Bottom
	e.Acceleration = r.vent or Vector3.zero
	e.LightEmission = r.lumiere or 0
	e.Transparency = NumberSequence.new(r.transparence or 0)
	if r.tourne then
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-90, 90)
	end
	e.Parent = source
end

---------------------------------------------------------------------------- Repères géants

-- Un par zone, en quinconce, de plus en plus grand : on les voit tous depuis les canons.
local reperes: { [number]: { modele: Model, complet: boolean } } = {}

local function repere(z, complet: boolean)
	local ancien = reperes[z.rang]
	if ancien and ancien.complet == complet then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Repere" .. z.rang
	local cote = if z.rang % 2 == 1 then 1 else -1
	local k = 1.3 + 2.5 * (z.rang - 1) / (Piste.NB - 1)
	local bas = if z.B.bord == "eau" or z.B.bord == "nuages" or z.B.bord == "vide" then -1.4 else 0
	Blocs.poser(m, z.B.repere, z.origine * CFrame.new(cote * (128 + 65 * k), bas, -20) * CFrame.Angles(0, -cote * 0.4, 0), k, {
		id = "z" .. z.rang .. "_repere", zone = z, ombre = complet, phase = z.rang, max = if complet then nil else 12,
	})
	m.Parent = dossier
	reperes[z.rang] = { modele = m, complet = complet }
	if ancien then
		ancien.modele:Destroy()
	end
end

------------------------------------------------------------------------------- Lumière

local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
local maison = {
	lumiere = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient },
	air = atmo and { Color = atmo.Color, Decay = atmo.Decay, Density = atmo.Density },
}

local function ambiance(rang: number)
	local lumiere, brume = maison.lumiere, maison.air
	if rang > 0 then
		local z = fiche(rang)
		local heure = z.B.heure
		local nuit = heure < 6 or heure > 18.5
		lumiere = {
			ClockTime = heure,
			Brightness = if nuit then 1.2 else 2.2,
			Ambient = if nuit then z.ciel:Lerp(BLANC, 0.45) else rgb(120, 122, 150),
			OutdoorAmbient = if nuit then z.horizon:Lerp(BLANC, 0.5) else rgb(150, 158, 182),
		}
		brume = { Color = z.horizon, Decay = z.horizon, Density = z.B.brume or (if nuit then 0.18 else 0.24) }
	end
	local fondu = TweenInfo.new(0.7)
	TweenService:Create(Lighting, fondu, lumiere):Play()
	if atmo and brume then
		TweenService:Create(atmo, fondu, brume):Play()
	end
end

------------------------------------------------------------------------ Suivi du joueur

local vise = 1 -- zone demandée par suivre()
local posees: { [number]: { modele: Model, etapes: { any }, fait: number, fiche: any } } = {}

-- Rangs à détailler, du plus urgent au moins urgent.
local function voulus(rang: number): { number }
	local liste = {}
	local function ajouter(i: number)
		if i >= 1 and i <= Piste.NB and not table.find(liste, i) then
			table.insert(liste, i)
		end
	end
	if rang == 0 then
		for i = 1, AU_REPOS do
			ajouter(i)
		end
	else
		ajouter(rang)
		ajouter(rang + 1)
		ajouter(rang + 2)
	end
	ajouter(vise)
	if rang == vise then
		ajouter(rang - 1)
	end
	return liste
end

local function commencer(i: number)
	local z = fiche(i) :: any
	z.rng, z.seme = Random.new(i), 0
	local m = Instance.new("Model")
	m.Name = "Zone" .. i
	m.Parent = dossier
	local etapes = { { aire } }
	for t = 0, 3 do
		table.insert(etapes, { travee, t, -1 })
		table.insert(etapes, { travee, t, 1 })
	end
	table.insert(etapes, { function()
		repere(z, true)
	end })
	table.insert(etapes, { air })
	table.insert(etapes, { particules })
	posees[i] = { modele = m, etapes = etapes, fait = 0, fiche = z }
end

local function camera(): number
	return Piste.zoneA(workspace.CurrentCamera.CFrame.Position.Z)
end

-- Une erreur ne coûte que l'étape en cours.
local function poser(i: number)
	local p = posees[i]
	p.fait += 1
	local e = p.etapes[p.fait]
	local ok, err = pcall(e[1], p.fiche, p.modele, e[2], e[3])
	if not ok then
		warn(("DecorZones, zone %d : %s"):format(i, tostring(err)))
	end
end

task.spawn(function()
	local eclaire, change, loin = 0, 0, 1
	while true do
		task.wait()
		local rang = camera()
		-- en plein vol on franchit plusieurs zones par seconde : pas de lumière qui clignote
		if rang ~= eclaire and os.clock() - change > 0.8 then
			eclaire, change = rang, os.clock()
			ambiance(rang)
		end
		local liste = voulus(rang)
		for i, p in posees do
			if not table.find(liste, i) then
				posees[i] = nil
				p.modele:Destroy()
				if not Blocs.pack() then
					repere(p.fiche, false)
				end
				break -- une par image : détruire coûte aussi
			end
		end
		local fin = os.clock() + TRANCHE
		repeat
			local fait = false
			for _, i in liste do
				if not posees[i] then
					commencer(i)
				end
				if posees[i].fait < #posees[i].etapes then
					poser(i)
					fait = true
					break
				end
			end
			if not fait and loin <= Piste.NB then -- puis les grands repères, du plus proche au plus lointain
				if not reperes[loin] then
					local ok, err = pcall(repere, fiche(loin), Blocs.pack())
					if not ok then
						warn(("DecorZones, repère %d : %s"):format(loin, tostring(err)))
					end
				end
				loin += 1
				fait = true
			end
		until not fait or os.clock() > fin
	end
end)

-- Zone visée : elle est détaillée d'avance. suivre(1) : retour au quartier.
function DecorZones.suivre(rang: number)
	vise = math.clamp(rang, 1, Piste.NB)
end

-- Anciens noms, encore appelés par la mise en scène.
function DecorZones.montrer(zone: any)
	for i, z in Zones do
		if zone == i or zone == z.id then
			DecorZones.suivre(i)
		end
	end
end

function DecorZones.cacher()
	DecorZones.suivre(1)
end

return DecorZones
