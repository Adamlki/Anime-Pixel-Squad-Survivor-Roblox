--!strict
-- UITheme.luau
-- Dark Purple-Navy (#1B1330 / #2A1E47) Retro-Pixel Panels with Gold (#F5C542) Borders & Vivid Buttons

local UITheme = {}

UITheme.Colors = {
	PanelDark = Color3.fromHex("#1B1330"),
	PanelCard = Color3.fromHex("#2A1E47"),
	PanelDeep = Color3.fromHex("#120B22"),
	Gold = Color3.fromHex("#F5C542"),
	GoldDark = Color3.fromHex("#B45309"),
	White = Color3.fromHex("#FFFFFF"),
	Muted = Color3.fromHex("#CBD5E1"),
	Green = Color3.fromHex("#22C55E"),
	Crimson = Color3.fromHex("#EF4444"),
	Cyan = Color3.fromHex("#38BDF8"),
	Pink = Color3.fromHex("#EC4899"),
	Purple = Color3.fromHex("#A855F7"),
	Orange = Color3.fromHex("#F97316"),
}

UITheme.FontPixel = Enum.Font.Arcade
UITheme.FontBody = Enum.Font.BuilderSansExtraBold

function UITheme.StylePanel(frame: GuiObject, bgColor: Color3?, borderColor: Color3?, thickness: number?, cornerPx: number?)
	frame.BackgroundColor3 = bgColor or UITheme.Colors.PanelDark
	frame.BorderSizePixel = 0

	local corner = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerPx or 4)
	corner.Parent = frame

	local stroke = frame:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = borderColor or UITheme.Colors.Gold
	stroke.Thickness = thickness or 2.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
end

function UITheme.MakeButton(parent: Instance, text: string, bgColor: Color3, borderColor: Color3?, size: UDim2?, pos: UDim2?): TextButton
	local btn = Instance.new("TextButton")
	btn.Text = text
	btn.Font = UITheme.FontPixel
	btn.TextScaled = true
	btn.TextColor3 = UITheme.Colors.White
	btn.TextStrokeTransparency = 0.25
	btn.TextStrokeColor3 = UITheme.Colors.PanelDeep
	btn.AutoButtonColor = true
	if size then btn.Size = size end
	if pos then btn.Position = pos end
	UITheme.StylePanel(btn, bgColor, borderColor or UITheme.Colors.Gold, 2, 4)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = btn

	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 20
	tc.MinTextSize = 9
	tc.Parent = btn

	btn.Parent = parent
	return btn
end

function UITheme.MakeLabel(parent: Instance, text: string, font: Enum.Font?, textColor: Color3?, size: UDim2?, pos: UDim2?): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.Font = font or UITheme.FontPixel
	lbl.TextColor3 = textColor or UITheme.Colors.White
	lbl.TextStrokeTransparency = 0.25
	lbl.TextStrokeColor3 = UITheme.Colors.PanelDeep
	lbl.TextScaled = true
	if size then lbl.Size = size end
	if pos then lbl.Position = pos end

	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 20
	tc.MinTextSize = 8
	tc.Parent = lbl

	lbl.Parent = parent
	return lbl
end

function UITheme.CreateModalShell(parent: Instance, title: string, onClose: () -> ()): (Frame, Frame)
	local backdrop = Instance.new("Frame")
	backdrop.Name = "ModalBackdrop_" .. title
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromHex("#090414")
	backdrop.BackgroundTransparency = 0.38
	backdrop.Visible = false
	backdrop.ZIndex = 40
	backdrop.Active = true
	backdrop.Parent = parent

	local win = Instance.new("Frame")
	win.Name = "Window"
	win.Size = UDim2.fromScale(0.84, 0.84)
	win.Position = UDim2.fromScale(0.5, 0.5)
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.ZIndex = 41
	UITheme.StylePanel(win, UITheme.Colors.PanelDark, UITheme.Colors.Gold, 3, 6)
	win.Parent = backdrop

	local sc = Instance.new("UISizeConstraint")
	sc.MaxSize = Vector2.new(960, 600)
	sc.MinSize = Vector2.new(460, 290)
	sc.Parent = win

	-- Header Bar
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 44)
	header.ZIndex = 42
	UITheme.StylePanel(header, UITheme.Colors.PanelCard, UITheme.Colors.Gold, 2, 4)
	header.Parent = win

	local titleLbl = UITheme.MakeLabel(header, title, UITheme.FontPixel, UITheme.Colors.Gold, UDim2.new(1, -60, 1, -6), UDim2.fromOffset(14, 3))
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 43

	local closeBtn = UITheme.MakeButton(header, "X", UITheme.Colors.Crimson, UITheme.Colors.White, UDim2.fromOffset(36, 32), UDim2.new(1, -42, 0.5, -16))
	closeBtn.ZIndex = 43
	closeBtn.Activated:Connect(function()
		backdrop.Visible = false
		onClose()
	end)

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.new(1, -16, 1, -54)
	body.Position = UDim2.fromOffset(8, 48)
	body.ZIndex = 42
	body.Parent = win

	return backdrop, body
end

function UITheme.AddRedDot(parent: Instance): Frame
	local dot = Instance.new("Frame")
	dot.Name = "RedDot"
	dot.Size = UDim2.fromOffset(12, 12)
	dot.Position = UDim2.new(1, -4, 0, -3)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = UITheme.Colors.Crimson
	dot.ZIndex = 35
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = dot
	local s = Instance.new("UIStroke")
	s.Color = UITheme.Colors.White
	s.Thickness = 1.5
	s.Parent = dot
	dot.Parent = parent
	return dot
end

function UITheme.FormatNumber(n: number): string
	if n >= 1000000 then
		return string.format("%.1fM", n / 1000000)
	elseif n >= 10000 then
		return string.format("%.1fK", n / 1000)
	end
	return tostring(math.floor(n))
end

return UITheme
