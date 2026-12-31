--[[
	Rôle    : tutoriel, d'après la vidéo de référence (coffre, « Reference-oeuf-espace-debut-de-partie ») :
	          une phrase blanche sans cadre, une flèche sur la chose à toucher ou vers l'endroit où aller,
	          des chevrons blancs au sol, et l'écran assombri autour du bouton CANON pour les deux
	          premiers lancers. L'étape vient de l'état du serveur (Economie.etapeTuto).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-31
]]

local RunService = game:GetService("RunService")
local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)
local Decor = require(script.Parent.Decor)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)

local joueur = Ui.joueur
local BLANC = Color3.new(1, 1, 1)
local V = Vector3.new

local function poser(): GuiObject?
	-- animal en main : son bouton « Enclos 1 » ; rangé : sa case
	return Hud.actions:FindFirstChild("Poser", true) or Hud.cases:FindFirstChild("Case1")
end

local function dansZoo(nom: string): () -> BasePart?
	return function()
		local zoo = workspace:FindFirstChild("Zoo" .. (joueur:GetAttribute("Terrain") or 0))
		return zoo and zoo:FindFirstChild(nom) :: BasePart?
	end
end

-- Seulement quand on peut payer : le tutoriel ne demande jamais d'attendre.
local function achat(genre: string): () -> BasePart?
	return function()
		local zoo = workspace:FindFirstChild("Zoo" .. (joueur:GetAttribute("Terrain") or 0))
		return zoo and Decor.moinsCher(zoo, joueur:GetAttribute("Argent") or 0, genre)
	end
end

-- cible : un bouton de l'écran ou une partie du monde ; sans cible trouvée, rien ne s'affiche.
local ETAPES: { [string]: { texte: string, cible: (() -> Instance?)?, voile: boolean?, haut: boolean? } } = {
	lancer = { texte = "Touche CANON !", voile = true, cible = function()
		return Hud.lancer
	end },
	poser = { texte = "Touche ici pour poser ton animal !", cible = poser },
	barre = { texte = "Marche jusqu'à l'haltère pour devenir plus fort !", cible = dansZoo("ZoneForce") },
	force = { texte = "Deviens plus fort pour aller plus loin !", haut = true }, -- « NIVEAU SUPÉRIEUR » passe au milieu
	arreter = { texte = "Nouvelle zone débloquée ! Touche ARRÊTER", cible = function()
		return Hud.arreter
	end },
	relancer = { texte = "Lance-toi à nouveau !", voile = true, cible = function()
		return Hud.lancer
	end },
	palier = { texte = "Agrandis ton zoo !", cible = achat("palier") },
	affiche = { texte = "Améliore l'affiche : plus de visiteurs !", cible = achat("affiche") },
}

------------------------------------------------------------------------------------- Dessin

-- Le voile est dans le HUD, sous le bas de l'écran (ZIndex 5) : seul le bouton reste clair.
local voile = Ui.nouveau("Frame", { BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.fromOffset(-400, -400), Size = UDim2.new(1, 800, 1, 800), ZIndex = 4, Visible = false }, Hud.cadre)

local phrase = Ui.texte(Hud.cadre, "", 32)
phrase.AnchorPoint = Vector2.new(0.5, 0.5)
phrase.AutomaticSize = Enum.AutomaticSize.None
phrase.Size = UDim2.new(0.62, 0, 0, 44)
phrase.TextScaled = true
phrase.ZIndex = 6
phrase.Visible = false
local limite = Ui.nouveau("UITextSizeConstraint", { MaxTextSize = 32 }, phrase)

-- Flèche en blocs, pointe en bas : le noir dépasse de 3 px sous le blanc.
local fleche = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(50, 52), BackgroundTransparency = 1, ZIndex = 7, Visible = false }, Hud.cadre)
for _, b in { { 18, 0, 14, 21 }, { 0, 20, 50, 9 }, { 7, 28, 36, 9 }, { 14, 36, 22, 9 }, { 21, 44, 8, 8 } } do
	for z, bord in { 3, 0 } do
		Ui.nouveau("Frame", { BackgroundColor3 = if z == 1 then Ui.NOIR else BLANC, BorderSizePixel = 0, ZIndex = z, Position = UDim2.fromOffset(b[1] - bord, b[2] - bord), Size = UDim2.fromOffset(b[3] + 2 * bord, b[4] + 2 * bord) }, fleche)
	end
end

