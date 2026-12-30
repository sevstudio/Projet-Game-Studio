--[[
	Rôle    : effets dans le monde : constructions qui rebondissent, boutons qui pulsent, prochain
	          achat visible à travers les murs, invites des autres zoos coupées, flèches du tutoriel
	          au sol, pièces et confettis, vol, entraînement.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)

local Decor = {}

local joueur = Ui.joueur
local rgb = Color3.fromRGB

local local_ = Instance.new("Folder")
local_.Name = "EffetsLocaux"
local_.Parent = workspace

local function piece(proprietes): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for k, v in proprietes do
		(p :: any)[k] = v
	end
	p.Parent = proprietes.Parent or local_
	return p
end

local function racine(): BasePart?
	local c = joueur.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function monZoo(): Instance?
	local i = joueur:GetAttribute("Terrain")
	return i and workspace:FindFirstChild("Zoo" .. i)
end

------------------------------------------------------------------------------- Particules

function Decor.confettis(position: Vector3, couleur: Color3, nombre: number)
	if Ui.reduit() then
		return
	end
	local source = piece({ Transparency = 1, Size = Vector3.new(1, 1, 1), Position = position })
	local e = Ui.nouveau("ParticleEmitter", {
		Rate = 0,
		Color = ColorSequence.new(couleur, Color3.new(1, 1, 1)),
		Size = NumberSequence.new(0.7, 0),
		Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(12, 22),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0),
		LightEmission = 0.6,
	}, source)
	e:Emit(nombre)
	Debris:AddItem(source, 1.5)
end

function Decor.pieces(nombre: number)
	local r = racine()
	if not r or Ui.reduit() then
		return
	end
	for _ = 1, nombre do
		local depart = r.Position + Vector3.new(0, 1, 0)
		local p = piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.1, 1.1), Color = Ui.OR, Material = Enum.Material.Neon, Position = depart })
		local cote = Vector3.new(math.random(-50, 50) / 10, 0, math.random(-50, 50) / 10)
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CFrame = CFrame.new(depart + cote / 2 + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 6, 0) }):Play()
		task.delay(0.35, function()
			TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Bounce), { Position = depart + cote - Vector3.new(0, 3.5, 0) }):Play()
		end)
		Debris:AddItem(p, 1.3)
	end
end

-------------------------------------------------------------- Nouvelles constructions : rebond

local lancement = os.clock()
local boutons = {} -- [bouton] = { taille, naissance }

local function cle(p: BasePart): string
	local v, c = p.Position, p.Color
	-- un bouton est « nouveau » quand son prix change ; le reste d'après sa place et sa couleur
	return ("%s %d %d %d %d %d %s"):format(p.Name, math.round(v.X * 2), math.round(v.Y * 2), math.round(v.Z * 2),
		math.round(c.R * 255), math.round(c.G * 255), tostring(p:GetAttribute("Prix")))
end

local function apparaitre(p: BasePart)
	local cf, taille = p.CFrame, p.Size
	p.Size = taille * 0.15
	p.CFrame = cf - Vector3.new(0, 2, 0)
	TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, math.random() * 0.25), { Size = taille, CFrame = cf }):Play()
end

local function surveiller(dossier: Instance)
	local connus = {} -- tout ce qui a déjà été vu à cette place : pas de second rebond
	local function examiner(p: Instance)
		if not p:IsA("BasePart") or p.Parent ~= dossier then
			return
		end
		local k = cle(p)
		local nouveau = not connus[k] and os.clock() - lancement > 4 and not Ui.reduit()
		connus[k] = true
		if p.Name == "Bouton" then
			boutons[p] = { taille = p.Size, naissance = if nouveau then os.clock() else 0 }
		elseif nouveau then
			apparaitre(p)
		end
	end
	dossier.ChildAdded:Connect(function(p)
		task.defer(examiner, p)
	end)
	for _, p in dossier:GetChildren() do
		examiner(p)
	end
end

for i = 1, 4 do
	task.spawn(function()
		surveiller(workspace:WaitForChild("Zoo" .. i))
	end)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for p, b in boutons do
		if not p.Parent then
			boutons[p] = nil
			continue
		end
		if p:GetAttribute("Bloque") then
			continue
		end
		local x = math.min((t - b.naissance) / 0.5, 1)
		local k = math.max(0.1, 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2)
		if not Ui.reduit() then
			k *= 1 + 0.09 * math.sin(t * 4)
		end
		p.Size = Vector3.new(b.taille.X * k, b.taille.Y, b.taille.Z * k)
	end
end)

--------------------------------------------------------------------- Invites des autres zoos

