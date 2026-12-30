--[[
	Rôle    : les fenêtres : accueil, zoo (enclos, animaux posés, décors), stand à œufs, boutique
	          (haltères et canons), voyage (70 zones), index par zone avec les variantes, revenus hors
	          ligne. Elles ne font qu'afficher et demander au serveur. L'inventaire : Inventaire.luau.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Progression = require(Shared.Progression)
local Creature = require(Shared.Creature)
local Variantes = require(Shared.Variantes)
local ZONES = require(Shared.Zones)
local Ui = require(script.Parent.Ui)
local Modeles = require(script.Parent.Modeles)

local Fenetres = {}

local rgb = Color3.fromRGB
local COULEURS_THEME = { prairie = rgb(76, 200, 46), foret = rgb(30, 130, 60), cristal = rgb(150, 90, 235) }

-- Dernier état reçu, avec la force du moment (elle monte entre deux états).
local function etatActuel()
	local etat = Ui.etat
	if etat then
		etat.force = Ui.joueur:GetAttribute("Force") or etat.force
	end
	return etat
end

local function pourcent(n: number): string
	-- deux décimales sous 1 % : 0,08 % ne doit pas s'afficher 0,1 %
	local texte = if n < 1 then string.format("%.2f", n) else (string.format("%.1f", n):gsub("%.0$", ""))
	return (texte:gsub("%.", ",")) .. " %"
end

-- Couleur éclaircie : lisible en texte sur sa propre teinte.
local function clair(couleur: Color3): Color3
	return couleur:Lerp(Color3.new(1, 1, 1), 0.5)
end

local function vide(parent: Instance, hauteur: number, ordre: number?): Frame
	return Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, hauteur), LayoutOrder = ordre or 0 }, parent)
end

local function grille(parent: Instance, cellule: UDim2, ordre: number?): Frame
	local f = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = ordre or 0 }, parent)
	Ui.nouveau("UIGridLayout", { CellSize = cellule, CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, f)
	Ui.nouveau("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, f)
	return f
end

-- Texte à position fixe, qui rétrécit au lieu de déborder.
local function etiquette(parent: Instance, texte: string, taille: number, position: UDim2, dimension: UDim2, couleur: Color3?): TextLabel
	local t = Ui.texte(parent, texte, taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position = position
	t.Size = dimension
	t.TextScaled = true
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = taille }, t)
	return t
end

local function gros(parent: Instance, texte: string, couleur: Color3, ordre: number, surClic: () -> ()): TextButton
	local b = Ui.bouton(parent, texte, couleur, surClic)
	b.Size = UDim2.new(1, 0, 0, 58)
	b.TextSize = 28
	b.LayoutOrder = ordre
	return b
end

-- Œuf d'une zone (palier 1 à 5) qui tourne doucement.
local function oeufTournant(parent: Instance, zone: number, palier: number, position: UDim2, taille: UDim2)
	local v = Ui.nouveau("ViewportFrame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = taille, Ambient = rgb(180, 180, 190), LightDirection = Vector3.new(-1, -2, 1), ZIndex = 2 }, parent)
	local monde = Ui.nouveau("WorldModel", {}, v)
	local oeuf = Creature.oeuf(CFrame.new(), zone, palier, monde)
	local camera = Ui.nouveau("Camera", { FieldOfView = 35 }, v)
	v.CurrentCamera = camera
	local centre, boite = oeuf:GetBoundingBox()
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0, 0.12, -1) * boite.Magnitude * 1.5, centre.Position)
	if Ui.reduit() then
		return
	end
	local depart = oeuf:GetPivot()
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if not v.Parent then
			connexion:Disconnect()
			return
		end
		local t = os.clock()
		oeuf:PivotTo(depart * CFrame.Angles(0, t * 1.2, math.sin(t * 3) * 0.09))
	end)
end

