--!strict
-- Fight Night Starter Pack screen: spotlights, foil pack drop-in, tear-off seal,
-- burst, then a fighter card for the style the server rolled.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))

local THEME = {
	BgObsidian = Color3.fromRGB(10, 10, 14),
	PanelDark = Color3.fromRGB(22, 22, 28),
	PackBody = Color3.fromRGB(28, 30, 38),
	Amber = Color3.fromRGB(245, 166, 35),
	AmberBright = Color3.fromRGB(255, 220, 120),
	AmberDeep = Color3.fromRGB(185, 102, 14),
	TextPrimary = Color3.fromRGB(248, 248, 250),
	TextMuted = Color3.fromRGB(175, 175, 188),
	FontBlack = Enum.Font.GothamBlack,
	FontBold = Enum.Font.GothamBold,
}

local StarterPackUI = {}

local activeGui: ScreenGui? = nil
local activeConnections: { RBXScriptConnection } = {}
local isDestroyed = false

local function trackConnection(conn: RBXScriptConnection)
	table.insert(activeConnections, conn)
end

local function addCorner(parent: Instance, radiusScale: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radiusScale, 0)
	corner.Parent = parent
	return corner
end

local function addStroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	transparency: number?
): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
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

local function makeButton(
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	parent: Instance
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = position
	btn.Size = size
	btn.BackgroundColor3 = THEME.Amber
	btn.Text = text
	btn.TextColor3 = THEME.BgObsidian
	btn.Font = THEME.FontBlack
	btn.TextScaled = true
	btn.AutoButtonColor = true
	btn.Selectable = true
	btn.ZIndex = 20
	btn.Parent = parent

	addCorner(btn, 0.2)
	addStroke(btn, THEME.AmberBright, 2.5)

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.AmberBright),
		ColorSequenceKeypoint.new(0.5, THEME.Amber),
		ColorSequenceKeypoint.new(1, THEME.AmberDeep),
	})
	grad.Rotation = 90
	grad.Parent = btn

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.16, 0)
	pad.PaddingBottom = UDim.new(0.16, 0)
	pad.PaddingLeft = UDim.new(0.1, 0)
	pad.PaddingRight = UDim.new(0.1, 0)
	pad.Parent = btn

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 3.2
	aspect.Parent = btn

	return btn
end

-- Creates a volumetric arena spotlight beam from the top corners
local function createSpotlight(parent: Instance, anchorX: number, baseRotation: number): Frame
	local beam = Instance.new("Frame")
	beam.Name = "SpotlightBeam"
	beam.AnchorPoint = Vector2.new(0.5, 0)
	beam.Position = UDim2.fromScale(anchorX, -0.18)
	beam.Size = UDim2.fromScale(0.28, 1.5)
	beam.Rotation = baseRotation
	beam.BackgroundColor3 = THEME.AmberBright
	beam.BackgroundTransparency = 0.78
	beam.BorderSizePixel = 0
	beam.ZIndex = 2
	beam.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.55, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Rotation = 90
	grad.Parent = beam

	return beam
end

-- Creates rotating golden sunburst rays behind the pack/card
local function createSunburst(parent: Instance): Frame
	local hub = Instance.new("Frame")
	hub.Name = "SunburstHub"
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.fromScale(0.01, 0.01)
	hub.BackgroundTransparency = 1
	hub.Visible = false
	hub.ZIndex = 4
	hub.Parent = parent

	local rayCount = 12
	for i = 1, rayCount do
		local ray = Instance.new("Frame")
		ray.Name = "Ray_" .. tostring(i)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(1.2, 0.045)
		ray.Rotation = (360 / rayCount) * i
		ray.BackgroundColor3 = THEME.AmberBright
		ray.BackgroundTransparency = 0.45
		ray.BorderSizePixel = 0
		ray.ZIndex = 4
		ray.Parent = hub

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.1),
			NumberSequenceKeypoint.new(0.55, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
	end

	return hub
end

-- Spawns an expanding amber shockwave ring
local function spawnShockwave(
	parent: Instance,
	startScale: number,
	endScale: number,
	duration: number,
	color: Color3
)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(startScale, startScale)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 12
	ring.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = ring

	addCorner(ring, 0.5)
	local stroke = addStroke(ring, color, 8, 0)

	tween(ring, duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
		Size = UDim2.fromScale(endScale, endScale),
	})
	local fade = tween(stroke, duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
		Thickness = 1,
		Transparency = 1,
	})
	fade.Completed:Connect(function()
		ring:Destroy()
	end)
