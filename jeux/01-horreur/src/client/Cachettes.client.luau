--!strict
--[[
	Rôle    : ce que voit le joueur caché dans une armoire (attribut « Cache » du Player, posé par Cachettes.server) :
	          la pièce à travers les lattes, une barre d'air, « Sortir » (E, X à la manette, ou le bouton). Les
	          dernières secondes, la vue s'assombrit et le cœur bat. Les portes tremblent quand le monstre ouvre :
	          c'est le moment de choisir. Pour tout le monde, l'armoire visée tremble et grince.
	          Ne décide rien : « Sortir » est une demande (SortirCachette).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local R = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cachettes"))
local E = require(script.Parent:WaitForChild("Interface"):WaitForChild("ElementsInterface"))
local Lecteur = require(script.Parent:WaitForChild("Audio"):WaitForChild("Lecteur")) :: any

local joueur = Players.LocalPlayer
local sortirCachette = ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("SortirCachette") :: RemoteEvent

local LATTES = 9
local REGARD = math.rad(28) -- on peut tourner un peu les yeux
local BOIS = Color3.fromRGB(16, 9, 8)

-- ===== Écran : lattes, air, bouton =====
local ecran = Instance.new("ScreenGui")
ecran.Name = "Cachette"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 4 -- sous le HUD
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Enabled = false

local bois = Instance.new("Frame")
bois.Name = "Lattes"
bois.AnchorPoint = Vector2.new(0.5, 0.5)
bois.Position = UDim2.fromScale(0.5, 0.5)
bois.Size = UDim2.fromScale(1.06, 1.06) -- déborde : le tremblement ne découvre pas les bords
bois.BackgroundTransparency = 1
bois.Parent = ecran
local function planche(position: UDim2, taille: UDim2, transparence: number)
	local p = Instance.new("Frame")
	p.Position, p.Size = position, taille
	p.BackgroundColor3 = BOIS
	p.BackgroundTransparency = transparence
	p.BorderSizePixel = 0
	p.Parent = bois
	return p
end
for i = 0, LATTES do
	planche(UDim2.fromScale(0, (i - 0.22) / LATTES), UDim2.fromScale(1, 0.44 / LATTES), 0.04)
end
planche(UDim2.fromScale(0, 0), UDim2.fromScale(0.13, 1), 0)
planche(UDim2.fromScale(0.87, 0), UDim2.fromScale(0.13, 1), 0)
local ombre = planche(UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 1)
ombre.BackgroundColor3 = E.NOIR

local bas = Instance.new("ScreenGui") -- à part : lui respecte l'encoche
bas.Name = "CachetteSortie"
bas.ResetOnSpawn = false
bas.DisplayOrder = 6
bas.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
bas.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
bas.Enabled = false
local panneau = Instance.new("Frame")
panneau.Name = "Air"
panneau.AnchorPoint = Vector2.new(0.5, 1)
panneau.Position = UDim2.new(0.5, 0, 1, -18)
panneau.Size = UDim2.fromOffset(300, 118)
panneau.BackgroundTransparency = 1
panneau.Parent = bas
E.adapter(panneau, 640, 340)
local texteAir = E.texteCentre(panneau, "Texte", 0.15, 0.22, E.POLICE_FORTE, 13, 22)
texteAir.Text = "Retiens ton souffle"
local rail, remplir = E.barre(panneau, "Souffle", UDim2.new(0.08, 0, 0, 36), UDim2.new(0.84, 0, 0, 6), E.CRAIE)
local plein = rail:FindFirstChild("Plein") :: Frame
local sortir = E.bouton(panneau, "Sortir", "Sortir", UDim2.new(0.5, 0, 0, 82), UDim2.fromOffset(190, 52), "principal")
sortir.Activated:Connect(function()
	sortirCachette:FireServer()
end)

local interfaceJoueur = joueur:WaitForChild("PlayerGui")
ecran.Parent = interfaceJoueur
bas.Parent = interfaceJoueur

-- ===== Armoires qui tremblent (pour tous) =====
local tremblantes: { [Model]: CFrame } = {}
local function suivreArmoire(modele: Instance)
	if modele.Name ~= R.NOM_MODELE or not modele:IsA("Model") then
		return
	end
	modele:GetAttributeChangedSignal(R.ATTRIBUT_SECOUE):Connect(function()
		if modele:GetAttribute(R.ATTRIBUT_SECOUE) == true then
			tremblantes[modele] = modele:GetPivot()
			local piece = modele:FindFirstChildWhichIsA("BasePart", true)
			local son = piece and Lecteur.creer("ARMOIRE_PORTE", Lecteur.Effets, piece, { Volume = 1, RollOffMaxDistance = 90, PlaybackSpeed = 1.3 })
			if son then
				son:Play()
				task.delay(R.DUREE_FOUILLE, son.Destroy, son)
			end
		elseif tremblantes[modele] then
			modele:PivotTo(tremblantes[modele])
			tremblantes[modele] = nil
		end
	end)
end
local mobilier = workspace:WaitForChild("Mobilier")
mobilier.DescendantAdded:Connect(suivreArmoire)
for _, objet in mobilier:GetDescendants() do
	suivreArmoire(objet)
end

local function armoireDe(yeux: Vector3): Model?
	for modele in tremblantes do
		if (modele:GetPivot().Position - yeux).Magnitude < 9 then
			return modele
		end
	end
	return nil
end

-- ===== Dedans =====
local coeur: Sound? = nil
local function battre(actif: boolean)
	if actif and not coeur then
		coeur = Lecteur.creer("COEUR", Lecteur.Effets, SoundService, { Looped = true, Volume = 0.9 })
		if coeur then
			coeur:Play()
		end
	elseif not actif and coeur then
		coeur:Destroy()
		coeur = nil
	end
end

local regard = Vector2.zero
local entree = 0 -- quand la porte s'est refermée : on part du noir
local function majRegard()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		return -- le stick est suivi par InputChanged, plus bas
	end
	local vue = workspace.CurrentCamera.ViewportSize
	local souris = UserInputService:GetMouseLocation()
	regard = Vector2.new(math.clamp(souris.X / vue.X * 2 - 1, -1, 1), math.clamp(souris.Y / vue.Y * 2 - 1, -1, 1))
end
UserInputService.InputChanged:Connect(function(entree)
	if entree.KeyCode == Enum.KeyCode.Thumbstick2 then
		regard = Vector2.new(entree.Position.X, -entree.Position.Y)
	end
end)

RunService:BindToRenderStep("Cachette", Enum.RenderPriority.Camera.Value + 2, function()
	local t = os.clock()
	local calme = GuiService.ReducedMotionEnabled or joueur:GetAttribute("FlashsReduits") == true
	for modele, origine in tremblantes do
		if modele.Parent and not calme then
			modele:PivotTo(origine * CFrame.Angles(0, math.rad(1.2) * math.sin(t * 38), math.rad(0.8) * math.sin(t * 31)))
		end
	end
	local yeux = joueur:GetAttribute(R.ATTRIBUT)
	local fin = workspace:GetAttribute("CinematiqueFin")
	if typeof(yeux) ~= "CFrame" or (type(fin) == "number" and workspace:GetServerTimeNow() < fin) then
		return -- dehors, ou une cinématique a la caméra
	end
	majRegard()
	local secoue = armoireDe(yeux.Position) ~= nil
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = yeux * CFrame.Angles(0, -regard.X * REGARD, 0) * CFrame.Angles(-regard.Y * REGARD * 0.6, 0, 0)
	bois.Position = UDim2.new(0.5, if secoue and not calme then math.sin(t * 40) * 7 else 0, 0.5, if calme then 0 else math.sin(t * 1.6) * 5)

	local reste = (joueur:GetAttribute(R.ATTRIBUT_FIN) :: number? or 0) - workspace:GetServerTimeNow()
	remplir(reste / R.DUREE_MAX)
	local manque = math.clamp(1 - reste / R.ALERTE_AIR, 0, 1)
	ombre.BackgroundTransparency = 1 - math.max(0.55 * manque, if calme then 0 else 1 - math.clamp((t - entree) / 0.5, 0, 1))
	plein.BackgroundColor3 = if manque > 0 then E.ROUGE else E.CRAIE
	texteAir.Text = if secoue then "Il ouvre l'armoire !" elseif manque > 0 then "Tu manques d'air" else "Retiens ton souffle"
	texteAir.TextColor3 = if secoue or manque > 0 then Color3.fromRGB(255, 120, 104) else E.PAPIER
	battre(secoue or manque > 0)
end)

local function surCache()
	local dedans = joueur:GetAttribute(R.ATTRIBUT) ~= nil
	ecran.Enabled, bas.Enabled = dedans, dedans
	if dedans then
		entree = os.clock()
		local manette = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		;(sortir:FindFirstChild("Libelle") :: TextLabel).Text = if tactile then "Sortir" elseif manette then "[X]  Sortir" else "[E]  Sortir"
		ContextActionService:BindActionAtPriority("SortirCachette", function(_, etat: Enum.UserInputState)
			if etat == Enum.UserInputState.Begin then
				sortirCachette:FireServer()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	else
		ContextActionService:UnbindAction("SortirCachette")
		battre(false)
		-- dos au mur, la caméra se retrouverait dans l'armoire : on la remet de côté, le long du mur
		local camera = workspace.CurrentCamera
		local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
		if racine and racine:IsA("BasePart") then
			local tete = racine.Position + Vector3.yAxis * 2
			camera.CFrame = CFrame.lookAt(tete + racine.CFrame.RightVector * 8 + racine.CFrame.LookVector * 5 + Vector3.yAxis * 2, tete)
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end
joueur:GetAttributeChangedSignal(R.ATTRIBUT):Connect(surCache)
if joueur:GetAttribute(R.ATTRIBUT) ~= nil then
	surCache()
end
