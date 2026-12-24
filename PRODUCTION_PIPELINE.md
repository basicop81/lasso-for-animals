# Lasso For Animals — Production Pipeline

This project follows an 8-stage Roblox studio pipeline with version control (Git), static analysis (Selene), formatting (StyLua), and build/live-sync (Rojo → Roblox Studio).

| Stage | Milestone | Exit Criteria | Status |
| :-: | :--- | :--- | :-: |
| **1** | **Toolchain, Git & Studio Sync** | `rojo`, `selene`, `stylua` installed; Rojo plugin in Studio; Git initialized; `.rbxl` builds cleanly | In Progress |
| **2** | **Architecture & Code Audit** | Fix all Selene/type issues; harden `DataService` (auto-save, safe deep reconcile, Studio flag); split `RebirthService` / `IndexService` / `AudioService` / `EventService`; validate remotes & cooldowns | Pending |
| **3** | **World, Lighting & Biome Art** | Grounded canyon/valley world (no void); polished Ranch Deck, Shop Kiosk, Free Chest, Dummy Stands, 6 Ranch Pens; 18 biome prop themes + sky/atmosphere/bloom/sunrays | Pending |
| **4** | **Stylized 3D Animals & Motion** | Custom multi-part low-poly pet rigs (ears, snout, eyes, legs, tails, wings/horns/fins by biome); rarity aura/mutation FX; smooth client-side idle/wander/hop animation | Pending |
| **5** | **Lasso Capture Feel & Audio** | Live range floor arc + reticle + cooldown ring; charge/whip swing + parabolic rope + spinning loop + animal reel-in pullback; layered SFX (whip, throw, catch, dice tick, rare fanfare, cash, dummy hit) | Pending |
| **6** | **HUD, Modals & Game Juice** | Top stats + live boost timers + next-biome range progress bar; floating `+$`/`+Range` popups; Shop (Lassos, Dummies, Pen, Codes, Gamepasses), Pets, Index+Trails, Rebirth, Offline Earnings modal, Audio toggle | Pending |
| **7** | **Economy, Events & Monetization** | Balanced income/range/rebirth curve across all 18 zones; dynamic global Weather/Luck events; Gamepass/DevProduct hooks (placeholder IDs ready for Creator Dashboard) | Pending |
| **8** | **Studio Playtest & QA** | Zero runtime errors in Output, smooth FPS, save/load verified, full capture→pen→upgrade→rebirth loop playtested in Roblox Studio | Pending |
