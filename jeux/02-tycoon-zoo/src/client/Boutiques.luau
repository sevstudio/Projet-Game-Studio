--[[
	Rôle    : la fenêtre « Boutique » (Robux), ses onglets à gauche (animaux uniques, canons uniques, chances
	          à vie, force, argent, offres du jour, cadeau du jour gratuit) et « Rebirth », plus leurs annonces.
	          Elles demandent ; le serveur ouvre l'achat et livre (server/Achats). Le prix affiché est celui
	          de Roblox. Les chances exactes sont montrées avant tout achat qui les change.
	Origine : ÉCRIT, d'après la veille du coffre (Monster Egg, Store, Daily Rewards, Rebirth)
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Boutique = require(Shared.Boutique)
local Economie = require(Shared.Economie)
local Especes = require(Shared.Especes)
local Format = require(Shared.Format)
local Images = require(Shared.Images)
local Progression = require(Shared.Progression)
local Reglages = require(Shared.Reglages)
local Variantes = require(Shared.Variantes)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Decor = require(script.Parent.Decor)
local Fenetres = require(script.Parent.Fenetres)
local Modeles = require(script.Parent.Modeles)

local O = Fenetres.outils
local joueur = Ui.joueur
local rgb = Color3.fromRGB
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()
local VERT_CLAIR = rgb(140, 255, 100)
local ROBUX = utf8.char(0xE002) -- le symbole Robux des polices de Roblox

local Boutiques = {}

-- « 2 h 05 min », « 12:30 »
local function duree(s: number): string
	s = math.max(0, math.floor(s))
	return if s >= 3600 then ("%d h %02d min"):format(s // 3600, s % 3600 // 60) else ("%d:%02d"):format(s // 60, s % 60)
end

local function avantDemain(): number
	return 86400 - os.time() % 86400 -- les jours changent à minuit UTC, comme au serveur
end

-- Texte remis à jour chaque seconde tant qu'il existe.
local function horloge(t: TextLabel, lire: () -> string)
	t.Text = lire()
	task.spawn(function()
		while t.Parent do
			t.Text = lire()
			task.wait(1)
		end
	end)
end

---------------------------------------------------------------------------------------- Prix

local vrais: { [string]: number } = {} -- [clé] = prix demandé à Roblox

-- Bouton « <Robux> 499 » : le repli de shared/Boutique, puis le vrai prix dès que Roblox a répondu.
local function boutonPrix(parent: Instance, o, couleur: Color3?): TextButton
	local b = Ui.bouton(parent, ROBUX .. " " .. (vrais[o.cle] or o.prix), couleur or Ui.VERT, function()
		Ui.envoyer("acheterRobux", o.cle)
	end)
	b.TextSize, b.ZIndex = 24, 3
	if not vrais[o.cle] and o.id then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(o.id, if o.pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and info.PriceInRobux then
				vrais[o.cle] = info.PriceInRobux
				b.Text = ROBUX .. " " .. info.PriceInRobux
			end
		end)
	end
	return b
end

-- Trèfle vert, violet ou doré selon la puissance.
local function trefle(mult: number): string
	return if mult >= 10 then "chance10" elseif mult >= 5 then "chance5" else "chance"
end

local function titre(c: Instance, texte: string, couleur: Color3, ordre: number)
	local f = Ui.carte(c, couleur, 100, 38)
	f.Size, f.LayoutOrder = UDim2.new(1, 0, 0, 38), ordre
	O.etiquette(f, texte, 24, UDim2.fromOffset(10, 4), UDim2.new(1, -20, 1, -8))
end

------------------------------------------------------------------------------------- Chances

-- « Chance ×N » d'un très bon lancer de ce joueur (jauge à 20, sans cerceau), avec ce que donnent ses achats.
local function chanceCanon(plus: number, zone: number?): number
	return Economie.chanceLancer(joueur:GetAttribute("Canon") or 1, Reglages.JAUGE_MAX, 0, zone or joueur:GetAttribute("ZoneTir") or 1, plus)
end

-- Zone où mènerait le canon avec cette force en plus (seule la plus grosse force temporaire compte).
local function zoneAvec(o): number
	local plus, temps = Progression.niveau(o.force), Progression.niveau(joueur:GetAttribute("ForceTemps") or 0)
	return Progression.zoneMax((joueur:GetAttribute("Force") or 0) + (if o.duree then math.max(plus, temps) else plus + temps))
end

-- Ce que deviendrait la chance au canon une fois l'article acheté.
local function plusAvec(o): number
	local actuel = joueur:GetAttribute("ChanceCanon") or 1
	if o.genre == "temps" then -- seule la plus forte chance temporaire compte
		local temps = joueur:GetAttribute("ChanceTemps") or 1
		return actuel / temps * math.max(temps, o.mult)
	elseif o.genre == "canon" then -- seul le meilleur canon unique compte
		local meilleur = 1
		for _, k in Boutique.CANONS do
			meilleur = if Ui.etat.passes[k.cle] then math.max(meilleur, k.mult) else meilleur
		end
		return actuel / meilleur * math.max(meilleur, o.mult)
	end
	return if Ui.etat.passes[o.cle] then actuel else actuel * o.mult
end

-- « Légendaire  5,2 % > 9,1 % », « Œuf Légende  2 % > 3,9 % »
local function effetChance(parent: Instance, o, position: UDim2, taille: UDim2)
	local avant, apres = chanceCanon(joueur:GetAttribute("ChanceCanon") or 1), chanceCanon(plusAvec(o))
	local bulle = Ui.nouveau("Frame", { BackgroundColor3 = NOIR, BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = position, Size = taille, ZIndex = 3 }, parent)
	for i, l in { { "Légendaire", Economie.chances(avant)[3], Economie.chances(apres)[3] }, { "Œuf Légende", Economie.chancesOeufs(avant)[5] * 100, Economie.chancesOeufs(apres)[5] * 100 } } do
		O.etiquette(bulle, l[1] :: string, 14, UDim2.fromOffset(4, 3 + (i - 1) * 19), UDim2.new(0.42, -4, 0, 18), Ui.OR).TextXAlignment = Enum.TextXAlignment.Left
		O.etiquette(bulle, "≈ " .. Format.pourcent(l[2] :: number, true) .. " > " .. Format.pourcent(l[3] :: number, true), 14, UDim2.new(0.42, 2, 0, 3 + (i - 1) * 19), UDim2.new(0.58, -6, 0, 18), VERT_CLAIR).TextXAlignment = Enum.TextXAlignment.Right
	end
end

-- Tableau complet des chances, sans et avec chaque article de la liste. retour : fenêtre d'où l'on vient.
local function details(articles: { any }, retour: () -> ())
	Ui.ouvrir("Chances exactes", function(c)
		local zone = joueur:GetAttribute("ZoneTir") or 1
		Ui.texte(c, ("Au canon, dans ta zone %d, avec ton meilleur canon et la jauge à 20. Un cerceau ajoute encore de 5 à 25 %% de chance. "):format(zone) .. Format.ARRONDI, 16).LayoutOrder = 1
		local colonnes = { { nom = "Toi", chance = chanceCanon(joueur:GetAttribute("ChanceCanon") or 1) } }
		for _, o in articles do
			if o.force then -- plus de force : une zone plus loin a plus de chance
				table.insert(colonnes, { nom = ("+%s (zone %d)"):format(Format.nombre(o.force), zoneAvec(o)), chance = chanceCanon(joueur:GetAttribute("ChanceCanon") or 1, zoneAvec(o)) })
				continue
			end
			table.insert(colonnes, { nom = "×" .. o.mult .. (if o.genre == "temps" then " " .. o.nom:match("pendant (.+)") else ""), chance = chanceCanon(plusAvec(o)) })
		end
		local lignes = {}
		for i, r in Reglages.RARETES do
			table.insert(lignes, { nom = r.nom, couleur = r.couleur, lire = function(x)
				return Economie.chances(x)[i]
			end })
		end
		for i, oeuf in Reglages.OEUFS do
			table.insert(lignes, { nom = "Œuf : " .. oeuf.nom, lire = function(x)
				return 100 * Economie.chancesOeufs(x)[i]
			end })
		end
		for i, t in Variantes.ORDRE_TAILLES do
			table.insert(lignes, { nom = "Taille : " .. Variantes.TAILLES[t].nom, lire = function(x)
				return (Economie.chancesVariantes(x))[i]
			end })
		end
		for i, m in Variantes.ORDRE_MATIERES do
			table.insert(lignes, { nom = "Matière : " .. Variantes.MATIERES[m].nom, couleur = Variantes.MATIERES[m].couleur, lire = function(x)
				return select(2, Economie.chancesVariantes(x))[i]
			end })
		end
		local large = 0.66 / #colonnes
		for k = 0, #lignes do
			local l = lignes[k]
			local f = Ui.nouveau("Frame", { BackgroundColor3 = if k == 0 then Ui.VIOLET elseif k % 2 == 0 then Ui.CASE else Ui.CASE:Lerp(NOIR, 0.2), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2 + k }, c)
			O.etiquette(f, if l then l.nom else "Chaque lancer donne…", 16, UDim2.fromOffset(8, 3), UDim2.new(0.34, -12, 1, -6), l and l.couleur and O.clair(l.couleur)).TextXAlignment = Enum.TextXAlignment.Left
			for j, col in colonnes do
				O.etiquette(f, if l then Format.pourcent(l.lire(col.chance)) else col.nom, 16, UDim2.new(0.34 + (j - 1) * large, 2, 0, 3), UDim2.new(large, -4, 1, -6), if j > 1 then VERT_CLAIR else nil)
			end
		end
		Ui.texte(c, "L'œuf est tiré d'abord ; il décide ensuite des chances de l'animal, de sa taille et de sa matière. Tes chances à vie se multiplient entre elles et avec ton canon ; une seule chance temporaire à la fois, la plus forte.", 15).LayoutOrder = 40
		O.gros(c, "Retour", Ui.BLEU, 41, retour)
	end, false, Ui.VIOLET, "chance")
end

------------------------------------------------------------------ Animaux, canons et chances

-- Animal unique : son œuf qui tourne, l'animal devant, ce qu'il rapporte, le prix.
local function carteUnique(parent: Instance, o, ordre: number, vedette: boolean?)
	local e = Especes.parId[o.cle]
	local gain = Economie.borne(Ui.etat.baseUnique * e.mult) -- le revenu qu'aura l'animal chez ce joueur
	local h = if vedette then 190 else 176
	local carte = Ui.carte(parent, e.accent:Lerp(rgb(40, 60, 130), 0.35), 270, h)
	carte.LayoutOrder = ordre
	if vedette then
		carte.Size = UDim2.new(1, 0, 0, h)
	end
	O.etiquette(carte, e.nom, if vedette then 28 else 19, UDim2.fromOffset(10, 5), UDim2.new(1, -20, 0, if vedette then 32 else 24))
	O.oeufTournant(carte, 1, 5, UDim2.new(0.25, 0, 0, if vedette then 98 else 72), UDim2.fromOffset(if vedette then 200 else 130, if vedette then 200 else 140), o.cle)
	local v = Ui.miniature(carte, o.cle)
	v.AnchorPoint, v.Position, v.Size, v.ZIndex = Vector2.new(0.5, 0.5), UDim2.new(if vedette then 0.55 else 0.7, 0, 0, if vedette then 104 else 80), UDim2.fromOffset(if vedette then 230 else 160, if vedette then 230 else 160), 2
	if vedette then
		O.etiquette(carte, "+" .. Format.nombre(gain) .. " $/s", 36, UDim2.new(0.7, 0, 0, 36), UDim2.new(0.3, -10, 0, 42), VERT_CLAIR)
		O.etiquette(carte, "soit " .. Format.argent(gain * 3600) .. " par heure", 17, UDim2.new(0.7, 0, 0, 78), UDim2.new(0.3, -10, 0, 22), Ui.OR)
		O.etiquette(carte, "×" .. e.mult .. " ton meilleur animal", 16, UDim2.new(0.7, 0, 0, 101), UDim2.new(0.3, -10, 0, 22))
		local b = boutonPrix(carte, o)
		b.Position, b.Size = UDim2.new(0.7, 0, 1, -58), UDim2.new(0.3, -12, 0, 48)
	else
		O.etiquette(carte, "+" .. Format.nombre(gain) .. " $/s", 26, UDim2.new(0, 8, 1, -56), UDim2.new(0.52, -12, 0, 30), VERT_CLAIR)
		O.etiquette(carte, "×" .. e.mult .. " ton meilleur animal", 13, UDim2.new(0, 8, 1, -27), UDim2.new(0.52, -12, 0, 18))
		local b = boutonPrix(carte, o)
		b.Position, b.Size = UDim2.new(0.52, 0, 1, -52), UDim2.new(0.48, -10, 0, 44)
	end
end

-- Chance ou canon : à acheter une fois, puis à nous pour toujours.
local function cartePass(parent: Instance, o, ordre: number)
	local possede = Ui.etat.passes[o.cle] == true
	local canon = o.genre == "canon"
	local carte = Ui.carte(parent, o.couleur, 180, 252)
	carte.LayoutOrder = ordre
	O.etiquette(carte, o.nom, 20, UDim2.fromOffset(6, 5), UDim2.new(1, -12, 0, 26))
	O.etiquette(carte, if canon then o.mult .. "x plus de chance !" else "Pour toujours !", 16, UDim2.fromOffset(6, 31), UDim2.new(1, -12, 0, 20), Ui.OR)
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 52), Size = UDim2.new(1, -12, 0, 96), ZIndex = 2 }, carte)
	if not (canon and Modeles.vue(cadre, "canon", o.rang)) then
		Ui.icone(cadre, trefle(o.mult), 92)
		O.etiquette(cadre, "×" .. o.mult, 42, UDim2.new(0.5, -10, 0, 48), UDim2.new(0.5, 6, 0, 46))
	end
	effetChance(carte, o, UDim2.new(0, 8, 0, 150), UDim2.new(1, -16, 0, 42))
	local b
	if not possede then
		b = boutonPrix(carte, o)
	elseif canon and Ui.etat.canonMontre ~= o.rang then
		b = Ui.bouton(carte, "ÉQUIPER", Ui.BLEU, function()
			Ui.envoyer("equiper", "canon", o.rang)
		end)
	else
		b = Ui.bouton(carte, if canon then "ÉQUIPÉ" else "À TOI !", Ui.GRIS, function() end)
	end
	b.Position, b.Size, b.TextSize, b.ZIndex = UDim2.new(0, 8, 1, -54), UDim2.new(1, -16, 0, 46), 22, 3
