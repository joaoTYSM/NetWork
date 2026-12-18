-- Network UI Library (Fixed - No Minimize, Exact Title Icon Gap, Detached ColorPicker)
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

local function makeDraggable(handle, target)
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
		local anim = tween(ripple, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(maxDim, maxDim),
			BackgroundTransparency = 1,
		})
		anim.Completed:Connect(function()
			ripple:Destroy()
		end)
	end)
end

local function toAssetId(v)
	if typeof(v) == "number" then
		return "rbxassetid://" .. tostring(v)
	end
	if tostring(v):match("^%d+$") then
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

	self.MinSize = options.MinSize or Vector2.new(280, 200)
	self.MaxSize = options.MaxSize or Vector2.new(540, 420)
	self.Tabs = {}
	self.ActiveTab = nil
	self.TabsExpanded = false

	local gui = Instance.new("ScreenGui")
	gui.Name = "NetWork"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = PlayerGui
	self.Gui = gui

	-- MainFrame anchored at original origin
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

	-- Title container (exact measured width for inline <id:r=deg:> icon)
	local titleHolder = Instance.new("Frame")
	titleHolder.Name = "TitleHolder"
	titleHolder.BackgroundTransparency = 1
	titleHolder.Position = UDim2.fromOffset(14, 10)
	titleHolder.Size = UDim2.new(1, -56, 0, 34)
	titleHolder.Parent = mainFrame
	self.TitleHolder = titleHolder

	-- Drag handle on top bar
	local dragBar = Instance.new("Frame")
	dragBar.Name = "DragBar"
	dragBar.BackgroundTransparency = 1
	dragBar.Position = UDim2.fromOffset(0, 0)
	dragBar.Size = UDim2.new(1, -38, 0, 42)
	dragBar.Parent = mainFrame
	makeDraggable(dragBar, mainFrame)

	-- CloseButton (X) - hides GUI without minimizing to a floating icon
	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.BackgroundTransparency = 1
	closeBtn.BorderSizePixel = 0
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -10, 0, 8)
	closeBtn.Size = UDim2.fromOffset(28, 28)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Text = "×"
	closeBtn.TextColor3 = THEME.Text
	closeBtn.TextSize = 28
	closeBtn.Parent = mainFrame
	addRipple(closeBtn, Color3.fromRGB(255, 90, 90))
	closeBtn.MouseButton1Click:Connect(function()
		self:SetVisible(false)
	end)

	-- Collapsible Tabs Drawer on the left (matching screenshot)
	local tabDrawerClip = Instance.new("Frame")
	tabDrawerClip.Name = "TabDrawerClip"
	tabDrawerClip.AnchorPoint = Vector2.new(1, 0.5)
	tabDrawerClip.Position = UDim2.new(0, -28, 0.5, 0)
	tabDrawerClip.Size = UDim2.fromOffset(0, 128)
	tabDrawerClip.BackgroundTransparency = 1
	tabDrawerClip.ClipsDescendants = true
	tabDrawerClip.Parent = mainFrame

	local tabList = Instance.new("ScrollingFrame")
	tabList.Name = "TabList"
	tabList.Position = UDim2.fromOffset(116, 0)
	tabList.Size = UDim2.fromOffset(116, 128)
	tabList.BackgroundColor3 = THEME.DrawerBg
	tabList.BorderSizePixel = 0
	tabList.ScrollBarThickness = 3
	tabList.CanvasSize = UDim2.fromOffset(0, 0)
	tabList.Parent = tabDrawerClip
	Instance.new("UICorner", tabList).CornerRadius = UDim.new(0, 4)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabList
	tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		tabList.CanvasSize = UDim2.fromOffset(0, tabLayout.AbsoluteContentSize.Y + 8)
	end)
	self.TabList = tabList

	local tabArrow = Instance.new("TextButton")
	tabArrow.Name = "TabToggleArrow"
	tabArrow.AnchorPoint = Vector2.new(1, 0.5)
	tabArrow.Position = UDim2.new(0, -4, 0.5, 0)
	tabArrow.Size = UDim2.fromOffset(22, 42)
	tabArrow.BackgroundColor3 = THEME.DrawerBg
	tabArrow.BorderSizePixel = 0
	tabArrow.Font = Enum.Font.GothamBold
	tabArrow.Text = "<"
	tabArrow.TextColor3 = THEME.Text
	tabArrow.TextSize = 16
	tabArrow.Parent = mainFrame
	Instance.new("UICorner", tabArrow).CornerRadius = UDim.new(0, 4)

	tabArrow.MouseButton1Click:Connect(function()
		self.TabsExpanded = not self.TabsExpanded
		if self.TabsExpanded then
			tabArrow.Text = ">"
			tween(tabDrawerClip, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(116, 128),
			})
			tween(tabList, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(0, 0),
			})
		else
			tabArrow.Text = "<"
			tween(tabDrawerClip, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
				Size = UDim2.fromOffset(0, 128),
			})
			tween(tabList, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(116, 0),
			})
		end
	end)

	-- ReSize handle (6 dots)
	local resizeBtn = Instance.new("ImageButton")
	resizeBtn.Name = "ReSize"
	resizeBtn.BackgroundTransparency = 1
	resizeBtn.AnchorPoint = Vector2.new(1, 1)
	resizeBtn.Position = UDim2.new(1, -6, 1, -6)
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

	local resizing = false
	local resizeStart, startSize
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

	-- Content ScrollingFrame
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(12, 48)
	content.Size = UDim2.new(1, -24, 1, -56)
	content.ScrollBarThickness = 5
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.Parent = mainFrame
	self.Content = content

	-- Detached ColorPicker (OUTSIDE ScrollingFrame, under ScreenGui)
	self:_buildDetachedColorPicker()

	self:SetTitle(options.Title or "Net<858981815:r=17:>rk")
	return self
