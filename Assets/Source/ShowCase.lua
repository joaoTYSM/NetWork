-- Definitive Showcase LocalScript -> StarterPlayer > StarterPlayerScripts
local URL = "https://raw.githubusercontent.com/joaoTYSM/NetWork/Library/Main.lua"
local Network = loadstring(game:HttpGet(URL))()

local ui = Network.new({
	Title = "Net<858981815:r=17:>rk",
	Position = UDim2.new(0.5, 8, 0.5, -16),

	-- Decoupled OpenButton setup
	OpenIcon = "rbxassetid://858981815",
	OpenPosition = UDim2.new(0.08, 0, 0.82, 0),
	OpenSize = UDim2.fromOffset(48, 48),
	OpenBgColor = Color3.fromRGB(33, 34, 58),
	OpenStrokeEnabled = true,
	OpenStrokeColor = Color3.fromRGB(13, 153, 255),
	OpenStrokeThickness = 2,
})

-- Tabs (icon-only thin scrolling bar; active tab turns blue-purple)
local mainTab = ui:CreateTab({ Icon = "rbxassetid://73150290628782" })
local colorTab = ui:CreateTab({ Icon = "rbxassetid://82237770369211" })
local socialTab = ui:CreateTab({ Icon = "rbxassetid://121529191602274" })

-- Main Tab
mainTab:AddButton({
	Text = "Grab",
	Icon = "rbxassetid://73150290628782",
	Callback = function()
		print("Grab triggered")
	end,
})

mainTab:AddToggle({
	Text = "Freeze",
	Icon = "rbxassetid://120548801602808",
	Default = true,
	Callback = function(enabled)
		print("Freeze:", enabled)
	end,
})

mainTab:AddTextBox({
	Text = "Text",
	Placeholder = "Type here...",
	ClearTextOnFocus = false,
	Callback = function(text, enterPressed)
		print("TextBox:", text, "Enter:", enterPressed)
	end,
})

mainTab:AddSlider({
	Text = "Slider",
	Icon = "rbxassetid://82237770369211",
	Min = 0,
	Max = 100,
	Default = 50,
	Callback = function(val)
		print("Slider:", val)
	end,
})

mainTab:AddKeybind({
	Text = "Key",
	Icon = "rbxassetid://121529191602274",
	Default = Enum.KeyCode.K,
	Callback = function()
		ui:SetOpen(not ui.IsOpen)
	end,
})

-- Color Tab (Revert on cancel without OnCancel alert)
colorTab:AddColorPicker({
	Text = "Accent",
	Default = Color3.fromRGB(167, 155, 255),
	CancelBehavior = "revert",
	LockOnCancel = false,
	Callback = function(col)
		ui.MainFrame.BackgroundColor3 = col:Lerp(Color3.fromRGB(41, 42, 69), 0.72)
	end,
})

-- Color Tab (Lock on cancel example)
colorTab:AddColorPicker({
	Text = "Stroke",
	Default = Color3.fromRGB(13, 153, 255),
	CancelBehavior = "notify",
	LockOnCancel = true,
	OnConfirm = function(col)
		ui:ConfigureOpenButton({ StrokeColor = col })
	end,
})

-- Social Tab (Discord Card inside tab, no status, custom banner)
local card = socialTab:AddDiscordCard({
	Name = "NetWork Hub",
	Invite = "https://discord.gg/network",
	Avatar = "rbxassetid://858981815",
	BannerColor = Color3.fromRGB(88, 101, 242),
})

socialTab:AddButton({
	Text = "Swap Banner",
	Callback = function()
		card.SetBanner("rbxassetid://135341415849911")
	end,
})
