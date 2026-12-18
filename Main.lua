-- Network UI Library (Host as raw Lua for loadstring(game:HttpGet(...))())
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Network = {}
Network.__index = Network

local THEME = {
	Bg = Color3.fromRGB(41, 42, 69),
	Accent = Color3.fromRGB(13, 153, 255),
	ActiveTab = Color3.fromRGB(125, 130, 255),
	SliderFill = Color3.fromRGB(167, 155, 255),
	BoxBg = Color3.fromRGB(54, 53, 53),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(170, 174, 200),
	CheckGreen = Color3.fromRGB(7, 255, 0),
	DrawerBg = Color3.fromRGB(33, 34, 58),
}

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function makeDraggable(dragHandle, targetFrame, onMoved)
	local dragging = false
	local dragStart, startPos

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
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
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
			if onMoved then
				onMoved(targetFrame.Position)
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
		local relX = math.clamp(input.Position.X - absPos.X, 0, absSize.X)
		local relY = math.clamp(input.Position.Y - absPos.Y, 0, absSize.Y)

		local ripple = Instance.new("Frame")
		ripple.Name = "Ripple"
		ripple.AnchorPoint = Vector2.new(0.5, 0.5)
		ripple.Position = UDim2.fromOffset(relX, relY)
		ripple.Size = UDim2.fromOffset(0, 0)
		ripple.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
		ripple.BackgroundTransparency = 0.65
		ripple.BorderSizePixel = 0
		ripple.ZIndex = (button.ZIndex or 1) + 5
		ripple.Parent = button

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = ripple

		local maxDim = math.max(absSize.X, absSize.Y) * 2.4
		local anim = tween(ripple, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(maxDim, maxDim),
			BackgroundTransparency = 1,
		})
		anim.Completed:Connect(function()
			ripple:Destroy()
		end)
	end)
end

-- Parses "Net<123456789:r=17:>rk" into clean text + icon specs
local function parseTitleMarkup(raw)
	local icons = {}
	local clean = raw:gsub("<(%d+):r=([%-]?%d+):>", function(id, rot)
		local index = #icons + 1
		table.insert(icons, {
			id = "rbxassetid://" .. id,
			rotation = tonumber(rot) or 0,
			markerIndex = index,
		})
		return "    "
	end)
	return clean, icons
end

