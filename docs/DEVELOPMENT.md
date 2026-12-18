# Development notes

Design decisions, hardware findings and tooling for Tempo. For a quick start, see the [README](../README.md).

## Layout

Rows from top to bottom. The positions are constants at the top of `source/TempoView.mc`, given as offsets from the screen center.

| Row | Content | Font |
|---|---|---|
| `WEATHER_Y` -160 | drawn weather icon + temperature (°C/°F per watch units) | Roboto Condensed 44 |
| `DATE_Y` -112 | `FRI 30 OCT` between thin lines | Roboto Condensed 40 |
| `TIME_Y` -4 | hours (accent) `:` minutes (white) | Kosugi 200 |
| `SECONDS_Y` 102 | `PM 45`: AM/PM in accent (12h only), seconds in white, italic, between thin lines | Roboto Italic 28 / 38 |
| `BOTTOM_Y` 154 | `VO2 52` and battery % (red below 20%) | Roboto Condensed 44, or 40 if too wide |

- **Background:** a radial gradient from the accent at 24% brightness in the center to black at the edge. It fades slowly at first, so the glow spreads wide. There is one pre-made image per accent (`resources/drawables/glow_*.png`), already dithered to the screen's 16-bit colors (see below). `Theme.backgroundAt` uses the same formula to color the moon crescent so it matches the background behind it.
- **Low power:** the screen is left black on purpose.
- **Settings:** one, **Accent color**: Racing Red `0xE10600` (default), Orange, Amber, Volt, Electric Blue, Coyote Tan, Gunmetal or White.
- **Permissions:** only `UserProfile`, for VO2 max.

## Source files

- `source/TempoView.mc`: draws every row, fits the bottom row to the screen (`rowSpace`, `itemWidths`) and draws the side lines.
- `source/Theme.mc`: colors and fonts, loads and draws the glow image for the accent (`glowResource`), and `hourText` (12/24h format).
- `source/WeatherBadge.mc`: maps weather conditions to drawn icons and draws the temperature.
- `source/Training.mc`: reads VO2 max from `UserProfile`, cached for 5 minutes.
- `tools/gradient.swift`: writes one glow PNG (accent, center %, dither method, size). `make glow` writes all 8. Re-run it after changing `ACCENT_GLOW` or the accent list.

## Commands

    make build            # bin/Tempo.prg (must finish with no warnings)
    make glow             # regenerate resources/drawables/glow_*.png
    make run              # build and open in the simulator
    tools/restart-sim.sh  # (re)start the simulator
    VO2=52 BATTERY=12 H24=true tools/preview.sh name   # faked inputs -> bin/shots/name.png
    swift tools/edge.swift bin/shots/name.png          # distance to the round edge (want >= 4 px)
    swift tools/tile.swift out.png 3 460 a.png b.png c.png  # side-by-side sheet

`tools/preview.sh` lists all of its inputs at the top: clock offset, 12/24h, °F, battery, VO2 max, no weather, accent and low power. It builds a temporary copy of the project, so the real code is never touched. `tools/shot.sh` needs Screen Recording permission for the terminal.

## Installing on the watch

1. Quit Garmin Express, plug in the watch and open **OpenMTP**. Use Kalam mode, or Legacy if the watch doesn't show up.
2. Copy `bin/Tempo.prg` into **`GARMIN/APPS/`**. The watch may hide or rename the file after installing it. That's normal: the new file replaces the installed face by app ID.
3. Unplug the watch. If it still shows the old version, switch to another face and back.

**Changing settings while sideloaded.** Garmin Connect doesn't show settings for sideloaded faces.
1. Run the face in the simulator with the setting you want (File → Edit Persistent Storage → Edit Application.Properties data). The simulator writes `$TMPDIR/com.garmin.connectiq/GARMIN/APPS/SETTINGS/TEMPO.SET`.
2. Copy that file to `GARMIN/APPS/SETTINGS/` on the watch. An older `TEMPO.SET` there overrides the default accent.

