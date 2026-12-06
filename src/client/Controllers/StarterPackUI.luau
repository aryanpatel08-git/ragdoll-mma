--!strict
-- Fight Night Starter Pack screen (concept-matched): stadium lights, crowd,
-- two-tone title, foil pack drop-in, REVEAL! button, halo burst, tilted card.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))

local THEME = {
	Obsidian = Color3.fromRGB(11, 11, 15),
	Gunmetal = Color3.fromRGB(24, 26, 33),
	GunmetalDark = Color3.fromRGB(16, 17, 22),
	Amber = Color3.fromRGB(245, 166, 35),
	AmberBright = Color3.fromRGB(255, 224, 130),
	AmberDeep = Color3.fromRGB(175, 92, 12),
	White = Color3.fromRGB(248, 248, 250),
	Silver = Color3.fromRGB(185, 190, 200),
	StarOff = Color3.fromRGB(85, 88, 98),
	FontBlack = Enum.Font.GothamBlack,
	FontBold = Enum.Font.GothamBold,
}

local StarterPackUI = {}

local activeGui: ScreenGui? = nil
local connections: { RBXScriptConnection } = {}
local isDestroyed = false

local function track(conn: RBXScriptConnection)
	table.insert(connections, conn)
end

local function addCorner(parent: Instance, scale: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
	return c
end

local function addStroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addTextStroke(
	parent: TextLabel | TextButton,
	color: Color3,
	thickness: number
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

local function tween(
	inst: Instance,
	duration: number,
	style: Enum.EasingStyle,
	dir: Enum.EasingDirection,
	props: { [string]: any }
): Tween
	local t = TweenService:Create(inst, TweenInfo.new(duration, style, dir), props)
	t:Play()
	return t
end

-- Matches the sleek dark-metallic + glowing amber button ("REVEAL!" / "EQUIP") from the concept
local function makeFightNightButton(
	name: string,
	text: string,
	pos: UDim2,
	size: UDim2,
	isPrimaryAmber: boolean,
	parent: Instance
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = pos
	btn.Size = size
	btn.BackgroundColor3 = THEME.GunmetalDark
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Selectable = true
	btn.ZIndex = 22
	btn.Parent = parent

	addCorner(btn, 0.22)
	addStroke(
		btn,
		if isPrimaryAmber then THEME.AmberBright else THEME.Silver,
		if isPrimaryAmber then 3 else 2
	)

	local inner = Instance.new("Frame")
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.94, 0.82)
	inner.BackgroundColor3 = if isPrimaryAmber then THEME.AmberDeep else THEME.Gunmetal
	inner.ZIndex = 23
	inner.Parent = btn
	addCorner(inner, 0.18)
	addStroke(inner, if isPrimaryAmber then THEME.Amber else Color3.fromRGB(70, 74, 88), 1.5)

	local grad = Instance.new("UIGradient")
	if isPrimaryAmber then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 130, 20)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 52, 10)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 22, 10)),
		})
	else
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(48, 52, 64)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 22, 28)),
		})
	end
	grad.Rotation = 90
	grad.Parent = inner

	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(0.86, 0.72)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = THEME.White
	lbl.Font = THEME.FontBlack
	lbl.TextScaled = true
	lbl.ZIndex = 24
	lbl.Parent = inner
	addTextStroke(lbl, THEME.Obsidian, 2)

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 3.3
	aspect.Parent = btn

	return btn
end

