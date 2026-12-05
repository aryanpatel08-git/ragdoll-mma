--!strict

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterPackConfig = require(Shared:WaitForChild("StarterPackConfig"))

local THEME = {
	BgDark = Color3.fromRGB(12, 12, 16),
	PanelDark = Color3.fromRGB(22, 22, 28),
	PanelLighter = Color3.fromRGB(34, 34, 44),
	Amber = Color3.fromRGB(245, 166, 35),
	AmberBright = Color3.fromRGB(255, 220, 120),
	White = Color3.fromRGB(250, 250, 252),
	TextMuted = Color3.fromRGB(175, 175, 188),
	FontBold = Enum.Font.GothamBlack,
	FontMedium = Enum.Font.GothamBold,
}

local StarterPackUI = {}

local activeGui: ScreenGui? = nil
local activeConnections: { RBXScriptConnection } = {}

local function addCorner(parent: Instance, radiusScale: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radiusScale, 0)
	corner.Parent = parent
	return corner
end

local function addStroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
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
	btn.TextColor3 = THEME.BgDark
	btn.Font = THEME.FontBold
	btn.TextScaled = true
	btn.AutoButtonColor = true
	btn.Selectable = true
	btn.Parent = parent

	addCorner(btn, 0.2)
	addStroke(btn, THEME.AmberBright, 2.5)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.16, 0)
	pad.PaddingBottom = UDim.new(0.16, 0)
	pad.PaddingLeft = UDim.new(0.12, 0)
	pad.PaddingRight = UDim.new(0.12, 0)
	pad.Parent = btn

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 3.3
	aspect.Parent = btn

	return btn
end

-- Procedural fighter emblem built from Frames/UIStroke/UICorner (no external assets)
local function buildFighterEmblem(parent: Frame, styleId: string, accent: Color3)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local lowerId = string.lower(styleId)

	-- Outer octagon-style ring
	local ring = Instance.new("Frame")
	ring.Name = "EmblemRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.86, 0.86)
	ring.BackgroundColor3 = THEME.BgDark
	ring.Parent = parent
	addCorner(ring, 1)
	addStroke(ring, accent, 4)

	if string.find(lowerId, "box") then
		-- BOXER: Stylized twin boxing gloves + speed lines
		local leftGlove = Instance.new("Frame")
		leftGlove.AnchorPoint = Vector2.new(0.5, 0.5)
		leftGlove.Position = UDim2.fromScale(0.36, 0.5)
		leftGlove.Size = UDim2.fromScale(0.32, 0.42)
		leftGlove.Rotation = -16
		leftGlove.BackgroundColor3 = accent
		leftGlove.Parent = ring
		addCorner(leftGlove, 0.35)
		addStroke(leftGlove, THEME.White, 2)

		local rightGlove = Instance.new("Frame")
		rightGlove.AnchorPoint = Vector2.new(0.5, 0.5)
		rightGlove.Position = UDim2.fromScale(0.64, 0.5)
		rightGlove.Size = UDim2.fromScale(0.32, 0.42)
		rightGlove.Rotation = 16
		rightGlove.BackgroundColor3 = accent
		rightGlove.Parent = ring
		addCorner(rightGlove, 0.35)
		addStroke(rightGlove, THEME.White, 2)

		-- Animate a punchy bob on the gloves
		TweenService:Create(
			leftGlove,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(0.33, 0.44), Rotation = -24 }
		):Play()
		TweenService:Create(
			rightGlove,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, 0.22),
			{ Position = UDim2.fromScale(0.67, 0.44), Rotation = 24 }
		):Play()
	elseif
		string.find(lowerId, "muay")
		or string.find(lowerId, "thai")
		or string.find(lowerId, "kick")
	then
		-- KICKBOXER: Crossed golden strike blades / dynamic X-impact
		local strikeA = Instance.new("Frame")
		strikeA.AnchorPoint = Vector2.new(0.5, 0.5)
		strikeA.Position = UDim2.fromScale(0.5, 0.5)
		strikeA.Size = UDim2.fromScale(0.72, 0.16)
		strikeA.Rotation = 42
		strikeA.BackgroundColor3 = accent
		strikeA.Parent = ring
		addCorner(strikeA, 0.4)
		addStroke(strikeA, THEME.White, 2)

		local strikeB = Instance.new("Frame")
		strikeB.AnchorPoint = Vector2.new(0.5, 0.5)
		strikeB.Position = UDim2.fromScale(0.5, 0.5)
		strikeB.Size = UDim2.fromScale(0.72, 0.16)
		strikeB.Rotation = -42
		strikeB.BackgroundColor3 = accent
		strikeB.Parent = ring
		addCorner(strikeB, 0.4)
		addStroke(strikeB, THEME.White, 2)

		local core = Instance.new("Frame")
		core.AnchorPoint = Vector2.new(0.5, 0.5)
		core.Position = UDim2.fromScale(0.5, 0.5)
		core.Size = UDim2.fromScale(0.24, 0.24)
		core.Rotation = 45
		core.BackgroundColor3 = THEME.White
		core.Parent = ring
		addCorner(core, 0.2)

		TweenService:Create(
			core,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Size = UDim2.fromScale(0.32, 0.32), Rotation = 135 }
		):Play()
	else
		-- WRESTLER (and fallback): Championship belt plate + takedown chevrons
		local strap = Instance.new("Frame")
		strap.AnchorPoint = Vector2.new(0.5, 0.5)
		strap.Position = UDim2.fromScale(0.5, 0.5)
		strap.Size = UDim2.fromScale(0.8, 0.24)
		strap.BackgroundColor3 = THEME.PanelLighter
		strap.Parent = ring
		addCorner(strap, 0.3)
		addStroke(strap, accent, 2)

		local plate = Instance.new("Frame")
		plate.AnchorPoint = Vector2.new(0.5, 0.5)
		plate.Position = UDim2.fromScale(0.5, 0.5)
		plate.Size = UDim2.fromScale(0.46, 0.46)
		plate.Rotation = 45
		plate.BackgroundColor3 = accent
		plate.Parent = ring
		addCorner(plate, 0.22)
		addStroke(plate, THEME.White, 2.5)

		TweenService:Create(
			plate,
			TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true),
			{ Size = UDim2.fromScale(0.52, 0.52) }
		):Play()
	end
