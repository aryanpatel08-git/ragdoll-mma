--!strict
-- Handles the free Starter Pack: rolls a style on the server, saves it, then
-- tells the client what they got.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local StarterPackService = {}

local rng = Random.new()
local lastRequestAt: { [number]: number } = {}
local inFlight: { [number]: boolean } = {}

local function getOrCreateRemote(folder: Instance, name: string): RemoteFunction
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	local rf = Instance.new("RemoteFunction")
	rf.Name = name
	rf.Parent = folder
	return rf
end

local function getOrCreateRemotes(): (RemoteFunction, RemoteFunction)
	local folder = ReplicatedStorage:FindFirstChild(StarterPackConfig.RemotesFolderName)
	if not folder then
		local newFolder = Instance.new("Folder")
		newFolder.Name = StarterPackConfig.RemotesFolderName
		newFolder.Parent = ReplicatedStorage
		folder = newFolder
	end
	assert(folder, "remotes folder")

	return getOrCreateRemote(folder, StarterPackConfig.GetStatusRemoteName),
		getOrCreateRemote(folder, StarterPackConfig.OpenPackRemoteName)
end

local function handleGetStatus(player: Player): StarterPackConfig.PackStatusResponse
	local styleId = PlayerDataService.GetStyle(player)
	return {
		hasStyle = styleId ~= nil,
		styleId = styleId,
	}
end

local function handleOpenPack(player: Player): StarterPackConfig.OpenPackResponse
	local userId = player.UserId
	local now = os.clock()

	-- Rate limit
	local prev = lastRequestAt[userId]
	if prev and (now - prev) < StarterPackConfig.RateLimitSeconds then
		return { ok = false, reason = "RATE_LIMITED" }
	end
	lastRequestAt[userId] = now

	-- One roll at a time per player
	if inFlight[userId] then
		return { ok = false, reason = "IN_PROGRESS" }
	end
	inFlight[userId] = true

	-- Already has a style: no second pack
	local existingStyleId = PlayerDataService.GetStyle(player)
	if existingStyleId then
		inFlight[userId] = nil
		return {
			ok = false,
			reason = "ALREADY_OWNED",
			style = StarterPackConfig.GetById(existingStyleId),
		}
	end

	local rolled = StarterPackConfig.RollStyle(rng)

	-- Save BEFORE replying so leaving and rejoining can't re-roll
	local saved, committedStyleId = PlayerDataService.SaveFirstStyle(player, rolled.id)
	inFlight[userId] = nil

	if not saved or not committedStyleId then
		if not RunService:IsStudio() then
			return { ok = false, reason = "SAVE_FAILED" }
		end
		-- Studio with "Enable Studio Access to API Services" off can't save. Give the
		-- style for this playtest only so the pack can still be tested.
		warn("[StarterPackService] Couldn't save in Studio; style lasts this playtest only")
		committedStyleId = rolled.id
		PlayerDataService.Load(player).fightingStyle = rolled.id
	end

	player:SetAttribute("FighterStyle", committedStyleId)

	return {
		ok = true,
		style = StarterPackConfig.GetById(committedStyleId) or rolled,
	}
end

function StarterPackService.Init()
	local getStatus, openPack = getOrCreateRemotes()

	getStatus.OnServerInvoke = handleGetStatus
	openPack.OnServerInvoke = handleOpenPack

	local function onPlayerAdded(player: Player)
		task.spawn(function()
			local existing = PlayerDataService.GetStyle(player)
			if existing then
				player:SetAttribute("FighterStyle", existing)
			end
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		lastRequestAt[player.UserId] = nil
		inFlight[player.UserId] = nil
	end)
end

return StarterPackService
