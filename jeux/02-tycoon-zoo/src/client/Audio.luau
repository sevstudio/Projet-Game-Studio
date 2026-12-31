--[[
	Rôle    : tout le son du jeu, avec l'API audio modulaire (AudioPlayer, Wire, AudioFader). Deux tables
	          de mixage : Effets et Musique. jouer(nom) = son court ; ambiance(nom) = fond musical en
	          fondu ; baisser(secondes) = la musique s'efface derrière un moment fort ; regler(0 à 1) = volume choisi.
	Origine : ÉCRIT, d'après « Game Audio Guide (2026) » du coffre
	Auteur  : Romain Lesur
	Date    : 2026-12-30
]]

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons")) :: any

local Audio = {}

local dossier = Instance.new("Folder")
dossier.Name = "Audio"
dossier.Parent = SoundService

local function fil(source: Instance, cible: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = source, cible
	w.Parent = source
end

local sortie = Instance.new("AudioDeviceOutput")
sortie.Parent = dossier
local function table_(nom: string, volume: number): AudioFader
	local f = Instance.new("AudioFader")
	f.Name, f.Volume = nom, volume
	f.Parent = dossier
	fil(f, sortie)
	return f
end
local MUSIQUE = 0.55
local effets, musique = table_("Effets", 1), table_("Musique", MUSIQUE)

local function lecteur(nom: string, cible: AudioFader): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Name, p.Asset = nom, Sons[nom]
	fil(p, cible)
	p.Parent = dossier
	return p
end

local function glisser(o: Instance, duree: number, volume: number): Tween
	local t = TweenService:Create(o, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Volume = volume })
	t:Play()
	return t
end

-- Son court, coupé en douceur après `duree` secondes. boucle : il recommence jusque-là.
function Audio.jouer(nom: string, duree: number?, volume: number?, vitesse: number?, boucle: boolean?)
	local p = lecteur(nom, effets)
	p.Volume, p.PlaybackSpeed, p.Looping = volume or 0.5, vitesse or 1, boucle == true
	p:Play()
	task.delay(duree or 3, function()
		glisser(p, 0.25, 0).Completed:Wait()
		p:Destroy()
	end)
end

-- Fond de chaque lieu : { musique, volume, bruit d'ambiance }.
local FONDS = {
	zoo = { "MUSIQUE_ZOO", 0.5, "OISEAUX" },
	chasse = { "MUSIQUE_CHASSE", 0.5 },
}
local lieu, actifs = nil, {}

function Audio.ambiance(nom: string)
	if nom == lieu then
		return
	end
	lieu = nom
	for _, p in actifs do
		glisser(p, 1.2, 0).Completed:Once(function()
			p:Destroy()
		end)
	end
	actifs = {}
	local f = FONDS[nom]
	for _, son in { { f[1], f[2], musique }, if f[3] then { f[3], 0.12, effets } else nil } :: { any } do
		local p = lecteur(son[1], son[3])
		p.Looping, p.Volume = true, 0
		p:Play()
		glisser(p, 1.8, son[2])
		table.insert(actifs, p)
	end
end

local choisi, baisse = 1, 0 -- choisi : volume de la fenêtre Paramètres, 0 = coupée

-- La musique passe derrière pendant `duree` secondes (éclosion, jauge).
function Audio.baisser(duree: number)
	baisse += 1
	local moi = baisse
	glisser(musique, 0.4, MUSIQUE * choisi * 0.3)
	task.delay(duree, function()
		if moi == baisse then
			glisser(musique, 1, MUSIQUE * choisi)
		end
	end)
end

-- Volume de la musique, de 0 (coupée) à 1 ; les effets restent (ils disent ce qui se passe).
function Audio.regler(volume: number)
	choisi = volume
	glisser(musique, 0.15, MUSIQUE * choisi)
end

local joueur = Players.LocalPlayer
local function suivre()
	Audio.ambiance(if joueur:GetAttribute("EnChasse") then "chasse" else "zoo")
end
joueur:GetAttributeChangedSignal("EnChasse"):Connect(suivre)
suivre()

-- tout charger d'avance : le premier craquement arrive à l'heure
task.spawn(function()
	local liste = {}
	for nom in Sons do
		local p = Instance.new("AudioPlayer")
		p.Asset = Sons[nom]
		table.insert(liste, p)
	end
	ContentProvider:PreloadAsync(liste)
end)

return Audio