-- Builds the angled stadium light rig clusters + volumetric spotlight beams from the top corners
local function buildArenaLighting(parent: Instance): (Frame, Frame)
	local function makeLightCluster(anchorX: number, rot: number)
		local rig = Instance.new("Frame")
		rig.AnchorPoint = Vector2.new(0.5, 0.5)
		rig.Position = UDim2.fromScale(anchorX, 0.16)
		rig.Size = UDim2.fromScale(0.14, 0.05)
		rig.Rotation = rot
		rig.BackgroundTransparency = 1
		rig.ZIndex = 3
		rig.Parent = parent

		for i = 0, 2 do
			local bulb = Instance.new("Frame")
			bulb.AnchorPoint = Vector2.new(0.5, 0.5)
			bulb.Position = UDim2.fromScale(0.2 + i * 0.3, 0.5)
			bulb.Size = UDim2.fromScale(0.18, 0.75)
			bulb.BackgroundColor3 = THEME.AmberBright
			bulb.ZIndex = 4
			bulb.Parent = rig
			addCorner(bulb, 0.5)
			addStroke(bulb, THEME.Amber, 4, 0.4)
			local asp = Instance.new("UIAspectRatioConstraint")
			asp.AspectRatio = 1
			asp.Parent = bulb
		end
	end

	makeLightCluster(0.14, 24)
	makeLightCluster(0.86, -24)

	local function makeBeam(anchorX: number, rot: number): Frame
		local beam = Instance.new("Frame")
		beam.AnchorPoint = Vector2.new(0.5, 0)
		beam.Position = UDim2.fromScale(anchorX, -0.1)
		beam.Size = UDim2.fromScale(0.24, 1.35)
		beam.Rotation = rot
		beam.BackgroundColor3 = THEME.AmberBright
		beam.BackgroundTransparency = 0.76
		beam.BorderSizePixel = 0
		beam.ZIndex = 2
		beam.Parent = parent

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Rotation = 90
		grad.Parent = beam
		return beam
	end

	return makeBeam(0.12, -28), makeBeam(0.88, 28)
end

-- Builds the subtle crowd silhouette along the bottom-left and bottom-right of the arena
local function buildCrowdSilhouettes(parent: Instance)
	local crowd = Instance.new("Frame")
	crowd.Name = "CrowdLayer"
	crowd.AnchorPoint = Vector2.new(0.5, 1)
	crowd.Position = UDim2.fromScale(0.5, 1)
	crowd.Size = UDim2.fromScale(1, 0.3)
	crowd.BackgroundTransparency = 1
	crowd.ZIndex = 3
	crowd.Parent = parent

	-- Warm amber arena floor haze
	local haze = Instance.new("Frame")
	haze.Size = UDim2.fromScale(1, 1)
	haze.BackgroundColor3 = THEME.AmberDeep
	haze.BackgroundTransparency = 0.72
	haze.BorderSizePixel = 0
	haze.ZIndex = 3
	haze.Parent = crowd

	local hazeGrad = Instance.new("UIGradient")
	hazeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.65, 0.55),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	hazeGrad.Rotation = 90
	hazeGrad.Parent = haze

	-- Layered spectator silhouettes on left & right flanks
	local rng = Random.new(42)
	for side = 1, 2 do
		for i = 1, 10 do
			local x = if side == 1 then (i - 1) * 0.032 + 0.015 else 1 - ((i - 1) * 0.032 + 0.015)
			local h = rng:NextNumber(0.32, 0.62)
			local sil = Instance.new("Frame")
			sil.AnchorPoint = Vector2.new(0.5, 1)
			sil.Position = UDim2.fromScale(x, 1.05)
			sil.Size = UDim2.fromScale(0.038, h)
			sil.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
			sil.BackgroundTransparency = 0.25
			sil.BorderSizePixel = 0
			sil.ZIndex = 4
			sil.Parent = crowd
			addCorner(sil, 0.45)
		end
	end
end

