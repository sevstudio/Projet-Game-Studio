--[[
	Rôle    : construit le monde fixe en voxel, workspace.Monde : quartier des zoos, place des quatre
	          canons, marché, et la piste des 70 zones (sol, arche, lointain ; le détail est posé
	          autour du joueur par client/DecorZones). Depuis la barre de commande :
	          require(game.ReplicatedStorage.Shared.Monde).construire()
	          Repères (CollectionService) : AllerCanon, ZoneVente, ZoneRayon, Vendeur, MurCanon.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Shared = script.Parent
local Voxel = require(Shared.Voxel)
local Construction = require(Shared.Construction)
local Blocs = require(Shared.Blocs)
local Piste = require(Shared.Piste)
local Zones = require(Shared.Zones)
local Recettes = require(Shared.DecorRecettes) :: any
local Village = require(Shared.VillageMesures) :: any

local C = Voxel.C
local rgb = Color3.fromRGB
local V = Vector3.new

local Monde = {}

Monde.VERSION = 9 -- à augmenter quand le décor fixe change : une place enregistrée avant sera reconstruite

Monde.LARGEUR = 90
Monde.LONGUEUR = 160

-- Troisième enclos d'un zoo, dans le repère du terrain (server/Zoo le construit une fois acheté) : derrière les
-- deux autres, au bout de l'allée. Mêmes mesures qu'eux, les meshes sont les mêmes.
Monde.ENCLOS3 = { x1 = -18, x2 = 18, z1 = 170, z2 = 246, bouton = V(0, 0, 155) }

-- Cet endroit est-il pris par un troisième enclos ? Le décor du fond s'écarte.
local function enclos3(x: number, z: number): boolean
	for i = 1, 4 do
		local dx = x - (i - 2.5) * Monde.LARGEUR
		if math.abs(dx) < 24 and z > 150 and z < 254 then
			return true
		end
	end
	return false
end

-- Origine d'un terrain : milieu de sa façade, au sol. +Z va vers le fond.
function Monde.origine(i: number): Vector3
	return V((i - 2.5) * Monde.LARGEUR, 0, 0)
end

-- Les quatre canons, au milieu, tournés vers la piste (point au sol).
function Monde.canon(i: number): Vector3
	return V((i - 2.5) * 44, 0, -130)
end

function Monde.portail(i: number): Vector3
	return Monde.canon(i) + V(0, 4, 0)
end

-- Texte et particules d'une zone : couleur de Zones, le reste dans la recette.
function Monde.zone(i: number)
	local r = Recettes[i]
	return { couleur = Zones[i].couleur, accent = Zones[i].couleur, sol = r.sol, mur = r.mur, recette = r }
end

local BORD = 330 -- falaises intérieures, à droite et à gauche
local FOND = 300 -- falaise derrière les zoos
local MUR = -168 -- mur invisible devant les canons

local JOUR = { rgb(118, 66, 108), rgb(160, 84, 88), rgb(198, 122, 82) }

-- n positions au hasard dans un rectangle, hors des endroits refusés.
local function semer(rng: Random, n: number, x1, x2, z1, z2, interdit: ((number, number) -> boolean)?, poser: (Vector3, number) -> ())
	for i = 1, n do
		for _ = 1, 8 do
			local x, z = rng:NextNumber(x1, x2), rng:NextNumber(z1, z2)
			if not interdit or not interdit(x, z) then
				poser(V(x, 0, z), i)
				break
			end
		end
	end
end

local function taches(d: Instance, rng: Random, n: number, x1, x2, z1, z2, couleurs: { Color3 }, interdit)
	semer(rng, n, x1, x2, z1, z2, interdit, function(p, i)
		-- épaisseurs différentes : deux taches qui se chevauchent ne scintillent pas
		local t = Voxel.deco(d, "Tache", V(rng:NextInteger(3, 9) * 3, 0.3, rng:NextInteger(3, 9) * 3), p + V(0, -0.14 + (i % 7) * 0.012, 0), couleurs[i % #couleurs + 1])
		t.CanQuery = false
	end)
end

-- Un texte posé à plat court le long de Z : ce quart de tour le rend lisible en arrivant des zoos.
local LISIBLE = CFrame.Angles(0, -math.pi / 2, 0)

-- Grand texte : TextScaled s'arrête à 100 pixels, donc moins de pixels par stud quand la face est haute.
local function titre(part: BasePart, face: Enum.NormalId, texte: string, hauteur: number, couleur: Color3?): SurfaceGui
	local gui = Construction.ecrire(part, face, texte, couleur).Parent :: SurfaceGui
	gui.PixelsPerStud = math.min(30, 100 / hauteur)
	return gui
end

-- Modèle fixe de la place (DecorRecettes.place). angle : 0 = face vers +Z, les zoos.
local function place3d(d: Instance, id: string, p: Vector3, angle: number, k: number, phase: number?)
	Blocs.poser(d, Recettes.place[id], CFrame.new(p) * CFrame.Angles(0, angle, 0), k, { id = id, ombre = true, solide = true, phase = phase })
end

local ARBRES = { "p_chene", "p_sapin", "p_chene", "p_cerisier" }
local function arbre(d: Instance, p: Vector3, i: number, k: number, rng: Random)
	local id = ARBRES[i % 4 + 1]
	Blocs.poser(d, Recettes.place[id], CFrame.new(p) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0), k, { id = id, ombre = true })
end

local function lampadaire(d: Instance, p: Vector3)
	Blocs.village(d, "v_lampadaire", CFrame.new(p))
end

-- cf = au sol, le banc regarde vers -Z.
local function banc(d: Instance, cf: CFrame)
	Blocs.village(d, "v_banc", cf * CFrame.Angles(0, math.pi, 0))
	Blocs.mur(d, V(7, 1.9, 2), cf * CFrame.new(0, 0.95, 0))
end

local function eclairage()
	Lighting.ClockTime = 14
	Lighting.GeographicLatitude = 25
	Lighting.Brightness = 2.2
	Lighting.Ambient = rgb(120, 122, 150)
	Lighting.OutdoorAmbient = rgb(150, 158, 182)
	Lighting.EnvironmentDiffuseScale = 0.3
	Lighting.EnvironmentSpecularScale = 0.1
	Lighting.GlobalShadows = true
	local function effet(classe: string, proprietes)
		local o = Lighting:FindFirstChildOfClass(classe) or Instance.new(classe)
		for k, v in proprietes do
			(o :: any)[k] = v
		end
		o.Parent = Lighting
	end
	-- brume bleue : au loin tout vire au bleu du ciel, jamais au gris
	effet("Atmosphere", { Density = 0.2, Offset = 0.1, Color = rgb(150, 205, 255), Decay = rgb(90, 150, 255), Glare = 0, Haze = 0 })
	effet("ColorCorrectionEffect", { Saturation = 0.22, Contrast = 0.06, Brightness = 0.02 })
	effet("BloomEffect", { Intensity = 0.35, Size = 20, Threshold = 1.6 })
	local flou = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if flou then
		flou.Enabled = false
	end
end

--------------------------------------------------------------------------- Sol et falaises

local function sols(d: Instance)
	-- mer sous la piste, jusqu'à l'horizon (2048 studs au plus par bloc)
	for x = -2048, 2048, 2048 do
		for z = 1000, Piste.entree(Piste.NB + 1) - 1500, -2048 do
			Voxel.deco(d, "Mer", V(2048, 2, 2048), V(x, -9, z), C.eau)
		end
	end
	Voxel.brique(d, "Sol", V(1100, 6, 420 - MUR), V(0, -3.2, (420 + MUR) / 2), C.herbe)
	Voxel.brique(d, "Sol", V(1100, 6, MUR - Piste.DEBUT_Z), V(0, -3.2, (MUR + Piste.DEBUT_Z) / 2), rgb(86, 208, 54))
end

-- Montagnes, falaises et cascade : meshes en coordonnées du monde (outils-3d/voxel_village.py).
local function montagnes(d: Instance, rng: Random)
	for id in Village.meshes do
		if id:sub(1, 5) == "mont_" then
			Blocs.village(d, id, CFrame.identity, false)
		end
	end
	for _, m in Village.murs do
		Blocs.mur(d, V(m[3], 90, m[4]), CFrame.new(m[1], 45, m[2]))
	end
	for i, a in Village.arbres do
		arbre(d, V(a[1], a[2], a[3]), i, rng:NextNumber(0.9, 1.5), rng)
	end
end

----------------------------------------------------------------------------- Les terrains

-- Canon à œufs : on s'approche pour se faire lancer (vers -Z). p = point au sol.
local function canon(d: Instance, p: Vector3, i: number)
	local m = Voxel.modele(d, "Canon", p)
	local teintes = { C.rouge, C.bleu, C.violet, C.orange }
	Voxel.brique(m, "Bordure", V(30, 0.6, 32), p + V(0, 0.3, 1), teintes[i])
	Voxel.brique(m, "Plateforme", V(27, 0.8, 29), p + V(0, 0.4, 1), C.grisFonce)
	for k = -6, 6 do
		Voxel.deco(m, "Bande", V(1.4, 0.2, 2), p + V(k * 2.1, 0.9, -12), if k % 2 == 0 then C.jaune else C.noir)
	end
	for _, x in { -5.4, 5.4 } do
		-- roue : trois boîtes croisées
		for _, t in { V(1.6, 7, 3.4), V(1.6, 3.4, 7), V(1.6, 5.6, 5.6) } do
			Voxel.deco(m, "Roue", t, p + V(x, 4.2, 4), C.boisFonce)
		end
		Voxel.deco(m, "Moyeu", V(2, 2, 2), p + V(x, 4.2, 4), C.orPur)
	end
	local axe = CFrame.new(p + V(0, 5.6, 3)) * CFrame.Angles(math.rad(36), 0, 0) -- la bouche monte vers -Z
	local function tube(l, longueur, z, couleur, neon: boolean?)
		local f = if neon then Voxel.neon else Voxel.deco
		f(m, "Tube", V(l, l * 0.68, longueur), axe * CFrame.new(0, 0, z), couleur)
		f(m, "Tube", V(l * 0.68, l, longueur), axe * CFrame.new(0, 0, z), couleur)
	end
	tube(6.4, 4, 2, teintes[i])
	tube(5.6, 9, -4.5, teintes[i])
	tube(6.8, 1, 0, C.orPur)
	tube(6.4, 0.8, -5, C.cyan, true)
	tube(7.2, 1.6, -9.6, C.orPur)
	tube(4.8, 0.4, -10.6, C.noir)
	Voxel.anime(Voxel.neon(m, "Etincelle", V(1.2, 1.2, 1.2), axe * CFrame.new(0, 0, -12.5), C.jaune), "Flotte", i, { Ampleur = 0.9 })
	Voxel.drapeau(m, p + V(-12.4, 0.8, 14), 11, teintes[i])
	Voxel.drapeau(m, p + V(12.4, 0.8, 14), 11, teintes[i])
end

local function terrain(d: Instance, i: number, rng: Random)
	local m = Voxel.modele(d, "Terrain" .. i)
	local o = Monde.origine(i)
	Voxel.brique(m, "Pelouse", V(Monde.LARGEUR - 1, 0.6, Monde.LONGUEUR), o + V(0, -0.1, Monde.LONGUEUR / 2), C.herbeClaire)
	for k = 0, 9 do -- damier d'herbe sur les côtés de l'allée
		local x = if k % 2 == 0 then -25 else 25
		Voxel.deco(m, "Damier", V(36, 0.2, 16), o + V(x, 0.14, 12 + (k // 2) * 32), C.herbe).CanQuery = false
	end
	for k = 0, 16 do -- jusqu'au troisième enclos
		Voxel.brique(m, "Allee", V(10, 0.3, 10), o + V(0, 0.15, 5 + k * 10), if k % 2 == 0 then C.sable else C.creme)
	end
	for _, x in { -Monde.LARGEUR / 2, Monde.LARGEUR / 2 } do
		Voxel.barriere(m, o + V(x, 0, 1), o + V(x, 0, Monde.LONGUEUR), C.blanc)
		for z = 22, 150, 32 do
			Voxel.buisson(m, o + V(x, 0, z), 0.8)
		end
	end
	for _, cote in { -1, 1 } do -- ouverte au milieu : on va jusqu'au troisième enclos
		Voxel.barriere(m, o + V(cote * 45, 0, Monde.LONGUEUR), o + V(cote * 7, 0, Monde.LONGUEUR), C.blanc)
	end
	for _, z in { 12, 68 } do
		lampadaire(m, o + V(-8, 0, z))
		lampadaire(m, o + V(5.5, 0, z))
	end
	-- parc des visiteurs, à droite de l'allée
	local p = o + V(28, 0, 53)
	Voxel.mare(m, p, 9, 9, C.gris, rng)
	Voxel.brique(m, "Colonne", V(2, 4, 2), p + V(0, 2, 0), C.blanc)
	Voxel.oeuf(m, p + V(0, 4, 0), C.blanc, C.cyan, 0.8, true)
	banc(m, CFrame.new(p + V(-11, 0, 0)) * CFrame.Angles(0, -math.pi / 2, 0))
	banc(m, CFrame.new(p + V(0, 0, 11)))
	arbre(m, p + V(12, 0, 9), 3, 0.7, rng)
	arbre(m, p + V(12, 0, -9), 3, 0.6, rng)
	for k = -2, 2 do
		Voxel.fleur(m, p + V(k * 4, 0.2, -9), nil, rng)
	end
	canon(m, Monde.canon(i), i)
	arbre(m, o + V(-40, 0, 154), 0, 1, rng)
	arbre(m, o + V(40, 0, 154), 2, 1, rng)
end

---------------------------------------------------------------------------- Rue et place

-- Le marché : quatre étals, un vendeur derrière chaque comptoir, un cercle lumineux où se placer.
-- VENDRE : on y vend l'animal tenu en main (le serveur lit ZoneVente). Les autres ouvrent leur rayon (client/Marche).
-- teinte : même personnage qu'un autre étal, vêtements d'une autre couleur.
local ETALS = {
	{ id = "oeufs", vendeur = "oeufs", texte = "VENDRE" },
	{ id = "halteres", vendeur = "halteres", texte = "HALTÈRES", rayon = 1 },
	{ id = "canons", vendeur = "canons", texte = "CANONS", rayon = 2 },
	{ id = "oeufs", vendeur = "halteres", teinte = rgb(255, 190, 90), texte = "ŒUFS", rayon = 3 },
}
local ECART_ETALS = 26

local function vendeur(m: Instance, id: string, teinte: Color3?, cf: CFrame)
	local pack = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesZoo")
	local source = pack and pack:FindFirstChild("vendeur_" .. id)
	if not source then
		warn("[Monde] vendeur absent de ModelesZoo : " .. id)
		return
	end
	local rig = source:Clone()
	local humain = rig:FindFirstChildOfClass("Humanoid")
	local racine = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local anime = rig:FindFirstChild("Animate")
	if anime then -- le client (client/Marche) joue ces animations
		for _, nom in { "idle", "wave" } do
			local a = anime:FindFirstChild(nom) and anime[nom]:FindFirstChildOfClass("Animation")
			rig:SetAttribute(nom, a and a.AnimationId)
		end
		anime:Destroy()
	end
	for _, habit in if teinte then rig:GetChildren() else {} do
		if habit:IsA("Shirt") or habit:IsA("Pants") then
			habit.Color3 = teinte
		end
	end
	humain.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	racine.Anchored = true
	rig:PivotTo(cf * CFrame.new(0, humain.HipHeight + racine.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0))
	CollectionService:AddTag(rig, "Vendeur")
	rig.Parent = m
end

local function boutique(d: Instance, p: Vector3)
	local m = Voxel.modele(d, "Boutique", p)
	-- deux murs décalés de deux piliers sur quatre : ils se recouvrent, le second un peu en retrait
	Blocs.village(m, "v_mur", CFrame.new(p + V(-18.5, 0, -9)))
	Blocs.village(m, "v_mur", CFrame.new(p + V(18.5, 0, -9.3)))
	Blocs.mur(m, V(114, 16, 3), CFrame.new(p + V(0, 8, -9)))
	for i, e in ETALS do
		local cf = CFrame.new(p + V((i - (#ETALS + 1) / 2) * ECART_ETALS, 0, 0))
		Blocs.village(m, "v_etal_" .. e.id, cf)
		Blocs.mur(m, V(17, 12, 10.4), cf * CFrame.new(0, 6, -0.3))
		Construction.ecrire(Blocs.texte(m, V(13.4, 3.2, 1.1), cf * CFrame.new(0, 14, 4.4)), Enum.NormalId.Back, e.texte)
		vendeur(m, e.vendeur, e.teinte, cf * CFrame.new(0, 2.2, 1.5))
		if e.rayon == 3 then -- même étal que VENDRE : un œuf géant ou une pièce d'or au-dessus les distingue
			Voxel.oeuf(m, cf * V(0, 17.4, 4), C.blanc, C.rose, 1.5, true)
		elseif not e.rayon then
			for _, t in { V(5.6, 3.6, 1), V(3.6, 5.6, 1), V(4.8, 4.8, 1) } do
				Voxel.anime(Voxel.deco(m, "Piece", t, cf * CFrame.new(0, 20.8, 4), C.orPur), "Flotte", 0, { Ampleur = 0.5 })
			end
			Voxel.anime(Voxel.deco(m, "Piece", V(1, 3.2, 1.4), cf * CFrame.new(0, 20.8, 4), C.jaune), "Flotte", 0, { Ampleur = 0.5 })
		end
		-- cercle lumineux : disque cyan et couronne basse
		local c = cf * CFrame.new(0, 0, 13.6)
		local disque = Voxel.neon(m, "Cercle", V(0.2, 13, 13), c * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.pi / 2), C.cyan)
		disque.Shape, disque.Transparency = Enum.PartType.Cylinder, 0.65
		for k = 0, 23 do
			Voxel.neon(m, "Couronne", V(1.8, 1.1, 0.35), c * CFrame.Angles(0, k * math.pi / 12, 0) * CFrame.new(0, 0.9, 6.6), C.cyan).Transparency = 0.25
		end
		local zone = Voxel.deco(m, if e.rayon then "ZoneRayon" else "ZoneVente", V(14, 16, 14), c * CFrame.new(0, 8, 0), C.cyan)
		zone.Transparency = 1
		zone:SetAttribute("Rayon", e.rayon)
		CollectionService:AddTag(zone, zone.Name)
	end
end

local function stand(d: Instance, id: string, p: Vector3, angle: number)
	local m = Voxel.modele(d, "Stand", p)
	local e = Recettes.place[id]
	place3d(m, id, p, angle, 1)
	local cf = CFrame.new(p) * CFrame.Angles(0, angle, 0)
	Blocs.poser(m, { e.icone }, cf * CFrame.new(0, 12.4, -0.6), 1, { id = "p_" .. e.icone, anime = "Flotte" })
	local t = Voxel.deco(m, "Texte", V(11, 2.4, 0.3), cf * CFrame.new(0, 3, 4), C.noir)
	Construction.ecrire(t, Enum.NormalId.Back, e.texte)
end

local function rue(d: Instance, rng: Random)
	local m = Voxel.modele(d, "Rue")
	Voxel.brique(m, "Route", V(660, 0.4, 14), V(0, 0, -36), C.route)
	Voxel.brique(m, "Trottoir", V(660, 0.5, 29), V(0, 0, -14.5), rgb(196, 200, 216))
	Voxel.brique(m, "Trottoir", V(660, 0.5, 9), V(0, 0, -47.5), rgb(196, 200, 216))
	for x = -312, 312, 24 do
		Voxel.deco(m, "Ligne", V(10, 0.1, 1.2), V(x, 0.26, -36), C.jaune)
	end
	for _, x in { -135, -45, 45, 135 } do
		for k = -4, 4, 2 do
			Voxel.deco(m, "Passage", V(9, 0.1, 1.5), V(x, 0.28, -36 + k * 1.4), C.blanc)
		end
	end
	for x = -300, 300, 50 do
		if x ~= 0 then -- vue libre sur la plateforme et la piste
			lampadaire(m, V(x + 6, 0.2, -46))
		end
		if math.abs(x) > 180 then
			lampadaire(m, V(x, 0.2, -20))
		end
	end
	-- arche d'entrée du quartier à chaque bout de la rue
	for _, x in { -190, 190 } do
		Blocs.village(m, "v_arche", CFrame.new(x, 0.2, -25) * CFrame.Angles(0, if x < 0 then math.pi / 2 else -math.pi / 2, 0))
		for _, z in { -46, -4 } do
			Blocs.mur(m, V(5, 22, 5), CFrame.new(x, 11, z))
		end
		local f = Blocs.texte(m, V(35, 5.4, 1.2), CFrame.new(x, 20.2, -25) * CFrame.Angles(0, math.pi / 2, 0))
		Construction.ecrire(f, Enum.NormalId.Front, "QUARTIER DES ZOOS")
		Construction.ecrire(f, Enum.NormalId.Back, "QUARTIER DES ZOOS")
	end
	for _, x in { -180, -90, 0, 90, 180 } do -- entre les zoos
		Blocs.village(m, "v_bac", CFrame.new(x, 0.25, -5))
	end

	-- place : dallage en damier, la vue vers les canons et la piste reste libre au milieu
	local place = Voxel.modele(d, "Place")
	for ix = -8, 8 do
		for iz = 0, 2 do
			Voxel.brique(place, "Dalle", V(20, 0.4, 20), V(ix * 20, 0.05, -62 - iz * 20), if (ix + iz) % 2 == 0 then C.creme else C.sable)
		end
	end
	for ix = -6, 6 do -- place des canons
		for iz = 0, 3 do
			Voxel.brique(place, "Dalle", V(18, 0.4, 14), V(ix * 18, 0.05, -119 - iz * 14), if (ix + iz) % 2 == 0 then rgb(178, 184, 206) else rgb(206, 212, 230))
		end
	end

	for _, x in { -88, -44, 0, 44, 88 } do -- entre les canons
		Blocs.village(place, "v_bac", CFrame.new(x, 0.25, -118))
		if x ~= 0 then
			lampadaire(place, V(x, 0.2, -146))
		end
	end

	for _, x in { -118, 118 } do -- le même marché de chaque côté
		boutique(d, V(x, 0.25, -93))
	end

	-- fontaine à l'œuf géant, à gauche des canons
	local c = V(-104, 0.2, -138)
	Blocs.village(place, "v_fontaine", CFrame.new(c))
	Blocs.mur(place, V(25, 6, 25), CFrame.new(c + V(0, 3, 0)))
	Voxel.oeuf(place, c + V(0, 10.6, 0), C.orPur, C.blanc, 2.6, true)
	for k = 0, 3 do
		local a = k * math.pi / 2
		local q = c + V(math.cos(a) * 10, 2, math.sin(a) * 10)
		for h = 1, 4 do
			Voxel.anime(Voxel.deco(place, "Jet", V(0.9, 0.9, 0.9), q + V(-math.cos(a) * h * 0.7, 1 + h * 1.3 - h * h * 0.15, -math.sin(a) * h * 0.7), C.eauClaire), "Flotte", h, { Ampleur = 0.5 })
		end
	end
	for _, dz in { -17, 17 } do
		banc(place, CFrame.new(c + V(0, 0, dz)) * CFrame.Angles(0, if dz > 0 then 0 else math.pi, 0))
	end
	for _, x in { -58, 58 } do
		for z = -58, -98, -8 do
			Voxel.buisson(place, V(x, 0.2, z), 0.9)
			Voxel.fleur(place, V(x + 3, 0.2, z + 4), nil, rng)
		end
	end

	-- stands : autour de la place et sur le trottoir des zoos
	stand(place, "p_popcorn", V(-214, 0.2, -66), 0.4)
	stand(place, "p_glace", V(214, 0.2, -66), -0.4)
	stand(place, "p_barbe", V(-46, 0.2, -64), 0.8)
	stand(place, "p_ballons", V(46, 0.2, -64), -0.8)
	stand(place, "p_citron", V(-187, 0.2, -88), 0.4)
	stand(place, "p_souvenir", V(187, 0.2, -88), -0.4)
	stand(place, "p_hotdog", V(-190, 0.2, -62), 0.4)
	stand(place, "p_donut", V(190, 0.2, -62), -0.4)

	-- « Aller au canon » : on marche dessus (le serveur lit le tag)
	local p = V(0, 0.2, -64)
	Voxel.brique(place, "Socle", V(44, 0.7, 26), p + V(0, 0.35, 0), C.orPur)
	local plateforme = Voxel.brique(place, "AllerCanon", V(22, 0.5, 40), CFrame.new(p + V(0, 0.75, 0)) * LISIBLE, C.rouge)
	plateforme.TopSurface = Enum.SurfaceType.Smooth
	CollectionService:AddTag(plateforme, "AllerCanon")
	titre(plateforme, Enum.NormalId.Top, "🚀 CANON", 14)
	for _, x in { -21, 21 } do
		for _, z in { -12, 12 } do
			Voxel.neon(place, "Borne", V(1.4, 3.4, 1.4), p + V(x, 1.7, z), C.jaune)
		end
	end

	-- mur invisible devant les canons (le client le traverse pendant son vol : client/Decor)
	local mur = Voxel.brique(d, "MurCanon", V(BORD * 2, 90, 3), V(0, 45, MUR), C.blanc)
	mur.Transparency, mur.CanQuery, mur.CastShadow = 1, false, false
	CollectionService:AddTag(mur, "MurCanon")
	Voxel.barriere(place, V(-BORD, 0, MUR + 3), V(-117, 0, MUR + 3), C.blanc)
	Voxel.barriere(place, V(117, 0, MUR + 3), V(BORD, 0, MUR + 3), C.blanc)

	-- panneau de classement, à droite, tourné vers le départ
	local cadre = CFrame.new(108, 0, -140) * CFrame.Angles(0, -0.5, 0)
	Blocs.village(d, "v_panneau_classement", cadre)
	local classement = Blocs.texte(d, V(28.6, 13, 1.2), cadre * CFrame.new(0, 12, 0))
	classement.Name = "Classement"
	Construction.ecrire(classement, Enum.NormalId.Back, "Classement des zoos")

	-- au milieu du quartier, de chaque côté de la vue : les records de tous les serveurs (server/Records)
	for _, t in { { "TopArgent", "LES PLUS RICHES", -34, C.jaune }, { "TopForce", "LES PLUS FORTS", 34, C.orange } } do
		local ici = CFrame.new(t[3] :: number, 0, -96) * CFrame.Angles(0, -math.sign(t[3] :: number) * 0.3, 0)
		Blocs.village(d, "v_panneau_classement", ici, nil, 1.15)
		Blocs.mur(d, V(33, 20, 3), ici * CFrame.new(0, 10, 0))
		local ecran = Blocs.texte(d, V(32.9, 15, 1.4), ici * CFrame.new(0, 13.8, 0))
		ecran.Name = t[1] :: string
		local titreTop = Construction.ecrire(ecran, Enum.NormalId.Back, t[2] :: string, t[4] :: Color3)
		titreTop.Size = UDim2.fromScale(1, 0.16)
		for i = 1, 10 do
			for _, colonne in { { "Nom", 0.04, 0.6, Enum.TextXAlignment.Left }, { "Valeur", 0.64, 0.32, Enum.TextXAlignment.Right } } do
				local l = titreTop:Clone()
				l.Name, l.Text = colonne[1] :: string .. i, ""
				l.Position, l.Size = UDim2.fromScale(colonne[2] :: number, 0.09 + i * 0.081), UDim2.fromScale(colonne[3] :: number, 0.076)
				l.TextXAlignment = colonne[4] :: Enum.TextXAlignment
				l.TextColor3 = ({ C.jaune, rgb(214, 224, 240), rgb(236, 160, 96) })[i] or C.blanc
				l.Parent = titreTop.Parent
			end
		end
	end

	local quartier = Voxel.modele(d, "Maisons")
	for k, m in { { -240, -112, 0 }, { -205, -116, 0 }, { 215, -114, 0 }, { 252, -112, 0 }, { -222, 60, math.pi / 2 }, { 222, 60, -math.pi / 2 } } do
		place3d(quartier, "p_maison" .. (k % 3 + 1), V(m[1], 0, m[2]), m[3], 1.15)
		arbre(quartier, V(m[1] + 17, 0, m[2] + 4), k, 1.1, rng)
	end
end

------------------------------------------------------------------------------- Alentours

local function riviere(d: Instance, rng: Random, z: number)
	local m = Voxel.modele(d, "Riviere")
	Voxel.eau(m, V(BORD * 2, 0.5, 24), V(0, 0.25, z))
	for _, dz in { -14, 14 } do
		Voxel.brique(m, "Berge", V(BORD * 2, 1.4, 4), V(0, 0.5, z + dz), C.sable)
	end
	for _ = 1, 14 do
		local reflet = Voxel.deco(m, "Reflet", V(rng:NextNumber(3, 8), 0.1, 0.8), V(rng:NextNumber(-BORD, BORD), 0.55, z + rng:NextNumber(-10, 10)), C.eauClaire)
		Voxel.anime(reflet, "Flotte", rng:NextNumber(0, 6), { Ampleur = 0.04 })
	end
	for _, x in { -180, 0, 180 } do -- ponts en dos d'âne
		for i, s in { { -16, 1.2 }, { -10, 2.2 }, { 0, 3 }, { 10, 2.2 }, { 16, 1.2 } } do
			local long = if i == 3 then 14 else 6
			Voxel.brique(m, "Pont", V(16, 1, long), V(x, s[2], z + s[1]), C.bois)
			for _, cote in { -7.5, 7.5 } do
				Voxel.deco(m, "Rambarde", V(1, 2.4, long), V(x + cote, s[2] + 1.7, z + s[1]), C.rouge)
			end
		end
	end
end

local function colline(d: Instance, p: Vector3, l: number, etages: number, rng: Random)
	local m = Voxel.modele(d, "Colline", p)
	local y = 0
	for k = 1, etages do
		local t = l * (1 - (k - 1) / (etages + 0.5))
		Voxel.brique(m, "Terre", V(t, 6, t), p + V(0, y + 3, 0), JOUR[(k % 3) + 1])
		Voxel.brique(m, "Herbe", V(t + 1.5, 1.6, t + 1.5), p + V(0, y + 6.8, 0), C.herbe)
		y += 7.6
	end
	arbre(m, p + V(0, y, 0), rng:NextInteger(0, 3), rng:NextNumber(0.9, 1.3), rng)
end

local function alentours(d: Instance, rng: Random)
	-- derrière les zoos : collines, cascade et lac
	local fond = Voxel.modele(d, "Arriere")
	Blocs.village(fond, "v_cascade", CFrame.new(0, 0.4, 0), false)
	Voxel.ecume(fond, V(0, 58, FOND + 0.6), V(0, 0, -1), 38, 58, rng)
	Voxel.ecume(fond, V(0, 113, FOND + 32.6), V(0, 0, -1), 38, 52, rng)
	Voxel.mare(fond, V(0, 0, FOND - 26), 46, 40, C.gris, rng)
	for _, x in { -290, -225, -155, -90, 90, 155, 225, 290 } do
		local loin = if math.abs(x) < 200 then 278 else rng:NextNumber(232, 250) -- derrière les troisièmes enclos
		colline(fond, V(x, 0, loin), rng:NextNumber(36, 48), rng:NextInteger(2, 4), rng)
	end
	semer(rng, 26, -310, 310, 170, 285, function(x, z)
		return (math.abs(x) < 34 and z > 244) or enclos3(x, z)
	end, function(p, i)
		arbre(fond, p, i, rng:NextNumber(0.9, 1.3), rng)
	end)
	-- côtés du quartier
	for _, cote in { -1, 1 } do
		local m = Voxel.modele(d, "Bosquet")
		semer(rng, 16, math.min(cote * 250, cote * 305), math.max(cote * 250, cote * 305), -90, 215, nil, function(p, i)
			arbre(m, p, i, rng:NextNumber(0.9, 1.4), rng)
		end)
		semer(rng, 8, math.min(cote * 188, cote * 240), math.max(cote * 188, cote * 240), 90, 190, nil, function(p)
			Voxel.rocher(m, p, rng:NextNumber(0.8, 1.6), C.gris, rng)
		end)
		place3d(m, if cote < 0 then "p_moulin" else "p_eolienne", V(cote * 268, 0, 150), math.pi - cote * 0.5, 1.2, cote)
	end
	taches(d, rng, 24, -310, 310, 165, 290, { C.herbeFonce, C.herbeClaire }, nil)
	for _, x in { -1, 1 } do
		taches(d, rng, 12, math.min(x * 185, x * 310), math.max(x * 185, x * 310), -160, 165, { C.herbeFonce, C.herbeClaire }, nil)
	end
	semer(rng, 60, -310, 310, -160, 285, function(x, z)
		return (math.abs(x) < 200 and z > -124 and z < 165) or (math.abs(x) < 124 and z < 0) or (math.abs(x) < 34 and z > 244) or enclos3(x, z)
	end, function(p, i)
		if i % 3 == 0 then
			Voxel.herbe(d, p, C.herbeFonce, rng)
		else
			Voxel.fleur(d, p, nil, rng)
		end
	end)

	-- la prairie survolée entre les canons et la zone 1 : l'axe reste libre
	riviere(d, rng, -300)
	local vallee = Voxel.modele(d, "Vallee")
	Voxel.brique(vallee, "Chemin", V(40, 0.3, 112), V(0, 0, -227), C.sable)
	Voxel.brique(vallee, "Chemin", V(40, 0.3, 282), V(0, 0, -459), C.sable)
	for _, c in { { -270, -240 }, { 280, -260 }, { -285, -420 }, { 280, -440 } } do
		colline(vallee, V(c[1], 0, c[2]), rng:NextNumber(34, 56), rng:NextInteger(2, 4), rng)
	end
	place3d(vallee, "p_moulin", V(-225, 0, -350), 0.4, 1.5, 1)
	for k, e in { { 225, -215 }, { 245, -350 }, { -235, -500 } } do
		place3d(vallee, "p_eolienne", V(e[1], 0, e[2]), if e[1] > 0 then -0.25 else 0.25, 1.15, k)
	end
	semer(rng, 34, -308, 308, -585, -185, function(x, z)
		return math.abs(x) < 140 or math.abs(z + 300) < 24
	end, function(p, i)
		arbre(vallee, p, i, rng:NextNumber(1, 1.8), rng)
	end)
	taches(d, rng, 24, -310, 310, -590, -330, { C.herbeFonce, C.herbeClaire, C.herbe }, function(x)
		return math.abs(x) < 40
	end)

	-- nuages : sur les côtés, pour laisser voir la piste
	local ciel = Voxel.modele(d, "Nuages")
	for i = 1, 20 do
		local x = rng:NextNumber(130, 460) * (if i % 2 == 0 then 1 else -1)
		Voxel.nuage(ciel, V(x, rng:NextNumber(150, 230), 260 - i * 44), rng:NextNumber(0.9, 1.9), rng)
	end
end

------------------------------------------------------------------------ La piste des zones

-- Silhouette du lointain d'un côté de la zone (x > 0 : à droite). Une à trois boîtes.
local function silhouette(d: Instance, zone, x: number, z: number, rng: Random)
	local r = zone.recette
	local ciel = r.horizon or r.ciel:Lerp(C.blanc, 0.45)
	local fond = zone.mur:Lerp(zone.couleur, 0.5)
	local c1, c2 = fond:Lerp(ciel, 0.2), fond:Lerp(ciel, 0.5)
	local H = rng:NextNumber(0.85, 1.35)
	local function b(dx, y, l, h, p, c, angle: CFrame?)
		Voxel.deco(d, "Lointain", V(l, h, p), CFrame.new(x + dx, y, z) * (angle or CFrame.identity), c)
	end
	local genre = r.lointain
	if genre == "monts" then
		b(0, 38 * H, 150, 80 * H, 170, c1)
		b(6, 96 * H, 100, 36 * H, 110, c2)
		b(2, 124 * H, 52, 22 * H, 60, c2:Lerp(C.blanc, 0.5))
	elseif genre == "tours" then
		b(-34, 66 * H, 50, 136 * H, 50, c1)
		b(30, 46 * H, 60, 96 * H, 56, c2)
	elseif genre == "dunes" then
		b(0, 12 * H, 170, 28 * H, 190, c1)
		b(14, 34 * H, 100, 16 * H, 110, c2)
	elseif genre == "pics" then
		b(-24, 74 * H, 40, 156 * H, 40, c1, CFrame.Angles(0, 0.5, 0.14))
		b(34, 48 * H, 34, 104 * H, 34, c2, CFrame.Angles(0, 0.2, -0.17))
	elseif genre == "nuages" then
		local n = r.nuage or C.blanc
		b(0, 14 * H, 150, 44 * H, 130, n:Lerp(ciel, 0.35))
		b(-12, 48 * H, 90, 30 * H, 80, n:Lerp(ciel, 0.15))
	elseif genre == "ilots" then
		local y = rng:NextInteger(1, 4) * 26
		b(0, y, 74 * H, 24, 60 * H, c1)
		b(6, y - 20, 42 * H, 20, 36 * H, c2)
	end
end

local function piste(d: Instance, rng: Random)
	for i = 1, Piste.NB do
		local zone = Monde.zone(i)
		local r, bord = zone.recette, zone.recette.bord
		local m = Voxel.modele(d, "Zone" .. i)
		local milieu, entree = Piste.aire(i).Position, V(0, 0, Piste.entree(i))
		-- large bande de couleur, vue de loin ; puis la dalle qui porte le joueur (aire et nid compris)
		local bande = if bord == "eau" then r.eau elseif bord == "vide" then r.ciel elseif bord == "nuages" then r.nuage or C.blanc else r.sol
		Voxel.deco(m, "Bande", V(1300, 4, Piste.LONGUEUR), milieu - V(0, 3.4, 0), Blocs.couleur(bande, zone))
		Voxel.brique(m, "Sol", V(92, 6, Piste.LONGUEUR), milieu - V(0, 3, 0), r.sol)
		Voxel.deco(m, "Piste", V(40, 0.3, Piste.LONGUEUR), milieu, Blocs.couleur(r.piste[1], zone))
		Voxel.deco(m, "Entree", V(92, 0.6, 8), entree - V(0, 0, 5), zone.couleur)
		-- arche au nom de la zone, à franchir en vol (ouverture 92 × 96)
		Blocs.poser(m, { "P_arche", zone.couleur, C.blanc }, CFrame.new(entree - V(0, 0, 8)), 1)
		local face = Voxel.deco(m, "Nom", V(92, 18, 0.4), entree + V(0, 109, -4), zone.couleur)
		face.Transparency = 1
		local gui = titre(face, Enum.NormalId.Back, Zones[i].emoji .. " " .. Zones[i].nom, 18)
		gui.MaxDistance, gui.LightInfluence = 2500, 0
		if r.lointain then
			for _, cote in { -1, 1 } do
				silhouette(m, zone, cote * rng:NextNumber(500, 570), milieu.Z, rng)
			end
		end
	end
end

---------------------------------------------------------------------------------- Entrée

-- Le décor posé dépend aussi du pack de meshes : quand il arrive, on reconstruit.
function Monde.signature(): string
	return Monde.VERSION .. (if Blocs.pack() then "+pack" else "")
end

function Monde.construire()
	for _, c in workspace:GetChildren() do
		if c.Name == "Monde" or c.Name == "Carte" or c.Name == "Baseplate" or c:IsA("SpawnLocation") then
			c:Destroy()
		end
	end
	eclairage()
	local rng = Random.new(12) -- même graine : même monde à chaque construction
	local d = Instance.new("Folder")
	d.Name = "Monde"
	d:SetAttribute("Version", Monde.signature())
	local carte = Instance.new("Folder")
	carte.Name = "Carte" -- vide : client/Animaux l'attend encore

	sols(d)
	montagnes(d, rng)
	rue(d, rng)
	for i = 1, 4 do
		terrain(d, i, rng)
	end
	alentours(d, rng)
	piste(d, rng)

	local depart = Instance.new("SpawnLocation")
	depart.Anchored = true
	depart.Size = V(12, 1, 12)
	depart.Position = V(0, 0.4, -36)
	depart.Transparency = 1
	Blocs.village(d, "v_medaillon", CFrame.new(0, 0.25, -36))
	depart.Duration = 0
	depart.Parent = d

	carte.Parent = workspace
	d.Parent = workspace

	local n = 0
	for _, o in d:GetDescendants() do
		if o:IsA("BasePart") then
			n += 1
		end
	end
	print("[Monde] " .. n .. " parts")
	return n
end

return Monde
