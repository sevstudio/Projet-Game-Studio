--[[
	Rôle    : coin haltère. L'haltère de chaque zoo flotte au-dessus de sa zone ; quand le propriétaire
	          s'entraîne (attribut Entraine), il la soulève en rythme avec le serveur : « +XP » au
	          sommet, fête à chaque niveau. Barre d'xp et bouton ARRÊTER : Hud. Aucun ID d'animation.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local Format = require(ReplicatedStorage.Shared:WaitForChild("Format"))
local Progression = require(ReplicatedStorage.Shared:WaitForChild("Progression"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Poses = require(script.Parent:WaitForChild("Poses"))
local Modeles = require(script.Parent:WaitForChild("Modeles"))

local joueur = Ui.joueur
local rgb, V = Color3.fromRGB, Vector3.new
local OR, CYAN, VIOLET = rgb(255, 214, 60), rgb(110, 232, 255), rgb(196, 80, 255)

local dossier = Instance.new("Folder")
dossier.Name = "HalteresLocaux"
dossier.Parent = workspace
local plateau = { dossier = dossier } -- ce que Scene.gerbe attend d'une session

------------------------------------------------------------------------- Les haltères

-- halteres[repère PlaceHaltere] = { modele, pieces = { [BasePart] = CFrame depuis la barre }, rayon, cf }
local halteres: { [Instance]: any } = {}

local function creer(numero: number)
	local modele = Instance.new("Model")
	modele.Name = "HaltereLocal"
	local h = { modele = modele, pieces = {}, rayon = 1, cf = nil } -- rayon : de la barre au bas des disques
	local function ajouter(p: BasePart, rel: CFrame)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = modele
		h.pieces[p] = rel
		h.rayon = math.max(h.rayon, p.Size.Y / 2 - rel.Y)
	end
	local morceaux = Modeles.haltere(numero)
	if morceaux then
		for _, m in morceaux do
			ajouter(m.piece, m.cf)
		end
	else -- repli : une barre et des disques, plus gros et d'une autre couleur à chaque rang
		local teinte = Color3.fromHSV((numero * 0.137) % 1, 0.75, 0.95)
		local grand = 2.4 + math.min(numero, 60) * 0.025
		local function bloc(taille: Vector3, x: number, couleur: Color3)
			local p = Instance.new("Part")
			p.Size, p.Color, p.Material, p.TopSurface = taille, couleur, Enum.Material.Plastic, Enum.SurfaceType.Studs
			ajouter(p, CFrame.new(x, 0, 0))
		end
		bloc(V(7, 0.36, 0.36), 0, rgb(200, 205, 220))
		for _, c in { -1, 1 } do
			for _, d in { { 1.9, 0.7, grand, teinte }, { 2.6, 0.6, grand * 0.8, teinte:Lerp(Color3.new(1, 1, 1), 0.25) }, { 3.2, 0.4, grand * 0.5, OR } } do
				bloc(V(d[2], d[3], d[3] * 0.66), c * d[1], d[4])
				bloc(V(d[2], d[3] * 0.66, d[3]), c * d[1], d[4])
			end
		end
	end
	modele.Parent = dossier
	return h
end

local function poser(h, cf: CFrame)
	if h.cf ~= cf then
		h.cf = cf
		for p, rel in h.pieces do
			p.CFrame = cf * rel
		end
	end
end

local function exposer(place: Instance)
	if place:IsA("BasePart") and place:IsDescendantOf(workspace) and not halteres[place] then
		halteres[place] = creer(place:GetAttribute("Haltere") or 1)
	end
end
CollectionService:GetInstanceAddedSignal("PlaceHaltere"):Connect(function(place)
	task.defer(exposer, place)
end)
CollectionService:GetInstanceRemovedSignal("PlaceHaltere"):Connect(function(place)
	if halteres[place] then
		halteres[place].modele:Destroy()
		halteres[place] = nil
	end
end)
for _, place in CollectionService:GetTagged("PlaceHaltere") do
	task.defer(exposer, place)
end

------------------------------------------------------------------------- Les athlètes

-- actifs[joueur] = { personnage, humain, racine, joints, droite, gauche, paume }
local actifs: { [Player]: any } = {}

local function arreter(player: Player)
	local a = actifs[player]
	if a then
		actifs[player] = nil
		Poses.appliquer(a.joints, {}) -- l'Animator reprend la main à l'image suivante
	end
end
Players.PlayerRemoving:Connect(arreter)

local function commencer(player: Player, personnage: Model, humain: Humanoid)
	local racine = personnage:FindFirstChild("HumanoidRootPart")
	local r15 = personnage:FindFirstChild("RightHand")
	local droite = r15 or personnage:FindFirstChild("Right Arm")
	local gauche = personnage:FindFirstChild(if r15 then "LeftHand" else "Left Arm")
	if racine and droite and gauche then
		actifs[player] = {
			personnage = personnage, humain = humain, racine = racine, joints = Poses.joints(personnage),
			droite = droite, gauche = gauche, paume = CFrame.new(0, if r15 then -0.1 else -1, 0),
		}
	end
end

-- Avancement dans le geste, et nombre de levées finies. La barre arrive en haut à la seconde où le
-- serveur donne l'xp : la première levée part du sol, les suivantes bouclent.
local function geste(player: Player): (number, number)
	local t, debut = workspace:GetServerTimeNow(), player:GetAttribute("EntraineDebut") or 0
	-- pendant le ×2 le geste va deux fois plus vite (2 s = un nombre entier de levées : pas de saut ensuite)
	local fin = player:GetAttribute("X2Fin") or 0
	local bonus = if fin > debut then math.clamp(t - (fin - Reglages.X2_DUREE), 0, Reglages.X2_DUREE) else 0
	local levees = math.max(0, t - debut + bonus) / Reglages.DUREE_LEVEE
	local haut = Poses.LEVEE_HAUT
	return if levees < 1 then levees * haut else (levees - 1 + haut) % 1, math.floor(levees)
end

local BRAS = { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "Right Shoulder", "Left Shoulder" }

-- Après l'Animator : notre pose remplace la sienne.
RunService.PreSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local personnage = player.Character
		local humain = personnage and personnage:FindFirstChildOfClass("Humanoid")
		local veut = player:GetAttribute("Entraine") and humain and humain.Health > 0
		local a = actifs[player]
		if a and (not veut or a.personnage ~= personnage) then
			arreter(player)
			a = nil
		end
		if veut and not a then
			commencer(player, personnage :: Model, humain)
			a = actifs[player]
		end
		if not a then
			continue
		end
		local k = geste(player)
		local pose = Poses.levee(if Ui.reduit() then Poses.LEVEE_HAUT else k)
		if (a.racine.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude > 2 then
			-- il s'en va avec la barre : les jambes marchent, seuls les bras portent
			local bras = {}
			for _, nom in BRAS do
				bras[nom] = a.joints[nom]
			end
			Poses.appliquer(bras, pose)
			continue
		end
		Poses.appliquer(a.joints, pose)
		if a.joints.Root and a.joints.RightHip then
			-- les jambes plient : le bassin descend et recule, les pieds restent au sol
			local cuisse, tibia = math.rad(pose.RightHip[1]), math.rad(pose.RightHip[1] + pose.RightKnee[1])
			local segment = a.humain.HipHeight / 2
			a.joints.Root.Transform = CFrame.new(0, -segment * (2 - math.cos(cuisse) - math.cos(tibia)), segment * (math.sin(cuisse) + math.sin(tibia)))
		end
	end
end)

-- Après la physique : la barre suit les mains, ou flotte en tournant doucement.
RunService.PreRender:Connect(function()
	local t = if Ui.reduit() then 0 else os.clock()
	for place, h in halteres do
		local cf = (place :: BasePart).CFrame * CFrame.new(0, math.sin(t * 2) * 0.45, 0) * CFrame.Angles(0, t * 0.9, math.sin(t * 1.3) * 0.08)
		for player, a in actifs do
			if player:GetAttribute("Terrain") == place:GetAttribute("Terrain") and a.racine.Parent then
				local d, g = (a.droite.CFrame * a.paume).Position, (a.gauche.CFrame * a.paume).Position
				local sol = a.racine.Position.Y - a.humain.HipHeight - a.racine.Size.Y / 2
				local milieu = (d + g) / 2
				milieu = V(milieu.X, math.max(milieu.Y, sol + h.rayon), milieu.Z) -- les disques touchent le sol
				if (d - g).Magnitude > 0.1 then
					cf = CFrame.fromMatrix(milieu, (d - g).Unit, Vector3.yAxis)
				end
			end
		end
		poser(h, cf)
	end
end)

------------------------------------------------------------------- Retours du joueur local

-- « +120 XP » qui jaillit de la barre et monte.
local function gagner(r: BasePart)
	local calme = Ui.reduit()
	local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromOffset(240, 46), AlwaysOnTop = true, Adornee = r, StudsOffsetWorldSpace = V(if calme then 0 else math.random(-22, 22) / 10, 4.6, 0) }, joueur.PlayerGui)
	local double = workspace:GetServerTimeNow() <= (joueur:GetAttribute("X2Fin") or 0)
	local t = Ui.texte(gui, "+" .. Format.nombre(joueur:GetAttribute("ForceGain") or 1) .. " XP", if double then 44 else 36, if double then VIOLET else CYAN)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Size = UDim2.fromScale(1, 1)
	Debris:AddItem(gui, 0.95)
	Ui.son("HALTERE", 0.9, 0.4, 0.95 + math.random() * 0.1)
	if calme then
		return
	end
	Ui.rebond(t, 0.3)
	t.Rotation = math.random(-8, 8)
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + V(0, 3.4, 0) }):Play()
	TweenService:Create(t, info, { TextTransparency = 1 }):Play()
	TweenService:Create(t:FindFirstChildOfClass("UIStroke"), info, { Transparency = 1 }):Play()
	Scene.gerbe(plateau, r.Position + V(0, 3.4, 0), Vector3.yAxis, 5, 4.5, 1.1, 0.38, { CYAN, OR }, 0.5, true)
