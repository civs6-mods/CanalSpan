# Build Your Own Canals for Civilization VI

**English** · [简体中文](../README.zh-CN.md) · [Download 0.6.2](https://github.com/civs6-mods/CanalSpan/releases/tag/v0.6.2-preview) · [Issues](https://github.com/civs6-mods/CanalSpan/issues)

Build a straight two- or three-tile canal as one construction project. Requires **Gathering Storm**. Version **0.6.2 is a single-player preview**.

The original one-tile Canal remains available. Human players get a separate **Long Canal** entry; AI players continue building ordinary canals. This is a pure Lua/SQL/UI mod with references to existing game art: no DLL changes or external runtime.

## Install and play

Subscribe on [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3853899614&l=english) or install the ZIP below. See [0.6.0 validation](testing-0.6.0.md).

1. Exit Civilization VI and download `CanalSpan-0.6.2-preview.zip` from [Releases](https://github.com/civs6-mods/CanalSpan/releases/tag/v0.6.2-preview).
2. Extract its `CanalSpan` folder into your Civilization VI `Mods` directory, enable the mod in Additional Content, and start a new single-player game.
3. Unlock the Canal, choose **Long Canal** in city production, select a highlighted starting tile and confirm a route. Choose the original **Canal** entry for one tile.

Do not install a second copy alongside a monorepo or earlier local installation with the same mod ID. Adding this mod to an existing campaign is not the supported installation path.

## Construction and maintenance

- Two- and three-tile routes have one production task. Their base construction costs are **2× and 3×** the ordinary canal's database cost and inherit its growth parameters. The displayed estimate multiplies the current ordinary-canal quote; the actual construction queue is authoritative.
- Every tile has a construction model. Unfinished routes do not provide canal passage. Pausing, resuming and saving/loading preserve the route.
- Pillaging any completed segment damages the whole route. Finish one route-specific repair project to restore all its segments.
- Separate routes in one city keep separate repair identities. Capturing a city preserves those identities.

Route tiles must be flat, owned by the **same city**, and within its three-tile radius. Endpoints may be water, friendly city centers, or completed and healthy ordinary or Long Canals. Turns, branches, cross-city construction, hills and routes longer than three tiles are not supported.

Versions 0.6.0 and 0.6.1 require cleared tiles. The 0.6.2 preview lists removable features, visible bonus resources and improvements from endpoint A. Feature removal requires the appropriate technology. **Clear and build** removes the listed items without harvest yields. Cancel to leave the land intact. Strategic and luxury resources, existing districts and wonders block placement. Obstacles appearing during construction are never automatically cleared.

The preview repair cost is **ceil(ordinary canal base Cost × tiles × 40%)**, then subject to game speed rules. It is not 40% of the current era's full construction quote. Each physical city has 36 non-reused repair identities; unusually extensive removal/rebuilding can exhaust them.

## Compatibility and limits

- **Single-player only:** multiplayer and hotseat are disabled.
- **AI:** can build the original one-tile canal; cannot start new long canals. Existing long canals can still be maintained, but autonomous AI repair scheduling has not been verified.
- **UI mods:** attaches to the active production and map interfaces without replacing their scripts. On 0.5.1, HD v2.2, CQUI v3.2 and Concise UI Reloaded v1.8.2 (new layout) were each tested alongside BridgeSpan v53. Those live combinations have not been repeated on 0.6.0. The UI combinations above were tested on 0.5.1; they have not all been repeated on 0.6.2. These are representative combinations, not a guarantee for every mod stack.
- **Leader/policy bonuses:** abilities specifically targeting `DISTRICT_CANAL` continue to target the ordinary Canal. New Long Canal districts do not inherit those abilities; no leader-specific patches are bundled.
- **District counts:** new completed segments use independent `DISTRICT_CS_LONG_CANAL_SEGMENT` districts, not `DISTRICT_CANAL`. Other mods may count all underlying tiles even though construction and repairs are managed as one route. Panama Canal is unchanged.
- **Art:** the game chooses model connections. Tested main routes render correctly, but a side canal does not gain a three-way junction model. Every possible adjacency/orientation has not been tested.

0.6.0 separates completed long canals at the database level. Saved pre-0.6 completed routes keep their native types and recorded repairs; they are not mass-converted. The earlier capture repair-eligibility fix is retained. See [validation and screenshots](testing.md) for the tested scenarios and remaining gaps.

Older completed routes from 0.3.3 or earlier have no saved route identity and remain independently maintained native canals. In-progress 0.3.x routes and recorded 0.4.x engineering identities retain their migration paths. Back up saves before upgrading a preview.

## Development

Runtime source is in `src/CanalSpan/`. See [development and packaging](development.md) for portable test commands and the optional Gathering Storm database and BridgeSpan checks.

This standalone repository was extracted from the `xuanda0201/civ6-mods` workspace. Its 0.5.1 runtime files are byte-for-byte identical to the locally validated build; repository layout, documentation and developer tooling were adapted for independent use.

New code is licensed under [MIT](../LICENSE). ArtDefs reference existing Civilization VI assets; game models and third-party mods are not distributed or relicensed by this repository.
