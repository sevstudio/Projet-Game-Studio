--!strict
--[[
	Rôle    : armoires où se cacher (chiffres : Shared/Cachettes). Le serveur seul décide.
	          Entrer : le corps est ancré dans l'armoire, l'attribut « Cache » du Player donne au client la place de
	          ses yeux, et Monstre/Perception l'ignore. Sortir : touche du client (SortirCachette), plus d'air
	          (il tousse : bruit), ou le monstre.
	          Le monstre ouvre l'armoire quand il est devant : toujours s'il a vu le joueur entrer, sinon selon le
	          mode, une fois par passage, et seulement pendant qu'il fouille ou va voir un bruit. Les portes
	          tremblent d'abord : sortir à ce moment sauve parfois. Pris : le corps est posé devant lui et la règle
	          de contact normale (MonstreIA) fait le reste. Même règle pour un joueur devenu le monstre.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29 (modifié : 2026-12-29, portée réelle de la toux, CauseReperage)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Shared")
local R = require(Partage:WaitForChild("Cachettes"))
local Modes = require(Partage:WaitForChild("Modes"))
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))
local Pilotage = require(script.Parent:WaitForChild("Monstre"):WaitForChild("Pilotage"))

local PERIODE = 0.1

local bruitMonstre = EvenementsServeur.obtenir().bruitMonstre
local monstre = workspace:WaitForChild("MonstreRodin")
local racineMonstre = monstre:WaitForChild("HumanoidRootPart") :: BasePart

type Armoire = {
	modele: Model,
	dedans: CFrame,          -- le corps du joueur, tourné vers la pièce
	yeux: CFrame,
	devant: Vector3,         -- au sol, là où l'on ressort
	invite: ProximityPrompt,
	occupant: Player?,
	personnage: Model?,
	fin: number,             -- plus d'air (os.clock)
	vu: boolean,             -- le monstre l'a vu entrer
	tire: boolean,           -- hasard déjà tiré pour ce passage du monstre
	fouille: number?,        -- os.clock() du début des portes qui tremblent
}
local armoires: { Armoire } = {}
local prochaine: { [Player]: number } = {} -- quand il pourra se recacher

local paramsVue = RaycastParams.new()
paramsVue.FilterType = Enum.RaycastFilterType.Include
paramsVue.FilterDescendantsInstances = { workspace:WaitForChild("Manoir") }

local function distanceAuMonstre(armoire: Armoire): number
	local ecart = racineMonstre.Position - armoire.devant
	return if math.abs(ecart.Y) > 12 then math.huge else Vector3.new(ecart.X, 0, ecart.Z).Magnitude
end

-- Il l'a vu entrer : il le poursuit, ou il est tourné vers lui sans mur entre eux
local function temoin(joueur: Player, armoire: Armoire): boolean
	if monstre:GetAttribute("Present") ~= true then
		return false
	elseif monstre:GetAttribute("CibleId") == joueur.UserId then
		return true
	end
	local yeux = racineMonstre.Position + Vector3.yAxis * 4
	local vers = armoire.devant + Vector3.yAxis * 4 - yeux
	return vers.Magnitude < R.DISTANCE_TEMOIN * Modes.courant().vue and racineMonstre.CFrame.LookVector:Dot(vers.Unit) > 0.5
		and workspace:Raycast(yeux, vers, paramsVue) == nil
end

local function arreterFouille(armoire: Armoire)
	if armoire.fouille then
		armoire.fouille = nil
		armoire.modele:SetAttribute(R.ATTRIBUT_SECOUE, nil)
		monstre:SetAttribute(R.ATTRIBUT_FOUILLE, nil)
	end
end

-- Libère l'armoire. « ou » : où poser le corps (nil : devant l'armoire)
local function sortir(armoire: Armoire, ou: CFrame?)
	local joueur, personnage = armoire.occupant, armoire.personnage
	armoire.occupant, armoire.personnage = nil, nil
	arreterFouille(armoire)
	armoire.invite.Enabled = true
	if not joueur then
		return
	end
	prochaine[joueur] = os.clock() + R.DELAI_RETOUR
	joueur:SetAttribute(R.ATTRIBUT, nil)
	joueur:SetAttribute(R.ATTRIBUT_FIN, nil)
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if personnage and racine and racine:IsA("BasePart") and joueur.Character == personnage then
		personnage:PivotTo(ou or CFrame.lookAt(armoire.devant, armoire.devant + armoire.dedans.LookVector) + Vector3.yAxis * 3.2)
		racine.Anchored = false
	end
