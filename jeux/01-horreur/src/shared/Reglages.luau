--!strict
--[[
	Rôle    : chiffres partagés des vies, du screamer, de l'écran noir, de l'audio et de l'interface
	          (règle 9 de Regles-de-prompt : tous les chiffres dans un module de réglages).
	          Lu par le serveur ET par le client : le serveur impose les durées (blocage du joueur),
	          le client s'en sert seulement pour caler l'affichage.
	          Les chiffres du monstre restent dans Server/Monstre/Reglages ; ceux des taches dans
	          Shared/Taches/ReglagesTaches.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-28
]]

return table.freeze({
	-- Vies
	VIES_DEPART = 3,

	-- Enchaînement d'une prise (secondes, à partir de l'envoi de JoueurAttrape)
	DUREE_SCREAMER = 2.2,            -- image plein écran + cri d'attrapage
	DUREE_ECRAN_NOIR = 4,            -- écran noir avec le message de mort et le conseil (après le screamer)
	DELAI_TELEPORTATION = 0.4,       -- après le début de l'écran noir : le serveur téléporte au spawn (caché par le noir)
	DUREE_FONDU_SORTIE = 0.8,        -- fondu du noir vers le jeu, après Respawn
	INVINCIBILITE_APRES_RETOUR = 4,  -- le monstre ignore le joueur ce temps après qu'il a repris la main
	DUREE_GAME_OVER = 15,            -- écran de fin ; sans choix, retour au lobby

	-- Victoire : toutes les taches propres et la clé ramassée, puis sortir par la porte d'entrée
	DUREE_VICTOIRE = 8,              -- écran de victoire avant la relance
	DISTANCE_PORTE = 7,              -- studs devant la porte d'entrée pour être « sorti »
	DUREE_OUVERTURE_PORTE = 1.4,     -- s : la porte tourne sur sa charnière avant l'écran de victoire
	ANGLE_PORTE = 80,                -- degrés d'ouverture
	SEUIL_AIDE_TACHES = 3,           -- la flèche d'aide peut venir quand il reste au plus ce nombre de taches...
	DELAI_AIDE_TACHE = 45,           -- ... et que l'équipe n'en a fini aucune depuis ce temps (s) ; 90 s et 1 tache avant le 29/12
	DELAI_RETOUR_LOBBY = 20,         -- s d'écran de félicitations sans clic avant le retour au lobby automatique

	-- Cour d'attente (zones devant le manoir)
	LOBBY_MAX_JOUEURS = 4,           -- joueurs par cercle
	LOBBY_DELAI = 25,                -- secondes de décompte avant le départ

	-- Clé de la porte d'entrée (apparaît quand toutes les taches sont propres)
	POINTS_CLE = table.freeze({ -- noms dans workspace.PointsPatrouille (au moins 2 : jamais deux fois de suite le même)
		"Etage_Chambre2", "Garage", "Etage_SalleStockage", "Etage_SalleDeJeux2", "SalleDeVie", "Etage_Chambre1",
	}),
	HAUTEUR_CLE = 2.5,               -- studs au-dessus du point
	DISTANCE_CLE = 8,                -- studs pour la ramasser

	-- Cinématique d'apparition de la clé (client), secondes. Le serveur fige le monstre pendant DUREE_CINEMATIQUE_CLE.
	CINE_CLE_ALLER = 1,              -- la caméra file vers la clé
	CINE_CLE_DESCENTE = 1.5,         -- la colonne de lumière descend du plafond au sol
	CINE_CLE_POSE = 1.3,             -- flash, la clé apparaît et tourne ; on la regarde
	CINE_CLE_RETOUR = 0.8,           -- retour sur le joueur
	DUREE_CINEMATIQUE_CLE = 4.8,     -- total (somme des quatre) : monstre figé et joueurs protégés
	-- Cinématique « le monstre est là » au premier balai ramassé (client/CinematiqueMonstre), secondes
	CINE_MONSTRE_ALLER = 0.8,        -- la caméra file vers la chambre du monstre
	CINE_MONSTRE_APPROCHE = 1.5,     -- lente avancée vers son visage, les yeux rouges s'allument
	CINE_MONSTRE_CRI = 1,            -- cri et secousse
	CINE_MONSTRE_RETOUR = 0.7,       -- retour sur le joueur, puis « Il t'a entendu… »
	DUREE_CINEMATIQUE_MONSTRE = 4,   -- total : monstre figé et joueurs protégés (CinematiqueFin)

	-- Flèches au sol vers la destination : cercle du lobby, clé retombée, porte, dernière tache (client)
	FLECHES_ECART = 3,               -- studs entre deux flèches
	FLECHES_VITESSE = 5,             -- studs par seconde : elles avancent vers la destination
	FLECHES_PORTEE = 120,            -- studs de chemin dessinés devant le joueur (40 flèches)

	-- Éclairage du manoir (client, appliqué en entrant dans le manoir ; la cour garde le sien).
	-- Réglé le 2026-12-14 d'après 06-Styles-valides (salle de vie, couloir) : halos chauds, coins noirs, teinte froide.
	ECLAIRAGE_MANOIR = table.freeze({
		-- 23/12 : un peu plus sombre (demande de Romain), entre le 14/12 au soir et la version jugée trop basse
		Brightness = 1.6,                          -- 1,8 le 14/12 ; 1 était trop sombre
		Ambient = Color3.fromRGB(95, 83, 91),      -- (105, 92, 100) le 14/12 ; (72, 62, 70) trop sombre
		OutdoorAmbient = Color3.fromRGB(72, 76, 97), -- (80, 84, 105) le 14/12 ; (55, 58, 78) trop sombre
		EnvironmentDiffuseScale = 0.5,
		EnvironmentSpecularScale = 0.4,
		ExposureCompensation = 0.1,               -- 0,2 le 14/12 ; -0,15 trop sombre
	}),
	CORRECTION_MANOIR = table.freeze({ -- ColorCorrectionEffect
		Contrast = 0.11,    -- 0,1 le 14/12
		Saturation = -0.2,
		Brightness = 0.01,  -- 0,02 le 14/12
		TintColor = Color3.fromRGB(242, 238, 255),
	}),

	-- Screamer (client)
	SCREAMER_ZOOM_DEPART = 1.08,     -- échelle à l'apparition (au moins 1 + 2 x le tremblement : l'écran reste plein)...
	SCREAMER_ZOOM_FIN = 1.4,         -- ... et à la fin (zoom rapide vers le joueur)
	SCREAMER_PERIODE_BOUCHE = 0.2,  -- secondes entre deux images visage / bouche ; pas moins : au-delà de 3 cycles/s, risque épileptique (WCAG 2.3.1)
	SCREAMER_TRAUMA = 1,             -- force du tremblement pendant le screamer (0 à 1)

	-- Tremblement de caméra à la détection (client)
	DETECTION_TRAUMA = 0.55,
	TREMBLEMENT_DECROISSANCE = 1.6,  -- « trauma » perdu par seconde
	TREMBLEMENT_ANGLE_MAX_DEG = 2.5,

	-- Accessibilité : vrai = flash et tremblements fortement réduits (option proposée, pas obligatoire)
	REDUIRE_EFFETS = false,
	FACTEUR_EFFETS_REDUITS = 0.25,

	-- Audio (volumes de 0 à 1 ; fondus en secondes)
	FONDU_MUSIQUE = 1.5,             -- fondu enchaîné ambiance <-> poursuite
	FONDU_BOUCLE = 2,                -- fondu de raccord si une musique ne boucle pas proprement
	VOLUME_MUSIQUE = 0.5,            -- SoundGroup Musique
	VOLUME_EFFETS = 0.8,             -- SoundGroup Effets
	VOLUME_AMBIANCE = 0.35,
	VOLUME_POURSUITE = 0.6,
	VOLUME_CRI_DETECTION = 1,
	VOLUME_CRI_ATTRAPAGE = 1,
	VOLUME_PAS = 0.9,
	VOLUME_PAS_COURSE = 1,
	PAS_DISTANCE_MIN = 12,           -- en dessous, le pas est à plein volume (studs)
	PAS_DISTANCE_MAX = 140,          -- au delà, on ne l'entend plus : audible de loin dans le couloir
	PAS_VARIATION_PITCH = 0.08,      -- pitch tiré au hasard dans 1 ± 0,08
	CRI_DISTANCE_MIN = 20,           -- cris entendus pour un AUTRE joueur, en 3D depuis le monstre :
	CRI_DISTANCE_MAX = 250,          -- plein volume sous le min, silence au delà du max (manoir : ~300 studs)

	-- Messages de mort (écran noir). Le premier est utilisé ; à valider par Romain.
	MESSAGES_MORT = table.freeze({
		"Il t'a trouvé.",
		"La maison garde ce qu'elle attrape.",
		"Tu n'aurais pas dû faire de bruit.",
	}),
	MESSAGE_CLE_PERDUE = "Tu as perdu la clé.",                  -- écran noir du porteur attrapé
	MESSAGE_CLE_RETOMBEE = "La clé est retombée : suis les flèches.", -- à toute l'équipe
	MESSAGE_GAME_OVER = "Le manoir t'a gardé.",
	-- fin de partie vue par le joueur devenu le monstre
	MESSAGE_MONSTRE_GAGNE = "Il ne reste plus personne.",
	MESSAGE_MONSTRE_PERD = "Ils se sont échappés.",

	-- Devenir le monstre, jusqu'à la fin de la partie (server/MonstreJoueur, server/Monstre/Pilotage). À équilibrer en jouant à plusieurs.
	PRODUIT_MONSTRE = 3750578264,    -- developer product « Devenir le monstre », 25 Robux (0 = « bientôt »)
	MONSTRE_JOUEURS_MIN = 2,         -- joueurs dans le manoir pour pouvoir le devenir
	MONSTRE_VITESSE_MARCHE = 14,     -- moins que la marche des joueurs (16)...
	MONSTRE_VITESSE_COURSE = 26,     -- ... et que leur sprint (32), mais il court plus longtemps
	MONSTRE_ENDURANCE = table.freeze({ -- même règle que les joueurs (Sprint/Endurance ; eux : 7 s)
		DUREE_JAUGE = 12, -- 10 au départ, + 2 s demandées par Romain le 23/12
		DELAI_RECHARGE = 1.5,
		DUREE_RECHARGE = 14,
		SEUIL_REPRISE = 0.3,
	}),
	MONSTRE_DELAI_CRI = 10,          -- secondes minimum entre deux cris de détection quand un joueur le dirige

	-- Bougies et lustres qui vacillent près du monstre (client/BougiesMonstre)
	VACILLE_PORTEE = 65,             -- studs : au delà, rien ; le monstre voit à 50
	VACILLE_ETAGE = 3,               -- un stud de hauteur compte pour 3 : l'étage du dessus vacille à peine
	VACILLE_BAISSE = 0.7,            -- part de lumière perdue tout contre lui
	VACILLE_VITESSE = 5,             -- du bruit de Perlin ; environ 2 creux par seconde (WCAG 2.3.1 : moins de 3 éclairs)

	-- Décor vivant (client/DecorVivant) : local et visuel
	DECOR_PORTEE = 90,               -- studs de la caméra : au delà, rien ne bouge
	DECOR_PERIODE_TRI = 0.5,         -- s entre deux recherches des objets proches
	DECOR_BASCULES = table.freeze({  -- ANGLE en degrés, AXE du pivot (X = droite-gauche, Z = avant-arrière), ARRET en studs
		FauteuilBascule = table.freeze({ ANGLE = 7, AXE = "X", PERIODE = 2, PAUSE_MIN = 20, PAUSE_MAX = 60, DUREE_MIN = 6, DUREE_MAX = 10, ARRET = 10, GRINCE = true }),
		Berceau = table.freeze({ ANGLE = 5, AXE = "X", PERIODE = 1.8, PAUSE_MIN = 45, PAUSE_MAX = 120, DUREE_MIN = 6, DUREE_MAX = 10 }),
	}),
	DECOR_GRINCEMENT = "CRAQUEMENT_2", -- clé de Shared/Sons, au début du balancement du fauteuil
	DECOR_GRINCEMENT_VOLUME = 0.3,
	DECOR_GRINCEMENT_DISTANCE = 40,  -- studs
	DECOR_RIDEAU_ANGLE = 1.5,        -- degrés
	DECOR_RIDEAU_PERIODE = 5,        -- s
	DECOR_CAGE_ANGLE = 10,
	DECOR_CAGE_PERIODE = 4,
	DECOR_FLAMME_VITESSE = 3,        -- du bruit de Perlin : doux, pas de clignotement
	DECOR_FLAMME_TAILLE = 0.12,      -- part de hauteur en plus ou en moins
	DECOR_FLAMME_PORTEE = 0.08,      -- part de portée de la lumière

	-- Boutique à droite de l'écran (client/Interface/Boutique) : l'aspirateur et le monstre à tour de rôle
	BOUTIQUE_PERIODE = 7,            -- secondes d'affichage de chacun
	-- Touches au même endroit sur AZERTY et QWERTY.
	ACHAT_ASPIRATEUR_CLAVIER = Enum.KeyCode.B,
	ACHAT_ASPIRATEUR_MANETTE = Enum.KeyCode.DPadLeft,
	ACHAT_MONSTRE_CLAVIER = Enum.KeyCode.T,
	ACHAT_MONSTRE_MANETTE = Enum.KeyCode.DPadRight,

	-- Menu Réglages (client/Interface/ColonneGauche) : volumes en % du volume prévu ci-dessus
	REGLAGES_PAS_VOLUME = 10,            -- un clic sur − ou + (en %)
	REGLAGES_TOUCHE_CLAVIER = Enum.KeyCode.P,
	REGLAGES_TOUCHE_MANETTE = Enum.KeyCode.ButtonY,
	LUMINOSITE_CRANS = 2,                -- crans de chaque côté du réglage d'origine
	LUMINOSITE_PAS = 0.03,               -- ColorCorrection.Brightness par cran : assez bas pour garder les coins noirs
	SENSIBILITE_MIN = 0.4,               -- UserInputService.MouseDeltaSensitivity (souris seulement)
	SENSIBILITE_MAX = 2,
	SENSIBILITE_PAS = 0.2,

	-- ===== Interface : première partie, fins, boutique, nom des pièces (29/12) =====
	TITRE_COURT = 1.8,                   -- s d'écran titre pour qui a déjà joué
	DUREE_AIDE = 4,                      -- s d'une aide en jeu (chacune une seule fois par joueur)
	AIDE_PROXIMITE = 0.3,                -- « Vacillement » à partir duquel l'aide « cache-toi » sort
	AIDES = table.freeze({
		depart = "Suis la lueur : prends un balai.",
		outil = "Nettoie les taches. Attention, le bruit l'attire.",
		tache = "Une de moins. Il en reste %d.",
		monstre = "Il est tout près : cache-toi dans une armoire.",
	}),
	CONSEILS = table.freeze({            -- après une prise, d'après l'attribut CauseReperage (Player)
		vue = "Il t'a vu. Mets un mur entre vous, ou cache-toi avant qu'il regarde.",
		bruit_menage = "Il a entendu ton ménage. Nettoie doucement, ou attends qu'il s'éloigne.",
		bruit_course = "Il t'a entendu courir. Marche quand il est près.",
		bruit_autre = "Un bruit l'a attiré. Reste discret, ou détourne-le avec un objet sonore.",
		armoire = "Il a ouvert l'armoire. Sors dès que les portes tremblent.",
		proximite = "Il était tout près. Quand les lustres vacillent, éloigne-toi ou cache-toi.",
		defaut = "Écoute la maison : quand les lustres vacillent, cache-toi.",
	}),
	ATTENTE_REJOUER = 5,                 -- s au plus pour attendre les autres joueurs sur un écran de fin
	BOUTIQUE_REPOS_APRES_PRISE = 25,     -- s sans boutique après une prise
	PIECE_DUREE = 2,                     -- s d'affichage du nom de la pièce
	PIECE_REPETITION = 8,                -- s avant de redire le nom d'une pièce qu'on vient de quitter
	PIECE_POURSUITE_PROCHE = 60,         -- studs : poursuite plus proche que ça, pas de nom
})
