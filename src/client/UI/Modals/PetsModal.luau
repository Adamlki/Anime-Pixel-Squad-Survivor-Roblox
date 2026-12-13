--!strict
-- PetsModal.luau
-- Pets, Eggs (Hatch 1 / Hatch 10 with Egg-Crack Reveal + Shiny Odds), and Skins Tabs

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetConfig = require(ReplicatedStorage.Shared.Config.PetConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)
local UITheme = require(script.Parent.Parent.UITheme)

local PetsModal = {}

function PetsModal.new(parent: Instance, actions: {
	hatchEggs: (count: number) -> any,
	equipPet: (uid: string) -> (),
	buyEgg: (qty: number) -> (),
	buySkin: (skinId: string) -> (),
})
	local shell, body = UITheme.CreateModalShell(parent, "PETS • COMPANIONS & HATCHERY", function() end)

	local activeTab = "Pets"
	local currentProfile: any = nil

	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Size = UDim2.new(1, 0, 0, 34)
	tabBar.ZIndex = 43
	tabBar.Parent = body

	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 6)
	tl.Parent = tabBar

	local pages: {[string]: Frame} = {}
	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.new(1, 0, 1, -40)
	content.Position = UDim2.fromOffset(0, 38)
	content.ZIndex = 43
	content.Parent = body

	for _, tName in { "Pets", "Eggs", "Skins" } do
		local b = UITheme.MakeButton(tabBar, string.upper(tName), UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(120, 32))
		b.ZIndex = 44
		local p = Instance.new("Frame")
		p.BackgroundTransparency = 1
		p.Size = UDim2.fromScale(1, 1)
		p.Visible = (tName == "Pets")
		p.ZIndex = 43
		p.Parent = content
		pages[tName] = p
		b.Activated:Connect(function()
			activeTab = tName
			for k, pg in pages do pg.Visible = (k == activeTab) end
		end)
	end

	-- TAB 1: OWNED PETS
	local petsScroll = Instance.new("ScrollingFrame")
	petsScroll.Size = UDim2.fromScale(1, 1)
	petsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	petsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	petsScroll.ScrollBarThickness = 6
	petsScroll.BackgroundTransparency = 1
	petsScroll.ZIndex = 44
	petsScroll.Parent = pages.Pets

	local pGrid = Instance.new("UIGridLayout")
	pGrid.CellSize = UDim2.fromOffset(195, 112)
	pGrid.CellPadding = UDim2.fromOffset(8, 8)
	pGrid.Parent = petsScroll

	-- TAB 2: EGGS HATCHERY + REVEAL OVERLAY
	local eggsPage = pages.Eggs
	local eggCard = Instance.new("Frame")
	eggCard.Size = UDim2.new(1, 0, 0, 180)
	eggCard.ZIndex = 44
	UITheme.StylePanel(eggCard, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	eggCard.Parent = eggsPage

	local eggSpr = Instance.new("ImageLabel")
	eggSpr.BackgroundTransparency = 1
	eggSpr.Size = UDim2.fromOffset(88, 88)
	eggSpr.Position = UDim2.fromOffset(18, 22)
	local eggSh = PixelArtEngine.GetSheet("pickup_egg")
	if eggSh then PixelArtEngine.ApplyToImageLabel(eggSpr, eggSh, 0) end
	eggSpr.ZIndex = 45
	eggSpr.Parent = eggCard

	local eggInfo = UITheme.MakeLabel(eggCard, "SPIRIT PIXEL EGGS: 0\nOdds: Sky Cat 46% | Sage Cat 24% | Ember Fox 20% | Boss Toad 8% | Void Dragon 2%\nSHINY VARIANT CHANCE: 8% (+50% Power!)", UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -130, 0, 90), UDim2.fromOffset(118, 14))
	eggInfo.TextXAlignment = Enum.TextXAlignment.Left
	eggInfo.TextWrapped = true
	eggInfo.ZIndex = 45

	local hatch1Btn = UITheme.MakeButton(eggCard, "HATCH 1 EGG", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.fromOffset(165, 42), UDim2.fromOffset(118, 120))
	hatch1Btn.ZIndex = 45
	local hatch10Btn = UITheme.MakeButton(eggCard, "HATCH 10 EGGS", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.fromOffset(180, 42), UDim2.fromOffset(294, 120))
	hatch10Btn.ZIndex = 45
	local buyEggBtn = UITheme.MakeButton(eggCard, "BUY 1 EGG (120 GEMS)", UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.fromOffset(195, 42), UDim2.fromOffset(486, 120))
	buyEggBtn.ZIndex = 45

	local revealBox = Instance.new("Frame")
	revealBox.Size = UDim2.new(1, 0, 1, -190)
	revealBox.Position = UDim2.fromOffset(0, 188)
	revealBox.ZIndex = 44
	UITheme.StylePanel(revealBox, UITheme.Colors.PanelDeep, UITheme.Colors.Purple, 2, 6)
	revealBox.Parent = eggsPage

	local revLayout = Instance.new("UIGridLayout")
	revLayout.CellSize = UDim2.fromOffset(132, 82)
	revLayout.CellPadding = UDim.new(0, 8)
	revLayout.Parent = revealBox

	-- TAB 3: SKINS
	local skinsScroll = Instance.new("ScrollingFrame")
	skinsScroll.Size = UDim2.fromScale(1, 1)
	skinsScroll.BackgroundTransparency = 1
	skinsScroll.ZIndex = 44
	skinsScroll.Parent = pages.Skins

	local skLayout = Instance.new("UIListLayout")
	skLayout.Padding = UDim.new(0, 8)
	skLayout.Parent = skinsScroll

	local function showHatchResults(results: {any})
		for _, ch in revealBox:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, r in results do
			local card = Instance.new("Frame")
			card.ZIndex = 45
			UITheme.StylePanel(card, UITheme.Colors.PanelCard, r.shiny and UITheme.Colors.Gold or (HeroConfig.RarityColors[r.rarity] or UITheme.Colors.Cyan), 2, 6)
			card.Parent = revealBox

			local spr = Instance.new("ImageLabel")
			spr.BackgroundTransparency = 1
			spr.Size = UDim2.fromOffset(46, 46)
			spr.Position = UDim2.fromOffset(6, 16)
			PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetPetSheet(r.petId, r.shiny), 0)
			spr.ZIndex = 46
			spr.Parent = card

			local lbl = UITheme.MakeLabel(card, (r.shiny and "★SHINY★\n" or "") .. r.name, UITheme.FontPixel, r.shiny and UITheme.Colors.Gold or UITheme.Colors.White, UDim2.new(1, -56, 1, -8), UDim2.fromOffset(54, 4))
			lbl.TextWrapped = true
			lbl.ZIndex = 46
		end
	end

	local function refresh()
		if not currentProfile then return end
		eggInfo.Text = string.format("SPIRIT PIXEL EGGS: %d\nOdds: Sky Cat 46%% | Sage Cat 24%% | Ember Fox 20%% | Boss Toad 8%% | Void Dragon 2%%\nSHINY VARIANT CHANCE: 8%% (+50%% Power!)", currentProfile.petEggs or 0)

		for _, ch in petsScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, p in currentProfile.pets or {} do
			local pDef = PetConfig.ById[p.id]
			if pDef then
				local equipped = (currentProfile.equippedPetUid == p.uid)
				local card = Instance.new("Frame")
				card.ZIndex = 45
				UITheme.StylePanel(card, UITheme.Colors.PanelCard, p.shiny and UITheme.Colors.Gold or (HeroConfig.RarityColors[pDef.rarity] or UITheme.Colors.Cyan), 2, 6)
				card.Parent = petsScroll

				local spr = Instance.new("ImageLabel")
				spr.BackgroundTransparency = 1
				spr.Size = UDim2.fromOffset(52, 52)
				spr.Position = UDim2.fromOffset(6, 12)
				PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetPetSheet(p.id, p.shiny), 0)
				spr.ZIndex = 46
				spr.Parent = card

				local nl = UITheme.MakeLabel(card, (p.shiny and "★SHINY " or "") .. pDef.name, UITheme.FontPixel, p.shiny and UITheme.Colors.Gold or UITheme.Colors.White, UDim2.new(1, -64, 0, 24), UDim2.fromOffset(60, 6))
				nl.TextXAlignment = Enum.TextXAlignment.Left
				nl.ZIndex = 46

				local dl = UITheme.MakeLabel(card, pDef.buffDesc, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -64, 0, 34), UDim2.fromOffset(60, 30))
				dl.TextXAlignment = Enum.TextXAlignment.Left
				dl.TextWrapped = true
				dl.ZIndex = 46

				local eqBtn = UITheme.MakeButton(card, equipped and "EQUIPPED ✓" or "EQUIP", equipped and UITheme.Colors.Green or UITheme.Colors.Cyan, UITheme.Colors.White, UDim2.new(1, -16, 0, 30), UDim2.new(0, 8, 1, -36))
				eqBtn.ZIndex = 46
				eqBtn.Activated:Connect(function()
					actions.equipPet(p.uid)
				end)
			end
		end

		for _, ch in skinsScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, sk in ShopConfig.Skins do
			local owned = currentProfile.skinsOwned and currentProfile.skinsOwned[sk.id]
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 66)
			row.ZIndex = 45
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
			row.Parent = skinsScroll

			local tl2 = UITheme.MakeLabel(row, sk.name .. " — " .. sk.desc, UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -170, 1, -8), UDim2.fromOffset(10, 4))
			tl2.TextXAlignment = Enum.TextXAlignment.Left
			tl2.ZIndex = 46

			local b = UITheme.MakeButton(row, owned and "OWNED ✓" or (tostring(sk.costFreeGems) .. " GEMS"), owned and UITheme.Colors.PanelDeep or UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.fromOffset(145, 42), UDim2.new(1, -155, 0.5, -21))
			b.ZIndex = 46
			if not owned then
				b.Activated:Connect(function() actions.buySkin(sk.id) end)
			end
		end
	end

	hatch1Btn.Activated:Connect(function()
		local res = actions.hatchEggs(1)
		if res and res.ok then showHatchResults(res.results) end
	end)
	hatch10Btn.Activated:Connect(function()
		local res = actions.hatchEggs(10)
		if res and res.ok then showHatchResults(res.results) end
	end)
	buyEggBtn.Activated:Connect(function() actions.buyEgg(1) end)

	local api = {}
	function api.Show(profile: any)
		currentProfile = profile
		refresh()
		shell.Visible = true
	end
	function api.Update(profile: any)
		currentProfile = profile
		if shell.Visible then refresh() end
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return PetsModal