end

function Network:SetVisible(visible)
	self.MainFrame.Visible = visible
	if not visible then
		self.ColorPickerFrame.Visible = false
	end
end

-- Exact measured title parser: "Net<123456789:r=17:>rk"
function Network:SetTitle(raw)
	for _, child in ipairs(self.TitleHolder:GetChildren()) do
		child:Destroy()
	end

	local font = Enum.Font.GothamMedium
	local textSize = 30
	local cursorX = 0

	local function addTextSegment(txt)
		if txt == "" then
			return
		end
		local measured = TextService:GetTextSize(txt, textSize, font, Vector2.new(1000, 40))
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(cursorX, 0)
		lbl.Size = UDim2.fromOffset(measured.X + 2, 34)
		lbl.Font = font
		lbl.Text = txt
		lbl.TextColor3 = THEME.Text
		lbl.TextSize = textSize
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = self.TitleHolder
		cursorX += measured.X
	end

	local pos = 1
	while pos <= #raw do
		local s, e, id, rot = raw:find("<(%d+):r=([%-]?%d+):>", pos)
		if not s then
			addTextSegment(raw:sub(pos))
			break
		end
		addTextSegment(raw:sub(pos, s - 1))

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromOffset(cursorX + 2, 18)
		icon.Size = UDim2.fromOffset(24, 24)
		icon.Rotation = tonumber(rot) or 0
		icon.Image = toAssetId(id)
		icon.Parent = self.TitleHolder
		cursorX += 28
		pos = e + 1
	end
end

