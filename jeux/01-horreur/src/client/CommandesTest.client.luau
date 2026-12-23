--!strict
--[[
	Rôle    : écrit dans le tchat, pour ce joueur seulement, les réponses des commandes de test
	          (server/CommandesTest, RemoteEvent MessageTchat). Ne décide rien.
	Origine : ÉCRIT PAR CLAUDE
	Auteur  : Romain Lesur
	Date    : 2026-12-23
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local message = ReplicatedStorage:WaitForChild("Evenements"):WaitForChild("MessageTchat") :: RemoteEvent
message.OnClientEvent:Connect(function(texte: unknown)
	local canal = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXSystem") :: TextChannel
	if type(texte) == "string" then
		canal:DisplaySystemMessage(texte)
	end
end)
