--[[
	Rôle    : le tir et le vol. Le joueur sort du canon en boule, roule sur lui-même, puis se déploie d'un
	          coup et survole la piste (shared/Piste) : à chaque zone franchie, son nom, son emoji et sa
	          couleur, et ce qu'il y gagne. Il se déplace à gauche et à droite (clavier, manette, doigt)
	          pour passer dans les cerceaux. Le serveur ne juge que l'instant et l'écart latéral (même
	          formule, Economie.glisser) ; l'avancée et la hauteur ne sont que de la mise en scène.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Piste = require(Shared.Piste)
local Progression = require(Shared.Progression)
local Ui = require(script.Parent.Ui)
local Scene = require(script.Parent.Scene)
local Canon = require(script.Parent.Canon)
local Nid = require(script.Parent.Nid)
local Poses = require(script.Parent.Poses)

local Vol = {}

local rgb, rad, angles, V = Color3.fromRGB, math.rad, CFrame.Angles, Vector3.new
local lisse, part = Scene.lisse, Scene.part
local BLANC, NOIR, OR = Color3.new(1, 1, 1), Color3.new(), rgb(255, 214, 60)

local OUVERTURE = 1.5 -- secondes en boule après le tir, au plus
local ENVOI = 1 / 15 -- au plus un ordre « diriger » tous les 1/15 s

local function fois(n: number): string
	return if n < 100 then (string.format("%.2f", n):gsub("%.", ",")) else Format.nombre(n)
end

-- Couleur d'un cerceau selon son bonus : vert, bleu, puis or pour le plus gros.
local function teinteCerceau(bonus: number, max: number): Color3
	return if bonus >= max - 1e-6 then OR elseif bonus > max * 0.5 then rgb(70, 190, 255) else rgb(96, 255, 110)
end

------------------------------------------------------------------------ Affichage du vol

local function etiquette(parent: Instance, texte: string, taille: number, couleur: Color3, position: UDim2, dim: UDim2): TextLabel
	local t = Ui.texte(parent, texte, taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size = position, dim
	t.TextScaled = true
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = taille }, t)
	return t
end

-- Fond sombre à contour, comme les cartes du jeu.
local function panneau(parent: Instance, position: UDim2, ancre: Vector2, taille: UDim2, couleur: Color3, rayon: number): Frame
	local f = Ui.nouveau("Frame", { AnchorPoint = ancre, Position = position, Size = taille, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = 7 }, parent)
	Ui.coin(f, rayon)
	Ui.contour(f, 3)
	return f
end

local GRIS = rgb(74, 78, 94)

-- En haut : la zone survolée et une case par zone jusqu'à l'arrivée. À droite : la chance et les gains.
-- Au centre : la ligne d'altitude.
local function tableauDeBord(s, data)
	local n = data.zone
	local haut = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.05, 6), Size = UDim2.new(0.5, 0, 0, 92), BackgroundTransparency = 1, ZIndex = 7 }, s.gui)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(470, 92), MinSize = Vector2.new(270, 92) }, haut)
	local pastille = panneau(haut, UDim2.new(0.5, 0, 0, 29), Vector2.new(0.5, 0.5), UDim2.new(0.86, 0, 0, 56), GRIS, 18)
	local rang = etiquette(pastille, "", 15, BLANC, UDim2.fromOffset(0, 3), UDim2.new(1, 0, 0, 16))
	local nom = etiquette(pastille, "", 34, BLANC, UDim2.new(0, 10, 0, 17), UDim2.new(1, -20, 0, 36))
	local piste = panneau(haut, UDim2.new(0.5, 0, 0, 66), Vector2.new(0.5, 0), UDim2.new(1, 0, 0, 14), rgb(28, 30, 44), 7)
	local cases = {}
	for i = 1, n do
		cases[i] = Ui.nouveau("Frame", { Position = UDim2.new((i - 1) / n, if n <= 30 then 1 else 0, 0, 2), Size = UDim2.new(1 / n, if n <= 30 then -2 else 0, 1, -4), BackgroundColor3 = GRIS, BorderSizePixel = 0 }, piste)
	end

	local carte = panneau(s.gui, UDim2.new(0.98, 0, 0.36, 0), Vector2.new(1, 0.5), UDim2.fromOffset(148, 122), rgb(30, 32, 46), 16)
	etiquette(carte, "🍀 CHANCE", 15, rgb(150, 255, 140), UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 17))
	local chance = etiquette(carte, "×" .. fois(Economie.chanceLancer(data.canon, data.valeur, 0, 1)), 30, OR, UDim2.fromOffset(6, 23), UDim2.new(1, -12, 0, 32))
	etiquette(carte, "💰 GAINS", 15, rgb(150, 230, 255), UDim2.fromOffset(6, 58), UDim2.new(1, -12, 0, 17))
	local gains = etiquette(carte, "×1", 22, BLANC, UDim2.fromOffset(6, 74), UDim2.new(1, -12, 0, 24))
	local points = {}
	for i in data.cerceaux do
		local p = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - (#data.cerceaux + 1) / 2) * 24, 1, -13), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = GRIS, BorderSizePixel = 0, ZIndex = 2 }, carte)
		Ui.coin(p, 8)
		Ui.contour(p, 2.5)
		points[i] = p
	end

	local ligne = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0.62, 0, 0, 3), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 2, Visible = false }, s.gui)
	-- effacée au centre : elle ne barre pas le personnage
	Ui.nouveau("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.34, 0.3), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(0.66, 0.3), NumberSequenceKeypoint.new(1, 0.1) }) }, ligne)
	local altitude = etiquette(ligne, "0 m", 26, BLANC, UDim2.new(0, 6, 0, -34), UDim2.fromOffset(120, 30))
	altitude.TextXAlignment = Enum.TextXAlignment.Left

	local premiere = Progression.zone(1)
	rang.Text, nom.Text = "PROCHAINE ZONE", premiere.emoji .. " " .. premiere.nom:upper()
	return { pastille = pastille, rang = rang, nom = nom, cases = cases, chance = chance, gains = gains, points = points, ligne = ligne, altitude = altitude }
end

-- Gain de la zone franchie : jaillit à côté du personnage et s'envole.
local function gain(s, texte: string, couleur: Color3, cote: number)
	local depart = UDim2.fromScale(0.5 + cote * 0.17, 0.5)
	local t = Scene.gros(s, texte, 34, couleur, depart)
	t.Size = UDim2.new(0.24, 0, 0, 40)
	Ui.rebond(t, 0.4)
	TweenService:Create(t, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = depart - UDim2.fromScale(-cote * 0.03, 0.2) }):Play()
	local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.5) -- on a le temps de lire
	TweenService:Create(t:FindFirstChildOfClass("UIStroke"), info, { Transparency = 1 }):Play()
	local tw = TweenService:Create(t, info, { TextTransparency = 1 })
	tw.Completed:Once(function()
		t:Destroy()
	end)
	tw:Play()
