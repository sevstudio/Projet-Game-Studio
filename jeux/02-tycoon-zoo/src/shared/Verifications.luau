--[[
	Rôle    : auto-contrôle des formules. Lancé par le serveur dans Studio : une erreur ici = une
	          règle d'équilibrage cassée.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Reglages = require(script.Parent.Reglages)
local Economie = require(script.Parent.Economie)
local Format = require(script.Parent.Format)
local Progression = require(script.Parent.Progression)
local Especes = require(script.Parent.Especes)
local Variantes = require(script.Parent.Variantes)
local Boutique = require(script.Parent.Boutique)

return function()
	local function egal(a, b, quoi)
		assert(a == b, string.format("%s : obtenu %s, attendu %s", quoi, tostring(a), tostring(b)))
	end
	egal(Format.nombre(0), "0", "zéro")
	egal(Format.nombre(999), "999", "sans suffixe")
	egal(Format.nombre(0.8), "0,8", "petit revenu")
	egal(Format.nombre(1), "1", "entier sans décimale")
	egal(Format.nombre(9.96), "10", "arrondi à 10")
	egal(Format.argent(0.8), "0 $", "argent entier")
	egal(Format.nombre(2500), "2,5K", "milliers")
	egal(Format.nombre(999999), "1M", "arrondi au rang suivant")
	egal(Format.nombre(30e6), "30M", "millions")
	egal(Format.pourcent(70), "70 %", "chance ronde")
	egal(Format.pourcent(100 / 3), "33,333 %", "chance : quatre rangs après le premier chiffre")
	egal(Format.pourcent(0.00123456), "0,0012346 %", "petite chance")
	egal(Format.pourcent(100 / 3, true), "33,3 %", "chance en résumé")
	egal(Format.nombre(2.5e36), "2,5Ud", "après Dc")
	egal(Format.nombre(8e45), "8Qad", "revenu à la zone 70")
	egal(Format.nombre(999.9e63), "1,00e66", "dernier suffixe dépassé")
	egal(Format.nombre(1.234e120), "1,23e120", "notation scientifique")
	egal(Format.nombre(Reglages.PLAFOND), "1,00e300", "plafond technique")
	egal(Format.lire("5000"), 5000, "lire un nombre")
	egal(Format.lire("2,5K"), 2500, "lire un suffixe")
	egal(Format.lire("10m"), 10e6, "lire une minuscule")
	egal(Format.lire("1e12"), 1e12, "lire une puissance")
	for _, faux in { "", "-5", "0", "inf", "nan", "1e999", "10zz", "abc" } do
		egal(Format.lire(faux), nil, "nombre refusé : " .. faux)
	end
	for e = 0, 299 do
		local texte = Format.nombre(1.5 * 10 ^ e)
		assert(#texte <= 8 and not texte:find("inf") and not texte:find("nan"), "nombre illisible : " .. texte)
	end
	-- progression
	egal(Progression.xpNiveau(0), 20, "premier niveau : 20 xp")
	-- mêmes valeurs que « python outils-economie/simulation.py controle »
	egal(Progression.xpNiveau(100), 7488, "simulation : xp du niveau 100")
	assert(math.abs(Progression.xpNiveau(690) / 5051184354463 - 1) < 1e-9, "simulation : xp du niveau 690")
	assert(math.abs(Progression.HALTERES[50].prix / 2.879524e29 - 1) < 0.05, "simulation : prix de l'haltère 50")
	assert(math.abs(Progression.HALTERES[100].prix / 4.003517e53 - 1) < 0.05, "simulation : prix de l'haltère 100")
	egal(#Progression.HALTERES, 100, "cent haltères")
	egal(#Progression.CANONS, 100, "cent canons")
	egal(Progression.HALTERES[1].prix, 0, "premier haltère offert")
	egal(Progression.HALTERES[2].prix, 20, "deuxième haltère")
	for i = 2, 100 do
		for _, t in { Progression.HALTERES, Progression.CANONS } do
			assert(t[i].prix > t[i - 1].prix and t[i].prix < math.huge, "prix toujours plus hauts et finis")
		end
		assert(Progression.HALTERES[i].gain > Progression.HALTERES[i - 1].gain, "chaque haltère est meilleur")
		assert(Progression.CANONS[i].chance > Progression.CANONS[i - 1].chance, "chaque canon est meilleur")
	end
	for n = 1, 500 do
		assert(Progression.xpNiveau(n) > Progression.xpNiveau(n - 1), "niveaux toujours plus longs")
	end
	egal(Progression.xpNiveau(1e6), Reglages.PLAFOND, "xp finie")
	for i = 1, Progression.NB_ZONES do
		egal(Progression.zoneMax(Progression.forceZone(i)), i, "force de la zone " .. i)
		assert(Progression.zone(i).id ~= nil and Progression.zone(i).nom, "zone sans nom ou id : " .. i)
	end
	egal(Progression.NB_ZONES, 70, "soixante-dix zones")
	egal(Progression.zoneMax(9), 1, "zone 2 pas encore ouverte")
	egal(Progression.zoneMax(1e6), Progression.NB_ZONES, "dernière zone")
	local athlete = { force = 0, forceXp = 0 }
	egal(Economie.entrainer(athlete, 19), 0, "pas encore de niveau")
	egal(Economie.entrainer(athlete, 1 + Progression.xpNiveau(1) + 3), 2, "deux niveaux d'un coup")
	egal(athlete.force, 2, "force gagnée")
	egal(athlete.forceXp, 3, "reste d'xp")
	for f = 1, 1000 do
		assert(Economie.largeurNid(f) > Economie.largeurNid(f - 1) and Economie.largeurNid(f) < 0.9, "chaque niveau élargit la jauge du nid")
	end
	-- espèces et variantes
	egal(#Especes, 210, "trois espèces par zone")
	for zone = 1, 70 do
		for rang = 1, 3 do
			local e = Especes.parId[Economie.especeDe(zone, rang)]
			assert(e.zone == zone and e.rang == rang, "espèce mal rangée : " .. e.id)
		end
	end
	local combinaisons = 0
	for _, t in Variantes.ORDRE_TAILLES do
		for _, m in Variantes.ORDRE_MATIERES do
			assert(Variantes.TAILLES[t] and Variantes.MATIERES[m], "variante inconnue")
			combinaisons += 1
		end
	end
	egal(combinaisons, 28, "vingt-huit variantes")
	local avantT = math.huge
	for _, t in Variantes.ORDRE_TAILLES do
		assert(Variantes.TAILLES[t].chance < avantT, "tailles : de la plus courante à la plus rare")
		avantT = Variantes.TAILLES[t].chance
	end
	assert(avantT < 1, "énorme : moins de 1 %")
	-- chance et œufs
	for _, chance in { 0.5, 1, 8, 1e4, 1e8 } do
		local oeufs, rangs, tout = 0, 0, 0
		for _, c in Economie.chancesOeufs(chance) do
			oeufs += c
		end
		for _, c in Economie.chances(chance) do
			rangs += c
		end
		for rang = 1, 3 do
			for _, t in Variantes.ORDRE_TAILLES do
				for _, m in Variantes.ORDRE_MATIERES do
					tout += 1 / Economie.unSur(chance, { e = Economie.especeDe(9, rang), t = t, m = m })
				end
			end
		end
		assert(math.abs(oeufs - 1) < 1e-9 and math.abs(rangs - 100) < 1e-9 and math.abs(tout - 1) < 1e-9, "chances ×" .. chance .. " = 100 %")
	end
	for _, o in Boutique.OFFRES do
		assert(o.hasard, "offre " .. o.cle .. " : l'argent du jeu paie des œufs au hasard, elle suit les mêmes règles")
	end
	assert(math.abs(Economie.chancesOeufs(1)[5] - 0.01) < 1e-9, "œuf 5 : 1 % sans chance")
	assert(Economie.chancesOeufs(100)[5] > Economie.chancesOeufs(10)[5], "la chance aide le plus bel œuf")
	egal(Economie.tirerOeuf(1, 0), 1, "tirage bas")
	egal(Economie.tirerOeuf(1, 0.9999), 5, "tirage haut")
	local simple, fou = Economie.tirerAnimal(4, 1, 0, 0, 0), Economie.tirerAnimal(4, 5, 0.9999, 0.9999, 0.9999)
	egal(simple.e .. simple.t .. simple.m, "singenormalnormal", "le plus courant de la forêt")
	egal(fou.e .. fou.t .. fou.m, "gorilleenormearcenciel", "le plus rare de la forêt")
	egal(Economie.revenuAnimal(fou), 25 * 10 * 15 * Progression.multZone(4), "revenu : rang × taille × matière × zone")
	-- (canon, jauge, bonus, zone)
	egal(Economie.chanceLancer(1, 20, 0, 1, 1), 2, "jauge au maximum : chance doublée")
	assert(Economie.chanceLancer(1, 20, 0, 2, 1) > Economie.chanceLancer(1, 20, 0, 1, 1), "la chance monte avec la zone")
	for i, part in Reglages.CERCEAUX do
		local avant = if i > 1 then Reglages.CERCEAUX[i - 1] else 0
		assert((part - avant) * Reglages.VOL_MIN * Reglages.VOL_VITESSE > 1.7, "cerceau hors de portée")
	end
	egal(#Reglages.CERCEAUX, 3, "trois cerceaux")
	for i, b in Reglages.CERCEAU_BONUS do
		assert(math.abs(b.bonus - 0.05 * i) < 1e-9 and (i == 1 or b.poids < Reglages.CERCEAU_BONUS[i - 1].poids), "cerceaux : de 5 à 25 %, de plus en plus rares")
	end
	egal(#Reglages.CERCEAU_BONUS, 5, "cinq bonus de cerceau")
	egal(Economie.tirerBonus(0), 0.05, "cerceau courant")
	egal(Economie.tirerBonus(0.93), 0.20, "cerceau à 20 %")
	egal(Economie.tirerBonus(0.95), 0.25, "cerceau le plus rare")
	-- vol : de plus en plus rapide avec le canon, jamais trop court
	assert(math.abs(Economie.dureeVol(1, 1) - 6.3) < 1e-9 and Economie.dureeVol(70, 1) == 27, "premier canon : durée d'origine")
	assert(Economie.dureeVol(70, 100) < 9.5, "canon 100 : moins de 10 s jusqu'au bout")
	for k = 1, 100 do
		assert(Economie.dureeVol(1, k) >= Reglages.VOL_MIN and (k == 1 or Economie.dureeVol(70, k) < Economie.dureeVol(70, k - 1)), "vol trop court ou pas plus rapide")
	end
	-- jauge : trop faible, une zone avant, jamais plus
	egal(Economie.zoneTir(12, 2), 11, "tir à 2 : une zone avant")
	egal(Economie.zoneTir(12, Reglages.JAUGE_FAIBLE), 11, "limite du tir faible")
	egal(Economie.zoneTir(12, Reglages.JAUGE_FAIBLE + 1), 12, "tir suffisant")
	egal(Economie.zoneTir(12, 14), 12, "tir à 14 : sa zone")
	egal(Economie.zoneTir(1, 1), 1, "pas de zone avant la première")
	-- force affichée
	egal(Progression.NIVEAU_MAX, 690, "dernier niveau")
	egal(Progression.force(0), 0, "force de départ")
	egal(Progression.force(690), 1e6, "un million à la dernière zone")
	egal(Progression.force(9999), 1e6, "jamais plus d'un million")
	for n = 1, 690 do
		assert(Progression.force(n) > Progression.force(n - 1), "la force monte à chaque niveau")
	end
	egal(Progression.niveau(1), 1, "au moins un niveau")
	egal(Progression.niveau(1e6), 690, "niveau du million")
	egal(Progression.niveau(1e60), 690, "niveau plafonné")
	egal(Format.entier(1e6), "1 000 000", "million en chiffres")
	egal(Format.entier(14493), "14 493", "milliers en chiffres")
	egal(Format.entier(0), "0", "zéro en chiffres")
	local fort = { force = 689, forceXp = 0 }
	egal(Economie.entrainer(fort, 1e30), 1, "un seul niveau avant le maximum")
	egal(fort.force + fort.forceXp, 690, "arrêt au maximum, sans reste")
	-- haltère montré
	egal(Economie.montre({ haltere = 7, haltereMis = 0 }, "haltere"), 7, "le meilleur par défaut")
	egal(Economie.montre({ haltere = 7, haltereMis = 3 }, "haltere"), 3, "l'ancien choisi")
	for _, t in { Reglages.DUREE_TIRAGE, Reglages.DUREE_ADOPTION } do
		egal(#t, #Reglages.OEUFS, "une durée par palier d'œuf")
	end
	egal(Economie.visiteurs(5, 0), 0, "zoo vide : aucun visiteur")
	assert(Economie.visiteurs(1, 1) > Economie.visiteurs(0, 1), "l'affiche amène des visiteurs")
	egal(Economie.visiteurs(900, 1), Reglages.VISITEURS_MAX, "visiteurs plafonnés")
	local function tuto(lancers, z, force, entraine, palier, affiche)
		return Economie.etapeTuto({ rebirths = 0, lancers = lancers, palier = palier or 0, affiche = affiche or 0, animaux = if z then { a1 = { z = z } } else {} }, force, entraine)
	end
	egal(tuto(0, nil, 0, false), "lancer", "tuto 1")
	egal(tuto(1, 0, 0, false), "poser", "tuto 2")
	egal(tuto(1, 1, 0, false), "barre", "tuto 3")
	egal(tuto(1, nil, 0, false), "barre", "tuto : animal vendu")
	egal(tuto(1, 1, 9, true), "force", "tuto 4")
	egal(tuto(1, 1, 10, true), "arreter", "tuto 5")
	egal(tuto(1, 1, 10, false), "relancer", "tuto 6")
	egal(tuto(2, 0, 0, false), "palier", "tuto 7")
	egal(tuto(2, 0, 0, false, 1), "affiche", "tuto 8")
	egal(tuto(2, 0, 0, false, 1, 1), nil, "tuto fini")
	-- l'affiche monte sans plafond, à prix toujours fini
	assert(Economie.coutAffiche(Reglages.AFFICHE_MAX) < Reglages.PLAFOND, "prix de l'affiche fini")
	egal(Economie.valeurJauge(0), 1, "bas de la jauge")
	egal(Economie.valeurJauge(0.95), 19, "presque en haut")
	egal(Economie.valeurJauge(0.96), 20, "tout en haut")
	egal(Economie.glisser(0, 1, 0.25), 0.25 * Reglages.VOL_VITESSE, "vitesse latérale plafonnée")
	egal(Economie.glisser(0.9, 1, 5), 1, "arrêt sur la cible")
	egal(Economie.aiguille(0.5, 2), 0.5, "aiguille")
	egal(Economie.juger(0.5, 0.5, 0.4), "parfait", "centre")
	egal(Economie.juger(0.9, 0.5, 0.4), "rate", "hors zone")
	egal(Economie.gainHorsLigne(10, 100), 500, "hors ligne 50 %")
	egal(Economie.gainHorsLigne(10, 1e9), 216000, "hors ligne plafonné à 12 h")
	egal(Economie.gainHorsLigne(10, -5), 0, "horloge en arrière")
	egal(Economie.borne(0 / 0), 0, "NaN")
	egal(Economie.borne(math.huge), 1e300, "infini")
	egal(Economie.capacite({ palier = 0 }, 1), 7, "zone 1 de départ")
	egal(Economie.capacite({ palier = 0 }, 2), 0, "zone 2 fermée")
	egal(Economie.capacite({ palier = 3 }, 2), 5, "zone 2 agrandie")
	egal(Economie.capacite({ palier = 10 }, 3), 0, "enclos 3 : à part des paliers")
	egal(Economie.capacite({ palier = 0, enclos3 = true }, 3), Reglages.ENCLOS3_PLACES, "enclos 3 acheté")
	-- coup de pouce du début
	egal(Progression.multZone(1), 5, "× 5 en zone 1")
	assert(math.abs(Progression.multZone(15) / 3 ^ 14 - 1) < 1e-9 and Progression.multZone(70) == 3 ^ 69, "plus de bonus dès la zone 15")
	for i = 2, 70 do
		assert(Progression.multZone(i) > 2 * Progression.multZone(i - 1), "chaque zone rapporte au moins le double")
	end
	local profil = Economie.nettoyer({
		argent = 0 / 0, force = 2.5, forceXp = 0 / 0, haltere = 999, canon = 0, haltereMis = 500, canonMis = 5, lancers = 0, objectif = 0, objectifFait = 0, meilleurRevenu = 0, affiche = 0, palier = 0, horodatage = 0, prochainId = 1,
		rebirths = 0, enclos3 = false, meilleurAnimal = 0, recordArgent = 0, recordForce = 0, calendrier = 0, dons = 0, chances = { ["2"] = 60, x = 1 }, argentTemps = {}, forceTemps = { ["69"] = 30, y = "z" },
		themes = { "inconnu" }, ecartes = {}, musique = 7,
		animaux = { a7 = { e = "lapin", t = "geant", z = 2 }, a2 = { e = "disparu", p = 1, z = 1 } },
	})
	egal(profil.argent, 0, "argent abîmé")
	egal(profil.force, 2, "force entière")
	egal(profil.forceXp, 0, "xp abîmée")
	egal(profil.musique, 1, "volume borné")
	egal(profil.haltere, 100, "haltère borné")
	egal(profil.canon, 1, "canon de départ")
	egal(profil.haltereMis + profil.canonMis, 101, "on ne montre que ce qu'on a")
	egal(profil.themes[1], "prairie", "décor inconnu")
	egal(profil.animaux.a2, nil, "espèce inconnue écartée")
	egal(profil.animaux.a7.t .. profil.animaux.a7.m, "normalnormal", "variante abîmée")
	egal(profil.animaux.a7.z, 0, "enclos fermé : retour dans l'inventaire")
	egal(profil.prochainId, 8, "identifiant suivant")
	egal(Economie.revenu(profil), 0, "inventaire : aucun revenu")
	egal(Economie.revenuPossede(profil), 5, "inventaire compté pour le prix des œufs")
	profil.meilleurRevenu = 100
	egal(Economie.prixOeuf(profil), 12000, "prix d'œuf sur le meilleur revenu")
	-- animaux uniques
	profil.animaux.a9 = { e = "u_lion", t = "normal", m = "normal", z = 1 }
	Economie.majUniques(profil)
	egal(Economie.revenu(profil), 50, "unique : × 10 le meilleur animal normal")
	profil.animaux.a7.m = "arcenciel"
	Economie.majUniques(profil)
	egal(Economie.revenu(profil), 750, "unique : il suit le joueur")
	profil.animaux.a7 = nil
	Economie.majUniques(profil)
	egal(Economie.revenu(profil), 750, "unique : vendre son meilleur animal ne le baisse pas")
	-- rebirth
	profil.animaux.a8 = { e = "lapin", t = "normal", m = "normal", z = 0 }
	profil.argent, profil.palier, profil.canon, profil.force = 1e9, 4, 30, 89
	egal(Economie.peutRebirth(profil), false, "rebirth : pas avant la zone 10")
	profil.force = 90
	egal(Economie.peutRebirth(profil), true, "rebirth : dès la zone 10")
	Economie.rebirth(profil)
	egal(profil.argent + profil.force + profil.haltere, 1, "rebirth : argent, force et haltères remis à zéro")
	egal(profil.animaux.a8, nil, "rebirth : animaux normaux perdus")
	egal(profil.palier + profil.canon, 34, "rebirth : enclos et canons gardés")
	egal(Economie.revenu(profil), 5 * 10 * 1.5, "rebirth : unique gardé, revenu × 1,5")
	egal(Economie.gainLevee(profil), 12, "rebirth : xp × 1,2")
	egal(Economie.zoneRebirth(1), 15, "deuxième rebirth plus loin")
	egal(Economie.zoneRebirth(500), 70, "rebirth : jamais au-delà de la dernière zone")
	-- chance des achats
	egal(profil.chances["2"], 60, "chance temporaire gardée")
	egal(profil.chances.x, nil, "chance abîmée retirée")
	egal(Economie.chancePlus({}, {}, true), 1, "aucun achat : chance inchangée")
	egal(Economie.chancePlus({ chance2 = true, chance10 = true, canon101 = true, canon103 = true }, { ["2"] = 5, ["5"] = 0 }, true), 2 * 10 * 15 * 2, "chances multipliées, meilleur canon seulement")
	egal(Economie.chancePlus({ chance2 = true, canon103 = true }, {}, false), 2, "le canon ne compte pas en boutique")
	Economie.ajouterTemps(profil, "chances", 5, 30)
	egal(Economie.tempsEnCours(profil.chances), 5, "la plus forte chance d'abord")
	-- force et argent de la boutique
	egal(profil.forceTemps.y, nil, "force temporaire abîmée retirée")
	profil.force = 5
	egal(Economie.forceTir(profil), 74, "force temporaire : 7 zones plus loin")
	profil.force = 680
	egal(Economie.forceTir(profil), Progression.NIVEAU_MAX, "force temporaire : jamais au-delà du maximum")
	profil.forceTemps = {}
	egal(Economie.forceTir(profil), 680, "sans bonus, la vraie force")
	for _, liste in { Boutique.FORCES, Boutique.FORCES_TEMPS } do
		for _, o in liste do
			egal(Progression.force(Progression.niveau(o.force)), o.force, "la force vendue est exactement celle affichée")
			egal(Economie.inutile(0, o), nil, "au début, toute la force est à vendre")
			assert(Economie.inutile(Progression.NIVEAU_MAX, o), "force au maximum : rien à vendre")
		end
	end
	egal(Economie.inutile(630, Boutique.FORCES[1]), nil, "près du maximum, le plus petit reste à vendre")
	assert(Economie.inutile(630, Boutique.FORCES[2]), "près du maximum, pas de gros pack payé pour rien")
	for i, o in Boutique.ARGENTS do
		egal(Economie.gainArgent(1, 0, o), o.fixe[1], "coffre : trois quarts du jeu au début")
		egal(Economie.gainArgent(1, Progression.forceZone(Reglages.ARGENT_FIN_ZONE), o), o.fixe[2], "coffre : fin du jeu dès la moitié")
		egal(Economie.gainArgent(1e54, Progression.NIVEAU_MAX, o), math.floor(1e54 * o.secondes), "coffre : jamais moins que son temps de revenu")
		assert(i == 1 or o.fixe[1] > Boutique.ARGENTS[i - 1].fixe[1], "coffres du plus petit au plus gros")
	end
	egal(Economie.haltereAtteint(1, 1e39), 69, "sac d'argent du début : haltère 69")
	egal(Economie.haltereAtteint(100, 1e300), 100, "haltères : pas au-delà du dernier")
	for _, o in Boutique.ANIMAUX do
		assert(Especes.parId[o.cle].mult, "animal unique inconnu : " .. o.cle)
	end
	egal(#Boutique.CALENDRIER, 7, "sept jours")
	for n = 20000, 20030 do
		local o = Boutique.duJour(n)
		assert(o[1] ~= o[2] and o[2] ~= o[3] and o[1] ~= o[3] and o[3], "trois offres différentes par jour")
	end
	for _, chance in { 1, 150, 1e5 } do -- les % montrés avant un achat font bien 100
		for _, liste in { Economie.chancesVariantes(chance) } do
			local total = 0
			for _, v in liste do
				total += v
			end
			assert(math.abs(total - 100) < 1e-6, "chances des variantes : total " .. total)
		end
	end
	-- anciennes sauvegardes
	local v1 = { v = 1, argent = 5, force = 15, forceXp = 50, zoneForce = 4, animaux = { a1 = { e = "gelee", p = 1, z = 1 }, a2 = { e = "poussin", p = 1, z = 1 } } }
	Economie.migrer(v1)
	egal(v1.v, 3, "version")
	egal(v1.argent, 5, "argent gardé")
	egal(v1.zoneForce, nil, "zone de force retirée")
	egal(Progression.zoneMax(v1.force), 7, "l'ancien monde 2 reste ouvert")
	assert(v1.haltere > 1 and Progression.HALTERES[v1.haltere].prix <= 300 * 36, "haltère au prix déjà payé")
	assert(Economie.revenuAnimal(v1.animaux.a1) >= 500, "l'animal du monde 2 rapporte au moins autant")
	egal(v1.animaux.a2.e, "poussin", "espèce gardée")
	local v2 = { v = 2, force = 49 * 9 + 4, haltere = 60, canon = 40, index = { renard = true }, animaux = {
		a1 = { e = "renard", p = 1.2, m = 1, z = 2 }, a2 = { e = "poussin", p = 0.9, m = 30, z = 0 }, a3 = { e = "tigre", p = 1, m = 1, z = 0 },
	} }
	Economie.migrer(v2)
	egal(Progression.zoneMax(v2.force), 50, "même zone atteinte")
	egal(v2.haltere, 60, "haltère gardé")
	egal(v2.animaux.a1.e .. v2.animaux.a1.z, "renard2", "espèce et enclos gardés")
	assert(Economie.revenuAnimal(v2.animaux.a1) >= 16 * 1.2, "le Renard rapporte au moins autant")
	assert(Especes.parId[v2.animaux.a2.e].zone >= 30 and Economie.revenuAnimal(v2.animaux.a2) >= 0.9 * 3 ^ 29, "né loin : il garde son revenu")
	assert(Economie.revenuAnimal(v2.animaux.a3) >= 800, "l'ancien Mythique rapporte au moins autant")
	egal(v2.index["renard;normal;normal"], true, "index converti")
end
