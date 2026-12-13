--!strict
-- ShopModal.luau
-- Paid Gems Bundles, Gamepasses (VIP, 3x Speed, Bigger Bag, Pet Storage, Skip Summon, 2x Drops), Bundles, & Skins

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local UITheme = require(script.Parent.Parent.UITheme)

local ShopModal = {}

function ShopModal.new(parent: Instance, onBuy: (category: string, itemId: string) -> ())
	local shell, body = UITheme.CreateModalShell(parent, "SHOP • GEMS, GAMEPASSES & BUNDLES", function() end)

	local currentProfile: any = nil

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ScrollBarThickness = 6
	scroll.BackgroundTransparency = 1
	scroll.ZIndex = 43
	scroll.Parent = body

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.Parent = scroll

	local function addSection(title: string, col: Color3)
		local hdr = UITheme.MakeLabel(scroll, title, UITheme.FontPixel, col, UDim2.new(1, -10, 0, 26))
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		hdr.ZIndex = 44
	end

	local function refresh()
		if not currentProfile then return end
		for _, ch in scroll:GetChildren() do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end

		addSection("PAID GEMS (PINK)", UITheme.Colors.Pink)
		for _, b in ShopConfig.PaidGemBundles do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 56)
			row.ZIndex = 44
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Pink, 2, 6)
			row.Parent = scroll
			local lbl = UITheme.MakeLabel(row, string.format("%s (+%d Pink Gems)  [%s]", b.name, b.amount, b.bonus), UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -170, 1, -8), UDim2.fromOffset(10, 4))
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.ZIndex = 45
			local btn = UITheme.MakeButton(row, tostring(b.robux) .. " R$", UITheme.Colors.Pink, UITheme.Colors.Gold, UDim2.fromOffset(145, 38), UDim2.new(1, -155, 0.5, -19))
			btn.ZIndex = 45
			btn.Activated:Connect(function() onBuy("PaidGems", b.id) end)
		end

		addSection("GAMEPASSES", UITheme.Colors.Gold)
		for _, gp in ShopConfig.Gamepasses do
			local owned = currentProfile.gamepasses and currentProfile.gamepasses[gp.id]
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 62)
			row.ZIndex = 44
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, gp.color, 2, 6)
			row.Parent = scroll
			local lbl = UITheme.MakeLabel(row, gp.name .. " — " .. gp.desc, UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -170, 1, -8), UDim2.fromOffset(10, 4))
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextWrapped = true
			lbl.ZIndex = 45
			local btn = UITheme.MakeButton(row, owned and "OWNED ✓" or (tostring(gp.robux) .. " R$"), owned and UITheme.Colors.PanelDeep or UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.fromOffset(145, 40), UDim2.new(1, -155, 0.5, -20))
			btn.ZIndex = 45
			if not owned then btn.Activated:Connect(function() onBuy("Gamepass", gp.id) end) end
		end

		addSection("SPECIAL BUNDLES", UITheme.Colors.Cyan)
		for _, b in ShopConfig.SpecialBundles do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 60)
			row.ZIndex = 44
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Cyan, 2, 6)
			row.Parent = scroll
			local lbl = UITheme.MakeLabel(row, b.name .. " — " .. b.desc, UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -170, 1, -8), UDim2.fromOffset(10, 4))
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextWrapped = true
			lbl.ZIndex = 45
			local btn = UITheme.MakeButton(row, tostring(b.costPaidGems) .. " PINK", UITheme.Colors.Pink, UITheme.Colors.White, UDim2.fromOffset(145, 38), UDim2.new(1, -155, 0.5, -19))
			btn.ZIndex = 45
			btn.Activated:Connect(function() onBuy("Bundle", b.id) end)
		end

		addSection("HERO & PET SKINS", UITheme.Colors.Purple)
		for _, sk in ShopConfig.Skins do
			local owned = currentProfile.skinsOwned and currentProfile.skinsOwned[sk.id]
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 56)
			row.ZIndex = 44
			UITheme.StylePanel(row, UITheme.Colors.PanelCard, UITheme.Colors.Purple, 2, 6)
			row.Parent = scroll
			local lbl = UITheme.MakeLabel(row, sk.name .. " — " .. sk.desc, UITheme.FontBody, UITheme.Colors.White, UDim2.new(1, -170, 1, -8), UDim2.fromOffset(10, 4))
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.ZIndex = 45
			local btn = UITheme.MakeButton(row, owned and "OWNED ✓" or (tostring(sk.costFreeGems) .. " BLUE"), owned and UITheme.Colors.PanelDeep or UITheme.Colors.Cyan, UITheme.Colors.Gold, UDim2.fromOffset(145, 38), UDim2.new(1, -155, 0.5, -19))
			btn.ZIndex = 45
			if not owned then btn.Activated:Connect(function() onBuy("Skin", sk.id) end) end
		end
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

return ShopModal
