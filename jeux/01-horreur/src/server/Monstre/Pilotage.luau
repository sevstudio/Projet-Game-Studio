--!strict
--[[
	Rôle    : un joueur dirige le monstre (achat « Devenir le monstre », server/MonstreJoueur). Le SERVEUR garde le
	          monstre : le client n'envoie qu'une direction et un angle, revérifiés ici ; vitesse, endurance et
	          contacts sont décidés par MonstreIA (état « joueur »). Pas de triche possible sur la vitesse ou les murs.
	          Il le reste jusqu'à la fin de la partie (Vies.server). Le corps du joueur est ancré et rangé sous le
	          manoir, ses outils sont retirés de son inventaire ; tout est rendu s'il redevient joueur. Pendant ce temps il est
	          « Invulnerable » (le monstre ne peut pas l'attraper) et porte l'attribut « EstMonstre ».
	          Un seul pilote à la fois. Module partagé par MonstreIA (qui lit) et MonstreJoueur (qui donne et reprend).
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reglages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Reglages"))

local PROFONDEUR_CACHE = 250 -- comme le monstre avant son apparition (au-dessus de FallenPartsDestroyHeight = -500)

export type Commande = { direction: Vector3, lacet: number, courir: boolean }

local pilote: Player? = nil
local personnage: Model? = nil
local racine: BasePart? = nil
local retour = CFrame.identity -- où remettre le corps du joueur
local outils: { Tool } = {}    -- son balai, son aspirateur : hors de l'inventaire tant qu'il est le monstre
local veutCourir: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- dernière demande de chacun
local cloueJusqua = 0 -- os.clock() : avant, il ne peut pas avancer (mode Chasse)
local commande: Commande = { direction = Vector3.zero, lacet = 0, courir = false }

local Pilotage = {}

-- Direction reçue du client -> direction à plat, de longueur 1 au plus, ou nil si ce n'est pas un vecteur fini
local function nettoyer(direction: unknown): Vector3?
	if typeof(direction) ~= "Vector3" then
		return nil
	end
	local plat = Vector3.new((direction :: Vector3).X, 0, (direction :: Vector3).Z)
	local longueur = plat.Magnitude
	if longueur ~= longueur or longueur == math.huge then
		return nil
	end
	return if longueur > 1 then plat.Unit else plat
end
do -- auto-vérification
	assert(nettoyer("x") == nil and nettoyer(Vector3.new(0 / 0, 0, 0)) == nil and nettoyer(Vector3.new(math.huge, 0, 0)) == nil,
		"Pilotage.nettoyer : accepte n'importe quoi")
	assert((nettoyer(Vector3.new(50, 9, 0)) :: Vector3) == Vector3.xAxis, "Pilotage.nettoyer : direction trop longue")
end

function Pilotage.pilote(): Player?
	return pilote
end

function Pilotage.commande(): Commande
	if os.clock() < cloueJusqua then
		return { direction = Vector3.zero, lacet = commande.lacet, courir = false } -- il peut regarder, pas avancer
	end
	return commande
end

-- Mode Chasse : le monstre reste sur place pendant l'avance laissée aux proies
function Pilotage.clouer(secondes: number)
	cloueJusqua = os.clock() + secondes
end

-- Où le joueur vient de réapparaître (le monstre s'en éloigne ensuite)
function Pilotage.positionRetour(): Vector3
	return retour.Position
end

function Pilotage.prendre(joueur: Player, racineMonstre: BasePart): boolean
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	if pilote or not (perso and r and r:IsA("BasePart")) then
		return false
	end
	pilote, personnage, racine = joueur, perso, r
	retour = perso:GetPivot()
	commande = { direction = Vector3.zero, lacet = math.rad(racineMonstre.Orientation.Y), courir = veutCourir[joueur] == true }
	joueur:SetAttribute("Invulnerable", true)
	local humanoid, sac = perso:FindFirstChildOfClass("Humanoid"), joueur:FindFirstChildOfClass("Backpack")
	if humanoid then
		humanoid:UnequipTools() -- l'outil en main retourne dans le sac
	end
	for _, outil in if sac then sac:GetChildren() else {} do
		if outil:IsA("Tool") then
			outil.Parent = nil
			table.insert(outils, outil)
		end
	end
	r.AssemblyLinearVelocity = Vector3.zero
	r.Anchored = true
	perso:PivotTo(retour - Vector3.yAxis * PROFONDEUR_CACHE)
	joueur.ReplicationFocus = racineMonstre -- le décor se charge autour du monstre, pas du corps rangé
	joueur:SetAttribute("EstMonstre", true)
	return true
end

function Pilotage.rendre()
	local joueur, perso, r = pilote, personnage, racine
	if not joueur then
		return
	end
	pilote, personnage, racine = nil, nil, nil
	-- nouveau personnage : Roblox lui a déjà redonné ses outils (StarterGear), les anciens feraient double
	local sac = joueur.Parent == Players and joueur.Character == perso and joueur:FindFirstChildOfClass("Backpack")
	for _, outil in outils do
		if sac then
			outil.Parent = sac
		else
			outil:Destroy()
		end
	end
	table.clear(outils)
	if joueur.Parent ~= Players then
		return
	end
	joueur:SetAttribute("EstMonstre", nil)
	joueur.ReplicationFocus = nil
	local rendu = retour -- un autre pilote peut commencer pendant le chargement
	local meme = perso and r and r.Parent and joueur.Character == perso
	if meme then
		(perso :: Model):PivotTo(rendu)
	end
	task.spawn(function()
		if meme then
			-- le sol doit être chargé chez lui avant de libérer son corps, sinon il tombe à travers
			pcall(joueur.RequestStreamAroundAsync, joueur, rendu.Position, 5)
			if (r :: BasePart).Parent and pilote ~= joueur and workspace:GetAttribute("PorteOuverte") ~= true then
				(r :: BasePart).Anchored = false
			end
		end
		task.wait(Reglages.INVINCIBILITE_APRES_RETOUR) -- compté une fois libéré : jamais attrapable en étant figé
		-- porte ouverte = écran de victoire : Vies.server garde la main sur Invulnerable
		if joueur.Parent == Players and pilote ~= joueur and workspace:GetAttribute("PorteOuverte") ~= true then
			joueur:SetAttribute("Invulnerable", false)
		end
	end)
end

function Pilotage.diriger(joueur: Player, direction: unknown, lacet: unknown)
	local propre = nettoyer(direction)
	if joueur ~= pilote or not propre or type(lacet) ~= "number" or lacet ~= lacet or math.abs(lacet) > 10 then
		return
	end
	commande.direction, commande.lacet = propre, lacet
end

function Pilotage.courir(joueur: Player, veut: unknown)
	if type(veut) ~= "boolean" then
		return
	end
	veutCourir[joueur] = veut -- gardé même sans piloter : la touche peut déjà être tenue au départ
	if joueur == pilote then
		commande.courir = veut
	end
end

-- Vrai tant que le pilotage peut continuer ; sinon rend le corps et renvoie faux (appelé par MonstreIA)
function Pilotage.verifier(): boolean
	local joueur = pilote
	if not joueur then
		return false
	end
	if joueur.Parent ~= Players or joueur.Character ~= personnage or joueur:GetAttribute("EnJeu") ~= true
		or workspace:GetAttribute("PorteOuverte") == true then
		Pilotage.rendre()
		return false
	end
	return true
end

return Pilotage
