-- ตัวอย่าง Nova Gauge (โครงหน้าปัด สีม่วงนีออน)

-- แบบที่ 1: โหลดจาก GitHub
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/nonamexxx7/ui-lua-script/main/gauge/NovaGauge.lua"))()

-- แบบที่ 2: ทดสอบจากโฟลเดอร์ workspace ของ executor (ลบบรรทัดบนแล้วเปิดบรรทัดนี้)
-- local Nova = loadstring(readfile("NovaGauge.lua"))()

local Window = Nova:CreateWindow({
	Title = "N O V A",
	SubTitle = "Gauge",
	Theme = "Neon",
	RunningLight = true,
	ToggleKey = Enum.KeyCode.RightShift,
	ConfigFolder = "NovaGauge",
})

---------------------------------------------------------------- หน้าปัด (อัปเดตวินาทีละครั้งตอนเปิดเมนู)
local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer

Window:AddGauge({
	Title = "F P S",
	Max = 60,
	Source = function()
		-- วัดแค่เฟรมเดียวต่อวินาที ไม่ต้องนับทุกเฟรม
		return math.floor(1 / RunService.RenderStepped:Wait() + 0.5)
	end,
})
Window:AddGauge({
	Title = "P I N G",
	Max = 300,
	Source = function()
		return math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
	end,
})
local SliderGauge = Window:AddGauge({ Title = "S P E E D", Max = 100, Value = 48 })

---------------------------------------------------------------- หน้าหลัก
local Main = Window:AddTab("หลัก"):AddSection()
Main:AddToggle({ Name = "วิ่งอัตโนมัติ", Description = "เคลื่อนที่ต่อเนื่อง", Default = true, Flag = "AutoRun" })
Main:AddToggle({ Name = "โหมดกลางคืน", Description = "ปรับแสงในแมพ", Flag = "Night" })
Main:AddSlider({
	Name = "ความเร็ว",
	Min = 16,
	Max = 100,
	Default = 48,
	Flag = "Speed",
	Callback = function(value)
		SliderGauge:Set(value)
	end,
})
Main:AddKeybind({ Name = "ปุ่มลัด", Default = Enum.KeyCode.G, Flag = "Quick" })
Main:AddButton({
	Name = "ดำเนินการ",
	Callback = function()
		Window:Notify({ Title = "สำเร็จ", Content = "กดแล้ว", Type = "Success" })
	end,
})

---------------------------------------------------------------- หน้าชิ้นส่วน
local Controls = Window:AddTab("ชิ้นส่วน")

local Basic = Controls:AddSection("พื้นฐาน")
Basic:AddParagraph({ Title = "คำอธิบาย", Content = "ลองกดเล่นได้ ค่าที่มี Flag จะถูกบันทึกลงไฟล์ตั้งค่า" })
local Status = Basic:AddLabel("ยังไม่ได้ทำอะไร")

Basic:AddToggle({
	Name = "สวิตช์",
	Description = "คำอธิบายสั้น ๆ ใต้ชื่อ",
	Default = false,
	Flag = "DemoToggle",
	Callback = function(on)
		Status:Set("สวิตช์: " .. tostring(on))
	end,
})

Basic:AddSlider({
	Name = "สไลเดอร์",
	Min = 0,
	Max = 100,
	Default = 50,
	Increment = 5,
	Suffix = "%",
	Flag = "DemoSlider",
	Callback = function(value)
		Status:Set("สไลเดอร์: " .. value)
	end,
})

Basic:AddInput({
	Name = "ช่องพิมพ์",
	Placeholder = "พิมพ์แล้วกด Enter",
	Flag = "DemoInput",
	Callback = function(text)
		Status:Set("พิมพ์ว่า: " .. text)
	end,
})

local Lists = Controls:AddSection("ตัวเลือก")
Lists:AddDropdown({
	Name = "เลือกหนึ่งอย่าง",
	Options = { "ง่าย", "ปกติ", "ยาก" },
	Default = "ปกติ",
	Flag = "DemoDropdown",
	Callback = function(choice)
		Status:Set("เลือก: " .. choice)
	end,
})

Lists:AddDropdown({
	Name = "เลือกได้หลายอย่าง",
	Options = { "แดง", "เขียว", "น้ำเงิน", "เหลือง", "ดำ", "ขาว" },
	Multi = true,
	Flag = "DemoMulti",
	Callback = function(choices)
		Status:Set("เลือกแล้ว " .. #choices .. " อย่าง")
	end,
})

---------------------------------------------------------------- หน้าตั้งค่า
local Settings = Window:AddTab("ตั้งค่า")

local Look = Settings:AddSection("หน้าตา")
local AccentPicker
Look:AddDropdown({
	Name = "ธีม",
	Options = Nova:GetThemes(),
	Default = "Neon",
	Flag = "Theme",
	Callback = function(name)
		Window:SetTheme(name)
		AccentPicker:Set(Window:GetAccent(), true)
	end,
})
AccentPicker = Look:AddColorPicker({
	Name = "สีหลัก",
	Default = Window:GetAccent(),
	Flag = "Accent",
	Callback = function(color)
		Window:SetAccent(color)
	end,
})
Look:AddKeybind({
	Name = "ปุ่มเปิด/ปิดเมนู",
	Default = Enum.KeyCode.RightShift,
	Flag = "MenuKey",
	OnChanged = function(key)
		Window:SetToggleKey(key)
	end,
})
Look:AddKeybind({
	Name = "ปุ่มลัดทดสอบ",
	Default = Enum.KeyCode.G,
	Flag = "TestKey",
	Callback = function()
		Window:Notify({ Title = "ปุ่มลัด", Content = "กดแล้ว" })
	end,
})

local Config = Settings:AddSection("บันทึกค่า")
local ConfigName = Config:AddInput({ Name = "ชื่อไฟล์", Default = "default" })
Config:AddButton({
	Name = "บันทึก",
	Callback = function()
		if Window:SaveConfig(ConfigName:Get()) then
			Window:Notify({ Title = "บันทึกแล้ว", Content = ConfigName:Get(), Type = "Success" })
		end
	end,
})
Config:AddButton({
	Name = "โหลด",
	Callback = function()
		if Window:LoadConfig(ConfigName:Get()) then
			Window:Notify({ Title = "โหลดแล้ว", Content = ConfigName:Get(), Type = "Success" })
		end
	end,
})
