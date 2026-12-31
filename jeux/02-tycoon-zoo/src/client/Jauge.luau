--[[
	Rôle    : les jauges. Lancer : grande jauge verticale, arrondie et brillante, graduée de 1 à 20 ;
	          le curseur monte et descend, il faut taper TOUT EN HAUT. Nid (Reglages.NID_JAUGE) : barre
	          horizontale, viser la zone verte. Le curseur suit l'heure du serveur, qui juge seul.
	          Arrêt : toucher l'écran, le bouton, Espace ou X.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Economie = require(Shared.Economie)
local Ui = require(script.Parent.Ui)
local Canon = require(script.Parent.Canon)

local Jauge = {}

local rgb = Color3.fromRGB
local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new()
local ROND = UDim.new(1, 0)

local jauge = nil -- données envoyées par le serveur
local arrete = false
local connexion: RBXScriptConnection? = nil

------------------------------------------------------------------------ Jauge du nid (barre)

local cadre = Ui.nouveau("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), -- tout en bas : le nid reste visible au-dessus
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(0.62, 0, 0, 160),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 8,
}, Ui.gui)
Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(520, 160), MinSize = Vector2.new(320, 160) }, cadre)

local bandeau = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Ui.ORANGE, BorderSizePixel = 0 }, cadre)
Ui.contour(bandeau, 4)
Ui.relief(bandeau)
local titre = Ui.texte(bandeau, "", 24)
titre.AutomaticSize = Enum.AutomaticSize.None
titre.Position = UDim2.fromOffset(8, 2)
titre.Size = UDim2.new(1, -16, 1, -4)
titre.TextScaled = true
Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 26 }, titre)

local barre = Ui.nouveau("Frame", { Position = UDim2.fromOffset(6, 52), Size = UDim2.new(1, -12, 0, 36), BackgroundColor3 = rgb(196, 40, 56), BorderSizePixel = 0 }, cadre)
Ui.contour(barre, 4)
Ui.relief(barre)
local function zone(couleur, z)
	return Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z }, barre)
end
local verte = zone(Ui.VERT, 1)
local parfaite = zone(Ui.OR, 2)
Ui.contour(parfaite, 2.5)
local aiguille = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 52), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 3 }, barre)
Ui.contour(aiguille, 3)

------------------------------------------------------------------------ Jauge de lancer (tube)

local MAX = Reglages.JAUGE_MAX
local HAUT_TUBE = 400 -- taille de dessin ; un UIScale l'adapte à l'écran

local ecran = Ui.nouveau("TextButton", { Name = "Lancer", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Selectable = false, Visible = false, ZIndex = 8 }, Ui.gui)

local colonne = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.95, -70, 0.46, 0), Size = UDim2.fromOffset(190, HAUT_TUBE + 20), BackgroundTransparency = 1 }, ecran)
local echelle = Ui.nouveau("UIScale", {}, colonne)
local function ajuster()
	-- 0,7 de la hauteur : la consigne reste dessous, même sur un téléphone couché
	echelle.Scale = math.clamp(Ui.gui.AbsoluteSize.Y * 0.7 / (HAUT_TUBE + 20), 0.45, 1.35)
end
Ui.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
ajuster()

-- coque sombre, anneau clair, puis l'intérieur coloré : trois capsules emboîtées
local coque = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(92, HAUT_TUBE), BackgroundColor3 = rgb(28, 30, 44), BorderSizePixel = 0 }, colonne)
Ui.nouveau("UICorner", { CornerRadius = ROND }, coque)
Ui.contour(coque, 5)
local lisere = Ui.nouveau("Frame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 1 }, coque)
Ui.nouveau("UICorner", { CornerRadius = ROND }, lisere)
Ui.nouveau("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(236, 240, 255), rgb(110, 116, 150)) }, lisere)

-- CanvasGroup : tout ce qu'il contient est coupé par l'arrondi
local tube = Ui.nouveau("CanvasGroup", { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -24), BackgroundTransparency = 1, ZIndex = 2 }, coque)
Ui.nouveau("UICorner", { CornerRadius = ROND }, tube)
local couleurs = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0 }, tube)
Ui.nouveau("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(40, 226, 120)),
		ColorSequenceKeypoint.new(0.22, rgb(120, 232, 60)),
		ColorSequenceKeypoint.new(0.45, rgb(255, 222, 50)),
		ColorSequenceKeypoint.new(0.7, rgb(255, 140, 36)),
		ColorSequenceKeypoint.new(1, rgb(232, 38, 58)),
	}),
}, couleurs)

