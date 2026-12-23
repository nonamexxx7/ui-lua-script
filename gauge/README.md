# Nova Gauge

UI library สำหรับ Roblox สไตล์ Untitled UI รองรับ PC และมือถือ มี 15 ธีม (เริ่มต้นที่ `Neon` ม่วงนีออน)

| ไฟล์ | คืออะไร |
|---|---|
| `NovaGauge.lua` | ตัว library |
| `Example.lua` | ตัวอย่างที่ใช้ครบทุกชิ้นส่วน |
| `README.md` | เอกสารนี้ |

## การโหลด

**จาก GitHub** (repo ต้องเป็น public)

```lua
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/nonamexxx7/ui-lua-script/main/gauge/NovaGauge.lua"))()
```

**จากไฟล์ในเครื่อง** (สำหรับทดสอบ) วาง `NovaGauge.lua` ในโฟลเดอร์ `workspace` ของ executor

```lua
local Nova = loadstring(readfile("NovaGauge.lua"))()
```

`Example.lua` ใช้แบบ GitHub เป็นค่าเริ่มต้น

## เริ่มต้นเร็ว

```lua
local Window = Nova:CreateWindow({ Title = "My Menu" })
local Tab = Window:AddTab("หลัก")
local Section = Tab:AddSection("ทั่วไป")

Section:AddToggle({
    Name = "เปิดใช้งาน",
    Flag = "Enabled",
    Callback = function(on)
        print(on)
    end,
})
```

โครงสร้างคือ **Window → Tab → Section → ชิ้นส่วน** ส่วนการ์ดตัวเลขและกราฟวางบน Tab โดยตรง

## Window

`Nova:CreateWindow(options)`

| ตัวเลือก | ค่าเริ่มต้น | ความหมาย |
|---|---|---|
| `Title` | `"Nova"` | ชื่อหน้าต่าง ถ้าสร้างชื่อเดิมซ้ำ อันเก่าจะถูกปิด |
| `SubTitle` | `""` | ข้อความรองใต้ชื่อ |
| `Theme` | `"Neon"` | ชื่อธีม ดูหัวข้อ "ธีม" |
| `Accent` | ตามธีม | `Color3` สีหลัก |
| `ToggleKey` | `Enum.KeyCode.RightShift` | ปุ่มเปิด/ปิดเมนู |
| `ConfigFolder` | `"NovaGauge"` | โฟลเดอร์เก็บไฟล์ตั้งค่า |
| `MobileButton` | เปิดเองบนจอสัมผัส | `true`/`false` บังคับแสดงหรือซ่อนปุ่มลอย |
| `Parent` | เลือกให้อัตโนมัติ | ที่วาง `ScreenGui` |

| เมธอด | ทำอะไร |
|---|---|
| `Window:AddTab(name)` | เพิ่มแท็บ |
| `Window:Notify(options)` | แจ้งเตือนมุมขวาล่าง |
| `Window:SetTheme("Ocean")` | เปลี่ยนธีม (ใช้สีหลักของธีมนั้น) |
| `Window:SetAccent(color)` / `Window:GetAccent()` | เปลี่ยน/อ่านสีหลัก |
| `Window:SetToggleKey(key)` | เปลี่ยนปุ่มเปิด/ปิด (`nil` คือปิดปุ่มลัด) |
| `Window:SetVisible(bool)` / `Window:Toggle()` | แสดง/ซ่อน |
| `Window:SaveConfig(name)` | บันทึกค่า คืน `true` ถ้าสำเร็จ |
| `Window:LoadConfig(name)` | โหลดค่า คืน `true` ถ้าสำเร็จ |
| `Window:ListConfigs()` | คืนรายชื่อไฟล์ตั้งค่า |
| `Window:Destroy()` | ปิดและล้างทุกอย่าง |

ปุ่ม `–` บนหน้าต่างคือซ่อน ปุ่ม `×` คือปิดถาวร ลากแถบหัวเพื่อย้ายหน้าต่าง

