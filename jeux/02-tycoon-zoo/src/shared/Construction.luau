--[[
	Rôle    : petites fonctions pour construire le décor avec des blocs.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Construction = {}

function Construction.bloc(parent: Instance, nom: string, taille: Vector3, cf: CFrame | Vector3, couleur: Color3, materiau: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.Size = taille
	p.CFrame = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Texte peint sur la face d'un bloc.
function Construction.ecrire(part: BasePart, face: Enum.NormalId, texte: string, couleur: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0.3
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.MontserratBlack
	label.TextScaled = true
	label.TextColor3 = couleur or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = texte
	label.Parent = gui
	return label
end

function Construction.etiquette(part: BasePart, texte: string, hauteur: number, portee: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Etiquette"
	gui.Size = UDim2.fromOffset(200, 60)
	gui.StudsOffsetWorldSpace = Vector3.new(0, hauteur, 0)
	gui.MaxDistance = portee
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.MontserratBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = texte
	label.Parent = gui
	return label
end

function Construction.invite(part: BasePart, action: string, objet: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = objet
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

return Construction
