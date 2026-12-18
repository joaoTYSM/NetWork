-- UILib.lua
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Lib = {}
Lib.__index = Lib

local C = {
	Main = Color3.fromRGB(41, 42, 69),
	Side = Color3.fromRGB(34, 35, 58),
	Item = Color3.fromRGB(54, 55, 86),
	Accent = Color3.fromRGB(13, 153, 255),
	Off = Color3.fromRGB(70, 70, 100),
	Text = Color3.new(1, 1, 1),
}

local function tween(obj, props, time, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time or 0.35, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function corner(o, r)
	new("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o)
end

local function isClick(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

-- Ripple: a circle that starts at the clicked point and spreads across the button
local function ripple(btn)
	btn.ClipsDescendants = true
	btn.InputBegan:Connect(function(i)
		if not isClick(i) then return end
		local p = Vector2.new(i.Position.X - btn.AbsolutePosition.X, i.Position.Y - btn.AbsolutePosition.Y)
		local dot = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(p.X, p.Y),
			Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, btn)
		corner(dot, 999)
		local s = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.5
		tween(dot, {Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1}, 0.5, Enum.EasingStyle.Quad)
		task.delay(0.5, function() dot:Destroy() end)
	end)
end

-- Dragging: moves 'target' when 'handle' is dragged. Returns a function that tells
-- whether the last press was a drag (so it doesn't count as a click).
local function drag(handle, target, scaleObj)
	local dragging, moved, start, origin = false, false, nil, nil
	handle.InputBegan:Connect(function(i)
		if isClick(i) then
			dragging, moved = true, false
			start, origin = i.Position, target.Position
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if isClick(i) then dragging = false end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and isMove(i) then
			local k = scaleObj and math.max(scaleObj.Scale, 0.01) or 1
			local d = (i.Position - start) / k
			if d.Magnitude > 4 then moved = true end
			target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
	return function() return moved end
end

-- Reports the pointer position inside an area as x and y from 0 to 1
local function track(area, cb)
	local down = false
	local function set(i)
		local x = math.clamp((i.Position.X - area.AbsolutePosition.X) / area.AbsoluteSize.X, 0, 1)
		local y = math.clamp((i.Position.Y - area.AbsolutePosition.Y) / area.AbsoluteSize.Y, 0, 1)
		cb(x, y)
	end
	area.InputBegan:Connect(function(i) if isClick(i) then down = true; set(i) end end)
	UIS.InputEnded:Connect(function(i) if isClick(i) then down = false end end)
	UIS.InputChanged:Connect(function(i) if down and isMove(i) then set(i) end end)
end

local function row(page, h)
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, h or 34), BackgroundColor3 = C.Item, BorderSizePixel = 0}, page)
	corner(r)
	return r
end

local function label(r, text)
	return new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -70, 1, 0),
		Text = text, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, r)
end

