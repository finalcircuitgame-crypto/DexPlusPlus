# Dex++ v1.0.21

Latest release: **v1.0.21**

**Developed by MasterDevelopments.**
![Preview](./preview.png)

Dex++ is a modular extended version of Moon's Dex, made to fulfill some Moon's Dex prophecy.

## Latest Version Script
```lua
loadstring(game:HttpGet("https://github.com/finalcircuitgame-crypto/DexPlusPlus/releases/latest/download/loader.lua"))()
```
For specific versions, go to [releases](https://github.com/finalcircuitgame-crypto/DexPlusPlus/releases).

## v1.0.21 (Solara Save Instance compatibility)

- Route Save Instance through the maintained `finalcircuitgame-crypto/UniversalSynSaveInstance` fork instead of Solara's native `saveinstance` global or the upstream USSI repository.
- Call the fork with its supported `(Instance, options)` signature and preserve Dex++'s filename/options UI.
- Add GitHub Raw/jsDelivr retries, cache-busting, source validation, and full traceback reporting for adapter errors.

## v1.0.20 (Aurora UI redesign)

- Refresh the shared window chrome with a midnight-slate palette, gradient accent rail, rounded surfaces, clearer typography, and distinct window controls.
- Redesign the app launcher as a larger, rounded app dock with refined app tiles, improved spacing, and a coordinated accent system.
- Preserve existing app/module object contracts and the 20px legacy titlebar layout so Explorer and Properties retain their current content positioning.

## v1.0.19 (Spring motion system)

- Add tactile button compression and spring-backed hover/release scale motion.
- Give floating windows a lifted, expanding open animation with a gentle overshoot and synchronized fade.
- Smooth window close, minimize, and side-panel reflow with longer, more natural easing.

## v1.0.18 (Fluid interaction animations)

- Use dedicated mouse-enter and mouse-leave signals for consistent hover feedback.
- Apply smoother Quint easing to hover and window transitions, with a faster press response.
- Match the close animation wait to its tween duration so the window is not detached before the transition finishes.

## v1.0.14 (Hierarchy Audit)

- Add **Copy Hierarchy Audit** to generate a bounded, ready-to-run audit script for a selected instance and its descendants. It prints the hierarchy, class totals, duplicate sibling names, BasePart configuration counts, and disabled-script counts. The scan is capped at 2,000 instances to keep output and runtime manageable.

## v1.0.13 (Developer Quick Actions)

- Add **Copy WaitForChild Path** to generate replication-friendly instance references, including multi-selection.
- Add **Copy IsA Guard** to generate a class-checked Luau snippet for the selected instance.
- Add **Copy GetChildren Loop** to generate a direct-child iteration snippet.
- Add **Copy GetDescendants Loop** to generate a recursive descendant iteration snippet.
- Add **Copy Instance Inspector** to print an instance's name, class, full path, and attributes.

All five actions copy ready-to-edit Luau snippets to your clipboard from the Explorer context menu.

## v1.0.12 (Motion and UX refresh)

- Add eased hover, press, and release feedback to shared buttons.
- Refresh floating-window open and close motion with coordinated fade, lift, and size transitions.
- Preserve window positions when reopening.

## v1.0.11 (Performance update)

- Coalesce Explorer tree and row refreshes during replication bursts instead of spawning one delayed task per event.
- Replace the permanent full-node deletion-cleanup scan with an event-driven dirty-parent queue.
- Limit Solara alternate-reference fallback lookup to visible/expanded nodes and cache the result, avoiding repeated full-map scans.
- Defer sibling sorting until the coalesced tree rebuild, avoiding repeated array shifts while objects are streaming or being reparented.
- Yield branch indexing against a short elapsed-time budget rather than a fixed instance count.

## v1.0.10 (Stable)

- Support executors that expose alternate references to the same Instance by using `compareinstances` for Explorer parent checks and fallback node lookups.

## v1.0.9 (Stable)

- Reduce launch-time work in large places by keeping newly replicated children of collapsed branches out of the Explorer node map until that branch is expanded.
- Yield during ReflectionMetadata XML parsing and API/metadata conversion so long preprocessing phases do not monopolize the client scheduler.
- Release the raw API/XML source references after caching and conversion to reduce retained startup memory.

## v1.0.8 (Stable)

- Show expand arrows only for instances that actually contain direct children.
- Avoid allocating child arrays just to determine whether a row is expandable.
- Update expand-arrow state when children are added, removed, or moved.

## v1.0.7 (Stable)

- Fixed Explorer branches appearing empty or incomplete after expansion by iterating the captured child count instead of using `ipairs` while clearing entries.
- Ensure the final tree refresh cannot be dropped by overlapping debounced updates, and include lazy-indexed children in active search results.
- Index Explorer branches only when expanded, cancel indexing when collapsed, and display live indexing progress.
- Defer the Remote Browser's full hierarchy scan until Refresh is requested.

## v1.0.5

- Added a read-only Remote Browser for finding client-visible RemoteEvent and RemoteFunction instances, inspecting basic metadata, filtering results, and selecting them in Explorer. It does not monitor or invoke remote traffic.
- Fixed decompiler fallback priority so the configured provider is attempted before the provider remembered from an earlier success.
- Treat Advanced Decompiler loadstring diagnostics and empty provider downloads as failures, allowing fallback to continue.
- Clarified the explicit Luacid opt-in and bytecode-upload behavior.
- Fixed Luacid output being incorrectly rejected when valid source comments contain `-- Luacid:`.
- Improved decompiler provider HTTP failure diagnostics, including clearer status information.

## v1.0.4

- Added Luacid as an optional remote decompiler fallback for newer Luau bytecode.
- Added an explicit opt-in setting; Luacid receives raw bytecode, with documented keyless-tier limits and failure-retention notice.

## v1.0.3

- Added lua.expert as an optional remote decompiler fallback.
- Added an explicit setting because enabling lua.expert sends script bytecode to a third-party service.
- Normalized HTTP response parsing for Konstant, Shiny, and lua.expert, including status and empty-body diagnostics.
- Added lua.expert to the fallback provider selector.

## v1.0.2

- Fixed decompiler fallback handling when executor decompilers return API errors as strings.
- Added fallback attempts across Konstant, Advanced Decompiler, and Shiny.
- Fixed Advanced Decompiler provider loading and improved Script Viewer failure diagnostics.
- Updated the displayed runtime version.

## v1.0.1

- Replaced the startup Explorer's one-shot full-game descendant scan with a batched tree walk that yields every 200 indexed instances.
- Reused the incremental indexing path when large subtrees are added after startup.
- Added per-module initialization status and elapsed-time warnings to make startup stalls easier to pinpoint.
- Updated the runtime version and developer credit.

## What's the difference between Dex and Dex++?
Since the original Dex is the last release and Moon have discontinued it, it still has some missing features.
Here are the features that were added/fixed in Dex++
- Using New Roblox Studio Icons
- Updated API
- Uses Konstant, [Advanced Decompiler](https://github.com/w-a-e/Advanced-Decompiler-V3), [Shiny](https://github.com/AZYsGithub/shiny)/[Medal](https://github.com/shrimp-nz/medal), and optional [Luacid](https://luacid.dev/) as fallback decompilers (for shitsploits who doesn't have it)
    > 'getscriptbytecode' is required
- Uses the maintained [Dex++ USSI fork](https://github.com/finalcircuitgame-crypto/UniversalSynSaveInstance) as its Save Instance engine
- Mobile Input Support (Window drag, resizing works fully on touch)
- Console Output
- Model Viewer (basically 3D Preview)
- Revived Save Instance (original Dex doesnt have it, but does in Dex 2.0)
- Click part to select (thx Toon :3)
- Read-only Remote Browser for finding RemoteEvent and RemoteFunction instances, inspecting basic metadata, and selecting them in Explorer.
- CodeFrame cursor offset (where cursor on textbox were not aligned properly)

## To Build

1. Download this repository.
2. Ensure you have Python 3.9 or newer.
3. Run `python build.py` from the repository root. This generates `loader.lua` plus a tiny `out.lua` compatibility shim.
4. Run `python build.py --check` to verify that the generated loader matches the source files.

The builder verifies that every module listed in `Main.ModuleList` exists, but does not embed module source. The loader downloads each module from the live `main` branch through GitHub Raw, with a jsDelivr CDN fallback. `loader.lua` and the compatibility shim are generated and intentionally ignored by Git; edit the source files instead.

### Release automation

GitHub Actions builds and verifies `loader.lua` on pushes and pull requests. When a GitHub Release is published, the workflow attaches the lightweight loader to that release. Feature modules remain separate files and are fetched on demand from the live `main` branch at startup, with a CDN fallback. The release also includes a tiny `out.lua` shim at the old download path, preserving existing install snippets without restoring the monolithic bundle.

## About Dex Roadmap
The concept of the Dex roadmap is amazing, however neither me nor Moon have the ability to fulfil the full roadmap. I did have added few stuffs in my fork but mostly of them are beyond my limit and i did this project for fun.

## Our Discord Server
https://discord.gg/ndhGeSGkWn

## Donation
Every donation is highly apreciated, this is compeletely optional.
- 113mGk11Hz7KoHmVhffMhFRGGt4xyofsn6 (BTC)
- 0xf66604a05c5a5372b1480a0b79f86865dccbd7db (BNB)
- 0xf66604a05c5a5372b1480a0b79f86865dccbd7db (ETH)

## Third Party Components
- Konstant Decompiler (Let me know)
- [UniversalSynSaveInstance (USSI fork)](https://github.com/finalcircuitgame-crypto/UniversalSynSaveInstance)
- [Advanced Decompiler](https://github.com/w-a-e/Advanced-Decompiler-V3)
- [Shiny](https://github.com/rocult/shiny)/[Medal](https://github.com/shrimp-nz/medal)
- [Luacid](https://luacid.dev/) (optional hosted decompiler API)

## License
[![Dex++ License](https://img.shields.io/badge/Dex++-License-green)](https://github.com/AZYsGithub/DexPlusPlus/blob/main/LICENSE)

[![USSI License](https://img.shields.io/badge/USSI-License-green)](https://github.com/finalcircuitgame-crypto/UniversalSynSaveInstance/blob/main/LICENSE)

## Credits
- [MasterDevelopments](https://github.com/finalcircuitgame-crypto) – Developer and maintainer of this Dex++ fork  
- [Chillz](https://github.com/AZYsGithub) – Original Dex++ maintainer and upstream project credit  
- [Cazan](https://github.com/Cazzanos) – Helped me develop the Model Viewer  
- [Moon](https://github.com/LorekeeperZinnia/Dex) – Original Dex Explorer  
- [Toon](https://github.com/Toon-arch) – Contributor and IY's Dex parts and components


