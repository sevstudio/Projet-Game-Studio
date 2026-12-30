--[[
	Rôle    : auto-contrôle des formules. Lancé par le serveur dans Studio : une erreur ici = une
	          règle d'équilibrage cassée.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Economie = require(script.Parent.Economie)
local Format = require(script.Parent.Format)

return function()
	local function egal(a, b, quoi)
		assert(a == b, string.format("%s : obtenu %s, attendu %s", quoi, tostring(a), tostring(b)))
	end
	egal(Format.nombre(0), "0", "zéro")
	egal(Format.nombre(999), "999", "sans suffixe")
	egal(Format.nombre(2500), "2,5K", "milliers")
	egal(Format.nombre(999999), "1M", "arrondi au rang suivant")
	egal(Format.nombre(30e6), "30M", "millions")
	egal(Format.nombre(1e36), "1,00e36", "après Dc")
	egal(Economie.coutForce(0), 50, "force niveau 1")
	assert(math.abs(Economie.largeurNid(25) - 0.9) < 1e-9, "jauge plafonnée à 90 %")
	for _, mode in { "chasse", "parfait", "achat" } do
		local total = 0
		for _, c in Economie.chances(mode) do
			total += c
		end
		assert(math.abs(total - 100) < 1e-9, "chances " .. mode .. " = 100 %")
	end
	egal(Economie.chances("achat")[5], 0.5, "légendaire divisé par deux à l'achat")
	egal(Economie.tirerRarete("chasse", 0), 1, "tirage bas")
	egal(Economie.tirerRarete("chasse", 0.999), 5, "tirage haut")
	egal(Economie.aiguille(0.5, 2), 0.5, "aiguille")
	egal(Economie.juger(0.5, 0.5, 0.4), "parfait", "centre")
	egal(Economie.juger(0.9, 0.5, 0.4), "rate", "hors zone")
	egal(Economie.gainHorsLigne(10, 100), 500, "hors ligne 50 %")
	egal(Economie.gainHorsLigne(10, 1e9), 72000, "hors ligne plafonné à 4 h")
	egal(Economie.gainHorsLigne(10, -5), 0, "horloge en arrière")
	egal(Economie.borne(0 / 0), 0, "NaN")
	egal(Economie.borne(math.huge), 1e300, "infini")
	egal(Economie.capacite(0, 1), 3, "zone 1 de départ")
	egal(Economie.capacite(0, 2), 0, "zone 2 fermée")
	egal(Economie.capacite(3, 2), 5, "zone 2 agrandie")
end
