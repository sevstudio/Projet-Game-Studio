--[[
	Rôle    : vie des animaux (cosmétique, côté client) : démarche propre à chaque espèce, pauses
	          (regarde autour, s'assoit, saute), respiration, apparition avec rebond ;
	          maman qui dort et se réveille ; œuf du nid qui bouge.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)

-- Allures : vitesse (studs/s), cadence des pas (rad/s), rebond et roulis du corps ;
-- vole = flotte au-dessus du sol, bond = avance par sauts (pattes ensemble).
local NORMALE = { vitesse = 4, cadence = 9, rebond = 0.25, roulis = 0.09 }
local LOURD = { vitesse = 2.6, cadence = 5.5, rebond = 0.12, roulis = 0.17 }
local VIF = { vitesse = 5.5, cadence = 12, rebond = 0.2, roulis = 0.05 }
local TROT = { vitesse = 4.5, cadence = 8, rebond = 0.4, roulis = 0.04 }
local VOLANT = { vitesse = 3.5, cadence = 6, rebond = 0, roulis = 0.05, vole = true }
local ALLURES = {
	poussin = { vitesse = 3, cadence = 13, rebond = 0.18, roulis = 0.22 },
	grenouille = { vitesse = 4, cadence = 6, rebond = 0.9, roulis = 0, bond = true },
	crabe = { vitesse = 3, cadence = 17, rebond = 0.08, roulis = 0.07 },
	panda = LOURD, golem = LOURD, hydre = LOURD,
	renard = VIF, tigre = VIF,
	cerf = TROT, licorne = TROT,
	dragon = VOLANT, phenix = VOLANT, chouette = VOLANT, gelee = VOLANT, leviathan = VOLANT, baleine = VOLANT,
}

local animaux = {} -- [modèle] = fiche
-- Position de chaque animal, gardée quand le serveur reconstruit le zoo : memoire[dossier][id]
local memoire = {} -- clés : les 4 dossiers Zoo, permanents
local lancement = os.clock()

local function hasard(min: Vector3, max: Vector3): Vector3
	return Vector3.new(min.X + math.random() * (max.X - min.X), min.Y, min.Z + math.random() * (max.Z - min.Z))
end

-- « Animaux des autres : non » (Paramètres) : ni dessinés, ni animés.
local function regler(modele: Model, f)
	local cache = Ui.joueur:GetAttribute("VoirAutres") == false and modele.Parent ~= nil and modele.Parent.Name ~= "Zoo" .. (Ui.joueur:GetAttribute("Terrain") or 0)
	if cache == (f.cache == true) then
		return
	end
	f.cache, f.neuf = cache, true
	for _, o in modele:GetDescendants() do
		if o:IsA("BasePart") or o:IsA("Decal") then
			(o :: any).LocalTransparencyModifier = if cache then 1 else 0
		elseif o:IsA("BillboardGui") then
			o.Enabled = not cache
		end
	end
end
local function reglerTous()
	for modele, f in animaux do
		regler(modele, f)
	end
end
Ui.joueur:GetAttributeChangedSignal("VoirAutres"):Connect(reglerTous)
Ui.joueur:GetAttributeChangedSignal("Terrain"):Connect(reglerTous)

local function ajouter(modele: Model)
	local corps = modele.PrimaryPart
	local min, max, id = modele:GetAttribute("Min"), modele:GetAttribute("Max"), modele:GetAttribute("Id")
	if animaux[modele] or not corps or not min or not modele.Parent then
		return
	end
	local s = corps.Size.X / 2
	local base = corps.CFrame * CFrame.new(0, -1.4 * s, 0)
	local f = { s = s, min = min, max = max, parts = {}, rels = {}, tailles = {}, roles = {}, tour = math.random(0, 2), clin = 1 + math.random() * 4, ferme = false }
	f.allure = ALLURES[modele.Name] or NORMALE
	f.hanche = 0 -- haut des pattes : pivot du balancement
	for _, p in modele:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Racine" then
			if p.Name == "Patte" then
				f.hanche = math.max(f.hanche, base:PointToObjectSpace(p.Position).Y + p.Size.Y / 2)
			end
			table.insert(f.parts, p)
			table.insert(f.rels, base:ToObjectSpace(p.CFrame))
			table.insert(f.tailles, p.Size)
			table.insert(f.roles, p.Name)
		end
	end
	local zoo = memoire[modele.Parent]
	if not zoo then
		zoo = {}
		memoire[modele.Parent] = zoo
	end
	local e = zoo[id]
	local p = e and e.pos
	if not p or p.X < min.X or p.X > max.X or p.Z < min.Z or p.Z > max.Z then
		e = { pos = base.Position, dir = Vector3.new(math.random() - 0.5, 0, -1).Unit, pause = math.random() * 2, phase = math.random() * 6 }
		zoo[id] = e
		-- pas de rebond pour ce qui était déjà là quand on arrive
		if os.clock() - lancement > 4 and not Ui.reduit() then
			f.naissance = os.clock()
		end
	end
	f.e = e
	f.racine = corps
	f.aTete = table.find(f.roles, "Tete") ~= nil
	f.neuf = true -- à placer dès la prochaine image, même loin
	animaux[modele] = f
	regler(modele, f)
end

CollectionService:GetInstanceAddedSignal("Animal"):Connect(function(m)
	task.defer(ajouter, m)
end)
for _, m in CollectionService:GetTagged("Animal") do
	task.defer(ajouter, m)
end

-- Ce qu'il fait en s'arrêtant : regarder autour, s'asseoir, sauter de joie, ou juste souffler.
local function choisirPause(e, allure)
	local choix = math.random(4)
	e.action = if choix == 1 then "regarde" elseif choix == 2 and not allure.vole then "assis" elseif choix == 3 then "saute" else nil
	e.duree = if e.action == "assis" then 3 + math.random() * 3 elseif e.action == "saute" then 1.2 else 1.5 + math.random() * 2.5
	e.pause = e.duree
end

local function promener(f, dt: number)
	local e, allure = f.e, f.allure
	-- le penché s'efface quand il ne tourne plus
	e.penche = (e.penche or 0) * math.max(0, 1 - dt * 6)
	if e.pause > 0 then
		e.pause -= dt
		return false
	end
	e.action = nil
	if not e.cible then
		e.cible = hasard(f.min, f.max)
	end
	local vers = (e.cible - e.pos) * Vector3.new(1, 0, 1)
	if vers.Magnitude < 0.5 then
		e.cible = nil
		choisirPause(e, allure)
		return false
	end
	local avant = e.dir
	e.dir = e.dir:Lerp(vers.Unit, math.min(1, dt * 4)).Unit
	-- penché vers l'intérieur du virage, d'après la vitesse de rotation
	local rotation = avant:Cross(e.dir).Y / math.max(dt, 1 / 240)
	e.penche += (math.clamp(rotation * 0.09, -0.22, 0.22) - e.penche) * math.min(1, dt * 10)
	e.phase += dt * allure.cadence
	local vitesse = allure.vitesse
	if allure.bond then
		vitesse *= math.abs(math.sin(e.phase)) * 1.57 -- n'avance presque qu'en l'air
	end
	e.pos += vers.Unit * math.min(vers.Magnitude, vitesse * dt)
	return true
end

local lotParts, lotCF = {}, {}

local function dessiner(f, t: number, marche: boolean)
	local s, e, allure = f.s, f.e, f.allure
	local calme = Ui.reduit()
	local saut, roulis, lacet, tangage, souffle, regard, penche, assis = 0, 0, 0, 0, 0, 0, 0, 0
	local action = if marche or calme then nil else e.action
	if marche then
		if not calme then
			local pas = math.sin(e.phase)
			saut = math.abs(pas) * allure.rebond * s
			roulis = pas * allure.roulis + e.penche
			lacet = pas * allure.roulis * 0.5 -- dandinement des hanches
			tangage = if allure.bond then math.cos(e.phase) * math.sign(pas) * 0.22 else math.sin(e.phase * 2) * allure.roulis * 0.25
		end
	else
		souffle = math.sin(t * 2.5 + e.phase) * 0.07 * s
		-- à l'arrêt, il tourne la tête de temps en temps
		regard = math.clamp(math.sin(t * 0.9 + e.phase) * 2, -1, 1) * 0.55
		if action then
			local fait = e.duree - e.pause
			local fondu = math.clamp(math.min(fait, e.pause) / 0.35, 0, 1)
			if action == "regarde" then
				regard = math.sin(fait * 3) * 0.9 * fondu
				penche = math.sin(fait * 1.5) * 0.12 * fondu -- tête penchée, curieux
			elseif action == "assis" then
				assis = fondu
			else
				saut = math.abs(math.sin(fait * math.pi / 0.6)) * 0.9 * s
				tangage = math.sin(fait * math.pi / 0.3) * 0.1
			end
		end
	end
	if allure.vole and not calme then
		saut += (0.6 + math.sin(t * 2 + e.phase) * 0.18) * s
	end
	local k = 1
	if f.naissance then
		local x = math.min((t - f.naissance) / 0.6, 1)
		k = math.max(0.05, 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2)
		for i, p in f.parts do
			p.Size = f.tailles[i] * k
		end
		if x >= 1 then
			f.naissance = nil
		end
	end
	local sol = CFrame.lookAlong(e.pos + Vector3.new(0, saut, 0), e.dir) * CFrame.Angles(0, lacet, roulis)
	-- la racine suit (étiquette et cœurs), sans le rebond pour que le texte reste lisible
	table.insert(lotParts, f.racine)
	table.insert(lotCF, CFrame.lookAlong(e.pos + Vector3.new(0, 1.4 * s, 0), e.dir))
	-- le corps tangue autour de son centre ; assis, il bascule sur l'avant et l'arrière-train descend
	local centre = CFrame.new(0, 1.4 * s, -0.85 * s * assis)
	local buste = centre * CFrame.Angles(tangage + 0.28 * assis, 0, 0) * centre:Inverse()
	local cou = CFrame.new(0, 2.2 * s, -0.8 * s)
	local tourne = cou * CFrame.Angles(0, regard, penche) * cou:Inverse()
	-- clignement : on ne touche à la taille des yeux que quand ils changent
	local ferme = t > f.clin
	if t > f.clin + 0.13 then
		f.clin = t + 2 + math.random() * 4
		ferme = false
	end
	local change = ferme ~= f.ferme
	f.ferme = ferme
	local battement, queue = 0, 0
	if not calme then
		if allure.vole or action == "saute" then
			battement = math.sin(t * (if action then 22 else 9) + e.phase) * 0.55
		else
			battement = if marche then math.sin(e.phase) * 0.3 else math.sin(t * 2 + e.phase) * 0.1
		end
		queue = math.sin(t * (if marche or action == "saute" then 9 else 3) + e.phase) * (if assis > 0 then 0.55 else 0.3)
	end
	for i, p in f.parts do
		local rel = f.rels[i]
		local pos, role = rel.Position, f.roles[i]
		if role == "Patte" then
			local angle, leve, arriere = 0, 0, pos.Z > 0
			if marche and not calme then
				if allure.vole then
					angle = -0.5 + math.sin(t * 3 + e.phase) * 0.1 -- pattes qui traînent
				elseif allure.bond then
					angle = math.sin(e.phase * 2) * (if arriere then -0.6 else 0.4)
				else
					-- diagonales opposées
					local a = e.phase + (if pos.X * pos.Z > 0 then 0 else math.pi)
					angle = math.sin(a) * 0.5
					leve = math.max(0, math.cos(a)) * 0.22 * s
				end
			elseif arriere then
				angle = 1.25 * assis -- pattes arrière allongées devant
			end
			if angle ~= 0 or leve ~= 0 then
				local hanche = CFrame.new(pos.X, f.hanche, pos.Z)
				rel = CFrame.new(0, leve - (if arriere then f.hanche * 0.5 * assis else 0), 0) * hanche * CFrame.Angles(angle, 0, 0) * hanche:Inverse() * rel
			end
		elseif role == "Aile" then
			local epaule = CFrame.new(math.sign(pos.X) * 0.9 * s, pos.Y, pos.Z)
			rel = buste * epaule * CFrame.Angles(0, 0, math.sign(pos.X) * battement) * epaule:Inverse() * rel
		elseif role == "Queue" then
			local attache = CFrame.new(0, pos.Y, 1.2 * s)
			rel = buste * attache * CFrame.Angles(0, queue, 0) * attache:Inverse() * rel
		elseif role == "Tete" or role == "Oeil" or (not f.aTete and pos.Y > 1.8 * s and pos.Z < -0.75 * s) then
			-- modèles voxel : la pièce « Tete » ; modèles en cubes : d'après la place
			rel = buste * tourne * rel
		else
			rel = buste * rel
		end
		if role == "Oeil" and change then
			p.Size = f.tailles[i] * Vector3.new(1, if ferme then 0.12 else 1, 1)
		end
		if pos.Y > 0.9 * s and role ~= "Patte" then -- respiration
			rel = rel + Vector3.new(0, souffle, 0)
		end
		if k ~= 1 then
			rel = rel.Rotation + rel.Position * k
		end
		table.insert(lotParts, p)
		table.insert(lotCF, sol * rel)
	end
end

local image = 0

RunService.RenderStepped:Connect(function(dt)
	image += 1
	local t = os.clock()
	local oeil = workspace.CurrentCamera.CFrame.Position
	table.clear(lotParts)
	table.clear(lotCF)
	for modele, f in animaux do
		if not modele.Parent then
			animaux[modele] = nil
			continue
		end
		if f.cache then
			continue
		end
		local marche = promener(f, math.min(dt, 0.1))
		-- près : chaque image ; loin : une image sur trois (mobile)
		local distance = (f.e.pos - oeil).Magnitude
		if f.neuf or f.naissance or distance < 90 or (distance < 220 and (image + f.tour) % 3 == 0) then
			f.neuf = false
			dessiner(f, t, marche)
		end
	end
	if #lotParts > 0 then
		workspace:BulkMoveTo(lotParts, lotCF, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- De temps en temps, un cœur ou une étincelle monte d'un animal proche (un seul à la fois).
task.spawn(function()
	while true do
		task.wait(2.5 + math.random() * 3)
		local oeil = workspace.CurrentCamera.CFrame.Position
		local proches = {}
		for modele, f in animaux do
			if modele.Parent and not f.cache and (f.e.pos - oeil).Magnitude < 80 then
				table.insert(proches, modele)
			end
		end
		if #proches > 0 and not Ui.reduit() then
			local modele = proches[math.random(#proches)]
			local s = animaux[modele].s
			local coeur = math.random() < 0.6
			local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromScale(2, 2), StudsOffsetWorldSpace = Vector3.new(0, 2.6 * s, 0), MaxDistance = 90 }, modele.PrimaryPart)
			local texte = Ui.nouveau("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.MontserratBlack, Text = if coeur then "♥" else "✦", TextColor3 = if coeur then Color3.fromRGB(255, 90, 130) else Ui.OR }, gui)
			TweenService:Create(gui, TweenInfo.new(1.2), { StudsOffsetWorldSpace = Vector3.new(0, 2.6 * s + 4, 0) }):Play()
			TweenService:Create(texte, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
			game:GetService("Debris"):AddItem(gui, 1.3)
		end
	end
end)

------------------------------------------------------------------------------ Mamans et œufs

local mamans, oeufs = {}, {}

local function suivre(m: Instance)
	if not m:IsA("Model") or not m.PrimaryPart then
		return
	end
	local base = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			base[p] = p.CFrame
		end
	end
	if m.Name == "Maman" then
		local etiquette = m.PrimaryPart:FindFirstChild("Etiquette")
		local texte = etiquette and etiquette:FindFirstChildOfClass("TextLabel")
		-- on ne mémorise la pose de sommeil que si elle dort
		if texte and texte.Text:sub(1, 1) == "Z" then
			table.insert(mamans, { base = base, pivot = m.PrimaryPart.CFrame, texte = texte, gui = etiquette, hauteur = m.PrimaryPart.Size.X * 1.7, leve = 0, eveil = false })
		elseif texte then
			texte:GetPropertyChangedSignal("Text"):Once(function()
				task.delay(0.2, suivre, m)
			end)
		end
	elseif m.Name == "Oeuf" then
		local centre, taille = m:GetBoundingBox()
		table.insert(oeufs, { base = base, pied = CFrame.new(centre.Position - Vector3.new(0, taille.Y / 2, 0)), decalage = math.random() * 4 })
	end
end

task.spawn(function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local carte = workspace:WaitForChild("Carte")
	for _, m in carte:GetChildren() do
		suivre(m)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local oeil = workspace.CurrentCamera.CFrame.Position
	for _, m in mamans do
		local eveil = m.texte.Text:sub(1, 1) == "H"
		if eveil and not m.eveil and (m.pivot.Position - oeil).Magnitude < 150 then
			Ui.son("REVEIL", 2)
		end
		m.eveil = eveil
		if (m.pivot.Position - oeil).Magnitude > 220 then
			continue
		end
		m.leve = math.clamp(m.leve + dt * (if eveil then 8 else -2), 0, 1)
		local calme = Ui.reduit()
		local secousse = if eveil and not calme then math.sin(t * 40) * 0.12 else 0
		local pivot = m.pivot * CFrame.new(0, 4 * m.leve, -5 * m.leve) * CFrame.Angles(0, 0, secousse)
		local souffle = if eveil or calme then 0 else math.sin(t * 1.6) * 0.3
		for p, cf in m.base do
			local rel = m.pivot:ToObjectSpace(cf)
			if rel.Position.Y > -1 then
				rel += Vector3.new(0, souffle, 0)
			end
			p.CFrame = pivot * rel
		end
		-- « Zzz » qui flotte (on ne touche pas au texte : c'est le serveur qui l'écrit)
		local flotte = if eveil then 0 else (t * 0.5) % 1
		m.gui.StudsOffsetWorldSpace = Vector3.new(if eveil then 0 else math.sin(t * 2), m.hauteur + flotte * 4, 0)
		m.texte.TextTransparency = flotte * 0.7
		m.texte.TextColor3 = if eveil then Ui.ROUGE else Color3.new(1, 1, 1)
	end
	for _, o in oeufs do
		local x = (t + o.decalage) % 3.5
		if x < 0.8 and not Ui.reduit() and (o.pied.Position - oeil).Magnitude < 220 then
			local penche = o.pied * CFrame.Angles(0, 0, math.sin(x * 25) * 0.18 * (1 - x / 0.8)) * o.pied:Inverse()
			for p, cf in o.base do
				p.CFrame = penche * cf
			end
		end
	end
end)

return {}