end

-- Spawns radial burst sparks from screen centre
local function spawnBurstSparks(parent: Frame, accent: Color3)
	local sparkCount = 14
	for i = 1, sparkCount do
		local angle = (math.pi * 2 / sparkCount) * i + (math.random() * 0.25)
		local dist = 0.35 + math.random() * 0.22

		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(0.5, 0.5)
		spark.Size = UDim2.fromScale(0.018, 0.055)
		spark.Rotation = math.deg(angle) + 90
		spark.BackgroundColor3 = if i % 2 == 0 then THEME.AmberBright else accent
		spark.BorderSizePixel = 0
		spark.ZIndex = 12
		spark.Parent = parent
		addCorner(spark, 0.5)

		local targetPos =
			UDim2.fromScale(0.5 + math.cos(angle) * dist, 0.5 + math.sin(angle) * dist)
		local t = TweenService:Create(
			spark,
			TweenInfo.new(0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{
				Position = targetPos,
				Size = UDim2.fromScale(0.004, 0.01),
				BackgroundTransparency = 1,
			}
		)
		t:Play()
		t.Completed:Connect(function()
			spark:Destroy()
		end)
	end
end

-- Expands a shockwave ring from screen centre
local function spawnShockwave(parent: Frame, color: Color3)
	local wave = Instance.new("Frame")
	wave.AnchorPoint = Vector2.new(0.5, 0.5)
	wave.Position = UDim2.fromScale(0.5, 0.5)
	wave.Size = UDim2.fromScale(0.08, 0.08)
	wave.BackgroundTransparency = 1
	wave.ZIndex = 11
	wave.Parent = parent

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = wave

	addCorner(wave, 1)
	local stroke = addStroke(wave, color, 8)

	local grow = TweenService:Create(
		wave,
		TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1.15, 1.15) }
	)
	local fade = TweenService:Create(
		stroke,
		TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Transparency = 1, Thickness = 1 }
	)
	grow:Play()
	fade:Play()
	grow.Completed:Connect(function()
		wave:Destroy()
	end)
end

