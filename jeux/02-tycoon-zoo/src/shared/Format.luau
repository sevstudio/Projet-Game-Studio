--[[
	Rôle    : affichage abrégé des grands nombres (K, M, B, T… puis notation scientifique).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

-- Jusqu'à 10^63 : la zone 70 rapporte environ 10^46 $/s.
local SUFFIXES = {
	"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
	"Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg",
}

local Format = {}

function Format.nombre(n: number): string
	if n ~= n or n <= 0 then
		return "0"
	end
	if n < 10 then -- une décimale pour les petits revenus (« 0,8 »)
		return (string.format("%.1f", n):gsub("%.0$", ""):gsub("%.", ","))
	end
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local exposant = math.floor(math.log10(n))
	local rang = exposant // 3
	-- 999 999 arrondi donnerait « 1000K » : on passe au rang suivant.
	if n / 1000 ^ rang >= 999.5 then
		rang += 1
	end
	if rang > #SUFFIXES then
		local mantisse = n / 10 ^ exposant
		if mantisse >= 9.995 then -- arrondi, elle donnerait « 10,00 »
			mantisse, exposant = mantisse / 10, exposant + 1
		end
		return (string.format("%.2fe%d", mantisse, exposant):gsub("%.", ","))
	end
	local v = n / 1000 ^ rang
	local texte = if v >= 99.95 then string.format("%.0f", v)
		else (string.format("%.1f", v):gsub("%.0$", ""))
	return (texte:gsub("%.", ",")) .. SUFFIXES[rang]
end

function Format.argent(n: number): string
	return Format.nombre(math.floor(n)) .. " $" -- l'argent reste entier
end

-- Multiplicateur de chance : « 1,08 », puis abrégé.
function Format.chance(n: number): string
	return if n < 1000 then (string.format("%.2f", n):gsub("%.", ",")) else Format.nombre(n)
end

return Format
