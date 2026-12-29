--!strict
--[[
	Rôle    : dessine les invites du manoir (se cacher, leurres, clé, porte) dans le style du jeu, à la place du
	          gris de Roblox. Concerne les ProximityPrompt dont Style = Custom (posé par le serveur).
	          Clavier et manette : la touche ; tactile : toute l'invite est un gros bouton à maintenir.
	          Roblox garde la main sur la distance, la touche et la durée ; ici on ne fait qu'afficher.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local E = require(script.Parent:WaitForChild("ElementsInterface"))

local interfaceJoueur = Players.LocalPlayer:WaitForChild("PlayerGui")
local HAUTEUR = 58
local MANETTE = { ButtonX = "X", ButtonY = "Y", ButtonA = "A", ButtonB = "B" }

local function etiquette(parent: Instance, nom: string, y: number, taille: number, police: Enum.Font, couleur: Color3, valeur: string, x: number)
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.new(1, -x - 10, 0, taille + 2)
	t.BackgroundTransparency = 1
	t.Font = police
	t.TextSize = taille
	t.TextColor3 = couleur
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = valeur
	t.ZIndex = 2
	t.Parent = parent
end

ProximityPromptService.PromptShown:Connect(function(invite: ProximityPrompt, entree: Enum.ProximityPromptInputType)
	if invite.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	local tactile = entree == Enum.ProximityPromptInputType.Touch
	local mesure = math.max(#invite.ActionText * 11, #invite.ObjectText * 9)
	local panneau = Instance.new("BillboardGui")
	panneau.Name = "Invite"
	panneau.Adornee = invite.Parent :: any
	panneau.AlwaysOnTop = true
	panneau.Active = true -- sans lui, le bouton ne reçoit pas le doigt
	panneau.LightInfluence = 0
	panneau.ResetOnSpawn = false
	panneau.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	panneau.Size = UDim2.fromOffset(math.clamp(mesure + 78, 150, 320), HAUTEUR + 8)

	local bouton = Instance.new("TextButton")
	bouton.Name = "Fond"
	bouton.Text = ""
	bouton.AutoButtonColor = false
	bouton.BackgroundTransparency = 1
	bouton.Size = UDim2.fromScale(1, 1)
	bouton.Parent = panneau
	local fond = Instance.new("Frame")
	fond.Name = "Panneau"
	fond.AnchorPoint = Vector2.new(0.5, 0.5)
	fond.Position = UDim2.fromScale(0.5, 0.5)
	fond.Size = UDim2.new(1, -8, 1, -8)
	fond.BackgroundTransparency = 1
	E.peindre(E.brosse(fond, 15, 14), 0.16)
	fond.Parent = bouton

	local touche = Instance.new("TextLabel")
	touche.Name = "Touche"
	touche.AnchorPoint = Vector2.new(0, 0.5)
	touche.Position = UDim2.new(0, 11, 0.5, 0)
	touche.Size = UDim2.fromOffset(38, 38)
	touche.BackgroundColor3 = E.CRAIE
	touche.BorderSizePixel = 0
	touche.Font = E.POLICE_FORTE
	touche.TextSize = 24
	touche.TextColor3 = E.CHARBON
	touche.Visible = not tactile
	touche.Text = if entree == Enum.ProximityPromptInputType.Gamepad then MANETTE[invite.GamepadKeyCode.Name] or "●"
		else invite.KeyboardKeyCode.Name
	touche.ZIndex = 2
	touche.Parent = fond

	local x = if tactile then 14 else 58 -- au doigt, pas de touche à montrer : toute l'invite se touche
	etiquette(fond, "Objet", 5, 17, E.POLICE_TEXTE, E.CRAIE, invite.ObjectText, x)
	etiquette(fond, "Action", 23, 19, E.POLICE_FORTE, E.PAPIER, invite.ActionText, x)

	-- la barre se remplit tant qu'on maintient
	local _, remplir = E.barre(fond, "Maintien", UDim2.new(0, 0, 1, -5), UDim2.new(1, 0, 0, 5), E.CRAIE)
	remplir(0)
	local rail = fond:FindFirstChild("Maintien") :: Frame
	rail.Visible = false
	local avance = Instance.new("NumberValue")
	avance.Changed:Connect(remplir)
	local tween: Tween? = nil
	local connexions = {
		invite.PromptButtonHoldBegan:Connect(function()
			rail.Visible = true
			avance.Value = 0
			tween = TweenService:Create(avance, TweenInfo.new(invite.HoldDuration, Enum.EasingStyle.Linear), { Value = 1 });
			(tween :: Tween):Play()
		end),
		invite.PromptButtonHoldEnded:Connect(function()
			if tween then
				tween:Cancel()
			end
			rail.Visible = false
		end),
	}
	if tactile then
		local tenu = false
		table.insert(connexions, bouton.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				tenu = true
				invite:InputHoldBegin()
			end
		end))
		table.insert(connexions, bouton.InputEnded:Connect(function()
			if tenu then
				tenu = false
				invite:InputHoldEnd()
			end
		end))
	end
	panneau.Parent = interfaceJoueur

	invite.PromptHidden:Wait()
	for _, c in connexions do
		c:Disconnect()
	end
	avance:Destroy()
	panneau:Destroy()
end)
