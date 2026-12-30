# Firebox

A coal-fired train driving and railway company game for Android. You own one tired engine, eleven kilometres of mountain line and a debt at the bank.

**Install:** download `firebox.apk` from the [latest release](../../releases/latest) and open it on your phone. After that the game updates itself.

## What's in it
- A real steam model: coal, fire, water, pressure, wheel slip, brakes, and couplings that stretch and bang
- First-person cab with working dials and valves, and four outside views
- Freight jobs, prices that follow season and demand, loans, repairs, upgrades, and a voiced advisor
- Day, night, weather and seasons

## Built with
Godot 4.8. Every model is made by the scripts in `tools/`.

- Update in the game: raise `content` in `build.json` and push to `main`.
- Change to `project.godot`, `boot.*` or `export_presets.cfg`: raise `shell` too. That ships a full APK.
- `test_*` scenes check the game without a phone: `godot --headless --path . res://test_run.tscn` plays whole trips.

## Credits
- Textures, skies and scanned trees: [Poly Haven](https://polyhaven.com) (CC0)
- Sound recordings: [Freesound](https://freesound.org) (CC0 recordings only)
- Voice: Kokoro text to speech (Apache 2.0)
- Fonts: SIL Open Font License

## People
Bodies come from the MakeHuman base mesh (CC0). Movement is from the CMU motion capture database (free to use). Clothes, hair and textures are made by tools/ppl.
