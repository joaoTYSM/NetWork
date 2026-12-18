-- Network UI Library (Always-open Tabs, Exact Title Markup, Fixed Slider, Working ColorPicker, TextBox, Discord Card)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Network = {}
Network.__index = Network

local THEME = {
	Bg = Color3.fromRGB(41, 42, 69),
	DrawerBg = Color3.fromRGB(33, 34, 58),
	PickerBg = Color3.fromRGB(36, 37, 62),
	DiscordBg = Color3.fromRGB(30, 31, 34),
	DiscordAccent = Color3.fromRGB(88, 101, 242),
	Accent = Color3.fromRGB(13, 153, 255),
	ActiveTab = Color3.fromRGB(125, 130, 255),
	SliderFill = Color3.fromRGB(167, 155, 255),
	BoxBg = Color3.fromRGB(54, 53, 53),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(175, 180, 208),
	CheckGreen = Color3.fromRGB(7, 255, 0),
}

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function makeDraggable(handle, target, onDrag)
	local dragging = false
	local dragStart, startPos

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
			if onDrag then
				onDrag()
			end
		end
	end)
end

local function addRipple(button, color)
	button.ClipsDescendants = true
	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local absPos = button.AbsolutePosition
		local absSize = button.AbsoluteSize
		local x = math.clamp(input.Position.X - absPos.X, 0, absSize.X)
		local y = math.clamp(input.Position.Y - absPos.Y, 0, absSize.Y)

		local ripple = Instance.new("Frame")
		ripple.AnchorPoint = Vector2.new(0.5, 0.5)
		ripple.Position = UDim2.fromOffset(x, y)
		ripple.Size = UDim2.fromOffset(0, 0)
		ripple.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
		ripple.BackgroundTransparency = 0.65
		ripple.BorderSizePixel = 0
		ripple.ZIndex = (button.ZIndex or 1) + 5
		ripple.Parent = button
		Instance.new("UICorner", ripple).CornerRadius = UDim.new(1, 0)

		local maxDim = math.max(absSize.X, absSize.Y) * 2.4
		local anim = tween(ripple, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(maxDim, maxDim),
			BackgroundTransparency = 1,
		})
		anim.Completed:Connect(function()
			ripple:Destroy()
		end)
	end)
end

local function toAssetId(v)
	if typeof(v) == "number" or tostring(v):match("^%d+$") then
		return "rbxassetid://" .. tostring(v)
	end
	return tostring(v)
end

local function colorToHex(c)
	return string.format("#%02X%02X%02X",
		math.clamp(math.round(c.R * 255), 0, 255),
		math.clamp(math.round(c.G * 255), 0, 255),
		math.clamp(math.round(c.B * 255), 0, 255)
	)
end

local function hexToColor(hex)
	local clean = tostring(hex):gsub("#", "")
	if #clean ~= 6 or clean:match("[^%x]") then
		return nil
	end
	return Color3.fromRGB(
		tonumber(clean:sub(1, 2), 16),
		tonumber(clean:sub(3, 4), 16),
		tonumber(clean:sub(5, 6), 16)
	)
end