local function regler(o: Instance)
	if o:IsA("ProximityPrompt") then
		local i = joueur:GetAttribute("Terrain")
		for k = 1, 4 do
			local dossier = workspace:FindFirstChild("Zoo" .. k)
			if dossier and o:IsDescendantOf(dossier) then
				o.Enabled = k == i
			end
		end
	end
end
local function reglerTout()
	for _, o in workspace:GetDescendants() do
		regler(o)
	end
end
workspace.DescendantAdded:Connect(regler)
joueur:GetAttributeChangedSignal("Terrain"):Connect(reglerTout)
task.defer(reglerTout)
joueur:GetAttributeChangedSignal("EnChasse"):Connect(function()
	ProximityPromptService.Enabled = not joueur:GetAttribute("EnChasse")
end)

----------------------------------------------------------- Prochain achat et flèches au sol

local surbrillance = Ui.nouveau("Highlight", { DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillColor = Ui.OR, OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.4, Enabled = false }, local_)
local colonne = piece({ Name = "Colonne", Size = Vector3.new(1.2, 60, 1.2), Color = Ui.OR, Material = Enum.Material.Neon, Transparency = 1 })
local guiDevant: BillboardGui? = nil

local bandeau = Ui.nouveau("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(0.5, 0, 0, 52),
	BackgroundColor3 = Ui.FOND,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Font = Enum.Font.FredokaOne,
	TextSize = 18,
	TextWrapped = true,
	TextColor3 = Color3.new(1, 1, 1),
	Visible = false,
}, Ui.gui)
Ui.coin(bandeau)

local cible: Vector3? = nil
local etape = 1

local function moinsCher(zoo: Instance, argent: number, achat: string?): BasePart?
	local choix, prix = nil, math.huge
	for _, b in CollectionService:GetTagged("BoutonAchat") do
		local p = b:GetAttribute("Prix")
		if b.Parent == zoo and not b:GetAttribute("Bloque") and p >= 0 and p <= argent and p < prix and (not achat or b:GetAttribute("Achat") == achat) then
			choix, prix = b, p
		end
	end
	return choix :: BasePart?
end

local function mettreEnAvant(b: BasePart?)
	local gui = b and b:FindFirstChildOfClass("BillboardGui")
	if guiDevant and guiDevant ~= gui then
		guiDevant.AlwaysOnTop = false
	end
	guiDevant = gui
	if gui then
		gui.AlwaysOnTop = true
	end
	surbrillance.Adornee = b
	surbrillance.Enabled = b ~= nil
	colonne.Transparency = if b then 0.55 else 1
	if b then
		colonne.Position = b.Position + Vector3.new(0, 34, 0)
	end
end

local function guider()
	cible = nil
	bandeau.Visible = false
	local zoo, etat = monZoo(), Ui.etat
	if not zoo or not etat then
		return
	end
	local argent = joueur:GetAttribute("Argent") or 0
	local prochain = moinsCher(zoo, argent)
	mettreEnAvant(prochain)

	local portail = zoo:FindFirstChild("Portail") :: BasePart?
	if not etat.premierOeuf or not portail or etat.force > 0 then
		return
	end
	local origine = portail.Position - Vector3.new(24, 4, -12)
	local places, total = 0, 0
	for _, a in etat.animaux do
		total += 1
		places += if a.z > 0 then 1 else 0
	end
	local faites = { places > 0, etat.palier + etat.affiche + etat.appareils > 0, total >= 2, etat.force > 0 }
	while etape <= 4 and faites[etape] do
		etape += 1
	end
	local texte, but
	if etape == 1 then
		texte, but = "Ouvre la Réserve et place ton animal en Zone 1", origine + Vector3.new(-24, 0, 74)
	elseif etape == 2 then
		local b = moinsCher(zoo, math.huge, "palier")
		texte, but = "Marche sur le bouton vert pour agrandir ton zoo", b and b.Position
	elseif etape == 3 then
		texte, but = "Va au portail et chasse un nouvel œuf !", portail.Position
	elseif etape == 4 then
		local appareil = zoo:FindFirstChild("Appareil") or moinsCher(zoo, math.huge, "appareil")
		texte, but = "Achète les haltères, puis entraîne-toi", appareil and (appareil :: BasePart).Position
	else
		return
	end
	if not joueur:GetAttribute("EnChasse") and not Ui.ouverte() then
		bandeau.Text = etape .. "/4  " .. texte
		bandeau.Visible = true
		cible = but
	end
end

task.spawn(function()
	while true do
		task.wait(0.3)
		guider()
	end
end)

