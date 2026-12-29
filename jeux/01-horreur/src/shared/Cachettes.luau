--!strict
--[[
	Rôle    : réglages des armoires où se cacher (modèles « Armoire » sous Workspace.Mobilier).
	          Règle du jeu : caché, on est invisible, MAIS l'air manque au bout de DUREE_MAX, et le monstre
	          ouvre l'armoire s'il t'a vu entrer, ou par chance quand il fouille la pièce (Modes.fouilleArmoires).
	          Les portes tremblent avant : on peut encore sortir en courant.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

return table.freeze({
	NOM_MODELE = "Armoire",
	ATTRIBUT = "Cache",             -- sur le Player : CFrame de ses yeux quand il est caché (nil sinon)
	ATTRIBUT_FIN = "CacheFin",      -- sur le Player : heure serveur où l'air manque
	ATTRIBUT_SECOUE = "Secouee",    -- sur l'armoire : ses portes tremblent
	ATTRIBUT_FOUILLE = "Fouille",   -- sur MonstreRodin : Vector3 de l'armoire qu'il ouvre (nil sinon)

	MAINTIEN = 0.35,
	DISTANCE = 9,                   -- studs pour l'invite
	DUREE_MAX = 25,                 -- secondes d'air
	ALERTE_AIR = 8,                 -- dernières secondes : la vue s'assombrit, le cœur bat
	DELAI_RETOUR = 6,               -- secondes avant de pouvoir se recacher
	PORTEE_SORTIE_FORCEE = 45,      -- à bout de souffle, il tousse : bruit entendu à cette portée
	STADE_SORTIE_FORCEE = 3,        -- ... et il y réagit comme à une course (stades de Shared/Bruit/ReglagesBruit)

	DISTANCE_TEMOIN = 60,           -- studs : plus près et sans mur entre eux, le monstre l'a vu entrer
	DISTANCE_FOUILLE = 13,          -- studs entre le monstre et le devant de l'armoire pour l'ouvrir
	DISTANCE_FOUILLE_JOUEUR = 7,    -- idem quand un joueur est le monstre : il doit se coller à l'armoire
	DUREE_FOUILLE_VU = 1.2,         -- secondes de portes qui tremblent s'il t'a vu entrer
	DUREE_FOUILLE = 2.4,            -- ... s'il fouille au hasard, ou si un joueur est le monstre
	RECUL = 6.5,                    -- studs devant l'armoire : où l'on ressort
})