end

local function animaux(c: Instance)
	if Ui.echelleFenetre() == 1 then -- téléphone : sa place va à deux cartes de plus, entières
		titre(c, "Animaux uniques, introuvables dans le jeu", Ui.ROSE, 1)
	end
	local liste = Boutique.ANIMAUX
	carteUnique(c, liste[#liste], 2, true)
	local deux = O.grille(c, UDim2.new(0.5, -5, 0, 176), 3)
	for i = 1, #liste - 1 do
		carteUnique(deux, liste[i], i)
	end
	Ui.texte(c, "L'œuf donne toujours l'animal montré. Son revenu grandit avec toi, et tes visiteurs et rebirths l'augmentent encore.", 15).LayoutOrder = 4
end

-- Rayon de pass (canons ou chances) : trois cartes et le tableau des chances.
local function pass(c: Instance, nom: string, couleur: Color3, liste: { any }, note: string)
	titre(c, nom, couleur, 1)
	if Ui.etat.restreint then
		Ui.texte(c, "Les chances et les canons uniques ne sont pas vendus dans ton pays.", 17).LayoutOrder = 2
		return
	end
	local trois = O.grille(c, UDim2.new(1 / 3, -7, 0, 252), 2)
	for k, o in liste do
		cartePass(trois, o, k)
	end
	local b = Ui.bouton(c, "Détails : toutes les chances exactes", Ui.CASE, function()
		details(liste, Boutiques.revenir)
	end)
	b.Size, b.LayoutOrder = UDim2.new(1, 0, 0, 44), 3
	Ui.texte(c, note, 15).LayoutOrder = 4
end

----------------------------------------------------------------------------- Force et argent

-- Carte basse : l'icône, le gain en gros, ce qu'il change, le prix.
local function carteGain(parent: Instance, o, ordre: number, icone: string, gain: string, effet: string)
	local refus = Economie.inutile(joueur:GetAttribute("Force") or 0, o)
	local carte = Ui.carte(parent, if refus then Ui.GRIS else o.couleur, 180, 156)
	carte.Name, carte.LayoutOrder = o.cle, ordre
	O.etiquette(carte, o.nom, 18, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 24))
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 30), Size = UDim2.fromOffset(62, 66), ZIndex = 2 }, carte)
	Ui.icone(cadre, icone, 64)
	O.etiquette(carte, gain, 30, UDim2.fromOffset(72, 30), UDim2.new(1, -80, 0, 38), VERT_CLAIR)
	O.etiquette(carte, effet, 16, UDim2.fromOffset(72, 68), UDim2.new(1, -80, 0, 28))
	if refus then
		O.etiquette(carte, refus, 16, UDim2.new(0, 8, 1, -52), UDim2.new(1, -16, 0, 44))
	else
		local b = boutonPrix(carte, o)
		b.Position, b.Size = UDim2.new(0, 8, 1, -52), UDim2.new(1, -16, 0, 44)
	end
