-- ตัวอย่างการใช้ Nova ครบทุกชิ้นส่วน

-- แบบที่ 1: โหลดจาก GitHub
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/nonamexxx7/ui-lua-script/main/nova/Nova.lua"))()

-- แบบที่ 2: ทดสอบจากโฟลเดอร์ workspace ของ executor (ลบบรรทัดบนแล้วเปิดบรรทัดนี้)
-- local Nova = loadstring(readfile("Nova.lua"))()

local Window = Nova:CreateWindow({
	Title = "Nova",
	SubTitle = "Example",
	Theme = "Dark",
	ToggleKey = Enum.KeyCode.RightShift,
	ConfigFolder = "Nova",
})

---------------------------------------------------------------- หน้าภาพรวม
local Overview = Window:AddTab("ภาพรวม")

local Stats = Overview:AddStatRow()
local PlayerCard = Stats:AddCard({ Title = "ผู้เล่นในเซิร์ฟ", Value = #game:GetService("Players"):GetPlayers() })
Stats:AddCard({ Title = "ยอดเข้าชม", Value = "2.4k", Change = "+12.5%" })
Stats:AddCard({ Title = "เวลาเฉลี่ย", Value = "4m 12s", Change = "-3.1%" })

local Chart = Overview:AddChart({
	Title = "สถิติรายสัปดาห์",
	Data = { 12, 19, 15, 27, 22, 34, 31 },
	Labels = { "จ", "อ", "พ", "พฤ", "ศ", "ส", "อา" },
})

local Actions = Overview:AddSection("การทำงาน")
Actions:AddButton({
	Name = "สุ่มข้อมูลกราฟ",
	Callback = function()
		local data = {}
		for i = 1, 7 do
			data[i] = math.random(5, 40)
		end
		Chart:Set(data)
		PlayerCard:Set(#game:GetService("Players"):GetPlayers())
		Window:Notify({ Title = "สำเร็จ", Content = "อัปเดตกราฟแล้ว", Type = "Success" })
	end,
})

---------------------------------------------------------------- หน้าชิ้นส่วน
local Controls = Window:AddTab("ชิ้นส่วน")

local Basic = Controls:AddSection("พื้นฐาน")
Basic:AddParagraph({ Title = "คำอธิบาย", Content = "ลองกดเล่นได้ ค่าที่มี Flag จะถูกบันทึกลงไฟล์ตั้งค่า" })
local Status = Basic:AddLabel("ยังไม่ได้ทำอะไร")

Basic:AddToggle({
	Name = "สวิตช์",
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
	Default = "Dark",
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