function StarterPackUI.Destroy()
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

	-- Full-screen dark backdrop
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = THEME.BgDark
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Parent = gui

	-- Cinematic top & bottom letterbox bars
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.fromScale(1, 0)
	topBar.Position = UDim2.fromScale(0, 0)
	topBar.BackgroundColor3 = Color3.new(0, 0, 0)
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 20
	topBar.Parent = backdrop

	local bottomBar = Instance.new("Frame")
	bottomBar.AnchorPoint = Vector2.new(0, 1)
	bottomBar.Size = UDim2.fromScale(1, 0)
	bottomBar.Position = UDim2.fromScale(0, 1)
	bottomBar.BackgroundColor3 = Color3.new(0, 0, 0)
	bottomBar.BorderSizePixel = 0
	bottomBar.ZIndex = 20
	bottomBar.Parent = backdrop

	-- Rotating background light rays
	local raysHolder = Instance.new("Frame")
	raysHolder.Name = "RaysHolder"
	raysHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	raysHolder.Position = UDim2.fromScale(0.5, 0.5)
	raysHolder.Size = UDim2.fromScale(0.9, 0.9)
	raysHolder.BackgroundTransparency = 1
	raysHolder.Visible = false
	raysHolder.Parent = backdrop

	local raysAspect = Instance.new("UIAspectRatioConstraint")
	raysAspect.AspectRatio = 1
	raysAspect.Parent = raysHolder

	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.08, 1.2)
		ray.Rotation = i * 30
		ray.BackgroundColor3 = THEME.Amber
		ray.BackgroundTransparency = 0.88
		ray.BorderSizePixel = 0
		ray.Parent = raysHolder

		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Rotation = 90
		grad.Parent = ray
	end

	local raySpeed = 14
	table.insert(
		activeConnections,
		RunService.RenderStepped:Connect(function(dt: number)
			if raysHolder.Visible then
				raysHolder.Rotation = (raysHolder.Rotation + dt * raySpeed) % 360
			end
		end)
	)

	-- Cinematic Intro Splash Text ("WELCOME TO THE OCTAGON" -> "OPEN YOUR FIRST PACK")
	local introLabel = Instance.new("TextLabel")
	introLabel.Name = "IntroSplash"
	introLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	introLabel.Position = UDim2.fromScale(0.5, 0.5)
	introLabel.Size = UDim2.fromScale(0.82, 0.14)
	introLabel.BackgroundTransparency = 1
	introLabel.Text = "WELCOME TO THE OCTAGON"
	introLabel.TextColor3 = THEME.White
	introLabel.TextTransparency = 1
	introLabel.Font = THEME.FontBold
	introLabel.TextScaled = true
	introLabel.ZIndex = 15
	introLabel.Parent = backdrop

	-- Header Title & Subtitle
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.AnchorPoint = Vector2.new(0.5, 0)
	titleLabel.Position = UDim2.fromScale(0.5, 0.1)
	titleLabel.Size = UDim2.fromScale(0.75, 0.085)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "OPEN YOUR FIRST PACK"
	titleLabel.TextColor3 = THEME.Amber
	titleLabel.TextTransparency = 1
	titleLabel.Font = THEME.FontBold
	titleLabel.TextScaled = true
	titleLabel.ZIndex = 5
	titleLabel.Parent = backdrop

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "Status"
	statusLabel.AnchorPoint = Vector2.new(0.5, 0)
	statusLabel.Position = UDim2.fromScale(0.5, 0.185)
	statusLabel.Size = UDim2.fromScale(0.65, 0.04)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "FREE STARTER FIGHTING STYLE"
	statusLabel.TextColor3 = THEME.TextMuted
	statusLabel.TextTransparency = 1
	statusLabel.Font = THEME.FontMedium
	statusLabel.TextScaled = true
	statusLabel.ZIndex = 5
	statusLabel.Parent = backdrop

	-- Pack Frame (starts off-screen above for cinematic drop-in)
	local packFrame = Instance.new("Frame")
	packFrame.Name = "Pack"
	packFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	packFrame.Position = UDim2.fromScale(0.5, -0.4)
	packFrame.Size = UDim2.fromScale(0.28, 0.46)
	packFrame.BackgroundColor3 = THEME.PanelDark
	packFrame.ZIndex = 6
	packFrame.Parent = backdrop

	local packAspect = Instance.new("UIAspectRatioConstraint")
	packAspect.AspectRatio = 0.72
	packAspect.Parent = packFrame

	addCorner(packFrame, 0.08)
	local packStroke = addStroke(packFrame, THEME.Amber, 4)

	local packGrad = Instance.new("UIGradient")
	packGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(58, 40, 16)),
		ColorSequenceKeypoint.new(0.5, THEME.PanelDark),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 16, 22)),
	})
	packGrad.Rotation = 45
	packGrad.Parent = packFrame

	local packBadge = Instance.new("TextLabel")
	packBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	packBadge.Position = UDim2.fromScale(0.5, 0.44)
	packBadge.Size = UDim2.fromScale(0.82, 0.36)
	packBadge.BackgroundTransparency = 1
	packBadge.Text = "STARTER\nFIGHTER\nPACK"
	packBadge.TextColor3 = THEME.White
	packBadge.Font = THEME.FontBold
	packBadge.TextScaled = true
	packBadge.ZIndex = 7
	packBadge.Parent = packFrame

	local freeTag = Instance.new("TextLabel")
	freeTag.AnchorPoint = Vector2.new(0.5, 0.5)
	freeTag.Position = UDim2.fromScale(0.5, 0.82)
	freeTag.Size = UDim2.fromScale(0.55, 0.1)
	freeTag.BackgroundTransparency = 1
	freeTag.Text = "FREE"
	freeTag.TextColor3 = THEME.AmberBright
	freeTag.Font = THEME.FontBold
	freeTag.TextScaled = true
	freeTag.ZIndex = 7
	freeTag.Parent = packFrame

	-- Open Button (slides up after drop-in)
	local openBtn = makeButton(
		"OpenButton",
		"OPEN PACK",
		UDim2.fromScale(0.5, 1.15),
		UDim2.fromScale(0.28, 0.085),
		backdrop
	)
	openBtn.ZIndex = 8

	-- Full-screen Burst Flash Overlay
	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "BurstFlash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = THEME.AmberBright
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.Visible = false
	flashFrame.ZIndex = 18
	flashFrame.Parent = backdrop

	-- Fighter Reveal Card (hidden until burst completes)
	local cardFrame = Instance.new("Frame")
	cardFrame.Name = "FighterRevealCard"
	cardFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	cardFrame.Position = UDim2.fromScale(0.5, 0.49)
	cardFrame.Size = UDim2.fromScale(0.05, 0.05)
	cardFrame.BackgroundColor3 = THEME.PanelDark
	cardFrame.Visible = false
	cardFrame.ZIndex = 9
	cardFrame.Parent = backdrop

	local cardAspect = Instance.new("UIAspectRatioConstraint")
	cardAspect.AspectRatio = 0.78
	cardAspect.Parent = cardFrame

	addCorner(cardFrame, 0.08)
	local cardStroke = addStroke(cardFrame, THEME.AmberBright, 4.5)

	local unlockedBanner = Instance.new("TextLabel")
	unlockedBanner.AnchorPoint = Vector2.new(0.5, 0)
	unlockedBanner.Position = UDim2.fromScale(0.5, 0.05)
	unlockedBanner.Size = UDim2.fromScale(0.88, 0.08)
	unlockedBanner.BackgroundTransparency = 1
	unlockedBanner.Text = "NEW FIGHTER UNLOCKED"
	unlockedBanner.TextColor3 = THEME.Amber
	unlockedBanner.Font = THEME.FontBold
	unlockedBanner.TextScaled = true
	unlockedBanner.ZIndex = 10
	unlockedBanner.Parent = cardFrame

	-- Emblem container for Boxer / Kickboxer / Wrestler animation
	local emblemContainer = Instance.new("Frame")
	emblemContainer.Name = "EmblemContainer"
	emblemContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	emblemContainer.Position = UDim2.fromScale(0.5, 0.36)
	emblemContainer.Size = UDim2.fromScale(0.48, 0.38)
	emblemContainer.BackgroundTransparency = 1
	emblemContainer.ZIndex = 10
	emblemContainer.Parent = cardFrame

	local emblemAspect = Instance.new("UIAspectRatioConstraint")
	emblemAspect.AspectRatio = 1
	emblemAspect.Parent = emblemContainer

	local fighterTitleLabel = Instance.new("TextLabel")
	fighterTitleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	fighterTitleLabel.Position = UDim2.fromScale(0.5, 0.62)
	fighterTitleLabel.Size = UDim2.fromScale(0.88, 0.13)
	fighterTitleLabel.BackgroundTransparency = 1
	fighterTitleLabel.Text = ""
	fighterTitleLabel.TextColor3 = THEME.White
	fighterTitleLabel.Font = THEME.FontBold
	fighterTitleLabel.TextScaled = true
	fighterTitleLabel.ZIndex = 10
	fighterTitleLabel.Parent = cardFrame

	local styleNameLabel = Instance.new("TextLabel")
	styleNameLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	styleNameLabel.Position = UDim2.fromScale(0.5, 0.74)
	styleNameLabel.Size = UDim2.fromScale(0.8, 0.08)
	styleNameLabel.BackgroundTransparency = 1
	styleNameLabel.Text = ""
	styleNameLabel.TextColor3 = THEME.AmberBright
	styleNameLabel.Font = THEME.FontMedium
	styleNameLabel.TextScaled = true
	styleNameLabel.ZIndex = 10
	styleNameLabel.Parent = cardFrame

	local taglineLabel = Instance.new("TextLabel")
	taglineLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	taglineLabel.Position = UDim2.fromScale(0.5, 0.85)
	taglineLabel.Size = UDim2.fromScale(0.88, 0.07)
	taglineLabel.BackgroundTransparency = 1
	taglineLabel.Text = ""
	taglineLabel.TextColor3 = THEME.TextMuted
	taglineLabel.Font = THEME.FontMedium
	taglineLabel.TextScaled = true
	taglineLabel.ZIndex = 10
	taglineLabel.Parent = cardFrame

	-- Continue Button
	local continueBtn = makeButton(
		"ContinueButton",
		"ENTER LOBBY",
		UDim2.fromScale(0.5, 1.15),
		UDim2.fromScale(0.28, 0.085),
		backdrop
	)
	continueBtn.Visible = false
	continueBtn.ZIndex = 12

	-- =========================================================================
	-- CINEMATIC LEAD-UP SEQUENCE ("OPEN YOUR FIRST PACK")
	-- =========================================================================
	task.spawn(function()
		-- Fade in backdrop & letterbox bars
		TweenService
			:Create(
				backdrop,
				TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					BackgroundTransparency = 0.04,
				}
			)
			:Play()
		TweenService
			:Create(topBar, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.fromScale(1, 0.075),
			})
			:Play()
		TweenService
			:Create(
				bottomBar,
				TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{
					Size = UDim2.fromScale(1, 0.075),
				}
			)
			:Play()

		-- Splash 1: "WELCOME TO THE OCTAGON"
		local splashIn = TweenService:Create(
			introLabel,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{
				TextTransparency = 0,
				Size = UDim2.fromScale(0.86, 0.16),
			}
		)
		splashIn:Play()
		splashIn.Completed:Wait()
		task.wait(0.65)

		local splashOut = TweenService:Create(
			introLabel,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				TextTransparency = 1,
			}
		)
		splashOut:Play()
		splashOut.Completed:Wait()

		-- Reveal rays, header & drop pack from above
		raysHolder.Visible = true
		TweenService
			:Create(
				titleLabel,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					TextTransparency = 0,
				}
			)
			:Play()
		TweenService
			:Create(
				statusLabel,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					TextTransparency = 0,
				}
			)
			:Play()

		local dropPack = TweenService:Create(
			packFrame,
			TweenInfo.new(0.65, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromScale(0.5, 0.5),
			}
		)
		dropPack:Play()
		dropPack.Completed:Wait()

		-- Impact shockwave on landing
		spawnShockwave(backdrop, THEME.Amber)

		-- Slide up Open button & focus for gamepad
		local showBtn = TweenService:Create(
			openBtn,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromScale(0.5, 0.84),
			}
		)
		showBtn:Play()
		showBtn.Completed:Wait()

		GuiService.SelectedObject = openBtn
	end)

	-- =========================================================================
	-- PACK OPENING & FIGHTER REVEAL SEQUENCE
	-- =========================================================================
	local busy = false
	local unlockedStyleId: string? = nil

	openBtn.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		openBtn.Active = false
		openBtn.Text = "OPENING..."
		statusLabel.Text = "CONNECTING TO ARENA..."

		local ok, result = pcall(function()
			return openPackRemote:InvokeServer()
		end)
		local response: StarterPackConfig.OpenPackResponse? = if ok then result else nil

		-- ALREADY_OWNED still carries the saved style, so show that instead of an error
		local gotStyle = response ~= nil
			and response.style ~= nil
			and (response.ok or response.reason == "ALREADY_OWNED")
		if not response or not gotStyle then
			busy = false
			openBtn.Active = true
			openBtn.Text = "OPEN PACK"
			statusLabel.Text = "COULD NOT OPEN PACK. TRY AGAIN."
			return
		end

		local style = response.style :: StarterPackConfig.StyleEntry
		unlockedStyleId = style.id

		-- Hide Open button
		TweenService
			:Create(openBtn, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromScale(0.5, 1.15),
			})
			:Play()
		statusLabel.Text = "UNLOCKING YOUR FIGHTER..."

		-- Stage 1: Charge-Up & Speed up rays
		raySpeed = 95
		local chargeUp = TweenService:Create(
			packFrame,
			TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromScale(0.5, 0.47),
				Size = UDim2.fromScale(0.32, 0.5),
			}
		)
		TweenService
			:Create(
				packStroke,
				TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					Thickness = 9,
					Color = THEME.AmberBright,
				}
			)
			:Play()
		chargeUp:Play()
		chargeUp.Completed:Wait()

		-- Stage 2: Escalating Shake
		local shakes = { -5, 5, -9, 9, -13, 13, -16, 16, 0 }
		for i, angle in shakes do
			local duration = math.max(0.035, 0.075 - (i * 0.004))
			local t = TweenService:Create(
				packFrame,
				TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{
					Rotation = angle,
				}
			)
			t:Play()
			t.Completed:Wait()
		end

		-- Stage 3: Burst Flash + Shockwaves + Sparks
		flashFrame.Visible = true
		flashFrame.BackgroundTransparency = 1
		local flashIn = TweenService:Create(
			flashFrame,
			TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				BackgroundTransparency = 0.05,
			}
		)
		local packVanish = TweenService:Create(
			packFrame,
			TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{
				Size = UDim2.fromScale(0.02, 0.02),
				BackgroundTransparency = 1,
			}
		)
		flashIn:Play()
		packVanish:Play()
		flashIn.Completed:Wait()

		packFrame.Visible = false
		titleLabel.Text = "FIGHTER UNLOCKED!"
		statusLabel.Text = ""
		raySpeed = 28

		-- Prepare Fighter Card & Procedural Character Emblem
		cardStroke.Color = style.accentColor
		fighterTitleLabel.Text = string.upper(style.fighterTitle)
		styleNameLabel.Text = string.upper(style.displayName)
			.. " • "
			.. string.upper(style.rarity)
		taglineLabel.Text = string.upper(style.tagline)
		buildFighterEmblem(emblemContainer, style.id, style.accentColor)

		-- Stage 4: Reveal Fighter Card with Impact
		cardFrame.Visible = true
		spawnShockwave(backdrop, style.accentColor)
		spawnBurstSparks(backdrop, style.accentColor)

		local flashOut = TweenService:Create(
			flashFrame,
			TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				BackgroundTransparency = 1,
			}
		)
		local cardSlam = TweenService:Create(
			cardFrame,
			TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{
				Size = UDim2.fromScale(0.38, 0.58),
			}
		)
		flashOut:Play()
		cardSlam:Play()
		cardSlam.Completed:Wait()
		flashFrame.Visible = false

		-- Slide up Continue button & set gamepad focus
		continueBtn.Visible = true
		local showCont = TweenService:Create(
			continueBtn,
			TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{
				Position = UDim2.fromScale(0.5, 0.86),
			}
		)
		showCont:Play()
		showCont.Completed:Wait()
		GuiService.SelectedObject = continueBtn
	end)

	continueBtn.Activated:Connect(function()
		if not unlockedStyleId then
			return
		end
		local styleId = unlockedStyleId
		StarterPackUI.Destroy()
		onComplete(styleId)
	end)
end

return StarterPackUI