-- le sommet « 20 » : calotte arc-en-ciel
local sommet = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 1 / MAX * 1.6, 0), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 2 }, tube)
local arc = Ui.nouveau("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 80, 120)), ColorSequenceKeypoint.new(0.25, rgb(255, 210, 50)), ColorSequenceKeypoint.new(0.5, rgb(80, 240, 130)),
		ColorSequenceKeypoint.new(0.75, rgb(70, 180, 255)), ColorSequenceKeypoint.new(1, rgb(200, 90, 255)),
	}),
}, sommet)
Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = BLANC, BorderSizePixel = 0 }, sommet)

-- au-dessus du curseur, la couleur est éteinte
local eteint = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(16, 16, 32), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 3 }, tube)
for i = 1, MAX - 1 do -- graduations, une longue tous les 5
	local longue = i % 5 == 0
	Ui.nouveau("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 1 - i / MAX), Size = UDim2.new(if longue then 0.5 else 0.24, 0, 0, if longue then 4 else 2), BackgroundColor3 = NOIR, BackgroundTransparency = if longue then 0.35 else 0.6, BorderSizePixel = 0, ZIndex = 4 }, tube)
end
-- verre : un grand reflet à gauche, un éclat en haut, une lueur douce à droite
Ui.reflet(tube, UDim2.new(0, 8, 0, 16), UDim2.new(0, 16, 1, -34), 90, 0.75)
Ui.reflet(tube, UDim2.new(0, 28, 0, 22), UDim2.new(0, 5, 0.5, 0), 90, 0.5)
local ombre = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.4, 1), BackgroundColor3 = NOIR, BorderSizePixel = 0, ZIndex = 5 }, tube)
Ui.nouveau("UIGradient", { Transparency = NumberSequence.new(1, 0.65) }, ombre)

for _, n in { 5, 10, 15, 20 } do -- repères à droite du tube, dans la coque
	local t = Ui.texte(coque, tostring(n), if n == MAX then 26 else 18, if n == MAX then Ui.OR else BLANC)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Size = UDim2.fromOffset(34, 24)
	t.Position = UDim2.new(1, 6, 0, 12 + (HAUT_TUBE - 24) * (1 - (n - 0.5) / MAX))
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = false
end

-- sous ce trait, le tir retombe une zone plus tôt (caché quand il n'y a pas de zone avant)
local faible = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0, 12 + (HAUT_TUBE - 24) * (1 - Reglages.JAUGE_FAIBLE / MAX)), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Ui.ROUGE, BorderSizePixel = 0, ZIndex = 6 }, coque)
local faibleTexte = Ui.texte(faible, "Trop faible :\nzone d'avant", 15, rgb(255, 150, 130))
faibleTexte.AutomaticSize = Enum.AutomaticSize.None
faibleTexte.AnchorPoint = Vector2.new(1, 0)
faibleTexte.Position = UDim2.new(0, -12, 0, 12)
faibleTexte.Size = UDim2.fromOffset(110, 40)
faibleTexte.TextXAlignment = Enum.TextXAlignment.Right

-- curseur : une barre blanche bombée, et la bulle du chiffre à gauche
local curseur = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 22, 0, 18), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 7 }, coque)
Ui.nouveau("UICorner", { CornerRadius = ROND }, curseur)
Ui.contour(curseur, 4)
Ui.nouveau("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, rgb(196, 204, 230)) }, curseur)
local bulle = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -10, 0.5, 0), Size = UDim2.fromOffset(78, 54), BackgroundColor3 = Ui.ROUGE, BorderSizePixel = 0 }, curseur)
Ui.nouveau("UICorner", { CornerRadius = UDim.new(0, 18) }, bulle)
Ui.contour(bulle, 4)
Ui.reflet(bulle, UDim2.fromOffset(8, 5), UDim2.new(1, -16, 0, 16), 90, 0.55)
local chiffre = Ui.texte(bulle, "+1", 34)
chiffre.AutomaticSize = Enum.AutomaticSize.None
chiffre.Size = UDim2.fromScale(1, 1)
chiffre.TextWrapped = false
chiffre.ZIndex = 7

local consigne = Ui.texte(ecran, "TAPE TOUT EN HAUT !", 40)
consigne.AutomaticSize = Enum.AutomaticSize.None
consigne.AnchorPoint = Vector2.new(0.5, 1)
consigne.Position = UDim2.new(0.5, 0, 1, -20)
consigne.Size = UDim2.new(0.6, 0, 0, 46)
consigne.TextScaled = true
Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 40 }, consigne)
local touche = Ui.texte(ecran, "", 18, rgb(255, 230, 140))
touche.AnchorPoint = Vector2.new(0.5, 1)
touche.Position = UDim2.new(0.5, 0, 1, -66)
touche.Size = UDim2.new(0.6, 0, 0, 22)

