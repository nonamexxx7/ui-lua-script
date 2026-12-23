--[[
	Nova Gauge: โครงหน้าปัดวงแหวน สีม่วงนีออน มีไฟวิ่งรอบขอบ
	คำสั่งเหมือน Nova.lua และเพิ่ม Window:AddGauge
]]

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Nova = { Version = "1.0.0" }

local rgb = Color3.fromRGB

local FONT, FONT_MEDIUM, FONT_BOLD = Enum.Font.Gotham, Enum.Font.GothamMedium, Enum.Font.GothamBold

---------------------------------------------------------------- helpers

local function new(class, props, children)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

-- ธีมเป็นแค่ตารางสี ไม่สร้าง instance เพิ่ม จึงไม่กินทรัพยากรตอนใช้งาน
local Themes, ThemeOrder = {}, {}

-- สีใส่เป็น hex ตามลำดับ: พื้นหลัง, การ์ด, ช่องควบคุม, เส้นขอบ, ตัวอักษร, ตัวอักษรรอง, สีหลัก, สีไล่เฉด
local function theme(name, light, colors)
	local keys = { "bg", "card", "control", "border", "text", "muted", "accent", "accent2" }
	local entry = {
		success = light and rgb(7, 148, 85) or rgb(50, 213, 131),
		danger = light and rgb(217, 45, 32) or rgb(249, 112, 102),
	}
	local i = 0
	for hex in string.gmatch(colors, "%x+") do
		i += 1
		local n = tonumber(hex, 16)
		entry[keys[i]] = rgb(n // 65536, n // 256 % 256, n % 256)
	end
	Themes[name] = entry
	table.insert(ThemeOrder, name)
end

theme("Neon", false, "0A0810 120E1C 1A1428 2A2140 F4EEFF 8C7FA8 B44CFF FF3DF2")
theme("Dark", false, "0C0E12 161920 1F232C 2C313D F0F2F5 949BA8 7F56D9 B692F6")
theme("Light", true, "F9FAFB FFFFFF F2F4F7 E4E7EC 101828 667085 7F56D9 B692F6")
theme("Midnight", false, "070B1A 0E1530 172046 263261 E6ECFF 8592C4 4F7DFF 9B5CFF")
theme("Cyberpunk", false, "0A0A0F 14141C 1F1F2B 3A3A12 FDF9D8 9A9778 FCEE0A 00F0FF")
theme("Synthwave", false, "150826 211038 2E1850 4A2678 FBE9FF A98BC9 FF2EA6 22D3EE")
theme("Dracula", false, "1E1F29 282A36 343746 44475A F8F8F2 8A93B8 BD93F9 FF79C6")
theme("Crimson", false, "0D0607 18090C 261015 45151D FFECEE B98A90 E11D48 FF7A18")
theme("Emerald", false, "04100C 0A1C15 11291F 1C4232 E7FFF4 7FB39C 10B981 A3E635")
theme("Matrix", false, "000000 050D05 0A170A 123A12 D4FFD4 5E9E5E 00FF66 00B347")
theme("Ocean", false, "04121C 092233 0F3048 17486A E3F6FF 7FA9C4 0EA5E9 2DD4BF")
theme("Sunset", false, "160B14 24121F 34192B 55283F FFF0E8 C09A9C FF6B35 F7418F")
theme("Gold", false, "0B0A07 16130C 221D12 3D321A FFF6DD AD9F7B D4A629 FFE08A")
theme("AMOLED", false, "000000 0A0A0A 141414 262626 FFFFFF 8A8A8A FFFFFF 8A8A8A")
theme("Sakura", true, "FFF5F8 FFFFFF FFE8EF FBCFDC 4A1F2E A0687A EC4899 FB923C")

-- สีตัวอักษรที่อ่านออกบนพื้นสีหลัก
local function onAccent(color)
	if color.R * 0.299 + color.G * 0.587 + color.B * 0.114 > 0.6 then
		return rgb(17, 17, 17)
	end
	return rgb(255, 255, 255)
end

local function gradient(rotation)
	return new("UIGradient", { Rotation = rotation or 0 })
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke()
	return new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function padding(x, y)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y or x),
		PaddingBottom = UDim.new(0, y or x),
	})
end

