--[[
	Rôle    : le nouvel animal : son nom et ce qu'il rapporte, en texte seul, posés sur l'éclosion
	          (client/Cinematique : au nid pendant la chasse, sur une île pour un œuf ouvert au zoo),
	          puis choix du placement. File d'attente des œufs et rappel au retour au zoo.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Reglages = require(Shared.Reglages)
local Especes = require(Shared.Especes)
local Economie = require(Shared.Economie)
local Format = require(Shared.Format)
local Ui = require(script.Parent.Ui)
local Cinematique = require(script.Parent.Cinematique)
local Scene = require(script.Parent.Scene)
local Inventaire = require(script.Parent.Inventaire)

local Revelation = {}

local file = {} -- révélations en attente
local enCours = false
local eclos = nil -- animal adopté pendant la chasse en cours, pour le bandeau du retour
local ecran: Frame? = nil -- écran d'adoption ouvert

local rgb = Color3.fromRGB
local NOIR = Color3.new()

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

-- Le nom en gros, dessous sa rareté et sa taille, puis ce qu'il gagne : pas de cadre.
local function presenter(parent: Instance, data, taille: number)
	texte(parent, Ui.majuscules(Especes.parId[data.e].nom), taille, Ui.couleurAnimal(data), 1)
	texte(parent, Ui.majuscules(Ui.varianteAnimal(data)), taille * 0.45, Economie.rarete(data).couleur, 2)
	texte(parent, "+" .. Format.nombre(Economie.revenuAnimal(data)) .. " $/s", taille * 0.5, rgb(96, 255, 96), 3)
end

-- Boutons « Enclos 1 à 3 / Garder sur soi » d'un animal qui vient d'arriver.
local function placement(parent: Instance, id: string, apres: () -> ()): Frame
	local rangee = Ui.rangee(parent, 52)
	local function choix(libelle, couleur, zone, ordre)
		local b = Ui.bouton(rangee, libelle, couleur, function()
			if zone > 0 then
				Ui.envoyer("placer", id, zone)
			else
				Inventaire.tenir(id) -- dans les mains, prêt à être posé ou vendu
			end
			GuiService.SelectedObject = nil
			apres()
		end)
		b.LayoutOrder = ordre
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and GuiService.SelectedObject == nil then
			GuiService.SelectedObject = b
		end
	end
	for z = 1, Reglages.ENCLOS do
		local capacite = Ui.etat and Economie.capacite(Ui.etat, z) or 0
		if capacite > 0 and Economie.compter(Ui.etat, z) < capacite then
			choix("Enclos " .. z, Ui.VERT, z, z)
		end
	end
	choix("Garder sur soi", Ui.BLEU, 0, Reglages.ENCLOS + 1)
	return rangee
end

-- Rappel au retour au zoo, fermé seul.
local function annoncer(data)
	local cadre = Ui.nouveau("Frame", { Name = "Annonce", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.7, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 15 }, Ui.gui)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(480, 1000) }, cadre)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, cadre)
	presenter(cadre, data, 40)
	placement(cadre, data.id, function()
		cadre:Destroy()
	end).LayoutOrder = 4
	Ui.rebond(cadre)
	Debris:AddItem(cadre, Reglages.DUREE_ANNONCE)
end

-- Ferme l'écran d'adoption sans rien ajouter (retour, mort, chasse interrompue).
function Revelation.fermerEcran()
	local annonce = Ui.gui:FindFirstChild("Annonce")
	if annonce then
		annonce:Destroy() -- le rappel du lancer d'avant
	end
	if ecran then
		GuiService.SelectedObject = nil
		ecran:Destroy()
		ecran = nil
		enCours = false
	end
end

-- Écran transparent posé sur l'éclosion : nom et gain ; puis « continuer » (chasse) ou placement.
local function fiche(data, scene)
	Ui.fermer(true)
	enCours = true
	local fond = Ui.nouveau("Frame", { Name = "Revelation", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ZIndex = 10 }, Ui.gui)
	ecran = fond
	if scene then
		scene.gui.DisplayOrder = -1 -- sous le nom
	end
	local infos = Ui.nouveau("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.new(0.86, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 5 }, fond)
	Ui.nouveau("UISizeConstraint", { MaxSize = Vector2.new(if data.chasse then 760 else 520, 1000) }, infos)
	Ui.nouveau("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, infos)
	presenter(infos, data, 64)
	if data.chasse then
		local arme = os.clock() + 0.6
		local function continuer()
			if ecran == fond and os.clock() > arme then
				Revelation.fermerEcran()
				Cinematique.adoption()
			end
		end
		texte(infos, "Touche pour continuer", 18, rgb(210, 210, 225), 4)
		fond.InputBegan:Connect(function(entree)
			if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
				continuer()
			end
		end)
		local contexte = Ui.nouveau("InputContext", { Name = "Continuer" }, fond)
		local action = Ui.nouveau("InputAction", { Name = "Continuer" }, contexte)
		for _, touche in { Enum.KeyCode.Space, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonA } do
			Ui.nouveau("InputBinding", { KeyCode = touche }, action)
		end
		action.Pressed:Connect(continuer)
		task.delay(Reglages.DUREE_ADOPTION[data.oeuf], function()
			arme = 0
			continuer()
		end)
	else
		placement(infos, data.id, function()
			Revelation.fermerEcran()
			if scene and Scene.actuelle() == scene then
				Scene.stop()
			end
			Revelation.suivante()
		end).LayoutOrder = 4
	end
	Ui.rebond(infos)
end

-- Œuf ouvert au zoo : l'éclosion, puis le nom quand le nuage s'est dissipé.
local function montrer(data)
	enCours = true
	Ui.fermer(true)
	local scene = Cinematique.deballer(data)
	while scene and not scene.fini and Scene.actuelle() == scene do
		task.wait()
	end
	if Ui.enChasse then
		enCours = false -- parti au canon entre-temps : l'animal est déjà dans sa barre
		return
	end
	fiche(data, if scene and Scene.actuelle() == scene then scene else nil)
end

function Revelation.suivante()
	if not enCours and #file > 0 and not Ui.enChasse then
		task.spawn(montrer, table.remove(file, 1))
	end
end

function Revelation.ajouter(data)
	if data.chasse then
		eclos = data
		-- le temps que le nuage se dissipe (fin de Cinematique.tirage)
		task.delay(Reglages.PAUSE_PRISE, function()
			if eclos ~= data or not Ui.enChasse then
				return
			end
			local scene = Cinematique.tirageEnCours()
			local limite = os.clock() + 3
			while scene and not scene.fini and os.clock() < limite and Cinematique.tirageEnCours() == scene do
				task.wait() -- on ne couvre pas le nuage
			end
			if eclos ~= data or not Ui.enChasse then
				return
			end
			scene = Cinematique.tirageEnCours()
			fiche(data, scene)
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
		if Ui.etat.lancers == 1 then
			Inventaire.tenir(eclos.id) -- premier animal : déjà dans les mains, le tutoriel montre où le poser
		else
			annoncer(eclos)
		end
		eclos = nil
	end
	Revelation.suivante()
end

return Revelation