function Lib.new(cfg)
	cfg = cfg or {}
	local W = cfg.Size and cfg.Size.X or 420
	local H = cfg.Size and cfg.Size.Y or 260
	local self = setmetatable({}, Lib)
	local gui = new("ScreenGui", {
		Name = "UILib", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))

	-- Wrapper: holds the zoom (resize + black hole effect) and the position
	local wrap = new("Frame", {
		Name = "Wrapper", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), Visible = false,
	}, gui)
	local scale = new("UIScale", {Scale = 0}, wrap)
	local baseScale = cfg.Scale or 1

	local main = new("Frame", {
		Name = "Main", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Main,
		BorderSizePixel = 0, ZIndex = 2, ClipsDescendants = true,
	}, wrap)
	corner(main, 8)

	-- Title bar
	local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, main)
	local titleBox = new("Frame", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1}, bar)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4),
	}, titleBox)
	drag(bar, wrap, scale)

	-- Title format: "Text <id:r=degrees:> text" turns the tag into a rotated emoji
	local function renderTitle(text)
		for _, c in ipairs(titleBox:GetChildren()) do
			if not c:IsA("UIListLayout") then c:Destroy() end
		end
		local order = 0
		local function addText(s)
			if s == "" then return end
			order += 1
			new("TextLabel", {
				BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY,
				Font = Enum.Font.GothamMedium, Text = s, TextColor3 = C.Text, TextSize = 20, LayoutOrder = order,
			}, titleBox)
		end
		local pos = 1
		while true do
			local s, e, id, rot = text:find("<(%d+):r=(%-?%d+):>", pos)
			if not s then
				addText(text:sub(pos))
				break
			end
			addText(text:sub(pos, s - 1))
			order += 1
			new("ImageLabel", {
				BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20),
				Image = "rbxassetid://" .. id, Rotation = tonumber(rot), LayoutOrder = order,
			}, titleBox)
			pos = e + 1
		end
	end
	renderTitle(cfg.Title or "Window")

	local closeBtn = new("ImageButton", {
		Image = "rbxassetid://135341415849911", ImageColor3 = C.Text, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(18, 18),
	}, bar)
	closeBtn.MouseButton1Click:Connect(function() self:Close() end)

	-- Resize: dragging the corner scales the whole UI
	local grip = new("TextButton", {
		Text = "◢", TextColor3 = C.Text, TextSize = 14, BackgroundTransparency = 1, AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(20, 20),
	}, main)
	local rs
	grip.InputBegan:Connect(function(i)
		if isClick(i) then rs = {p = i.Position, s = baseScale} end
	end)
	UIS.InputEnded:Connect(function(i)
		if isClick(i) then rs = nil end
	end)
	UIS.InputChanged:Connect(function(i)
		if rs and isMove(i) then
			local d = i.Position - rs.p
			baseScale = math.clamp(rs.s + (d.X + d.Y) / 400, 0.5, 2.5)
			scale.Scale = baseScale
		end
	end)

	-- Tab list (collapsible with the arrow)
	local SIDE, SIDE_MIN = 118, 34
	local side = new("Frame", {Position = UDim2.fromOffset(8, 40), BackgroundColor3 = C.Side, BorderSizePixel = 0, ClipsDescendants = true}, main)
	corner(side, 6)
	local content = new("Frame", {BackgroundTransparency = 1, ClipsDescendants = true}, main)
	local list = new("Frame", {Position = UDim2.fromOffset(6, 36), Size = UDim2.new(1, -12, 1, -42), BackgroundTransparency = 1}, side)
	new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, list)

	local arrow = new("TextButton", {
		Text = "◀", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.Text,
		BackgroundColor3 = C.Item, AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(22, 22),
	}, side)
	corner(arrow, 999)

	-- The width value is tweened, and the layout follows it
	local width = new("NumberValue", {Value = SIDE})
	local function layout(v)
		side.Size = UDim2.new(0, v, 1, -48)
		content.Position = UDim2.fromOffset(v + 16, 40)
		content.Size = UDim2.new(1, -(v + 24), 1, -48)
	end
	layout(SIDE)
	width.Changed:Connect(layout)

	local sideOpen = true
	arrow.MouseButton1Click:Connect(function()
		sideOpen = not sideOpen
		arrow.Text = sideOpen and "◀" or "▶"
		tween(width, {Value = sideOpen and SIDE or SIDE_MIN}, 0.45)
	end)

	local current
	local function showTab(tab)
		if current == tab then return end
		if current then
			current.page.Visible = false
			tween(current.btn, {BackgroundColor3 = C.Item}, 0.25)
		end
		current = tab
		tab.page.Visible = true
		tab.page.Position = UDim2.fromOffset(24, 0)
		tween(tab.page, {Position = UDim2.fromOffset(0, 0)}, 0.4)
		tween(tab.btn, {BackgroundColor3 = C.Accent}, 0.25)
	end

	function self:Tab(name, icon)
		local page = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
		}, content)
		new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, page)
		new("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2)}, page)

		local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.Item, Text = "", AutoButtonColor = false}, list)
		corner(btn)
		if icon then
			new("ImageLabel", {BackgroundTransparency = 1, Image = icon, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(8, 6)}, btn)
		end
		new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(icon and 32 or 10, 0), Size = UDim2.new(1, -36, 1, 0),
			Text = name, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, btn)
		ripple(btn)

		local tab = {page = page, btn = btn}
		btn.MouseButton1Click:Connect(function() showTab(tab) end)
		if not current then showTab(tab) end

		function tab:Label(text)
			label(row(page, 26), text)
		end

		function tab:Button(text, cb)
			local r = row(page)
			r.BackgroundColor3 = C.Accent
			local b = new("TextButton", {
				BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = text,
				Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.Text, AutoButtonColor = false,
			}, r)
			corner(b)
			ripple(b)
			b.MouseButton1Click:Connect(function() if cb then cb() end end)
		end

		function tab:Toggle(text, default, cb)
			local on = default and true or false
			local r = row(page)
			label(r, text)
			local box = new("Frame", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(40, 20), BackgroundColor3 = on and C.Accent or C.Off, BorderSizePixel = 0,
			}, r)
			corner(box, 999)
			local knob = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = on and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(16, 16), BackgroundColor3 = C.Text, BorderSizePixel = 0,
			}, box)
			corner(knob, 999)
			local hit = new("TextButton", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = ""}, r)
			hit.MouseButton1Click:Connect(function()
				on = not on
				tween(box, {BackgroundColor3 = on and C.Accent or C.Off}, 0.25)
				tween(knob, {Position = on and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 10, 0.5, 0)}, 0.25)
				if cb then cb(on) end
			end)
		end

		function tab:Slider(text, min, max, default, cb)
			local value = default or min
			local r = row(page, 46)
			local lb = new("TextLabel", {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 18),
				Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.Text,
				TextXAlignment = Enum.TextXAlignment.Left, Text = text .. ": " .. value,
			}, r)
			local bar2 = new("Frame", {
				Position = UDim2.new(0, 10, 1, -16), Size = UDim2.new(1, -20, 0, 6),
				BackgroundColor3 = C.Off, BorderSizePixel = 0,
			}, r)
			corner(bar2, 999)
			local fill = new("Frame", {
				Size = UDim2.fromScale((value - min) / (max - min), 1),
				BackgroundColor3 = C.Accent, BorderSizePixel = 0,
			}, bar2)
			corner(fill, 999)
			local hit = new("TextButton", {
				BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, -8),
				Size = UDim2.new(1, 0, 1, 16), Text = "",
			}, bar2)
			track(hit, function(x)
				value = math.floor(min + (max - min) * x + 0.5)
				fill.Size = UDim2.fromScale(x, 1)
				lb.Text = text .. ": " .. value
				if cb then cb(value) end
			end)
		end

		function tab:ColorPicker(text, default, cb)
			default = default or Color3.fromRGB(255, 255, 255)
			local h, s, v = default:ToHSV()

			local r = row(page)
			label(r, text)
			local swatch = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(40, 20), BackgroundColor3 = default, Text = "", AutoButtonColor = false,
			}, r)
			corner(swatch, 6)

			-- Panel behind the window (ZIndex 1 < main's 2), so it slides out from behind the main UI
			local panel = new("Frame", {
				Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(W / 2 - 20, H / 2 - 20),
				BackgroundColor3 = C.Side, BorderSizePixel = 0, ZIndex = 1, Visible = false,
			}, wrap)
			corner(panel, 8)

			local sv = new("Frame", {Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(170, 120), BorderSizePixel = 0}, panel)
			corner(sv, 6)
			local white = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, sv)
			corner(white, 6)
			new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, white)
			local black = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0}, sv)
			corner(black, 6)
			new("UIGradient", {Transparency = NumberSequence.new(1, 0), Rotation = 90}, black)
			local svCursor = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10),
				BackgroundTransparency = 1, BorderSizePixel = 2, BorderColor3 = Color3.new(1, 1, 1), ZIndex = 3,
			}, sv)
			corner(svCursor, 999)
			local svHit = new("TextButton", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 4}, sv)

			local hue = new("Frame", {Position = UDim2.fromOffset(10, 138), Size = UDim2.fromOffset(170, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, panel)
			corner(hue, 999)
			local keys = {}
			for k = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 1, 1)) end
			new("UIGradient", {Color = ColorSequence.new(keys)}, hue)
			local hueCursor = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 16),
				BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3,
			}, hue)
			local hueHit = new("TextButton", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 4}, hue)

			local hex = new("TextLabel", {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 156), Size = UDim2.new(1, -20, 0, 18),
				Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left,
			}, panel)

			local function apply(fire)
				local c = Color3.fromHSV(h, s, v)
				sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				svCursor.Position = UDim2.fromScale(s, 1 - v)
				hueCursor.Position = UDim2.fromScale(h, 0.5)
				swatch.BackgroundColor3 = c
				hex.Text = "#" .. c:ToHex()
				if fire and cb then cb(c) end
			end
			track(svHit, function(x, y) s = x; v = 1 - y; apply(true) end)
			track(hueHit, function(x) h = x; apply(true) end)
			apply(false)

			local isPanelOpen = false
			local function setPanel(on)
				isPanelOpen = on
				if on then
					panel.Visible = true
					panel.Position = UDim2.fromOffset(W / 2 - 20, H / 2 - 20)
					panel.Size = UDim2.fromOffset(40, 40)
					tween(panel, {Position = UDim2.fromOffset(W + 10, 0), Size = UDim2.fromOffset(190, 180)}, 0.55, Enum.EasingStyle.Back)
				else
					local t = tween(panel, {Position = UDim2.fromOffset(W / 2 - 20, H / 2 - 20), Size = UDim2.fromOffset(40, 40)}, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
					t.Completed:Connect(function() if not isPanelOpen then panel.Visible = false end end)
				end
			end
			swatch.MouseButton1Click:Connect(function() setPanel(not isPanelOpen) end)
		end

		function tab:Keybind(text, default, cb)
			local key = default or Enum.KeyCode.K
			local waiting = false
			local r = row(page)
			label(r, text)
			local b = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(70, 22),
				BackgroundColor3 = C.Off, Text = key.Name, Font = Enum.Font.GothamBold, TextSize = 12,
				TextColor3 = C.Text, AutoButtonColor = false,
			}, r)
			corner(b, 6)
			b.MouseButton1Click:Connect(function() waiting = true; b.Text = "..." end)
			UIS.InputBegan:Connect(function(i, gp)
				if waiting and i.UserInputType == Enum.UserInputType.Keyboard then
					waiting = false
					key = i.KeyCode
					b.Text = key.Name
				elseif not gp and i.KeyCode == key and cb then
					cb()
				end
			end)
		end

		return tab
	end

	-- Open button (draggable, icon can be changed)
	local openBtn = new("ImageButton", {
		Name = "OpenButton", Size = UDim2.fromOffset(46, 46), Position = cfg.OpenPos or UDim2.fromOffset(20, 120),
		BackgroundColor3 = C.Main, Image = cfg.OpenIcon or "", ImageColor3 = C.Text, AutoButtonColor = false,
	}, gui)
	corner(openBtn, 999)
	local openScale = new("UIScale", {Scale = 0}, openBtn)
	local wasDragged = drag(openBtn, openBtn, openScale)
	openBtn.MouseButton1Click:Connect(function()
		if not wasDragged() then self:Open() end
	end)

	local isOpen = false

	-- Close: the window spins and shrinks into the Open button (black hole)
	function self:Close()
		if not isOpen then return end
		isOpen = false
		local c = openBtn.AbsolutePosition + Vector2.new(openBtn.Size.X.Offset, openBtn.Size.Y.Offset) / 2
		tween(wrap, {Position = UDim2.fromOffset(c.X, c.Y), Rotation = 720}, 0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		local t = tween(scale, {Scale = 0}, 0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		t.Completed:Connect(function()
			if isOpen then return end
			wrap.Visible = false
			tween(openScale, {Scale = 1}, 0.5, Enum.EasingStyle.Back)
		end)
	end

	-- Open: the button shrinks and the window grows out of it
	function self:Open()
		if isOpen then return end
		isOpen = true
		local c = openBtn.AbsolutePosition + Vector2.new(openBtn.Size.X.Offset, openBtn.Size.Y.Offset) / 2
		tween(openScale, {Scale = 0}, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		wrap.Visible = true
		wrap.Position = UDim2.fromOffset(c.X, c.Y)
		wrap.Rotation = -720
		scale.Scale = 0
		tween(wrap, {Position = UDim2.fromScale(0.5, 0.5), Rotation = 0}, 0.6, Enum.EasingStyle.Quint)
		tween(scale, {Scale = baseScale}, 0.6, Enum.EasingStyle.Back)
	end

	function self:SetTitle(text) renderTitle(text) end
	function self:SetOpenIcon(id) openBtn.Image = id end
	function self:SetScale(n)
		baseScale = n
		if isOpen then scale.Scale = n end
	end

	UIS.InputBegan:Connect(function(i, gp)
		if not gp and i.KeyCode == (cfg.ToggleKey or Enum.KeyCode.RightShift) then
			if isOpen then self:Close() else self:Open() end
		end
	end)

	self:Open()
	return self
end

return Lib
