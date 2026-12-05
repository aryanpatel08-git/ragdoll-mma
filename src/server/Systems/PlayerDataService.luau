--!strict
-- Loads and saves each player's profile. For now the profile only holds their
-- fighting style; money, stats and quests will be added here later.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DATASTORE_NAME = "RagdollMMA_PlayerData_v1"
local dataStore = DataStoreService:GetDataStore(DATASTORE_NAME)

export type PlayerProfile = {
	fightingStyle: string?,
}

local PlayerDataService = {}

local cache: { [number]: PlayerProfile } = {}
local loading: { [number]: boolean } = {}

local function getKey(userId: number): string
	return "player_" .. tostring(userId)
end

-- Returns the cached profile, loading it once if needed. If a load is already
-- running for this player, waits for it instead of hitting the DataStore again.
function PlayerDataService.Load(player: Player): PlayerProfile
	local userId = player.UserId

	while loading[userId] do
		task.wait()
	end
	local cached = cache[userId]
	if cached then
		return cached
	end

	loading[userId] = true
	local ok, result = pcall(function()
		return dataStore:GetAsync(getKey(userId))
	end)
	loading[userId] = nil

	local profile: PlayerProfile = { fightingStyle = nil }
	if ok and type(result) == "table" and type(result.fightingStyle) == "string" then
		profile.fightingStyle = result.fightingStyle
	elseif not ok then
		-- A failed load leaves the style empty in the cache. SaveFirstStyle still
		-- checks the stored data, so this can't hand out a second style.
		warn("[PlayerDataService] Failed to load data for", userId, result)
	end

	cache[userId] = profile
	return profile
end

function PlayerDataService.GetStyle(player: Player): string?
	return PlayerDataService.Load(player).fightingStyle
end

-- Saves the first style. Uses UpdateAsync so a style already stored is never
-- overwritten; returns the style that is actually saved.
function PlayerDataService.SaveFirstStyle(player: Player, styleId: string): (boolean, string?)
	local userId = player.UserId
	local committedStyle: string? = nil

	local ok, err = pcall(function()
		dataStore:UpdateAsync(getKey(userId), function(oldData: any)
			local data = if type(oldData) == "table" then oldData else {}
			if type(data.fightingStyle) == "string" then
				committedStyle = data.fightingStyle
				return nil -- keep what's stored
			end
			data.fightingStyle = styleId
			committedStyle = styleId
			return data
		end)
	end)

	if not ok then
		warn("[PlayerDataService] Failed to save style for", userId, err)
		return false, nil
	end

	local profile = cache[userId] or { fightingStyle = nil }
	profile.fightingStyle = committedStyle
	cache[userId] = profile

	return true, committedStyle
end

-- Studio-only test helper: clears just the fighting style, keeping the rest of
-- the player's saved data.
function PlayerDataService.ClearStyle(userId: number): boolean
	if not RunService:IsStudio() then
		warn("[PlayerDataService] ClearStyle only works in Studio")
		return false
	end

	local ok, err = pcall(function()
		dataStore:UpdateAsync(getKey(userId), function(oldData: any)
			if type(oldData) ~= "table" then
				return nil
			end
			oldData.fightingStyle = nil
			return oldData
		end)
	end)

	if ok then
		local profile = cache[userId]
		if profile then
			profile.fightingStyle = nil
		end
		return true
	end
	warn("[PlayerDataService] Failed to clear style for", userId, err)
	return false
end

function PlayerDataService.Init()
	local function onPlayerAdded(player: Player)
		task.spawn(PlayerDataService.Load, player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Players who joined before this script started (common in Studio playtests)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		cache[player.UserId] = nil
	end)
end

return PlayerDataService
