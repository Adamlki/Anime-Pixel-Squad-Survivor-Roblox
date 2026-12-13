--!strict
-- GuildModal.luau
-- Guild Hall: Guild Level, ATK/EXP Buffs, Gold Donation, and Raid Bounty

local UITheme = require(script.Parent.Parent.UITheme)

local GuildModal = {}

function GuildModal.new(parent: Instance, onGuildAction: (action: string) -> ())
	local shell, body = UITheme.CreateModalShell(parent, "GUILD • PIXEL VANGUARD HALL", function() end)

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 130)
	banner.ZIndex = 43
	UITheme.StylePanel(banner, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 6)
	banner.Parent = body

	local gTitle = UITheme.MakeLabel(banner, "GUILD: PIXEL VANGUARD  •  LV 1", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(12, 10))
	gTitle.TextXAlignment = Enum.TextXAlignment.Left
	gTitle.ZIndex = 44

	local gBuffs = UITheme.MakeLabel(banner, "Guild Perks: +5% Squad ATK  |  +5% Player EXP  |  XP: 40/200", UITheme.FontBody, UITheme.Colors.Cyan, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(12, 46))
	gBuffs.TextXAlignment = Enum.TextXAlignment.Left
	gBuffs.ZIndex = 44

	local gMembers = UITheme.MakeLabel(banner, "Members Online: You (Leader), ShinobiBot, KagePixel  |  Guild Raid: ACTIVE", UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(12, 82))
	gMembers.TextXAlignment = Enum.TextXAlignment.Left
	gMembers.ZIndex = 44

	local donateBtn = UITheme.MakeButton(body, "DONATE 250 GOLD (+45 XP & +25 GEMS)", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.new(0.48, 0, 0, 56), UDim2.fromOffset(0, 150))
	donateBtn.ZIndex = 44
	donateBtn.Activated:Connect(function() onGuildAction("DonateGold") end)

	local raidBtn = UITheme.MakeButton(body, "CLAIM GUILD RAID BOUNTY", UITheme.Colors.Purple, UITheme.Colors.Gold, UDim2.new(0.48, 0, 0, 56), UDim2.new(0.52, 0, 0, 150))
	raidBtn.ZIndex = 44
	raidBtn.Activated:Connect(function() onGuildAction("GuildRaidClaim") end)

	local api = {}
	function api.Show(profile: any)
		if profile and profile.guild then
			local g = profile.guild
			gTitle.Text = string.format("GUILD: %s  •  LV %d", string.upper(g.name), g.level)
			gBuffs.Text = string.format("Guild Perks: +%d%% Squad ATK  |  +%d%% Player EXP  |  XP: %d/%d", g.atkBonusPct, g.expBonusPct, g.xp, g.xpMax)
		end
		shell.Visible = true
	end
	function api.Update(profile: any)
		if shell.Visible and profile and profile.guild then
			local g = profile.guild
			gTitle.Text = string.format("GUILD: %s  •  LV %d", string.upper(g.name), g.level)
			gBuffs.Text = string.format("Guild Perks: +%d%% Squad ATK  |  +%d%% Player EXP  |  XP: %d/%d", g.atkBonusPct, g.expBonusPct, g.xp, g.xpMax)
		end
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return GuildModal