end

-- Deux rangées : pour de bon, puis temporaire et moins cher. montrer(article) : gain et effet écrits sur la carte.
local function gains(c: Instance, nom: string, couleur: Color3, icone: string, rangees: { { any } }, montrer: (any) -> (string, string)): boolean
	if Ui.etat.restreint then
		titre(c, nom, couleur, 1)
		Ui.texte(c, "Ces articles ne sont pas vendus dans ton pays.", 17).LayoutOrder = 2
		return false
	end
	if Ui.echelleFenetre() == 1 then -- téléphone : sa place va aux cartes
		titre(c, nom, couleur, 1)
	end
	titre(c, "Temporaire, à petit prix", Ui.TURQUOISE, 3)
	for i, liste in rangees do
		local trois = O.grille(c, UDim2.new(1 / 3, -7, 0, 156), i * 2)
		for k, o in liste do
			carteGain(trois, o, k, icone, montrer(o))
		end
	end
	return true
end

local function forces(c: Instance)
	local vendu = gains(c, "Force : vole beaucoup plus loin", Ui.ORANGE, "force", { Boutique.FORCES, Boutique.FORCES_TEMPS }, function(o)
		local zone = joueur:GetAttribute("ZoneTir") or 1
		local effet = ("Zone %d > %d"):format(zone, zoneAvec(o))
		if o.duree and zoneAvec(o) == zone then -- déjà en cours, ou plus petite que celle en cours : du temps en plus
			effet = "+" .. o.duree // 60 .. " min"
		end
		return "+" .. Format.nombre(o.force), effet
	end)
	if not vendu then
		return
	end
	local deux = O.grille(c, UDim2.new(0.5, -5, 0, 44), 5)
	for i, liste in { Boutique.FORCES, Boutique.FORCES_TEMPS } do -- toutes les chances exactes, avant l'achat
		Ui.bouton(deux, if i == 1 then "Chances exactes" else "Chances exactes (temporaire)", Ui.CASE, function()
			details(liste, Boutiques.revenir)
		end).LayoutOrder = i
	end
	Ui.texte(c, "La force temporaire compte au canon, et son temps ne s'écoule que pendant que tu joues. Une seule à la fois, la plus grosse. Un rebirth remet ta force à zéro, même achetée ; la temporaire reste.", 15).LayoutOrder = 6