-- Builds the outer HUD chrome ("RAGDOLL MMA" top-left, bottom-left, amber diagonal stripes bottom-right)
local function buildHudChrome(parent: Instance)
	local border = Instance.new("Frame")
	border.Name = "OuterHudFrame"
	border.AnchorPoint = Vector2.new(0.5, 0.5)
	border.Position = UDim2.fromScale(0.5, 0.5)
	border.Size = UDim2.fromScale(0.98, 0.96)
	border.BackgroundTransparency = 1
	border.ZIndex = 20
	border.Parent = parent
	addCorner(border, 0.015)
	addStroke(border, Color3.fromRGB(70, 74, 86), 1.5, 0.35)

	local topBrand = Instance.new("TextLabel")
	topBrand.Position = UDim2.fromScale(0.015, 0.012)
	topBrand.Size = UDim2.fromScale(0.18, 0.04)
	topBrand.BackgroundTransparency = 1
	topBrand.Text = "RAGDOLL MMA"
	topBrand.TextXAlignment = Enum.TextXAlignment.Left
	topBrand.TextColor3 = THEME.AmberBright
	topBrand.Font = THEME.FontBlack
	topBrand.TextScaled = true
	topBrand.ZIndex = 21
	topBrand.Parent = border

	local botBrand = Instance.new("TextLabel")
	botBrand.AnchorPoint = Vector2.new(0, 1)
	botBrand.Position = UDim2.fromScale(0.015, 0.988)
	botBrand.Size = UDim2.fromScale(0.16, 0.034)
	botBrand.BackgroundTransparency = 1
	botBrand.Text = "RAGDOLL MMA"
	botBrand.TextXAlignment = Enum.TextXAlignment.Left
	botBrand.TextColor3 = THEME.Silver
	botBrand.Font = THEME.FontBold
	botBrand.TextScaled = true
	botBrand.ZIndex = 21
	botBrand.Parent = border

	-- Bottom-right diagonal amber accent stripes
	for i = 0, 2 do
		local stripe = Instance.new("Frame")
		stripe.AnchorPoint = Vector2.new(1, 1)
		stripe.Position = UDim2.fromScale(0.985 - i * 0.014, 0.988)
		stripe.Size = UDim2.fromScale(0.007, 0.036)
		stripe.Rotation = 25
		stripe.BackgroundColor3 = THEME.Amber
		stripe.BorderSizePixel = 0
		stripe.ZIndex = 21
		stripe.Parent = border
	end
end

-- Builds the two-tone "STARTER PACK" header (Silver-White "STARTER" + Gold "PACK")
local function buildTwoToneTitle(parent: Instance): Frame
	local holder = Instance.new("Frame")
	holder.Name = "TitleHolder"
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.fromScale(0.5, 0.06)
	holder.Size = UDim2.fromScale(0.68, 0.12)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 16
	holder.Parent = parent

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.025, 0)
	layout.Parent = holder

	local leftWord = Instance.new("TextLabel")
	leftWord.Size = UDim2.fromScale(0.56, 1)
	leftWord.BackgroundTransparency = 1
	leftWord.Text = "STARTER"
	leftWord.TextXAlignment = Enum.TextXAlignment.Right
	leftWord.TextColor3 = THEME.White
	leftWord.Font = THEME.FontBlack
	leftWord.TextScaled = true
	leftWord.ZIndex = 16
	leftWord.Parent = holder
	addTextStroke(leftWord, THEME.Obsidian, 3.5)

	local silverGrad = Instance.new("UIGradient")
	silverGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.White),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(220, 224, 232)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 150, 162)),
	})
	silverGrad.Rotation = 90
	silverGrad.Parent = leftWord

	local rightWord = Instance.new("TextLabel")
	rightWord.Size = UDim2.fromScale(0.36, 1)
	rightWord.BackgroundTransparency = 1
	rightWord.Text = "PACK"
	rightWord.TextXAlignment = Enum.TextXAlignment.Left
	rightWord.TextColor3 = THEME.AmberBright
	rightWord.Font = THEME.FontBlack
	rightWord.TextScaled = true
	rightWord.ZIndex = 16
	rightWord.Parent = holder
	addTextStroke(rightWord, THEME.Obsidian, 3.5)

	local goldGrad = Instance.new("UIGradient")
	goldGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.AmberBright),
		ColorSequenceKeypoint.new(0.5, THEME.Amber),
		ColorSequenceKeypoint.new(1, THEME.AmberDeep),
	})
	goldGrad.Rotation = 90
	goldGrad.Parent = rightWord

	return holder
end

-- Builds the concentric golden halo rings + sunburst rays from the concept image
local function buildCenterVfx(parent: Instance): (Frame, Frame, Frame)
	local sunburst = Instance.new("Frame")
	sunburst.AnchorPoint = Vector2.new(0.5, 0.5)
	sunburst.Position = UDim2.fromScale(0.5, 0.52)
	sunburst.Size = UDim2.fromScale(0.01, 0.01)
	sunburst.BackgroundTransparency = 1
	sunburst.Visible = false
	sunburst.ZIndex = 5
	sunburst.Parent = parent

	for i = 1, 14 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(1.3, 0.032)
		ray.Rotation = (360 / 14) * i
		ray.BackgroundColor3 = THEME.AmberBright
		ray.BackgroundTransparency = 0.42
		ray.BorderSizePixel = 0
		ray.ZIndex = 5
		ray.Parent = sunburst

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.1),
			NumberSequenceKeypoint.new(0.55, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
	end

	local function makeHalo(scale: number, thickness: number): Frame
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.52)
		ring.Size = UDim2.fromScale(scale, scale)
		ring.BackgroundTransparency = 1
		ring.Visible = false
		ring.ZIndex = 6
		ring.Parent = parent
		local asp = Instance.new("UIAspectRatioConstraint")
		asp.AspectRatio = 1
		asp.Parent = ring
		addCorner(ring, 0.5)
		addStroke(ring, THEME.AmberBright, thickness, 0.25)
		return ring
	end

	local innerHalo = makeHalo(0.52, 5)
	local outerHalo = makeHalo(0.72, 2.5)
	return sunburst, innerHalo, outerHalo
