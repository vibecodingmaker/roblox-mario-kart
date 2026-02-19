-- Checkpoint System (Script)
-- Place in ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Configuration
local CHECKPOINT_SIZE = Vector3.new(20, 20, 5)
local CHECKPOINT_COLOR = Color3.fromRGB(0, 255, 0)
local CHECKPOINT_TRANSPARENCY = 0.7

-- Create checkpoint parts
local function createCheckpoint(position, order, isStartFinish)
    local checkpoint = Instance.new("Part")
    checkpoint.Name = tostring(order)
    checkpoint.Size = CHECKPOINT_SIZE
    checkpoint.Position = position
    checkpoint.Anchored = true
    checkpoint.CanCollide = false
    checkpoint.Transparency = CHECKPOINT_TRANSPARENCY
    checkpoint.BrickColor = isStartFinish and BrickColor.new("Bright red") or BrickColor.new("Bright green")
    checkpoint.Material = Enum.Material.ForceField
    checkpoint.Parent = workspace:FindFirstChild("Checkpoints") or workspace
    
    -- Visual marker
    local marker = Instance.new("BillboardGui")
    marker.Size = UDim2.new(0, 100, 0, 50)
    marker.StudsOffset = Vector3.new(0, 10, 0)
    marker.AlwaysOnTop = true
    marker.Parent = checkpoint
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = isStartFinish and "START/FINISH" or "CP " .. order
    label.TextColor3 = isStartFinish and Color3.fromRGB(255, 255, 0) or Color3.fromRGB(0, 255, 0)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = marker
    
    -- Particle effect
    local attachment = Instance.new("Attachment")
    attachment.Position = Vector3.new(0, 0, 0)
    attachment.Parent = checkpoint
    
    local particles = Instance.new("ParticleEmitter")
    particles.Texture = "rbxassetid://258128463"
    particles.Color = ColorSequence.new(isStartFinish and Color3.fromRGB(255, 255, 0) or Color3.fromRGB(0, 255, 0))
    particles.Size = NumberSequence.new(2)
    particles.Rate = 10
    particles.Lifetime = NumberRange.new(1, 2)
    particles.Parent = attachment
    
    return checkpoint
end

-- Generate sample track (for testing)
local function generateSampleTrack()
    local checkpointsFolder = Instance.new("Folder")
    checkpointsFolder.Name = "Checkpoints"
    checkpointsFolder.Parent = workspace
    
    -- Simple oval track
    local center = Vector3.new(0, 5, 0)
    local radius = 100
    local numCheckpoints = 8
    
    for i = 1, numCheckpoints do
        local angle = (i / numCheckpoints) * math.pi * 2
        local x = center.X + math.cos(angle) * radius
        local z = center.Z + math.sin(angle) * radius
        local position = Vector3.new(x, center.Y, z)
        
        createCheckpoint(position, i, i == 1)
    end
    
    print("Generated sample track with " .. numCheckpoints .. " checkpoints")
end

-- Item Box Spawner
local function createItemBoxSpawns()
    local spawnsFolder = Instance.new("Folder")
    spawnsFolder.Name = "ItemBoxSpawns"
    spawnsFolder.Parent = workspace
    
    -- Place item boxes along the track
    local checkpoints = workspace:FindFirstChild("Checkpoints")
    if checkpoints then
        for i, cp in ipairs(checkpoints:GetChildren()) do
            -- Place item box slightly before each checkpoint
            local spawn = Instance.new("Part")
            spawn.Name = "ItemSpawn" .. i
            spawn.Size = Vector3.new(1, 1, 1)
            spawn.Shape = Enum.PartType.Ball
            spawn.Position = cp.Position - cp.CFrame.LookVector * 15
            spawn.Anchored = true
            spawn.CanCollide = false
            spawn.BrickColor = BrickColor.new("Bright orange")
            spawn.Transparency = 1
            spawn.Parent = spawnsFolder
        end
    end
    
    print("Created item box spawn points")
end

-- Initialize track
local function initTrack()
    -- Check if checkpoints exist
    if not workspace:FindFirstChild("Checkpoints") then
        generateSampleTrack()
    end
    
    -- Create item box spawns
    if not workspace:FindFirstChild("ItemBoxSpawns") then
        createItemBoxSpawns()
    end
end

-- Admin command to regenerate track
Players.PlayerAdded:Connect(function(player)
    player.Chatted:Connect(function(message)
        if player.UserId == game.CreatorId then
            if message:lower() == "/gentrack" then
                -- Remove existing checkpoints
                local existing = workspace:FindFirstChild("Checkpoints")
                if existing then existing:Destroy() end
                
                local existingSpawns = workspace:FindFirstChild("ItemBoxSpawns")
                if existingSpawns then existingSpawns:Destroy() end
                
                initTrack()
                print("Track regenerated!")
            end
        end
    end)
end)

-- Initialize
initTrack()

print("Checkpoint System loaded!")
print("Use /gentrack to regenerate sample track")