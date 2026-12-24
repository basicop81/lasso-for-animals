# Lasso For Animals (Roblox)

An original, Rojo-ready Roblox simulator/collector inspired by *Snipe For Animals*, built around a **Lasso / Rope Toss** capture mechanic with the dual-axis **Range vs. Dice-Luck** progression loop.

## Current State
- **Full 3D World Baked in [`LassoForAnimals.rbxl`](LassoForAnimals.rbxl) (~3.0 MB)**
  - Bright neon-lime studded checkerboard Ranch Plateau overlooking the stepped voxel canyon corridor
  - **18/18 Bespoke Biome Landmarks** (`Farm` → `Alien Planet`): windmill & hay bales, toadstools & pines, acacias & mesas, Mayan temples, pyramids & cacti, snowmen & igloos, swamp cypress & marsh pools, coral reefs & clams, glowing jellyfish & vents, giant overhead dino ribcage, circus big-top tents & bulb arches, spooky jack-o-lanterns & spires, volcano lava falls, Sakura Torii gate, cyberpunk Robot City skybridge, Kingdom castle turrets, Myth marble colonnade & golden halo, Alien UFO & tractor beam
  - **6 Auto-Assigned Ranch Pens** displaying equipped pets + **8 Training Dummy Stands** + **HeroFireDummy** + **Free Chest** (30m cooldown) + **Lasso Shop** & **Farm Barn**
- **72/72 High-Detail `8000-tri` Vinyl-Toy Animal Meshes**
  - Every species across all 18 biomes lives in `ReplicatedStorage.HeroAnimalMeshes` and spawns live with bounding-box feet-on-floor grounding
- **Snipe-For-Animals-Style UI & UX (`assets/ui-icons/`)**
  - 7 custom glossy thick-outlined sticker icons uploaded to Roblox (`Shop`, `Index`, `Pets`, `Rebirth`, `Lasso`, `Event`, `Cash`)
  - Floating sky `RANGE` stat + `NEXT: <BIOME>` gradient progress bar, top-left economy chips, top-right Live Event card, left-edge sticker buttons with live `!` alert dots, right-edge `PETS` paw badge, ribbon-header modals, and animated Dice Roll Catch Card with confetti
  - **Audio:** SFX only (no background music) + mute toggle
- **Core Systems & Retention**
  - `DataService` (recursive `reconcile`, dirty flags, 60s `UpdateAsync` auto-save, Offline Earnings)
  - 12 Lasso tiers (`Twine Lasso` → `Cosmic Lasso`) with Normal / Golden / Rainbow Dice Rolls
  - Rotating Global Events (`Golden Hour`, `Lucky Stampede`, `Wind Tunnel`, `Supernova Storm`) with camera-following weather VFX
  - Animal Locking, Auto-Sell Common (protects new Index entries), Best `$/s` / Newest sorting, Animal Index with permanent Trail buffs, Rebirths (`+0.5x`), Promo Codes (`LASSO`, `RELEASE`, `LUCKYROPE`)

## How Your Friend Can Run It
### Option A: Open Directly (Fastest — 10 Seconds)
1. Clone or download this repo.
2. Double-click **`LassoForAnimals.rbxl`** to open it in Roblox Studio.
3. Click **Play**. Everything (world, 72 meshes, scripts, UI) is already built in!

> **Sharing Note:** Uploaded sticker icons, SFX, and generated meshes are linked to the original creator's Roblox account. If you want to collaborate or publish together, enable **Team Create** inside Roblox Studio and add your friend as a **Collaborator** (or publish under a shared Roblox Group).

### Option B: Develop with Rojo (Scripts Only)
1. Install [Rojo](https://rojo.space/) CLI and the Roblox Studio Rojo plugin.
2. Open `LassoForAnimals.rbxl` in Studio.
3. Run:
   ```powershell
   rojo serve default.project.json
   ```
4. Click **Connect** in the Rojo plugin to live-sync `src/` changes without touching baked 3D assets.

## Project Structure
```text
├── LassoForAnimals.rbxl        # Source of truth for baked 3D world, landmarks & 72 animal meshes
├── assets/
│   └── ui-icons/               # Source 256×256 transparent RGBA PNG backups for custom sticker icons
├── src/
│   ├── ReplicatedStorage/      # Shared Configs (Zones, Animals, Lassos, Dummies, Multipliers, Gamepasses), Remotes, Types
│   ├── ServerScriptService/    # Server services (Data, Capture, Training, Economy, Index, Rebirth, Events, Monetization, AnimalSpawner)
│   └── StarterPlayer/          # Client controllers (HUD, RollFX, Capture, LassoTool, Audio, EventVFX)
├── default.project.json        # Rojo sync mapping
├── selene.toml                 # Luau linter config
├── stylua.toml                 # Luau formatter config
└── PRODUCTION_PIPELINE.md      # Development pipeline notes
```

## Custom UI Icon Asset IDs
| Icon | File | Roblox Asset ID |
| --- | --- | --- |
| Shop Basket | `assets/ui-icons/shop.png` | `rbxassetid://118162709161521` |
| Index Book | `assets/ui-icons/index.png` | `rbxassetid://133305927181748` |
| Pets Paw | `assets/ui-icons/pets.png` | `rbxassetid://80842829376831` |
| Rebirth Arrows | `assets/ui-icons/rebirth.png` | `rbxassetid://92716967907433` |
| Lasso + Target | `assets/ui-icons/lasso.png` | `rbxassetid://99649109023510` |
| Lucky Clover | `assets/ui-icons/event.png` | `rbxassetid://83350030292183` |
| Cash Bundle | `assets/ui-icons/cash.png` | `rbxassetid://80321278820724` |

## Source ↔ Studio Workflow (Important)
- **`LassoForAnimals.rbxl`** is the source of truth for **3D baked assets** (`workspace.LassoWorld`, `HeroFireDummy`, Studio-generated `ProceduralModel`s, and `ReplicatedStorage.HeroAnimalMeshes`).
- **`src/`** is the source of truth for **Luau scripts & configs** (formatted with `stylua src` and linted with `selene src`).
- Avoid running `rojo build -o LassoForAnimals.rbxl` directly over the saved `.rbxl`, as that would overwrite the baked 3D world & generated `MeshPart`s.
