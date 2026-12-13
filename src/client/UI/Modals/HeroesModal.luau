--!strict
-- HeroesModal.luau
-- 4 Tabs: TEAM, GEAR, UPGRADE, INDEX + Squad Presets, Crest Reroll, 3 Gear Slots, Base/Awakened Preview

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local GearConfig = require(ReplicatedStorage.Shared.Config.GearConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)
local UITheme = require(script.Parent.Parent.UITheme)

local HeroesModal = {}

function HeroesModal.new(parent: Instance, actions: {
	equipSlot: (slot: number, heroId: string) -> (),
	applyPreset: (idx: number, save: boolean) -> (),
	upgradeHero: (heroId: string, useScroll: boolean) -> (),
	awakenHero: (heroId: string) -> (),
	rerollCrest: (heroId: string) -> any,
	equipGear: (heroId: string, gearUid: string) -> (),
	claimMilestone: (count: number) -> (),
})
	local shell, body = UITheme.CreateModalShell(parent, "HEROES • SQUAD & UPGRADES", function() end)

	local activeTab = "TEAM"
	local selectedSlot = 1
	local selectedHeroId = "orange_reaper"
	local previewAwakened = false
	local currentProfile: any = nil

	-- Top Tab Bar
	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Size = UDim2.new(1, 0, 0, 34)
	tabBar.ZIndex = 43
	tabBar.Parent = body

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	local tabBtns: {[string]: TextButton} = {}
	local tabPages: {[string]: Frame} = {}

	local contentArea = Instance.new("Frame")
	contentArea.BackgroundTransparency = 1
	contentArea.Size = UDim2.new(1, 0, 1, -40)
	contentArea.Position = UDim2.fromOffset(0, 38)
	contentArea.ZIndex = 43
	contentArea.Parent = body

	for _, tName in { "TEAM", "GEAR", "UPGRADE", "INDEX" } do
		local b = UITheme.MakeButton(tabBar, tName, UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(120, 32))
		b.ZIndex = 44
		tabBtns[tName] = b

		local p = Instance.new("Frame")
		p.Name = "Page_" .. tName
		p.BackgroundTransparency = 1
		p.Size = UDim2.fromScale(1, 1)
		p.Visible = (tName == "TEAM")
		p.ZIndex = 43
		p.Parent = contentArea
		tabPages[tName] = p

		b.Activated:Connect(function()
			activeTab = tName
			for k, pg in tabPages do pg.Visible = (k == activeTab) end
			for k, tb in tabBtns do
				tb.BackgroundColor3 = (k == activeTab) and UITheme.Colors.Purple or UITheme.Colors.PanelCard
			end
		end)
	end

	-- === LEFT SHARED ROSTER + EQUIPPED 5 SLOTS (Used by TEAM/GEAR/UPGRADE) ===
	-- Actually let's build dedicated clean layouts per tab so there are zero overlapping elements!

	-- TAB 1: TEAM
	local teamPage = tabPages.TEAM
	local squadBar = Instance.new("Frame")
	squadBar.Size = UDim2.new(1, 0, 0, 108)
	squadBar.ZIndex = 44
	UITheme.StylePanel(squadBar, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	squadBar.Parent = teamPage

	local teamPwrLbl = UITheme.MakeLabel(squadBar, "EQUIPPED SQUAD (CLICK SLOT THEN HERO)", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(0.54, 0, 0, 22), UDim2.fromOffset(8, 4))
	teamPwrLbl.TextXAlignment = Enum.TextXAlignment.Left
	teamPwrLbl.ZIndex = 45

	local savePresetMode = false
	local savePresetToggle = UITheme.MakeButton(squadBar, "LOAD", UITheme.Colors.PanelDark, UITheme.Colors.Gold, UDim2.fromOffset(58, 22), UDim2.new(1, -202, 0, 4))
	savePresetToggle.ZIndex = 45
	savePresetToggle.Activated:Connect(function()
		savePresetMode = not savePresetMode
		savePresetToggle.Text = savePresetMode and "SAVE" or "LOAD"
		savePresetToggle.BackgroundColor3 = savePresetMode and UITheme.Colors.Green or UITheme.Colors.PanelDark
	end)

	-- 3 Team Preset Buttons
	for pIdx = 1, 3 do
		local pb = UITheme.MakeButton(squadBar, "P" .. tostring(pIdx), UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(38, 22), UDim2.new(1, -138 + (pIdx - 1) * 44, 0, 4))
		pb.ZIndex = 45
		pb.Activated:Connect(function()
			actions.applyPreset(pIdx, savePresetMode)
			if savePresetMode then
				savePresetMode = false
				savePresetToggle.Text = "LOAD"
				savePresetToggle.BackgroundColor3 = UITheme.Colors.PanelDark
			end
		end)
	end

	local slotsRow = Instance.new("Frame")
	slotsRow.BackgroundTransparency = 1
	slotsRow.Size = UDim2.new(1, -16, 0, 74)
	slotsRow.Position = UDim2.fromOffset(8, 28)
	slotsRow.ZIndex = 45
	slotsRow.Parent = squadBar

	local slotsLayout = Instance.new("UIListLayout")
	slotsLayout.FillDirection = Enum.FillDirection.Horizontal
	slotsLayout.Padding = UDim.new(0, 8)
	slotsLayout.Parent = slotsRow

	local slotCards: {TextButton} = {}
	for i = 1, 5 do
		local sc = Instance.new("TextButton")
		sc.Size = UDim2.new(0.19, 0, 1, 0)
		sc.Text = ""
		sc.ZIndex = 46
		UITheme.StylePanel(sc, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 2, 4)
		sc.Parent = slotsRow

		local spr = Instance.new("ImageLabel")
		spr.Name = "Sprite"
		spr.BackgroundTransparency = 1
		spr.Size = UDim2.fromOffset(44, 44)
		spr.Position = UDim2.fromOffset(4, 14)
		spr.ResampleMode = Enum.ResamplerMode.Pixelated
		spr.ZIndex = 47
		spr.Parent = sc

		local nameL = UITheme.MakeLabel(sc, "Hero", UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -52, 0, 24), UDim2.fromOffset(50, 8))
		nameL.Name = "NameLbl"
		nameL.TextXAlignment = Enum.TextXAlignment.Left
		nameL.ZIndex = 47

		local lvL = UITheme.MakeLabel(sc, "LV 1", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -52, 0, 20), UDim2.fromOffset(50, 36))
		lvL.Name = "LvLbl"
		lvL.TextXAlignment = Enum.TextXAlignment.Left
		lvL.ZIndex = 47

		sc.Activated:Connect(function()
			selectedSlot = i
			if currentProfile and currentProfile.equippedSquad[i] then
				selectedHeroId = currentProfile.equippedSquad[i]
			end
			for idx, b in slotCards do
				local st = b:FindFirstChildOfClass("UIStroke")
				if st then st.Color = (idx == selectedSlot) and UITheme.Colors.Green or UITheme.Colors.Gold end
			end
		end)
		slotCards[i] = sc
	end

	-- Bottom Roster Grid inside TEAM tab
	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Size = UDim2.new(1, 0, 1, -116)
	rosterScroll.Position = UDim2.fromOffset(0, 114)
	rosterScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rosterScroll.ScrollBarThickness = 6
	rosterScroll.BackgroundTransparency = 1
	rosterScroll.ZIndex = 44
	rosterScroll.Parent = teamPage

	local rosterGrid = Instance.new("UIGridLayout")
	rosterGrid.CellSize = UDim2.fromOffset(164, 92)
	rosterGrid.CellPadding = UDim2.fromOffset(8, 8)
	rosterGrid.Parent = rosterScroll

	-- TAB 2 & 3 SHARED HERO DETAIL (UPGRADE + GEAR)
	local upgPage = tabPages.UPGRADE
	local upgLeft = Instance.new("ScrollingFrame")
	upgLeft.Size = UDim2.new(0.42, -6, 1, 0)
	upgLeft.AutomaticCanvasSize = Enum.AutomaticSize.Y
	upgLeft.CanvasSize = UDim2.new(0, 0, 0, 0)
	upgLeft.ScrollBarThickness = 6
	upgLeft.ZIndex = 44
	UITheme.StylePanel(upgLeft, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	upgLeft.Parent = upgPage

	local upgListLayout = Instance.new("UIListLayout")
	upgListLayout.Padding = UDim.new(0, 6)
	upgListLayout.Parent = upgLeft

	local upgDetail = Instance.new("Frame")
	upgDetail.Size = UDim2.new(0.58, 0, 1, 0)
	upgDetail.Position = UDim2.new(0.42, 6, 0, 0)
	upgDetail.ZIndex = 44
	UITheme.StylePanel(upgDetail, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	upgDetail.Parent = upgPage

	local dSprite = Instance.new("ImageLabel")
	dSprite.BackgroundTransparency = 1
	dSprite.Size = UDim2.fromOffset(88, 88)
	dSprite.Position = UDim2.fromOffset(14, 14)
	dSprite.ResampleMode = Enum.ResamplerMode.Pixelated
	dSprite.ZIndex = 45
	dSprite.Parent = upgDetail

	local dName = UITheme.MakeLabel(upgDetail, "Orange Reaper", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -120, 0, 28), UDim2.fromOffset(112, 12))
	dName.TextXAlignment = Enum.TextXAlignment.Left
	dName.ZIndex = 45

	local dMeta = UITheme.MakeLabel(upgDetail, "Vanguard • Rare • Grade A", UITheme.FontBody, UITheme.Colors.Cyan, UDim2.new(1, -120, 0, 22), UDim2.fromOffset(112, 40))
	dMeta.TextXAlignment = Enum.TextXAlignment.Left
	dMeta.ZIndex = 45

	local formToggleBtn = UITheme.MakeButton(upgDetail, "VIEW AWAKENED", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.fromOffset(150, 28), UDim2.fromOffset(112, 68))
	formToggleBtn.ZIndex = 45

	local dStats = UITheme.MakeLabel(upgDetail, "", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -24, 0, 74), UDim2.fromOffset(12, 108))
	dStats.TextXAlignment = Enum.TextXAlignment.Left
	dStats.TextWrapped = true
	dStats.ZIndex = 45

	local dSkills = UITheme.MakeLabel(upgDetail, "", UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -24, 0, 82), UDim2.fromOffset(12, 184))
	dSkills.TextXAlignment = Enum.TextXAlignment.Left
	dSkills.TextWrapped = true
	dSkills.ZIndex = 45

	local lvUpGoldBtn = UITheme.MakeButton(upgDetail, "LEVEL UP (GOLD)", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.new(0.47, 0, 0, 40), UDim2.new(0.02, 0, 1, -96))
	lvUpGoldBtn.ZIndex = 45
	local lvUpScrollBtn = UITheme.MakeButton(upgDetail, "+3 LV (XP SCROLL)", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.new(0.47, 0, 0, 40), UDim2.new(0.51, 0, 1, -96))
	lvUpScrollBtn.ZIndex = 45

	local crestBtn = UITheme.MakeButton(upgDetail, "REROLL CREST (1 TOKEN)", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.new(0.47, 0, 0, 40), UDim2.new(0.02, 0, 1, -48))
	crestBtn.ZIndex = 45
	local awakenBtn = UITheme.MakeButton(upgDetail, "AWAKEN (LV 60)", UITheme.Colors.Orange, UITheme.Colors.Gold, UDim2.new(0.47, 0, 0, 40), UDim2.new(0.51, 0, 1, -48))
	awakenBtn.ZIndex = 45

	-- TAB 2: GEAR
	local gearPage = tabPages.GEAR
	local gearHeroLbl = UITheme.MakeLabel(gearPage, "EQUIP GEAR TO SELECTED HERO:", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 2))
	gearHeroLbl.TextXAlignment = Enum.TextXAlignment.Left
	gearHeroLbl.ZIndex = 44

	local gearSlotsLbl = UITheme.MakeLabel(gearPage, "Weapon: None | Armor: None | Accessory: None", UITheme.FontBody, UITheme.Colors.Cyan, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 28))
	gearSlotsLbl.TextXAlignment = Enum.TextXAlignment.Left
	gearSlotsLbl.ZIndex = 44

	local gearScroll = Instance.new("ScrollingFrame")
	gearScroll.Size = UDim2.new(1, 0, 1, -60)
	gearScroll.Position = UDim2.fromOffset(0, 58)
	gearScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gearScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	gearScroll.ScrollBarThickness = 6
	gearScroll.BackgroundTransparency = 1
	gearScroll.ZIndex = 44
	gearScroll.Parent = gearPage

	local gearGrid = Instance.new("UIGridLayout")
	gearGrid.CellSize = UDim2.fromOffset(210, 96)
	gearGrid.CellPadding = UDim2.fromOffset(8, 8)
	gearGrid.Parent = gearScroll

	-- TAB 4: INDEX
	local indexPage = tabPages.INDEX
	local milestoneBar = Instance.new("Frame")
	milestoneBar.Size = UDim2.new(1, 0, 0, 56)
	milestoneBar.ZIndex = 44
	UITheme.StylePanel(milestoneBar, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	milestoneBar.Parent = indexPage

	local msLayout = Instance.new("UIListLayout")
	msLayout.FillDirection = Enum.FillDirection.Horizontal
	msLayout.Padding = UDim.new(0, 8)
	msLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	msLayout.Parent = milestoneBar

	local indexScroll = Instance.new("ScrollingFrame")
	indexScroll.Size = UDim2.new(1, 0, 1, -64)
	indexScroll.Position = UDim2.fromOffset(0, 62)
	indexScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	indexScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	indexScroll.ScrollBarThickness = 6
	indexScroll.BackgroundTransparency = 1
	indexScroll.ZIndex = 44
	indexScroll.Parent = indexPage

	local idxGrid = Instance.new("UIGridLayout")
	idxGrid.CellSize = UDim2.fromOffset(164, 108)
	idxGrid.CellPadding = UDim2.fromOffset(8, 8)
	idxGrid.Parent = indexScroll

	local function refreshAll()
		if not currentProfile then return end

		-- Update 5 Equipped Slots
		for i = 1, 5 do
			local hId = currentProfile.equippedSquad[i]
			local hDef = HeroConfig.ById[hId]
			local hData = currentProfile.heroes[hId]
			local sc = slotCards[i]
			local spr = sc:FindFirstChild("Sprite") :: ImageLabel
			local nL = sc:FindFirstChild("NameLbl") :: TextLabel
			local lL = sc:FindFirstChild("LvLbl") :: TextLabel
			if hDef and hData then
				PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(hId, hData.awakened), 0)
				nL.Text = hDef.name
				lL.Text = "LV " .. tostring(hData.level) .. (hData.awakened and " ★" or "")
			end
			local st = sc:FindFirstChildOfClass("UIStroke")
			if st then st.Color = (i == selectedSlot) and UITheme.Colors.Green or UITheme.Colors.Gold end
		end

		-- Rebuild Roster Grid (TEAM)
		for _, ch in rosterScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, hDef in HeroConfig.Heroes do
			local owned = currentProfile.heroes[hDef.id]
			local rCol = HeroConfig.RarityColors[hDef.rarity] or UITheme.Colors.Cyan
			local card = Instance.new("TextButton")
			card.Text = ""
			card.ZIndex = 45
			UITheme.StylePanel(card, owned and UITheme.Colors.PanelCard or UITheme.Colors.PanelDeep, rCol, 2, 6)
			card.Parent = rosterScroll

			local spr = Instance.new("ImageLabel")
			spr.BackgroundTransparency = 1
			spr.Size = UDim2.fromOffset(52, 52)
			spr.Position = UDim2.fromOffset(6, 18)
			spr.ResampleMode = Enum.ResamplerMode.Pixelated
			spr.ImageColor3 = owned and Color3.new(1, 1, 1) or Color3.fromHex("#334155")
			PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(hDef.id, owned and owned.awakened), 0)
			spr.ZIndex = 46
			spr.Parent = card

			local nL = UITheme.MakeLabel(card, hDef.name, UITheme.FontPixel, rCol, UDim2.new(1, -64, 0, 24), UDim2.fromOffset(60, 6))
			nL.TextXAlignment = Enum.TextXAlignment.Left
			nL.ZIndex = 46

			local rL = UITheme.MakeLabel(card, hDef.role .. " | " .. hDef.rarity, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -64, 0, 20), UDim2.fromOffset(60, 32))
			rL.TextXAlignment = Enum.TextXAlignment.Left
			rL.ZIndex = 46

			local sL = UITheme.MakeLabel(card, owned and ("LV " .. tostring(owned.level) .. " • EQUIP") or "LOCKED (SUMMON)", UITheme.FontPixel, owned and UITheme.Colors.Green or UITheme.Colors.Muted, UDim2.new(1, -64, 0, 22), UDim2.fromOffset(60, 58))
			sL.TextXAlignment = Enum.TextXAlignment.Left
			sL.ZIndex = 46

			card.Activated:Connect(function()
				if owned then
					selectedHeroId = hDef.id
					actions.equipSlot(selectedSlot, hDef.id)
				end
			end)
		end

		-- Rebuild UPGRADE Left List & Detail Panel
		for _, ch in upgLeft:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, hDef in HeroConfig.Heroes do
			local owned = currentProfile.heroes[hDef.id]
			if owned then
				local row = UITheme.MakeButton(upgLeft, string.format("%s  (LV %d)", hDef.name, owned.level), (selectedHeroId == hDef.id) and UITheme.Colors.Purple or UITheme.Colors.PanelDark, HeroConfig.RarityColors[hDef.rarity], UDim2.new(1, -8, 0, 36))
				row.ZIndex = 45
				row.Activated:Connect(function()
					selectedHeroId = hDef.id
					previewAwakened = owned.awakened
					refreshAll()
				end)
			end
		end

		local selDef = HeroConfig.ById[selectedHeroId] or HeroConfig.Heroes[1]
		local selData = currentProfile.heroes[selDef.id]
		if selData then
			local showAwak = previewAwakened or selData.awakened
			PixelArtEngine.ApplyToImageLabel(dSprite, PixelArtEngine.GetHeroSheet(selDef.id, showAwak), 0)
			dName.Text = showAwak and selDef.awakenedName or selDef.name
			local st = HeroConfig.GetStats(selDef.id, selData.level, showAwak, selData.crest)
			dMeta.Text = string.format("%s • %s • LV %d • Grade %s", selDef.role, selDef.rarity, selData.level, st and st.grade or "A")
			formToggleBtn.Text = showAwak and "VIEW BASE" or "VIEW AWAKENED"
			local crestTxt = selData.crest or "None"
			if st then
				dStats.Text = string.format("HP: %d  |  ATK: %d  |  SPD: %d  |  CRIT: %d%%  |  LS: %d%%\nPWR: %d  |  Crest: %s  |  Tokens: %d  |  Ore: %d", st.hp, st.atk, st.speed, st.crit, st.lifesteal, st.power, crestTxt, currentProfile.crestTokens or 0, currentProfile.ore or 0)
			end
			dSkills.Text = string.format("Skill: %s -> Awakened: %s\nPassive (%s): %s\nSpecial: %s", selDef.skillName, selDef.awakenedSkillName, selDef.passiveName, selDef.passiveDesc, selDef.ultimateDesc)
			lvUpGoldBtn.Text = string.format("LV UP (%d GOLD)", 80 + selData.level * 25)
			lvUpScrollBtn.Text = string.format("+3 LV (SCROLL x%d)", currentProfile.xpScrolls or 0)
			awakenBtn.Text = selData.awakened and "AWAKENED ✓" or "AWAKEN (LV60 + 100 ORE)"
		end

		-- Rebuild GEAR Tab
		if selDef and selData then
			gearHeroLbl.Text = "EQUIP GEAR TO: " .. selDef.name .. " (LV " .. tostring(selData.level) .. ")"
			local wName = (selData.gear.Weapon and currentProfile.gearBag[selData.gear.Weapon]) and GearConfig.ById[currentProfile.gearBag[selData.gear.Weapon].templateId].name or "None"
			local aName = (selData.gear.Armor and currentProfile.gearBag[selData.gear.Armor]) and GearConfig.ById[currentProfile.gearBag[selData.gear.Armor].templateId].name or "None"
			local cName = (selData.gear.Accessory and currentProfile.gearBag[selData.gear.Accessory]) and GearConfig.ById[currentProfile.gearBag[selData.gear.Accessory].templateId].name or "None"
			gearSlotsLbl.Text = string.format("Weapon: %s   |   Armor: %s   |   Accessory: %s", wName, aName, cName)
		end

		for _, ch in gearScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for uid, gItem in currentProfile.gearBag do
			local tmpl = GearConfig.ById[gItem.templateId]
			if tmpl then
				local gs = GearConfig.GetStats(tmpl.id, gItem.level)
				local gCard = Instance.new("Frame")
				gCard.ZIndex = 45
				UITheme.StylePanel(gCard, UITheme.Colors.PanelCard, HeroConfig.RarityColors[tmpl.rarity] or UITheme.Colors.Gold, 2, 6)
				gCard.Parent = gearScroll

				local gn = UITheme.MakeLabel(gCard, string.format("%s +%d", tmpl.name, gItem.level), UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -12, 0, 24), UDim2.fromOffset(6, 4))
				gn.ZIndex = 46
				local gd = UITheme.MakeLabel(gCard, string.format("[%s] ATK+%d HP+%d CRIT+%d%%", tmpl.slot, gs.atk, gs.hp, gs.crit), UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -12, 0, 24), UDim2.fromOffset(6, 28))
				gd.ZIndex = 46
				local eqBtn = UITheme.MakeButton(gCard, "EQUIP", UITheme.Colors.Green, UITheme.Colors.White, UDim2.new(1, -16, 0, 30), UDim2.new(0, 8, 1, -36))
				eqBtn.ZIndex = 46
				eqBtn.Activated:Connect(function()
					actions.equipGear(selectedHeroId, uid)
				end)
			end
		end

		-- Rebuild INDEX Milestones & Silhouettes
		for _, ch in milestoneBar:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local ownedCount = 0
		for _ in currentProfile.heroes do ownedCount += 1 end
		for _, ms in ShopConfig.IndexMilestones do
			local claimed = currentProfile.claimedMilestones[tostring(ms.count)] == true
			local ready = (ownedCount >= ms.count) and not claimed
			local mb = UITheme.MakeButton(milestoneBar, string.format("%d/%d: +%d GEMS", math.min(ownedCount, ms.count), ms.count, ms.rewardGems), claimed and UITheme.Colors.PanelDeep or (ready and UITheme.Colors.Green or UITheme.Colors.PanelDark), UITheme.Colors.Gold, UDim2.fromOffset(200, 40))
			mb.ZIndex = 45
			if ready then
				mb.Activated:Connect(function()
					actions.claimMilestone(ms.count)
				end)
			end
		end

		for _, ch in indexScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, hDef in HeroConfig.Heroes do
			local owned = currentProfile.heroes[hDef.id] ~= nil
			local card = Instance.new("Frame")
			card.ZIndex = 45
			UITheme.StylePanel(card, owned and UITheme.Colors.PanelCard or UITheme.Colors.PanelDeep, HeroConfig.RarityColors[hDef.rarity] or UITheme.Colors.Gold, 2, 6)
			card.Parent = indexScroll

			local spr = Instance.new("ImageLabel")
			spr.BackgroundTransparency = 1
			spr.Size = UDim2.fromOffset(54, 54)
			spr.Position = UDim2.new(0.5, -27, 0, 8)
			spr.ResampleMode = Enum.ResamplerMode.Pixelated
			spr.ImageColor3 = owned and Color3.new(1, 1, 1) or Color3.fromHex("#0F172A")
			PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetHeroSheet(hDef.id, false), 0)
			spr.ZIndex = 46
			spr.Parent = card

			local lbl = UITheme.MakeLabel(card, owned and hDef.name or "???", UITheme.FontPixel, owned and UITheme.Colors.White or UITheme.Colors.Muted, UDim2.new(1, -8, 0, 24), UDim2.new(0, 4, 1, -36))
			lbl.ZIndex = 46
		end
	end

	formToggleBtn.Activated:Connect(function()
		previewAwakened = not previewAwakened
		refreshAll()
	end)
	lvUpGoldBtn.Activated:Connect(function() actions.upgradeHero(selectedHeroId, false) end)
	lvUpScrollBtn.Activated:Connect(function() actions.upgradeHero(selectedHeroId, true) end)
	crestBtn.Activated:Connect(function() actions.rerollCrest(selectedHeroId) end)
	awakenBtn.Activated:Connect(function() actions.awakenHero(selectedHeroId) end)

	local api = {}
	function api.Show(profile: any)
		currentProfile = profile
		refreshAll()
		shell.Visible = true
	end
	function api.Update(profile: any)
		currentProfile = profile
		if shell.Visible then refreshAll() end
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return HeroesModal
