-- LocalScript -> StarterPlayer > StarterPlayerScripts
local NETWORK_URL = "https://raw.githubusercontent.com/joaoTYSM/NetWork/refs/heads/main/Lib/Main.lua"
local Network = loadstring(game:HttpGet(NETWORK_URL))()

local ui = Network.new({
	Title = "Net<858981815:r=17:>rk",
	OpenIcon = "rbxassetid://858981815",
	MinSize = Vector2.new(259, 190),
	MaxSize = Vector2.new(480, 360),
})

-- Tabs (active tab's icon turns blue-purple automatically when clicked)
local mainTab = ui:CreateTab({
	Name = "Main",
	Icon = "rbxassetid://73150290628782",
})

local visualTab = ui:CreateTab({
	Name = "Visuals",
	Icon = "rbxassetid://82237770369211",
})

-- Main Tab controls (matching your Kyo buttons)
mainTab:AddButton({
	Name = "Grab",
	Text = "Grab",
	Icon = "rbxassetid://73150290628782",
	Callback = function()
		print("Grab clicked")
	end,
})

mainTab:AddToggle({
	Text = "Tools",
	Icon = "rbxassetid://122608496118872",
	Default = true,
	Callback = function(enabled)
		print("Tools:", enabled)
	end,
})

mainTab:AddToggle({
	Text = "Freeze",
	Icon = "rbxassetid://120548801602808",
	Default = false,
	Callback = function(enabled)
		print("Freeze:", enabled)
	end,
})

mainTab:AddButton({
	Name = "Launch",
	Text = "Launch",
	Icon = "rbxassetid://134721857280671",
	Callback = function()
		print("Launch clicked")
	end,
})

mainTab:AddSlider({
	Text = "Slider",
	Icon = "rbxassetid://82237770369211",
	Min = 0,
	Max = 100,
	Default = 25,
	Callback = function(val)
		print("Slider value:", val)
	end,
})

mainTab:AddKeybind({
	Text = "Key",
	Icon = "rbxassetid://121529191602274",
	Default = Enum.KeyCode.K,
	Changed = function(newKey)
		print("Keybind changed to:", newKey.Name)
	end,
	Callback = function()
		ui:Toggle(not ui.IsOpen)
	end,
})

-- Visuals Tab controls
visualTab:AddColorPicker({
	Text = "Accent Color",
	Default = Color3.fromRGB(167, 155, 255),
	Callback = function(col)
		ui.MainFrame.BackgroundColor3 = col:Lerp(Color3.fromRGB(41, 42, 69), 0.75)
	end,
})

-- Runtime API examples:
-- ui:SetTitle("Net<123456789:r=17:>rk")
-- ui:SetOpenIcon("rbxassetid://135341415849911")
mainTab:Select()