end

------------------------------------------------------------------------ Commandes

-- Rend une fonction `viser(x actuel)` : position latérale voulue, de -1 à 1.
local function commandes(s, actif: () -> boolean): (number) -> number
	local contexte = Ui.nouveau("InputContext", { Name = "Vol", Priority = 3000, Sink = true }, s.gui)
	local action = Ui.nouveau("InputAction", { Name = "Diriger", Type = Enum.InputActionType.Direction2D }, contexte)
	local K = Enum.KeyCode
	Ui.nouveau("InputBinding", { Left = K.A, Right = K.D }, action)
	Ui.nouveau("InputBinding", { Left = K.Left, Right = K.Right }, action)
	Ui.nouveau("InputBinding", { Left = K.DPadLeft, Right = K.DPadRight }, action)
	Ui.nouveau("InputBinding", { KeyCode = K.Thumbstick1 }, action)

	-- doigt ou souris tenue : le personnage va là où l'on montre
	local zone = Ui.nouveau("TextButton", { Name = "Diriger", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, s.gui)
	local tenu: InputObject? = nil
	zone.InputBegan:Connect(function(entree)
		if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
			tenu = entree
		end
	end)
	table.insert(s.connexions, UserInputService.InputEnded:Connect(function(entree)
		if entree == tenu or (tenu and entree.UserInputType == Enum.UserInputType.MouseButton1) then
			tenu = nil
		end
	end))

	local fleches = {}
	for i, x in { 0.03, 0.97 } do
		local f = Ui.texte(s.gui, if i == 1 then "◀" else "▶", 64)
		f.AutomaticSize = Enum.AutomaticSize.None
		f.AnchorPoint = Vector2.new(i - 1, 0.5)
		f.Position = UDim2.fromScale(x, 0.62)
		f.Size = UDim2.fromOffset(90, 90)
		f.TextTransparency = 0.35
		fleches[i] = f
	end

	return function(x: number): number
		local vise = x
		if actif() then
			local axe = action:GetState()
			if tenu then
				local souris = tenu.UserInputType == Enum.UserInputType.MouseButton1
				local px = if souris then UserInputService:GetMouseLocation().X else tenu.Position.X
				-- le bord du couloir est aux deux tiers du demi-écran : inutile d'aller au coin
				vise = math.clamp((px / s.gui.AbsoluteSize.X - 0.5) / 0.33, -1, 1)
			elseif math.abs(axe.X) > 0.15 then
				-- manette : dose l'écart ; touche : va jusqu'au bord tant qu'elle est tenue
				vise = if math.abs(axe.X) > 0.95 then math.sign(axe.X) else math.clamp(x + axe.X * 0.35, -1, 1)
			end
		end
		for i, f in fleches do
			f.TextTransparency = if (vise - x) * (i * 2 - 3) > 0.02 then 0 else 0.45
		end
		return vise
	end
end

------------------------------------------------------------------------ Les cerceaux

-- Construits au centre du monde : Vol.demarrer les place devant le joueur à chaque image.
local function construireCerceaux(s, data)
	local liste, max = {}, 0
	for _, c in data.cerceaux do
		max = math.max(max, c.bonus)
	end
	for i, c in data.cerceaux do
		local couleur = teinteCerceau(c.bonus, max)
		local rayon = data.rayon + 1.2 -- le bord intérieur correspond à la limite du serveur
		local cubes = Scene.cercle(s, CFrame.identity, rayon, 18, 1.3, couleur)
		for k = 1, 18, 3 do -- plots blancs : on voit l'anneau tourner
			cubes[k].Color = BLANC
		end
		local coeur = Scene.bloc(s, V(rayon * 1.72, rayon * 1.72, 0.2), CFrame.identity, couleur, 0.86, true)
		local gui = Ui.nouveau("BillboardGui", { Size = UDim2.fromScale(9, 4), LightInfluence = 0, MaxDistance = 900 }, coeur)
		local t = Ui.nouveau("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.MontserratBlack, TextScaled = true, Text = "+" .. math.floor(c.bonus * 100 + 0.5) .. " %", TextColor3 = BLANC }, gui)
		Ui.nouveau("UIStroke", { Thickness = 3, Color = NOIR }, t)
		local bases = {}
		for k, p in cubes do
			bases[k] = p.CFrame
		end
		liste[i] = { t = c.t, x = c.x, bonus = c.bonus, centre = Vector3.zero, cubes = cubes, bases = bases, coeur = coeur, couleur = couleur }
	end
	return liste
end

------------------------------------------------------------------------ La trajectoire

local MONTEE = 150 -- studs pour monter, autant pour redescendre
local HAUTEUR = 68 -- on passe sous les arches des zones (ouverture 92 × 96)

-- Distance parcourue (studs) à l'instant t : part vite, vitesse constante, ralentit pour se poser.
-- Rend aussi la vitesse de croisière.
local function avancee(distance: number, duree: number): ((number) -> number, number)
	local v0, v1 = math.min(190, 1.5 * distance / duree), math.min(150, 1.3 * distance / duree)
	local ta, tb = math.min(1.2, 0.2 * duree), math.min(1.5, 0.25 * duree)
	local vc = (distance - v0 * ta / 2 - v1 * tb / 2) / (duree - ta / 2 - tb / 2)
	return function(t: number): number
		if t < ta then
			return v0 * t + (vc - v0) * t * t / (2 * ta)
		elseif t < duree - tb then
			return (v0 + vc) * ta / 2 + vc * (t - ta)
		end
		local reste = duree - t
		return distance - v1 * reste - (vc - v1) * reste * reste / (2 * tb)
	end, vc
end

-- Position à l'instant t, x = écart latéral (-1 à 1). Exporté pour l'essai (Verifier).
function Vol.trajectoire(depart: Vector3, arrivee: Vector3, duree: number, largeur: number): ((number, number) -> Vector3, number)
	local distance = depart.Z - arrivee.Z
	local parcouru, croisiere = avancee(distance, duree)
	local montee = math.min(MONTEE, distance / 2)
	local hauteur = HAUTEUR * montee / MONTEE
	local function monte(q: number): number
		return 1 - (1 - math.min(q / montee, 1)) ^ 2
	end
	return function(t: number, x: number): Vector3
		local d = math.clamp(parcouru(math.clamp(t, 0, duree)), 0, distance)
		return V(
			-- chaque canon a son départ ; la piste est au milieu
			depart.X + (arrivee.X - depart.X) * lisse(d / math.min(350, distance)) + x * largeur,
			depart.Y + (arrivee.Y - depart.Y) * d / distance + hauteur * math.min(monte(d), monte(distance - d)),
			depart.Z - d
		)
	end, croisiere
end

------------------------------------------------------------------------ Le vol

local enVol: any = nil -- { s, bord, cerceaux, bonus } tant que le vol dure
local CENTRE_BOULE = CFrame.new(0, 0.2, 0.6) -- de la racine au milieu du corps en boule : il tourne autour

-- data : événement « vol » (CONTRAT.md)
function Vol.demarrer(data)
	local r, h = Scene.personnage()
	if not r or not h then
		return
	end
	local avant = Scene.actuelle()
	local canon = avant and avant.canon
	local arme = avant and avant.arme
	local attente = math.max(0, data.debut - workspace:GetServerTimeNow())
	local calme = Ui.reduit()

	-- jusqu'au coup de feu, la scène du canon continue (Canon.viser)
	task.wait(attente)
	r, h = Scene.personnage()
	if not r or not h or (avant and Scene.actuelle() ~= avant) then
		return -- mort ou chasse terminée pendant la mèche
	end

	local s = Scene.ouvrir("vol", data.duree + 6, 10)
	s.canon = canon
	local pantin = Scene.pantin(s)
	local sens = ((data.arrivee - data.depart) * V(1, 0, 1)).Unit
	local droite = sens:Cross(Vector3.yAxis)
	local bouche = if canon then canon.bouche() else CFrame.lookAlong(data.depart, sens)
	local depart = bouche.Position

	-- il part du fond du tube : on le voit sortir
	local position, croisiere = Vol.trajectoire(depart - bouche.LookVector * 3.5, data.arrivee, data.duree, data.largeur)
	local ouverture = OUVERTURE
	local premier = data.cerceaux[1]
	if premier then
		ouverture = math.min(ouverture, premier.t - 0.45)
	end

	Scene.decor("suivre", data.zone) -- la zone d'arrivée se détaille pendant le vol
	Nid.installer(s, data.zone)
	Scene.barres(s, 0.05, true)
	local halo = Scene.vignette(s, 0.55, BLANC)
	for _, f in halo do
		f.BackgroundTransparency = 1
	end
	local bord = tableauDeBord(s, data)
	local lignes = Scene.lignesDeVitesse(s)
	local cerceaux = construireCerceaux(s, data)
	local approche = math.clamp(croisiere, 90, 230) -- un cerceau arrive toujours à une vitesse lisible
	local ouvert = false
	local viser = commandes(s, function()
		return ouvert
	end)
	enVol = { s = s, bord = bord, cerceaux = cerceaux, bonus = 0 }
	local vol = enVol

	-- traînées : une au centre pour la boule, deux aux mains une fois ouvert ; elles finissent avant la caméra
	local function trainee(partie: BasePart, dy: number, couleurs: ColorSequence, duree: number): Trail
		local a0 = Ui.nouveau("Attachment", { Position = V(0, dy, 0) }, partie)
		local a1 = Ui.nouveau("Attachment", { Position = V(0, -dy, 0) }, partie)
		local t = Ui.nouveau("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = duree, LightEmission = 0.7, FaceCamera = true, MaxLength = 11, Color = couleurs, Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0.1) }, partie)
		table.insert(s.connexions, { Disconnect = function()
			a0:Destroy()
			a1:Destroy()
			t:Destroy()
		end })
		return t
	end
	local caractere = r.Parent :: Model
	local feu = trainee(r, 1.5, ColorSequence.new(rgb(255, 226, 90), rgb(255, 92, 60)), 0.5)
	local mains = {}
	for _, nom in { "RightHand", "LeftHand", "Right Arm", "Left Arm" } do
		local p = caractere:FindFirstChild(nom)
		if p and p:IsA("BasePart") then
			local t = trainee(p, 0.22, ColorSequence.new(BLANC, rgb(140, 220, 255)), 0.7)
			t.Enabled = false
			table.insert(mains, t)
		end
	end

	-- BOUM
	pantin.mettre("boule", 40)
	local puissance = if arme then arme.valeur / 20 else 1
	Ui.son("TONNERRE", 2.5, 0.7)
	Ui.son("VENT", data.duree, 0.35)
	if not calme then
		Scene.secouer(s, 1.1 + 0.7 * puissance)
		local d = bouche.LookVector
		Scene.gerbe(s, depart, d, 18, 24, 0.5, 1.4, { rgb(255, 190, 50), rgb(255, 120, 40), BLANC }, 0.55, true)
		Scene.gerbe(s, depart, d, 26, 15, 0.9, 1.5, { rgb(236, 236, 244), rgb(206, 206, 220) }, 0.9)
		Scene.eclater(Scene.cercle(s, CFrame.lookAlong(depart + d * 2, d), 3, 16, 0.8, BLANC), depart + d * 2, 5, 0.55)
		if canon then
			Scene.couronne(s, canon.socle * V(0, 1, 0), 16, 17, V(1.6, 1, 1.6), rgb(224, 214, 196), 2, 0.9)
		end
	end

	Scene.cri(s, "BONNE CHANCE !", 46, rgb(140, 255, 90), UDim2.fromScale(0.5, 0.36), 0.8)

	local camera0 = workspace.CurrentCamera.CFrame
	local debout, sol = Scene.debout(r, h), data.arrivee
	local x, vitesse, envoye, dernierEnvoi = 0, 0, 0, 0
	local prochain, serie = 1, 0
	local xCamera, posee = 0, false
	local bulleConseil = nil

	-- une zone de plus : bandeau, case, halo et traînées à sa couleur, gains qui s'envolent
	local zone, dernierGain, chanceDite, coteGain = 0, 0, Economie.chanceLancer(data.canon, data.valeur, 0, 1), 1
	local function franchir(i: number)
		for k = zone + 1, i do
			bord.cases[k].BackgroundColor3 = Progression.zone(k).couleur
		end
		local premiereZone = zone == 0
		zone = i
		local z = Progression.zone(i)
		bord.pastille.BackgroundColor3 = z.couleur
		bord.rang.Text = ("ZONE %d / %d"):format(i, data.zone)
		bord.nom.Text = z.emoji .. " " .. z.nom:upper()
		bord.gains.Text = "×" .. Format.nombre(Progression.multZone(i))
		for _, trait in mains do
			trait.Color = ColorSequence.new(z.couleur:Lerp(BLANC, 0.35), z.couleur)
		end
		for _, f in halo do
			f.BackgroundColor3 = z.couleur
		end
		if os.clock() - dernierGain < 0.34 then
			return -- loin sur la piste, trois zones par seconde : les effets se regroupent
		end
		dernierGain = os.clock()
		if calme then
			return
		end
		Ui.rebond(bord.pastille, 1.35)
		Ui.son("CLIC", 1, 0.45, 0.8 + 0.7 * i / data.zone)
		s.elan = math.max(s.elan or 0, 0.6)
		for _, f in halo do
			f.BackgroundTransparency = 0
			TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 0.7 }):Play()
		end
		if premiereZone then
			return
		end
		local chance = Economie.chanceLancer(data.canon, data.valeur, vol.bonus, i)
		coteGain = -coteGain
		gain(s, ("🍀 +%d %%"):format(math.floor((chance / chanceDite - 1) * 100 + 0.5)), z.couleur:Lerp(BLANC, 0.25), coteGain)
		gain(s, "💰 ×" .. Format.nombre(Progression.multZone(i)), OR, -coteGain)
		chanceDite = chance
	end

	local departCorps = r.CFrame.Rotation
	local avantY = depart.Y
	Scene.animer(s, 0, function(temps, dt)
		local t = workspace:GetServerTimeNow() - data.debut

		-- déplacement latéral : prédiction identique au serveur
		local vise = viser(x)
		if ouvert and t < data.duree and math.abs(vise - envoye) > 0.01 and os.clock() - dernierEnvoi >= ENVOI then
			envoye, dernierEnvoi = vise, os.clock()
			Ui.envoyer("diriger", vise)
		end
		local avantX = x
		x = Economie.glisser(x, vise, dt)
		vitesse += ((x - avantX) / math.max(dt, 1e-3) - vitesse) * (1 - math.exp(-10 * dt))
		-- après le dernier cerceau, l'aire l'aspire vers l'axe : elle est au centre
		local xVu = x * (1 - lisse(part(t, data.duree - 1.1, data.duree - 0.05)))
		local ici = position(t, xVu)
		if canon and t < 0.8 then -- recul du canon
			canon.regler(canon.inclinaison, if calme then 0 else 1.7 * math.exp(-7 * t) * math.cos(t * 16), 1 + 0.12 * math.exp(-9 * t))
		end
		local rang = math.min(Piste.zoneA(ici.Z), data.zone)
		if rang > zone then
			franchir(rang)
		end

		-- cerceaux : tournent, le prochain bat, et jugement local immédiat (le serveur compte)
		for i, c in cerceaux do
			if c.fini then
				continue
			end
			local bat = if i == prochain and not calme then 1 + 0.07 * math.sin(temps * 11) else 1
			local tour = angles(0, 0, if calme then 0 else temps * 1.4)
			local loin = (c.t - t) * approche
			c.centre = position(c.t, c.x) * V(1, 1, 0) + V(0, 0, ici.Z - loin)
			local repere = CFrame.new(c.centre)
			c.coeur.CFrame = repere
			for k, p in c.cubes do
				local b = c.bases[k]
				p.CFrame = repere * tour * (b.Rotation + b.Position * bat)
			end
			if t >= c.t then
				c.fini = true
				prochain = i + 1
				c.coeur:Destroy()
				if math.abs(x - c.x) * data.largeur <= data.rayon then
					serie += 1
					Scene.eclater(c.cubes, c.centre, 1.4, 0.5)
					if not calme then
						Scene.gerbe(s, ici + sens * 14, sens, 12, 26, 0.9, 1.1, { c.couleur, BLANC }, 0.6, true)
						Scene.secouer(s, 0.3)
						s.elan = 1
					end
					bord.points[i].BackgroundColor3 = c.couleur
					Ui.rebond(bord.points[i], 2)
					Ui.son("ACCORD", 1, 0.55, 0.9 + 0.12 * serie) -- la note monte à chaque cerceau de suite
				else
					serie = 0
					for _, p in c.cubes do
						p.Color = rgb(120, 124, 140)
					end
					Scene.eclater(c.cubes, c.centre, 0.15, 0.4)
				end
			end
		end

		-- le corps
		local cf
		if t < ouverture then
			local tours = 2 * math.pi * 3 * t * (1.25 - 0.25 * t / ouverture)
			local rot = departCorps:Lerp(CFrame.lookAlong(Vector3.zero, sens), lisse(t / 0.12))
			cf = CFrame.new(ici) * rot * (if calme then CFrame.identity else angles(-tours, 0, 0)) * CENTRE_BOULE
		else
			if not ouvert then -- PAF : bras et jambes écartés
				ouvert = true
				pantin.mettre("etoile", 30)
				for _, m in mains do
					m.Enabled = true
				end
				Ui.son("PORTE_CLAQUE", 1, 0.3, 1.7)
				if not calme then
					Scene.secouer(s, 0.45)
					s.elan = 1
					Scene.eclater(Scene.cercle(s, CFrame.lookAlong(ici, sens), 3, 14, 0.6, BLANC), ici, 2.6, 0.45)
				end
				if #cerceaux > 0 then
					bulleConseil = Scene.gros(s, if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Glisse le doigt : vise les cerceaux !"
						elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Stick gauche : vise les cerceaux !"
						else ("%s / %s : vise les cerceaux !"):format(UserInputService:GetStringForKeyCode(Enum.KeyCode.A), UserInputService:GetStringForKeyCode(Enum.KeyCode.D)), 30, BLANC, UDim2.fromScale(0.5, 0.84))
					Ui.rebond(bulleConseil, 0.4)
				end
			end
			local depuis = t - ouverture
			if t > data.duree - 0.55 then
				pantin.mettre("reception", 10)
			elseif depuis > 0.55 then
				pantin.mettre("plane", 7)
			end
			if bulleConseil and (depuis > 2.6 or t > data.duree - 0.6) then
				bulleConseil:Destroy()
				bulleConseil = nil
			end
			-- en X, redressé face au vent ; puis il se couche ; et se remet debout pour toucher le sol
			local couche = rad(18 + 40 * lisse((depuis - 0.35) / 0.5)) * (1 - lisse(part(t, data.duree - 0.6, data.duree - 0.05)))
			local vague = if calme then 0 else math.sin(temps * 5.5) * 0.05
			cf = CFrame.lookAlong(ici, sens) * angles(0, -vitesse * 0.12, 0) * angles(-couche + vague, 0, 0) * angles(0, 0, -vitesse * 0.36)
		end

		if t >= data.duree then -- le sol
			if not posee then
				posee = true
				enVol = nil
				Scene.dalles(data.zone)
				sol = Scene.sol(data.arrivee)
				Vol.impact(s, sol, pantin)
				bord.ligne.Visible = false
			end
			ici = sol + V(0, debout - Poses.HEROS_BAS * lisse((t - data.duree) * 10), 0)
			cf = CFrame.lookAlong(ici, sens)
		end
		pantin.placer(cf)

		-- écran
		local avance = math.clamp((Piste.DEBUT_Z - ici.Z) / Piste.LONGUEUR, 0, data.zone - 1) -- en zones, à virgule
		local bas = math.floor(avance) + 1
		local c0 = Economie.chanceLancer(data.canon, data.valeur, vol.bonus, bas)
		local c1 = Economie.chanceLancer(data.canon, data.valeur, vol.bonus, math.min(bas + 1, data.zone))
		bord.chance.Text = "×" .. fois(c0 + (c1 - c0) * (avance % 1)) -- elle monte sans arrêt
		local vue = workspace.CurrentCamera:WorldToViewportPoint(ici)
		bord.ligne.Visible = ouvert and not posee
		bord.ligne.Position = UDim2.new(0.5, 0, 0, vue.Y)
		bord.altitude.Text = math.max(0, math.floor(ici.Y)) .. " m"
		local teinte = if ici.Y > avantY + 0.02 then rgb(255, 92, 80) else BLANC -- rouge en montée, blanche ensuite
		bord.ligne.BackgroundColor3, bord.altitude.TextColor3 = teinte, teinte
		avantY = ici.Y
		s.elan = (s.elan or 0) * math.exp(-3 * dt)
		lignes(if not ouvert or posee then 0 else math.min(1, 0.4 + s.elan), temps, if zone > 0 then Progression.zone(zone).couleur:Lerp(BLANC, 0.45) else BLANC)

		-- caméra
		xCamera += (xVu - xCamera) * (1 - math.exp(-7 * dt))
		local fin = lisse(part(t, data.duree - 1.1, data.duree))
		local derriere = ici + droite * ((xCamera - xVu) * data.largeur * 0.7)
		local pres = 1 - lisse((t - ouverture) / 0.45) -- de près tant qu'il roule en boule
		local oeil = derriere - sens * (17 - 1 * fin - 6 * pres) + V(0, 7.5 + 1 * fin - 4 * pres, 0)
		-- un peu plongeante : on voit défiler la piste sous lui
		local poursuite = CFrame.lookAt(oeil, derriere + sens * (22 - 14 * fin) + V(0, -7 + 7 * fin, 0))
		if calme then
			return poursuite, 70
		end
		if t < 0.62 then -- la caméra le voit jaillir du canon, puis file le rattraper
			local k = lisse((t - 0.12) / 0.5)
			local reste = CFrame.lookAt(camera0.Position, camera0.Position + camera0.LookVector:Lerp((ici - camera0.Position).Unit, lisse(t / 0.3)))
			return CFrame.new(camera0.Position:Lerp(poursuite.Position, k)) * reste.Rotation:Lerp(poursuite.Rotation, k), 62 + 16 * k
		end
		poursuite *= angles(0, 0, -vitesse * 0.035)
		local champ = 78 + 14 * s.elan - 12 * fin
		return poursuite, champ
	end)
end

-- Arrivée en héros : onde, poussière, dalles fendues.
function Vol.impact(s, pied: Vector3, pantin)
	pantin.mettre("heros", 26)
	Ui.son("PORTE_CLAQUE", 2, 0.7)
	if Ui.reduit() then
		return
	end
	Scene.secouer(s, 1.5)
	Scene.couronne(s, pied, 20, 18, V(2.2, 2.2, 2.2), rgb(226, 214, 196), 4, 1)
	Scene.couronne(s, pied, 18, 27, V(2.6, 0.4, 1), BLANC, 0.3, 0.5, true)
	Scene.couronne(s, pied, 12, 10, V(0.9, 0.9, 0.9), rgb(150, 130, 110), 11, 0.9)
	for i = 1, 9 do -- fissures en étoile, qui s'effacent
		local a = i / 9 * math.pi * 2 + math.random() * 0.4
		local l = 4 + math.random() * 5
		local f = Scene.bloc(s, V(0.45, 0.12, l), CFrame.new(pied + V(0, 0.05, 0)) * angles(0, a, 0) * CFrame.new(0, 0, -l / 2 - 0.8), rgb(40, 36, 48))
		TweenService:Create(f, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1), { Transparency = 1 }):Play()
	end
end

-- Le serveur confirme un cerceau : lui seul fait monter la chance affichée.
function Vol.cerceau(data)
	local v = enVol
	local c = v and v.cerceaux[data.i]
	if not c or not v.s.gui.Parent then
		return
	end
	v.bonus = data.bonus -- la chance affichée suit à l'image suivante
	Ui.rebond(v.bord.chance, 1.5)
	v.bord.points[data.i].BackgroundColor3 = c.couleur
	Scene.cri(v.s, "CERCEAU ! 🍀 +" .. math.floor(c.bonus * 100 + 0.5) .. " %", 40, c.couleur, UDim2.fromScale(0.5, 0.3), 0.5)
end

return Vol