end

local function entrer(armoire: Armoire, joueur: Player)
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	local humanoid = personnage and personnage:FindFirstChildOfClass("Humanoid")
	if armoire.occupant or not (personnage and racine and racine:IsA("BasePart") and humanoid and humanoid.Health > 0)
		or racine.Anchored -- déjà pris, déjà caché, ou sur un écran de fin
		or joueur:GetAttribute("EnJeu") ~= true or joueur:GetAttribute("EstMonstre") == true or joueur:GetAttribute(R.ATTRIBUT) ~= nil
		or workspace:GetAttribute("PorteOuverte") == true or workspace:GetAttribute("ManchePhase") == "pause"
		or (racine.Position - armoire.dedans.Position).Magnitude > R.DISTANCE + 6 then
		return
	end
	if os.clock() < (prochaine[joueur] or 0) then
		Evenements.AnnonceMonstre:FireClient(joueur, "Reprends ton souffle avant de te recacher.")
		return
	end
	armoire.vu = temoin(joueur, armoire)
	armoire.occupant, armoire.personnage = joueur, personnage
	armoire.fin = os.clock() + R.DUREE_MAX
	armoire.tire, armoire.fouille = false, nil
	armoire.invite.Enabled = false
	humanoid:UnequipTools()
	racine.AssemblyLinearVelocity = Vector3.zero
	racine.Anchored = true
	personnage:PivotTo(armoire.dedans)
	joueur:SetAttribute(R.ATTRIBUT_FIN, workspace:GetServerTimeNow() + R.DUREE_MAX)
	joueur:SetAttribute(R.ATTRIBUT, armoire.yeux)
	if armoire.vu then
		bruitMonstre:Fire(armoire.devant, R.DISTANCE_TEMOIN) -- il perd sa cible de vue, mais sait où aller
	end
end

-- Le monstre devant une armoire occupée
local function surveiller(armoire: Armoire, joueur: Player, maintenant: number)
	local parJoueur = Pilotage.pilote() ~= nil
	local distance = distanceAuMonstre(armoire)
	local pres = distance < (if parJoueur then R.DISTANCE_FOUILLE_JOUEUR else R.DISTANCE_FOUILLE)
	local cible = monstre:GetAttribute("CibleId")
	if not pres or (type(cible) == "number" and cible ~= 0 and cible ~= joueur.UserId) then
		arreterFouille(armoire) -- parti, ou quelqu'un d'autre l'occupe
		if distance > R.DISTANCE_FOUILLE + 5 then
			armoire.tire = false
		end
		return
	end
	if not armoire.fouille then
		local ouvre = parJoueur or armoire.vu
		if not ouvre and not armoire.tire then
			local etat = monstre:GetAttribute("Etat")
			if etat == "recherche" or etat == "enquete" then
				armoire.tire = true
				ouvre = math.random() < Modes.courant().fouilleArmoires
			end
		end
		if not ouvre then
			return
		end
		armoire.fouille = maintenant
		armoire.modele:SetAttribute(R.ATTRIBUT_SECOUE, true)
		if not parJoueur then
			monstre:SetAttribute(R.ATTRIBUT_FOUILLE, armoire.dedans.Position)
		end
	elseif maintenant - armoire.fouille > (if armoire.vu and not parJoueur then R.DUREE_FOUILLE_VU else R.DUREE_FOUILLE) then
		-- trouvé : arraché de l'armoire, posé à portée de contact
		local vers = (armoire.devant - racineMonstre.Position) * Vector3.new(1, 0, 1)
		local place = racineMonstre.Position + (if vers.Magnitude > 2.5 then vers.Unit * 2.5 else vers)
		place = Vector3.new(place.X, armoire.devant.Y + 3.2, place.Z)
		joueur:SetAttribute("CauseReperage", "armoire")
		sortir(armoire, CFrame.lookAt(place, place - armoire.dedans.LookVector))
	end
