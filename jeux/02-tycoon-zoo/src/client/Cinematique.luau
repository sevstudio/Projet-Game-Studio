--[[
	Rôle    : après le vol. Atterrissage de super-héros (poing au sol, puis la tête se lève), marche vers la
	          maman endormie, prise de l'œuf ; il éclôt, les silhouettes de la zone défilent avec leur
	          « 1 sur N » et s'arrêtent sur l'animal que le SERVEUR a tiré ; il prend ses couleurs, puis
	          sa taille et sa matière. Puis la caméra du retour au zoo. Tout est chez ce joueur
	          seulement ; « passer » raccourcit (le serveur tient le temps).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Creature = require(Shared.Creature) :: any
local Progression = require(Shared.Progression)
local Variantes = require(Shared.Variantes)
local Ui = require(script.Parent.Ui)
local Scene = require(script.Parent.Scene)
local Poses = require(script.Parent.Poses)
local Nid = require(script.Parent.Nid)

local Cinematique = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local lisse, part = Scene.lisse, Scene.part
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()
local HAUT = Vector3.yAxis

local OEUF = Reglages.OEUF_NID_ECHELLE -- 1 = 3,9 studs de haut

-- Légende en bas de l'écran : les explications de la première fois.
local function legende(s, texte: string): TextLabel
	local t = Scene.gros(s, texte, 28, BLANC, UDim2.fromScale(0.5, 0.86))
	t.Size = UDim2.new(0.94, -290, 0, 64) -- laisse la place du bouton « passer »
	t.TextWrapped = true
	Ui.rebond(t, 0.7)
	return t
end

---------------------------------------------------------------------------------- La marche

-- L'œuf au-dessus de sa tête (pied de l'œuf), pose « brandit ».
local function dansLesMains(racine: CFrame): CFrame
	return racine * CFrame.new(0, 2.75, -0.35)
end

-- Sol visible près du nid : la paille du décor (disque de 17 studs) ne répond pas aux rayons.
local function solNid(p: Vector3, nid: Vector3): number
	local y = Scene.sol(p).Y
	return if ((p - nid) * V(1, 0, 1)).Magnitude < 16.5 then math.max(y, nid.Y + 0.6) else y
end

-- data : événement « atterrissage » (CONTRAT.md)
function Cinematique.atterrissage(data)
	local r, h = Scene.personnage()
	if not r or not h then
		return
	end
	local s = Scene.ouvrir("marche", data.duree + 4, 10)
	local pantin = Scene.pantin(s)
	local debout = Scene.debout(r, h)
	local nid, aire = data.nid :: Vector3, data.aire :: Vector3
	local sens = ((nid - aire) * V(1, 0, 1)).Unit
	local droite = sens:Cross(HAUT)
	local but = nid - sens * 11.6 -- l'œuf est à portée de bras
	local trajet = (but - aire).Magnitude
	local zone = Progression.zone(data.zone)
	Nid.installer(s, data.zone)
	Scene.dalles(data.zone)
	local oeuf = Nid.oeuf(s.dossier, data.zone, data.oeuf)
	local pose = CFrame.new(nid + Nid.BORD)
	Nid.poser(oeuf, pose, OEUF)

	Scene.barres(s, 0.09, true)
	Scene.cri(s, zone.emoji .. " " .. zone.nom:upper(), 58, zone.couleur, UDim2.fromScale(0.5, 0.2), 1.5)
	if data.premiere then
		legende(s, "Chut, la maman dort ! Prends l'œuf sans la réveiller.")
	end
	Scene.boutonPasser(s, Scene.demanderPassage)

	if Ui.reduit() then
		pantin.mettre("brandit", 60)
		local ici = CFrame.lookAlong(but * V(1, 0, 1) + HAUT * (solNid(but + HAUT * 3, nid) + debout), sens)
		pantin.placer(ici)
		Nid.poser(oeuf, dansLesMains(ici), OEUF)
		Scene.animer(s, 0, function()
			return CFrame.lookAt(but - sens * 9 + droite * 7 + HAUT * 6, nid + HAUT * 3)
		end)
		return
	end

	-- Instants, à l'échelle de la durée du serveur.
	local e = data.duree / 7
	local REGARD, LEVE, DEPART, ARRIVEE, PRISE = 0.95 * e, 1.7 * e, 2.05 * e, 5 * e, 5.55 * e
	local pas, regarde, pris = 0, false, false
	local sol = Scene.sol(aire + HAUT * 3).Y
	-- coupe franche : le voici de face, au ras du sol, la tête baissée
	pantin.mettre("heros", 60)
	Scene.couronne(s, V(aire.X, sol + 0.2, aire.Z), 10, 9, V(1.1, 1.1, 1.1), rgb(226, 214, 196), 2.5, 0.9)

	Scene.animer(s, 0, function(t, dt)
		local k = part(t, DEPART, ARRIVEE)
		local avance = k + 0.6 * (lisse(k) - k) -- départ et arrivée en douceur
		local ici = aire:Lerp(but, avance)
		sol += (solNid(V(ici.X, sol + 3, ici.Z), nid) - sol) * (1 - math.exp(-14 * dt)) -- il descend de l'aire
		local phase = avance * trajet * 0.8
		local bas = Poses.HEROS_BAS -- un genou à terre
		if t < REGARD then
			pantin.mettre("heros", 40)
		elseif t < LEVE then
			if not regarde then -- d'un coup, la tête se lève
				regarde = true
				Ui.son("PORTE_CLAQUE", 0.5, 0.25, 1.8)
				Scene.secouer(s, 0.25)
			end
			pantin.mettre("herosRegard", 34)
		elseif t < DEPART then
			bas *= 1 - lisse(part(t, LEVE, DEPART))
			pantin.mettre("debout", 10)
		elseif k < 0.98 then
			bas = 0
			pantin.mettre(Poses.marche(phase, 1.3 - 0.35 * lisse((k - 0.6) / 0.4)), 18)
			if phase // math.pi > pas then
				pas = phase // math.pi
				Ui.son("CLIC", 0.5, 0.1, 0.65)
			end
		elseif t < PRISE then
			bas = 0.55 * lisse(part(t, ARRIVEE, PRISE))
			pantin.mettre("prendre", 12)
		else
			bas = 0.55 * (1 - lisse(part(t, PRISE, PRISE + 0.4)))
			pantin.mettre("brandit", 11)
		end
		local balance = if k > 0 and k < 1 then math.abs(math.sin(phase)) * 0.2 else 0
		local racine = CFrame.lookAlong(V(ici.X, sol + debout - bas + balance, ici.Z), sens)
		pantin.placer(racine)

		-- l'œuf quitte le bord du nid : il le soulève au-dessus de sa tête
		if t >= PRISE - 0.1 then
			if not pris then
				pris = true
				Ui.son("REUSSITE", 0.8, 0.35, 1.4)
				Scene.gerbe(s, pose.Position + HAUT * 2.5, HAUT, 10, 6, 1.2, 0.5, { zone.couleur, BLANC }, 0.7, true)
			end
			local x = lisse(part(t, PRISE - 0.1, PRISE + 0.5))
			-- il monte d'abord, puis passe au-dessus de lui : il ne traverse pas le visage
			local mains = dansLesMains(racine)
			Nid.poser(oeuf, CFrame.new(pose.Position:Lerp(mains.Position, x ^ 4) + HAUT * (mains.Y - pose.Y) * (x - x ^ 4)), OEUF)
		end

		-- 1. de face, en contre-plongée ; 2. de côté, on découvre la maman ; 3. par-dessus son épaule
		local corps = V(ici.X, sol + 2.4, ici.Z)
		if t < DEPART - 0.05 then
			local serre = if regarde then lisse(part(t, REGARD, REGARD + 0.18)) else 0
			local oeil = corps + sens * (9.5 - 0.5 * t) + droite * 3 - HAUT * 1.1
			return CFrame.lookAt(oeil, corps + HAUT * 0.1), 52 - 9 * serre
		end
		local marche = part(t, DEPART - 0.05, ARRIVEE)
		local cote = CFrame.lookAt(corps + droite * (12 - 3 * marche) - sens * (3 + 5 * marche) + HAUT * (1.5 + 2.5 * marche), corps + sens * (5 + 6 * marche) + HAUT * 0.6)
		local epaule = CFrame.lookAt(but - sens * 5.6 + droite * 7.5 + HAUT * 6, nid + V(-1.2, 3.4, 5))
		-- 4. il le brandit : on recule pour voir l'œuf entier, la maman derrière
		local brandi = CFrame.lookAt(but - sens * 9 + droite * 9.5 + HAUT * 4.5, but + sens * 4 + HAUT * 5.4)
		local vue = cote:Lerp(epaule, lisse((marche - 0.55) / 0.45)):Lerp(brandi, lisse(part(t, PRISE - 0.05, PRISE + 0.6)))
		return vue, 60 - 6 * lisse(part(t, ARRIVEE, PRISE)) + 8 * lisse(part(t, PRISE, PRISE + 0.6))
	end)
end

---------------------------------------------------------------------------------- Le tirage

-- Modèle posé debout, face à la caméra (+Z), mis à la hauteur voulue. Rend { modele, rel } :
-- PivotTo(point au sol * rel).
local function figurant(s, espece: string, hauteur: number, taille: string?, matiere: string?)
	local m = Creature.creer(espece, 1, CFrame.identity, s.dossier, taille, matiere)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
	local _, avant = m:GetBoundingBox()
	-- un animal très large ne déborde pas sur son voisin
	m:ScaleTo(m:GetScale() * hauteur / math.max(avant.Y, avant.X * 0.85))
	local boite, dim = m:GetBoundingBox()
	local pied = boite.Position - HAUT * (dim.Y / 2)
	local pivot = CFrame.new(-pied) * m:GetPivot()
	-- repère à donner à PivotTo quand le modèle a été agrandi de `k` : les pieds restent au sol
	local function rel_(k: number): CFrame
		return angles(0, math.pi, 0) * (pivot.Rotation + pivot.Position * k)
	end
	return { modele = m, rel_ = rel_, rel = rel_(1) }
end

local function noircir(m: Model)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color, p.Material, p.CastShadow = rgb(12, 11, 22), Enum.Material.SmoothPlastic, false
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
		elseif p:IsA("SurfaceAppearance") or p:IsA("Decal") then
			p:Destroy()
		end
	end
end

local ECART = 7 -- studs entre deux silhouettes

-- data : événement « tirage » (CONTRAT.md)
function Cinematique.tirage(data)
	local r, h = Scene.personnage()
	if not r or not h then
		return
	end
	local tiree = Especes.parId[data.e].rang
	local info = Reglages.RARETES[tiree]
	local calme = Ui.reduit()
	local s = Scene.ouvrir("tirage", data.duree + 30, 10)
	s.premiere = data.premiere
	-- l'index arrive à jour avec la révélation : on regarde avant
	local cle = table.concat({ data.e, data.t, data.m }, ";")
	s.nouveau = Ui.etat ~= nil and Ui.etat.index ~= nil and not Ui.etat.index[cle]
	local pantin = Scene.pantin(s)
	local nid = data.nid :: Vector3
	Nid.installer(s, data.zone)
	Scene.dalles(data.zone)
	Scene.barres(s, 0.09, true)
	Scene.vignette(s, 0.4)

	-- L'œuf se pose devant le nid, la maman dort derrière ; le joueur regarde, à gauche.
	local scene = nid + V(0, 0, 15)
	scene = V(scene.X, solNid(scene + HAUT * 3, nid), scene.Z)
	local place = nid + V(-7.2, 0, 19)
	place = V(place.X, solNid(place + HAUT * 3, nid), place.Z)
	local debout = Scene.debout(r, h)
	local ici = CFrame.lookAt(place, V(scene.X, place.Y, scene.Z)) + HAUT * debout
	if pantin then -- ancré par le serveur ; ici on ne fait que le placer sur la scène
		pantin.mettre("emerveille", 10)
		pantin.placer(ici)
	end
	-- sa texture arrive pendant l'œuf : sinon l'animal se révèle gris le temps du chargement
	task.spawn(function()
		local m = Creature.creer(data.e, 1, CFrame.identity, nil, data.t, data.m)
		ContentProvider:PreloadAsync({ m })
		m:Destroy()
	end)
	local oeuf = Nid.oeuf(s.dossier, data.zone, data.oeuf)

	-- Découpage du temps, dans la durée du serveur : tremble, éclate, défile, tient, s'illumine.
	local eclosion = math.min(1.5, data.duree * 0.36)
	-- le serveur laisse encore plus d'une seconde avant la fiche : un petit œuf rare a le temps de défiler
	local arret = math.max(eclosion + 0.3 + 0.35 * tiree, data.duree - Reglages.TIRAGE_TENUE)
	local couleurs = arret + 0.6
	local speciale = data.t ~= "normal" or data.m ~= "normal"
	local variante = couleurs + 0.75 -- puis sa taille et sa matière
	-- instant d'arrivée sur chaque silhouette : les dernières (les plus rares) se font attendre
	local instants, somme = { 0 }, 0
	for k = 2, tiree do
		somme += 1 + 0.4 * k
		instants[k] = somme
	end
	for k = 1, tiree do
		instants[k] = eclosion + 0.3 + (arret - eclosion - 0.3) * (if somme > 0 then instants[k] / somme else 0)
	end

	local silhouettes = {}
	local function sortir()
		for k = 1, #Reglages.RARETES do
			local f = figurant(s, Economie.especeDe(data.zone, k), 4.4 + 0.3 * k)
			noircir(f.modele)
			f.trait = Ui.nouveau("Highlight", { FillTransparency = 1, OutlineColor = Reglages.RARETES[k].couleur, OutlineTransparency = 0.5, DepthMode = Enum.HighlightDepthMode.Occluded }, f.modele)
			silhouettes[k] = f
		end
	end

	local textes = {}
	local function effacer()
		for _, t in textes do
			t:Destroy()
		end
		textes = {}
	end
	local montre = 0
	local chances = Economie.chances(data.chance)
	local function annoncer(k: number)
		montre = k
		effacer()
		local rarete = Reglages.RARETES[k]
		textes = {
			Scene.gros(s, "1 sur " .. Format.nombre(100 / chances[k]), 44 + 7 * k, BLANC, UDim2.fromScale(0.5, 0.17)),
			Scene.gros(s, rarete.nom:upper():gsub("é", "É"), 28, rarete.couleur, UDim2.fromScale(0.5, 0.27)),
		}
		Ui.rebond(textes[1], 1.6)
		for i, f in silhouettes do
			f.trait.OutlineTransparency = if i == k then 0 else 0.6
		end
		if k == 3 then
			Scene.secouer(s, 0.3)
		end
		Ui.son("CLIC", 1, 0.5, 0.8 + 0.1 * k)
	end

	-- « passer » : on saute à l'arrêt, le serveur garde de quoi voir l'animal
	local decalage = 0
	local conseil = nil
	local heure = os.clock()
	local function sauter()
		local t = os.clock() - heure + decalage
		if t < arret then
			decalage += arret - t
			Scene.demanderPassage()
		end
	end
	local boutons = Scene.boutonPasser(s, sauter)
	if data.premiere then
		conseil = legende(s, "Plus ta CHANCE est haute, plus l'animal peut être rare !")
	end
	if calme then
		decalage = arret
		Scene.demanderPassage()
	end

	local craque, eclate, arrete, vivant = 0, nil, false, nil
	local rayons, gemme, croissance = {}, nil, 1
	local mains = dansLesMains(CFrame.lookAlong(nid + V(0, scene.Y - nid.Y + debout, 11.6), -Vector3.zAxis))
	local function allumer(couleur: Color3, n: number)
		for _, p in rayons do
			p:Destroy()
		end
		rayons = {}
		for i = 1, n do
			rayons[i] = Scene.bloc(s, V(0.7 + 0.16 * tiree, 1, 0.2), CFrame.new(scene), if i % 2 == 0 and n > 6 then BLANC else couleur, 0.45, true)
		end
	end
	Scene.animer(s, 0.45, function(reel)
		local t = reel + decalage

		-- 1. l'œuf tremble de plus en plus fort, trois craquements
		if not eclate then
			local k = t / eclosion
			if k < 1 then
				local saut = math.abs(math.sin(t * 14)) * math.max(0, k - 0.55) * 1.6
				local vole = lisse(t / 0.4) -- il quitte ses mains et se pose devant tout le monde
				local pied = mains.Position:Lerp(scene, vole) + HAUT * (math.sin(vole * math.pi) * 1.6 + saut)
				Nid.poser(oeuf, CFrame.new(pied) * angles(0, 0, math.sin(t * (20 + 20 * k)) * k * k * 0.3), OEUF)
				if craque < 3 and k > 0.26 * (craque + 1) then
					craque += 1
					Nid.fissurer(oeuf, craque, 1)
					Ui.son(if craque == 2 then "CRAQUE_2" else "CRAQUE_1", 1.5)
					Scene.secouer(s, 0.15 * craque)
				end
			else -- 2. il éclate
				eclate = os.clock()
				Nid.poser(oeuf, CFrame.new(scene), OEUF) -- « passer » : il n'avait pas fini de se poser
				Nid.eclater(oeuf, 1.5)
				sortir()
				Ui.son("PORTE_CLAQUE", 1.5, 0.5, 1.3)
				if not calme then
					Scene.voile(s, BLANC, 0.1, 0.45)
					Scene.secouer(s, 0.9)
					Scene.couronne(s, scene + HAUT, 14, 12, V(1.6, 1.6, 1.6), BLANC, 5, 0.8)
				end
			end
		else
			local te = os.clock() - eclate
			if #oeuf.voxels > 0 then
				if te > 1.1 or calme then
					Nid.detruire(oeuf)
				else
					Nid.eclats(oeuf, te)
				end
			end
		end

		-- 3. les silhouettes défilent
		local u = 1 -- silhouette au centre (à virgule pendant le glissement)
		if eclate then
			local k = 1
			while k < tiree and t >= instants[k + 1] do
				k += 1
			end
			u = k
			if k < tiree then
				-- tient un instant, puis file vers la suivante
				u = k + lisse((part(t, instants[k], instants[k + 1]) - 0.4) / 0.6)
			end
			if t >= arret then
				u = tiree
			end
			local cran = math.floor(u + 0.5)
			if cran ~= montre and not arrete then
				annoncer(cran)
			end
			local pop = if calme then 1 else math.max(0.05, Scene.elan((os.clock() - eclate) / 0.45))
			for i, f in silhouettes do
				local d = i - u
				local fuite = if t > arret and i ~= tiree then lisse((t - arret) / 0.5) else 0
				if fuite >= 1 then
					f.modele:Destroy()
					silhouettes[i] = nil
					continue
				end
				local tremble = if i == tiree and t > arret and not calme then math.sin(t * 60) * 0.12 * part(t, arret, couleurs) else 0
				local pos = scene + V((d + math.sign(d) * fuite * 5) * ECART * pop + tremble, math.abs(math.sin((t + i) * 5)) * (if calme then 0 else 0.35), -math.abs(d) * 1.6)
				f.modele:PivotTo(CFrame.new(pos) * f.rel)
			end
		end

		-- 4. arrêt : « ??? », les rayons s'allument, puis les vraies couleurs
		if t >= arret and not arrete then
			arrete = true
			annoncer(tiree)
			textes[3] = Scene.gros(s, "???", 74, info.couleur, UDim2.fromScale(0.5, 0.4))
			Ui.rebond(textes[3], 1.8)
			Ui.son("REVEIL", 1, 0.35, 0.8 + 0.2 * tiree)
			allumer(info.couleur, 2 + 2 * tiree)
		end
		if arrete then
			local k = if calme then 1 else lisse((t - arret) / 0.9)
			local centre = CFrame.new(scene + V(0, 3.2, -4.5))
			for i, p in rayons do
				p.Size = V(p.Size.X, (14 + 5 * tiree) * k, 0.2)
				p.CFrame = centre * angles(0, 0, i / #rayons * math.pi + (if calme then 0 else t * (0.3 + 0.25 * tiree)))
			end
		end
		if arrete and t >= couleurs and not vivant then
			effacer()
			for _, b in boutons do
				b:Destroy()
			end
			if conseil then
				conseil:Destroy()
				conseil = nil
			end
			local noire = silhouettes[tiree]
			vivant = figurant(s, data.e, 4.4 + 0.3 * tiree)
			if noire then
				noire.modele:Destroy()
			end
			silhouettes = {}
			vivant.depuis = os.clock()
			s.fini = not speciale -- la fiche peut arriver
			Ui.son("REUSSITE")
			Ui.son("MUSIQUE_REVELATION", 2 + tiree * 1.2)
			Scene.cri(s, (info.nom:upper():gsub("é", "É")) .. " !", 50 + 12 * tiree, info.couleur, UDim2.fromScale(0.5, 0.17), if speciale then 0.55 else 1.2 + 0.3 * tiree)
			if tiree == 3 then
				Ui.son("TONNERRE", 2.5)
			end
			if not calme then
				Scene.voile(s, if tiree == 3 then info.couleur else BLANC, 0.15, 0.55)
				Scene.secouer(s, 0.3 + 0.35 * tiree)
				Scene.gerbe(s, scene + V(0, 3, 0), V(0, 1, 0.4), 10 + 10 * tiree, 13 + 4 * tiree, 1, 0.8, { info.couleur, BLANC, info.couleur:Lerp(BLANC, 0.5) }, 1.1, true)
				Scene.couronne(s, scene, 10 + 4 * tiree, 11 + 2 * tiree, V(1.6, 0.5, 1), info.couleur, 0.5, 0.7, true)
			end
		end

		-- 4 bis. la variante : « OR ! », « GRAND ! » : il change de matière, et grandit ou rapetisse
		if vivant and speciale and t >= variante and not gemme then
			gemme = os.clock()
			local mots = {}
			if data.t ~= "normal" then
				table.insert(mots, Variantes.TAILLES[data.t].nom)
			end
			if data.m ~= "normal" then
				table.insert(mots, Variantes.MATIERES[data.m].nom)
			end
			local couleur = if data.m ~= "normal" then Variantes.MATIERES[data.m].couleur else info.couleur
			local depuis = vivant.depuis
			vivant.modele:Destroy()
			vivant = figurant(s, data.e, 4.4 + 0.3 * tiree, data.t, data.m)
			vivant.depuis, vivant.taille = depuis, vivant.modele:GetScale()
			allumer(couleur, 12)
			Scene.cri(s, (table.concat(mots, " + "):upper():gsub("é", "É")) .. " !", 84, couleur, UDim2.fromScale(0.5, 0.17), 1.5)
			Ui.son("ACCORD", 2.5, 0.8, 1.1)
			Ui.son("TONNERRE", 1.5, 0.5, 1.4)
			if not calme then
				Scene.voile(s, couleur, 0.05, 0.6)
				Scene.secouer(s, 1)
				Scene.gerbe(s, scene + V(0, 3, 0), V(0, 1, 0.4), 34, 24, 1, 0.9, { couleur, BLANC, couleur:Lerp(BLANC, 0.5) }, 1.3, true)
				Scene.couronne(s, scene, 20, 17, V(1.8, 0.6, 1.1), couleur, 0.6, 0.8, true)
			end
		end
		if gemme then
			local k = os.clock() - gemme
			local but = Variantes.TAILLES[data.t].echelle
			croissance = if calme then but else 1 + (but - 1) * Scene.elan(k / 0.6)
			if k < 0.8 and vivant.taille then
				vivant.modele:ScaleTo(vivant.taille * croissance)
			end
			s.fini = s.fini or k > 0.9
		end

		-- 5. l'animal en couleurs : surgit, se dandine ; après l'écran, il bondit de joie près du joueur
		if s.joie then
			local tj = os.clock() - s.joie
			local saut = if calme then 0 else math.abs(math.sin(tj * 7)) * 1.7
			local pied = place + V(6.2, saut, -1)
			if pantin then
				pantin.placer(CFrame.lookAt(place, place + V(0.5, 0, 1)) + HAUT * (debout + saut * 0.5))
			end
			if vivant then
				vivant.modele:PivotTo(CFrame.new(pied) * angles(0, if calme then 0 else math.sin(tj * 3.5) * 0.25, 0) * vivant.rel_(croissance))
			end
			local vise = place + V(2.6, 2.6, 0)
			return CFrame.lookAt(vise + V(2.5 - tj * 0.5, 3, 13), vise), 60
		end
		if vivant then
			local tv = os.clock() - vivant.depuis
			local k = if calme then 1 else Scene.elan(tv / 0.55)
			local bond = if calme then 0 else math.sin(math.min(tv / 0.55, 1) * math.pi) * 2.6 + math.abs(math.sin(math.max(0, tv - 0.6) * 4)) * 0.3
			local tourne = if calme then 0 else (1 - math.min(k, 1)) * math.pi * 3 + 0.4 * math.sin(math.max(0, tv - 0.55) * 1.5)
			vivant.modele:PivotTo(CFrame.new(scene + HAUT * bond) * angles(0, tourne, 0) * vivant.rel_(croissance))
		end

		-- caméra : en face de l'œuf, la maman au fond ; elle se resserre, puis recule pour les grands
		local devant = V(math.sin(t * 0.5) * 1.2 + 1.5, 5.6, 15.5)
		local vise = V(-0.6, 3.6, 0)
		if vivant then -- l'animal monte dans le cadre : la fiche occupe le bas
			local k = lisse((os.clock() - vivant.depuis) / 0.7)
			devant = devant:Lerp(V(1, 6.5, 13.5 + 4.5 * math.max(0, croissance - 1)), k)
			vise = vise:Lerp(V(0, 1.6 + 1.6 * math.max(0, croissance - 1), 0), k)
		elseif arrete then
			devant -= V(0, 0, 2.5 * lisse((t - arret) / 0.7))
		end
		return CFrame.lookAt(scene + devant, scene + vise), 60
	end)
end

-- Tirage encore à l'écran ? La révélation pose alors sa fiche sur la scène au lieu d'ouvrir la sienne.
function Cinematique.tirageEnCours(): any
	local s = Scene.actuelle()
	return if s and s.nom == "tirage" then s else nil
end

-- La fiche est fermée : l'animal bondit à côté du joueur jusqu'au retour au zoo.
function Cinematique.adoption()
	Scene.demanderPassage() -- le serveur ne garde plus que le temps de le voir
	local s = Cinematique.tirageEnCours()
	if s and not s.joie then
		s.joie = os.clock()
		Scene.voile(s, BLANC, 0.35, 0.3)
		if s.pantin then
			s.pantin.mettre("victoire", 12)
		end
		if not Ui.reduit() then
			Ui.son("ACCORD", 2)
		end
	end
end

---------------------------------------------------------------------------------- Fin et arrivée

function Cinematique.fin()
	Scene.stop()
	Scene.decor("suivre", 1)
end

-- Arrivée au zoo : la caméra descend doucement derrière le joueur, tournée vers les enclos.
function Cinematique.arrivee(position: Vector3)
	task.delay(0.1, function()
		local vue = CFrame.lookAt(position + V(0, 9, -20), position + V(0, 2, 20))
		if Ui.reduit() then
			workspace.CurrentCamera.CFrame = vue
			return
		end
		if Scene.actuelle() then
			return -- déjà reparti
		end
		local s = Scene.ouvrir("arrivee", 2.5, -1)
		local loin = CFrame.lookAt(position + V(-16, 34, -46), position + V(0, 0, 30))
		Scene.animer(s, 0, function(t)
			if t >= 1.4 then
				Scene.stop()
				workspace.CurrentCamera.CFrame = vue
				return vue
			end
			return loin:Lerp(vue, lisse(t / 1.4))
		end)
	end)
end

return Cinematique
