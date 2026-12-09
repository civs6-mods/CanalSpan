# 0.5.1 single-player validation

Validated on 2026-12-09, Windows DX12, Gathering Storm, Chinese UI. This is a preview with controlled QA saves, not a claim of exhaustive compatibility.

## Capture and repair fix

A real unit pillage of the middle segment damaged all three tiles and paid 50 gold. That same tile could not be pillaged again; reward eligibility on the other two tiles was not separately checked.

A native attack then captured the test city. Route identity and damage survived, but the repair project was disabled because capture had also pillaged its hidden eligibility building. `CanalSpan_Engineering.lua` now restores the permit's eligibility without repairing the canal itself.

Both paths passed: reload the original failing save, and capture the city again without reloading. In each case one requested repair project restored all three segments and retained the route identity. Developer tools prepared the city/units and lowered city defenses; the actual pillage and capture requests were native unit operations. Production completion used injected production, so this is not a natural-turn repair-duration test.

## UI and BridgeSpan combinations

Each UI was enabled separately with **BridgeSpan v53** and the same final CanalSpan runtime:

| UI | Result | Observed production |
| --- | --- | --- |
| HD v2.2 | Long-canal entry, three-tile start, pause/resume, completion, damage and one-project repair passed | Ordinary 200; three tiles 600; repair 240 |
| CQUI v3.2 | Same flow; resume queued behind a granary according to host settings and continued after it | Ordinary 810; three tiles 2430; repair 98 |
| Concise UI Reloaded v1.8.2, new layout | Same flow; also completed a three-tile bridge beside the canal in the same save | Ordinary 810; three tiles 2430; repair 98 |

Lists retained one ordinary canal and one long-canal entry, preserved bridge entries and hid unplaced internal construction types. Most test input used actual UI callbacks with a controlled target-plot proxy; bridge confirmation used a mouse click. These are not full manual-play sessions or all UI configurations.

## Models, navigation and reload

An official-content-plus-CanalSpan map exercised ten completed three-tile routes:

- Eight endpoint combinations: water–city, water–native-canal, city–water, city–city, city–native-canal, native-canal–water, native-canal–city and native-canal–native-canal. These used an east–west axis.
- One east–west route with side water and one diagonal route with a side native canal.

All ten main routes displayed all three models. Native forward/reverse movement passed **80 individual arrival assertions**, with movement points restored between steps, not teleportation. After saving and reloading, all ten complete/healthy engineering identities persisted and their cities remained on land. Two representative rendered views were inspected again after reload; the 80 movement steps and all ten screenshots were not repeated after reload.

![City-to-city main route after reload](images/city-endpoints.jpg)

![Diagonal main route and side canal after reload](images/side-canal.jpg)

These are developer-built QA maps with a colored lens. The side canal does not have a three-way junction model. Only the three-tile main route was accepted; this does not add a branch-construction feature or prove every adjacent-route configuration.

## Offline checks

The pre-extraction validation against the identical runtime passed:

| Suite | Cases |
| --- | ---: |
| Geometry, construction and recovery | 212 |
| Engineering state and repair | 88 |
| Repair UI | 8 |
| Production entry | 16 |
| Bridge/Canal UI adapter combinations | 24 |
| Placement picker lifecycle | 4 |
| Human start-operation ordering | 5 |

Lua/XML/manifest/icon SQL and copied Gathering Storm database checks passed. The database checks preserve the native Canal and wonders, check 13 new-start gates and validate 108 repair projects. [The recorded report](validation-0.5.1.json) includes runtime SHA-256 hashes; its local database path was removed for this repository.

After extraction, both the self-contained check and the complete check with BridgeSpan v53 and the local Gathering Storm database were rerun successfully from the independent repository. [The standalone report](validation-standalone.json) records all seven suites, database results and identical runtime hashes. Only test paths and optional integration arguments changed; runtime code did not.

Earlier 0.5.0 acceptance covered 18 one-/two-/three-tile routes across six directions, construction reload, completion and cost scaling. AI native build eligibility rejected all 12 long-canal construction types while retaining the original canal. Controlled AI ownership/maintenance checks do not prove autonomous AI repair scheduling.

## Not yet verified

Multiplayer/hotseat are disabled. Yang Guang and targeted policy bonuses, natural disasters, city razing/rebuilding, third-party forced district removal, natural-turn repair duration, autonomous AI repair scheduling, and arbitrary mod combinations remain unverified. Ten complex layouts are representative coverage, not an exhaustive matrix.
