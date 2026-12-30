--[[
	Rôle    : vie des animaux (cosmétique, côté client) : promenade en sautillant, respiration,
	          regard, apparition avec rebond ; maman qui dort et se réveille ; œuf du nid qui bouge.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Ui = require(script.Parent.Ui)

local VITESSE = 4

local animaux = {} -- [modèle] = fiche
-- Position de chaque animal, gardée quand le serveur reconstruit le zoo : memoire[dossier][id]
local memoire = {} -- clés : les 4 dossiers Zoo, permanents
local lancement = os.clock()

local function hasard(min: Vector3, max: Vector3): Vector3
	return Vector3.new(min.X + math.random() * (max.X - min.X), min.Y, min.Z + math.random() * (max.Z - min.Z))
end

local function ajouter(modele: Model)
	local corps = modele.PrimaryPart
	local min, max, id = modele:GetAttribute("Min"), modele:GetAttribute("Max"), modele:GetAttribute("Id")
	if animaux[modele] or not corps or not min or not modele.Parent then
		return
	end
	local s = corps.Size.X / 2
	local base = corps.CFrame * CFrame.new(0, -1.4 * s, 0)
	local f = { s = s, min = min, max = max, parts = {}, rels = {}, tailles = {} }
	for _, p in modele:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(f.parts, p)
			table.insert(f.rels, base:ToObjectSpace(p.CFrame))
			table.insert(f.tailles, p.Size)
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
	f.neuf = true -- à placer dès la prochaine image, même loin
	animaux[modele] = f
end

CollectionService:GetInstanceAddedSignal("Animal"):Connect(function(m)
	task.defer(ajouter, m)
end)
for _, m in CollectionService:GetTagged("Animal") do
	task.defer(ajouter, m)
end

local function promener(f, dt: number)
	local e = f.e
	if e.pause > 0 then
		e.pause -= dt
		return false
	end
	if not e.cible then
		e.cible = hasard(f.min, f.max)
	end
	local vers = (e.cible - e.pos) * Vector3.new(1, 0, 1)
	if vers.Magnitude < 0.5 then
		e.cible = nil
		e.pause = 1.5 + math.random() * 3
		return false
	end
	e.dir = e.dir:Lerp(vers.Unit, math.min(1, dt * 6)).Unit
	e.pos += vers.Unit * math.min(vers.Magnitude, VITESSE * dt)
	e.phase += dt * 9
	return true
end

local lotParts, lotCF = {}, {}

local function dessiner(f, t: number, marche: boolean)
	local s, e = f.s, f.e
	local calme = Ui.reduit()
	local saut, roulis, souffle, regard = 0, 0, 0, 0
	if marche then
		if not calme then
			saut = math.abs(math.sin(e.phase)) * 0.5 * s
			roulis = math.sin(e.phase) * 0.09
		end
	else
		souffle = math.sin(t * 2.5 + e.phase) * 0.07 * s
		-- à l'arrêt, il tourne la tête de temps en temps
		regard = math.clamp(math.sin(t * 0.9 + e.phase) * 2, -1, 1) * 0.55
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
	local sol = CFrame.lookAlong(e.pos + Vector3.new(0, saut, 0), e.dir) * CFrame.Angles(0, 0, roulis)
	local cou = CFrame.new(0, 2.2 * s, -0.8 * s)
	local tourne = cou * CFrame.Angles(0, regard, 0) * cou:Inverse()
	for i, p in f.parts do
		local rel = f.rels[i]
		local pos = rel.Position
		if pos.Y > 1.8 * s and pos.Z < -0.75 * s then
			rel = tourne * rel
		end
		if pos.Y > 0.9 * s then
			rel = rel + Vector3.new(0, souffle, 0)
		end
		if k ~= 1 then
			rel = rel.Rotation + rel.Position * k
		end
		table.insert(lotParts, p)
		table.insert(lotCF, sol * rel)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local oeil = workspace.CurrentCamera.CFrame.Position
	table.clear(lotParts)
	table.clear(lotCF)
	for modele, f in animaux do
		if not modele.Parent then
			animaux[modele] = nil
			continue
		end
		local marche = promener(f, math.min(dt, 0.1))
		if f.neuf or f.naissance or (f.e.pos - oeil).Magnitude < 220 then
			f.neuf = false
			dessiner(f, t, marche)
		end
	end
	if #lotParts > 0 then
		workspace:BulkMoveTo(lotParts, lotCF, Enum.BulkMoveMode.FireCFrameChanged)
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
			table.insert(mamans, { base = base, pivot = m.PrimaryPart.CFrame, texte = texte, gui = etiquette, leve = 0, eveil = false })
		elseif texte then
			texte:GetPropertyChangedSignal("Text"):Once(function()
				task.delay(0.2, suivre, m)
			end)
		end
	elseif m.Name == "Oeuf" then
		table.insert(oeufs, { base = base, pied = CFrame.new(m.PrimaryPart.Position - Vector3.new(0, m.PrimaryPart.Size.Y * 2, 0)), decalage = math.random() * 4 })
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
		m.gui.StudsOffsetWorldSpace = Vector3.new(if eveil then 0 else math.sin(t * 2), 9 + flotte * 4, 0)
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
