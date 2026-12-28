-- HUD con las instrucciones del obby
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "ObbyHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 0.4
title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.Position = UDim2.new(0, 12, 0, 12)
title.Size = UDim2.new(0, 560, 0, 42)
title.Text = "Obby Extremo: pisa los pads azules, recoge monedas y llega a la meta"
title.Parent = gui

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 0.4
hint.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
hint.TextColor3 = Color3.fromRGB(255, 220, 120)
hint.Font = Enum.Font.Gotham
hint.TextScaled = true
hint.Position = UDim2.new(0, 12, 1, -52)
hint.Size = UDim2.new(0, 420, 0, 36)
hint.Text = "Si caes en la lava, vuelves a tu ultimo checkpoint"
hint.Parent = gui
