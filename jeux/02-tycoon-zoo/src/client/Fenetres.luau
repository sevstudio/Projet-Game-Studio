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
local Diorama = require(script.Parent.Diorama)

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

-- Œuf d'une zone (palier 1 à 5), ou d'un animal unique, qui tourne doucement.
local function oeufTournant(parent: Instance, zone: number, palier: number, position: UDim2, taille: UDim2, unique: string?)
	local v = Ui.nouveau("ViewportFrame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = taille, Ambient = rgb(180, 180, 190), LightDirection = Vector3.new(-1, -2, 1), ZIndex = 2 }, parent)
	local monde = Ui.nouveau("WorldModel", {}, v)
	local oeuf = unique and Creature.oeufUnique(CFrame.new(), unique, monde) or Creature.oeuf(CFrame.new(), zone, palier, monde)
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

-- Animal posé dans un enclos : portrait, revenu, boutons pour le reprendre ou le vendre.
local function carteAnimal(parent: Instance, id: string, a, ordre: number)
	local couleur = Ui.couleurAnimal(a)
	local carte = Ui.carte(parent, couleur:Lerp(Color3.new(), 0.45), 260, 112)
	carte.LayoutOrder = ordre
	local v = Ui.miniature(carte, a.e, false, a.t, a.m)
	v.Position, v.Size = UDim2.fromOffset(3, 4), UDim2.fromOffset(54, 54)
	for k, l in { { Especes.parId[a.e].nom, 16 }, { Ui.varianteAnimal(a), 13, clair(couleur) }, { Format.nombre(Economie.revenuAnimal(a)) .. " $/s", 15, rgb(140, 255, 100) } } do
		etiquette(carte, l[1] :: string, l[2] :: number, UDim2.fromOffset(62, 4 + (k - 1) * 19), UDim2.new(1, -68, 0, 18), l[3] :: Color3?).TextXAlignment = Enum.TextXAlignment.Left
	end
	local rangee = Ui.rangee(carte, 40)
	rangee.Position, rangee.Size, rangee.ZIndex = UDim2.fromOffset(8, 65), UDim2.new(1, -16, 0, 40), 2
	local reprendre = Ui.bouton(rangee, "Reprendre", Ui.BLEU, function()
		Ui.envoyer("placer", id, 0)
	end)
	reprendre.LayoutOrder, reprendre.TextSize = 1, 16
	if not Especes.parId[a.e].mult then -- un unique ne se vend pas
		local prix = Format.argent(Economie.prixVente(a))
		local vendre = Ui.bouton(rangee, "Vendre " .. prix, Ui.VERT, function()
			confirmer("Vendre ?", ("%s (%s)\nTu gagnes %s, mais il part pour toujours."):format(Especes.parId[a.e].nom, Ui.varianteAnimal(a), prix), "Vendre", function()
				Ui.envoyer("vendre", id)
			end, Fenetres.zoo, Ui.VERT)
		end)
		vendre.LayoutOrder, vendre.TextSize = 2, 16
	end
end

local function confirmerDecor(zone: number, theme: string)
	local prix = Economie.prixDecor(Ui.etat, zone)
	confirmer("Changer l'enclos " .. zone .. " ?", ("Décor %s pour %s.\nTes animaux restent dans l'enclos."):format(
		Especes.THEMES[theme].nom, Format.argent(prix)), "Remplacer", function()
		Ui.envoyer("remplacerZone", zone, theme)
	end, Fenetres.zoo, Ui.ROUGE)
end

function Fenetres.zoo()
	Ui.ouvrir("Mon zoo", function(c)
		local etat = etatActuel()
		if not etat then
			return
		end
		local revenu = Ui.texte(c, "Revenu : " .. Format.nombre((Ui.joueur:GetAttribute("Revenu") or 0) * (Ui.joueur:GetAttribute("ArgentTemps") or 1)) .. " $/s", 28, rgb(140, 255, 100))
		revenu.LayoutOrder = 1
		gros(c, "Placer les meilleurs", Ui.VERT, 2, function()
			confirmer("Placer les meilleurs ?", "Tes animaux qui rapportent le plus vont dans les enclos, les autres dans ton inventaire.", "Placer", function()
				Ui.envoyer("placerMeilleurs")
			end, Fenetres.zoo)
		end)
		for z = 1, Reglages.ENCLOS do
			local capacite = Economie.capacite(etat, z)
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
					local b = Ui.bouton(rangee, t.nom .. "\n" .. (if ouvert then Format.argent(Economie.prixDecor(etat, z)) else "Zone " .. Reglages.DECOR_CRISTAL_ZONE),
						-- décoration : rouge quand on peut la payer, grise sinon
						if ouvert and (Ui.joueur:GetAttribute("Argent") or 0) >= Economie.prixDecor(etat, z) then Ui.ROUGE else Ui.GRIS, function()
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
			local liste = grille(c, if Ui.echelleFenetre() < 0.8 then UDim2.new(1 / 3, -7, 0, 112) else UDim2.new(0.5, -5, 0, 112), 2 + z * 2)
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

-- Chance des œufs du marché, la même qu'au serveur (demandes.acheterOeuf).
local function chanceMarche(zone: number): number
	return Economie.chanceZone(zone) * Reglages.CHANCE_ACHAT * (Ui.joueur:GetAttribute("ChanceOeuf") or 1)
end

-- Tout ce qui peut sortir d'un œuf du marché : chaque animal, dans chaque taille et chaque matière. Total 100 %.
local function detailsOeuf()
	Ui.ouvrir("Détails des chances", function(c)
		local etat = etatActuel()
		if not etat then
			return
		end
		local rang = Progression.zoneMax(etat.force)
		local chance = chanceMarche(rang)
		Ui.texte(c, "Œuf de la zone " .. Progression.zone(rang).nom .. " : tous les résultats possibles, avec ta chance du moment. " .. Format.ARRONDI, 16).LayoutOrder = 1
		for i, r in Reglages.RARETES do
			local espece = Especes.parId[Economie.especeDe(rang, i)]
			for k = 0, #Variantes.ORDRE_MATIERES do
				local m = Variantes.ORDRE_MATIERES[k]
				local f = Ui.nouveau("Frame", { BackgroundColor3 = if k == 0 then r.couleur:Lerp(Color3.new(), 0.5) elseif k % 2 == 0 then Ui.CASE else Ui.CASE:Lerp(Color3.new(), 0.2), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = i * 10 + k }, c)
				etiquette(f, if m then Variantes.MATIERES[m].nom else r.nom .. " : " .. espece.nom, 16, UDim2.fromOffset(8, 3), UDim2.new(0.28, -12, 1, -6), m and clair(Variantes.MATIERES[m].couleur)).TextXAlignment = Enum.TextXAlignment.Left
				for j, t in Variantes.ORDRE_TAILLES do
					etiquette(f, if m then Format.pourcent(100 / Economie.unSur(chance, { e = espece.id, t = t, m = m })) else Variantes.TAILLES[t].nom, 16, UDim2.new(0.28 + (j - 1) * 0.18, 2, 0, 3), UDim2.new(0.18, -4, 1, -6))
				end
			end
		end
		gros(c, "Retour", Ui.BLEU, 90, Fenetres.stand)
	end, false, Ui.VIOLET, "chance")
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
		if etat.restreint then
			Ui.texte(c, "Les œufs du marché ne sont pas vendus dans ton pays. Au canon, ils sont gratuits !", 20).LayoutOrder = 1
			return
		end
		Ui.texte(c, "Au canon, c'est gratuit et tu as plus de chance !", 16).LayoutOrder = 1
		local carte = Ui.carte(c, zone.couleur:Lerp(Color3.new(), 0.3), 540, 198)
		carte.Size = UDim2.new(1, 0, 0, 198)
		carte.LayoutOrder = 2
		etiquette(carte, zone.emoji .. " Œuf de la zone " .. zone.nom, 24, UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0, 28))
		oeufTournant(carte, rang, 3, UDim2.new(0.13, 0, 0, 90), UDim2.new(0.24, 0, 0, 104))
		for i, chance in Economie.chances(chanceMarche(rang)) do
			local r = Reglages.RARETES[i]
			local espece = Especes.parId[Economie.especeDe(rang, i)]
			local connu = vus(etat.index, espece.id) > 0
			local case = Ui.nouveau("Frame", { BackgroundColor3 = r.couleur:Lerp(Color3.new(), 0.4), BorderSizePixel = 0, Position = UDim2.new(0.26 + (i - 1) * 0.245, 3, 0, 38), Size = UDim2.new(0.245, -9, 0, 102), ZIndex = 2 }, carte)
			Ui.contour(case)
			local v = Ui.miniature(case, espece.id, not connu)
			v.AnchorPoint, v.Position, v.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 17), UDim2.fromOffset(66, 66)
			etiquette(case, Format.pourcent(chance), 18, UDim2.fromOffset(3, 1), UDim2.new(1, -6, 0, 21))
			etiquette(case, r.nom, 15, UDim2.new(0, 3, 1, -23), UDim2.new(1, -6, 0, 19), clair(r.couleur))
		end
		local b = Ui.bouton(carte, "Acheter : " .. Format.argent(Economie.prixOeuf(etat)), if (Ui.joueur:GetAttribute("Argent") or 0) >= Economie.prixOeuf(etat) then Ui.VERT else Ui.GRIS, function()
			Ui.envoyer("acheterOeuf")
		end)
		b.Position = UDim2.new(0, 10, 1, -52)
		b.Size = UDim2.new(1, -20, 0, 46)
		b.TextSize = 24
		b.ZIndex = 2
		local d = Ui.bouton(c, "Détails : toutes les chances, tailles et matières", Ui.VIOLET, detailsOeuf)
		d.Size, d.LayoutOrder = UDim2.new(1, 0, 0, 44), 3
		Ui.texte(c, Format.ARRONDI, 15).LayoutOrder = 4
	end, false, Ui.ORANGE, "oeuf")
