-- ==========================================================
-- CONFIGURACIÓN INICIAL Y VARIABLES
-- ==========================================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Variables de estado
local movementSpeed = 100 -- Velocidad por defecto (modificable por UI)
local isMoving = false
local spawnedPart = nil
local activeWeld = nil

-- ==========================================================
-- CREACIÓN DE LA INTERFAZ GRÁFICA (UI ESQUINA SUPERIOR DERECHA)
-- ==========================================================
local ScreenGui = Instance.new("ScreenGui")
local MainFrame = Instance.new("Frame")
local TextBox = Instance.new("TextBox")
local SubmitButton = Instance.new("TextButton")
local TitleLabel = Instance.new("TextLabel")

ScreenGui.Name = "DeltaAdvancedUI"
ScreenGui.Parent = CoreGui
ScreenGui.ResetOnSpawn = false

MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
MainFrame.AnchorPoint = Vector2.new(1, 0) 
MainFrame.Position = UDim2.new(1, -10, 0, 10) 
MainFrame.Size = UDim2.new(0, 240, 0, 140)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true

TitleLabel.Name = "TitleLabel"
TitleLabel.Parent = MainFrame
TitleLabel.BackgroundTransparency = 1
TitleLabel.Size = UDim2.new(1, 0, 0, 30)
TitleLabel.Font = Enum.Font.SourceSansBold
TitleLabel.Text = "VELOCIDAD DE IMPULSO (TECLA U)"
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.TextSize = 14

TextBox.Name = "NumericInput"
TextBox.Parent = MainFrame
TextBox.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
TextBox.Position = UDim2.new(0.1, 0, 0.3, 0)
TextBox.Size = UDim2.new(0.8, 0, 0, 30)
TextBox.Font = Enum.Font.SourceSans
TextBox.PlaceholderText = "Actual: " .. tostring(movementSpeed)
TextBox.Text = ""
TextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
TextBox.TextSize = 15
TextBox.ClearTextOnFocus = false

SubmitButton.Name = "SubmitButton"
SubmitButton.Parent = MainFrame
SubmitButton.BackgroundColor3 = Color3.fromRGB(0, 150, 136)
SubmitButton.Position = UDim2.new(0.1, 0, 0.65, 0)
SubmitButton.Size = UDim2.new(0.8, 0, 0, 30)
SubmitButton.Font = Enum.Font.SourceSansBold
SubmitButton.Text = "ACTUALIZAR VELOCIDAD"
SubmitButton.TextColor3 = Color3.fromRGB(255, 255, 255)
SubmitButton.TextSize = 14

-- Filtro numérico en tiempo real
TextBox:GetPropertyChangedSignal("Text"):Connect(function()
    local currentText = TextBox.Text
    local numericText = currentText:gsub("%D", "") 
    if currentText ~= numericText then
        TextBox.Text = numericText
    end
end)

-- Conexión de la UI: Actualizar variable de velocidad
SubmitButton.MouseButton1Click:Connect(function()
    local numericValue = tonumber(TextBox.Text)
    if numericValue and numericValue > 0 then
        movementSpeed = numericValue
        TextBox.PlaceholderText = "Actual: " .. tostring(movementSpeed)
        TextBox.Text = ""
        print("Nueva velocidad configurada: " .. movementSpeed .. " studs")
    end
end)

-- ==========================================================
-- LÓGICA DE LA PARTE MAESTRA (MANEJA TODO EL MOVIMIENTO)
-- ==========================================================
local function setupMasterPart(character)
    local rootPart = character:WaitForChild("HumanoidRootPart")
    
    -- Limpieza en caso de reaparición
    if spawnedPart then spawnedPart:Destroy() end
    
    -- Crear la parte maestra (La que realmente se moverá)
    spawnedPart = Instance.new("Part")
    spawnedPart.Name = "DeltaMasterMovementPart"
    spawnedPart.Size = Vector3.new(5, 1, 5)
    spawnedPart.Transparency = 1 -- Completamente invisible
    spawnedPart.CanCollide = false
    spawnedPart.CanTouch = false
    spawnedPart.CanQuery = false
    
    -- Inicialmente la parte está anclada para heredar estabilidad total
    spawnedPart.Anchored = true 
    spawnedPart.CFrame = rootPart.CFrame - Vector3.new(0, 3, 0) -- Situada debajo del jugador
    spawnedPart.Parent = workspace -- Ubicada en la raíz del juego para máxima estabilidad física
    
    -- Quitar propiedades físicas densas al personaje para evitar tirones de red
    for _, part in ipairs(character:GetChildren()) do
        if part:IsA("BasePart") then
            part.CustomPhysicalProperties = PhysicalProperties.new(0, 0, 0, 0, 0)
        end
    end

    -- SOLDAR AL JUGADOR: El jugador queda rígidamente sujeto a lo que haga la Parte
    activeWeld = Instance.new("WeldConstraint")
    activeWeld.Name = "PlayerMasterWeld"
    activeWeld.Part0 = spawnedPart
    activeWeld.Part1 = rootPart
    activeWeld.Parent = spawnedPart
end

-- Asegurar estabilidad al morir/reaparecer
LocalPlayer.CharacterAdded:Connect(setupMasterPart)
if LocalPlayer.Character then setupMasterPart(LocalPlayer.Character) end

-- ==========================================================
-- SISTEMA DE MOVIMIENTO BASADO EN LA PARTE MAESTRA (TECLA U)
-- ==========================================================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end -- Ignorar si escribe en chat o UI
    
    if input.KeyCode == Enum.KeyCode.U and not isMoving then
        local character = LocalPlayer.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        
        if rootPart and spawnedPart and activeWeld then
            isMoving = true
            
            -- Obtener la dirección horizontal de la cámara
            local cameraLook = Camera.CFrame.LookVector
            local moveDirection = Vector3.new(cameraLook.X, 0, cameraLook.Z).Unit
            
            -- Calcular destino basándose únicamente en la posición actual de la PARTE MAESTRA
            local currentPartPos = spawnedPart.Position
            local targetPartPos = currentPartPos + (moveDirection * movementSpeed)
            local targetPartCFrame = CFrame.new(targetPartPos, targetPartPos + moveDirection)
            
            -- CONFIGURACIÓN CLAVE: El jugador se mantiene rígidamente anclado a través del weld.
            -- El script solo le ordena moverse a la parte.
            local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.QuadOut, Enum.EasingDirection.Out)
            local tweenPart = TweenService:Create(spawnedPart, tweenInfo, {CFrame = targetPartCFrame})
            
            -- Ejecutar el movimiento en la parte independiente
            tweenPart:Play()
            tweenPart.Completed:Wait()
            
            isMoving = false
        end
    end
end)