end

local levees = 0
RunService.Heartbeat:Connect(function()
	local a = actifs[joueur]
	if not a then
		levees = 0
		return
	end
	local _, faites = geste(joueur)
	if faites > levees then
		gagner(a.racine)
	end
	levees = faites
end)

-- Niveau gagné : un seul cri à la fois, remplacé si les niveaux s'enchaînent.
local cri: Frame? = nil
local function feter(niveau: number)
	if cri then
		cri:Destroy()
	end
	local e = Ui.echelle()
	local cadre = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.3, 45 * e), Size = UDim2.new(0.8, 0, 0, 110 * e), BackgroundTransparency = 1, ZIndex = 9 }, Ui.gui)
	cri = cadre
	for i, ligne in { { "NIVEAU SUPÉRIEUR !", 46, OR }, { "FORCE " .. Format.entier(Progression.force(niveau)), 34, Color3.new(1, 1, 1) } } do
		local t = Ui.texte(cadre, ligne[1] :: string, ligne[2] :: number, ligne[3] :: Color3)
		t.AutomaticSize = Enum.AutomaticSize.None
		t.Position = UDim2.fromOffset(0, (i - 1) * 56 * e)
		t.Size = UDim2.new(1, 0, 0, 50 * e)
		t.TextScaled = true
		Ui.nouveau("UITextSizeConstraint", { MaxTextSize = ligne[2] * e }, t)
	end
	Ui.rebond(cadre, 2)
	task.delay(1.3, function()
		cadre:Destroy()
		if cri == cadre then
			cri = nil
		end
	end)
	Ui.son("REUSSITE", 2, 0.45)
	local a = actifs[joueur]
	if a and not Ui.reduit() then
		local p = a.racine.Position
		Scene.couronne(plateau, p - V(0, 2.6, 0), 14, 8, V(1.4, 0.4, 0.7), OR, 0.4, 0.5, true)
		Scene.gerbe(plateau, p, Vector3.yAxis, 16, 9, 0.6, 0.6, { OR, CYAN, Color3.new(1, 1, 1) }, 0.8, true)
	end