end

local function argents(c: Instance)
	local revenu, force = joueur:GetAttribute("Revenu") or 0, joueur:GetAttribute("Force") or 0
	local rang = joueur:GetAttribute("Haltere") or 1
	local vendu = gains(c, "Argent : avance à toute vitesse", Ui.VERT, "argent", { Boutique.ARGENTS, Boutique.ARGENTS_TEMPS }, function(o)
		if o.duree then
			return "×" .. o.mult, if revenu > 0 then Format.nombre(revenu) .. " > " .. Format.nombre(revenu * o.mult) .. " $/s" else "sur ton revenu"
		end
		local gain = Economie.gainArgent(revenu, force, o)
		local atteint = Economie.haltereAtteint(rang, (joueur:GetAttribute("Argent") or 0) + gain)
		return "+" .. Format.argent(gain), if atteint > rang then ("Haltère %d > %d"):format(rang, atteint) else Format.nombre(o.secondes / 3600) .. " h de revenu"
	end)
	if vendu then
		Ui.texte(c, "Le temps ne s'écoule que pendant que tu joues. Un seul multiplicateur à la fois, le plus gros. Un rebirth remet ton argent à zéro, même acheté ; le multiplicateur reste.", 15).LayoutOrder = 5
	end
end

------------------------------------------------------------------------------ Offres du jour

