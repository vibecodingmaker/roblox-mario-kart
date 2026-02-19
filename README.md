# 🏎️ Roblox Mario Kart-Style Racing Game

A complete Mario Kart-inspired racing game for Roblox with drifting, items, and multiplayer support.

## 📁 Project Structure

```
roblox-mario-kart/
├── ClientScripts/
│   └── KartController.lua      # Player input & kart physics
├── ServerScripts/
│   ├── GameManager.lua          # Game state, items, race logic
│   └── CheckpointSystem.lua     # Track checkpoints & lap counting
└── README.md                    # This file
```

## 🎮 Features

### Kart Physics
- **Acceleration & Top Speed**: Configurable max speed with acceleration curve
- **Drifting**: Hold Space/Shift to drift - longer drifts = mini-boosts
- **Boost System**: Item boosts, drift boosts, and speed pads
- **Realistic Handling**: Speed affects turn radius, drift reduces grip

### Items System (Mario Kart Style)
| Item | Effect | Best For |
|------|--------|----------|
| 🐢 Green Shell | Straight projectile | 1st place |
| 🎯 Red Shell | Homing projectile | 2nd-4th place |
| 🍌 Banana | Slip trap | Defensive |
| 🍄 Mushroom | Speed boost | Catching up |
| ⭐ Star | Invincibility + speed | Last place |
| ⚡ Lightning | Shrinks all opponents | Last place |

### Race Mechanics
- **3 Laps** per race (configurable)
- **Checkpoint System**: Prevents cheating, tracks progress
- **Position Tracking**: Real-time 1st, 2nd, 3rd place
- **Item Boxes**: Random items based on position (rubber-banding)

## 🚀 Setup Instructions

### 1. Create Roblox Place
1. Open Roblox Studio
2. Create new place (Race Track template recommended)
3. Delete default scripts

### 2. Setup Folder Structure
In Studio, create:
- `ServerScriptService/Scripts/` (for server scripts)
- `StarterPlayerScripts/` (for client scripts)
- `ReplicatedStorage/` (for remote events)
- `Workspace/Checkpoints/` (for checkpoint parts)
- `Workspace/ItemBoxSpawns/` (for item spawn points)

### 3. Install Scripts

#### ServerScriptService
1. **GameManager.lua**: Main game logic, items, race state
2. **CheckpointSystem.lua**: Track generation, checkpoint detection

#### StarterPlayer > StarterPlayerScripts
1. **KartController.lua**: Player controls, kart physics, input handling

### 4. Setup Track

#### Method A: Auto-Generate (Quick Start)
1. Enter Play Mode
2. In chat, type: `/gentrack`
3. This creates a sample oval track with 8 checkpoints

#### Method B: Custom Track (Recommended)
1. Create `Workspace/Checkpoints` folder
2. Add parts named "1", "2", "3", etc. (at least 4)
3. Position them along your race track
4. Part "1" should be at start/finish line
5. Make sure checkpoints form a complete loop

### 5. Create Kart Model

Create a kart model in `ReplicatedStorage`:
```
KartTemplate/
├── Chassis (Part) - Main body
├── DriveSeat (VehicleSeat) - Player sits here
├── FrontLeft (Part, Cylinder) - Wheel
├── FrontRight (Part, Cylinder) - Wheel
├── BackLeft (Part, Cylinder) - Wheel
└── BackRight (Part, Cylinder) - Wheel
```

Connect wheels to chassis with `HingeConstraints`.

### 6. Configure Settings

Edit `GameManager.lua`:
```lua
local RACE_CONFIG = {
    TOTAL_LAPS = 3,           -- Change lap count
    COUNTDOWN_TIME = 3,       -- Pre-race countdown
    MAX_PLAYERS = 8,          -- Max racers
    ITEM_BOX_COOLDOWN = 10,   -- Item box respawn
    CHECKPOINT_RADIUS = 20    -- Checkpoint detection range
}
```

Edit `KartController.lua`:
```lua
local KART_CONFIG = {
    MAX_SPEED = 80,           -- Normal top speed
    ACCELERATION = 40,        -- How fast you speed up
    TURN_SPEED = 120,         -- Normal turning
    DRIFT_TURN_SPEED = 180,   -- Drift turning (sharper)
    BOOST_SPEED = 120,        -- Boost top speed
    BOOST_DURATION = 2        -- How long boosts last
}
```

## 🎯 Controls

| Key | Action |
|-----|--------|
| **W / ↑** | Accelerate |
| **S / ↓** | Brake/Reverse |
| **A / ←** | Turn Left |
| **D / →** | Turn Right |
| **Space / Shift** | Drift (hold while turning) |
| **E / Enter** | Use Item |

**Mobile**: Tap to shoot, drag to aim (future update)

## 🏁 Starting a Race

### Automatic
- Game starts when 2+ players join
- 3-second countdown
- Race begins automatically

### Manual (Admin)
- Creator types: `/startrace`
- Ends with: `/endrace`

## 🔧 Customization

### Add Custom Items
In `GameManager.lua`, add to `ITEMS` table:
```lua
CUSTOM_ITEM = {
    name = "Custom Item",
    type = "projectile",  -- projectile, trap, boost, etc.
    damage = 1,
    speed = 60,
    color = Color3.fromRGB(255, 0, 255)
}
```

### Change Kart Appearance
1. Open `KartController.lua`
2. Modify `setupKart()` function
3. Change colors, sizes, add meshes

### Different Track Shapes
- Linear: Checkpoints in straight line, lap = out and back
- Circuit: Loop track (most common)
- Figure-8: Crossover checkpoint detection needed

## 🐛 Troubleshooting

**"No Checkpoints folder found"**
- Run `/gentrack` in chat, or
- Manually create `Workspace/Checkpoints` with numbered parts

**Kart not spawning**
- Check that `KartTemplate` exists in ReplicatedStorage
- Verify VehicleSeat is properly configured
- Ensure player can sit (Humanoid exists)

**Items not working**
- Check `ReplicatedStorage/KartEvents` exists
- Verify all RemoteEvents are created
- Look for errors in Output window

**Drift not giving boost**
- Must drift for 1.5+ seconds
- Must release drift button while still moving

## 🎨 Visual Enhancements

Add to enhance the game:
- 🏁 Start/Finish line banner
- 🎵 Background music (SoundService)
- 💨 Particle effects for boost
- 🌟 Star power visual effects
- 📊 Leaderboard GUI
- 🗺️ Minimap

## 📊 Performance Tips

- Keep checkpoint count reasonable (8-16)
- Limit items on screen (despawn after 5s)
- Use StreamingEnabled for large tracks
- Optimize kart mesh (low poly)

## 🚀 Publishing

1. File → Publish to Roblox
2. Set place name: "Mario Kart Racing"
3. Configure game settings
4. Set Max Players: 8
5. Enable gear: None (for fairness)
6. Publish!

## 📝 Credits

Created for Roblox Studio
Inspired by Nintendo's Mario Kart series

## 🔗 Links

- GitHub: https://github.com/vibecodingmaker/roblox-mario-kart
- Live Game: (Add your Roblox game URL)

---

**Enjoy racing!** 🏎️💨