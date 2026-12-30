--[[
	Rôle    : HUD, disposé comme la veille « œuf dans l'espace » : boutons à gauche, force et argent en
	          bas à gauche, gros bouton CANON en bas au centre (remplacé par l'xp et ARRÊTER pendant
	          l'entraînement), Œufs et Zoo ronds à droite, bannière du prochain achat en haut, billets
	          de la vente au milieu. Centre libre ; caché pendant la chasse et les cinématiques.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.Format)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Ui = require(script.Parent.Ui)
local Audio = require(script.Parent.Audio)
local Fenetres = require(script.Parent.Fenetres)
local Modeles = require(script.Parent.Modeles)

local Hud = {}

local joueur = Ui.joueur
local VERT_ARGENT = Color3.fromRGB(130, 255, 90)
local petit = false -- écran de téléphone
local CASES = 10 -- cases de l'inventaire (Inventaire.luau les remplit)

-- Tout le HUD dans un seul cadre transparent : un seul réglage de visibilité.
local hud = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, Ui.gui)
Hud.cadre = hud

local function pile(parent: Instance, ecart: number, vertical: Enum.VerticalAlignment, horizontal: Enum.HorizontalAlignment)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, ecart), VerticalAlignment = vertical, HorizontalAlignment = horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

---------------------------------------------------------------------------- Boutons des côtés

local TAILLE, TAILLE_PETIT = 78, 54 -- ≥ 44 px

local gauche = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5) }, hud)
pile(gauche, 12, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left)
local droite = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5) }, hud)
pile(droite, 26, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right)

local tuiles = {}

-- Bloc à plots : à gauche le nom est sur l'icône, à droite dessous (dessous = true).
local function tuile(parent: Instance, ordre: number, icone: string, libelle: string, couleur: Color3, surClic: () -> (), dessous: boolean?): TextButton
	local b = Ui.nouveau("TextButton", { Text = "", BackgroundColor3 = couleur, BorderSizePixel = 0, LayoutOrder = ordre }, parent)
	Ui.plots(b, 26)
	Ui.contour(b, 4)
	Ui.relief(b, 0.1)
	local image = Ui.icone(b, icone, TAILLE)
	image.Size = UDim2.fromScale(0.86, 0.86)
	image.Position = UDim2.fromScale(0.5, if dessous then 0.5 else 0.42)
	local t = Ui.texte(b, libelle, 18)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, if dessous then 1 else 0.74, if dessous then 2 else 0)
	t.Size = UDim2.new(1, 22, 0.28, 0)
	t.TextScaled = true
	t.ZIndex = 20
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 18 }, t)
	Ui.animer(b)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		surClic()
	end)
	table.insert(tuiles, b)
	return b
end

tuile(gauche, 1, "boutique", "Boutique", Ui.ROSE, Fenetres.boutique)
tuile(gauche, 2, "index", "Index", Ui.BLEU, Fenetres.index)
local cadeau = tuile(gauche, 3, "cadeau", "Cadeau", Ui.ORANGE, function()
	if Ui.etat and Ui.etat.quotidienne then
		Ui.envoyer("quotidienne")
	else
		Ui.message("Cadeau déjà pris : reviens demain !")
	end
end)
tuile(droite, 1, "oeuf", "Œufs", Ui.VIOLET, Fenetres.stand, true)
tuile(droite, 2, "patte", "Zoo", Ui.TURQUOISE, Fenetres.zoo, true)

local pastille = Ui.texte(cadeau, "!", 18)
pastille.AutomaticSize = Enum.AutomaticSize.None
pastille.Position = UDim2.new(1, -17, 0, -9)
pastille.Size = UDim2.fromOffset(26, 26)
pastille.BackgroundTransparency = 0
pastille.BackgroundColor3 = Ui.ROUGE
pastille.ZIndex = 21
pastille.Visible = false
Ui.contour(pastille, 2)

