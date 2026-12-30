--[[
	Rôle    : construit le contenu d'un terrain d'après le profil du propriétaire : enclos, animaux,
	          coin haltère devant le zoo, boutons au sol, façade. Seules les parties qui ont changé sont
	          reconstruites (les animaux inchangés restent). La vente et les œufs sont à la grande boutique.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Variantes = require(Shared.Variantes)
local Construction = require(Shared.Construction)
local Voxel = require(Shared.Voxel)
local Creature = require(Shared.Creature)
local Carte = require(script.Parent.Carte)

local C = Voxel.C
local rgb = Color3.fromRGB
local V = Vector3.new

local Zoo = {}

-- Positions locales (par rapport à l'origine du terrain).
-- Devant le zoo, sur le trottoir : l'haltère à gauche de l'entrée, le canon à droite.
local COIN_HALTERE = Vector3.new(-26, 0, -12)
local BOUTON_HALTERE = Vector3.new(-39, 0, -12)
local BOUTON_CANON = Vector3.new(37, 0, -12)
local BOUTON_AFFICHE = Vector3.new(16, 0, 36)
local ZONES = {
	{ x1 = -42, x2 = -6, z1 = 74, z2 = 150, bouton = Vector3.new(-14, 0, 66) },
	{ x1 = 6, x2 = 42, z1 = 74, z2 = 150, bouton = Vector3.new(14, 0, 66) },
}

local function bouton(dossier, position: Vector3, achat: string, nom: string, prix: number)
	Voxel.deco(dossier, "SocleBouton", V(8.6, 0.5, 8.6), position + V(0, 0.35, 0), C.noir)
	local p = Voxel.neon(dossier, "Bouton", V(7, 0.8, 7), position + V(0, 0.6, 0), rgb(70, 230, 110))
	p:SetAttribute("Achat", achat)
	p:SetAttribute("Prix", prix)
	p:SetAttribute("Bloque", false)
	local label = Construction.etiquette(p, nom .. "\n" .. Format.argent(prix), 5, 60) -- le client agrandit la portée du seul achat visé
	label.Name = "Texte"
	CollectionService:AddTag(p, "BoutonAchat")
	return p
end

----------------------------------------------------------------------------- Biomes des zones

local BIOMES = {
	prairie = {
		sols = { rgb(112, 222, 62), rgb(92, 204, 52), rgb(140, 234, 74) },
		cloture = rgb(176, 116, 66),
		arbres = { "pomme", "chene", "cerisier", "pomme", "chene" },
		rocher = C.gris,
		brin = C.herbeFonce,
		bord = C.sable,
	},
	foret = {
		sols = { rgb(46, 138, 58), rgb(38, 118, 50), rgb(122, 92, 58) },
		cloture = rgb(112, 76, 48),
		arbres = { "sapin", "sapin", "champignon", "sapin", "bouleau" },
		rocher = rgb(112, 128, 112),
		brin = rgb(72, 176, 70),
		bord = rgb(112, 128, 112),
	},
	cristal = {
		sols = { rgb(112, 92, 206), rgb(92, 74, 180), rgb(140, 118, 232) },
		cloture = rgb(130, 232, 255),
		arbres = { "lueur", "lueur", "lueur", "lueur", "lueur" },
		rocher = rgb(86, 56, 154),
		brin = C.cyan,
		bord = rgb(58, 40, 112),
	},
}

-- Un biome complet : sol, clôture, relief, mare, abri, mangeoire, arbres, rochers, fleurs.
local function biome(dossier, o: Vector3, zone, theme: string, rng: Random)
	local b = BIOMES[theme] or BIOMES.prairie
	local l, pr = zone.x2 - zone.x1, zone.z2 - zone.z1
	local coin = o + V(zone.x1, 0, zone.z1) -- avant gauche ; tout est placé à partir de là
	local function q(x, z, y: number?)
		return coin + V(x, y or 0.4, z)
	end
	local m = Voxel.modele(dossier, "Biome", q(l / 2, pr / 2, 0))

	for ix = 0, 3 do
		for iz = 0, 7 do
			local teinte = b.sols[rng:NextInteger(1, 2) + (if rng:NextNumber() < 0.15 then 1 else 0)]
			Voxel.brique(m, "SolZone", V(l / 4, 0.2, pr / 8), q((ix + 0.5) * l / 4, (iz + 0.5) * pr / 8, 0.3), teinte)
		end
	end

	-- clôture, ouverte de 8 studs sur le devant
	for _, s in { { 0, 0, l / 2 - 4, 0 }, { l / 2 + 4, 0, l, 0 }, { 0, pr, l, pr }, { 0, 0, 0, pr }, { l, 0, l, pr } } do
		Voxel.barriere(m, q(s[1], s[2]), q(s[3], s[4]), b.cloture)
	end
	for _, x in { l / 2 - 4, l / 2 + 4 } do
		Voxel.brique(m, "Portique", V(1.6, 7, 1.6), q(x, 0, 3.9), b.cloture)
	end
	Voxel.deco(m, "Portique", V(10, 1.6, 1.8), q(l / 2, 0, 8), b.cloture)

	-- relief en terrasses dans les deux coins du fond
	for _, s in { { 0, 1 }, { l, -1 } } do
		local x, sens = s[1], s[2]
		Voxel.brique(m, "Butte", V(8, 1.6, 8), q(x + sens * 4.5, pr - 4.5, 1.2), b.sols[1]:Lerp(C.noir, 0.2))
		Voxel.brique(m, "Butte", V(5, 1.6, 5), q(x + sens * 3, pr - 3, 2.8), b.sols[2])
		Voxel.rocher(m, q(x + sens * 3, pr - 3, 3.6), 0.7, b.rocher, rng)
	end

	Voxel.mare(m, q(9, pr - 15, 0), 11, 12, b.bord, rng)

	-- abri au toit en escalier, avec sa litière
	local a = q(l - 10, pr - 12)
	Voxel.deco(m, "Paille", V(10, 0.3, 9), a + V(0, 0.15, 0), C.paille)
	for _, x in { -5, 5 } do
		for _, z in { -4.5, 4.5 } do
			Voxel.deco(m, "Pilier", V(1, 7, 1), a + V(x, 3.5, z), C.boisFonce)
		end
	end
	local toit = if theme == "cristal" then C.violet elseif theme == "foret" then C.sapin else C.rouge
	for k = 0, 2 do
		Voxel.deco(m, "Toit", V(13 - k * 3.6, 1.2, 12), a + V(0, 7.4 + k * 1.2, 0), toit:Lerp(C.blanc, k * 0.15))
	end

	-- mangeoire remplie
	local g = q(l - 4.5, 36)
	Voxel.deco(m, "Mangeoire", V(3, 1.8, 7), g + V(0, 0.9, 0), C.bois)
	Voxel.deco(m, "Nourriture", V(2.2, 0.6, 6), g + V(0, 2, 0), if theme == "cristal" then C.cyan else C.paille)
	for k = -1, 1 do
		Voxel.deco(m, "Fruit", V(1, 1, 1), g + V(0, 2.6, k * 1.8), if theme == "cristal" then C.rose else C.rouge)
	end

	for k, p in { q(4, 16), q(l - 4, 20), q(4, 34), q(l - 4, 50), q(4, pr - 30) } do
		Voxel.arbre(m, p, b.arbres[k], rng:NextNumber(0.65, 0.9), rng)
	end
	for _, p in { q(4, 7), q(l - 5, 7), q(4, 50), q(l - 4, pr - 26), q(17, pr - 4) } do
		Voxel.rocher(m, p, rng:NextNumber(0.5, 0.9), b.rocher, rng)
	end

	for k = 1, 14 do
		local cote = if k % 2 == 0 then rng:NextNumber(2, 9) else rng:NextNumber(l - 9, l - 2)
		local p = q(cote, rng:NextNumber(4, pr - 4))
		if theme == "cristal" and k % 3 == 0 then
			Voxel.cristal(m, p, rng:NextNumber(0.25, 0.5), if k % 2 == 0 then C.cyan else C.rose, rng)
		elseif theme == "foret" and k % 4 == 0 then
			Voxel.arbre(m, p, "champignon", 0.25, rng)
		elseif k % 2 == 0 and theme ~= "cristal" then
			Voxel.fleur(m, p, nil, rng)
		else
			Voxel.herbe(m, p, b.brin, rng)
		end
	end

	-- détails propres au biome
	if theme == "prairie" then
		for _, p in { q(l - 5, 62), q(l - 8, 62), q(l - 6.5, 62, 2.9) } do
			Voxel.deco(m, "Botte", V(2.8, 2.4, 2.4), p + V(0, 1.2, 0), C.paille)
		end
		local axe = q(5, 24, 7.4)
		Voxel.deco(m, "Mat", V(1, 7, 1), q(5, 24, 3.9), C.blanc)
		for k = 0, 3 do
			local aile = Voxel.deco(m, "Aile", V(1, 3.6, 0.3), CFrame.new(axe + V(0, 0, -0.8)) * CFrame.Angles(0, 0, k * math.pi / 2) * CFrame.new(0, 2, 0), if k % 2 == 0 then C.rouge else C.blanc)
			Voxel.anime(aile, "Tourne", 0, { Axe = axe })
		end
	elseif theme == "foret" then
		for _, p in { q(7, 58), q(l - 7, 14) } do
			Voxel.deco(m, "Souche", V(3, 2, 3), p + V(0, 1, 0), C.boisFonce)
			Voxel.deco(m, "Coupe", V(2.4, 0.3, 2.4), p + V(0, 2.1, 0), C.creme)
		end
		Voxel.deco(m, "Tronc", V(9, 2, 2), CFrame.new(q(l - 9, 28, 1.4)) * CFrame.Angles(0, 0.7, 0), C.bois)
		for k = 1, 8 do
			local luciole = Voxel.neon(m, "Luciole", V(0.5, 0.5, 0.5), q(rng:NextNumber(3, l - 3), rng:NextNumber(6, pr - 6), rng:NextNumber(4, 9)), C.jaune)
			Voxel.anime(luciole, "Flotte", k, { Ampleur = 1.2 })
		end
	else
		for _, p in { q(5, 56), q(l - 6, 13), q(l / 2, pr - 4) } do
			Voxel.cristal(m, p, 0.8, if rng:NextNumber() < 0.5 then C.cyan else C.rose, rng)
		end
		for k = 1, 8 do
			local eclat = Voxel.neon(m, "Poussiere", V(0.7, 0.7, 0.7), q(rng:NextNumber(3, l - 3), rng:NextNumber(6, pr - 6), rng:NextNumber(5, 11)), C.cyan)
			Voxel.anime(eclat, "Flotte", k, { Ampleur = 1.5 })
		end
	end
end

-- Zone pas encore ouverte : un chantier.
local function chantier(dossier, o: Vector3, zone, numero: number)
	local milieu = (zone.x1 + zone.x2) / 2
	local c = o + V(milieu, 0, zone.z1)
	local m = Voxel.modele(dossier, "Chantier", c)
	for _, x in { zone.x1, zone.x2 } do
		Voxel.barriere(m, o + V(x, 0, zone.z1), o + V(x, 0, zone.z2), C.orange)
	end
	Voxel.barriere(m, o + V(zone.x1, 0, zone.z2), o + V(zone.x2, 0, zone.z2), C.orange)
	Voxel.brique(m, "Terre", V(26, 0.4, 40), c + V(0, 0.4, 34), C.terre)
	for k = -8, 8 do
		Voxel.deco(m, "Ruban", V(2, 1, 0.6), c + V(k * 2, 2.4, 3), if k % 2 == 0 then C.jaune else C.noir)
	end
	for _, x in { -17, 17 } do
		Voxel.deco(m, "Pied", V(1, 3, 1), c + V(x, 1.5, 3), C.gris)
	end
	for _, d in { V(-9, 2, 24), V(-4, 2, 26), V(-7, 5, 25), V(9, 2, 44) } do
		Voxel.brique(m, "Caisse", V(4, 4, 4), c + d, C.bois)
		Voxel.deco(m, "Latte", V(4.2, 0.6, 4.2), c + d, C.boisFonce)
	end
	-- petite grue
	Voxel.brique(m, "Grue", V(2, 22, 2), c + V(10, 11, 30), C.jaune)
	Voxel.deco(m, "Grue", V(18, 1.6, 1.6), c + V(3, 22, 30), C.jaune)
	Voxel.deco(m, "Cable", V(0.3, 9, 0.3), c + V(-5, 17, 30), C.noir)
	Voxel.anime(Voxel.deco(m, "Charge", V(3.5, 3, 3.5), c + V(-5, 11, 30), C.rouge), "Flotte", numero, { Ampleur = 1.4 })
	local f = Voxel.panneau(m, CFrame.new(c + V(0, 6, 8)), 14, 6, C.noir)
	for _, x in { -6, 6 } do
		Voxel.deco(m, "Pied", V(1, 3, 1), c + V(x, 1.5, 8), C.bois)
	end
	Construction.ecrire(f, Enum.NormalId.Front, "Enclos " .. numero .. "\nà construire")
end

----------------------------------------------------------------------------- Coin haltère

-- Repère invisible que le client remplace par le modèle de l'objet possédé (contrat : tag, attributs).
local function repere(dossier, tag: string, cf: CFrame, i: number, attribut: string, rang: number)
	local p = Construction.bloc(dossier, tag, V(1, 1, 1), cf, C.blanc)
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p:SetAttribute("Terrain", i)
	p:SetAttribute(attribut, rang)
	CollectionService:AddTag(p, tag)
end

local function coinHaltere(dossier, o: Vector3, i: number, rang: number)
	local c = o + COIN_HALTERE
	-- la surface d'effet : BasePart directe du zoo (contrat : nom, tag, attributs)
	local tapis = Voxel.brique(dossier, "ZoneForce", V(16, 0.4, 14), c + V(0, 0.4, 0), rgb(44, 46, 60))
	tapis:SetAttribute("Terrain", i)
	tapis:SetAttribute("Haltere", rang)
	CollectionService:AddTag(tapis, "ZoneForce")

	local m = Voxel.modele(dossier, "CoinHaltere", c)
	for _, b in { { 0, 7.3, 17.4, 0.8 }, { 0, -7.3, 17.4, 0.8 }, { 8.3, 0, 0.8, 14 }, { -8.3, 0, 0.8, 14 } } do
		Voxel.neon(m, "Bord", V(b[3], 0.5, b[4]), c + V(b[1], 0.5, b[2]), C.jaune)
	end
	Voxel.deco(m, "Cible", V(6, 0.1, 6), c + V(0, 0.65, -2), C.jaune)
	Voxel.deco(m, "Cible", V(4.6, 0.1, 4.6), c + V(0, 0.7, -2), rgb(70, 74, 96))
	-- support où repose la barre : le client pose le modèle dessus
	for _, x in { -2, 2 } do
		Voxel.deco(m, "Support", V(0.7, 2.4, 1.4), c + V(x, 1.7, 3), C.grisFonce)
		Voxel.deco(m, "Berceau", V(0.9, 0.7, 0.4), c + V(x, 3.1, 2.5), C.rouge)
		Voxel.deco(m, "Berceau", V(0.9, 0.7, 0.4), c + V(x, 3.1, 3.5), C.rouge)
	end
	repere(dossier, "PlaceHaltere", CFrame.new(c + V(0, 3.2, 3)), i, "Haltere", rang)

	local h = Progression.HALTERES[rang]
	local f = Voxel.panneau(m, CFrame.new(c + V(0, 10, 6.2)), 15, 3.6, C.noir)
	for _, x in { -6.6, 6.6 } do
		Voxel.deco(m, "Mat", V(0.7, 8.4, 0.7), c + V(x, 4.4, 6.2), C.noir)
	end
	Construction.ecrire(f, Enum.NormalId.Front, h.nom .. "\n+" .. Format.nombre(h.gain) .. " XP par levée", C.jaune)
end

----------------------------------------------------------------------------------- Façade

-- Rend l'étiquette de l'enseigne (son texte change sans reconstruire la façade).
local function facade(dossier, o: Vector3, niveau: number): TextLabel
	local rang = if niveau >= 7 then 5 elseif niveau >= 5 then 4 elseif niveau >= 3 then 3 elseif niveau >= 1 then 2 else 1
	local mur = ({ rgb(176, 116, 66), rgb(236, 90, 70), rgb(140, 80, 200), rgb(52, 110, 230), rgb(255, 194, 30) })[rang]
	local liseret = ({ C.boisFonce, C.creme, C.cyan, C.blanc, C.rouge })[rang]
	local bas = 3 + rang
	local haut = ({ 12, 13, 15, 18, 20 })[rang]
	local c = o + V(0, 0, 0.5)
	local m = Voxel.modele(dossier, "Facade", c)

	for _, x in { -27.5, 27.5 } do
		Voxel.brique(m, "Mur", V(34, bas, 1.6), c + V(x, bas / 2, 0), mur)
		Voxel.deco(m, "Liseret", V(34, 0.7, 2), c + V(x, bas + 0.35, 0), liseret)
		for k = -2, 2 do
			Voxel.deco(m, "Creneau", V(3, 1.8, 1.8), c + V(x + k * 7.5, bas + 1.5, 0), mur)
		end
	end
	for _, x in { -11, 11 } do
		Voxel.brique(m, "Colonne", V(3.4, haut, 3.4), c + V(x, haut / 2, 0), mur)
		for _, y in { 0.6, haut * 0.6, haut } do
			Voxel.deco(m, "Bague", V(4.4, 1.2, 4.4), c + V(x, y, 0), liseret)
		end
		if rang >= 3 then
			Voxel.oeuf(m, c + V(x, haut + 0.6, 0), C.blanc, mur, 0.9, true)
		else
			Voxel.neon(m, "Boule", V(2, 2, 2), c + V(x, haut + 1.6, 0), C.jaune)
		end
	end
	local enseigne = Voxel.panneau(m, CFrame.new(c + V(0, haut - 1.5, 0)), 18, 5.4, C.noir)
	local texte = Construction.ecrire(enseigne, Enum.NormalId.Front, "")

	if rang >= 2 then
		for _, x in { -36, -22, 22, 36 } do
			Voxel.drapeau(m, c + V(x, bas, 0), 7 + rang, if rang >= 5 then C.rouge else liseret:Lerp(C.rose, 0.5))
		end
	end
	if rang >= 3 then
		for x = -9, 9, 3 do
			Voxel.neon(m, "Lumiere", V(1, 1, 1), c + V(x, haut + 2.4, 0), if x % 2 == 0 then C.jaune else C.rose)
		end
	end
	if rang >= 4 then
		for _, x in { -42, 42 } do
			Voxel.brique(m, "Tour", V(6, haut, 6), c + V(x, haut / 2, 0), mur)
			Voxel.deco(m, "Fenetre", V(2, 3, 0.4), c + V(x, haut - 4, -3.1), C.jaune)
			for k = 0, 2 do
				Voxel.deco(m, "Toit", V(7.6 - k * 2.4, 2, 7.6 - k * 2.4), c + V(x, haut + 1 + k * 2, 0), if rang >= 5 then C.rouge else C.violet)
			end
		end
	end
	if rang >= 5 then
		for k, couleur in { C.rouge, C.orange, C.jaune, C.herbeClaire, C.bleu, C.violet } do
			local y, l = haut + 9 - k * 0.9, 13 - k
			Voxel.neon(m, "Arc", V(l * 2 - 4, 0.9, 0.9), c + V(0, y, 0), couleur)
			for _, x in { -1, 1 } do
				Voxel.neon(m, "Arc", V(0.9, y - haut, 0.9), c + V(x * (l - 1.5), (y + haut) / 2, 0), couleur)
			end
		end
		for _, x in { -14, 14 } do
			Voxel.brique(m, "Socle", V(6, 3, 6), c + V(x, 1.5, -5), C.blanc)
			Creature.creer("dragon", 0.8, CFrame.new(c + V(x, 3, -5)), m)
		end
	end
	return texte
end

------------------------------------------------------------------------------------ Animaux

local function animal(dossier, o: Vector3, zone, id: string, a, rang: number)
	local e = Especes.parId[a.e]
	-- à sa taille réelle, comme dans les mains
	local modele = Creature.creer(a.e, 1, CFrame.new(o), dossier, a.t, a.m)
	local taille = modele:GetExtentsSize()
	-- il tourne sur lui-même : la même marge partout, et toujours un peu de place pour marcher
	local marge = math.min(math.max(taille.X, taille.Z) / 2 + 1.5, (zone.x2 - zone.x1) / 2 - 3)
	local min = o + Vector3.new(zone.x1 + marge, 0.4, zone.z1 + marge)
	local max = o + Vector3.new(zone.x2 - marge, 0.4, zone.z2 - marge)
	local depart = Vector3.new(
		math.clamp(o.X + zone.x1 + 8 + (rang % 3) * 10, min.X, max.X), 0.4,
		math.clamp(o.Z + zone.z1 + 10 + (rang // 3 % 5) * 14, min.Z, max.Z))
	modele:PivotTo(modele:GetPivot() + (depart - o))
	modele:SetAttribute("Id", id) -- le client mémorise la position de chaque animal
	modele:SetAttribute("Min", min)
	modele:SetAttribute("Max", max)
	local label = Construction.etiquette(modele.PrimaryPart, e.nom .. "\n" .. Format.nombre(Economie.revenuAnimal(a)) .. " $/s", taille.Y * 0.6 + 1, 60)
	label.TextColor3 = if a.m == "normal" then Reglages.RARETES[e.rang].couleur else Variantes.MATIERES[a.m].couleur
	CollectionService:AddTag(modele, "Animal")
end

-- Ce qui est déjà construit : caches[dossier] = { proprietaire, parties = { [nom] = { signe, objets, extra } } }
local caches = {}

-- Ne reconstruit la partie que si sa signature change (signe = nil : on la retire).
local function partie(dossier: Folder, parties, nom: string, signe: any, construire: ((Folder) -> any)?)
	local p = parties[nom]
	if p and p.signe == signe then
		return p.extra
	end
	if p then
		for _, o in p.objets do
			o:Destroy()
		end
		parties[nom] = nil
	end
	if signe == nil or not construire then
		return nil
	end
	local brouillon = Instance.new("Folder")
	local extra = construire(brouillon)
	local objets = brouillon:GetChildren()
	for _, o in objets do
		o.Parent = dossier
	end
	parties[nom] = { signe = signe, objets = objets, extra = extra }
	return extra
end

function Zoo.vider(dossier: Folder)
	caches[dossier] = nil
	dossier:ClearAllChildren()
end

function Zoo.construire(dossier: Folder, i: number, profil, proprietaire: Player)
	if not caches[dossier] or caches[dossier].proprietaire ~= proprietaire then
		Zoo.vider(dossier)
		caches[dossier] = { proprietaire = proprietaire, parties = {} }
	end
	local parties = caches[dossier].parties
	local o = Carte.origine(i)

	local niveau = profil.palier
	local rang = if niveau >= 7 then 7 elseif niveau >= 5 then 5 elseif niveau >= 3 then 3 elseif niveau >= 1 then 1 else 0
	local enseigne = partie(dossier, parties, "facade", rang, function(d)
		return facade(d, o, rang)
	end)
	enseigne.Text = "Zoo de " .. proprietaire.DisplayName .. "\n" .. Format.nombre(Economie.revenu(profil)) .. " $/s"

	partie(dossier, parties, "haltere", profil.haltere, function(d)
		coinHaltere(d, o, i, profil.haltere)
	end)
	partie(dossier, parties, "canon", profil.canon, function(d)
		repere(d, "PlaceCanon", Carte.canon(i), i, "Canon", profil.canon)
	end)
	for achat, b in { haltere = { BOUTON_HALTERE, Progression.HALTERES }, canon = { BOUTON_CANON, Progression.CANONS } } do
		local suivant = b[2][profil[achat] + 1]
		partie(dossier, parties, "bouton" .. achat, if suivant then suivant.id else nil, function(d)
			bouton(d, o + b[1], achat, suivant.nom, suivant.prix)
		end)
	end
	partie(dossier, parties, "boutonAffiche", if profil.affiche < Reglages.AFFICHE_MAX then profil.affiche else nil, function(d)
		bouton(d, o + BOUTON_AFFICHE, "affiche", "Affiche niv. " .. (profil.affiche + 1) .. " (revenu +10 %)", Economie.coutAffiche(profil.affiche))
	end)

	-- Zones
	local presents = {}
	for z, zone in ZONES do
		local capacite = Economie.capacite(profil.palier, z)
		local milieu = Vector3.new((zone.x1 + zone.x2) / 2, 0, (zone.z1 + zone.z2) / 2)
		local theme = if capacite > 0 then profil.themes[z] else "ferme"
		local panneau = partie(dossier, parties, "zone" .. z, theme, function(d)
			if capacite == 0 then
				chantier(d, o, zone, z)
				return nil
			end
			biome(d, o, zone, theme, Random.new(i * 10 + z))
			local p = o + Vector3.new(milieu.X, 0, zone.z2 - 1)
			local f = Voxel.panneau(d, CFrame.new(p + Vector3.new(0, 11, 0)), 14, 4.6, C.noir)
			for _, x in { -6, 6 } do
				Voxel.deco(d, "Pied", Vector3.new(1, 9, 1), p + Vector3.new(x, 4.5, 0), C.boisFonce)
			end
			return Construction.ecrire(f, Enum.NormalId.Front, "")
		end)
		if panneau then
			panneau.Text = ("Enclos %d : %s\n%d / %d"):format(z, Especes.THEMES[theme].nom, Economie.compter(profil, z), capacite)

			local ids = {}
			for id, a in profil.animaux do
				if a.z == z then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for k, id in ids do
				local a = profil.animaux[id]
				local nom = "animal:" .. id
				presents[nom] = true
				partie(dossier, parties, nom, ("%d %s %s %s"):format(z, a.e, a.t, a.m), function(d)
					animal(d, o, zone, id, a, k - 1)
				end)
			end
		end
	end
	for nom in parties do
		if nom:sub(1, 7) == "animal:" and not presents[nom] then
			partie(dossier, parties, nom, nil)
		end
	end

	-- Palier suivant
	local palier = Reglages.PALIERS[profil.palier + 1]
	partie(dossier, parties, "boutonPalier", if palier then profil.palier else nil, function(d)
		local nom = if Economie.capacite(profil.palier, palier.zone) == 0 then "Ouvrir l'enclos " .. palier.zone
			else ("Enclos %d : %d places"):format(palier.zone, palier.places)
		bouton(d, o + ZONES[palier.zone].bouton, "palier", nom, palier.prix)
	end)
end

return Zoo