function Network.new(options)
	options = options or {}
	local self = setmetatable({}, Network)

	self.TitleText = options.Title or "Net<858981815:r=15:>rk"
	self.OpenIcon = options.OpenIcon or "rbxassetid://858981815"
	self.MinSize = options.MinSize or Vector2.new(259, 190)
	self.MaxSize = options.MaxSize or Vector2.new(520, 420)
	self.IsOpen = true
	self.Tabs = {}
	self.ActiveTab = nil
	self.TabsExpanded = false

	local gui = Instance.new("ScreenGui")
	gui.Name = "NetWork"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = PlayerGui
	self.Gui = gui

	-- Floating Open Button (appears when MainFrame collapses)
	local openBtn = Instance.new("ImageButton")
	openBtn.Name = "OpenButton"
	openBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	openBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
	openBtn.Size = UDim2.fromOffset(48, 48)
	openBtn.BackgroundColor3 = THEME.Bg
	openBtn.BackgroundTransparency = 0
	openBtn.BorderSizePixel = 0
	openBtn.Image = self.OpenIcon
	openBtn.Visible = false
	openBtn.ZIndex = 50
	openBtn.Parent = gui
	self.OpenButton = openBtn

	local openCorner = Instance.new("UICorner")
	openCorner.CornerRadius = UDim.new(0, 10)
	openCorner.Parent = openBtn

	addRipple(openBtn, THEME.ActiveTab)
	makeDraggable(openBtn, openBtn)

	-- MainFrame (faithful to original Kyo GUI)
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.BackgroundColor3 = THEME.Bg
	mainFrame.BorderSizePixel = 0
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.new(0.5, 8, 0.5, -16)
	mainFrame.Size = UDim2.fromOffset(self.MinSize.X, self.MinSize.Y)
	mainFrame.ClipsDescendants = false
	mainFrame.Parent = gui
	self.MainFrame = mainFrame

	local mainCorner = Instance.new("UICorner")
	mainCorner.CornerRadius = UDim.new(0, 2)
	mainCorner.Parent = mainFrame

	-- Title
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.BorderSizePixel = 0
	titleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	titleLabel.Position = UDim2.new(0.5, -54, 0.5, -72)
	titleLabel.Size = UDim2.new(0, 140, 0, 22)
	titleLabel.Font = Enum.Font.GothamMedium
	titleLabel.TextColor3 = THEME.Text
	titleLabel.TextSize = 30
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = mainFrame
	self.TitleLabel = titleLabel

	self.TitleIcons = {}
	self:SetTitle(self.TitleText)

	-- Drag handle over top bar
	local dragBar = Instance.new("Frame")
	dragBar.Name = "DragBar"
	dragBar.BackgroundTransparency = 1
	dragBar.Position = UDim2.fromOffset(0, 0)
	dragBar.Size = UDim2.new(1, -34, 0, 34)
	dragBar.Parent = mainFrame
	makeDraggable(dragBar, mainFrame)

	-- CloseButton
	local closeBtn = Instance.new("ImageButton")
	closeBtn.Name = "CloseButton"
	closeBtn.BackgroundTransparency = 1
	closeBtn.BorderSizePixel = 0
	closeBtn.AnchorPoint = Vector2.new(0.4, 0.7)
	closeBtn.Position = UDim2.new(1, -18, 0, 22)
	closeBtn.Rotation = -180
	closeBtn.Size = UDim2.fromOffset(20, 20)
	closeBtn.Image = "rbxassetid://135341415849911"
	closeBtn.Parent = mainFrame
	addRipple(closeBtn, Color3.fromRGB(255, 90, 90))

	-- Collapsible Tabs Drawer (slides out from side arrow)
	local tabArrow = Instance.new("TextButton")
	tabArrow.Name = "TabToggleArrow"
	tabArrow.AnchorPoint = Vector2.new(0, 0.5)
	tabArrow.Position = UDim2.new(1, 2, 0.5, -45)
	tabArrow.Size = UDim2.fromOffset(22, 34)
	tabArrow.BackgroundColor3 = THEME.DrawerBg
	tabArrow.BorderSizePixel = 0
	tabArrow.Font = Enum.Font.GothamBold
	tabArrow.Text = ">"
	tabArrow.TextColor3 = THEME.Text
	tabArrow.TextSize = 16
	tabArrow.Parent = mainFrame
	Instance.new("UICorner", tabArrow).CornerRadius = UDim.new(0, 4)

	local tabDrawerClip = Instance.new("Frame")
	tabDrawerClip.Name = "TabDrawerClip"
	tabDrawerClip.Position = UDim2.new(1, 26, 0, 8)
	tabDrawerClip.Size = UDim2.new(0, 0, 1, -16)
	tabDrawerClip.BackgroundTransparency = 1
	tabDrawerClip.ClipsDescendants = true
	tabDrawerClip.Parent = mainFrame

	local tabDrawer = Instance.new("ScrollingFrame")
	tabDrawer.Name = "TabList"
	tabDrawer.Size = UDim2.new(0, 118, 1, 0)
	tabDrawer.Position = UDim2.fromOffset(-118, 0)
	tabDrawer.BackgroundColor3 = THEME.DrawerBg
	tabDrawer.BorderSizePixel = 0
	tabDrawer.ScrollBarThickness = 3
	tabDrawer.CanvasSize = UDim2.fromOffset(0, 0)
	tabDrawer.Parent = tabDrawerClip
	Instance.new("UICorner", tabDrawer).CornerRadius = UDim.new(0, 4)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabDrawer

	tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		tabDrawer.CanvasSize = UDim2.fromOffset(0, tabLayout.AbsoluteContentSize.Y + 8)
	end)

	tabArrow.MouseButton1Click:Connect(function()
		self.TabsExpanded = not self.TabsExpanded
		if self.TabsExpanded then
			tabArrow.Text = "<"
			tween(tabDrawerClip, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, 118, 1, -16),
			})
			tween(tabDrawer, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(0, 0),
			})
		else
			tabArrow.Text = ">"
			tween(tabDrawerClip, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
				Size = UDim2.new(0, 0, 1, -16),
			})
			tween(tabDrawer, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(-118, 0),
			})
		end
	end)

	-- ReSize handle + 6 original dots
	local resizeBtn = Instance.new("ImageButton")
	resizeBtn.Name = "ReSize"
	resizeBtn.BackgroundTransparency = 1
	resizeBtn.BorderSizePixel = 0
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
			local newW = math.clamp(startSize.X.Offset + delta.X, self.MinSize.X, self.MaxSize.X)
			local newH = math.clamp(startSize.Y.Offset + delta.Y, self.MinSize.Y, self.MaxSize.Y)
			mainFrame.Size = UDim2.fromOffset(newW, newH)
			self:_syncContentLayout()
		end
	end)

	-- Content ScrollingFrame
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.new(0.5, 1, 0.5, 17)
	content.Size = UDim2.new(1, 4, 1, -33)
	content.ScrollBarThickness = 6
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.Parent = mainFrame
	self.Content = content

	-- Black-hole close / expand wiring
	closeBtn.MouseButton1Click:Connect(function()
		self:Toggle(false)
	end)

	openBtn.MouseButton1Click:Connect(function()
		self:Toggle(true)
	end)

	return self
