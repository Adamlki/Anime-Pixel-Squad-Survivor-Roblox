--!strict
-- SummonModal.luau
-- Standard & All Fighters Tabs, Featured Mythic Showcase, Pity, Daily Timer, Skip/Auto, & Odds Table

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)
local UITheme = require(script.Parent.Parent.UITheme)

local SummonModal = {}

function SummonModal.new(parent: Instance, actions: {
	summonPull: (pullType: string) -> any,
	setSetting: (key: string, val: boolean) -> (),
})
	local shell, body = UITheme.CreateModalShell(parent, "SUMMON • ANIME HERO PORTAL", function() end)

	local currentProfile: any = nil
	local paidRestricted = false
	local autoRunning = false

	-- Top Tabs: Standard | All Fighters
	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Size = UDim2.new(1, 0, 0, 34)
	tabBar.ZIndex = 43
	tabBar.Parent = body

	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 8)
	tl.Parent = tabBar

	local stdTabBtn = UITheme.MakeButton(tabBar, "STANDARD BANNER", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.fromOffset(170, 32))
	stdTabBtn.ZIndex = 44
	local allTabBtn = UITheme.MakeButton(tabBar, "ALL FIGHTERS & ODDS", UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(180, 32))
	allTabBtn.ZIndex = 44

	local stdPage = Instance.new("Frame")
	stdPage.BackgroundTransparency = 1
	stdPage.Size = UDim2.new(1, 0, 1, -40)
	stdPage.Position = UDim2.fromOffset(0, 38)
	stdPage.ZIndex = 43
	stdPage.Parent = body

	local allPage = Instance.new("Frame")
	allPage.BackgroundTransparency = 1
	allPage.Size = UDim2.new(1, 0, 1, -40)
	allPage.Position = UDim2.fromOffset(0, 38)
	allPage.Visible = false
	allPage.ZIndex = 43
	allPage.Parent = body

	stdTabBtn.Activated:Connect(function()
		stdPage.Visible = true
		allPage.Visible = false
	end)
	allTabBtn.Activated:Connect(function()
		stdPage.Visible = false
		allPage.Visible = true
	end)

	-- FEATURED BANNER TOP PANEL
	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 146)
	banner.ZIndex = 44
	UITheme.StylePanel(banner, UITheme.Colors.PanelCard, UITheme.Colors.Pink, 2.5, 6)
	banner.Parent = stdPage

	local featSprite = Instance.new("ImageLabel")
	featSprite.BackgroundTransparency = 1
	featSprite.Size = UDim2.fromOffset(104, 104)
	featSprite.Position = UDim2.fromOffset(14, 18)
	PixelArtEngine.ApplyToImageLabel(featSprite, PixelArtEngine.GetHeroSheet("cursed_sorcerer", true), 0)
	featSprite.ZIndex = 45
	featSprite.Parent = banner

	local featTitle = UITheme.MakeLabel(banner, "FEATURED MYTHIC: CURSED SORCERER", UITheme.FontPixel, UITheme.Colors.Pink, UDim2.new(1, -140, 0, 30), UDim2.fromOffset(128, 10))
	featTitle.TextXAlignment = Enum.TextXAlignment.Left
	featTitle.ZIndex = 45

	local featSub = UITheme.MakeLabel(banner, "Awakened Skill: INFINITE COLLAPSE • Banner Reset: 23:45:12", UITheme.FontBody, UITheme.Colors.Gold, UDim2.new(1, -140, 0, 24), UDim2.fromOffset(128, 40))
	featSub.TextXAlignment = Enum.TextXAlignment.Left
	featSub.ZIndex = 45

	local pityLbl = UITheme.MakeLabel(banner, "GUARANTEED MYTHIC PITY: 0 / 80", UITheme.FontPixel, UITheme.Colors.Cyan, UDim2.new(1, -140, 0, 24), UDim2.fromOffset(128, 68))
	pityLbl.TextXAlignment = Enum.TextXAlignment.Left
	pityLbl.ZIndex = 45

	local oddsLine = UITheme.MakeLabel(banner, "Odds: Rare 64.0% | Epic 26.0% | Legendary 8.5% | Mythic 1.5%", UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -140, 0, 22), UDim2.fromOffset(128, 98))
	oddsLine.TextXAlignment = Enum.TextXAlignment.Left
	oddsLine.ZIndex = 45

	-- TOGGLES + RESULTS AREA
	local toggleRow = Instance.new("Frame")
	toggleRow.BackgroundTransparency = 1
	toggleRow.Size = UDim2.new(1, 0, 0, 34)
	toggleRow.Position = UDim2.fromOffset(0, 152)
	toggleRow.ZIndex = 44
	toggleRow.Parent = stdPage

	local skipBtn = UITheme.MakeButton(toggleRow, "SKIP ANIM: OFF", UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(165, 30), UDim2.fromOffset(0, 2))
	skipBtn.ZIndex = 45
	local autoBtn = UITheme.MakeButton(toggleRow, "AUTO SUMMON: OFF", UITheme.Colors.PanelCard, UITheme.Colors.Cyan, UDim2.fromOffset(180, 30), UDim2.fromOffset(175, 2))
	autoBtn.ZIndex = 45
	local dailyTimerLbl = UITheme.MakeLabel(toggleRow, "FREE DAILY: READY!", UITheme.FontPixel, UITheme.Colors.Green, UDim2.new(1, -370, 0, 28), UDim2.fromOffset(365, 3))
	dailyTimerLbl.TextXAlignment = Enum.TextXAlignment.Right
	dailyTimerLbl.ZIndex = 45

	local resultsFrame = Instance.new("ScrollingFrame")
	resultsFrame.Size = UDim2.new(1, 0, 1, -252)
	resultsFrame.Position = UDim2.fromOffset(0, 190)
	resultsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	resultsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	resultsFrame.ScrollBarThickness = 6
	resultsFrame.ZIndex = 44
	UITheme.StylePanel(resultsFrame, UITheme.Colors.PanelDeep, UITheme.Colors.Gold, 2, 6)
	resultsFrame.Parent = stdPage

	local resGrid = Instance.new("UIGridLayout")
	resGrid.CellSize = UDim2.fromOffset(118, 76)
	resGrid.CellPadding = UDim2.fromOffset(6, 6)
	resGrid.Parent = resultsFrame

	-- BOTTOM PULL BUTTONS
	local pullRow = Instance.new("Frame")
	pullRow.BackgroundTransparency = 1
	pullRow.Size = UDim2.new(1, 0, 0, 50)
	pullRow.Position = UDim2.new(0, 0, 1, -52)
	pullRow.ZIndex = 44
	pullRow.Parent = stdPage

	local pl = Instance.new("UIListLayout")
	pl.FillDirection = Enum.FillDirection.Horizontal
	pl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pl.Padding = UDim.new(0, 8)
	pl.Parent = pullRow

	local freeDailyBtn = UITheme.MakeButton(pullRow, "FREE DAILY", UITheme.Colors.Green, UITheme.Colors.White, UDim2.fromOffset(132, 46))
	freeDailyBtn.ZIndex = 45
	local pull1Btn = UITheme.MakeButton(pullRow, "1x (60 BLUE)", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(132, 46))
	pull1Btn.ZIndex = 45
	local pull10Btn = UITheme.MakeButton(pullRow, "10x (540 BLUE)", UITheme.Colors.Cyan, UITheme.Colors.Gold, UDim2.fromOffset(148, 46))
	pull10Btn.ZIndex = 45
	local pull50Btn = UITheme.MakeButton(pullRow, "50x (2500 BLUE)", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.fromOffset(156, 46))
	pull50Btn.ZIndex = 45
	local paid10Btn = UITheme.MakeButton(pullRow, "10x (150 PINK)", UITheme.Colors.Pink, UITheme.Colors.Gold, UDim2.fromOffset(152, 46))
	paid10Btn.ZIndex = 45

	-- ALL FIGHTERS + TRANSPARENT ODDS TABLE
	local oddsPanel = Instance.new("Frame")
	oddsPanel.Size = UDim2.new(1, 0, 0, 62)
	oddsPanel.ZIndex = 44
	UITheme.StylePanel(oddsPanel, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	oddsPanel.Parent = allPage

	local oddsText = UITheme.MakeLabel(oddsPanel, "DROP RATES (SUM = 100%):  Rare 64.0%  |  Epic 26.0%  |  Legendary 8.5%  |  Mythic 1.5%\nPaid 10x Boosted Rates:  Rare 55.0%  |  Epic 30.0%  |  Legendary 12.0%  |  Mythic 3.0%  |  Pity @ 80 pulls", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4))
	oddsText.TextWrapped = true
	oddsText.ZIndex = 45

	local allScroll = Instance.new("ScrollingFrame")
	allScroll.Size = UDim2.new(1, 0, 1, -70)
	allScroll.Position = UDim2.fromOffset(0, 68)
	allScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	allScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	allScroll.ScrollBarThickness = 6
	allScroll.BackgroundTransparency = 1
	allScroll.ZIndex = 44
	allScroll.Parent = allPage

	local allGrid = Instance.new("UIGridLayout")
	allGrid.CellSize = UDim2.fromOffset(164, 84)
	allGrid.CellPadding = UDim2.fromOffset(8, 8)
	allGrid.Parent = allScroll

	for _, h in HeroConfig.Heroes do
		local c = Instance.new("Frame")
		c.ZIndex = 45
		UITheme.StylePanel(c, UITheme.Colors.PanelCard, HeroConfig.RarityColors[h.rarity] or UITheme.Colors.Gold, 2, 6)
		c.Parent = allScroll

		local spr = Instance.new("ImageLabel")
		spr.BackgroundTransparency = 1
		spr.Size = UDim2.fromOffset(46, 46)
		spr.Position = UDim2.fromOffset(6, 18)
		PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(h.id, false), 0)
		spr.ZIndex = 46
		spr.Parent = c

		local nl = UITheme.MakeLabel(c, h.name, UITheme.FontPixel, HeroConfig.RarityColors[h.rarity], UDim2.new(1, -58, 0, 24), UDim2.fromOffset(56, 8))
		nl.TextXAlignment = Enum.TextXAlignment.Left
		nl.ZIndex = 46
		local rl = UITheme.MakeLabel(c, h.rarity .. " • " .. h.role, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -58, 0, 32), UDim2.fromOffset(56, 36))
		rl.TextXAlignment = Enum.TextXAlignment.Left
		rl.TextWrapped = true
		rl.ZIndex = 46
	end

	local function showResults(results: {any})
		for _, ch in resultsFrame:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local skip = currentProfile and currentProfile.settings and currentProfile.settings.skipSummonAnim
		for idx, r in results do
			local card = Instance.new("Frame")
			card.ZIndex = 45
			UITheme.StylePanel(card, UITheme.Colors.PanelCard, HeroConfig.RarityColors[r.rarity] or UITheme.Colors.Cyan, 2, 4)
			card.Parent = resultsFrame

			local spr = Instance.new("ImageLabel")
			spr.BackgroundTransparency = 1
			spr.Size = UDim2.fromOffset(40, 40)
			spr.Position = UDim2.fromOffset(4, 16)
			PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(r.heroId, false), 0)
			spr.ZIndex = 46
			spr.Parent = card

			local nl = UITheme.MakeLabel(card, (r.isNew and "NEW! " or "") .. r.name, UITheme.FontPixel, HeroConfig.RarityColors[r.rarity], UDim2.new(1, -48, 1, -8), UDim2.fromOffset(46, 4))
			nl.TextWrapped = true
			nl.ZIndex = 46

			if not skip and idx <= 10 then
				task.wait(0.05)
			end
		end
	end

	local function runPull(kind: string)
		local res = actions.summonPull(kind)
		if res and res.ok and res.results then
			showResults(res.results)
		end
	end

	freeDailyBtn.Activated:Connect(function() runPull("FreeDaily") end)
	pull1Btn.Activated:Connect(function() runPull("Free1") end)
	pull10Btn.Activated:Connect(function() runPull("Free10") end)
	pull50Btn.Activated:Connect(function() runPull("Free50") end)
	paid10Btn.Activated:Connect(function() runPull("Paid10") end)

	skipBtn.Activated:Connect(function()
		local cur = currentProfile and currentProfile.settings and currentProfile.settings.skipSummonAnim
		actions.setSetting("skipSummonAnim", not cur)
	end)

	autoBtn.Activated:Connect(function()
		autoRunning = not autoRunning
		autoBtn.Text = autoRunning and "AUTO SUMMON: ON" or "AUTO SUMMON: OFF"
		autoBtn.BackgroundColor3 = autoRunning and UITheme.Colors.Green or UITheme.Colors.PanelCard
		if autoRunning then
			task.spawn(function()
				while autoRunning and shell.Visible do
					if currentProfile and (currentProfile.freeGems or 0) >= ShopConfig.SummonCosts.Free10 then
						runPull("Free10")
						task.wait(0.6)
					elseif currentProfile and (currentProfile.freeGems or 0) >= ShopConfig.SummonCosts.Free1 then
						runPull("Free1")
						task.wait(0.5)
					else
						autoRunning = false
						autoBtn.Text = "AUTO SUMMON: OFF"
						autoBtn.BackgroundColor3 = UITheme.Colors.PanelCard
						break
					end
				end
			end)
		end
	end)

	local function refresh()
		if not currentProfile then return end
		pityLbl.Text = string.format("GUARANTEED MYTHIC PITY: %d / %d", currentProfile.pityCounter or 0, ShopConfig.SummonCosts.PityMax)
		local skip = currentProfile.settings and currentProfile.settings.skipSummonAnim
		skipBtn.Text = skip and "SKIP ANIM: ON" or "SKIP ANIM: OFF"
		skipBtn.BackgroundColor3 = skip and UITheme.Colors.Green or UITheme.Colors.PanelCard

		local diff = os.time() - (currentProfile.lastFreeSummon or 0)
		if diff >= 86400 then
			dailyTimerLbl.Text = "FREE DAILY: READY!"
			dailyTimerLbl.TextColor3 = UITheme.Colors.Green
			freeDailyBtn.BackgroundColor3 = UITheme.Colors.Green
		else
			local rem = 86400 - diff
			local h = math.floor(rem / 3600)
			local m = math.floor((rem % 3600) / 60)
			dailyTimerLbl.Text = string.format("FREE DAILY IN %02dh %02dm", h, m)
			dailyTimerLbl.TextColor3 = UITheme.Colors.Muted
			freeDailyBtn.BackgroundColor3 = UITheme.Colors.PanelDeep
		end

		paid10Btn.Visible = not paidRestricted
	end

	local api = {}
	function api.Show(profile: any, isPaidRestricted: boolean)
		currentProfile = profile
		paidRestricted = isPaidRestricted
		refresh()
		shell.Visible = true
	end
	function api.Update(profile: any, isPaidRestricted: boolean)
		currentProfile = profile
		paidRestricted = isPaidRestricted
		if shell.Visible then refresh() end
	end
	function api.Hide()
		autoRunning = false
		shell.Visible = false
	end
	function api.IsVisible() return shell.Visible end
	return api
end

return SummonModal