end

local function spawnSparks(parent: Instance, count: number)
	local rng = Random.new()
	for _ = 1, count do
		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(0.5, 0.52)
		spark.Size = UDim2.fromScale(rng:NextNumber(0.006, 0.015), rng:NextNumber(0.02, 0.05))
		spark.BackgroundColor3 = if rng:NextNumber() > 0.35 then THEME.AmberBright else THEME.Amber
		spark.BorderSizePixel = 0
		spark.ZIndex = 14
		spark.Parent = parent
		addCorner(spark, 0.5)

		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(0.25, 0.58)
		spark.Rotation = math.deg(angle) + 90

		local move = tween(
			spark,
			rng:NextNumber(0.45, 0.9),
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out,
			{
				Position = UDim2.fromScale(
					0.5 + math.cos(angle) * dist,
					0.52 + math.sin(angle) * dist
				),
				Size = UDim2.fromScale(0.002, 0.002),
				BackgroundTransparency = 1,
			}
		)
		move.Completed:Connect(function()
			spark:Destroy()
		end)
	end
end

-- Builds a procedural blocky Roblox fighter portrait if portraitImageId is empty
local function buildFallbackPortrait(container: Frame, style: StarterPackConfig.StyleEntry)
	local rig = Instance.new("Frame")
	rig.Name = "ProceduralFighter"
	rig.AnchorPoint = Vector2.new(0.5, 0.5)
	rig.Position = UDim2.fromScale(0.5, 0.56)
	rig.Size = UDim2.fromScale(0.75, 0.8)
	rig.BackgroundTransparency = 1
	rig.ZIndex = 16
	rig.Parent = container

	local skinColor = Color3.fromRGB(238, 196, 158)

	-- Torso
	local torso = Instance.new("Frame")
	torso.AnchorPoint = Vector2.new(0.5, 0.5)
	torso.Position = UDim2.fromScale(0.5, 0.66)
	torso.Size = UDim2.fromScale(0.44, 0.42)
	torso.BackgroundColor3 = if style.id == "Wrestler"
		then Color3.fromRGB(38, 135, 72)
		else skinColor
	torso.ZIndex = 16
	torso.Parent = rig
	addCorner(torso, 0.14)
	addStroke(torso, THEME.Obsidian, 2)

	-- Head
	local head = Instance.new("Frame")
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.5, 0.28)
	head.Size = UDim2.fromScale(0.28, 0.28)
	head.BackgroundColor3 = skinColor
	head.ZIndex = 17
	head.Parent = rig
	addCorner(head, 0.22)
	addStroke(head, THEME.Obsidian, 2)

	-- Style-specific gear (gloves / wraps / championship belt)
	if style.id == "Boxer" then
		for _, xPos in { 0.22, 0.78 } do
			local glove = Instance.new("Frame")
			glove.AnchorPoint = Vector2.new(0.5, 0.5)
			glove.Position = UDim2.fromScale(xPos, 0.52)
			glove.Size = UDim2.fromScale(0.24, 0.24)
			glove.BackgroundColor3 = Color3.fromRGB(215, 38, 38)
			glove.ZIndex = 18
			glove.Parent = rig
			addCorner(glove, 0.38)
			addStroke(glove, Color3.fromRGB(110, 15, 15), 2)
		end
	elseif style.id == "Kickboxer" then
		for _, xPos in { 0.24, 0.76 } do
			local wrap = Instance.new("Frame")
			wrap.AnchorPoint = Vector2.new(0.5, 0.5)
			wrap.Position = UDim2.fromScale(xPos, 0.5)
			wrap.Size = UDim2.fromScale(0.2, 0.26)
			wrap.Rotation = if xPos < 0.5 then -18 else 18
			wrap.BackgroundColor3 = Color3.fromRGB(20, 130, 132)
			wrap.ZIndex = 18
			wrap.Parent = rig
			addCorner(wrap, 0.2)
			addStroke(wrap, THEME.AmberDeep, 2)
		end
	else
		-- Wrestler championship belt
		local belt = Instance.new("Frame")
		belt.AnchorPoint = Vector2.new(0.5, 0.5)
		belt.Position = UDim2.fromScale(0.5, 0.8)
		belt.Size = UDim2.fromScale(0.46, 0.14)
		belt.BackgroundColor3 = THEME.Obsidian
		belt.ZIndex = 18
		belt.Parent = rig
		addCorner(belt, 0.2)

		local plate = Instance.new("Frame")
		plate.AnchorPoint = Vector2.new(0.5, 0.5)
		plate.Position = UDim2.fromScale(0.5, 0.5)
		plate.Size = UDim2.fromScale(0.42, 0.85)
		plate.BackgroundColor3 = THEME.AmberBright
		plate.ZIndex = 19
		plate.Parent = belt
		addCorner(plate, 0.25)
		addStroke(plate, THEME.AmberDeep, 2)
	end

	-- (no face: every style in the game is faceless)

	-- Gentle ragdoll fighting bounce loop
	task.spawn(function()
		while not isDestroyed and rig.Parent do
			tween(rig, 0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Position = UDim2.fromScale(0.5, 0.53),
				Rotation = 2.5,
			})
			task.wait(0.45)
			if isDestroyed or not rig.Parent then
				break
			end
			tween(rig, 0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Position = UDim2.fromScale(0.5, 0.57),
				Rotation = -2.5,
			})
			task.wait(0.45)
		end
	end)
