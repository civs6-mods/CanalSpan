# CanalSpan · Build Your Own Canals

[![Current Steam Workshop subscribers and public rating](https://raw.githubusercontent.com/civs6-mods/.github/main/assets/workshop/CanalSpan.en.svg)](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614) [![Latest release](https://img.shields.io/github/v/release/civs6-mods/CanalSpan?include_prereleases&sort=date&label=Latest%20release&color=2563a1)](https://github.com/civs6-mods/CanalSpan/releases) [![GitHub downloads](https://img.shields.io/github/downloads-pre/civs6-mods/CanalSpan/total?label=GitHub%20downloads&color=08765f)](https://github.com/civs6-mods/CanalSpan/releases)

**English** · [简体中文](README.zh-CN.md) · [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614) · [Download 0.6.2](https://github.com/civs6-mods/CanalSpan/releases/download/v0.6.2-preview/CanalSpan-0.6.2-preview.zip) · [Issues](https://github.com/civs6-mods/CanalSpan/issues)

**Connect waterways across two or three land tiles in Civilization VI.** Choose a straight route, build it through city production, and manage the completed canal as one construction and repair project.

- Build **two- or three-tile Long Canals** from a separate production entry.
- Keep the original **one-tile Canal** available to both humans and AI.
- See a construction model on every tile. Pillaging any completed segment damages the whole route; one repair project restores it.

**0.6.2 · Single-player preview · Gathering Storm required.** Pure Lua/SQL/UI mod, with no DLL changes or external runtime. In-game text supports English and Simplified Chinese.

> Enjoy planning longer waterways? A **⭐ Star** is a simple way to support this open-source project. Thank you!

## See it in game

A three-tile route using independent canal districts, fully restored by one repair project after reloading a damaged save. This screenshot is from the in-game QA map.

![Three independent canal segments after unified repair](docs/images/independent-three-repaired.png)

[0.6.2 release notes](docs/release-notes-0.6.2.md) · [More screenshots and 0.6.0 test coverage](docs/testing-0.6.0.md)

## Installation & use

Subscribe on [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614&l=english) or install the ZIP below. See [0.6.0 validation](docs/testing-0.6.0.md).

1. Download [CanalSpan-0.6.2-preview.zip](https://github.com/civs6-mods/CanalSpan/releases/download/v0.6.2-preview/CanalSpan-0.6.2-preview.zip) and exit the game.
2. Extract its `CanalSpan` folder into `Documents/My Games/Sid Meier's Civilization VI/Mods`. Check that `Mods/CanalSpan/CanalSpan.modinfo` exists.
3. Enable **运河扩展 / Canal Extensions** in Additional Content → Mods and start a new single-player game.
4. After unlocking the Canal, choose **Long Canal** in city production, select a highlighted tile, then confirm a route. Use the original **Canal** for one tile.

When upgrading, replace the previous local copy; do not keep two installations with the same mod ID. Keep CanalSpan enabled in saves containing its routes. Installing and playing do not require Python or Node.js.

## Where you can build

Use a straight line of flat land owned by the **same city** within its three-tile radius. Water, friendly city centers and completed, unpillaged Canals or Long Canals are valid endpoints. An Aqueduct cannot serve as an outlet.

**0.6.2 preview** lists eligible features, visible bonus resources and improvements by tile. Choose **Clear and build** to remove them without harvest yields, or go back to leave them intact. Feature removal requires the appropriate technology. Strategic and luxury resources, existing districts and wonders block placement. Versions 0.6.0 and 0.6.1 require cleared tiles.

Two- and three-tile routes have one production task with base costs of **2× and 3×** the ordinary canal. The UI estimate scales the current ordinary-canal quote; the actual production queue is authoritative. Turns, branches, cross-city construction, hills and four or more tiles are not supported.

## Compatibility

| Environment | Scope (UI combinations tested on 0.5.1) |
| --- | --- |
| Gathering Storm, single-player | Construction, repair, save/reload and representative native movement checks passed |
| HD v2.2 + BridgeSpan v53 | Three-tile construction, pause/resume, completion and whole-route repair tested |
| CQUI v3.2 + BridgeSpan v53 | Same flow tested; resume respects the host's queue settings |
| Concise UI Reloaded v1.8.2 + BridgeSpan v53 | New layout tested; a bridge and canal also completed in the same game |
| AI | Builds original one-tile canals; cannot start long canals |
| Multiplayer / hotseat | Disabled |
| Yang Guang and bonuses targeting the native Canal | Long Canal does not automatically inherit these abilities; use the ordinary Canal for their original construction rules |

The UI combinations above were tested on 0.5.1; they have not all been repeated on 0.6.2. These are representative combinations, not a guarantee for every mod stack. Natural disasters, autonomous AI repair scheduling and every possible model adjacency remain unverified. New completed segments use `DISTRICT_CS_LONG_CANAL_SEGMENT`, without replacing `DISTRICT_CANAL`. General district counters may still count each tile. Saved pre-0.6 completed routes retain their original native types.

<details>
<summary>Repair costs, old saves and implementation limits</summary>

The preview repair base cost is **ceil(ordinary canal base Cost × tiles × 40%)**, before game-speed adjustments. It is not 40% of the current era's full construction quote. Each city has 36 non-reused repair identities. Older completed routes from 0.3.3 or earlier remain independently maintained canals; recorded 0.4.x engineering identities are preserved.

The game chooses model connections. Tested main routes render correctly, but a side canal does not gain a three-way junction model. See [detailed behavior](docs/behavior.en.md) and [0.6.0 verification](docs/testing-0.6.0.md).

</details>

## Development & feedback

`src/CanalSpan/` contains installable source, `tests/` contains offline regressions, and `tools/` contains generation and packaging tools. See [development instructions](docs/development.md).

```sh
npm ci --ignore-scripts
python tests/verify.py
python tools/package.py
```

Report issues with the game version, active mods, reproduction steps, screenshots and relevant logs. A save from before the problem helps. Contributions to translations, tests and Lua/UI integration are welcome.

Original code is [MIT licensed](LICENSE). Game assets and screenshots remain the property of their respective rights holders. This is an independent player project, not an official Firaxis or 2K release.
