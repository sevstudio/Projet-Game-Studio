--[[
	Rôle    : outil d'atelier (jamais requis par le jeu, hors arbre Rojo) : pose dans le manoir les armoires où se
	          cacher et les gramophones qui attirent le monstre, contre des pans de mur libres mesurés le 2026-12-29
	          (9 studs de large, 6 studs dégagés devant, ni meuble ni tache).
	          Modèles : ServerStorage.MobilierModeles.Armoire et .Gramophone. Le jeu les reconnaît à leur NOM
	          (Shared/Cachettes, Shared/Leurres) : une armoire ajoutée à la main sous Workspace.Mobilier marche aussi.
	          Relançable : ne retire que ce qu'il a posé (attribut « PoseParScript »).
	          Usage : coller dans la barre de commande en mode Edit, puis enregistrer la place.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ServerStorage = game:GetService("ServerStorage")

local RDC, ETAGE = 0.3, 33 -- hauteur du sol
local ECHELLE = { Armoire = 1.35, Gramophone = 1 }

-- { modèle, étage, pièce, point au pied du mur (x, z), sens vers la pièce (x, z) }
local POSES = {
	{ "Armoire", "RdC", "SalleDeVie", 69, 0.9, 0, 1 },
	{ "Armoire", "RdC", "Stockage", 161, 33, 1, 0 },
	{ "Armoire", "RdC", "SalleAManger", 0.9, 180, 1, 0 },
	{ "Armoire", "RdC", "Couloir", 333, 79.7, 0, 1 },
	{ "Armoire", "RdC", "Couloir", 51, 138.2, 0, -1 },
	{ "Armoire", "RdC", "Garage", 361.4, 21, -1, 0 },
	{ "Armoire", "Etage", "Chambre1", 0.9, 57.4, 1, 0 },
	{ "Armoire", "Etage", "Chambre2", 311.5, 179.2, -1, 0 },
	{ "Armoire", "Etage", "SalleDeJeux1", 296.4, 0.9, 0, 1 },
	{ "Armoire", "Etage", "SalleDeJeux2", 313.3, 173.2, 1, 0 },
	{ "Armoire", "Etage", "SalleStockage", 181.5, 222.2, 0, -1 },
	{ "Armoire", "Etage", "Couloir", 229.1, 138.2, 0, -1 },
	{ "Gramophone", "RdC", "SalleDeVie", 88.3, 45, -1, 0 },
	{ "Gramophone", "RdC", "SalleAManger", 54, 219.6, 0, -1 },
	{ "Gramophone", "Etage", "Chambre2", 255.5, 179.2, 1, 0 },
}

for _, d in workspace.Mobilier:GetDescendants() do
	if d:IsA("Model") and d:GetAttribute("PoseParScript") == true then
		d:Destroy()
	end
end

for _, pose in POSES do
	local nom, etage, piece, x, z, dx, dz = table.unpack(pose)
	local modele = ServerStorage.MobilierModeles[nom]:Clone()
	local sens = Vector3.new(dx, 0, dz)
	modele:ScaleTo(ECHELLE[nom])
	local pivot = modele:GetPivot().Position
	modele:PivotTo(CFrame.lookAt(pivot, pivot + sens)) -- la face avant des deux modèles regarde vers -Z local
	local boite, taille = modele:GetBoundingBox()
	local profondeur = math.abs(boite:VectorToObjectSpace(sens):Dot(taille)) / 2
	local sol = if etage == "RdC" then RDC else ETAGE
	modele:TranslateBy(Vector3.new(x, sol + taille.Y / 2, z) + sens * (profondeur + 0.1) - boite.Position)
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.CollisionFidelity = Enum.CollisionFidelity.Box
		end
	end
	modele:SetAttribute("PoseParScript", true)
	modele.Parent = workspace.Mobilier[etage][piece]
end
print(("[PoserArmoires] %d objets posés"):format(#POSES))