function Network.new(options)
	options = options or {}
	local self = setmetatable({}, Network)

	self.MinSize = options.MinSize or Vector2.new(259, 190)
	self.MaxSize = options.MaxSize or Vector2.new(540, 420)
	self.Tabs = {}
	self.ActiveTab = nil

	local gui = Instance.new("ScreenGui")
	gui.Name = "NetWork"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = PlayerGui
	self.Gui = gui

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.BackgroundColor3 = THEME.Bg
	mainFrame.BorderSizePixel = 0
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = options.Position or UDim2.new(0.5, 8, 0.5, -16)
	mainFrame.Size = UDim2.fromOffset(self.MinSize.X, self.MinSize.Y)
	mainFrame.ClipsDescendants = false
	mainFrame.Parent = gui
	self.MainFrame = mainFrame
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 2)

	-- Always-open left TabList (no arrow)
	local tabList = Instance.new("ScrollingFrame")
	tabList.Name = "TabList"
	tabList.AnchorPoint = Vector2.new(1, 0.5)
	tabList.Position = UDim2.new(0, -6, 0.5, 0)
	tabList.Size = UDim2.fromOffset(112, 148)
	tabList.BackgroundColor3 = THEME.DrawerBg
	tabList.BorderSizePixel = 0
	tabList.ScrollBarThickness = 3
	tabList.CanvasSize = UDim2.fromOffset(0, 0)
	tabList.Parent = mainFrame
	Instance.new("UICorner", tabList).CornerRadius = UDim.new(0, 4)
	self.TabList = tabList

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabList
	tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		tabList.CanvasSize = UDim2.fromOffset(0, tabLayout.AbsoluteContentSize.Y + 8)
	end)

	local titleHolder = Instance.new("Frame")
	titleHolder.Name = "TitleHolder"
	titleHolder.BackgroundTransparency = 1
	titleHolder.Position = UDim2.fromOffset(12, 10)
	titleHolder.Size = UDim2.new(1, -50, 0, 34)
	titleHolder.Parent = mainFrame
	self.TitleHolder = titleHolder

	local dragBar = Instance.new("Frame")
	dragBar.Name = "DragBar"
	dragBar.BackgroundTransparency = 1
	dragBar.Position = UDim2.fromOffset(0, 0)
	dragBar.Size = UDim2.new(1, -36, 0, 42)
	dragBar.Parent = mainFrame
	makeDraggable(dragBar, mainFrame, function()
		if self.ColorPickerFrame and self.ColorPickerFrame.Visible then
			local absPos = mainFrame.AbsolutePosition
			local absSize = mainFrame.AbsoluteSize
			self.ColorPickerFrame.Position = UDim2.fromOffset(absPos.X + absSize.X + 10, absPos.Y)
		end
	end)

	local closeBtn = Instance.new("ImageButton")
	closeBtn.Name = "CloseButton"
	closeBtn.BackgroundColor3 = Color3.fromRGB(205, 205, 212)
	closeBtn.BackgroundTransparency = 1
	closeBtn.BorderSizePixel = 0
	closeBtn.AnchorPoint = Vector2.new(0.4, 0.7)
	closeBtn.Position = UDim2.new(1, -18, 0, 22)
	closeBtn.Rotation = -180
	closeBtn.Size = UDim2.fromOffset(20, 20)
	closeBtn.Image = "rbxassetid://135341415849911"
	closeBtn.Parent = mainFrame
	addRipple(closeBtn, Color3.fromRGB(255, 90, 90))
	closeBtn.MouseButton1Click:Connect(function()
		self:SetVisible(false)
	end)

	local resizeBtn = Instance.new("ImageButton")
	resizeBtn.Name = "ReSize"
	resizeBtn.BackgroundTransparency = 1
	resizeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	resizeBtn.Position = UDim2.new(0.95, 0, 0.935, 0)
	resizeBtn.Size = UDim2.fromOffset(27, 27)
	resizeBtn.ZIndex = 20
	resizeBtn.Parent = mainFrame

	local dotOffsets = {
		{ "Dot32", 0.5, 9, 0.6 },
		{ "Dot33", 0.5, 9, 0.435 },
		{ "Dot332", 0.5, 9, 0.79 },
		{ "Dot333", 0.5, 4, 0.785 },
		{ "Dot3332", 0.5, -1, 0.785 },
		{ "Dot3333", 0.5, 4, 0.605 },
	}
	for _, d in ipairs(dotOffsets) do
		local dot = Instance.new("Frame")
		dot.Name = d[1]
		dot.BackgroundColor3 = THEME.Text
		dot.BorderSizePixel = 0
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(d[2], d[3], d[4], 0)
		dot.Size = UDim2.fromOffset(2, 2)
		dot.Parent = resizeBtn
	end

	local resizing, resizeStart, startSize
	resizeBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			resizeStart = input.Position
			startSize = mainFrame.Size
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					resizing = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - resizeStart
			local w = math.clamp(startSize.X.Offset + delta.X, self.MinSize.X, self.MaxSize.X)
			local h = math.clamp(startSize.Y.Offset + delta.Y, self.MinSize.Y, self.MaxSize.Y)
			mainFrame.Size = UDim2.fromOffset(w, h)
		end
	end)

	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(10, 48)
	content.Size = UDim2.new(1, -20, 1, -56)
	content.ScrollBarThickness = 6
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.Parent = mainFrame
	self.Content = content

	self:_buildDetachedColorPicker()
	self:_buildDiscordCard()
	self:SetTitle(options.Title or "Net<858981815:r=15:>rk")
	return self