end

local function preparer(modele: Instance)
	if modele.Name ~= R.NOM_MODELE or not modele:IsA("Model") then
		return
	end
	local piece = modele:FindFirstChildWhichIsA("BasePart", true)
	if not piece then
		return
	end
	local boite, taille = modele:GetBoundingBox()
	local sens = modele:GetPivot().LookVector -- les portes regardent la pièce (outils-studio/PoserArmoires)
	local profondeur = math.abs(boite:VectorToObjectSpace(sens):Dot(taille)) / 2
	local sol = boite.Position - Vector3.yAxis * taille.Y / 2
	local yeux = sol + Vector3.yAxis * 5.2 + sens * (profondeur + 0.15) -- juste devant la fente des portes
	local attache = Instance.new("Attachment")
	attache.Name = "Cachette"
	attache.Parent = piece
	attache.WorldPosition = sol + Vector3.yAxis * 4.5 + sens * profondeur
	local invite = Instance.new("ProximityPrompt")
	invite.Style = Enum.ProximityPromptStyle.Custom -- dessinée par client/Interface/Invites
	invite.Name = "SeCacher"
	invite.ActionText = "Se cacher"
	invite.ObjectText = "Armoire"
	invite.HoldDuration = R.MAINTIEN
	invite.MaxActivationDistance = R.DISTANCE
	invite.RequiresLineOfSight = false
	invite.Parent = attache
	local armoire: Armoire = {
		modele = modele,
		dedans = CFrame.lookAt(sol + Vector3.yAxis * 3.6, sol + Vector3.yAxis * 3.6 + sens),
		yeux = CFrame.lookAt(yeux, yeux + sens),
		devant = sol + sens * R.RECUL,
		invite = invite, occupant = nil, personnage = nil, fin = 0, vu = false, tire = false, fouille = nil,
	}
	table.insert(armoires, armoire)
	invite.Triggered:Connect(function(joueur)
		entrer(armoire, joueur)
	end)
end
for _, modele in workspace:WaitForChild("Mobilier"):GetDescendants() do
	preparer(modele)
end

Evenements.SortirCachette.OnServerEvent:Connect(function(joueur: Player)
	for _, armoire in armoires do
		if armoire.occupant == joueur then
			sortir(armoire)
		end
	end
end)
Players.PlayerRemoving:Connect(function(joueur)
	prochaine[joueur] = nil
end)

while true do
	local maintenant = os.clock()
	local finCinematique = workspace:GetAttribute("CinematiqueFin")
	local pause = type(finCinematique) == "number" and workspace:GetServerTimeNow() < finCinematique
	for _, armoire in armoires do
		local joueur, personnage = armoire.occupant, armoire.personnage
		if not joueur then
			continue
		end
		local humanoid = personnage and personnage:FindFirstChildOfClass("Humanoid")
		if joueur.Parent ~= Players or joueur.Character ~= personnage or not humanoid or humanoid.Health <= 0
			or joueur:GetAttribute("EnJeu") ~= true or workspace:GetAttribute("PorteOuverte") == true
			or workspace:GetAttribute("ManchePhase") == "pause" then -- Chasse : fin de manche
			sortir(armoire)
		elseif pause then
			armoire.fin += PERIODE -- cinématique : l'air ne baisse pas, personne n'est pris
			joueur:SetAttribute(R.ATTRIBUT_FIN, workspace:GetServerTimeNow() + armoire.fin - maintenant)
		elseif maintenant >= armoire.fin then
			local devant = armoire.devant
			sortir(armoire)
			bruitMonstre:Fire(devant, R.PORTEE_SORTIE_FORCEE, joueur, R.STADE_SORTIE_FORCEE, "armoire")
			Evenements.AnnonceMonstre:FireClient(joueur, "Plus d'air ! Tu as toussé, il t'a peut-être entendu.")
		else
			humanoid:UnequipTools() -- pas de ménage depuis une armoire
			if monstre:GetAttribute("Present") == true then
				surveiller(armoire, joueur, maintenant)
			end
		end
	end
	task.wait(PERIODE)
end