local function offres(c: Instance)
	titre(c, "Offres du jour, à petit prix", Ui.TURQUOISE, 1)
	local t = Ui.texte(c, "", 20, Ui.OR)
	t.LayoutOrder = 2
	horloge(t, function()
		return "Nouvelles offres dans " .. duree(avantDemain())
	end)
	local trois = O.grille(c, UDim2.new(1 / 3, -7, 0, 262), 3)
	local chances = {}
	for i, o in Boutique.duJour(os.time() // 86400) do
		local bloque = o.hasard and Ui.etat.restreint
		local carte = Ui.carte(trois, if bloque then Ui.GRIS else o.couleur, 180, 262)
		carte.LayoutOrder = i
		O.etiquette(carte, o.nom, 19, UDim2.fromOffset(6, 5), UDim2.new(1, -12, 0, 44))
		local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 52), Size = UDim2.new(1, -12, 0, 100), ZIndex = 2 }, carte)
		Ui.icone(cadre, if o.mult then trefle(o.mult) else "argent", 96)
		if o.mult then
			O.etiquette(cadre, "×" .. o.mult, 42, UDim2.new(0.5, -10, 0, 52), UDim2.new(0.5, 6, 0, 46))
			if not bloque then
				table.insert(chances, o)
				effetChance(carte, o, UDim2.new(0, 8, 0, 156), UDim2.new(1, -16, 0, 42))
			end
		else
			local gain = Economie.gainArgent(joueur:GetAttribute("Revenu") or 0, joueur:GetAttribute("Force") or 0, o)
			O.etiquette(carte, "+" .. Format.argent(gain), 24, UDim2.new(0, 8, 0, 160), UDim2.new(1, -16, 0, 34), VERT_CLAIR)
		end
		if bloque then
			O.etiquette(carte, "Pas vendu dans ton pays", 16, UDim2.new(0, 8, 1, -54), UDim2.new(1, -16, 0, 44))
		else
			local b = boutonPrix(carte, o)
			b.Position, b.Size = UDim2.new(0, 8, 1, -56), UDim2.new(1, -16, 0, 48)
		end
	end
	if #chances > 0 then
		local b = Ui.bouton(c, "Détails : toutes les chances exactes", Ui.CASE, function()
			details(chances, Boutiques.revenir)
		end)
		b.Size, b.LayoutOrder = UDim2.new(1, 0, 0, 44), 4
		Ui.texte(c, "Le temps ne s'écoule que pendant que tu joues.", 15).LayoutOrder = 5
	end
end

---------------------------------------------------------------------------------- Calendrier

