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
	plot = nil, -- tuile répétée (un plot) pour les bandeaux et les cartes
}

return Images