function Fenetres.premierOeuf()
	Ui.ouvrir("Bienvenue au Zoo !", function(c)
		-- téléphone : tout est plus bas, le bouton doit se voir sans défiler
		local bas = workspace.CurrentCamera.ViewportSize.Y < 450 -- Ui.gui n'a pas encore sa taille à l'arrivée
		local hautScene, hautPas = if bas then 60 else 96, if bas then 62 else 88
		local scene = Ui.carte(c, Ui.BLEU, 580, hautScene)
		scene.Size = UDim2.new(1, 0, 0, hautScene)
		scene.LayoutOrder = 1
		oeufTournant(scene, 1, 3, UDim2.new(0.16, 0, 0.5, 0), UDim2.fromOffset(hautScene - 4, hautScene - 4))
		etiquette(scene, "Ton premier œuf est offert !\nIl contient un animal Rare.", 24, UDim2.new(0.3, 0, 0, 8), UDim2.new(0.68, 0, 1, -16))
		local pas = grille(c, UDim2.new(0.333, -7, 0, hautPas), 2)
		for k, e in { { "force", "Entraîne ta force", Ui.TURQUOISE }, { "oeuf", "Lance-toi chercher des œufs", Ui.ORANGE }, { "argent", "Ton zoo te rapporte", Ui.VERT } } do
			local carte = Ui.carte(pas, e[3], 190, hautPas)
			carte.LayoutOrder = k
			Ui.icone(carte, e[1], if bas then 34 else 46).Position = UDim2.fromScale(0.5, 0.32)
			etiquette(carte, e[2], 16, UDim2.new(0, 4, 0.62, 0), UDim2.new(1, -8, 0.36, 0))
		end
		gros(c, "Ouvrir mon œuf !", Ui.VERT, 3, function()
			Ui.fermer(true)
			Ui.envoyer("premierOeuf")
		end)
	end, true, Ui.ORANGE, "oeuf")
end

local function confirmer(titre: string, texte: string, oui: string, faire: () -> (), retour: () -> (), couleur: Color3?)
	Ui.ouvrir(titre, function(c)
		Ui.texte(c, texte, 21).LayoutOrder = 1
		local choix = Ui.rangee(c, 56)
		choix.LayoutOrder = 2
		Ui.bouton(choix, "Non", Ui.GRIS, retour).LayoutOrder = 1
		Ui.bouton(choix, oui, couleur or Ui.VERT, function()
			faire()
			retour()
		end).LayoutOrder = 2
	end, false, Ui.ROUGE)
end

-- Animal posé dans un enclos : portrait, revenu, bouton pour le reprendre.
local function carteAnimal(parent: Instance, id: string, a, ordre: number)
	local couleur = Ui.couleurAnimal(a)
	local carte = Ui.carte(parent, couleur:Lerp(Color3.new(), 0.45), 260, 62)
	carte.LayoutOrder = ordre
	local v = Ui.miniature(carte, a.e, false, a.t, a.m)
	v.Position, v.Size = UDim2.fromOffset(3, 4), UDim2.fromOffset(54, 54)
	for k, l in { { Especes.parId[a.e].nom, 16 }, { Ui.varianteAnimal(a), 13, clair(couleur) }, { Format.nombre(Economie.revenuAnimal(a)) .. " $/s", 15, rgb(140, 255, 100) } } do
		etiquette(carte, l[1] :: string, l[2] :: number, UDim2.fromOffset(60, 4 + (k - 1) * 19), UDim2.new(1, -144, 0, 18), l[3] :: Color3?).TextXAlignment = Enum.TextXAlignment.Left
	end
	local b = Ui.bouton(carte, "Reprendre", Ui.BLEU, function()
		Ui.envoyer("placer", id, 0)
	end)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -6, 0.5, 0)
	b.Size = UDim2.fromOffset(74, 46)
	b.TextSize = 14
	b.ZIndex = 2
end

local function confirmerDecor(zone: number, theme: string)
	local prix = Economie.prixDecor(Ui.etat.palier, zone)
	confirmer("Changer l'enclos " .. zone .. " ?", ("Décor %s pour %s.\nLes %d animaux de l'enclos retournent dans ton inventaire (aucun n'est perdu)."):format(
		Especes.THEMES[theme].nom, Format.argent(prix), Economie.compter(Ui.etat, zone)), "Remplacer", function()
		Ui.envoyer("remplacerZone", zone, theme)
	end, Fenetres.zoo, Ui.ROUGE)
end

