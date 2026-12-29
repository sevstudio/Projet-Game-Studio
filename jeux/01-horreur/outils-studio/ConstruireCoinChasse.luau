--[[
	Rôle    : outil d'atelier (jamais requis par le jeu, hors arbre Rojo) : la bibliothèque du lobby devient le coin
	          du mode Chasse : deux cercles rouges (Lobby.Zones.Chasse1 et Chasse2, copies de Zone1, attribut
	          Jeu = "Chasse" lu par LobbyZones.server), une statue du monstre, une lumière rouge, et une enseigne
	          au-dessus de chaque partie : « Ménage » (hall) et « Chasse » (porte de la bibliothèque).
	          Refait aussi le panneau au-dessus de chaque cercle (taille fixe à l'écran : de près, l'ancien
	          couvrait la moitié de la vue). Les noms Joueurs, Etat et Chef sont gardés : le serveur les écrit.
	          Relançable : reconstruit Lobby.CoinChasse et les deux cercles ; ne touche pas au reste.
	          À relancer après ConstruireLobbyManoir.
	          Usage : coller dans la barre de commande en mode Edit, puis enregistrer la place.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local lobby = workspace.Lobby
local zones = lobby.Zones

local OR = Color3.fromRGB(214, 170, 88)
local ROUGE = Color3.fromRGB(226, 84, 72)
local PAPIER = Color3.fromRGB(226, 220, 206)
local CHARBON = Color3.fromRGB(17, 16, 16)
local SANG = Color3.fromRGB(214, 50, 44)
local POLICE = Enum.Font.PermanentMarker -- mêmes polices que client/Interface/ElementsInterface
local POLICE_MAIN = Enum.Font.PatrickHand

for _, nom in { "CoinChasse" } do
	local ancien = lobby:FindFirstChild(nom)
	if ancien then
		ancien:Destroy()
	end
end
for _, z in zones:GetChildren() do
	if z:GetAttribute("Jeu") == "Chasse" then
		z:Destroy()
	end
end

local coin = Instance.new("Folder")
coin.Name = "CoinChasse"
coin.Parent = lobby

-- ===== Cercles de la Chasse =====
local modele = zones.Zone1
for i, place in { Vector3.new(255, 0, 426), Vector3.new(255, 0, 465) } do
	local zone = modele:Clone()
	zone.Name = "Chasse" .. i
	zone:SetAttribute("Jeu", "Chasse")
	local ecart = Vector3.new(place.X, modele.Anneau.Position.Y, place.Z) - modele.Anneau.Position
	for _, p in zone:GetDescendants() do
		if p:IsA("BasePart") then
			p.Position += ecart
		end
	end
	zone.Anneau.Color = Color3.fromRGB(196, 40, 44)
	zone.Anneau.PointLight.Color = Color3.fromRGB(196, 40, 44)
	zone.Parent = zones
end

-- ===== Panneau au-dessus de chaque cercle =====
local function texte(parent, nom, y, h, taille, couleur, police)
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.Position = UDim2.fromOffset(6, y)
	t.Size = UDim2.new(1, -12, 0, h)
	t.BackgroundTransparency = 1
	t.Font = police
	t.TextSize = taille
	t.TextColor3 = couleur
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = ""
	t.Parent = parent
	return t
end
for _, zone in zones:GetChildren() do
	local panneau = zone.Support.Panneau
	local chasse = zone:GetAttribute("Jeu") == "Chasse"
	panneau.Size = UDim2.fromOffset(158, 74)
	panneau.MaxDistance = 85
	panneau.LightInfluence = 0
	panneau:ClearAllChildren()
	-- étiquette de charbon unie, comme les écrans du jeu
	local cadre = Instance.new("Frame")
	cadre.Name = "Cadre"
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.BackgroundColor3 = CHARBON
	cadre.BorderSizePixel = 0
	texte(cadre, "Joueurs", 6, 24, 19, if chasse then SANG else PAPIER, POLICE).Text = "0 / 4"
	texte(cadre, "Etat", 30, 20, 18, PAPIER, POLICE_MAIN).Text = "Entre dans le cercle"
	texte(cadre, "Chef", 50, 18, 16, PAPIER, POLICE_MAIN)
	cadre.Parent = panneau
end

-- ===== Enseignes =====
local function enseigne(nom, cf, taille, titre, sousTitre, teinte)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	p.Size = taille
	p.CFrame = cf
	p.Color = Color3.fromRGB(52, 33, 24)
	p.Material = Enum.Material.Wood
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0.2
	for i, t in { titre, sousTitre } do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0.05, if i == 1 then 0.08 else 0.68)
		l.Size = UDim2.fromScale(0.9, if i == 1 then 0.6 else 0.2)
		l.Font = if i == 1 then POLICE else POLICE_MAIN
		l.TextScaled = true
		l.TextColor3 = if i == 1 then PAPIER else teinte -- lettres peintes sur la planche
		l.Text = t
		l.Parent = gui
	end
	gui.Parent = p
	p.Parent = coin
	return p
end
-- hall : suspendue au-dessus des trois cercles, face au joueur qui arrive (il regarde vers -Z)
enseigne("EnseigneMenage", CFrame.lookAt(Vector3.new(199.5, 22, 430), Vector3.new(199.5, 22, 470)),
	Vector3.new(24, 6, 0.6), "Ménage", "Nettoie le manoir et sors vivant", OR)
-- cloison est : au-dessus de l'ouverture vers la bibliothèque, tournée vers le hall
enseigne("EnseigneChasse", CFrame.lookAt(Vector3.new(238, 18.5, 438), Vector3.new(200, 18.5, 438)),
	Vector3.new(17, 6, 0.6), "Chasse", "Un joueur devient le monstre", ROUGE)

-- ===== Statue du monstre, au fond de la pièce =====
local source = workspace.MonstreRodin
local statue = Instance.new("Model")
statue.Name = "StatueMonstre"
for _, d in source:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 1 then
		local p = d:Clone()
		for _, enfant in p:GetChildren() do
			if not enfant:IsA("SpecialMesh") then
				enfant:Destroy()
			end
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Color = Color3.fromRGB(58, 52, 54)
		p.Material = Enum.Material.Slate
		if p.Name:find("Orbite") then -- yeux allumés
			p.Color = Color3.fromRGB(255, 30, 20)
			p.Material = Enum.Material.Neon
		end
		p.Parent = statue
	end
end
statue.Parent = coin
local pivot = source:GetPivot()
statue.WorldPivot = pivot
statue:PivotTo(CFrame.lookAt(Vector3.new(259, pivot.Y, 445.5), Vector3.new(240, pivot.Y, 440)))
local boite, taille = statue:GetBoundingBox()
statue:TranslateBy(Vector3.new(0, 1.6 - (boite.Position.Y - taille.Y / 2), 0))
local socle = Instance.new("Part")
socle.Name = "SocleStatue"
socle.Anchored = true
socle.Size = Vector3.new(6, 1.3, 6)
socle.Position = Vector3.new(259, 0.95, 445.5)
socle.Color = Color3.fromRGB(40, 36, 38)
socle.Material = Enum.Material.Slate
socle.Parent = coin

-- ===== Lumière rouge =====
for i, z in { 426, 465 } do
	local l = Instance.new("Part")
	l.Name = "LumiereChasse" .. i
	l.Anchored, l.CanCollide, l.CanTouch, l.CanQuery = true, false, false, false
	l.Transparency = 1
	l.Size = Vector3.one * 0.2
	l.Position = Vector3.new(255, 12, z)
	local p = Instance.new("PointLight")
	p.Color = Color3.fromRGB(255, 74, 60)
	p.Brightness = 1.6
	p.Range = 30
	p.Parent = l
	l.Parent = coin
end
print("[ConstruireCoinChasse] coin de la Chasse prêt")
