--[[
	Rôle    : fait vivre le décor du manoir : fauteuil et berceau qui se balancent par moments (le fauteuil
	          s'arrête net quand on approche), rideaux et balançoire de la cage qui bougent, flammes qui
	          vacillent. Modèles de Workspace.Mobilier reconnus à leur nom.
	          Local et visuel : une seule boucle, seulement près de la caméra, rien si « mouvement réduit ».
	          On repart toujours du CFrame d'origine (pas de dérive). La Brightness des flammes reste à
	          BougiesMonstre : ici on ne touche qu'à leur taille et à la portée (Range) de leur lumière.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))
local Lecteur = require(script.Parent:WaitForChild("Audio"):WaitForChild("Lecteur"))

local BASCULES = Reglages.DECOR_BASCULES
local FLAMMES = { Cheminee = true, TableManger = true, Applique = true, LampeHuile = true, MaisonPoupee = true }

-- Origines par instance : une partie recréée par le streaming en reçoit une neuve, les autres gardent la leur
local origines: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local tailles: { [BasePart]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
local portees: { [PointLight]: number } = setmetatable({}, { __mode = "k" }) :: any

local function origine(partie: BasePart): CFrame
	local cf = origines[partie]
	if not cf then
		cf = partie.CFrame
		origines[partie] = cf
		tailles[partie] = partie.Size
	end
	return cf
end

local function demiHauteur(cf: CFrame, taille: Vector3): number
	return (math.abs(cf.RightVector.Y) * taille.X + math.abs(cf.UpVector.Y) * taille.Y + math.abs(cf.LookVector.Y) * taille.Z) / 2
end

-- Tourne « cf » autour du point et des axes de « axe »
local function autour(axe: CFrame, rotation: CFrame, cf: CFrame): CFrame
	return axe * rotation * axe:ToObjectSpace(cf)
end
do -- auto-vérification : angle nul = origine exacte, et le point d'axe ne bouge pas
	local a, cf = CFrame.new(1, 2, 3), CFrame.new(4, 5, 6)
	assert(autour(a, CFrame.identity, cf).Position:FuzzyEq(cf.Position), "DecorVivant.autour")
	assert(autour(a, CFrame.Angles(1, 0, 0), a).Position:FuzzyEq(a.Position), "DecorVivant.autour : axe")
end

type Etat = {
	phase: number,
	debut: number?,   -- balancement en cours depuis
	duree: number,
	prochain: number, -- prochain balancement
}
local suivis: { [Model]: Etat } = {}

local function pause(r: any): number
	return math.random(r.PAUSE_MIN, r.PAUSE_MAX)
end

local function suivre(objet: Instance)
	if not objet:IsA("Model") then
		return
	end
	local nom = objet.Name
	if BASCULES[nom] or FLAMMES[nom] or nom == "FenetreRideaux" or nom == "CageOiseaux" then
		suivis[objet] = {
			phase = math.random() * 1000,
			debut = nil,
			duree = 0,
			prochain = os.clock() + (if BASCULES[nom] then pause(BASCULES[nom]) else 0),
		}
	end
end

-- Une partie du modèle par son nom (nil tant que le streaming ne l'a pas apportée)
local function partie(modele: Model, nom: string): BasePart?
	local p = modele:FindFirstChild(nom, true)
	return if p and p:IsA("BasePart") then p else nil
end

local function toutes(modele: Model): { BasePart }
	local liste = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(liste, d)
		end
	end
	return liste
end

-- Remet le modèle au repos
local function reposer(modele: Model)
	for _, p in toutes(modele) do
		if origines[p] then
			p.CFrame = origines[p]
			p.Size = tailles[p]
		end
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("PointLight") and portees[d] then
			d.Range = portees[d]
		end
	end
end

local function joueurProche(position: Vector3, rayon: number): boolean
	for _, joueur in Players:GetPlayers() do
		local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
		if racine and racine:IsA("BasePart") and (racine.Position - position).Magnitude < rayon then
			return true
		end
	end
	return false
end

local function grincer(source: BasePart)
	local son = Lecteur.creer(Reglages.DECOR_GRINCEMENT, Lecteur.Effets, source, {
		Volume = Reglages.DECOR_GRINCEMENT_VOLUME,
		RollOffMaxDistance = Reglages.DECOR_GRINCEMENT_DISTANCE,
	})
	if son then
		son:Play()
		Debris:AddItem(son, 10)
	end
end

-- Fauteuil et berceau : au repos, puis un balancement amorti de temps en temps
local function balancer(modele: Model, etat: Etat, r: any, t: number)
	local principale = modele.PrimaryPart
	if not principale then
		return
	end
	local debut = etat.debut
	if not debut then
		if t < etat.prochain or (r.ARRET and joueurProche(principale.Position, r.ARRET)) then
			return
		end
		debut = t
		etat.debut = t
		etat.duree = math.random(r.DUREE_MIN, r.DUREE_MAX)
		if r.GRINCE then
			grincer(principale)
		end
	end
	if t - debut >= etat.duree or (r.ARRET and joueurProche(principale.Position, r.ARRET)) then
		etat.debut = nil
		etat.prochain = t + pause(r)
		reposer(modele)
		return
	end
	-- axe au sol, orienté comme le pivot, calculé depuis l'origine de la partie principale
	local pivot = origine(principale) * principale.PivotOffset
	local parties = toutes(modele)
	local sol = math.huge
	for _, p in parties do
		sol = math.min(sol, origine(p).Position.Y - demiHauteur(origine(p), tailles[p]))
	end
	local axe = pivot.Rotation + Vector3.new(pivot.X, sol, pivot.Z)
	local ecoule = t - debut
	local angle = math.rad(r.ANGLE) * math.min(1, ecoule) * (1 - ecoule / etat.duree)
		* math.sin(ecoule * 2 * math.pi / r.PERIODE)
	local rotation = if r.AXE == "X" then CFrame.Angles(angle, 0, 0) else CFrame.Angles(0, 0, angle)
	for _, p in parties do
		p.CFrame = autour(axe, rotation, origine(p))
	end
end

-- Oscillation permanente autour du haut de la partie
local function pendre(modele: Model, p: BasePart?, angle: number)
	if p then
		local cf = origine(p)
		local axe = modele:GetPivot().Rotation + cf.Position + Vector3.yAxis * demiHauteur(cf, tailles[p])
		p.CFrame = autour(axe, CFrame.Angles(math.rad(angle), 0, 0), cf)
	end
end

local function vaciller(modele: Model, etat: Etat, t: number)
	local flammes = partie(modele, modele.Name .. "Flammes")
	if not flammes then
		return
	end
	local bruit = math.clamp(math.noise(t * Reglages.DECOR_FLAMME_VITESSE, etat.phase) * 2, -1, 1)
	local cf = origine(flammes)
	local taille = tailles[flammes]
	-- cheminée, maison de poupée : flammes à plusieurs hauteurs dans une seule partie, les étirer les décollerait
	local haut = if taille.Y > 1.5 then 1 else 1 + Reglages.DECOR_FLAMME_TAILLE * bruit
	flammes.Size = Vector3.new(taille.X, taille.Y * haut, taille.Z)
	flammes.CFrame = cf * CFrame.new(0, taille.Y * (haut - 1) / 2, 0) -- la base reste en place
	for _, d in flammes:GetDescendants() do
		if d:IsA("PointLight") then
			portees[d] = portees[d] or d.Range
			d.Range = portees[d] * (1 + Reglages.DECOR_FLAMME_PORTEE * bruit)
		end
	end
end

local function animer(modele: Model, etat: Etat, t: number)
	local nom = modele.Name
	local r = BASCULES[nom]
	if r then
		balancer(modele, etat, r, t)
	elseif nom == "FenetreRideaux" then
		local a = t * 2 * math.pi / Reglages.DECOR_RIDEAU_PERIODE + etat.phase
		pendre(modele, partie(modele, "RideauGauche"), Reglages.DECOR_RIDEAU_ANGLE * math.sin(a))
		pendre(modele, partie(modele, "RideauDroit"), Reglages.DECOR_RIDEAU_ANGLE * math.sin(a + 2))
	elseif nom == "CageOiseaux" then
		local a = t * 2 * math.pi / Reglages.DECOR_CAGE_PERIODE + etat.phase
		pendre(modele, partie(modele, "CageBalancoire"), Reglages.DECOR_CAGE_ANGLE * math.sin(a))
	else
		vaciller(modele, etat, t)
	end
end

local mobilier = workspace:WaitForChild("Mobilier")
mobilier.DescendantAdded:Connect(suivre)
mobilier.DescendantRemoving:Connect(function(objet)
	suivis[objet :: any] = nil
end)
for _, objet in mobilier:GetDescendants() do
	suivre(objet)
end

local proches: { [Model]: Etat } = {}
local prochainTri = 0

while true do
	local t = os.clock()
	if t >= prochainTri then
		prochainTri = t + Reglages.DECOR_PERIODE_TRI
		local camera = workspace.CurrentCamera
		local calme = GuiService.ReducedMotionEnabled or Reglages.REDUIRE_EFFETS
		local nouveaux: { [Model]: Etat } = {}
		for modele, etat in suivis do
			if camera and not calme and (modele:GetPivot().Position - camera.CFrame.Position).Magnitude < Reglages.DECOR_PORTEE then
				nouveaux[modele] = etat
			end
		end
		for modele, etat in proches do
			if not nouveaux[modele] then
				etat.debut = nil
				reposer(modele)
			end
		end
		proches = nouveaux
	end
	for modele, etat in proches do
		animer(modele, etat, t)
	end
	task.wait(if next(proches) then 0 else Reglages.DECOR_PERIODE_TRI)
end
