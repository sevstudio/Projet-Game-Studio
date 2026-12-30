--[[
	Rôle    : les fenêtres : premier œuf, réserve et décor des zones, stand à œufs, portail,
	          index, revenus hors ligne. Elles ne font qu'afficher et demander au serveur.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Ui = require(script.Parent.Ui)

local Fenetres = {}

local function pourcent(n: number): string
	return (string.format("%.1f", n):gsub("%.0$", ""):gsub("%.", ",")) .. " %"
end

-- Liste complète des chances d'un monde (total 100 %).
local function chances(parent: Instance, monde: number, mode: string)
	for i, c in Economie.chances(mode) do
		local r = Reglages.RARETES[i]
		local e = Especes.ANIMAUX[Economie.especeDe(monde, i)]
		Ui.texte(parent, ("%s (%s) : %s"):format(e.nom, r.nom, pourcent(c)), 16, r.couleur)
	end
end

function Fenetres.premierOeuf()
	Ui.ouvrir("Bienvenue !", function(c)
		Ui.texte(c, "Ton premier œuf est offert. Il contient un animal Rare !", 20)
		local b = Ui.bouton(c, "Ouvrir mon œuf", Ui.VERT, function()
			Ui.fermer(true)
			Ui.envoyer("premierOeuf")
		end)
		b.Size = UDim2.new(1, 0, 0, 64)
		b.TextSize = 24
	end, true)
end

local function carteAnimal(parent: Instance, id: string, a, ordre: number)
	local etat = Ui.etat
	local e = Especes.ANIMAUX[a.e]
	local r = Reglages.RARETES[e.rarete]
	local bloc = Ui.bloc(parent)
	bloc.LayoutOrder = ordre
	local tete = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72) }, bloc)
	Ui.miniature(tete, a.e)
	local infos = Ui.texte(tete, ("%s\n%s • %s $/s\n%s"):format(e.nom, r.nom, Format.nombre(Economie.revenuAnimal(a)),
		if a.z == 0 then "En réserve" else "Dans la zone " .. a.z), 17, r.couleur)
	infos.Position = UDim2.fromOffset(80, 6)
	infos.Size = UDim2.new(1, -80, 0, 60)
	infos.TextXAlignment = Enum.TextXAlignment.Left
	local rangee = Ui.rangee(bloc)
	local n = 0
	local function bouton(texte, couleur, f)
		n += 1
		local b = Ui.bouton(rangee, texte, couleur, f)
		b.LayoutOrder = n
		b.TextSize = 16
	end
	for z = 1, 2 do
		local capacite = Economie.capacite(etat.palier, z)
		if capacite > 0 and a.z ~= z then
			local pleine = Economie.compter(etat, z) >= capacite
			bouton(if pleine then "Zone " .. z .. " pleine" else "Zone " .. z, if pleine then Ui.GRIS else Ui.VERT, function()
				Ui.envoyer("placer", id, z)
			end)
		end
	end
	if a.z > 0 then
		bouton("Retirer", Ui.BLEU, function()
			Ui.envoyer("placer", id, 0)
		end)
	end
	bouton("Vendre\n" .. Format.argent(Economie.prixVente(a)), Ui.ORANGE, function()
		-- vente irréversible : on confirme
		Ui.ouvrir("Vendre ?", function(c)
			Ui.texte(c, ("Vendre %s pour %s ?"):format(e.nom, Format.argent(Economie.prixVente(a))), 20)
			local choix = Ui.rangee(c)
			Ui.bouton(choix, "Non", Ui.GRIS, Fenetres.reserve)
			Ui.bouton(choix, "Oui, vendre", Ui.ORANGE, function()
				Ui.envoyer("vendre", id)
				Fenetres.reserve()
			end)
		end)
	end)
end

local function confirmerDecor(zone: number, theme: string)
	Ui.ouvrir("Changer la zone " .. zone .. " ?", function(c)
		local prix = Economie.prixDecor(Ui.etat.palier, zone)
		Ui.texte(c, ("Décor %s pour %s.\nLes %d animaux de la zone retournent en réserve (aucun n'est perdu)."):format(
			Especes.THEMES[theme].nom, Format.argent(prix), Economie.compter(Ui.etat, zone)), 20)
		local choix = Ui.rangee(c)
		Ui.bouton(choix, "Annuler", Ui.GRIS, Fenetres.reserve)
		Ui.bouton(choix, "Remplacer", Ui.VERT, function()
			Ui.envoyer("remplacerZone", zone, theme)
			Fenetres.reserve()
		end)
	end)
end

