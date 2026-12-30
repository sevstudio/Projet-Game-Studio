--[[
	Rôle    : construit le contenu d'un terrain d'après le profil du propriétaire : enclos, animaux,
	          appareils, boutons au sol, stand à œufs, point de vente, façade. Tout est reconstruit
	          à chaque changement (petit volume : moins de 2 000 blocs).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Construction = require(Shared.Construction)
local Creature = require(Shared.Creature)
local Carte = require(script.Parent.Carte)

local bloc = Construction.bloc
local rgb = Color3.fromRGB

local Zoo = {}

-- Positions locales (par rapport à l'origine du terrain).
Zoo.STAND = Vector3.new(-30, 0, 20)
Zoo.VENTE = Vector3.new(30, 0, 20)
local APPAREILS = { Vector3.new(-32, 0, 36), Vector3.new(-20, 0, 50), Vector3.new(-34, 0, 60) }
local BOUTON_APPAREIL = Vector3.new(-14, 0, 36)
local BOUTON_AFFICHE = Vector3.new(16, 0, 36)
local ZONES = {
	{ x1 = -42, x2 = -6, z1 = 74, z2 = 150, bouton = Vector3.new(-14, 0, 66) },
	{ x1 = 6, x2 = 42, z1 = 74, z2 = 150, bouton = Vector3.new(14, 0, 66) },
}

local function bouton(dossier, position: Vector3, achat: string, nom: string, prix: number?, note: string?)
	-- note = bouton bloqué (grisé) : le client ne le met pas en avant
	local p = bloc(dossier, "Bouton", Vector3.new(7, 0.8, 7), position + Vector3.new(0, 0.6, 0), rgb(70, 220, 110), Enum.Material.Neon)
	p.CanCollide = false
	p:SetAttribute("Achat", achat)
	p:SetAttribute("Prix", prix or -1)
	p:SetAttribute("Bloque", note ~= nil)
	local label = Construction.etiquette(p, nom .. "\n" .. (note or Format.argent(prix or 0)), 5, 2000)
	label.Name = "Texte"
	if note then
		p.Color = rgb(150, 150, 160)
	end
	CollectionService:AddTag(p, "BoutonAchat")
	return p
end

local function cloture(dossier, o: Vector3, x1, x2, z1, z2, couleur, materiau)
	local function barre(a: Vector3, b: Vector3)
		local milieu = (a + b) / 2
		local taille = Vector3.new(math.max(math.abs(b.X - a.X), 0.6), 0.5, math.max(math.abs(b.Z - a.Z), 0.6))
		for _, h in { 1.4, 2.8 } do
			bloc(dossier, "Barre", taille, o + milieu + Vector3.new(0, h, 0), couleur, materiau)
		end
		local n = math.max(1, math.floor((b - a).Magnitude / 8))
		for k = 0, n do
			bloc(dossier, "Poteau", Vector3.new(1, 3.4, 1), o + a:Lerp(b, k / n) + Vector3.new(0, 1.7, 0), couleur, materiau)
		end
	end
	local milieu = (x1 + x2) / 2
	-- ouverture de 8 studs sur le devant
	barre(Vector3.new(x1, 0, z1), Vector3.new(milieu - 4, 0, z1))
	barre(Vector3.new(milieu + 4, 0, z1), Vector3.new(x2, 0, z1))
	barre(Vector3.new(x1, 0, z2), Vector3.new(x2, 0, z2))
	barre(Vector3.new(x1, 0, z1), Vector3.new(x1, 0, z2))
	barre(Vector3.new(x2, 0, z1), Vector3.new(x2, 0, z2))
end

local function decorTheme(dossier, o: Vector3, zone, theme: string)
	local t = Especes.THEMES[theme]
	for k, d in { Vector3.new(4, 0, 4), Vector3.new(-4, 0, 4), Vector3.new(4, 0, -4), Vector3.new(-4, 0, -4) } do
		local coin = Vector3.new(if d.X > 0 then zone.x1 else zone.x2, 0, if d.Z > 0 then zone.z1 else zone.z2)
		local p = o + coin + d
		if theme == "foret" then
			bloc(dossier, "Tronc", Vector3.new(1.4, 6, 1.4), p + Vector3.new(0, 3, 0), t.cloture)
			bloc(dossier, "Sapin", Vector3.new(5, 3, 5), p + Vector3.new(0, 7, 0), t.decor)
			bloc(dossier, "Sapin", Vector3.new(3, 3, 3), p + Vector3.new(0, 10, 0), t.decor)
		elseif theme == "cristal" then
			bloc(dossier, "Cristal", Vector3.new(2, 7 + k, 2), CFrame.new(p + Vector3.new(0, 3, 0)) * CFrame.Angles(0.2, k, 0.2), t.decor, Enum.Material.Neon).CanCollide = false
		else
			bloc(dossier, "Fleur", Vector3.new(0.4, 2, 0.4), p + Vector3.new(0, 1, 0), t.cloture).CanCollide = false
			bloc(dossier, "Petales", Vector3.new(1.8, 0.8, 1.8), p + Vector3.new(0, 2.3, 0), t.decor).CanCollide = false
		end
	end
end

local function facade(dossier, o: Vector3, profil, nom: string)
	local niveau = profil.palier
	local bois = if niveau >= 7 then rgb(250, 200, 60) elseif niveau >= 3 then rgb(120, 80, 170) else rgb(150, 100, 60)
	local haut = if niveau >= 5 then 18 else 13
	-- mur de façade avec ouverture centrale
	for _, x in { -27.5, 27.5 } do
		bloc(dossier, "Facade", Vector3.new(34, 4, 1), o + Vector3.new(x, 2, 0.5), bois)
	end
	for _, x in { -11, 11 } do
		bloc(dossier, "Colonne", Vector3.new(3, haut, 3), o + Vector3.new(x, haut / 2, 0.5), bois)
	end
	local enseigne = bloc(dossier, "Enseigne", Vector3.new(30, 6, 1), o + Vector3.new(0, haut + 3, 0.5), rgb(40, 35, 55))
	local texte = "Zoo de " .. nom .. "\n" .. Format.nombre(Economie.revenu(profil)) .. " $/s"
	Construction.ecrire(enseigne, Enum.NormalId.Front, texte).Name = "Revenu"
	if niveau >= 1 then -- drapeaux
		for _, x in { -40, -24, 24, 40 } do
			bloc(dossier, "Mat", Vector3.new(0.5, 10, 0.5), o + Vector3.new(x, 5, 0.5), rgb(200, 200, 210))
			bloc(dossier, "Drapeau", Vector3.new(4, 2.5, 0.2), o + Vector3.new(x + 2.2, 8.5, 0.5), rgb(240, 80, 90)).CanCollide = false
		end
	end
	if niveau >= 3 then -- lumières
		for x = -15, 15, 5 do
			local l = bloc(dossier, "Lumiere", Vector3.new(1.2, 1.2, 1.2), o + Vector3.new(x, haut + 6.8, 0.5), rgb(255, 230, 130), Enum.Material.Neon)
			l.CanCollide = false
		end
	end
	if niveau >= 7 then -- statues
		for _, x in { -16, 16 } do
			bloc(dossier, "Socle", Vector3.new(5, 3, 5), o + Vector3.new(x, 1.5, -4), rgb(225, 225, 235))
			Creature.creer("dragon", 0.8, CFrame.new(o + Vector3.new(x, 3, -4)), dossier)
		end
	end
end

-- agir(genre, ...) : rappel du serveur pour les invites (il revérifie tout).
function Zoo.construire(dossier: Folder, i: number, profil, proprietaire: Player, agir)
	dossier:ClearAllChildren()
	local o = Carte.origine(i)
	facade(dossier, o, profil, proprietaire.DisplayName)

	local portail = bloc(dossier, "Portail", Vector3.new(8, 8, 0.6), Carte.portail(i), rgb(170, 120, 255), Enum.Material.Neon)
	portail.Transparency = 0.35
	portail.CanCollide = false
	Construction.etiquette(portail, "Chasse aux œufs", 7, 120)
	Construction.invite(portail, "Se faire lancer", "Portail").Triggered:Connect(function(p)
		agir("portail", p)
	end)

	local s = o + Zoo.STAND
	local comptoir = bloc(dossier, "Stand", Vector3.new(10, 3, 4), s + Vector3.new(0, 1.5, 0), rgb(230, 90, 90))
	bloc(dossier, "Toit", Vector3.new(12, 1, 6), s + Vector3.new(0, 9, 0), rgb(250, 240, 230))
	for _, x in { -5, 5 } do
		bloc(dossier, "Pied", Vector3.new(0.6, 8, 0.6), s + Vector3.new(x, 4.5, 0), rgb(120, 80, 50))
	end
	Creature.oeuf(CFrame.new(s + Vector3.new(0, 3, 0)), rgb(255, 140, 200), 0.8, dossier)
	Construction.etiquette(comptoir, "Œufs", 9, 120)
	Construction.invite(comptoir, "Voir les œufs", "Stand").Triggered:Connect(function(p)
		agir("stand", p)
	end)

	local v = o + Zoo.VENTE
	local caisse = bloc(dossier, "PointDeVente", Vector3.new(8, 3, 5), v + Vector3.new(0, 1.5, 0), rgb(80, 180, 100))
	bloc(dossier, "Piece", Vector3.new(3, 3, 0.8), v + Vector3.new(0, 5.5, 0), rgb(255, 200, 50), Enum.Material.Neon)
	Construction.etiquette(caisse, "Vente d'animaux", 7, 120)
	Construction.invite(caisse, "Vendre", "Point de vente").Triggered:Connect(function(p)
		agir("vente", p)
	end)

	-- Appareils d'entraînement
	for k = 1, profil.appareils do
		local a = o + APPAREILS[k]
		local base = bloc(dossier, "Appareil", Vector3.new(7, 1, 7), a + Vector3.new(0, 0.5, 0), rgb(70, 70, 80))
		local couleur = ({ rgb(220, 60, 60), rgb(60, 130, 230), rgb(250, 180, 40) })[k]
		bloc(dossier, "Barre", Vector3.new(6, 0.5, 0.5), a + Vector3.new(0, 3, 0), rgb(200, 200, 210))
		for _, x in { -3, 3 } do
			bloc(dossier, "Poids", Vector3.new(1, 1.6 + k, 1.6 + k), a + Vector3.new(x, 3, 0), couleur)
		end
		local info = Reglages.APPAREILS[k]
		local max = profil.force >= info.forceMax
		local invite = Construction.invite(base, "S'entraîner", if max then info.nom .. " (maximum)" else Format.argent(Economie.coutForce(profil.force)))
		invite.Triggered:Connect(function(p)
			agir("entrainer", p, k)
		end)
		Construction.etiquette(base, info.nom .. "\nForce " .. profil.force .. (if max then " (max ici)" else ""), 7, 90)
	end
	local suivant = Reglages.APPAREILS[profil.appareils + 1]
	if suivant then
		bouton(dossier, o + BOUTON_APPAREIL, "appareil", suivant.nom, suivant.prix)
	end
	if profil.affiche < Reglages.AFFICHE_MAX then
		bouton(dossier, o + BOUTON_AFFICHE, "affiche", "Affiche niv. " .. (profil.affiche + 1) .. " (+10 %)", Economie.coutAffiche(profil.affiche))
	end

	-- Zones
	for z, zone in ZONES do
		local capacite = Economie.capacite(profil.palier, z)
		local milieu = Vector3.new((zone.x1 + zone.x2) / 2, 0, (zone.z1 + zone.z2) / 2)
		if capacite > 0 then
			local theme = profil.themes[z]
			local t = Especes.THEMES[theme]
			bloc(dossier, "SolZone", Vector3.new(zone.x2 - zone.x1, 0.2, zone.z2 - zone.z1), o + milieu + Vector3.new(0, 0.3, 0), t.sol)
			cloture(dossier, o, zone.x1, zone.x2, zone.z1, zone.z2, t.cloture, if theme == "cristal" then Enum.Material.Neon else nil)
			decorTheme(dossier, o, zone, theme)
			local panneau = bloc(dossier, "PanneauZone", Vector3.new(10, 3, 0.5), o + Vector3.new(milieu.X, 8, zone.z2 - 1), t.cloture)
			Construction.ecrire(panneau, Enum.NormalId.Front, ("Zone %d : %s\n%d / %d"):format(z, t.nom, Economie.compter(profil, z), capacite))

			local ids = {}
			for id, a in profil.animaux do
				if a.z == z then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for k, id in ids do
				local a = profil.animaux[id]
				local depart = o + Vector3.new(zone.x1 + 6 + ((k - 1) % 4) * 8, 0.4, zone.z1 + 8 + math.floor((k - 1) / 4) * 14)
				local modele = Creature.creer(a.e, a.p ^ (1 / 3), CFrame.new(depart), dossier)
				modele:SetAttribute("Id", id) -- le client mémorise la position de chaque animal
				modele:SetAttribute("Min", o + Vector3.new(zone.x1 + 4, 0.4, zone.z1 + 4))
				modele:SetAttribute("Max", o + Vector3.new(zone.x2 - 4, 0.4, zone.z2 - 4))
				local e = Especes.ANIMAUX[a.e]
				local label = Construction.etiquette(modele.PrimaryPart, e.nom .. "\n" .. Format.nombre(Economie.revenuAnimal(a)) .. " $/s", 4, 45)
				label.TextColor3 = Reglages.RARETES[e.rarete].couleur
				CollectionService:AddTag(modele, "Animal")
			end
		else
			local panneau = bloc(dossier, "ZoneFermee", Vector3.new(14, 6, 0.5), o + Vector3.new(milieu.X, 4, zone.z1 + 6), rgb(90, 90, 100))
			Construction.ecrire(panneau, Enum.NormalId.Front, "Zone " .. z .. "\nà construire")
		end
	end

	-- Palier suivant
	local palier = Reglages.PALIERS[profil.palier + 1]
	if palier then
		local nom = if Economie.capacite(profil.palier, palier.zone) == 0 then "Ouvrir la zone " .. palier.zone
			else ("Zone %d : %d places"):format(palier.zone, palier.places)
		local bloque = palier.monde == 2 and Economie.mondeMax(profil.force) < 2
		bouton(dossier, o + ZONES[palier.zone].bouton, "palier", nom, palier.prix, if bloque then "Force 15 requise" else nil)
	end
end

return Zoo