end

local force = joueur:GetAttribute("Force")
joueur:GetAttributeChangedSignal("Force"):Connect(function()
	local nouvelle = joueur:GetAttribute("Force")
	if force and nouvelle > force and joueur:GetAttribute("Entraine") then
		feter(nouvelle)
	end
	force = nouvelle
end)

------------------------------------------------------------------------- Le rond « ×2 »

local rond = Ui.bouton(Ui.gui, "×2", VIOLET, function()
	Ui.envoyer("x2")
end, true)
rond.AnchorPoint = Vector2.new(0.5, 1)
rond.Size = UDim2.fromOffset(104, 104)
rond.TextSize = 52
rond.Visible = false
for _, o in rond:GetChildren() do -- un vrai rond : sans le dégradé ni le reflet droit du bouton
	if o:IsA("UICorner") then
		o.CornerRadius = UDim.new(1, 0)
	elseif o:IsA("Frame") or o:IsA("UIGradient") then
		o:Destroy()
	end
end

-- Effet brillant : bille dégradée, liseré blanc, reflets, halo qui s'étend et doigt qui tapote.
local BLANC = Color3.new(1, 1, 1)
rond.BackgroundColor3 = BLANC
Ui.nouveau("UIGradient", { Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(240, 160, 255)),
	ColorSequenceKeypoint.new(0.45, VIOLET),
	ColorSequenceKeypoint.new(1, rgb(108, 24, 190)),
}) }, rond)
Ui.reflet(rond, UDim2.fromScale(0.16, 0.06), UDim2.fromScale(0.68, 0.34), 90, 0.85)
Ui.reflet(rond, UDim2.fromScale(0.32, 0.82), UDim2.fromScale(0.36, 0.1), -90, 0.5)

