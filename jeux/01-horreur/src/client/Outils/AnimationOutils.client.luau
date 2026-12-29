--!strict
--[[
	Rôle    : fait bouger le haut du corps du joueur local quand il utilise un outil (coup de
	          balai à deux mains, va-et-vient de l'aspirateur), en version sol ou mur selon
	          l'attribut TypeCible posé par le serveur sur l'outil.
	          - le serveur pose l'attribut « EnUtilisation » sur le Tool : il décide seul ;
	          - ici on joue (ou on arrête) une animation générée à l'exécution à partir de
	            FormesAnimation, sur l'Animator du personnage local.
	          Les animations jouées par le propriétaire du personnage sont répliquées par Roblox :
	          les autres joueurs voient donc aussi le mouvement, sans code supplémentaire.
	          Filet de sécurité : RegisterKeyframeSequence donne un ID temporaire, prévu par Roblox pour
	          l'aperçu ; il peut ne pas se charger hors de Studio, ou l'Animator arriver en retard. On
	          réessaie ESSAIS fois ; tant que la piste n'est pas chargée, les mêmes poses sont écrites
	          directement sur les articulations (Transform, dans PreSimulation : après l'Animator, avant
	          la physique). Ce repli n'est vu que par le joueur lui-même.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24 (corps entier, sol / mur : 2026-11-25 ; nouveaux essais et repli, « Doucement » : 2026-12-29)
]]

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Outils")
local Definitions = require(Partage:WaitForChild("DefinitionsOutils") :: ModuleScript)
local Formes = require(script.Parent:WaitForChild("FormesAnimation") :: ModuleScript)

local Reglages = Definitions.Reglages
local DOUX = require(ReplicatedStorage.Shared:WaitForChild("Taches"):WaitForChild("ReglagesTaches") :: ModuleScript).DOUX

local FONDU_ENTREE = 0.15
local FONDU_SORTIE = 0.2
local ESSAIS = 4          -- chargements tentés à chaque nettoyage...
local DELAI_ESSAI = 0.5   -- ... et secondes entre deux

type Forme = Formes.Forme

local joueur = Players.LocalPlayer

-- ===== Fabrication de l'animation =====

local idsEnregistres: { [string]: string } = {} -- nom de forme -> contenu enregistré

-- Une Pose par os, de la racine à la main : les os sans mouvement ont un poids de 0.
local function creerPose(nom: string, parent: Instance, poids: number, cframe: CFrame?): Pose
	local pose = Instance.new("Pose")
	pose.Name = nom
	pose.Weight = poids
	pose.EasingStyle = Enum.PoseEasingStyle.Cubic
	pose.EasingDirection = Enum.PoseEasingDirection.InOut
	if cframe then
		pose.CFrame = cframe
	end
	pose.Parent = parent
	return pose
end

local function construireSequence(forme: Forme): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = "AnimationOutil"
	sequence.Loop = true
	sequence.Priority = Enum.AnimationPriority.Action -- passe devant la pose « outil en main »
	for _, cle in forme.cles do
		local image = Instance.new("Keyframe")
		image.Time = cle.temps
		local racine = creerPose("HumanoidRootPart", image, 0, nil)
		local bassin = creerPose("LowerTorso", racine, 0, nil)
		-- Les jambes ne sont pas dans la séquence : la marche continue de les animer
		local torse = creerPose("UpperTorso", bassin, 1, cle.taille)
		local brasD = creerPose("RightUpperArm", torse, 1, cle.epauleD)
		creerPose("RightLowerArm", brasD, 1, cle.coudeD)
		local brasG = creerPose("LeftUpperArm", torse, 1, cle.epauleG)
		creerPose("LeftLowerArm", brasG, 1, cle.coudeG)
		creerPose("Head", torse, 1, cle.cou)
		image.Parent = sequence
	end
	return sequence
end

-- Enregistre la forme une seule fois ; nil si l'enregistrement échoue
local function idPourForme(nomForme: string): string?
	local connu = idsEnregistres[nomForme]
	if connu then
		return connu
	end
	local forme = Formes[nomForme]
	if not forme then
		return nil
	end
	local sequence = construireSequence(forme)
	local ok, resultat = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	end)
	sequence:Destroy()
	if not ok then
		warn("AnimationOutils : enregistrement impossible pour " .. nomForme .. " : " .. tostring(resultat))
		return nil
	end
	idsEnregistres[nomForme] = resultat
	return resultat
