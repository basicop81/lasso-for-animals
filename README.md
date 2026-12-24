# Lasso For Animals (Roblox)

An original, Rojo-ready Roblox simulator/collector built around a **Lasso / Rope Toss** capture mechanic with the classic dual-axis **Range vs. Dice-Luck** progression loop.

## Features Built
- **Procedural 3D World (`WorldBuilder.luau`)**
  - Elevated Ranch Deck with wooden firing line overlooking the corridor
  - All **18 Biomes** (`Farm` → `Alien Planet`) with range-gated arches and signs
  - **6 Auto-Assigned Ranch Pens** that physically display each player's equipped animals
  - **8 Training Dummy Stands** with `ProximityPrompt` and click-to-train support
  - **Free Chest** (30m cooldown) granting bonus cash + 2x Cash & 2x Luck boosts
- **Two-Axis Progression**
  - **Range** (from Training Dummies & Auto-Train) gates which biomes you can lasso
  - **Lassos** (12 tiers: `Twine Lasso` → `Cosmic Lasso`) add **Normal / Golden / Rainbow Dice Rolls** that multiply **Luck** for **Size** (`1x`–`40x`) and **Mutation** (`1x`–`15x`)
- **72 Animal Species (4 per biome, 14 Rarity Tiers)**
- **Retention & Meta Systems**
  - `DataStore` persistence with Studio-safe fallback and **Offline Earnings**
  - **Equip Best**, individual Equip/Unequip, Sell, and **Pen Slot Upgrades**
  - **Animal Index** with permanent **Trail Rewards** (`+Income%` / `+Range%`) rendered on the player character
  - **Rebirths** (`+0.5x` permanent multiplier per rebirth)
  - **Promo Codes** inside the Shop (`LASSO`, `RELEASE`, `LUCKYROPE`)
- **Polished Client UX**
  - Hover highlight on wild animals (**Green** = in range, **Red** = locked)
  - Animated parabolic **Lasso Rope + Spinning Loop** arc & reel-back synced to all players
  - Animated **Dice Roll Catch Card** popup
  - Clean HUD (Top Stats, Toast Feed, Bottom Quick-Bar, Shop/Pets/Index/Rebirth modal)

## How to Open in Roblox Studio
### Option A: Rojo (Recommended)
1. Install [Rojo](https://rojo.space/) CLI and the Roblox Studio Rojo plugin.
2. In this folder (`d:\Roblox game`), run:
   ```powershell
   rojo serve default.project.json
   ```
3. Open a fresh Baseplate in Roblox Studio, click **Connect** in the Rojo plugin, and press **Play**.
4. *(Optional)* In **Game Settings → Security**, enable **Enable Studio Access to API Services** if you want to test `DataStore` saving inside Studio.

### Source ↔ Studio Workflow (Important)
- **`LassoForAnimals.rbxl`** is the source of truth for **3D baked assets** (`workspace.LassoWorld`, `HeroFireDummy`, Studio-generated `ProceduralModel`s, and `ReplicatedStorage.HeroAnimalMeshes`).
- **`src/`** is the source of truth for **Luau scripts & configs** (formatted with `stylua src` and linted with `selene src`).
- Avoid running `rojo build -o LassoForAnimals.rbxl` directly over the saved `.rbxl`, as that would overwrite the baked 3D world & generated `MeshPart`s. Instead, use `rojo serve default.project.json` (which only syncs `Shared`, `Server`, and `Client` script folders) or sync updated `.Source` scripts cleanly in Studio!
