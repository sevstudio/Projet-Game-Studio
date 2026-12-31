--[[
	Rôle    : fond illustré d'une zone pour l'index : son sol, ses décors et son repère géant (les mêmes
	          modèles que la piste) dans un petit tableau 3D.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local Shared = game:GetService("ReplicatedStorage").Shared
local Blocs = require(Shared.Blocs)
local Recettes = require(Shared.DecorRecettes) :: any
local Voxel = require(Shared.Voxel)
local Zones = require(Shared.Zones)
local Ui = require(script.Parent.Ui)

local V = Vector3.new
local BLANC = Color3.new(1, 1, 1)

local Diorama = {}

-- ouverte : zone déjà atteinte (sinon le tableau reste dans l'ombre).
function Diorama.zone(parent: Instance, rang: number, ouverte: boolean): ViewportFrame
	local B = Recettes[rang]
	local z = { rang = rang, sol = B.sol, mur = B.mur, accent = Zones[rang].couleur, couleur = Zones[rang].couleur, ciel = B.ciel, B = B }
	local v = Ui.nouveau("ViewportFrame", {
		Name = "Diorama", BackgroundColor3 = if ouverte then B.ciel else B.ciel:Lerp(Ui.FOND, 0.75), BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(150, 150, 165), LightDirection = V(-0.6, -1.4, -1),
		ImageColor3 = if ouverte then BLANC else Color3.fromRGB(95, 95, 125), ZIndex = 0,
	})
	Voxel.deco(v, "Sol", V(300, 6, 110), V(0, -3, 0), B.sol)
	Voxel.deco(v, "Mur", V(300, 16, 26), V(0, 3, -44), B.mur)
	Voxel.deco(v, "Dessus", V(300, 2, 28), V(0, 12, -44), B.sol:Lerp(BLANC, 0.12))
	local function poser(e: any, id: string, x: number, y: number, pz: number, k: number)
		Blocs.poser(v, e, CFrame.new(x, y, pz) * CFrame.Angles(0, -math.sign(x) * 0.5, 0), k, { id = id, zone = z, max = 40 })
	end
	for i, x in { -30, 30, -47 } do
		local n = (i - 1) % #B.rive + 1
		poser(B.rive[n], "z" .. rang .. "_r" .. n, x, 0, -14, 1)
	end
	for i, x in { -34, 36 } do
		local n = (i - 1) % #B.fond + 1
		poser(B.fond[n], "z" .. rang .. "_f" .. n, x, 13, -46, 0.8)
	end
	poser(B.repere, "z" .. rang .. "_repere", 0, 4, -110, 0.8)
	v.CurrentCamera = Ui.nouveau("Camera", { FieldOfView = 42, CFrame = CFrame.lookAt(V(0, 17, 58), V(0, 17, -40)) }, v)
	v.Parent = parent
	return v
end

return Diorama
