--[[
	Rôle    : haltères et canons du pack ReplicatedStorage.ModelesZoo (haltere_<i>, canon_<i>) : copie
	          leurs meshes et les replace dans le repère du modèle d'origine (outils-3d/voxel_force.py,
	          assets/halteres_canons.json), que l'import ne garde pas. Rend nil si le modèle manque :
	          l'appelant dessine son repli en blocs.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modeles = {}

type Morceaux = { { nom: string, piece: BasePart, cf: CFrame } }

-- L'importateur a tourné les modèles d'un demi-tour (comme les animaux, voir Creature.luau).
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)

-- De la boîte du mesh « corps » à l'axe de la barre { y, z } : seulement les haltères décorées d'un
-- côté (calculé : `barre` du JSON moins le centre mesuré dans Studio ; à refaire si le pack change).
local BARRES = {
	[11] = { -0.15, 0 }, [15] = { -0.075, 0 }, [19] = { 0.075, 0 }, [20] = { -0.075, 0 }, [21] = { -0.15, 0.075 }, [23] = { 0.075, 0 },
	[24] = { -0.225, 0 }, [27] = { -0.075, 0 }, [28] = { 0.3, 0 }, [30] = { -0.075, 0 }, [33] = { 0.075, 0 }, [35] = { 0.075, 0 },
	[38] = { -0.15, 0 }, [40] = { -0.075, 0 }, [53] = { -0.15, 0 }, [58] = { 0.225, 0 }, [59] = { 0.45, 0 }, [60] = { -0.525, 0.3 },
	[61] = { -0.825, 0.3 }, [63] = { -0.525, 0.375 }, [64] = { 0.525, 0 }, [66] = { -0.525, 0.225 }, [67] = { -0.6, 0.15 }, [68] = { -0.675, 0.075 },
	[69] = { -0.45, 0.15 }, [70] = { -0.45, 0.225 }, [72] = { 0.225, 0 }, [74] = { -0.525, 0.15 }, [76] = { -0.825, 0.225 }, [79] = { -0.525, 0.225 },
	[80] = { -0.675, 0 }, [84] = { -0.15, 0 }, [85] = { -0.225, 0.3 }, [86] = { -0.075, 0 }, [91] = { -0.225, 0 }, [94] = { -0.075, 0 },
	[95] = { -0.15, 0.15 }, [97] = { -0.525, 0 }, [98] = { 0.15, 0 },
}

-- Meshes dans le repère de celui dont le nom contient `repere` ; rend aussi ce mesh et le point le plus bas.
local function lire(nom: string, repere: string): (Morceaux?, BasePart?, number)
	local pack = ReplicatedStorage:FindFirstChild("ModelesZoo")
	local source = pack and pack:FindFirstChild(nom)
	local meshes, centre = {}, nil
	for _, p in if source then source:GetDescendants() else {} do
		if p:IsA("MeshPart") then
			table.insert(meshes, p)
			if p.Name:find(repere) then
				centre = p
			end
		end
	end
	if not centre then
		return nil, nil, 0
	end
	local liste, bas = {}, math.huge
	for i, p in meshes do
		local cf = DEMI_TOUR * centre.CFrame:ToObjectSpace(p.CFrame)
		bas = math.min(bas, cf.Y - p.Size.Y / 2)
		liste[i] = { nom = p.Name, piece = p:Clone(), cf = cf }
	end
	return liste, centre, bas
end

-- Haltère : cf depuis le milieu de la barre.
function Modeles.haltere(i: number): Morceaux?
	local liste = lire("haltere_" .. i, "corps")
	local b = BARRES[i] or { 0, 0 }
	for _, m in liste or {} do
		m.cf -= Vector3.new(0, b[1], b[2])
	end
	return liste
end

-- Canon : cf depuis l'origine commune (au sol, sous l'essieu).
function Modeles.canon(i: number): Morceaux?
	local liste, affut, bas = lire("canon_" .. i, "affut")
	if liste and affut then
		-- l'affût est centré sur l'essieu quand il fait 10 studs de long ; les plus courts sont en arrière
		local z = (10 - affut.Size.Z) * 0.65
		for _, m in liste do
			m.cf += Vector3.new(0, -bas, z)
		end
	end
	return liste
end

-- L'haltère ou le canon n° i en 3D, sur tout le cadre `parent`. nil si le modèle manque : au code
-- appelant de montrer une icône.
function Modeles.vue(parent: Instance, genre: string, i: number): ViewportFrame?
	local morceaux = if genre == "haltere" then Modeles.haltere(i) else Modeles.canon(i)
	if not morceaux then
		return nil
	end
	local v = Instance.new("ViewportFrame")
	v.BackgroundTransparency = 1
	v.Size = UDim2.fromScale(1, 1)
	v.Ambient = Color3.fromRGB(185, 185, 195)
	v.LightDirection = Vector3.new(-1, -2, 1)
	v.ZIndex = 2
	local modele = Instance.new("Model")
	for _, p in morceaux do
		p.piece.CFrame = p.cf
		p.piece.Parent = modele
	end
	modele.Parent = v
	local centre, boite = modele:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0.55, 0.4, -1).Unit * boite.Magnitude * 1.3, centre.Position)
	camera.Parent = v
	v.CurrentCamera = camera
	v.Parent = parent
	return v
end

return Modeles