-- Musique : une note, barrée quand elle est coupée (les effets restent).
local note = Ui.nouveau("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Ui.VERT, BorderSizePixel = 0, AutoButtonColor = false, Text = "♪", Font = Enum.Font.MontserratBlack, TextSize = 28, TextColor3 = Color3.new(1, 1, 1) }, hud)
Ui.contour(note)
Ui.relief(note, 0.1)
local barre = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 5), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false }, note)
Ui.contour(barre, 2)
note.Activated:Connect(function()
	barre.Visible = Audio.couper()
	note.BackgroundColor3 = if barre.Visible then Color3.fromRGB(120, 120, 130) else Ui.VERT
	Ui.son("CLIC", 1)
end)

------------------------------------------------------------------------------- Bas de l'écran

-- De haut en bas : animal tenu (Inventaire), CANON ou ARRÊTER, xp, cases. Largeur : celle des cases.
local bas = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 5 }, hud) -- au-dessus du voile du tutoriel
pile(bas, 7, Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Center)
-- actions sur l'animal tenu et vente (Inventaire)
Hud.actions = Ui.nouveau("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, bas)
Hud.cases = Ui.nouveau("Frame", { BackgroundTransparency = 1, LayoutOrder = 4, Visible = false }, bas)

local force = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 3 }, bas)
local fond, regler = Ui.barre(force, Color3.fromRGB(110, 205, 255), 28)
fond.Position = UDim2.fromOffset(24, 4)
fond.Size = UDim2.new(1, -24, 0, 28)
local xpTexte = fond:FindFirstChildOfClass("TextLabel") :: TextLabel
xpTexte.TextXAlignment = Enum.TextXAlignment.Right
xpTexte.Size = UDim2.new(1, -10, 1, 0)
local medaillon = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = Ui.BLEU, BorderSizePixel = 0, ZIndex = 3 }, force)
Ui.contour(medaillon)
Ui.relief(medaillon, 0.1)
local haltere = Ui.icone(medaillon, "force", 40)
local function surBarre(taille: number, couleur: Color3?, position: UDim2, dimension: UDim2): TextLabel
	local t = Ui.texte(force, "", taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size, t.ZIndex = position, dimension, 4
	return t
end
local niveau = surBarre(17, nil, UDim2.fromOffset(58, 4), UDim2.new(0.5, -58, 0, 28))
niveau.TextXAlignment = Enum.TextXAlignment.Left
local prochaine = surBarre(15, Ui.OR, UDim2.new(0.5, -90, 0, 4), UDim2.fromOffset(180, 28)) -- « Zone 4 au niveau 27 »
-- toucher la barre ouvre la liste des zones
Ui.nouveau("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, force).Activated:Connect(function()
	Ui.son("CLIC", 1)
	Fenetres.zones()
end)

local arreter = Ui.bouton(bas, "ARRÊTER", Color3.fromRGB(255, 62, 104), function()
	Ui.envoyer("arreterHaltere")
end)
arreter.Size = UDim2.fromOffset(190, 58)
arreter.TextSize = 26
arreter.LayoutOrder = 2

-- Gros bouton orange, l'œuf dépasse à gauche.
local lancer = Ui.bouton(bas, "CANON", Ui.ORANGE, function()
	Ui.envoyer("lancer")
end)
lancer.LayoutOrder = 2
Hud.lancer, Hud.arreter = lancer, arreter
local texteLancer = lancer:FindFirstChildOfClass("TextLabel") :: TextLabel
texteLancer.Position = UDim2.fromScale(0.27, 0.06)
texteLancer.Size = UDim2.fromScale(0.68, 0.76)
local oeufLancer = Ui.icone(lancer, "oeuf", 90)
oeufLancer.Size = UDim2.fromScale(1.36, 1.36)
oeufLancer.Position = UDim2.fromScale(0.11, 0.42)
oeufLancer.ZIndex = 3
Ui.nouveau("UIAspectRatioConstraint", {}, oeufLancer)

------------------------------------------------------------------------------- Objectif court

local OBJECTIFS = {
	lancer = "Lance-toi avec le canon",
	niveau = "Gagne des niveaux de force",
	achat = "Achète un haltère ou un canon",
	cerceau = "Passe dans les cerceaux",
}
local objectif = Ui.texte(hud, "", 19)
objectif.AnchorPoint = Vector2.new(0.5, 0)
objectif.Position = UDim2.new(0.5, 0, 0, 8)
objectif.Size = UDim2.new(0.5, 0, 0, 20)

----------------------------------------------------------------------------- Prochain achat

-- Bannière bleue en haut : le premier haltère ou canon qu'on peut payer, acheté d'un toucher.
local ACHATS = {
	{ icone = "force", attribut = "Haltere", genre = "haltere", liste = Progression.HALTERES, demande = "acheterHaltere", effet = function(h)
		return "+" .. Format.nombre(h.gain) .. " XP par levée"
	end },
	{ icone = "oeuf", attribut = "Canon", genre = "canon", liste = Progression.CANONS, demande = "acheterCanon", effet = function(k)
		return "Chance ×" .. Format.chance(k.chance)
	end },
}
local banniere = Ui.carte(hud, Ui.BLEU, 400, 62)
banniere.AnchorPoint = Vector2.new(0.5, 0)
banniere.Position = UDim2.new(0.5, 0, 0, 36)
banniere.Visible = false
-- l'objet proposé lui-même, en 3D comme dans la boutique
local apercu = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Size = UDim2.fromOffset(72, 72), ZIndex = 2 }, banniere)
local montre = "" -- genre et rang de l'objet dans l'aperçu
local function ligneAchat(taille: number, y: number, couleur: Color3?): TextLabel
	local t = Ui.texte(banniere, "", taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size = UDim2.fromOffset(74, y), UDim2.new(1, -210, 0, taille + 6)
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t
end
local nomAchat, effetAchat = ligneAchat(18, 6), ligneAchat(19, 31, Ui.OR)
local propose: number? = nil
local acheter = Ui.bouton(banniere, "", Ui.VERT, function()
	if propose then
		Ui.envoyer(ACHATS[propose].demande)
	end
end)
acheter.AnchorPoint = Vector2.new(1, 0.5)
acheter.Position = UDim2.new(1, -8, 0.5, 0)
acheter.Size = UDim2.fromOffset(122, 48)
acheter.TextSize = 17
acheter.ZIndex = 3

-- Les deux premiers lancers : rien que l'essentiel à l'écran, les menus arrivent ensuite (comme la référence).
function Hud.debut(): boolean
	return Ui.etat == nil or Ui.etat.lancers < 2
end

local function majAchat()
	local avant = propose
	propose = nil
	for i, a in ACHATS do
		local suivant = a.liste[(joueur:GetAttribute(a.attribut) or 1) + 1]
		if not propose and suivant and (joueur:GetAttribute("Argent") or 0) >= suivant.prix then
			propose = i
			nomAchat.Text = suivant.nom
			effetAchat.Text = a.effet(suivant)
			acheter.Text = "Acheter\n" .. Format.argent(suivant.prix)
			local rang = (joueur:GetAttribute(a.attribut) or 1) + 1
			if montre ~= a.genre .. rang then
				montre = a.genre .. rang
				apercu:ClearAllChildren()
				if not Modeles.vue(apercu, a.genre, rang) then
					Ui.icone(apercu, a.icone, 66)
				end
			end
		end
	end
	local avantVisible = banniere.Visible
	banniere.Visible = propose ~= nil and not Hud.debut()
	if banniere.Visible and (propose ~= avant or not avantVisible) then
		Ui.rebond(banniere, 0.6)
	end
end
for _, nom in { "Argent", "Haltere", "Canon" } do
	joueur:GetAttributeChangedSignal(nom):Connect(majAchat)
end
majAchat()

------------------------------------------------------------------------------------- Argent

-- En bas à gauche : force, argent, revenu. Vide au-dessus : les « +X $ » y naissent.
local HAUT_BOURSE = 34
local bourse = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.fromOffset(250, HAUT_BOURSE + 74), ZIndex = 3 }, hud)
local echelleBourse = Ui.nouveau("UIScale", {}, bourse)
local function stat(rang: number, icone: string, taille: number, couleur: Color3): (TextLabel, Frame)
	local y = ({ -4, HAUT_BOURSE, HAUT_BOURSE + 44 })[rang]
	local cadre = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(38, taille + 10) }, bourse)
	Ui.icone(cadre, icone, taille + 12)
	local t = Ui.texte(bourse, "", taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size = UDim2.fromOffset(46, y), UDim2.new(1, -46, 0, taille + 10)
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t, cadre
end
local forceTexte, forceCadre = stat(1, "force", 24, Ui.ORANGE)
local argent, liasse = stat(2, "argent", 32, VERT_ARGENT)
local revenu = stat(3, "patte", 20, Ui.OR)
-- toucher la force ouvre la liste des zones
Ui.nouveau("TextButton", { Text = "", BackgroundTransparency = 1, Position = forceCadre.Position, Size = UDim2.fromOffset(150, 36), ZIndex = 5 }, bourse).Activated:Connect(function()
	Ui.son("CLIC", 1)
	Fenetres.zones()
end)

-- « +X $ » : gros et brillant pour un vrai gain, plus discret pour le revenu de chaque seconde.
local function plus(montant: number)
	if not hud.Visible or Ui.reduit() then
		return
	end
	local grand = montant > 3 * (joueur:GetAttribute("Revenu") or 0)
	local t = Ui.texte(bourse, "+" .. Format.argent(montant), if grand then 38 else 27, if grand then Ui.OR else VERT_ARGENT)
	t.Position = UDim2.fromOffset(150, HAUT_BOURSE - (if grand then 34 else 20)) -- à droite de la force
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 30
	Ui.rebond(t, 0.3)
	Ui.rebond(liasse, 1.2)
	local duree = if grand then 1.8 else 0.95
	TweenService:Create(t, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Position = t.Position - UDim2.fromOffset(0, 6) }):Play()
	local fondu = TweenInfo.new(duree, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	TweenService:Create(t, fondu, { TextTransparency = 1 }):Play()
	TweenService:Create(t:FindFirstChildOfClass("UIStroke"), fondu, { Transparency = 1 }):Play()
	Debris:AddItem(t, duree + 0.1)
end

local avant: number? = joueur:GetAttribute("Argent")
local cumul = 0 -- gains rapprochés, montrés ensemble
local vendu = 0 -- déjà montré par les billets de la vente
joueur:GetAttributeChangedSignal("Argent"):Connect(function()
	local v = joueur:GetAttribute("Argent") or 0
	if avant and v > avant then
		if cumul == 0 then
			task.delay(0.15, function()
				local reste = cumul - vendu
				cumul, vendu = 0, 0
				if reste >= 1 then
					plus(reste)
				end
			end)
		end
		cumul += v - avant
	end
	avant = v
end)

function Hud.etat()
	majAchat()
	local dispo = Ui.etat.quotidienne
	if dispo and not pastille.Visible then
		Ui.rebond(cadeau, 0.3)
	end
	pastille.Visible = dispo
end

------------------------------------------------------------------------------------- Billets

local function centreLiasse(): UDim2
	local c = liasse.AbsolutePosition + liasse.AbsoluteSize / 2 - Ui.gui.AbsolutePosition
	return UDim2.fromOffset(c.X, c.Y)
end

-- Milieu de l'écran ; plus haut sur téléphone, où le panneau de vente monte jusque-là.
local function hauteurBillets(): number
	return if petit then 0.28 else 0.42
end

-- n billets éclatent autour du centre, puis partent un à un vers l'argent. surArrivee(i) à chacun.
local function exploser(n: number, attente: number, surArrivee: ((number) -> ())?)
	local cible = centreLiasse()
	local haut = hauteurBillets()
	for i = 1, n do
		local angle = (i + math.random() * 0.6) / n * math.pi * 2
		local rayon = math.random(70, 150)
		local p = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, haut), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, ZIndex = 32 }, Ui.gui)
		Ui.icone(p, "argent", 46)
		Ui.rebond(p, 0.2)
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(angle) * rayon * 1.35, haut, math.sin(angle) * rayon * 0.8), Rotation = math.random(-35, 35),
		}):Play()
		task.delay(attente + i * 0.07, function()
			local vol = TweenService:Create(p, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = cible, Rotation = 0 })
			vol.Completed:Once(function()
				p:Destroy()
				Ui.rebond(liasse, 1.35)
				if surArrivee then
					surArrivee(i)
				end
			end)
			vol:Play()
		end)
	end
