--[[
	Rôle    : outil d'atelier (jamais requis par le jeu, hors arbre Rojo) : meuble le manoir avec les 27 objets des
	          planches « décor vivant » (assets/decor/decor_manoir.glb, asset Roblox 74592650505586).
	          1. Range les modèles dans ServerStorage.MobilierModeles, depuis ServerStorage.DecorManoirImport (l'asset
	             inséré) ; inutile les fois suivantes.
	          2. Les pose sous Workspace.Mobilier.<Etage>.<Piece> ; les murs sont trouvés par rayon.
	          3. Donne une teinte de lumière à chaque pièce (lustres), éloigne l'aspirateur du balai et sort deux points de
	             patrouille des meubles où ils étaient (table de la cuisine, billard) : le monstre n'y allait jamais.
	          Le jeu reconnaît ces objets à leur NOM (client/DecorVivant, client/BougiesMonstre).
	          Relançable : ne retire que ce qu'il a posé (attribut « PoseParDecor »).
	          Usage : coller dans la barre de commande en mode Edit, puis enregistrer la place.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ServerStorage = game:GetService("ServerStorage")
local mobilier = workspace.Mobilier
local rayons = ServerStorage.MobilierModeles

local SOL = { RdC = 0.3, Etage = 33 }
local ORANGE = Color3.fromRGB(255, 150, 60)
local FLAMME = Color3.fromRGB(255, 80, 14) -- le néon éclaircit : avec ORANGE, les flammes sortaient jaune fluo

-- ==================== 1. Modèles ====================
-- { nom, rang dans la grille d'export (outils-3d/decor2.py, MODELES), parties en plus, lumière { force, portée } }
local MODELES = {
	{ "Cheminee", 0, { "ChemineeFlammes" }, { 2.4, 32 } },
	{ "Canape", 1 }, { "Fauteuil", 2 },
	{ "TableManger", 3, { "TableMangerFlammes" }, { 1.2, 18 } },
	{ "Chaise", 4 }, { "Bibliotheque", 5 }, { "Secretaire", 6 },
	{ "FenetreRideaux", 7, { "RideauGauche", "RideauDroit" } },
	{ "FauteuilBascule", 9 }, { "PileLivres", 10 },
	{ "CageOiseaux", 11, { "CageBalancoire" } },
	{ "Gueridon", 12 },
	{ "Applique", 13, { "AppliqueFlammes" }, { 1.1, 19 } },
	{ "Globe", 14 }, { "PorteManteau", 15 }, { "Cadres", 16 }, { "Tapisserie", 17 }, { "Paravent", 18 },
	{ "Coiffeuse", 19 }, { "Berceau", 20 },
	{ "MaisonPoupee", 21, { "MaisonPoupeeFlammes" }, { 0.8, 9 } },
	{ "EtagereBocaux", 22 }, { "TonneauSacs", 23 }, { "PanierLinge", 24 }, { "PlanteMorte", 25 },
	{ "LampeHuile", 26, { "LampeHuileFlammes", "LampeHuileVerre" }, { 1.2, 17 } },
	{ "Gravats", 27 },
}
local RANG = { RideauGauche = 8, RideauDroit = 8 }
local PETIT = { PileLivres = true, LampeHuile = true } -- sans collision, comme les objets au mur
local MURAL = { Applique = true, Cadres = true, Tapisserie = true, FenetreRideaux = true, EtagereBocaux = true }

local function ranger(import)
	for _, m in MODELES do
		local nom, rang, autres, lumiere = m[1], m[2], m[3] or {}, m[4]
		local ancien = rayons:FindFirstChild(nom)
		if ancien then
			ancien:Destroy() -- posé par ce script : ces noms n'existaient pas avant lui
		end
		local modele = Instance.new("Model")
		modele.Name = nom
		local principale = if nom == "FenetreRideaux" then "Fenetre" else nom
		local noms = table.clone(autres)
		table.insert(noms, 1, principale)
		for _, n in noms do
			local noeud = import:FindFirstChild(n .. "_Node")
			local p = noeud[n]:Clone()
			-- les objets sont exportés en grille : chacun retrouve l'origine (sol, milieu) de sa case
			local r = RANG[n] or rang
			local origine = noeud:GetPivot().Position + Vector3.new(-(r % 7) * 22, 0, (r // 7) * 26)
			p.CFrame = CFrame.new(p.Position - origine)
			p.Anchored, p.CanTouch, p.Massless = true, false, true
			p.CanCollide = not MURAL[nom] and n == principale
			p.CanQuery = p.CanCollide
			p.CastShadow = not MURAL[nom] and n == principale and p.Size.Magnitude > 6
			p.CollisionFidelity = Enum.CollisionFidelity.Box
			if n:match("Flammes$") then
				p:ClearAllChildren()
				p.Material, p.Color, p.CastShadow = Enum.Material.Neon, FLAMME, false
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Range, l.Shadows = ORANGE, lumiere[1], lumiere[2], false
				l.Parent = p
			elseif n == "LampeHuileVerre" then
				p.Transparency = 0.6
			end
			p.Parent = modele
			if n == principale then
				modele.PrimaryPart = p
				p.PivotOffset = p.CFrame:Inverse() -- pivot = origine, face avant vers LookVector
			end
		end
		modele.Parent = rayons
	end
end

local import = ServerStorage:FindFirstChild("DecorManoirImport")
if import then
	ranger(import)
end
assert(rayons:FindFirstChild("Gravats"), "Insérer d'abord l'asset 74592650505586 dans ServerStorage sous le nom DecorManoirImport")

-- ==================== 2. Pose ====================
-- { modèle, étage, pièce, x, z, face avant (x, z), mode }
--   mode nil      : dos au mur, au sol (x, z = point du mur, à peu près : le rayon trouve le vrai mur)
--   mode "milieu" : au sol, centré sur (x, z)
--   mode "sur"    : posé sur le meuble qui est sous (x, z)
--   mode nombre   : accroché au mur, bas de l'objet à cette hauteur
local POSES = {
	-- Salon
	{ "Cheminee", "RdC", "SalleDeVie", 89, 32, -1, 0 },
	{ "Canape", "RdC", "SalleDeVie", 58, 32, 1, 0, "milieu" },
	{ "Fauteuil", "RdC", "SalleDeVie", 71, 42, 0.5, -0.85, "milieu" },
	{ "Gueridon", "RdC", "SalleDeVie", 68, 21, 0, 1, "milieu" },
	{ "Bibliotheque", "RdC", "SalleDeVie", 0, 21, 1, 0 },
	{ "Bibliotheque", "RdC", "SalleDeVie", 0, 57, 1, 0 },
	{ "Bibliotheque", "RdC", "SalleDeVie", 0, 67, 1, 0 },
	{ "PileLivres", "RdC", "SalleDeVie", 3, 49, 1, 0.3, "milieu" },
	{ "Globe", "RdC", "SalleDeVie", 12, 11, 0, 1, "milieu" },
	{ "CageOiseaux", "RdC", "SalleDeVie", 25.5, 7, 0, 1, "milieu" },
	{ "FenetreRideaux", "RdC", "SalleDeVie", 15, 0, 0, 1, 0 },
	{ "FenetreRideaux", "RdC", "SalleDeVie", 80.8, 0, 0, 1, 0 },
	{ "Tapisserie", "RdC", "SalleDeVie", 15, 79, 0, -1, 7 },
	{ "Applique", "RdC", "SalleDeVie", 30, 79, 0, -1, 9 },
	{ "Applique", "RdC", "SalleDeVie", 59, 79, 0, -1, 9 },
	{ "PlanteMorte", "RdC", "SalleDeVie", 73, 74.5, 0, -1, "milieu" },
	-- Cuisine
	{ "EtagereBocaux", "RdC", "Cuisine", 89, 24, 1, 0, 5 },
	{ "EtagereBocaux", "RdC", "Cuisine", 160, 22, -1, 0, 5 },
	{ "TonneauSacs", "RdC", "Cuisine", 89, 52, 1, 0 },
	{ "Chaise", "RdC", "Cuisine", 112.5, 39.5, 1, 0.1, "milieu" },
	{ "Chaise", "RdC", "Cuisine", 121, 31, 0.15, 1, "milieu" },
	{ "LampeHuile", "RdC", "Cuisine", 119, 37, 0, 1, "sur" },
	{ "Applique", "RdC", "Cuisine", 102, 79, 0, -1, 9 },
	{ "Applique", "RdC", "Cuisine", 146, 79, 0, -1, 9 },
	-- Réserve
	{ "TonneauSacs", "RdC", "Stockage", 213, 53, -1, 0 },
	{ "EtagereBocaux", "RdC", "Stockage", 160, 52, 1, 0, 5 },
	{ "LampeHuile", "RdC", "Stockage", 171.5, 2.5, 0, 1, "sur" },
	-- Couloir du bas
	{ "Applique", "RdC", "Couloir", 32, 79, 0, 1, 9 },
	{ "Applique", "RdC", "Couloir", 136.5, 79, 0, 1, 9 },
	{ "Applique", "RdC", "Couloir", 170, 79, 0, 1, 9 },
	{ "Applique", "RdC", "Couloir", 279.5, 79, 0, 1, 9 },
	{ "Applique", "RdC", "Couloir", 60.5, 139, 0, -1, 9 },
	{ "Applique", "RdC", "Couloir", 322, 139, 0, -1, 9 },
	{ "Cadres", "RdC", "Couloir", 66, 79, 0, 1, 7 },
	{ "Tapisserie", "RdC", "Couloir", 99, 139, 0, -1, 6 },
	{ "Secretaire", "RdC", "Couloir", 109.5, 79, 0, 1 },
	{ "Canape", "RdC", "Couloir", 30.5, 139, 0, -1 },
	{ "PorteManteau", "RdC", "Couloir", 356, 122, -1, 0.1, "milieu" },
	-- Salle à manger
	{ "TableManger", "RdC", "SalleAManger", 42, 180, 0, 1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 37, 185, 0, -1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 42, 185, 0, -1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 47.5, 186.4, -0.5, -0.8, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 37, 175, 0, 1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 42, 175, 0, 1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 47, 175, 0, 1, "milieu" },
	{ "Chaise", "RdC", "SalleAManger", 52, 180, -1, 0, "milieu" },
	{ "Cheminee", "RdC", "SalleAManger", 103, 139, 0, 1 },
	{ "FenetreRideaux", "RdC", "SalleAManger", 89.5, 220, 0, -1, 0 },
	{ "FenetreRideaux", "RdC", "SalleAManger", 20.5, 220, 0, -1, 0 },
	{ "Tapisserie", "RdC", "SalleAManger", 144, 196, -1, 0, 7 },
	{ "Applique", "RdC", "SalleAManger", 55, 139, 0, 1, 9 },
	-- Hall d'entrée
	{ "PorteManteau", "RdC", "Entree", 174, 219.5, 0.2, -1, "milieu" },
	{ "Canape", "RdC", "Entree", 225.5, 222, 0, -1 },
	{ "PlanteMorte", "RdC", "Entree", 152.5, 218.5, 0, -1, "milieu" },
	-- Salle de bains et toilettes du bas
	{ "PanierLinge", "RdC", "SalleDeBains", 357.5, 144, -1, 0.5, "milieu" },
	{ "Paravent", "RdC", "SalleDeBains", 354.5, 160, 0, -1, "milieu" },
	{ "PlanteMorte", "RdC", "WC", 260, 202.5, 1, 0, "milieu" },
	-- Garage
	{ "Gravats", "RdC", "Garage", 263, 67, 1, 0, "milieu" },
	{ "TonneauSacs", "RdC", "Garage", 362, 46, -1, 0 },
	{ "EtagereBocaux", "RdC", "Garage", 288, 0, 0, 1, 5 },
	{ "LampeHuile", "RdC", "Garage", 274.5, 2.5, 0, 1, "sur" },

	-- Chambre du maître
	{ "Coiffeuse", "Etage", "Chambre1", 13, 0, 0, 1 },
	{ "Secretaire", "Etage", "Chambre1", 87.5, 0, 0, 1 },
	{ "FenetreRideaux", "Etage", "Chambre1", 75, 0, 0, 1, 0 },
	{ "FauteuilBascule", "Etage", "Chambre1", 75, 11, 0.3, 1, "milieu" },
	{ "Bibliotheque", "Etage", "Chambre1", 0, 22, 1, 0 },
	{ "PileLivres", "Etage", "Chambre1", 3, 30.5, 1, -0.2, "milieu" },
	{ "Paravent", "Etage", "Chambre1", 20, 66, 0.6, -0.8, "milieu" },
	{ "Cheminee", "Etage", "Chambre1", 142, 57, -1, 0 },
	{ "Fauteuil", "Etage", "Chambre1", 124, 50, 1, 0.5, "milieu" },
	{ "Gueridon", "Etage", "Chambre1", 123, 62, 0, 1, "milieu" },
	{ "Cadres", "Etage", "Chambre1", 32, 79, 0, -1, 7 },
	{ "Applique", "Etage", "Chambre1", 52, 79, 0, -1, 9 },
	{ "Applique", "Etage", "Chambre1", 92, 79, 0, -1, 9 },
	-- Coin lecture en haut de l'escalier
	{ "Bibliotheque", "Etage", "CouloirNord", 142, 26, 1, 0 },
	{ "Bibliotheque", "Etage", "CouloirNord", 142, 36, 1, 0 },
	{ "FenetreRideaux", "Etage", "CouloirNord", 166, 0, 0, 1, 0 },
	{ "Fauteuil", "Etage", "CouloirNord", 154, 12, 0.5, 1, "milieu" },
	{ "Gueridon", "Etage", "CouloirNord", 162, 11, 0, 1, "milieu" },
	{ "LampeHuile", "Etage", "CouloirNord", 162.6, 11, 0, 1, "sur" },
	{ "PileLivres", "Etage", "CouloirNord", 145, 18, 1, 0.4, "milieu" },
	{ "Globe", "Etage", "CouloirNord", 147, 48, 0, 1, "milieu" },
	-- Salle de billard
	{ "Bibliotheque", "Etage", "SalleDeJeux1", 255, 42, 1, 0 },
	{ "FenetreRideaux", "Etage", "SalleDeJeux1", 336, 0, 0, 1, 0 },
	{ "Fauteuil", "Etage", "SalleDeJeux1", 352, 66, -0.7, -0.7, "milieu" },
	{ "Gueridon", "Etage", "SalleDeJeux1", 343, 72, 0, -1, "milieu" },
	{ "Tapisserie", "Etage", "SalleDeJeux1", 362, 57, -1, 0, 7 },
	{ "Globe", "Etage", "SalleDeJeux1", 268, 71, 0, -1, "milieu" },
	{ "Applique", "Etage", "SalleDeJeux1", 285, 79, 0, -1, 9 },
	-- Couloir de l'étage
	{ "PorteManteau", "Etage", "Couloir", 356, 120, -1, 0, "milieu" },
	{ "Applique", "Etage", "Couloir", 97.5, 79, 0, 1, 9 },
	{ "Applique", "Etage", "Couloir", 50, 139, 0, -1, 9 },
	{ "Applique", "Etage", "Couloir", 130, 139, 0, -1, 9 },
	{ "Applique", "Etage", "Couloir", 260, 79, 0, 1, 9 },
	{ "Applique", "Etage", "Couloir", 319, 139, 0, -1, 9 },
	{ "Cadres", "Etage", "Couloir", 54.5, 79, 0, 1, 7 },
	{ "Tapisserie", "Etage", "Couloir", 80, 139, 0, -1, 6 },
	{ "Canape", "Etage", "Couloir", 175, 139, 0, -1 },
	{ "Secretaire", "Etage", "Couloir", 291, 79, 0, 1 },
	{ "Chaise", "Etage", "Couloir", 292, 86.5, -0.3, -1, "milieu" },
	-- Salle d'eau et toilettes de l'étage
	{ "FenetreRideaux", "Etage", "SalleDeBain", 0, 156, 1, 0, 0 },
	{ "Paravent", "Etage", "SalleDeBain", 12, 189, 0, -1, "milieu" },
	{ "PanierLinge", "Etage", "SalleDeBain", 58, 144, -1, 0.5, "milieu" },
	{ "PanierLinge", "Etage", "WC", 68, 144, 1, 0.5, "milieu" },
	-- Grenier
	{ "LampeHuile", "Etage", "SalleStockage", 147.5, 149.5, 0, 1, "sur" },
	{ "Gravats", "Etage", "SalleStockage", 217, 154, 0.4, 1, "milieu" },
	{ "CageOiseaux", "Etage", "SalleStockage", 212, 216, 0, -1, "milieu" },
	{ "Paravent", "Etage", "SalleStockage", 157, 148, 0, 1, "milieu" },
	{ "PileLivres", "Etage", "SalleStockage", 222, 219, 0, -1, "milieu" },
	-- Chambre des invités
	{ "Coiffeuse", "Etage", "Chambre2", 255, 191, 1, 0 },
	{ "CageOiseaux", "Etage", "Chambre2", 260, 156, 1, 0.3, "milieu" },
	{ "Gueridon", "Etage", "Chambre2", 308.5, 169, -1, 0, "milieu" },
	-- Chambre d'enfant
	{ "Berceau", "Etage", "SalleDeJeux2", 321, 154, 1, 0.3, "milieu" },
	{ "MaisonPoupee", "Etage", "SalleDeJeux2", 362, 184, -1, 0 },
	{ "FauteuilBascule", "Etage", "SalleDeJeux2", 354, 199, -0.8, -0.6, "milieu" },
	{ "PileLivres", "Etage", "SalleDeJeux2", 324, 203, 0, -1, "milieu" },
	{ "LampeHuile", "Etage", "SalleDeJeux2", 336.5, 142, 0, 1, "sur" },
}

for _, d in mobilier:GetDescendants() do
	if d:IsA("Model") and d:GetAttribute("PoseParDecor") == true then
		d:Destroy()
	end
end

local murs = RaycastParams.new()
murs.FilterType = Enum.RaycastFilterType.Include
murs.FilterDescendantsInstances = { workspace.Manoir }
local meubles = RaycastParams.new()
meubles.FilterType = Enum.RaycastFilterType.Include
meubles.FilterDescendantsInstances = { mobilier }

local function demi(modele, sens) -- demi-taille du modèle le long d'une direction du monde
	local cf, taille = modele:GetBoundingBox()
	local v = cf:VectorToObjectSpace(sens)
	return cf.Position, (math.abs(v.X) * taille.X + math.abs(v.Y) * taille.Y + math.abs(v.Z) * taille.Z) / 2
end

local function poser(pose)
	local nom, etage, piece, x, z, dx, dz, mode = table.unpack(pose, 1, 8)
	local sens = Vector3.new(dx, 0, dz).Unit
	local sol = SOL[etage]
	local modele = rayons[nom]:Clone()
	if PETIT[nom] then
		modele.PrimaryPart.CanCollide, modele.PrimaryPart.CanQuery = false, false
	end
	modele:PivotTo(CFrame.lookAlong(Vector3.new(x, sol, z), sens))
	if mode ~= "milieu" and mode ~= "sur" then
		local depart = Vector3.new(x, sol + 11, z) + sens * 6
		local mur = workspace:Raycast(depart, -sens * 12, murs)
		if not mur then
			warn(("[PoserDecor] pas de mur derrière %s (%s, %d, %d) : non posé"):format(nom, piece, x, z))
			return false
		end
		local centre, profondeur = demi(modele, sens)
		modele:TranslateBy(sens * ((mur.Position - centre):Dot(sens) + profondeur + 0.05))
	end
	local centre, hauteur = demi(modele, Vector3.yAxis)
	local bas = sol + (if type(mode) == "number" then mode else 0)
	if mode == "sur" then
		local dessous = workspace:Raycast(Vector3.new(x, sol + 12, z), Vector3.yAxis * -12, meubles)
		if not dessous then
			warn(("[PoserDecor] rien sous %s (%s, %d, %d) : non posé"):format(nom, piece, x, z))
			return false
		end
		bas = dessous.Position.Y
	end
	modele:TranslateBy(Vector3.yAxis * (bas - (centre.Y - hauteur)))
	local dossier = mobilier[etage]:FindFirstChild(piece)
	if not dossier then -- CouloirNord n'avait aucun meuble
		dossier = Instance.new("Folder")
		dossier.Name = piece
		dossier.Parent = mobilier[etage]
	end
	modele:SetAttribute("PoseParDecor", true)
	modele.Parent = dossier
	return true
end

local poses = 0
for _, pose in POSES do
	if poser(pose) then
		poses += 1
	end
end

-- ==================== 3. Teintes et aspirateur ====================
-- Lustres : même force partout, seule la couleur change (couloirs et hall gardent l'orange d'origine : 255, 165, 85)
local TEINTES = {
	RdC = {
		SalleDeVie = { 255, 150, 72 }, Cuisine = { 255, 190, 115 }, Stockage = { 215, 185, 130 }, Garage = { 175, 190, 205 },
		SalleAManger = { 255, 138, 70 }, WC = { 190, 215, 185 }, SalleDeBains = { 185, 215, 205 },
	},
	Etage = {
		Chambre1 = { 255, 135, 95 }, SalleDeJeux1 = { 180, 215, 140 }, SalleDeBain = { 185, 215, 205 }, WC = { 190, 215, 185 },
		SalleStockage = { 170, 180, 215 }, Chambre2 = { 225, 160, 190 }, SalleDeJeux2 = { 240, 170, 165 },
	},
}
for etage, pieces in TEINTES do
	for piece, c in pieces do
		for _, m in mobilier[etage][piece]:GetChildren() do
			if m.Name == "Lustre" then
				for _, l in m:GetDescendants() do
					if l:IsA("PointLight") then
						l.Color = Color3.fromRGB(c[1], c[2], c[3])
					end
				end
			end
		end
	end
end

local aspirateur = mobilier.RdC.Stockage.Aspirateur
if not ServerStorage.Sauvegardes:FindFirstChild("Aspirateur_avant_Decor") then
	local copie = aspirateur:Clone()
	copie.Name = "Aspirateur_avant_Decor"
	copie.Parent = ServerStorage.Sauvegardes
end
local p = aspirateur:GetPivot()
aspirateur:PivotTo(p.Rotation + Vector3.new(208, p.Y, 44)) -- il gênait la visée du balai (205, 28)

for nom, xz in { Cuisine = Vector2.new(103, 45), Etage_SalleDeJeux1 = Vector2.new(286, 42) } do
	local point = workspace.PointsPatrouille[nom]
	point.Position = Vector3.new(xz.X, point.Position.Y, xz.Y)
end

print(("[PoserDecor] %d objets posés sur %d"):format(poses, #POSES))
