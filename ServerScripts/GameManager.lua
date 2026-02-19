-- Game Manager (Script)
-- Place in ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Remote Events setup
local KartEvents = Instance.new("Folder")
KartEvents.Name = "KartEvents"
KartEvents.Parent = ReplicatedStorage

local events = {
    "UseItem",
    "Drift",
    "GiveItem",
    "UpdateLap",
    "RaceStart",
    "RaceFinish",
    "PlayerPosition"
}

for _, eventName in ipairs(events) do
    local event = Instance.new("RemoteEvent")
    event.Name = eventName
    event.Parent = KartEvents
end

-- Game Configuration
local RACE_CONFIG = {
    TOTAL_LAPS = 3,
    COUNTDOWN_TIME = 3,
    MAX_PLAYERS = 8,
    ITEM_BOX_COOLDOWN = 10,
    CHECKPOINT_RADIUS = 20
}

-- Game State
local GameState = {
    WAITING = "WAITING",
    COUNTDOWN = "COUNTDOWN",
    RACING = "RACING",
    FINISHED = "FINISHED"
}

local currentState = GameState.WAITING
local playerData = {}
local checkPoints = {}
local startTime = 0
local finishOrder = {}

-- Initialize player data
local function initPlayerData(player)
    playerData[player.UserId] = {
        player = player,
        lap = 0,
        checkpoint = 0,
        position = 0,
        finishTime = nil,
        items = {},
        isDrifting = false,
        driftTime = 0
    }
end

-- Clean up player data
local function removePlayerData(player)
    playerData[player.UserId] = nil
end

