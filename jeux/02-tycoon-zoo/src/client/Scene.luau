--[[
	Rôle    : plateau de tournage commun aux cinématiques : session (caméra, écran, dossier d'effets,
	          marionnette), effets en blocs, textes géants, bouton « passer ». Une seule session à la
	          fois ; caméra, contrôles et pose sont rendus dans tous les cas (stop, mort, temps dépassé,
	          erreur dans une image).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)
local Poses = require(script.Parent.Poses)

local Scene = {}

local joueur = Ui.joueur
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()
local CHAMP = 70

-- { nom, dossier, gui, connexions, pantin?, restes, secousse, champ }
local session: any = nil

function Scene.lisse(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Dépasse un peu 1 avant de se poser (rebonds).
function Scene.elan(x: number): number
	x = math.clamp(x, 0, 1) - 1
	return 1 + 2.7 * x ^ 3 + 1.7 * x ^ 2
end

-- Avancement (0 à 1) de t entre deux instants.
function Scene.part(t: number, debut: number, fin: number): number
	return math.clamp((t - debut) / math.max(fin - debut, 1e-3), 0, 1)
end

function Scene.personnage(): (BasePart?, Humanoid?)
	local c = joueur.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if h and r and h.Health > 0 then
		return r, h
	end
	return nil, nil
end

-- Du sol au centre de la racine, personnage debout.
function Scene.debout(r: BasePart, h: Humanoid): number
	return if h.RigType == Enum.HumanoidRigType.R6 then 3 else h.HipHeight + r.Size.Y / 2
end

-- Les dalles plates du décor local ne répondent pas aux rayons : on les réveille, sinon les pieds s'y enfoncent.
function Scene.dalles(zone: number)
	for _, nom in { "DecorZones", "Monde" } do
		local racine = workspace:FindFirstChild(nom)
		local decor = racine and racine:FindFirstChild("Zone" .. zone)
		for _, p in if decor then decor:GetDescendants() else {} do
			if p:IsA("BasePart") and p.Transparency < 1 and p.Size.Y <= 1.2 and math.min(p.Size.X, p.Size.Z) >= 4
				and p.Position.Y + p.Size.Y / 2 < 1.5 and p.CFrame.UpVector.Y > 0.99 then
				p.CanQuery = true
			end
		end
	end
end

-- Le vrai sol sous un point (les dalles du décor dépassent un peu de la hauteur du serveur).
function Scene.sol(p: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { joueur.Character :: any }
	local touche = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -16, 0), params)
	return if touche then touche.Position else p - Vector3.new(0, 3, 0)
end

---------------------------------------------------------------------------------- Session

local function fermer(s)
	for _, c in s.connexions do
		c:Disconnect()
	end
	s.dossier:Destroy()
	s.gui:Destroy()
end

function Scene.actuelle(): any
	return session
end

function Scene.stop()
	local s = session
	if not s then
		return
	end
	session = nil
	RunService:UnbindFromRenderStep("Cine")
	fermer(s)
	for _, rendre in s.restes do
		rendre()
	end
	if s.pantin then
		s.pantin.rendre()
	end
	ProximityPromptService.Enabled = true
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = CHAMP
	local _, h = Scene.personnage()
	if h then
		camera.CameraSubject = h
	end
end

-- Ouvre une mise en scène, coupée d'office après `limite` secondes. Si une session est ouverte, la
-- marionnette et les « restes » (fonctions à appeler à la toute fin) passent à la suivante : la
-- chasse s'enchaîne sans à-coup.
function Scene.ouvrir(nom: string, limite: number, ordre: number): any
	local avant = session
	if avant then
		session = nil
		RunService:UnbindFromRenderStep("Cine")
		fermer(avant)
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "Cinematique"
	dossier.Parent = workspace
	local gui = Ui.nouveau("ScreenGui", {
		Name = "Cinematique",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = ordre,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, joueur.PlayerGui)
	local s = {
		nom = nom,
		dossier = dossier,
		gui = gui,
		connexions = {},
		secousse = 0,
		champ = workspace.CurrentCamera.FieldOfView,
		pantin = avant and avant.pantin,
		restes = if avant then avant.restes else {},
		suite = avant ~= nil, -- enchaînée : les barres noires sont déjà là
	}
	session = s
	ProximityPromptService.Enabled = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	table.insert(s.connexions, joueur.CharacterRemoving:Connect(Scene.stop))
	local _, h = Scene.personnage()
	if h then
		table.insert(s.connexions, h.Died:Connect(Scene.stop))
	end
	task.delay(limite, function()
		if session == s then
			Scene.stop()
		end
	end)
	return s
end

-- Prend le contrôle des articulations du joueur (gardé jusqu'à la fin ou jusqu'à Scene.lacher).
function Scene.pantin(s): any
	local r, h = Scene.personnage()
	if s.pantin and s.pantin.racine ~= r then
		s.pantin.rendre()
		s.pantin = nil
	end
	if not s.pantin and r and h then
		s.pantin = Poses.prendre(r, h)
	end
	return s.pantin
end

function Scene.lacher(s)
	if s.pantin then
		s.pantin.rendre()
		s.pantin = nil
	end
end

function Scene.secouer(s, force: number)
	s.secousse = math.max(s.secousse, force)
end

-- Boucle d'image : `image(t, dt)` rend le cadrage et le champ voulus. `fondu` = secondes pour glisser
-- depuis le cadrage actuel (0 = coupe franche). Une erreur ne laisse jamais la caméra bloquée.
function Scene.animer(s, fondu: number, image: (number, number) -> (CFrame, number?))
	local debut = os.clock()
	local depuis, champDepuis = workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView
	RunService:UnbindFromRenderStep("Cine") -- une même session peut changer de boucle
	RunService:BindToRenderStep("Cine", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if session ~= s then
			return
		end
		local t = os.clock() - debut
		local ok, cf, champ = pcall(image, t, dt)
		if not ok then
			warn("Cinematique (" .. s.nom .. ") : " .. tostring(cf))
			Scene.stop()
			return
		end
		if session ~= s then
			return
		end
		s.champ = champ or CHAMP
		if t < fondu and not Ui.reduit() then
			local k = Scene.lisse(t / fondu)
			cf = depuis:Lerp(cf, k)
			s.champ = champDepuis + (s.champ - champDepuis) * k
		end
		if s.secousse > 0.01 and not Ui.reduit() then
			local a = s.secousse
			cf *= CFrame.new(math.noise(t * 23, 1) * a * 2, math.noise(t * 27, 2) * a * 2, 0) * CFrame.Angles(0, 0, math.noise(t * 19, 3) * a * 0.08)
		end
		s.secousse *= math.exp(-6 * dt)
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = if Ui.reduit() then CHAMP else s.champ
		camera.CFrame = cf
	end)
end

-- Appelle une fonction de DecorZones (module d'un autre lot) sans jamais casser la mise en scène.
function Scene.decor(nom: string, ...: any)
	local module = script.Parent:FindFirstChild("DecorZones")
	if not module then
		return
	end
	local ok, err = pcall(function(...)
		(require(module) :: any)[nom](...)
	end, ...)
	if not ok then
		warn("DecorZones." .. nom .. " : " .. tostring(err))
	end
end

---------------------------------------------------------------------------------- Effets 3D

function Scene.bloc(s, taille: Vector3, cf: CFrame, couleur: Color3, transparence: number?, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	p.TopSurface = if neon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Transparency = taille, cf, couleur, transparence or 0
	p.Parent = s.dossier
	return p
end

local function disparait(p: Part, duree: number, style: Enum.EasingStyle, but)
	local tw = TweenService:Create(p, TweenInfo.new(duree, style, Enum.EasingDirection.Out), but)
	tw.Completed:Once(function()
		p:Destroy()
	end)
	tw:Play()
end

-- Cubes projetés en couronne : onde de choc (plate, rapide) ou poussière (ronde, lente).
function Scene.couronne(s, centre: Vector3, nombre: number, rayon: number, taille: Vector3, couleur: Color3, montee: number, duree: number, neon: boolean?)
	for i = 1, nombre do
		local a = i / nombre * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = Scene.bloc(s, taille, CFrame.lookAlong(centre + d, d), couleur, 0, neon)
		local r = rayon * (0.7 + math.random() * 0.5)
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = taille * 0.1, Transparency = 1 }):Play()
		disparait(p, duree, Enum.EasingStyle.Quint, {
			CFrame = CFrame.lookAlong(centre + d * r + Vector3.new(0, math.random() * montee, 0), d) * CFrame.Angles(math.random() * montee / 3, 0, math.random() * montee / 3),
		})
	end
end

-- Gerbe : des cubes partent dans un cône autour de `dir`.
function Scene.gerbe(s, centre: Vector3, dir: Vector3, nombre: number, portee: number, ouverture: number, taille: number, couleurs: { Color3 }, duree: number, neon: boolean?)
	for i = 1, nombre do
		local devie = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * ouverture
		local d = (dir + devie).Unit
		local k = taille * (0.6 + math.random() * 0.8)
		local p = Scene.bloc(s, Vector3.one * k, CFrame.new(centre) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), couleurs[(i - 1) % #couleurs + 1], 0, neon)
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * k * 0.15, Transparency = 1 }):Play()
		disparait(p, duree, Enum.EasingStyle.Quart, { CFrame = p.CFrame.Rotation * CFrame.Angles(4, 5, 0) + centre + d * portee * (0.5 + math.random() * 0.6) })
	end
end

-- Cercle de cubes debout, face à `repere` (axe Z) : cerceau, onde de choc aérienne.
function Scene.cercle(s, repere: CFrame, rayon: number, nombre: number, epaisseur: number, couleur: Color3): { Part }
	local cubes = {}
	local corde = 2 * rayon * math.sin(math.pi / nombre) * 1.12
	for i = 1, nombre do
		local a = i / nombre * math.pi * 2
		cubes[i] = Scene.bloc(s, Vector3.new(corde, epaisseur, epaisseur), repere * CFrame.Angles(0, 0, a) * CFrame.new(0, rayon, 0), couleur, 0, true)
	end
	return cubes
end

function Scene.eclater(cubes: { Part }, centre: Vector3, facteur: number, duree: number, couleur: Color3?)
	for _, p in cubes do
		if couleur then
			p.Color = couleur
		end
		disparait(p, duree, Enum.EasingStyle.Quint, { CFrame = p.CFrame + (p.Position - centre) * facteur, Transparency = 1, Size = p.Size * 0.4 })
	end
end

-- Bouffée de particules (textures livrées avec Roblox), lisse et légère : une seule émission.
local function bouffee(s, centre: Vector3, nombre: number, duree: number, proprietes)
	if Ui.reduit() then
		return
	end
	local ancre = Scene.bloc(s, Vector3.one, CFrame.new(centre), BLANC, 1)
	local e = Ui.nouveau("ParticleEmitter", {
		Enabled = false,
		Lifetime = NumberRange.new(duree * 0.6, duree),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 0.9,
		LightInfluence = 0,
	}, ancre)
	for k, v in proprietes do
		e[k] = v
	end
	e:Emit(nombre)
	Debris:AddItem(ancre, duree + 0.2)
end

-- Nuage de lumière qui gonfle et se dissipe.
function Scene.nuage(s, centre: Vector3, nombre: number, taille: number, couleur: Color3, duree: number, vitesse: number)
	bouffee(s, centre, nombre, duree, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(couleur),
		Size = NumberSequence.new(taille * 0.4, taille),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.4, 0.6), NumberSequenceKeypoint.new(1, 1) }),
		Speed = NumberRange.new(vitesse * 0.4, vitesse),
		Drag = 3,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	})
