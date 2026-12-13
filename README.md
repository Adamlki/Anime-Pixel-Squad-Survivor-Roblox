# Anime Pixel Squad Survivor

A **2D Pixel-Art Squad Survivor × Idle/Gacha Anime RPG** built for **Roblox** using Luau (`--!strict`), **Rojo**, pure 2D `ScreenGui` rendering, Roblox's **Input Action System (IAS)**, and server-authoritative `DataStoreService`.

Command a tight formation of **5 chibi anime heroes + 1 active pet** across endless top-down pixel arenas—combining the auto-attacking horde survival loop of *Vampire Survivors* × *Squad Busters* with retro-pixel RPG progression, gacha summons, pet hatching, gear, and up to 48-hour offline idle rewards.

---

## Key Features

- **Pure 2D ScreenGui Battlefield (60 FPS):**
  - Procedural 16-bit/32-bit chibi pixel-art sprite sheets (`PixelArtEngine`) with bold `#120B22` dark outlines, multi-frame walk/attack animations, and dual-mode rendering (`AssetService:CreateEditableImage` when enabled, or zero-allocation RLE pixel frames in local/unpublished Studio places).
  - Strict `PoolManager` object pooling (enemies, projectiles, EXP gems/gold/ore/chests/eggs, VFX bursts, floating damage numbers, boss telegraphs) paired with a 2D `SpatialHash` (`cellSize = 96`) for fast collision, magnet pickup, and targeting.
- **5-Hero + 1-Pet Squad Combat:**
  - **AUTO Mode:** Smart kiting AI dodges enemy clusters and red Boss telegraphs, collects EXP gems/chests, and triggers Ultimates automatically for semi-AFK farming while browsing menus.
  - **MANUAL Mode:** WASD / Arrow Keys / Gamepad Thumbstick / Mobile Virtual Thumbstick (`MoveAction`), `Space` / `LeftShift` / `[DASH]` button with invincibility frames (`DashAction`), and clickable Hero Cards or keys `1`–`5` for Ultimates.
  - **Ultimate Cut-In Banners & Screen Shake:** Dramatic pixel cut-in banners for Hero Ultimates and Boss awakenings.
- **10 Parody-Safe Starter Heroes & Awakened Evolutions:**
  - Upgrade Hero Skills (Lv 1–5) and Squad Passives during a run to unlock **Awakened Evolutions** (e.g., *Orange Reaper* + *Spirit Blade* → **Bankai Storm**; *Straw Brawler* + *Titan Gauntlet* → **Sun God Slam**; *Cursed Sorcerer* + *Cursed Ring* → **Infinite Collapse**).
- **4 Worlds & 5 Game Modes:**
  - Worlds: **Lantern Temple**, **Shinobi Forest**, **Grand Harbor**, **Cursed City**.
  - Modes: **Story**, **Infinite** (scales offline Gems/hr), **Raids**, **Boss Rush**, **Elemental Rush**.
- **Complete Meta-Systems:**
  - **Welcome Back Idle Rewards** (up to 48h offline scaling), **Hero Summon Portal** (Pity @ 80, Free Daily, Skip/Auto, `PolicyService` compliant + transparent odds), **Pet Hatchery** (8% Shiny chance), **Heroes Manager** (Team Presets, Gear, Crest Reroll, Lv 60 Awakening, Index Milestones), **Bag**, **Guild Hall**, **Shop**, **Daily Streak**, **Quests**, **Leaderboards** (`OrderedDataStore`), and **Promo Codes** (`PIXEL2026`, `SQUAD100`, `ANIMEVIP`).

---

## Repository Structure