function Fenetres.zoo()
	Ui.ouvrir("Mon zoo", function(c)
		local etat = etatActuel()
		if not etat then
			return
		end
		local revenu = Ui.texte(c, "Revenu : " .. Format.nombre(Ui.joueur:GetAttribute("Revenu") or 0) .. " $/s", 28, rgb(140, 255, 100))
		revenu.LayoutOrder = 1
		gros(c, "Placer les meilleurs", Ui.VERT, 2, function()
			confirmer("Placer les meilleurs ?", "Tes animaux qui rapportent le plus vont dans les enclos, les autres dans ton inventaire.", "Placer", function()
				Ui.envoyer("placerMeilleurs")
			end, Fenetres.zoo)
		end)
		for z = 1, 2 do
			local capacite = Economie.capacite(etat.palier, z)
			local theme = etat.themes[z]
			local carte = Ui.carte(c, if capacite > 0 then COULEURS_THEME[theme] or Ui.VERT else Ui.GRIS, 580, 124)
			carte.Size = UDim2.new(1, 0, 0, if capacite > 0 then 124 else 56)
			carte.LayoutOrder = 1 + z * 2
			if capacite == 0 then
				etiquette(carte, "Enclos " .. z .. " : achète-le au sol dans ton zoo", 20, UDim2.fromOffset(10, 8), UDim2.new(1, -20, 1, -16))
				continue
			end
			local n = Economie.compter(etat, z)
			etiquette(carte, ("Enclos %d • %s"):format(z, Especes.THEMES[theme].nom), 22, UDim2.fromOffset(10, 6), UDim2.new(0.55, 0, 0, 26)).TextXAlignment = Enum.TextXAlignment.Left
			local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.6, 0, 0, 8), Size = UDim2.new(0.4, -10, 0, 24), ZIndex = 2 }, carte)
			local _, regler = Ui.barre(cadre, Ui.BLEU, 22)
			regler(n / capacite, ("%d / %d"):format(n, capacite))
			etiquette(carte, "Changer le décor :", 15, UDim2.fromOffset(10, 40), UDim2.new(1, -20, 0, 18)).TextXAlignment = Enum.TextXAlignment.Left
			local rangee = Ui.rangee(carte, 52)
			rangee.Position = UDim2.fromOffset(8, 64)
			rangee.Size = UDim2.new(1, -16, 0, 52)
			rangee.ZIndex = 2
			for k, id in Especes.ORDRE_THEMES do
				local t = Especes.THEMES[id]
				if id ~= theme then
					local ouvert = Economie.decorOuvert(id, etat.force)
					local b = Ui.bouton(rangee, t.nom .. "\n" .. (if ouvert then Format.argent(Economie.prixDecor(etat.palier, z)) else "Zone " .. Reglages.DECOR_CRISTAL_ZONE),
						-- décoration : rouge quand on peut la payer, grise sinon
						if ouvert and (Ui.joueur:GetAttribute("Argent") or 0) >= Economie.prixDecor(etat.palier, z) then Ui.ROUGE else Ui.GRIS, function()
							if ouvert then
								confirmerDecor(z, id)
							end
						end)
					b.LayoutOrder = k
				end
			end
			local ids = {}
			for id, a in etat.animaux do
				if a.z == z then
					table.insert(ids, id)
				end
			end
			table.sort(ids, function(i, j)
				local x, y = Economie.revenuAnimal(etat.animaux[i]), Economie.revenuAnimal(etat.animaux[j])
				if x ~= y then
					return x > y
				end
				return i < j
			end)
			local liste = grille(c, UDim2.new(0.5, -5, 0, 62), 2 + z * 2)
			for k, id in ids do
				carteAnimal(liste, id, etat.animaux[id], k)
			end
		end
	end, false, Ui.VERT, "patte")
end

local TAILLES, MATIERES = Variantes.ORDRE_TAILLES, Variantes.ORDRE_MATIERES
local NB_VARIANTES = #TAILLES * #MATIERES

-- index du serveur : [« e;t;m »] = true
local function vus(index, espece: string): number
	local n = 0
	for _, t in TAILLES do
		for _, m in MATIERES do
			if index[espece .. ";" .. t .. ";" .. m] then
				n += 1
			end
		end
	end
	return n
end

