--[[
	Rôle    : sons utilisés par le tycoon zoo (joués par client/Audio). Premier bloc : identifiants copiés
	          du jeu 1. Second bloc : bibliothèque gratuite de Roblox, catalogues sous licence seulement
	          (Pro Sound Effects, APM Music, Roblox). Dernier bloc : nos sons du lancer, fabriqués par
	          outils-son/sons.py et envoyés sur Roblox. N'en inventer aucun ; crédits dans le coffre.
	Origine : RÉUTILISÉ de jeux/01-horreur/src/shared/Sons.luau, puis ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

return {
	CLIC = "rbxassetid://9125654847",
	REUSSITE = "rbxassetid://86006113057568", -- TACHE_TERMINEE
	MUSIQUE_REVELATION = "rbxassetid://9045489028", -- boîte à musique, coupée court
	REVEIL = "rbxassetid://9116737135", -- couvercle de métal qui tombe
	TONNERRE = "rbxassetid://79603098912814", -- détonation de la catapulte
	PORTE_CLAQUE = "rbxassetid://97574673305981", -- atterrissage, réveil
	COEUR = "rbxassetid://9043365842", -- battement de cœur, boucle

	MUSIQUE_ZOO = "rbxassetid://9047837288", -- Playful Promenade (Kaptain), 144 s
	MUSIQUE_CHASSE = "rbxassetid://9046284856", -- Fun Adventure A (Sonoton Vanguard), 171 s
	OISEAUX = "rbxassetid://9112831284", -- Morning Birds 1, boucle de 36 s
	TIR = "rbxassetid://3149249837", -- Cannon_Explode (Roblox)
	IMPACT = "rbxassetid://9125869141", -- pierres qui se brisent
	PASSAGE = "rbxassetid://9126229255", -- souffle rapide
	DING = "rbxassetid://9126073001", -- note de cristal
	CAISSE = "rbxassetid://9113728049", -- tiroir-caisse
	HALTERE = "rbxassetid://9113269991", -- fonte
	COQUILLE_1 = "rbxassetid://9113959332", -- coquille d'œuf qui craque
	COQUILLE_2 = "rbxassetid://9113959071",
	COQUILLE_FIN = "rbxassetid://9113959343",
	POUF = "rbxassetid://9125640290",
	SOUFFLE = "rbxassetid://9125647212", -- souffle magique scintillant
	MAGIE = "rbxassetid://9116395085", -- grappe de carillons
	ETOILES = "rbxassetid://9119447936", -- arbre à cloches
	HARPE = "rbxassetid://1842217435", -- glissando final (KPM)
	FOULE = "rbxassetid://9120974911", -- acclamations

	BARREAU = "rbxassetid://116888620133560", -- bois creux : pas (grave), échelle, arrêt de la jauge (aigu)
	GLISSADE = "rbxassetid://93347977876733", -- sifflet qui descend dans le tube
	PRET = "rbxassetid://71818759278962", -- « clonk » du canon et deux notes
	RESSORT = "rbxassetid://76153238199062", -- cliquet qui se tend jusqu'au tir
	TIC = "rbxassetid://100679121945603", -- xylophone, un ton par cran de la jauge
	PARFAIT = "rbxassetid://107912147603571",
	BIEN = "rbxassetid://118176687609183",
	VENT = "rbxassetid://113313131834642", -- boucle de 6 s
	SOUFFLE_ZONE = "rbxassetid://83320765960974", -- une zone franchie, le corps qui s'ouvre
	CERCEAU = "rbxassetid://116991708812441",
}
