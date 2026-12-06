--!strict
-- Starter Pack opening: arena intro, 3D hard-case crate with a hinged lid,
-- burst, and a flipping fighter card showing the player's real dressed fighter.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))

type StyleEntry = StarterPackConfig.StyleEntry
type OpenPackResponse = StarterPackConfig.OpenPackResponse

local THEME = {
	Obsidian = Color3.fromRGB(9, 10, 14),
	ArenaDark = Color3.fromRGB(14, 15, 20),
	Gunmetal = Color3.fromRGB(30, 33, 42),
	GunmetalDark = Color3.fromRGB(18, 20, 26),
	MetalBorder = Color3.fromRGB(78, 84, 98),
	Amber = Color3.fromRGB(245, 166, 35),
	AmberBright = Color3.fromRGB(255, 224, 130),
	AmberDeep = Color3.fromRGB(172, 88, 12),
	GoldLight = Color3.fromRGB(255, 240, 175),
	White = Color3.fromRGB(248, 249, 252),
	Silver = Color3.fromRGB(190, 196, 210),
	StarOff = Color3.fromRGB(82, 86, 98),
	ErrorRed = Color3.fromRGB(255, 110, 100),
	FontBlack = Enum.Font.GothamBlack,
	FontBold = Enum.Font.GothamBold,
}

local MAX_ACTIVE_SPARKS = 40

local StarterPackUI = {}

local activeGui: ScreenGui? = nil
local activeConnections: { RBXScriptConnection } = {}
local activeSessionToken = 0
local activeSparkCount = 0

local function isAlive(token: number): boolean
	return token == activeSessionToken and activeGui ~= nil
end

local function track(conn: RBXScriptConnection)
	table.insert(activeConnections, conn)
end

local function addCorner(parent: Instance, scale: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
	return c
end

local function addBorderStroke(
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
	thickness: number,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

local function tween(
	inst: Instance,
	duration: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	props: { [string]: any }
): Tween
	local t = TweenService:Create(inst, TweenInfo.new(duration, style, direction), props)
	t:Play()
	return t
end

-- Screen shake on the stage container
local function shakeStage(stage: Frame, duration: number, intensity: number, token: number)
	task.spawn(function()
		local rng = Random.new()
		local start = os.clock()
		while isAlive(token) do
			local elapsed = os.clock() - start
			if elapsed >= duration then
				break
			end
			local decay = 1 - (elapsed / duration)
			local dx = rng:NextNumber(-intensity, intensity) * decay
			local dy = rng:NextNumber(-intensity, intensity) * decay
			stage.Position = UDim2.fromScale(0.5 + dx, 0.5 + dy)
			RunService.RenderStepped:Wait()
		end
		if isAlive(token) then
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)
end

-- Expanding shockwave ring
local function spawnShockwave(
	parent: Instance,
	center: UDim2,
	startScale: number,
	endScale: number,
	duration: number,
	color: Color3,
	thickness: number,
	token: number
)
	local ring = Instance.new("Frame")
	ring.Name = "ShockwaveRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = center
	ring.Size = UDim2.fromScale(startScale, startScale)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 13
	ring.Parent = parent

	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 1
	asp.Parent = ring
	addCorner(ring, 0.5)

	local stroke = addBorderStroke(ring, color, thickness, 0)
	tween(ring, duration, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out, {
		Size = UDim2.fromScale(endScale, endScale),
	})
	local fade = tween(stroke, duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
		Thickness = 1,
		Transparency = 1,
	})
	fade.Completed:Connect(function()
		if ring.Parent then
			ring.Visible = false
			ring:Destroy()
		end
		if not isAlive(token) then
			return
		end
	end)
end

-- Burst sparks capped at MAX_ACTIVE_SPARKS
local function spawnSparkBurst(
	parent: Instance,
	centerX: number,
	centerY: number,
	count: number,
	colorA: Color3,
	colorB: Color3
)
	local rng = Random.new()
	for _ = 1, count do
		if activeSparkCount >= MAX_ACTIVE_SPARKS then
			break
		end
		activeSparkCount += 1

		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(centerX, centerY)
		spark.Size = UDim2.fromScale(rng:NextNumber(0.005, 0.013), rng:NextNumber(0.018, 0.048))
		spark.BackgroundColor3 = if rng:NextNumber() > 0.35 then colorA else colorB
		spark.BorderSizePixel = 0
		spark.ZIndex = 14
		spark.Parent = parent
		addCorner(spark, 0.5)

		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(0.22, 0.56)
		spark.Rotation = math.deg(angle) + 90

		local dur = rng:NextNumber(0.4, 0.85)
		local move = tween(spark, dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(
				centerX + math.cos(angle) * dist,
				centerY + math.sin(angle) * dist
			),
			Size = UDim2.fromScale(0.002, 0.002),
			BackgroundTransparency = 1,
		})
		move.Completed:Connect(function()
			activeSparkCount = math.max(0, activeSparkCount - 1)
			spark.Visible = false
			spark:Destroy()
		end)
	end
end

-- Slow drifting ambient ember
local function spawnFloatingEmber(parent: Instance)
	if activeSparkCount >= MAX_ACTIVE_SPARKS then
		return
	end
	activeSparkCount += 1

	local rng = Random.new()
	local startX = rng:NextNumber(0.1, 0.9)
	local ember = Instance.new("Frame")
	ember.AnchorPoint = Vector2.new(0.5, 0.5)
	ember.Position = UDim2.fromScale(startX, 1.04)
	local s = rng:NextNumber(0.005, 0.011)
	ember.Size = UDim2.fromScale(s, s)
	ember.BackgroundColor3 = if rng:NextNumber() > 0.4 then THEME.AmberBright else THEME.Amber
	ember.BackgroundTransparency = rng:NextNumber(0.1, 0.4)
	ember.BorderSizePixel = 0
	ember.ZIndex = 7
	ember.Parent = parent

	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 1
	asp.Parent = ember
	addCorner(ember, 0.5)

	local dur = rng:NextNumber(2.2, 3.8)
	local drift = tween(ember, dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, {
		Position = UDim2.fromScale(
			startX + rng:NextNumber(-0.08, 0.08),
			rng:NextNumber(0.15, 0.45)
		),
		BackgroundTransparency = 1,
	})
	drift.Completed:Connect(function()
		activeSparkCount = math.max(0, activeSparkCount - 1)
		ember.Visible = false
		ember:Destroy()
	end)
end

-- Builds the stadium spotlight rigs + volumetric beams
type SpotlightRig = {
	bulbs: { Frame },
	beam: Frame,
	baseRot: number,
}

