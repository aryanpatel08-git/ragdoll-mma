local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))
local StarterPackUI = require(script.Parent:WaitForChild("StarterPackUI"))

local PlayFlowController = {}

-- Call this from the Play button instead of the old class picker.
function PlayFlowController.OnPlayPressed(enterLobby: (styleId: string) -> ())
	local remotesFolder = ReplicatedStorage:WaitForChild(StarterPackConfig.RemotesFolderName)
	local getStatusRemote =
		remotesFolder:WaitForChild(StarterPackConfig.GetStatusRemoteName) :: RemoteFunction

	local ok, result = pcall(function()
		return getStatusRemote:InvokeServer()
	end)
	local status: StarterPackConfig.PackStatusResponse? = if ok then result else nil

	if status and status.hasStyle and status.styleId then
		-- Player already owns a fighting style: skip Starter Pack and go straight to lobby
		enterLobby(status.styleId)
		return
	end

	-- First-time player: show cinematic Starter Pack
	StarterPackUI.Open(function(styleId: string)
		enterLobby(styleId)
	end)
end

return PlayFlowController
