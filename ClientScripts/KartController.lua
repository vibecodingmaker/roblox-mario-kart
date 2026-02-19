-- Kart Controller (LocalScript)
-- Place in StarterPlayerScripts

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()

-- Configuration
local KART_CONFIG = {
    MAX_SPEED = 80,
    ACCELERATION = 40,
    DECELERATION = 30,
    TURN_SPEED = 120,
    DRIFT_TURN_SPEED = 180,
    BOOST_SPEED = 120,
    BOOST_DURATION = 2,
    GRIP = 0.95,
    DRIFT_GRIP = 0.7,
    JUMP_POWER = 50
}

-- State
local kart = nil
local seat = nil
local currentSpeed = 0
local currentTurn = 0
local isDrifting = false
local driftDirection = 0
local hasBoost = false
local boostTimer = 0
local currentItem = nil

-- Remote Events
local KartEvents = ReplicatedStorage:WaitForChild("KartEvents")
local UseItemEvent = KartEvents:WaitForChild("UseItem")
local DriftEvent = KartEvents:WaitForChild("Drift")

-- Find or create kart
local function setupKart()
    -- Wait for kart model in workspace
    kart = workspace:WaitForChild(player.Name .. "Kart", 5)
    
    if not kart then
        -- Create default kart
        kart = Instance.new("Model")
        kart.Name = player.Name .. "Kart"
        
        -- Main chassis
        local chassis = Instance.new("Part")
        chassis.Name = "Chassis"
        chassis.Size = Vector3.new(4, 1, 6)
        chassis.Position = character.HumanoidRootPart.Position
        chassis.Anchored = false
        chassis.Material = Enum.Material.SmoothPlastic
        chassis.BrickColor = BrickColor.new("Bright red")
        chassis.Parent = kart
        
        -- Vehicle seat
        seat = Instance.new("VehicleSeat")
        seat.Name = "DriveSeat"
        seat.Size = Vector3.new(2, 1, 2)
        seat.Position = chassis.Position + Vector3.new(0, 1, 0)
        seat.Parent = kart
        
        -- Wheels
        local wheelPositions = {
            {Vector3.new(-1.5, -0.5, 2), "FrontLeft"},
            {Vector3.new(1.5, -0.5, 2), "FrontRight"},
            {Vector3.new(-1.5, -0.5, -2), "BackLeft"},
            {Vector3.new(1.5, -0.5, -2), "BackRight"}
        }
        
        for _, pos in ipairs(wheelPositions) do
            local wheel = Instance.new("Part")
            wheel.Name = pos[2]
            wheel.Shape = Enum.PartType.Cylinder
            wheel.Size = Vector3.new(1, 1, 1)
            wheel.Position = chassis.Position + pos[1]
            wheel.Material = Enum.Material.SmoothPlastic
            wheel.BrickColor = BrickColor.new("Black")
            wheel.Parent = kart
            
            -- Wheel constraint
            local constraint = Instance.new("HingeConstraint")
            constraint.Part0 = chassis
            constraint.Part1 = wheel
            constraint.Parent = wheel
        end�
d
        kart.PrimaryPart = chassis
        kart.Parent = workspace
    else
        seat = kart:FindFirstChild("DriveSeat")
    end
    
    -- Sit player in kart
    if seat then
        seat:Sit(character.Humanoid)
    end
end

-- Input handling
local throttle = 0
local steering = 0
local driftInput = false
local itemInput = false

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    -- Accelerate
    if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
        throttle = 1
    end
    
    -- Brake/Reverse
    if input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then
        throttle = -0.5
    end
    
    -- Steer Left
    if input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left then
        steering = -1
    end
    
    -- Steer Right
    if input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then
        steering = 1
    end
    
    -- Drift
    if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.LeftShift then
        driftInput = true
        if math.abs(currentSpeed) > 10 then
            isDrifting = true
            driftDirection = steering
            DriftEvent:FireServer(true, driftDirection)
        end
    end
    
    -- Use Item
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Return then
        if currentItem and not itemInput then
            itemInput = true
            UseItemEvent:FireServer(currentItem)
            currentItem = nil
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.S or 
       input.KeyCode == Enum.KeyCode.Up or input.KeyCode == Enum.KeyCode.Down then
        throttle = 0
    end
    
    if input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.D or
       input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Right then
        steering = 0
    end
    
    if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.LeftShift then
        driftInput = false
        if isDrifting then
            isDrifting = false
            DriftEvent:FireServer(false, 0)
            
            -- Mini-boost after drift
            if math.abs(driftDirection) > 0.5 then
                hasBoost = true
                boostTimer = KART_CONFIG.BOOST_DURATION * 0.5
            end
        end
    end
    
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Return then
        itemInput = false
    end
end)

-- Physics update
RunService.Heartbeat:Connect(function(deltaTime)
    if not seat or not kart then return end
    
    local maxSpeed = hasBoost and KART_CONFIG.BOOST_SPEED or KART_CONFIG.MAX_SPEED
    local grip = isDrifting and KART_CONFIG.DRIFT_GRIP or KART_CONFIG.GRIP
    local turnSpeed = isDrifting and KART_CONFIG.DRIFT_TURN_SPEED or KART_CONFIG.TURN_SPEED
    
    -- Acceleration
    if throttle ~= 0 then
        currentSpeed = currentSpeed + (throttle * KART_CONFIG.ACCELERATION * deltaTime)
    else
        -- Deceleration
        if currentSpeed > 0 then
            currentSpeed = math.max(0, currentSpeed - KART_CONFIG.DECELERATION * deltaTime)
        elseif currentSpeed < 0 then
            currentSpeed = math.min(0, currentSpeed + KART_CONFIG.DECELERATION * deltaTime)
        end
    end
    
    -- Speed limit
    currentSpeed = math.clamp(currentSpeed, -maxSpeed * 0.5, maxSpeed)
    
    -- Boost timer
    if hasBoost then
        boostTimer = boostTimer - deltaTime
        if boostTimer <= 0 then
            hasBoost = false
        end
    end
    
    -- Steering
    if math.abs(currentSpeed) > 5 then
        local speedFactor = math.abs(currentSpeed) / maxSpeed
        local turnAmount = steering * turnSpeed * speedFactor * deltaTime
        
        if isDrifting then
            -- Drift physics
            seat.Steer = driftDirection * 1
            seat.Torque = math.abs(driftDirection) * 500
        else
            -- Normal steering
            seat.Steer = steering
        end
    else
        seat.Steer = 0
    end
    
    -- Apply throttle to seat
    seat.Throttle = currentSpeed / maxSpeed
    
    -- Visual effects for boost
    if hasBoost then
        -- Add boost particles/effects here
        local boostParticles = kart:FindFirstChild("BoostParticles")
        if boostParticles then
            boostParticles.Enabled = true
        end
    end
end)

-- Receive item from server
KartEvents:WaitForChild("GiveItem").OnClientEvent:Connect(function(itemType)
    currentItem = itemType
    print("Received item: " .. itemType)
end)

-- Initialize
setupKart()

print("Kart Controller loaded for " .. player.Name)