end

-- Replaces the metallic case with a glossy dark-gunmetal & amber Foil Pack
local function buildFoilPack(parent: Instance): (Frame, Frame, UIStroke, Frame)
	local pack = Instance.new("Frame")
	pack.Name = "FoilPack"
	pack.AnchorPoint = Vector2.new(0.5, 0.5)
	pack.Position = UDim2.fromScale(0.5, -0.35)
	pack.Size = UDim2.fromScale(0.25, 0.48)
	pack.BackgroundTransparency = 1
	pack.ZIndex = 9
	pack.Parent = parent

	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 0.68
	asp.Parent = pack

	-- Top tear-off crimp strip
	local topSeal = Instance.new("Frame")
	topSeal.AnchorPoint = Vector2.new(0.5, 0)
	topSeal.Position = UDim2.fromScale(0.5, 0)
	topSeal.Size = UDim2.fromScale(1, 0.12)
	topSeal.BackgroundColor3 = THEME.Amber
	topSeal.ZIndex = 11
	topSeal.Parent = pack
	addCorner(topSeal, 0.16)
	addStroke(topSeal, THEME.AmberBright, 2)

	local tearLbl = Instance.new("TextLabel")
	tearLbl.Size = UDim2.fromScale(1, 1)
	tearLbl.BackgroundTransparency = 1
	tearLbl.Text = "━━  TEAR TO OPEN  ━━"
	tearLbl.TextColor3 = THEME.Obsidian
	tearLbl.Font = THEME.FontBlack
	tearLbl.TextScaled = true
	tearLbl.ZIndex = 12
	tearLbl.Parent = topSeal

	-- Main foil pouch body
	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(1, 0.9)
	body.BackgroundColor3 = THEME.Gunmetal
	body.ClipsDescendants = true
	body.ZIndex = 10
	body.Parent = pack
	addCorner(body, 0.06)
	local bodyStroke = addStroke(body, THEME.Amber, 3.5)

	local bodyGrad = Instance.new("UIGradient")
	bodyGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 42, 22)),
		ColorSequenceKeypoint.new(0.4, THEME.Gunmetal),
		ColorSequenceKeypoint.new(0.75, THEME.GunmetalDark),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 36, 18)),
	})
	bodyGrad.Rotation = 35
	bodyGrad.Parent = body

	local sheen = Instance.new("Frame")
	sheen.AnchorPoint = Vector2.new(0.5, 0.5)
	sheen.Position = UDim2.fromScale(-0.45, 0.5)
	sheen.Size = UDim2.fromScale(0.32, 1.8)
	sheen.Rotation = 25
	sheen.BackgroundColor3 = THEME.AmberBright
	sheen.BackgroundTransparency = 0.72
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 11
	sheen.Parent = body

	local tag = Instance.new("TextLabel")
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Position = UDim2.fromScale(0.5, 0.12)
	tag.Size = UDim2.fromScale(0.84, 0.12)
	tag.BackgroundTransparency = 1
	tag.Text = "RAGDOLL MMA"
	tag.TextColor3 = THEME.AmberBright
	tag.Font = THEME.FontBlack
	tag.TextScaled = true
	tag.ZIndex = 12
	tag.Parent = body

	local center = Instance.new("TextLabel")
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromScale(0.86, 0.34)
	center.BackgroundTransparency = 1
	center.Text = "STARTER\nFIGHTER\nPACK"
	center.TextColor3 = THEME.White
	center.Font = THEME.FontBlack
	center.TextScaled = true
	center.ZIndex = 12
	center.Parent = body
	addTextStroke(center, THEME.Obsidian, 2.5)

	local badge = Instance.new("TextLabel")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.84)
	badge.Size = UDim2.fromScale(0.52, 0.1)
	badge.BackgroundColor3 = THEME.Amber
	badge.Text = "FREE"
	badge.TextColor3 = THEME.Obsidian
	badge.Font = THEME.FontBlack
	badge.TextScaled = true
	badge.ZIndex = 12
	badge.Parent = body
	addCorner(badge, 0.35)

	return pack, topSeal, bodyStroke, sheen
