--[[
	Rôle    : révélation d'un nouvel animal : l'œuf (de son palier) tremble, se fissure et explose,
	          l'animal saute dehors devant des rayons à la couleur de son rang ou de sa matière (plus
	          spectaculaire si rare), puis choix du placement. Un toucher abrège. En chasse, la scène
	          est jouée au nid (Cinematique.tirage) : seule la fiche de l'animal est posée dessus.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Creature = require(Shared.Creature) :: any
local Ui = require(script.Parent.Ui)
local Cinematique = require(script.Parent.Cinematique)
local Nid = require(script.Parent.Nid)

local Revelation = {}

local file = {} -- révélations en attente
local enCours = false
local eclos = nil -- animal adopté pendant la chasse en cours, pour le bandeau du retour
local ecran: Frame? = nil -- écran d'adoption ouvert

local rgb = Color3.fromRGB
local NOIR, BLANC = Color3.new(), Color3.new(1, 1, 1)

local function confettis(parent: Instance, nombre: number, couleur: Color3)
	for _ = 1, nombre do
		local x = math.random()
		local c = Ui.nouveau("Frame", {
			Position = UDim2.new(x, 0, -0.05, 0),
			Size = UDim2.fromOffset(math.random(7, 13), math.random(7, 13)),
			BackgroundColor3 = if math.random() < 0.5 then couleur else Color3.fromHSV(math.random(), 0.7, 1),
			BorderSizePixel = 0,
			Rotation = math.random(0, 360),
			ZIndex = 4,
		}, parent)
		TweenService:Create(c, TweenInfo.new(math.random(12, 26) / 10, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ Position = UDim2.new(x + math.random(-10, 10) / 100, 0, 1.1, 0), Rotation = math.random(-540, 540) }):Play()
	end
end

local function texte(parent: Instance, contenu: string, taille: number, couleur: Color3, ordre: number): TextLabel
	local t = Ui.nouveau("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, taille + 6),
		Font = Enum.Font.MontserratBlack,
		Text = contenu,
		TextScaled = true,
		TextColor3 = couleur,
		LayoutOrder = ordre,
		ZIndex = 2,
	}, parent)
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = taille }, t)
	Ui.nouveau("UIStroke", { Thickness = 3, Color = NOIR }, t)
	return t
end

-- Bandeau à plots de la couleur de la rareté.
local function bandeau(parent: Instance, couleur: Color3): Frame
	local f = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = couleur, BorderSizePixel = 0, LayoutOrder = 1 }, parent)
	Ui.nouveau("UIStroke", { Thickness = 4, Color = NOIR }, f)
	for i = 0, 17 do
		for _, y in { 0.07, 0.83 } do
			local plot = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale((i + 0.5) / 18, y), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = couleur:Lerp(BLANC, 0.35), BorderSizePixel = 0 }, f)
			Ui.nouveau("UICorner", { CornerRadius = UDim.new(1, 0) }, plot)
		end
	end
	return f
end

-- Rang de 1 à 5 pour l'ampleur de la fête : l'espèce, plus un cran pour une taille ou une matière rare.
local function eclat(a): number
	return Especes.parId[a.e].rang + (if a.t ~= "normal" then 1 else 0) + (if a.m ~= "normal" then 1 else 0)
end

-- Boutons « Enclos 1 / Enclos 2 / Garder » d'un animal qui vient d'arriver (il est déjà dans la barre du bas).
local function placement(parent: Instance, id: string, apres: () -> ()): Frame
	local rangee = Ui.rangee(parent, 52)
	local function choix(libelle, couleur, zone, ordre)
		local b = Ui.bouton(rangee, libelle, couleur, function()
			if zone > 0 then
				Ui.envoyer("placer", id, zone)
			end
			GuiService.SelectedObject = nil
			apres()
		end)
		b.LayoutOrder = ordre
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and GuiService.SelectedObject == nil then
			GuiService.SelectedObject = b
		end
	end
	for z = 1, 2 do
		local capacite = Ui.etat and Economie.capacite(Ui.etat.palier, z) or 0
		if capacite > 0 and Economie.compter(Ui.etat, z) < capacite then
			choix("Enclos " .. z, Ui.VERT, z, z)
		end
	end
	choix("Garder dans ma barre", Ui.BLEU, 0, 3)
	return rangee
