--!strict
--[[
	Rôle    : habille les boutons tactiles créés par ContextActionService (Courir, Nettoyer, Prendre) : rond à
	          plat de la DA, le mot lisible, rangés en arc autour du bouton de saut, sous le pouce droit.
	          La place et la taille se calculent à partir du VRAI bouton de saut de Roblox (70 px sur téléphone,
	          120 sur tablette) : l'arc reste juste sur tous les écrans et ne recouvre jamais le saut.
	          Ne change pas ce que fait le bouton. Sans effet sans écran tactile.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local E = require(script.Parent:WaitForChild("ElementsInterface"))

-- Écart au centre du saut et diamètre, en pixels pour un saut de 70 px (tout est mis à l'échelle)
export type Place = { x: number, y: number, taille: number }
local PLACES: { [string]: Place } = {
	Nettoyer = { x = -82, y = -68, taille = 82 }, -- le geste le plus fréquent : le plus gros, en diagonale du pouce
	Courir = { x = -98, y = 14, taille = 62 },
	Prendre = { x = 6, y = -92, taille = 70 },
	Doucement = { x = -168, y = -30, taille = 70 },
}
local SAUT = 70

do -- auto-vérification : aucun bouton n'en touche un autre, ni le saut
	local ronds: { Place } = { { x = 0, y = 0, taille = SAUT } }
	for _, p in PLACES do
		table.insert(ronds, p)
	end
	for i, a in ronds do
		for j = i + 1, #ronds do
			local b = ronds[j]
			assert(math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) > (a.taille + b.taille) / 2 + 4, "BoutonTactile : deux boutons se touchent")
		end
	end
end

local BoutonTactile = {}
local allumes: { [string]: boolean } = {} -- gardé quand le bouton est recréé (outil rangé puis repris)

-- GetButton attend un instant, et Roblox mélange les réponses de deux appels qui se croisent (bouton jamais
-- habillé, vu en jeu le 29/12) : un seul appel à la fois. Tout le code passe par ici.
local occupe = false
function BoutonTactile.trouver(action: string): any
	while occupe do
		task.wait()
	end
	occupe = true
	local ok, bouton = pcall(ContextActionService.GetButton, ContextActionService, action)
	occupe = false
	return if ok then bouton else nil
end

local function boutonSaut(): GuiObject?
	local tactile = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"):FindFirstChild("TouchGui")
	local saut = tactile and tactile:FindFirstChild("JumpButton", true)
	return if saut and saut:IsA("GuiObject") then saut else nil
end

local function placer(bouton: GuiObject, place: Place)
	local saut = boutonSaut()
	local parent = bouton.Parent
	if not (saut and parent and parent:IsA("GuiObject")) or saut.AbsoluteSize.X == 0 then
		return
	end
	local k = saut.AbsoluteSize.X / SAUT
	local centre = saut.AbsolutePosition + saut.AbsoluteSize / 2 + Vector2.new(place.x, place.y) * k - parent.AbsolutePosition
	bouton.AnchorPoint = Vector2.new(0.5, 0.5)
	bouton.Position = UDim2.fromOffset(centre.X, centre.Y)
	bouton.Size = UDim2.fromOffset(place.taille * k, place.taille * k)
end

local function rond(parent: Instance, nom: string, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = nom
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

-- Couleurs unies : noir translucide comme le saut de Roblox, bordeaux = le geste principal, blanc sale = allumé
local REPOS, PRINCIPAL, ACTIF = E.NOIR, Color3.fromRGB(138, 20, 20), E.CRAIE

local function teindre(bouton: Instance, fond: Color3)
	local face = bouton:FindFirstChild("Face")
	local mot = face and face:FindFirstChild("Mot")
	if face and face:IsA("Frame") and mot and mot:IsA("TextLabel") then
		face.BackgroundColor3 = fond
		face.BackgroundTransparency = if fond == REPOS then 0.45 else 0.1
		mot.TextColor3 = if fond == ACTIF then E.CHARBON else E.PAPIER
	end
end

-- Attend que Roblox ait créé le bouton de l'action, puis l'habille. « nom » : clé de PLACES, et mot affiché.
function BoutonTactile.habiller(action: string, nom: string, principal: boolean?)
	ContextActionService:SetTitle(action, "")
	task.spawn(function()
		local fin = os.clock() + 15
		local bouton: any = nil
		repeat
			bouton = BoutonTactile.trouver(action)
			if not bouton then
				if os.clock() > fin then
					return -- pas d'écran tactile, ou action déjà retirée
				end
				task.wait(0.1)
			end
		until bouton
		if bouton:FindFirstChild("Face") then
			return
		end
		bouton.Image, bouton.HoverImage, bouton.PressedImage = "", "", ""
		bouton.BackgroundTransparency = 1
		local face = rond(bouton, "Face", 6)
		local appui = Instance.new("UIScale")
		appui.Parent = face
		local mot = Instance.new("TextLabel")
		mot.Name = "Mot"
		mot.AnchorPoint = Vector2.new(0.5, 0.5)
		mot.Position = UDim2.fromScale(0.5, 0.52)
		mot.Size = UDim2.fromScale(0.84, 0.3)
		mot.BackgroundTransparency = 1
		mot.Font = E.POLICE_FORTE
		mot.TextScaled = true
		mot.Text = nom
		mot.ZIndex = 7
		mot.Parent = face
		teindre(bouton, if allumes[action] then ACTIF elseif principal then PRINCIPAL else REPOS)
		bouton:GetPropertyChangedSignal("GuiState"):Connect(function()
			E.animer(appui, 0.08, { Scale = if bouton.GuiState == Enum.GuiState.Press then 0.88 else 1 })
		end)
		E.rebond(face, 0.4) -- il surgit : on voit qu'un geste est possible
		placer(bouton, PLACES[nom])
		-- Roblox range ses boutons après coup, et les déplace quand l'écran tourne
		for _, attente in { 0.2, 1 } do
			task.delay(attente, placer, bouton, PLACES[nom])
		end
		local suivi = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			task.delay(0.3, placer, bouton, PLACES[nom])
		end)
		bouton.Destroying:Once(function()
			suivi:Disconnect()
		end)
	end)
end

-- Bouton à bascule (Courir, Doucement) : blanc sale tant que c'est allumé
function BoutonTactile.allumer(action: string, actif: boolean)
	allumes[action] = actif
	local bouton = BoutonTactile.trouver(action)
	if bouton then
		teindre(bouton, if allumes[action] then ACTIF else REPOS)
	end
end

return BoutonTactile