end

function StarterPackUI.Destroy()
	isDestroyed = true
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)

	if activeGui then
		activeGui:Destroy()
		activeGui = nil
	end
	GuiService.SelectedObject = nil
end

function StarterPackUI.Open(onComplete: (styleId: string) -> ())
	StarterPackUI.Destroy()
	isDestroyed = false

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local remotesFolder = ReplicatedStorage:WaitForChild(StarterPackConfig.RemotesFolderName)
	local openPackRemote =
		remotesFolder:WaitForChild(StarterPackConfig.OpenPackRemoteName) :: RemoteFunction

	local gui = Instance.new("ScreenGui")
	gui.Name = "StarterPackGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 25
	gui.Parent = playerGui
	activeGui = gui

	-- Full-screen dark obsidian arena
	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = THEME.Obsidian
	backdrop.BorderSizePixel = 0
	backdrop.ClipsDescendants = true
	backdrop.ZIndex = 1
	backdrop.Parent = gui

	local leftBeam, rightBeam = buildArenaLighting(backdrop)
	buildCrowdSilhouettes(backdrop)
	buildHudChrome(backdrop)
	buildTwoToneTitle(backdrop)

	local sunburst, innerHalo, outerHalo = buildCenterVfx(backdrop)
	local packRoot, topSeal, packStroke, packSheen = buildFoilPack(backdrop)

	-- "REVEAL!" button positioned on the left just like the concept image
	local openBtn = makeFightNightButton(
		"RevealButton",
		"REVEAL!",
		UDim2.fromScale(0.22, 0.54),
		UDim2.fromScale(0.22, 0.085),
		true,
		backdrop
	)
	openBtn.Visible = false

	-- Bottom "EQUIP" button matching the dark metallic bottom button in the concept image
	local equipBtn = makeFightNightButton(
		"EquipButton",
		"EQUIP STYLE",
		UDim2.fromScale(0.5, 0.9),
		UDim2.fromScale(0.22, 0.075),
		false,
		backdrop
	)
	equipBtn.Visible = false

	-- Status feedback text (only visible on error)
	local statusText = Instance.new("TextLabel")
	statusText.AnchorPoint = Vector2.new(0.5, 0)
	statusText.Position = UDim2.fromScale(0.5, 0.19)
	statusText.Size = UDim2.fromScale(0.5, 0.04)
	statusText.BackgroundTransparency = 1
	statusText.Text = ""
	statusText.TextColor3 = THEME.AmberBright
	statusText.Font = THEME.FontBold
	statusText.TextScaled = true
	statusText.ZIndex = 20
	statusText.Parent = backdrop

	-- Golden burst flash overlay
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = THEME.AmberBright
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Visible = false
	flash.ZIndex = 30
	flash.Parent = backdrop

	-- Tilted Fight Night Character Card (exact match to concept: glowing amber border, portrait, stars, bold gold name)
	local card = Instance.new("Frame")
	card.Name = "FighterCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.58, 0.52) -- Slightly right of the open pack, matching the concept
	card.Size = UDim2.fromScale(0.27, 0.54)
	card.Rotation = 8
	card.BackgroundColor3 = Color3.fromRGB(36, 24, 12)
	card.ClipsDescendants = true
	card.Visible = false
	card.ZIndex = 15
	card.Parent = backdrop

	local cardAsp = Instance.new("UIAspectRatioConstraint")
	cardAsp.AspectRatio = 0.68
	cardAsp.Parent = card
	addCorner(card, 0.05)
	addStroke(card, THEME.AmberBright, 5)

	local cardGrad = Instance.new("UIGradient")
	cardGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(165, 95, 20)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(52, 32, 14)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 14, 12)),
	})
	cardGrad.Rotation = 90
	cardGrad.Parent = card

	local portraitImg = Instance.new("ImageLabel")
	portraitImg.Name = "CharacterPortrait"
	portraitImg.AnchorPoint = Vector2.new(0.5, 0)
	portraitImg.Position = UDim2.fromScale(0.5, 0.03)
	portraitImg.Size = UDim2.fromScale(0.94, 0.62)
	portraitImg.BackgroundTransparency = 1
	portraitImg.ScaleType = Enum.ScaleType.Fit
	portraitImg.ZIndex = 16
	portraitImg.Parent = card

	local starsLbl = Instance.new("TextLabel")
	starsLbl.AnchorPoint = Vector2.new(0.5, 0)
	starsLbl.Position = UDim2.fromScale(0.5, 0.61)
	starsLbl.Size = UDim2.fromScale(0.75, 0.08)
	starsLbl.BackgroundTransparency = 1
	starsLbl.Text = "★★★☆☆"
	starsLbl.TextColor3 = THEME.AmberBright
	starsLbl.Font = THEME.FontBlack
	starsLbl.TextScaled = true
	starsLbl.ZIndex = 17
	starsLbl.Parent = card
	addTextStroke(starsLbl, THEME.Obsidian, 2)

	local styleNameLbl = Instance.new("TextLabel")
	styleNameLbl.AnchorPoint = Vector2.new(0.5, 0)
	styleNameLbl.Position = UDim2.fromScale(0.5, 0.69)
	styleNameLbl.Size = UDim2.fromScale(0.9, 0.17)
	styleNameLbl.BackgroundTransparency = 1
	styleNameLbl.Text = "BOXER"
	styleNameLbl.TextColor3 = THEME.AmberBright
	styleNameLbl.Font = THEME.FontBlack
	styleNameLbl.TextScaled = true
	styleNameLbl.ZIndex = 17
	styleNameLbl.Parent = card
	addTextStroke(styleNameLbl, THEME.Obsidian, 3.5)

	local subLbl = Instance.new("TextLabel")
	subLbl.AnchorPoint = Vector2.new(0.5, 0)
	subLbl.Position = UDim2.fromScale(0.5, 0.87)
	subLbl.Size = UDim2.fromScale(0.85, 0.075)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "STARTER STYLE"
	subLbl.TextColor3 = THEME.White
	subLbl.Font = THEME.FontBold
	subLbl.TextScaled = true
	subLbl.ZIndex = 17
	subLbl.Parent = card

	-- Ambient spotlight sway & sunburst spin
	local t0 = os.clock()
	track(RunService.RenderStepped:Connect(function(dt: number)
		local elapsed = os.clock() - t0
		leftBeam.Rotation = -28 + math.sin(elapsed * 1.0) * 6
		rightBeam.Rotation = 28 - math.sin(elapsed * 1.0 + 0.6) * 6
		if sunburst.Visible then
			sunburst.Rotation = (sunburst.Rotation + dt * 24) % 360
		end
	end))

	-- Foil sheen loop while idle
	local opened = false
	task.spawn(function()
		while not isDestroyed and not opened and packSheen.Parent do
			packSheen.Position = UDim2.fromScale(-0.45, 0.5)
			local s = tween(packSheen, 0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Position = UDim2.fromScale(1.45, 0.5),
			})
			s.Completed:Wait()
			task.wait(1.5)
		end
	end)

	-- Entrance: Ragdoll bounce drop-in for the foil pack
	task.spawn(function()
		packRoot.Rotation = -18
		local drop = tween(packRoot, 0.65, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.5, 0.52),
			Rotation = 0,
		})
		drop.Completed:Wait()
		if isDestroyed then
			return
		end

		openBtn.Visible = true
		openBtn.Size = UDim2.fromScale(0.01, 0.01)
		tween(openBtn, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.22, 0.085),
		})
		GuiService.SelectedObject = openBtn
	end)

	local busy = false
	local unlockedStyleId: string? = nil

	openBtn.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		openBtn.Active = false
		statusText.Text = ""

		local ok, result = pcall(function()
			return openPackRemote:InvokeServer()
		end)
		local response: StarterPackConfig.OpenPackResponse? = if ok then result else nil

		if isDestroyed then
			return
		end

		-- ALREADY_OWNED still carries the saved style, so show that instead of an error
		local gotStyle = response ~= nil
			and response.style ~= nil
			and (response.ok or response.reason == "ALREADY_OWNED")
		if not response or not gotStyle then
			busy = false
			openBtn.Active = true
			statusText.Text = "Could not open pack — please try again."
			return
		end

		opened = true
		local style = response.style :: StarterPackConfig.StyleEntry
		unlockedStyleId = style.id
		openBtn.Visible = false

		-- 1. Ragdoll wobble & glow charge-up
		tween(packStroke, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Thickness = 8,
			Color = THEME.AmberBright,
		})
		for _, angle in { -7, 8, -12, 13, -17, 17, 0 } do
			local w = tween(packRoot, 0.055, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Rotation = angle,
			})
			w.Completed:Wait()
		end

		-- 2. Foil top strip tears off & spins away
		local tear = tween(topSeal, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(1.4, -0.55),
			Rotation = 65,
			BackgroundTransparency = 1,
		})
		tear.Completed:Connect(function()
			topSeal.Visible = false -- outline and label don't fade with the fill
		end)
		task.wait(0.12)

		-- 3. Golden flash + sunburst + concentric halos + sparks
		flash.Visible = true
		local flashIn = tween(flash, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			BackgroundTransparency = 0.1,
		})
		flashIn.Completed:Wait()

		-- Shift the opened foil pack slightly left (like the opened crate in the image)
		tween(packRoot, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.41, 0.54),
			Rotation = -6,
			Size = UDim2.fromScale(0.22, 0.42),
		})

		sunburst.Visible = true
		innerHalo.Visible = true
		outerHalo.Visible = true
		tween(sunburst, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(1.15, 1.15),
		})
		spawnSparks(backdrop, 26)

		-- 4. Populate & launch the tilted Fight Night Character Card
		local stars = math.clamp(style.stars, 1, 5)
		starsLbl.Text = string.rep("★", stars) .. string.rep("☆", 5 - stars)
		styleNameLbl.Text = string.upper(style.displayName)
		subLbl.Text = string.upper(style.tagline)
		if style.portraitImageId ~= "" then
			portraitImg.Image = style.portraitImageId
		else
			buildFallbackPortrait(portraitImg :: any, style) -- built-in portrait until real art is uploaded
		end

		card.Visible = true
		card.Size = UDim2.fromScale(0.03, 0.03)
		card.Rotation = -12

		tween(flash, 0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			BackgroundTransparency = 1,
		})
		local pop = tween(card, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.27, 0.54),
			Rotation = 8,
		})
		pop.Completed:Wait()
		flash.Visible = false

		equipBtn.Visible = true
		equipBtn.Size = UDim2.fromScale(0.01, 0.01)
		tween(equipBtn, 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.22, 0.075),
		})
		GuiService.SelectedObject = equipBtn
	end)

	equipBtn.Activated:Connect(function()
		if not unlockedStyleId then
			return
		end
		local styleId = unlockedStyleId
		local fade = tween(backdrop, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			BackgroundTransparency = 1,
		})
		fade.Completed:Wait()
		StarterPackUI.Destroy()
		onComplete(styleId)
	end)
end

return StarterPackUI
