-- Network UI Library (Icon-only Tab Bar, Fixed ColorPicker, Single-Finger Mobile Drag, Configurable OpenButton)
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
	TabBarBg = Color3.fromRGB(33, 34, 58),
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

local function isPrimaryInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- Single-finger drag: locks to the first touch/mouse input so secondary movement fingers never break dragging
local function makeDraggable(handle, target, onDrag)
	local activeInput = nil
	local dragStart = Vector3.zero
	local startPos = target.Position

	handle.InputBegan:Connect(function(input)
		if activeInput ~= nil or not isPrimaryInput(input) then
			return
		end
		activeInput = input
		dragStart = input.Position
		startPos = target.Position
	end)

	UserInputService.InputChanged:Connect(function(input)
		if activeInput == nil or input ~= activeInput then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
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

	UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then
			activeInput = nil
		end
	end)
end

local function addRipple(button, color)
	button.ClipsDescendants = true
	button.InputBegan:Connect(function(input)
		if not isPrimaryInput(input) then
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
		local anim = tween(ripple, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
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
	self.IsOpen = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "NetWork"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = PlayerGui
	self.Gui = gui

	-- Independent OpenButton (customizable position, background, and optional UIStroke)
	local openBtn = Instance.new("ImageButton")
	openBtn.Name = "OpenButton"
	openBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	openBtn.Position = options.OpenPosition or UDim2.new(0.12, 0, 0.5, 0)
	openBtn.Size = options.OpenSize or UDim2.fromOffset(46, 46)
	openBtn.BackgroundColor3 = options.OpenBgColor or THEME.Bg
	openBtn.BorderSizePixel = 0
	openBtn.Image = toAssetId(options.OpenIcon or "rbxassetid://858981815")
	openBtn.Visible = false
	openBtn.ZIndex = 60
	openBtn.Parent = gui
	Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)

	local openStroke = Instance.new("UIStroke")
	openStroke.Name = "OpenStroke"
	openStroke.Thickness = 2
	openStroke.Color = options.OpenStrokeColor or THEME.Accent
	openStroke.Enabled = (options.OpenStrokeEnabled ~= false)
	openStroke.Parent = openBtn

	addRipple(openBtn, THEME.ActiveTab)
	makeDraggable(openBtn, openBtn)
	self.OpenButton = openBtn
	self.OpenStroke = openStroke

	-- MainFrame
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.BackgroundColor3 = THEME.Bg
	mainFrame.BorderSizePixel = 0
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = options.Position or UDim2.new(0.5, 8, 0.5, -16)
	mainFrame.Size = UDim2.fromOffset(self.MinSize.X, self.MinSize.Y)
	mainFrame.ClipsDescendants = false
	mainFrame.Parent = gui
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 2)
	self.MainFrame = mainFrame

	-- Icon-only TabBar with ScrollingFrame
	local tabBar = Instance.new("ScrollingFrame")
	tabBar.Name = "TabBar"
	tabBar.AnchorPoint = Vector2.new(1, 0.5)
	tabBar.Position = UDim2.new(0, -6, 0.5, 0)
	tabBar.Size = UDim2.fromOffset(40, 156)
	tabBar.BackgroundColor3 = THEME.TabBarBg
	tabBar.BorderSizePixel = 0
	tabBar.ScrollBarThickness = 2
	tabBar.CanvasSize = UDim2.fromOffset(0, 0)
	tabBar.Parent = mainFrame
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 4)
	self.TabBar = tabBar

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.Parent = tabBar
	tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		tabBar.CanvasSize = UDim2.fromOffset(0, tabLayout.AbsoluteContentSize.Y + 12)
	end)

	-- TitleHolder
	local titleHolder = Instance.new("Frame")
	titleHolder.Name = "TitleHolder"
	titleHolder.BackgroundTransparency = 1
	titleHolder.Position = UDim2.fromOffset(12, 10)
	titleHolder.Size = UDim2.new(1, -50, 0, 34)
	titleHolder.Parent = mainFrame
	self.TitleHolder = titleHolder

	-- DragBar (single-finger safe)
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

	-- CloseButton
	local closeBtn = Instance.new("ImageButton")
	closeBtn.Name = "CloseButton"
	closeBtn.BackgroundTransparency = 1
	closeBtn.BorderSizePixel = 0
	closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	closeBtn.Position = UDim2.new(1, -18, 0, 22)
	closeBtn.Rotation = -180
	closeBtn.Size = UDim2.fromOffset(20, 20)
	closeBtn.Image = "rbxassetid://135341415849911"
	closeBtn.Parent = mainFrame
	addRipple(closeBtn, Color3.fromRGB(255, 90, 90))
	closeBtn.MouseButton1Click:Connect(function()
		self:SetOpen(false)
	end)

	openBtn.MouseButton1Click:Connect(function()
		self:SetOpen(true)
	end)

	-- ReSize handle (single-finger safe)
	local resizeBtn = Instance.new("ImageButton")
	resizeBtn.Name = "ReSize"
	resizeBtn.BackgroundTransparency = 1
	resizeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	resizeBtn.Position = UDim2.new(0.95, 0, 0.935, 0)
	resizeBtn.Size = UDim2.fromOffset(27, 27)
	resizeBtn.ZIndex = 20
	resizeBtn.Parent = mainFrame

	local dotOffsets = {
		{ 0.5, 9, 0.6 }, { 0.5, 9, 0.435 }, { 0.5, 9, 0.79 },
		{ 0.5, 4, 0.785 }, { 0.5, -1, 0.785 }, { 0.5, 4, 0.605 },
	}
	for i, d in ipairs(dotOffsets) do
		local dot = Instance.new("Frame")
		dot.Name = "Dot" .. i
		dot.BackgroundColor3 = THEME.Text
		dot.BorderSizePixel = 0
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(d[1], d[2], d[3], 0)
		dot.Size = UDim2.fromOffset(2, 2)
		dot.Parent = resizeBtn
	end

	local resizeInput = nil
	local resizeStart, startSize
	resizeBtn.InputBegan:Connect(function(input)
		if resizeInput ~= nil or not isPrimaryInput(input) then
			return
		end
		resizeInput = input
		resizeStart = input.Position
		startSize = mainFrame.Size
	end)
	UserInputService.InputChanged:Connect(function(input)
		if resizeInput == nil or input ~= resizeInput then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - resizeStart
			local w = math.clamp(startSize.X.Offset + delta.X, self.MinSize.X, self.MaxSize.X)
			local h = math.clamp(startSize.Y.Offset + delta.Y, self.MinSize.Y, self.MaxSize.Y)
			mainFrame.Size = UDim2.fromOffset(w, h)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == resizeInput then
			resizeInput = nil
		end
	end)

	-- Content ScrollingFrame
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
	self:SetTitle(options.Title or "Net<858981815:r=15:>rk")
	return self
