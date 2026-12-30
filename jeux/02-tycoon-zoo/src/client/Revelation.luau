--[[
	Rôle    : révélation d'un nouvel animal : l'œuf tremble, craque, éclate, l'animal apparaît en
	          tournant. Épique et Légendaire : rayons, éclair et confettis.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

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
local Creature = require(Shared.Creature)
local Ui = require(script.Parent.Ui)

local Revelation = {}

local file = {} -- révélations en attente
local enCours = false

local ECLOSION = 1.5

local function confettis(parent: Instance, nombre: number, couleur: Color3)
	for _ = 1, nombre do
		local x = math.random()
		local c = Ui.nouveau("Frame", {
			Position = UDim2.new(x, 0, -0.05, 0),
			Size = UDim2.fromOffset(math.random(6, 12), math.random(10, 18)),
			BackgroundColor3 = if math.random() < 0.5 then couleur else Color3.fromHSV(math.random(), 0.7, 1),
			BorderSizePixel = 0,
			Rotation = math.random(0, 360),
			ZIndex = 4,
		}, parent)
		TweenService:Create(c, TweenInfo.new(math.random(12, 26) / 10, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ Position = UDim2.new(x + math.random(-10, 10) / 100, 0, 1.1, 0), Rotation = math.random(-540, 540) }):Play()
	end
end

local function montrer(data)
	enCours = true
	Ui.fermer(true)
	local e = Especes.ANIMAUX[data.e]
	local rarete = Reglages.RARETES[e.rarete]
	local rare = e.rarete >= 4
	local calme = Ui.reduit()

	local fond = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(15, 15, 28), BackgroundTransparency = 0.2, BorderSizePixel = 0, Active = true, ZIndex = 10 }, Ui.gui)
	local rayons = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }, fond)
	local vue = Ui.nouveau("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.9, 0.62), BackgroundTransparency = 1, Ambient = Color3.fromRGB(180, 180, 190), ZIndex = 2 }, fond)
	local monde = Ui.nouveau("WorldModel", {}, vue)
	local camera = Ui.nouveau("Camera", { FieldOfView = 35 }, vue)
	vue.CurrentCamera = camera
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 5, -17), Vector3.new(0, 2.2, 0))

	local oeuf = Creature.oeuf(CFrame.new(), rarete.couleur, 1.2, monde)
	local coquilles = {}
	for _, p in oeuf:GetChildren() do
		coquilles[p] = p.CFrame
	end

	local animal, parts = nil, {}
	local function naitre()
		oeuf:Destroy()
		animal = Creature.creer(data.e, data.p ^ (1 / 3), CFrame.new(), monde)
		for _, p in animal:GetChildren() do
			parts[p] = { p.CFrame, p.Size }
		end
		local _, taille = animal:GetBoundingBox()
		camera.CFrame = CFrame.lookAt(Vector3.new(0, taille.Y * 0.9, -taille.Magnitude * 2), Vector3.new(0, taille.Y * 0.45, 0))
	end

	local function finir()
		local infos = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0.9, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 5 }, fond)
		Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(520, 1000) }, infos)
		Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, infos)
		Ui.texte(infos, e.nom, 30)
		Ui.texte(infos, ("%s  •  %s $/s"):format(rarete.nom, Format.nombre(Economie.revenuAnimal(data))), 22, rarete.couleur)
		local rangee = Ui.rangee(infos, 52)
		local function choix(texte, couleur, zone, ordre)
			local b = Ui.bouton(rangee, texte, couleur, function()
				if zone > 0 then
					Ui.envoyer("placer", data.id, zone)
				end
				GuiService.SelectedObject = nil
				fond:Destroy()
				enCours = false
				Revelation.suivante()
			end)
			b.LayoutOrder = ordre
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and GuiService.SelectedObject == nil then
				GuiService.SelectedObject = b
			end
		end
		for z = 1, 2 do
			local capacite = Ui.etat and Economie.capacite(Ui.etat.palier, z) or 0
			if capacite > 0 and Economie.compter(Ui.etat, z) < capacite then
				choix("Zone " .. z, Ui.VERT, z, z)
			end
		end
		choix("Réserve", Ui.BLEU, 0, 3)
		Ui.rebond(infos)
	end

	local debut = os.clock()
	local craque, ne, fini = 0, false, false
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if not fond.Parent then
			connexion:Disconnect()
			return
		end
		local t = os.clock() - debut
		if not ne then
			-- l'œuf tremble de plus en plus fort, deux craquements
			local force = (t / ECLOSION) ^ 2 * 0.35
			local penche = CFrame.Angles(0, 0, math.sin(t * 28) * force)
			for p, cf in coquilles do
				p.CFrame = penche * cf
			end
			if craque < 2 and t > (craque + 1) * 0.5 then
				craque += 1
				Ui.son("CRAQUE_" .. craque, 1.5)
				Ui.nouveau("Part", { Anchored = true, Size = Vector3.new(0.15, 1.4, 0.15), Color = Color3.fromRGB(40, 30, 30), CFrame = CFrame.new(if craque == 1 then 0.5 else -0.6, 2.4, -1.75) * CFrame.Angles(0, 0, if craque == 1 then 0.6 else -0.7) }, oeuf)
			end
			if t >= ECLOSION or calme then
				ne = true
				naitre()
				debut = os.clock()
				Ui.son("REUSSITE")
				Ui.son("MUSIQUE_REVELATION", if rare then 5 else 2.5)
				if not calme then
					local eclair = Ui.nouveau("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = if rare then rarete.couleur else Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 6 }, fond)
					TweenService:Create(eclair, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
					confettis(fond, ({ 12, 20, 35, 70, 130 })[e.rarete], rarete.couleur)
					if rare then
						for k = 0, 7 do
							local r = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(if e.rarete == 5 then 40 else 24, 620), Rotation = k * 22.5, BackgroundColor3 = rarete.couleur, BackgroundTransparency = 0.75, BorderSizePixel = 0 }, rayons)
							Ui.rebond(r, 0.1)
						end
					end
				end
			end
			return
		end
		-- l'animal grandit avec un dépassement, puis tourne
		local x = if calme then 1 else math.min(t / 0.6, 1)
		local k = 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2
		k = math.max(0.05, k)
		local tourne = CFrame.Angles(0, if calme then 0.6 else t * 1.8, 0)
		for p, d in parts do
			p.Size = d[2] * k
			p.CFrame = tourne * (d[1].Rotation + d[1].Position * k)
		end
		rayons.Rotation = t * 25
		if not fini and t > 0.5 then
			fini = true
			finir()
		end
	end)
end

function Revelation.suivante()
	if not enCours and #file > 0 and not Ui.joueur:GetAttribute("EnChasse") then
		montrer(table.remove(file, 1))
	end
end

function Revelation.ajouter(data)
	table.insert(file, data)
	Revelation.suivante()
end

return Revelation