local function calendrier(c: Instance)
	local etat = Ui.etat
	titre(c, "Cadeau du jour, gratuit !", Ui.ORANGE, 1)
	local dispo, total = etat.quotidienne, #Boutique.CALENDRIER
	-- pris dans la semaine en cours ; la semaine finie reste affichée jusqu'au lendemain
	local pris = etat.calendrier % total
	if pris == 0 and etat.calendrier > 0 and not dispo then
		pris = total
	end
	local t = Ui.texte(c, "", 20, Ui.OR)
	t.LayoutOrder = 2
	horloge(t, function()
		return if dispo then "Ton cadeau du jour est prêt !" else "Prochain cadeau dans " .. duree(avantDemain())
	end)
	local cadre = O.vide(c, 258, 3)
	for i, cadeau in Boutique.CALENDRIER do
		local grand, eu, pret = i == total, i <= pris, dispo and i == pris + 1
		local b = Ui.nouveau("TextButton", {
			Name = "Jour" .. i, Text = "", AutoButtonColor = pret, BorderSizePixel = 0,
			BackgroundColor3 = if pret then Ui.OR elseif eu then rgb(70, 150, 60) elseif grand then Ui.VIOLET else rgb(60, 120, 200),
			Position = if grand then UDim2.new(0.62, 4, 0, 3) else UDim2.new((i - 1) % 3 * 0.205, 3, 0, 3 + (i - 1) // 3 * 128),
			Size = if grand then UDim2.new(0.38, -7, 0, 250) else UDim2.new(0.205, -8, 0, 122),
		}, cadre)
		Ui.plots(b, 24)
		Ui.contour(b, if pret then 5 else 3, if pret then BLANC else nil)
		O.etiquette(b, "Jour " .. i, if grand then 26 else 17, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, if grand then 30 else 21))
		local image = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, if grand then 36 else 26), Size = UDim2.new(1, 0, 0, if grand then 160 else 58), ZIndex = 2 }, b)
		local texte
		if cadeau.animal and not etat.index[cadeau.animal .. ";normal;normal"] then
			O.oeufTournant(image, 1, 5, UDim2.fromScale(0.27, 0.5), UDim2.fromOffset(120, 160), cadeau.animal)
			local v = Ui.miniature(image, cadeau.animal)
			v.AnchorPoint, v.Position, v.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.68, 0.55), UDim2.fromOffset(180, 180)
			texte = Especes.parId[cadeau.animal].nom .. "\n+" .. Format.nombre(Economie.borne(etat.baseUnique * Especes.parId[cadeau.animal].mult)) .. " $/s"
		elseif cadeau.mult then
			Ui.icone(image, trefle(cadeau.mult), 54)
			texte = ("Chance ×%d\n%d min"):format(cadeau.mult, cadeau.duree // 60)
		else
			Ui.icone(image, "argent", if grand then 130 else 54)
			texte = "+" .. Format.argent(math.max(Reglages.CADEAU_MIN, (joueur:GetAttribute("Revenu") or 0) * cadeau.secondes))
		end
		O.etiquette(b, if pret then "PRENDRE !" else texte, if grand then 21 else 15, UDim2.new(0, 3, 1, if grand then -52 else -37), UDim2.new(1, -6, 0, if grand then 46 else 33), if eu then VERT_CLAIR else nil)
		if eu then -- coche verte
			local coche = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Position = UDim2.new(1, -16, 0, 14), Size = UDim2.fromOffset(34, 30), ZIndex = 5 }, b)
			for z, bord in { 3, 0 } do
				for _, x in { { 6, 13, 14 }, { 19, 9, 25 } } do
					Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x[1] + 2, x[2] + 4), Size = UDim2.fromOffset(7 + 2 * bord, x[3] + 2 * bord), Rotation = if x[1] == 6 then -45 else 45, BackgroundColor3 = if z == 1 then Ui.NOIR else Ui.VERT, BorderSizePixel = 0, ZIndex = z }, coche)
				end
			end
		end
		if pret then
			Ui.rebond(b, 0.85)
			b.Activated:Connect(function()
				Ui.son("REUSSITE", 1.2, 0.5)
				Ui.envoyer("quotidienne")
			end)
		end
	end
	Ui.texte(c, "Un cadeau par jour. Un jour manqué ne te fait rien perdre.", 16).LayoutOrder = 4
end

------------------------------------------------------------------------------------ Boutique

local RAYONS = {
	{ nom = "Animaux", icone = "patte", couleur = Ui.ROSE, remplir = animaux },
	{ nom = "Canons", icone = "canon", couleur = Ui.VIOLET, remplir = function(c)
		pass(c, "Canons uniques, ultra chanceux", Ui.VIOLET, Boutique.CANONS, "Un seul canon unique compte à la fois : le plus chanceux que tu possèdes.")
	end },
	{ nom = "Chances", icone = "chance", couleur = Ui.BLEU, remplir = function(c)
		pass(c, "Chance à vie, sur tous tes œufs", Ui.BLEU, Boutique.CHANCES, "Les chances à vie se multiplient entre elles et avec ton canon.")
	end },
	{ nom = "Force", icone = "force", couleur = Ui.ROUGE, remplir = forces },
	{ nom = "Argent", icone = "argent", couleur = Ui.VERT, remplir = argents },
	{ nom = "Offres", icone = "offre", couleur = Ui.TURQUOISE, remplir = offres },
	{ nom = "Cadeau", icone = "cadeau", couleur = Ui.ORANGE, remplir = calendrier },
}
local rayon = 1

