--[[
	Rôle    : le pseudo de chaque joueur au-dessus de son personnage, visible de près seulement
	          (Reglages.PSEUDO_PORTEE), avec « ADMIN » en or dessous pour les admins (attribut du serveur).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local Players = game:GetService("Players")
local Reglages = require(game:GetService("ReplicatedStorage").Shared.Reglages)
local Ui = require(script.Parent.Ui)

local function suivre(player: Player)
	local gui = Ui.nouveau("BillboardGui", { Name = "Pseudo", Size = UDim2.fromOffset(200, 50), StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0), MaxDistance = Reglages.PSEUDO_PORTEE, LightInfluence = 0, ResetOnSpawn = false }, Ui.joueur.PlayerGui)
	local nom = Ui.texte(gui, player.DisplayName, 20)
	local admin = Ui.texte(gui, "ADMIN", 19, Ui.OR)
	for _, t in { nom, admin } do
		t.AutomaticSize, t.TextWrapped, t.Size = Enum.AutomaticSize.None, false, UDim2.new(1, 0, 0, 24)
	end
	admin.Position = UDim2.fromOffset(0, 24)

	local function maj()
		admin.Visible = player:GetAttribute("Admin") ~= nil
		nom.Position = UDim2.fromOffset(0, if admin.Visible then 0 else 24) -- toujours juste au-dessus de la tête
		gui.Enabled = not player:GetAttribute("EnChasse")
	end
	player:GetAttributeChangedSignal("Admin"):Connect(maj)
	player:GetAttributeChangedSignal("EnChasse"):Connect(maj)
	maj()

	local function habiller(personnage: Model)
		local humain = personnage:WaitForChild("Humanoid", 20) :: Humanoid?
		local tete = personnage:WaitForChild("Head", 20)
		if humain and tete then
			humain.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- le nom de Roblox ferait double
			gui.Adornee = tete
		end
	end
	player.CharacterAdded:Connect(habiller)
	if player.Character then
		task.spawn(habiller, player.Character)
	end
	player.AncestryChanged:Connect(function()
		if not player.Parent then
			gui:Destroy()
		end
	end)
end

Players.PlayerAdded:Connect(suivre)
for _, player in Players:GetPlayers() do
	suivre(player)
end

return {}
