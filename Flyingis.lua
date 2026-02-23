--[[
   Fly Script with GUI Button (CHIIP Edition)
   Кнопка в углу экрана для включения/выключения полёта.
   Скорость меняется колёсиком мыши, отображается на кнопке.
]]

local player = game:GetService("Players").LocalPlayer
local mouse = player:GetMouse()
local uis = game:GetService("UserInputService")
local runService = game:GetService("RunService")
local camera = workspace.CurrentCamera

-- Настройки
local flySpeed = 50          -- базовая скорость
local speedMultiplier = 1    -- множитель
local flyEnabled = false

-- Переменные для физики
local bodyGyro, bodyVelocity
local flyConnection

-- Создание GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FlyGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Основная кнопка
local flyButton = Instance.new("TextButton")
flyButton.Name = "FlyButton"
flyButton.Size = UDim2.new(0, 150, 0, 50)
flyButton.Position = UDim2.new(0, 20, 0, 20)  -- левый верхний угол
flyButton.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
flyButton.BackgroundTransparency = 0.2
flyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
flyButton.Font = Enum.Font.GothamBold
flyButton.TextSize = 18
flyButton.Text = "Fly: OFF (Speed: 50)"
flyButton.Draggable = true  -- можно перетаскивать
flyButton.Active = true
flyButton.Parent = screenGui

-- Скругление углов
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = flyButton

-- Функция обновления текста кнопки
local function updateButtonText()
    local state = flyEnabled and "ON" or "OFF"
    local currentSpeed = math.floor(flySpeed * speedMultiplier + 0.5)
    flyButton.Text = string.format("Fly: %s (Speed: %d)", state, currentSpeed)
end

-- Функция включения/выключения полёта
local function toggleFly()
    flyEnabled = not flyEnabled
    
    local character = player.Character
    if not character then
        -- Если персонажа нет, просто меняем текст и выходим
        updateButtonText()
        return
    end
    
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    
    if not humanoid or not rootPart then
        flyEnabled = false  -- не можем летать без частей
        updateButtonText()
        return
    end
    
    if flyEnabled then
        -- Включаем полёт
        humanoid.PlatformStand = true
        
        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.P = 9e4
        bodyGyro.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
        bodyGyro.CFrame = rootPart.CFrame
        bodyGyro.Parent = rootPart
        
        bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        bodyVelocity.MaxForce = Vector3.new(9e4, 9e4, 9e4)
        bodyVelocity.Parent = rootPart
        
        -- Обработка движения каждый кадр
        flyConnection = runService.Heartbeat:Connect(function()
            if not flyEnabled or not character or not rootPart or not character.Parent then
                -- Автоматически выключаем, если персонаж исчез
                if flyEnabled then toggleFly() end
                return
            end
            
            -- Направление камеры
            local cameraCFrame = camera.CFrame
            local forward = cameraCFrame.LookVector
            local right = cameraCFrame.RightVector
            local up = cameraCFrame.UpVector
            
            -- Вектор движения от WASD (горизонт) и Q/E (вертикаль)
            local moveDirection = Vector3.new(
                (uis:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (uis:IsKeyDown(Enum.KeyCode.A) and 1 or 0),
                (uis:IsKeyDown(Enum.KeyCode.E) and 1 or 0) - (uis:IsKeyDown(Enum.KeyCode.Q) and 1 or 0),
                (uis:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (uis:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            )
            
            if moveDirection.Magnitude > 0 then
                moveDirection = moveDirection.Unit
            end
            
            -- Преобразуем в мировые координаты
            local targetVelocity = (forward * moveDirection.Z + right * moveDirection.X + up * moveDirection.Y) * flySpeed * speedMultiplier
            bodyVelocity.Velocity = targetVelocity
            
            -- Поворачиваем персонажа в сторону камеры
            bodyGyro.CFrame = cameraCFrame
        end)
        
    else
        -- Выключаем полёт
        if bodyGyro then bodyGyro:Destroy() bodyGyro = nil end
        if bodyVelocity then bodyVelocity:Destroy() bodyVelocity = nil end
        if flyConnection then flyConnection:Disconnect() flyConnection = nil end
        
        if humanoid and humanoid.Parent then
            humanoid.PlatformStand = false
        end
    end
    
    updateButtonText()
end

-- Нажатие на кнопку
flyButton.MouseButton1Click:Connect(toggleFly)

-- Регулировка скорости колёсиком мыши
mouse.WheelForward:Connect(function()
    speedMultiplier = math.min(speedMultiplier + 0.1, 5)
    updateButtonText()
end)

mouse.WheelBackward:Connect(function()
    speedMultiplier = math.max(speedMultiplier - 0.1, 0.2)
    updateButtonText()
end)

-- Сброс при смерти персонажа
player.CharacterAdded:Connect(function()
    if flyEnabled then
        -- Если персонаж умер во время полёта, выключаем режим
        flyEnabled = false
        -- Очищаем переменные (они могли быть уничтожены автоматически)
        bodyGyro = nil
        bodyVelocity = nil
        if flyConnection then flyConnection:Disconnect() flyConnection = nil end
        updateButtonText()
    end
end)

-- При запуске скрипта убеждаемся, что полёт выключен
flyEnabled = false
updateButtonText()

print("Fly GUI загружен. Нажми на кнопку для старта.")
