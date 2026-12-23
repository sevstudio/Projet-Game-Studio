--!strict
--[[
	Rôle    : quand CE joueur est le monstre (attribut « EstMonstre », posé par le serveur) : caméra à la première
	          personne dans la tête du monstre, et envoi de ce qu'il veut faire (direction et angle, PiloterMonstre).
	          Il marche avec les touches, le stick ou le tactile habituels, et court avec la touche de sprint.
	          Rien n'est décidé ici : vitesse, murs, durée et prises sont au serveur (MonstreIA, Monstre/Pilotage).
	          Affiche aussi les annonces du serveur (AnnonceMonstre), pour tous les joueurs.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Notification = require(script.Parent:WaitForChild("Outils"):WaitForChild("Notification") :: ModuleScript) :: any

local HAUTEUR_YEUX = 4.25  -- studs au-dessus de la racine du monstre : milieu de la pièce « Tete »
local PERIODE_ENVOI = 0.05 -- le serveur décide 20 fois par seconde : inutile d'envoyer plus
local ECART_ANGLE = 0.02   -- radians : en dessous, rien de nouveau à envoyer

local joueur = Players.LocalPlayer
local evenements = ReplicatedStorage:WaitForChild("Evenements")
local piloter = evenements:WaitForChild("PiloterMonstre") :: RemoteEvent

-- La caméra suit ce point, dans l'axe du corps : la vraie tête est 2,3 studs devant et entrerait dans les murs
local vue = Instance.new("Part")
vue.Name = "VueMonstre"
vue.Size = Vector3.one
vue.Transparency = 1
vue.Anchored = true
vue.CanCollide = false
vue.CanQuery = false
vue.CanTouch = false

local connexion: RBXScriptConnection? = nil
local modeAvant = joueur.CameraMode
local zoomAvant = 0

local function montrer(monstre: Instance, visible: boolean)
	for _, d in monstre:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if visible then 0 else 1
		end
	end
end

local function arreter()
	if not connexion then
		return
	end
	connexion:Disconnect()
	connexion = nil
	local monstre = workspace:FindFirstChild("MonstreRodin")
	if monstre then
		montrer(monstre, true)
	end
	vue.Parent = nil
	joueur.CameraMode = modeAvant
	-- la caméra resterait collée à la tête : le minimum forcé un instant la recule comme avant
	local minimum = joueur.CameraMinZoomDistance
	joueur.CameraMinZoomDistance = math.clamp(zoomAvant, minimum, joueur.CameraMaxZoomDistance)
	task.delay(0.2, function()
		joueur.CameraMinZoomDistance = minimum
	end)
	local humanoid = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

local function commencer()
	local monstre = workspace:WaitForChild("MonstreRodin")
	local racine = monstre:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if connexion or not racine or joueur:GetAttribute("EstMonstre") ~= true then
		return
	end
	modeAvant = joueur.CameraMode
	zoomAvant = (workspace.CurrentCamera.CFrame.Position - workspace.CurrentCamera.Focus.Position).Magnitude
	joueur.CameraMode = Enum.CameraMode.LockFirstPerson
	vue.Parent = workspace
	montrer(monstre, false) -- sinon son propre corps bouche la vue

	local dernierEnvoi, direction, lacet = 0, Vector3.zero, math.huge
	connexion = RunService.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		vue.CFrame = CFrame.new(racine.Position + Vector3.yAxis * HAUTEUR_YEUX)
		if camera.CameraSubject ~= vue then
			camera.CameraSubject = vue
		end
		local maintenant = os.clock()
		if maintenant - dernierEnvoi < PERIODE_ENVOI or camera.CameraType == Enum.CameraType.Scriptable then
			return -- cinématique : la caméra n'est pas la sienne
		end
		local humanoid = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		local d = if humanoid then humanoid.MoveDirection else Vector3.zero
		local regard = camera.CFrame.LookVector
		local l = math.atan2(-regard.X, -regard.Z) -- même formule que Monstre/Deplacement.lacetDe
		if (d - direction).Magnitude > 0.05 or math.abs(l - lacet) > ECART_ANGLE then
			dernierEnvoi, direction, lacet = maintenant, d, l
			piloter:FireServer(d, l)
		end
	end)
end

local function surChangement()
	if joueur:GetAttribute("EstMonstre") == true then
		commencer()
	else
		arreter()
	end
end
joueur:GetAttributeChangedSignal("EstMonstre"):Connect(surChangement)
surChangement()

;(evenements:WaitForChild("AnnonceMonstre") :: RemoteEvent).OnClientEvent:Connect(function(texte: unknown)
	if type(texte) == "string" then
		Notification.afficher(texte, 4)
	end
end)