-- Chevrons posés au sol, qui avancent le long d'une courbe vers la cible.
local dossier = Instance.new("Folder")
dossier.Name = "FlechesTutoriel"
dossier.Parent = workspace
local chevrons = {}
for i = 1, 16 do
	local m = {}
	for k, x in { -1, 1 } do
		m[k] = {
			p = Ui.nouveau("Part", { Name = "Fleche", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(0.4, 0.15, 1.7), Color = BLANC, Material = Enum.Material.Neon, Transparency = 1 }, dossier),
			rel = CFrame.lookAlong(V(x * 0.5, 0, 0.3), V(x, 0, 1).Unit),
		}
	end
	chevrons[i] = m
end

local function tracer(b: Vector3?)
	local personnage = joueur.Character
	local r = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	local a = r and V(r.Position.X, 0.75, r.Position.Z)
	local dist = if a and b then (V(b.X, 0.75, b.Z) - a).Magnitude else 0
	local n = if dist > 6 then math.min(16, math.floor(dist / 4)) else 0
	local fin, milieu
	if n > 0 then
		fin = V(b.X, 0.75, b.Z)
		local d = (fin - a).Unit
		milieu = (a + fin) / 2 + V(-d.Z, 0, d.X) * math.min(12, dist * 0.25)
	end
	for i, m in chevrons do
		if i > n then
			m[1].p.Transparency, m[2].p.Transparency = 1, 1
			continue
		end
		local x = 0.04 + ((i - 1 + os.clock() * 1.5) % n) / n * 0.94
		local position = a:Lerp(milieu, x):Lerp(milieu:Lerp(fin, x), x)
		local tangente = (milieu - a) * (1 - x) + (fin - milieu) * x
		local cf = CFrame.lookAlong(position, tangente.Unit)
		for _, barre in m do
			barre.p.CFrame = cf * barre.rel
			barre.p.Transparency = 0.1
		end
	end
end

----------------------------------------------------------------------------------- À chaque image

local function visible(o: Instance): boolean
	local x: Instance? = o
	while x and x:IsA("GuiObject") do
		if not x.Visible then
			return false
		end
		x = x.Parent
	end
	return true
end

local montree: string? = nil

local function cacher()
	montree = nil
	voile.Visible, phrase.Visible, fleche.Visible = false, false, false
	tracer(nil)
end

RunService.RenderStepped:Connect(function()
	local nom = if Ui.etat and Hud.cadre.Visible and not Ui.ouverte() and not Ui.gui:FindFirstChild("Revelation") and not Ui.gui:FindFirstChild("Annonce")
		then Economie.etapeTuto(Ui.etat, joueur:GetAttribute("Force") or 0, joueur:GetAttribute("Entraine") == true) else nil
	local etape = nom and ETAPES[nom]
	local cible = etape and etape.cible and etape.cible()
	if not etape or (etape.cible and not cible) or (cible and cible:IsA("GuiObject") and not visible(cible)) then
		cacher()
		return
	end
	voile.Visible = etape.voile == true
	phrase.Visible = true
	phrase.Text = etape.texte
	fleche.Visible = cible ~= nil

	local ecran, coin = Ui.gui.AbsoluteSize, Ui.gui.AbsolutePosition
	local va = if Ui.reduit() then 0 else math.abs(math.sin(os.clock() * 4)) * 10
	local place = Vector2.new(ecran.X / 2, ecran.Y * (if etape.haut then 0.14 else 0.3))
	local sol: Vector3? = nil
	if cible and cible:IsA("GuiObject") then
		local x, y = cible.AbsolutePosition.X - coin.X + cible.AbsoluteSize.X / 2, cible.AbsolutePosition.Y - coin.Y
		fleche.Position, fleche.Rotation = UDim2.fromOffset(x, y - 36 - va), 0
		place = Vector2.new(ecran.X / 2, y - 100)
	elseif cible then
		sol = (cible :: BasePart).Position
		local camera = workspace.CurrentCamera
		local p, devant = camera:WorldToScreenPoint(sol + V(0, 10, 0))
		local x, y = p.X - coin.X, p.Y - coin.Y
		if devant and x > 30 and x < ecran.X - 30 and y > 60 and y < ecran.Y - 60 then
			fleche.Position, fleche.Rotation = UDim2.fromOffset(x, math.max(y - va, place.Y + 56)), 0 -- jamais sur la phrase
		else -- hors de l'écran : à côté de la phrase, du côté où tourner
			local droite = camera.CFrame:PointToObjectSpace(sol).X > 0
			local bord = phrase.TextBounds.X / 2 + 40 + va
			fleche.Position = UDim2.fromOffset(place.X + (if droite then bord else -bord), place.Y)
			fleche.Rotation = if droite then -90 else 90
		end
	end
	phrase.Position = UDim2.fromOffset(place.X, place.Y)
	tracer(sol)
	if montree ~= nom then
		montree = nom
		limite.MaxTextSize = 32 * math.max(0.62, Ui.echelle())
		Ui.rebond(phrase)
	end
end)

return {}
