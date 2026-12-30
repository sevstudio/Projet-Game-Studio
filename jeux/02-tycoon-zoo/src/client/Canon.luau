--[[
	Rôle    : les canons. En vitrine devant chaque zoo (repère PlaceCanon : modèle canon_<i> ou repli en
	          blocs), et en scène : le tube se baisse, le joueur monte à l'échelle droite, passe les jambes
	          dans la bouche, se couche dans l'axe et glisse au fond ; le canon vise pendant la jauge,
	          avale le joueur (en boule) et se comprime avant le tir (Vol).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Progression = require(Shared.Progression)
local Ui = require(script.Parent.Ui)
local Modeles = require(script.Parent.Modeles)
local Scene = require(script.Parent.Scene)
local Poses = require(script.Parent.Poses)
local Revelation = require(script.Parent.Revelation)

local Canon = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local lisse, part = Scene.lisse, Scene.part
local BLANC, OR = Color3.new(1, 1, 1), rgb(255, 206, 40)

-- Géométrie commune aux 100 modèles (outils-3d/voxel_force.py, « canon_commun »), en studs.
local ESSIEU = 4.25 -- hauteur de l'axe des roues, sur lequel le tube bascule
local BOUCHE = 5 -- de l'essieu au bord du tube
local REPOS = 40 -- inclinaison du tube au repos, en degrés
local BAS = 16 -- tube baissé pour laisser entrer le joueur

------------------------------------------------------------------------------ Un canon

-- { regler(inclinaison, recul, gonfle), bouche(), detruire() }. socle : CFrame au sol, regard = sens du tir.
local function creer(numero: number, socle: CFrame, parent: Instance)
	local modele = Instance.new("Model")
	modele.Name = "CanonLocal"
	local tube: { [BasePart]: { cf: CFrame, taille: Vector3 } } = {} -- relatif à l'essieu, tube à l'horizontale

	local function piece(p: BasePart)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = modele
	end

	local morceaux = Modeles.canon(numero)
	if morceaux then
		local pivot = CFrame.new(0, ESSIEU, 0) * angles(rad(REPOS), 0, 0)
		for _, m in morceaux do
			piece(m.piece)
			if m.nom:find("affut") then
				m.piece.CFrame = socle * m.cf
			else
				tube[m.piece] = { cf = pivot:ToObjectSpace(m.cf), taille = m.piece.Size }
			end
		end
	else
		local teinte = Color3.fromHSV((numero * 0.137) % 1, 0.72, 0.98)
		local bois = rgb(140, 86, 48)
		local function bloc(taille: Vector3, cf: CFrame, couleur: Color3, neon: boolean?)
			local p = Instance.new("Part")
			p.Size, p.Color = taille, couleur
			p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
			p.TopSurface = if neon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
			p.CFrame = cf
			piece(p)
			return p
		end
		for _, x in { -3.6, 3.6 } do
			for _, t in { V(1, 6.4, 3), V(1, 3, 6.4), V(1, 5, 5) } do -- roue : trois boîtes croisées
				bloc(t, socle * CFrame.new(x, 3.2, 0), bois)
			end
			bloc(V(1.3, 1.6, 1.6), socle * CFrame.new(x, 3.2, 0), OR)
			bloc(V(0.8, 2.4, 6), socle * CFrame.new(x * 0.72, 3.6, 1.6) * angles(rad(-14), 0, 0), bois:Lerp(Color3.new(), 0.2))
		end
		bloc(V(5.6, 0.8, 1), socle * CFrame.new(0, 2, 3.8), bois)
		-- une tranche presque ronde : deux boîtes croisées ; z > 0 vers la culasse
		local function tranche(l: number, longueur: number, z: number, couleur: Color3, neon: boolean?)
			for _, t in { V(l, l * 0.66, longueur), V(l * 0.66, l, longueur), V(l * 0.86, l * 0.86, longueur - 0.06) } do
				tube[bloc(t, CFrame.identity, couleur, neon)] = { cf = CFrame.new(0, 0, z), taille = t }
			end
		end
		tranche(4.4, 1.2, 3.2, OR)
		tranche(5.6, 4.6, 0.6, teinte)
		tranche(5, 3.4, -2.8, teinte:Lerp(BLANC, 0.12))
		tranche(6, 0.8, -1.6, OR)
		tranche(5.5, 0.4, -3.2, rgb(92, 238, 255), true)
		tranche(6.1, 1.2, -4.4, OR)
		tranche(4.6, 0.14, -5, rgb(24, 22, 34))
	end

	local canon = { modele = modele, socle = socle, numero = numero, inclinaison = REPOS }
	local pivot = CFrame.identity
	function canon.regler(inclinaison: number, recul: number?, gonfle: number?)
		canon.inclinaison = inclinaison
		local g = gonfle or 1
		pivot = socle * CFrame.new(0, ESSIEU, 0) * angles(rad(inclinaison), 0, 0) * CFrame.new(0, 0, recul or 0)
		for p, d in tube do
			p.Size = d.taille * g
			p.CFrame = pivot * (d.cf.Rotation + d.cf.Position * g)
		end
	end
	-- Centre du bord du tube, regard vers l'extérieur.
	function canon.bouche(): CFrame
		return pivot * CFrame.new(0, 0, -BOUCHE)
	end
	function canon.detruire()
		modele:Destroy()
	end
	canon.regler(REPOS)
	modele.Parent = parent
	return canon
end

------------------------------------------------------------------------------ Vitrines

local vitrines: { [number]: any } = {} -- par terrain
local dossier = Instance.new("Folder")
dossier.Name = "CanonsLocaux"
dossier.Parent = workspace

-- Le canon de base du décor laisse la place au nôtre (sa plateforme reste).
local DE_BASE = { Tube = true, Roue = true, Moyeu = true, Etincelle = true }
local function cacherBase(terrain: number, cache: boolean)
	local monde = workspace:FindFirstChild("Monde")
	local t = monde and monde:FindFirstChild("Terrain" .. terrain)
	local base = t and t:FindFirstChild("Canon")
	if base then
		for _, p in base:GetChildren() do
			if DE_BASE[p.Name] then
				(p :: BasePart).LocalTransparencyModifier = if cache then 1 else 0
			end
		end
	end
end

local function exposer(place: Instance)
	local terrain, numero = place:GetAttribute("Terrain"), place:GetAttribute("Canon")
	if not place:IsA("BasePart") or not terrain or not numero or not place:IsDescendantOf(workspace) then
		return
	end
	local v = vitrines[terrain]
	-- le zoo est reconstruit à chaque achat : même canon au même endroit, on garde le nôtre
	if v and v.numero == numero and (v.socle.Position - place.Position).Magnitude < 0.05 then
		return
	end
	if v then
		v.detruire()
	end
	vitrines[terrain] = creer(numero, place.CFrame, dossier)
	cacherBase(terrain, true)
end

local function retirer(place: Instance)
	local terrain = place:GetAttribute("Terrain")
	task.delay(0.5, function()
		for _, autre in CollectionService:GetTagged("PlaceCanon") do
			if autre:GetAttribute("Terrain") == terrain and autre:IsDescendantOf(workspace) then
				return
			end
		end
		if vitrines[terrain] then
			vitrines[terrain].detruire()
			vitrines[terrain] = nil
			cacherBase(terrain, false)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("PlaceCanon"):Connect(function(place)
	task.defer(exposer, place)
end)
CollectionService:GetInstanceRemovedSignal("PlaceCanon"):Connect(retirer)
for _, place in CollectionService:GetTagged("PlaceCanon") do
	task.defer(exposer, place)
end

-- Second exemplaire à côté du zoo : on y montre son canon. Le sien se touche pour partir en chasse.
local montres: { [Instance]: any } = {}
local function montrer(place: Instance)
	local numero = place:GetAttribute("Canon")
	if place:IsA("BasePart") and numero and place:IsDescendantOf(workspace) and not montres[place] then
		local canon = creer(numero, place.CFrame, dossier)
		montres[place] = canon
		if place:GetAttribute("Terrain") == Ui.joueur:GetAttribute("Terrain") then
			local boite = Ui.nouveau("Part", { Name = "Clic", Anchored = true, CanCollide = false, CanTouch = false, Transparency = 1, Size = V(10, 9, 12), CFrame = place.CFrame * CFrame.new(0, 4.5, 0) }, canon.modele)
			local halo = Ui.nouveau("Highlight", { FillTransparency = 0.75, FillColor = OR, OutlineColor = BLANC, Enabled = false }, canon.modele)
			local clic = Ui.nouveau("ClickDetector", { MaxActivationDistance = 45 }, boite)
			clic.MouseHoverEnter:Connect(function()
				halo.Enabled = true
			end)
			clic.MouseHoverLeave:Connect(function()
				halo.Enabled = false
			end)
			clic.MouseClick:Connect(function()
				if not Ui.enChasse and Ui.etat and Ui.etat.premierOeuf then
					Ui.son("CLIC", 1)
					Ui.envoyer("lancer")
				end
			end)
			local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromOffset(170, 40), StudsOffsetWorldSpace = V(0, 7, 0), MaxDistance = 60, LightInfluence = 0 }, boite)
			Ui.texte(gui, "👆 CANON", 26, OR)
		end
	end
end
CollectionService:GetInstanceAddedSignal("VitrineCanon"):Connect(function(place)
	task.defer(montrer, place)
end)
CollectionService:GetInstanceRemovedSignal("VitrineCanon"):Connect(function(place)
	if montres[place] then
		montres[place].detruire()
		montres[place] = nil
	end
end)
for _, place in CollectionService:GetTagged("VitrineCanon") do
	task.defer(montrer, place)
end

------------------------------------------------------------------------------ L'entrée

-- Le canon de la chasse en cours : lu par Vol pour le tir.
Canon.actuel = nil :: any

local function preparer(data): any
	local terrain = Ui.joueur:GetAttribute("Terrain") or 0
	local canon = vitrines[terrain]
	if not canon or canon.numero ~= data.canon then
		if canon then
			canon.detruire()
		end
		local pied = data.pied or (data.bouche and data.bouche.Position - V(0, 7, 0))
		canon = creer(data.canon or 1, if canon then canon.socle else CFrame.new(pied), dossier)
		vitrines[terrain] = canon
		cacherBase(terrain, true)
	end
	Canon.actuel = canon
	return canon
end

-- Pendant la scène : les drapeaux plantés devant la caméra et les étiquettes flottantes s'effacent.
-- Rend la fonction qui les remet.
local MATS = { Mat = true, Pomme = true, Drapeau = true }
local function degager(socle: CFrame): () -> ()
	local pieces, etiquettes = {}, {}
	for _, o in workspace:GetDescendants() do
		if o:IsA("BasePart") and MATS[o.Name] and (o.Position - socle.Position).Magnitude < 22 then
			o.LocalTransparencyModifier = 1
			table.insert(pieces, o)
		elseif o:IsA("BillboardGui") and o.Enabled and o.Parent and o.Parent:IsA("BasePart") and (o.Parent.Position - socle.Position).Magnitude < 22 then
			o.Enabled = false
			table.insert(etiquettes, o)
		end
	end
	return function()
		for _, p in pieces do
			p.LocalTransparencyModifier = 0
		end
		for _, g in etiquettes do
			g.Enabled = true
		end
	end
end

-- Couché dans l'axe du tube, tête dehors, visage vers le ciel. recul : studs du bord vers le fond.
local function dansLeTube(canon, recul: number): CFrame
	local b = canon.bouche()
	return CFrame.fromMatrix(b.Position - b.LookVector * recul, -b.RightVector, b.LookVector, -b.UpVector)
end

-- Bas du rebord intérieur du tube baissé (repère du socle) : l'échelle s'arrête juste dessous.
local AME = 2.25 -- rayon intérieur du tube (assets/halteres_canons.json)
local CB, SB = math.cos(rad(BAS)), math.sin(rad(BAS))
local BORD = V(0, ESSIEU + BOUCHE * SB - AME * CB, -BOUCHE * CB - AME * SB)
local MARCHE = BORD.Y -- dessus de la dernière marche
local Z_ECHELLE = BORD.Z - 1.35 -- droite, devant les décorations du bord
local FOND = 4.5 -- de la racine au bord : tête et pieds cachés dans le tube (7,5 studs de profondeur)

-- Échelle DROITE et sa dernière marche, qui touche le bord du tube.
local function echelle(s, socle: CFrame)
	local pieces = {}
	local bois, or_ = rgb(160, 100, 56), rgb(255, 206, 40)
	for _, x in { -1.05, 1.05 } do
		table.insert(pieces, Scene.bloc(s, V(0.34, MARCHE - 0.3, 0.34), socle * CFrame.new(x, (MARCHE - 0.3) / 2, Z_ECHELLE), bois))
	end
	for i = 1, 3 do
		table.insert(pieces, Scene.bloc(s, V(1.8, 0.26, 0.26), socle * CFrame.new(0, i * (MARCHE - 0.3) / 4, Z_ECHELLE), or_))
	end
	table.insert(pieces, Scene.bloc(s, V(2.44, 0.3, 1.2), socle * CFrame.new(0, MARCHE - 0.15, Z_ECHELLE + 0.43), or_))
	return pieces
end

-- Parts de la durée où finit chaque étape : course, montée, jambes dans le tube, glissade ; puis le tube se lève.
local COURSE, MONTEE, ENJAMBE, GLISSE = 0.3, 0.5, 0.64, 0.84

-- data = { canon, duree, zone, zoneId, nom, pied, bouche }
function Canon.entrer(data)
	local r, h = Scene.personnage()
	if not r or not h then
		return
	end
	Revelation.fermerEcran() -- un œuf ouvert juste avant ne reste pas devant la scène
	local canon = preparer(data)
	local duree = data.duree or Reglages.DUREE_ENTREE
	local s = Scene.ouvrir("canon", duree + Reglages.TEMPS_LANCER + 8, 10)
	s.canon = canon
	table.insert(s.restes, function()
		canon.regler(REPOS)
		Canon.actuel = nil
		Scene.decor("suivre", 1) -- fin, mort ou départ : la piste vue du quartier revient
	end)
	table.insert(s.restes, degager(canon.socle))

	local socle = canon.socle
	local taille = Scene.debout(r, h)
	local hanche = r.Size.Y / 2 -- de la racine aux hanches
	local pantin = Scene.pantin(s)
	Scene.barres(s, 0.08, true)
	Scene.voile(s, Color3.new(), 0, 0.5) -- il vient d'être posé près du canon : on arrive par un noir

	if Ui.reduit() then -- directement dans le tube, sans mouvement de caméra
		Scene.demanderPassage()
		Canon.viser(s)
		return
	end

	local barreaux = echelle(s, socle)
	s.boutons = Scene.boutonPasser(s, function()
		Scene.demanderPassage() -- la jauge arrive aussitôt et installe le joueur (Canon.viser)
	end)

	-- Trajet, dans le repère du socle. Derrière ou à côté du canon, on le contourne ; devant, tout droit.
	local depart = socle:PointToObjectSpace(r.Position) * V(1, 0, 1) + V(0, taille, 0)
	local cote = if depart.X < 0 then -1 else 1
	local pied = V(0, taille, Z_ECHELLE - 1.05)
	local virage = if depart.Z > pied.Z - 2 then V(cote * 9, taille, pied.Z - 1) else depart:Lerp(pied, 0.5)
	local longueur = (virage - depart).Magnitude + (pied - virage).Magnitude
	local function chemin(k: number): Vector3
		return depart:Lerp(virage, k):Lerp(virage:Lerp(pied, k), k)
	end

	-- Face au canon, le corps renversé en arrière de `penche` degrés autour des hanches (Y, Z).
	local FACE = CFrame.lookAlong(Vector3.zero, V(0, 0, 1))
	local function corps(hanches: Vector3, penche: number): CFrame
		return socle * CFrame.new(hanches) * FACE * angles(rad(penche), 0, 0) * CFrame.new(0, hanche, 0)
	end
	local COUCHE = 90 - BAS -- il est alors exactement dans l'axe du tube
	local centre = V(0, ESSIEU + BOUCHE * SB, -BOUCHE * CB) -- milieu de la bouche baissée
	local axe, dessus = V(0, SB, -CB), V(0, CB, SB)
	local enHaut = V(0, taille + MARCHE - 0.75 - hanche, pied.Z) -- hanches, pieds sur l'avant-dernier barreau
	local assis = V(0, MARCHE + 0.82, Z_ECHELLE - 0.1) -- hanches, assis sur la dernière marche
	local a0, o0 = (assis - centre):Dot(axe), (assis - centre):Dot(dessus)

	-- bras croisés, jambes tendues relevées de `flexion` degrés
	local function jambes(flexion: number)
		local pose = table.clone(Poses.POSES.fuseau)
		pose.RightHip, pose.LeftHip = { flexion, 0, 0 }, { flexion, 0, 0 }
		return pose
	end

	local pas, craque, plonge = 0, 0, false
	Scene.animer(s, 0, function(t)
		local x = math.min(t / duree, 1)
		local cf: CFrame
		local champ, oeil, vise = 46, V(cote * 13, 6, -12.5), V(0, 4.6, -5.6)

		if x < COURSE then -- il court jusqu'à l'échelle ; le tube a fini de se baisser avant qu'il arrive
			local k = x / COURSE
			local e = k * (2 - k) * 0.5 + k * 0.5 -- ralentit un peu à la fin
			local ici, apres = chemin(e), chemin(math.min(1, e + 0.02))
			local sens = (apres - ici) * V(1, 0, 1)
			if sens.Magnitude < 1e-3 then
				sens = V(0, 0, 1)
			end
			sens = sens.Unit:Lerp(V(0, 0, 1), lisse(k * 5 - 4)) -- il finit face à l'échelle
			local phase = e * longueur * 0.95
			cf = socle * CFrame.lookAlong(ici + V(0, math.abs(math.sin(phase)) * 0.22, 0), sens)
			pantin.mettre(Poses.marche(phase, 1.35), 22)
			if phase // math.pi > pas then
				pas = phase // math.pi
				Ui.son("CLIC", 0.6, 0.12, 0.7)
				Scene.couronne(s, (socle * ici) - V(0, taille - 0.3, 0), 4, 1.6, V(0.5, 0.5, 0.5), rgb(230, 220, 200), 0.8, 0.45)
			end
			canon.regler(REPOS + (BAS - REPOS) * lisse(k * 1.5 - 0.35))
			vise = vise:Lerp(ici, 0.45 * (1 - k))
			champ = 56 - 10 * lisse(k)
		elseif x < MONTEE then -- il grimpe, bien droit
			local k = (x - COURSE) / (MONTEE - COURSE)
			local phase = k * math.pi * 3
			local monte = k - math.sin(phase * 2) / (math.pi * 6) * 0.8 -- une traction par barreau
			local bas = pied - V(0, hanche, 0)
			cf = corps(bas:Lerp(enHaut, monte), 0)
			pantin.mettre(Poses.grimpe(phase), 24)
			canon.regler(BAS)
			if phase // math.pi > craque then
				craque = phase // math.pi
				Ui.son("CRAQUE_1", 0.5, 0.18, 1.5 + craque * 0.12)
			end
		elseif x < ENJAMBE then -- petit saut : genoux à la poitrine, puis les jambes entrent, il est assis au bord
			local k = (x - MONTEE) / (ENJAMBE - MONTEE)
			canon.regler(BAS)
			cf = corps(enHaut:Lerp(assis, lisse(k)) + V(0, math.sin(math.min(k * 1.3, 1) * math.pi) * 1.1, 0), 0)
			pantin.mettre(if k < 0.5 then "groupe" else jambes(COUCHE), 30)
		elseif x < GLISSE then -- il se couche dans l'axe et glisse au fond : le tube l'avale
			local k = (x - ENJAMBE) / (GLISSE - ENJAMBE)
			if not plonge and k > 0.35 then
				plonge = true
				Ui.son("VENT", 0.6, 0.35, 1.6)
			end
			local penche = COUCHE * lisse(k / 0.42)
			-- les jambes restent dans l'axe du tube pendant que le dos bascule
			pantin.mettre(jambes(COUCHE - penche), 60)
			local a = a0 + (-FOND - hanche - a0) * k ^ 1.9
			cf = corps(centre + axe * a + dessus * (o0 * (1 - lisse(k / 0.5))), penche)
			canon.regler(BAS, 0, 1 + 0.1 * math.sin(part(k, 0.7, 1) * math.pi)) -- gloup
			champ = 46 - 4 * k
		else -- le tube se lève, la tête ressort : prêt !
			local k = (x - GLISSE) / (1 - GLISSE)
			if #barreaux > 0 then -- l'échelle a fini son travail
				Scene.eclater(barreaux, (socle * CFrame.new(0, 1, Z_ECHELLE)).Position, 0.8, 0.5)
				barreaux = {}
				Scene.secouer(s, 0.25)
				Ui.son("REVEIL", 0.6, 0.25, 1.3)
				local b = canon.bouche()
				Scene.gerbe(s, b.Position, b.LookVector, 10, 6, 0.8, 0.7, { BLANC, rgb(220, 220, 230) }, 0.6)
			end
			canon.regler(BAS + (REPOS - BAS) * lisse(k), 0, 1 + 0.08 * math.sin(k * math.pi * 2) * (1 - k))
			pantin.mettre(if k < 0.3 then "fuseau" else "dansTube", 16)
			cf = dansLeTube(canon, FOND - (FOND - 1) * Scene.elan(k * 1.3 - 0.2))
			vise, champ = V(0, 4.6 + 1.1 * lisse(k), -5.4), 42 + 6 * k
		end
		pantin.placer(cf)
		return CFrame.lookAt(socle * oeil, socle * vise), champ
	end)
end

------------------------------------------------------------------------------ La visée

-- Pendant la jauge : vue de derrière l'épaule du canon, dégagée à droite ; le tube suit le curseur.
-- `puissance` est tenue à jour par Jauge (0 à 1).
Canon.puissance = 0

function Canon.viser(s: any?)
	local scene = s or Scene.actuelle()
	if not scene or not scene.canon then
		return
	end
	local canon, pantin = scene.canon, Scene.pantin(scene)
	if not pantin then
		return
	end
	for _, b in scene.boutons or {} do
		b:Destroy()
	end
	scene.boutons = nil
	scene.gui.DisplayOrder = -1 -- la jauge passe devant
	local socle = canon.socle
	Canon.puissance = 0
	pantin.mettre("dansTube", 16)
	local meche: BasePart = Scene.bloc(scene, V(0.7, 0.7, 0.7), CFrame.identity, rgb(255, 170, 40), 1, true)
	local fumee, tete, recul = 0, 1, 0
	Scene.animer(scene, 0.7, function(t, dt)
		local p = Canon.puissance
		local arme = scene.arme -- { depuis, valeur } après l'arrêt de la jauge
		local pitch, vibre
		if arme then
			local k = os.clock() - arme.depuis
			local serre = lisse(k / 0.9)
			tete += (FOND - tete) * (1 - math.exp(-14 * dt)) -- il rentre la tête
			if k > 0.35 then
				pantin.mettre("boule", 18) -- caché au fond, il se met en boule : c'est ainsi qu'il sort
			end
			recul = 1.1 * serre
			vibre = 0.05 + 0.16 * serre * arme.valeur / Reglages.JAUGE_MAX
			pitch = REPOS + 6
			meche.Transparency = 0
			meche.Size = V(1, 1, 1) * (0.6 + 0.4 * math.random())
			if t > fumee then
				fumee = t + 0.07
				Scene.gerbe(scene, meche.Position, V(0, 1, 0.4), 2, 2.5, 0.9, 0.28, { OR, rgb(255, 120, 30), BLANC }, 0.35, true)
			end
			Scene.secouer(scene, 0.1 * serre)
		else
			vibre = 0.02 + 0.05 * p * p
			pitch = REPOS - 4 + 10 * p
		end
		local calme = Ui.reduit()
		local tremble = if calme then 0 else math.sin(t * 55) * vibre
		canon.regler(pitch + tremble * 6, recul + tremble, 1 + (if calme then 0 else 0.03 * p) + 0.05 * (recul / 1.1))
		meche.CFrame = canon.bouche() * CFrame.new(0, 2.1, BOUCHE + 3.4)
		pantin.placer(dansLeTube(canon, tete - (if calme or arme then 0 else 0.25 * math.sin(t * 5))))
		-- le cadre se resserre quand le coup va partir
		local k = if arme then lisse((os.clock() - arme.depuis) / 1.1) else 0
		local oeil = V(7.5 - 1.5 * k, 8.6 + 0.6 * k, 10.5 - 1.2 * k)
		return CFrame.lookAt(socle * oeil, socle * V(1.8, 9.2, -12)), 66 - 8 * k
	end)
end

-- Jauge arrêtée : le canon avale le joueur et se comprime jusqu'au tir (Vol.demarrer).
function Canon.armer(valeur: number)
	local s = Scene.actuelle()
	if s and s.canon and not s.arme then
		s.arme = { depuis = os.clock(), valeur = valeur }
		Ui.son("CRAQUE_2", 1.4, 0.4, 0.7)
	end
end


return Canon
