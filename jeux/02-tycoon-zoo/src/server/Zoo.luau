--[[
	Rôle    : construit le contenu d'un terrain d'après le profil du propriétaire : enclos, animaux,
	          coin haltère devant le zoo, boutons au sol, façade. Seules les parties qui ont changé sont
	          reconstruites (les animaux inchangés restent). La vente et les œufs sont au marché.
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
local Blocs = require(Shared.Blocs)
local Creature = require(Shared.Creature)
local Monde = require(Shared.Monde)
local Carte = require(script.Parent.Carte)

local C = Voxel.C
local rgb = Color3.fromRGB
local V = Vector3.new

local Zoo = {}

-- Positions locales (par rapport à l'origine du terrain).
-- Devant le zoo, sur le trottoir : l'haltère à gauche de l'entrée, le canon en vitrine à droite.
-- Le bouton d'amélioration de chacun est juste devant lui, côté rue.
local VITRINE_CANON = Vector3.new(26, 0, -9)
local COIN_HALTERE = Vector3.new(-26, 0, -9.5)
local BOUTON_HALTERE = Vector3.new(-26, 0, -22.5)
local BOUTON_CANON = Vector3.new(26, 0, -22.5)
local BOUTON_AFFICHE = Vector3.new(16, 0, 36)
local DOS = CFrame.Angles(0, math.pi, 0) -- les modèles du quartier regardent vers +Z, la rue est vers -Z
local ZONES = {
	{ x1 = -42, x2 = -6, z1 = 74, z2 = 150, bouton = Vector3.new(-14, 0, 66) },
	{ x1 = 6, x2 = 42, z1 = 74, z2 = 150, bouton = Vector3.new(14, 0, 66) },
	Monde.ENCLOS3, -- derrière les deux autres : seul son bouton se voit tant qu'il n'est pas acheté
}

local function bouton(dossier, position: Vector3, achat: string, nom: string, prix: number, rang: number?)
	-- petite dalle voxel posée au sol ; le client passe sa plaque au vert quand on peut payer
	Blocs.village(dossier, "v_bouton", CFrame.new(position + V(0, 0.2, 0)), false, 0.8)
	local p = Voxel.brique(dossier, "Bouton", V(4.4, 0.5, 4.4), position + V(0, 0.7, 0), rgb(140, 144, 156))
	p.CanCollide = false
	p:SetAttribute("Achat", achat)
	p:SetAttribute("Nom", nom)
	p:SetAttribute("Prix", prix)
	p:SetAttribute("Bloque", false)
	p:SetAttribute("Rang", rang) -- haltère ou canon vendu : le client le montre en 3D
	local label = Construction.etiquette(p, nom .. "\n" .. Format.argent(prix), 5, 60) -- le client agrandit la portée du seul achat visé
	label.Name = "Texte"
	CollectionService:AddTag(p, "BoutonAchat")
	return p
end

----------------------------------------------------------------------------- Biomes des zones

-- Lumières qui flottent dans l'enclos (le reste est dans les meshes de outils-3d/voxel_enclos.py).
local POUSSIERES = { foret = C.jaune, cristal = C.cyan }

-- Clôture en dur : on entre par le portail. cotes = { x, z, longueur x, longueur z }
local function clore(m, c: Vector3, l: number, pr: number, devant: { { number } })
	local cotes = { { 0, pr / 2, l, 1.6 }, { l / 2, 0, 1.6, pr }, { -l / 2, 0, 1.6, pr } }
	for _, e in table.move(devant, 1, #devant, 4, cotes) do
		Blocs.mur(m, V(e[3], 5, e[4]), CFrame.new(c + V(e[1], 2.5, e[2])))
	end
end

-- Un biome complet : pelouse en damier et chemin, portail, barrières, abri, mare, arbres, mangeoire.
local function biome(dossier, o: Vector3, zone, theme: string, rng: Random)
	local nom = if theme == "foret" or theme == "cristal" then theme else "prairie"
	local l, pr = zone.x2 - zone.x1, zone.z2 - zone.z1
	local c = o + V((zone.x1 + zone.x2) / 2, 0.1, (zone.z1 + zone.z2) / 2)
	local m = Voxel.modele(dossier, "Biome", c)
	Blocs.village(m, "e_sol_" .. nom, CFrame.new(c), false)
	Blocs.village(m, "e_avant_" .. nom, CFrame.new(c - V(0, 0, pr / 2)))
	Blocs.village(m, "e_fond_" .. nom, CFrame.new(c + V(0, 0, pr / 2)))
	Blocs.village(m, "e_decor_" .. nom, CFrame.new(c + V(0, 0.2, 0)))
	for _, cote in { -1, 1 } do
		Blocs.village(m, "e_cote_" .. nom, CFrame.new(c + V(cote * l / 2, 0, 0)))
	end
	clore(m, c, l, pr, { { -11.7, -pr / 2, 12.6, 1.6 }, { 11.7, -pr / 2, 12.6, 1.6 }, { 8.4, 33, 14, 1 }, { 15.2, 28, 1, 11 } })
	if POUSSIERES[nom] then
		for k = 1, 8 do
			local p = c + V(rng:NextNumber(3 - l / 2, l / 2 - 3), rng:NextNumber(4, 11), rng:NextNumber(6 - pr / 2, pr / 2 - 6))
			Voxel.anime(Voxel.neon(m, "Poussiere", V(0.6, 0.6, 0.6), p, POUSSIERES[nom]), "Flotte", k, { Ampleur = 1.4 })
		end
	end
end

-- Zone pas encore ouverte : un chantier.
local function chantier(dossier, o: Vector3, zone, numero: number)
	local l, pr = zone.x2 - zone.x1, zone.z2 - zone.z1
	local c = o + V((zone.x1 + zone.x2) / 2, 0.1, (zone.z1 + zone.z2) / 2)
	local m = Voxel.modele(dossier, "Chantier", c)
	Blocs.village(m, "e_chantier", CFrame.new(c))
	clore(m, c, l, pr, { { 0, -pr / 2, l, 1.6 } })
	local p = c + V(0, 0, 8 - pr / 2)
	Blocs.village(m, "v_panneau_chantier", CFrame.new(p) * DOS)
	Construction.ecrire(Blocs.texte(m, V(13.4, 5.4, 1.5), CFrame.new(p + V(0, 6, 0))), Enum.NormalId.Front, "Enclos " .. numero .. "\nà construire")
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

-- rang : le meilleur, il donne l'xp ; montre : celui qu'on voit.
local function coinHaltere(dossier, o: Vector3, i: number, rang: number, montre: number, gain: number)
	local c = o + COIN_HALTERE
	-- la surface d'effet : BasePart directe du zoo (contrat : nom, tag, attributs)
	local tapis = Voxel.brique(dossier, "ZoneForce", V(11, 0.4, 11), c + V(0, 0.4, 0), rgb(110, 220, 66))
	tapis:SetAttribute("Terrain", i)
	tapis:SetAttribute("Haltere", rang)
	CollectionService:AddTag(tapis, "ZoneForce")
	tapis.Transparency = 1 -- la zone reste carrée pour le serveur, on voit un disque
	local disque = Voxel.deco(dossier, "Disque", V(0.3, 12.4, 12.4), CFrame.new(c + V(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 235, 80))
	disque.Shape, disque.Material, disque.Transparency = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, 0.7

	local m = Voxel.modele(dossier, "CoinHaltere", c)
	for k = 0, 35 do -- anneau blanc, un trait sur deux
		local a = k * math.pi / 18
		if k % 2 == 0 then
			Voxel.neon(m, "Bord", V(1.5, 0.2, 0.5), CFrame.new(c + V(math.sin(a) * 6.4, 0.55, math.cos(a) * 6.4)) * CFrame.Angles(0, a, 0), C.blanc).Transparency = 0.35
		end
	end
	-- la barre flotte au milieu (animée par le client)
	repere(dossier, "PlaceHaltere", CFrame.new(c + V(0, 6.2, 0)), i, "Haltere", montre)

	local h = Progression.HALTERES[rang]
	-- petit panneau à côté de la zone, tourné vers le joueur qui arrive
	local pied = CFrame.new(c + V(9.6, 0.25, 1.5)) * CFrame.Angles(0, 0.3, 0)
	Blocs.village(m, "v_panneau_haltere", pied * DOS)
	local f = Blocs.texte(m, V(6, 2, 1.5), pied * CFrame.new(0, 3.75, 0))
	local t = Construction.ecrire(f, Enum.NormalId.Front, h.nom .. "\n+" .. Format.nombre(gain) .. " XP par levée\nPlus de force = plus loin", C.jaune)
	t.Size = UDim2.fromScale(1, 0.84) -- trois lignes : le cadre du panneau mordait la dernière
end

----------------------------------------------------------------------------------- Façade

-- Rend l'étiquette de l'enseigne (son texte change sans reconstruire la façade).
local function facade(dossier, o: Vector3, niveau: number): TextLabel
	local rang = if niveau >= 7 then 5 elseif niveau >= 5 then 4 elseif niveau >= 3 then 3 elseif niveau >= 1 then 2 else 1
	local bas, haut = ({ 5, 5, 6, 7, 8 })[rang], ({ 12, 13, 15, 18, 20 })[rang] -- mêmes hauteurs que facade() de voxel_village.py
	local c = o + V(0, 0.2, 0.5)
	local m = Voxel.modele(dossier, "Facade", c)
	Blocs.village(m, "v_facade" .. rang, CFrame.new(c) * DOS)
	for _, cote in { -1, 1 } do
		Blocs.mur(m, V(34, bas, 2.4), CFrame.new(c + V(cote * 27.5, bas / 2, 0)))
		Blocs.mur(m, V(4, haut, 4), CFrame.new(c + V(cote * 11, haut / 2, 0)))
		if rang >= 4 then
			Blocs.mur(m, V(6.4, haut, 6.4), CFrame.new(c + V(cote * 42, haut / 2, 0)))
		end
	end
	local texte = Construction.ecrire(Blocs.texte(m, V(17.4, 5, 2.5), CFrame.new(c + V(0, haut - 1.5, 0))), Enum.NormalId.Front, "")
	if rang >= 2 then
		local teinte = ({ C.rose, C.rose, C.cyan, C.jaune, C.rouge })[rang]
		for _, x in { -36, -22, 22, 36 } do
			Voxel.drapeau(m, c + V(x, bas, 0), 7 + rang, teinte)
		end
	end
	if rang >= 5 then
		for _, x in { -14, 14 } do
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
	label.TextColor3 = if a.m == "normal" then Economie.rarete(a).couleur else Variantes.MATIERES[a.m].couleur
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

	local haltere, canon = Economie.montre(profil, "haltere"), Economie.montre(profil, "canon")
	partie(dossier, parties, "haltere", profil.haltere .. ":" .. haltere .. ":" .. profil.rebirths, function(d)
		coinHaltere(d, o, i, profil.haltere, haltere, Economie.gainLevee(profil))
	end)
	partie(dossier, parties, "canon", canon, function(d)
		repere(d, "PlaceCanon", Carte.canon(i), i, "Canon", canon)
		repere(d, "VitrineCanon", CFrame.new(o + VITRINE_CANON), i, "Canon", canon) -- à côté du zoo, pour frimer
	end)
	for achat, b in { haltere = { BOUTON_HALTERE, Progression.HALTERES }, canon = { BOUTON_CANON, Progression.CANONS } } do
		local suivant = b[2][profil[achat] + 1]
		partie(dossier, parties, "bouton" .. achat, if suivant then suivant.id else nil, function(d)
			bouton(d, o + b[1], achat, suivant.nom, suivant.prix, profil[achat] + 1)
		end)
	end
	partie(dossier, parties, "boutonAffiche", if profil.affiche < Reglages.AFFICHE_MAX then profil.affiche else nil, function(d)
		bouton(d, o + BOUTON_AFFICHE, "affiche", "Affiche niv. " .. (profil.affiche + 1) .. " (revenu +10 %)", Economie.coutAffiche(profil.affiche))
	end)

	-- Zones
	local presents = {}
	for z, zone in ZONES do
		local capacite = Economie.capacite(profil, z)
		local milieu = Vector3.new((zone.x1 + zone.x2) / 2, 0, (zone.z1 + zone.z2) / 2)
		local theme = if capacite > 0 then profil.themes[z] else "ferme"
		local panneau = partie(dossier, parties, "zone" .. z, if z == 3 and capacite == 0 then nil else theme, function(d)
			if capacite == 0 then
				chantier(d, o, zone, z)
				return nil
			end
			biome(d, o, zone, theme, Random.new(i * 10 + z))
			local p = o + Vector3.new(milieu.X, 0, zone.z2 - 1)
			Blocs.village(d, "v_panneau_enclos", CFrame.new(p) * DOS)
			local f = Blocs.texte(d, Vector3.new(13.4, 4.2, 1.5), CFrame.new(p + Vector3.new(0, 11, 0)))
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
				partie(dossier, parties, nom, ("%d %s %s %s %s"):format(z, a.e, a.t, a.m, tostring(a.r)), function(d)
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
		local nom = if Economie.capacite(profil, palier.zone) == 0 then "Ouvrir l'enclos " .. palier.zone
			else ("Enclos %d : %d places"):format(palier.zone, palier.places)
		bouton(d, o + ZONES[palier.zone].bouton, "palier", nom, palier.prix)
	end)
	partie(dossier, parties, "boutonEnclos3", if profil.enclos3 then nil else true, function(d)
		bouton(d, o + ZONES[3].bouton, "enclos3", "Ouvrir l'enclos 3", Reglages.ENCLOS3_PRIX)
	end)
end

return Zoo