```text
.
├── default.project.json                  # Rojo project mapping
├── AnimePixelSquadSurvivor.rbxlx         # Pre-built Roblox Studio place file
├── README.md
└── src/
    ├── shared/                           # -> ReplicatedStorage.Shared
    │   ├── Config/
    │   │   ├── HeroConfig.luau           # 10 heroes, crests, passives, GetStats()
    │   │   ├── PetConfig.luau            # 5 pets, egg pool, 8% shiny chance
    │   │   ├── EnemyConfig.luau          # Mobs, elites, mini-bosses, bosses
    │   │   ├── StageConfig.luau          # 4 worlds & 5 game modes
    │   │   ├── ShopConfig.luau           # Gacha rates, passes, bundles, codes, quests
    │   │   └── GearConfig.luau           # Weapon / Armor / Accessory templates
    │   ├── Net/
    │   │   └── Remotes.luau              # Centralized RemoteEvent & RemoteFunction schema
    │   └── Pixel/
    │       └── PixelArtEngine.luau       # Procedural 16-bit sprite & tile generator
    ├── server/                           # -> ServerScriptService.Server
    │   ├── GameServer.server.luau        # Server bootstrap & remote handlers
    │   └── Services/
    │       ├── DataService.luau          # User_<UserId> DataStore & OrderedDataStore
    │       ├── IdleRewardService.luau    # 48h offline idle calculation & claim
    │       ├── GachaSystem.luau          # Hero summon pity, PolicyService, egg hatch
    │       └── MetaService.luau          # Squad, gear, crests, guild, shop, quests
    └── client/                           # -> StarterPlayerScripts.Client
        ├── GameClient.client.luau        # Client entry point & IAS wiring
        ├── Core/
        │   ├── PoolManager.luau          # Generic GuiObject pool
        │   ├── SpatialHash.luau          # 2D spatial hash grid
        │   ├── AudioManager.luau         # Modern AudioPlayer + Wire audio routing
        │   ├── UpgradeSystem.luau        # Roguelike upgrade & evolution picker
        │   └── SurvivorCombatEngine.luau # 2D battlefield, AI, skills & wave loop
        └── UI/
            ├── UITheme.luau              # Retro-pixel theme (#1B1330 / #2A1E47 / #F5C542)
            ├── HUDController.luau        # Inset-safe responsive HUD, Cut-Ins, Level-Up UI
            └── Modals/                   # WelcomeBack, Play, Heroes, Bag, Pets,
                                          # Summon, More, Shop, Guild
```

---

## Getting Started (Roblox Studio & Rojo)

### Option 1: Open the Pre-Built Place
1. Open [`AnimePixelSquadSurvivor.rbxlx`](./AnimePixelSquadSurvivor.rbxlx) in **Roblox Studio**.
2. Press **Play (F5)** to run immediately.

### Option 2: Build or Sync with Rojo
Prerequisites: [Rojo](https://rojo.space/) installed (`rojo.exe`).

```powershell
# Build a fresh .rbxlx place file
rojo build -o AnimePixelSquadSurvivor.rbxlx

# Or live-sync into an open Roblox Studio session
rojo serve
```

### Recommended Studio Settings
- **Input Action System:** In Explorer, select `Workspace` → `Properties` → `Behavior` → set `PlayerScriptsUseInputActionSystem` to **`Enabled`**. *(If `ReplicatedStorage/Inputs` isn't pre-authored, `GameClient.client.luau` automatically creates the IAS context fallback at runtime.)*
- **DataStores & Leaderboards:** Publish the experience to Roblox and enable **Game Settings → Security → Enable Studio Access to API Services** for persistent DataStore saves in Studio. *(When unpublished, `DataService` safely falls back to in-memory session data.)*

---

## Controls

| Action | Keyboard (PC) | Gamepad | Mobile / Touch |
|---|---|---|---|
| **Move Squad** (Manual Mode) | `W A S D` / Arrow Keys | Left Thumbstick | On-screen Virtual Thumbstick |
| **Dash** (Invincibility Frames) | `Space` / `Left Shift` | `B` (`ButtonB`) | `[DASH]` Button |
| **Trigger Hero Ultimate** | `1` – `5` or Click Hero Card | Click / Tap Card | Tap Hero Card |
| **Pause** | `P` or `[PAUSE]` Button | — | `[PAUSE]` Button |

---

## Promo Codes (Built-In)

Redeemable in **MORE → Rewards**:
- `PIXEL2026` — `500 Blue Gems + 2 Pet Eggs`
- `SQUAD100` — `300 Blue Gems + 10 Crest Tokens`
- `ANIMEVIP` — `50 Paid Gems + 250 Star Ore`
