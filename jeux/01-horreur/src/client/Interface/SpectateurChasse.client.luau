--!strict
--[[
	Rôle    : inscrit à la Chasse pendant qu'une manche se joue déjà (attribut « Chasse » sans « DansLeManoir ») : on
	          la regarde. La caméra suit une proie ; « Suivant » en change, « Au lobby » rend la caméra (on reste
	          inscrit), « Regarder la manche » y retourne, « Quitter la chasse » désinscrit. Le personnage attend au lobby, immobile
	          tant qu'on regarde. Le monstre n'est pas proposé : un spectateur pourrait dire où il est.
	          Ne décide rien : Chasse.server fait entrer les inscrits à la manche suivante. Attribut LOCAL
	          « Regarde » : lumière du manoir (Eclairage, Intro).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent:WaitForChild("ElementsInterface"))

local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "SpectateurChasse"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 9
ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Enabled = false

local barre = Instance.new("Frame")
barre.Name = "Barre"
barre.AnchorPoint = Vector2.new(0.5, 1)
barre.Position = UDim2.new(0.5, 0, 1, -14)
barre.Size = UDim2.fromOffset(500, 96)
barre.BackgroundTransparency = 1
barre.Parent = ecran
E.adapter(barre, 860, 400) -- entre le joystick et le bouton de saut

local nom = E.texteCentre(barre, "Nom", 0.16, 0.3, E.POLICE_FORTE, 14, 24)
nom.TextStrokeTransparency = 0.3
local suivant = E.bouton(barre, "Suivant", "Suivant", UDim2.new(0, 65, 1, -29), UDim2.fromOffset(130, 58))
local basculer = E.bouton(barre, "Basculer", "", UDim2.new(), UDim2.new())
local quitter = E.bouton(barre, "Quitter", "Quitter la chasse", UDim2.new(1, -110, 1, -29), UDim2.fromOffset(220, 58))
ecran.Parent = joueur:WaitForChild("PlayerGui")

local cible: Player? = nil
local veut = true -- on regarde d'office ; « Revenir au lobby » vaut jusqu'à la fin de la manche

local function humanoide(j: Player?): Humanoid?
	return if j and j.Character then j.Character:FindFirstChildOfClass("Humanoid") else nil
end

local function regardable(j: Player): boolean
	return j.Parent == Players and j ~= joueur and j:GetAttribute("Chasse") == true and j:GetAttribute("EnJeu") == true
		and j:GetAttribute("EstMonstre") ~= true and humanoide(j) ~= nil
end

-- La proie après « cible » dans l'ordre des joueurs (la première si « cible » n'est plus là), nil s'il n'y en a pas
local function prochaine(): Player?
	local liste = {}
	for _, j in Players:GetPlayers() do
		if j == cible or regardable(j) then
			table.insert(liste, j)
		end
	end
	local depart = table.find(liste, cible :: any) or 0
	for i = 1, #liste do
		local j = liste[(depart + i - 1) % #liste + 1]
		if regardable(j) then
			return j
		end
	end
	return nil
end

local function figer(oui: boolean)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		racine.Anchored = oui
	end
end

local function arreter()
	if joueur:GetAttribute("Regarde") ~= true then
		return
	end
	joueur:SetAttribute("Regarde", nil)
	GuiService.TouchControlsEnabled = true
	figer(false)
	workspace.CurrentCamera.CameraSubject = humanoide(joueur)
end

local function maj()
	local spectateur = joueur:GetAttribute("Chasse") == true and joueur:GetAttribute("DansLeManoir") ~= true
		and workspace:GetAttribute("ManchePhase") == "chasse"
	if not spectateur then
		veut = true
	end
	if cible == nil or not regardable(cible) then
		cible = prochaine()
	end
	ecran.Enabled = spectateur
	local regarde = spectateur and veut and cible ~= nil
	if regarde then
		joueur:SetAttribute("Regarde", true)
		GuiService.TouchControlsEnabled = false -- le personnage ne bouge pas : joystick et saut ne servent à rien
		figer(true)
		local h = humanoide(cible)
		if workspace.CurrentCamera.CameraSubject ~= h then
			workspace.CurrentCamera.CameraSubject = h
		end
		nom.Text = "Tu regardes " .. (cible :: Player).DisplayName
	else
		arreter()
		nom.Text = ""
	end
	suivant.Visible, quitter.Visible = regarde, regarde -- sinon « Quitter » est dans le bandeau (AvisChasse)
	basculer.Position = if regarde then UDim2.new(0, 205, 1, -29) else UDim2.new(0.5, 0, 1, -29)
	basculer.Size = UDim2.fromOffset(if regarde then 130 else 260, 58)
	;(basculer:FindFirstChild("Libelle") :: TextLabel).Text = if regarde then "Au lobby" else "Regarder la manche"
end

suivant.Activated:Connect(function()
	cible = prochaine()
	maj()
end)
basculer.Activated:Connect(function()
	veut = not veut
	maj()
end)
quitter.Activated:Connect(function()
	(ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("ChoixFin") :: RemoteEvent):FireServer("Lobby")
end)
joueur:GetAttributeChangedSignal("DansLeManoir"):Connect(maj) -- entrée au manoir : la caméra revient tout de suite
while true do
	maj()
	task.wait(0.2)
end