end

-- Étoiles qui scintillent et retombent doucement.
function Scene.etoiles(s, centre: Vector3, nombre: number, couleur: Color3, duree: number)
	bouffee(s, centre, nombre, duree, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(BLANC, couleur),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 1.3), NumberSequenceKeypoint.new(1, 0) }),
		Speed = NumberRange.new(4, 13),
		Drag = 2,
		Acceleration = Vector3.new(0, -4, 0),
		RotSpeed = NumberRange.new(-60, 60),
	})
end

---------------------------------------------------------------------------------- Écran

function Scene.voile(s, couleur: Color3, transparence: number, duree: number)
	local f = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur, BackgroundTransparency = transparence, BorderSizePixel = 0, ZIndex = 3 }, s.gui)
	local tw = TweenService:Create(f, TweenInfo.new(duree), { BackgroundTransparency = 1 })
	tw.Completed:Once(function()
		f:Destroy()
	end)
	tw:Play()
end

function Scene.gros(s, texte: string, taille: number, couleur: Color3, position: UDim2): TextLabel
	taille *= Ui.echelle()
	local t = Ui.nouveau("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.new(0.9, 0, 0, taille + 10),
		BackgroundTransparency = 1,
		Font = Enum.Font.MontserratBlack,
		Text = texte,
		TextScaled = true, -- rétrécit si le texte est trop long
		TextColor3 = couleur,
		ZIndex = 6,
	}, s.gui)
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = taille }, t)
	Ui.nouveau("UIStroke", { Thickness = math.max(2, taille / 14), Color = NOIR }, t)
	return t