local PALIERS = { -- { à partir de, cri, couleur }
	{ 20, "PARFAIT !", rgb(255, 214, 60) },
	{ 17, "GÉNIAL !", rgb(110, 255, 120) },
	{ 12, "BIEN JOUÉ !", rgb(190, 255, 90) },
	{ 6, "PAS MAL !", rgb(255, 196, 70) },
	{ 0, "UN PETIT COUP…", rgb(255, 130, 90) },
}
local function palier(valeur: number)
	for _, p in PALIERS do
		if valeur >= p[1] then
			return p
		end
	end
	return PALIERS[#PALIERS]
end

local dernier = 0
local function placerCurseur(x: number)
	local v = Economie.valeurJauge(x)
	-- l'intérieur commence à 12 px du bord de la coque
	curseur.Position = UDim2.new(0.5, 0, 0, 12 + (HAUT_TUBE - 24) * (1 - x))
	eteint.Size = UDim2.fromScale(1, 1 - x)
	Canon.puissance = x
	if v ~= dernier then
		dernier = v
		chiffre.Text = "+" .. v
		bulle.BackgroundColor3 = palier(v)[3]:Lerp(NOIR, 0.12)
		if not arrete and v % 2 == 0 then -- une octave de bas en haut
			Ui.son("TIC", 0.25, 0.3, 2 ^ (v / MAX))
		end
		if v >= MAX and not arrete then
			Ui.rebond(bulle, 1.35)
		end
	end
end

---------------------------------------------------------------------------------- Arrêt

local contexte = Ui.nouveau("InputContext", { Name = "Jauge", Enabled = false }, Ui.gui)
local arret = Ui.nouveau("InputAction", { Name = "Stop" }, contexte)
for _, t in { Enum.KeyCode.Space, Enum.KeyCode.ButtonX } do
	Ui.nouveau("InputBinding", { KeyCode = t }, arret)
end

local function stop()
	if not jauge or arrete then
		return
	end
	arrete = true
	Ui.son("BARREAU", 0.4, 0.5, 1.6)
	Ui.envoyer("arreterJauge")
	Ui.rebond(if jauge.phase == "lancer" then curseur else aiguille, 1.8)
	if jauge.phase ~= "lancer" then
		Jauge.figer()
	end
end
arret.Pressed:Connect(stop)

local bouton = Ui.bouton(cadre, "STOP !", Ui.ROUGE, stop)
bouton.AnchorPoint = Vector2.new(0.5, 0)
bouton.Position = UDim2.new(0.5, 0, 0, 98)
bouton.Size = UDim2.fromOffset(220, 60)
bouton.TextSize = 36
ecran.InputBegan:Connect(function(entree) -- à l'appui, pas au relâchement : il reste 0,1 s sur « 20 »
	if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
		stop()
	end
end)

function Jauge.cacher()
	jauge = nil
	contexte.Enabled = false
	cadre.Visible = false
	ecran.Visible = false
	if GuiService.SelectedObject == bouton then
		GuiService.SelectedObject = nil
	end
	if connexion then
		connexion:Disconnect()
		connexion = nil
	end
end

-- Fige l'aiguille, puis ferme la jauge (sauf si une autre a commencé entre-temps).
function Jauge.figer(delai: number?)
	local actuelle = jauge
	if not actuelle then
		return
	end
	arrete = true
	contexte.Enabled = false
	task.delay(delai or 0.4, function()
		if jauge == actuelle then
			Jauge.cacher()
		end
	end)
end

---------------------------------------------------------------------------------- Verdict

-- Texte géant et gerbe de blocs au milieu de l'écran.
local function crier(texte: string, couleur: Color3, blocs: number)
	local e = Ui.echelle()
	local t = Ui.texte(Ui.gui, texte, 72 * e, couleur)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.44, 0.3)
	t.Size = UDim2.new(0.8, 0, 0, 78 * e)
	t.ZIndex = 25
	Debris:AddItem(t, 1.1)
	if Ui.reduit() then
		return
	end
	Ui.rebond(t, 2.4)
	t.Rotation = -8
	TweenService:Create(t, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Rotation = -2 }):Play()
	for i = 1, blocs do
		local angle = math.random() * math.pi * 2
		local p = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.44, 0.3), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = if i % 2 == 0 then couleur else BLANC, BorderSizePixel = 0, ZIndex = 24 }, Ui.gui)
		Ui.contour(p, 2)
		local d = math.random(130, 300)
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = UDim2.new(0.44, math.cos(angle) * d, 0.3, math.sin(angle) * d * 0.6), Rotation = math.random(-360, 360), BackgroundTransparency = 1 }):Play()
		Debris:AddItem(p, 0.65)
	end
