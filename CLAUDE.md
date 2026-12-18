# Tempo: Garmin watch face (Forerunner 965)

Read `docs/DEVELOPMENT.md` first: layout, commands, hardware findings and simulator quirks.

## Keep the README and screenshots in sync with the UI

Whenever a change affects what the face looks like (layout, fonts, colors, accents, rows added or removed, background), update the README and its screenshots in the same piece of work. Always do this for big changes; for small visual tweaks, re-take the screenshots if they would now look different.

- `docs/images/hero.png`: the default face (Racing Red, 12h):
  `VO2=54 BATTERY=78 tools/preview.sh hero-red && cp bin/shots/hero-red.png docs/images/hero.png`
- `docs/images/accents.png`: 4-across gallery of red, orange, electric blue (24h) and volt (low battery):
  ```
  ACCENT=0xFF7A00 VO2=54 BATTERY=78 OFFSET=24000 tools/preview.sh acc-orange
  ACCENT=0x0091FF H24=true VO2=54 BATTERY=64 OFFSET=-9000 tools/preview.sh acc-blue
  ACCENT=0xCCFF00 VO2=54 BATTERY=12 OFFSET=40000 tools/preview.sh acc-volt
  swift tools/tile.swift docs/images/accents.png 4 300 bin/shots/hero-red.png bin/shots/acc-orange.png bin/shots/acc-blue.png bin/shots/acc-volt.png
  ```
  Run `tools/restart-sim.sh` first, and again after about 4 previews (the simulator stops loading apps).
- Look at every new screenshot before committing it. `bin/` is gitignored, so the README must only link to images in `docs/images/`.
- Update the README text to match: the Features list, the image alt text, and the Engineering highlights if the change affects them. Keep the numbers honest: only quote timings measured on the watch.
- Also update `docs/DEVELOPMENT.md` (layout table, history).
