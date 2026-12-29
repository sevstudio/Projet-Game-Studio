--!strict
--[[
	Rôle    : ce qu'on voit et entend d'un leurre déclenché (LeurreSonne, envoyé par Leurres.server) : une lueur
	          dorée qui bat pendant le compte à rebours, puis le son en 3D et des éclats tant que l'objet sonne.
	          Le joueur qui l'a déclenché est prévenu de s'éloigner. Le bruit entendu par le monstre est au serveur.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Leurres = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Leurres"))
local Lecteur = require(script.Parent:WaitForChild("Audio"):WaitForChild("Lecteur")) :: any
local Notification = require(script.Parent:WaitForChild("Outils"):WaitForChild("Notification"))

local OR = Color3.fromRGB(255, 196, 96)

;(ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("LeurreSonne") :: RemoteEvent).OnClientEvent:Connect(
	function(centre: Vector3, nom: string, par: Player)
		local leurre = Leurres.TYPES[nom]
		if not leurre or typeof(centre) ~= "Vector3" then
			return
		end
		if par == Players.LocalPlayer then
			Notification.afficher(leurre.annonce, 4)
		end
		-- pièce à part : l'objet lui-même peut ne pas être chargé chez ce joueur (streaming)
		local point = Instance.new("Part")
		point.Name = "LeurreActif"
		point.Anchored, point.CanCollide, point.CanQuery, point.CanTouch = true, false, false, false
		point.Transparency = 1
		point.Size = Vector3.one
		point.Position = centre
		local lueur = Instance.new("PointLight")
		lueur.Color = OR
		lueur.Range = 16
		lueur.Brightness = 0.4
		lueur.Parent = point
		local eclats = Instance.new("ParticleEmitter")
		eclats.Color = ColorSequence.new(OR)
		eclats.LightEmission = 0.8
		eclats.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		eclats.Lifetime = NumberRange.new(0.8, 1.6)
		eclats.Speed = NumberRange.new(2, 5)
		eclats.SpreadAngle = Vector2.new(180, 180)
		eclats.Rate = 14
		eclats.Enabled = false
		eclats.Parent = point
		point.Parent = workspace
		if not GuiService.ReducedMotionEnabled then
			TweenService:Create(lueur, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = 2.2 }):Play()
		end
		task.wait(leurre.delai)
		eclats.Enabled = true
		local son = Lecteur.creer(leurre.son, Lecteur.Effets, point, {
			Volume = Leurres.VOLUME, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 14,
			RollOffMaxDistance = Leurres.DISTANCE_SON_MAX, Looped = leurre.duree > 12 })
		if son then
			son:Play()
		end
		task.wait(leurre.duree)
		eclats.Enabled = false
		if son then
			TweenService:Create(son, TweenInfo.new(1), { Volume = 0 }):Play()
		end
		task.wait(1.6)
		point:Destroy()
	end)