end

-- ===== Suivi du personnage et de l'outil =====

local pistes: { [string]: AnimationTrack } = {}  -- pistes chargées sur l'Animator courant
local pisteActive: AnimationTrack? = nil
local outilSuivi: Tool? = nil
local connexionsOutil: { RBXScriptConnection } = {}
local connexionsPerso: { RBXScriptConnection } = {}
local personnageCourant: Model? = nil

local function deconnecter(liste: { RBXScriptConnection })
	for _, c in liste do
		c:Disconnect()
	end
	table.clear(liste)
end

-- ===== Repli : les poses de FormesAnimation écrites sur les articulations =====

local ARTICULATIONS = { -- clé de la pose -> { partie, articulation }
	epauleD = { "RightUpperArm", "RightShoulder" },
	coudeD = { "RightLowerArm", "RightElbow" },
	epauleG = { "LeftUpperArm", "LeftShoulder" },
	coudeG = { "LeftLowerArm", "LeftElbow" },
	taille = { "UpperTorso", "Waist" },
	cou = { "Head", "Neck" },
}

-- Les deux clés autour de l'instant t du cycle, et l'avancement (0..1) entre elles
local function clesAutour(forme: Forme, t: number): (Formes.Cle, Formes.Cle, number)
	local instant = t % forme.duree
	for i = 1, #forme.cles - 1 do
		local a, b = forme.cles[i], forme.cles[i + 1]
		if instant <= b.temps then
			return a, b, (instant - a.temps) / (b.temps - a.temps)
		end
	end
	local derniere = forme.cles[#forme.cles]
	return derniere, derniere, 0
end
do -- auto-vérification
	local f = Formes.Balayage
	local a, b, p = clesAutour(f, f.duree * 1.125)
	assert(a == f.cles[1] and b == f.cles[2] and math.abs(p - 0.5) < 1e-3, "AnimationOutils.clesAutour")
end

local repli: RBXScriptConnection? = nil
local vitesse = 1 -- « Doucement » : gestes plus lents
local formeDemandee: string? = nil -- forme en cours ; change ou nil : les essais de chargement s'arrêtent

local function arreterRepli()
	if repli then
		repli:Disconnect()
		repli = nil
	end
end

local function lancerRepli(nomForme: string)
	arreterRepli()
	local forme = Formes[nomForme]
	local personnage = personnageCourant
	if not (forme and personnage) then
		return
	end
	local articulations: { [string]: any } = {}
	for nom, chemin in ARTICULATIONS do
		local partie = personnage:FindFirstChild(chemin[1])
		local articulation = partie and partie:FindFirstChild(chemin[2])
		if articulation and (articulation:IsA("AnimationConstraint") or articulation:IsA("Motor6D")) then
			articulations[nom] = articulation
		end
	end
	local t = 0
	repli = RunService.PreSimulation:Connect(function(dt: number)
		t += dt * vitesse
		local a, b, p = clesAutour(forme, t)
		local avance = TweenService:GetValue(p, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
		local poids = math.min(1, t / FONDU_ENTREE)
		for nom, articulation in articulations do
			local pose = (a :: any)[nom]:Lerp((b :: any)[nom], avance)
			articulation.Transform = articulation.Transform:Lerp(pose, poids)
		end
	end)
end

local function arreterPiste()
	formeDemandee = nil
	arreterRepli()
	if pisteActive then
		pisteActive:Stop(FONDU_SORTIE)
		pisteActive = nil
	end
end

local function obtenirPiste(nomForme: string): AnimationTrack?
	local existante = pistes[nomForme]
	if existante then
		return existante
	end
	local personnage = personnageCourant
	local humanoide = if personnage then personnage:FindFirstChildOfClass("Humanoid") else nil
	local animator = if humanoide then humanoide:FindFirstChildOfClass("Animator") else nil
	if not animator then
		return nil
	end
	local id = idPourForme(nomForme)
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, piste = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	animation:Destroy()
	if not ok then
		warn("AnimationOutils : LoadAnimation a échoué : " .. tostring(piste))
		return nil
	end
	piste.Priority = Enum.AnimationPriority.Action
	piste.Looped = true
	pistes[nomForme] = piste
	return piste
end

-- Joue la piste dès qu'elle est vraiment chargée (Length > 0) ; en attendant, ou si elle ne charge jamais : le repli
local function jouer(nomForme: string)
	formeDemandee = nomForme
	local function essayer(): boolean
		local piste = obtenirPiste(nomForme)
		if not piste or piste.Length <= 0 then
			return false
		end
		arreterRepli()
		piste:Play(FONDU_ENTREE)
		piste:AdjustSpeed(vitesse)
		pisteActive = piste
		return true
	end
	if essayer() then
		return
	end
	lancerRepli(nomForme)
	local personnage = personnageCourant
	task.spawn(function()
		for _ = 1, ESSAIS do
			task.wait(DELAI_ESSAI)
			if formeDemandee ~= nomForme or personnageCourant ~= personnage or essayer() then
				return
			end
		end
		pistes[nomForme] = nil -- prochain nettoyage : nouvel enregistrement, nouveau chargement
		idsEnregistres[nomForme] = nil
	end)
end

-- Joue ou arrête selon l'attribut posé par le serveur
local function mettreAJour()
	local tool = outilSuivi
	vitesse = if tool and tool:GetAttribute(DOUX.ATTRIBUT) == true then DOUX.LENTEUR else 1
	if pisteActive then
		pisteActive:AdjustSpeed(vitesse)
	end
	if not tool or tool.Parent ~= personnageCourant then
		arreterPiste()
		return
	end
	local definition = Definitions.obtenir(tool:GetAttribute(Reglages.ATTRIBUT_OUTIL))
	local actif = tool:GetAttribute(Reglages.ATTRIBUT_EN_UTILISATION) == true
	if not (actif and definition) then
		arreterPiste()
		return
	end
	-- Tache murale (le serveur pose TypeCible sur l'outil) : version « Mur » si elle existe
	local nomForme = definition.animation
	if tool:GetAttribute(Reglages.ATTRIBUT_TYPE_CIBLE) == "Mur" and Formes[nomForme .. "Mur"] then
		nomForme ..= "Mur"
	end
	if formeDemandee ~= nomForme then
		arreterPiste()
		jouer(nomForme)
	end
end

local function oublierOutil()
	arreterPiste()
	deconnecter(connexionsOutil)
	outilSuivi = nil
end

local function suivreOutil(tool: Tool)
	if tool == outilSuivi then
		return
	end
	oublierOutil()
	outilSuivi = tool
	table.insert(connexionsOutil, tool:GetAttributeChangedSignal(Reglages.ATTRIBUT_EN_UTILISATION):Connect(mettreAJour))
	table.insert(connexionsOutil, tool:GetAttributeChangedSignal(Reglages.ATTRIBUT_TYPE_CIBLE):Connect(mettreAJour))
	table.insert(connexionsOutil, tool:GetAttributeChangedSignal(DOUX.ATTRIBUT):Connect(mettreAJour))
	mettreAJour()
end

local function lierPersonnage(personnage: Model)
	if joueur.Character ~= personnage or personnageCourant == personnage then
		return
	end
	oublierOutil()
	deconnecter(connexionsPerso)
	table.clear(pistes) -- les pistes appartiennent à l'ancien Animator
	personnageCourant = personnage

	table.insert(connexionsPerso, personnage.ChildAdded:Connect(function(enfant: Instance)
		if enfant:IsA("Tool") then
			suivreOutil(enfant)
		end
	end))
	table.insert(connexionsPerso, personnage.ChildRemoved:Connect(function(enfant: Instance)
		if enfant == outilSuivi then
			oublierOutil()
		end
	end))
	local deja = personnage:FindFirstChildOfClass("Tool")
	if deja then
		suivreOutil(deja)
	end
end

joueur.CharacterRemoving:Connect(function(personnage: Model)
	if personnageCourant == personnage then
		oublierOutil()
		deconnecter(connexionsPerso)
		table.clear(pistes)
		personnageCourant = nil
	end
end)
joueur.CharacterAdded:Connect(lierPersonnage)
if joueur.Character then
	task.defer(lierPersonnage, joueur.Character)
end
