--!strict
-- BagModal.luau
-- Filterable Inventory (All, Eggs & Bags, Fighters, Consumables, Materials, Gear) + Right Inspector

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GearConfig = require(ReplicatedStorage.Shared.Config.GearConfig)
local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local UITheme = require(script.Parent.Parent.UITheme)

local BagModal = {}

function BagModal.new(parent: Instance, actions: {
	openPets: () -> (),
	openHeroes: () -> (),
	upgradeGear: (gearUid: string) -> (),
})
	local shell, body = UITheme.CreateModalShell(parent, "BAG • INVENTORY & MATERIALS", function() end)

	local activeFilter = "All"
	local currentProfile: any = nil
	local selectedItem: any = nil

	local filterBar = Instance.new("Frame")
	filterBar.BackgroundTransparency = 1
	filterBar.Size = UDim2.new(1, 0, 0, 32)
	filterBar.ZIndex = 43
	filterBar.Parent = body

	local fl = Instance.new("UIListLayout")
	fl.FillDirection = Enum.FillDirection.Horizontal
	fl.Padding = UDim.new(0, 6)
	fl.Parent = filterBar

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Size = UDim2.new(0.60, -8, 1, -40)
	listScroll.Position = UDim2.fromOffset(0, 38)
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	listScroll.ScrollBarThickness = 6
	listScroll.ZIndex = 43
	UITheme.StylePanel(listScroll, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	listScroll.Parent = body

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(145, 76)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.Parent = listScroll

	local inspector = Instance.new("Frame")
	inspector.Size = UDim2.new(0.40, 0, 1, -40)
	inspector.Position = UDim2.new(0.60, 0, 0, 38)
	inspector.ZIndex = 43
	UITheme.StylePanel(inspector, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	inspector.Parent = body

	local inspTitle = UITheme.MakeLabel(inspector, "SELECT AN ITEM", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, 12))
	inspTitle.ZIndex = 44
	local inspDesc = UITheme.MakeLabel(inspector, "Tap any item on the left to inspect or use it.", UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -16, 0, 130), UDim2.fromOffset(8, 52))
	inspDesc.TextWrapped = true
	inspDesc.ZIndex = 44

	local actionBtn = UITheme.MakeButton(inspector, "USE / INSPECT", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.new(1, -24, 0, 44), UDim2.new(0, 12, 1, -56))
	actionBtn.ZIndex = 44
	actionBtn.Visible = false

	local function buildItems(): {any}
		if not currentProfile then return {} end
		local items = {}
		table.insert(items, { cat = "Eggs", name = "Spirit Pet Egg", qty = currentProfile.petEggs or 0, desc = "Hatch in Pets modal for Sky Cat, Sage Cat, Boss Toad & Shiny variants!", action = "HATCH", col = UITheme.Colors.Gold })
		table.insert(items, { cat = "Consumables", name = "XP Scroll", qty = currentProfile.xpScrolls or 0, desc = "Grants +3 Hero Levels instantly in Heroes -> Upgrade.", action = "UPGRADE HERO", col = UITheme.Colors.Cyan })
		table.insert(items, { cat = "Materials", name = "Gold Coins", qty = currentProfile.gold or 0, desc = "Used for Hero Level Ups and Guild donations.", col = UITheme.Colors.Gold })
		table.insert(items, { cat = "Materials", name = "Star Ore", qty = currentProfile.ore or 0, desc = "Used to enhance Gear and Awaken Lv 60 Heroes.", col = Color3.fromHex("#94A3B8") })
		table.insert(items, { cat = "Materials", name = "Crest Tokens", qty = currentProfile.crestTokens or 0, desc = "Reroll Hero Crests/Traits & Awaken Heroes.", col = UITheme.Colors.Purple })

		for hId, shards in currentProfile.heroShards or {} do
			local hDef = HeroConfig.ById[hId]
			table.insert(items, { cat = "Fighters", name = (hDef and hDef.name or hId) .. " Shards", qty = shards, desc = "Duplicate summon shards for hero mastery.", col = UITheme.Colors.Pink })
		end

		for uid, gItem in currentProfile.gearBag or {} do
			local tmpl = GearConfig.ById[gItem.templateId]
			if tmpl then
				table.insert(items, {
					cat = "Gear",
					uid = uid,
					name = tmpl.name .. " +" .. tostring(gItem.level),
					qty = 1,
					desc = string.format("[%s] Enhance with Star Ore (+%d Ore).", tmpl.slot, 30 + gItem.level * 20),
					action = "ENHANCE GEAR",
					col = HeroConfig.RarityColors[tmpl.rarity] or UITheme.Colors.Cyan,
				})
			end
		end
		return items
	end

	local function refresh()
		for _, ch in listScroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		for _, it in buildItems() do
			if activeFilter == "All" or activeFilter == it.cat then
				local btn = Instance.new("TextButton")
				btn.Text = ""
				btn.ZIndex = 44
				UITheme.StylePanel(btn, UITheme.Colors.PanelDark, it.col, 2, 4)
				btn.Parent = listScroll

				local nl = UITheme.MakeLabel(btn, it.name, UITheme.FontPixel, it.col, UDim2.new(1, -10, 0, 32), UDim2.fromOffset(5, 6))
				nl.TextWrapped = true
				nl.ZIndex = 45
				local ql = UITheme.MakeLabel(btn, "x" .. UITheme.FormatNumber(it.qty), UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -10, 0, 24), UDim2.fromOffset(5, 44))
				ql.ZIndex = 45

				btn.Activated:Connect(function()
					selectedItem = it
					inspTitle.Text = it.name .. " (x" .. tostring(it.qty) .. ")"
					inspDesc.Text = it.desc
					if it.action then
						actionBtn.Text = it.action
						actionBtn.Visible = true
					else
						actionBtn.Visible = false
					end
				end)
			end
		end
	end

	actionBtn.Activated:Connect(function()
		if not selectedItem then return end
		if selectedItem.action == "HATCH" then
			shell.Visible = false
			actions.openPets()
		elseif selectedItem.action == "UPGRADE HERO" then
			shell.Visible = false
			actions.openHeroes()
		elseif selectedItem.action == "ENHANCE GEAR" and selectedItem.uid then
			actions.upgradeGear(selectedItem.uid)
		end
	end)

	local filterDefs = {
		{ label = "All", key = "All" },
		{ label = "Eggs", key = "Eggs" },
		{ label = "Fighters", key = "Fighters" },
		{ label = "Consumables", key = "Consumables" },
		{ label = "Materials", key = "Materials" },
		{ label = "Gear", key = "Gear" },
	}
	for _, fd in filterDefs do
		local fb = UITheme.MakeButton(filterBar, fd.label, UITheme.Colors.PanelCard, UITheme.Colors.Gold, UDim2.fromOffset(96, 30))
		fb.ZIndex = 44
		fb.Activated:Connect(function()
			activeFilter = fd.key
			refresh()
		end)
	end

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

return BagModal
