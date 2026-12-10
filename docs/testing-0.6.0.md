# 0.6.0 independent-district validation

Validation date: 2026-12-09. Single-player, Gathering Storm, official content plus CanalSpan, Windows DX12. No DLL or game executable changes. Runtime manifest version 12; the 20 installed runtime files match the repository source byte for byte.

## Database and gameplay changes

Newly completed routes use `DISTRICT_CS_LONG_CANAL_SEGMENT` with the engine's Canal flag and existing canal model references. No `DistrictReplaces` row is added, and native Canal district data and art definitions remain unchanged. Only saved pre-0.6 completed engineering objects continue using native Canal districts.

Construction, group damage/repair, endpoint checks and conversion recovery now distinguish independent segments from native canals. A new conversion journal cannot remove a native Canal substituted on a construction tile. Native repair entries remain unchanged when only independent long canals are managed in that city.

## Completed construction and movement checks

- Normal human route requests and native production queues: six directions for one-, two- and three-tile routes, 18 routes / 36 occupied tiles. Developer production completed the queues; this does not measure natural-turn duration.
- Construction starts at zero progress. Actual queue quotes were 810 / 1620 / 2430 production in the fixture, preserving 1× / 2× / 3× scaling.
- New native canals remain ungrouped. All 12 new long routes complete as the independent type with saved engineering identities.
- Destroyers crossed all 18 routes forward and backward, with 108 unique adjacent arrival assertions. Movement points were restored for each step; no teleport was used after spawning the unit.
- A separate direct-creation prototype connected two cities with three independent segments, rendered all three models and passed eight forward/reverse arrivals. An old fixture ship initially blocked the final return tile; removing that identified test unit resolved the blockage.

## Save/reload, models and unified repair

- Saved the completed 18-route fixture, returned to the main menu, and loaded that save. All 18 routes retained their expected district types and engineering identities. The six three-tile routes then passed another 48 forward/reverse arrival assertions.
- Inspected all six three-tile directions after reload. Every route rendered three connected models; none showed only the first tile. The horizontal route was inspected again after repair.
- Applied `SetPillaged(true)` only to the middle tile of a three-tile route. After the game event was delivered, all three districts and the engineering object were pillaged, with three damaged models and smoke.
- Saved that damaged state, returned to the main menu, and loaded it. The group identity, all three district IDs and all three pillaged flags survived.
- The production panel contained exactly one enabled repair project for this route, with no internal completed-segment construction entries. Clicked the visible `Repair 3-tile Canal` project; developer production completed the normal queue. All three segments and models recovered together.
- A separately damaged ordinary Canal remained damaged after the long-canal repair. It was reset afterward to leave a healthy fixture.
- The repaired route passed another eight actual forward/reverse arrivals. Final healthy fixture saved as `CanalSpan-060-independent-tested-20261209`.

This is a controlled damage-event test, not an enemy-unit pillage test. The initial assertion made inside the same damage request was too early for event delivery; splitting the request and observation confirmed the expected group state without a runtime change.

## Follow-up: natural production and real combat (2026-12-09)

The separate story fixture runs CanalSpan together with BridgeSpan v53. A three-tile route started at zero, reached 309 production on turn 5, and stayed at 309 while another item was queued through turn 8. Saving/reloading retained the paused route and all three worksites. Resuming through the production panel and advancing normal turns completed all three independent districts on turn 34. No developer production was added to this canal; the neighboring bridges were prepared as scenery.

A real-unit test exposed a missed engine restriction: `InternalOnly=1` prevented pillaging the independent completed district. The same hostile unit could pillage a native Canal. Completed long-canal segments now use `InternalOnly=0`, while `MaxPerPlayer=0` and the UI filter still prevent ordinary direct starts. The original Canal remains unchanged.

After reloading the corrected database, a native pillage operation on the middle segment damaged all three, paid one 500-gold reward in this fully researched fixture, and disabled repeat pillage on that tile. A native attack captured the city and retained the route identity and repair slot. The production panel offered exactly one enabled 98-production repair project; normal turns 34–37 completed it and restored all three segments. Developer tools prepared hostile ownership, units and low city defenses, but did not inject canal construction or repair production. The repaired route passed eight forward/reverse arrivals, then another eight after saving and reloading. Tests of repeat rewards on the two sibling tiles remain separate from this one-tile repeat check.

![Three independent canal segments after unified repair](images/independent-three-repaired.png)

