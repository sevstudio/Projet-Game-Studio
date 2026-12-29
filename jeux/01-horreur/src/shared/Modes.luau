--!strict
--[[
	Rôle    : réglages des trois modes de difficulté, une table par mode. C'est ICI qu'on les ajuste.
	          Facile garde le monstre tel qu'il est (Server/Monstre/Reglages) : toutes ses valeurs
	          sont neutres. Le mode du manoir est l'attribut « Mode » de workspace, écrit par le serveur
	          (LobbyZones) au départ d'un groupe ; sans attribut, c'est Facile.
	          Pour tester sans la cour : poser workspace « Mode » = "Normal" ou "Difficile".
Origine : ÉCRIT PAR CLAUDE
Auteur  : Romain Lesur
Date    : 2026-12-10 (modifié : 2026-12-29, Normal moins précis, aide en Facile, rythme garanti)
]]

export type Mode = {
	nom: string,
	rayonEcouteTache: number, -- studs : un bruit de NETTOYAGE est entendu jusque-là, même hors de sa portée normale (0 = non)
	tempsReaction: number,    -- secondes figé avant de partir, pour un bruit de nettoyage hors de sa portée normale
	vitesseAppel: number,     -- studs/s pour s'y rendre (marche du joueur : 16)
	vitesse: number,          -- multiplie TOUTES les vitesses du monstre (sprint du joueur : 32)
	rayonRode: number,        -- studs : ses points de patrouille sont pris autour d'un joueur (0 = tout le manoir)
	aideDerniereTache: boolean, -- flèche vers une tache restante (Reglages.SEUIL_AIDE_TACHES et DELAI_AIDE_TACHE, Taches/AideDerniereTache)
	-- « Appel » = bruit de nettoyage hors de sa portée normale. Valeurs neutres : 0, 0, 0, 1, 1
	imprecisionAppelMin: number, -- studs : pour un appel, il va fouiller à cette distance de la tache au moins...
	imprecisionAppelMax: number, -- ... et à celle-ci au plus (0 = même précision qu'un bruit proche)
	delaiAppels: number,      -- secondes minimum entre deux appels
	vue: number,              -- multiplie sa portée de vue et sa sensation de proximité (Monstre/Perception)
	recherche: number,        -- multiplie la durée max de ses fouilles (DUREE_RECHERCHE_MAX)
	fouilleArmoires: number,  -- chance (0 à 1) qu'il ouvre une armoire occupée en fouillant près d'elle, sans avoir vu entrer
	delaiPassage: number,     -- secondes sans passer près d'un joueur avant qu'il aille patrouiller dans sa zone (Ménage)
}

local MODES: { [string]: Mode } = {
	Facile = table.freeze({
		nom = "Facile",
		rayonEcouteTache = 0,
		tempsReaction = 0,
		vitesseAppel = 0,
		vitesse = 1,
		rayonRode = 0,
		aideDerniereTache = true,
		imprecisionAppelMin = 0,
		imprecisionAppelMax = 0,
		delaiAppels = 0,
		vue = 1,
		recherche = 1,
		fouilleArmoires = 0,
		delaiPassage = 100,
	}),
	-- Mesuré le 2026-12-29 dans Studio (vrai monstre, joueur simulé et immobile devant chaque tache) :
	-- 25 nettoyages, 200 s : 2 joueurs repérés, 4 passages à moins de 45 studs (un toutes les 50 s environ).
	Normal = table.freeze({
		nom = "Normal",
		rayonEcouteTache = 90,        -- le manoir fait environ 300 studs de large : loin de lui, on est tranquille
		tempsReaction = 6,            -- 6 s + trajet à 9 studs/s depuis au moins 40 studs : on a le temps de finir
		vitesseAppel = 9,
		vitesse = 1,
		rayonRode = 0,
		aideDerniereTache = true,
		imprecisionAppelMin = 15,     -- il va dans la zone, pas sur le joueur : il passe près de lui, puis fouille
		imprecisionAppelMax = 25,
		delaiAppels = 22,
		vue = 0.85,                   -- 50 -> 42 studs, poursuite 65 -> 55, proximité 10 -> 8,5
		recherche = 0.6,              -- 20 -> 12 s
		fouilleArmoires = 0.25,
		delaiPassage = 75,
	}),
	Difficile = table.freeze({
		nom = "Difficile",
		rayonEcouteTache = math.huge,
		tempsReaction = 6,
		vitesseAppel = 9,
		vitesse = 1.15,               -- poursuite 24 -> 27,6 : le sprint (32) le sème encore
		rayonRode = 100,              -- le manoir fait environ 300 studs de large
		aideDerniereTache = true,
		imprecisionAppelMin = 0,
		imprecisionAppelMax = 0,
		delaiAppels = 0,
		vue = 1,
		recherche = 1,
		fouilleArmoires = 0.5,
		delaiPassage = 60,
	}),
}

local DEFAUT = "Facile"

local Modes = {
	ORDRE = table.freeze({ "Facile", "Normal", "Difficile" }),
	DEFAUT = DEFAUT,
	ATTRIBUT = "Mode", -- sur workspace
}

function Modes.existe(nom: unknown): boolean
	return type(nom) == "string" and MODES[nom] ~= nil
end

function Modes.courant(): Mode
	local nom = workspace:GetAttribute(Modes.ATTRIBUT)
	return if type(nom) == "string" and MODES[nom] then MODES[nom] else MODES[DEFAUT]
end

return table.freeze(Modes)