-- Carrés à gauche : logo et nom ; celui qui est ouvert est cerné de blanc.
local function onglets(colonne: Frame)
	for i, r in RAYONS do
		-- toute la case se touche : sur téléphone, le carré seul est trop petit pour le doigt
		local case = Ui.nouveau("TextButton", { Name = r.nom, Text = "", BackgroundTransparency = 1, Position = UDim2.fromScale(0, (i - 1) / #RAYONS), Size = UDim2.fromScale(1, 1 / #RAYONS) }, colonne)
		local b = Ui.nouveau("Frame", { BackgroundColor3 = if i == rayon then r.couleur else r.couleur:Lerp(NOIR, 0.35), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -9, 1, -9) }, case)
		Ui.nouveau("UIAspectRatioConstraint", {}, b)
		Ui.plots(b, 26)
		Ui.contour(b, 4, if i == rayon then BLANC else nil)
		local image = Ui.icone(b, r.icone, 60)
		image.Size, image.Position = UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.5, 0.4)
		O.etiquette(b, r.nom, 17, UDim2.new(0, -5, 0.73, 0), UDim2.new(1, 10, 0.27, 0)).ZIndex = 3
		if r.remplir == calendrier and Ui.etat.quotidienne then
			Ui.pastille(b, "1")
		end
		Ui.animer(case)
		case.Activated:Connect(function()
			Ui.son("CLIC", 1)
			rayon = i
			Ui.rafraichir(true)
		end)
	end
end

function Boutiques.revenir() -- sur l'onglet quitté
	if Ui.etat then
		Ui.ouvrir("Boutique", function(c)
			RAYONS[rayon].remplir(c)
		end, false, rgb(196, 60, 250), "boutique", onglets)
	end
end

function Boutiques.boutique()
	rayon = 1
	Boutiques.revenir()
end

------------------------------------------------------------------------------------- Rebirth

function Boutiques.rebirth()
	Ui.ouvrir("Rebirth", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		local n, force = etat.rebirths, joueur:GetAttribute("Force") or 0
		local zone = Economie.zoneRebirth(n)
		local cadre = O.vide(c, 112, 1)
		for i, m in { n, n + 1 } do
			local carte = Ui.carte(cadre, if i == 1 then Ui.CASE else Ui.VIOLET, 100, 106)
			carte.Position, carte.Size = UDim2.new(if i == 1 then 0 else 0.58, 3, 0, 3), UDim2.new(0.42, -6, 0, 106)
			O.etiquette(carte, "Rebirth " .. m, 28, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 34))
			O.etiquette(carte, "Argent ×" .. Format.nombre(Economie.multRebirth(m)), 24, UDim2.fromOffset(8, 42), UDim2.new(1, -16, 0, 30), VERT_CLAIR)
			O.etiquette(carte, "XP ×" .. Format.nombre(Reglages.REBIRTH_XP ^ m), 18, UDim2.fromOffset(8, 73), UDim2.new(1, -16, 0, 24), rgb(110, 205, 255))
		end
		local milieu = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.42, 0), Size = UDim2.fromScale(0.16, 1) }, cadre)
		Ui.icone(milieu, "rebirth", 84)
		Ui.texte(c, "TU PERDS : ton argent et ta force (même achetés), tes haltères, ton affiche et tes animaux normaux.", 19, rgb(255, 92, 92)).LayoutOrder = 2
		Ui.texte(c, "TU GARDES : tes enclos, tes canons, ton index, tes animaux uniques, tes chances et tes bonus de temps.", 19, VERT_CLAIR).LayoutOrder = 3
		local peut = Economie.peutRebirth({ force = force, rebirths = n })
		local but = Progression.forceZone(zone)
		local barre = O.vide(c, 38, 4)
		local fond, regler = Ui.barre(barre, Ui.VIOLET, 32)
		fond.Position, fond.Size = UDim2.fromOffset(3, 3), UDim2.new(1, -6, 0, 32)
		regler(force / but, if peut then "Prêt !" else ("Zone %d : force %s / %s"):format(zone, Format.nombre(Progression.force(force)), Format.nombre(Progression.force(but))))
		O.gros(c, if peut then "FAIRE UN REBIRTH" else "Atteins la zone " .. zone, if peut then Ui.VERT else Ui.GRIS, 5, function()
			if peut then
				O.confirmer("Sûr ?", ("Tu recommences au début, avec l'argent ×%s pour toujours.\nTes animaux normaux partent : tu ne pourras pas revenir en arrière."):format(Format.nombre(Economie.multRebirth(n + 1))), "Rebirth !", function()
					Ui.envoyer("rebirth")
				end, Ui.fermer, Ui.ROUGE)
			end
		end)
	end, false, Ui.VIOLET, "rebirth")
end

------------------------------------------------------------------------------------ Annonces

-- Éclat animé derrière l'icône (outils-3d/eclat.py) : 16 images, quatre par planche, blanches pour être teintées.
local ECLAT, ECLAT_IMAGES, ECLAT_FPS = { Images.eclat1, Images.eclat2, Images.eclat3, Images.eclat4 }, 16, 24
task.spawn(function() -- déjà là quand l'annonce part
	ContentProvider:PreloadAsync(ECLAT)
end)

local DUREE = 3.4 -- secondes d'annonce