-- Chevrons posés au sol, qui avancent le long d'une courbe vers la cible.
local chevrons = {}
for i = 1, 16 do
	local m = {}
	for k, x in { -1, 1 } do
		m[k] = {
			p = piece({ Name = "Fleche", Size = Vector3.new(0.4, 0.15, 1.7), Color = Ui.OR, Material = Enum.Material.Neon, Transparency = 1 }),
			rel = CFrame.lookAlong(Vector3.new(x * 0.5, 0, 0.3), Vector3.new(x, 0, 1).Unit),
		}
	end
	chevrons[i] = m
end

RunService.RenderStepped:Connect(function()
	local r = racine()
	local b = cible
	local a = r and Vector3.new(r.Position.X, 0.75, r.Position.Z)
	local dist = if a and b then (Vector3.new(b.X, 0.75, b.Z) - a).Magnitude else 0
	local n = if dist > 6 then math.min(16, math.floor(dist / 4)) else 0
	local fin, milieu
	if n > 0 then
		fin = Vector3.new(b.X, 0.75, b.Z)
		local d = (fin - a).Unit
		milieu = (a + fin) / 2 + Vector3.new(-d.Z, 0, d.X) * math.min(12, dist * 0.25)
	end
	for i, m in chevrons do
		if i > n then
			m[1].p.Transparency, m[2].p.Transparency = 1, 1
			continue
		end
		local x = ((i - 1 + os.clock() * 1.5) % n) / n
		x = 0.04 + x * 0.94
		local position = a:Lerp(milieu, x):Lerp(milieu:Lerp(fin, x), x)
		local tangente = (milieu - a) * (1 - x) + (fin - milieu) * x
		local cf = CFrame.lookAlong(position, tangente.Unit)
		for _, barre in m do
			barre.p.CFrame = cf * barre.rel
			barre.p.Transparency = 0.1
		end
	end
end)

------------------------------------------------------------------------- Entraînement et vol

function Decor.entrainement()
	task.delay(0.15, function() -- le temps que le zoo reconstruit arrive
		local zoo, r = monZoo(), racine()
		if not zoo or not r then
			return
		end
		local base, mini = nil, 20
		for _, p in zoo:GetChildren() do
			if p.Name == "Appareil" and (p.Position - r.Position).Magnitude < mini then
				base, mini = p, (p.Position - r.Position).Magnitude
			end
		end
		if not base then
			return
		end
		Decor.confettis(base.Position + Vector3.new(0, 4, 0), rgb(120, 220, 255), 15)
		if Ui.reduit() then
			return
		end
		for _, p in zoo:GetChildren() do
			local d = p:IsA("BasePart") and p.Position - base.Position
			if d and (p.Name == "Poids" or p.Name == "Barre") and math.abs(d.X) < 3.6 and math.abs(d.Z) < 0.5 then
				TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, true), { CFrame = p.CFrame + Vector3.new(0, 2, 0) }):Play()
			end
		end
	end)
end

local CHAMP = 70
local champ: Tween? = nil

local function viser(angle: number, duree: number)
	if champ then
		champ:Cancel()
	end
	champ = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(duree, Enum.EasingStyle.Sine), { FieldOfView = angle })
	champ:Play()
end

function Decor.vol(duree: number)
	local r = racine()
	if not r then
		return
	end
	Ui.son("VENT", duree)
	local haut = Ui.nouveau("Attachment", { Position = Vector3.new(0, 1.2, 0) }, r)
	local bas = Ui.nouveau("Attachment", { Position = Vector3.new(0, -1.2, 0) }, r)
	local trainee = Ui.nouveau("Trail", {
		Attachment0 = haut,
		Attachment1 = bas,
		Lifetime = 0.7,
		LightEmission = 0.8,
		Color = ColorSequence.new(Ui.OR, rgb(170, 120, 255)),
		Transparency = NumberSequence.new(0.2, 1),
	}, r)
	for _, o in { haut, bas, trainee } do
		Debris:AddItem(o, duree + 0.3)
	end
	if not Ui.reduit() then
		viser(95, duree * 0.3)
		task.delay(duree * 0.65, viser, CHAMP, duree * 0.35)
	end
end

function Decor.finVol()
	viser(CHAMP, 0.3)
end

-- Après un achat.
function Decor.achat(genre: string)
	local r = racine()
	if genre == "force" then
		Ui.son("CLIC", 1)
		Decor.entrainement()
		return
	end
	Ui.son("REUSSITE")
	if genre == "vente" or genre == "cadeau" then
		Decor.pieces(14)
	elseif r then
		Decor.confettis(r.Position, rgb(90, 220, 120), 40)
		if genre ~= "oeuf" then
			Decor.pieces(6)
		end
	end
end

return Decor