end

function Network:SetVisible(visible)
	self.MainFrame.Visible = visible
	if not visible then
		self.ColorPickerFrame.Visible = false
	end
end

function Network:SetTitle(raw)
	for _, c in ipairs(self.TitleHolder:GetChildren()) do
		c:Destroy()
	end
	local font = Enum.Font.GothamMedium
	local textSize = 30
	local x = 0

	local function pushText(txt)
		if txt == "" then return end
		local sz = TextService:GetTextSize(txt, textSize, font, Vector2.new(1000, 40))
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(x, 0)
		lbl.Size = UDim2.fromOffset(sz.X + 2, 34)
		lbl.Font = font
		lbl.Text = txt
		lbl.TextColor3 = THEME.Text
		lbl.TextSize = textSize
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = self.TitleHolder
		x += sz.X
	end

	local pos = 1
	while pos <= #raw do
		local s, e, id, rot = raw:find("<(%d+):r=([%-]?%d+):>", pos)
		if not s then
			pushText(raw:sub(pos))
			break
		end
		pushText(raw:sub(pos, s - 1))
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromOffset(x + 2, 18)
		icon.Size = UDim2.fromOffset(24, 22)
		icon.Rotation = tonumber(rot) or 0
		icon.Image = toAssetId(id)
		icon.Parent = self.TitleHolder
		x += 28
		pos = e + 1
	end
end

-- Detached Discord Card (outside ScrollingFrame)
function Network:_buildDiscordCard()
	local card = Instance.new("Frame")
	card.Name = "DiscordCard"
	card.BackgroundColor3 = THEME.DiscordBg
	card.BorderSizePixel = 0
	card.AnchorPoint = Vector2.new(1, 0)
	card.Position = UDim2.new(1, -14, 0, 14)
	card.Size = UDim2.fromOffset(248, 96)
	card.Visible = false
	card.ZIndex = 45
	card.Parent = self.Gui
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
	self.DiscordCard = card

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 28)
	banner.BackgroundColor3 = THEME.DiscordAccent
	banner.BorderSizePixel = 0
	banner.ZIndex = 46
	banner.Parent = card
	Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 6)

	local avatar = Instance.new("ImageLabel")
	avatar.Position = UDim2.fromOffset(12, 18)
	avatar.Size = UDim2.fromOffset(44, 44)
	avatar.BackgroundColor3 = THEME.DrawerBg
	avatar.BorderSizePixel = 3
	avatar.BorderColor3 = THEME.DiscordBg
	avatar.ZIndex = 48
	avatar.Parent = card
	Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.fromOffset(64, 34)
	nameLbl.Size = UDim2.new(1, -74, 0, 20)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Text = "Network Community"
	nameLbl.TextColor3 = THEME.Text
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.ZIndex = 47
	nameLbl.Parent = card

	local statusLbl = Instance.new("TextLabel")
	statusLbl.BackgroundTransparency = 1
	statusLbl.Position = UDim2.fromOffset(64, 52)
	statusLbl.Size = UDim2.new(1, -74, 0, 16)
	statusLbl.Font = Enum.Font.GothamMedium
	statusLbl.Text = "● Online"
	statusLbl.TextColor3 = THEME.CheckGreen
	statusLbl.TextSize = 12
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.ZIndex = 47
	statusLbl.Parent = card

	local copyBtn = Instance.new("TextButton")
	copyBtn.Position = UDim2.new(1, -82, 1, -26)
	copyBtn.Size = UDim2.fromOffset(70, 20)
	copyBtn.BackgroundColor3 = THEME.DiscordAccent
	copyBtn.BorderSizePixel = 0
	copyBtn.Font = Enum.Font.GothamBold
	copyBtn.Text = "Copy Link"
	copyBtn.TextColor3 = THEME.Text
	copyBtn.TextSize = 11
	copyBtn.ZIndex = 47
	copyBtn.Parent = card
	Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 4)
	addRipple(copyBtn, THEME.Text)

	local closeCard = Instance.new("TextButton")
	closeCard.Position = UDim2.new(1, -24, 0, 4)
	closeCard.Size = UDim2.fromOffset(20, 20)
	closeCard.BackgroundTransparency = 1
	closeCard.Font = Enum.Font.GothamBold
	closeCard.Text = "×"
	closeCard.TextColor3 = THEME.Text
	closeCard.TextSize = 18
	closeCard.ZIndex = 48
	closeCard.Parent = card
	closeCard.MouseButton1Click:Connect(function()
		card.Visible = false
	end)

	self._discordUI = {
		avatar = avatar,
		nameLbl = nameLbl,
		statusLbl = statusLbl,
		copyBtn = copyBtn,
		invite = "discord.gg/network",
	}

	copyBtn.MouseButton1Click:Connect(function()
		if typeof(setclipboard) == "function" then
			setclipboard(self._discordUI.invite)
		end
		copyBtn.Text = "Copied!"
		task.delay(1.2, function()
			if copyBtn then
				copyBtn.Text = "Copy Link"
			end
		end)
	end)
