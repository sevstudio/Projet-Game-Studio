--!strict
--[[
	Rôle    : grades de ménage (barème : Shared/Grades). Compte les points de chaque joueur (tache finie, partie
	          gagnée), les sauvegarde (DataStore « GradesMenage », clé Joueur_<UserId>) et publie deux attributs
	          du Player : PointsMenage (total) et PointsPartie (gagnés ici). Rien ne vient du client.
	          Dans le lobby, un titre au-dessus de la tête ; dans le manoir non (il trahirait une proie devant un
	          joueur monstre). Le balai porte une lueur de la couleur du grade à partir du deuxième.
	          On n'écrit que ce qui a été gagné depuis la dernière écriture (addition dans UpdateAsync) : deux
	          serveurs ne peuvent pas s'effacer l'un l'autre.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Grades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Grades"))
local Modes = require(ReplicatedStorage.Shared:WaitForChild("Modes"))
local OUTIL_DE_DEPART = require(ReplicatedStorage.Shared:WaitForChild("Outils"):WaitForChild("DefinitionsOutils")).Reglages.OUTIL_DE_DEPART
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))

local ESSAIS = 3
local okMagasin, magasin = pcall(DataStoreService.GetDataStore, DataStoreService,
	"GradesMenage" .. (if RunService:IsStudio() then "_Studio" else ""))

local aEcrire: { [number]: number } = {} -- points gagnés pas encore sauvegardés, par UserId
local ecritures = 0