end

-- Bandeau du retour au zoo, fermé seul.
local function annoncer(data)
	local e = Especes.parId[data.e]
	local cadre = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.7, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 15 }, Ui.gui)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(480, 1000) }, cadre)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, cadre)
	local titre = bandeau(cadre, Ui.couleurAnimal(data))
	titre.Size = UDim2.new(1, 0, 0, 52)
	local t = texte(titre, "Tu as fait éclore " .. e.nom .. " !", 26, BLANC, 1)
	t.Size = UDim2.new(1, -20, 1, -16)
	t.Position = UDim2.fromOffset(10, 8)
	placement(cadre, data.id, function()
		cadre:Destroy()
	end).LayoutOrder = 2
	Ui.rebond(cadre)
	Debris:AddItem(cadre, Reglages.DUREE_ANNONCE)
end

-- Ferme l'écran d'adoption sans rien ajouter (retour, mort, chasse interrompue).
function Revelation.fermerEcran()
	if ecran then
		GuiService.SelectedObject = nil
		ecran:Destroy()
		ecran = nil
		enCours = false
	end
end

-- Fiche de l'animal en bas de l'écran : nom, rareté, « 1 sur N », gain ; puis « continuer » ou placement.
local function fiche(fond: Frame, data)
	local e = Especes.parId[data.e]
	local infos = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.8, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 5 }, fond)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(520, 1000) }, infos)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, infos)
	local titre = bandeau(infos, Ui.couleurAnimal(data))
	local pile = Ui.nouveau("Frame", { Size = UDim2.new(1, -20, 1, -24), Position = UDim2.fromOffset(10, 12), BackgroundTransparency = 1, ZIndex = 2 }, titre)
	Ui.nouveau("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, pile)
	local chance = if data.chance then "  •  1 sur " .. Format.nombre(Economie.unSur(data.chance, data)) else ""
	if data.chasse then
		titre.Size = UDim2.new(1, 0, 0, 124)
		texte(pile, if data.nouveau then "NOUVEAU !" else "IL T'ADOPTE !", 32, if data.nouveau then rgb(255, 230, 70) else BLANC, 0)
	end
	texte(pile, e.nom, if data.chasse then 32 else 38, BLANC, 1)
	texte(pile, ("%s%s  •  %s $/s"):format(Ui.varianteAnimal(data), chance, Format.nombre(Economie.revenuAnimal(data))), 22, rgb(255, 240, 150), 2)
	if data.premiere then
		texte(infos, "Il rejoint ton zoo et gagne de l'argent tout seul !", 24, BLANC, 0)
	end
	if data.chasse then
		local arme = os.clock() + 0.6
		local function continuer()
			if ecran == fond and os.clock() > arme then
				Revelation.fermerEcran()
				Cinematique.adoption()
			end
		end
		local b = Ui.bouton(infos, "Touche pour continuer", Ui.VERT, continuer)
		b.LayoutOrder = 2
		b.Size = UDim2.new(1, 0, 0, 48)
		fond.InputBegan:Connect(function(entree)
			if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
				continuer()
			end
		end)
		local contexte = Ui.nouveau("InputContext", { Name = "Continuer" }, fond)
		local action = Ui.nouveau("InputAction", { Name = "Continuer" }, contexte)
		for _, touche in { Enum.KeyCode.Space, Enum.KeyCode.ButtonX } do
			Ui.nouveau("InputBinding", { KeyCode = touche }, action)
		end
		action.Pressed:Connect(continuer)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = b
		end
		task.delay(Reglages.DUREE_ADOPTION[data.oeuf], function()
			arme = 0
			continuer()
		end)
	else
		placement(infos, data.id, function()
			fond:Destroy()
			enCours = false
			Revelation.suivante()
		end).LayoutOrder = 2
	end
	Ui.rebond(infos)
end

local function montrer(data)
	enCours = true
	Ui.fermer(true)
	local e = Especes.parId[data.e]
	local couleur, fete = Ui.couleurAnimal(data), eclat(data)
	local rare = fete >= 3
	local calme = Ui.reduit()
	local eclosion = Reglages.ECLOSION_BASE + Reglages.ECLOSION_PAS * data.oeuf -- plus l'œuf est beau, plus on attend

	local fond = Ui.nouveau("Frame", { Name = "Revelation", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ZIndex = 10 }, Ui.gui)
	ecran = fond -- tout écran d'adoption se ferme au décollage
	-- le voile déborde pour couvrir aussi la bande du haut
	Ui.nouveau("Frame", { Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = Color3.fromRGB(15, 15, 28), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 0 }, fond)
	local passer = false -- toucher l'écran abrège l'éclosion
	fond.InputBegan:Connect(function(entree)
		if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
			passer = true
		end
	end)
	local rayons = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }, fond)
	local vue = Ui.nouveau("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.9, 0.6), BackgroundTransparency = 1, Ambient = Color3.fromRGB(180, 180, 190), ZIndex = 2 }, fond)
	local monde = Ui.nouveau("WorldModel", {}, vue)
	local camera = Ui.nouveau("Camera", { FieldOfView = 35 }, vue)
	vue.CurrentCamera = camera
	local regard = Vector3.new(0, 2.2, 0)
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 5, -17), regard)

	local coquille = Ui.nouveau("Model", {}, monde)
	local oeuf = Nid.oeuf(coquille, e.zone, data.oeuf)

	local animal, parts, hauteurAnimal = nil, {}, 4
	local vise, oeil = regard, camera.CFrame.Position
	local function naitre()
		animal = Creature.creer(data.e, 1, CFrame.new(), monde, data.t, data.m)
		for _, p in animal:GetDescendants() do
			if p:IsA("BasePart") then
				parts[p] = { p.CFrame, p.Size }
			end
		end
		local _, taille = animal:GetBoundingBox()
		hauteurAnimal = taille.Y
		vise = Vector3.new(0, taille.Y * 0.55, 0)
		oeil = Vector3.new(0, taille.Y, -taille.Magnitude * 1.75)
		Nid.eclater(oeuf, 1)
	end

	local function celebrer()
		Ui.son("REUSSITE")
		Ui.son("MUSIQUE_REVELATION", 2 + fete * 0.8)
		if calme then
			return
		end
		if rare then
			Ui.son("TONNERRE", 2.5)
		end
		local eclair = Ui.nouveau("Frame", { Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = if rare then couleur else BLANC, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 6 }, fond)
		TweenService:Create(eclair, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
		confettis(fond, 25 * fete, couleur)
		for _ = 1, 8 + 2 * fete do -- nuage de l'éclatement
			local nuage = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = BLANC, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 3 }, fond)
			Ui.nouveau("UICorner", { CornerRadius = UDim.new(1, 0) }, nuage)
			local d = math.random(70, 190)
			local a = math.random() * math.pi * 2
			TweenService:Create(nuage, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, math.cos(a) * d, 0.42, math.sin(a) * d * 0.6), Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1 }):Play()
		end
		-- rayons plats : chaque barre traverse le centre, donc donne deux branches
		local nombre = 3 + 2 * fete
		for k = 0, nombre - 1 do
			local r = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16 + 6 * fete, 260 + 110 * fete), Rotation = k * 180 / nombre, BackgroundColor3 = if rare and k % 2 == 1 then BLANC else couleur, BackgroundTransparency = 0.7, BorderSizePixel = 0 }, rayons)
			Ui.rebond(r, 0.1)
		end
	end

	local debut = os.clock()
	local craque, ne, fini = 0, false, false
	local connexion
	connexion = RunService.RenderStepped:Connect(function(dt)
		if not fond.Parent then
			connexion:Disconnect()
			return
		end
		local t = os.clock() - debut
		if not ne then
			-- l'œuf tremble de plus en plus fort, trois craquements
			local k = t / eclosion
			local penche = CFrame.Angles(0, 0, math.sin(t * (20 + 20 * k)) * k * k * 0.3)
			local saut = Vector3.new(0, math.abs(math.sin(t * 14)) * math.max(0, k - 0.6) * 1.2, 0)
			Nid.poser(oeuf, CFrame.new(saut) * penche, 1)
			camera.CFrame = CFrame.lookAt(Vector3.new(0, 5, -17 + 4 * k * k), regard)
			if craque < 3 and k > 0.28 * (craque + 1) then
				craque += 1
				Nid.fissurer(oeuf, craque, -1)
				Ui.son(if craque == 2 then "CRAQUE_2" else "CRAQUE_1", 1.5)
			end
			if t >= eclosion or calme or passer then
				ne, passer = true, false
				naitre()
				debut = os.clock()
				celebrer()
				if calme then
					coquille:Destroy()
				end
			end
			return
		end

		if passer then
			t += 2 -- saute à la fin du bond
		end
		-- éclats de coquille
		if coquille.Parent then
			if t > 1.1 then
				coquille:Destroy()
			else
				Nid.eclats(oeuf, t)
			end
		end
		-- l'animal bondit hors de l'œuf en tournant, s'écrase un peu à la réception, puis se dandine
		local x = if calme then 1 else math.min(t / 0.75, 1)
		local k = math.max(0.15, 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2)
		local bond = math.sin(x * math.pi) * hauteurAnimal * 0.6
		local ecrase = if calme or t < 0.75 then 0 else math.max(0, 1 - (t - 0.75) / 0.3) * math.sin((t - 0.75) / 0.3 * math.pi)
		local large, haut = 1 + 0.35 * ecrase, 1 - 0.4 * ecrase
		local tourne = CFrame.Angles(0, if calme or x >= 1 then 0.45 * math.sin(math.max(0, t - 0.75) * 1.4) else (1 - x) ^ 2 * math.pi * 4, 0)
		for p, d in parts do
			local c = d[1].Position
			p.Size = d[2] * k * Vector3.new(large, haut, large)
			p.CFrame = CFrame.new(0, bond, 0) * tourne * (CFrame.new(c.X * k * large, c.Y * k * haut, c.Z * k * large) * d[1].Rotation)
		end
		local choc = if calme or not rare then 0 else math.max(0, 1 - t * 2.5) * (6 + 4 * fete)
		vue.Position = UDim2.new(0.5, math.noise(t * 30, 1) * choc * 2, 0.3, math.noise(t * 30, 2) * choc * 2)
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(oeil, vise), if calme then 1 else 1 - math.exp(-8 * dt))
		rayons.Rotation = if calme then 0 else t * (15 + 12 * fete)
		if not fini and t > 0.6 then
			fini = true
			fiche(fond, data)
		end
	end)