local function cercle(nom: string, marge: number, epaisseur: number): UIStroke
	local f = Ui.nouveau("Frame", { Name = nom, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, marge, 1, marge) }, rond)
	Ui.coin(f, 200)
	return Ui.contour(f, epaisseur, BLANC)
end
cercle("Lisere", -10, 3).Transparency = 0.35
local halo = cercle("Halo", 0, 5)

local doigt = Ui.nouveau("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.63, 0.63), Text = "👆", TextScaled = true, Rotation = -28, ZIndex = 8 }, rond)

local reste = Ui.texte(Ui.gui, "", 28, VIOLET)
reste.AnchorPoint = Vector2.new(0.5, 1)

RunService.Heartbeat:Connect(function()
	local t = workspace:GetServerTimeNow()
	local entraine = joueur:GetAttribute("Entraine") == true
	local offre = entraine and t < (joueur:GetAttribute("X2Offre") or 0)
	local fin = (joueur:GetAttribute("X2Fin") or 0) - t
	if offre and not rond.Visible then
		local cote = 104 * math.max(0.65, Ui.echelle())
		rond.Size, rond.TextSize = UDim2.fromOffset(cote, cote), cote / 2
		Ui.rebond(rond, 0.3)
		Ui.son("REUSSITE", 1, 0.3)
	end
	rond.Visible = offre
	if offre then
		-- mouvements coupés si le joueur a demandé moins d'animations
		local a = if Ui.reduit() then 0 else os.clock()
		local tape = math.abs(math.sin(a * 5))
		doigt.Position = UDim2.new(0.56, tape * 9, 0.55, tape * 12)
		local onde = a % 1
		halo.Parent.Size = UDim2.new(1, onde * 34, 1, onde * 34)
		halo.Transparency = onde
	end
	reste.Visible = entraine and fin > 0 and not offre
	if reste.Visible then
		reste.Text = "XP ×2 : " .. math.ceil(fin) .. " s"
	end
	rond.Position = UDim2.new(0.5, 150, 1, -Ui.bas - 80) -- à côté du joueur, au-dessus du bandeau du tutoriel
	reste.Position = UDim2.new(0.5, 150, 1, -Ui.bas - 90) -- même place que le rond, jamais en même temps que lui
end)
