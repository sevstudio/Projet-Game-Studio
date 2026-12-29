--[[
	Rôle    : les nuits possibles d'une partie de Ménage (données) et leurs effets. Le serveur
	          (Nuit.server) en tire une et l'écrit dans l'attribut « Nuit » de workspace ; « Tonnerre »
	          est vrai pendant qu'un coup de tonnerre couvre le bruit.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local NUITS = {
	Calme = { texte = "Cette nuit : calme. Rien à signaler.", duree = 1, bruit = 1 },
	Orage = { texte = "Cette nuit : l'orage. Le tonnerre couvre ton bruit.", duree = 1, bruit = 1 },
	Panne = { texte = "Cette nuit : la panne. Des lustres sont éteints.", duree = 1, bruit = 1 },
	Poussiere = { texte = "Cette nuit : la poussière. C'est plus long, mais plus discret.", duree = 1.25, bruit = 0.7 },
}

local Nuits = {
	NUITS = NUITS,
	ORDRE = table.freeze({ "Calme", "Orage", "Panne", "Poussiere" }),

	DUREE_ANNONCE = 4,       -- s du message
	DELAI_ANNONCE = 5,       -- s après l'entrée en partie : le rappel « Trouve le balai » passe d'abord

	ECLAIR_MIN = 35,         -- s entre deux éclairs (tirées entre MIN et MAX)
	ECLAIR_MAX = 55,
	DUREE_TONNERRE = 5,      -- s pendant lesquelles le tonnerre couvre le bruit
	BRUIT_TONNERRE = 0.3,    -- multiplie la portée du bruit de nettoyage pendant ce temps
	MESSAGE_TONNERRE = "Le tonnerre couvre ton bruit",
}

-- Multiplicateurs (durée des taches, portée du bruit de nettoyage) ; nuit inconnue ou absente : neutres
function Nuits.effets(nom: unknown, tonnerre: boolean): (number, number)
	local nuit = if type(nom) == "string" then NUITS[nom] else nil
	if not nuit then
		return 1, 1
	end
	return nuit.duree, nuit.bruit * (if tonnerre then Nuits.BRUIT_TONNERRE else 1)
end

-- Une nuit au hasard, jamais la même que « precedente »
function Nuits.tirer(precedente: string?): string
	local noms = {}
	for _, nom in Nuits.ORDRE do
		if nom ~= precedente then
			table.insert(noms, nom)
		end
	end
	return noms[math.random(#noms)]
end

do -- auto-vérification
	for _, nom in Nuits.ORDRE do
		assert(NUITS[nom] and Nuits.tirer(nom) ~= nom, "Nuits : " .. nom)
	end
	local d, b = Nuits.effets("Poussiere", false)
	assert(d == 1.25 and b == 0.7 and select(2, Nuits.effets("Orage", true)) == 0.3 and Nuits.effets(nil, true) == 1, "Nuits.effets")
end

return table.freeze(Nuits)