end

function Network:ConfigureOpenButton(opts)
	opts = opts or {}
	if opts.Icon then
		self.OpenButton.Image = toAssetId(opts.Icon)
	end
	if opts.Position then
		self.OpenButton.Position = opts.Position
	end
	if opts.Size then
		self.OpenButton.Size = opts.Size
	end
	if opts.BackgroundColor then
		self.OpenButton.BackgroundColor3 = opts.BackgroundColor
	end
	if opts.StrokeEnabled ~= nil then
		self.OpenStroke.Enabled = opts.StrokeEnabled
	end
	if opts.StrokeColor then
		self.OpenStroke.Color = opts.StrokeColor
	end
	if opts.StrokeThickness then
		self.OpenStroke.Thickness = opts.StrokeThickness
	end
end

function Network:SetOpen(open)
	if open == self.IsOpen then
		return
	end
	self.IsOpen = open

	local main = self.MainFrame
	local openBtn = self.OpenButton

	if not open then
		self._savedSize = main.Size
		if self.ColorPickerFrame then
			self.ColorPickerFrame.Visible = false
		end
		local anim = tween(main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(4, 4),
			Rotation = 120,
			BackgroundTransparency = 1,
		})
		anim.Completed:Connect(function()
			if not self.IsOpen then
				main.Visible = false
				openBtn.Visible = true
				local targetSz = openBtn.Size
				openBtn.Size = UDim2.fromOffset(8, 8)
				tween(openBtn, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = targetSz,
				})
			end
		end)
	else
		local targetSize = self._savedSize or UDim2.fromOffset(self.MinSize.X, self.MinSize.Y)
		openBtn.Visible = false
		main.Size = UDim2.fromOffset(4, 4)
		main.Rotation = -120
		main.BackgroundTransparency = 1
		main.Visible = true
		tween(main, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = targetSize,
			Rotation = 0,
			BackgroundTransparency = 0,
		})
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

	-- Current selected color swatch right before Hex TextBox
	local currentSwatch = Instance.new("Frame")
	currentSwatch.Position = UDim2.fromOffset(10, 122)
	currentSwatch.Size = UDim2.fromOffset(24, 24)
	currentSwatch.BackgroundColor3 = Color3.new(1, 1, 1)
	currentSwatch.BorderSizePixel = 2
	currentSwatch.BorderColor3 = THEME.Text
	currentSwatch.ZIndex = 42
	currentSwatch.Parent = picker
	Instance.new("UICorner", currentSwatch).CornerRadius = UDim.new(0, 3)

	local hexBox = Instance.new("TextBox")
	hexBox.Position = UDim2.fromOffset(40, 122)
	hexBox.Size = UDim2.fromOffset(180, 24)
	hexBox.BackgroundColor3 = THEME.BoxBg
	hexBox.BorderSizePixel = 0
	hexBox.ClearTextOnFocus = false
	hexBox.Font = Enum.Font.GothamMedium
	hexBox.Text = "#FFFFFF"
	hexBox.TextColor3 = THEME.Text
	hexBox.TextSize = 14
	hexBox.ZIndex = 41
	hexBox.Parent = picker
	Instance.new("UICorner", hexBox).CornerRadius = UDim.new(0, 3)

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
		currentSwatch = currentSwatch, hexBox = hexBox,
	}

	local pickMode = nil -- "sv" | "hue" | nil
	local activePickInput = nil

	local function updateFromInput(pos)
		if not self._pickerState then return end
		if pickMode == "sv" then
			local s = math.clamp((pos.X - svBtn.AbsolutePosition.X) / math.max(1, svBtn.AbsoluteSize.X), 0, 1)
			local v = 1 - math.clamp((pos.Y - svBtn.AbsolutePosition.Y) / math.max(1, svBtn.AbsoluteSize.Y), 0, 1)
			self._pickerState.setHSV(self._pickerState.h, s, v, true)
		elseif pickMode == "hue" then
			local h = math.clamp((pos.Y - hueBtn.AbsolutePosition.Y) / math.max(1, hueBtn.AbsoluteSize.Y), 0, 1)
			self._pickerState.setHSV(h, self._pickerState.s, self._pickerState.v, true)
		end
	end

	svBtn.InputBegan:Connect(function(i)
		if activePickInput == nil and isPrimaryInput(i) and self._pickerState then
			activePickInput = i
			pickMode = "sv"
			updateFromInput(i.Position)
		end
	end)
	hueBtn.InputBegan:Connect(function(i)
		if activePickInput == nil and isPrimaryInput(i) and self._pickerState then
			activePickInput = i
			pickMode = "hue"
			updateFromInput(i.Position)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if activePickInput ~= nil and i == activePickInput then
			updateFromInput(i.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i == activePickInput then
			activePickInput = nil
			pickMode = nil
		end
	end)

	hexBox.FocusLost:Connect(function()
		if not self._pickerState then return end
		local parsed = hexToColor(hexBox.Text)
		if parsed then
			local h, s, v = parsed:ToHSV()
			self._pickerState.setHSV(h, s, v, true)
		else
			hexBox.Text = colorToHex(self._pickerState.current)
		end
	end)

	okBtn.MouseButton1Click:Connect(function()
		local st = self._pickerState
		if not st then return end
		if st.onConfirm then
			st.onConfirm(st.current)
		end
		picker.Visible = false
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		local st = self._pickerState
		if not st then return end
		if st.lockOnCancel then
			-- Keep the picked color locked without reverting
			if st.onConfirm then
				st.onConfirm(st.current)
			end
		else
			-- Revert to initial color
			if st.onRevert then
				st.onRevert(st.initial)
			end
			if st.cancelBehavior == "notify" and st.onCancel then
				st.onCancel(st.initial)
			end
		end
		picker.Visible = false
	end)
end

function Network:OpenColorPicker(opts)
	opts = opts or {}
	local initialColor = opts.InitialColor or Color3.new(1, 1, 1)
	local picker = self.ColorPickerFrame
	local ui = self._pickerUI
	local h, s, v = initialColor:ToHSV()

	local state = {
		initial = initialColor,
		current = initialColor,
		h = h, s = s, v = v,
		cancelBehavior = opts.CancelBehavior or "revert", -- "revert" | "notify"
		lockOnCancel = opts.LockOnCancel == true,
		onLive = opts.OnLive,
		onConfirm = opts.OnConfirm,
		onRevert = opts.OnRevert,
		onCancel = opts.OnCancel,
	}

	function state.setHSV(nh, ns, nv, fireLive)
		state.h, state.s, state.v = nh, ns, nv
		local col = Color3.fromHSV(nh, ns, nv)
		state.current = col
		ui.svBtn.BackgroundColor3 = Color3.fromHSV(nh, 1, 1)
		ui.svCursor.Position = UDim2.fromScale(ns, 1 - nv)
		ui.hueCursor.Position = UDim2.new(0.5, 0, nh, 0)
		ui.currentSwatch.BackgroundColor3 = col
		ui.hexBox.Text = colorToHex(col)
		if fireLive and state.onLive then
			state.onLive(col)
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
	local iconAsset = toAssetId(options.Icon or "rbxassetid://858981815")

	local container = Instance.new("Frame")
	container.Name = "Tab_" .. tostring(#self.Tabs + 1)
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

	local tabBtn = Instance.new("ImageButton")
	tabBtn.Name = "TabIcon_" .. tostring(#self.Tabs + 1)
	tabBtn.Size = UDim2.fromOffset(32, 32)
	tabBtn.BackgroundColor3 = THEME.Bg
	tabBtn.BackgroundTransparency = 0.25
	tabBtn.BorderSizePixel = 0
	tabBtn.Image = iconAsset
	tabBtn.ImageColor3 = THEME.Muted
	tabBtn.Parent = self.TabBar
	Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 4)
	addRipple(tabBtn, THEME.ActiveTab)

	local tabApi = { _lib = self, Container = container, Button = tabBtn }

	function tabApi:Select()
		for _, t in ipairs(self._lib.Tabs) do
			t.Container.Visible = false
			tween(t.Button, TweenInfo.new(0.2), { ImageColor3 = THEME.Muted, BackgroundTransparency = 0.25 })
		end
		container.Visible = true
		tween(tabBtn, TweenInfo.new(0.2), { ImageColor3 = THEME.ActiveTab, BackgroundTransparency = 0 })
		self._lib.ActiveTab = container
		self._lib.Content.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 14)
	end

	tabBtn.MouseButton1Click:Connect(function()
		tabApi:Select()
	end)

	function tabApi:AddDiscordCard(opts)
		opts = opts or {}
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -8, 0, 92)
		card.BackgroundColor3 = THEME.DiscordBg
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.Parent = container
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 5)

		local banner = Instance.new("ImageLabel")
		banner.Size = UDim2.new(1, 0, 0, 32)
		banner.BackgroundColor3 = opts.BannerColor or THEME.DiscordAccent
		banner.BorderSizePixel = 0
		banner.ScaleType = Enum.ScaleType.Crop
		banner.Image = opts.Banner and toAssetId(opts.Banner) or ""
		banner.Parent = card

		local avatar = Instance.new("ImageLabel")
		avatar.Position = UDim2.fromOffset(10, 20)
		avatar.Size = UDim2.fromOffset(42, 42)
		avatar.BackgroundColor3 = THEME.TabBarBg
		avatar.BorderSizePixel = 2
		avatar.BorderColor3 = THEME.DiscordBg
		avatar.Image = opts.Avatar and toAssetId(opts.Avatar) or ""
		avatar.Parent = card
		Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(58, 38)
		nameLbl.Size = UDim2.new(1, -66, 0, 20)
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.Text = opts.Name or "Discord"
		nameLbl.TextColor3 = THEME.Text
		nameLbl.TextSize = 14
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local copyBtn = Instance.new("TextButton")
		copyBtn.AnchorPoint = Vector2.new(1, 1)
		copyBtn.Position = UDim2.new(1, -8, 1, -8)
		copyBtn.Size = UDim2.fromOffset(76, 20)
		copyBtn.BackgroundColor3 = THEME.DiscordAccent
		copyBtn.BorderSizePixel = 0
		copyBtn.Font = Enum.Font.GothamBold
		copyBtn.Text = opts.ButtonText or "Copy Invite"
		copyBtn.TextColor3 = THEME.Text
		copyBtn.TextSize = 11
		copyBtn.Parent = card
		Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 4)
		addRipple(copyBtn, THEME.Text)

		local invite = opts.Invite or "discord.gg/network"
		copyBtn.MouseButton1Click:Connect(function()
			if typeof(setclipboard) == "function" then
				setclipboard(invite)
			end
			copyBtn.Text = "Copied!"
			task.delay(1.2, function()
				copyBtn.Text = opts.ButtonText or "Copy Invite"
			end)
		end)

		return {
			SetBanner = function(asset) banner.Image = toAssetId(asset) end,
			SetBannerColor = function(col) banner.BackgroundColor3 = col end,
		}
	end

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

		local track = Instance.new("Frame")
		track.BackgroundColor3 = THEME.Text
		track.BorderSizePixel = 0
		track.Position = UDim2.new(0, 6, 0, 32)
		track.Size = UDim2.new(1, -12, 0, 7)
		track.Parent = row
		Instance.new("UICorner", track)

		local fill = Instance.new("Frame")
		fill.AnchorPoint = Vector2.new(0, 0.5)
		fill.Position = UDim2.new(0, 0, 0.5, 0)
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = THEME.SliderFill
		fill.BorderSizePixel = 0
		fill.Parent = track
		Instance.new("UICorner", fill)

		local dot = Instance.new("Frame")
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

		local slideInput = nil
		local function updateFromX(x)
			setAlpha((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), true)
		end

		track.InputBegan:Connect(function(i)
			if slideInput == nil and isPrimaryInput(i) then
				slideInput = i
				updateFromX(i.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if slideInput ~= nil and i == slideInput then
				updateFromX(i.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i == slideInput then
				slideInput = nil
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
			self._lib:OpenColorPicker({
				InitialColor = current,
				CancelBehavior = opts.CancelBehavior or "revert",
				LockOnCancel = opts.LockOnCancel == true,
				OnLive = function(col)
					swatch.BackgroundColor3 = col
					if opts.Callback then opts.Callback(col) end
				end,
				OnConfirm = function(col)
					current = col
					swatch.BackgroundColor3 = col
					if opts.OnConfirm then opts.OnConfirm(col) end
				end,
				OnRevert = function(col)
					swatch.BackgroundColor3 = col
					if opts.Callback then opts.Callback(col) end
				end,
				OnCancel = opts.OnCancel,
			})
		end)
	end

	table.insert(self.Tabs, tabApi)
	if #self.Tabs == 1 then
		tabApi:Select()
	end
	return tabApi
end

return Network