local function list(gap, horizontal)
	return new("UIListLayout", {
		Padding = UDim.new(0, gap or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	})
end

local function label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextSize = props.TextSize or 13
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextTruncate = props.TextTruncate or Enum.TextTruncate.AtEnd
	return new("TextLabel", props)
end

local function button(props, children)
	props.AutoButtonColor = false
	props.Font = props.Font or FONT_MEDIUM
	props.TextSize = props.TextSize or 13
	props.Text = props.Text or ""
	return new("TextButton", props, children)
end

local function tween(inst, props)
	TweenService:Create(inst, TweenInfo.new(0.15, Enum.EasingStyle.Quad), props):Play()
end

local function run(callback, ...)
	if callback then
		task.spawn(callback, ...)
	end
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- เก็บ instance ของการรันครั้งก่อน เพื่อปิดทิ้งเมื่อรันสคริปต์ซ้ำ
local function sharedEnv()
	if getgenv then
		return getgenv()
	end
	return _G
end

local function mountGui(gui, parent)
	if parent then
		gui.Parent = parent
		return
	end
	if gethui then
		local ok = pcall(function()
			gui.Parent = gethui()
		end)
		if ok then
			return
		end
	end
	local ok = pcall(function()
		gui.Parent = game:GetService("CoreGui")
	end)
	if not ok then
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
end

---------------------------------------------------------------- config encoding

local function encode(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return { __type = "Color3", r = value.R, g = value.G, b = value.B }
	elseif kind == "EnumItem" then
		return { __type = "KeyCode", name = value.Name }
	end
	return value
end

local function decode(value)
	if type(value) == "table" then
		if value.__type == "Color3" then
			return Color3.new(value.r, value.g, value.b)
		elseif value.__type == "KeyCode" then
			return Enum.KeyCode[value.name]
		end
	end
	return value
end

local function cleanName(name)
	return (tostring(name or "default"):gsub('[\\/:%*%?"<>|%.]', ""))
end

---------------------------------------------------------------- window

local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

local Section = {}
Section.__index = Section

function Window:_connect(signal, fn)
	local connection = signal:Connect(fn)
	table.insert(self._connections, connection)
	return connection
end

-- fn จะถูกเรียกทันที และเรียกซ้ำทุกครั้งที่เปลี่ยนธีมหรือสีหลัก
function Window:_paint(fn)
	table.insert(self._painters, fn)
	fn(self._theme)
end

function Window:_repaint()
	for _, fn in ipairs(self._painters) do
		fn(self._theme)
	end
end

-- ลากด้วยเมาส์หรือนิ้ว ครั้งละหนึ่งอย่าง
function Window:_draggable(handle, onStart, onMove, onEnd)
	self:_connect(handle.InputBegan, function(input)
		if not isPress(input) then
			return
		end
		if self._drag then
			-- ถ้าการปล่อยเมาส์ครั้งก่อนหายไป ให้ปิดการลากเก่าก่อน ไม่งั้นจะลากอะไรไม่ได้อีก
			local old = self._drag
			if old.input == input or old.input.UserInputType ~= Enum.UserInputType.MouseButton1
				or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			if old.finish then
				old.finish()
			end
		end
		self._drag = { input = input, move = onMove, finish = onEnd }
		onStart(input.Position)
	end)
end

function Window:_applyTheme(name)
	self.ThemeName = name
	for key, value in pairs(Themes[name]) do
		self._theme[key] = value
	end
	self._theme.onAccent = onAccent(self._theme.accent)
end

-- เปลี่ยนธีมจะใช้สีหลักของธีมนั้น
function Window:SetTheme(name)
	if Themes[name] then
		self:_applyTheme(name)
		self:_repaint()
	end
end

function Window:SetAccent(color)
	if color == self._theme.accent then
		return
	end
	self._theme.accent = color
	self._theme.accent2 = color:Lerp(rgb(255, 255, 255), 0.35)
	self._theme.onAccent = onAccent(color)
	self:_repaint()
end

function Window:GetAccent()
	return self._theme.accent
end

function Nova:GetThemes()
	return table.clone(ThemeOrder)
end

function Window:SetToggleKey(key)
	self.ToggleKey = key
end

function Window:_stopCapture()
	self._capture = nil
	if self._cancelCapture then
		self._cancelCapture()
		self._cancelCapture = nil
	end
end

function Window:SetVisible(visible)
	if not visible then
		self:_stopCapture()
	end
	self._main.Visible = visible
	self._follow()
	if self._light then
		if visible then
			self._light:Play()
		else
			self._light:Pause()
		end
	end
end

function Window:Toggle()
	self:SetVisible(not self._main.Visible)
end

function Window:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	if self._light then
		self._light:Cancel()
	end
	for _, connection in ipairs(self._connections) do
		connection:Disconnect()
	end
	self._gui:Destroy()
end

function Window:Notify(options)
	if self._destroyed then
		return
	end
	local theme = self._theme
	local color = theme.accent
	if options.Type == "Success" then
		color = theme.success
	elseif options.Type == "Error" then
		color = theme.danger
	end

	local line = stroke()
	line.Color = theme.border
	self._order += 1
	local toast = new("Frame", {
		Parent = self._toasts,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.card,
	}, { corner(10), line, padding(12, 10), list(4) })

	label({
		Parent = toast,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Font = FONT_BOLD,
		Text = options.Title or "Nova",
		TextColor3 = color,
	})
	label({
		Parent = toast,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Text = options.Content or "",
		TextColor3 = theme.text,
	})

	task.delay(options.Duration or 4, function()
		toast:Destroy()
	end)
end

---------------------------------------------------------------- config

function Window:_path(name)
	return self.ConfigFolder .. "/" .. cleanName(name) .. ".json"
end

function Window:SaveConfig(name)
	if not writefile then
		self:Notify({ Title = "บันทึกไม่ได้", Content = "executor นี้ไม่มี writefile", Type = "Error" })
		return false
	end
	local data = {}
	for flag, control in pairs(self.Flags) do
		data[flag] = encode(control:Get())
	end
	local ok, err = pcall(function()
		if makefolder and isfolder and not isfolder(self.ConfigFolder) then
			makefolder(self.ConfigFolder)
		end
		writefile(self:_path(name), HttpService:JSONEncode(data))
	end)
	if not ok then
		self:Notify({ Title = "บันทึกไม่สำเร็จ", Content = tostring(err), Type = "Error" })
	end
	return ok
end

function Window:LoadConfig(name)
	if not (readfile and isfile) then
		self:Notify({ Title = "โหลดไม่ได้", Content = "executor นี้ไม่มี readfile", Type = "Error" })
		return false
	end
	local ok, data = pcall(function()
		assert(isfile(self:_path(name)), "ไม่พบไฟล์ตั้งค่า")
		return HttpService:JSONDecode(readfile(self:_path(name)))
	end)
	if not ok or type(data) ~= "table" then
		self:Notify({ Title = "โหลดไม่สำเร็จ", Content = tostring(data), Type = "Error" })
		return false
	end
	-- โหลดค่าสีเป็นรอบสุดท้าย ไม่งั้นการเปลี่ยนธีมจะทับสีหลักที่บันทึกไว้
	for pass = 1, 2 do
		for flag, value in pairs(data) do
			local control = self.Flags[flag]
			local isColor = type(value) == "table" and value.__type == "Color3"
			if control and isColor == (pass == 2) then
				pcall(function()
					control:Set(decode(value))
				end)
			end
		end
	end
	return true
end

function Window:ListConfigs()
	local names = {}
	if listfiles and isfolder and isfolder(self.ConfigFolder) then
		for _, path in ipairs(listfiles(self.ConfigFolder)) do
			local name = path:match("([^/\\]+)%.json$")
			if name then
				table.insert(names, name)
			end
		end
	end
	return names
end

---------------------------------------------------------------- input

function Window:_bindInput()
	self:_connect(UserInputService.InputChanged, function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if mouse or input == drag.input then
			drag.move(input.Position)
		end
	end)

	self:_connect(UserInputService.InputEnded, function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if mouse or input == drag.input then
			self._drag = nil
			if drag.finish then
				drag.finish()
			end
		end
	end)

	self:_connect(UserInputService.InputBegan, function(input, gameProcessed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		-- กำลังรอตั้งปุ่มลัด: ปุ่มนี้ใช้ตั้งค่าอย่างเดียว ไม่สั่งงานอย่างอื่น
		if self._capture then
			local capture = self._capture
			self._capture = nil
			capture(input.KeyCode)
			return
		end
		if gameProcessed then
			return
		end
		if input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
		for _, keybind in ipairs(self._keybinds) do
			if input.KeyCode == keybind.Value then
				run(keybind.Callback, input.KeyCode)
			end
		end
	end)
end

---------------------------------------------------------------- create window

function Nova:CreateWindow(options)
	options = options or {}
	local title = options.Title or "Nova"

	local env = sharedEnv()
	env.__NovaWindows = env.__NovaWindows or {}
	if env.__NovaWindows[title] then
		env.__NovaWindows[title]:Destroy()
	end

	local window = setmetatable({
		ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift,
		ConfigFolder = options.ConfigFolder or "NovaGauge",
		ThemeName = Themes[options.Theme] and options.Theme or "Neon",
		Flags = {},
		_theme = {},
		_painters = {},
		_connections = {},
		_keybinds = {},
		_gauges = {},
		_tabs = {},
		_order = 0,
	}, Window)
	env.__NovaWindows[title] = window

	window:_applyTheme(window.ThemeName)
	if options.Accent then
		window:SetAccent(options.Accent)
	end

	local gui = new("ScreenGui", {
		Name = "Nova",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	})
	mountGui(gui, options.Parent)
	window._gui = gui

	local mainStroke = stroke()
	local main = new("Frame", {
		Parent = gui,
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ClipsDescendants = true,
		Active = true,
	}, { corner(4), mainStroke })
	window._main = main
	local borderGradient = gradient(45)
	borderGradient.Parent = mainStroke
	mainStroke.Thickness = 1.5

	-- แสงนีออน: เส้นขอบโปร่งสองชั้น อยู่หลังหน้าต่าง
	local glows = {}
	for i, spec in ipairs({ { 4, 0.78 }, { 10, 0.92 } }) do
		local glowStroke = stroke()
		glowStroke.Thickness, glowStroke.Transparency = spec[1], spec[2]
		local frame = new("Frame", {
			Parent = gui,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 0,
		}, { corner(4), glowStroke })
		glows[i] = { frame = frame, stroke = glowStroke }
	end
	local function follow()
		for _, glow in ipairs(glows) do
			glow.frame.Position, glow.frame.Size, glow.frame.Visible = main.Position, main.Size, main.Visible
		end
	end
	for _, property in ipairs({ "Position", "Size", "Visible" }) do
		window:_connect(main:GetPropertyChangedSignal(property), follow)
	end
	window._follow = follow

	-- ไฟวิ่ง: tween เดียวที่ engine ขยับให้ ไม่มีลูป Lua รายเฟรม
	if options.RunningLight ~= false then
		window._light = TweenService:Create(
			borderGradient,
			TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Rotation = 405 }
		)
		window._light:Play()
	end

	local header = new("Frame", {
		Parent = main,
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Active = true,
	})
	local titleLabel = label({
		Parent = header,
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -100, 0, 18),
		Font = FONT_BOLD,
		TextSize = 15,
		Text = title,
	})
	local subTitle = label({
		Parent = header,
		Position = UDim2.fromOffset(16, 26),
		Size = UDim2.new(1, -100, 0, 14),
		TextSize = 11,
		Text = options.SubTitle or "",
	})

	local function headerButton(text, offset)
		return button({
			Parent = header,
			Position = UDim2.new(1, offset, 0, 9),
			Size = UDim2.fromOffset(30, 30),
			BackgroundTransparency = 1,
			TextSize = 18,
			Text = text,
		}, { corner(8) })
	end
	local minimize = headerButton("–", -74)
	local close = headerButton("×", -40)

	local divider = new("Frame", { Parent = main, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 1) })

	divider.BackgroundColor3 = rgb(255, 255, 255)
	local dividerGradient = gradient()
	dividerGradient.Parent = divider

	local sidebar = new("ScrollingFrame", {
		Parent = main,
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 0, 36),
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
	}, { padding(12, 0), list(8, true) })
	local column = new("ScrollingFrame", {
		Parent = main,
		Position = UDim2.fromOffset(0, 85),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, {
		padding(0, 10),
		new("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})
	window._column = column

	local pages = new("Frame", { Parent = main, BackgroundTransparency = 1 })

	-- พื้นหลังแถบข้างโปร่งใส ไม่งั้นจะทับมุมโค้งล่างซ้ายของหน้าต่าง
	sidebar.BackgroundTransparency = 1
	local sideLine = new("Frame", { Parent = main, Size = UDim2.new(0, 1, 1, -85) })

	window._sidebar = sidebar
	window._pages = pages

	window._toasts = new("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.new(0, 260, 1, -24),
		BackgroundTransparency = 1,
	}, {
		new("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
	})

	window:_paint(function(theme)
		main.BackgroundColor3 = theme.bg
		mainStroke.Color = rgb(255, 255, 255)
		borderGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, theme.border),
			ColorSequenceKeypoint.new(0.3, theme.accent),
			ColorSequenceKeypoint.new(0.5, theme.accent2),
			ColorSequenceKeypoint.new(0.7, theme.border),
			ColorSequenceKeypoint.new(1, theme.border),
		})
		for _, glow in ipairs(glows) do
			glow.stroke.Color = theme.accent
		end
		dividerGradient.Color = ColorSequence.new(theme.accent, theme.accent2)
		titleLabel.TextColor3 = theme.text
		subTitle.TextColor3 = theme.muted
		minimize.TextColor3 = theme.muted
		close.TextColor3 = theme.muted
		sideLine.BackgroundColor3 = theme.border
	end)

	-- ขนาดหน้าต่างปรับตามจอ
	local function resize()
		local screen = gui.AbsoluteSize
		local width, height = 680, 430
		if screen.X > 0 and screen.Y > 0 then
			width = math.min(width, screen.X - 24)
			height = math.min(height, screen.Y - 24)
		end
		local side = width < 520 and 96 or 150
		main.Size = UDim2.fromOffset(width, height)
		column.Size = UDim2.new(0, side, 1, -85)
		sideLine.Position = UDim2.fromOffset(side, 85)
		pages.Position = UDim2.fromOffset(side, 85)
		pages.Size = UDim2.new(1, -side, 1, -85)
	end
	window:_connect(gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
	resize()

	follow()
	window:_bindInput()

	local dragStart, startPosition
	window:_draggable(header, function(position)
		dragStart, startPosition = position, main.Position
	end, function(position)
		local delta = position - dragStart
		local screen = gui.AbsoluteSize
		local x = math.clamp(startPosition.X.Offset + delta.X, -screen.X / 2, screen.X / 2)
		local y = math.clamp(startPosition.Y.Offset + delta.Y, -screen.Y / 2, screen.Y / 2)
		main.Position = UDim2.new(0.5, x, 0.5, y)
	end)

	window:_connect(minimize.Activated, function()
		window:SetVisible(false)
		if not window._openButton and window.ToggleKey then
			window:Notify({ Title = title, Content = "กด " .. window.ToggleKey.Name .. " เพื่อเปิดเมนูอีกครั้ง" })
		end
	end)
	window:_connect(close.Activated, function()
		window:Destroy()
	end)

	-- ปุ่มลอยสำหรับมือถือ: แตะเพื่อเปิด/ปิด ลากเพื่อย้าย
	local showButton = options.MobileButton
	if showButton == nil then
		showButton = UserInputService.TouchEnabled
	end
	if showButton then
		local open = button({
			Parent = gui,
			Position = UDim2.fromOffset(12, 60),
			Size = UDim2.fromOffset(46, 46),
			Font = FONT_BOLD,
			TextSize = 18,
			Text = string.match(title, "^[%z\1-\127\194-\244][\128-\191]*") or "N",
		}, { corner(23) })
		window._openButton = open
		window:_paint(function(theme)
			open.BackgroundColor3 = theme.accent
			open.TextColor3 = theme.onAccent
		end)

		local from, origin, moved
		window:_draggable(open, function(position)
			from, origin, moved = position, open.Position, false
		end, function(position)
			local delta = position - from
			if delta.Magnitude > 8 then
				moved = true
			end
			if moved then
				open.Position = UDim2.fromOffset(origin.X.Offset + delta.X, origin.Y.Offset + delta.Y)
			end
		end, function()
			if not moved then
				window:Toggle()
			end
		end)
	end

	return window
end

---------------------------------------------------------------- tabs

function Window:AddTab(name)
	local tab = setmetatable({ Window = self, _order = 0 }, Tab)

	self._order += 1
	local tabButton = button({
		Parent = self._sidebar,
		LayoutOrder = self._order,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = name,
	}, { padding(8, 0) })
	local underline = new("Frame", { Parent = tabButton, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2) })

	local page = new("ScrollingFrame", {
		Parent = self._pages,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
	}, { padding(12), list(10) })

	tab._page = page
	tab._button = tabButton
	table.insert(self._tabs, tab)

	tab._charts = {}
	function tab._paintButton(theme)
		local active = self._active == tab
		underline.BackgroundColor3 = theme.accent
		underline.Visible = active
		tabButton.TextColor3 = active and theme.text or theme.muted
		page.ScrollBarImageColor3 = theme.border
	end
	self:_paint(tab._paintButton)

	self:_connect(tabButton.Activated, function()
		tab:Select()
	end)
	if not self._active then
		tab:Select()
	end
	return tab
end

function Tab:Select()
	local window = self.Window
	window._active = self
	window:_stopCapture()
	for _, other in ipairs(window._tabs) do
		other._page.Visible = other == self
		other._paintButton(window._theme)
	end
	for _, refresh in ipairs(self._charts) do
		refresh()
	end
end

function Tab:_card(height)
	self._order += 1
	local line = stroke()
	local card = new("Frame", {
		Parent = self._page,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
	}, { corner(10), line })
	self.Window:_paint(function(theme)
		card.BackgroundColor3 = theme.card
		line.Color = theme.border
	end)
	return card
end

function Tab:AddSection(title)
	self._order += 1
	local card = new("Frame", {
		Parent = self._page,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	padding(6, 4).Parent = card
	list(8).Parent = card

	local section = setmetatable({ Window = self.Window, Tab = self, _frame = card, _order = 0 }, Section)
	if title then
		local heading = label({
			Parent = card,
			Size = UDim2.new(1, 0, 0, 18),
			Font = FONT_BOLD,
			TextSize = 14,
			Text = title,
		})
		self.Window:_paint(function(theme)
			heading.TextColor3 = theme.text
		end)
	end
	return section
end

---------------------------------------------------------------- gauges

local RING, RING_WIDTH = 82, 3

-- ครึ่งวงสองข้าง หมุนแค่ gradient จึงใช้ชิ้นส่วนน้อยและไม่ต้องมีรูปภาพ
local function halfRing(holder, right)
	local clip = new("Frame", {
		Parent = holder,
		Position = UDim2.fromScale(right and 0.5 or 0, 0),
		Size = UDim2.fromScale(0.5, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	local line = stroke()
	line.Thickness = RING_WIDTH
	local mask = gradient()
	mask.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	mask.Parent = line
	new("Frame", {
		Parent = clip,
		Position = UDim2.fromOffset(right and RING_WIDTH - RING / 2 or RING_WIDTH, RING_WIDTH),
		Size = UDim2.fromOffset(RING - RING_WIDTH * 2, RING - RING_WIDTH * 2),
		BackgroundTransparency = 1,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), line })
	return line, mask
end

function Window:_tickGauges()
	task.delay(1, function()
		if self._destroyed then
			return
		end
		-- ปิดเมนูอยู่ = ไม่อ่านค่า ไม่วาดใหม่
		if self._main.Visible then
			for _, gauge in ipairs(self._gauges) do
				if gauge.source then
					-- แยก thread เพราะ Source อาจรอเฟรม (เช่นวัด FPS)
					task.spawn(function()
						local value = gauge.source()
						if not self._destroyed then
							gauge:Set(value)
						end
					end)
				end
			end
		end
		self:_tickGauges()
	end)
end

function Window:AddGauge(options)
	local window = self
	local low, high = options.Min or 0, options.Max or 100
	self._order += 1
	local holder = new("Frame", {
		Parent = self._column,
		LayoutOrder = self._order,
		Size = UDim2.fromOffset(RING, RING),
		BackgroundTransparency = 1,
	})
	local track = stroke()
	track.Thickness = RING_WIDTH
	new("Frame", {
		Parent = holder,
		Position = UDim2.fromOffset(RING_WIDTH, RING_WIDTH),
		Size = UDim2.fromOffset(RING - RING_WIDTH * 2, RING - RING_WIDTH * 2),
		BackgroundTransparency = 1,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), track })
	local rightLine, rightMask = halfRing(holder, true)
	local leftLine, leftMask = halfRing(holder, false)
	local readout = label({
		Parent = holder,
		Position = UDim2.new(0, 0, 0.5, -20),
		Size = UDim2.new(1, 0, 0, 26),
		TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local name = label({
		Parent = holder,
		Position = UDim2.new(0, 0, 0.5, 8),
		Size = UDim2.new(1, 0, 0, 12),
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = options.Title or "",
	})

	local control = { Value = low, source = options.Source }
	local function show()
		local ratio = high > low and math.clamp((control.Value - low) / (high - low), 0, 1) or 0
		local angle = ratio * 360
		rightMask.Rotation = math.clamp(angle, 0, 180)
		leftMask.Rotation = math.clamp(angle, 180, 360)
		rightLine.Transparency = angle > 0 and 0 or 1
		leftLine.Transparency = angle > 180 and 0 or 1
		readout.Text = tostring(control.Value) .. (options.Suffix or "")
	end
	function control:Set(value)
		value = tonumber(value)
		if value and value ~= self.Value then
			self.Value = value
			show()
		end
	end
	function control:Get()
		return self.Value
	end

	control.Value = tonumber(options.Value) or low
	show()
	window:_paint(function(theme)
		track.Color = theme.border
		rightLine.Color = theme.accent
		leftLine.Color = theme.accent
		readout.TextColor3 = theme.text
		name.TextColor3 = theme.muted
	end)

	table.insert(self._gauges, control)
	if options.Source and not self._ticking then
		self._ticking = true
		self:_tickGauges()
	end
	return control
end

---------------------------------------------------------------- stat cards

function Tab:AddStatRow()
	local window = self.Window
	self._order += 1
	local grid = new("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local holder = new("Frame", {
		Parent = self._page,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, { grid })

	local row = { _count = 0 }

	local function layout()
		if row._count == 0 then
			return
		end
		local width = holder.AbsoluteSize.X
		local columns = math.min(row._count, 3)
		if width > 0 and width < 360 then
			columns = math.min(columns, 2)
		end
		grid.CellSize = UDim2.new(1 / columns, -math.ceil(8 * (columns - 1) / columns), 0, 84)
	end
	window:_connect(holder:GetPropertyChangedSignal("AbsoluteSize"), layout)

	function row:AddCard(options)
		self._count += 1
		local line = stroke()
		local card = new("Frame", { Parent = holder, LayoutOrder = self._count }, { corner(10), line, padding(12, 10) })
		local name = label({
			Parent = card,
			Size = UDim2.new(1, 0, 0, 14),
			Font = FONT_MEDIUM,
			TextSize = 12,
			Text = options.Title or "",
		})
		local value = label({
			Parent = card,
			Position = UDim2.fromOffset(0, 18),
			Size = UDim2.new(1, 0, 0, 26),
			Font = FONT_BOLD,
			TextSize = 22,
			Text = tostring(options.Value or "-"),
		})
		local change = label({
			Parent = card,
			Position = UDim2.fromOffset(0, 48),
			Size = UDim2.new(1, 0, 0, 14),
			TextSize = 11,
			Text = options.Change or "",
		})

		local control = {}
		local function paint(theme)
			card.BackgroundColor3 = theme.card
			line.Color = theme.border
			name.TextColor3 = theme.muted
			value.TextColor3 = theme.text
			local first = change.Text:sub(1, 1)
			change.TextColor3 = first == "+" and theme.success or first == "-" and theme.danger or theme.muted
		end
		window:_paint(paint)

		function control:Set(newValue, newChange)
			value.Text = tostring(newValue)
			if newChange then
				change.Text = newChange
			end
			paint(window._theme)
		end
		function control:Get()
			return value.Text
		end
		layout()
		return control
	end

	return row
end

---------------------------------------------------------------- line chart

-- วาดด้วยแท่งบาง ๆ ที่ไม่หมุน เพราะ ClipsDescendants ไม่ตัดชิ้นที่หมุน
function Tab:AddChart(options)
	local window = self.Window
	local height = options.Height or 170
	local card = self:_card(height)
	padding(12, 10).Parent = card

	local title = label({
		Parent = card,
		Size = UDim2.new(0.6, 0, 0, 16),
		Font = FONT_BOLD,
		Text = options.Title or "",
	})
	local range = label({
		Parent = card,
		Position = UDim2.fromScale(0.6, 0),
		Size = UDim2.new(0.4, 0, 0, 16),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local plot = new("Frame", {
		Parent = card,
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -42),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	local axis = new("Frame", {
		Parent = card,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
	})

	local grid = {}
	for i = 0, 3 do
		grid[#grid + 1] = new("Frame", {
			Parent = plot,
			Position = UDim2.new(0, 0, i / 3, i == 3 and -1 or 0),
			Size = UDim2.new(1, 0, 0, 1),
		})
	end

	local data, labels = options.Data or {}, options.Labels or {}
	local columns, axisLabels = {}, {}
	local step = math.max(2, math.floor(options.Step or 3))
	local shown, dirty = 0, true
	local page = self._page

	local function column(i)
		if not columns[i] then
			columns[i] = {
				fill = new("Frame", { Parent = plot, BackgroundTransparency = 0.85, ZIndex = 2 }),
				line = new("Frame", { Parent = plot, ZIndex = 3 }),
			}
		end
		return columns[i]
	end

	local function draw()
		-- แท็บที่ไม่ได้เปิดอยู่ไม่ต้องสร้างแท่ง รอวาดตอนเปิด
		if not page.Visible then
			return
		end
		dirty = false
		local width, tall = math.floor(plot.AbsoluteSize.X), math.floor(plot.AbsoluteSize.Y)
		local count = 0
		if #data > 0 and width > 0 and tall > 4 then
			local low, high = math.huge, -math.huge
			for _, v in ipairs(data) do
				low, high = math.min(low, v), math.max(high, v)
			end
			range.Text = string.format("ต่ำสุด %g · สูงสุด %g", low, high)

			local function pointY(t)
				local index = t * (#data - 1) + 1
				local a = math.floor(index)
				local b = math.min(a + 1, #data)
				local v = data[a] + (data[b] - data[a]) * (index - a)
				local ratio = high > low and (v - low) / (high - low) or 0.5
				return math.floor(2 + (1 - ratio) * (tall - 4))
			end

			count = math.ceil(width / step)
			local previous = pointY(0)
			for i = 1, count do
				local y = pointY(count > 1 and (i - 1) / (count - 1) or 0)
				local x = (i - 1) * step
				local part = column(i)
				part.line.Position = UDim2.fromOffset(x, math.min(y, previous) - 1)
				part.line.Size = UDim2.fromOffset(step, math.abs(y - previous) + 2)
				part.fill.Position = UDim2.fromOffset(x, y)
				part.fill.Size = UDim2.fromOffset(step, tall - y)
				part.line.Visible, part.fill.Visible = true, true
				previous = y
			end
		else
			range.Text = #data == 0 and "ไม่มีข้อมูล" or ""
		end
		shown = count
		for i = count + 1, #columns do
			columns[i].line.Visible, columns[i].fill.Visible = false, false
		end
	end

	local function paint(theme)
		title.TextColor3 = theme.text
		range.TextColor3 = theme.muted
		for _, line in ipairs(grid) do
			line.BackgroundColor3 = theme.border
		end
		for i, part in ipairs(columns) do
			local color = theme.accent:Lerp(theme.accent2, shown > 1 and math.min((i - 1) / (shown - 1), 1) or 0)
			part.line.BackgroundColor3 = color
			part.fill.BackgroundColor3 = color
		end
		for _, text in ipairs(axisLabels) do
			text.TextColor3 = theme.muted
		end
	end

	local function drawAxis()
		for _, text in ipairs(axisLabels) do
			text:Destroy()
		end
		table.clear(axisLabels)
		local n = math.min(#labels, 7)
		for i = 1, n do
			local index = n > 1 and math.floor((i - 1) * (#labels - 1) / (n - 1) + 1.5) or 1
			local t = n > 1 and (i - 1) / (n - 1) or 0
			axisLabels[i] = label({
				Parent = axis,
				AnchorPoint = Vector2.new(t, 0),
				Position = UDim2.fromScale(t, 0),
				Size = UDim2.new(1 / n, 0, 1, 0),
				TextSize = 10,
				TextXAlignment = i == 1 and Enum.TextXAlignment.Left
					or i == n and Enum.TextXAlignment.Right
					or Enum.TextXAlignment.Center,
				Text = tostring(labels[index]),
			})
		end
	end

	local function refresh()
		draw()
		paint(window._theme)
	end

	drawAxis()
	window:_paint(paint)
	window:_connect(plot:GetPropertyChangedSignal("AbsoluteSize"), refresh)
	table.insert(self._charts, function()
		if dirty then
			refresh()
		end
	end)
	refresh()

	local control = {}
	function control:Set(newData, newLabels)
		data = newData or {}
		dirty = true
		if newLabels then
			labels = newLabels
			drawAxis()
		end
		refresh()
	end
	function control:Get()
		return data
	end
	return control
end

---------------------------------------------------------------- controls

function Section:_row(height, expandable)
	self._order += 1
	return new("Frame", {
		Parent = self._frame,
		LayoutOrder = self._order,
		Size = UDim2.new(1, 0, 0, height),
		AutomaticSize = expandable and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		BackgroundTransparency = 1,
	})
end

function Section:_register(flag, control)
	if flag then
		self.Window.Flags[flag] = control
	end
	return control
end

function Section:AddButton(options)
	local window = self.Window
	local row = self:_row(34)
	local item = button({
		Parent = row,
		Size = UDim2.fromScale(1, 1),
		Text = options.Name or "Button",
		BackgroundTransparency = 1,
	})
	local outline = stroke()
	outline.Parent = item
	window:_paint(function(theme)
		item.BackgroundColor3 = theme.accent
		item.TextColor3 = theme.accent
		outline.Color = theme.accent
	end)
	window:_connect(item.Activated, function()
		item.BackgroundTransparency = 0.6
		tween(item, { BackgroundTransparency = 1 })
		run(options.Callback)
	end)

	local control = {}
	function control:SetText(text)
		item.Text = text
	end
	function control:Fire()
		run(options.Callback)
	end
	return control
end

function Section:_divider(row)
	local line = new("Frame", { Parent = row, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1) })
	self.Window:_paint(function(theme)
		line.BackgroundColor3 = theme.border
	end)
end

function Section:AddToggle(options)
	local window = self.Window
	local tall = options.Description and 46 or 36
	local row = self:_row(tall)
	self:_divider(row)
	local name = label({
		Parent = row,
		Position = UDim2.fromOffset(0, options.Description and 6 or 0),
		Size = UDim2.new(1, -56, 0, options.Description and 18 or tall),
		Text = options.Name or "Toggle",
	})
	local note = options.Description
		and label({
			Parent = row,
			Position = UDim2.fromOffset(0, 25),
			Size = UDim2.new(1, -56, 0, 14),
			TextSize = 11,
			Text = options.Description,
		})
	local hit = button({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(46, 28),
		BackgroundTransparency = 1,
	})
	local rail = new("Frame", {
		Parent = hit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0),
		Size = UDim2.new(1, -12, 0, 3),
	})
	local glow = stroke()
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	glow.Thickness = 3
	local knob = label({
		Parent = hit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Text = "◆",
	})
	glow.Parent = knob

	local control = { Value = options.Default == true }
	local function paint(theme)
		name.TextColor3 = theme.text
		if note then
			note.TextColor3 = theme.muted
		end
		rail.BackgroundColor3 = control.Value and theme.accent or theme.border
		knob.TextColor3 = control.Value and theme.accent or theme.muted
		glow.Color = theme.accent
		glow.Transparency = control.Value and 0.7 or 1
	end
	local function place()
		return UDim2.new(control.Value and 1 or 0, control.Value and -8 or 8, 0.5, -1)
	end
	knob.Position = place()
	window:_paint(paint)

	function control:Set(value, silent)
		self.Value = value and true or false
		paint(window._theme)
		tween(knob, { Position = place() })
		if not silent then
			run(options.Callback, self.Value)
		end
	end
	function control:Get()
		return self.Value
	end

	window:_connect(hit.Activated, function()
		control:Set(not control.Value)
	end)
	return self:_register(options.Flag, control)
end

function Section:AddSlider(options)
	local window = self.Window
	local low, high = options.Min or 0, options.Max or 100
	local increment = options.Increment or 1
	local row = self:_row(46)
	self:_divider(row)
	local name = label({
		Parent = row,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(0.42, 0, 0, 18),
		Text = options.Name or "Slider",
	})
	local note = label({
		Parent = row,
		Position = UDim2.fromOffset(0, 25),
		Size = UDim2.new(0.42, 0, 0, 14),
		TextSize = 11,
		Text = options.Description or (low .. " – " .. high),
	})
	local readout = label({
		Parent = row,
		Position = UDim2.fromScale(0.42, 0),
		Size = UDim2.fromScale(0.18, 1),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local hit = new("Frame", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.new(0.34, 0, 0, 22),
		BackgroundTransparency = 1,
		Active = true,
	})
	local track = new("Frame", {
		Parent = hit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 2),
	})
	local fillGradient = gradient()
	local fill = new("Frame", { Parent = track, BackgroundColor3 = rgb(255, 255, 255) }, { fillGradient })
	local knob = new("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = rgb(255, 255, 255),
	}, { corner(5) })
	local line = stroke()
	line.Parent = knob

	local control = {}

	local function snap(value)
		value = low + math.floor((value - low) / increment + 0.5) * increment
		value = math.clamp(value, low, high)
		return tonumber(string.format("%.4f", value))
	end
	local function show()
		local ratio = high > low and (control.Value - low) / (high - low) or 0
		fill.Size = UDim2.fromScale(ratio, 1)
		knob.Position = UDim2.fromScale(ratio, 0.5)
		readout.Text = tostring(control.Value) .. (options.Suffix or "")
	end
	control.Value = snap(options.Default or low)
	show()

	window:_paint(function(theme)
		name.TextColor3 = theme.text
		readout.TextColor3 = theme.text
		note.TextColor3 = theme.muted
		track.BackgroundColor3 = theme.border
		fillGradient.Color = ColorSequence.new(theme.accent, theme.accent2)
		line.Color = theme.accent
		line.Thickness = 2
	end)

	function control:Set(value, silent)
		value = tonumber(value)
		if not value then
			return
		end
		value = snap(value)
		local changed = value ~= self.Value
		self.Value = value
		show()
		if changed and not silent then
			run(options.Callback, value)
		end
	end
	function control:Get()
		return self.Value
	end

	local page = self.Tab._page
	local function fromPosition(position)
		local width = track.AbsoluteSize.X
		if width > 0 then
			control:Set(low + (high - low) * math.clamp((position.X - track.AbsolutePosition.X) / width, 0, 1))
		end
	end
	window:_draggable(hit, function(position)
		page.ScrollingEnabled = false
		fromPosition(position)
	end, fromPosition, function()
		page.ScrollingEnabled = true
	end)

	return self:_register(options.Flag, control)
end

function Section:AddInput(options)
	local window = self.Window
	local row = self:_row(54)
	local name = label({ Parent = row, Size = UDim2.new(1, 0, 0, 18), Text = options.Name or "Input" })
	local line = stroke()
	local box = new("TextBox", {
		Parent = row,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 32),
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Font = FONT,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		PlaceholderText = options.Placeholder or "",
		Text = tostring(options.Default or ""),
	}, { corner(8), line, padding(10, 0) })

	local control = { Value = box.Text }
	window:_paint(function(theme)
		name.TextColor3 = theme.text
		box.BackgroundColor3 = theme.control
		box.TextColor3 = theme.text
		box.PlaceholderColor3 = theme.muted
		line.Color = theme.border
	end)

	function control:Set(value, silent)
		value = tostring(value or "")
		if options.Numeric and value ~= "" and not tonumber(value) then
			box.Text = self.Value
			return
		end
		self.Value = value
		box.Text = value
		if not silent then
			run(options.Callback, value, false)
		end
	end
	function control:Get()
		return self.Value
	end

	window:_connect(box.FocusLost, function(enterPressed)
		if options.Numeric and box.Text ~= "" and not tonumber(box.Text) then
			box.Text = control.Value
			return
		end
		control.Value = box.Text
		run(options.Callback, box.Text, enterPressed)
	end)

	return self:_register(options.Flag, control)
end

function Section:AddDropdown(options)
	local window = self.Window
	local multi = options.Multi == true
	local choices = options.Options or {}
	local row = self:_row(54, true)
	list(4).Parent = row

	local name = label({ Parent = row, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), Text = options.Name or "Dropdown" })
	local line = stroke()
	local head = button({
		Parent = row,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 32),
		Font = FONT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, { corner(8), line, padding(10, 0) })
	local arrow = label({
		Parent = head,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 14, 1, 0),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "+",
	})
	local listStroke = stroke()
	local menu = new("ScrollingFrame", {
		Parent = row,
		LayoutOrder = 3,
		Visible = false,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, { corner(8), listStroke, padding(4), list(2) })

	local control = { Value = nil }
	local items = {}

	local function selected(choice)
		if multi then
			return table.find(control.Value, choice) ~= nil
		end
		return control.Value == choice
	end
	local function paint(theme)
		name.TextColor3 = theme.text
		head.BackgroundColor3 = theme.control
		head.TextColor3 = theme.text
		line.Color = theme.border
		arrow.TextColor3 = theme.muted
		menu.BackgroundColor3 = theme.control
		menu.ScrollBarImageColor3 = theme.muted
		listStroke.Color = theme.border
		for choice, item in pairs(items) do
			local on = selected(choice)
			item.BackgroundColor3 = theme.accent
			item.BackgroundTransparency = on and 0 or 1
			item.TextColor3 = on and theme.onAccent or theme.text
		end
	end
	local function show()
		local text
		if multi then
			text = table.concat(control.Value, ", ")
		else
			text = control.Value and tostring(control.Value) or ""
		end
		head.Text = text ~= "" and text or "เลือก..."
		paint(window._theme)
	end
	local function normalize(value)
		if not multi then
			return value
		end
		if type(value) == "table" then
			return table.clone(value)
		end
		return value == nil and {} or { value }
	end

	function control:Set(value, silent)
		self.Value = normalize(value)
		show()
		if not silent then
			run(options.Callback, self:Get())
		end
	end
	function control:Get()
		return multi and table.clone(self.Value) or self.Value
	end

	local connections = {}
	function control:Refresh(newChoices)
		choices = newChoices or {}
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
		for _, item in pairs(items) do
			item:Destroy()
		end
		table.clear(items)
		for i, choice in ipairs(choices) do
			local item = button({
				Parent = menu,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 28),
				Font = FONT,
				Text = tostring(choice),
			}, { corner(6) })
			items[choice] = item
			connections[i] = window:_connect(item.Activated, function()
				if multi then
					local value = table.clone(control.Value)
					local at = table.find(value, choice)
					if at then
						table.remove(value, at)
					else
						table.insert(value, choice)
					end
					control:Set(value)
				else
					menu.Visible = false
					arrow.Text = "+"
					control:Set(choice)
				end
			end)
		end
		menu.Size = UDim2.new(1, 0, 0, math.min(#choices, 5) * 30 + 6)
		paint(window._theme)
	end

	control.Value = normalize(options.Default)
	window:_paint(paint)
	control:Refresh(choices)
	show()

	window:_connect(head.Activated, function()
		menu.Visible = not menu.Visible
		arrow.Text = menu.Visible and "–" or "+"
	end)

	return self:_register(options.Flag, control)
end

function Section:AddColorPicker(options)
	local window = self.Window
	local row = self:_row(28, true)
	list(8).Parent = row

	local head = new("Frame", { Parent = row, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 })
	local name = label({ Parent = head, Size = UDim2.new(1, -52, 1, 0), Text = options.Name or "Color" })
	local line = stroke()
	local swatch = button({
		Parent = head,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(40, 22),
	}, { corner(6), line })

	local panel = new("Frame", {
		Parent = row,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 132),
		BackgroundTransparency = 1,
		Visible = false,
	})

	-- ช่องเลือกความสด (แกน X) และความสว่าง (แกน Y)
	local square = new("Frame", { Parent = panel, Size = UDim2.new(1, 0, 0, 100), Active = true }, { corner(6) })
	local function overlay(color, rotation, from, to)
		new("Frame", {
			Parent = square,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color,
		}, {
			corner(6),
			new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(from, to) }),
		})
	end
	overlay(rgb(255, 255, 255), 0, 0, 1)
	overlay(rgb(0, 0, 0), 90, 1, 0)
	local cursorStroke = stroke()
	cursorStroke.Color = rgb(255, 255, 255)
	cursorStroke.Thickness = 2
	local cursor = new("Frame", {
		Parent = square,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, { corner(5), cursorStroke })

	local points = {}
	for i = 0, 6 do
		points[#points + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1))
	end
	local hueBar = new("Frame", {
		Parent = panel,
		Position = UDim2.fromOffset(0, 112),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = rgb(255, 255, 255),
		Active = true,
	}, { corner(6), new("UIGradient", { Color = ColorSequence.new(points) }) })
	local hueCursor = new("Frame", {
		Parent = hueBar,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(6, 20),
		BackgroundColor3 = rgb(255, 255, 255),
	}, { corner(3) })
	local hueStroke = stroke()
	hueStroke.Color = rgb(0, 0, 0)
	hueStroke.Parent = hueCursor

	local control = { Value = options.Default or rgb(127, 86, 217) }
	local h, s, v = control.Value:ToHSV()

	local function show()
		swatch.BackgroundColor3 = control.Value
		square.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		cursor.Position = UDim2.fromScale(s, 1 - v)
		hueCursor.Position = UDim2.fromScale(h, 0.5)
	end
	show()
	window:_paint(function(theme)
		name.TextColor3 = theme.text
		line.Color = theme.border
	end)

	function control:Set(color, silent)
		if typeof(color) ~= "Color3" then
			return
		end
		self.Value = color
		h, s, v = color:ToHSV()
		show()
		if not silent then
			run(options.Callback, color)
		end
	end
	function control:Get()
		return self.Value
	end

	local function commit()
		control.Value = Color3.fromHSV(h, s, v)
		show()
		run(options.Callback, control.Value)
	end

	local page = self.Tab._page
	local function drag(target, apply)
		local function move(position)
			local size, at = target.AbsoluteSize, target.AbsolutePosition
			if size.X > 0 and size.Y > 0 then
				apply(math.clamp((position.X - at.X) / size.X, 0, 1), math.clamp((position.Y - at.Y) / size.Y, 0, 1))
				commit()
			end
		end
		window:_draggable(target, function(position)
			page.ScrollingEnabled = false
			move(position)
		end, move, function()
			page.ScrollingEnabled = true
		end)
	end
	drag(square, function(x, y)
		s, v = x, 1 - y
	end)
	drag(hueBar, function(x)
		h = x
	end)

	window:_connect(swatch.Activated, function()
		panel.Visible = not panel.Visible
	end)

	return self:_register(options.Flag, control)
end

function Section:AddKeybind(options)
	local window = self.Window
	local row = self:_row(44)
	self:_divider(row)
	local name = label({ Parent = row, Size = UDim2.new(1, -108, 1, 0), Text = options.Name or "Keybind" })
	local line = stroke()
	local key = button({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(100, 24),
		TextSize = 11,
		BackgroundTransparency = 1,
		Font = Enum.Font.Code,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, { line })

	local control = { Value = options.Default, Callback = options.Callback }

	local function show()
		key.Text = control.Value and control.Value.Name or "ไม่ได้ตั้ง"
	end
	show()
	window:_paint(function(theme)
		name.TextColor3 = theme.text
		key.TextColor3 = theme.text
		line.Color = theme.border
	end)

	function control:Set(value, silent)
		if value == Enum.KeyCode.Unknown then
			value = nil
		end
		self.Value = value
		show()
		if not silent then
			run(options.OnChanged, value)
		end
	end
	function control:Get()
		return self.Value or Enum.KeyCode.Unknown
	end

	window:_connect(key.Activated, function()
		if window._cancelCapture then
			window._cancelCapture()
		end
		key.Text = "กดปุ่ม..."
		window._cancelCapture = show
		window._capture = function(code)
			window._cancelCapture = nil
			if code == Enum.KeyCode.Escape then
				show()
			elseif code == Enum.KeyCode.Backspace then
				control:Set(nil)
			else
				control:Set(code)
			end
		end
	end)

	table.insert(window._keybinds, control)
	return self:_register(options.Flag, control)
end

function Section:AddLabel(text)
	local window = self.Window
	local row = self:_row(18, true)
	local item = label({
		Parent = row,
		Size = UDim2.new(1, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Text = text or "",
	})
	window:_paint(function(theme)
		item.TextColor3 = theme.muted
	end)

	local control = {}
	function control:Set(value)
		item.Text = tostring(value)
	end
	function control:Get()
		return item.Text
	end
	return control
end

function Section:AddParagraph(options)
	local window = self.Window
	local row = self:_row(0, true)
	list(4).Parent = row
	local title = label({
		Parent = row,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Font = FONT_MEDIUM,
		Text = options.Title or "",
	})
	local content = label({
		Parent = row,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextSize = 12,
		Text = options.Content or "",
	})
	window:_paint(function(theme)
		title.TextColor3 = theme.text
		content.TextColor3 = theme.muted
	end)

	local control = {}
	function control:Set(newTitle, newContent)
		title.Text = newTitle or title.Text
		content.Text = newContent or content.Text
	end
	function control:Get()
		return title.Text, content.Text
	end
	return control
end

return Nova