end

-- Texte géant qui claque, tient, puis s'envole.
function Scene.cri(s, texte: string, taille: number, couleur: Color3, position: UDim2, duree: number)
	local t = Scene.gros(s, texte, taille, couleur, position)
	Ui.rebond(t, 2.2)
	task.delay(duree, function()
		if t.Parent then
			local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(t:FindFirstChildOfClass("UIStroke"), info, { Transparency = 1 }):Play()
			local tw = TweenService:Create(t, info, { TextTransparency = 1, Position = position - UDim2.fromScale(0, if Ui.reduit() then 0 else 0.07) })
			tw.Completed:Once(function()
				t:Destroy()
			end)
			tw:Play()
		end
	end)
	return t
end

function Scene.barres(s, hauteur: number, bas: boolean)
	for _, y in if bas then { 0, 1 } else { 0 } do
		local f = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, if s.suite then hauteur else 0), BackgroundColor3 = NOIR, BorderSizePixel = 0, ZIndex = 4 }, s.gui)
		TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(1, hauteur) }):Play()
	end
end

-- Bords assombris (ou teintés) : le regard reste au centre. Rend les quatre bords.
function Scene.vignette(s, force: number, couleur: Color3?): { Frame }
	local bords = {}
	for _, d in { { 0, 0, 1, 0.42, 90 }, { 0, 0.58, 1, 0.42, 270 }, { 0, 0, 0.32, 1, 0 }, { 0.68, 0, 0.32, 1, 180 } } do
		local f = Ui.nouveau("Frame", { Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), BackgroundColor3 = couleur or NOIR, BorderSizePixel = 0, ZIndex = 1 }, s.gui)
		Ui.nouveau("UIGradient", { Rotation = d[5], Transparency = NumberSequence.new(1 - force, 1) }, f)
		table.insert(bords, f)
	end
	return bords