local function buildArenaSpotlights(parent: Instance): (SpotlightRig, SpotlightRig)
	local function createRig(side: number): SpotlightRig
		local isLeft = side == -1
		local anchorX = if isLeft then 0.13 else 0.87
		local baseRot = if isLeft then -26 else 26

		local beam = Instance.new("Frame")
		beam.Name = if isLeft then "LeftBeam" else "RightBeam"
		beam.AnchorPoint = Vector2.new(0.5, 0)
		beam.Position = UDim2.fromScale(anchorX, -0.08)
		beam.Size = UDim2.fromScale(0.24, 1.4)
		beam.Rotation = baseRot
		beam.BackgroundColor3 = THEME.AmberBright
		beam.BackgroundTransparency = 1
		beam.BorderSizePixel = 0
		beam.ZIndex = 2
		beam.Parent = parent

		local beamGrad = Instance.new("UIGradient")
		beamGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.45, 0.52),
			NumberSequenceKeypoint.new(1, 1),
		})
		beamGrad.Rotation = 90
		beamGrad.Parent = beam

		-- Stadium bulb bar
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(if isLeft then 0.14 else 0.86, 0.16)
		bar.Size = UDim2.fromScale(0.16, 0.045)
		bar.Rotation = if isLeft then 22 else -22
		bar.BackgroundTransparency = 1
		bar.ZIndex = 4
		bar.Parent = parent

		local bulbs: { Frame } = {}
		for i = 0, 2 do
			local bulb = Instance.new("Frame")
			bulb.AnchorPoint = Vector2.new(0.5, 0.5)
			bulb.Position = UDim2.fromScale(0.2 + i * 0.3, 0.5)
			bulb.Size = UDim2.fromScale(0.17, 0.78)
			bulb.BackgroundColor3 = THEME.AmberBright
			bulb.BackgroundTransparency = 1
			bulb.ZIndex = 4
			bulb.Parent = bar

			local asp = Instance.new("UIAspectRatioConstraint")
			asp.AspectRatio = 1
			asp.Parent = bulb
			addCorner(bulb, 0.5)
			addBorderStroke(bulb, THEME.Amber, 4, 0.5)
			table.insert(bulbs, bulb)
		end

		return {
			bulbs = bulbs,
			beam = beam,
			baseRot = baseRot,
		}
	end

	return createRig(-1), createRig(1)
end

-- Crowd silhouettes + warm amber arena floor haze
local function buildCrowdAndHaze(parent: Instance)
	local layer = Instance.new("Frame")
	layer.Name = "CrowdAndHaze"
	layer.AnchorPoint = Vector2.new(0.5, 1)
	layer.Position = UDim2.fromScale(0.5, 1)
	layer.Size = UDim2.fromScale(1, 0.34)
	layer.BackgroundTransparency = 1
	layer.ZIndex = 3
	layer.Parent = parent

	local haze = Instance.new("Frame")
	haze.Size = UDim2.fromScale(1, 1)
	haze.BackgroundColor3 = THEME.AmberDeep
	haze.BackgroundTransparency = 0.65
	haze.BorderSizePixel = 0
	haze.ZIndex = 3
	haze.Parent = layer

	local hazeGrad = Instance.new("UIGradient")
	hazeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 0.5),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	hazeGrad.Rotation = 90
	hazeGrad.Parent = haze

	local rng = Random.new(108)
	for side = 1, 2 do
		for i = 1, 11 do
			local x = if side == 1 then (i - 1) * 0.03 + 0.015 else 1 - ((i - 1) * 0.03 + 0.015)
			local h = rng:NextNumber(0.3, 0.62)
			local person = Instance.new("Frame")
			person.AnchorPoint = Vector2.new(0.5, 1)
			person.Position = UDim2.fromScale(x, 1.06)
			person.Size = UDim2.fromScale(0.036, h)
			person.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
			person.BackgroundTransparency = 0.22
			person.BorderSizePixel = 0
			person.ZIndex = 4
			person.Parent = layer
			addCorner(person, 0.45)
		end
	end
end

-- Thin metallic HUD frame with angled corner cut-outs, RAGDOLL MMA branding, and amber stripes (no coin counters)
local function buildHudChrome(parent: Instance)
	local chrome = Instance.new("Frame")
	chrome.Name = "HudChrome"
	chrome.AnchorPoint = Vector2.new(0.5, 0.5)
	chrome.Position = UDim2.fromScale(0.5, 0.5)
	chrome.Size = UDim2.fromScale(0.955, 0.86) -- inside the letterbox bars
	chrome.BackgroundTransparency = 1
	chrome.ZIndex = 24
	chrome.Parent = parent
	addCorner(chrome, 0.014)
	addBorderStroke(chrome, THEME.MetalBorder, 1.5, 0.35)

	-- Angled corner cut-out accents
	local function addCornerCut(pos: UDim2, anchor: Vector2, rot: number)
		local cut = Instance.new("Frame")
		cut.AnchorPoint = anchor
		cut.Position = pos
		cut.Size = UDim2.fromScale(0.03, 0.004)
		cut.Rotation = rot
		cut.BackgroundColor3 = THEME.MetalBorder
		cut.BackgroundTransparency = 0.25
		cut.BorderSizePixel = 0
		cut.ZIndex = 25
		cut.Parent = chrome
	end
	addCornerCut(UDim2.fromScale(0.17, 0.02), Vector2.new(0.5, 0.5), -35)
	addCornerCut(UDim2.fromScale(0.83, 0.98), Vector2.new(0.5, 0.5), -35)

	-- Left edge amber tick bar (like the concept)
	local leftTick = Instance.new("Frame")
	leftTick.AnchorPoint = Vector2.new(0, 0.5)
	leftTick.Position = UDim2.fromScale(0.012, 0.5)
	leftTick.Size = UDim2.fromScale(0.0035, 0.24)
	leftTick.BackgroundColor3 = THEME.Amber
	leftTick.BorderSizePixel = 0
	leftTick.ZIndex = 25
	leftTick.Parent = chrome
	addCorner(leftTick, 0.5)

	local function makeBrand(pos: UDim2, anchor: Vector2, heightScale: number)
		local row = Instance.new("Frame")
		row.AnchorPoint = anchor
		row.Position = pos
		row.Size = UDim2.fromScale(0.18, heightScale)
		row.BackgroundTransparency = 1
		row.ZIndex = 25
		row.Parent = chrome

		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0.03, 0)
		list.Parent = row

		local w1 = Instance.new("TextLabel")
		w1.Size = UDim2.fromScale(0.58, 1)
		w1.BackgroundTransparency = 1
		w1.Text = "RAGDOLL"
		w1.TextColor3 = THEME.White
		w1.Font = THEME.FontBlack
		w1.TextScaled = true
		w1.TextXAlignment = Enum.TextXAlignment.Left
		w1.ZIndex = 25
		w1.Parent = row

		local w2 = Instance.new("TextLabel")
		w2.Size = UDim2.fromScale(0.36, 1)
		w2.BackgroundTransparency = 1
		w2.Text = "MMA"
		w2.TextColor3 = THEME.Amber
		w2.Font = THEME.FontBlack
		w2.TextScaled = true
		w2.TextXAlignment = Enum.TextXAlignment.Left
		w2.ZIndex = 25
		w2.Parent = row
	end

	makeBrand(UDim2.fromScale(0.012, 0.01), Vector2.new(0, 0), 0.036)
	makeBrand(UDim2.fromScale(0.012, 0.99), Vector2.new(0, 1), 0.032)

	-- Bottom-right diagonal amber stripes
	for i = 0, 2 do
		local stripe = Instance.new("Frame")
		stripe.AnchorPoint = Vector2.new(1, 1)
		stripe.Position = UDim2.fromScale(0.988 - i * 0.015, 0.99)
		stripe.Size = UDim2.fromScale(0.007, 0.036)
		stripe.Rotation = 25
		stripe.BackgroundColor3 = THEME.Amber
		stripe.BorderSizePixel = 0
		stripe.ZIndex = 25
		stripe.Parent = chrome
	end
end

