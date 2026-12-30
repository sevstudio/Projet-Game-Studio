--[[
	Rôle    : effets dans le monde : constructions qui rebondissent, boutons qui pulsent, prochain
	          achat visible à travers les murs, invites des autres zoos coupées, flèches du tutoriel
	          au sol, pièces et confettis, et animations d'ambiance du décor (nuages, eau, drapeaux,
	          fleurs, objets flottants, moulins, papillons).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Monde = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Monde"))
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Ui = require(script.Parent.Ui)
require(script.Parent.DecorZones) -- se met en route tout seul : la piste est visible dès l'arrivée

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

-- Pas de ScaleTo : une pièce qui arrive du serveur pendant l'animation serait agrandie avec le reste.
local function grandir(m: Model)
	local pivot, pieces = m:GetPivot().Position, {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			pieces[p] = { cf = p.CFrame, taille = p.Size }
		end
	end
	local function echelle(k: number)
		for p, o in pieces do
			p.Size = o.taille * k
			p.CFrame = o.cf - (o.cf.Position - pivot) * (1 - k)
		end
	end
	local v = Instance.new("NumberValue")
	v.Value = 0.2
	echelle(0.2)
	v.Changed:Connect(echelle)
	local t = TweenService:Create(v, TweenInfo.new(0.55, Enum.EasingStyle.Back), { Value = 1 })
	t.Completed:Once(function()
		echelle(1)
		v:Destroy()
	end)
	t:Play()
end

local function surveiller(dossier: Instance)
	local connus = {} -- tout ce qui a déjà été vu à cette place : pas de second rebond
	local function examiner(p: Instance)
		-- les animaux ont leur propre apparition (client/Animaux)
		local modele = p:IsA("Model") and not CollectionService:HasTag(p, "Animal")
		if not (p:IsA("BasePart") or modele) or p.Parent ~= dossier then
			return
		end
		local k = if modele then p.Name .. #p:GetChildren() .. tostring(p:GetPivot().Position) else cle(p)
		local nouveau = not connus[k] and os.clock() - lancement > 4 and not Ui.reduit()
		connus[k] = true
		if p.Name == "Bouton" then
			boutons[p] = { taille = p.Size, naissance = if nouveau then os.clock() else 0 }
		elseif nouveau then
			if modele then
				grandir(p)
			else
				apparaitre(p)
			end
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

----------------------------------------------------------------- Mur invisible des canons

-- Le mur arrête les promeneurs ; pendant la chasse on le traverse (physique locale seulement).
local function reglerMur()
	for _, mur in CollectionService:GetTagged("MurCanon") do
		(mur :: BasePart).CanCollide = not joueur:GetAttribute("EnChasse")
	end
end
joueur:GetAttributeChangedSignal("EnChasse"):Connect(reglerMur)

-------------------------------------------------------------------- Invites des autres zoos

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

-- Carte « amélioration » au-dessus de chaque bouton de son zoo : grosse pilule, nom et prix.
-- Haltère et canon s'achètent aussi en la touchant.
local ACHAT = {
	haltere = { icone = "force", demande = "acheterHaltere" },
	canon = { icone = "oeuf", demande = "acheterCanon" },
	affiche = { icone = "argent" },
	palier = { icone = "patte" },
}
local cartes: { [Instance]: { gui: BillboardGui, fond: TextButton } } = {}

local function carteDe(b: BasePart)
	if cartes[b] then
		return cartes[b]
	end
	local genre = ACHAT[b:GetAttribute("Achat")]
	local gui = Ui.nouveau("BillboardGui", { Name = "CarteAchat", Adornee = b, Active = true, ResetOnSpawn = false, Size = UDim2.fromOffset(216, 66), StudsOffsetWorldSpace = Vector3.new(0, 3, 0), MaxDistance = 55, LightInfluence = 0 }, joueur.PlayerGui)
	local fond = Ui.bouton(gui, "", Ui.GRIS, function()
		if genre.demande then
			Ui.envoyer(genre.demande)
		else
			Ui.message("Marche sur le bouton pour acheter")
		end
	end)
	fond.AnchorPoint, fond.Position, fond.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -14, 1, -12)
	for _, coin in fond:GetDescendants() do
		if coin:IsA("UICorner") then
			coin.CornerRadius = UDim.new(1, 0)
		end
	end
	Ui.icone(fond, genre.icone, 48).Position = UDim2.new(0, 31, 0.5, -3)
	local lignes = (b:GetAttribute("Nom") :: string)
	for k, l in { { lignes, 16, 5 }, { Format.argent(b:GetAttribute("Prix")), 20, 25 } } do
		local t = Ui.texte(fond, l[1] :: string, l[2] :: number)
		t.AutomaticSize = Enum.AutomaticSize.None
		t.Position, t.Size = UDim2.fromOffset(59, l[3] :: number), UDim2.new(1, -76, 0, (l[2] :: number) + 4)
		t.TextScaled, t.TextWrapped = true, k == 1
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	cartes[b] = { gui = gui, fond = fond }
	return cartes[b]
end
CollectionService:GetInstanceRemovedSignal("BoutonAchat"):Connect(function(b)
	if cartes[b] then
		cartes[b].gui:Destroy()
		cartes[b] = nil
	end
end)

local bandeau = Ui.nouveau("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.new(0.5, 0, 0, 52),
	BackgroundColor3 = Ui.FOND,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Font = Enum.Font.MontserratBlack,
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
	local gui = b and carteDe(b).gui
	if guiDevant and guiDevant ~= gui then
		guiDevant.AlwaysOnTop = false
		guiDevant.MaxDistance = 55
	end
	guiDevant = gui
	if gui then
		gui.AlwaysOnTop = true
		gui.MaxDistance = 2000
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
	-- en chasse : aucune étiquette de bouton, on les verrait depuis les îles
	local enChasse = joueur:GetAttribute("EnChasse") == true
	for _, b in CollectionService:GetTagged("BoutonAchat") do
		local gui = b:FindFirstChildOfClass("BillboardGui")
		if gui then
			gui.Enabled = not enChasse and b.Parent ~= zoo -- dans son zoo : la carte à la place
		end
	end
	local argent = joueur:GetAttribute("Argent") or 0
	-- gris tant que l'argent manque, vert dès qu'on peut payer
	for _, b in CollectionService:GetTagged("BoutonAchat") do
		if b.Parent == zoo then
			local prix = b:GetAttribute("Prix")
			local assez = not b:GetAttribute("Bloque") and prix >= 0 and prix <= argent
			b.Color = if assez then Color3.fromRGB(70, 230, 60) else Color3.fromRGB(150, 153, 168)
			local carte = carteDe(b :: BasePart)
			carte.fond.BackgroundColor3 = if assez then Ui.VERT else Ui.GRIS
			carte.gui.Enabled = not enChasse
		end
	end
	local prochain = if enChasse then nil else moinsCher(zoo, argent)
	mettreEnAvant(prochain)

	if not etat.premierOeuf then
		return
	end
	local origine = Monde.origine(joueur:GetAttribute("Terrain"))
	local places, total = 0, 0
	for _, a in etat.animaux do
		total += 1
		places += if a.z > 0 then 1 else 0
	end
	local faites = { places > 0, etat.palier + etat.affiche > 0, total >= 2, (joueur:GetAttribute("Force") or 0) > 0 }
	while etape <= 4 and faites[etape] do
		etape += 1
	end
	local texte, but
	if etape == 1 then
		texte, but = "Prends ton animal en main (touche 1) et pose-le dans l'Enclos 1", origine + Vector3.new(-24, 0, 74)
	elseif etape == 2 then
		local b = moinsCher(zoo, math.huge, "palier")
		texte, but = "Marche sur le bouton vert pour agrandir ton zoo", b and b.Position
	elseif etape == 3 then
		local plateforme = CollectionService:GetTagged("AllerCanon")[1] :: BasePart?
		texte, but = "Marche sur la plateforme rouge et chasse un nouvel œuf !", plateforme and plateforme.Position
	elseif etape == 4 then
		local salle = zoo:FindFirstChild("ZoneForce") :: BasePart?
		texte, but = "Va au coin haltère : c'est gratuit !", salle and salle.Position
	else
		return
	end
	if not joueur:GetAttribute("EnChasse") and not Ui.ouverte() and not Ui.gui:FindFirstChild("Revelation") then
		bandeau.Text = etape .. "/4  " .. texte
		bandeau.Position = UDim2.new(0.5, 0, 1, -Ui.bas) -- au-dessus des cases et de l'xp
		bandeau.Visible = true
		cible = but
	end
end

joueur:GetAttributeChangedSignal("EnChasse"):Connect(guider)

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

----------------------------------------------------------------------- Ambiance du décor

-- Les parties portent le tag « Anime » (posé par shared/Voxel) : Genre, Phase, Ampleur…
local animees = {} -- [partie] = fiche
local PORTEE = { Nuage = 1500, Tourne = 1400, Cascade = 700, Drapeau = 300, Flotte = 500, Fleur = 140 }

local function animer(p: Instance)
	task.delay(1, function() -- laisse finir le rebond d'une construction neuve
		if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
			-- Axe : un point (axe parallèle à Z) ou un repère, dont Z est l'axe
			local axe = p:GetAttribute("Axe")
			if typeof(axe) == "Vector3" then
				axe = CFrame.new(axe)
			end
			animees[p] = {
				base = p.CFrame,
				genre = p:GetAttribute("Genre"),
				phase = p:GetAttribute("Phase") or 0,
				ampleur = p:GetAttribute("Ampleur"),
				course = p:GetAttribute("Course"),
				axe = axe,
			}
		end
	end)
end
CollectionService:GetInstanceAddedSignal("Anime"):Connect(animer)
CollectionService:GetInstanceRemovedSignal("Anime"):Connect(function(p)
	animees[p] = nil
end)
for _, p in CollectionService:GetTagged("Anime") do
	animer(p)
end

local function pose(f, t: number): CFrame
	local genre, base, phase = f.genre, f.base, f.phase
	if genre == "Nuage" then
		return base + Vector3.new(math.sin(t * 0.05 + phase) * 30, 0, 0)
	elseif genre == "Cascade" then
		return base + Vector3.new(0, f.course * (0.5 - (t * 0.7 + phase) % 1), 0)
	elseif genre == "Drapeau" then
		return base * CFrame.new(0, 0, math.sin(t * 5 + phase) * f.ampleur)
	elseif genre == "Fleur" then
		return base * CFrame.new(math.sin(t * 1.7 + phase) * 0.18, 0, 0)
	elseif genre == "Tourne" then
		return f.axe * CFrame.Angles(0, 0, t * 0.7) * f.axe:ToObjectSpace(base)
	end
	return base + Vector3.new(0, math.sin(t * 1.6 + phase) * (f.ampleur or 0.4), 0)
end

local lot, poses = {}, {}
RunService.RenderStepped:Connect(function()
	if Ui.reduit() then
		return
	end
	local t = os.clock()
	local oeil = workspace.CurrentCamera.CFrame.Position
	table.clear(lot)
	table.clear(poses)
	for p, f in animees do
		if (f.base.Position - oeil).Magnitude < (PORTEE[f.genre] or 300) then
			table.insert(lot, p)
			table.insert(poses, pose(f, t))
		end
	end
	if #lot > 0 then
		workspace:BulkMoveTo(lot, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- Papillons locaux : ils tournent au-dessus des fleurs proches de la caméra.
local papillons = {}
for i = 1, 10 do
	local couleur = ({ rgb(255, 212, 40), rgb(255, 108, 172), rgb(92, 238, 255), rgb(255, 255, 255), rgb(255, 138, 32) })[i % 5 + 1]
	local ailes = {}
	for k = 1, 2 do
		ailes[k] = piece({ Name = "Aile", Size = Vector3.new(0.8, 0.1, 0.9), Color = couleur, Material = Enum.Material.Plastic, Transparency = 1 })
	end
	papillons[i] = { ailes = ailes, centre = nil, phase = i * 1.7 }
end

task.spawn(function()
	while true do
		task.wait(4)
		local oeil = workspace.CurrentCamera.CFrame.Position
		local fleurs = {}
		for p, f in animees do
			if f.genre == "Fleur" and (f.base.Position - oeil).Magnitude < 90 then
				table.insert(fleurs, f.base.Position)
			end
		end
		for _, b in papillons do
			if not b.centre or (b.centre - oeil).Magnitude > 100 or math.random() < 0.15 then
				b.centre = if #fleurs > 0 then fleurs[math.random(#fleurs)] else nil
			end
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, b in papillons do
		local visible = b.centre ~= nil and not Ui.reduit()
		for k, aile in b.ailes do
			aile.Transparency = if visible then 0 else 1
			if visible then
				local a = t * 0.8 + b.phase
				local position = b.centre + Vector3.new(math.cos(a) * 4, 2 + math.sin(t * 2.3 + b.phase), math.sin(a * 1.3) * 4)
				local sens = if k == 1 then -1 else 1
				aile.CFrame = CFrame.new(position) * CFrame.Angles(0, -a, 0)
					* CFrame.Angles(0, 0, sens * math.sin(t * 18 + b.phase) * 0.9) * CFrame.new(sens * 0.45, 0, 0)
			end
		end
	end
end)

-- Après un achat.
function Decor.achat(genre: string)
	local r = racine()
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
