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
	gemme = "rbxassetid://123222860077740", -- boutique en Robux
	chance = "rbxassetid://128928823687549",
	calendrier = "rbxassetid://131827407784634",
	rebirth = "rbxassetid://111763910926199",
	admin = "rbxassetid://108280161102134",
	reglages = "rbxassetid://95578746870147", -- écrou des paramètres
}

return Images