end

local VERDICTS = { parfait = { "PARFAIT !", Ui.OR }, reussi = { "RÉUSSI !", rgb(130, 255, 90) } }

-- Réponse du serveur : { valeur, chance } au lancer, { resultat } au nid.
function Jauge.fin(data)
	if data and data.valeur then
		if jauge and jauge.phase == "lancer" then
			arrete = true
			-- le serveur a le dernier mot : le curseur se pose au milieu de SA case
			placerCurseur((data.valeur - 0.5) / MAX)
			consigne.Text, touche.Text = "", ""
			Ui.rebond(bulle, 1.7)
			Jauge.figer(0.95)
		end
		local p = palier(data.valeur)
		crier(if data.court then "TROP FAIBLE !" else p[2], p[3], math.floor(data.valeur * 1.5))
		if data.court then
			local t = Ui.texte(Ui.gui, "Tu te poses une zone avant : " .. data.court, 34 * Ui.echelle(), BLANC)
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromScale(0.44, 0.42)
			t.Size = UDim2.new(0.8, 0, 0, 40)
			t.ZIndex = 25
			Debris:AddItem(t, 2.2)
		end
		Ui.son(if data.valeur >= 17 then "PARFAIT" else "BIEN", 1.6, 0.55, if data.court then 0.7 else 1)
		Canon.armer(data.valeur)
		return
	end
	Jauge.figer()
	local v = data and VERDICTS[data.resultat]
	if v then
		crier(v[1], v[2], 18)
		Ui.son(if data.resultat == "parfait" then "PARFAIT" else "BIEN", 1.6, 0.55)
	end
end

---------------------------------------------------------------------------------- Ouverture

local function consigneTouche(): string
	local prefere = UserInputService.PreferredInput
	return if prefere == Enum.PreferredInput.Gamepad then "Bouton X" elseif prefere == Enum.PreferredInput.Touch then "Touche l'écran" else "Clic ou Espace"
end

function Jauge.montrer(data)
	Jauge.cacher()
	Ui.fermer()
	jauge, arrete, dernier = data, false, 0
	local vertical = data.phase == "lancer"
	if vertical then
		Canon.viser()
		consigne.Text, touche.Text = "TAPE TOUT EN HAUT !", consigneTouche()
		placerCurseur(0)
		faible.Visible = data.faible == true
	else
		verte.Position, verte.Size = UDim2.fromScale(data.centre, 0), UDim2.fromScale(data.largeur, 1)
		parfaite.Position, parfaite.Size = UDim2.fromScale(data.centre, 0), UDim2.fromScale(data.largeur * Reglages.PART_PARFAIT, 1)
	end
	cadre.Visible, ecran.Visible, contexte.Enabled = not vertical, vertical, true
	Ui.rebond(if vertical then coque else cadre)
	Ui.rebond(consigne, 0.4)
	if not vertical and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = bouton
	end
	local nom = "Attrape l'œuf !"
	bandeau.BackgroundColor3 = Ui.ORANGE
	if data.oeuf then
		nom = "Œuf " .. Reglages.OEUFS[data.oeuf].nom
	end
	connexion = RunService.RenderStepped:Connect(function()
		local temps = workspace:GetServerTimeNow() - data.debut
		if not arrete then
			local x = Economie.aiguille(math.max(0, temps), data.periode)
			aiguille.Position = UDim2.fromScale(x, 0.5)
			if vertical then
				placerCurseur(x)
			end
		end
		if vertical then
			-- le sommet appelle : l'arc-en-ciel défile, tout brille quand le curseur y passe
			local calme = Ui.reduit()
			arc.Offset = Vector2.new(if calme then 0 else math.sin(os.clock() * 4) * 0.35, 0)
			lisere.BackgroundColor3 = if dernier >= MAX then rgb(255, 224, 110) else BLANC
			consigne.TextColor3 = if dernier >= MAX then Ui.OR else BLANC
		else
			titre.Text = nom .. "  " .. math.max(0, math.ceil(data.duree - temps)) .. " s"
		end
	end)
end

-- Anciens noms, gardés tant que Main les appelle.
function Jauge.rendreOeuf() end

return Jauge