end

function Network:_syncContentLayout()
	local w = self.MainFrame.AbsoluteSize.X
	local h = self.MainFrame.AbsoluteSize.Y
	self.Content.Size = UDim2.fromOffset(w + 4, math.max(60, h - 33))
	self.TitleLabel.Position = UDim2.new(0, 14, 0, 18)
end

function Network:SetTitle(rawTitle)
	self.TitleText = rawTitle
	local clean, icons = parseTitleMarkup(rawTitle)
	self.TitleLabel.Text = clean

	for _, img in ipairs(self.TitleIcons) do
		img:Destroy()
	end
	table.clear(self.TitleIcons)

	for i, spec in ipairs(icons) do
		local img = Instance.new("ImageLabel")
		img.Name = "TitleIcon_" .. i
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0, 58 + (i - 1) * 26, 0.5, -1)
		img.Size = UDim2.fromOffset(24, 22)
		img.Rotation = spec.rotation
		img.Image = spec.id
		img.Parent = self.TitleLabel
		table.insert(self.TitleIcons, img)
	end
end

function Network:SetOpenIcon(assetId)
	self.OpenIcon = typeof(assetId) == "number" and ("rbxassetid://" .. assetId) or assetId
	self.OpenButton.Image = self.OpenIcon
end

-- Black-hole collapse into OpenButton, or expand back from OpenButton
function Network:Toggle(open)
	if open == self.IsOpen then
		return
	end
	self.IsOpen = open

	local main = self.MainFrame
	local openBtn = self.OpenButton

	if not open then
		self._savedSize = main.Size
		self._savedPos = main.Position
		openBtn.Position = main.Position

		local collapse = tween(main, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(4, 4),
			Rotation = 135,
			BackgroundTransparency = 1,
		})
		collapse.Completed:Connect(function()
			if not self.IsOpen then
				main.Visible = false
				openBtn.Visible = true
				openBtn.Size = UDim2.fromOffset(8, 8)
				tween(openBtn, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(48, 48),
				})
			end
		end)
	else
		local targetSize = self._savedSize or UDim2.fromOffset(self.MinSize.X, self.MinSize.Y)
		local targetPos = openBtn.Position

		local shrinkBtn = tween(openBtn, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(6, 6),
		})
		shrinkBtn.Completed:Connect(function()
			openBtn.Visible = false
			main.Position = targetPos
			main.Size = UDim2.fromOffset(4, 4)
			main.Rotation = -135
			main.BackgroundTransparency = 1
			main.Visible = true
			tween(main, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = targetSize,
				Rotation = 0,
				BackgroundTransparency = 0,
			})
		end)
	end
end

