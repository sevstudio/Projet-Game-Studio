--[[
	Rôle    : style voxel du jeu : palette vive, briques à plots et fabriques de décor (arbres,
	          rochers, fleurs, falaises, eau, nuages, mobilier, œufs, nids). Marche aussi depuis la
	          barre de commande de Studio.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")

local rgb = Color3.fromRGB

local Voxel = {}

Voxel.C = {
	herbe = rgb(72, 196, 48),
	herbeClaire = rgb(110, 222, 62),
	herbeFonce = rgb(52, 164, 46),
	terre = rgb(196, 120, 80),
	terreRouge = rgb(160, 82, 82),
	roche = rgb(112, 66, 108),
	sable = rgb(246, 218, 140),
	eau = rgb(36, 156, 255),
	eauClaire = rgb(160, 226, 255),
	bois = rgb(156, 98, 56),
	boisFonce = rgb(108, 66, 42),
	feuille = rgb(40, 168, 52),
	feuilleClaire = rgb(92, 206, 56),
	sapin = rgb(24, 128, 74),
	cerisier = rgb(255, 138, 192),
	blanc = rgb(248, 248, 255),
	creme = rgb(255, 236, 196),
	gris = rgb(146, 150, 166),
	grisFonce = rgb(78, 80, 98),
	route = rgb(88, 90, 110),
	noir = rgb(38, 36, 50),
	rouge = rgb(236, 60, 68),
	jaune = rgb(255, 212, 40),
	orange = rgb(255, 138, 32),
	rose = rgb(255, 108, 172),
	violet = rgb(152, 80, 232),
	bleu = rgb(46, 118, 255),
	cyan = rgb(92, 238, 255),
	orPur = rgb(255, 194, 30),
	paille = rgb(238, 190, 66),
}
local C = Voxel.C

local FLEURS = { C.rouge, C.jaune, C.rose, C.violet, C.blanc, C.orange }

local function creer(parent: Instance, nom: string, taille: Vector3, cf: any, couleur: Color3, solide: boolean): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.CFrame = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf
	p.Color = couleur
	p.Material = Enum.Material.Plastic -- SmoothPlastic n'affiche pas les plots
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.CanCollide = solide
	p.CanQuery = solide
	p.CastShadow = solide
	p.Parent = parent
	return p
end

-- Structure : on marche dessus, elle fait de l'ombre.
function Voxel.brique(parent: Instance, nom: string, taille: Vector3, cf: any, couleur: Color3): Part
	return creer(parent, nom, taille, cf, couleur, true)
end

-- Petit décor : traversable, sans ombre.
function Voxel.deco(parent: Instance, nom: string, taille: Vector3, cf: any, couleur: Color3): Part
	return creer(parent, nom, taille, cf, couleur, false)
end

function Voxel.neon(parent: Instance, nom: string, taille: Vector3, cf: any, couleur: Color3): Part
	local p = creer(parent, nom, taille, cf, couleur, false)
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	return p
end

function Voxel.modele(parent: Instance, nom: string, pivot: Vector3?): Model
	local m = Instance.new("Model")
	m.Name = nom
	if pivot then
		m.WorldPivot = CFrame.new(pivot)
	end
	m.Parent = parent
	return m
end

-- Marque une partie à animer côté client (client/Decor) : Nuage, Cascade, Drapeau, Fleur, Flotte, Tourne.
function Voxel.anime(p: Instance, genre: string, phase: number?, attributs: { [string]: any }?)
	p:SetAttribute("Genre", genre)
	p:SetAttribute("Phase", phase or 0)
	for k, v in attributs or {} do
		p:SetAttribute(k, v)
	end
	CollectionService:AddTag(p, "Anime")
end

--------------------------------------------------------------------------------- Nature

function Voxel.arbre(parent: Instance, p: Vector3, essence: string, k: number, rng: Random): Model
	local m = Voxel.modele(parent, "Arbre", p)
	local function tronc(h, couleur)
		Voxel.brique(m, "Tronc", Vector3.new(1.8, h, 1.8) * Vector3.new(k, k, k), p + Vector3.new(0, h * k / 2, 0), couleur)
	end
	local function cube(tx, ty, tz, x, y, z, couleur)
		return Voxel.deco(m, "Feuilles", Vector3.new(tx, ty, tz) * k, p + Vector3.new(x, y, z) * k, couleur)
	end
	if essence == "sapin" then
		tronc(5, C.boisFonce)
		cube(9, 2.5, 9, 0, 5, 0, C.sapin)
		cube(7, 2.5, 7, 0, 7.5, 0, C.sapin:Lerp(C.feuille, 0.35))
		cube(5, 2.5, 5, 0, 10, 0, C.sapin)
		cube(2.5, 3, 2.5, 0, 12.5, 0, C.feuille)
	elseif essence == "cerisier" then
		tronc(7, C.boisFonce)
		cube(9, 4, 9, 0, 8.5, 0, C.cerisier)
		cube(6, 3, 6, rng:NextNumber(-1, 1), 12, rng:NextNumber(-1, 1), C.cerisier:Lerp(C.blanc, 0.35))
		cube(4, 3, 4, 4, 7.5, 2, C.cerisier:Lerp(C.rose, 0.4))
		cube(3, 2.5, 3, -4.5, 8, -2, C.cerisier:Lerp(C.blanc, 0.2))
	elseif essence == "bouleau" then
		tronc(9, C.blanc)
		cube(6, 6, 6, 0, 11, 0, C.feuilleClaire)
		cube(4, 3, 4, 1, 15, 0, C.herbeClaire)
		cube(3, 3, 3, -3, 9.5, 1, C.feuilleClaire)
	elseif essence == "champignon" then
		tronc(7, C.creme)
		cube(10, 2.5, 10, 0, 8, 0, C.rouge)
		cube(7, 2, 7, 0, 10.2, 0, C.rouge)
		for _, d in { { -3, -3 }, { 3, 2 }, { -2, 3 } } do
			cube(1.8, 0.4, 1.8, d[1], 9.4, d[2], C.blanc)
		end
	elseif essence == "lueur" then -- champignon nocturne
		tronc(6, rgb(150, 140, 210))
		Voxel.neon(m, "Chapeau", Vector3.new(8, 1.6, 8) * k, p + Vector3.new(0, 6.8 * k, 0), C.cyan)
		cube(5, 1.6, 5, 0, 8.4, 0, C.violet)
	else -- chêne, pommier
		tronc(7, C.bois)
		cube(8, 5, 8, 0, 9, 0, C.feuille)
		cube(5, 3, 5, rng:NextNumber(-1, 1), 13, rng:NextNumber(-1, 1), C.feuilleClaire)
		cube(4, 3, 4, 4, 8, 1.5, C.feuilleClaire)
		cube(3.5, 3, 3.5, -4, 9.5, -2, C.herbeFonce)
		if essence == "pomme" then
			for _, d in { { 4.2, 10, 2 }, { -2, 8, 4.2 }, { 2, 11, -4.2 } } do
				cube(1, 1, 1, d[1], d[2], d[3], C.rouge)
			end
		end
	end
	return m
end

-- Grappe de trois éclats lumineux.
function Voxel.cristal(parent: Instance, p: Vector3, k: number, couleur: Color3, rng: Random)
	local m = Voxel.modele(parent, "Cristal", p)
	Voxel.deco(m, "Base", Vector3.new(5, 1, 5) * k, p + Vector3.new(0, 0.5 * k, 0), rgb(86, 56, 154))
	for i, t in { { 0, 0, 10 }, { 1.8, 0.6, 6 }, { -1.6, -0.8, 5 } } do
		local cf = CFrame.new(p + Vector3.new(t[1], t[3] / 2, t[2]) * k)
			* CFrame.Angles(rng:NextNumber(-0.12, 0.12) - t[2] * 0.2, rng:NextNumber(0, 3), -t[1] * 0.17)
		local l = if i == 1 then 2 else 1.4
		local e = Voxel.neon(m, "Eclat", Vector3.new(l, t[3], l) * k, cf, couleur:Lerp(C.blanc, (i - 1) * 0.3))
		e.Transparency = 0.12
	end
end

function Voxel.rocher(parent: Instance, p: Vector3, k: number, couleur: Color3, rng: Random)
	local angle = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	Voxel.brique(parent, "Rocher", Vector3.new(4, 2.4, 3.2) * k, CFrame.new(p + Vector3.new(0, 1.2 * k, 0)) * angle, couleur)
	Voxel.deco(parent, "Rocher", Vector3.new(2.4, 1.6, 2.4) * k, CFrame.new(p + Vector3.new(1.2 * k, 2.6 * k, 0.4 * k)) * angle, couleur:Lerp(C.blanc, 0.2))
end

function Voxel.fleur(parent: Instance, p: Vector3, couleur: Color3?, rng: Random)
	couleur = couleur or FLEURS[rng:NextInteger(1, #FLEURS)]
	Voxel.deco(parent, "Tige", Vector3.new(0.4, 1.4, 0.4), p + Vector3.new(0, 0.7, 0), C.herbeFonce)
	local tete = Voxel.deco(parent, "Petales", Vector3.new(1.4, 0.7, 1.4), p + Vector3.new(0, 1.7, 0), couleur :: Color3)
	Voxel.anime(tete, "Fleur", rng:NextNumber(0, 6))
end

function Voxel.herbe(parent: Instance, p: Vector3, couleur: Color3, rng: Random)
	Voxel.deco(parent, "Brin", Vector3.new(0.6, rng:NextNumber(1, 2), 0.6), p + Vector3.new(0, 0.7, 0), couleur)
	Voxel.deco(parent, "Brin", Vector3.new(0.6, rng:NextNumber(0.8, 1.4), 0.6), p + Vector3.new(0.9, 0.5, 0.5), couleur)
end

function Voxel.buisson(parent: Instance, p: Vector3, k: number, couleur: Color3?)
	local c = couleur or C.feuille
	Voxel.deco(parent, "Buisson", Vector3.new(4, 2.4, 4) * k, p + Vector3.new(0, 1.2 * k, 0), c)
	Voxel.deco(parent, "Buisson", Vector3.new(2.4, 1.6, 2.4) * k, p + Vector3.new(0.8 * k, 3 * k, -0.4 * k), c:Lerp(C.herbeClaire, 0.45))
end

-- Falaise en terrasses à strates entre a et b. « dedans » = direction (unitaire) vers la zone de jeu.
function Voxel.falaise(parent: Instance, a: Vector3, b: Vector3, dedans: Vector3, hauteur: number, strates: { Color3 }, chapeau: Color3, rng: Random)
	local m = Voxel.modele(parent, "Falaise")
	local longueur = (b - a).Magnitude
	local n = math.max(1, math.ceil(longueur / 56))
	local pas = longueur / n
	local sens = (b - a).Unit
	for i = 1, n do
		local milieu = a + sens * (i - 0.5) * pas
		local h = math.floor(hauteur * rng:NextNumber(0.72, 1.18))
		local function bloc(nom, hautBas, haut, avance, epaisseur, couleur, deco)
			local taille = Vector3.new(
				math.abs(sens.X) * pas + math.abs(dedans.X) * epaisseur,
				haut - hautBas,
				math.abs(sens.Z) * pas + math.abs(dedans.Z) * epaisseur)
			local f = if deco then Voxel.deco else Voxel.brique
			f(m, nom, taille, milieu + dedans * avance + Vector3.new(0, (hautBas + haut) / 2, 0), couleur).CastShadow = false
		end
		bloc("Strate", 0, h * 0.34, 0, 30, strates[1])
		bloc("Strate", h * 0.34, h * 0.68, -2, 26, strates[2])
		bloc("Strate", h * 0.68, h, -4, 22, strates[3])
		bloc("Chapeau", h, h + 2.4, -3.5, 24, chapeau, true)
		-- terrasse basse devant une section sur deux
		if i % 2 == 0 then
			local t = math.floor(h * rng:NextNumber(0.2, 0.42))
			bloc("Terrasse", 0, t, 19, 9, strates[3])
			bloc("Chapeau", t, t + 1.6, 19.5, 10, chapeau, true)
		else
			Voxel.buisson(m, milieu + dedans * 8 + Vector3.new(0, h + 2.4, 0), rng:NextNumber(1.2, 2.2), chapeau:Lerp(C.noir, 0.2))
		end
	end
end

function Voxel.nuage(parent: Instance, p: Vector3, k: number, rng: Random)
	local m = Voxel.modele(parent, "Nuage", p)
	local phase = rng:NextNumber(0, 6)
	for _, d in { { 0, 0, 0, 24, 8, 14 }, { 14, -1, 2, 14, 6, 11 }, { -13, -1, -2, 12, 6, 10 }, { 2, 6, 0, 13, 6, 9 } } do
		local b = Voxel.deco(m, "Nuage", Vector3.new(d[4], d[5], d[6]) * k, p + Vector3.new(d[1], d[2], d[3]) * k, C.blanc)
		Voxel.anime(b, "Nuage", phase)
	end
end

----------------------------------------------------------------------------------- Eau

function Voxel.eau(parent: Instance, taille: Vector3, p: Vector3): Part
	local e = Voxel.deco(parent, "Eau", taille, p, C.eau)
	e.Transparency = 0.15
	return e
end

-- Chute d'eau : « haut » = milieu du sommet, « face » = direction où elle regarde.
function Voxel.cascade(parent: Instance, haut: Vector3, face: Vector3, largeur: number, hauteur: number, rng: Random)
	local m = Voxel.modele(parent, "Cascade")
	local cf = CFrame.lookAlong(haut - Vector3.new(0, hauteur / 2, 0), face)
	local nappe = Voxel.deco(m, "Eau", Vector3.new(largeur, hauteur, 1.2), cf, C.eau)
	nappe.Transparency = 0.1
	for i = 1, 8 do
		local x = -largeur / 2 + largeur * (i - 0.5) / 8
		local traits = Voxel.deco(m, "Ecume", Vector3.new(largeur / 11, rng:NextNumber(5, 11), 0.5), cf * CFrame.new(x, 0, -0.9), C.eauClaire)
		Voxel.anime(traits, "Cascade", rng:NextNumber(), { Course = hauteur - 10 })
	end
	local pied = haut - Vector3.new(0, hauteur, 0) + face * 3
	for i = -2, 2 do
		local bulle = Voxel.deco(m, "Ecume", Vector3.new(3.5, 2.5, 3.5), pied + cf.RightVector * i * largeur / 5 + Vector3.new(0, 1, 0), C.blanc)
		Voxel.anime(bulle, "Flotte", i * 1.3, { Ampleur = 0.7 })
	end
end

function Voxel.mare(parent: Instance, p: Vector3, l: number, pr: number, bord: Color3, rng: Random)
	local m = Voxel.modele(parent, "Mare", p)
	Voxel.eau(m, Vector3.new(l, 0.4, pr), p + Vector3.new(0, 0.55, 0))
	for _, c in { { 0, pr / 2 + 0.8, l + 3.2, 1.6 }, { 0, -pr / 2 - 0.8, l + 3.2, 1.6 }, { l / 2 + 0.8, 0, 1.6, pr }, { -l / 2 - 0.8, 0, 1.6, pr } } do
		Voxel.brique(m, "Bord", Vector3.new(c[3], 1.2, c[4]), p + Vector3.new(c[1], 0.6, c[2]), bord)
	end
	for i = 1, 3 do
		local q = p + Vector3.new(rng:NextNumber(-l / 2.6, l / 2.6), 0.95, rng:NextNumber(-pr / 2.6, pr / 2.6))
		Voxel.anime(Voxel.deco(m, "Nenuphar", Vector3.new(2, 0.3, 2), q, C.herbeClaire), "Flotte", i * 2, { Ampleur = 0.15 })
		if i == 1 then
			Voxel.anime(Voxel.deco(m, "Lotus", Vector3.new(0.9, 0.8, 0.9), q + Vector3.new(0, 0.5, 0), C.rose), "Flotte", i * 2, { Ampleur = 0.15 })
		end
	end
end

------------------------------------------------------------------------------- Mobilier

function Voxel.barriere(parent: Instance, a: Vector3, b: Vector3, couleur: Color3)
	local long = (b - a).Magnitude
	local n = math.max(1, math.floor(long / 8))
	local cf = CFrame.lookAt(a, b)
	for _, h in { 1.3, 2.7 } do
		Voxel.deco(parent, "Barre", Vector3.new(0.5, 0.6, long), cf * CFrame.new(0, h, -long / 2), couleur)
	end
	for i = 0, n do
		local q = a:Lerp(b, i / n)
		Voxel.brique(parent, "Poteau", Vector3.new(1.2, 3.6, 1.2), q + Vector3.new(0, 1.8, 0), couleur:Lerp(C.noir, 0.18))
	end
end

function Voxel.lampadaire(parent: Instance, p: Vector3)
	local m = Voxel.modele(parent, "Lampadaire", p)
	Voxel.brique(m, "Mat", Vector3.new(0.9, 10, 0.9), p + Vector3.new(0, 5, 0), C.noir)
	Voxel.deco(m, "Bras", Vector3.new(3, 0.6, 0.6), p + Vector3.new(1.2, 10, 0), C.noir)
	Voxel.neon(m, "Lanterne", Vector3.new(1.6, 1.8, 1.6), p + Vector3.new(2.4, 8.6, 0), C.jaune)
	Voxel.deco(m, "Chapeau", Vector3.new(2.2, 0.4, 2.2), p + Vector3.new(2.4, 9.7, 0), C.noir)
end

-- cf = au sol, le banc regarde vers -Z.
function Voxel.banc(parent: Instance, cf: CFrame)
	Voxel.brique(parent, "Assise", Vector3.new(7, 0.6, 2), cf * CFrame.new(0, 1.6, 0), C.bois)
	Voxel.deco(parent, "Dossier", Vector3.new(7, 1.8, 0.5), cf * CFrame.new(0, 3, 1), C.bois)
	for _, x in { -3, 3 } do
		Voxel.deco(parent, "Pied", Vector3.new(0.6, 1.4, 1.8), cf * CFrame.new(x, 0.7, 0), C.noir)
	end
end

function Voxel.drapeau(parent: Instance, p: Vector3, h: number, couleur: Color3)
	Voxel.deco(parent, "Mat", Vector3.new(0.6, h, 0.6), p + Vector3.new(0, h / 2, 0), C.gris)
	Voxel.neon(parent, "Pomme", Vector3.new(1, 1, 1), p + Vector3.new(0, h + 0.5, 0), C.jaune)
	for i = 1, 3 do -- trois bandes : l'onde passe de l'une à l'autre
		local d = Voxel.deco(parent, "Drapeau", Vector3.new(1.6, 3.2 - i * 0.4, 0.3), p + Vector3.new(i * 1.6 - 0.5, h - 1.8, 0), couleur)
		Voxel.anime(d, "Drapeau", -i * 0.9, { Ampleur = i * 0.22 })
	end
end

-- Panneau sur pieds ; rend le texte (face avant = -Z de cf, et face arrière).
function Voxel.panneau(parent: Instance, cf: CFrame, l: number, h: number, couleur: Color3): Part
	local fond = Voxel.deco(parent, "Panneau", Vector3.new(l, h, 1), cf, couleur)
	fond.TopSurface = Enum.SurfaceType.Smooth
	for _, c in { { 0, h / 2 + 0.5, l + 2, 1 }, { 0, -h / 2 - 0.5, l + 2, 1 }, { l / 2 + 0.5, 0, 1, h }, { -l / 2 - 0.5, 0, 1, h } } do
		Voxel.deco(parent, "Cadre", Vector3.new(c[3], c[4], 1.6), cf * CFrame.new(c[1], c[2], 0), C.bois)
	end
	return fond
end

------------------------------------------------------------------------------ Œufs, nids

-- Gros œuf en tranches : p = point au sol. Chaque tranche = deux boîtes croisées (arrondi voxel).
function Voxel.oeuf(parent: Instance, p: Vector3, fond: Color3, motif: Color3, k: number, flotte: boolean?): Model
	local m = Voxel.modele(parent, "OeufDecor", p)
	local y = 0
	for i, t in { { 2.2, 0.6 }, { 3.2, 0.7 }, { 3.8, 0.9 }, { 3.6, 0.8 }, { 3, 0.8 }, { 2.2, 0.7 }, { 1.2, 0.6 } } do
		local couleur = if i == 3 or i == 5 then motif else fond
		for _, d in { Vector3.new(t[1], t[2], t[1] * 0.68), Vector3.new(t[1] * 0.68, t[2], t[1]) } do
			local q = Voxel.deco(m, "Coquille", d * k, p + Vector3.new(0, (y + t[2] / 2) * k, 0), couleur)
			if flotte then
				Voxel.anime(q, "Flotte", p.X * 0.1, { Ampleur = 0.35 * k })
			end
		end
		y += t[2]
	end
	for _, d in { { 0, 1.9, -1.95 }, { 1.95, 2.9, 0 }, { -1.7, 3.4, -0.4 }, { 0.5, 3.9, 1.6 } } do
		local q = Voxel.deco(m, "Tache", Vector3.new(0.8, 0.8, 0.8) * k, p + Vector3.new(d[1], d[2], d[3]) * k, motif)
		if flotte then
			Voxel.anime(q, "Flotte", p.X * 0.1, { Ampleur = 0.35 * k })
		end
	end
	return m
end

-- Nid de paille en blocs : deux couronnes de brindilles croisées et un fond.
function Voxel.nid(parent: Instance, p: Vector3, rayon: number, paille: Color3, rng: Random)
	local m = Voxel.modele(parent, "Nid", p)
	Voxel.brique(m, "Fond", Vector3.new(rayon * 1.6, 0.6, rayon * 1.6), p + Vector3.new(0, 0.3, 0), paille:Lerp(C.noir, 0.3))
	for couche = 1, 3 do
		local r = rayon + (if couche == 2 then 0.6 else 0)
		local n = math.floor(r * 2)
		for i = 1, n do
			local a = (i + couche / 3) / n * math.pi * 2
			local cf = CFrame.new(p + Vector3.new(math.cos(a) * r, couche * 0.9 - 0.2, math.sin(a) * r))
				* CFrame.Angles(0, -a + math.pi / 2 + rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.18, 0.18))
			Voxel.deco(m, "Paille", Vector3.new(rayon * 0.55, 1, 1.4), cf, paille:Lerp(if i % 2 == 0 then C.blanc else C.bois, rng:NextNumber(0, 0.3)))
		end
	end
end

return Voxel
