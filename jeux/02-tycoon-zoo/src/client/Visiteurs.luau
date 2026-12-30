--[[
	Rôle    : visiteurs des zoos (cosmétique, côté client) : ils arrivent par la rue, passent la porte,
	          s'arrêtent devant les animaux, réagissent et repartent. Leur nombre suit l'affiche du
	          propriétaire (Economie.visiteurs, attribut Affiche). Le revenu, lui, est au serveur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Economie = require(Shared.Economie)
local Monde = require(Shared.Monde)
local Ui = require(script.Parent.Ui)

local V = Vector3.new
local rgb = Color3.fromRGB

local PORTEE = 230 -- studs entre la caméra et le milieu du zoo : au-delà, personne
local CHEZ_LES_AUTRES = 6 -- visiteurs au plus dans le zoo d'un voisin
local VITESSE = 8
-- Repères locaux au terrain (mêmes mesures que server/Zoo et shared/Monde).
local RUE, PORTE, DEVANT = -19, 4, 70 -- z du trottoir, de l'intérieur de la porte, de la clôture des enclos
local ALLEE = 3.4 -- demi-largeur où l'on marche dans l'allée
local SOL = 0.3

local PEAUX = { rgb(255, 219, 172), rgb(241, 194, 125), rgb(198, 134, 66), rgb(141, 85, 36), rgb(92, 58, 34) }
local CHEVEUX = { rgb(44, 34, 30), rgb(96, 56, 28), rgb(226, 176, 72), rgb(190, 74, 32), rgb(214, 214, 222) }
local HABITS = { rgb(230, 50, 60), rgb(46, 140, 240), rgb(255, 196, 40), rgb(70, 200, 80), rgb(160, 80, 230), rgb(255, 120, 180), rgb(250, 250, 250), rgb(255, 130, 40) }
local BAS = { rgb(44, 60, 110), rgb(60, 60, 72), rgb(130, 90, 56), rgb(30, 110, 110) }

local dossier = Instance.new("Folder")
dossier.Name = "Visiteurs"
dossier.Parent = workspace

local function un(liste: { any }): any
	return liste[math.random(#liste)]
end

local function entre(a: number, b: number): number
	return a + math.random() * (b - a)
end

-- Un bonhomme en blocs, les pieds en (0, 0, 0), le regard vers -Z. membre : « G » ou « D » pour les bras et jambes.
local function bonhomme()
	local k = if math.random() < 0.3 then 0.72 else entre(0.95, 1.1) -- un enfant sur trois
	local peau, cheveux, haut, pantalon = un(PEAUX), un(CHEVEUX), un(HABITS), un(BAS)
	local v = { parts = {}, rels = {}, roles = {}, k = k }
	local function bloc(role: string, taille: Vector3, position: Vector3, couleur: Color3): Part
		local p = Ui.nouveau("Part", {
			Name = role, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = role == "Corps",
			Size = taille * k, Color = couleur, Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(0, -50, 0),
		}, dossier)
		table.insert(v.parts, p)
		table.insert(v.rels, CFrame.new(position * k))
		table.insert(v.roles, role)
		return p
	end
	bloc("JambeG", V(0.75, 1.5, 0.8), V(-0.42, 0.75, 0), pantalon)
	bloc("JambeD", V(0.75, 1.5, 0.8), V(0.42, 0.75, 0), pantalon)
	bloc("Corps", V(1.7, 1.7, 1), V(0, 2.35, 0), haut)
	bloc("BrasG", V(0.6, 1.6, 0.7), V(-1.16, 2.35, 0), haut)
	bloc("BrasD", V(0.6, 1.6, 0.7), V(1.16, 2.35, 0), haut)
	v.tete = bloc("Tete", V(1.5, 1.4, 1.4), V(0, 3.9, 0), peau)
	bloc("Tete", V(1.66, 0.45, 1.56), V(0, 4.55, 0.02), cheveux)
	bloc("Tete", V(1.66, 0.9, 0.35), V(0, 4.1, 0.66), cheveux)
	for _, x in { -0.34, 0.34 } do
		bloc("Tete", V(0.2, 0.36, 0.06), V(x, 3.95, -0.71), Ui.NOIR)
	end
	bloc("Tete", V(0.5, 0.12, 0.06), V(0, 3.5, -0.71), rgb(150, 50, 50))
	local objet = math.random(4)
	if objet == 1 then -- casquette
		local c = un(HABITS)
		bloc("Tete", V(1.74, 0.5, 1.66), V(0, 4.62, 0), c)
		bloc("Tete", V(1.5, 0.16, 0.7), V(0, 4.45, -1.05), c)
	elseif objet == 2 then -- sac à dos
		bloc("Corps", V(1.3, 1.3, 0.55), V(0, 2.45, 0.76), un(HABITS))
	elseif objet == 3 then -- ballon
		bloc("Ballon", V(0.08, 2.6, 0.08), V(1.2, 4.1, 0), rgb(240, 240, 240))
		bloc("Ballon", V(1.4, 1.5, 1.4), V(1.2, 6.1, 0), un(HABITS))
	end
	return v
end

local visiteurs = {} -- { zoo, o = origine, pos, dir, etapes, attente, fin, phase, … }

local function retirer(i: number)
	for _, p in visiteurs[i].parts do
		p:Destroy()
	end
	visiteurs[i] = visiteurs[#visiteurs]
	visiteurs[#visiteurs] = nil
end

local function animauxDe(zoo: Instance?): { Model }
	local liste = {}
	if zoo then
		for _, m in zoo:GetChildren() do
			if CollectionService:HasTag(m, "Animal") and (m :: Model).PrimaryPart then
				table.insert(liste, m)
			end
		end
	end
	return liste
end

-- Ajoute le trajet jusqu'à un point : toujours par l'allée, pour ne traverser ni clôture ni panneau.
local function aller(v, depuis: Vector3, but: Vector3, voir: Model?): Vector3
	local x = v.couloir
	for _, p in { V(x, 0, depuis.Z), V(x, 0, but.Z), but } do
		table.insert(v.etapes, { p = v.o + p + V(0, SOL, 0) })
	end
	v.etapes[#v.etapes].voir = voir
	return but
end

local function venir(i: number, zoo: Instance, betes: { Model })
	local v: any = bonhomme()
	v.i, v.o, v.etapes, v.phase = i, Monde.origine(i), {}, math.random() * 6
	v.vitesse = VITESSE * entre(0.85, 1.15)
	v.couloir = entre(-ALLEE, ALLEE)
	local rue = RUE + entre(-1, 1)
	local ici = V(un({ -1, 1 }) * 43, 0, rue)
	v.pos, v.dir = v.o + ici + V(0, SOL, 0), Vector3.zAxis
	ici = aller(v, V(v.couloir, 0, rue), V(v.couloir, 0, PORTE))
	for _ = 1, math.random(2, 4) do
		local bete = un(betes)
		local p = bete.PrimaryPart.Position - v.o
		local cote = if p.X < 0 then -1 else 1
		-- devant la clôture, ou le long de l'allée
		local but = if math.random() < 0.5 then V(cote * entre(9, 36), 0, DEVANT + entre(-0.6, 0.4)) else V(cote * ALLEE, 0, math.clamp(p.Z + entre(-8, 8), 78, 146))
		ici = aller(v, ici, but, bete)
	end
	ici = aller(v, ici, V(v.couloir, 0, rue))
	table.insert(v.etapes, { p = v.o + V(un({ -1, 1 }) * 43, SOL, rue) })
	table.insert(visiteurs, v)
end

local function coeur(v)
	local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromScale(1.8, 1.8), StudsOffsetWorldSpace = V(0, 1.6, 0), MaxDistance = 90, LightInfluence = 0 }, v.tete)
	local t = Ui.nouveau("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = un({ "❤️", "😍", "📸", "⭐" }), TextScaled = true }, gui)
	TweenService:Create(gui, TweenInfo.new(1.3), { StudsOffsetWorldSpace = V(0, 3.4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	Debris:AddItem(gui, 1.4)
end

------------------------------------------------------------------------------------ Affluence

local function surveiller()
	local oeil = workspace.CurrentCamera.CFrame.Position
	local proprietaires = {}
	for _, p in Players:GetPlayers() do
		proprietaires[p:GetAttribute("Terrain") or 0] = p
	end
	for i = 1, 4 do
		local presents = 0
		for _, v in visiteurs do
			presents += if v.i == i then 1 else 0
		end
		local loin = (Monde.origine(i) + V(0, 0, 50) - oeil).Magnitude > PORTEE
		local p = proprietaires[i]
		if loin or not p then
			for k = #visiteurs, 1, -1 do
				if visiteurs[k].i == i then
					retirer(k)
				end
			end
			continue
		end
		local zoo = workspace:FindFirstChild("Zoo" .. i)
		local betes = animauxDe(zoo)
		local voulus = Economie.visiteurs(p:GetAttribute("Affiche") or 0, #betes)
		if p ~= Ui.joueur then
			voulus = math.min(voulus, CHEZ_LES_AUTRES)
		end
		if presents < voulus then
			venir(i, zoo :: Instance, betes) -- un à la fois : ils arrivent en file, pas en bloc
		end
	end
end

task.spawn(function()
	while true do
		task.wait(entre(0.5, 1.1))
		surveiller()
	end
end)

------------------------------------------------------------------------------------- Mouvement

-- Rend vrai si le visiteur marche ; retire l'étape atteinte.
local function avancer(v, dt: number): boolean
	local etape = v.etapes[1]
	if v.attente then
		v.attente -= dt
		local bete = etape.voir
		if bete and bete.Parent and bete.PrimaryPart then
			local vers = (bete.PrimaryPart.Position - v.pos) * V(1, 0, 1)
			if vers.Magnitude > 0.5 then
				v.dir = v.dir:Lerp(vers.Unit, math.min(1, dt * 5))
			end
		end
		if v.attente <= 0 then
			v.attente = nil
			table.remove(v.etapes, 1)
		end
		return false
	end
	local vers = etape.p - v.pos
	local pas = v.vitesse * dt
	if vers.Magnitude <= pas then
		v.pos = etape.p
		if etape.voir then
			v.attente = entre(3, 7)
			v.joie = math.random() < 0.5
			if not Ui.reduit() then
				task.delay(entre(0.4, 1.5), function()
					if v.tete.Parent then
						coeur(v)
					end
				end)
			end
		else
			table.remove(v.etapes, 1)
		end
		return true
	end
	v.pos += vers.Unit * pas
	v.dir = v.dir:Lerp(vers.Unit, math.min(1, dt * 7))
	v.phase += dt * v.vitesse * 1.25 / v.k
	return true
end

local parts, poses = {}, {}
RunService.RenderStepped:Connect(function(dt)
	table.clear(parts)
	table.clear(poses)
	local t = os.clock()
	local calme = Ui.reduit()
	for i = #visiteurs, 1, -1 do
		local v = visiteurs[i]
		if not v.etapes[1] then
			retirer(i)
			continue
		end
		local marche = avancer(v, dt)
		local pas = if marche and not calme then math.sin(v.phase) * 0.65 else 0
		local saut = if marche then math.abs(math.cos(v.phase)) * 0.12 elseif v.joie then math.abs(math.sin(t * 7 + v.phase)) * 0.6 else 0
		local leve = if not marche and v.joie and not calme then 2.7 + math.sin(t * 14) * 0.15 else nil -- les bras en l'air
		local corps = CFrame.lookAlong(v.pos + V(0, if calme then 0 else saut, 0), if v.dir.Magnitude > 0.01 then v.dir else Vector3.zAxis)
		for k, role in v.roles do
			local rel = v.rels[k]
			local angle = if role == "JambeG" then pas elseif role == "JambeD" then -pas
				elseif role == "BrasG" then leve or -pas elseif role == "BrasD" then leve or pas else nil
			if angle then -- tourne autour de la hanche ou de l'épaule
				local pivot = CFrame.new(rel.X, (if role:sub(1, 1) == "J" then 1.5 else 3) * v.k, 0)
				rel = pivot * CFrame.Angles(angle, 0, 0) * pivot:ToObjectSpace(rel)
			end
			table.insert(parts, v.parts[k])
			table.insert(poses, corps * rel)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

return {}
