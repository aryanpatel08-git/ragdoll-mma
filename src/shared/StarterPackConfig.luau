--!strict
-- Starter Pack: the free first pack that gives a new player their first fighting style.
-- The server rolls from Styles; the client only shows the result.

export type StyleEntry = {
	id: string,
	displayName: string,
	fighterTitle: string,
	tagline: string,
	rarity: string,
	stars: number, -- 1-5, shown on the fighter card
	portraitImageId: string, -- "rbxassetid://..." for a real portrait; "" draws a built-in one
	weight: number,
	accentColor: Color3,
}

export type PackStatusResponse = {
	hasStyle: boolean,
	styleId: string?,
}

export type OpenPackResponse = {
	ok: boolean,
	reason: string?,
	style: StyleEntry?,
}

local StarterPackConfig = {}

StarterPackConfig.RemotesFolderName = "StarterPackRemotes"
StarterPackConfig.GetStatusRemoteName = "GetStarterPackStatus"
StarterPackConfig.OpenPackRemoteName = "OpenStarterPack"
StarterPackConfig.RateLimitSeconds = 2.0

-- The three styles the pack can give. `id` must match StyleService's style names
-- (the FighterStyle attribute). Equal weights = 1/3 odds each; change weights here, not in server code.
StarterPackConfig.Styles = {
	{
		id = "Boxer",
		displayName = "Boxer",
		fighterTitle = "THE BOXER",
		tagline = "FAST HANDS • KNOCKOUT POWER",
		rarity = "Common",
		stars = 3,
		portraitImageId = "",
		weight = 1,
		accentColor = Color3.fromRGB(214, 40, 48),
	},
	{
		id = "Wrestler",
		displayName = "Wrestler",
		fighterTitle = "THE WRESTLER",
		tagline = "HEAVY TAKEDOWNS • MAT DOMINANCE",
		rarity = "Common",
		stars = 3,
		portraitImageId = "",
		weight = 1,
		accentColor = Color3.fromRGB(38, 135, 72),
	},
	{
		id = "Kickboxer",
		displayName = "Kickboxer",
		fighterTitle = "THE KICKBOXER",
		tagline = "LONG RANGE • SPINNING KICKS",
		rarity = "Common",
		stars = 3,
		portraitImageId = "",
		weight = 1,
		accentColor = Color3.fromRGB(20, 130, 132),
	},
} :: { StyleEntry }

function StarterPackConfig.GetById(styleId: string): StyleEntry?
	for _, entry in StarterPackConfig.Styles do
		if entry.id == styleId then
			return entry
		end
	end
	return nil
end

function StarterPackConfig.RollStyle(rng: Random): StyleEntry
	local totalWeight = 0
	for _, entry in StarterPackConfig.Styles do
		totalWeight += entry.weight
	end

	local roll = rng:NextNumber(0, totalWeight)
	local cumulative = 0
	for _, entry in StarterPackConfig.Styles do
		cumulative += entry.weight
		if roll <= cumulative then
			return entry
		end
	end

	return StarterPackConfig.Styles[#StarterPackConfig.Styles]
end

return StarterPackConfig