end

-- Spawns radial amber sparks/embers from center
local function spawnSparks(parent: Instance, count: number)
	local rng = Random.new()
	for _ = 1, count do
		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(0.5, 0.5)
		local w = rng:NextNumber(0.008, 0.018)
		local h = rng:NextNumber(0.02, 0.055)
		spark.Size = UDim2.fromScale(w, h)
		spark.BackgroundColor3 = if rng:NextNumber() > 0.35 then THEME.AmberBright else THEME.Amber
		spark.BorderSizePixel = 0
		spark.ZIndex = 14
		spark.Parent = parent
		addCorner(spark, 0.5)

		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(0.28, 0.62)
		local targetX = 0.5 + math.cos(angle) * dist
		local targetY = 0.5 + math.sin(angle) * dist
		spark.Rotation = math.deg(angle) + 90

		local dur = rng:NextNumber(0.45, 0.9)
		local move = tween(spark, dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(targetX, targetY),
			Size = UDim2.fromScale(0.002, 0.002),
			BackgroundTransparency = 1,
		})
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
	addStroke(torso, THEME.BgObsidian, 2)

	-- Head
	local head = Instance.new("Frame")
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.5, 0.28)
	head.Size = UDim2.fromScale(0.28, 0.28)
	head.BackgroundColor3 = skinColor
	head.ZIndex = 17
	head.Parent = rig
	addCorner(head, 0.22)
	addStroke(head, THEME.BgObsidian, 2)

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
		belt.BackgroundColor3 = THEME.BgObsidian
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

-- Builds the foil Starter Pack (replaces the crate/case)
local function buildFoilPack(parent: Instance): (Frame, Frame, UIStroke, Frame)
	local packRoot = Instance.new("Frame")
	packRoot.Name = "FoilStarterPack"
	packRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	packRoot.Position = UDim2.fromScale(0.5, -0.35) -- starts off-screen for drop-in
	packRoot.Size = UDim2.fromScale(0.26, 0.48)
	packRoot.BackgroundTransparency = 1
	packRoot.ZIndex = 8
	packRoot.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 0.68
	aspect.Parent = packRoot

	-- Top tear-off foil crimp strip
	local topSeal = Instance.new("Frame")
	topSeal.Name = "TopTearStrip"
	topSeal.AnchorPoint = Vector2.new(0.5, 0)
	topSeal.Position = UDim2.fromScale(0.5, 0)
	topSeal.Size = UDim2.fromScale(1, 0.13)
	topSeal.BackgroundColor3 = THEME.AmberDeep
	topSeal.ZIndex = 10
	topSeal.Parent = packRoot
	addCorner(topSeal, 0.18)
	addStroke(topSeal, THEME.AmberBright, 2.5)

	local topGrad = Instance.new("UIGradient")
	topGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(65, 50, 26)),
		ColorSequenceKeypoint.new(0.5, THEME.Amber),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(65, 50, 26)),
	})
	topGrad.Parent = topSeal

	local tearNotch = Instance.new("TextLabel")
	tearNotch.Size = UDim2.fromScale(1, 1)
	tearNotch.BackgroundTransparency = 1
	tearNotch.Text = "━━━  TEAR TO OPEN  ━━━"
	tearNotch.TextColor3 = THEME.BgObsidian
	tearNotch.Font = THEME.FontBlack
	tearNotch.TextScaled = true
	tearNotch.ZIndex = 11
	tearNotch.Parent = topSeal

	-- Main foil body
	local body = Instance.new("Frame")
	body.Name = "PackBody"
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(1, 0.89)
	body.BackgroundColor3 = THEME.PackBody
	body.ClipsDescendants = true
	body.ZIndex = 9
	body.Parent = packRoot
	addCorner(body, 0.06)
	local bodyStroke = addStroke(body, THEME.Amber, 4)

	local bodyGrad = Instance.new("UIGradient")
	bodyGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(58, 44, 24)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(22, 24, 32)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(16, 16, 22)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 36, 18)),
	})
	bodyGrad.Rotation = 35
	bodyGrad.Parent = body

	-- Diagonal metallic sheen stripe
	local sheen = Instance.new("Frame")
	sheen.Name = "FoilSheen"
	sheen.AnchorPoint = Vector2.new(0.5, 0.5)
	sheen.Position = UDim2.fromScale(-0.4, 0.5)
	sheen.Size = UDim2.fromScale(0.35, 1.8)
	sheen.Rotation = 25
	sheen.BackgroundColor3 = Color3.fromRGB(255, 245, 210)
	sheen.BackgroundTransparency = 0.72
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 10
	sheen.Parent = body

	-- Pack label emblem
	local gameTag = Instance.new("TextLabel")
	gameTag.AnchorPoint = Vector2.new(0.5, 0)
	gameTag.Position = UDim2.fromScale(0.5, 0.1)
	gameTag.Size = UDim2.fromScale(0.84, 0.12)
	gameTag.BackgroundTransparency = 1
	gameTag.Text = "RAGDOLL MMA"
	gameTag.TextColor3 = THEME.AmberBright
	gameTag.Font = THEME.FontBlack
	gameTag.TextScaled = true
	gameTag.ZIndex = 11
	gameTag.Parent = body

	local centerTitle = Instance.new("TextLabel")
	centerTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	centerTitle.Position = UDim2.fromScale(0.5, 0.48)
	centerTitle.Size = UDim2.fromScale(0.86, 0.34)
	centerTitle.BackgroundTransparency = 1
	centerTitle.Text = "STARTER\nFIGHTER\nPACK"
	centerTitle.TextColor3 = THEME.TextPrimary
	centerTitle.Font = THEME.FontBlack
	centerTitle.TextScaled = true
	centerTitle.ZIndex = 11
	centerTitle.Parent = body

	local freePill = Instance.new("Frame")
	freePill.AnchorPoint = Vector2.new(0.5, 0.5)
	freePill.Position = UDim2.fromScale(0.5, 0.82)
	freePill.Size = UDim2.fromScale(0.52, 0.11)
	freePill.BackgroundColor3 = THEME.Amber
	freePill.ZIndex = 11
	freePill.Parent = body
	addCorner(freePill, 0.4)

	local freeLabel = Instance.new("TextLabel")
	freeLabel.Size = UDim2.fromScale(1, 0.8)
	freeLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	freeLabel.Position = UDim2.fromScale(0.5, 0.5)
	freeLabel.BackgroundTransparency = 1
	freeLabel.Text = "FREE PACK"
	freeLabel.TextColor3 = THEME.BgObsidian
	freeLabel.Font = THEME.FontBlack
	freeLabel.TextScaled = true
	freeLabel.ZIndex = 12
	freeLabel.Parent = freePill

	return packRoot, topSeal, bodyStroke, sheen
