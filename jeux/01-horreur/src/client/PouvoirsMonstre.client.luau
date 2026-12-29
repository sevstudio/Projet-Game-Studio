--!strict
--[[
	Rôle    : affichage des pouvoirs du joueur devenu le monstre (server/PouvoirsMonstre décide tout) :
	          - traits rouges à la craie au bord de l'écran, dans la direction des bruits des proies ;
	          - « Hurlement » : touche R, R1 à la manette, bouton tactile ; recharge affichée ;
	          - proies révélées : surbrillance visible de lui seul.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local R = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReglagesChasse"))
local E = require(script.Parent:WaitForChild("Interface"):WaitForChild("ElementsInterface") :: ModuleScript) :: any
local BoutonTactile = require(script.Parent.Interface:WaitForChild("BoutonTactile") :: ModuleScript) :: any
local Notification = require(script.Parent:WaitForChild("Outils"):WaitForChild("Notification") :: ModuleScript) :: any

local ACTION = "Hurler"
local joueur = Players.LocalPlayer
local evenements = ReplicatedStorage:WaitForChild("Evenements")
local hurler = evenements:WaitForChild("Hurler") :: RemoteEvent

local ecran = Instance.new("ScreenGui")
ecran.Name = "PouvoirsMonstre"
ecran.ResetOnSpawn = false
ecran.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
ecran.DisplayOrder = 6
ecran.Parent = joueur:WaitForChild("PlayerGui")

local consigne = Instance.new("TextLabel") -- clavier et manette ; au tactile, le bouton porte le texte
consigne.AnchorPoint = Vector2.new(0.5, 1)
consigne.Position = UDim2.new(0.5, 0, 1, -130)
consigne.Size = UDim2.fromOffset(260, 28)
consigne.BackgroundTransparency = 1
consigne.Font = E.POLICE_FORTE
consigne.TextSize = 20
consigne.TextColor3 = E.PAPIER
consigne.TextStrokeTransparency = 0.3
consigne.Visible = false
consigne.Parent = ecran

-- ===== Direction des bruits =====
type Trait = { cadre: Frame, position: Vector3, fin: number }
local traits: { Trait } = {}

local function retirer(rang: number)
	table.remove(traits, rang).cadre:Destroy()
end

local function tracer(position: Vector3)
	if #traits >= R.BRUIT_TRAITS_MAX then
		retirer(1)
	end
	local pres = (position - workspace.CurrentCamera.CFrame.Position).Magnitude < R.BRUIT_PRES
	local cadre = Instance.new("Frame")
	cadre.AnchorPoint = Vector2.new(0.5, 0.5)
	cadre.Size = UDim2.fromOffset(if pres then 90 else 64, 24)
	cadre.BackgroundTransparency = 1
	-- un trait de craie : une ligne franche et deux filets de travers
	for i, filet in { { 0, if pres then 10 else 5, 0 }, { -8, 2, 0.35 }, { 8, 2, 0.5 } } do
		local ligne = Instance.new("Frame")
		ligne.AnchorPoint = Vector2.new(0.5, 0.5)
		ligne.Position = UDim2.new(0.5, (i - 2) * 6, 0.5, filet[1])
		ligne.Size = UDim2.new(if i == 1 then 1 else 0.7, 0, 0, filet[2])
		ligne.Rotation = (i - 2) * 3
		ligne.BorderSizePixel = 0
		ligne.BackgroundColor3 = E.ROUGE
		ligne.BackgroundTransparency = filet[3]
		ligne.Parent = cadre
	end
	cadre.Parent = ecran
	table.insert(traits, { cadre = cadre, position = position, fin = os.clock() + R.BRUIT_AFFICHAGE })
end

-- ===== Hurlement =====
local boutonMot: TextLabel? = nil

local function majRecharge()
	local pret = joueur:GetAttribute("HurlementPret")
	local reste = if type(pret) == "number" then math.ceil(pret - workspace:GetServerTimeNow()) else 0
	local manette = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	consigne.Visible = UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
	consigne.Text = if reste > 0 then ("Hurlement dans %d s"):format(reste) else (if manette then "[R1]" else "[R]") .. "  Hurler"
	if boutonMot then
		boutonMot.Text = if reste > 0 then tostring(reste) else "Hurler"
	end
end

local actif = false
local function surChangement()
	local monstre = joueur:GetAttribute("EstMonstre") == true
	if monstre == actif then
		return
	end
	actif = monstre
	if not actif then
		ContextActionService:UnbindAction(ACTION)
		boutonMot = nil
		consigne.Visible = false
		while traits[1] do
			retirer(1)
		end
		return
	end
	ContextActionService:BindAction(ACTION, function(_, etat: Enum.UserInputState)
		if etat == Enum.UserInputState.Begin then
			hurler:FireServer()
		end
		return Enum.ContextActionResult.Sink
	end, true, R.HURLEMENT_CLAVIER, R.HURLEMENT_MANETTE)
	BoutonTactile.habiller(ACTION, "Nettoyer", true) -- la grande place : le monstre n'a rien à nettoyer
	task.spawn(function()
		while actif do
			local bouton = ContextActionService:GetButton(ACTION)
			local face = bouton and bouton:FindFirstChild("Face")
			boutonMot = if face then face:FindFirstChild("Mot") :: TextLabel? else nil
			majRecharge()
			task.wait(0.25)
		end
	end)
end
joueur:GetAttributeChangedSignal("EstMonstre"):Connect(surChangement)
surChangement()

;(evenements:WaitForChild("BruitProie") :: RemoteEvent).OnClientEvent:Connect(function(position: unknown)
	if typeof(position) == "Vector3" then
		tracer(position)
	end
end)

;(evenements:WaitForChild("Revelation") :: RemoteEvent).OnClientEvent:Connect(function(proies: { Player })
	local nombre = 0
	for _, proie in proies do
		if proie.Character then
			nombre += 1
			local lueur = Instance.new("Highlight")
			lueur.Adornee = proie.Character
			lueur.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			lueur.FillColor = E.ROUGE
			lueur.OutlineColor = E.PAPIER
			lueur.Parent = workspace
			Debris:AddItem(lueur, R.HURLEMENT_REVELATION)
		end
	end
	Notification.afficher(if nombre > 0 then "Tu les vois !" else "Personne ne bouge.", 2)
end)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	local droite = camera.CFrame.RightVector * Vector3.new(1, 0, 1)
	local regard = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	for rang = #traits, 1, -1 do
		local t = traits[rang]
		local ecart = t.position - camera.CFrame.Position
		local x, y = ecart:Dot(droite), ecart:Dot(regard)
		if os.clock() > t.fin then
			retirer(rang)
		elseif x ~= 0 or y ~= 0 then
			local a = math.atan2(-y, x) -- angle à l'écran : 0 à droite, -90° devant (en haut)
			-- ellipse en retrait du bord : jamais dans les coins bas (manche et saut du téléphone)
			t.cadre.Position = UDim2.fromScale(0.5 + 0.43 * math.cos(a), 0.5 + 0.38 * math.sin(a))
			t.cadre.Rotation = math.deg(a) + 90
		end
	end
end)