**Publishing to the Connect IQ Store.** A store install adds a settings dropdown in the Connect app and crash reports.
1. Sign in at apps.garmin.com/developer and accept the developer agreement.
2. `make package` builds `bin/Tempo.iq`, signed with `developer_key.der`. Every update must be signed with the same key.
3. Upload it as a beta (private, for testing) or as a public listing (reviewed by Garmin).
4. For updates, raise the version number, run `make package` and upload again.

## Hardware findings

- **Round-edge cropping.** Check the widest strings with `tools/edge.swift`: 12h `10:58 PM`, 24h `20:58` and `20:07`, and `100%`. The closest so far is the top of the 7 in 24h `20:07`, at 5.9 px. Text boxes are taller than their digits, so `rowSpace` uses the full font height.
- **Color depth.** The fr965 screen is RGB565. A dark gradient then gets only 4–7 colors and shows rings; pure red is worst, with about 7 levels. The first approach drew 1 px circles, each dithered as a whole. That only dithers outward, so the steps became thin concentric stripes that were still visible on the watch. `tools/gradient.swift` now dithers every pixel with an 8×8 Bayer pattern in x and y (chosen over interleaved-gradient noise; 34–93 KB per color), and the bitmaps use `dithering="none"` so the compiler keeps the pixels. Simulator captures follow the dither pattern in 77% of pixel steps. The rest are flattened by the macOS color conversion, so captures can't be compared pixel-exact.
- **Drawing cost.** Drawing the gradient (about 227 circles) took about 588 ms on the watch, about 91% of the first frame after waking, which made wrist-raise feel slow. Drawing it once into an offscreen image and copying that each frame took about 1 ms, and the first frame went from about 644 ms to about 24 ms. The current version replaces the drawing with a bitmap resource that is loaded once (`WatchUi.loadResource`) and copied each frame. It is reloaded only when the accent changes or the face reloads, and if loading fails the face draws black. The resource's load time and the battery impact have not been measured yet. The 8 images grew the `.prg` from about 117 KB to about 518 KB. The scalable fonts cost only about 25 ms, so they aren't worth caching.
- **Measuring speed.** Only numbers from the watch count: the same gradient took 190 ms in the simulator. To measure, make a temporary copy of the project with its own app ID and name (so it installs alongside Tempo), wrap each part of `onUpdate` in `System.getTimer()` calls, and draw the results on the face. A bare test face and a built-in face separate the face's own cost from the watch's. Optimization flags didn't help: `-O 2`, `-O 3` and `-O 3p` produce the same file as the default, and a release build (`-r`) felt no faster on wrist raise, so `make build` stays a debug build.
- **Fonts on the fr965.** The scalable fonts include KosugiRegular, RobotoCondensedRegular, RobotoCondensedBold, RobotoItalic and BionicBold (the full list is in the device's `simulator.json`). There is no condensed italic.

## Simulator quirks

- After about 5 launches in a row it stops loading apps and shows a blue triangle. `tools/restart-sim.sh` fixes it.
- It keeps settings between runs, and File → Reset All App Data doesn't clear them. Deleting `TEMPO.SET` does; `preview.sh` does this for you.
- Weather comes from Settings → Set Weather, with "Weather Data Available" checked.
- After a restart it may switch to statute units (°F).

## Ideas

- Shrink the `.prg`, which is mostly the 8 glow images: store a quarter of each image and draw it 4 times mirrored, or ship fewer colors.
- Measure the bitmap load time and battery impact on the watch.

## History

- **v1–v2:** Kosugi for the time and Roboto Condensed for labels. Added a daylight arc, a heart rate graph, a race countdown and 12 accent colors.
- **v3:** training row (recovery, weekly distance, battery), AM/PM, a bigger always-on view, round-edge cropping fixes, and the palette cut to 8 bolder colors.
- **v4:** on the watch everything read too small, so the face was cut down to time, date, weather, VO2 max and battery, all drawn large. Added the accent-glow gradient, removed always-on, moved seconds under the time in italic, and added thin side lines around the date and seconds.
- **v5:** fixed slow wake on wrist raise by caching the gradient as an image. Brighter, wider gradient (24% center, up from 14%).
- **v6:** Racing Red became the default accent. The gradient became pre-dithered images per accent (Bayer) to remove the rings still visible on the watch.
