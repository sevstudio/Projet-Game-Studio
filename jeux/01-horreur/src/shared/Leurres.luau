--!strict
--[[
	Rôle    : réglages des leurres : les objets du manoir qu'un joueur déclenche pour attirer le monstre ailleurs.
	          La clé de TYPES est le NOM du modèle sous Workspace.Mobilier : poser une horloge de plus suffit.
	          Lu par server/Leurres.server (invites, bruit) et client/Leurres.client (son, lumière).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

export type Leurre = {
	action: string,   -- texte de l'invite
	objet: string,
	annonce: string,  -- dit au joueur qui l'a déclenché
	delai: number,    -- secondes avant le bruit : le temps de s'éloigner
	duree: number,    -- secondes de bruit : le monstre y est attiré tant qu'il dure
	portee: number,   -- studs (x MULTIPLICATEUR_NETTOYAGE du monstre, 200 au plus)
	son: string,      -- clé de Shared/Sons
}

local TYPES: { [string]: Leurre } = {
	Horloge = { action = "Remonter", objet = "Horloge", annonce = "L'horloge va sonner. Éloigne-toi !",
		delai = 8, duree = 10, portee = 110, son = "LEURRE_HORLOGE" },
	Gramophone = { action = "Lancer le disque", objet = "Gramophone", annonce = "La musique va l'attirer. Éloigne-toi !",
		delai = 4, duree = 16, portee = 120, son = "LEURRE_GRAMOPHONE" },
	Piano = { action = "Frapper les touches", objet = "Piano", annonce = "Il a dû l'entendre. File !",
		delai = 0, duree = 3, portee = 140, son = "LEURRE_PIANO" },
	Casseroles = { action = "Renverser", objet = "Casseroles", annonce = "Quel vacarme ! File !",
		delai = 0, duree = 3, portee = 130, son = "LEURRE_CASSEROLES" },
	CoffreJouets = { action = "Remonter", objet = "Boîte à musique", annonce = "La berceuse va jouer. Éloigne-toi !",
		delai = 6, duree = 10, portee = 100, son = "LEURRE_COFFRE" },
}

return table.freeze({
	TYPES = TYPES,
	MAINTIEN = 1.2,         -- secondes à tenir la touche : on s'expose un instant
	DISTANCE = 9,           -- studs pour l'invite
	RECHARGE_OBJET = 90,    -- secondes avant de resservir du même objet
	RECHARGE_EQUIPE = 30,   -- secondes avant d'utiliser n'importe quel autre leurre : on ne le promène pas sans fin
	PERIODE_BRUIT = 2,      -- un bruit toutes les 2 s tant que l'objet sonne
	VOLUME = 0.9,
	DISTANCE_SON_MAX = 220, -- studs : on l'entend sonner de loin
})
