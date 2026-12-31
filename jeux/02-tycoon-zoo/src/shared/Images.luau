--[[
	Rôle    : images envoyées sur Roblox (nom → "rbxassetid://…"). nil = l'interface dessine
	          l'icône en code. Ne jamais inventer d'identifiant.
	          Envoyées le 30/12/2026 (assets/icones/, rendues avec outils-3d/icones.py).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Images: { [string]: string? } = {
	argent = "rbxassetid://114672599670429",
	index = "rbxassetid://137636295721230",
	reserve = "rbxassetid://135457354300200",
	cadeau = "rbxassetid://138628806081158",
	oeuf = "rbxassetid://131513533470400",
	patte = "rbxassetid://98757850660565",
	force = "rbxassetid://101958600329017",
	boutique = "rbxassetid://120021162933898",
	cran = "rbxassetid://131660765444126", -- contour en blocs, 9 parties (outils-3d/interface_voxel.py)
	plot = "rbxassetid://89185166954254", -- un plot vu de dessus, à répéter
	chance = "rbxassetid://88123884429535", -- trèfles : vert, violet (×5), doré (×10)
	chance5 = "rbxassetid://130388247121926",
	chance10 = "rbxassetid://119998395713813",
	canon = "rbxassetid://71219116695970",
	offre = "rbxassetid://77048779555138",
	rebirth = "rbxassetid://111763910926199",
	admin = "rbxassetid://108280161102134",
	reglages = "rbxassetid://95578746870147", -- écrou des paramètres
	-- éclat animé des grandes annonces, 4 images par planche (outils-3d/eclat.py)
	eclat1 = "rbxassetid://86280657572189",
	eclat2 = "rbxassetid://122167284584372",
	eclat3 = "rbxassetid://105377669348378",
	eclat4 = "rbxassetid://83168394694905",
}

return Images
