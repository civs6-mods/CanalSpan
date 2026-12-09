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

![Three independent canal segments after unified repair](images/independent-three-repaired.png)

![All three segments damaged after reloading the damaged save](images/independent-three-damaged.png)

## Environment restoration

Exited Civilization VI before restoring the original mod enable/disable profile. Readback compared every original Mod ID and installation path: all 170 entries matched (169 enabled, 1 disabled), no extra entries, SQLite integrity check passed. CanalSpan's installed runtime remains the tested 0.6.0 preview; restoration concerns the enable/disable profile.

## Offline validation

[Recorded report](validation-0.6.0.json): 298 construction/geometry/recovery cases; 90 engineering cases; 10 repair UI cases; 16 production cases; 24 BridgeSpan adapter combinations; 4 picker and 5 start UI cases. Lua syntax, XML/art/manifest, icon SQL and copied database checks passed. These mocks do not prove graphics, native movement or multiplayer.

## Limits

This update does not repeat the 0.5.1 live HD/CQUI/Concise UI + BridgeSpan combinations. Their earlier results remain in [0.5.1 testing](testing.md). Multiplayer/hotseat remain disabled. New long canals intentionally do not inherit abilities targeting only `DISTRICT_CANAL`. Arbitrary model adjacencies, natural disasters and autonomous AI repair scheduling remain outside this acceptance.

Local reproducibility audit: `regression/20261209/canal-independent-district/` in the development workspace (scripts, command logs, movement arrivals, save names and model screenshots; full debug databases and game saves are not bundled in this repository).
