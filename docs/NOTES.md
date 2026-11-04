# Tempo: notes for picking this up again

Last worked on 2026-11-03. The wake-speed fix and brighter gradient are in the
code and `bin/Tempo.prg`; check whether they've been sideloaded to the watch.

## Current state (v5)

What the face shows, top to bottom (positions are constants at the top of
`source/TempoView.mc`):

| Row | Content | Font |
|---|---|---|
| `WEATHER_Y` -160 | drawn weather icon + temperature (°C/°F per watch units) | Roboto Condensed 44 |
| `DATE_Y` -112 | `FRI 30 OCT` between thin lines | Roboto Condensed 40 |
| `TIME_Y` -4 | hours (accent) `:` minutes (white) | Kosugi 200 |
| `SECONDS_Y` 102 | `PM 45`: AM/PM in accent (12h only), seconds in white, italic, between thin lines | Roboto Italic 28 / 38 |
| `BOTTOM_Y` 154 | `VO2 52` and battery % (red below 20%) | Roboto Condensed 44, falls back to 40 if too wide |

- **Background:** a radial gradient, from the accent at 24% brightness in the center to black at the edge, fading slowly at first so the glow spreads wide (`Theme.glowAt`). It's dithered because the screen only shows 16-bit color (see below).
- **Low power / always-on:** the screen is left black on purpose. You asked to remove always-on.
- **Settings:** only **Accent color**: Orange (default), Racing Red, Amber, Volt, Electric Blue, Coyote Tan, Gunmetal, White.
- **Permissions:** only `UserProfile`, for VO2 max.

## Files

- `source/TempoView.mc`: layout and drawing of every row, the bottom row's fit-to-screen logic (`rowSpace`, `itemWidths`), and the side lines.
- `source/Theme.mc`: colors, fonts, the dithered gradient, and `hourText` (the 12/24h format).
- `source/WeatherBadge.mc`: weather conditions mapped to drawn icons, and the temperature.
- `source/Training.mc`: VO2 max from `UserProfile`, cached for 5 minutes.
- `tools/`: preview and screenshot scripts (below).

## Day-to-day commands

    make build            # bin/Tempo.prg (must finish with no warnings)
    make run              # build and open in the simulator
    tools/restart-sim.sh  # (re)start the simulator
    VO2=52 BATTERY=12 H24=true tools/preview.sh name   # faked inputs -> bin/shots/name.png
    swift tools/edge.swift bin/shots/name.png          # distance to the round edge (want >= 4 px)
    swift tools/tile.swift out.png 3 460 a.png b.png c.png  # side-by-side sheet

`tools/preview.sh` lists all of its inputs at the top: clock offset, 12/24h, °F,
battery, VO2, no weather, accent, low power. It builds a temporary copy of the
project, so the real code is never touched.

## Installing on the watch

1. Quit Garmin Express, plug in the watch and open **OpenMTP** (installed with Homebrew). Use the Kalam mode; switch to Legacy if the watch doesn't show up.
2. Copy `bin/Tempo.prg` into **`GARMIN/APPS/`**. The watch may hide or rename the old file after installing it. That's normal; the new file replaces the installed face by app ID.
3. Unplug the watch. If it still shows the old version, switch to another face and back.

**Changing settings while sideloaded:** Garmin Connect doesn't show settings for sideloaded faces.
1. Run the face in the simulator with the setting you want. The simulator writes `$TMPDIR/com.garmin.connectiq/GARMIN/APPS/SETTINGS/TEMPO.SET`.
2. Copy that file to `GARMIN/APPS/SETTINGS/` on the watch.

For daily use, a private beta on the Connect IQ Store gives normal settings in the phone app (`make package` builds the `.iq` file). Not set up yet.

## Things learned the hard way

