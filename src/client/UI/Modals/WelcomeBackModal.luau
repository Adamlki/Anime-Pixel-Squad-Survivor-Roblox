--!strict
-- WelcomeBackModal.luau
-- Offline Idle Rewards Popup (up to 48 hours based on Best Infinite Wave)

local UITheme = require(script.Parent.Parent.UITheme)

local WelcomeBackModal = {}

function WelcomeBackModal.new(parent: Instance, onCollect: () -> ())
	local shell, body = UITheme.CreateModalShell(parent, "WELCOME BACK! IDLE REWARDS", function() end)

	local infoLbl = UITheme.MakeLabel(body, "Offline Squad Farming (Max 48h)", UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 4))
	infoLbl.ZIndex = 43

	local rateLbl = UITheme.MakeLabel(body, "Rate: 83 Blue Gems / hr", UITheme.FontPixel, UITheme.Colors.Cyan, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 34))
	rateLbl.ZIndex = 43

	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, 0, 0, 130)
	grid.Position = UDim2.fromOffset(0, 68)
	grid.ZIndex = 43
	grid.Parent = body

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.Parent = grid

	local cards: {[string]: TextLabel} = {}
	local items = {
		{ key = "gems", title = "BLUE GEMS", col = UITheme.Colors.Cyan },
		{ key = "ore", title = "STAR ORE", col = Color3.fromHex("#94A3B8") },
		{ key = "crests", title = "CREST TOKENS", col = UITheme.Colors.Purple },
		{ key = "eggs", title = "PET EGGS", col = UITheme.Colors.Gold },
	}
	for _, it in items do
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(135, 118)
		card.ZIndex = 44
		UITheme.StylePanel(card, UITheme.Colors.PanelCard, it.col, 2, 6)
		card.Parent = grid

		local t = UITheme.MakeLabel(card, it.title, UITheme.FontPixel, it.col, UDim2.new(1, -8, 0, 28), UDim2.fromOffset(4, 10))
		t.ZIndex = 45
		local v = UITheme.MakeLabel(card, "+0", UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 52))
		v.ZIndex = 45
		cards[it.key] = v
	end

	local collectBtn = UITheme.MakeButton(body, "COLLECT REWARDS", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.fromOffset(250, 48), UDim2.new(0.5, -125, 1, -58))
	collectBtn.ZIndex = 44
	collectBtn.Activated:Connect(function()
		shell.Visible = false
		onCollect()
	end)

	local api = {}
	function api.Show(idlePreview: any, bestWave: number)
		local hrs = math.floor(idlePreview.cappedSeconds / 3600)
		local mins = math.floor((idlePreview.cappedSeconds % 3600) / 60)
		infoLbl.Text = string.format("Your squad farmed for %dh %dm (Best Wave: %d | Max 48h)", hrs, mins, bestWave)
		rateLbl.Text = string.format("Idle Yield: %d Blue Gems / hr", idlePreview.gemsPerHour)
		cards.gems.Text = "+" .. tostring(idlePreview.freeGems)
		cards.ore.Text = "+" .. tostring(idlePreview.ore)
		cards.crests.Text = "+" .. tostring(idlePreview.crestTokens)
		cards.eggs.Text = "+" .. tostring(idlePreview.petEggs)
		shell.Visible = true
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return WelcomeBackModal
