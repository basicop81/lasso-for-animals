# Lasso For Animals — Production Pipeline

This project follows an 8-stage Roblox studio pipeline with version control (Git), static analysis (Selene), formatting (StyLua), and build/live-sync (Rojo -> Roblox Studio).

| Stage | Milestone | Exit Criteria | Status |
| :-: | :--- | :--- | :-: |
| **1** | **Toolchain, Git & Studio Sync** | `rojo`, `selene`, `stylua` installed; Rojo plugin in Studio; Git initialized; `.rbxl` builds cleanly | Done |
| **2** | **Architecture & Code Audit** | Fix all Selene/type issues; harden `DataService` (auto-save, safe deep reconcile, Studio flag); split `RebirthService` / `IndexService`; validate remotes & cooldowns | Done |
| **3** | **World, Lighting & Biome Art** | Grounded rolling-hills valley (no void/bunker walls); polished Ranch Deck, Shop Kiosk, Free Chest, Dummy Stands, 6 Ranch Pens; 18 biome prop themes + crisp `SurfaceGui` arches + clouds + atmosphere/bloom/sunrays | Done |
| **4** | **Stylized 3D Animals & Motion** | Custom multi-part low-poly pet rigs (ears/horns/fins/antennae/crown, snout, glossy eyes, legs, tails); rarity aura/mutation FX; smooth wandering/hop animation; stud-sized non-overlapping labels | Done |
| **5** | **Lasso Capture Feel & Audio** | Live max-reach floor bar + hover highlight; parabolic tapered rope + spinning loop + impact bursts + animal reel-in pullback + FOV punch; `AudioController` with built-in Studio SFX | Done |
| **6** | **HUD, Modals & Game Juice** | Top stats + mute toggle + next-biome range progress bar; boost & event countdowns; Shop (Pen, Lassos, Dummies, Codes), Pets, Index+Trails, Rebirth, Welcome Back offline modal | Done |
| **7** | **Economy, Events & Monetization** | Rotating Global Weather/Luck events (`EventService`) with Lighting tint; Gamepass/DevProduct hooks (`Gamepasses.luau`, `MonetizationService.luau`) | Done |
| **8** | **Studio Playtest & QA** | Live MCP playtest in Roblox Studio verified: zero runtime errors, spawn faces `+Z` corridor, capture/dice/multiplier/dummy/code/lasso-buy loop verified end-to-end | Done |