-- L'œuf de la boutique : la zone, ses trois animaux avec leurs chances (celles du tirage), le prix.
function Fenetres.stand()
	Ui.ouvrir("Boutique d'œufs", function(c)
		local etat = etatActuel()
		if not etat then
			return
		end
		local rang = Progression.zoneMax(etat.force)
		local zone = Progression.zone(rang)
		Ui.texte(c, "Au canon, c'est gratuit et tu as plus de chance !", 16).LayoutOrder = 1
		local carte = Ui.carte(c, zone.couleur:Lerp(Color3.new(), 0.3), 540, 198)
		carte.Size = UDim2.new(1, 0, 0, 198)
		carte.LayoutOrder = 2
		etiquette(carte, zone.emoji .. " Œuf de la zone " .. zone.nom, 24, UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 28))
		oeufTournant(carte, rang, 3, UDim2.new(0.13, 0, 0, 90), UDim2.new(0.24, 0, 0, 104))
		for i, chance in Economie.chances(Economie.chanceZone(rang) * Reglages.CHANCE_ACHAT) do
			local r = Reglages.RARETES[i]
			local espece = Especes.parId[Economie.especeDe(rang, i)]
			local connu = vus(etat.index, espece.id) > 0
			local case = Ui.nouveau("Frame", { BackgroundColor3 = r.couleur:Lerp(Color3.new(), 0.4), BorderSizePixel = 0, Position = UDim2.new(0.26 + (i - 1) * 0.245, 3, 0, 38), Size = UDim2.new(0.245, -9, 0, 102), ZIndex = 2 }, carte)
			Ui.coin(case)
			Ui.contour(case)
			local v = Ui.miniature(case, espece.id, not connu)
			v.AnchorPoint, v.Position, v.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 17), UDim2.fromOffset(66, 66)
			etiquette(case, pourcent(chance), 18, UDim2.fromOffset(3, 1), UDim2.new(1, -6, 0, 21))
			etiquette(case, r.nom, 15, UDim2.new(0, 3, 1, -23), UDim2.new(1, -6, 0, 19), clair(r.couleur))
		end
		local b = Ui.bouton(carte, "Acheter : " .. Format.argent(Economie.prixOeuf(etat)), if (Ui.joueur:GetAttribute("Argent") or 0) >= Economie.prixOeuf(etat) then Ui.VERT else Ui.GRIS, function()
			Ui.envoyer("acheterOeuf")
		end)
		b.Position = UDim2.new(0, 10, 1, -52)
		b.Size = UDim2.new(1, -20, 0, 46)
		b.TextSize = 24
		b.ZIndex = 2
	end, false, Ui.ORANGE, "oeuf")
end