end

function Network:ShowDiscordCard(opts)
	opts = opts or {}
	local ui = self._discordUI
	ui.nameLbl.Text = opts.Name or "Network Community"
	ui.statusLbl.Text = opts.Status or "● Online"
	ui.invite = opts.Invite or "discord.gg/network"
	if opts.Avatar then
		ui.avatar.Image = toAssetId(opts.Avatar)
	end
	self.DiscordCard.Position = UDim2.new(1, 260, 0, 14)
	self.DiscordCard.Visible = true
	tween(self.DiscordCard, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -14, 0, 14),
	})
end

-- Detached ColorPicker (outside ScrollingFrame, real SV & Hue gradients + cursors)
function Network:_buildDetachedColorPicker()
	local picker = Instance.new("Frame")
	picker.Name = "ColorPickerPanel"
	picker.BackgroundColor3 = THEME.PickerBg
	picker.BorderSizePixel = 0
	picker.Size = UDim2.fromOffset(230, 212)
	picker.Visible = false
	picker.ClipsDescendants = true
	picker.ZIndex = 40
	picker.Parent = self.Gui
	Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 4)
	self.ColorPickerFrame = picker

	local svBtn = Instance.new("ImageButton")
	svBtn.Position = UDim2.fromOffset(10, 10)
	svBtn.Size = UDim2.fromOffset(180, 104)
	svBtn.BorderSizePixel = 0
	svBtn.ZIndex = 41
	svBtn.Parent = picker

	-- White -> Transparent horizontal gradient for Saturation
	local satOverlay = Instance.new("Frame")
	satOverlay.Size = UDim2.fromScale(1, 1)
	satOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
	satOverlay.BorderSizePixel = 0
	satOverlay.ZIndex = 42
	satOverlay.Parent = svBtn
	local satGrad = Instance.new("UIGradient")
	satGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	satGrad.Parent = satOverlay

	-- Transparent -> Black vertical gradient for Value
	local valOverlay = Instance.new("Frame")
	valOverlay.Size = UDim2.fromScale(1, 1)
	valOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
	valOverlay.BorderSizePixel = 0
	valOverlay.ZIndex = 43
	valOverlay.Parent = svBtn
	local valGrad = Instance.new("UIGradient")
	valGrad.Rotation = 90
	valGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	valGrad.Parent = valOverlay

	local svCursor = Instance.new("Frame")
	svCursor.AnchorPoint = Vector2.new(0.5, 0.5)
	svCursor.Size = UDim2.fromOffset(12, 12)
	svCursor.BackgroundColor3 = Color3.new(1, 1, 1)
	svCursor.BorderSizePixel = 2
	svCursor.BorderColor3 = Color3.new(0, 0, 0)
	svCursor.ZIndex = 46
	svCursor.Parent = svBtn
	Instance.new("UICorner", svCursor).CornerRadius = UDim.new(1, 0)

	local hueBtn = Instance.new("ImageButton")
	hueBtn.Position = UDim2.fromOffset(198, 10)
	hueBtn.Size = UDim2.fromOffset(22, 104)
	hueBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	hueBtn.BorderSizePixel = 0
	hueBtn.ZIndex = 41
	hueBtn.Parent = picker
	local hueGrad = Instance.new("UIGradient")
	hueGrad.Rotation = 90
	hueGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
		ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
		ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
		ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
		ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
	})
	hueGrad.Parent = hueBtn

	local hueCursor = Instance.new("Frame")
	hueCursor.AnchorPoint = Vector2.new(0.5, 0.5)
	hueCursor.Position = UDim2.new(0.5, 0, 0, 0)
	hueCursor.Size = UDim2.new(1, 4, 0, 4)
	hueCursor.BackgroundColor3 = Color3.new(1, 1, 1)
	hueCursor.BorderSizePixel = 1
	hueCursor.BorderColor3 = Color3.new(0, 0, 0)
	hueCursor.ZIndex = 46
	hueCursor.Parent = hueBtn

	local hexBox = Instance.new("TextBox")
	hexBox.Position = UDim2.fromOffset(10, 122)
	hexBox.Size = UDim2.fromOffset(210, 24)
	hexBox.BackgroundColor3 = THEME.BoxBg
	hexBox.BorderSizePixel = 0
	hexBox.ClearTextOnFocus = false
	hexBox.Font = Enum.Font.GothamMedium
	hexBox.Text = "#FFFFFF"
	hexBox.TextColor3 = THEME.Text
	hexBox.TextSize = 14
	hexBox.ZIndex = 41
	hexBox.Parent = picker

	local presets = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 0, 0),
		Color3.fromRGB(0, 255, 0),
		Color3.fromRGB(0, 90, 255),
	}
	for i, pCol in ipairs(presets) do
		local pBtn = Instance.new("TextButton")
		pBtn.Text = ""
		pBtn.Position = UDim2.fromOffset(10 + (i - 1) * 54, 152)
		pBtn.Size = UDim2.fromOffset(48, 22)
		pBtn.BackgroundColor3 = pCol
		pBtn.BorderSizePixel = 0
		pBtn.ZIndex = 41
		pBtn.Parent = picker
		pBtn.MouseButton1Click:Connect(function()
			if self._pickerState then
				local h, s, v = pCol:ToHSV()
				self._pickerState.setHSV(h, s, v, true)
			end
		end)
	end

	local okBtn = Instance.new("TextButton")
	okBtn.Position = UDim2.fromOffset(10, 180)
	okBtn.Size = UDim2.fromOffset(101, 24)
	okBtn.BackgroundColor3 = THEME.Accent
	okBtn.BorderSizePixel = 0
	okBtn.Font = Enum.Font.GothamBold
	okBtn.Text = "Ok"
	okBtn.TextColor3 = THEME.Text
	okBtn.TextSize = 14
	okBtn.ZIndex = 41
	okBtn.Parent = picker

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Position = UDim2.fromOffset(119, 180)
	cancelBtn.Size = UDim2.fromOffset(101, 24)
	cancelBtn.BackgroundColor3 = THEME.BoxBg
	cancelBtn.BorderSizePixel = 0
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.Text = "Cancel"
	cancelBtn.TextColor3 = THEME.Text
	cancelBtn.TextSize = 14
	cancelBtn.ZIndex = 41
	cancelBtn.Parent = picker

	self._pickerUI = {
		svBtn = svBtn, svCursor = svCursor,
		hueBtn = hueBtn, hueCursor = hueCursor,
		hexBox = hexBox, okBtn = okBtn, cancelBtn = cancelBtn,
	}

	local pickSV, pickHue = false, false
	local function updateSV(pos)
		local s = math.clamp((pos.X - svBtn.AbsolutePosition.X) / math.max(1, svBtn.AbsoluteSize.X), 0, 1)
		local v = 1 - math.clamp((pos.Y - svBtn.AbsolutePosition.Y) / math.max(1, svBtn.AbsoluteSize.Y), 0, 1)
		self._pickerState.setHSV(self._pickerState.h, s, v, true)
	end
	local function updateHue(pos)
		local h = math.clamp((pos.Y - hueBtn.AbsolutePosition.Y) / math.max(1, hueBtn.AbsoluteSize.Y), 0, 1)
		self._pickerState.setHSV(h, self._pickerState.s, self._pickerState.v, true)
	end

	svBtn.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and self._pickerState then
			pickSV = true
			updateSV(i.Position)
		end
	end)
	hueBtn.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and self._pickerState then
			pickHue = true
			updateHue(i.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			pickSV, pickHue = false, false
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) and self._pickerState then
			if pickSV then
				updateSV(i.Position)
			elseif pickHue then
				updateHue(i.Position)
			end
		end
	end)

	hexBox.FocusLost:Connect(function()
		if not self._pickerState then return end
		local parsed = hexToColor(hexBox.Text)
		if parsed then
			local h, s, v = parsed:ToHSV()
			self._pickerState.setHSV(h, s, v, true)
		end
	end)

	okBtn.MouseButton1Click:Connect(function()
		if self._pickerState and self._pickerState.onConfirm then
			self._pickerState.onConfirm(self._pickerState.current)
		end
		picker.Visible = false
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		if self._pickerState and self._pickerState.onCancel then
			self._pickerState.onCancel(self._pickerState.initial)
		end
		picker.Visible = false
	end)