end

-- Haltères et canons : deux onglets, une rangée de cartes à faire défiler (tous ceux qu'on a, puis les suivants).
local APERCU = 12
local PAS = 190 -- d'une carte à la suivante
local RAYONS = {
	{ nom = "Haltères", genre = "haltere", mien = "Ton meilleur haltère compte toujours : montre celui que tu préfères.", icone = "force", couleur = Ui.TURQUOISE, liste = Progression.HALTERES, demande = "acheterHaltere", effet = function(h)
		return "+" .. Format.nombre(h.gain * Economie.bonusXp(Ui.etat)) .. " XP"
	end },
	{ nom = "Canons", genre = "canon", mien = "Ton meilleur canon compte toujours : montre celui que tu préfères.", icone = "oeuf", couleur = Ui.VIOLET, liste = Progression.CANONS, demande = "acheterCanon", effet = function(k)
		return "Chance ×" .. Format.chance(k.chance) .. "  Vol ×" .. Format.chance(k.vitesse)
	end },
}
local rayon = 1
local defile: number? = nil -- où en est la rangée, gardé quand la fenêtre est redessinée

-- Haltère ou canon en 3D ; icône si le modèle manque.
local function vitrine(parent: Instance, r, rang: number)
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 48), Size = UDim2.new(1, -12, 1, -148), ZIndex = 2 }, parent)
	if not Modeles.vue(cadre, r.genre, rang) then
		Ui.icone(cadre, r.icone, 96)
	end
