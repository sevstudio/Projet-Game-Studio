--!strict
--[[
	Rôle    : tous les chiffres des taches de ménage (saletés du manoir) au même endroit.
	          Une tache du dossier Workspace.Taches porte seulement l'attribut « TypeTache »
	          (« Sol » ou « Mur ») ; le serveur (Taches/Taches.server) lui applique au démarrage
	          les valeurs ci-dessous (DureeNettoyage, FacteurBruit, tag Nettoyable) : changer un
	          chiffre ici suffit, sans toucher aux objets de Studio.
	          Les durées sont données pour le balai (vitesse 1) ; l'aspirateur les divise par sa
	          vitesseNettoyage (voir Outils/DefinitionsOutils). Ajouter un type de tache = ajouter
	          une entrée dans TYPES. Partagé entre le serveur et le client.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-25 (modifié : 2026-12-29, part de taches actives, taches du sol plus visibles)
]]

export type TypeTache = {
	duree: number,        -- secondes de nettoyage au balai
	facteurBruit: number, -- multiplie la portée du bruit de l'outil
}

local TYPES: { [string]: TypeTache } = {
	-- éclaboussure sombre au sol : on balaie, c'est court
	Sol = table.freeze({ duree = 6, facteurBruit = 1 }),
	-- slime vert qui coule sur un mur : il faut frotter, c'est la tache la plus longue et la plus bruyante
	Mur = table.freeze({ duree = 11, facteurBruit = 1.3 }),
}

local ATTRIBUT_MULTIPLICATEUR = "MultiplicateurDuree" -- facultatif sur une tache : 0,7 = 30 % plus courte, 1,5 = 50 % plus longue
local MULTIPLICATEUR_MIN = 0.25
local MULTIPLICATEUR_MAX = 4

-- Définition d'un type de tache, ou nil si le nom n'est pas un texte connu
local function obtenirType(nom: unknown): TypeTache?
	if type(nom) ~= "string" then
		return nil
	end
	return TYPES[nom]
end

-- Multiplicateur de durée d'une tache : 1 par défaut ; une valeur fausse (pas un nombre, NaN) vaut 1,
-- une valeur hors limites est ramenée dans [MULTIPLICATEUR_MIN, MULTIPLICATEUR_MAX]
local function multiplicateurDe(objet: Instance): number
	local valeur = objet:GetAttribute(ATTRIBUT_MULTIPLICATEUR)
	if type(valeur) ~= "number" or valeur ~= valeur then
		return 1
	end
	return math.clamp(valeur, MULTIPLICATEUR_MIN, MULTIPLICATEUR_MAX)
end

return table.freeze({
	-- Où et comment reconnaître les taches
	NOM_DOSSIER = "Taches",                -- Workspace.Taches (sous-dossiers par étage et par pièce)
	ATTRIBUT_TYPE = "TypeTache",           -- sur chaque tache : une clé de TYPES
	ATTRIBUT_MULTIPLICATEUR = ATTRIBUT_MULTIPLICATEUR,

	-- Compteurs écrits par le serveur sur le dossier Workspace.Taches (lecture : tests, futur TaskManager)
	ATTRIBUT_TOTAL = "Total",
	ATTRIBUT_RESTANTES = "Restantes",

	-- Part des taches tirées au hasard pour une partie ; les autres commencent propres (Taches/Taches.server).
	-- 10 taches posées dans la place -> 7 à nettoyer. 1 = toutes.
	PART_ACTIVES = 0.65,

	-- Avertissement du joueur : MonstreIA pose cet attribut booléen sur le Player tant que le monstre
	-- vient voir le bruit que CE joueur fait en nettoyant ; le client (Taches/AvertissementBruit) l'affiche.
	ATTRIBUT_AVERTISSEMENT = "MonstreAttire",
	MESSAGE_AVERTISSEMENT = "Ton bruit a été entendu : il approche !",
	DUREE_MESSAGE = 4, -- secondes d'affichage du message

	-- Visibilité dans le manoir sombre (client/Taches/VisibiliteTaches) : halo et contour par type de tache
	VISIBILITE = table.freeze({
		Sol = table.freeze({ couleur = Color3.fromRGB(255, 120, 70), lumiere = 3.5, portee = 18, contour = 0 }),
		Mur = table.freeze({ couleur = Color3.fromRGB(110, 255, 80), lumiere = 1.6, portee = 11, contour = 0.5 }),
	}), -- lumiere = Brightness, portee = studs, contour = transparence du contour (1 = invisible)
	PULSATION_PERIODE = 2.6,  -- secondes par battement du halo : lent, moins d'un par seconde (accessibilité)
	PULSATION_FORCE = 0.35,   -- part de lumière perdue au creux ; pas de battement si « réduire les animations »

	-- Aspect plus doux (client/Taches/AspectTaches, visuel seulement). Sol : anneaux du centre vers le bord,
	-- chacun plus transparent et un peu plus bas que le précédent (les morceaux d'un même anneau ont le même
	-- aspect : pas de scintillement là où ils se chevauchent). Mur : slime translucide et brillant.
	ASPECT = table.freeze({
		SOL_TRANSPARENCES = table.freeze({ 0, 0, 0.15, 0.3 }), -- du centre au bord ; centre opaque : le contour (Highlight) ignore les parties transparentes
		SOL_MARCHE = 0.006,       -- studs entre deux anneaux (le centre au-dessus)
		SOL_REFLECTANCE = 0.06,   -- un peu mouillé
		MUR_TRANSPARENCE = 0.12,  -- corps du slime
		MUR_TRANSPARENCE_FINE = 0.3, -- reflets, éclats, gouttes, flaque
		MUR_REFLECTANCE = 0.12,
	}),

	-- Nettoyage « Doucement » : au choix du joueur, plus long mais moins bruyant
	DOUX = table.freeze({
		ATTRIBUT = "Doux",        -- posé par le serveur sur l'outil et sur la tache pendant un nettoyage doux
		DUREE = 1.7,              -- multiplie la durée
		BRUIT = 0.4,              -- multiplie la portée du bruit
		CLAVIER = Enum.KeyCode.X, -- libre, et au même endroit sur AZERTY et QWERTY
		MANETTE = Enum.KeyCode.ButtonL2, -- gâchette gauche, en face de « Nettoyer » (R2)
		DELAI_BASCULE = 0.4,      -- s entre deux bascules (sous le limiteur de débit du serveur)
		LENTEUR = 0.65,           -- vitesse des animations et du frottement
		VOLUME = 0.5,             -- multiplie le volume du frottement
	}),

	TYPES = table.freeze(TYPES),
	obtenirType = obtenirType,
	multiplicateurDe = multiplicateurDe,
})