end

function Scene.lignesDeVitesse(s): (number, number, Color3?) -> ()
	local cadre = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, s.gui)
	local lignes = {}
	for i = 1, 18 do
		lignes[i] = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = BLANC }, cadre)
	end
	-- les traits fuient du centre vers les bords ; intensite de 0 à 1
	return function(intensite: number, t: number, couleur: Color3?)
		cadre.Visible = intensite > 0.02 and not Ui.reduit()
		if not cadre.Visible then
			return
		end
		local taille = cadre.AbsoluteSize
		for i, l in lignes do
			local x = (t * (1.5 + i % 4 * 0.35) + i * 0.37) % 1
			local a = i * 2.39996 -- angle d'or : réparti sans motif
			local dir = Vector2.new(math.cos(a), math.sin(a))
			local r = 0.38 + 0.34 * x
			l.Position = UDim2.fromScale(0.5 + dir.X * r, 0.5 + dir.Y * r)
			l.Size = UDim2.fromOffset(30 + 110 * x, 2 + i % 3)
			l.Rotation = math.deg(math.atan2(dir.Y * taille.Y, dir.X * taille.X))
			l.BackgroundTransparency = 1 - intensite * 0.65 * math.sin(x * math.pi)
			l.BackgroundColor3 = couleur or BLANC
		end
	end
end

---------------------------------------------------------------------------------- Passer

function Scene.demanderPassage()
	local e = ReplicatedStorage:FindFirstChild("PasserVol") :: RemoteEvent?
	if e then
		e:FireServer()
	end
end

-- Un toucher n'importe où, le bouton, Espace ou X : passer (pas avant 0,6 s).
function Scene.boutonPasser(s, action: () -> ())
	local arme = os.clock() + 0.6
	local function demande()
		if os.clock() > arme then
			action()
		end
	end
	local zone = Ui.nouveau("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Selectable = false }, s.gui)
	zone.Activated:Connect(demande)
	local bouton = Ui.nouveau("TextButton", { Name = "Passer", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.97, 0, 0.9, 0), Size = UDim2.fromOffset(130, 44), BackgroundColor3 = Color3.fromRGB(40, 42, 55), BackgroundTransparency = 0.25, Font = Enum.Font.MontserratBlack, Text = "PASSER ▶▶", TextSize = 18, TextColor3 = BLANC, ZIndex = 6 }, s.gui)
	Ui.contour(bouton, 3)
	bouton.Activated:Connect(demande)
	local contexte = Ui.nouveau("InputContext", { Name = "Passer" }, s.gui)
	local entree = Ui.nouveau("InputAction", { Name = "Passer" }, contexte)
	for _, touche in { Enum.KeyCode.Space, Enum.KeyCode.ButtonX } do
		Ui.nouveau("InputBinding", { KeyCode = touche }, entree)
	end
	entree.Pressed:Connect(demande)
	return { zone, bouton, contexte }
end

return Scene
