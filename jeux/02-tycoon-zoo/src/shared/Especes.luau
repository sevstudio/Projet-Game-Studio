--[[
	Rôle    : les 210 espèces du jeu : 3 par zone (rang 1 = commune, 2 = rare, 3 = légendaire de la zone, qui
	          sert aussi de maman, agrandie). Créatures originales, modèles voxel nommés par `id` dans
	          ReplicatedStorage.ModelesZoo (outils-3d/voxel_bestiaire.py). Documentation : BESTIAIRE.md.
	          haut = taille réelle en studs (taille « normal ») ; allure = démarche, voir client/Animaux.
	          Les 16 premières espèces du jeu gardent leur id (sauvegardes).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local rgb = Color3.fromRGB

-- Par zone, dans l'ordre des rangs : { id, nom, haut, allure }
local ZONES = {
	{ { "lapin", "Lapin des Prés", 3.6, "bond" }, { "herisson", "Hérisson Pâquerette", 3.2, "trotte" }, { "renard", "Renard Pixel", 5, "vif" } }, -- 1 Prairie
	{ { "poussin", "Poussin Carré", 3.6, "trotte" }, { "cochon", "Cochon Tirelire", 4.2, "trotte" }, { "vache", "Vache Marguerite", 6.4, "lourd" } }, -- 2 Ferme
	{ { "ecureuil", "Écureuil Croque-Pomme", 3.8, "vif" }, { "abeille", "Abeille Vanille", 3.6, "vole" }, { "ours_miel", "Ours à Miel", 7, "lourd" } }, -- 3 Verger
	{ { "singe", "Singe des Branches", 4.4, "vif" }, { "loup", "Loup des Bois", 5.4, "vif" }, { "gorille", "Gorille Moussu", 7.6, "lourd" } }, -- 4 Forêt
	{ { "toucan", "Toucan Confetti", 4.2, "vole" }, { "cameleon", "Caméléon Mosaïque", 4.4, "rampe" }, { "jaguar", "Jaguar Émeraude", 6.6, "vif" } }, -- 5 Jungle
	{ { "grenouille", "Grenouille Brique", 3.6, "bond" }, { "heron", "Héron des Roseaux", 6.2, "trot" }, { "crocodile", "Crocodile Vieille-Vase", 4.2, "rampe" } }, -- 6 Marécage
	{ { "zebre", "Zèbre Code-Barres", 5.8, "trot" }, { "girafe", "Girafe Gratte-Ciel", 10, "trot" }, { "lion", "Lion Plein-Soleil", 7.4, "vif" } }, -- 7 Savane
	{ { "panda_roux", "Panda Roux", 4.4, "vif" }, { "pangolin", "Pangolin Écaille", 4.6, "trotte" }, { "panda", "Panda Bloc", 5.8, "lourd" } }, -- 8 Bambouseraie
	{ { "canard", "Canard Matelot", 3.6, "trotte" }, { "loutre", "Loutre Galet", 4.6, "vif" }, { "hippopotame", "Hippo Plouf", 6.4, "lourd" } }, -- 9 Rivière
	{ { "marmotte", "Marmotte Sifflet", 4, "trotte" }, { "bouquetin", "Bouquetin des Cimes", 6.4, "trot" }, { "aigle", "Aigle Royal", 7.2, "vole" } }, -- 10 Montagne
	{ { "fennec", "Fennec des Dunes", 4.4, "vif" }, { "dromadaire", "Dromadaire Caravane", 7.4, "lourd" }, { "cobra", "Cobra Couronné", 7.4, "rampe" } }, -- 11 Désert
	{ { "tatou", "Tatou Caillou", 3.6, "trotte" }, { "scorpion", "Scorpion Rouille", 5, "crabe" }, { "condor", "Condor des Gorges", 7.6, "vole" } }, -- 12 Canyon
	{ { "flamant", "Flamant Sorbet", 6, "trot" }, { "gazelle", "Gazelle Dattier", 5.8, "trot" }, { "elephant", "Éléphant du Sultan", 8.8, "lourd" } }, -- 13 Oasis
	{ { "autruche", "Autruche Fusée", 6.6, "vif" }, { "cheval", "Cheval du Vent", 6.8, "trot" }, { "bison", "Bison Tonnerre", 7.4, "lourd" } }, -- 14 Steppe
	{ { "hermine", "Hermine Flocon", 3.8, "vif" }, { "lynx", "Lynx des Sapins", 5.4, "vif" }, { "elan", "Élan Grand-Bois", 9, "trot" } }, -- 15 Taïga
	{ { "renard_polaire", "Renard Polaire", 4.6, "vif" }, { "harfang", "Harfang Blanc", 5.2, "vole" }, { "boeuf_musque", "Bœuf Musqué", 7.4, "lourd" } }, -- 16 Toundra
	{ { "pingouin", "Pingouin Nœud-Pap", 4.2, "trotte" }, { "phoque", "Phoque Ballon", 4, "rampe" }, { "ours_polaire", "Ours Polaire", 7.6, "lourd" } }, -- 17 Banquise
	{ { "chauve_souris", "Chauve-Souris Pipelette", 4.2, "vole" }, { "salamandre", "Salamandre Lanterne", 2.8, "rampe" }, { "araignee", "Araignée Velours", 6, "crabe" } }, -- 18 Grotte
	{ { "crabe", "Crabe Cristal", 3.8, "crabe" }, { "escargot_gemme", "Escargot Gemme", 5, "rampe" }, { "tortue_cristal", "Tortue Géode", 5.8, "lourd" } }, -- 19 Caverne de cristal
	{ { "gecko_lave", "Gecko de Lave", 3.8, "rampe" }, { "sanglier_braise", "Sanglier Braise", 5.6, "lourd" }, { "tigre", "Tigre Braise", 9.4, "vif" } }, -- 20 Volcan
	{ { "papillon", "Papillon Pétale", 4.6, "vole" }, { "colibri", "Colibri Nectar", 4.4, "vole" }, { "paon", "Paon Mille-Fleurs", 7.6, "trotte" } }, -- 21 Vallée des fleurs
	{ { "shiba", "Shiba Mochi", 4.6, "vif" }, { "koi", "Carpe Koï Volante", 4.6, "nage" }, { "grue", "Grue du Matin Rose", 8, "trot" } }, -- 22 Cerisiers
	{ { "escargot", "Escargot Chapeau", 4.2, "rampe" }, { "champi", "Champi Trotte-Menu", 4.8, "trotte" }, { "crapaud", "Crapaud Amanite", 6.6, "bond" } }, -- 23 Champignons géants
	{ { "raptor", "Raptor Pagaille", 5.4, "vif" }, { "triceratops", "Tricératops Bouclier", 7, "lourd" }, { "trex", "T-Rex Petits-Bras", 10, "lourd" } }, -- 24 Préhistoire
	{ { "smilodon", "Smilodon Glaçon", 5.8, "vif" }, { "rhinoceros", "Rhino Laineux", 7, "lourd" }, { "mammouth", "Mammouth Avalanche", 9.8, "lourd" } }, -- 25 Âge de glace
	{ { "perroquet", "Perroquet Pirate", 4.6, "vole" }, { "crabe_coco", "Crabe Coco", 4.8, "crabe" }, { "varan", "Varan des Tikis", 5.4, "rampe" } }, -- 26 Île tropicale
	{ { "gobie", "Gobie Marcheur", 3.6, "rampe" }, { "martin_pecheur", "Martin-Pêcheur Saphir", 4.8, "vole" }, { "python", "Python Liane", 7.4, "rampe" } }, -- 27 Mangrove
	{ { "poisson_clown", "Poisson Clown", 4, "nage" }, { "raie", "Raie Turquoise", 2.4, "nage" }, { "dauphin", "Dauphin Pirouette", 6.6, "nage" } }, -- 28 Lagon
	{ { "hippocampe", "Hippocampe Corail", 5, "nage" }, { "poisson_globe", "Poisson-Globe Pique-Pique", 4.6, "nage" }, { "pieuvre", "Pieuvre Bulle", 7.2, "nage" } }, -- 29 Récif
	{ { "poisson_volant", "Poisson Volant", 4.2, "nage" }, { "requin", "Requin Moussaillon", 6.2, "nage" }, { "orque", "Orque Capitaine", 8.4, "nage" } }, -- 30 Grand large
	{ { "meduse", "Méduse Veilleuse", 5.4, "nage" }, { "baudroie", "Baudroie Lampadaire", 6, "nage" }, { "calmar", "Calmar Colossal", 9.4, "nage" } }, -- 31 Abysses
	{ { "tortue_temple", "Tortue du Temple", 5.4, "lourd" }, { "cheval_de_mer", "Destrier des Marées", 7.8, "nage" }, { "kraken", "Kraken Couronné", 10, "nage" } }, -- 32 Atlantide
	{ { "macareux", "Macareux Clown", 4, "trotte" }, { "mouette", "Mouette Chipeuse", 4.4, "vole" }, { "albatros", "Albatros Grand-Vent", 7.4, "vole" } }, -- 33 Falaises aux oiseaux
	{ { "mouton_nuage", "Mouton Nuage", 4.8, "vole" }, { "cigogne", "Cigogne Facteur", 7, "vole" }, { "pegase", "Pégase des Nuées", 9, "vole" } }, -- 34 Nuages
	{ { "anguille", "Anguille Électrique", 4.6, "nage" }, { "belier_foudre", "Bélier Foudre", 6.4, "trot" }, { "oiseau_tonnerre", "Oiseau-Tonnerre", 9.4, "vole" } }, -- 35 Orage
	{ { "perruche", "Perruche Sept-Couleurs", 4.6, "vole" }, { "poney", "Poney Arc-en-Ciel", 6, "trot" }, { "licorne", "Licorne Prisme", 7, "trot" } }, -- 36 Arc-en-ciel
	{ { "lievre_aurore", "Lièvre Boréal", 4.8, "bond" }, { "loup_aurore", "Loup Boréal", 6.8, "vif" }, { "cerf", "Cerf Aurore", 11, "trot" } }, -- 37 Aurore
	{ { "ecureuil_volant", "Écureuil Planeur", 4.4, "vole" }, { "tortue_ile", "Tortue-Île", 7.4, "vole" }, { "griffon", "Griffon des Archipels", 9.4, "vole" } }, -- 38 Îles flottantes
	{ { "colombe", "Colombe d'Or", 4.8, "vole" }, { "lion_gardien", "Lion Gardien", 7.4, "lourd" }, { "qilin", "Qilin Céleste", 10.4, "trot" } }, -- 39 Palais céleste
	{ { "oie_aviatrice", "Oie Aviatrice", 4.8, "vole" }, { "ours_ballon", "Ours Montgolfière", 8.4, "vole" }, { "raie_celeste", "Raie du Haut Ciel", 7.4, "vole" } }, -- 40 Stratosphère
	{ { "hamster_astro", "Hamster Cosmonaute", 4.6, "vole" }, { "robochien", "Robochien", 5.8, "vif" }, { "mecha_singe", "Mécha-Singe", 9.8, "lourd" } }, -- 41 Station orbitale
	{ { "gelee", "Gelée Lunaire", 3.6, "vole" }, { "lapin_lune", "Lapin de Lune", 5.4, "bond" }, { "papillon_lune", "Papillon de Lune", 8.6, "vole" } }, -- 42 Lune
	{ { "souris_mars", "Souris Martienne", 4.4, "vif" }, { "scorpion_mars", "Scorpion Martien", 6.4, "crabe" }, { "ver_sables", "Grand Ver des Sables", 9.8, "rampe" } }, -- 43 Mars
	{ { "tatou_meteore", "Tatou Météore", 4.8, "trotte" }, { "taupe_foreuse", "Taupe Foreuse", 5.6, "trotte" }, { "golem", "Golem Étoilé", 11, "lourd" } }, -- 44 Astéroïdes
	{ { "chat_anneaux", "Chat aux Anneaux", 5.4, "vole" }, { "poulpe_saturne", "Poulpe de Saturne", 7, "vole" }, { "baleine", "Baleine Astrale", 9.6, "nage" } }, -- 45 Saturne
	{ { "coccinelle_solaire", "Coccinelle Solaire", 4.8, "crabe" }, { "lion_solaire", "Lion Solaire", 8, "vif" }, { "phenix", "Phénix Bloc", 12, "vole" } }, -- 46 Soleil
	{ { "meduse_nebuleuse", "Méduse Nébuleuse", 6.6, "vole" }, { "renard_stellaire", "Renard Stellaire", 6.8, "vif" }, { "leviathan", "Léviathan Nébuleux", 8.6, "nage" } }, -- 47 Nébuleuse
	{ { "chouette", "Chouette Comète", 5.4, "vole" }, { "levrier_comete", "Lévrier Comète", 6.8, "vif" }, { "cheval_comete", "Destrier Comète", 10, "trot" } }, -- 48 Comètes
	{ { "blob_alien", "Blob à Trois Yeux", 4.8, "bond" }, { "oeil_volant", "Œil Volant", 6.4, "vole" }, { "mante_alien", "Mante Impératrice", 10, "crabe" } }, -- 49 Cité alien
	{ { "plante_croque", "Plante Croque-Tout", 5.6, "trotte" }, { "cameleon_neon", "Caméléon Néon", 6, "rampe" }, { "panthere_neon", "Panthère Néon", 8.4, "vif" } }, -- 50 Jungle alien
	{ { "corbeau_ombre", "Corbeau d'Ombre", 5.6, "vole" }, { "araignee_vide", "Araignée du Vide", 7.6, "crabe" }, { "hydre", "Hydre du Néant", 12, "lourd" } }, -- 51 Trou noir
	{ { "dragon_feuille", "Dragonnet Feuille", 6.4, "vole" }, { "dragon_mousse", "Dragon Moussu", 8.8, "lourd" }, { "dragon_chene", "Dragon Grand-Chêne", 12, "lourd" } }, -- 52 Dragons des forêts
	{ { "dragon_corail", "Dragon Corail", 6.8, "vole" }, { "dragon_perle", "Dragon à la Perle", 9, "nage" }, { "dragon_maree", "Dragon des Marées", 12.4, "vole" } }, -- 53 Dragons des mers
	{ { "dragon_givre", "Dragonnet Givre", 7, "vole" }, { "dragon_stalactite", "Dragon Stalactite", 9.4, "lourd" }, { "dragon_glacier", "Dragon Glacier", 12.6, "vole" } }, -- 54 Dragons de glace
	{ { "dragon_tison", "Dragonnet Tison", 7, "vole" }, { "dragon_magma", "Dragon Magma", 9.6, "lourd" }, { "dragon_volcan", "Dragon Volcan", 13, "vole" } }, -- 55 Dragons de lave
	{ { "dragon_etincelle", "Dragonnet Étincelle", 7.2, "vole" }, { "dragon_nuee", "Dragon des Nuées", 9.8, "nage" }, { "dragon_tonnerre", "Dragon Tonnerre", 13, "vole" } }, -- 56 Dragons d'orage
	{ { "dragon", "Dragon Doré", 8.2, "vole" }, { "dragon_tresor", "Dragon au Trésor", 10, "lourd" }, { "dragon_empereur", "Dragon Empereur", 13.4, "nage" } }, -- 57 Dragons d'or
	{ { "dragon_ombre", "Dragonnet d'Ombre", 7.4, "vole" }, { "dragon_eclipse", "Dragon Éclipse", 10.4, "vole" }, { "dragon_neant", "Dragon du Néant", 14, "vole" } }, -- 58 Dragons du néant
	{ { "chouette_sage", "Chouette Laurée", 6, "vole" }, { "minotaure", "Minotaure de Marbre", 9.8, "lourd" }, { "cerbere", "Cerbère Gardien", 11, "vif" } }, -- 59 Olympe
	{ { "corbeau_runes", "Corbeau des Runes", 6, "vole" }, { "bouc_tonnerre", "Bouc du Tonnerre", 8.6, "trot" }, { "loup_geant", "Grand Loup du Nord", 11.4, "vif" } }, -- 60 Valhalla
	{ { "scarabee", "Scarabée d'Or", 5.4, "crabe" }, { "chat_pharaon", "Chat du Pharaon", 7.4, "vif" }, { "sphinx", "Sphinx des Dunes", 11.4, "lourd" } }, -- 61 Sables des dieux
	{ { "lanterne", "Esprit-Lanterne", 5.6, "vole" }, { "tanuki", "Tanuki Farceur", 6.8, "trotte" }, { "kitsune", "Kitsune aux Neuf Queues", 11, "vif" } }, -- 62 Jardin des esprits
	{ { "ourson_gelee", "Ourson Gélifié", 5.2, "trotte" }, { "lapin_chocolat", "Lapin Chocolat", 7, "bond" }, { "elephant_barbapapa", "Éléphant Barbe à Papa", 10.6, "lourd" } }, -- 63 Bonbons
	{ { "canard_bain", "Canard de Bain", 5, "trotte" }, { "cheval_bois", "Cheval à Bascule", 8, "bascule" }, { "nounours", "Nounours Géant", 11, "lourd" } }, -- 64 Coffre à jouets
	{ { "fantome_pixel", "Fantôme Pixel", 5.4, "vole" }, { "serpent_pixel", "Serpent Pixel", 6.8, "rampe" }, { "dino_arcade", "Dino Arcade", 11.4, "lourd" } }, -- 65 Monde arcade
	{ { "mouton_reve", "Mouton Compte-Dodo", 5.4, "vole" }, { "paresseux_lune", "Paresseux de Lune", 8, "vole" }, { "tapir_reves", "Tapir Mange-Rêves", 10.6, "vole" } }, -- 66 Pays des rêves
	{ { "cygne_miroir", "Cygne Miroir", 6.4, "trotte" }, { "panthere_miroir", "Panthère Chromée", 8, "vif" }, { "cerf_miroir", "Cerf aux Éclats", 12, "trot" } }, -- 67 Monde des miroirs
	{ { "pigeon_envers", "Pigeon Tête-en-Bas", 5.2, "vole" }, { "gecko_plafond", "Gecko du Plafond", 7, "rampe" }, { "girafe_immeuble", "Girafe Immeuble", 13.4, "trot" } }, -- 68 Ville à l'envers
	{ { "souris_ressort", "Souris à Ressort", 5.2, "vif" }, { "hibou_horloge", "Hibou Horloge", 7.4, "vole" }, { "elephant_vapeur", "Éléphant à Vapeur", 12, "lourd" } }, -- 69 Rouages du temps
	{ { "poussin_origine", "Poussin des Origines", 6, "trotte" }, { "serpent_monde", "Serpent-Monde", 10.6, "rampe" }, { "oiseau_aube", "Oiseau de la Première Aube", 14, "vole" } }, -- 70 Le Premier Œuf
}

-- Décors d'enclos (inchangés)
local THEMES = {
	prairie = { nom = "Prairie", monde = 1, sol = rgb(110, 190, 80), cloture = rgb(150, 100, 60), decor = rgb(255, 120, 160) },
	foret = { nom = "Forêt", monde = 1, sol = rgb(60, 120, 55), cloture = rgb(100, 70, 45), decor = rgb(35, 90, 45) },
	cristal = { nom = "Cristal", monde = 2, sol = rgb(120, 110, 200), cloture = rgb(130, 240, 240), decor = rgb(200, 120, 255) },
}

-- Animaux uniques (shared/Boutique) : jamais tirés d'un œuf. mult : leur revenu, en fois celui du meilleur
-- animal normal du joueur. Rang 4 ; zone 1 seulement pour les modèles de repli.
local UNIQUES = {
	{ "u_dodo", "Dodo Fidèle", 6, "trotte", 2, Color3.fromRGB(250, 240, 214), Color3.fromRGB(214, 60, 60) },
	{ "u_axolotl", "Axolotl Barbe à Papa", 5.4, "trotte", 2, Color3.fromRGB(255, 170, 214), Color3.fromRGB(120, 226, 220) },
	{ "u_kitsune", "Kitsune aux Neuf Flammes", 7.4, "vif", 3, Color3.fromRGB(246, 246, 252), Color3.fromRGB(214, 40, 52) },
	{ "u_ours", "Ours Galaxie", 9, "lourd", 5, Color3.fromRGB(84, 44, 150), Color3.fromRGB(240, 70, 190) },
	{ "u_dragon", "Dragon Couronné", 11, "vole", 7, Color3.fromRGB(250, 240, 246), Color3.fromRGB(235, 70, 160) },
	{ "u_lion", "Lion Supernova", 11.5, "vif", 10, Color3.fromRGB(255, 160, 40), Color3.fromRGB(214, 50, 40) },
}

type Espece = { id: string, nom: string, zone: number, rang: number, haut: number, allure: string, mult: number?, couleur: Color3?, accent: Color3? }

local liste: { Espece } = {}
local parId: { [string]: Espece } = {}
for zone, trio in ZONES do
	for rang, e in trio do
		local espece = { id = e[1], nom = e[2], zone = zone, rang = rang, haut = e[3], allure = e[4] }
		assert(not parId[espece.id], "Espèce en double : " .. espece.id)
		parId[espece.id] = espece
		table.insert(liste, espece)
	end
end

for _, e in UNIQUES do
	parId[e[1]] = { id = e[1], nom = e[2], zone = 1, rang = 4, haut = e[3], allure = e[4], mult = e[5], couleur = e[6], accent = e[7] }
end

-- Especes[i] : la liste (zone z, rang r = Especes[(z - 1) * 3 + r]) ; Especes.parId[id].
local Especes = table.clone(liste) :: any
Especes.parId = parId
Especes.THEMES = THEMES
Especes.ORDRE_THEMES = { "prairie", "foret", "cristal" }

return Especes
