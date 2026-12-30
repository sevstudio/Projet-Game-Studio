--[[
	Rôle    : HUD : boutons-icônes et argent à gauche (« +X $ » bien visibles), force (niveau et xp) en
	          bas au centre, gros bouton LANCER ! en bas à droite, ARRÊTER au-dessus de l'xp pendant
	          l'entraînement, objectif court en haut, billets de la vente au milieu de l'écran.
	          Centre de l'écran libre ; caché pendant la chasse et les cinématiques.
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
local Fenetres = require(script.Parent.Fenetres)

local Hud = {}

local joueur = Ui.joueur
local VERT_ARGENT = Color3.fromRGB(130, 255, 90)
local CASES = 10 -- cases de l'inventaire (Inventaire.luau les remplit)

-- Tout le HUD dans un seul cadre transparent : un seul réglage de visibilité.
local hud = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, Ui.gui)
Hud.cadre = hud

local function pile(parent: Instance, ecart: number, vertical: Enum.VerticalAlignment, horizontal: Enum.HorizontalAlignment)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, ecart), VerticalAlignment = vertical, HorizontalAlignment = horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

---------------------------------------------------------------------------- Boutons à gauche

local TAILLE = 62 -- ≥ 44 px

-- De haut en bas : boutons, argent, prochains achats. Centré à gauche (en haut sur téléphone).
local gauche = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0, 230, 1, -12) }, hud)
pile(gauche, 6, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left)
local rangement = gauche:FindFirstChildOfClass("UIListLayout") :: UIListLayout
local boutons = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(TAILLE * 2 + 10, TAILLE * 2 + 12), LayoutOrder = 1 }, gauche)
Ui.nouveau("UIGridLayout", { CellSize = UDim2.fromOffset(TAILLE, TAILLE), CellPadding = UDim2.fromOffset(10, 12), SortOrder = Enum.SortOrder.LayoutOrder }, boutons)

local function tuile(parent: Instance, ordre: number, icone: string, libelle: string, couleur: Color3, surClic: () -> ()): TextButton
	local b = Ui.nouveau("TextButton", { Text = "", BackgroundColor3 = couleur, BorderSizePixel = 0, LayoutOrder = ordre, Size = UDim2.fromOffset(TAILLE, TAILLE) }, parent)
	Ui.coin(b, 12)
	Ui.contour(b)
	Ui.plots(b, TAILLE, TAILLE, 15)
	local image = Ui.icone(b, icone, TAILLE - 14)
	image.Position = UDim2.fromScale(0.5, 0.42)
	local t = Ui.texte(b, libelle, 15)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.new(0.5, 0, 1, 3)
	t.Size = UDim2.new(1, 12, 0, 18)
	t.ZIndex = 20
	Ui.animer(b)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		surClic()
	end)
	return b
end

tuile(boutons, 1, "boutique", "Boutique", Ui.TURQUOISE, Fenetres.boutique)
tuile(boutons, 2, "index", "Index", Ui.VIOLET, Fenetres.index)
local cadeau = tuile(boutons, 3, "cadeau", "Cadeau", Ui.ROSE, function()
	if Ui.etat and Ui.etat.quotidienne then
		Ui.envoyer("quotidienne")
	else
		Ui.message("Cadeau déjà pris : reviens demain !")
	end
end)
tuile(boutons, 4, "oeuf", "Œufs", Ui.ORANGE, Fenetres.stand)
local patte = tuile(hud, 1, "patte", "Zoo", Ui.VERT, Fenetres.zoo)
patte.AnchorPoint = Vector2.new(1, 0)

local pastille = Ui.texte(cadeau, "!", 18)
pastille.AutomaticSize = Enum.AutomaticSize.None
pastille.Position = UDim2.new(1, -16, 0, -6)
pastille.Size = UDim2.fromOffset(22, 22)
pastille.BackgroundTransparency = 0
pastille.BackgroundColor3 = Ui.ROUGE
pastille.ZIndex = 21
pastille.Visible = false
Ui.coin(pastille, 11)
Ui.contour(pastille, 2)

------------------------------------------------------------------------------- Bas de l'écran

