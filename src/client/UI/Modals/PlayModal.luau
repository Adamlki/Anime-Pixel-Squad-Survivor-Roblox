--!strict
-- PlayModal.luau
-- Story Chapter Selector + 4 Mode Cards (INFINITE, RAIDS, BOSS RUSH, ELEMENTAL RUSH)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StageConfig = require(ReplicatedStorage.Shared.Config.StageConfig)
local UITheme = require(script.Parent.Parent.UITheme)

local PlayModal = {}

function PlayModal.new(parent: Instance, onSelectPlay: (stageId: string, modeId: string) -> ())
	local shell, body = UITheme.CreateModalShell(parent, "PLAY • WORLDS & MODES", function() end)

	local selectedStage = "lantern_temple"

	-- Top Story Worlds Row
	local storyLbl = UITheme.MakeLabel(body, "STORY WORLDS (SELECT ARENA)", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 2))
	storyLbl.TextXAlignment = Enum.TextXAlignment.Left
	storyLbl.ZIndex = 43

	local stageRow = Instance.new("Frame")
	stageRow.BackgroundTransparency = 1
	stageRow.Size = UDim2.new(1, 0, 0, 128)
	stageRow.Position = UDim2.fromOffset(0, 28)
	stageRow.ZIndex = 43
	stageRow.Parent = body

	local stageLayout = Instance.new("UIListLayout")
	stageLayout.FillDirection = Enum.FillDirection.Horizontal
	stageLayout.Padding = UDim.new(0, 8)
	stageLayout.Parent = stageRow

	local stageButtons: {[string]: TextButton} = {}
	for _, st in StageConfig.Stages do
		local card = Instance.new("TextButton")
		card.Size = UDim2.new(0.242, 0, 1, 0)
		card.Text = ""
		card.AutoButtonColor = true
		card.ZIndex = 44
		UITheme.StylePanel(card, st.floorAccent, UITheme.Colors.Gold, 2, 6)
		card.Parent = stageRow
		stageButtons[st.id] = card

		local nLbl = UITheme.MakeLabel(card, string.format("%d. %s", st.order, st.name), UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -10, 0, 28), UDim2.fromOffset(5, 6))
		nLbl.ZIndex = 45
		local sub = UITheme.MakeLabel(card, st.subtitle, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -10, 0, 34), UDim2.fromOffset(5, 34))
		sub.TextWrapped = true
		sub.ZIndex = 45
		local pwr = UITheme.MakeLabel(card, "REC PWR: " .. tostring(st.recommendedPower), UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -10, 0, 22), UDim2.fromOffset(5, 74))
		pwr.ZIndex = 45
		local stars = UITheme.MakeLabel(card, "★★★", UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -10, 0, 22), UDim2.fromOffset(5, 98))
		stars.Name = "Stars"
		stars.ZIndex = 45

		card.Activated:Connect(function()
			selectedStage = st.id
			for id, b in stageButtons do
				local str = b:FindFirstChildOfClass("UIStroke")
				if str then str.Color = (id == selectedStage) and UITheme.Colors.Green or UITheme.Colors.Gold end
			end
		end)
	end

	-- Continue Story Button
	local contBtn = UITheme.MakeButton(body, "CONTINUE STORY", UITheme.Colors.Green, UITheme.Colors.Gold, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 164))
	contBtn.ZIndex = 44
	contBtn.Activated:Connect(function()
		shell.Visible = false
		onSelectPlay(selectedStage, "STORY")
	end)

	-- 4 Mode Cards (INFINITE, RAIDS, BOSS RUSH, ELEMENTAL RUSH)
	local modeLbl = UITheme.MakeLabel(body, "SPECIAL MODES", UITheme.FontPixel, UITheme.Colors.Cyan, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 212))
	modeLbl.TextXAlignment = Enum.TextXAlignment.Left
	modeLbl.ZIndex = 43

	local modeRow = Instance.new("Frame")
	modeRow.BackgroundTransparency = 1
	modeRow.Size = UDim2.new(1, 0, 1, -242)
	modeRow.Position = UDim2.fromOffset(0, 238)
	modeRow.ZIndex = 43
	modeRow.Parent = body

	local modeLayout = Instance.new("UIListLayout")
	modeLayout.FillDirection = Enum.FillDirection.Horizontal
	modeLayout.Padding = UDim.new(0, 8)
	modeLayout.Parent = modeRow

	for _, mode in StageConfig.Modes do
		if mode.id ~= "STORY" then
			local mCard = Instance.new("Frame")
			mCard.Size = UDim2.new(0.242, 0, 1, 0)
			mCard.ZIndex = 44
			UITheme.StylePanel(mCard, UITheme.Colors.PanelCard, mode.accentColor, 2, 6)
			mCard.Parent = modeRow

			local tag = UITheme.MakeLabel(mCard, mode.tag, UITheme.FontPixel, mode.accentColor, UDim2.new(1, -10, 0, 20), UDim2.fromOffset(5, 6))
			tag.ZIndex = 45
			local title = UITheme.MakeLabel(mCard, mode.name, UITheme.FontPixel, UITheme.Colors.White, UDim2.new(1, -10, 0, 28), UDim2.fromOffset(5, 28))
			title.ZIndex = 45
			local desc = UITheme.MakeLabel(mCard, mode.desc, UITheme.FontBody, UITheme.Colors.Muted, UDim2.new(1, -12, 1, -112), UDim2.fromOffset(6, 58))
			desc.TextWrapped = true
			desc.ZIndex = 45

			local goBtn = UITheme.MakeButton(mCard, "PLAY", mode.accentColor, UITheme.Colors.White, UDim2.new(1, -16, 0, 36), UDim2.new(0, 8, 1, -44))
			goBtn.ZIndex = 45
			goBtn.Activated:Connect(function()
				shell.Visible = false
				onSelectPlay(selectedStage, mode.id)
			end)
		end
	end

	local api = {}
	function api.Show(profile: any)
		selectedStage = (profile and profile.activeStageId) or "lantern_temple"
		for id, b in stageButtons do
			local str = b:FindFirstChildOfClass("UIStroke")
			if str then str.Color = (id == selectedStage) and UITheme.Colors.Green or UITheme.Colors.Gold end
			local sLbl = b:FindFirstChild("Stars") :: TextLabel?
			if sLbl and profile and profile.stageStars then
				local cnt = profile.stageStars[id] or 0
				sLbl.Text = string.rep("★", cnt) .. string.rep("☆", 3 - cnt)
			end
		end
		shell.Visible = true
	end
	function api.Hide() shell.Visible = false end
	function api.IsVisible() return shell.Visible end
	return api
end

return PlayModal