-- Two-tone "STARTER PACK" header
local function buildTwoToneTitle(parent: Instance): (Frame, UIScale)
	local holder = Instance.new("Frame")
	holder.Name = "TitleHolder"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.13)
	holder.Size = UDim2.fromScale(0.68, 0.12)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.ZIndex = 16
	holder.Parent = parent

	local scaleObj = Instance.new("UIScale")
	scaleObj.Scale = 1.3
	scaleObj.Parent = holder

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.022, 0)
	layout.Parent = holder

	local starterLbl = Instance.new("TextLabel")
	starterLbl.Size = UDim2.fromScale(0.55, 1)
	starterLbl.BackgroundTransparency = 1
	starterLbl.Text = "STARTER"
	starterLbl.TextXAlignment = Enum.TextXAlignment.Right
	starterLbl.TextColor3 = THEME.White
	starterLbl.Font = THEME.FontBlack
	starterLbl.TextScaled = true
	starterLbl.ZIndex = 16
	starterLbl.Parent = holder
	addTextStroke(starterLbl, THEME.Obsidian, 4)

	local silverGrad = Instance.new("UIGradient")
	silverGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.White),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(224, 228, 236)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(142, 148, 162)),
	})
	silverGrad.Rotation = 90
	silverGrad.Parent = starterLbl

	local packLbl = Instance.new("TextLabel")
	packLbl.Size = UDim2.fromScale(0.36, 1)
	packLbl.BackgroundTransparency = 1
	packLbl.Text = "PACK"
	packLbl.TextXAlignment = Enum.TextXAlignment.Left
	packLbl.TextColor3 = THEME.AmberBright
	packLbl.Font = THEME.FontBlack
	packLbl.TextScaled = true
	packLbl.ZIndex = 16
	packLbl.Parent = holder
	addTextStroke(packLbl, THEME.Obsidian, 4)

	local goldGrad = Instance.new("UIGradient")
	goldGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.GoldLight),
		ColorSequenceKeypoint.new(0.5, THEME.Amber),
		ColorSequenceKeypoint.new(1, THEME.AmberDeep),
	})
	goldGrad.Rotation = 90
	goldGrad.Parent = packLbl

	return holder, scaleObj
end

-- Rotating gold sunburst + two concentric glowing halo rings
local function buildSunburstAndHalos(parent: Instance): (Frame, Frame, Frame)
	local sunburst = Instance.new("Frame")
	sunburst.Name = "Sunburst"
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
		ray.Size = UDim2.fromScale(1.3, 0.03)
		ray.Rotation = (360 / 14) * i
		ray.BackgroundColor3 = THEME.AmberBright
		ray.BackgroundTransparency = 0.42
		ray.BorderSizePixel = 0
		ray.ZIndex = 5
		ray.Parent = sunburst

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.12),
			NumberSequenceKeypoint.new(0.55, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
	end

	local function makeHalo(thickness: number): Frame
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.52)
		ring.Size = UDim2.fromScale(0.01, 0.01)
		ring.BackgroundTransparency = 1
		ring.Visible = false
		ring.ZIndex = 6
		ring.Parent = parent

		local asp = Instance.new("UIAspectRatioConstraint")
		asp.AspectRatio = 1
		asp.Parent = ring
		addCorner(ring, 0.5)
		addBorderStroke(ring, THEME.AmberBright, thickness, 0.22)
		return ring
	end

	return sunburst, makeHalo(5), makeHalo(2.5)
end

-- Dark metal + amber hexagonal-style "REVEAL!" button matching the concept image
local function buildRevealButton(parent: Instance): (TextButton, UIScale)
	local btn = Instance.new("TextButton")
	btn.Name = "RevealButton"
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = UDim2.fromScale(0.21, 0.53)
	btn.Size = UDim2.fromScale(0.21, 0.088)
	btn.BackgroundColor3 = THEME.GunmetalDark
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Selectable = true
	btn.Visible = false
	btn.ZIndex = 20
	btn.Parent = parent

	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 3.1
	asp.Parent = btn

	local scaleObj = Instance.new("UIScale")
	scaleObj.Scale = 0.01
	scaleObj.Parent = btn

	addCorner(btn, 0.26)
	addBorderStroke(btn, THEME.AmberBright, 3)

	local inner = Instance.new("Frame")
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.93, 0.78)
	inner.BackgroundColor3 = THEME.AmberDeep
	inner.ZIndex = 21
	inner.Parent = btn
	addCorner(inner, 0.2)
	addBorderStroke(inner, THEME.Amber, 1.5)

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(215, 128, 22)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(92, 50, 12)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 22, 12)),
	})
	grad.Rotation = 90
	grad.Parent = inner

	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(0.84, 0.7)
	lbl.BackgroundTransparency = 1
	lbl.Text = "REVEAL!"
	lbl.TextColor3 = THEME.White
	lbl.Font = THEME.FontBlack
	lbl.TextScaled = true
	lbl.ZIndex = 22
	lbl.Parent = inner
	addTextStroke(lbl, THEME.Obsidian, 2.5)

	return btn, scaleObj
end

-- 3D Gunmetal Hard-Case Crate in a ViewportFrame with a real hinged lid and popping latches
type Crate3D = {
	container: Frame,
	viewport: ViewportFrame,
	clickArea: TextButton,
	seamGlow: Frame,
	lidPivot: CFrame,
	lidParts: { { part: BasePart, offset: CFrame } },
	latches: { BasePart },
	innerGlowPart: BasePart,
	setLidAngle: (deg: number) -> (),
	popLatch: (index: number) -> (),
}