-- Detached ColorPicker window (outside ScrollingFrame)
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

	local satGrad = Instance.new("UIGradient")
	satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
	satGrad.Transparency = NumberSequence.new(0, 1)
	satGrad.Parent = svBtn

	local valOverlay = Instance.new("Frame")
	valOverlay.Size = UDim2.fromScale(1, 1)
	valOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
	valOverlay.BorderSizePixel = 0
	valOverlay.ZIndex = 42
	valOverlay.Parent = svBtn
	local valGrad = Instance.new("UIGradient")
	valGrad.Rotation = 90
	valGrad.Transparency = NumberSequence.new(1, 0)
	valGrad.Parent = valOverlay

	local hueBtn = Instance.new("ImageButton")
	hueBtn.Position = UDim2.fromOffset(198, 10)
	hueBtn.Size = UDim2.fromOffset(22, 104)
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

	local hexBox = Instance.new("TextBox")
	hexBox.Position = UDim2.fromOffset(10, 122)
	hexBox.Size = UDim2.fromOffset(210, 24)
	hexBox.BackgroundColor3 = THEME.BoxBg
	hexBox.BorderSizePixel = 0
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

	self._pickerUI = { svBtn = svBtn, hueBtn = hueBtn, hexBox = hexBox, okBtn = okBtn, cancelBtn = cancelBtn }

	local pickSV, pickHue = false, false
	svBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 and self._pickerState then
			pickSV = true
			local s = math.clamp((i.Position.X - svBtn.AbsolutePosition.X) / math.max(1, svBtn.AbsoluteSize.X), 0, 1)
			local v = 1 - math.clamp((i.Position.Y - svBtn.AbsolutePosition.Y) / math.max(1, svBtn.AbsoluteSize.Y), 0, 1)
			self._pickerState.setHSV(self._pickerState.h, s, v, true)
		end
	end)
	hueBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 and self._pickerState then
			pickHue = true
			local h = math.clamp((i.Position.Y - hueBtn.AbsolutePosition.Y) / math.max(1, hueBtn.AbsoluteSize.Y), 0, 1)
			self._pickerState.setHSV(h, self._pickerState.s, self._pickerState.v, true)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			pickSV, pickHue = false, false
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement and self._pickerState then
			if pickSV then
				local s = math.clamp((i.Position.X - svBtn.AbsolutePosition.X) / math.max(1, svBtn.AbsoluteSize.X), 0, 1)
				local v = 1 - math.clamp((i.Position.Y - svBtn.AbsolutePosition.Y) / math.max(1, svBtn.AbsoluteSize.Y), 0, 1)
				self._pickerState.setHSV(self._pickerState.h, s, v, true)
			elseif pickHue then
				local h = math.clamp((i.Position.Y - hueBtn.AbsolutePosition.Y) / math.max(1, hueBtn.AbsoluteSize.Y), 0, 1)
				self._pickerState.setHSV(h, self._pickerState.s, self._pickerState.v, true)
			end
		end
	end)

	hexBox.FocusLost:Connect(function()
		if not self._pickerState then
			return
		end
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
		ui.hexBox.Text = colorToHex(col)
		if fireLive and onLive then
			onLive(col)
		end
	end

	self._pickerState = state
	state.setHSV(h, s, v, false)

	local mainAbsPos = self.MainFrame.AbsolutePosition
	local mainAbsSize = self.MainFrame.AbsoluteSize
	local targetX = mainAbsPos.X + mainAbsSize.X + 10
	local targetY = mainAbsPos.Y

	-- Slide out smoothly from behind the right edge of MainFrame
	picker.Position = UDim2.fromOffset(mainAbsPos.X + mainAbsSize.X - 40, targetY)
	picker.Size = UDim2.fromOffset(0, 212)
	picker.Visible = true
	tween(picker, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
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
		btn.Text = opts.Text or "Button"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-34, -3)
		icon.Size = UDim2.fromOffset(28, 28)
		icon.Image = toAssetId(opts.Icon or "rbxassetid://73150290628782")
		icon.Parent = btn

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			if opts.Callback then
				opts.Callback()
			end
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
		icon.Size = UDim2.fromOffset(28, 28)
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
		mark.TextSize = 22
		mark.TextTransparency = state and 0 or 1
		mark.Parent = box

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			state = not state
			tween(mark, TweenInfo.new(0.15), { TextTransparency = state and 0 or 1 })
			if opts.Callback then
				opts.Callback(state)
			end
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
		fill.BackgroundColor3 = THEME.SliderFill
		fill.BorderSizePixel = 0
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.Parent = track
		Instance.new("UICorner", fill)

		local dot = Instance.new("Frame")
		dot.BackgroundColor3 = THEME.Text
		dot.BorderSizePixel = 0
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0, 0, 0.5, 0)
		dot.Size = UDim2.fromOffset(18, 18)
		dot.ZIndex = 2
		dot.Parent = track
		Instance.new("UICorner", dot).CornerRadius = UDim.new(0, 60)

		local function setAlpha(a, fire)
			a = math.clamp(a, 0, 1)
			val = math.floor((minVal + (maxVal - minVal) * a) + 0.5)
			fill.Size = UDim2.new(a, 0, 1, 0)
			dot.Position = UDim2.new(a, 0, 0.5, 0)
			lbl.Text = (opts.Text or "Slider") .. ": " .. tostring(val)
			if fire and opts.Callback then
				opts.Callback(val)
			end
		end

		local sliding = false
		track.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				sliding = true
				setAlpha((i.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), true)
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				sliding = false
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then
				setAlpha((i.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), true)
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
		box.Size = UDim2.fromOffset(24, 22)
		box.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 0.99
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Font = Enum.Font.GothamMedium
		lbl.Text = key.Name:sub(1, 1):lower()
		lbl.TextColor3 = THEME.Text
		lbl.TextSize = 16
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
				if opts.Changed then
					opts.Changed(key)
				end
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
					if opts.Callback then
						opts.Callback(col)
					end
				end,
				function(col)
					current = col
					swatch.BackgroundColor3 = col
					if opts.OnConfirm then
						opts.OnConfirm(col)
					end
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