local function imageEclat(label: ImageLabel, n: number)
	local k = n % 4
	label.Image = ECLAT[n // 4 + 1]
	label.ImageRectOffset = Vector2.new(k % 2 * 512, k // 2 * 512)
end

-- Grande annonce au milieu : l'icône tombe devant l'éclat, qui jaillit, tourne, puis rentre. Pour ce qui dure toujours.
local function grande(icone: string, haut: string, bas: string, couleur: Color3, son: string)
	Ui.fermer(true)
	local e = Ui.echelle() -- téléphone : tout tient dans la hauteur
	local calme = Ui.reduit()
	local fond = Ui.nouveau("Frame", { Name = "GrandeAnnonce", Position = UDim2.fromOffset(-300, -300), Size = UDim2.new(1, 600, 1, 600), BackgroundColor3 = NOIR, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 40 }, Ui.gui)
	TweenService:Create(fond, TweenInfo.new(0.25), { BackgroundTransparency = 0.35 }):Play()
	local eclat = Ui.nouveau("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(620 * e, 620 * e), BackgroundTransparency = 1, ImageColor3 = couleur, ImageRectSize = Vector2.new(512, 512) }, fond)
	imageEclat(eclat, if calme then ECLAT_IMAGES - 1 else 0)
	local centre = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(170 * e, 170 * e), BackgroundTransparency = 1, ZIndex = 3 }, fond)
	Ui.icone(centre, icone, 170 * e)
	for k, l in { { haut, 64, BLANC, 150 }, { bas, 30, couleur:Lerp(BLANC, 0.55), 222 } } do
		local t = Ui.texte(fond, l[1] :: string, (l[2] :: number) * e, l[3] :: Color3)
		t.AnchorPoint, t.Position, t.Size, t.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.42, (l[4] :: number) * e), UDim2.new(1, -640, 0, 40 * e), 4
		Ui.rebond(t, 0.2 * k)
	end
	Ui.son(son, 4, 0.6)
	Ui.son("ETOILES", 3, 0.4)
	Decor.confettis((joueur.Character and joueur.Character:GetPivot().Position or Vector3.zero) + Vector3.new(0, 5, 0), couleur, 40)
	local debut = os.clock()
	local boucle
	boucle = RunService.RenderStepped:Connect(function()
		local t = os.clock() - debut
		if t > DUREE or not fond.Parent then
			boucle:Disconnect()
			fond:Destroy()
		elseif not calme then
			-- à l'endroit au début, à l'envers à la fin
			imageEclat(eclat, math.clamp(math.floor(math.min(t, DUREE - t) * ECLAT_FPS), 0, ECLAT_IMAGES - 1))
			eclat.Rotation = t * 22
			centre.Position = UDim2.new(0.5, 0, 0.42, -500 * math.max(0, 1 - t * 3) ^ 2)
			centre.Rotation = math.sin(t * 5) * 6
		end
	end)
end

-- Bonus temporaire : une plaque glisse depuis la droite, puis file se ranger dans son compteur du HUD.
-- genre : « chance », « argent » ou « force ».
local function passagere(genre: string, icone: string, texte: string, secondes: number)
	Ui.fermer(true)
	local plaque = Ui.carte(Ui.gui, Ui.TURQUOISE, 330, 92)
	plaque.Name, plaque.AnchorPoint, plaque.ZIndex = "BonusPassager", Vector2.new(0.5, 0.5), 40
	plaque.Position = UDim2.new(1, 200, 0.32, 0)
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(80, 80), ZIndex = 2 }, plaque)
	Ui.icone(cadre, icone, 80)
	O.etiquette(plaque, texte, 34, UDim2.fromOffset(98, 8), UDim2.new(1, -108, 0, 42))
	O.etiquette(plaque, "+" .. duree(secondes) .. " de jeu", 21, UDim2.fromOffset(98, 52), UDim2.new(1, -108, 0, 28), Ui.OR)
	Ui.son("PASSAGE", 1, 0.5)
	Ui.son("DING", 1.5, 0.5)
	local calme = Ui.reduit()
	local echelle = Ui.nouveau("UIScale", {}, plaque)
	TweenService:Create(plaque, TweenInfo.new(if calme then 0 else 0.45, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.32) }):Play()
	task.delay(1.9, function()
		if not calme then
			local vol = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(plaque, vol, { Position = Hud.placeBonus(genre) }):Play()
			TweenService:Create(echelle, vol, { Scale = 0.25 }):Play()
			task.wait(0.5)
		end
		plaque:Destroy()
		Hud.rebondBonus(genre)
	end)
end

-- Événement « chance » du serveur : sans durée, elle est à vie.
function Boutiques.chance(data)
	if data.duree then
		passagere("chance", trefle(data.mult), "Chance ×" .. data.mult, data.duree)
	else
		grande(trefle(data.mult), "CHANCE ×" .. data.mult, "POUR TOUJOURS !", Ui.OR, "HARPE")
	end
end

-- Événement « boost » du serveur : argent ou force achetés, temporaires s'ils ont une durée.
function Boutiques.boost(data)
	local force = data.genre == "force"
	if data.duree then
		passagere(data.genre, data.genre, if force then "Force +" .. Format.nombre(data.valeur) else "Argent ×" .. data.valeur, data.duree)
	elseif force then
		grande("force", "FORCE +" .. Format.nombre(data.valeur), "Ton canon t'emmène à la zone " .. data.zone, Ui.ORANGE, "HARPE")
	else
		grande("argent", "+" .. Format.argent(data.valeur), "À dépenser tout de suite !", Ui.VERT, "HARPE")
	end
end

function Boutiques.faitRebirth(data)
	grande("rebirth", "REBIRTH " .. data.n, "Argent ×" .. Format.nombre(Economie.multRebirth(data.n)) .. " pour toujours", Ui.VIOLET, "MAGIE")
end

------------------------------------------------------------------------------ Tuiles du HUD

Hud.brancher({ boutique = Boutiques.boutique, rebirth = Boutiques.rebirth })

return Boutiques