end

function Network:OpenColorPicker(initialColor, onLive, onConfirm, onCancel)
	local picker = self.ColorPickerFrame
	local ui = self._pickerUI
	local h, s, v = initialColor:ToHSV()

	local state = {
		initial = initialColor,
		current = initialColor,
		h = h, s = s, v = v,
		onConfirm = onConfirm,
		onCancel = onCancel,
	}

	function state.setHSV(nh, ns, nv, fireLive)
		state.h, state.s, state.v = nh, ns, nv
		local col = Color3.fromHSV(nh, ns, nv)
		state.current = col
		ui.svBtn.BackgroundColor3 = Color3.fromHSV(nh, 1, 1)
		ui.svCursor.Position = UDim2.fromScale(ns, 1 - nv)
		ui.hueCursor.Position = UDim2.new(0.5, 0, nh, 0)
		ui.hexBox.Text = colorToHex(col)
		if fireLive and onLive then
			onLive(col)
		end
	end

	self._pickerState = state
	state.setHSV(h, s, v, false)

	local absPos = self.MainFrame.AbsolutePosition
	local absSize = self.MainFrame.AbsoluteSize
	local targetX = absPos.X + absSize.X + 10
	local targetY = absPos.Y

	picker.Position = UDim2.fromOffset(absPos.X + absSize.X - 40, targetY)
	picker.Size = UDim2.fromOffset(0, 212)
	picker.Visible = true
	tween(picker, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(targetX, targetY),
		Size = UDim2.fromOffset(230, 212),
	})