end

function StarterPackUI.Destroy()
	isDestroyed = true
	for _, conn in activeConnections do
		conn:Disconnect()
	end
	table.clear(activeConnections)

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

	-- Obsidian arena backdrop
	local backdrop = Instance.new("Frame")
	backdrop.Name = "ArenaBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = THEME.BgObsidian
	backdrop.BackgroundTransparency = 0.04
	backdrop.BorderSizePixel = 0
	backdrop.ClipsDescendants = true
	backdrop.ZIndex = 1
	backdrop.Parent = gui

	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 20, 10)),
		ColorSequenceKeypoint.new(0.5, THEME.BgObsidian),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 12)),
	})
	bgGrad.Rotation = 90
	bgGrad.Parent = backdrop

	-- Volumetric arena spotlights
	local leftSpot = createSpotlight(backdrop, 0.16, -24)
	local rightSpot = createSpotlight(backdrop, 0.84, 24)
	local sunburst = createSunburst(backdrop)

	-- Cinema letterbox bars
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.fromScale(1, 0.06)
	topBar.Position = UDim2.fromScale(0, -0.06)
	topBar.BackgroundColor3 = Color3.new(0, 0, 0)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 30
	topBar.Parent = backdrop

	local bottomBar = Instance.new("Frame")
	bottomBar.AnchorPoint = Vector2.new(0, 1)
	bottomBar.Size = UDim2.fromScale(1, 0.06)
	bottomBar.Position = UDim2.fromScale(0, 1.06)
	bottomBar.BackgroundColor3 = Color3.new(0, 0, 0)
	bottomBar.BorderSizePixel = 0
	bottomBar.ZIndex = 30
	bottomBar.Parent = backdrop

	-- Top header ("STARTER PACK")
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.075)
	title.Size = UDim2.fromScale(0.7, 0.095)
	title.BackgroundTransparency = 1
	title.Text = "STARTER PACK"
	title.TextColor3 = THEME.TextPrimary
	title.TextTransparency = 1
	title.Font = THEME.FontBlack
	title.TextScaled = true
	title.ZIndex = 15
	title.Parent = backdrop
	addStroke(title, THEME.Amber, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual -- outline the text, not the box

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.AnchorPoint = Vector2.new(0.5, 0)
	subtitle.Position = UDim2.fromScale(0.5, 0.17)
	subtitle.Size = UDim2.fromScale(0.6, 0.042)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "OPEN YOUR FIRST PACK TO ENTER THE OCTAGON"
	subtitle.TextColor3 = THEME.AmberBright
	subtitle.TextTransparency = 1
	subtitle.Font = THEME.FontBold
	subtitle.TextScaled = true
	subtitle.ZIndex = 15
	subtitle.Parent = backdrop

	-- Foil Starter Pack (replaces the crate/case)
	local packRoot, topSeal, packStroke, packSheen = buildFoilPack(backdrop)

	-- Open button
	local openBtn = makeButton(
		"OpenButton",
		"OPEN PACK",
		UDim2.fromScale(0.5, 0.85),
		UDim2.fromScale(0.26, 0.085),
		backdrop
	)
	openBtn.Visible = false

	-- Full-screen burst flash
	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "BurstFlash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = THEME.AmberBright
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.Visible = false
	flashFrame.ZIndex = 25
	flashFrame.Parent = backdrop

	-- Fight Night Character Reveal Card
	local cardFrame = Instance.new("Frame")
	cardFrame.Name = "FighterCard"
	cardFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	cardFrame.Position = UDim2.fromScale(0.5, 0.5)
	cardFrame.Size = UDim2.fromScale(0.32, 0.54)
	cardFrame.BackgroundColor3 = THEME.PanelDark
	cardFrame.ClipsDescendants = true
	cardFrame.Visible = false
	cardFrame.ZIndex = 15
	cardFrame.Parent = backdrop

	local cardAspect = Instance.new("UIAspectRatioConstraint")
	cardAspect.AspectRatio = 0.72
	cardAspect.Parent = cardFrame

	addCorner(cardFrame, 0.06)
	local cardStroke = addStroke(cardFrame, THEME.AmberBright, 4.5)

	local cardGrad = Instance.new("UIGradient")
	cardGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 42, 16)),
		ColorSequenceKeypoint.new(0.55, THEME.PanelDark),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 14, 20)),
	})
	cardGrad.Rotation = 90
	cardGrad.Parent = cardFrame

	-- Character Portrait Box
	local portraitBox = Instance.new("Frame")
	portraitBox.Name = "PortraitBox"
	portraitBox.AnchorPoint = Vector2.new(0.5, 0)
	portraitBox.Position = UDim2.fromScale(0.5, 0.05)
	portraitBox.Size = UDim2.fromScale(0.9, 0.58)
	portraitBox.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
	portraitBox.ClipsDescendants = true
	portraitBox.ZIndex = 16
	portraitBox.Parent = cardFrame
	addCorner(portraitBox, 0.05)
	addStroke(portraitBox, THEME.Amber, 2)

	local portraitImage = Instance.new("ImageLabel")
	portraitImage.Name = "CharacterPhoto"
	portraitImage.Size = UDim2.fromScale(1, 1)
	portraitImage.BackgroundTransparency = 1
	portraitImage.ScaleType = Enum.ScaleType.Crop
	portraitImage.Visible = false
	portraitImage.ZIndex = 17
	portraitImage.Parent = portraitBox

	local starsLabel = Instance.new("TextLabel")
	starsLabel.Name = "Stars"
	starsLabel.AnchorPoint = Vector2.new(0.5, 0)
	starsLabel.Position = UDim2.fromScale(0.5, 0.65)
	starsLabel.Size = UDim2.fromScale(0.8, 0.07)
	starsLabel.BackgroundTransparency = 1
	starsLabel.Text = "★★★☆☆"
	starsLabel.TextColor3 = THEME.AmberBright
	starsLabel.Font = THEME.FontBlack
	starsLabel.TextScaled = true
	starsLabel.ZIndex = 16
	starsLabel.Parent = cardFrame

	local styleNameLabel = Instance.new("TextLabel")
	styleNameLabel.Name = "StyleName"
	styleNameLabel.AnchorPoint = Vector2.new(0.5, 0)
	styleNameLabel.Position = UDim2.fromScale(0.5, 0.72)
	styleNameLabel.Size = UDim2.fromScale(0.88, 0.14)
	styleNameLabel.BackgroundTransparency = 1
	styleNameLabel.Text = "BOXER"
	styleNameLabel.TextColor3 = THEME.TextPrimary
	styleNameLabel.Font = THEME.FontBlack
	styleNameLabel.TextScaled = true
	styleNameLabel.ZIndex = 16
	styleNameLabel.Parent = cardFrame
	addStroke(styleNameLabel, THEME.AmberDeep, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual

	local taglineLabel = Instance.new("TextLabel")
	taglineLabel.Name = "Tagline"
	taglineLabel.AnchorPoint = Vector2.new(0.5, 0)
	taglineLabel.Position = UDim2.fromScale(0.5, 0.87)
	taglineLabel.Size = UDim2.fromScale(0.88, 0.075)
	taglineLabel.BackgroundTransparency = 1
	taglineLabel.Text = "STARTER STYLE"
	taglineLabel.TextColor3 = THEME.Amber
	taglineLabel.Font = THEME.FontBold
	taglineLabel.TextScaled = true
	taglineLabel.ZIndex = 16
	taglineLabel.Parent = cardFrame

	-- Continue button
	local continueBtn = makeButton(
		"ContinueButton",
		"EQUIP & ENTER LOBBY",
		UDim2.fromScale(0.5, 0.86),
		UDim2.fromScale(0.3, 0.082),
		backdrop
	)
	continueBtn.Visible = false

	-- Continuous ambient animation (spotlights sway + sunburst rotation)
	local startTime = os.clock()
	local spotlightsLocked = false
	trackConnection(RunService.RenderStepped:Connect(function(dt: number)
		local elapsed = os.clock() - startTime
		if not spotlightsLocked then
			leftSpot.Rotation = -24 + math.sin(elapsed * 1.1) * 8
			rightSpot.Rotation = 24 - math.sin(elapsed * 1.1 + 0.7) * 8
		end
		if sunburst.Visible then
			sunburst.Rotation = (sunburst.Rotation + dt * 28) % 360
		end
	end))

	-- Periodic foil sheen sweep while idle
	local packOpened = false
	task.spawn(function()
		while not isDestroyed and not packOpened and packSheen.Parent do
			packSheen.Position = UDim2.fromScale(-0.45, 0.5)
			local sweep = tween(packSheen, 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Position = UDim2.fromScale(1.45, 0.5),
			})
			sweep.Completed:Wait()
			task.wait(1.6)
		end
	end)

	-- CINEMATIC LEAD-UP SEQUENCE
	task.spawn(function()
		tween(
			topBar,
			0.45,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ Position = UDim2.fromScale(0, 0) }
		)
		tween(
			bottomBar,
			0.45,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ Position = UDim2.fromScale(0, 1) }
		)
		tween(title, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { TextTransparency = 0 })
		tween(
			subtitle,
			0.6,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ TextTransparency = 0 }
		)
		task.wait(0.2)

		-- Ragdoll-style tumble drop-in for the foil pack
		packRoot.Rotation = -22
		local drop = tween(packRoot, 0.65, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.5, 0.5),
			Rotation = 0,
		})
		drop.Completed:Wait()
		if isDestroyed then
			return
		end

		spawnShockwave(backdrop, 0.08, 0.45, 0.45, THEME.Amber)
		openBtn.Visible = true
		openBtn.Size = UDim2.fromScale(0.01, 0.01)
		tween(openBtn, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.26, 0.085),
		})
		GuiService.SelectedObject = openBtn
	end)

	-- OPEN PACK HANDLER
	local busy = false
	local unlockedStyleId: string? = nil

	openBtn.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		openBtn.Active = false
		openBtn.Text = "OPENING..."
		subtitle.Text = "LOCKING IN YOUR FIGHTING STYLE..."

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
			openBtn.Text = "OPEN PACK"
			subtitle.Text = "COULD NOT OPEN PACK — TRY AGAIN"
			return
		end

		packOpened = true
		local style = response.style :: StarterPackConfig.StyleEntry
		unlockedStyleId = style.id
		openBtn.Visible = false
		subtitle.Text = ""

		-- 1. Spotlights converge & pack levitates
		spotlightsLocked = true
		tween(
			leftSpot,
			0.35,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ Rotation = -18, BackgroundTransparency = 0.55 }
		)
		tween(
			rightSpot,
			0.35,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			{ Rotation = 18, BackgroundTransparency = 0.55 }
		)
		tween(packRoot, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(0.5, 0.47),
			Size = UDim2.fromScale(0.29, 0.52),
		})
		tween(packStroke, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Thickness = 8,
			Color = THEME.AmberBright,
		})
		task.wait(0.35)

		-- 2. Escalating ragdoll wobble/shake
		local wobbleAngles = { -6, 7, -10, 11, -15, 16, -18, 18, 0 }
		for i, angle in wobbleAngles do
			local stepDur = math.max(0.035, 0.075 - i * 0.004)
			local t = tween(packRoot, stepDur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
				Rotation = angle,
			})
			t.Completed:Wait()
		end

		-- 3. Foil top seal rips off and flies away spinning
		tween(topSeal, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Position = UDim2.fromScale(1.35, -0.55),
			Rotation = 65,
			BackgroundTransparency = 1,
		})
		task.wait(0.14)

		-- 4. Explosion burst: flash + dual shockwaves + sparks + sunburst
		flashFrame.Visible = true
		flashFrame.BackgroundTransparency = 1
		local flashIn = tween(flashFrame, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			BackgroundTransparency = 0.08,
		})
		tween(packRoot, 0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In, {
			Size = UDim2.fromScale(0.02, 0.02),
		})
		flashIn.Completed:Wait()

		packRoot.Visible = false
		spawnShockwave(backdrop, 0.06, 0.92, 0.6, THEME.AmberBright)
		task.delay(0.08, function()
			if not isDestroyed then
				spawnShockwave(backdrop, 0.05, 0.72, 0.55, THEME.Amber)
			end
		end)
		spawnSparks(backdrop, 22)

		sunburst.Visible = true
		tween(sunburst, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(1.15, 1.15),
		})

		-- 5. Populate & launch Character Card (Fight Night Spotlight look)
		local filledStars = string.rep("★", math.clamp(style.stars, 1, 5))
		local emptyStars = string.rep("☆", 5 - math.clamp(style.stars, 1, 5))
		starsLabel.Text = filledStars .. emptyStars
		styleNameLabel.Text = string.upper(style.displayName)
		taglineLabel.Text = string.upper(style.rarity .. "  •  " .. style.tagline)
		cardStroke.Color = style.accentColor

		if style.portraitImageId ~= "" then
			portraitImage.Image = style.portraitImageId
			portraitImage.Visible = true
		else
			buildFallbackPortrait(portraitBox, style)
		end

		cardFrame.Visible = true
		cardFrame.Size = UDim2.fromScale(0.04, 0.04)
		cardFrame.Rotation = -14

		tween(flashFrame, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			BackgroundTransparency = 1,
		})
		local cardPop = tween(cardFrame, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.32, 0.54),
			Rotation = 4, -- Heroic Fight Night tilt
		})
		cardPop.Completed:Wait()
		flashFrame.Visible = false

		-- Settle card to subtle breathing float
		tween(cardFrame, 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, { Rotation = 2 })
		subtitle.Text = "NEW FIGHTING STYLE UNLOCKED!"

		continueBtn.Visible = true
		continueBtn.Size = UDim2.fromScale(0.01, 0.01)
		tween(continueBtn, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromScale(0.3, 0.082),
		})
		GuiService.SelectedObject = continueBtn
	end)

	continueBtn.Activated:Connect(function()
		if not unlockedStyleId then
			return
		end
		local styleId = unlockedStyleId
		-- Smooth cinema exit
		tween(
			topBar,
			0.25,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			{ Position = UDim2.fromScale(0, -0.06) }
		)
		tween(
			bottomBar,
			0.25,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			{ Position = UDim2.fromScale(0, 1.06) }
		)
		local fadeOut = tween(
			backdrop,
			0.28,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			{ BackgroundTransparency = 1 }
		)
		fadeOut.Completed:Wait()
		StarterPackUI.Destroy()
		onComplete(styleId)
	end)
end

return StarterPackUI
