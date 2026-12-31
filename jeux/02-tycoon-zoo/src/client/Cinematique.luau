--[[
	Rôle    : après le vol. Atterrissage de super-héros (poing au sol, puis la tête se lève), marche vers la
	          maman endormie, prise de l'œuf ; il éclôt dans un nid : secousses, fissures, calotte qui se
	          soulève, lumière, nuage, et l'animal que le SERVEUR a tiré apparaît en boule, puis se
	          redresse à sa vraie taille. Même éclosion pour un œuf ouvert hors chasse (deballer).
	          Puis la caméra du retour au zoo. Tout est chez ce joueur seulement ; « passer »
	          raccourcit (le serveur tient le temps).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Creature = require(Shared.Creature) :: any
local Blocs = require(Shared.Blocs)
local Progression = require(Shared.Progression)
local Variantes = require(Shared.Variantes)
local Ui = require(script.Parent.Ui)
local Audio = require(script.Parent.Audio)
local Scene = require(script.Parent.Scene)
local Poses = require(script.Parent.Poses)
local Nid = require(script.Parent.Nid)

local Cinematique = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local lisse, part = Scene.lisse, Scene.part
local BLANC = Color3.new(1, 1, 1)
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

local CREUX = 1 -- fond du nid où l'œuf éclôt (outils-3d/voxel_enclos.py, nid)
local LUMIERE, DORE, VIOLET = rgb(255, 246, 200), rgb(255, 206, 70), rgb(118, 58, 220)
local FETE = { DORE, rgb(255, 80, 90), rgb(80, 220, 110), rgb(80, 170, 255), rgb(235, 110, 255), BLANC }
local COUPS = { 0.26, 0.42, 0.56, 0.7, 0.82 } -- secousses de l'œuf, en part de l'éclosion

-- L'œuf éclôt pour de vrai, d'après 04-Veille/Reference-lancer-et-oeuf du coffre : il se fend, la calotte se
-- soulève, la lumière sort, un nuage clair couvre tout puis se dissipe sur l'animal en boule dans le nid.
-- fin = instant de l'éclatement ; depart = d'où vient l'œuf ; lever = l'animal se met debout dans le nid.
-- Rend image(t) -> caméra relative (oeil, visée), et ranger() ; remplit s.animal, s.croissance et s.fini.
local function eclore(s, data, scene: Vector3, fin: number, depart: Vector3, lever: boolean)
	local espece = Especes.parId[data.e]
	local rang, calme = espece.rang, Ui.reduit()
	local taille = Variantes.TAILLES[data.t]
	local fete = rang + (if data.t ~= "normal" then 1 else 0) + (if data.m ~= "normal" then 1 else 0) + (if data.t == "enorme" then 2 else 0)
	local creux = scene + HAUT * CREUX
	local nid = Blocs.village(s.dossier, "v_nid", CFrame.new(scene))
	local oeuf = Nid.oeuf(s.dossier, espece.zone, data.oeuf, true, if espece.mult then data.e else nil)
	-- sa matière arrive pendant l'œuf : sinon l'animal se révèle gris le temps du chargement
	task.spawn(function()
		local m = Creature.creer(data.e, 1, CFrame.identity, nil, data.t, data.m)
		ContentProvider:PreloadAsync({ m })
		m:Destroy()
	end)
	local coeur = Scene.bloc(s, V(2.6, 2.6, 2.6), CFrame.new(creux + HAUT * 2.4), LUMIERE, 1, true)
	coeur.Shape = Enum.PartType.Ball
	local lumiere = Ui.nouveau("PointLight", { Color = LUMIERE, Range = 22, Brightness = 0 }, coeur)
	local blanc = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = LUMIERE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, s.gui)
	local bords = Scene.vignette(s, 0.62, VIOLET)
	for _, b in bords do
		b.BackgroundTransparency = 1
	end

	local compteur = if data.chance then Scene.gros(s, "", 62, BLANC, UDim2.fromScale(0.5, 0.17)) else nil
	local final = if data.chance then Economie.unSur(data.chance, data) else 1
	Audio.baisser(fin + 4)

	local coups, pose_, ouvert, anneaux, pose = 0, false, nil, {}, nil
	local dernier, pivot = -9, 1

	local function naitre(t: number)
		Nid.eclater(oeuf, 1.4)
		coeur.Transparency = 1
		local m = Creature.creer(data.e, 1, CFrame.identity, s.dossier, "normal", data.m)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			end
		end
		local _, dim = m:GetBoundingBox()
		m:ScaleTo(m:GetScale() * (4.4 + 0.3 * rang) / math.max(dim.Y, dim.X * 0.85))
		local boite, apres = m:GetBoundingBox()
		m:PivotTo(CFrame.new(-(boite.Position - HAUT * (apres.Y / 2))) * m:GetPivot())
		pose = Nid.lever(m)
		s.animal = pose
		if compteur then
			compteur:Destroy()
			compteur = nil
		end
		Audio.jouer("COQUILLE_FIN", 1.2, 0.9)
		Audio.jouer("SOUFFLE", 3, 0.8)
		Audio.jouer("MAGIE", 4.5, 0.7)
		if rang >= 2 or fete >= 3 then
			Audio.jouer("HARPE", 6, 0.6)
		end
		if fete >= 3 then
			Audio.jouer("FOULE", 4.6, 0.45)
		end
		for _, b in bords do
			TweenService:Create(b, TweenInfo.new(0.9), { BackgroundTransparency = 0 }):Play()
		end
		-- deux fins cercles d'or autour de lui, un troisième qui s'étale au sol
		for i, a in { { 4.6, 8, 0 }, { 5.4, 74, 12 }, { 7.5, 0, 0 } } do
			local m_ = Blocs.village(s.dossier, "v_anneau", CFrame.identity, false, 1, { corps = DORE })
			local p = m_:FindFirstChildWhichIsA("BasePart")
			if p then
				p.Material = Enum.Material.Neon
				anneaux[i] = { p = p, rayon = a[1], cf = CFrame.new(if i == 3 then scene + HAUT * 0.7 else creux + HAUT * 2.2) * angles(math.rad(a[2]), 0, math.rad(a[3])), taille = p.Size }
			end
		end
		if calme then
			return
		end
		Scene.secouer(s, 0.35 + 0.15 * fete)
		Scene.nuage(s, creux + HAUT * 1.6, 46, 9, LUMIERE, 1.8, 7)
		Scene.etoiles(s, creux + HAUT * 2.6, 14 + 8 * fete, DORE, 1.6)
		Scene.gerbe(s, creux + HAUT * 2, HAUT, 26 + 12 * fete, 15 + 2 * fete, 0.9, 0.42, FETE, 2.2)
	end

	return function(t: number): (Vector3, Vector3)
		local k = math.clamp(t / fin, 0, 1)
		-- 1. il se pose dans le nid
		local arrivee = Scene.part(t, 0, 0.5)
		if arrivee >= 1 and not pose_ then
			pose_ = true
			Audio.jouer("IMPACT", 1.2, 0.35, 1.3)
			if not calme then
				Scene.secouer(s, 0.25)
				Scene.nuage(s, scene + HAUT * 0.5, 16, 4, BLANC, 0.9, 9)
			end
		end
		if not pose then
			-- 2. secousses : un cran de fissure à chaque coup, et l'œuf reprend son souffle entre deux
			while coups < #COUPS and k >= COUPS[coups + 1] do
				coups += 1
				dernier, pivot = t, -pivot
				Audio.jouer(if coups % 2 == 0 then "COQUILLE_2" else "COQUILLE_1", 1.4, 0.55 + 0.08 * coups, 1.15 - 0.05 * coups)
				if coups == 3 then
					Nid.fissurer(oeuf, 5, 1)
					Nid.ouvrir(oeuf)
					ouvert = t
					Audio.jouer("ETOILES", fin - t + 0.5, 0.35)
				elseif not oeuf.ouvert then
					Nid.fissurer(oeuf, coups * 2, 1)
				end
				if coups >= 3 then
					Nid.ecailler(oeuf, 5 * coups)
				end
				if not calme then
					Scene.secouer(s, 0.12 * coups)
					Scene.nuage(s, creux + HAUT * 3.4, 3 + 3 * coups, 1.4 + 0.5 * coups, LUMIERE, 0.9, 3)
					Scene.etoiles(s, creux + HAUT * 3.2, 2 * coups, LUMIERE, 0.9)
				end
			end
			local depuis = t - dernier
			local onde = if calme then 0 else math.exp(-6 * depuis)
			oeuf.leve = if ouvert then 0.12 + 0.1 * coups + 0.9 * onde * math.abs(math.sin(depuis * 13)) else 0
			local final_ = lisse(Scene.part(k, 0.86, 1))
			local vole = lisse(arrivee)
			local pied = depart:Lerp(creux, vole) + HAUT * (math.sin(vole * math.pi) * 1.6 + 0.7 * onde * math.abs(math.sin(depuis * 11)))
			local souffle = 1 + 0.012 * math.sin(t * 5) + 0.1 * final_
			Nid.poser(oeuf, CFrame.new(pied) * angles(0.05 * onde * math.sin(depuis * 24), 0, pivot * (0.1 + 0.03 * coups) * onde * math.sin(depuis * 27)), OEUF * souffle)
			Nid.eclats(oeuf)
			if ouvert then -- 3. la lumière sort, de plus en plus forte
				local force = lisse((t - ouvert) / math.max(fin - ouvert, 0.2))
				coeur.Transparency = 0.25
				coeur.Size = Vector3.one * (2.4 + 1.8 * force)
				lumiere.Brightness = 2 + 8 * force
				blanc.BackgroundTransparency = 1 - (if calme then 0 else final_)
			end
			if compteur then
				compteur.Text = "1 sur " .. Format.nombre(math.max(1, final ^ lisse(k * 1.12)))
			end
			if t >= fin then
				naitre(t)
			end
		end
		if pose then -- 4. le nuage se dissipe : il est là, en boule
			local tv = t - fin
			Nid.eclats(oeuf)
			blanc.BackgroundTransparency = if calme then 1 else lisse(tv / 1.3)
			lumiere.Brightness = 0.4 + 8 * (1 - lisse(tv / 1.2)) -- plus fort, il blanchit l'animal
			for i, a in anneaux do
				local pousse = if calme then 1 else 1 - (1 - math.clamp((tv - 0.12 * i) / 1.1, 0, 1)) ^ 4
				local r = a.rayon * math.max(0.05, pousse) * (1 + 0.02 * math.sin(tv * 2 + i))
				a.p.Size = V(a.taille.X * r, a.taille.Y * 3.4, a.taille.Z * r)
				a.p.CFrame = a.cf * angles(0, 0, if calme or i == 3 then 0 else 0.1 * math.sin(tv * 0.8 + i))
				a.p.Transparency = if i == 3 then 0.45 else 0.05
			end
			if not s.joie then
				local debout = if lever then lisse((tv - 1.4) / 1) else 0
				local grandit = if lever then math.max(debout, if taille.echelle < 1 then 1 else 0) else (if taille.echelle < 1 then 1 else 0)
				s.croissance = 1 + (taille.echelle - 1) * grandit
				pose(CFrame.new(creux + HAUT * 0.7) * angles(0, math.pi + (if calme then 0 else 0.12 * math.sin(tv * 0.7)), 0), debout, if calme then 0 else math.sin(tv * 2.6), s.croissance)
			end
			s.fini = tv > 0.9 -- le nom peut arriver
		end
		-- caméra : elle s'approche sans à-coup, puis recule un peu pour les grands
		local pres = lisse(k)
		local oeil = V(2.2 - 1.6 * pres, 6.4 - 1.6 * pres, 17 - 5 * pres)
		local vise = V(0, 3.1, 0)
		if pose then
			local recul = lisse((t - fin) / 1.6)
			local plus = math.max(0, (s.croissance or 1) - 1)
			oeil += V(0.8 * math.sin((t - fin) * 0.35), 0.6 + 2 * plus, 1.6 + 7.5 * plus) * recul
			vise += V(0, -1.4 + 1.7 * plus, 0) * recul
		end
		return oeil, vise
	end, function()
		nid:Destroy()
		Nid.detruire(oeuf)
		coeur:Destroy()
		for _, a in anneaux do
			a.p:Destroy()
		end
		for _, b in bords do
			b:Destroy()
		end
	end
end

-- data : événement « tirage » (CONTRAT.md)
function Cinematique.tirage(data)
	local r, h = Scene.personnage()
	if not r or not h then
		return
	end
	local calme = Ui.reduit()
	local s = Scene.ouvrir("tirage", data.duree + 30, 10)
	local pantin = Scene.pantin(s)
	local nid = data.nid :: Vector3
	Nid.installer(s, data.zone)
	Scene.dalles(data.zone)
	Scene.barres(s, 0.09, true)

	-- L'œuf se pose devant le nid, la maman dort derrière ; le joueur regarde, à gauche.
	local scene = nid + V(0, 0, 15)
	scene = V(scene.X, solNid(scene + HAUT * 3, nid), scene.Z)
	local place = nid + V(-8.4, 0, 19)
	place = V(place.X, solNid(place + HAUT * 3, nid), place.Z)
	local debout = Scene.debout(r, h)
	if pantin then -- ancré par le serveur ; ici on ne fait que le placer sur la scène
		pantin.mettre("emerveille", 10)
		pantin.placer(CFrame.lookAt(place, V(scene.X, place.Y, scene.Z)) + HAUT * debout)
	end

	local fin = math.max(1.6, data.duree - 0.6)
	local mains = dansLesMains(CFrame.lookAlong(nid + V(0, scene.Y - nid.Y + debout, 11.6), -Vector3.zAxis))
	local image, ranger = eclore(s, data, scene, fin, mains.Position, false)

	-- « passer » : on saute juste avant l'éclatement, le serveur garde de quoi voir l'animal
	local decalage, heure = 0, os.clock()
	local function sauter()
		local t = os.clock() - heure + decalage
		if t < fin - 0.35 then
			decalage += fin - 0.35 - t
			Scene.demanderPassage()
		end
	end
	local boutons = Scene.boutonPasser(s, sauter)
	local conseil = if data.premiere then legende(s, "Plus ta CHANCE est haute, plus l'animal est rare !") else nil
	if calme then
		sauter()
	end

	local echelle = Variantes.TAILLES[data.t].echelle
	Scene.animer(s, 0.45, function(reel)
		local t = reel + decalage
		-- 5. le nom est fermé : l'animal, près du joueur, lève la tête, se met debout et prend sa vraie taille
		if s.joie then
			local tj = os.clock() - s.joie
			if ranger then
				ranger()
				ranger = nil
			end
			local leve = if calme then 1 else lisse((tj - 0.25) / 0.9)
			local g = 1 + (echelle - 1) * (if echelle < 1 then 1 else leve)
			local plus = math.max(0, echelle - 1)
			local saut = if calme then 0 else math.abs(math.sin(math.max(0, tj - 1.3) * 7)) * 0.9
			s.animal(CFrame.new(place + V(6.4 + 1.6 * plus, saut, -1 - 2.5 * plus)) * angles(0, math.pi + 0.25, 0), leve, if calme then 0 else math.sin(tj * 3), g)
			if pantin then
				pantin.placer(CFrame.lookAt(place, place + V(0.5, 0, 1)) + HAUT * (debout + saut))
			end
			local vise = place + V(3 + 1.2 * plus, 2.4 + 2.4 * plus, 0)
			return CFrame.lookAt(vise + V(2.5 - tj * 0.5, 2.6 + plus, 13 + 8.5 * plus), vise), 60
		end
		if s.animal and boutons then
			for _, b in boutons do
				b:Destroy()
			end
			boutons = nil
			if conseil then
				conseil:Destroy()
			end
		end
		local oeil, vise = image(t)
		return CFrame.lookAt(scene + oeil, scene + vise), 60
	end)
end

-- Œuf ouvert hors de la chasse : la même éclosion, sur une petite île au-dessus du quartier.
function Cinematique.deballer(data): any
	local r = Scene.personnage()
	if not r or Scene.actuelle() then
		return nil
	end
	local s = Scene.ouvrir("deballage", 60, 10)
	local scene = V(r.Position.X, 640, r.Position.Z)
	for i, d in { { 20, 2, rgb(96, 212, 52) }, { 17, 3, rgb(156, 98, 56) }, { 10, 4, rgb(128, 80, 48) } } do
		for k, l in { 1, 0.68 } do -- deux dalles en croix : une île aux coins coupés
			Scene.bloc(s, V(d[1] * l, d[2], d[1] * (1.68 - l)), CFrame.new(scene - HAUT * ({ 1, 3.5, 7 })[i] - HAUT * 0.02 * k), d[3])
		end
	end
	local fin = Reglages.ECLOSION_BASE + 1 + Reglages.ECLOSION_PAS * data.oeuf -- plus l'œuf est beau, plus on attend
	local image = eclore(s, data, scene, fin, scene + HAUT * 16, true)
	local decalage, heure = 0, os.clock()
	local function sauter()
		decalage = math.max(decalage, fin - 0.35 - (os.clock() - heure))
	end
	local boutons = Scene.boutonPasser(s, sauter)
	if Ui.reduit() then
		sauter()
	end
	Scene.animer(s, 0, function(reel)
		if s.animal and boutons then
			for _, b in boutons do
				b:Destroy()
			end
			boutons = nil
		end
		local oeil, vise = image(reel + decalage)
		return CFrame.lookAt(scene + oeil, scene + vise), 60
	end)
	return s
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
		Audio.jouer("ETOILES", 2.5, 0.4)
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
