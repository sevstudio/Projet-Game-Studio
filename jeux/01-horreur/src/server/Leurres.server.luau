--!strict
--[[
	Rôle    : leurres : horloges, gramophones, piano, casseroles et boîte à musique attirent le monstre ailleurs.
	          Le serveur pose une invite sur chaque objet de Shared/Leurres, revérifie tout au déclenchement,
	          puis envoie au monstre le même bruit que le nettoyage (MonstreBruit, sans source : personne n'est
	          prévenu qu'il « arrive sur lui »). Une poursuite en cours n'est pas interrompue : il faut l'avoir semé.
	          Un joueur devenu le monstre entend l'objet comme tout le monde, il décide seul.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-29
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Leurres = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Leurres"))
local Evenements = require(script.Parent:WaitForChild("Evenements"))
local EvenementsServeur = require(script.Parent:WaitForChild("Outils"):WaitForChild("EvenementsServeur"))

local bruitMonstre = EvenementsServeur.obtenir().bruitMonstre
local monstre = workspace:WaitForChild("MonstreRodin")

type Objet = { centre: Vector3, invite: ProximityPrompt, pret: number }
local objets: { Objet } = {}
local equipePrete = 0 -- os.clock() à partir duquel l'équipe peut utiliser un autre leurre

-- Invites visibles seulement quand elles servent : monstre réveillé et recharge finie
local function rafraichir()
	local maintenant = os.clock()
	local utile = monstre:GetAttribute("Present") == true and maintenant >= equipePrete
	for _, objet in objets do
		objet.invite.Enabled = utile and maintenant >= objet.pret
	end
end

local function declencher(objet: Objet, leurre: Leurres.Leurre, nom: string, joueur: Player)
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	local maintenant = os.clock()
	if not (racine and racine:IsA("BasePart")) or joueur:GetAttribute("EnJeu") ~= true or joueur:GetAttribute("EstMonstre") == true
		or joueur:GetAttribute("Cache") ~= nil or (racine.Position - objet.centre).Magnitude > Leurres.DISTANCE + 6
		or maintenant < objet.pret or maintenant < equipePrete or monstre:GetAttribute("Present") ~= true then
		return
	end
	objet.pret = maintenant + Leurres.RECHARGE_OBJET
	equipePrete = maintenant + Leurres.RECHARGE_EQUIPE
	rafraichir()
	Evenements.LeurreSonne:FireAllClients(objet.centre, nom, joueur)
	task.wait(leurre.delai)
	for _ = 1, math.max(1, math.floor(leurre.duree / Leurres.PERIODE_BRUIT)) do
		bruitMonstre:Fire(objet.centre, leurre.portee)
		task.wait(Leurres.PERIODE_BRUIT)
	end
end

local function preparer(modele: Instance)
	local leurre = Leurres.TYPES[modele.Name]
	if not leurre or not modele:IsA("Model") then
		return
	end
	local piece = modele.PrimaryPart or modele:FindFirstChildWhichIsA("BasePart", true)
	if not piece then
		return
	end
	local boite, taille = modele:GetBoundingBox()
	-- à hauteur de main, même sur une horloge de 9 studs
	local centre = boite.Position - Vector3.yAxis * math.max(0, taille.Y / 2 - 4)
	local attache = Instance.new("Attachment")
	attache.Name = "Leurre"
	attache.Parent = piece
	attache.WorldPosition = centre
	local invite = Instance.new("ProximityPrompt")
	invite.Style = Enum.ProximityPromptStyle.Custom -- dessinée par client/Interface/Invites
	invite.Name = "Leurre"
	invite.ActionText = leurre.action
	invite.ObjectText = leurre.objet
	invite.HoldDuration = Leurres.MAINTIEN
	invite.MaxActivationDistance = Leurres.DISTANCE
	invite.RequiresLineOfSight = false
	invite.Enabled = false
	invite.Parent = attache
	local objet: Objet = { centre = centre, invite = invite, pret = 0 }
	table.insert(objets, objet)
	invite.Triggered:Connect(function(joueur)
		declencher(objet, leurre, modele.Name, joueur)
	end)
end

for _, modele in workspace:WaitForChild("Mobilier"):GetDescendants() do
	preparer(modele)
end
while true do
	rafraichir()
	task.wait(1)
end
