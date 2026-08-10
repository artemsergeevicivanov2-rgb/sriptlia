local CONFIG = {
    NOMBRE_JUEGO = "Telegram - @FakeTrain",
    TIEMPO_FARMEO = 1,
    RUTA_OBJETIVO = "",
    POSICION_OBJETIVO = "-954, 6, 2833",
    VELOCIDAD_PERSONAJE = 16, -- Базовая скорость (16 — дефолт в Roblox, множитель 1)
}

-- =============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- =============================================================================
local function obtenerPosicionDesdeString(posString)
    if not posString or posString == "" then return nil end
    local numeros = {}
    for num in posString:gmatch("[%-]?[%d]+%.?[%d]*") do
        table.insert(numeros, tonumber(num))
    end
    if #numeros >= 3 then
        return Vector3.new(numeros[1], numeros[2], numeros[3])
    end
    return nil
end

local function obtenerDestino()
    if CONFIG.POSICION_OBJETIVO and CONFIG.POSICION_OBJETIVO ~= "" then
        local pos = obtenerPosicionDesdeString(CONFIG.POSICION_OBJETIVO)
        if pos then
            return CFrame.new(pos)
        end
    end
    return nil
end

-- =============================================================================
-- SISTEMA ANTI-AFK
-- =============================================================================
pcall(function()
    local coreGui = game:GetService("CoreGui")
    if coreGui:FindFirstChild("RobloxGui") then
        local networkPause = coreGui.RobloxGui:FindFirstChild("CoreScripts/NetworkPause")
        if networkPause then networkPause:Destroy() end
    end
end)

local VirtualUser = game:GetService("VirtualUser")
game:GetService("Players").LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new(0, 0))
end)

-- =============================================================================
-- СЕРВИСЫ И ПЕРЕМЕННЫЕ
-- =============================================================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local farmActivo = false
local farmConnection = nil
local velocidadActiva = false
local velocidadConnection = nil
local minimizado = false

if PlayerGui:FindFirstChild("FakeTrainMenuGui") then
    PlayerGui.FakeTrainMenuGui:Destroy()
end

-- =============================================================================
-- СИСТЕМА УВЕДОМЛЕНИЙ
-- =============================================================================
local function crearNotificacion(mensaje, tipo)
    tipo = tipo or "info"
    local colores = {
        info = Color3.fromRGB(60, 150, 255),
        exito = Color3.fromRGB(50, 200, 80),
        error = Color3.fromRGB(255, 60, 60),
        advertencia = Color3.fromRGB(255, 180, 40),
        naranja = Color3.fromRGB(255, 150, 50),
        celeste = Color3.fromRGB(100, 180, 255),
    }

    local notifGui = Instance.new("ScreenGui")
    notifGui.Name = "FakeTrainNotif_" .. tostring(tick())
    notifGui.ResetOnSpawn = false
    notifGui.Parent = PlayerGui

    local notifFrame = Instance.new("Frame")
    notifFrame.Size = UDim2.new(0, 300, 0, 50)
    notifFrame.Position = UDim2.new(1, 20, 0.85, 0)
    notifFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    notifFrame.BackgroundTransparency = 0.05
    notifFrame.BorderSizePixel = 0
    notifFrame.Parent = notifGui

    local notifCorner = Instance.new("UICorner")
    notifCorner.CornerRadius = UDim.new(0, 8)
    notifCorner.Parent = notifFrame

    local notifStroke = Instance.new("UIStroke")
    notifStroke.Color = colores[tipo] or colores.info
    notifStroke.Thickness = 2
    notifStroke.Parent = notifFrame

    local mensajeLabel = Instance.new("TextLabel")
    mensajeLabel.Size = UDim2.new(1, -20, 1, 0)
    mensajeLabel.Position = UDim2.new(0, 10, 0, 0)
    mensajeLabel.BackgroundTransparency = 1
    mensajeLabel.Font = Enum.Font.GothamBold
    mensajeLabel.TextSize = 13
    mensajeLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
    mensajeLabel.TextWrapped = true
    mensajeLabel.Text = mensaje
    mensajeLabel.Parent = notifFrame

    notifFrame:TweenPosition(UDim2.new(1, -320, 0.85, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.3, true)

    task.delay(2, function()
        notifFrame:TweenPosition(UDim2.new(1, 20, 0.85, 0), Enum.EasingDirection.In, Enum.EasingStyle.Quart, 0.3, true, function()
            notifGui:Destroy()
        end)
    end)
end

-- =============================================================================
-- ИНТЕРФЕЙС (UI)
-- =============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "FakeTrainMenuGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 300, 0, 345)
MainFrame.Position = UDim2.new(0.5, -150, 0.4, -170)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.BackgroundTransparency = 0.1
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(60, 60, 75)
UIStroke.Thickness = 1.5
UIStroke.Parent = MainFrame

-- Заголовок
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 50)
TitleBar.BackgroundTransparency = 1
TitleBar.Parent = MainFrame

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -50, 0, 22)
TitleLabel.Position = UDim2.new(0, 15, 0, 6)
TitleLabel.Text = "Telegram - @FakeTrain"
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Parent = TitleBar

