--!strict
--[[
	Rôle    : mode Chasse, tout ce qui s'affiche en haut au centre : la jauge de ménage commune, le temps qui reste
	          et les vies de l'équipe ; puis, entre deux manches, « Début de la chasse dans… », qui a gagné et
	          « Quitter la chasse ». Affiché à tous les inscrits (attribut « Chasse » du joueur), au manoir comme au
	          lobby ; un spectateur garde le bouton pour quitter pendant la manche. Remplace les bougies, le compte des taches (HUD) et le chronomètre, cachés dans ce mode.
	          Ne décide rien : lit les attributs de workspace écrits par Chasse.server.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent:WaitForChild("ElementsInterface"))
local choixFin = ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("ChoixFin") :: RemoteEvent

local joueur = Players.LocalPlayer
local ALERTE = Color3.fromRGB(230, 72, 62) -- plus clair que E.SANG : lisible sur le manoir sombre

local ecran = Instance.new("ScreenGui")
ecran.Name = "AvisChasse"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 8
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Enabled = false

local bandeau = Instance.new("Frame") -- texte à même l'écran, comme le HUD
bandeau.Name = "Bandeau"
bandeau.AnchorPoint = Vector2.new(0.5, 0)
bandeau.Position = UDim2.new(0.5, 0, 0, 6)
bandeau.Size = UDim2.fromOffset(520, 212)
bandeau.BackgroundTransparency = 1
bandeau.Parent = ecran
E.adapter(bandeau, 780, 370)

local function ligne(nom: string, y: number, hauteur: number, police: Enum.Font, maxi: number): TextLabel
	local t = E.texteCentre(bandeau, nom, 0, 0, police, 14, maxi)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, y)
	t.Size = UDim2.new(1, 0, 0, hauteur)
	t.TextStrokeTransparency = 0.3
	return t
end
local infos = ligne("Infos", 0, 28, E.POLICE_FORTE, 24)       -- « 03:12   ·   5 vies »
local compte = ligne("Compte", 50, 24, E.POLICE_TEXTE, 22)    -- « Ménage 7/12 »
local titre = ligne("Titre", 78, 44, E.POLICE_TITRE, 38)
local detail = ligne("Detail", 122, 26, E.POLICE_TEXTE, 24)
titre.TextColor3 = ALERTE
local rail, remplir = E.barre(bandeau, "Jauge", UDim2.new(0.5, -180, 0, 32), UDim2.fromOffset(360, 14), E.CRAIE)

local contour = Instance.new("UIStroke") -- vide, la jauge doit déjà se voir sur les murs sombres
contour.Color, contour.Thickness, contour.Transparency = E.PAPIER, 1.5, 0.35
contour.Parent = rail

local partir = E.bouton(bandeau, "QuitterChasse", "Quitter la chasse", UDim2.new(0.5, 0, 0, 152), UDim2.fromOffset(280, 58))
partir.AnchorPoint = Vector2.new(0.5, 0)
partir.Activated:Connect(function()
	choixFin:FireServer("Lobby") -- pendant qu'on joue : dans le menu Réglages (ColonneGauche)
end)
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function nombre(nom: string): number
	local v = workspace:GetAttribute(nom)
	return if type(v) == "number" then v else 0
end
local function secondes(jusqua: number): number
	return math.max(0, math.ceil(jusqua - workspace:GetServerTimeNow()))
end

local RESULTATS: { [string]: string } = {
	proies = "Le ménage est fait : les proies ont gagné.",
	monstre = "Le monstre a gagné.",
	annulee = "Manche annulée : le monstre ou les proies sont partis.",
}
local function textesPause(phase: any): (string, string)
	if phase ~= "pause" then
		return "En attente", "Il manque un joueur pour lancer la chasse."
	end
	local reste = secondes(nombre("MancheFin"))
	return if reste > 0 then ("Début de la chasse dans : %d s"):format(reste) else "La chasse commence",
		if joueur:GetAttribute("MonstreReserve") == 1 then "Tu seras le monstre."
			else RESULTATS[workspace:GetAttribute("MancheResultat") :: any] or "L'un de vous sera le monstre."
end

local faitsAvant, resteAvant = 0, -1
while true do
	local phase = workspace:GetAttribute("ManchePhase")
	local cinematique = phase ~= "chasse" and workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable
	ecran.Enabled = joueur:GetAttribute("Chasse") == true and not cinematique
	if ecran.Enabled then
		local enManche = phase == "chasse"
		infos.Visible = enManche
		-- au lobby sans regarder la manche : juste le temps, la jauge passerait sur le panneau du cercle
		local jauge = enManche and (joueur:GetAttribute("EnJeu") == true or joueur:GetAttribute("Regarde") == true)
		compte.Visible, rail.Visible = jauge, jauge
		local spectateur = enManche and joueur:GetAttribute("EnJeu") ~= true
		partir.Visible = not enManche or (spectateur and joueur:GetAttribute("Regarde") ~= true) -- en regardant : barre du bas
		if enManche then
			local reste, vies = secondes(nombre("MancheFin")), nombre("ViesEquipe")
			infos.Text = ("%d:%02d   ·   %d %s"):format(reste // 60, reste % 60, vies, if vies > 1 then "vies" else "vie")
			infos.TextColor3 = if reste <= 30 or vies <= 1 then ALERTE else E.PAPIER
			local faits, objectif = nombre("JaugeFaits"), math.max(1, nombre("JaugeObjectif"))
			compte.Text = ("Ménage %d/%d"):format(math.min(faits, objectif), objectif)
			if faits ~= faitsAvant then
				faitsAvant = faits
				remplir(faits / objectif)
				E.rebond(compte, 1.2)
			end
			-- avance laissée aux proies : le monstre est cloué
			local avance = secondes(nombre("MancheDebut"))
			titre.Visible, detail.Visible = avance > 0 or spectateur, avance > 0 or spectateur
			if spectateur then
				titre.Text, detail.Text = "Tu es spectateur", "La manche a déjà commencé : tu joues à la prochaine."
			elseif avance > 0 then
				if avance ~= resteAvant then
					resteAvant = avance
					E.rebond(titre, 1.15)
				end
				local chasseur = joueur:GetAttribute("EstMonstre") == true
				titre.Text = (if chasseur then "Libre dans %d s" else "Il se réveille : %d s"):format(avance)
				detail.Text = if chasseur then "Écoute-les. Attrape-les avant que la jauge soit pleine."
					else "Nettoyez les taches ensemble pour remplir la jauge."
			end
		else
			titre.Visible, detail.Visible = true, true
			titre.Text, detail.Text = textesPause(phase)
			faitsAvant = -1 -- la jauge se redessine à la manche suivante
		end
	end
	task.wait(0.2)
end