function Network:CreateTab(options)
	options = options or {}
	local name = options.Name or ("Tab " .. tostring(#self.Tabs + 1))
	local iconAsset = options.Icon or "rbxassetid://858981815"

	local tabContainer = Instance.new("Frame")
	tabContainer.Name = "Tab_" .. name
	tabContainer.BackgroundTransparency = 1
	tabContainer.Size = UDim2.new(1, -8, 0, 0)
	tabContainer.AutomaticSize = Enum.AutomaticSize.Y
	tabContainer.Visible = false
	tabContainer.Parent = self.Content

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = tabContainer

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if self.ActiveTab == tabContainer then
			self.Content.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 16)
		end
	end)

	-- Tab button inside drawer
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
	tabBtn.Parent = self.MainFrame.TabDrawerClip.TabList
	Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 4)

	local tabIcon = Instance.new("ImageLabel")
	tabIcon.BackgroundTransparency = 1
	tabIcon.Position = UDim2.new(0, 6, 0.5, -10)
	tabIcon.Size = UDim2.fromOffset(20, 20)
	tabIcon.Image = iconAsset
	tabIcon.ImageColor3 = THEME.Muted
	tabIcon.Parent = tabBtn

	addRipple(tabBtn, THEME.ActiveTab)

	local tabApi = {
		Container = tabContainer,
		Button = tabBtn,
		Icon = tabIcon,
	}

	function tabApi:Select()
		for _, t in ipairs(self._lib.Tabs) do
			t.Container.Visible = false
			t.Button.TextColor3 = THEME.Muted
			tween(t.Icon, TweenInfo.new(0.2), { ImageColor3 = THEME.Muted })
		end
		tabContainer.Visible = true
		tabBtn.TextColor3 = THEME.Text
		tween(tabIcon, TweenInfo.new(0.2), { ImageColor3 = THEME.ActiveTab })
		self._lib.ActiveTab = tabContainer
		self._lib.Content.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 16)
	end
	tabApi._lib = self

	tabBtn.MouseButton1Click:Connect(function()
		tabApi:Select()
	end)

	-- Component builders matching original Kyo elements
	function tabApi:AddButton(opts)
		opts = opts or {}
		local row = Instance.new("Frame")
		row.Name = "ButtonRow"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -12, 0, 32)
		row.Parent = tabContainer

		local btn = Instance.new("TextButton")
		btn.Name = (opts.Name or "Action") .. "Button"
		btn.BackgroundTransparency = 1
		btn.BorderSizePixel = 0
		btn.Position = UDim2.fromOffset(42, 4)
		btn.Size = UDim2.new(1, -48, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Action"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-36, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = opts.Icon or "rbxassetid://73150290628782"
		icon.Parent = btn

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			if opts.Callback then
				opts.Callback()
			end
		end)
		return btn
	end

	function tabApi:AddToggle(opts)
		opts = opts or {}
		local state = opts.Default == true
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -12, 0, 32)
		row.Parent = tabContainer

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(42, 4)
		btn.Size = UDim2.new(1, -48, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Toggle"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-36, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = opts.Icon or "rbxassetid://122608496118872"
		icon.Parent = btn

		local box = Instance.new("Frame")
		box.Name = "CheckBox"
		box.BackgroundColor3 = THEME.BoxBg
		box.BorderSizePixel = 2
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -4, 0.5, 0)
		box.Size = UDim2.fromOffset(20, 20)
		box.Parent = btn

		local mark = Instance.new("TextLabel")
		mark.Name = "CheckMark"
		mark.BackgroundTransparency = 0.99
		mark.Size = UDim2.fromScale(1, 1)
		mark.Font = Enum.Font.GothamMedium
		mark.Text = "✓"
		mark.TextColor3 = THEME.CheckGreen
		mark.TextSize = 24
		mark.TextTransparency = state and 0 or 1
		mark.Parent = box

		addRipple(btn, THEME.Accent)
		local function refresh()
			tween(mark, TweenInfo.new(0.15), { TextTransparency = state and 0 or 1 })
		end

		btn.MouseButton1Click:Connect(function()
			state = not state
			refresh()
			if opts.Callback then
				opts.Callback(state)
			end
		end)

		return {
			Set = function(v)
				state = not not v
				refresh()
			end,
		}
	end

	function tabApi:AddSlider(opts)
		opts = opts or {}
		local minVal = opts.Min or 0
		local maxVal = opts.Max or 100
		local value = math.clamp(opts.Default or minVal, minVal, maxVal)

		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.new(1, -12, 0, 50)
		holder.Parent = tabContainer

		local label = Instance.new("TextButton")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(42, 2)
		label.Size = UDim2.new(1, -48, 0, 22)
		label.Font = Enum.Font.GothamBold
		label.Text = string.format("%s: %s", opts.Text or "Slider", tostring(value))
		label.TextColor3 = THEME.Text
		label.TextScaled = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = holder

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-36, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = opts.Icon or "rbxassetid://82237770369211"
		icon.Parent = label

		local track = Instance.new("Frame")
		track.Name = "Slider"
		track.BackgroundColor3 = THEME.Text
		track.BorderSizePixel = 0
		track.Position = UDim2.new(0, 8, 0, 33)
		track.Size = UDim2.new(1, -16, 0, 7)
		track.Parent = holder
		Instance.new("UICorner", track)

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = THEME.SliderFill
		fill.BorderSizePixel = 0
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.Parent = track
		Instance.new("UICorner", fill)

		local dot = Instance.new("Frame")
		dot.Name = "Dot"
		dot.BackgroundColor3 = THEME.Text
		dot.BorderSizePixel = 0
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0, 0, 0.5, 0)
		dot.Size = UDim2.fromOffset(20, 20)
		dot.ZIndex = 2
		dot.Parent = track
		Instance.new("UICorner", dot).CornerRadius = UDim.new(0, 60)

		local function setAlpha(alpha, fire)
			alpha = math.clamp(alpha, 0, 1)
			value = math.floor((minVal + (maxVal - minVal) * alpha) + 0.5)
			fill.Size = UDim2.new(alpha, 0, 1, 0)
			dot.Position = UDim2.new(alpha, 0, 0.5, 0)
			label.Text = string.format("%s: %s", opts.Text or "Slider", tostring(value))
			if fire and opts.Callback then
				opts.Callback(value)
			end
		end

		local sliding = false
		local function updateFromInput(pos)
			local alpha = (pos.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
			setAlpha(alpha, true)
		end

		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				sliding = true
				updateFromInput(input.Position)
			end
		end)
		dot.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				sliding = true
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				sliding = false
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateFromInput(input.Position)
			end
		end)

		setAlpha((value - minVal) / math.max(1e-6, maxVal - minVal), false)
		return {
			Set = function(v)
				setAlpha((math.clamp(v, minVal, maxVal) - minVal) / math.max(1e-6, maxVal - minVal), true)
			end,
		}
	end

	function tabApi:AddKeybind(opts)
		opts = opts or {}
		local currentKey = opts.Default or Enum.KeyCode.K
		local listening = false

		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -12, 0, 32)
		row.Parent = tabContainer

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(42, 4)
		btn.Size = UDim2.new(1, -48, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Key"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(-36, -3)
		icon.Size = UDim2.fromOffset(30, 30)
		icon.Image = opts.Icon or "rbxassetid://121529191602274"
		icon.Parent = btn

		local box = Instance.new("Frame")
		box.Name = "KeySpace"
		box.BackgroundColor3 = THEME.BoxBg
		box.BorderSizePixel = 2
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -4, 0.5, 0)
		box.Size = UDim2.fromOffset(26, 22)
		box.Parent = btn

		local keyLabel = Instance.new("TextLabel")
		keyLabel.BackgroundTransparency = 0.99
		keyLabel.Size = UDim2.fromScale(1, 1)
		keyLabel.Font = Enum.Font.GothamMedium
		keyLabel.Text = currentKey.Name:sub(1, 1):lower()
		keyLabel.TextColor3 = THEME.Text
		keyLabel.TextSize = 16
		keyLabel.Parent = box

		addRipple(btn, THEME.Accent)

		btn.MouseButton1Click:Connect(function()
			listening = true
			keyLabel.Text = "..."
		end)

		UserInputService.InputBegan:Connect(function(input, gp)
			if listening and input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				currentKey = input.KeyCode
				keyLabel.Text = currentKey.Name:sub(1, 1):lower()
				if opts.Changed then
					opts.Changed(currentKey)
				end
			elseif not gp and input.KeyCode == currentKey and opts.Callback then
				opts.Callback()
			end
		end)
	end

	-- Sliding ColorPicker (slides out from behind the row/button)
	function tabApi:AddColorPicker(opts)
		opts = opts or {}
		local color = opts.Default or Color3.fromRGB(167, 155, 255)
		local h, s, v = color:ToHSV()
		local open = false

		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -12, 0, 32)
		row.ClipsDescendants = false
		row.Parent = tabContainer

		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Position = UDim2.fromOffset(42, 4)
		btn.Size = UDim2.new(1, -48, 0, 24)
		btn.Font = Enum.Font.GothamBold
		btn.Text = opts.Text or "Color"
		btn.TextColor3 = THEME.Text
		btn.TextScaled = true
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = row

		local preview = Instance.new("Frame")
		preview.AnchorPoint = Vector2.new(1, 0.5)
		preview.Position = UDim2.new(1, -4, 0.5, 0)
		preview.Size = UDim2.fromOffset(22, 22)
		preview.BackgroundColor3 = color
		preview.BorderSizePixel = 2
		preview.Parent = btn
		Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 4)

		-- Slide-out drawer clipped from behind the button
		local clip = Instance.new("Frame")
		clip.Name = "ColorPickerClip"
		clip.Position = UDim2.new(0, 8, 1, 2)
		clip.Size = UDim2.new(1, -16, 0, 0)
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.ZIndex = 30
		clip.Parent = row

		local panel = Instance.new("Frame")
		panel.Position = UDim2.fromOffset(0, -116)
		panel.Size = UDim2.new(1, 0, 0, 114)
		panel.BackgroundColor3 = THEME.DrawerBg
		panel.BorderSizePixel = 0
		panel.ZIndex = 31
		panel.Parent = clip
		Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 4)

		local svBox = Instance.new("ImageButton")
		svBox.Position = UDim2.fromOffset(8, 8)
		svBox.Size = UDim2.new(1, -36, 0, 96)
		svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svBox.BorderSizePixel = 0
		svBox.ZIndex = 32
		svBox.Parent = panel

		local satGrad = Instance.new("UIGradient")
		satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
		satGrad.Transparency = NumberSequence.new(0, 1)
		satGrad.Parent = svBox

		local valOverlay = Instance.new("Frame")
		valOverlay.Size = UDim2.fromScale(1, 1)
		valOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
		valOverlay.BorderSizePixel = 0
		valOverlay.ZIndex = 33
		valOverlay.Parent = svBox

		local valGrad = Instance.new("UIGradient")
		valGrad.Rotation = 90
		valGrad.Transparency = NumberSequence.new(1, 0)
		valGrad.Parent = valOverlay

		local hueBar = Instance.new("ImageButton")
		hueBar.Position = UDim2.new(1, -22, 0, 8)
		hueBar.Size = UDim2.fromOffset(14, 96)
		hueBar.BorderSizePixel = 0
		hueBar.ZIndex = 32
		hueBar.Parent = panel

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
		hueGrad.Parent = hueBar

		local function applyColor()
			color = Color3.fromHSV(h, s, v)
			svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			preview.BackgroundColor3 = color
			if opts.Callback then
				opts.Callback(color)
			end
		end

		local pickSV, pickHue = false, false
		svBox.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				pickSV = true
				s = math.clamp((i.Position.X - svBox.AbsolutePosition.X) / math.max(1, svBox.AbsoluteSize.X), 0, 1)
				v = 1 - math.clamp((i.Position.Y - svBox.AbsolutePosition.Y) / math.max(1, svBox.AbsoluteSize.Y), 0, 1)
				applyColor()
			end
		end)
		hueBar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				pickHue = true
				h = math.clamp((i.Position.Y - hueBar.AbsolutePosition.Y) / math.max(1, hueBar.AbsoluteSize.Y), 0, 1)
				applyColor()
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				pickSV = false
				pickHue = false
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseMovement then
				if pickSV then
					s = math.clamp((i.Position.X - svBox.AbsolutePosition.X) / math.max(1, svBox.AbsoluteSize.X), 0, 1)
					v = 1 - math.clamp((i.Position.Y - svBox.AbsolutePosition.Y) / math.max(1, svBox.AbsoluteSize.Y), 0, 1)
					applyColor()
				elseif pickHue then
					h = math.clamp((i.Position.Y - hueBar.AbsolutePosition.Y) / math.max(1, hueBar.AbsoluteSize.Y), 0, 1)
					applyColor()
				end
			end
		end)

		addRipple(btn, THEME.Accent)
		btn.MouseButton1Click:Connect(function()
			open = not open
			if open then
				row.Size = UDim2.new(1, -12, 0, 150)
				tween(clip, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, -16, 0, 114),
				})
				tween(panel, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(0, 0),
				})
			else
				tween(clip, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
					Size = UDim2.new(1, -16, 0, 0),
				})
				tween(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset(0, -116),
				}).Completed:Connect(function()
					if not open then
						row.Size = UDim2.new(1, -12, 0, 32)
					end
				end)
			end
		end)
	end

	table.insert(self.Tabs, tabApi)
	if #self.Tabs == 1 then
		tabApi:Select()
	end
	return tabApi
end

return Network
