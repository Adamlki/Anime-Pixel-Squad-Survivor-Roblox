--!strict
-- MoreModal.luau
-- Rewards (5-Day Streak, Quests, Codes), Settings (Music, Audio, VFX, Dmg), Help, Leaderboards, Auction House (Lv 50), Friends

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local UITheme = require(script.Parent.Parent.UITheme)

local MoreModal = {}

function MoreModal.new(parent: Instance, actions: {
	claimDaily: () -> (),
	claimQuest: (id: string) -> (),
	redeemCode: (code: string) -> (),
	setSetting: (key: string, val: boolean) -> (),
	fetchLeaderboards: (kind: string) -> any,
})
	local shell, body = UITheme.CreateModalShell(parent, "MORE • REWARDS, SETTINGS & RANKINGS", function() end)

	local activeTab = "Rewards"
	local currentProfile: any = nil
	local currentFriendBoost = 0

	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Size = UDim2.new(1, 0, 0, 34)
	tabBar.ZIndex = 43
	tabBar.Parent = body

	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 5)
	tl.Parent = tabBar

	local pages: {[string]: Frame} = {}
	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.new(1, 0, 1, -40)
	content.Position = UDim2.fromOffset(0, 38)
	content.ZIndex = 43
	content.Parent = body

	for _, tName in { "Rewards", "Settings", "Help", "Leaderboards", "Auction", "Friends" } do
		local b = UITheme.MakeButton(tabBar, string.upper(tName), UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(118, 32))
		b.ZIndex = 44
		local p = Instance.new("Frame")
		p.BackgroundTransparency = 1
		p.Size = UDim2.fromScale(1, 1)
		p.Visible = (tName == "Rewards")
		p.ZIndex = 43
		p.Parent = content
		pages[tName] = p
		b.Activated:Connect(function()
			activeTab = tName
			for k, pg in pages do pg.Visible = (k == activeTab) end
		end)
	end

	-- === 1. REWARDS TAB (5-Day Streak, Quests, Promo Codes) ===
	local rewPage = pages.Rewards
	local streakBar = Instance.new("Frame")
	streakBar.Size = UDim2.new(1, 0, 0, 96)
	streakBar.ZIndex = 44
	UITheme.StylePanel(streakBar, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	streakBar.Parent = rewPage

	local streakRow = Instance.new("Frame")
	streakRow.BackgroundTransparency = 1
	streakRow.Size = UDim2.new(1, -155, 1, -12)
	streakRow.Position = UDim2.fromOffset(8, 6)
	streakRow.ZIndex = 45
	streakRow.Parent = streakBar
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.Padding = UDim.new(0, 6)
	sl.Parent = streakRow

	local dayCards: {Frame} = {}
	for _, d in ShopConfig.DailyStreak do
		local dc = Instance.new("Frame")
		dc.Size = UDim2.new(0.19, 0, 1, 0)
		dc.ZIndex = 46
		UITheme.StylePanel(dc, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 4)
		dc.Parent = streakRow
		local l1 = UITheme.MakeLabel(dc, d.label, UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -4, 0, 22), UDim2.fromOffset(2, 4))
		l1.ZIndex = 47
		local l2 = UITheme.MakeLabel(dc, d.text, UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -6, 1, -28), UDim2.fromOffset(3, 26))
		l2.TextWrapped = true
		l2.ZIndex = 47
		table.insert(dayCards, dc)
	end

	local claimDailyBtn = UITheme.MakeButton(streakBar, "CLAIM DAILY", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.fromOffset(135, 64), UDim2.new(1, -143, 0.5, -32))
	claimDailyBtn.ZIndex = 45
	claimDailyBtn.Activated:Connect(function() actions.claimDaily() end)

	-- Promo Codes Bar
	local codeBar = Instance.new("Frame")
	codeBar.Size = UDim2.new(1, 0, 0, 44)
	codeBar.Position = UDim2.fromOffset(0, 102)
	codeBar.ZIndex = 44
	UITheme.StylePanel(codeBar, UITheme.Colors.PanelCard, UITheme.Colors.Cyan, 2, 6)
	codeBar.Parent = rewPage

	local codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.new(1, -160, 0, 32)
	codeBox.Position = UDim2.fromOffset(8, 6)
	codeBox.PlaceholderText = "Enter code: PIXEL2026, SQUAD100, ANIMEVIP"
	codeBox.Text = ""
	codeBox.Font = UITheme.FontBody
	codeBox.TextSize = 15
	codeBox.TextColor3 = UITheme.Colors.White
	codeBox.ZIndex = 45
	UITheme.StylePanel(codeBox, UITheme.Colors.PanelDeep, UITheme.Colors.Gold, 1.5, 4)
	codeBox.Parent = codeBar

	local redeemBtn = UITheme.MakeButton(codeBar, "REDEEM CODE", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(140, 32), UDim2.new(1, -146, 0, 6))
	redeemBtn.ZIndex = 45
	redeemBtn.Activated:Connect(function()
		if codeBox.Text ~= "" then
			actions.redeemCode(codeBox.Text)
			codeBox.Text = ""
		end
	end)

	-- Quests Scroll
	local questScroll = Instance.new("ScrollingFrame")
	questScroll.Size = UDim2.new(1, 0, 1, -154)
	questScroll.Position = UDim2.fromOffset(0, 152)
	questScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	questScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	questScroll.ScrollBarThickness = 6
	questScroll.BackgroundTransparency = 1
	questScroll.ZIndex = 44
	questScroll.Parent = rewPage
	local ql = Instance.new("UIListLayout")
	ql.Padding = UDim.new(0, 6)
	ql.Parent = questScroll

	-- === 2. SETTINGS TAB ===
	local setPage = pages.Settings
	local setLayout = Instance.new("UIListLayout")
	setLayout.Padding = UDim.new(0, 10)
	setLayout.Parent = setPage

	local settingButtons: {[string]: TextButton} = {}
	for _, sDef in {
		{ key = "music", label = "Background Music" },
		{ key = "sfx", label = "Sound Effects (SFX)" },
		{ key = "vfx", label = "Pixel Spell VFX" },
		{ key = "damageNumbers", label = "Floating Damage Numbers" },
	} do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 54)
		row.ZIndex = 44
		UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
		row.Parent = setPage
		local lbl = UITheme.MakeLabel(row, sDef.label, UITheme.FontPixel, UITheme.Colors.White, UDim2.new(0.65, 0, 1, -8), UDim2.fromOffset(14, 4))
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 45
		local btn = UITheme.MakeButton(row, "ON", UITheme.Colors.Green, UITheme.Colors.White, UDim2.fromOffset(110, 38), UDim2.new(1, -124, 0.5, -19))
		btn.ZIndex = 45
		settingButtons[sDef.key] = btn
		btn.Activated:Connect(function()
			local cur = currentProfile and currentProfile.settings and currentProfile.settings[sDef.key]
			actions.setSetting(sDef.key, not cur)
		end)
	end

	-- === 3. HELP TAB ===
	local helpCard = Instance.new("Frame")
	helpCard.Size = UDim2.fromScale(1, 1)
	helpCard.ZIndex = 44
	UITheme.StylePanel(helpCard, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	helpCard.Parent = pages.Help

	local helpTxt = UITheme.MakeLabel(helpCard, "HOW TO PLAY ANIME PIXEL SQUAD SURVIVOR:\n\n• CONTROLS (MANUAL): Move with WASD / Arrow Keys / Thumbstick, press SPACE or [DASH] for dodge i-frames, click Hero Cards (or keys 1-5) for Ultimates.\n• AUTO MODE: Smart AI kites mobs, dodges red Boss telegraphs, gathers EXP gems & fires Ultimates automatically while you browse menus!\n• AWAKENED EVOLUTIONS: Level a Hero's active Skill to LV 5 in a match AND pick their matching Passive (e.g. Orange Reaper + Spirit Blade -> BANKAI STORM!).\n• CODES TO TRY: PIXEL2026 | SQUAD100 | ANIMEVIP", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -24, 1, -24), UDim2.fromOffset(12, 12))
	helpTxt.TextXAlignment = Enum.TextXAlignment.Left
	helpTxt.TextYAlignment = Enum.TextYAlignment.Top
	helpTxt.TextWrapped = true
	helpTxt.ZIndex = 45

	-- === 4. LEADERBOARDS TAB ===
	local lbPage = pages.Leaderboards
	local lbWaveBtn = UITheme.MakeButton(lbPage, "BEST INFINITE WAVE", UITheme.Colors.Cyan, UITheme.Colors.Gold, UDim2.fromOffset(195, 34), UDim2.fromOffset(0, 0))
	lbWaveBtn.ZIndex = 44
	local lbPowBtn = UITheme.MakeButton(lbPage, "TOP SQUAD POWER", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.fromOffset(195, 34), UDim2.fromOffset(205, 0))
	lbPowBtn.ZIndex = 44

	local lbScroll = Instance.new("ScrollingFrame")
	lbScroll.Size = UDim2.new(1, 0, 1, -42)
	lbScroll.Position = UDim2.fromOffset(0, 40)
	lbScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lbScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	lbScroll.ScrollBarThickness = 6
	lbScroll.ZIndex = 44
	UITheme.StylePanel(lbScroll, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	lbScroll.Parent = lbPage
	local lblList = Instance.new("UIListLayout")
	lblList.Padding = UDim.new(0, 6)
	lblList.Parent = lbScroll

	local function loadLB(kind: string)
		for _, ch in lbScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local rows = actions.fetchLeaderboards(kind) or {}
		for rank, r in rows do
			local rf = Instance.new("Frame")
			rf.Size = UDim2.new(1, -10, 0, 38)
			rf.ZIndex = 45
			UITheme.StylePanel(rf, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 1.5, 4)
			rf.Parent = lbScroll
			local txt = UITheme.MakeLabel(rf, string.format("#%d   %s   —   %s", rank, r.name, UITheme.FormatNumber(r.value)), UITheme.FontPixel, rank == 1 and UITheme.Colors.Gold or UITheme.Colors.White, UDim2.new(1, -16, 1, -4), UDim2.fromOffset(8, 2))
			txt.TextXAlignment = Enum.TextXAlignment.Left
			txt.ZIndex = 46
		end
	end
	lbWaveBtn.Activated:Connect(function() loadLB("Wave") end)
	lbPowBtn.Activated:Connect(function() loadLB("Power") end)

	-- === 5. AUCTION HOUSE TAB (Unlocks at Player Lv 50) ===
	local aucCard = Instance.new("Frame")
	aucCard.Size = UDim2.fromScale(1, 1)
	aucCard.ZIndex = 44
	UITheme.StylePanel(aucCard, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	aucCard.Parent = pages.Auction
	local aucLbl = UITheme.MakeLabel(aucCard, "AUCTION HOUSE LOCKED\nReach Player Level 50 to trade Mythic Crests, Shiny Pets & Gear!", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -30, 1, -30), UDim2.fromOffset(15, 15))
	aucLbl.TextWrapped = true
	aucLbl.ZIndex = 45

	-- === 6. FRIENDS TAB ===
	local frCard = Instance.new("Frame")
	frCard.Size = UDim2.fromScale(1, 1)
	frCard.ZIndex = 44
	UITheme.StylePanel(frCard, UITheme.Colors.PanelCard, UITheme.Colors.Cyan, 2, 6)
	frCard.Parent = pages.Friends
	local frLbl = UITheme.MakeLabel(frCard, "FRIENDS SQUAD BOOST: +0%\nPlay in the same server with Roblox Friends to earn +10% Gold & EXP per Friend!", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -30, 1, -30), UDim2.fromOffset(15, 15))
	frLbl.TextWrapped = true
	frLbl.ZIndex = 45

	local function refresh()
		if not currentProfile then return end
		local streak = currentProfile.dailyStreakDay or 0
		for i, dc in dayCards do
			local st = dc:FindFirstChildOfClass("UIStroke")
			if st then st.Color = (i <= streak) and UITheme.Colors.Green or UITheme.Colors.Gold end
		end

		for _, ch in questScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, q in ShopConfig.Quests do
			local prog = (currentProfile.questProgress and currentProfile.questProgress[q.id]) or 0
			local claimed = currentProfile.claimedQuests and currentProfile.claimedQuests[q.id]
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 54)
			row.ZIndex = 45
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
			row.Parent = questScroll

			local qlbl = UITheme.MakeLabel(row, string.format("%s (%d/%d) — %s", q.title, math.min(prog, q.target), q.target, q.desc), UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -155, 1, -8), UDim2.fromOffset(10, 4))
			qlbl.TextXAlignment = Enum.TextXAlignment.Left
			qlbl.ZIndex = 46

			local ready = (prog >= q.target) and not claimed
			local qb = UITheme.MakeButton(row, claimed and "CLAIMED" or (ready and ("CLAIM +" .. tostring(q.rewardAmt)) or "IN PROGRESS"), claimed and UITheme.Colors.PanelDeep or (ready and UITheme.Colors.Green or UITheme.Colors.PanelDark), UITheme.Colors.Gold, UDim2.fromOffset(135, 36), UDim2.new(1, -145, 0.5, -18))
			qb.ZIndex = 46
			if ready then qb.Activated:Connect(function() actions.claimQuest(q.id) end) end
		end

		for k, btn in settingButtons do
			local val = currentProfile.settings and currentProfile.settings[k]
			btn.Text = val and "ON" or "OFF"
			btn.BackgroundColor3 = val and UITheme.Colors.Green or UITheme.Colors.Crimson
		end

		local plv = currentProfile.playerLevel or 1
		if plv >= 50 then
			aucLbl.Text = "AUCTION HOUSE UNLOCKED (LV 50+)\nBrowse global listings for Shiny Pets & Mythic Gear! (Server Marketplace Active)"
		else
			aucLbl.Text = string.format("AUCTION HOUSE LOCKED (PLAYER LV %d / 50)\nKeep clearing waves & leveling up to unlock player trading!", plv)
		end
		frLbl.Text = string.format("ACTIVE FRIENDS BOOST: +%d%%\nInvite Roblox Friends into your server! Each friend grants +10%% Bonus Gold, Ore & Player XP.", currentFriendBoost)
	end

	local api = {}
	function api.Show(profile: any, friendBoostPct: number, initialTab: string?)
		currentProfile = profile
		currentFriendBoost = friendBoostPct
		if initialTab and pages[initialTab] then
			activeTab = initialTab
			for k, pg in pages do pg.Visible = (k == activeTab) end
		end
		refresh()
		loadLB("Wave")
		shell.Visible = true
	end
	function api.Update(profile: any, friendBoostPct: number)
		currentProfile = profile
		currentFriendBoost = friendBoostPct
		if shell.Visible then refresh() end
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return MoreModal
