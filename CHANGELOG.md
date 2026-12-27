## v1.0.21 (Solara Save Instance compatibility)

- Route Save Instance through the maintained `finalcircuitgame-crypto/UniversalSynSaveInstance` fork instead of Solara's native `saveinstance` global or the upstream USSI repository.
- Call the fork with its supported `(Instance, options)` signature while preserving the Dex++ filename and option controls.
- Add GitHub Raw/jsDelivr retries, cache-busting, and response validation when loading the fork.
- Preserve full error tracebacks in the Save Instance console output.

- Publish Dex++ v1.0.21 [publish-release:v1.0.21] (release build)

## v1.0.20 (Aurora UI redesign)

- Refresh the shared window chrome with a midnight-slate palette, gradient accent rail, rounded surfaces, clearer typography, and distinct window controls.
- Redesign the app launcher as a larger, rounded app dock with refined app tiles, improved spacing, and a coordinated accent system.
- Preserve existing app/module object contracts and the 20px legacy titlebar layout so Explorer and Properties retain their current content positioning.

- Publish Dex++ v1.0.20 [publish-release:v1.0.20] (release build)

## v1.0.19 (Spring motion system)

- Publish Dex++ v1.0.19 [publish-release:v1.0.19] (final release build)

- Add tactile button compression and spring-backed hover/release scale motion.
- Give floating windows a lifted, expanding open animation with a gentle overshoot and synchronized fade.
- Smooth window close, minimize, and side-panel reflow with longer, more natural easing.

## v1.0.18 (Fluid interaction animations)

- Publish Dex++ v1.0.18 [publish-release:v1.0.18] (version display correction)

- Replace mouse-movement hover detection with dedicated MouseEnter/MouseLeave signals for more consistent hover feedback.
- Use a smoother Quint easing curve and a longer hover transition, with a quicker press response.
- Refine window open/close timing for less abrupt transitions.

## v1.0.17 (Explorer developer actions)

- Publish Dex++ v1.0.17 [publish-release:v1.0.17]

- Expose the registered Developer Quick Actions in the Explorer right-click menu for a single selected instance.
- Add Copy WaitForChild Path, Copy IsA Guard, Copy GetChildren Loop, Copy GetDescendants Loop, Copy Instance Inspector, and Copy Hierarchy Audit to the visible menu.
- Keep the actions available only when clipboard support exists and exactly one instance is selected.

# Changelog

## v1.0.16 (Resilient live module delivery)

- Publish the main-branch module fallback release.

- Fetch feature modules from the live `main` branch instead of pinning downloads to a release tag.
- Add GitHub Raw and jsDelivr fallback with three retries per provider and cache-busting query parameters.
- Validate source before compilation and report provider-specific failures.
- Use validated cached modules only as a last-resort offline fallback, preventing stale cache entries from hiding current branch updates.


## v1.0.15 (Modular distribution)

- Replace the monolithic release script with a lightweight loader that downloads each feature module separately from the matching version tag.
- Add version-scoped optional module caching; startup still works when filesystem APIs are unavailable.
- Validate downloaded and cached module controllers before initialization.
- Publish `loader.lua` as the primary release asset and retain `out.lua` as a tiny backwards-compatible redirect shim.

## v1.0.13 (Developer Quick Actions)

- Add Copy WaitForChild Path for replication-friendly instance references, with multi-selection support.
- Add Copy IsA Guard to generate a class-checked Luau snippet for the selected instance.
- Add Copy GetChildren Loop for direct-child iteration.
- Add Copy GetDescendants Loop for recursive descendant iteration.
- Add Copy Instance Inspector to print the selected instance's name, class, full path, and attributes.

## v1.0.12 (Motion and UX refresh)

- Add eased hover, press, and release feedback to shared buttons, with tween cancellation to prevent overlapping transitions.
- Refresh floating-window open and close motion with a coordinated fade, lift, and size transition.
- Keep window reopen positions stable after the close animation.

## v1.0.11 (Performance update)

- Coalesce Explorer tree and row refreshes during replication bursts instead of spawning one delayed task per event.
- Replace the permanent full-node deletion-cleanup scan with an event-driven dirty-parent queue.
- Limit Solara alternate-reference fallback lookup to visible/expanded nodes and cache the result, avoiding repeated full-map scans.
- Defer sibling sorting until the coalesced tree rebuild, avoiding repeated array shifts while objects are streaming or being reparented.
- Yield branch indexing against a short elapsed-time budget rather than a fixed instance count.

## v1.0.10 (Stable)

- Add executor-aware Instance identity checks so alternate references do not cause Explorer indexing to discard normal services and descendants.
- Keep direct node-map lookups fast, using `compareinstances` only as a fallback when a reference lookup misses.

## v1.0.9 (Stable)

- Prevent Explorer from allocating a node for every replicated direct child of a collapsed service/branch; mark it for lazy re-indexing when expanded instead.
- Use direct Parent lookups in DescendantAdded/ancestry handling rather than walking the ancestor chain for each event.
- Keep expand-arrow state correct when children are removed from branches that were never indexed.
- Parse ReflectionMetadata XML incrementally with scheduler yields instead of one large non-yielding string.gsub pass.
- Yield through API/ReflectionMetadata table conversion and release decoded/raw source tables as soon as their compact forms are ready to reduce startup memory pressure.

## v1.0.8 (Stable)

- Show expand arrows only when an instance has actual direct children; unindexed empty instances no longer appear expandable.
- Detect a direct child without allocating a full GetChildren() array, preserving lazy-indexing memory savings.
- Keep arrow state accurate when children are added, removed, or reparented, including the pre-removal DescendantRemoving event.

## v1.0.7 (Stable)

- Make the post-index Explorer rebuild bypass the lossy refresh debounce, and serialize queued refresh requests so overlapping updates cannot suppress the final UI refresh.
- Add newly indexed children to the active search result set so expanded branches remain visible while searching.
- Recover cleanly and report an Explorer indexing task error instead of leaving the branch stuck in an indexing state.
- Re-home previously known instances when they are discovered under a parent that was not indexed when an ancestry event fired.
- Fixed Explorer branches appearing empty or incomplete after expansion: capture the child count and use bounded numeric iteration while releasing processed references.
- Reduced startup memory pressure by indexing Explorer branches only when expanded.
- Cancel in-progress branch indexing when a folder or model is collapsed; keep completed rows so reopening does not duplicate entries.
- Show live indexing progress in the Explorer title and search field.
- Defer Remote Browser's full hierarchy scan until Refresh is requested.

## v1.0.5

- Added a read-only Remote Browser for cataloguing, filtering, and navigating to client-visible RemoteEvent and RemoteFunction instances. It does not intercept or invoke remote traffic.
- Prioritize the configured fallback decompiler over the previously successful provider, while retaining the remembered provider as a secondary fallback.
- Recognize Advanced Decompiler `loadstring` error output as a failure and guard against empty provider downloads.
- Clarify that Luacid must be explicitly enabled before script bytecode is uploaded.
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

## v1.0.1

- Changed the displayed developer credit to MasterDevelopments.
- Set the runtime and bundled-script version to 1.0.1.
- Pointed remote module updates at the finalcircuitgame-crypto/DexPlusPlus fork.
- Corrected the remote module directory casing to match the repository's modules/ path.
- Reworked Explorer startup indexing to walk the instance tree in batches and yield every 200 indexed instances.
- Reused the batched indexing path for newly added subtrees, avoiding another unbounded GetDescendants scan.
- Added per-app initialization progress and elapsed-time warnings to make any remaining startup bottleneck identifiable.

## Previous versions

See the Git history for changes before v1.0.1.