-- De haut en bas : ARRÊTER ou animal tenu (Inventaire), force, cases. Largeur : celle des cases.
local bas = Ui.nouveau("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), AutomaticSize = Enum.AutomaticSize.Y }, hud)
pile(bas, 7, Enum.VerticalAlignment.Bottom, Enum.HorizontalAlignment.Center)
-- actions sur l'animal tenu et vente (Inventaire), entre la colonne de gauche et LANCER !
Hud.actions = Ui.nouveau("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, bas)
Hud.cases = Ui.nouveau("Frame", { BackgroundTransparency = 1, LayoutOrder = 3 }, bas)

local force = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2 }, bas)
local fond, regler = Ui.barre(force, Ui.BLEU, 24)
fond.Position = UDim2.fromOffset(20, 3)
fond.Size = UDim2.new(1, -20, 0, 24)
local xpTexte = fond:FindFirstChildOfClass("TextLabel") :: TextLabel
xpTexte.TextXAlignment = Enum.TextXAlignment.Right
xpTexte.Size = UDim2.new(1, -10, 1, 0)
local medaillon = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = Ui.TURQUOISE, BorderSizePixel = 0, ZIndex = 3 }, force)
Ui.coin(medaillon, 21)
Ui.contour(medaillon)
local haltere = Ui.icone(medaillon, "force", 32)
local function surBarre(taille: number, couleur: Color3?, position: UDim2, dimension: UDim2): TextLabel
	local t = Ui.texte(force, "", taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size, t.ZIndex = position, dimension, 4
	return t
end
local niveau = surBarre(17, nil, UDim2.fromOffset(50, 3), UDim2.new(0.5, -50, 0, 24))
niveau.TextXAlignment = Enum.TextXAlignment.Left
local prochaine = surBarre(15, Ui.OR, UDim2.new(0.5, -90, 0, 3), UDim2.fromOffset(180, 24)) -- « Zone 4 au niveau 27 »
-- toucher la barre ouvre la liste des zones
Ui.nouveau("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, force).Activated:Connect(function()
	Ui.son("CLIC", 1)
	Fenetres.zones()
end)

local arreter = Ui.bouton(bas, "ARRÊTER", Ui.ROUGE, function()
	Ui.envoyer("arreterHaltere")
end)
arreter.Size = UDim2.fromOffset(160, 50)
arreter.TextSize = 24
arreter.LayoutOrder = 1

local lancer = Ui.bouton(hud, "LANCER !", Ui.ORANGE, function()
	Ui.envoyer("lancer")
end)
lancer.AnchorPoint = Vector2.new(1, 1)

------------------------------------------------------------------------------- Objectif court

local OBJECTIFS = {
	lancer = "Lance-toi avec le canon",
	niveau = "Gagne des niveaux de force",
	achat = "Achète un haltère ou un canon",
	cerceau = "Passe dans les cerceaux",
}
local objectif = Ui.texte(hud, "", 16, Ui.OR)
objectif.AnchorPoint = Vector2.new(0.5, 0)
objectif.Position = UDim2.new(0.5, 0, 0, 8)
objectif.Size = UDim2.new(0.5, 0, 0, 20)

----------------------------------------------------------------------------- Prochains achats

-- Carte « suivant » : grise tant que l'argent manque, verte dès qu'on peut acheter d'un toucher.
local suivants = {}
local achats = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(168, 98), LayoutOrder = 3 }, gauche)
pile(achats, 6, Enum.VerticalAlignment.Top, Enum.HorizontalAlignment.Left)
local petit = false -- écran de téléphone : seules les cartes achetables s'affichent
local function carteSuivant(rang: number, icone: string, attribut: string, liste, demande: string)
	local b = Ui.nouveau("TextButton", { Text = "", BorderSizePixel = 0, BackgroundColor3 = Ui.CASE, LayoutOrder = rang, Size = UDim2.fromOffset(168, 46) }, achats)
	Ui.coin(b)
	Ui.contour(b)
	Ui.icone(b, icone, 34).Position = UDim2.new(0, 22, 0.5, 0)
	local function ligne(taille: number, y: number, couleur: Color3?): TextLabel
		local t = Ui.texte(b, "", taille, couleur)
		t.AutomaticSize = Enum.AutomaticSize.None
		t.Position = UDim2.fromOffset(44, y)
		t.Size = UDim2.new(1, -48, 0, taille + 4)
		t.TextScaled = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		return t
	end
	Ui.animer(b)
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		Ui.envoyer(demande)
	end)
	table.insert(suivants, { b = b, nom = ligne(15, 3), prix = ligne(17, 22), attribut = attribut, liste = liste, assez = false })
end
carteSuivant(1, "force", "Haltere", Progression.HALTERES, "acheterHaltere")
carteSuivant(2, "oeuf", "Canon", Progression.CANONS, "acheterCanon")

local function majSuivants()
	for _, s in suivants do
		local suivant = s.liste[(joueur:GetAttribute(s.attribut) or 1) + 1]
		local assez = suivant ~= nil and (joueur:GetAttribute("Argent") or 0) >= suivant.prix
		s.b.Visible = suivant ~= nil and (assez or not petit)
		if suivant then
			s.nom.Text = suivant.nom
			s.prix.Text = Format.argent(suivant.prix)
			s.b.BackgroundColor3 = if assez then Ui.VERT else Ui.CASE
			if assez and not s.assez then
				Ui.rebond(s.b, 1.25)
			end
		end
		s.assez = assez
	end