end

-- Carte de l'objet i : à montrer s'il est à nous, à acheter si c'est le suivant.
local function carteObjet(rangee: Instance, r, i: number): Frame
	local objet, rang, montre = r.liste[i], Ui.etat[r.genre], Ui.etat[r.genre .. "Montre"]
	local carte = Ui.carte(rangee, if i == montre then Ui.GRIS else Color3.fromHSV((0.55 + i * 0.09) % 1, 0.72, 1), 178, 262)
	carte.Position = UDim2.fromOffset(4 + (i - 1) * PAS, 4)
	etiquette(carte, objet.nom, 20, UDim2.fromOffset(6, 5), UDim2.new(1, -12, 0, 24))
	etiquette(carte, i .. " / " .. #r.liste, 13, UDim2.fromOffset(6, 29), UDim2.new(1, -12, 0, 16))
	vitrine(carte, r, i)
	local bulle = Ui.nouveau("Frame", { BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.new(0, 8, 1, -98), Size = UDim2.new(1, -16, 0, 28), ZIndex = 3 }, carte)
	etiquette(bulle, if i < rang then "Pour le style" else r.effet(objet), 17, UDim2.fromOffset(6, 3), UDim2.new(1, -12, 1, -6))
	-- on achète dans l'ordre : seul le suivant est à vendre
	local assez = i == rang + 1 and (Ui.joueur:GetAttribute("Argent") or 0) >= objet.prix
	local b = Ui.bouton(carte, if i == montre then "ÉQUIPÉ" elseif i <= rang then "ÉQUIPER" else Format.argent(objet.prix), if i ~= montre and i <= rang then Ui.BLEU elseif assez then Ui.VERT else Ui.GRIS, function()
		if i == rang + 1 then
			Ui.envoyer(r.demande)
		elseif i > rang then
			Ui.message("Achète d'abord : " .. r.liste[rang + 1].nom)
		elseif i ~= montre then
			Ui.envoyer("equiper", r.genre, i)
		end
	end)
	b.Position = UDim2.new(0, 8, 1, -60)
	b.Size = UDim2.new(1, -16, 0, 52)
	b.TextSize = 24
	b.ZIndex = 3
	return carte
end

-- n : ouvre directement ce rayon (étals du marché).
function Fenetres.boutique(n: number?)
	rayon, defile = n or rayon, nil
	Ui.ouvrir("Matériel", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		local onglets = Ui.rangee(c, 46)
		onglets.LayoutOrder = 1
		for i, r in RAYONS do
			local b = Ui.bouton(onglets, r.nom, if i == rayon then r.couleur else Ui.CASE, function()
				rayon, defile = i, nil
				Ui.rafraichir()
			end)
			b.LayoutOrder = i
			b.TextSize = 22
		end
		local r = RAYONS[rayon]
		if etat[r.genre] > 1 then
			Ui.texte(c, r.mien, 16).LayoutOrder = 2
		end
		local nombre = math.min(etat[r.genre] + APERCU, #r.liste)
		local rangee = Ui.nouveau("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 286), CanvasSize = UDim2.fromOffset(nombre * PAS, 0), ScrollBarThickness = 10, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollingDirection = Enum.ScrollingDirection.X, LayoutOrder = 3 }, c)
		-- jusqu'à cent objets en 3D : seules les cartes proches de l'écran existent
		local cartes, reduction = {}, Ui.echelleFenetre() -- les mesures du défilement sont en pixels de l'écran
		local function peupler()
			local x, large = rangee.CanvasPosition.X / reduction, rangee.AbsoluteWindowSize.X / reduction
			for i = 1, nombre do
				local ici = (i - 1) * PAS
				local proche = ici > x - 2 * PAS and ici < x + large + PAS
				if proche and not cartes[i] then
					cartes[i] = carteObjet(rangee, r, i)
				elseif not proche and cartes[i] then
					cartes[i]:Destroy()
					cartes[i] = nil
				end
			end
		end
		task.defer(function() -- une fois la rangée mesurée
			if rangee.Parent then
				-- à l'ouverture : le précédent, le meilleur, puis ce qui est à acheter. La fenêtre grandit en
				-- s'ouvrant, ce qui borne le défilement : on vise de nouveau tant que la rangée change de taille
				local function viser()
					rangee.CanvasPosition = Vector2.new(defile or math.max(0, (etat[r.genre] - 2) * PAS * reduction), 0)
					peupler()
				end
				viser()
				rangee:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(viser)
				rangee:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
					if rangee.AbsoluteCanvasSize.X >= nombre * PAS * reduction - 1 then
						defile = rangee.CanvasPosition.X
					end
					peupler()
				end)
			end
		end)
	end, false, Ui.ORANGE, "force")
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
			etiquette(ligne, if i == max then "Tu es ici" elseif ouverte then "Atteinte" else "Force " .. Format.entier(Progression.force(Progression.forceZone(i))), 17, UDim2.new(0.76, 0, 0, 10), UDim2.new(0.24, -10, 0, 24), if i == max then Ui.OR else nil).TextXAlignment = Enum.TextXAlignment.Right
		end
	end, false, Ui.ORANGE, "force")
end

local COULEURS_RANG = { rgb(96, 200, 78), rgb(46, 140, 250), rgb(255, 178, 30) } -- fond des cartes de l'index
local zoneIndex: number? = nil -- gardées quand la fenêtre est redessinée
local especeIndex: number? = nil -- animal dont on regarde les variantes ; nil : la planche

-- À gauche les zones ; à droite la planche illustrée de la zone choisie : ses trois animaux avec leur œuf, puis
-- les variantes de l'animal choisi (d'après les index par biome de la veille du coffre).
function Fenetres.index()
	zoneIndex, especeIndex = nil, nil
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
		local hauteur = math.min(424, Ui.gui.AbsoluteSize.Y * 0.96 / Ui.echelleFenetre() - 96)
		local cadre = vide(c, hauteur)
		local bas = hauteur < 300
		local hautTitre = if bas then 28 else 48
		local hautCarte = hauteur - 32 - hautTitre - (if bas then 14 else 72)
		local _, regler = Ui.barre(Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) }, cadre), Ui.VERT, 22)
		regler(total / #Especes, ("Découverts : %d / %d"):format(total, #Especes))

		local liste = Ui.nouveau("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(0.31, 0, 1, -32), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.NOIR, ScrollingDirection = Enum.ScrollingDirection.Y }, cadre)
		Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, liste)
		Ui.nouveau("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, liste)
		local droite = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.31, 6, 0, 32), Size = UDim2.new(0.69, -6, 1, -32) }, cadre)
		local fondZone = droite:Clone() -- le tableau, derrière : refait seulement quand on change de zone
		fondZone.ZIndex, fondZone.Parent = 0, cadre
		Ui.contour(fondZone)

		local onglets = {}
		local montrer
		local zoneFond = 0
		-- Variantes d'un animal, par-dessus la planche : une ligne par taille, une pastille par matière.
		local function detail(espece, connu: boolean)
			local fiche = Ui.nouveau("Frame", { Name = "Fiche", BackgroundColor3 = Ui.CASE, BorderSizePixel = 0, Position = UDim2.fromOffset(10, hautTitre + 4), Size = UDim2.new(1, -20, 1, -hautTitre - 14) }, droite)
			Ui.contour(fiche)
			local cote = if bas then 60 else 112
			local v = Ui.miniature(fiche, espece.id, not connu)
			v.Position, v.Size = UDim2.fromOffset(4, 2), UDim2.fromOffset(cote, cote)
			etiquette(fiche, if connu then espece.nom else "???", if bas then 18 else 24, UDim2.fromOffset(cote + 8, if bas then 6 else 18), UDim2.new(1, -cote - 120, 0, if bas then 24 else 34)).TextXAlignment = Enum.TextXAlignment.Left
			etiquette(fiche, ("%d / %d variantes"):format(vus(etat.index, espece.id), NB_VARIANTES), 17, UDim2.fromOffset(cote + 8, if bas then 32 else 56), UDim2.new(1, -cote - 120, 0, 22), rgb(140, 255, 100)).TextXAlignment = Enum.TextXAlignment.Left
			local retour = Ui.bouton(fiche, "Retour", Ui.BLEU, function()
				especeIndex = nil
				montrer()
			end)
			retour.AnchorPoint, retour.Position, retour.Size, retour.ZIndex = Vector2.new(1, 0), UDim2.new(1, -8, 0, 8), UDim2.fromOffset(98, 44), 3
			local pas = 1 / #TAILLES
			local tableau = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, cote + 6), Size = UDim2.new(1, -12, 1, -cote - 10) }, fiche)
			for i, t in TAILLES do
				etiquette(tableau, Variantes.TAILLES[t].nom, 16, UDim2.new(0, 0, (i - 1) * pas, 0), UDim2.new(0.17, -6, pas, -6)).TextXAlignment = Enum.TextXAlignment.Left
				for k, m in MATIERES do
					local vu = etat.index[espece.id .. ";" .. t .. ";" .. m] == true
					local matiere = Variantes.MATIERES[m]
					local case = Ui.nouveau("Frame", { BackgroundColor3 = if vu then matiere.couleur else matiere.couleur:Lerp(Ui.FOND, 0.78), BorderSizePixel = 0, Position = UDim2.new(0.17 + (k - 1) * 0.83 / #MATIERES, 0, (i - 1) * pas, 0), Size = UDim2.new(0.83 / #MATIERES, -6, pas, -7) }, tableau)
					Ui.contour(case, 2)
					etiquette(case, if vu then matiere.nom else "?", 13, UDim2.fromOffset(1, 2), UDim2.new(1, -2, 1, -4))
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
			if zoneFond ~= zoneIndex then
				zoneFond = zoneIndex :: number
				local vieux = fondZone:FindFirstChild("Diorama")
				if vieux then
					vieux:Destroy()
				end
				Diorama.zone(fondZone, zoneFond, zoneFond <= max)
			end
			etiquette(droite, ("%s   %d / 3"):format(Ui.majuscules(ZONES[zoneFond].nom), parZone[zoneFond] or 0), if bas then 22 else 36, UDim2.fromOffset(8, 4), UDim2.new(1, -16, 0, hautTitre - 6), if parZone[zoneFond] == 3 then Ui.OR else nil)
			if especeIndex then
				local espece = Especes[(zoneFond - 1) * 3 + especeIndex]
				detail(espece, vus(etat.index, espece.id) > 0)
				return
			end
			local portrait = math.min(if bas then 86 else 148, hautCarte - 40)
			for rang = 1, 3 do
				local espece = Especes[(zoneFond - 1) * 3 + rang]
				local connu = vus(etat.index, espece.id) > 0
				local r = Reglages.RARETES[rang]
				local carte = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = if connu then COULEURS_RANG[rang] else Ui.CASE, BorderSizePixel = 0, Position = UDim2.new((rang - 1) / 3, 9, 0, hautTitre + (if bas then 4 else 26)), Size = UDim2.new(1 / 3, -18, 0, hautCarte) }, droite)
				Ui.plots(carte, 24)
				Ui.contour(carte, 4)
				local v = Ui.miniature(carte, espece.id, not connu)
				v.AnchorPoint, v.Position, v.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 8, 0, 18), UDim2.fromOffset(portrait, portrait)
				-- l'œuf devant, en bas à gauche
				oeufTournant(carte, zoneFond, rang * 2 - 1, UDim2.new(0, portrait * 0.26, 1, -24 - portrait * 0.3), UDim2.fromOffset(portrait * 0.62, portrait * 0.7))
				etiquette(carte, if connu then espece.nom else "???", if bas then 14 else 18, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, if bas then 18 else 24))
				etiquette(carte, r.nom, if bas then 14 else 18, UDim2.new(0, 4, 1, -25), UDim2.new(1, -8, 0, 21), clair(r.couleur))
				carte.Activated:Connect(function()
					Ui.son("CLIC", 1)
					especeIndex = rang
					montrer()
				end)
			end
			if not bas then
				etiquette(droite, "Touche un animal pour voir ses variantes", 16, UDim2.new(0, 8, 1, -36), UDim2.new(1, -16, 0, 22))
			end
		end
		for i, zone in ZONES do
			local b = Ui.nouveau("TextButton", { Text = "", AutoButtonColor = true, BorderSizePixel = 0, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 44) }, liste)
			Ui.contour(b)
			etiquette(b, zone.emoji, 22, UDim2.fromOffset(3, 8), UDim2.fromOffset(28, 28))
			etiquette(b, zone.nom, 15, UDim2.fromOffset(33, 5), UDim2.new(1, -37, 0, 18)).TextXAlignment = Enum.TextXAlignment.Left
			etiquette(b, (parZone[i] or 0) .. " / 3", 13, UDim2.fromOffset(33, 23), UDim2.new(1, -37, 0, 16), if parZone[i] == 3 then Ui.OR else rgb(140, 255, 100)).TextXAlignment = Enum.TextXAlignment.Left
			b.Activated:Connect(function()
				Ui.son("CLIC", 1)
				zoneIndex, especeIndex = i, nil
				montrer()
			end)
			onglets[i] = b
		end
		task.defer(function() -- une fois la liste mesurée
			liste.CanvasPosition = Vector2.new(0, math.max(0, (zoneIndex - 2) * 51 * Ui.echelleFenetre()))
		end)
		montrer()
	end, false, Ui.VIOLET, "index")
end

-- Argent gagné pendant l'absence. prendre : lance les billets, quelle que soit la façon dont la fenêtre se ferme.
function Fenetres.horsLigne(data, prendre: () -> ())
	local TITRE = "Pendant ton absence"
	local compte = false
	Ui.ouvrir(TITRE, function(c)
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
		gros(c, "Récupérer", Ui.VERT, 4, function()
			Ui.fermer(true)
		end)
	end, true, Ui.VERT, "argent")
	task.spawn(function()
		while Ui.ouverte() == TITRE do
			task.wait(0.1)
		end
		prendre()
	end)
end

-- Pour les autres fenêtres (Boutiques, Administration).
Fenetres.outils = { etiquette = etiquette, gros = gros, grille = grille, vide = vide, confirmer = confirmer, oeufTournant = oeufTournant, clair = clair }

return Fenetres