local function buildCrate3D(parent: Instance): Crate3D
	local container = Instance.new("Frame")
	container.Name = "CrateContainer"
	container.AnchorPoint = Vector2.new(0.5, 0.5)
	container.Position = UDim2.fromScale(0.5, -0.35)
	container.Size = UDim2.fromScale(0.46, 0.56)
	container.BackgroundTransparency = 1
	container.ZIndex = 9
	container.Parent = parent

	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 1.15
	asp.Parent = container

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(105, 112, 130)
	viewport.LightColor = Color3.fromRGB(255, 224, 165)
	viewport.LightDirection = Vector3.new(-0.6, -0.8, -0.5)
	viewport.ZIndex = 10
	viewport.Parent = container

	local world = Instance.new("WorldModel")
	world.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.CFrame = CFrame.lookAt(Vector3.new(4.6, 2.9, 7.4), Vector3.new(0, -0.35, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local gunmetal = Color3.fromRGB(46, 51, 62)
	local gunmetalDark = Color3.fromRGB(28, 31, 38)
	local latchSilver = Color3.fromRGB(160, 168, 182)

	local function makePart(
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material?
	): BasePart
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Parent = world
		return p
	end

	-- Crate base body
	makePart(Vector3.new(4.2, 1.8, 2.8), CFrame.new(0, -0.9, 0), gunmetal, Enum.Material.Metal)
	-- Side structural ribs
	for _, xPos in { -1.5, 0, 1.5 } do
		makePart(
			Vector3.new(0.28, 1.88, 2.94),
			CFrame.new(xPos, -0.9, 0),
			gunmetalDark,
			Enum.Material.Metal
		)
	end
	-- Corner bumpers
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			makePart(
				Vector3.new(0.45, 1.92, 0.45),
				CFrame.new(sx * 2.0, -0.9, sz * 1.3),
				gunmetalDark,
				Enum.Material.Metal
			)
		end
	end
	-- Side handle
	makePart(
		Vector3.new(0.18, 0.65, 0.9),
		CFrame.new(-2.18, -0.9, 0),
		latchSilver,
		Enum.Material.Metal
	)

	-- Inner golden glow block inside the crate
	-- Neon seam between lid and base: peeks out as a glowing line, lights the inside once open
	local innerGlowPart = makePart(
		Vector3.new(4.22, 0.07, 2.82),
		CFrame.new(0, -0.01, 0),
		THEME.AmberBright,
		Enum.Material.Neon
	)
	innerGlowPart.Transparency = 0.55

	-- Hinged lid (pivots around back edge at y = 0, z = -1.4)
	local lidPivot = CFrame.new(0, 0, -1.4)
	local lidParts: { { part: BasePart, offset: CFrame } } = {}

	local function addLidPart(
		size: Vector3,
		worldCf: CFrame,
		color: Color3,
		material: Enum.Material?
	)
		local p = makePart(size, worldCf, color, material)
		table.insert(lidParts, {
			part = p,
			offset = lidPivot:ToObjectSpace(worldCf),
		})
	end

	addLidPart(Vector3.new(4.24, 0.72, 2.84), CFrame.new(0, 0.36, 0), gunmetal, Enum.Material.Metal)
	addLidPart(
		Vector3.new(3.7, 0.22, 2.2),
		CFrame.new(0, 0.78, 0),
		gunmetalDark,
		Enum.Material.Metal
	)
	for _, xPos in { -1.5, 0, 1.5 } do
		addLidPart(
			Vector3.new(0.3, 0.82, 2.96),
			CFrame.new(xPos, 0.38, 0),
			gunmetalDark,
			Enum.Material.Metal
		)
	end

	-- Two front metal latches
	local latchLeft = makePart(
		Vector3.new(0.42, 0.75, 0.22),
		CFrame.new(-1.05, -0.05, 1.48),
		latchSilver,
		Enum.Material.Metal
	)
	local latchRight = makePart(
		Vector3.new(0.42, 0.75, 0.22),
		CFrame.new(1.05, -0.05, 1.48),
		latchSilver,
		Enum.Material.Metal
	)
	local latches: { BasePart } = { latchLeft, latchRight }

	-- Warm light seam glow overlay in 2D
	local seamGlow = Instance.new("Frame")
	seamGlow.Name = "SeamGlow"
	seamGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	seamGlow.Position = UDim2.fromScale(0.5, 0.48)
	seamGlow.Size = UDim2.fromScale(0.52, 0.04)
	seamGlow.BackgroundColor3 = THEME.AmberBright
	seamGlow.BackgroundTransparency = 0.65
	seamGlow.BorderSizePixel = 0
	seamGlow.ZIndex = 11
	seamGlow.Visible = false -- replaced by the 3D neon seam
	seamGlow.Parent = container
	addCorner(seamGlow, 0.5)

	-- Invisible button over crate so tapping the crate also opens it
	local clickArea = Instance.new("TextButton")
	clickArea.Name = "CrateClickArea"
	clickArea.Size = UDim2.fromScale(0.85, 0.85)
	clickArea.AnchorPoint = Vector2.new(0.5, 0.5)
	clickArea.Position = UDim2.fromScale(0.5, 0.5)
	clickArea.BackgroundTransparency = 1
	clickArea.Text = ""
	clickArea.Selectable = false
	clickArea.ZIndex = 12
	clickArea.Parent = container

	local function setLidAngle(deg: number)
		-- Negative X rotation swings the front of the lid upward around the rear hinge
		local rotPivot = lidPivot * CFrame.Angles(math.rad(-deg), 0, 0)
		for _, item in lidParts do
			item.part.CFrame = rotPivot * item.offset
		end
	end

	local function popLatch(index: number)
		local latch = latches[index]
		if not latch then
			return
		end
		tween(latch, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			CFrame = latch.CFrame * CFrame.new(0, 0.25, 0.45) * CFrame.Angles(math.rad(-42), 0, 0),
		})
	end

	setLidAngle(0)

	return {
		container = container,
		viewport = viewport,
		clickArea = clickArea,
		seamGlow = seamGlow,
		lidPivot = lidPivot,
		lidParts = lidParts,
		latches = latches,
		innerGlowPart = innerGlowPart,
		setLidAngle = setLidAngle,
		popLatch = popLatch,
	}
end

-- Applies fighting stance rotations to Motor6D C0s and propagates CFrames for anchored ViewportFrame preview
local function poseRagdollFighter(clone: Model, styleId: string)
	-- Outfit pieces (gloves, cuffs, muscles, shorts) are welded to the limbs. The clone is
	-- anchored, so remember where each sits relative to its limb and put it back after posing.
	local weldOffsets: { { base: BasePart, part: BasePart, offset: CFrame } } = {}
	for _, desc in clone:GetDescendants() do
		if desc:IsA("WeldConstraint") or desc:IsA("Weld") then
			local p0 = (desc :: any).Part0
			local p1 = (desc :: any).Part1
			if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
				table.insert(
					weldOffsets,
					{ base = p0, part = p1, offset = p0.CFrame:ToObjectSpace(p1.CFrame) }
				)
			end
		end
	end

	local motorsByName: { [string]: Motor6D } = {}
	for _, desc in clone:GetDescendants() do
		if desc:IsA("Motor6D") then
			motorsByName[desc.Name] = desc
		end
	end

	local function rotateMotor(name: string, rx: number, ry: number, rz: number)
		local m = motorsByName[name]
		if m then
			m.C0 = m.C0 * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
		end
	end

	if styleId == "Boxer" then
		-- Classic high guard: elbows tucked, big red gloves up by chin
		rotateMotor("RightShoulder", 78, -22, -16)
		rotateMotor("RightElbow", 88, 0, 0)
		rotateMotor("LeftShoulder", 84, 24, 18)
		rotateMotor("LeftElbow", 94, 0, 0)
		rotateMotor("RightHip", -10, 0, 6)
		rotateMotor("LeftHip", 10, 0, -6)
	elseif styleId == "Wrestler" then
		-- Low, wide grappling stance with arms ready to shoot
		rotateMotor("RightShoulder", 48, -18, 22)
		rotateMotor("RightElbow", 52, 0, 0)
		rotateMotor("LeftShoulder", 55, 18, -22)
		rotateMotor("LeftElbow", 58, 0, 0)
		rotateMotor("RightHip", 22, 0, 10)
		rotateMotor("LeftHip", 18, 0, -10)
	else
		-- Kickboxer: dynamic Muay Thai guard
		rotateMotor("RightShoulder", 72, -15, -10)
		rotateMotor("RightElbow", 78, 0, 0)
		rotateMotor("LeftShoulder", 86, 18, 12)
		rotateMotor("LeftElbow", 64, 0, 0)
		rotateMotor("RightHip", -14, 0, 8)
		rotateMotor("LeftHip", 16, 0, -8)
	end

	-- Propagate Motor6D transforms down the hierarchy so anchored parts reflect the new pose immediately
	local rootPart = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
	if not rootPart or not rootPart:IsA("BasePart") then
		return
	end

	local motors: { Motor6D } = {}
	for _, desc in clone:GetDescendants() do
		if desc:IsA("Motor6D") and desc.Part0 and desc.Part1 then
			table.insert(motors, desc)
		end
	end

	local visited: { [BasePart]: boolean } = { [rootPart] = true }
	local queue: { BasePart } = { rootPart }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		for _, m in motors do
			if m.Part0 == current and m.Part1 and not visited[m.Part1] then
				visited[m.Part1] = true
				m.Part1.CFrame = current.CFrame * m.C0 * m.C1:Inverse()
				table.insert(queue, m.Part1)
			end
		end
	end

	for _, w in weldOffsets do
		w.part.CFrame = w.base.CFrame * w.offset
	end
end

-- Waits up to ~3s for StyleService to dress the character, then clones and sanitizes it for the card ViewportFrame
local function waitForDressedCharacter(player: Player, styleId: string, token: number): Model?
	local deadline = os.clock() + 3.0
	while isAlive(token) and os.clock() < deadline do
		local char = player.Character
		if
			char
			and char:GetAttribute("FighterStyle") == styleId
			and char:FindFirstChild("StyleOutfit") ~= nil
		then
			return char
		end
		task.wait(0.08)
	end
	return nil
end

local function isAllowedCloneInstance(inst: Instance): boolean
	return inst:IsA("BasePart")
		or inst:IsA("Folder")
		or inst:IsA("Model")
		or inst:IsA("Attachment")
		or inst:IsA("Constraint")
		or inst:IsA("WeldConstraint")
		or inst:IsA("Weld")
		or inst:IsA("Motor6D")
		or inst:IsA("Humanoid")
end

local function populateFighterPortrait(
	portraitHolder: Frame,
	style: StyleEntry,
	player: Player,
	token: number
): (() -> ())?
	local character = waitForDressedCharacter(player, style.id, token)
	if not isAlive(token) then
		return nil
	end

	if character then
		local prevArchivable = character.Archivable
		character.Archivable = true
		local clone = character:Clone()
		character.Archivable = prevArchivable

		if clone then
			-- Strip scripts, humanoid display name, and anything not in the whitelist
			for _, desc in clone:GetDescendants() do
				if desc:IsA("Humanoid") then
					desc.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					desc.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
					desc.NameDisplayDistance = 0
					desc.HealthDisplayDistance = 0
				elseif desc:IsA("LuaSourceContainer") or not isAllowedCloneInstance(desc) then
					desc:Destroy()
				end
			end

			for _, desc in clone:GetDescendants() do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
				end
			end

			local vp = Instance.new("ViewportFrame")
			vp.Name = "FighterViewport"
			vp.Size = UDim2.fromScale(1, 1)
			vp.BackgroundTransparency = 1
			vp.Ambient = Color3.fromRGB(130, 118, 108)
			vp.LightColor = Color3.fromRGB(255, 226, 178) -- Warm key light from upper-left
			vp.LightDirection = Vector3.new(-0.65, -0.75, -0.45)
			vp.ZIndex = 17
			vp.Parent = portraitHolder

			local world = Instance.new("WorldModel")
			world.Parent = vp

			-- Center clone at origin and face +Z
			local root = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart
			if root and root:IsA("BasePart") then
				clone.PrimaryPart = root
				clone:PivotTo(CFrame.Angles(0, math.pi, 0)) -- turn to face the camera on +Z
			end
			clone.Parent = world

			poseRagdollFighter(clone, style.id)

			-- Amber rim light from behind
			local rimAnchor = Instance.new("Part")
			rimAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
			rimAnchor.Transparency = 1
			rimAnchor.Anchored = true
			rimAnchor.CFrame = CFrame.new(1.5, 2.2, -3.2)
			rimAnchor.Parent = world

			local rimLight = Instance.new("PointLight")
			rimLight.Color = THEME.Amber
			rimLight.Brightness = 4
			rimLight.Range = 14
			rimLight.Parent = rimAnchor

			-- Frame from the waist up like the concept image
			local headPart = clone:FindFirstChild("Head")
			local focusY = if headPart and headPart:IsA("BasePart")
				then headPart.Position.Y - 0.55
				else 1.0
			local cam = Instance.new("Camera")
			cam.FieldOfView = 34
			cam.CFrame = CFrame.lookAt(
				Vector3.new(0.45, focusY + 0.45, 5.6),
				Vector3.new(0, focusY + 0.3, 0)
			)
			cam.Parent = vp
			vp.CurrentCamera = cam

			-- Very slow idle sway
			local t0 = os.clock()
			local conn = RunService.RenderStepped:Connect(function()
				if not isAlive(token) then
					return
				end
				local elapsed = os.clock() - t0
				local swayX = 0.45 + math.sin(elapsed * 1.1) * 0.16
				local swayY = focusY + 0.45 + math.sin(elapsed * 0.8) * 0.04
				cam.CFrame =
					CFrame.lookAt(Vector3.new(swayX, swayY, 5.6), Vector3.new(0, focusY + 0.3, 0))
			end)
			track(conn)
			return function()
				conn:Disconnect()
			end
		end
	end

	-- Fallback 1: portraitImageId if provided
	if style.portraitImageId ~= "" then
		local img = Instance.new("ImageLabel")
		img.Name = "PortraitFallbackImage"
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.Image = style.portraitImageId
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = 17
		img.Parent = portraitHolder
		return nil
	end

	-- Fallback 2: simple faceless silhouette in style.accentColor (never draw eyes or a mouth)
	local sil = Instance.new("Frame")
	sil.Name = "FacelessSilhouette"
	sil.AnchorPoint = Vector2.new(0.5, 1)
	sil.Position = UDim2.fromScale(0.5, 0.96)
	sil.Size = UDim2.fromScale(0.72, 0.84)
	sil.BackgroundTransparency = 1
	sil.ZIndex = 17
	sil.Parent = portraitHolder

	local head = Instance.new("Frame")
	head.AnchorPoint = Vector2.new(0.5, 0)
	head.Position = UDim2.fromScale(0.5, 0.06)
	head.Size = UDim2.fromScale(0.32, 0.32)
	head.BackgroundColor3 = style.accentColor
	head.ZIndex = 17
	head.Parent = sil
	local hAsp = Instance.new("UIAspectRatioConstraint")
	hAsp.AspectRatio = 1
	hAsp.Parent = head
	addCorner(head, 0.45)

	local torso = Instance.new("Frame")
	torso.AnchorPoint = Vector2.new(0.5, 0)
	torso.Position = UDim2.fromScale(0.5, 0.4)
	torso.Size = UDim2.fromScale(0.68, 0.56)
	torso.BackgroundColor3 = style.accentColor
	torso.ZIndex = 17
	torso.Parent = sil
	addCorner(torso, 0.25)

	return nil
end

function StarterPackUI.Destroy()
	activeSessionToken += 1
	for _, conn in activeConnections do
		conn:Disconnect()
	end
	table.clear(activeConnections)
	activeSparkCount = 0

	if activeGui then
		activeGui:Destroy()
		activeGui = nil
	end
	GuiService.SelectedObject = nil
end

function StarterPackUI.Open(onComplete: (styleId: string) -> ())
	StarterPackUI.Destroy()
	local token = activeSessionToken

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

	-- Stage container (shakes as a whole during impacts)
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1.04, 1.04)
	stage.BackgroundColor3 = THEME.Obsidian
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	stage.ZIndex = 1
	stage.Parent = gui

	local arenaGrad = Instance.new("UIGradient")
	arenaGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 20, 12)),
		ColorSequenceKeypoint.new(0.5, THEME.ArenaDark),
		ColorSequenceKeypoint.new(1, THEME.Obsidian),
	})
	arenaGrad.Rotation = 90
	arenaGrad.Parent = stage

	-- Dimmer layer used during build-up
	local buildupDim = Instance.new("Frame")
	buildupDim.Name = "BuildupDim"
	buildupDim.Size = UDim2.fromScale(1, 1)
	buildupDim.BackgroundColor3 = Color3.new(0, 0, 0)
	buildupDim.BackgroundTransparency = 1
	buildupDim.BorderSizePixel = 0
	buildupDim.ZIndex = 4
	buildupDim.Parent = stage

	local leftRig, rightRig = buildArenaSpotlights(stage)
	buildCrowdAndHaze(stage)
	buildHudChrome(stage)
	local titleHolder, titleScale = buildTwoToneTitle(stage)
	local sunburst, innerHalo, outerHalo = buildSunburstAndHalos(stage)
	local crate = buildCrate3D(stage)
	local revealBtn, revealScale = buildRevealButton(stage)

	-- Short error line (only shown on failure)
	local errorLabel = Instance.new("TextLabel")
	errorLabel.Name = "ErrorLabel"
	errorLabel.AnchorPoint = Vector2.new(0.5, 0)
	errorLabel.Position = UDim2.fromScale(0.5, 0.21)
	errorLabel.Size = UDim2.fromScale(0.6, 0.038)
	errorLabel.BackgroundTransparency = 1
	errorLabel.Text = ""
	errorLabel.TextColor3 = THEME.ErrorRed
	errorLabel.Font = THEME.FontBold
	errorLabel.TextScaled = true
	errorLabel.ZIndex = 23
	errorLabel.Parent = stage
	addTextStroke(errorLabel, THEME.Obsidian, 2)

	-- Fighter Card (tilted ~8°, glowing amber border, 3D fighter top 60%, 5 stars, huge gold name, tagline)
	local card = Instance.new("Frame")
	card.Name = "FighterCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.52)
	card.Size = UDim2.fromScale(0.28, 0.56)
	card.Rotation = 0
	card.BackgroundColor3 = Color3.fromRGB(36, 22, 10)
	card.ClipsDescendants = true
	card.Visible = false
	card.ZIndex = 16
	card.Parent = stage

	local cardAsp = Instance.new("UIAspectRatioConstraint")
	cardAsp.AspectRatio = 0.68
	cardAsp.Parent = card
	addCorner(card, 0.05)
	addBorderStroke(card, THEME.AmberBright, 4.5)

	-- Outer glow frame behind card
	local cardGlow = Instance.new("Frame")
	cardGlow.Name = "CardOuterGlow"
	cardGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	cardGlow.Position = UDim2.fromScale(0.5, 0.5)
	cardGlow.Size = UDim2.fromScale(1.06, 1.05)
	cardGlow.BackgroundTransparency = 1
	cardGlow.ZIndex = 15
	cardGlow.Parent = card
	addCorner(cardGlow, 0.06)
	addBorderStroke(cardGlow, THEME.Amber, 9, 0.45)

	local cardGrad = Instance.new("UIGradient")
	cardGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(178, 102, 22)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(54, 30, 12)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 12, 10)),
	})
	cardGrad.Rotation = 90
	cardGrad.Parent = card

	-- Card Back (shown during the first half of the Y-spin flip)
	local cardBack = Instance.new("Frame")
	cardBack.Name = "CardBack"
	cardBack.Size = UDim2.fromScale(1, 1)
	cardBack.BackgroundColor3 = THEME.GunmetalDark
	cardBack.ZIndex = 19
	cardBack.Parent = card

	local backMark = Instance.new("TextLabel")
	backMark.AnchorPoint = Vector2.new(0.5, 0.5)
	backMark.Position = UDim2.fromScale(0.5, 0.5)
	backMark.Size = UDim2.fromScale(0.8, 0.25)
	backMark.BackgroundTransparency = 1
	backMark.Text = "RAGDOLL\nMMA"
	backMark.TextColor3 = THEME.Amber
	backMark.Font = THEME.FontBlack
	backMark.TextScaled = true
	backMark.ZIndex = 20
	backMark.Parent = cardBack
	addTextStroke(backMark, THEME.Obsidian, 3)

	-- Card Front content (hidden until midpoint of flip)
	local cardFront = Instance.new("Frame")
	cardFront.Name = "CardFront"
	cardFront.Size = UDim2.fromScale(1, 1)
	cardFront.BackgroundTransparency = 1
	cardFront.Visible = false
	cardFront.ZIndex = 17
	cardFront.Parent = card

	local portraitHolder = Instance.new("Frame")
	portraitHolder.Name = "PortraitHolder"
	portraitHolder.AnchorPoint = Vector2.new(0.5, 0)
	portraitHolder.Position = UDim2.fromScale(0.5, 0.02)
	portraitHolder.Size = UDim2.fromScale(0.94, 0.6)
	portraitHolder.BackgroundTransparency = 1
	portraitHolder.ClipsDescendants = true
	portraitHolder.ZIndex = 17
	portraitHolder.Parent = cardFront

	-- 5-star row
	local starsRow = Instance.new("Frame")
	starsRow.Name = "StarsRow"
	starsRow.AnchorPoint = Vector2.new(0.5, 0)
	starsRow.Position = UDim2.fromScale(0.5, 0.61)
	starsRow.Size = UDim2.fromScale(0.76, 0.08)
	starsRow.BackgroundTransparency = 1
	starsRow.ZIndex = 18
	starsRow.Parent = cardFront

	local starLayout = Instance.new("UIListLayout")
	starLayout.FillDirection = Enum.FillDirection.Horizontal
	starLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starLayout.Padding = UDim.new(0.02, 0)
	starLayout.Parent = starsRow

	local starLabels: { TextLabel } = {}
	local starScales: { UIScale } = {}
	for i = 1, 5 do
		local st = Instance.new("TextLabel")
		st.Name = "Star_" .. tostring(i)
		st.Size = UDim2.fromScale(0.18, 1)
		st.BackgroundTransparency = 1
		st.Text = "★"
		st.TextColor3 = THEME.StarOff
		st.Font = THEME.FontBlack
		st.TextScaled = true
		st.ZIndex = 18
		st.Parent = starsRow
		addTextStroke(st, THEME.Obsidian, 2)

		local sc = Instance.new("UIScale")
		sc.Scale = 0.01
		sc.Parent = st

		table.insert(starLabels, st)
		table.insert(starScales, sc)
	end

	-- Huge gold style name with bevel look + shine sweep
	local nameClip = Instance.new("Frame")
	nameClip.Name = "NameClip"
	nameClip.AnchorPoint = Vector2.new(0.5, 0)
	nameClip.Position = UDim2.fromScale(0.5, 0.69)
	nameClip.Size = UDim2.fromScale(0.92, 0.17)
	nameClip.BackgroundTransparency = 1
	nameClip.ClipsDescendants = true
	nameClip.ZIndex = 18
	nameClip.Parent = cardFront

	local styleNameLbl = Instance.new("TextLabel")
	styleNameLbl.Name = "StyleName"
	styleNameLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	styleNameLbl.Position = UDim2.fromScale(0.5, 0.5)
	styleNameLbl.Size = UDim2.fromScale(1, 1)
	styleNameLbl.BackgroundTransparency = 1
	styleNameLbl.Text = "BOXER"
	styleNameLbl.TextColor3 = THEME.AmberBright
	styleNameLbl.Font = THEME.FontBlack
	styleNameLbl.TextScaled = true
	styleNameLbl.ZIndex = 18
	styleNameLbl.Parent = nameClip
	addTextStroke(styleNameLbl, THEME.Obsidian, 4)

	local nameScale = Instance.new("UIScale")
	nameScale.Scale = 1.6
	nameScale.Parent = styleNameLbl

	local nameGrad = Instance.new("UIGradient")
	nameGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.GoldLight),
		ColorSequenceKeypoint.new(0.45, THEME.Amber),
		ColorSequenceKeypoint.new(1, THEME.AmberDeep),
	})
	nameGrad.Rotation = 90
	nameGrad.Parent = styleNameLbl

	local nameShine = Instance.new("Frame")
	nameShine.AnchorPoint = Vector2.new(0.5, 0.5)
	nameShine.Position = UDim2.fromScale(-0.3, 0.5)
	nameShine.Size = UDim2.fromScale(0.24, 1.8)
	nameShine.Rotation = 22
	nameShine.BackgroundColor3 = THEME.White
	nameShine.BackgroundTransparency = 0.5
	nameShine.BorderSizePixel = 0
	nameShine.ZIndex = 19
	nameShine.Parent = nameClip

	local taglineLbl = Instance.new("TextLabel")
	taglineLbl.Name = "Tagline"
	taglineLbl.AnchorPoint = Vector2.new(0.5, 0)
	taglineLbl.Position = UDim2.fromScale(0.5, 0.87)
	taglineLbl.Size = UDim2.fromScale(0.88, 0.08)
	taglineLbl.BackgroundTransparency = 1
	taglineLbl.Text = ""
	taglineLbl.TextColor3 = THEME.White
	taglineLbl.Font = THEME.FontBold
	taglineLbl.TextScaled = true
	taglineLbl.ZIndex = 18
	taglineLbl.Parent = cardFront
	addTextStroke(taglineLbl, THEME.Obsidian, 1.5)

	-- Full-screen continue button + subtle "TAP TO CONTINUE" prompt (no Close button)
	local continueOverlay = Instance.new("TextButton")
	continueOverlay.Name = "ContinueOverlay"
	continueOverlay.Size = UDim2.fromScale(1, 1)
	continueOverlay.BackgroundTransparency = 1
	continueOverlay.Text = ""
	continueOverlay.Visible = false
	continueOverlay.Selectable = true
	continueOverlay.ZIndex = 26
	continueOverlay.Parent = stage

	local tapContinueLbl = Instance.new("TextLabel")
	tapContinueLbl.Name = "TapToContinue"
	tapContinueLbl.AnchorPoint = Vector2.new(0.5, 1)
	tapContinueLbl.Position = UDim2.fromScale(0.5, 0.94)
	tapContinueLbl.Size = UDim2.fromScale(0.36, 0.042)
	tapContinueLbl.BackgroundTransparency = 1
	tapContinueLbl.Text = "TAP TO CONTINUE"
	tapContinueLbl.TextColor3 = THEME.AmberBright
	tapContinueLbl.TextTransparency = 1
	tapContinueLbl.Font = THEME.FontBold
	tapContinueLbl.TextScaled = true
	tapContinueLbl.ZIndex = 27
	tapContinueLbl.Parent = continueOverlay
	addTextStroke(tapContinueLbl, THEME.Obsidian, 2)

	-- Cinema letterbox bars
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.fromScale(1, 0.045)
	topBar.Position = UDim2.fromScale(0, -0.045)
	topBar.BackgroundColor3 = Color3.new(0, 0, 0)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 28
	topBar.Parent = gui

	local botBar = Instance.new("Frame")
	botBar.AnchorPoint = Vector2.new(0, 1)
	botBar.Size = UDim2.fromScale(1, 0.045)
	botBar.Position = UDim2.fromScale(0, 1.045)
	botBar.BackgroundColor3 = Color3.new(0, 0, 0)
	botBar.BorderSizePixel = 0
	botBar.ZIndex = 28
	botBar.Parent = gui

	-- Full-screen flash & black intro fade
	local flashOverlay = Instance.new("Frame")
	flashOverlay.Name = "FlashOverlay"
	flashOverlay.Size = UDim2.fromScale(1, 1)
	flashOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
	flashOverlay.BackgroundTransparency = 0
	flashOverlay.BorderSizePixel = 0
	flashOverlay.ZIndex = 30
	flashOverlay.Parent = gui

	-- Ambient RenderStepped loop: spotlights sway, sunburst rotates, crate breathes while idle
	local t0 = os.clock()
	local spotlightsLocked = false
	local crateIdle = false
	track(RunService.RenderStepped:Connect(function(dt: number)
		if not isAlive(token) then
			return
		end
		local elapsed = os.clock() - t0
		if not spotlightsLocked then
			leftRig.beam.Rotation = leftRig.baseRot + math.sin(elapsed * 0.9) * 6
			rightRig.beam.Rotation = rightRig.baseRot - math.sin(elapsed * 0.9 + 0.7) * 6
		end
		if sunburst.Visible then
			sunburst.Rotation = (sunburst.Rotation + dt * 20) % 360
		end
		if crateIdle then
			local pulse = math.sin(elapsed * 2.6)
			crate.container.Position = UDim2.fromScale(0.5, 0.54 + pulse * 0.008)
			crate.innerGlowPart.Transparency = 0.45 + pulse * 0.25
		end
	end))

	-- 1. INTRO SEQUENCE (~1.2 s)
	task.spawn(function()
		-- Fade in from black + letterbox bars slide in
		tween(
			flashOverlay,
			0.35,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 1 }
		)
		tween(
			topBar,
			0.4,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out,
			{ Position = UDim2.fromScale(0, 0) }
		)
		tween(
			botBar,
			0.4,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out,
			{ Position = UDim2.fromScale(0, 1) }
		)
		task.wait(0.15)
		if not isAlive(token) then
			return
		end

		-- Spotlights snap on one by one
		for _, rig in { leftRig, rightRig } do
			for _, bulb in rig.bulbs do
				bulb.BackgroundTransparency = 0
			end
			tween(
				rig.beam,
				0.16,
				Enum.EasingStyle.Exponential,
				Enum.EasingDirection.Out,
				{ BackgroundTransparency = 0.76 }
			)
			task.wait(0.12)
			if not isAlive(token) then
				return
			end
		end

		-- Title punches in (scale 1.3 -> 1 with slight shake)
		titleHolder.Visible = true
		tween(titleScale, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		shakeStage(stage, 0.14, 0.006, token)
		task.wait(0.14)
		if not isAlive(token) then
			return
		end

		-- Crate drops in from above and lands with shake, dust shockwave, and thud flash
		local drop =
			tween(crate.container, 0.42, Enum.EasingStyle.Exponential, Enum.EasingDirection.In, {
				Position = UDim2.fromScale(0.5, 0.54),
			})
		drop.Completed:Wait()
		if not isAlive(token) then
			return
		end

		shakeStage(stage, 0.28, 0.016, token)
		spawnShockwave(stage, UDim2.fromScale(0.5, 0.62), 0.08, 0.55, 0.42, THEME.Amber, 6, token)
		flashOverlay.BackgroundColor3 = THEME.AmberBright
		flashOverlay.BackgroundTransparency = 0.72
		tween(
			flashOverlay,
			0.22,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 1 }
		)

		-- 2. IDLE STATE
		crateIdle = true
		revealBtn.Visible = true
		tween(revealScale, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		GuiService.SelectedObject = revealBtn
	end)

	-- Trigger open (wired to both REVEAL! button and tapping the crate)
	local busy = false
	local unlockedStyle: StyleEntry? = nil

	local function requestOpen()
		if busy or not crateIdle then
			return
		end
		busy = true
		revealBtn.Active = false
		crate.clickArea.Active = false
		errorLabel.Text = ""

		local ok, result = pcall(function()
			return openPackRemote:InvokeServer()
		end)
		local response: OpenPackResponse? = if ok then result else nil

		if not isAlive(token) then
			return
		end

		if
			not response
			or not response.style
			or not (response.ok or response.reason == "ALREADY_OWNED")
		then
			busy = false
			revealBtn.Active = true
			crate.clickArea.Active = true
			errorLabel.Text = "Couldn't open pack. Tap to try again."
			return
		end

		local style = response.style :: StyleEntry
		unlockedStyle = style
		crateIdle = false

		-- Hide reveal button cleanly
		local hideBtn = tween(
			revealScale,
			0.16,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.In,
			{ Scale = 0.01 }
		)
		hideBtn.Completed:Connect(function()
			revealBtn.Visible = false
		end)

		-- Start cloning & posing the dressed ragdoll fighter in parallel with the build-up
		task.spawn(function()
			populateFighterPortrait(portraitHolder, style, player, token)
		end)

		-- 3. BUILD-UP (~1.0 s)
		spotlightsLocked = true
		tween(
			leftRig.beam,
			0.4,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out,
			{ Rotation = -18, BackgroundTransparency = 0.58 }
		)
		tween(
			rightRig.beam,
			0.4,
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out,
			{ Rotation = 18, BackgroundTransparency = 0.58 }
		)
		tween(
			buildupDim,
			0.5,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 0.48 }
		)

		-- Latches pop one at a time
		crate.popLatch(1)
		task.wait(0.18)
		if not isAlive(token) then
			return
		end
		crate.popLatch(2)

		-- Crate shakes harder and harder while light grows out of the lid seam
		tween(crate.seamGlow, 0.65, Enum.EasingStyle.Exponential, Enum.EasingDirection.In, {
			Size = UDim2.fromScale(0.76, 0.14),
			BackgroundTransparency = 0.05,
		})
		crate.innerGlowPart.Transparency = 0

		local shakeStart = os.clock()
		local rng = Random.new()
		while isAlive(token) and (os.clock() - shakeStart) < 0.72 do
			local p = (os.clock() - shakeStart) / 0.72
			local amp = 0.004 + p * 0.018
			crate.container.Position =
				UDim2.fromScale(0.5 + rng:NextNumber(-amp, amp), 0.54 + rng:NextNumber(-amp, amp))
			crate.container.Rotation = rng:NextNumber(-6, 6) * p
			RunService.RenderStepped:Wait()
		end
		if not isAlive(token) then
			return
		end
		crate.container.Position = UDim2.fromScale(0.5, 0.54)
		crate.container.Rotation = 0

		-- 4. BURST (~0.4 s)
		-- Swing 3D lid open on its hinge
		local lidOpenStart = os.clock()
		task.spawn(function()
			while isAlive(token) do
				local p = math.clamp((os.clock() - lidOpenStart) / 0.28, 0, 1)
				local eased = 1 - math.pow(1 - p, 3)
				crate.setLidAngle(eased * 108)
				if p >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
		end)

		-- White-gold flash + dual shockwaves + 32 sparks + sunburst + halos + screen shake
		flashOverlay.BackgroundColor3 = THEME.GoldLight
		flashOverlay.BackgroundTransparency = 0.05
		tween(
			flashOverlay,
			0.36,
			Enum.EasingStyle.Exponential,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 1 }
		)
		tween(
			buildupDim,
			0.35,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 1 }
		)

		shakeStage(stage, 0.3, 0.02, token)
		spawnShockwave(
			stage,
			UDim2.fromScale(0.5, 0.52),
			0.08,
			0.92,
			0.55,
			THEME.AmberBright,
			8,
			token
		)
		task.delay(0.07, function()
			if isAlive(token) then
				spawnShockwave(
					stage,
					UDim2.fromScale(0.5, 0.52),
					0.06,
					0.72,
					0.5,
					THEME.Amber,
					5,
					token
				)
			end
		end)
		spawnSparkBurst(stage, 0.5, 0.52, 32, THEME.AmberBright, THEME.Amber)

		sunburst.Visible = true
		innerHalo.Visible = true
		outerHalo.Visible = true
		tween(
			sunburst,
			0.42,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out,
			{ Size = UDim2.fromScale(1.18, 1.18) }
		)
		tween(
			innerHalo,
			0.42,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out,
			{ Size = UDim2.fromScale(0.54, 0.54) }
		)
		tween(
			outerHalo,
			0.48,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out,
			{ Size = UDim2.fromScale(0.76, 0.76) }
		)

		-- Slide opened crate slightly left so the tilted card lands beside it like the concept image
		tween(crate.container, 0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.41, 0.56),
			Size = UDim2.fromScale(0.41, 0.5),
		})
		tween(
			crate.seamGlow,
			0.25,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ BackgroundTransparency = 1 }
		)
		task.wait(0.18)
		if not isAlive(token) then
			return
		end

		-- 5. CARD REVEAL (~1.2 s)
		styleNameLbl.Text = string.upper(style.displayName)
		taglineLbl.Text = string.upper(style.tagline)

		card.Visible = true
		cardBack.Visible = true
		cardFront.Visible = false
		card.Position = UDim2.fromScale(0.44, 0.54)
		card.Size = UDim2.fromScale(0.05, 0.1)
		card.Rotation = -10

		-- Shoot up out of crate, then flip on Y (X scale 1 -> 0 -> 1) and land tilted at 8°
		local launch = tween(card, 0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.58, 0.52),
			Size = UDim2.fromScale(0.28, 0.56),
			Rotation = 8,
		})
		launch.Completed:Wait()
		if not isAlive(token) then
			return
		end

		local flipHalf1 = tween(card, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			Size = UDim2.fromScale(0.008, 0.56),
		})
		flipHalf1.Completed:Wait()
		if not isAlive(token) then
			return
		end

		cardBack.Visible = false
		cardFront.Visible = true

		local flipHalf2 = tween(card, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.28, 0.56),
		})
		flipHalf2.Completed:Wait()
		if not isAlive(token) then
			return
		end

		-- Stars fill in one by one with a pop
		local filledCount = math.clamp(style.stars, 0, 5)
		for i = 1, 5 do
			starLabels[i].TextColor3 = if i <= filledCount then THEME.AmberBright else THEME.StarOff
			tween(
				starScales[i],
				0.18,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out,
				{ Scale = 1 }
			)
			task.wait(0.06)
			if not isAlive(token) then
				return
			end
		end

		-- Name slams in (scale 1.6 -> 1) with a gold shine sweep
		tween(nameScale, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		local shine = tween(nameShine, 0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, {
			Position = UDim2.fromScale(1.35, 0.5),
		})
		shine.Completed:Connect(function()
			nameShine.Visible = false -- the tilted card doesn't clip it
		end)

		-- 6. HOLD + AMBIENT EMBERS + TAP TO CONTINUE
		task.spawn(function()
			while isAlive(token) do
				spawnFloatingEmber(stage)
				task.wait(0.22)
			end
		end)

		task.wait(0.6)
		if not isAlive(token) then
			return
		end

		continueOverlay.Visible = true
		tween(
			tapContinueLbl,
			0.35,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ TextTransparency = 0 }
		)
		GuiService.SelectedObject = continueOverlay
	end

	revealBtn.Activated:Connect(requestOpen)
	crate.clickArea.Activated:Connect(requestOpen)

	local continuing = false
	continueOverlay.Activated:Connect(function()
		if continuing or not unlockedStyle then
			return
		end
		continuing = true
		local finalStyle = unlockedStyle

		-- Card zooms toward camera, screen flashes to accent color, everything fades out
		tween(card, 0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.In, {
			Size = UDim2.fromScale(0.46, 0.92),
			Position = UDim2.fromScale(0.5, 0.5),
			Rotation = 0,
		})
		flashOverlay.BackgroundColor3 = finalStyle.accentColor
		local flashIn = tween(flashOverlay, 0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			BackgroundTransparency = 0,
		})
		flashIn.Completed:Wait()

		if not isAlive(token) then
			return
		end

		local styleId = finalStyle.id
		StarterPackUI.Destroy()
		onComplete(styleId)
	end)
end

return StarterPackUI
