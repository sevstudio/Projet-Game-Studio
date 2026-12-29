--!strict
--[[
	Rôle    : trouve l'objet (portant un tag) que le joueur regarde et peut atteindre.
	          Trois conditions, de la moins chère à la plus chère :
	          1. portée : l'objet est assez près de la tête du joueur ;
	          2. visée : dans un cône autour du regard de la caméra, large de près, plus étroit de loin
	             (au tactile, pas de limite : la mieux visée l'emporte) ;
	          3. pas de mur : un rayon depuis la caméra ET un rayon depuis la tête arrivent à l'objet.
	          Le rayon depuis la tête est celui que le serveur refera : sans lui, le client
	          afficherait des objets que le serveur refuse. Le rayon depuis la caméra évite
	          d'afficher un objet à travers un mur en 3e personne.
	          Ce module ne décide rien : il sert seulement à l'affichage et à la demande.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-11-24 (modifié : 2026-12-29, visée tolérante)
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Outils")
local Types = require(Partage:WaitForChild("Types"))
local LigneDeVue = require(Partage:WaitForChild("LigneDeVue"))

local Reglages = require(Partage:WaitForChild("DefinitionsOutils")).Reglages

local DetecteurVisibilite = {}

export type Options = {
	tag: string,
	portee: number,
	filtre: ((objet: Instance) -> boolean)?,
	penalite: ((objet: Instance) -> number)?, -- radians ajoutés à l'angle : fait passer les autres devant
}

-- Demi-angle du cône à cette distance de la tête
local function coneMax(distance: number, portee: number): number
	local part = if portee > Reglages.DISTANCE_PRES
		then math.clamp((distance - Reglages.DISTANCE_PRES) / (portee - Reglages.DISTANCE_PRES), 0, 1)
		else 0
	return Reglages.ANGLE_PRES + (Reglages.ANGLE_LOIN - Reglages.ANGLE_PRES) * part
end
assert(coneMax(2, 7) == Reglages.ANGLE_PRES and math.abs(coneMax(20, 20) - Reglages.ANGLE_LOIN) < 1e-6
	and coneMax(14, 20) > coneMax(16, 20), "DetecteurVisibilite.coneMax")

-- Un objet porté par un joueur (dans un Tool) ou faisant partie d'un personnage n'est pas ramassable.
local function estSurUnPersonnage(objet: Instance): boolean
	if objet:FindFirstAncestorOfClass("Tool") then
		return true
	end
	local modele = objet:FindFirstAncestorOfClass("Model")
	while modele do
		if modele:FindFirstChildOfClass("Humanoid") then
			return true
		end
		modele = modele:FindFirstAncestorOfClass("Model")
	end
	return false
end

function DetecteurVisibilite.nouveau(options: Options): Types.Detecteur
	local tag = options.tag
	local portee = options.portee
	local filtre = options.filtre
	local penalite = options.penalite

	-- tête du joueur, seulement s'il est vivant
	local function teteVivante(): BasePart?
		local perso = Players.LocalPlayer.Character
		local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
		if not perso or not humanoide or humanoide.Health <= 0 then
			return nil
		end
		local tete = perso:FindFirstChild("Head") or perso:FindFirstChild("HumanoidRootPart")
		return if tete and tete:IsA("BasePart") then tete else nil
	end

	-- objets voulus à portée : objet, centre, distance à la tête
	local function aCote(posTete: Vector3): { { objet: Instance, point: Vector3, distance: number } }
		local liste = {}
		for _, objet in CollectionService:GetTagged(tag) do
			if not objet:IsDescendantOf(workspace) or estSurUnPersonnage(objet) or (filtre and not filtre(objet)) then
				continue
			end
			local point = LigneDeVue.pointCentral(objet)
			local distance = if point then LigneDeVue.distance(objet, posTete) else math.huge
			if point and distance <= portee then
				table.insert(liste, { objet = objet, point = point, distance = distance })
			end
		end
		return liste
	end

	local function chercher(): Instance?
		local tete = teteVivante()
		local camera = workspace.CurrentCamera
		if not tete or not camera then
			return nil
		end
		local posCamera = camera.CFrame.Position
		local regard = camera.CFrame.LookVector
		local posTete = tete.Position
		local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch

		local candidats: { { objet: Instance, score: number } } = {}
		for _, c in aCote(posTete) do
			local versObjet = c.point - posCamera
			local angle = 0 -- objet pile sur la caméra : on le considère en plein centre
			if versObjet.Magnitude > 1e-3 then
				angle = math.acos(math.clamp(regard:Dot(versObjet.Unit), -1, 1))
			end
			if tactile or angle <= coneMax(c.distance, portee) then
				table.insert(candidats, { objet = c.objet, score = angle + (if penalite then penalite(c.objet) else 0) })
			end
		end
		table.sort(candidats, function(a, b)
			return a.score < b.score
		end)

		-- pas de mur : rayon caméra puis rayon tête (les plus chers, en dernier, du mieux visé au moins bien)
		local exclus = LigneDeVue.personnagesJoueurs()
		for _, c in candidats do
			if LigneDeVue.visibleDepuis(posCamera, c.objet, exclus) and LigneDeVue.visibleDepuis(posTete, c.objet, exclus) then
				return c.objet
			end
		end
		return nil
	end

	local function aPortee(): boolean
		local tete = teteVivante()
		if not tete then
			return false
		end
		local exclus = LigneDeVue.personnagesJoueurs()
		for _, c in aCote(tete.Position) do
			if LigneDeVue.visibleDepuis(tete.Position, c.objet, exclus) then
				return true
			end
		end
		return false
	end

	return { chercher = chercher, aPortee = aPortee }
end

return DetecteurVisibilite