-- Setup checkpoints
local function setupCheckpoints()
    local checkpointFolder = workspace:FindFirstChild("Checkpoints")
    if not checkpointFolder then
        warn("No Checkpoints folder found in workspace!")
        return
    end
    
    local points = checkpointFolder:GetChildren()
    table.sort(points, function(a, b)
        return tonumber(a.Name) < tonumber(b.Name)
    end)
    
    for i, point in ipairs(points) do
        table.insert(checkPoints, {
            position = point.Position,
            order = i,
            part = point
        })
    end
    
    print("Loaded " .. #checkPoints .. " checkpoints")
end

-- Item System
local ITEMS = {
    GREEN_SHELL = {
        name = "Green Shell",
        type = "projectile",
        damage = 1,
        speed = 60,
        color = Color3.fromRGB(0, 255, 0)
    },
    RED_SHELL = {
        name = "Red Shell",
        type = "homing",
        damage = 1,
        speed = 70,
        color = Color3.fromRGB(255, 0, 0)
    },
    BANANA = {
        name = "Banana",
        type = "trap",
        damage = 0,
        slipDuration = 2,
        color = Color3.fromRGB(255, 255, 0)
    },
    MUSHROOM = {
        name = "Mushroom",
        type = "boost",
        boostAmount = 30,
        duration = 3,
        color = Color3.fromRGB(255, 100, 100)
    },
    STAR = {
        name = "Star",
        type = "invincibility",
        speedBoost = 20,
        duration = 8,
        color = Color3.fromRGB(255, 255, 100)
    },
    LIGHTNING = {
        name = "Lightning",
        type = "attack_all",
        damage = 0,
        shrinkDuration = 5,
        color = Color3.fromRGB(255, 255, 0)
    }
}

-- Item probabilities (better items for lower positions)
local function getRandomItem(playerPosition, totalPlayers)
    local positionRatio = playerPosition / totalPlayers
    
    local itemPool = {}
    
    if positionRatio > 0.7 then -- Last place gets better items
        itemPool = {
            "STAR", "STAR", "STAR",
            "LIGHTNING", "LIGHTNING",
            "MUSHROOM", "MUSHROOM", "MUSHROOM",
            "RED_SHELL", "RED_SHELL"
        }
    elseif positionRatio > 0.4 then -- Middle positions
        itemPool = {
            "MUSHROOM", "MUSHROOM", "MUSHROOM",
            "RED_SHELL", "RED_SHELL",
            "GREEN_SHELL", "GREEN_SHELL",
            "BANANA", "BANANA"
        }
    else -- First place gets weaker items
        itemPool = {
            "GREEN_SHELL", "GREEN_SHELL", "GREEN_SHELL",
            "BANANA", "BANANA", "BANANA",
            "BANANA", "BANANA"
        }
    end
    
    return itemPool[math.random(1, #itemPool)]
end

-- Create item box
local function createItemBox(position)
    local box = Instance.new("Part")
    box.Name = "ItemBox"
    box.Shape = Enum.PartType.Ball
    box.Size = Vector3.new(4, 4, 4)
    box.Position = position
    box.Anchored = true
    box.CanCollide = false
    box.Material = Enum.Material.Neon
    box.BrickColor = BrickColor.new("Bright orange")
    box.Transparency = 0.3
    
    -- Floating animation
    local floatAnim = Instance.new("BodyPosition")
    floatAnim.Parent = box
    
    -- Rotation animation
    local rotAnim = Instance.new("BodyAngularVelocity")
    rotAnim.AngularVelocity = Vector3.new(0, 5, 0)
    rotAnim.Parent = box
    
    -- Particle effect
    local attachment = Instance.new("Attachment")
    attachment.Parent = box
    
    local particles = Instance.new("ParticleEmitter")
    particles.Texture = "rbxassetid://243660364" -- Question mark texture
    particles.Rate = 5
    particles.Lifetime = NumberRange.new(1, 2)
    particles.Parent = attachment
    
    box.Parent = workspace
    return box
end

-- Spawn item boxes around track
local function spawnItemBoxes()
    local spawnPoints = workspace:FindFirstChild("ItemBoxSpawns")
    if not spawnPoints then return end
    
    for _, point in ipairs(spawnPoints:GetChildren()) do
        createItemBox(point.Position)
    end
end

-- Process item usage
KartEvents:WaitForChild("UseItem").OnServerEvent:Connect(function(player, itemType)
    local data = playerData[player.UserId]
    if not data then return end
    
    local item = ITEMS[itemType]
    if not item then return end
    
    print(player.Name .. " used " .. item.name)
    
    -- Handle different item types
    if item.type == "projectile" or item.type == "homing" then
        -- Spawn shell projectile
        local shell = Instance.new("Part")
        shell.Name = item.name
        shell.Size = Vector3.new(1.5, 1.5, 1.5)
        shell.Shape = Enum.PartType.Ball
        shell.BrickColor = BrickColor.new(item.color)
        shell.Material = Enum.Material.SmoothPlastic
        
        -- Find player kart
        local kart = workspace:FindFirstChild(player.Name .. "Kart")
        if kart then
            shell.CFrame = kart.PrimaryPart.CFrame * CFrame.new(0, 2, -5)
            shell.Velocity = -kart.PrimaryPart.CFrame.LookVector * item.speed
        end
        
        shell.Parent = workspace
        
        -- Collision detection
        shell.Touched:Connect(function(hit)
            local hitPlayer = Players:GetPlayerFromCharacter(hit.Parent)
            if hitPlayer and hitPlayer ~= player then
                -- Hit another player
                shell:Destroy()
                -- Apply stun/damage
            end
        end)
        
        -- Auto destroy after 5 seconds
        game:GetService("Debris"):AddItem(shell, 5)
        
    elseif item.type == "trap" then
        -- Drop banana behind kart
        local kart = workspace:FindFirstChild(player.Name .. "Kart")
        if kart then
            local banana = Instance.new("Part")
            banana.Name = "Banana"
            banana.Size = Vector3.new(1, 0.5, 1)
            banana.BrickColor = BrickColor.new(item.color)
            banana.CFrame = kart.PrimaryPart.CFrame * CFrame.new(0, 0.5, -6)
            banana.Parent = workspace
            
            game:GetService("Debris"):AddItem(banana, 30)
        end
        
    elseif item.type == "boost" then
        -- Apply boost to player
        KartEvents:WaitForChild("GiveItem"):FireClient(player, "BOOST", item.boostAmount)
        
    elseif item.type == "invincibility" then
        -- Star power
        KartEvents:WaitForChild("GiveItem"):FireClient(player, "STAR", item.duration)
        
    elseif item.type == "attack_all" then
        -- Lightning hits all other players
        for uid, pData in pairs(playerData) do
            if uid ~= player.UserId then
                KartEvents:WaitForChild("GiveItem"):FireClient(pData.player, "SHRUNK", item.shrinkDuration)
            end
        end
    end
end)

-- Handle drifting
KartEvents:WaitForChild("Drift").OnServerEvent:Connect(function(player, isDrifting, direction)
    local data = playerData[player.UserId]
    if not data then return end
    
    data.isDrifting = isDrifting
    if isDrifting then
        data.driftTime = tick()
    else
        -- Calculate drift boost
        local driftDuration = tick() - data.driftTime
        if driftDuration > 1.5 then
            -- Mini boost
            KartEvents:WaitForChild("GiveItem"):FireClient(player, "MINI_BOOST", 1.5)
        elseif driftDuration > 3 then
            -- Super mini boost
            KartEvents:WaitForChild("GiveItem"):FireClient(player, "MINI_BOOST", 2.5)
        end
    end
end)

-- Check player positions on track
local function updatePlayerProgress()
    for uid, data in pairs(playerData) do
        local player = data.player
        local kart = workspace:FindFirstChild(player.Name .. "Kart")
        
        if kart then
            local kartPos = kart.PrimaryPart.Position
            
            -- Find nearest checkpoint
            for i, cp in ipairs(checkPoints) do
                local distance = (kartPos - cp.position).Magnitude
                
                if distance < RACE_CONFIG.CHECKPOINT_RADIUS then
                    if i == data.checkpoint + 1 then
                        -- Advanced to next checkpoint
                        data.checkpoint = i
                        
                        -- Check if completed lap
                        if i == #checkPoints then
                            data.lap = data.lap + 1
                            data.checkpoint = 0
                            
                            -- Fire lap event
                            KartEvents:WaitForChild("UpdateLap"):FireClient(player, data.lap, RACE_CONFIG.TOTAL_LAPS)
                            
                            -- Check if finished race
                            if data.lap >= RACE_CONFIG.TOTAL_LAPS then
                                data.finishTime = tick() - startTime
                                table.insert(finishOrder, data)
                                KartEvents:WaitForChild("RaceFinish"):FireClient(player, #finishOrder, data.finishTime)
                                
                                -- Check if all players finished
                                if #finishOrder >= #playerData then
                                    endRace()
                                end
                            end
                        end
                    end
                    break
                end
            end
        end
    end
end

-- Calculate player positions
local function calculatePositions()
    local sortedPlayers = {}
    
    for uid, data in pairs(playerData) do
        table.insert(sortedPlayers, data)
    end
    
    table.sort(sortedPlayers, function(a, b)
        if a.lap ~= b.lap then
            return a.lap > b.lap
        elseif a.checkpoint ~= b.checkpoint then
            return a.checkpoint > b.checkpoint
        else
            -- Compare distance to next checkpoint
            return false -- Simplified
        end
    end)
    
    for i, data in ipairs(sortedPlayers) do
        data.position = i
        KartEvents:WaitForChild("PlayerPosition"):FireClient(data.player, i, #sortedPlayers)
    end
end

-- Start race
function startRace()
    if currentState ~= GameState.WAITING then return end
    
    currentState = GameState.COUNTDOWN
    print("Race starting in " .. RACE_CONFIG.COUNTDOWN_TIME .. " seconds...")
    
    -- Countdown
    for i = RACE_CONFIG.COUNTDOWN_TIME, 1, -1 do
        print(i .. "...")
        KartEvents:WaitForChild("RaceStart"):FireAllClients("COUNTDOWN", i)
        wait(1)
    end
    
    -- GO!
    currentState = GameState.RACING
    startTime = tick()
    KartEvents:WaitForChild("RaceStart"):FireAllClients("GO")
    print("RACE STARTED!")
    
    -- Spawn item boxes
    spawnItemBoxes()
end

-- End race
function endRace()
    currentState = GameState.FINISHED
    print("RACE FINISHED!")
    
    -- Display results
    for i, data in ipairs(finishOrder) do
        print(i .. ". " .. data.player.Name .. " - " .. string.format("%.2f", data.finishTime) .. "s")
    end
end

-- Player events
Players.PlayerAdded:Connect(function(player)
    initPlayerData(player)
    print(player.Name .. " joined the race!")
end)

Players.PlayerRemoving:Connect(function(player)
    removePlayerData(player)
end)

-- Initialize existing players
for _, player in ipairs(Players:GetPlayers()) do
    initPlayerData(player)
end

-- Main loop
RunService.Heartbeat:Connect(function()
    if currentState == GameState.RACING then
        updatePlayerProgress()
        calculatePositions()
    end
end)

-- Setup
setupCheckpoints()

-- Admin commands
game.Players.PlayerAdded:Connect(function(player)
    player.Chatted:Connect(function(message)
        if player.UserId == game.CreatorId then -- Only creator
            if message:lower() == "/startrace" then
                startRace()
            elseif message:lower() == "/endrace" then
                endRace()
            end
        end
    end)
end)

print("Game Manager loaded!")
print("Commands: /startrace, /endrace")