- **Round-edge cropping:** always check the widest strings with `tools/edge.swift`: 12h `10:58 PM`, 24h `20:58` and `20:07`, `100%`. The closest so far is the top of the 7 in 24h `20:07`, at 5.9 px. Text boxes are taller than their digits, so `rowSpace` uses the full font height.
- **Color depth:** the simulator draws the fr965 screen as RGB565. A dark gradient then gets only 4–7 colors and shows rings. `Theme.drawBackground` draws 1 px circles dithered between the two nearest displayable levels. **Not yet confirmed on the real watch.** If you see rings there, that's where to look.
- **Simulator quirks:**
  - **App loading:** after about 5 launches in a row it stops loading apps and shows a blue triangle. Fix: `tools/restart-sim.sh`.
  - **Saved settings:** it keeps them between runs, and File → Reset All App Data doesn't reset them. Deleting `TEMPO.SET` does; `preview.sh` does this for you.
  - **Weather:** it comes from Settings → Set Weather, with "Weather Data Available" checked.
  - **Units:** after a restart the simulator may switch to statute units (°F).
- **Fonts on the fr965:** the scalable fonts include KosugiRegular, RobotoCondensedRegular, RobotoCondensedBold, RobotoItalic and BionicBold (the full list is in the device's `simulator.json`). There's no condensed italic.
- **Drawing cost:** drawing the gradient (about 227 circles) took about 588 ms on the watch and was about 91% of the first frame after waking, which made waking feel slow. It's now drawn once into a saved image (`Theme.savedBackground`), and copying that measured about 1 ms. The first frame went from about 644 ms to about 24 ms. The image is about 412 KB in the graphics memory pool. It's redrawn when the accent color changes, when the face reloads, or if the watch discards it, and those redraws still cost the full time. If it can't be created, the face draws the gradient directly. The scalable fonts cost only about 25 ms, so they aren't worth caching. Simulator timings don't reflect the watch: the same gradient took 190 ms there. The battery impact hasn't been measured.
- **Measuring speed:** only trust numbers from the watch. To measure, make a temporary copy of the project with its own app ID and name (so it sits beside Tempo), add `System.getTimer()` around each part of `onUpdate`, and draw the results on the face. Comparing against a bare test face and a built-in face separates the face's own cost from the watch's. Optimization flags didn't help: `-O 2`, `-O 3` and `-O 3p` produce the same file as the default, and a release build (`-r`) felt no faster on wrist raise, so `make build` is still a debug build.
- **Saved gradient vs direct:** in the simulator, the saved image differs slightly from drawing directly (18% of pixels, at most 9/255 per channel; cause unknown). It looked fine on the watch.

## Open items / ideas

- On the watch, confirm the final v5 build: wake speed and the brighter gradient. The speed was tested on a test build with the old gradient. Its rebuild count and normal-frame time were never read, so whether the watch ever discards the image is unknown. If some wrist raises are slow again, look there first.
- Delete the test faces from the watch if they're still there: `TempoTim.prg`, `TempoRel.prg`, `TempoMin.prg` and `TempoCac.prg` in `GARMIN/APPS/`, plus any matching `.SET` files in `GARMIN/APPS/SETTINGS/`.
- On the watch, confirm that VO2 max reads correctly (it shows `--` until the watch has a value), that the gradient has no rings, and that the sizes read well at a glance.
- Optional: private beta on the Connect IQ Store, for phone settings and crash reports.
- Removed in v4, and recoverable from your memory or by rewriting: sunrise/sunset arc, heart rate graph, race countdown, weekly distance, recovery time, always-on view. Kept out because you only read time, date, weather and battery at a glance.

## History (short)

- **v1–v2:**
  - Kosugi chosen for the time and Roboto Condensed for labels; you rejected Pridi.
  - Added the daylight arc, the heart rate graph, the race countdown and 12 accent colors.
- **v3:**
  - Training row (recovery, weekly distance, battery) and AM/PM.
  - Bigger always-on view and fixes for round-edge cropping.
  - Bug fixes from code review.
  - Palette cut to 8 bolder colors.
- **v4:**
  - On the real watch everything felt too small, so the face was cut to time, date, weather, VO2 max and battery, all drawn large.
  - Added the accent-glow gradient (chosen over charcoal).
  - Removed always-on.
  - Seconds moved under the time, in italic.
  - Thin side lines around the date and seconds (chosen over rim ticks and a seconds arc).
- **v5:**
  - Fixed the slow wake on wrist raise by saving the gradient as an image.
  - Brighter, wider gradient: option 5 of 6 (24% center, up from 14%).