`Tab:Select()` ใช้สลับไปแท็บนั้นจากโค้ด

### Notify

| ตัวเลือก | ค่าเริ่มต้น |
|---|---|
| `Title` | `"Nova"` |
| `Content` | `""` |
| `Duration` | `4` (วินาที) |
| `Type` | ไม่ระบุ = สีหลัก, `"Success"`, `"Error"` |

## ธีม

`Neon` `Dark` `Light` `Midnight` `Cyberpunk` `Synthwave` `Dracula` `Crimson` `Emerald` `Matrix` `Ocean` `Sunset` `Gold` `AMOLED` `Sakura`

```lua
local Window = Nova:CreateWindow({ Title = "Menu", Theme = "Synthwave" })
Window:SetTheme("Matrix")
local names = Nova:GetThemes() -- ใช้เป็นรายการใน dropdown ได้
```

## ชิ้นส่วนใน Section

สร้างด้วย `Tab:AddSection(title)` (ไม่ใส่ `title` ก็ได้)

### ปุ่ม

```lua
local b = Section:AddButton({ Name = "กดฉัน", Callback = function() end })
b:SetText("ชื่อใหม่")
b:Fire() -- เรียก Callback จากโค้ด
```

### สวิตช์

```lua
Section:AddToggle({ Name = "สวิตช์", Default = false, Flag = "T", Callback = function(on) end })
```

### สไลเดอร์

```lua
Section:AddSlider({
    Name = "ค่า", Min = 0, Max = 100, Default = 0, Increment = 1,
    Suffix = "%", Flag = "S", Callback = function(number) end,
})
```

ค่าเริ่มต้น: `Min = 0`, `Max = 100`, `Increment = 1`, `Default = Min`

### ช่องพิมพ์

```lua
Section:AddInput({
    Name = "ชื่อ", Placeholder = "พิมพ์ที่นี่", Default = "", Numeric = false,
    Flag = "I", Callback = function(text, enterPressed) end,
})
```

`Callback` ทำงานเมื่อออกจากช่องพิมพ์ ถ้า `Numeric = true` จะรับเฉพาะตัวเลข (ค่าที่ได้ยังเป็น string)

### Dropdown

```lua
local d = Section:AddDropdown({
    Name = "โหมด", Options = { "A", "B" }, Default = "A", Multi = false,
    Flag = "D", Callback = function(choice) end,
})
d:Refresh({ "C", "D" }) -- เปลี่ยนรายการ (ค่าที่เลือกไว้ไม่ถูกล้าง)
```

ถ้า `Multi = true` ค่าที่ได้คือตาราง เช่น `{ "A", "B" }` และ `Default` ใส่เป็นตารางได้

### ตัวเลือกสี

```lua
Section:AddColorPicker({ Name = "สี", Default = Color3.new(1, 0, 0), Flag = "C", Callback = function(color) end })
```

กดแถบสีเพื่อกาง/พับ ขณะลาก `Callback` จะทำงานต่อเนื่อง

### ปุ่มลัด

```lua
Section:AddKeybind({
    Name = "ปุ่ม", Default = Enum.KeyCode.G, Flag = "K",
    Callback = function(key) end,   -- ทำงานเมื่อกดปุ่มนั้น
    OnChanged = function(key) end,  -- ทำงานเมื่อเปลี่ยนปุ่ม (key เป็น nil ได้)
})
```

กดที่กล่องแล้วกดปุ่มใหม่ `Backspace` = ล้าง, `Esc` = ยกเลิก รองรับเฉพาะคีย์บอร์ด

### ข้อความ

```lua
local l = Section:AddLabel("ข้อความ")
l:Set("ข้อความใหม่")

local p = Section:AddParagraph({ Title = "หัวข้อ", Content = "รายละเอียดยาว ๆ" })
p:Set("หัวข้อใหม่", "เนื้อหาใหม่")
```

## การ์ดตัวเลขและกราฟ

