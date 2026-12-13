--!strict
-- HUDController.luau
-- Persistent Retro-Pixel Overlay HUD, Cut-In Banners, Level-Up Picker, Virtual Thumbstick, & Modal Routing

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local StageConfig = require(ReplicatedStorage.Shared.Config.StageConfig)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)
local UITheme = require(script.Parent.UITheme)
local UpgradeSystem = require(script.Parent.Parent.Core.UpgradeSystem)

local HUDController = {}

function HUDController.new(rootGui: ScreenGui, touchStickBinding: InputBinding?, callbacks: {
	onSidebar: (key: string) -> (),
	onTogglePause: () -> boolean,
	onCycleSpeed: () -> number,
	onToggleAuto: () -> boolean,
	onHeroCardTap: (slot: number) -> (),
	onSummonClick: () -> (),
	onShopGemsClick: () -> (),
	onFriendsClick: () -> (),
	onPickUpgrade: (card: UpgradeSystem.UpgradeCard) -> (),
})
	local hud = Instance.new("Frame")
	hud.Name = "PersistentHUD"
	hud.Size = UDim2.fromScale(1, 1)
	hud.BackgroundTransparency = 1
	hud.ZIndex = 20
	hud.Parent = rootGui

	local hudScale = Instance.new("UIScale")
	hudScale.Scale = 1
	hudScale.Parent = hud

	-- === TOP LEFT: Player Level, XP Bar, VIP Tag ===
	local topLeft = Instance.new("Frame")
	topLeft.Size = UDim2.fromOffset(215, 52)
	topLeft.Position = UDim2.fromOffset(8, 66)
	topLeft.ZIndex = 22
	UITheme.StylePanel(topLeft, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 6)
	topLeft.Parent = hud

	local lvBadge = Instance.new("Frame")
	lvBadge.Size = UDim2.fromOffset(44, 40)
	lvBadge.Position = UDim2.fromOffset(6, 6)
	lvBadge.ZIndex = 23
	UITheme.StylePanel(lvBadge, UITheme.Colors.Purple, UITheme.Colors.Gold, 2, 4)
	lvBadge.Parent = topLeft

	local lvNum = UITheme.MakeLabel(lvBadge, "LV 1", UITheme.FontPixel, UITheme.Colors.White, UDim2.fromScale(1, 1))
	lvNum.ZIndex = 24

	local vipTag = UITheme.MakeButton(topLeft, "VIP", UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(46, 20), UDim2.fromOffset(56, 6))
	vipTag.ZIndex = 24
	vipTag.Activated:Connect(function() callbacks.onShopGemsClick() end)

	local pXpTxt = UITheme.MakeLabel(topLeft, "XP 0/100", UITheme.FontPixel, UITheme.Colors.Cyan, UDim2.fromOffset(102, 18), UDim2.fromOffset(106, 7))
	pXpTxt.TextXAlignment = Enum.TextXAlignment.Right
	pXpTxt.ZIndex = 24

	local pXpBg = Instance.new("Frame")
	pXpBg.Size = UDim2.fromOffset(152, 12)
	pXpBg.Position = UDim2.fromOffset(56, 32)
	pXpBg.ZIndex = 23
	UITheme.StylePanel(pXpBg, UITheme.Colors.PanelDeep, UITheme.Colors.Gold, 1.5, 3)
	pXpBg.Parent = topLeft

	local pXpFill = Instance.new("Frame")
	pXpFill.Size = UDim2.fromScale(0, 1)
	pXpFill.BackgroundColor3 = UITheme.Colors.Green
	pXpFill.BorderSizePixel = 0
	pXpFill.ZIndex = 24
	pXpFill.Parent = pXpBg

	-- === TOP CENTER: Stage/Wave/Timer, Best, Boss Countdown, Team Power, [PAUSE] [SPEED] [AUTO] ===
	local topCenter = Instance.new("Frame")
	topCenter.Size = UDim2.fromOffset(390, 74)
	topCenter.Position = UDim2.new(0.5, 0, 0, 8)
	topCenter.AnchorPoint = Vector2.new(0.5, 0)
	topCenter.ZIndex = 22
	UITheme.StylePanel(topCenter, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 6)
	topCenter.Parent = hud

	local stageWaveLbl = UITheme.MakeLabel(topCenter, "LANTERN TEMPLE • W1 • 00:00", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 3))
	stageWaveLbl.ZIndex = 23

	local subInfoLbl = UITheme.MakeLabel(topCenter, "BEST W:4  |  BOSS 00:45  |  PWR 1,200", UITheme.FontPixel, UITheme.Colors.Cyan, UDim2.new(1, -12, 0, 18), UDim2.fromOffset(6, 23))
	subInfoLbl.ZIndex = 23

	local ctrlRow = Instance.new("Frame")
	ctrlRow.BackgroundTransparency = 1
	ctrlRow.Size = UDim2.new(1, -16, 0, 26)
	ctrlRow.Position = UDim2.fromOffset(8, 44)
	ctrlRow.ZIndex = 23
	ctrlRow.Parent = topCenter

	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cl.Padding = UDim.new(0, 8)
	cl.Parent = ctrlRow

	local pauseBtn = UITheme.MakeButton(ctrlRow, "PAUSE", UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(105, 25))
	pauseBtn.ZIndex = 24
	local speedBtn = UITheme.MakeButton(ctrlRow, "1x SPEED", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(115, 25))
	speedBtn.ZIndex = 24
	local autoBtn = UITheme.MakeButton(ctrlRow, "AUTO: ON", UITheme.Colors.Green, UITheme.Colors.White, UDim2.fromOffset(125, 25))
	autoBtn.ZIndex = 24

	pauseBtn.Activated:Connect(function()
		local p = callbacks.onTogglePause()
		pauseBtn.Text = p and "RESUME" or "PAUSE"
		pauseBtn.BackgroundColor3 = p and UITheme.Colors.Orange or UITheme.Colors.PanelCard
	end)
	speedBtn.Activated:Connect(function()
		local spd = callbacks.onCycleSpeed()
		speedBtn.Text = tostring(spd) .. "x SPEED"
	end)
	autoBtn.Activated:Connect(function()
		local isAuto = callbacks.onToggleAuto()
		autoBtn.Text = isAuto and "AUTO: ON" or "MANUAL"
		autoBtn.BackgroundColor3 = isAuto and UITheme.Colors.Green or UITheme.Colors.Purple
	end)

	-- === TOP RIGHT: Paid Gems (Pink +), Free Gems (Blue), Collapsible [PLAYERS] & [STATS] ===
	local topRight = Instance.new("Frame")
	topRight.BackgroundTransparency = 1
	topRight.Size = UDim2.fromOffset(270, 200)
	topRight.Position = UDim2.new(1, -278, 0, 8)
	topRight.ZIndex = 22
	topRight.Parent = hud

	-- Paid Gems (Pink)
	local paidBox = Instance.new("Frame")
	paidBox.Size = UDim2.fromOffset(130, 32)
	paidBox.Position = UDim2.fromOffset(0, 0)
	paidBox.ZIndex = 23
	UITheme.StylePanel(paidBox, UITheme.Colors.PanelDark, UITheme.Colors.Pink, 2, 6)
	paidBox.Parent = topRight

	local paidIcon = Instance.new("ImageLabel")
	paidIcon.BackgroundTransparency = 1
	paidIcon.Size = UDim2.fromOffset(22, 22)
	paidIcon.Position = UDim2.fromOffset(5, 5)
	local pSh = PixelArtEngine.GetSheet("icon_paid_gem")
	if pSh then PixelArtEngine.ApplyToImageLabel(paidIcon, pSh, 0) end
	paidIcon.ZIndex = 24
	paidIcon.Parent = paidBox

	local paidLbl = UITheme.MakeLabel(paidBox, "180", UITheme.FontBody, UITheme.Colors.Pink, UDim2.fromOffset(66, 26), UDim2.fromOffset(30, 3))
	paidLbl.ZIndex = 24

	local plusBtn = UITheme.MakeButton(paidBox, "+", UITheme.Colors.Green, UITheme.Colors.White, UDim2.fromOffset(24, 24), UDim2.fromOffset(101, 4))
	plusBtn.ZIndex = 24
	plusBtn.Activated:Connect(function() callbacks.onShopGemsClick() end)

	-- Free Gems (Blue)
	local freeBox = Instance.new("Frame")
	freeBox.Size = UDim2.fromOffset(132, 32)
	freeBox.Position = UDim2.fromOffset(138, 0)
	freeBox.ZIndex = 23
	UITheme.StylePanel(freeBox, UITheme.Colors.PanelDark, UITheme.Colors.Cyan, 2, 6)
	freeBox.Parent = topRight

	local freeIcon = Instance.new("ImageLabel")
	freeIcon.BackgroundTransparency = 1
	freeIcon.Size = UDim2.fromOffset(22, 22)
	freeIcon.Position = UDim2.fromOffset(5, 5)
	local fSh = PixelArtEngine.GetSheet("icon_free_gem")
	if fSh then PixelArtEngine.ApplyToImageLabel(freeIcon, fSh, 0) end
	freeIcon.ZIndex = 24
	freeIcon.Parent = freeBox

	local freeLbl = UITheme.MakeLabel(freeBox, "750", UITheme.FontBody, UITheme.Colors.Cyan, UDim2.fromOffset(96, 26), UDim2.fromOffset(30, 3))
	freeLbl.ZIndex = 24

	-- Collapsible [PLAYERS] & [STATS] Buttons + Panels
	local playersBtn = UITheme.MakeButton(topRight, "PLAYERS ▼", UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(130, 26), UDim2.fromOffset(0, 38))
	playersBtn.ZIndex = 23
	local statsBtn = UITheme.MakeButton(topRight, "STATS DPS ▼", UITheme.Colors.PanelCard, UITheme.Colors.Cyan, UDim2.fromOffset(132, 26), UDim2.fromOffset(138, 38))
	statsBtn.ZIndex = 23

	local playersDrawer = Instance.new("Frame")
	playersDrawer.Size = UDim2.fromOffset(270, 110)
	playersDrawer.Position = UDim2.fromOffset(0, 68)
	playersDrawer.Visible = false
	playersDrawer.ZIndex = 25
	UITheme.StylePanel(playersDrawer, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 6)
	playersDrawer.Parent = topRight

	local playersText = UITheme.MakeLabel(playersDrawer, "Server Squads:\nYou — PWR 1,200", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4))
	playersText.TextXAlignment = Enum.TextXAlignment.Left
	playersText.TextYAlignment = Enum.TextYAlignment.Top
	playersText.TextWrapped = true
	playersText.ZIndex = 26

	local statsDrawer = Instance.new("Frame")
	statsDrawer.Size = UDim2.fromOffset(270, 128)
	statsDrawer.Position = UDim2.fromOffset(0, 68)
	statsDrawer.Visible = false
	statsDrawer.ZIndex = 25
	UITheme.StylePanel(statsDrawer, UITheme.Colors.PanelDark, UITheme.Colors.Cyan, 2, 6)
	statsDrawer.Parent = topRight

	local statsText = UITheme.MakeLabel(statsDrawer, "TOTAL DPS: 0/s", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4))
	statsText.TextXAlignment = Enum.TextXAlignment.Left
	statsText.TextYAlignment = Enum.TextYAlignment.Top
	statsText.TextWrapped = true
	statsText.ZIndex = 26

	playersBtn.Activated:Connect(function()
		playersDrawer.Visible = not playersDrawer.Visible
		if playersDrawer.Visible then statsDrawer.Visible = false end
	end)
	statsBtn.Activated:Connect(function()
		statsDrawer.Visible = not statsDrawer.Visible
		if statsDrawer.Visible then playersDrawer.Visible = false end
	end)

	-- === LEFT SIDEBAR: PLAY, HEROES, BAG, PETS, GUILD, MORE, SHOP ===
	local sidebar = Instance.new("Frame")
	sidebar.BackgroundTransparency = 1
	sidebar.Size = UDim2.fromOffset(78, 300)
	sidebar.Position = UDim2.fromOffset(8, 124)
	sidebar.ZIndex = 22
	sidebar.Parent = hud

	local sbLayout = Instance.new("UIListLayout")
	sbLayout.Padding = UDim.new(0, 4)
	sbLayout.Parent = sidebar

	local sidebarDots: {[string]: Frame} = {}
	local sbItems = {
		{ key = "PLAY", label = "PLAY", col = UITheme.Colors.Green },
		{ key = "HEROES", label = "HEROES", col = UITheme.Colors.Cyan },
		{ key = "BAG", label = "BAG", col = UITheme.Colors.Orange },
		{ key = "PETS", label = "PETS", col = UITheme.Colors.Purple },
		{ key = "GUILD", label = "GUILD", col = UITheme.Colors.GoldDark },
		{ key = "MORE", label = "MORE", col = UITheme.Colors.PanelCard },
		{ key = "SHOP", label = "SHOP", col = UITheme.Colors.Pink },
	}
	for _, it in sbItems do
		local b = UITheme.MakeButton(sidebar, it.label, it.col, UITheme.Colors.Gold, UDim2.fromOffset(74, 36))
		b.ZIndex = 23
		local dot = UITheme.AddRedDot(b)
		dot.Visible = (it.key == "MORE" or it.key == "PETS")
		sidebarDots[it.key] = dot
		b.Activated:Connect(function() callbacks.onSidebar(it.key) end)
	end

	-- === MATCH EXP BAR (Directly above Bottom Hero Cards, 100% clear of TopBar) ===
	local matchExpBg = Instance.new("Frame")
	matchExpBg.Size = UDim2.fromOffset(520, 14)
	matchExpBg.Position = UDim2.new(0.5, -260, 1, -108)
	matchExpBg.ZIndex = 25
	UITheme.StylePanel(matchExpBg, UITheme.Colors.PanelDeep, UITheme.Colors.Cyan, 1.5, 4)
	matchExpBg.Parent = hud

	local matchExpFill = Instance.new("Frame")
	matchExpFill.Size = UDim2.fromScale(0, 1)
	matchExpFill.BackgroundColor3 = UITheme.Colors.Cyan
	matchExpFill.BorderSizePixel = 0
	matchExpFill.ZIndex = 26
	matchExpFill.Parent = matchExpBg

	local matchLvTag = UITheme.MakeLabel(matchExpBg, "RUN LV 1", UITheme.FontPixel, UITheme.Colors.White, UDim2.fromOffset(110, 14), UDim2.new(0.5, -55, 0, 0))
	matchLvTag.ZIndex = 27

	local function updateResponsiveScale()
		local vs = rootGui.AbsoluteSize
		if vs.X <= 0 or vs.Y <= 0 then return end
		local s = math.clamp(math.min(vs.X / 1120, vs.Y / 640), 0.54, 1.15)
		hudScale.Scale = s
		hud.Size = UDim2.fromScale(1 / s, 1 / s)

		local topInsetVec = GuiService:GetGuiInset()
		local insetVirtualY = math.ceil(topInsetVec.Y / s) + 6
		topLeft.Position = UDim2.fromOffset(8, insetVirtualY)
		sidebar.Position = UDim2.fromOffset(8, insetVirtualY + 58)
		local centerLeftPx = (vs.X * 0.5) - (195 * s)
		topCenter.Position = UDim2.new(0.5, 0, 0, (centerLeftPx < 285) and insetVirtualY or 8)
	end
	rootGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateResponsiveScale)
	task.defer(updateResponsiveScale)

	-- === BOTTOM BAR: [FRIENDS +0%], 5 Hero Cards, [DASH], [SUMMON] ===
	local bottomBar = Instance.new("Frame")
	bottomBar.BackgroundTransparency = 1
	bottomBar.Size = UDim2.new(1, -16, 0, 92)
	bottomBar.Position = UDim2.new(0, 8, 1, -98)
	bottomBar.ZIndex = 22
	bottomBar.Parent = hud

	local friendsBtn = UITheme.MakeButton(bottomBar, "FRIENDS\n+0%", UITheme.Colors.PanelCard, UITheme.Colors.Cyan, UDim2.fromOffset(88, 62), UDim2.new(0, 0, 1, -66))
	friendsBtn.ZIndex = 23
	friendsBtn.Activated:Connect(function() callbacks.onFriendsClick() end)

	-- 5 Hero Cards Container
	local cardsRow = Instance.new("Frame")
	cardsRow.BackgroundTransparency = 1
	cardsRow.Size = UDim2.fromOffset(520, 88)
	cardsRow.Position = UDim2.new(0.5, -260, 1, -88)
	cardsRow.ZIndex = 23
	cardsRow.Parent = bottomBar

	local clRow = Instance.new("UIListLayout")
	clRow.FillDirection = Enum.FillDirection.Horizontal
	clRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	clRow.Padding = UDim.new(0, 6)
	clRow.Parent = cardsRow

	local heroCardRefs: {any} = {}
	for i = 1, 5 do
		local card = Instance.new("TextButton")
		card.Size = UDim2.fromOffset(96, 86)
		card.Text = ""
		card.ZIndex = 24
		UITheme.StylePanel(card, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
		card.Parent = cardsRow

		local stars = UITheme.MakeLabel(card, "★★★", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -8, 0, 14), UDim2.fromOffset(4, 2))
		stars.ZIndex = 25

		local spr = Instance.new("ImageLabel")
		spr.BackgroundTransparency = 1
		spr.Size = UDim2.fromOffset(42, 42)
		spr.Position = UDim2.new(0.5, -21, 0, 16)
		spr.ResampleMode = Enum.ResamplerMode.Pixelated
		spr.ZIndex = 25
		spr.Parent = card

		local lvL = UITheme.MakeLabel(card, "LV 1", UITheme.FontPixel, UITheme.Colors.White, UDim2.fromOffset(46, 16), UDim2.fromOffset(3, 18))
		lvL.TextXAlignment = Enum.TextXAlignment.Left
		lvL.ZIndex = 26

		local hpBg = Instance.new("Frame")
		hpBg.Size = UDim2.new(1, -10, 0, 8)
		hpBg.Position = UDim2.fromOffset(5, 62)
		hpBg.BackgroundColor3 = UITheme.Colors.PanelDeep
		hpBg.BorderSizePixel = 0
		hpBg.ZIndex = 25
		hpBg.Parent = card
		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = UITheme.Colors.Green
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 26
		hpFill.Parent = hpBg

		local ultBg = Instance.new("Frame")
		ultBg.Size = UDim2.new(1, -10, 0, 8)
		ultBg.Position = UDim2.fromOffset(5, 73)
		ultBg.BackgroundColor3 = UITheme.Colors.PanelDeep
		ultBg.BorderSizePixel = 0
		ultBg.ZIndex = 25
		ultBg.Parent = card
		local ultFill = Instance.new("Frame")
		ultFill.Size = UDim2.fromScale(0, 1)
		ultFill.BackgroundColor3 = UITheme.Colors.Cyan
		ultFill.BorderSizePixel = 0
		ultFill.ZIndex = 26
		ultFill.Parent = ultBg

		card.Activated:Connect(function()
			callbacks.onHeroCardTap(i)
		end)

		table.insert(heroCardRefs, {
			card = card,
			stars = stars,
			sprite = spr,
			lv = lvL,
			hpFill = hpFill,
			ultFill = ultFill,
		})
	end

	-- Touch-friendly [DASH] Button + Large Glowing [SUMMON] Button
	local dashBtn = UITheme.MakeButton(bottomBar, "DASH", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(78, 62), UDim2.new(1, -214, 1, -66))
	dashBtn.Name = "DashButton"
	dashBtn.ZIndex = 24

	local summonBtn = UITheme.MakeButton(bottomBar, "SUMMON", UITheme.Colors.Pink, UITheme.Colors.Gold, UDim2.fromOffset(126, 74), UDim2.new(1, -126, 1, -76))
	summonBtn.ZIndex = 24
	local summonDot = UITheme.AddRedDot(summonBtn)
	summonBtn.Activated:Connect(function() callbacks.onSummonClick() end)

	-- === VIRTUAL THUMBSTICK (for Mobile / Manual Mode) ===
	local stickBase = Instance.new("Frame")
	stickBase.Size = UDim2.fromOffset(94, 94)
	stickBase.Position = UDim2.new(0, 96, 1, -196)
	stickBase.ZIndex = 24
	stickBase.Visible = false
	UITheme.StylePanel(stickBase, UITheme.Colors.PanelDark, UITheme.Colors.Cyan, 2, 47)
	stickBase.BackgroundTransparency = 0.35
	stickBase.Parent = hud

	local stickKnob = Instance.new("Frame")
	stickKnob.Size = UDim2.fromOffset(38, 38)
	stickKnob.Position = UDim2.fromScale(0.5, 0.5)
	stickKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	stickKnob.ZIndex = 25
	UITheme.StylePanel(stickKnob, UITheme.Colors.Cyan, UITheme.Colors.White, 2, 19)
	stickKnob.Parent = stickBase

	local draggingStick = false
	stickBase.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			draggingStick = true
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if draggingStick and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
			local center = stickBase.AbsolutePosition + stickBase.AbsoluteSize * 0.5
			local delta = Vector2.new(inp.Position.X, inp.Position.Y) - center
			local maxR = 36
			if delta.Magnitude > maxR then delta = delta.Unit * maxR end
			stickKnob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
			if touchStickBinding then
				touchStickBinding:Fire(Vector2.new(delta.X / maxR, -delta.Y / maxR))
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if draggingStick and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1) then
			draggingStick = false
			stickKnob.Position = UDim2.fromScale(0.5, 0.5)
			if touchStickBinding then
				touchStickBinding:Fire(Vector2.zero)
			end
		end
	end)

	-- === ULTIMATE CUT-IN BANNER ===
	local cutIn = Instance.new("Frame")
	cutIn.Size = UDim2.new(1, 0, 0, 74)
	cutIn.Position = UDim2.new(-1, 0, 0.22, 0)
	cutIn.ZIndex = 35
	cutIn.Visible = false
	UITheme.StylePanel(cutIn, UITheme.Colors.PanelDeep, UITheme.Colors.Gold, 3, 2)
	cutIn.Parent = hud

	local cutPortrait = Instance.new("ImageLabel")
	cutPortrait.BackgroundTransparency = 1
	cutPortrait.Size = UDim2.fromOffset(64, 64)
	cutPortrait.Position = UDim2.fromOffset(40, 5)
	cutPortrait.ResampleMode = Enum.ResamplerMode.Pixelated
	cutPortrait.ZIndex = 36
	cutPortrait.Parent = cutIn

	local cutTitle = UITheme.MakeLabel(cutIn, "BANKAI STORM!", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -140, 1, -10), UDim2.fromOffset(120, 5))
	cutTitle.TextXAlignment = Enum.TextXAlignment.Left
	cutTitle.ZIndex = 36

	-- === LEVEL-UP CARD PICKER OVERLAY ===
	local upgOverlay = Instance.new("Frame")
	upgOverlay.Size = UDim2.fromScale(1, 1)
	upgOverlay.BackgroundColor3 = Color3.fromHex("#090414")
	upgOverlay.BackgroundTransparency = 0.42
	upgOverlay.Visible = false
	upgOverlay.ZIndex = 50
	upgOverlay.Active = true
	upgOverlay.Parent = hud

	local upgTitle = UITheme.MakeLabel(upgOverlay, "LEVEL UP! CHOOSE AN UPGRADE", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, 0, 0, 38), UDim2.new(0, 0, 0.14, 0))
	upgTitle.ZIndex = 51

	local cardsContainer = Instance.new("Frame")
	cardsContainer.BackgroundTransparency = 1
	cardsContainer.Size = UDim2.fromOffset(660, 270)
	cardsContainer.Position = UDim2.fromScale(0.5, 0.54)
	cardsContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	cardsContainer.ZIndex = 51
	cardsContainer.Parent = upgOverlay

	local ucl = Instance.new("UIListLayout")
	ucl.FillDirection = Enum.FillDirection.Horizontal
	ucl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ucl.Padding = UDim.new(0, 14)
	ucl.Parent = cardsContainer

	-- === TOAST NOTIFICATION ===
	local toastLbl = Instance.new("TextLabel")
	toastLbl.Size = UDim2.fromOffset(420, 34)
	toastLbl.Position = UDim2.new(0.5, -210, 0, 96)
	toastLbl.Font = UITheme.FontPixel
	toastLbl.TextScaled = true
	toastLbl.TextColor3 = UITheme.Colors.White
	toastLbl.Visible = false
	toastLbl.ZIndex = 60
	UITheme.StylePanel(toastLbl, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 6)
	toastLbl.Parent = rootGui

	local api = {}
	api.dashButton = dashBtn

	function api.ShowToast(msg: string, color: Color3?)
		toastLbl.Text = msg
		toastLbl.TextColor3 = color or UITheme.Colors.Gold
		toastLbl.Visible = true
		task.delay(2.5, function()
			if toastLbl.Text == msg then
				toastLbl.Visible = false
			end
		end)
	end

	function api.PlayCutIn(title: string, heroId: string?, _isBoss: boolean, accent: Color3)
		cutTitle.Text = title
		cutTitle.TextColor3 = accent
		local st = cutIn:FindFirstChildOfClass("UIStroke")
		if st then st.Color = accent end
		if heroId then
			PixelArtEngine.ApplyToImageLabel(cutPortrait, PixelArtEngine.GetHeroSheet(heroId, true), 0)
			cutPortrait.Visible = true
		else
			cutPortrait.Visible = false
		end
		cutIn.Position = UDim2.new(-1, 0, 0.22, 0)
		cutIn.Visible = true
		local tIn = TweenService:Create(cutIn, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0.22, 0) })
		tIn:Play()
		task.delay(1.1, function()
			local tOut = TweenService:Create(cutIn, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1, 0, 0.22, 0) })
			tOut:Play()
			tOut.Completed:Once(function() cutIn.Visible = false end)
		end)
	end

	function api.ShowUpgradeChoices(cards: {UpgradeSystem.UpgradeCard}, isChest: boolean?, isAutoMode: boolean)
		upgTitle.Text = isChest and "TREASURE CHEST UPGRADE!" or "LEVEL UP! CHOOSE AN UPGRADE"
		for _, ch in cardsContainer:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, c in cards do
			local cardBtn = Instance.new("TextButton")
			cardBtn.Size = UDim2.fromOffset(205, 250)
			cardBtn.Text = ""
			cardBtn.ZIndex = 52
			UITheme.StylePanel(cardBtn, UITheme.Colors.PanelCard, c.accentColor, 3, 6)
			cardBtn.Parent = cardsContainer

			if c.heroId then
				local spr = Instance.new("ImageLabel")
				spr.BackgroundTransparency = 1
				spr.Size = UDim2.fromOffset(64, 64)
				spr.Position = UDim2.new(0.5, -32, 0, 14)
				PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(c.heroId, c.kind == "Awaken"), 0)
				spr.ZIndex = 53
				spr.Parent = cardBtn
			end

			local sub = UITheme.MakeLabel(cardBtn, c.subtitle, UITheme.FontPixel, c.accentColor, UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 86))
			sub.TextWrapped = true
			sub.ZIndex = 53

			local ttl = UITheme.MakeLabel(cardBtn, c.title, UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -12, 0, 34), UDim2.fromOffset(6, 116))
			ttl.TextWrapped = true
			ttl.ZIndex = 53

			local dsc = UITheme.MakeLabel(cardBtn, c.desc, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -16, 0, 76), UDim2.fromOffset(8, 156))
			dsc.TextWrapped = true
			dsc.ZIndex = 53

			cardBtn.Activated:Connect(function()
				upgOverlay.Visible = false
				callbacks.onPickUpgrade(c)
			end)
		end
		upgOverlay.Visible = true

		-- In AUTO mode, automatically pick best card after 1.6s so AFK farming never stalls
		if isAutoMode then
			task.delay(1.6, function()
				if upgOverlay.Visible then
					local best = UpgradeSystem.PickBestAutoCard(cards)
					upgOverlay.Visible = false
					if best then callbacks.onPickUpgrade(best) end
				end
			end)
		end
	end

	function api.UpdateServerPlayers(list: {any})
		local lines = { "SERVER SQUADS (" .. tostring(#list) .. "):" }
		for i = 1, math.min(5, #list) do
			local p = list[i]
			table.insert(lines, string.format("%s%s (LV %d) — PWR %s", p.vip and "[VIP] " or "", p.name, p.level, UITheme.FormatNumber(p.power)))
		end
		playersText.Text = table.concat(lines, "\n")
	end

	function api.Refresh(snapshot: any, engine: any)
		if not snapshot or not snapshot.profile then return end
		local prof = snapshot.profile
		lvNum.Text = "LV " .. tostring(prof.playerLevel or 1)
		pXpTxt.Text = string.format("XP %d/%d", prof.playerXP or 0, prof.playerXPMax or 100)
		pXpFill.Size = UDim2.fromScale(math.clamp((prof.playerXP or 0) / math.max(1, prof.playerXPMax or 100), 0, 1), 1)

		local hasVip = prof.gamepasses and prof.gamepasses.vip
		vipTag.BackgroundColor3 = hasVip and UITheme.Colors.Gold or UITheme.Colors.PanelCard
		vipTag.TextColor3 = hasVip and UITheme.Colors.PanelDeep or UITheme.Colors.Gold

		paidLbl.Text = UITheme.FormatNumber(prof.paidGems or 0)
		freeLbl.Text = UITheme.FormatNumber(prof.freeGems or 0)
		friendsBtn.Text = string.format("FRIENDS\n+%d%%", snapshot.friendBoostPct or 0)

		-- Red notification dots
		sidebarDots.PETS.Visible = (prof.petEggs or 0) > 0
		summonDot.Visible = (os.time() - (prof.lastFreeSummon or 0) >= 86400) or ((prof.freeGems or 0) >= 540)

		-- Match HUD
		local stage = StageConfig.ById[engine.stageId] or StageConfig.Stages[1]
		local mode = StageConfig.ModeById[engine.modeId] or StageConfig.Modes[2]
		local mins = math.floor(engine.survivalTime / 60)
		local secs = math.floor(engine.survivalTime % 60)
		stageWaveLbl.Text = string.format("%s (%s) • W%d • %02d:%02d", string.upper(stage.name), mode.name, engine.wave, mins, secs)

		local wavesToBoss = mode.bossEveryWaves - (engine.wave % mode.bossEveryWaves)
		if engine.wave % mode.bossEveryWaves == 0 then wavesToBoss = 0 end
		local bossSec = (wavesToBoss == 0) and 0 or math.max(0, math.ceil((wavesToBoss * mode.waveDuration) - engine.waveTimer))
		subInfoLbl.Text = string.format("BEST W:%d  |  %s  |  PWR %s", prof.bestInfiniteWave or 1, bossSec == 0 and "BOSS ACTIVE!" or string.format("BOSS %02d:%02d", math.floor(bossSec / 60), bossSec % 60), UITheme.FormatNumber(snapshot.teamPower or 0))

		matchLvTag.Text = "RUN LV " .. tostring(engine.matchLevel)
		matchExpFill.Size = UDim2.fromScale(math.clamp(engine.matchEXP / math.max(1, engine.matchEXPMax), 0, 1), 1)

		-- Show Virtual Thumbstick when Manual + Touch/Small viewport
		stickBase.Visible = (not engine.autoMode) and (UserInputService.PreferredInput == Enum.PreferredInput.Touch or rootGui.AbsoluteSize.X <= 960)

		-- Dash Cooldown visual
		if engine.dashCooldown > 0 then
			dashBtn.Text = string.format("%.1fs", engine.dashCooldown)
			dashBtn.BackgroundColor3 = UITheme.Colors.PanelDeep
		else
			dashBtn.Text = "DASH"
			dashBtn.BackgroundColor3 = UITheme.Colors.Cyan
		end

		-- 5 Squad Hero Cards
		for i = 1, 5 do
			local ref = heroCardRefs[i]
			local u = engine.heroes[i]
			local hId = prof.equippedSquad[i]
			local hDef = HeroConfig.ById[hId]
			local hData = prof.heroes[hId]
			if hDef and hData and u then
				local rCol = HeroConfig.RarityColors[hDef.rarity] or UITheme.Colors.Gold
				local starsCount = HeroConfig.RarityStars[hDef.rarity] or 3
				ref.stars.Text = string.rep("★", starsCount)
				ref.stars.TextColor3 = rCol
				ref.lv.Text = "LV " .. tostring(hData.level)
				PixelArtEngine.ApplyToImageLabel(ref.sprite, PixelArtEngine.GetHeroSheet(hId, hData.awakened), 0)
				ref.hpFill.Size = UDim2.fromScale(math.clamp(u.hp / math.max(1, u.maxHP), 0, 1), 1)
				ref.ultFill.Size = UDim2.fromScale(math.clamp(u.energy / 100, 0, 1), 1)
				ref.ultFill.BackgroundColor3 = (u.energy >= 100) and UITheme.Colors.Gold or UITheme.Colors.Cyan
				local st = ref.card:FindFirstChildOfClass("UIStroke")
				if st then st.Color = (u.energy >= 100) and UITheme.Colors.Gold or rCol end
			end
		end

		-- Stats DPS Drawer
		if statsDrawer.Visible and engine.lastDPSReport then
			local rep = engine.lastDPSReport
			local lines = { string.format("TOTAL SQUAD DPS: %s/s  |  KILLS: %d", UITheme.FormatNumber(rep.total), engine.kills) }
			for i = 1, 5 do
				local hId = prof.equippedSquad[i]
				local hDef = HeroConfig.ById[hId]
				table.insert(lines, string.format("%d. %s: %s/s", i, hDef and hDef.name or hId, UITheme.FormatNumber(rep.perSlot[i] or 0)))
			end
			statsText.Text = table.concat(lines, "\n")
		end
	end

	return api
end

return HUDController
