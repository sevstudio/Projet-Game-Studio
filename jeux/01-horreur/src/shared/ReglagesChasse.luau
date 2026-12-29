--!strict
--[[
	Rôle    : tous les chiffres du mode Chasse : manches, jauge de ménage, vies d'équipe, rythme des taches.
	          equilibre(proies, facteur) donne l'objectif d'une manche selon le nombre de proies. « facteur » suit les
	          résultats du serveur (Chasse.server) : les proies gagnent, l'objectif monte ; elles perdent, il baisse.
	          Lu par server/Chasse, server/LobbyZones et les écrans du client.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local R = {
	JOUEURS_MIN = 2,
	JOUEURS_MAX = 16,
	CHOIX_JOUEURS = table.freeze({ 2, 4, 8, 12, 16 }), -- boutons du cercle rouge
	DELAI_CERCLE = 40,        -- secondes de décompte dans le lobby : plus de monde à réunir qu'au ménage
	ATTENTE = 45,             -- secondes à attendre ceux qui sont encore dans l'intro
	AVANCE = 15,              -- début de manche : le monstre reste cloué sur place
	DUREE = 240,              -- secondes d'une manche, avance comprise ; au bout, le monstre gagne
	PAUSE = 20,               -- entre deux manches : résultat, achat, retour au lobby

	-- Jauge : ce que vaut une tache nettoyée (le slime des murs prend deux fois plus de temps)
	VALEUR = table.freeze({ Sol = 1, Mur = 2 }),
	SURPLUS = 1.6,            -- il apparaît plus de taches qu'il n'en faut : on choisit où aller
	TACHES_MAX = 8,           -- sales en même temps (10 emplacements dans la place)
	REPOS_TACHE = 15,         -- secondes avant qu'un emplacement nettoyé se resalisse
	DELAI_VIDE = 3,           -- plus rien à nettoyer : la suivante arrive au plus tard dans 3 s
	ECART_HASARD = 0.4,       -- +/- 40 % sur l'intervalle entre deux taches

	-- Ajustement après chaque manche
	PAS_FACTEUR = 0.12,
	FACTEUR_MIN = 0.6,
	FACTEUR_MAX = 1.6,

	-- Joueur devenu le monstre, en Chasse comme en Ménage (server/PouvoirsMonstre, client/PouvoirsMonstre)
	BRUIT_PORTEE = 120,       -- studs : course et ménage des proies qu'il « entend »
	BRUIT_DECALAGE_MIN = 8,   -- la position envoyée est fausse de 8 à 14 studs
	BRUIT_DECALAGE_MAX = 14,
	BRUIT_PERIODE = 1.5,      -- secondes minimum entre deux signalements d'une même proie
	BRUIT_AFFICHAGE = 1.5,    -- secondes du trait rouge au bord de l'écran
	BRUIT_TRAITS_MAX = 3,
	BRUIT_PRES = 40,          -- plus près : trait épais
	HURLEMENT_RECHARGE = 30,
	HURLEMENT_PORTEE = 60,
	HURLEMENT_AVERTISSEMENT = 1.2, -- les proies ont ce temps pour s'immobiliser
	HURLEMENT_REVELATION = 2.5,
	HURLEMENT_MOUVEMENT = 0.75,    -- studs parcourus dans le dernier quart de seconde : « il bouge »
	HURLEMENT_CLAVIER = Enum.KeyCode.R,
	HURLEMENT_MANETTE = Enum.KeyCode.ButtonR1, -- libre : le monstre n'a plus d'outils à faire défiler
}

export type Equilibre = { objectif: number, vies: number, depart: number, intervalle: number }

-- non vérifié avec de vrais joueurs : point de départ, corrigé ensuite par « facteur »
function R.equilibre(proies: number, facteur: number): Equilibre
	local n = math.clamp(proies, 1, R.JOUEURS_MAX - 1)
	local objectif = math.max(3, math.round((4 + 2.2 * n) * facteur))
	return {
		objectif = objectif,
		vies = 2 + n,                                 -- partagées : personne n'est éliminé avant la fin
		depart = math.min(2 + math.ceil(n / 2), R.TACHES_MAX),
		intervalle = (R.DUREE - R.AVANCE) / (objectif * R.SURPLUS / 1.4), -- 1,4 : valeur moyenne d'une tache
	}
end

function R.facteurSuivant(facteur: number, proiesGagnent: boolean): number
	return math.clamp(facteur * (1 + (if proiesGagnent then R.PAS_FACTEUR else -R.PAS_FACTEUR)), R.FACTEUR_MIN, R.FACTEUR_MAX)
end

-- Place du joueur n° rang dans le hall, autour du SpawnLocation : rangs de quatre
function R.place(rang: number): CFrame
	local colonne, ligne = (rang - 1) % 4, (rang - 1) // 4
	return CFrame.new((colonne - 1.5) * 4, 4, (ligne - 1.5) * 4)
end

do -- auto-vérification
	local seul, plein = R.equilibre(1, 1), R.equilibre(15, 1)
	assert(seul.objectif == 6 and seul.vies == 3 and plein.objectif == 37 and plein.vies == 17, "ReglagesChasse.equilibre faux")
	-- les emplacements suffisent-ils à 16 ? un emplacement resservi toutes les « 10 x intervalle » secondes
	assert(plein.intervalle * 10 > R.REPOS_TACHE + 11, "ReglagesChasse : pas assez d'emplacements pour ce rythme")
	assert(R.facteurSuivant(1.6, true) == 1.6 and R.facteurSuivant(1, false) == 0.88, "ReglagesChasse.facteurSuivant faux")
end

return R