-- Total après avoir ajouté « gain » à ce qui est stocké (tout ce qui n'est pas un nombre propre compte pour 0)
local function additionner(ancien: unknown, gain: number): number
	local base = if type(ancien) == "number" and ancien == ancien and ancien >= 0 then ancien else 0
	return math.floor(base + gain)
end
assert(additionner(nil, 10) == 10 and additionner(5, 10) == 15 and additionner("x", 3) == 3, "Grades.additionner faux")

local function sauvegarder(userId: number)
	local gain = aEcrire[userId]
	if not gain or gain <= 0 or not okMagasin then
		return
	end
	aEcrire[userId] = nil -- retiré avant d'écrire : ce qui est gagné pendant l'écriture partira à la suivante
	ecritures += 1
	local ecrit = false
	for essai = 1, ESSAIS do
		-- shortcut: une écriture réussie mais annoncée ratée compterait le gain deux fois ; sans gravité pour un titre
		local ok, err = pcall(function()
			(magasin :: DataStore):UpdateAsync("Joueur_" .. userId, function(ancien)
				return additionner(ancien, gain), { userId }
			end)
		end)
		if ok then
			ecrit = true
			break
		end
		warn(("Grades : sauvegarde ratée (essai %d) : %s"):format(essai, tostring(err)))
		if essai < ESSAIS then
			task.wait(essai * 2)
		end
	end
	if not ecrit then
		aEcrire[userId] = (aEcrire[userId] or 0) + gain
	end
	ecritures -= 1
end

-- ===== Titre au-dessus de la tête (lobby) =====
local function titrer(joueur: Player)
	local tete = joueur.Character and joueur.Character:FindFirstChild("Head")
	local ancien = tete and tete:FindFirstChild("Grade")
	if ancien then
		ancien:Destroy()
	end
	local points = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
	if not tete or type(points) ~= "number" or joueur:GetAttribute("DansLeManoir") == true then
		return
	end
	local grade = Grades.LISTE[Grades.rang(points)]
	local panneau = Instance.new("BillboardGui")
	panneau.Name = "Grade"
	panneau.Size = UDim2.fromOffset(180, 24)
	panneau.StudsOffset = Vector3.new(0, 2.6, 0)
	panneau.MaxDistance = 45
	panneau.LightInfluence = 0
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.Font = Enum.Font.SpecialElite
	texte.TextSize = 16
	texte.TextColor3 = grade.couleur
	texte.TextStrokeTransparency = 0.2
	texte.Text = grade.nom
	texte.Parent = panneau
	panneau.Parent = tete
end

-- ===== Lueur du balai =====
local function lustrer(joueur: Player, outil: Instance)
	local points = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
	local rang = if type(points) == "number" then Grades.rang(points) else 1
	local poignee = outil:FindFirstChild("Handle")
	if not outil:IsA("Tool") or outil:GetAttribute("Outil") ~= OUTIL_DE_DEPART or rang < 2 or not poignee or poignee:FindFirstChild("LueurGrade") then
		return
	end
	local lueur = Instance.new("ParticleEmitter")
	lueur.Name = "LueurGrade"
	lueur.Color = ColorSequence.new(Grades.LISTE[rang].couleur)
	lueur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	lueur.LightEmission = 0.6
	lueur.Rate = 3 + rang * 2
	lueur.Lifetime = NumberRange.new(0.6, 1.2)
	lueur.Speed = NumberRange.new(0.3, 1)
	lueur.SpreadAngle = Vector2.new(180, 180)
	lueur.Parent = poignee
end

-- ===== Points =====
local function gagner(joueur: Player, points: number)
	if workspace:GetAttribute("PartieTest") == true and not RunService:IsStudio() then
		return -- commandes de test en ligne : elles ne donnent pas de grade
	end
	aEcrire[joueur.UserId] = (aEcrire[joueur.UserId] or 0) + points
	joueur:SetAttribute(Grades.ATTRIBUT_PARTIE, (joueur:GetAttribute(Grades.ATTRIBUT_PARTIE) :: number? or 0) + points)
	joueur:SetAttribute(Grades.ATTRIBUT_POINTS, (joueur:GetAttribute(Grades.ATTRIBUT_POINTS) :: number? or 0) + points)
end

EvenementsServeur.obtenir().termine.Event:Connect(function(joueur: unknown)
	if typeof(joueur) == "Instance" and joueur:IsA("Player") then
		gagner(joueur, Grades.POINTS_TACHE)
	end
end)

-- Tiré par Vies.server (serveur seulement) : (joueur, est-ce le monstre qui a gagné ?)
local partieGagnee = ServerStorage:FindFirstChild("PartieGagnee") or Instance.new("BindableEvent")
partieGagnee.Name = "PartieGagnee"
partieGagnee.Parent = ServerStorage
;(partieGagnee :: BindableEvent).Event:Connect(function(joueur: Player, monstre: boolean)
	local chasse = workspace:GetAttribute("TypePartie") == "Chasse"
	if monstre then
		if chasse then -- le monstre acheté ne rapporte rien : un grade ne se paie pas
			gagner(joueur, Grades.POINTS_CHASSE_MONSTRE)
		end
	else
		gagner(joueur, if chasse then Grades.POINTS_CHASSE_PROIE else (Grades.POINTS_VICTOIRE :: any)[Modes.courant().nom])
	end
	task.spawn(sauvegarder, joueur.UserId) -- avant le retour au lobby, qui relira le total
end)

-- Total stocké + ce qui attend d'être écrit. nil : lecture ratée.
local function lire(joueur: Player): number?
	if not okMagasin then
		return nil
	end
	local ok, valeur = pcall(function()
		return (magasin :: DataStore):GetAsync("Joueur_" .. joueur.UserId)
	end)
	return if ok then additionner(valeur, aEcrire[joueur.UserId] or 0) else nil
end

local function arrivee(joueur: Player)
	joueur:SetAttribute(Grades.ATTRIBUT_PARTIE, 0)
	local function suivre(personnage: Model)
		personnage.ChildAdded:Connect(function(enfant)
			lustrer(joueur, enfant)
		end)
		personnage:WaitForChild("Head", 10)
		titrer(joueur)
	end
	joueur.CharacterAdded:Connect(suivre)
	if joueur.Character then
		task.spawn(suivre, joueur.Character)
	end
	joueur:GetAttributeChangedSignal(Grades.ATTRIBUT_POINTS):Connect(function()
		titrer(joueur)
	end)
	joueur:GetAttributeChangedSignal("DansLeManoir"):Connect(function()
		titrer(joueur)
	end)
	-- deux lectures : le serveur de partie qu'il quitte peut écrire juste après la première
	for _, attente in { 0, 10 } do
		task.wait(attente)
		if joueur.Parent ~= Players then
			return
		end
		local points = lire(joueur)
		local connu = joueur:GetAttribute(Grades.ATTRIBUT_POINTS)
		if points and points > (if type(connu) == "number" then connu else -1) then
			joueur:SetAttribute(Grades.ATTRIBUT_POINTS, points)
		end
	end
end
Players.PlayerAdded:Connect(arrivee)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	sauvegarder(joueur.UserId)
end)

game:BindToClose(function()
	for userId in table.clone(aEcrire) do
		task.spawn(sauvegarder, userId)
	end
	local limite = os.clock() + 25 -- Roblox coupe à 30 s
	while ecritures > 0 and os.clock() < limite do
		task.wait(0.2)
	end
end)

while true do
	task.wait(Grades.PERIODE_SAUVEGARDE)
	for userId in table.clone(aEcrire) do
		task.spawn(sauvegarder, userId)
	end
end
