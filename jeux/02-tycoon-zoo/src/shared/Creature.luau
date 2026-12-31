--[[
	Rôle    : construit un animal ou un œuf : meshs voxel du pack ModelesZoo, sinon repli en quelques
	          blocs. Seule cette fabrique change si les modèles changent.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Especes = require(Shared.Especes)
local Variantes = require(Shared.Variantes)
local Zones = require(Shared.Zones)
local Construction = require(script.Parent.Construction)

local rgb = Color3.fromRGB
local NOIR = rgb(20, 20, 25)
local BLANC = rgb(255, 255, 255)

local MATERIAUX = {
	argent = Enum.Material.Metal, ["or"] = Enum.Material.Metal, emeraude = Enum.Material.Glass,
	saphir = Enum.Material.Glass, rubis = Enum.Material.Glass, arcenciel = Enum.Material.SmoothPlastic,
}

-- Œufs : hauteur par palier et teinte d'accent par famille (voxel_bestiaire_oeufs.py).
local HAUTEURS = { 3.4, 3.8, 4.4, 5, 5.8 }
local ACCENTS = {
	terre = rgb(96, 200, 72), desert = rgb(214, 96, 52), glace = rgb(236, 250, 255), roche = rgb(74, 70, 84),
	eau = rgb(255, 126, 112), ciel = BLANC, espace = rgb(150, 84, 240), dragon = rgb(190, 34, 48),
	mythe = rgb(250, 244, 226), fantaisie = rgb(255, 120, 190),
}

local Creature = {}

-- L'importateur a tourné les modèles d'un demi-tour.
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)

local function meshs(nom: string): { MeshPart }?
	local pack = ReplicatedStorage:FindFirstChild("ModelesZoo")
	local dossier = pack and pack:FindFirstChild(nom)
	if not dossier then
		return nil
	end
	local liste = {}
	for _, p in dossier:GetDescendants() do
		if p:IsA("MeshPart") then
			table.insert(liste, p)
		end
	end
	return if #liste > 0 then liste else nil
end

local function inerte(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

-- Copie les meshs sur le point au sol `cf`, à la hauteur voulue en studs.
local function assembler(sources: { MeshPart }, hauteur: number, cf: CFrame, modele: Model)
	local repere = sources[1]
	for _, p in sources do
		if p.Name:find("corps") then
			repere = p
		end
	end
	local rels, bas, haut = {}, math.huge, -math.huge
	for i, p in sources do
		rels[i] = DEMI_TOUR * repere.CFrame:ToObjectSpace(p.CFrame)
		bas = math.min(bas, rels[i].Y - p.Size.Y / 2)
		haut = math.max(haut, rels[i].Y + p.Size.Y / 2)
	end
	local echelle = hauteur / (haut - bas)
	for i, source in sources do
		local p = source:Clone()
		local role = source.Name
		p.Name = if role:find("patte") then "Patte"
			elseif role:find("aile") or role:find("pince") then "Aile"
			elseif role:find("queue") then "Queue"
			elseif role:find("_tete") then "Tete"
			else "Cube"
		p:SetAttribute("Role", role:match("_(%a+)$"))
		p.Size = source.Size * echelle
		p.CFrame = cf * (rels[i].Rotation + (rels[i].Position - Vector3.new(0, bas, 0)) * echelle)
		inerte(p)
		p.Parent = modele
	end
end

-- cf = point au sol, l'animal regarde vers -Z du repère. echelle × taille = hauteur réelle de l'espèce.
function Creature.creer(espece: string, echelle: number, cf: CFrame, parent: Instance?, taille: string?, matiere: string?): Model
	local e = Especes.parId[espece]
	-- un dragon énorme à l'échelle 3 (66 studs de large) ne tiendrait pas dans l'enclos (36) : énorme plafonne à 24 de haut
	local pleine = e.haut * Variantes.TAILLES[taille or "normal"].echelle
	local hauteur = echelle * (if taille == "enorme" then math.min(pleine, 24) else pleine)
	local u = hauteur / 4 -- le repli en blocs fait 4 unités de haut
	local modele = Instance.new("Model")
	modele.Name = espece

	local function cube(tx, ty, tz, x, y, z, couleur, nom: string?): Part
		local p = Construction.bloc(modele, nom or "Cube", Vector3.new(tx, ty, tz) * u, cf * CFrame.new(x * u, y * u, z * u), couleur)
		inerte(p)
		return p
	end

	-- racine invisible : Animaux.luau s'en sert comme repère
	local racine = cube(2, 1.6, 2.6, 0, 1.4, 0, NOIR, "Racine")
	racine.Transparency = 1
	modele.PrimaryPart = racine

	local sources = meshs(espece)
	if sources then
		assembler(sources, hauteur, cf, modele)
	else
		local couleur = Zones[e.zone].couleur:Lerp(BLANC, (e.rang - 1) * 0.2)
		cube(2, 1.6, 2.6, 0, 1.4, 0, couleur)
		cube(1.6, 1.4, 1.4, 0, 2.6, -1.4, couleur, "Tete")
		cube(0.5, 0.7, 0.4, -0.5, 3.65, -1.2, couleur:Lerp(NOIR, 0.25))
		cube(0.5, 0.7, 0.4, 0.5, 3.65, -1.2, couleur:Lerp(NOIR, 0.25))
		for _, x in { -0.65, 0.65 } do
			for _, z in { -0.85, 0.85 } do
				cube(0.55, 0.6, 0.55, x, 0.3, z, couleur:Lerp(NOIR, 0.25), "Patte")
			end
			cube(0.32, 0.44, 0.08, x * 0.65, 2.8, -2.14, NOIR, "Oeil")
		end
		cube(0.5, 0.5, 0.8, 0, 1.6, 1.6, couleur:Lerp(BLANC, 0.4), "Queue")
	end

	-- Matière rare : le même animal, tête comprise, avec l'image de la matière (même dépliage que les peaux).
	local materiau = MATERIAUX[matiere or "normal"]
	if materiau then
		for _, p in modele:GetChildren() do
			if p:IsA("MeshPart") then
				p.TextureID = Variantes.MATIERES[matiere :: string].image
				p.Material = materiau
				p.Reflectance = 0.08
			elseif p ~= racine and p.Name ~= "Oeil" then
				p.Color = Variantes.MATIERES[matiere :: string].couleur
				p.Material = materiau
			end
		end
	end
	modele.Parent = parent
	return modele
end

-- Œuf d'un animal unique (Especes.UNIQUES) : il garde sa texture. nil si le modèle manque.
function Creature.oeufUnique(cf: CFrame, espece: string, parent: Instance?): Model?
	local sources = meshs("oeuf_" .. espece)
	if not sources then
		return nil
	end
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"
	assembler(sources, 5.6, cf, modele)
	modele.PrimaryPart = modele:FindFirstChildWhichIsA("BasePart")
	modele.Parent = parent
	return modele
end

-- Œuf d'une zone, palier 1 à 5. cf = point au sol.
function Creature.oeuf(cf: CFrame, zone: number, palier: number, parent: Instance?): Model
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"
	local z = Zones[zone]
	local couleur, accent = z.couleur, ACCENTS[z.famille]
	local hauteur = HAUTEURS[palier]
	local sources = meshs("oeuf_" .. z.famille .. "_" .. palier)
	if sources then
		assembler(sources, hauteur, cf, modele)
		local teintes = {
			base = couleur, fonce = couleur:Lerp(NOIR, 0.3), clair = couleur:Lerp(BLANC, 0.55),
			accent = accent, orne = rgb(255, 196, 40), lueur = couleur:Lerp(BLANC, 0.35),
		}
		for _, p in modele:GetChildren() do
			local role = p:GetAttribute("Role")
			p.Color = teintes[role] or couleur
			if role == "lueur" then
				p.Material = Enum.Material.Neon
			end
		end
		modele.PrimaryPart = modele:FindFirstChildWhichIsA("BasePart")
	else
		local u = hauteur / 3.7
		local tranches = { { 1.8, 0.5, 0.25 }, { 2.6, 0.9, 0.95 }, { 2.8, 0.9, 1.85 }, { 2.3, 0.8, 2.7 }, { 1.4, 0.6, 3.4 } }
		for i, t in tranches do
			local p = Construction.bloc(modele, "Coquille", Vector3.new(t[1], t[2], t[1]) * u, cf * CFrame.new(0, t[3] * u, 0),
				if i == 2 or (palier >= 3 and i == 4) then accent elseif i % 2 == 0 then couleur else rgb(250, 245, 230),
				if palier == 5 and i == 2 then Enum.Material.Neon else nil)
			p.CanCollide = false
			if i == 3 then
				modele.PrimaryPart = p
			end
		end
	end
	modele.Parent = parent
	return modele
end

return Creature