```lua
local Row = Tab:AddStatRow()
local Card = Row:AddCard({ Title = "ยอด", Value = "2.4k", Change = "+12%" })
Card:Set("3.0k", "+25%")
```

`Change` ที่ขึ้นต้นด้วย `+` เป็นสีเขียว `-` เป็นสีแดง แถวหนึ่งแสดงได้สูงสุด 3 ใบ (2 ใบบนจอแคบ) เกินนั้นขึ้นบรรทัดใหม่

```lua
local Chart = Tab:AddChart({
    Title = "กราฟ",
    Data = { 3, 8, 5, 12 },          -- ตัวเลขเท่านั้น
    Labels = { "1", "2", "3", "4" }, -- ไม่ใส่ก็ได้ แสดงสูงสุด 7 ป้าย
    Height = 170,
    Step = 3,                        -- ความกว้างแท่ง มากขึ้น = เบาขึ้นแต่เส้นหยาบขึ้น
})
Chart:Set({ 1, 2, 3 }, { "a", "b", "c" })
```

## ค่าและการบันทึก

สวิตช์ สไลเดอร์ ช่องพิมพ์ dropdown ตัวเลือกสี และปุ่มลัด มีเมธอดเหมือนกัน

```lua
control:Set(value)        -- เปลี่ยนค่าและเรียก callback (ปุ่มลัดเรียก OnChanged)
control:Set(value, true)  -- เปลี่ยนค่าเงียบ ๆ
control:Get()             -- อ่านค่า
```

สไลเดอร์จะเรียก callback เฉพาะเมื่อค่าเปลี่ยนจริง ปุ่มลัดที่ยังไม่ตั้ง `Get()` จะได้ `Enum.KeyCode.Unknown`

ใส่ `Flag` ให้ชิ้นส่วนที่อยากบันทึก (ห้ามซ้ำกัน) อ่านค่าจากที่อื่นได้ด้วย `Window.Flags["ชื่อ"]:Get()`

```lua
Window:SaveConfig("default")  -- เขียนไฟล์ NovaGauge/default.json
Window:LoadConfig("default")
```

- เรียก `LoadConfig` **หลัง** สร้างชิ้นส่วนครบแล้ว
- ต้องใช้ executor ที่มี `writefile`, `readfile`, `isfile` ถ้าไม่มีจะมีแจ้งเตือนแทนการ error
- ตัวอักษร `\ / : * ? " < > | .` ในชื่อไฟล์จะถูกตัดออก

## มือถือ

- ขนาดหน้าต่างย่อตามจอเอง
- มีปุ่มกลมลอย แตะเพื่อเปิด/ปิด ลากเพื่อย้าย
- ปุ่มลัดใช้ได้เฉพาะเมื่อมีคีย์บอร์ด

## ข้อจำกัด

- ยังไม่ได้ทดสอบการแสดงผลและการสัมผัสใน Roblox จริง
- กราฟเป็นเส้นเดียว ไม่มี tooltip
- การใช้ executor ผิดกฎของ Roblox บัญชีอาจถูกแบน

## หน้าปัดและไฟวิ่ง

แท็บอยู่ด้านบน หน้าปัดวงแหวนอยู่ซ้าย มีไฟวิ่งรอบขอบ

```lua
local Gauge = Window:AddGauge({
    Title = "F P S", Min = 0, Max = 60, Value = 0, Suffix = "",
    Source = function() return 60 end, -- ไม่ใส่ก็ได้ ถ้าใส่จะถูกเรียกวินาทีละครั้งตอนเมนูเปิด
})
Gauge:Set(42)
```

- ใส่ได้หลายอัน แนะนำไม่เกิน 3 อันจะได้ไม่ต้องเลื่อน
- `RunningLight = false` ใน `CreateWindow` ปิดไฟวิ่ง (เบาที่สุด)
- ธีมเริ่มต้นคือ `"Neon"`
- สวิตช์ใส่ `Description` ได้
