--[[
	Rôle    : animation du personnage par le code : poses (angles par articulation), marche, montée à
	          l'échelle, levée d'haltère. Écrit dans Transform (AnimationConstraint ou Motor6D) après
	          l'Animator ; aucun ID d'animation. R15 d'abord, R6 traduit au mieux (ni coude ni genou).
	Origine : ÉCRIT
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local RunService = game:GetService("RunService")

local Poses = {}

type Pose = { [string]: { number } }

local rad = math.rad

-- Degrés { x, y, z }. x > 0 : membre vers l'avant (ou buste en arrière) ; z écarte : + à droite, - à gauche.
Poses.POSES = {
	debout = {},
	boule = {
		RightHip = { 125, 0, 8 }, LeftHip = { 125, 0, -8 }, RightKnee = { -135, 0, 0 }, LeftKnee = { -135, 0, 0 },
		RightAnkle = { 20, 0, 0 }, LeftAnkle = { 20, 0, 0 }, Waist = { -48, 0, 0 }, Neck = { -38, 0, 0 },
		RightShoulder = { 62, 0, 10 }, LeftShoulder = { 62, 0, -10 }, RightElbow = { 85, 0, 0 }, LeftElbow = { 85, 0, 0 },
	},
	-- le grand X, bras et jambes écartés
	etoile = {
		RightShoulder = { 0, 0, 132 }, LeftShoulder = { 0, 0, -132 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 },
		RightHip = { -8, 0, 38 }, LeftHip = { -8, 0, -38 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 },
		RightAnkle = { -35, 0, 0 }, LeftAnkle = { -35, 0, 0 }, Waist = { 16, 0, 0 }, Neck = { 28, 0, 0 },
	},
	-- chute libre : bras en croix, genoux un peu pliés, la tête regarde devant
	plane = {
		RightShoulder = { 18, 0, 98 }, LeftShoulder = { 18, 0, -98 }, RightElbow = { 38, 0, 0 }, LeftElbow = { 38, 0, 0 },
		RightHip = { -12, 0, 22 }, LeftHip = { -12, 0, -22 }, RightKnee = { -28, 0, 0 }, LeftKnee = { -28, 0, 0 },
		RightAnkle = { -30, 0, 0 }, LeftAnkle = { -30, 0, 0 }, Waist = { 14, 0, 0 }, Neck = { 42, 0, 0 },
	},
	-- jambes devant, prêt à toucher le sol
	reception = {
		RightHip = { 48, 0, 10 }, LeftHip = { 48, 0, -10 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -50, 0, 0 },
		RightShoulder = { 20, 0, 75 }, LeftShoulder = { 20, 0, -75 }, Waist = { -14, 0, 0 }, Neck = { 6, 0, 0 },
	},
	-- atterrissage de super-héros : un genou et le poing droit au sol, le bras gauche levé, tête baissée
	heros = {
		LeftHip = { 92, 0, -10 }, LeftKnee = { -92, 0, 0 }, RightHip = { -4, 0, 12 }, RightKnee = { -98, 0, 0 }, RightAnkle = { -30, 0, 0 },
		Waist = { -52, 0, 0 }, Neck = { -34, 0, 0 }, RightShoulder = { 58, 0, 8 }, RightElbow = { 6, 0, 0 },
		LeftShoulder = { -62, 0, -58 }, LeftElbow = { 0, 0, 0 },
	},
	-- la même, la tête se lève d'un coup : il regarde droit devant
	herosRegard = {
		LeftHip = { 92, 0, -10 }, LeftKnee = { -92, 0, 0 }, RightHip = { -4, 0, 12 }, RightKnee = { -98, 0, 0 }, RightAnkle = { -30, 0, 0 },
		Waist = { -44, 0, 0 }, Neck = { 46, 0, 0 }, RightShoulder = { 50, 0, 8 }, RightElbow = { 6, 0, 0 },
		LeftShoulder = { -62, 0, -58 }, LeftElbow = { 0, 0, 0 },
	},
	-- au bord du canon, genoux à la poitrine : les pieds passent au-dessus du rebord
	groupe = {
		RightHip = { 112, 0, 0 }, LeftHip = { 112, 0, 0 }, RightKnee = { -112, 0, 0 }, LeftKnee = { -112, 0, 0 },
		RightShoulder = { 58, 0, 0 }, LeftShoulder = { 58, 0, 0 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 },
	},
	-- tout droit, bras croisés sur la poitrine : il tient dans l'âme du tube
	fuseau = {
		RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightAnkle = { -55, 0, 0 }, LeftAnkle = { -55, 0, 0 }, RightShoulder = { 34, 0, -14 }, LeftShoulder = { 34, 0, 14 },
		RightElbow = { 104, 0, 0 }, LeftElbow = { 104, 0, 0 },
	},
	-- penché sur le nid, les mains sous l'œuf ; puis l'œuf brandi au-dessus de la tête
	prendre = {
		RightHip = { 58, 0, 6 }, LeftHip = { 58, 0, -6 }, RightKnee = { -66, 0, 0 }, LeftKnee = { -66, 0, 0 }, RightAnkle = { 8, 0, 0 }, LeftAnkle = { 8, 0, 0 },
		Waist = { -40, 0, 0 }, Neck = { 22, 0, 0 }, RightShoulder = { 66, 0, 0 }, LeftShoulder = { 66, 0, 0 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 12, 0, 0 },
	},
	brandit = {
		RightShoulder = { 168, 0, 12 }, LeftShoulder = { 168, 0, -12 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, Waist = { 6, 0, 0 }, Neck = { 22, 0, 0 },
	},
	-- dans le tube, les mains accrochées au bord
	dansTube = {
		RightHip = { 14, 0, 0 }, LeftHip = { 14, 0, 0 }, RightKnee = { -24, 0, 0 }, LeftKnee = { -24, 0, 0 },
		RightShoulder = { 128, 0, 16 }, LeftShoulder = { 128, 0, -16 }, RightElbow = { 55, 0, 0 }, LeftElbow = { 55, 0, 0 }, Neck = { 0, 0, 0 },
	},
	emerveille = {
		RightShoulder = { 118, 0, 22 }, LeftShoulder = { 118, 0, -22 }, RightElbow = { 70, 0, 0 }, LeftElbow = { 70, 0, 0 },
		Waist = { 8, 0, 0 }, Neck = { 8, 0, 0 },
	},
	victoire = {
		RightShoulder = { 165, 0, 24 }, LeftShoulder = { 165, 0, -24 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 8, 0, 0 },
		Waist = { 10, 0, 0 }, Neck = { 16, 0, 0 },
	},
} :: { [string]: Pose }

Poses.HEROS_BAS = 1.35 -- de combien la racine descend dans la pose « heros »

-- Marche ou petite foulée : phase en radians, ampleur 1 = marche, 1.6 = course.
function Poses.marche(phase: number, ampleur: number): Pose
	local s, c = math.sin(phase), math.cos(phase)
	local a = 26 * ampleur
	return {
		RightHip = { a * s, 0, 0 }, LeftHip = { -a * s, 0, 0 },
		-- le genou plie pendant que la jambe revient vers l'avant
		RightKnee = { -10 - 34 * ampleur * math.max(0, c), 0, 0 }, LeftKnee = { -10 - 34 * ampleur * math.max(0, -c), 0, 0 },
		RightAnkle = { 8 * s, 0, 0 }, LeftAnkle = { -8 * s, 0, 0 },
		RightShoulder = { -a * 0.95 * s, 0, 6 }, LeftShoulder = { a * 0.95 * s, 0, -6 },
		RightElbow = { 18 + 26 * (ampleur - 0.6), 0, 0 }, LeftElbow = { 18 + 26 * (ampleur - 0.6), 0, 0 },
		Waist = { -4 * ampleur, 7 * s, 0 }, Neck = { 3, -6 * s, 0 },
	}
end

-- Échelle : bras et jambe opposés montent ensemble.
function Poses.grimpe(phase: number): Pose
	local s = math.sin(phase)
	return {
		RightShoulder = { 128 + 34 * s, 0, 8 }, LeftShoulder = { 128 - 34 * s, 0, -8 },
		RightElbow = { 34 - 26 * s, 0, 0 }, LeftElbow = { 34 + 26 * s, 0, 0 },
		RightHip = { 46 - 36 * s, 0, 8 }, LeftHip = { 46 + 36 * s, 0, -8 },
		RightKnee = { -62 + 40 * s, 0, 0 }, LeftKnee = { -62 - 40 * s, 0, 0 },
		Waist = { -6, 9 * s, 4 * s }, Neck = { 26, -6 * s, 0 },
	}
end

local function melange(a: Pose, b: Pose, k: number): Pose
	local r = {}
	for nom, v in a do
		local w = b[nom] or { 0, 0, 0 }
		r[nom] = { v[1] + (w[1] - v[1]) * k, v[2] + (w[2] - v[2]) * k, v[3] + (w[3] - v[3]) * k }
	end
	for nom, w in b do
		if not a[nom] then
			r[nom] = { w[1] * k, w[2] * k, w[3] * k }
		end
	end
	return r
end
Poses.melange = melange

-- Clés d'une levée complète : barre aux genoux, tirée, reçue aux épaules, poussée, tenue, redescendue.
-- { instant, pose } ; la dernière clé rejoint la première, la boucle ne saute pas.
local SOL = { RightHip = { 78, 0, 14 }, LeftHip = { 78, 0, -14 }, RightKnee = { -82, 0, 0 }, LeftKnee = { -82, 0, 0 }, RightAnkle = { 14, 0, 0 }, LeftAnkle = { 14, 0, 0 }, Waist = { -34, 0, 0 }, Neck = { 28, 0, 0 }, RightShoulder = { 46, 0, 10 }, LeftShoulder = { 46, 0, -10 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 } }
local TIRAGE = { RightHip = { 14, 0, 12 }, LeftHip = { 14, 0, -12 }, RightKnee = { -16, 0, 0 }, LeftKnee = { -16, 0, 0 }, Waist = { 6, 0, 0 }, Neck = { 4, 0, 0 }, RightShoulder = { 26, 0, 14 }, LeftShoulder = { 26, 0, -14 }, RightElbow = { 48, 0, 0 }, LeftElbow = { 48, 0, 0 } }
local EPAULES = { RightHip = { 42, 0, 14 }, LeftHip = { 42, 0, -14 }, RightKnee = { -56, 0, 0 }, LeftKnee = { -56, 0, 0 }, RightAnkle = { 12, 0, 0 }, LeftAnkle = { 12, 0, 0 }, Waist = { 4, 0, 0 }, Neck = { 10, 0, 0 }, RightShoulder = { 52, 0, 10 }, LeftShoulder = { 52, 0, -10 }, RightElbow = { 118, 0, 0 }, LeftElbow = { 118, 0, 0 } }
local HAUT = { RightHip = { 2, 0, 14 }, LeftHip = { 2, 0, -14 }, RightKnee = { -4, 0, 0 }, LeftKnee = { -4, 0, 0 }, Waist = { 5, 0, 0 }, Neck = { 14, 0, 0 }, RightShoulder = { 172, 0, 14 }, LeftShoulder = { 172, 0, -14 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 } }
local LEVEE = { { 0, SOL }, { 0.1, SOL }, { 0.26, TIRAGE }, { 0.38, EPAULES }, { 0.46, EPAULES }, { 0.6, HAUT }, { 0.76, HAUT }, { 0.88, EPAULES }, { 1, SOL } }
Poses.LEVEE_HAUT = 0.6 -- instant où la barre arrive en haut

-- k de 0 à 1 dans la levée.
function Poses.levee(k: number): Pose
	for i = 2, #LEVEE do
		local a, b = LEVEE[i - 1], LEVEE[i]
		if k <= b[1] then
			local x = (k - a[1]) / (b[1] - a[1])
			return melange(a[2], b[2], x * x * (3 - 2 * x))
		end
	end
	return SOL
end

-- R6 : l'axe des épaules et des hanches est tourné d'un quart de tour (à l'opposé à gauche).
local R6 = { ["Right Shoulder"] = { "RightShoulder", 1 }, ["Left Shoulder"] = { "LeftShoulder", -1 }, ["Right Hip"] = { "RightHip", 1 }, ["Left Hip"] = { "LeftHip", -1 } }

local function transformation(joint: string, pose: Pose): CFrame
	local r6 = R6[joint]
	if r6 then
		local a = pose[r6[1]]
		return if a then CFrame.Angles(-rad(a[3]) * r6[2], 0, rad(a[1]) * r6[2]) else CFrame.identity
	end
	local a = pose[joint]
	return if a then CFrame.Angles(rad(a[1]), rad(a[2]), rad(a[3])) else CFrame.identity
end

-- Les joints d'un personnage, par nom : AnimationConstraint (avatars actuels) ou Motor6D.
function Poses.joints(caractere: Instance): { [string]: any }
	local joints = {}
	for _, j in caractere:GetDescendants() do
		if j:IsA("AnimationConstraint") or j:IsA("Motor6D") then
			joints[j.Name] = j
		end
	end
	return joints
end

-- Pose tout de suite, sans fondu (à appeler après l'Animator : PreSimulation).
function Poses.appliquer(joints: { [string]: any }, pose: Pose)
	for nom, j in joints do
		j.Transform = transformation(nom, pose)
	end
end

-- Marionnette : prend le personnage (PlatformStand) et fond ses articulations vers la pose demandée.
-- { racine, humanoide, mettre(nom ou pose, raideur?), placer(cf), rendre() }
function Poses.prendre(racine: BasePart, humanoide: Humanoid)
	local joints = Poses.joints(racine.Parent :: Instance)
	local courant: { [string]: CFrame } = {}
	local cible: Pose, raideur = {}, 14
	local platform = humanoide.PlatformStand
	humanoide.PlatformStand = true
	local connexion = RunService.PreSimulation:Connect(function(dt)
		local k = 1 - math.exp(-raideur * dt)
		for nom, j in joints do
			courant[nom] = (courant[nom] or j.Transform):Lerp(transformation(nom, cible), k)
			j.Transform = courant[nom]
		end
	end)
	local pantin = { racine = racine, humanoide = humanoide }
	function pantin.mettre(pose: any, dur: number?)
		cible, raideur = if type(pose) == "string" then Poses.POSES[pose] else pose, dur or 14
	end
	function pantin.placer(cf: CFrame)
		racine.CFrame = cf
		racine.AssemblyLinearVelocity = Vector3.zero
		racine.AssemblyAngularVelocity = Vector3.zero
	end
	function pantin.rendre()
		if connexion.Connected then
			connexion:Disconnect()
			humanoide.PlatformStand = platform
			for _, j in joints do
				j.Transform = CFrame.identity -- l'Animator reprend la main à l'image suivante
			end
		end
	end
	return pantin
end

return Poses