local GameLabel = Instance.new("TextLabel")
GameLabel.Size = UDim2.new(1, -50, 0, 18)
GameLabel.Position = UDim2.new(0, 15, 0, 26)
GameLabel.Text = CONFIG.NOMBRE_JUEGO
GameLabel.Font = Enum.Font.GothamMedium
GameLabel.TextSize = 12
GameLabel.TextColor3 = Color3.fromRGB(150, 150, 170)
GameLabel.BackgroundTransparency = 1
GameLabel.Parent = TitleBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 30, 0, 30)
MinimizeBtn.Position = UDim2.new(1, -38, 0, 10)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
MinimizeBtn.BackgroundTransparency = 0.3
MinimizeBtn.Text = "_"
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 16
MinimizeBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
MinimizeBtn.Parent = TitleBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = MinimizeBtn

-- Контент
local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, 0, 1, -50)
ContentFrame.Position = UDim2.new(0, 0, 0, 50)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

-- Поле ввода координат
local CoordsBox = Instance.new("TextBox")
CoordsBox.Size = UDim2.new(1, -40, 0, 35)
CoordsBox.Position = UDim2.new(0, 20, 0, 15)
CoordsBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
CoordsBox.Text = CONFIG.POSICION_OBJETIVO
CoordsBox.PlaceholderText = "X, Y, Z (например: 0, 10, 0)"
CoordsBox.Font = Enum.Font.GothamMedium
CoordsBox.TextSize = 12
CoordsBox.TextColor3 = Color3.fromRGB(255, 255, 255)
CoordsBox.Parent = ContentFrame

local BoxCorner = Instance.new("UICorner")
BoxCorner.CornerRadius = UDim.new(0, 6)
BoxCorner.Parent = CoordsBox

-- Кнопка Телепорта
local AutoWinBtn = Instance.new("TextButton")
AutoWinBtn.Size = UDim2.new(1, -40, 0, 40)
AutoWinBtn.Position = UDim2.new(0, 20, 0, 60)
AutoWinBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
AutoWinBtn.Text = "Выключено"
AutoWinBtn.Font = Enum.Font.GothamBold
AutoWinBtn.TextSize = 14
AutoWinBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
AutoWinBtn.Parent = ContentFrame

local BtnCorner = Instance.new("UICorner")
BtnCorner.CornerRadius = UDim.new(0, 8)
BtnCorner.Parent = AutoWinBtn

-- Кнопка "Узнать координаты"
local GetCoordsBtn = Instance.new("TextButton")
GetCoordsBtn.Size = UDim2.new(1, -40, 0, 35)
GetCoordsBtn.Position = UDim2.new(0, 20, 0, 110)
GetCoordsBtn.BackgroundColor3 = Color3.fromRGB(235, 155, 105)
GetCoordsBtn.Text = "📍 Узнать координаты"
GetCoordsBtn.Font = Enum.Font.GothamBold
GetCoordsBtn.TextSize = 13
GetCoordsBtn.TextColor3 = Color3.fromRGB(40, 35, 30)
GetCoordsBtn.Parent = ContentFrame

local GetCorner = Instance.new("UICorner")
GetCorner.CornerRadius = UDim.new(0, 8)
GetCorner.Parent = GetCoordsBtn

-- Поле ввода значения скорости (Множителя)
local SpeedBox = Instance.new("TextBox")
SpeedBox.Size = UDim2.new(1, -40, 0, 35)
SpeedBox.Position = UDim2.new(0, 20, 0, 155)
SpeedBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
SpeedBox.Text = "1"
SpeedBox.PlaceholderText = "Введите скорость (1 = дефолт)"
SpeedBox.Font = Enum.Font.GothamMedium
SpeedBox.TextSize = 12
SpeedBox.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedBox.Parent = ContentFrame

local SpeedBoxCorner = Instance.new("UICorner")
SpeedBoxCorner.CornerRadius = UDim.new(0, 6)
SpeedBoxCorner.Parent = SpeedBox

-- Кнопка "Скорость" (Светло-голубой с синеватым оттенком)
local SpeedBtn = Instance.new("TextButton")
SpeedBtn.Size = UDim2.new(1, -40, 0, 40)
SpeedBtn.Position = UDim2.new(0, 20, 0, 200)
SpeedBtn.BackgroundColor3 = Color3.fromRGB(45, 70, 100) -- Сине-белый оттенок при выключении
SpeedBtn.Text = "Скорость: Выключено"
SpeedBtn.Font = Enum.Font.GothamBold
SpeedBtn.TextSize = 14
SpeedBtn.TextColor3 = Color3.fromRGB(220, 240, 255)
SpeedBtn.Parent = ContentFrame