-- Haltères et canons : deux onglets, une rangée de cartes à faire défiler (celui qu'on a, puis les suivants).
local APERCU = 12
local RAYONS = {
	{ nom = "Haltères", icone = "force", couleur = Ui.TURQUOISE, attribut = "haltere", liste = Progression.HALTERES, modele = Modeles.haltere, demande = "acheterHaltere", effet = function(h)
		return "+" .. Format.nombre(h.gain) .. " XP"
	end },
	{ nom = "Canons", icone = "oeuf", couleur = Ui.VIOLET, attribut = "canon", liste = Progression.CANONS, modele = Modeles.canon, demande = "acheterCanon", effet = function(k)
		return "Chance ×" .. Format.chance(k.chance)
	end },
}
local rayon = 1

-- Haltère ou canon en 3D ; icône si le modèle manque.
local function vitrine(parent: Instance, r, rang: number)
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 48), Size = UDim2.new(1, -12, 1, -148), ZIndex = 2 }, parent)
	local morceaux = r.modele(rang)
	if not morceaux then
		Ui.icone(cadre, r.icone, 96)
		return
	end
	local v = Ui.nouveau("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(185, 185, 195), LightDirection = Vector3.new(-1, -2, 1) }, cadre)
	local modele = Ui.nouveau("Model", {}, v)
	for _, p in morceaux do
		p.piece.CFrame = p.cf
		p.piece.Parent = modele
	end
	local centre, boite = modele:GetBoundingBox()
	local camera = Ui.nouveau("Camera", { FieldOfView = 30 }, v)
	camera.CFrame = CFrame.lookAt(centre.Position + Vector3.new(0.55, 0.4, -1).Unit * boite.Magnitude * 1.3, centre.Position)
	v.CurrentCamera = camera
end

-- n : ouvre directement ce rayon (étals du marché).
function Fenetres.boutique(n: number?)
	rayon = n or rayon
	Ui.ouvrir("Boutique", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		local onglets = Ui.rangee(c, 46)
		onglets.LayoutOrder = 1
		for i, r in RAYONS do
			local b = Ui.bouton(onglets, r.nom, if i == rayon then r.couleur else Ui.CASE, function()
				rayon = i
				Ui.rafraichir()
			end)
			b.LayoutOrder = i
			b.TextSize = 22
		end
		local r = RAYONS[rayon]
		local rang = etat[r.attribut]
		local argent = Ui.joueur:GetAttribute("Argent") or 0
		local rangee = Ui.nouveau("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 286), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 10, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollingDirection = Enum.ScrollingDirection.X, LayoutOrder = 2 }, c)
		Ui.nouveau("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, rangee)
		Ui.nouveau("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }, rangee)
		for i = rang, math.min(rang + APERCU, #r.liste) do
			local objet = r.liste[i]
			local carte = Ui.carte(rangee, if i == rang then Ui.GRIS else Color3.fromHSV((0.55 + i * 0.09) % 1, 0.72, 1), 178, 262)
			carte.LayoutOrder = i
			etiquette(carte, objet.nom, 20, UDim2.fromOffset(6, 5), UDim2.new(1, -12, 0, 24))
			etiquette(carte, i .. " / " .. #r.liste, 13, UDim2.fromOffset(6, 29), UDim2.new(1, -12, 0, 16))
			vitrine(carte, r, i)
			local bulle = Ui.nouveau("Frame", { BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.new(0, 8, 1, -96), Size = UDim2.new(1, -16, 0, 28), ZIndex = 3 }, carte)
			Ui.coin(bulle, 14)
			etiquette(bulle, r.effet(objet), 17, UDim2.fromOffset(6, 3), UDim2.new(1, -12, 1, -6))
			-- on achète dans l'ordre : seul le suivant est à vendre
			local assez = i == rang + 1 and argent >= objet.prix
			local b = Ui.bouton(carte, if i == rang then "ÉQUIPÉ" else Format.argent(objet.prix), if assez then Ui.VERT else Ui.GRIS, function()
				if i == rang + 1 then
					Ui.envoyer(r.demande)
				elseif i > rang then
					Ui.message("Achète d'abord : " .. r.liste[rang + 1].nom)
				end
			end)
			b.Position = UDim2.new(0, 8, 1, -60)
			b.Size = UDim2.new(1, -16, 0, 52)
			b.TextSize = 24
			b.ZIndex = 3
		end
	end, false, Ui.ORANGE, "boutique")
end

-- Toutes les zones, de la plus loin atteinte à la dernière : ce qui vient donne envie de s'entraîner.
function Fenetres.zones()
	Ui.ouvrir("Le voyage", function(c)
		local max = Progression.zoneMax(Ui.joueur:GetAttribute("Force") or 0)
		Ui.texte(c, ("Ton canon traverse les zones, jusqu'à la plus loin possible : %d sur %d"):format(max, Progression.NB_ZONES), 17).LayoutOrder = 0
		for i, zone in ZONES do
			local ouverte = i <= max
			local ligne = Ui.carte(c, if ouverte then zone.couleur:Lerp(Color3.new(), 0.25) else Ui.CASE, 540, 44)
			ligne.Size = UDim2.new(1, 0, 0, 44)
			ligne.LayoutOrder = if i >= max then i else 1000 - i -- celles déjà passées en bas
			etiquette(ligne, zone.emoji, 26, UDim2.fromOffset(6, 7), UDim2.fromOffset(34, 30))
			etiquette(ligne, i .. ". " .. zone.nom, 20, UDim2.fromOffset(46, 9), UDim2.new(0.5, -46, 0, 26)).TextXAlignment = Enum.TextXAlignment.Left
			etiquette(ligne, "Revenus ×" .. Format.nombre(Progression.multZone(i)), 16, UDim2.new(0.5, 0, 0, 10), UDim2.new(0.25, 0, 0, 24), rgb(140, 255, 100))
			etiquette(ligne, if i == max then "Tu es ici" elseif ouverte then "Atteinte" else "Niveau " .. Progression.forceZone(i), 17, UDim2.new(0.76, 0, 0, 10), UDim2.new(0.24, -10, 0, 24), if i == max then Ui.OR else nil).TextXAlignment = Enum.TextXAlignment.Right
		end
	end, false, Ui.ORANGE, "force")
end

local zoneIndex: number? = nil -- gardées quand la fenêtre est redessinée
local especeIndex = 1

-- À gauche les zones, au milieu les trois animaux de la zone, à droite les variantes de l'animal choisi.
function Fenetres.index()
	zoneIndex, especeIndex = nil, 1
	Ui.ouvrir("Index", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		local max = Progression.zoneMax(Ui.joueur:GetAttribute("Force") or 0)
		zoneIndex = zoneIndex or max
		local total, parZone = 0, {}
		for i = 1, #Especes do
			local e = Especes[i]
			if vus(etat.index, e.id) > 0 then
				total += 1
				parZone[e.zone] = (parZone[e.zone] or 0) + 1
			end
		end
		local hauteur = math.min(316, Ui.gui.AbsoluteSize.Y * 0.96 - 96)
		local cadre = vide(c, hauteur)
		-- téléphone : cartes basses, portrait à gauche, pour laisser les trois tailles visibles
		local bas = hauteur < 300
		local hautCarte, pasTaille = if bas then 62 else 134, if bas then 27 else 35
		local _, regler = Ui.barre(Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) }, cadre), Ui.VERT, 22)
		regler(total / #Especes, ("Découverts : %d / %d"):format(total, #Especes))

		local liste = Ui.nouveau("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(0.31, 0, 1, -32), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.NOIR, ScrollingDirection = Enum.ScrollingDirection.Y }, cadre)
		Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, liste)
		Ui.nouveau("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, liste)
		local droite = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.31, 6, 0, 32), Size = UDim2.new(0.69, -6, 1, -32) }, cadre)

		local onglets = {}
		local montrer
		local function detail(espece, connu: boolean)
			local fiche = Ui.nouveau("Frame", { Name = "Fiche", BackgroundColor3 = Ui.CASE, BorderSizePixel = 0, Position = UDim2.fromOffset(3, hautCarte + 12), Size = UDim2.new(1, -6, 1, -hautCarte - 15) }, droite)
			Ui.coin(fiche)
			Ui.contour(fiche)
			etiquette(fiche, ("%s : %d / %d variantes"):format(if connu then espece.nom else "???", vus(etat.index, espece.id), NB_VARIANTES), 16, UDim2.fromOffset(8, 3), UDim2.new(1, -16, 0, 20))
			-- une ligne par taille, une pastille par matière
			for i, t in TAILLES do
				local y = 25 + (i - 1) * pasTaille
				etiquette(fiche, Variantes.TAILLES[t].nom, 14, UDim2.fromOffset(6, y + (pasTaille - 26) / 2), UDim2.new(0.17, -6, 0, 20)).TextXAlignment = Enum.TextXAlignment.Left
				for k, m in MATIERES do
					local vu = etat.index[espece.id .. ";" .. t .. ";" .. m] == true
					local matiere = Variantes.MATIERES[m]
					local case = Ui.nouveau("Frame", { BackgroundColor3 = if vu then matiere.couleur else matiere.couleur:Lerp(Ui.FOND, 0.78), BorderSizePixel = 0, Position = UDim2.new(0.17 + (k - 1) * 0.83 / #MATIERES, 0, 0, y), Size = UDim2.new(0.83 / #MATIERES, -5, 0, pasTaille - 6) }, fiche)
					Ui.coin(case, 6)
					Ui.contour(case, 2)
					etiquette(case, if vu then matiere.nom else "?", 12, UDim2.fromOffset(1, 3), UDim2.new(1, -2, 1, -6))
				end
			end
		end
		function montrer()
			for _, o in droite:GetChildren() do
				o:Destroy()
			end
			for i, b in onglets do
				b.BackgroundColor3 = if i == zoneIndex then Ui.OR elseif i <= max then ZONES[i].couleur:Lerp(Color3.new(), 0.25) else Ui.CASE
			end
			for rang = 1, 3 do
				local espece = Especes[(zoneIndex - 1) * 3 + rang]
				local connu = vus(etat.index, espece.id) > 0
				local r = Reglages.RARETES[rang]
				local carte = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = if connu then r.couleur:Lerp(Color3.new(), 0.35) else Ui.CASE, BorderSizePixel = 0, Position = UDim2.new((rang - 1) / 3, 3, 0, 3), Size = UDim2.new(1 / 3, -6, 0, hautCarte) }, droite)
				Ui.coin(carte)
				Ui.contour(carte, if rang == especeIndex then 4 else 3, if rang == especeIndex then Ui.OR else nil)
				local v = Ui.miniature(carte, espece.id, not connu)
				local nom = if connu then espece.nom else "???"
				if bas then
					v.Position, v.Size = UDim2.fromOffset(2, 8), UDim2.fromOffset(46, 46)
					etiquette(carte, nom, 14, UDim2.fromOffset(48, 5), UDim2.new(1, -51, 0, 32))
					etiquette(carte, r.nom, 13, UDim2.new(0, 48, 1, -22), UDim2.new(1, -51, 0, 17), clair(r.couleur))
				else
					v.AnchorPoint, v.Position, v.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 24), UDim2.fromOffset(88, 88)
					etiquette(carte, nom, 16, UDim2.fromOffset(4, 3), UDim2.new(1, -8, 0, 20))
					etiquette(carte, r.nom, 15, UDim2.new(0, 4, 1, -22), UDim2.new(1, -8, 0, 19), clair(r.couleur))
				end
				carte.Activated:Connect(function()
					Ui.son("CLIC", 1)
					especeIndex = rang
					montrer()
				end)
				if rang == especeIndex then
					detail(espece, connu)
				end
			end
		end
		for i, zone in ZONES do
			local b = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = true, BorderSizePixel = 0, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 44) }, liste)
			Ui.coin(b)
			Ui.contour(b)
			etiquette(b, zone.emoji, 22, UDim2.fromOffset(3, 8), UDim2.fromOffset(28, 28))
			etiquette(b, zone.nom, 15, UDim2.fromOffset(33, 5), UDim2.new(1, -37, 0, 18)).TextXAlignment = Enum.TextXAlignment.Left
			etiquette(b, (parZone[i] or 0) .. " / 3", 13, UDim2.fromOffset(33, 23), UDim2.new(1, -37, 0, 16), if parZone[i] == 3 then Ui.OR else rgb(140, 255, 100)).TextXAlignment = Enum.TextXAlignment.Left
			b.Activated:Connect(function()
				Ui.son("CLIC", 1)
				zoneIndex, especeIndex = i, 1
				montrer()
			end)
			onglets[i] = b
		end
		task.defer(function() -- une fois la liste mesurée
			liste.CanvasPosition = Vector2.new(0, math.max(0, (zoneIndex - 2) * 51))
		end)
		montrer()
	end, false, Ui.VIOLET, "index")
end

function Fenetres.horsLigne(data)
	local compte = false
	Ui.ouvrir("Pendant ton absence", function(c)
		local h, m = data.secondes // 3600, data.secondes % 3600 // 60
		Ui.texte(c, ("Tes animaux ont travaillé %d h %02d min !"):format(h, m), 21).LayoutOrder = 1
		Ui.icone(vide(c, 78, 2), "argent", 78)
		local total = Ui.texte(c, "+" .. Format.argent(data.gain), 46, rgb(140, 255, 100))
		total.LayoutOrder = 3
		if not compte and not Ui.reduit() then
			compte = true
			-- le compteur défile jusqu'au gain
			local n = Instance.new("NumberValue")
			total.Text = "+0 $"
			n.Changed:Connect(function(v)
				total.Text = "+" .. Format.argent(v)
			end)
			TweenService:Create(n, TweenInfo.new(1.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Value = data.gain }):Play()
		end
		gros(c, "Super !", Ui.VERT, 4, function()
			Ui.fermer()
		end)
	end, false, Ui.VERT, "argent")
end

return Fenetres
