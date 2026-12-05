--!strict
-- Starts the player-data and Starter Pack systems.

local Systems = script.Parent:WaitForChild("Systems")

local PlayerDataService = require(Systems:WaitForChild("PlayerDataService"))
local StarterPackService = require(Systems:WaitForChild("StarterPackService"))

PlayerDataService.Init()
StarterPackService.Init()