end

function Revelation.suivante()
	if not enCours and #file > 0 and not Ui.enChasse then
		montrer(table.remove(file, 1))
	end
end

function Revelation.ajouter(data)
	if data.chasse then
		eclos = data
		-- le temps que l'animal prenne ses couleurs (fin de Cinematique.tirage)
		task.delay(Reglages.PAUSE_PRISE, function()
			if eclos ~= data or not Ui.enChasse then
				return
			end
			local scene = Cinematique.tirageEnCours()
			local limite = os.clock() + 3
			while scene and not scene.fini and os.clock() < limite and Cinematique.tirageEnCours() == scene do
				task.wait() -- « OR ! », « GRAND ! » : on ne couvre pas la fin du spectacle
			end
			if eclos ~= data or not Ui.enChasse then
				return
			end
			scene = Cinematique.tirageEnCours()
			if not scene then
				montrer(data)
				return
			end
			-- l'animal est déjà là, en grand, dans le décor : il ne manque que sa fiche
			enCours = true
			data.nouveau, data.premiere = scene.nouveau, scene.premiere
			local fond = Ui.nouveau("Frame", { Name = "Revelation", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ZIndex = 10 }, Ui.gui)
			ecran = fond
			scene.gui.DisplayOrder = -1 -- sous la fiche
			fiche(fond, data)
		end)
		return
	end
	table.insert(file, data)
	Revelation.suivante()
end

-- La chasse est finie (retour, mort ou abandon).
function Revelation.finChasse()
	Revelation.fermerEcran()
	if eclos then
		annoncer(eclos)
		eclos = nil
	end
	Revelation.suivante()
end

return Revelation