![All three segments damaged after reloading the damaged save](images/independent-three-damaged.png)

## Industrial empire recording fixture

A separate nine-city industrial scene combines CanalSpan with BridgeSpan v53, railways, ports and a battleship. Runtime terrain edits initially left stale sea geometry beneath logically valid land cities. Saving/reloading rebuilt the coast rendering; visual checks were repeated before recording. Nine city centers and 43 districts were audited against their intended terrain. The southwest seaway was opened and reloaded so the western fleet is connected to the ocean.

Both full corridors were rehearsed with native adjacent movement: 11 arrivals from western naval base through the three canal segments to the eastern port, and 11 from the capital across the railway bridge to the eastern city. After saving/reloading, a combined take repeated all 22 arrivals. Close-ups show the same battleship returning through all three canal models and infantry crossing the bridge without embarkation. The infantry's final return into the capital was blocked by an existing friendly garrison; moving that garrison to adjacent vacant land allowed the final native move. No unit position was teleported during these movements; movement points were restored for each step.

The scene is staged with developer terrain, cities and technology. Its canal was started through the mod request, filmed with three worksites, then completed off-camera with developer production for filming. It is not evidence of natural build duration; the natural-turn test above supplies that evidence. The pure-water terrain graph has a 35-step detour compared with the 11-step filmed canal corridor, but this is not a measurement of native unit turns.

Raw 4K silent recordings, trimmed review clips, stills and the before/complete saves are indexed locally under `CanalSpan/workshop/story-20261209/README.md` in the development workspace. They are review material, not a published or user-approved trailer. The current run's scripts and logs are under `regression/20261209/canal-story-release/`.

## Revised river-mouth hub recording fixture

The V2 scene was rejected for placing the bridge and canal beside one another without a clear shared transport purpose. A new three-city V3 fixture places a diagonal three-tile bridge immediately outside the three-tile canal's eastern mouth. The same battleship moves from the western harbor through all canal segments, through the bridge center water tile, and into the eastern harbor. Infantry travels from the capital along the railway, across all three bridge tiles without embarkation, and into the eastern city. The bridge crosses adjacent native water; it does not occupy a canal district tile.

After terrain save/reload and waterfront additions, all three city centers and 28 districts passed their land/water audit. A dry-land graph check found no unintended land bypass between the capital and eastern port island. The native combined route passed 24 adjacent arrival assertions in rehearsal and repeated all 24 in the recorded take. Movement points were restored between steps; positions were not teleported. Initial attempts were interrupted by setup popups or correctly rejected a non-starting position; the save was reloaded before the successful runs.

Local review package: `CanalSpan/workshop/harbor-v3-20261209/`; reproducibility logs: `regression/20261209/canal-harbor-v3/`. This is staged footage, not natural production timing or a user-approved trailer. Source mod/runtime files were not changed for the revised scene. A fresh profile snapshot was restored and read back after normal game exit: all 170 mod states match, 169 enabled and 1 disabled, no extra entries, integrity ok. Yield/resource/grid displays were restored before exit.

## Environment restoration

Exited Civilization VI before restoring the original mod enable/disable profile. Readback compared every original Mod ID and installation path: all 170 entries matched (169 enabled, 1 disabled), no extra entries, SQLite integrity check passed. CanalSpan's installed runtime remains the tested 0.6.0 preview; restoration concerns the enable/disable profile.

## Offline validation

[Recorded report](validation-0.6.0.json): 298 construction/geometry/recovery cases; 90 engineering cases; 10 repair UI cases; 16 production cases; 24 BridgeSpan adapter combinations; 4 picker and 5 start UI cases. Lua syntax, XML/art/manifest, icon SQL and copied database checks passed. These mocks do not prove graphics, native movement or multiplayer.

## Limits

This update does not repeat the 0.5.1 live HD/CQUI/Concise UI + BridgeSpan combinations. Their earlier results remain in [0.5.1 testing](testing.md). Multiplayer/hotseat remain disabled. New long canals intentionally do not inherit abilities targeting only `DISTRICT_CANAL`. Arbitrary model adjacencies, natural disasters and autonomous AI repair scheduling remain outside this acceptance.

Local reproducibility audit: `regression/20261209/canal-independent-district/` in the development workspace (scripts, command logs, movement arrivals, save names and model screenshots; full debug databases and game saves are not bundled in this repository).
