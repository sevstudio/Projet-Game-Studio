--[[
	Rôle    : le marché : les vendeurs respirent, se tournent vers le joueur et le saluent ; entrer dans
	          le cercle d'un étal ouvre son rayon. La vente (étal « VENDRE ») est dans Inventaire.
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local CollectionService = game:GetService("CollectionService")
local Ui = require(script.Parent.Ui)
local Fenetres = require(script.Parent.Fenetres)

local PROCHE = 24
local OEUFS = 3 -- rayon de l'étal des œufs (shared/Monde)
local vendeurs = {} -- [rig] = { repos : orientation d'origine, salut, proche }

local function racine(): BasePart?
	local c = Ui.joueur.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function preparer(rig: Instance)
	local humain = rig:WaitForChild("Humanoid", 10) :: Humanoid?
	local corps = rig:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humain or not corps or not rig:IsDescendantOf(workspace) then
		return
	end
	local animateur = humain:FindFirstChildOfClass("Animator") or Ui.nouveau("Animator", {}, humain)
	local pistes = {}
	for _, nom in { "idle", "wave" } do
		local id = rig:GetAttribute(nom)
		if id then
			local piste = animateur:LoadAnimation(Ui.nouveau("Animation", { AnimationId = id }))
			piste.Looped = nom == "idle"
			piste.Priority = if nom == "idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Action
			pistes[nom] = piste
		end
	end
	if pistes.idle then
		pistes.idle:Play()
	end
	vendeurs[rig] = { corps = corps, repos = corps.CFrame, salut = pistes.wave, proche = false }
end
CollectionService:GetInstanceAddedSignal("Vendeur"):Connect(preparer)
CollectionService:GetInstanceRemovedSignal("Vendeur"):Connect(function(rig)
	vendeurs[rig] = nil
end)
for _, rig in CollectionService:GetTagged("Vendeur") do
	task.spawn(preparer, rig)
end

local dans: BasePart? = nil -- le cercle où je suis : la fenêtre ne s'ouvre qu'en entrant
while true do
	task.wait(0.15)
	local r = racine()
	if not r or Ui.joueur:GetAttribute("EnChasse") then
		dans = nil
		continue
	end
	for _, v in vendeurs do
		local ecart = (r.Position - v.repos.Position) * Vector3.new(1, 0, 1)
		local proche = ecart.Magnitude < PROCHE
		if proche and not v.proche and v.salut then
			v.salut:Play()
		end
		v.proche = proche
		local vise = if proche and ecart.Magnitude > 2 then CFrame.lookAlong(v.repos.Position, ecart) else v.repos
		v.corps.CFrame = v.corps.CFrame:Lerp(vise, 0.25)
	end
	local ici: BasePart? = nil
	for _, zone in CollectionService:GetTagged("ZoneRayon") do
		local d = (r.Position - zone.Position) * Vector3.new(1, 0, 1)
		if d.Magnitude <= zone.Size.X / 2 and zone:IsDescendantOf(workspace) then
			ici = zone
		end
	end
	if ici ~= dans then
		if dans and Ui.ouverte() == (if dans:GetAttribute("Rayon") == OEUFS then "Boutique d'œufs" else "Matériel") then
			Ui.fermer()
		end
		dans = ici
		if ici and not Ui.ouverte() then
			local rayon = ici:GetAttribute("Rayon")
			if rayon == OEUFS then
				Fenetres.stand()
			else
				Fenetres.boutique(rayon)
			end
		end
	end
end