end

function Network:CreateTab(options)
	options = options or {}
	local name = options.Name or ("Tab " .. tostring(#self.Tabs + 1))
	local iconAsset = toAssetId(options.Icon or "rbxassetid://858981815")

	local container = Instance.new("Frame")
	container.Name = "Tab_" .. name
	container.BackgroundTransparency = 1
	container.Size = UDim2.new(1, 0, 0, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.Visible = false
	container.Parent = self.Content

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = container
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if self.ActiveTab == container then
			self.Content.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 14)
		end
	end)

	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = name
	tabBtn.Size = UDim2.new(1, -8, 0, 32)
	tabBtn.BackgroundColor3 = THEME.Bg
	tabBtn.BorderSizePixel = 0
	tabBtn.Font = Enum.Font.GothamBold
	tabBtn.Text = "      " .. name
	tabBtn.TextColor3 = THEME.Muted
	tabBtn.TextSize = 13
	tabBtn.TextXAlignment = Enum.TextXAlignment.Left
	tabBtn.Parent = self.TabList
	Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 4)

	local tabIcon = Instance.new("ImageLabel")
	tabIcon.BackgroundTransparency = 1
	tabIcon.Position = UDim2.new(0, 6, 0.5, -10)
	tabIcon.Size = UDim2.fromOffset(20, 20)
	tabIcon.Image = iconAsset
	tabIcon.ImageColor3 = THEME.Muted
	tabIcon.Parent = tabBtn
	addRipple(tabBtn, THEME.ActiveTab)

	local tabApi = { _lib = self }

	function tabApi:Select()
		for _, t in ipairs(self._lib.Tabs) do
			t.Container.Visible = false
			t.Button.TextColor3 = THEME.Muted
			tween(t.Icon, TweenInfo.new(0.2), { ImageColor3 = THEME.Muted })
		end
		container.Visible = true
		tabBtn.TextColor3 = THEME.Text
		tween(tabIcon, TweenInfo.new(0.2), { ImageColor3 = THEME.ActiveTab })
		self._lib.ActiveTab = container
		self._lib.Content.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 14)
	end

	tabBtn.MouseButton1Click:Connect(function()
		tabApi:Select()
	end)

	function tabApi:AddButton(opts)
		opts = opts or {}
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 30)
		row.Parent = container

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(36, 3)
		btn.Size = UDim2.new(1, -40, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Grab"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-34, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = toAssetId(opts.Icon or "rbxassetid://73150290628782")
		icon.Parent = btn

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			if opts.Callback then opts.Callback() end
		end)
	end

	function tabApi:AddToggle(opts)
		opts = opts or {}
		local state = opts.Default == true
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 30)
		row.Parent = container

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(36, 3)
		btn.Size = UDim2.new(1, -40, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Freeze"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-34, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = toAssetId(opts.Icon or "rbxassetid://120548801602808")
		icon.Parent = btn

		local box = Instance.new("Frame")
		box.BackgroundColor3 = THEME.BoxBg
		box.BorderSizePixel = 2
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -4, 0.5, 0)
		box.Size = UDim2.fromOffset(20, 20)
		box.Parent = btn

		local mark = Instance.new("TextLabel")
		mark.BackgroundTransparency = 0.99
		mark.Size = UDim2.fromScale(1, 1)
		mark.Font = Enum.Font.GothamMedium
		mark.Text = "✓"
		mark.TextColor3 = THEME.CheckGreen
		mark.TextSize = 24
		mark.TextTransparency = state and 0 or 1
		mark.Parent = box

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			state = not state
			tween(mark, TweenInfo.new(0.15), { TextTransparency = state and 0 or 1 })
			if opts.Callback then opts.Callback(state) end
		end)
	end

	function tabApi:AddTextBox(opts)
		opts = opts or {}
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 30)
		row.Parent = container

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(36, 3)
		lbl.Size = UDim2.new(0.45, -36, 0, 24)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = opts.Text or "Text"
		lbl.TextColor3 = THEME.Text
		lbl.TextScaled = true
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = row

		local box = Instance.new("TextBox")
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -4, 0.5, 0)
		box.Size = UDim2.new(0.52, -4, 0, 24)
		box.BackgroundColor3 = THEME.BoxBg
		box.BorderSizePixel = 0
		box.ClearTextOnFocus = opts.ClearTextOnFocus == true
		box.Font = Enum.Font.GothamMedium
		box.PlaceholderText = opts.Placeholder or "Type here..."
		box.Text = opts.Default or ""
		box.TextColor3 = THEME.Text
		box.TextSize = 13
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 3)

		box:GetPropertyChangedSignal("Text"):Connect(function()
			if opts.Changed then opts.Changed(box.Text) end
		end)
		box.FocusLost:Connect(function(enterPressed)
			if opts.Callback then opts.Callback(box.Text, enterPressed) end
		end)
	end

	function tabApi:AddSlider(opts)
		opts = opts or {}
		local minVal = opts.Min or 0
		local maxVal = opts.Max or 100
		local val = math.clamp(opts.Default or minVal, minVal, maxVal)

		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 48)
		row.Parent = container

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(36, 2)
		lbl.Size = UDim2.new(1, -40, 0, 22)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = (opts.Text or "Slider") .. ": " .. tostring(val)
		lbl.TextColor3 = THEME.Text
		lbl.TextScaled = true
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-34, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = toAssetId(opts.Icon or "rbxassetid://82237770369211")
		icon.Parent = lbl

		local track = Instance.new("Frame")
		track.Name = "Slider"
		track.BackgroundColor3 = THEME.Text
		track.BorderSizePixel = 0
		track.Position = UDim2.new(0, 6, 0, 32)
		track.Size = UDim2.new(1, -12, 0, 7)
		track.Parent = row
		Instance.new("UICorner", track)

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.AnchorPoint = Vector2.new(0, 0.5)
		fill.Position = UDim2.new(0, 0, 0.5, 0)
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = THEME.SliderFill
		fill.BorderSizePixel = 0
		fill.Parent = track
		Instance.new("UICorner", fill)

		local dot = Instance.new("Frame")
		dot.Name = "Dot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0, 0, 0.5, 0)
		dot.Size = UDim2.fromOffset(20, 20)
		dot.BackgroundColor3 = THEME.Text
		dot.BorderSizePixel = 0
		dot.ZIndex = 2
		dot.Parent = track
		Instance.new("UICorner", dot).CornerRadius = UDim.new(0, 60)

		local function setAlpha(a, fire)
			a = math.clamp(a, 0, 1)
			val = math.floor((minVal + (maxVal - minVal) * a) + 0.5)
			fill.Size = UDim2.new(a, 0, 1, 0)
			dot.Position = UDim2.new(a, 0, 0.5, 0)
			lbl.Text = (opts.Text or "Slider") .. ": " .. tostring(val)
			if fire and opts.Callback then opts.Callback(val) end
		end

		local sliding = false
		local function updateFromX(x)
			local a = (x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
			setAlpha(a, true)
		end

		track.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				sliding = true
				updateFromX(i.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				sliding = false
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				updateFromX(i.Position.X)
			end
		end)

		setAlpha((val - minVal) / math.max(1e-6, maxVal - minVal), false)
	end

	function tabApi:AddKeybind(opts)
		opts = opts or {}
		local key = opts.Default or Enum.KeyCode.K
		local listening = false

		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 30)
		row.Parent = container

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(36, 3)
		btn.Size = UDim2.new(1, -40, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Key"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-34, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = toAssetId(opts.Icon or "rbxassetid://121529191602274")
		icon.Parent = btn

		local box = Instance.new("Frame")
		box.BackgroundColor3 = THEME.BoxBg
		box.BorderSizePixel = 2
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -4, 0.5, 0)
		box.Size = UDim2.fromOffset(20, 20)
		box.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 0.99
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Font = Enum.Font.GothamMedium
		lbl.Text = key.Name:sub(1, 1):lower()
		lbl.TextColor3 = THEME.Text
		lbl.TextSize = 24
		lbl.Parent = box

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			listening = true
			lbl.Text = "..."
		end)
		UserInputService.InputBegan:Connect(function(i, gp)
			if listening and i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				key = i.KeyCode
				lbl.Text = key.Name:sub(1, 1):lower()
				if opts.Changed then opts.Changed(key) end
			elseif not gp and i.KeyCode == key and opts.Callback then
				opts.Callback()
			end
		end)
	end

	function tabApi:AddColorPicker(opts)
		opts = opts or {}
		local current = opts.Default or Color3.fromRGB(255, 255, 255)

		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -8, 0, 30)
		row.Parent = container

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(36, 3)
		btn.Size = UDim2.new(1, -40, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Color"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local swatch = Instance.new("Frame")
		swatch.AnchorPoint = Vector2.new(1, 0.5)
		swatch.Position = UDim2.new(1, -4, 0.5, 0)
		swatch.Size = UDim2.fromOffset(22, 22)
		swatch.BackgroundColor3 = current
		swatch.BorderSizePixel = 2
		swatch.Parent = btn
		Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			self._lib:OpenColorPicker(
				current,
				function(col)
					swatch.BackgroundColor3 = col
					if opts.Callback then opts.Callback(col) end
				end,
				function(col)
					current = col
					swatch.BackgroundColor3 = col
					if opts.OnConfirm then opts.OnConfirm(col) end
				end,
				function(col)
					swatch.BackgroundColor3 = col
				end
			)
		end)
	end

	tabApi.Container = container
	tabApi.Button = tabBtn
	tabApi.Icon = tabIcon
	table.insert(self.Tabs, tabApi)
	if #self.Tabs == 1 then
		tabApi:Select()
	end
	return tabApi
end

return Network