function Fenetres.reserve()
	Ui.ouvrir("Mes animaux", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		Ui.texte(c, ("Réserve : %d / %d. Pour vendre, va au point de vente de ton zoo."):format(Economie.compter(etat, 0), Reglages.RESERVE_PLACES), 16)
		local ids = {}
		for id in etat.animaux do
			table.insert(ids, id)
		end
		table.sort(ids, function(i, j)
			local a, b = etat.animaux[i], etat.animaux[j]
			if (a.z == 0) ~= (b.z == 0) then
				return a.z == 0
			end
			local x, y = Economie.revenuAnimal(a), Economie.revenuAnimal(b)
			if x ~= y then
				return x > y
			end
			return i < j
		end)
		for k, id in ids do
			carteAnimal(c, id, etat.animaux[id], k)
		end
		for z = 1, 2 do
			if Economie.capacite(etat.palier, z) > 0 then
				local bloc = Ui.bloc(c)
				bloc.LayoutOrder = 1000 + z
				Ui.texte(bloc, ("Décor de la zone %d (%s)"):format(z, Especes.THEMES[etat.themes[z]].nom), 18, Ui.OR)
				local rangee = Ui.rangee(bloc)
				for _, theme in Especes.ORDRE_THEMES do
					local t = Especes.THEMES[theme]
					if theme ~= etat.themes[z] then
						local ouvert = t.monde <= Economie.mondeMax(etat.force)
						local b = Ui.bouton(rangee, if ouvert then t.nom .. "\n" .. Format.argent(Economie.prixDecor(etat.palier, z)) else t.nom .. "\nMonde " .. t.monde,
							if ouvert then Ui.BLEU else Ui.GRIS, function()
								if ouvert then
									confirmerDecor(z, theme)
								end
							end)
						b.TextSize = 16
					end
				end
			end
		end
	end)
end

function Fenetres.stand()
	Ui.ouvrir("Stand à œufs", function(c)
		local etat = Ui.etat
		for monde, info in Especes.MONDES do
			local bloc = Ui.bloc(c)
			bloc.LayoutOrder = monde
			Ui.texte(bloc, "Œuf : " .. info.nom, 20, Ui.OR)
			local ouvert = monde <= Economie.mondeMax(etat.force)
			local prix = Economie.prixOeuf(etat, monde)
			chances(bloc, monde, "achat")
			local b = Ui.bouton(bloc, if ouvert then "Acheter : " .. Format.argent(prix) else "Force 15 requise", if ouvert then Ui.VERT else Ui.GRIS, function()
				if ouvert then
					Ui.envoyer("acheterOeuf", monde)
				end
			end)
			b.Size = UDim2.new(1, 0, 0, 52)
		end
	end)
end

function Fenetres.portail()
	Ui.ouvrir("Chasse aux œufs", function(c)
		Ui.texte(c, "Un lancer parfait double les chances Rare et plus.", 16)
		for monde, info in Especes.MONDES do
			local bloc = Ui.bloc(c)
			bloc.LayoutOrder = monde
			local ouvert = monde <= Economie.mondeMax(Ui.etat.force)
			local b = Ui.bouton(bloc, if ouvert then "Partir : " .. info.nom else info.nom .. " (force 15)", if ouvert then Ui.VERT else Ui.GRIS, function()
				if ouvert then
					Ui.fermer()
					Ui.envoyer("lancer", monde)
				end
			end)
			b.Size = UDim2.new(1, 0, 0, 56)
			chances(bloc, monde, "chasse")
		end
	end)
end

function Fenetres.index()
	Ui.ouvrir("Index", function(c)
		local etat = Ui.etat
		if not etat then
			return
		end
		local grille = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, c)
		Ui.nouveau("UIGridLayout", { CellSize = UDim2.fromOffset(118, 122), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grille)
		for k, id in Especes.ORDRE do
			local e = Especes.ANIMAUX[id]
			local r = Reglages.RARETES[e.rarete]
			local connu = etat.index[id] == true
			local case = Ui.nouveau("Frame", { BackgroundColor3 = Ui.CASE, BorderSizePixel = 0, LayoutOrder = k }, grille)
			Ui.coin(case)
			local v = Ui.miniature(case, id, not connu)
			v.Position = UDim2.new(0.5, -36, 0, 2)
			local t = Ui.texte(case, (if connu then e.nom else "???") .. "\n" .. r.nom, 14, r.couleur)
			t.Position = UDim2.new(0, 0, 0, 76)
		end
	end)
end

function Fenetres.horsLigne(data)
	Ui.ouvrir("Pendant ton absence", function(c)
		local h, m = data.secondes // 3600, data.secondes % 3600 // 60
		Ui.texte(c, ("Tes animaux ont travaillé %d h %02d min."):format(h, m), 20)
		Ui.texte(c, "+" .. Format.argent(data.gain), 38, Ui.OR)
		local b = Ui.bouton(c, "Super !", Ui.VERT, function()
			Ui.fermer()
		end)
		b.Size = UDim2.new(1, 0, 0, 56)
	end)
end

return Fenetres