end
for _, nom in { "Argent", "Haltere", "Canon" } do
	joueur:GetAttributeChangedSignal(nom):Connect(majSuivants)
end

------------------------------------------------------------------------------------- Argent

local HAUT_BOURSE = 26 -- vide au-dessus du montant : les « +X $ » y naissent
local bourse = Ui.nouveau("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HAUT_BOURSE + 54), LayoutOrder = 2, ZIndex = 3 }, gauche)
local liasse = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HAUT_BOURSE), Size = UDim2.fromOffset(48, 48) }, bourse)
Ui.icone(liasse, "argent", 46)
local argent = Ui.texte(bourse, "0 $", 32, VERT_ARGENT)
argent.AutomaticSize = Enum.AutomaticSize.None
argent.Position = UDim2.fromOffset(56, HAUT_BOURSE - 2)
argent.Size = UDim2.new(1, -56, 0, 34)
argent.TextXAlignment = Enum.TextXAlignment.Left
local revenu = Ui.texte(bourse, "", 16)
revenu.Position = UDim2.fromOffset(56, HAUT_BOURSE + 31)
revenu.Size = UDim2.new(1, -56, 0, 18)
revenu.TextXAlignment = Enum.TextXAlignment.Left

-- « +X $ » : gros et brillant pour un vrai gain, plus discret pour le revenu de chaque seconde.
local function plus(montant: number)
	if not hud.Visible or Ui.reduit() then
		return
	end
	local grand = montant > 3 * (joueur:GetAttribute("Revenu") or 0)
	local t = Ui.texte(bourse, "+" .. Format.argent(montant), if grand then 38 else 27, if grand then Ui.OR else VERT_ARGENT)
	t.Position = UDim2.fromOffset(56, HAUT_BOURSE - (if grand then 38 else 28))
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
	if not Ui.reduit() then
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
		Ui.son("REUSSITE", 2, 0.45)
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
	-- place gardée de chaque côté des cases : bouton de saut au tactile, LANCER ! sinon
	local marge = if not tactile then 226 elseif petit then 100 else 184
	local case = math.clamp((ecran.X - 2 * marge) // CASES - 4, 30, 58)
	local largeur = CASES * (case + 4) - 4
	bas.Size = UDim2.fromOffset(math.max(largeur, 400), 0)
	Hud.actions.Size = UDim2.fromOffset(if petit then 330 else math.clamp(ecran.X - 440, 330, 470), 0)
	prochaine.Visible = largeur > 440 -- sinon elle couvre le niveau
	Hud.cases.Size = UDim2.fromOffset(largeur, case)
	-- au tactile, au-dessus du bouton de saut
	lancer.Position = UDim2.new(1, -10, 1, if not tactile then -10 elseif petit then -98 else -216)
	lancer.Size = if petit then UDim2.fromOffset(156, 58) else UDim2.fromOffset(200, 76)
	lancer.TextSize = if petit then 26 else 34
	rangement.VerticalAlignment = if petit then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center
	rangement.Padding = UDim.new(0, if petit then 0 else 10)
	-- téléphone : pas la place à gauche, les achats possibles vont à côté du bouton Zoo
	achats.Parent = if petit then hud else gauche
	achats.AnchorPoint = Vector2.new(if petit then 1 else 0, 0)
	achats.Position = UDim2.new(1, -TAILLE - 22, 0, 34)
	patte.Position = if petit then UDim2.new(1, -10, 0, 6) else UDim2.new(1, -10, 0.42, -TAILLE / 2)
	majSuivants()
end
Ui.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placer)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
placer()

local montre = 0
local niveauVu: number? = nil
RunService.RenderStepped:Connect(function(dt)
	-- une cinématique tient la caméra : rien à l'écran
	hud.Visible = not Ui.enChasse and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable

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
	objectif.Visible = not entraine -- se superposait à la pancarte de l'haltère
	arreter.Visible = entraine
	lancer.Visible = not entraine and Ui.etat ~= nil and Ui.etat.premierOeuf
	local y = if entraine and not Ui.reduit() then math.abs(math.sin(os.clock() * 7)) * -7 else 0
	haltere.Position = UDim2.new(0.5, 0, 0.5, y)
	if niveauVu and n > niveauVu then
		Ui.rebond(force, 1.15) -- son et gerbe : Entrainement.client
	end
	niveauVu = n
end)

return Hud
