--[[
	Rôle    : tous les chiffres du tycoon zoo (nom de travail « Launch for Eggs »).
	          Source : fiche Tycoon-Zoo-Equilibrage du coffre. « CHOIX DE NUIT » = chiffre absent
	          de la fiche, décidé par Claude et noté dans JOURNAL_NUIT.md.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

return {
	NOM_JEU = "Launch for Eggs",

	-- Les trois animaux d'une zone, par rang. base = revenu/s en zone 1, chance = poids (sur 100) avant l'œuf.
	-- Revenu = base × taille × matière (Variantes) × zone × affiche.
	RARETES = {
		{ nom = "Commun", base = 1, chance = 70, couleur = Color3.fromRGB(200, 200, 200) },
		{ nom = "Rare", base = 5, chance = 25, couleur = Color3.fromRGB(70, 160, 255) },
		{ nom = "Légendaire", base = 25, chance = 5, couleur = Color3.fromRGB(255, 190, 40) },
	},
	UNIQUE = { nom = "Unique", couleur = Color3.fromRGB(255, 90, 220) }, -- rang 4 : boutique Robux et calendrier
	-- Œufs, du plus simple au plus fou. Le palier est tiré d'abord : poids = chance × (chance du lancer) ^ pente.
	-- L'animal ensuite : le poids de son rang est multiplié par rang ^ (rang - 1), ceux de la taille et de la
	-- matière par variante ^ (place dans l'ordre - 1). L'œuf laisse deviner, sans promettre.
	OEUFS = {
		{ nom = "Simple", chance = 60, pente = 0, rang = 0.4, variante = 0.6 },
		{ nom = "Joli", chance = 25, pente = 0.25, rang = 1, variante = 1 },
		{ nom = "Brillant", chance = 10, pente = 0.5, rang = 2, variante = 1.4 },
		{ nom = "Royal", chance = 4, pente = 0.75, rang = 3.5, variante = 1.7 },
		{ nom = "Légende", chance = 1, pente = 1, rang = 6, variante = 2 },
	},
	CHANCE_ZONE = 1.04, -- la chance de base monte de 4 % par zone traversée
	CHANCE_ACHAT = 0.5, -- œufs de la boutique : × la chance de la zone
	-- Mise en scène (secondes) : le serveur attend ces durées, « passer » les raccourcit.
	DUREE_TIRAGE = { 2.5, 3.2, 4.2, 5.4, 7 }, -- par palier d'œuf : la caméra glisse d'œuf en œuf
	TIRAGE_TENUE = 1.2, -- fin du tirage : arrêt sur l'œuf tiré
	TIRAGE_RESTE = 0.8, -- après « passer »
	ECLOSION_BASE = 1.5, -- l'œuf tremble BASE + PAS × palier d'œuf
	ECLOSION_PAS = 0.3,
	DUREE_ADOPTION = { 3, 3.5, 4.2, 5, 6.5 }, -- écran « IL T'ADOPTE ! » avant fermeture seule
	DUREE_SAUTILLE = 2.5, -- la créature près du joueur avant le retour
	DUREE_ANNONCE = 8, -- bandeau « Tu as fait éclore … » au zoo
	VENTE_SECONDES = 60, -- prix de vente = une minute de son revenu

	-- Progression (formules dans Progression.luau). Réglée par outils-economie/simulation.py : la relancer
	-- après tout changement. Zone 70 : 14 jours sans arrêt ne suffisent pas, même avec une chance parfaite.
	XP_BASE = 20, -- premier niveau : deux levées du premier haltère
	XP_CROISSANCE = 1.027, -- xp du niveau n = BASE × CROISSANCE^n × (1 + n / DEMI)^PUISSANCE
	XP_DEMI = 47,
	XP_PUISSANCE = 2.86,
	VITESSE_MARCHE = 31, -- studs par seconde (16 par défaut dans Roblox)
	DUREE_LEVEE = 1, -- secondes ; l'xp tombe à la fin de chaque levée
	HALTERE_GAIN = 10, -- xp par levée du premier haltère
	HALTERE_CROISSANCE = 1.2,
	HALTERE_PRIX = 40, -- prix du deuxième
	CANON_CHANCE = 1.08, -- chaque canon : chance × 1,08
	CANON_PRIX = 150,
	CANON_VITESSE = 0.02, -- chaque canon : + 2 % de vitesse de vol (canon 100 : presque × 3)
	-- Rabais des premiers achats (objets 2 à 10, haltères et canons) : sans lui le 3e haltère demandait 4 minutes.
	PRIX_DEBUT = { 0.5, 0.12, 0.15, 0.2, 0.3, 0.4, 0.55, 0.7, 0.85 },
	-- Rond « ×2 » pendant l'entraînement : gratuit, les levées vont deux fois plus vite un instant.
	X2_ATTENTE = 15, -- il revient toutes les 15 s
	X2_OFFRE = 6, -- secondes pour le toucher
	X2_DUREE = 2,
	PRIX_CROISSANCE = 2.9, -- objet i : base × CROISSANCE^(i-2) × (i-1)^PUISSANCE
	PRIX_PUISSANCE = 3.35,
	FORCE_PAR_ZONE = 10, -- niveaux de force entre deux zones
	FORCE_AFFICHEE = 1e6, -- force montrée au dernier niveau utile (zone 70) ; les niveaux restent le calcul interne
	ZONE_REVENU = 3, -- chaque zone : revenus × 3
	DEBUT_BONUS = 5, -- coup de pouce du début : × 5 en zone 1, de moins en moins, plus rien dès la zone DEBUT_ZONES
	DEBUT_ZONES = 15,
	DECOR_CRISTAL_ZONE = 5, -- zone à atteindre pour le décor d'enclos Cristal

	-- Objectifs courts, en boucle sans fin : récompense = SECONDES de revenu.
	OBJECTIFS = {
		{ genre = "lancer", total = 1 },
		{ genre = "niveau", total = 5 },
		{ genre = "achat", total = 1 },
		{ genre = "cerceau", total = 2 },
	},
	OBJECTIF_SECONDES = 15,
	OBJECTIF_MIN = 40,

	NID_JAUGE = false, -- true : il faut encore réussir une jauge au nid pour prendre l'œuf
	-- Largeur de la zone verte au nid : MAX - (MAX - BASE) × DEMI / (DEMI + force).
	-- Étroite à force 0, chaque niveau l'élargit, sans jamais atteindre MAX.
	JAUGE_NID_BASE = 0.22,
	JAUGE_NID_DEMI = 60, -- force qui fait la moitié du chemin vers MAX
	JAUGE_NID_MAX = 0.90,
	TEMPS_NID = 12,
	PART_PARFAIT = 0.35, -- part centrale de la zone verte qui compte comme « parfait »
	PERIODE_NID = 1.8,

	-- Lancer : jauge de 1 à JAUGE_MAX, il faut taper tout en haut. chance × (1 + valeur / JAUGE_MAX).
	JAUGE_MAX = 20,
	JAUGE_FAIBLE = 5, -- jusqu'à cette valeur, le tir est trop faible : on se pose une zone avant la sienne
	TEMPS_LANCER = 10, -- sans réponse : le coup part avec la valeur 1
	PERIODE_LANCER = 2.2, -- aller-retour du curseur ; il reste 0,11 s sur « 20 »
	-- Mise en scène (secondes).
	DUREE_NOIR = 0.6, -- écran noir avant de se retrouver devant son canon
	DUREE_ENTREE = 4.4, -- le personnage grimpe et se glisse dans le canon
	PAUSE_TIR = 1.3, -- entre la valeur de la jauge et le coup de feu
	VOL_BASE = 6, -- durée du vol = (BASE + PAR_ZONE × zone d'arrivée) / vitesse du canon (Economie.dureeVol)
	VOL_PAR_ZONE = 0.3,
	VOL_MIN = 6, -- jamais plus court : les trois cerceaux doivent rester atteignables
	DUREE_MARCHE = 7, -- atterrissage un poing au sol, il lève la tête, puis marche jusqu'au nid
	PASSAGE_MIN = 0.5, -- avant cela, « passer » attend
	PAUSE_PRISE = 0.3, -- entre le tirage et l'écran d'adoption
	-- Vol dirigeable : position latérale de -1 à 1.
	VOL_LARGEUR = 30, -- studs entre l'axe et le bord
	VOL_VITESSE = 1.6, -- largeurs par seconde, au plus
	DIRIGER_PAR_SECONDE = 20,
	CERCEAUX = { 0.3, 0.55, 0.8 }, -- où ils sont, en part du vol
	-- Bonus de chaque cerceau, tiré au hasard par le serveur : plus il est gros, plus il est rare (poids sur 100).
	CERCEAU_BONUS = {
		{ bonus = 0.05, poids = 40 },
		{ bonus = 0.10, poids = 27 },
		{ bonus = 0.15, poids = 17 },
		{ bonus = 0.20, poids = 10 },
		{ bonus = 0.25, poids = 6 },
	},
	CERCEAU_RAYON = 0.24, -- en largeurs (7,2 studs)
	CERCEAU_TOLERANCE = 0.06, -- marge rendue au joueur pour le réseau
	OEUF_NID_ECHELLE = 1.4,
	COMPENSATION_MAX = 0.25, -- secondes de latence rendues au joueur, au plus (ping mesuré par le serveur)

	AFFICHE_BASE = 500, -- coût du niveau n+1 = BASE × CROISSANCE^n
	AFFICHE_CROISSANCE = 1.6,
	AFFICHE_MULT = 1.10, -- revenu × 1,10 à CHAQUE niveau : c'est lui qui continue après la dernière zone
	VISITEURS_MIN = 2, -- dès le premier animal posé ; +1 par niveau d'affiche
	VISITEURS_MAX = 20, -- par zoo, pour les téléphones
	AFFICHE_MAX = 900, -- limite technique : le prix reste un nombre fini

	OEUF_SECONDES = 120,
	OEUF_PRIX_MIN = 500, -- × multiplicateur de la zone

	INVENTAIRE_PLACES = 10,

	-- Paliers d'enclos : boutons au sol successifs. zone = emplacement, places = capacité après achat.
	ENCLOS = 3, -- nombre d'enclos
	CAPACITE_DEPART = 7,
	PALIERS = {
		{ prix = 100, zone = 1, places = 8 },
		{ prix = 3e3, zone = 2, places = 3 },
		{ prix = 60e3, zone = 2, places = 5 },
		{ prix = 1.5e6, zone = 1, places = 10 },
		{ prix = 50e6, zone = 2, places = 8 },
		{ prix = 5e9, zone = 1, places = 12 },
		{ prix = 1e12, zone = 2, places = 10 },
		{ prix = 1e15, zone = 1, places = 14 },
		{ prix = 1e19, zone = 2, places = 12 },
		{ prix = 1e24, zone = 1, places = 16 },
	},
	-- Le troisième enclos, derrière les deux autres : un seul bouton, à part des paliers. Prix : ce qu'on a
	-- en arrivant au milieu du jeu (zone 35, simulation.py).
	ENCLOS3_PRIX = 3e27,
	ENCLOS3_PLACES = 12,

	-- Rebirth : on repart de zéro (argent, force, haltères, affiche, animaux normaux) contre un bonus d'argent
	-- pour toujours. Le premier à la zone REBIRTH_ZONE, chaque suivant REBIRTH_PAS zones plus loin.
	REBIRTH_ZONE = 10,
	REBIRTH_PAS = 5,
	REBIRTH_MULT = 1.5,
	REBIRTH_XP = 1.2, -- l'xp aussi : chaque tour va plus vite que le précédent
	DECOR_PART = 0.20, -- changer le décor d'une zone coûte 20 % du dernier palier de cette zone
	DECOR_PRIX_MIN = 100, -- CHOIX DE NUIT

	HORS_LIGNE_PART = 0.5,
	HORS_LIGNE_MAX = 12 * 3600,

	CADEAU_MIN = 500, -- au moins, pour un cadeau compté en secondes de revenu (calendrier, offres du jour)

	ARGENT_FIN_ZONE = 35, -- moitié du jeu : les coffres d'argent de la boutique passent aux montants de la fin

	-- Admins nommés par le créateur (server/Admin) : ils donnent seulement, avec ces limites.
	ADMIN_DONS = 20, -- par jour
	ADMIN_ARGENT_SECONDES = 6 * 3600, -- argent d'un don : au plus tant de revenu du receveur
	ADMIN_ARGENT_MIN = 1e4,
	ADMIN_NIVEAUX = 10, -- force d'un don : au plus une zone

	PSEUDO_PORTEE = 100, -- studs : au-delà, le pseudo d'un joueur ne se voit plus

	PLAFOND = 1e300,
	SAUVEGARDE_INTERVALLE = 60,
	ACTIONS_PAR_SECONDE = 8,
	ATTENTE_TERRAIN = 5, -- un arrivant attend qu'un zoo se libère avant d'être expulsé
}