local SpeedBtnCorner = Instance.new("UICorner")
SpeedBtnCorner.CornerRadius = UDim.new(0, 8)
SpeedBtnCorner.Parent = SpeedBtn

-- Текст статуса телепорта
local WarningLabel = Instance.new("TextLabel")
WarningLabel.Size = UDim2.new(1, -40, 0, 30)
WarningLabel.Position = UDim2.new(0, 20, 0, 250)
WarningLabel.BackgroundTransparency = 1
WarningLabel.Text = "Телепорт активен!"
WarningLabel.Font = Enum.Font.GothamMedium
WarningLabel.TextSize = 11
WarningLabel.TextColor3 = Color3.fromRGB(100, 220, 100)
WarningLabel.Visible = false
WarningLabel.Parent = ContentFrame

-- Обновление координат из поля
CoordsBox.FocusLost:Connect(function()
    CONFIG.POSICION_OBJETIVO = CoordsBox.Text
    crearNotificacion("Координаты обновлены!", "info")
end)

-- Логика кнопки "Узнать координаты"
GetCoordsBtn.MouseButton1Click:Connect(function()
    local character = LocalPlayer.Character
    if character and character:FindFirstChild("HumanoidRootPart") then
        local pos = character.HumanoidRootPart.Position
        local posString = string.format("%.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z)
        
        pcall(function()
            setclipboard(posString)
        end)
        
        CoordsBox.Text = posString
        CONFIG.POSICION_OBJETIVO = posString
        crearNotificacion("Координаты скопированы: " .. posString, "naranja")
    else
        crearNotificacion("Персонаж не найден!", "error")
    end
end)

-- =============================================================================
-- ПЕРЕТАСКИВАНИЕ МЕНЮ МЫШЬЮ
-- =============================================================================
local dragging, dragInput, dragStart, startPos

TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Минимизация
MinimizeBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    if minimizado then
        ContentFrame.Visible = false
        MainFrame:TweenSize(UDim2.new(0, 300, 0, 50), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true)
        MinimizeBtn.Text = "+"
    else
        MainFrame:TweenSize(UDim2.new(0, 300, 0, 345), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.2, true, function()
            ContentFrame.Visible = true
        end)
        MinimizeBtn.Text = "_"
    end
end)

-- =============================================================================
-- ЛОГИКА ТЕЛЕПОРТА
-- =============================================================================
local function comenzarFarm()
    farmConnection = task.spawn(function()
        while farmActivo do
            local character = LocalPlayer.Character
            if character then
                local rootPart = character:FindFirstChild("HumanoidRootPart")
                local humanoid = character:FindFirstChildOfClass("Humanoid")

                if rootPart and humanoid and humanoid.Health > 0 then
                    local dest = obtenerDestino()
                    if dest then
                        pcall(function()
                            rootPart.CFrame = dest
                        end)
                    end
                end
            end
            task.wait(CONFIG.TIEMPO_FARMEO)
        end
    end)
end

AutoWinBtn.MouseButton1Click:Connect(function()
    farmActivo = not farmActivo
    if farmActivo then
        AutoWinBtn.Text = "Включено"
        AutoWinBtn.BackgroundColor3 = Color3.fromRGB(35, 100, 50)
        WarningLabel.Visible = true
        crearNotificacion("Телепортация активирована!", "exito")
        comenzarFarm()
    else
        AutoWinBtn.Text = "Выключено"
        AutoWinBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
        WarningLabel.Visible = false
        crearNotificacion("Телепортация деактивирована", "info")
        farmActivo = false
        if farmConnection then
            task.cancel(farmConnection)
            farmConnection = nil
        end
    end
end)

-- =============================================================================
-- ЛОГИКА СКОРОСТИ
-- =============================================================================
SpeedBtn.MouseButton1Click:Connect(function()
    velocidadActiva = not velocidadActiva
    if velocidadActiva then
        SpeedBtn.Text = "Скорость: Включено"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(80, 160, 220) -- Светло-голубой с синеватым оттенком
        crearNotificacion("Скорость активирована!", "celeste")
        
        velocidadConnection = RunService.RenderStepped:Connect(function()
            local character = LocalPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    local mult = tonumber(SpeedBox.Text) or 1
                    humanoid.WalkSpeed = 16 * mult
                end
            end
        end)
    else
        SpeedBtn.Text = "Скорость: Выключено"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(45, 70, 100) -- Глубокий синий с оттенком белого
        crearNotificacion("Скорость сброшена", "info")
        
        if velocidadConnection then
            velocidadConnection:Disconnect()
            velocidadConnection = nil
        end
        
        local character = LocalPlayer.Character
        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid.WalkSpeed = 16 -- Сброс на дефолтную скорость
            end
        end
    end
end)

crearNotificacion("Telegram - @FakeTrain загружен успешно!", "exito")