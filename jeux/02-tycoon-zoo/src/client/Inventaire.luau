--[[
	Rôle    : inventaire : une case par animal en bas de l'écran, dix au plus (touches 1 à 0, toucher, L1/R1), animal tenu en main
	          à sa taille réelle (attribut EnMain de chaque joueur, donc visible par tous), actions sur
	          l'animal tenu : le poser au zoo, ou le vendre dans la zone de vente. Le client demande, le
	          serveur vérifie et décide.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Creature = require(Shared.Creature)
local Economie = require(Shared.Economie)
local Especes = require(Shared.Especes)
local Format = require(Shared.Format)
local Reglages = require(Shared.Reglages)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Poses = require(script.Parent.Poses)

local Inventaire = {}

local joueur = Ui.joueur
local NB = 10
local VERT_ARGENT = Color3.fromRGB(140, 255, 100)

--------------------------------------------------------------------------------- Les cases

-- cases[i] = { bouton, contour, id }. Une case n'existe à l'écran que si un animal l'occupe.
local cases = {}
local tenu: string? = nil -- identifiant de l'animal tenu

local majActions -- défini plus bas

local function dessinerTenu()
	for _, c in cases do
		local choisi = c.id ~= nil and c.id == tenu
		c.contour.ImageColor3 = if choisi then Ui.OR else Ui.NOIR
	end
	majActions()
end

local function tenir(id: string?)
	if Ui.enChasse or id == tenu then
		return
	end
	tenu = id
	Ui.envoyer("tenir", id)
	dessinerTenu()
	-- le serveur a refusé : rien en main une seconde plus tard
	task.delay(1, function()
		if tenu == id and id and (joueur:GetAttribute("EnMain") or "") == "" then
			tenu = nil
			dessinerTenu()
		end
	end)
end

Inventaire.tenir = tenir

local function choisir(i: number)
	local id = cases[i].id
	if id then
		Ui.rebond(cases[i].bouton, 0.85)
		tenir(if id == tenu then nil else id)
	end
end

Ui.nouveau("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Hud.cases)
for i = 1, NB do
	local b = Ui.nouveau("TextButton", { Name = "Case" .. i, Text = "", AutoButtonColor = true, BorderSizePixel = 0, BackgroundColor3 = Ui.FOND, LayoutOrder = i, Size = UDim2.new(1 / NB, -4, 1, 0), Visible = false }, Hud.cases)
	local contour = Ui.contour(b)
	local chiffre = Ui.texte(b, tostring(i % 10), 15)
	chiffre.AutomaticSize = Enum.AutomaticSize.None
	chiffre.Position, chiffre.Size, chiffre.ZIndex = UDim2.fromOffset(4, 1), UDim2.fromOffset(14, 16), 5
	b.Activated:Connect(function()
		Ui.son("CLIC", 1)
		choisir(i)
	end)
	cases[i] = { bouton = b, contour = contour, chiffre = chiffre, id = nil }
end

local function remplir(i: number, id: string?, a: any, neuf: boolean?)
	local c = cases[i]
	if c.id == id then
		return
	end
	c.id = id
	c.bouton.Visible = id ~= nil
	for _, nom in { "Vue", "Reflet" } do
		local vieux = c.bouton:FindFirstChild(nom)
		if vieux then
			vieux:Destroy()
		end
	end
	c.bouton.BackgroundColor3 = if a then Ui.couleurAnimal(a):Lerp(Color3.new(), 0.25) else Ui.FOND
	if a then
		local v = Ui.miniature(c.bouton, a.e, false, a.t, a.m)
		v.Name = "Vue"
		v.Size = UDim2.fromScale(1, 1)
		if neuf then
			Ui.rebond(c.bouton, 0.4)
		end
	end
end

local function rangDe(id: string): number
	return tonumber(id:match("%d+")) or 0
end

-- Nouvel état : les animaux de l'inventaire, du plus ancien au plus récent, sans trou.
function Inventaire.etat()
	local animaux = Ui.etat.animaux
	local avant, ids = {}, {}
	for _, c in cases do
		avant[c.id or ""] = true
	end
	for id, a in animaux do
		if a.z == 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(x, y)
		return rangDe(x) < rangDe(y)
	end)
	for i in cases do
		local id = ids[i]
		remplir(i, id, id and animaux[id], id ~= nil and not avant[id])
	end
	Hud.cases.Visible = #ids > 0 -- vide : le bouton CANON descend à sa place
	if tenu and not (animaux[tenu] and animaux[tenu].z == 0) then
		tenu = nil -- vendu ou posé
	end
	dessinerTenu()
end

-- Le serveur a vidé la main (départ au canon, vente…).
joueur:GetAttributeChangedSignal("EnMain"):Connect(function()
	if joueur:GetAttribute("EnMain") == "" and tenu then
		tenu = nil
		dessinerTenu()
	end
end)

-------------------------------------------------------------------- Actions sur l'animal tenu

local actions = Ui.nouveau("Frame", { BackgroundColor3 = Ui.FOND, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Visible = false }, Hud.actions)
Ui.contour(actions)

-- Vente : même place, tant qu'on est dans la zone (au-dessus, on verrait mal l'animal porté).
local vente = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 0, 118), BackgroundTransparency = 1, Visible = false }, Hud.actions)
local corps = Ui.nouveau("Frame", { Position = UDim2.fromOffset(8, 18), Size = UDim2.new(1, -16, 1, -18), BackgroundColor3 = Ui.FOND, BorderSizePixel = 0 }, vente)
Ui.contour(corps)
local bandeau = Ui.nouveau("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Ui.VERT, BorderSizePixel = 0, ZIndex = 2 }, vente)
Ui.contour(bandeau)
Ui.relief(bandeau)
local titre = Ui.texte(bandeau, "POINT DE VENTE", 22)
titre.AutomaticSize = Enum.AutomaticSize.None
titre.Size = UDim2.fromScale(1, 1)
local detail = Ui.nouveau("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 1, -50), ZIndex = 3 }, vente)

local function ligne(parent: Instance, texte: string, taille: number, position: UDim2, dimension: UDim2, couleur: Color3?): TextLabel
	local t = Ui.texte(parent, texte, taille, couleur)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position, t.Size = position, dimension
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	Ui.nouveau("UITextSizeConstraint", { MaxTextSize = taille }, t)
	return t
end

local dansZone = false
local surVendre: (() -> ())? = nil -- action du bouton Y de la manette
local surPoser: (() -> ())? = nil

local function vider(cadre: Instance)
	for _, o in cadre:GetChildren() do
		if o:IsA("GuiObject") then
			o:Destroy()
		end
	end
end

local function dessinerVente(id: string?, a: any)
	vider(detail)
	surVendre = nil
	if not id then
		local t = ligne(detail, "Prends un animal dans ta barre pour voir son prix.", 20, UDim2.new(), UDim2.fromScale(1, 1))
		t.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	if Especes.parId[a.e].mult then
		local t = ligne(detail, Especes.parId[a.e].nom .. " est unique : il ne se vend pas.", 20, UDim2.new(), UDim2.fromScale(1, 1))
		t.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	local prix = Economie.prixVente(a)
	local x = 2
	if Hud.actions.AbsoluteSize.X > 400 then -- étroit : le portrait laisse la place au texte, l'animal est dans les mains
		Ui.miniature(detail, a.e, false, a.t, a.m).Size = UDim2.fromOffset(64, 64)
		x = 74
	end
	ligne(detail, Especes.parId[a.e].nom, 18, UDim2.fromOffset(x, 2), UDim2.new(0.55, -x - 6, 0, 22))
	ligne(detail, Ui.varianteAnimal(a), 14, UDim2.fromOffset(x, 25), UDim2.new(0.55, -x - 6, 0, 17), Ui.couleurAnimal(a):Lerp(Color3.new(1, 1, 1), 0.3))
	ligne(detail, Format.nombre(Economie.revenuAnimal(a)) .. " $/s", 15, UDim2.fromOffset(x, 43), UDim2.new(0.55, -x - 6, 0, 18), VERT_ARGENT)
	-- un légendaire ou une variante ne part pas sur un doigt qui glisse : deux appuis
	local precieux = Especes.parId[a.e].rang >= 3 or a.t ~= "normal" or a.m ~= "normal"
	local sur = not precieux
	local touche = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then " (Y)" else ""
	local b
	local function agir()
		if sur then
			surVendre = nil
			Ui.envoyer("vendre", id)
		else
			sur = true
			b.Text = "Sûr ? Vendre\n" .. Format.argent(prix) .. touche
			b.BackgroundColor3 = Ui.ORANGE
			Ui.rebond(b, 0.85)
		end
	end
	b = Ui.bouton(detail, "Vendre\n" .. Format.argent(prix) .. touche, Ui.VERT, agir)
	b.Position = UDim2.fromScale(0.55, 0)
	b.Size = UDim2.new(0.45, 0, 1, 0)
	b.TextSize = 22
	surVendre = agir
end

local function dessinerActions(id: string, a: any)
	vider(actions)
	surPoser = nil
	local couleur = Ui.couleurAnimal(a):Lerp(Color3.new(1, 1, 1), 0.3)
	ligne(actions, Especes.parId[a.e].nom, 17, UDim2.fromOffset(12, 5), UDim2.new(0.44, -16, 0, 21))
	ligne(actions, Ui.varianteAnimal(a) .. "  +" .. Format.nombre(Economie.revenuAnimal(a)) .. " $/s", 14, UDim2.fromOffset(12, 26), UDim2.new(0.44, -16, 0, 18), couleur)
	local rangee = Ui.rangee(actions, 44)
	rangee.Position = UDim2.new(0.44, 0, 0, 3)
	rangee.Size = UDim2.new(0.56, -5, 0, 44)
	for z = 1, Reglages.ENCLOS do
		local places = Economie.capacite(Ui.etat, z)
		if places > 0 then
			local n = Economie.compter(Ui.etat, z)
			local libre = n < places
			local function poser()
				Ui.envoyer("placer", id, z)
			end
			local b = Ui.bouton(rangee, ("Enclos %d\n%d/%d"):format(z, n, places), if libre then Ui.VERT else Ui.GRIS, poser)
			b.LayoutOrder = z
			b.TextSize = if Hud.actions.AbsoluteSize.X > 400 then 15 else 12 -- « Enclos 1 » sur une ligne au téléphone
			if libre and not surPoser then
				b.Name = "Poser" -- visé par le tutoriel
				surPoser = poser
			end
		end
	end
	local ranger = Ui.bouton(rangee, "Ranger", Ui.BLEU, function()
		tenir(nil)
	end)
	ranger.LayoutOrder = Reglages.ENCLOS + 1
	ranger.TextSize = 15
end

function majActions()
	local a = tenu and Ui.etat and Ui.etat.animaux[tenu]
	actions.Visible = a ~= nil and not dansZone and not joueur:GetAttribute("Entraine") -- haltère en main : l'animal attend
	if a and not dansZone then
		dessinerActions(tenu :: string, a)
	end
	if vente.Visible ~= dansZone then
		vente.Visible = dansZone
		if dansZone then
			Ui.rebond(vente, 0.6)
		end
	end
	if dansZone then
		dessinerVente(if a then tenu else nil, a)
	end
end

joueur:GetAttributeChangedSignal("Entraine"):Connect(majActions)

-- Suis-je dans le volume de vente ? (cosmétique : le serveur revérifie à la vente)
local function dansVente(): boolean
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if not racine or joueur:GetAttribute("EnChasse") then
		return false
	end
	for _, zone in CollectionService:GetTagged("ZoneVente") do
		if zone:IsA("BasePart") and zone:IsDescendantOf(workspace) then
			local rel, demi = zone.CFrame:PointToObjectSpace(racine.Position), zone.Size / 2
			-- 8 studs de marge en hauteur : marche aussi si le volume n'est qu'un tapis
			if math.abs(rel.X) <= demi.X and math.abs(rel.Z) <= demi.Z and math.abs(rel.Y) <= demi.Y + 8 then
				return true
			end
		end
	end
	return false
end

task.spawn(function()
	while true do
		task.wait(0.15)
		local dedans = dansVente()
		if dedans ~= dansZone then
			dansZone = dedans
			majActions()
		end
	end
end)

----------------------------------------------------------------------- Clavier et manette

local TOUCHES = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
}

-- Case pleine suivante (sens 1 ou -1) ; au bout, plus rien en main.
local function defiler(sens: number)
	local i = if sens > 0 then 0 else NB + 1
	for k, c in cases do
		if c.id and c.id == tenu then
			i = k
		end
	end
	repeat
		i += sens
	until not cases[i] or cases[i].id
	tenir(if cases[i] then cases[i].id else nil)
end

UserInputService.InputBegan:Connect(function(entree, traitee)
	if traitee or not Hud.cadre.Visible or Ui.ouverte() then
		return
	end
	local i = TOUCHES[entree.KeyCode]
	if i then
		choisir(i)
	elseif entree.KeyCode == Enum.KeyCode.ButtonR1 then
		defiler(1)
	elseif entree.KeyCode == Enum.KeyCode.ButtonL1 then
		defiler(-1)
	elseif entree.KeyCode == Enum.KeyCode.ButtonY and tenu then
		local agir = if dansZone then surVendre else surPoser
		if agir then
			agir()
		end
	end
end)

-- Les chiffres ne servent qu'au clavier.
local function majChiffres()
	for _, c in cases do
		c.chiffre.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	end
	dessinerTenu()
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(majChiffres)
majChiffres()

---------------------------------------------------------------------- L'animal dans les mains

local dossier = Instance.new("Folder")
dossier.Name = "AnimauxTenus"
dossier.Parent = workspace

local BRAS = { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "Right Shoulder", "Left Shoulder" }
local PORTER = { RightShoulder = { 168, 0, 12 }, LeftShoulder = { 168, 0, -12 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 } }

-- porteurs[joueur] = { cle, personnage, racine, droite, gauche, paume, bras, modele, pied }
local porteurs: { [Player]: any } = {}

local function lacher(player: Player)
	local p = porteurs[player]
	if p then
		porteurs[player] = nil
		p.modele:Destroy()
		Poses.appliquer(p.bras, {}) -- l'Animator reprend la main à l'image suivante
	end
end
Players.PlayerRemoving:Connect(lacher)

local function porter(player: Player, personnage: Model, cle: string)
	local e, t, m = table.unpack(cle:split(";"))
	local racine = personnage:FindFirstChild("HumanoidRootPart")
	local r15 = personnage:FindFirstChild("RightHand")
	local droite = r15 or personnage:FindFirstChild("Right Arm")
	local gauche = personnage:FindFirstChild(if r15 then "LeftHand" else "Left Arm")
	if not Especes.parId[e] or not racine or not droite or not gauche then
		return
	end
	local joints, bras = Poses.joints(personnage), {}
	for _, nom in BRAS do
		bras[nom] = joints[nom]
	end
	local modele = Creature.creer(e, 1, CFrame.new(), dossier, t, m)
	porteurs[player] = {
		cle = cle, personnage = personnage, racine = racine, droite = droite, gauche = gauche, bras = bras, modele = modele,
		paume = CFrame.new(0, if r15 then -0.15 else -1, 0),
		pied = modele:GetPivot(), -- du point au sol au pivot : le modèle est né à l'origine
	}
end

-- Après l'Animator : les bras montent, le reste du corps garde sa marche.
RunService.PreSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local personnage = player.Character
		local cle = player:GetAttribute("EnMain") or ""
		local humain = personnage and personnage:FindFirstChildOfClass("Humanoid")
		if player ~= joueur and joueur:GetAttribute("VoirAutres") == false then
			cle = "" -- « Animaux des autres : non » (Paramètres)
		end
		if player:GetAttribute("EnChasse") or player:GetAttribute("Entraine") or not humain or humain.Health <= 0 then
			cle = ""
		end
		local p = porteurs[player]
		if p and (p.cle ~= cle or p.personnage ~= personnage) then
			lacher(player)
			p = nil
		end
		if not p and cle ~= "" then
			porter(player, personnage :: Model, cle)
			p = porteurs[player]
		end
		if p then
			Poses.appliquer(p.bras, PORTER)
		end
	end
end)

-- Après la physique : l'animal, debout sur les deux paumes, suit les mains.
RunService.PreRender:Connect(function()
	for _, p in porteurs do
		if p.racine.Parent then
			local milieu = ((p.droite.CFrame * p.paume).Position + (p.gauche.CFrame * p.paume).Position) / 2
			local balance = if Ui.reduit() then 0 else math.sin(os.clock() * 2.4) * 0.04
			p.modele:PivotTo(CFrame.new(milieu) * p.racine.CFrame.Rotation * CFrame.Angles(0, 0, balance) * p.pied)
		end
	end
end)

return Inventaire