end

-- Petite gerbe des cadeaux et des objectifs.
function Hud.pluieDePieces()
	if hud.Visible and not Ui.reduit() then
		exploser(8, 0.3)
	end
end

local BILLETS = 14 -- toujours le même nombre, quel que soit le montant
local retenu = 0 -- argent déjà reçu mais encore « en vol » : le compteur de gauche l'attend

-- « +1 620 $ » au dollar près ; abrégé à partir du million, illisible sinon.
local function exact(n: number): string
	if n >= 1e6 then
		return "+" .. Format.argent(n)
	end
	return "+" .. (string.format("%d", math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")) .. " $"
end

-- Vente : les billets s'ajoutent un à un et le compteur du milieu monte jusqu'au total exact.
function Hud.vente(data: { total: number })
	local total = data.total
	if type(total) ~= "number" or total <= 0 then
		return
	end
	vendu += total
	local t = Ui.texte(Ui.gui, "+0 $", 58, VERT_ARGENT)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, hauteurBillets())
	t.Size = UDim2.new(0.8, 0, 0, 70)
	t.ZIndex = 33
	local function finir()
		t.Text = exact(total)
		Ui.rebond(t, 1.4)
		Ui.son("CAISSE", 2, 0.55)
		Debris:AddItem(t, 1.3)
	end
	if Ui.reduit() then
		finir()
		return
	end
	retenu += total
	Ui.rebond(t, 0.3)
	local faits, reste = 0, total
	exploser(BILLETS, 0.45, function()
		faits += 1
		local part = if faits == BILLETS then reste else total / BILLETS
		reste -= part
		retenu = math.max(0, retenu - part)
		Ui.son("CLIC", 0.6, 0.35, 0.9 + faits * 0.05)
		if faits == BILLETS then
			finir()
		else
			t.Text = exact(total * faits / BILLETS)
			Ui.rebond(t, 1.12)
		end
	end)
end

--------------------------------------------------------------------------- Tailles et places

local function placer()
	local ecran = Ui.gui.AbsoluteSize
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	petit = ecran.Y < 480
	-- place gardée de chaque côté des cases : argent à gauche, bouton de saut au tactile à droite
	local marge = if petit then 170 else 270
	local case = math.clamp((ecran.X - 2 * marge) // CASES - 4, 30, 58)
	local largeur = CASES * (case + 4) - 4
	bas.Size = UDim2.fromOffset(math.max(largeur, if petit then 330 else 440), 0)
	Hud.actions.Size = UDim2.fromOffset(if petit then 330 else math.clamp(ecran.X - 440, 330, 470), 0)
	prochaine.Visible = largeur > 440 -- sinon elle couvre le niveau
	Hud.cases.Size = UDim2.fromOffset(largeur, case)
	lancer.Size = if petit then UDim2.fromOffset(170, 50) else UDim2.fromOffset(270, 78)
	lancer.TextSize = if petit then 26 else 40
	arreter.Size = if petit then UDim2.fromOffset(150, 44) else UDim2.fromOffset(190, 58)
	local cote = if petit then TAILLE_PETIT else TAILLE
	for _, b in tuiles do
		b.Size = UDim2.fromOffset(cote, cote)
	end
	-- sur téléphone, les deux colonnes montent : l'argent et le bouton de saut sont dessous
	gauche.Position = UDim2.new(0, 12, if petit then 0.36 else 0.42, 0)
	gauche.Size = UDim2.fromOffset(cote, cote * 3 + 24)
	droite.Position = UDim2.new(1, -14, if petit and tactile then 0.3 else 0.42, 0)
	droite.Size = UDim2.fromOffset(cote, cote * 2 + 26)
	echelleBourse.Scale = if petit then 0.7 else 1
	banniere.Size = UDim2.fromOffset(if petit then 340 else 400, 62)
end
Ui.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placer)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
placer()

local montre = 0
local niveauVu: number? = nil
RunService.RenderStepped:Connect(function(dt)
	-- une cinématique tient la caméra : rien à l'écran
	hud.Visible = not Ui.enChasse and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable

	bas.Visible = not Ui.gui:FindFirstChild("Annonce") -- le nom du nouvel animal prend la place du bouton CANON
	Ui.bas = bas.AbsoluteSize.Y + 8 -- monte avec le panneau de l'animal tenu ou de la vente

	local vrai = joueur:GetAttribute("Argent") or 0
	-- pendant une vente, le compteur monte billet par billet, sans jamais redescendre
	local but = if retenu > 0 then math.max(math.min(montre, vrai), vrai - retenu) else vrai
	montre += (but - montre) * math.min(1, dt * 9)
	if math.abs(but - montre) < 1 then
		montre = but
	end
	argent.Text = Format.argent(montre)
	revenu.Text = "+" .. Format.nombre(joueur:GetAttribute("Revenu") or 0) .. " $/s"
	forceTexte.Text = Format.nombre(joueur:GetAttribute("Force") or 0)

	local n = joueur:GetAttribute("Force") or 0
	local xp, besoin = joueur:GetAttribute("ForceXp") or 0, joueur:GetAttribute("ForceBesoin") or 0
	local entraine = joueur:GetAttribute("Entraine") == true
	niveau.Text = "Niveau " .. n
	local zone = joueur:GetAttribute("Zone") or 1
	prochaine.Text = if zone < Progression.NB_ZONES then ("Zone %d au niv. %s"):format(zone + 1, Format.nombre(Progression.forceZone(zone + 1))) else ""
	regler(if besoin > 0 then xp / besoin else 0, Format.nombre(math.floor(xp)) .. " / " .. Format.nombre(besoin))
	local genre = joueur:GetAttribute("ObjectifGenre")
	objectif.Text = if genre
		then ("%s : %d/%d  (+%s)"):format(OBJECTIFS[genre] or genre, joueur:GetAttribute("ObjectifFait") or 0, joueur:GetAttribute("ObjectifTotal") or 0, Format.argent(joueur:GetAttribute("ObjectifPrix") or 0))
		else ""
	local complet = not Hud.debut()
	if complet and not gauche.Visible then
		Ui.rebond(gauche)
		Ui.rebond(droite)
	end
	gauche.Visible, droite.Visible = complet, complet
	objectif.Visible = complet and not entraine -- se superposait à la pancarte de l'haltère
	arreter.Visible = entraine
	force.Visible = entraine -- comme la référence : la barre d'xp prend la place du canon
	lancer.Visible = not entraine and Ui.etat ~= nil
	local y = if entraine and not Ui.reduit() then math.abs(math.sin(os.clock() * 7)) * -7 else 0
	haltere.Position = UDim2.new(0.5, 0, 0.5, y)
	if niveauVu and n > niveauVu then
		Ui.rebond(if entraine then force else forceCadre, 1.15) -- son et gerbe : Entrainement.client
	end
	niveauVu = n
end)

return Hud
