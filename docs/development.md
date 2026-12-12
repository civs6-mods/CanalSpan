# Development and packaging

The game only needs the contents of `src/CanalSpan/`. Python, Node and Fengari are development tools; they are not runtime requirements.

Use Python 3.10+ and Node.js with npm. Run commands from the repository root:

```sh
npm ci --ignore-scripts
python tests/verify.py
python tools/package.py
```

The default verification runs the six self-contained Lua suites, Lua syntax, XML, icon SQL and manifest checks. The report explicitly lists the two optional integrations as skipped. It does not call omitted database or BridgeSpan tests passes.

To include the original 24 BridgeSpan adapter combinations and database checks:

```sh
python tests/verify.py --bridge "/path/to/installed/BridgeSpan" --database "/path/to/DebugGameplay.sqlite" --report tests/generated/full-verification.json
```

- `--bridge` expects the actual BridgeSpan v53 or v54 mod folder, including its UI adapters. Third-party source is not bundled.
- `--database` expects a loaded Gathering Storm `DebugGameplay.sqlite`. The verifier uses a temporary copy; it does not alter your live database. On Windows it is usually under `%LOCALAPPDATA%/Firaxis Games/Sid Meier's Civilization VI/Cache/`.
- `--lua` may override `node_modules/fengari-node-cli/src/lua-cli.js` with an existing Fengari CLI path.
- Lua tests load the real runtime modules with mocked engine contracts. They do not establish rendered graphics, native movement, natural turn duration or multiplayer behavior. Live test coverage is documented separately in [testing.md](testing.md).

`tools/package.py` packages only manifest-declared runtime files and `docs/package-readme.md` as the in-package README. It checks every archived byte and uses fixed ZIP metadata for repeatable output. The result is `dist/CanalSpan-0.6.2-preview.zip`. Dist files are uploaded to GitHub Releases, not committed to Git.

`tools/generate_repair_data.py` regenerates repair database/text/icon files. This is a source change: review the output and rerun validation before publishing. The 0.5.1 import did not regenerate or modify runtime files.

The repository deliberately excludes debug databases, full game logs, local save files, unrelated mods and obsolete unreferenced art definitions. No game SDK assets need to be copied into it.
