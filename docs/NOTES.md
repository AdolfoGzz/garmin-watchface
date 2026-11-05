# Tempo: notes for picking this up again

Last worked on 2026-11-05. v6 (red accent, ring-free gradient images) is in the
code and `bin/Tempo.prg`; check whether it's been sideloaded to the watch.

## Current state (v6)

What the face shows, top to bottom (positions are constants at the top of
`source/TempoView.mc`):

| Row | Content | Font |
|---|---|---|
| `WEATHER_Y` -160 | drawn weather icon + temperature (°C/°F per watch units) | Roboto Condensed 44 |
| `DATE_Y` -112 | `FRI 30 OCT` between thin lines | Roboto Condensed 40 |
| `TIME_Y` -4 | hours (accent) `:` minutes (white) | Kosugi 200 |
| `SECONDS_Y` 102 | `PM 45`: AM/PM in accent (12h only), seconds in white, italic, between thin lines | Roboto Italic 28 / 38 |
| `BOTTOM_Y` 154 | `VO2 52` and battery % (red below 20%) | Roboto Condensed 44, falls back to 40 if too wide |

- **Background:** a radial gradient, from the accent at 24% brightness in the center to black at the edge, fading slowly at first so the glow spreads wide. It's one pre-made image per accent (`resources/drawables/glow_*.png`), made by `make glow` (`tools/gradient.swift`) and already dithered to the screen's 16-bit colors (see below). `Theme.backgroundAt` uses the same formula for the moon crescent.
- **Low power / always-on:** the screen is left black on purpose. You asked to remove always-on.
- **Settings:** only **Accent color**: Racing Red `0xE10600` (default since v6), Orange, Amber, Volt, Electric Blue, Coyote Tan, Gunmetal, White.
- **Permissions:** only `UserProfile`, for VO2 max.

## Files

- `source/TempoView.mc`: layout and drawing of every row, the bottom row's fit-to-screen logic (`rowSpace`, `itemWidths`), and the side lines.
- `source/Theme.mc`: colors, fonts, loading/drawing the glow image for the accent (`glowResource`), and `hourText` (the 12/24h format).
- `tools/gradient.swift`: writes one glow PNG (accent, center %, dither, size). `make glow` writes all 8; re-run it after changing `ACCENT_GLOW` or the accent list.
- `source/WeatherBadge.mc`: weather conditions mapped to drawn icons, and the temperature.
- `source/Training.mc`: VO2 max from `UserProfile`, cached for 5 minutes.
- `tools/`: preview and screenshot scripts (below).

## Day-to-day commands

    make build            # bin/Tempo.prg (must finish with no warnings)
    make glow             # regenerate resources/drawables/glow_*.png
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

**Switching accent colors while sideloaded:** run it in the simulator with the color you want (File → Edit Persistent Storage → Edit Application.Properties data), then copy `TEMPO.SET` as above. Unconfirmed: whether `ACCENT=… tools/preview.sh` alone writes a usable `TEMPO.SET`. Idea: a `tools/set-accent.sh` that writes it.

**Private beta on the Connect IQ Store (not set up yet, about 20–30 minutes).** It gives a normal settings dropdown in the Connect app and crash reports. This is from memory; check Garmin's current docs.
1. Sign in at apps.garmin.com/developer with your Garmin account and accept the developer agreement (free).
2. `make package` builds `bin/Tempo.iq`, signed with `developer_key.der`. Keep the key safe: every update must use the same one.
3. Upload it as a **beta** app: private to your account, and as far as I know not reviewed. Fill in the name, description, category, icon and a screenshot (Claude can make these from the simulator).
4. Install it from the Connect IQ Store app on the phone. Settings are in Connect → watch → Watch Faces → Tempo.
5. Updates: raise the version number, run `make package` and upload again.

Delete the sideloaded `Tempo.prg` afterwards so there aren't two Tempos. A beta can't be made public; going public means a new listing that goes through review.

## Things learned the hard way

- **Round-edge cropping:** always check the widest strings with `tools/edge.swift`: 12h `10:58 PM`, 24h `20:58` and `20:07`, `100%`. The closest so far is the top of the 7 in 24h `20:07`, at 5.9 px. Text boxes are taller than their digits, so `rowSpace` uses the full font height.
- **Color depth:** the fr965 screen is RGB565. A dark gradient then gets only 4–7 colors and shows rings (pure red is worst: about 7 levels). Up to v5, the gradient was 1 px circles, each dithered as a whole; that only dithers outward, so the steps became thin concentric stripes, and the watch still showed rings. Since v6, `tools/gradient.swift` dithers every pixel with an 8×8 Bayer pattern in x and y (chosen over interleaved-gradient noise; 34–93 KB per color), and the bitmaps use `dithering="none"` so the compiler keeps the pixels. A simulator capture follows the dither pattern (77% of pixel steps; the macOS color conversion flattens the smallest ones), so the compiler doesn't re-dither. It can't be pixel-exact through a screen capture.
- **Simulator quirks:**
  - **App loading:** after about 5 launches in a row it stops loading apps and shows a blue triangle. Fix: `tools/restart-sim.sh`.
  - **Saved settings:** it keeps them between runs, and File → Reset All App Data doesn't reset them. Deleting `TEMPO.SET` does; `preview.sh` does this for you.
  - **Weather:** it comes from Settings → Set Weather, with "Weather Data Available" checked.
  - **Units:** after a restart the simulator may switch to statute units (°F).
- **Fonts on the fr965:** the scalable fonts include KosugiRegular, RobotoCondensedRegular, RobotoCondensedBold, RobotoItalic and BionicBold (the full list is in the device's `simulator.json`). There's no condensed italic.
- **Drawing cost:** drawing the gradient (about 227 circles) took about 588 ms on the watch and was about 91% of the first frame after waking, which made waking feel slow. v5 drew it once into a saved image, and copying that measured about 1 ms (first frame from about 644 ms to about 24 ms). v6 replaces the drawing with a bitmap resource loaded once (`WatchUi.loadResource`) and copied each frame; it's reloaded only when the accent changes or the face reloads. Load time on the watch isn't measured yet. The 8 images (PNG-packed) grew the `.prg` from about 117 KB to about 518 KB. If loading fails, the face draws black. The scalable fonts cost only about 25 ms, so they aren't worth caching. Simulator timings don't reflect the watch: the same gradient took 190 ms there. The battery impact hasn't been measured.
- **Measuring speed:** only trust numbers from the watch. To measure, make a temporary copy of the project with its own app ID and name (so it sits beside Tempo), add `System.getTimer()` around each part of `onUpdate`, and draw the results on the face. Comparing against a bare test face and a built-in face separates the face's own cost from the watch's. Optimization flags didn't help: `-O 2`, `-O 3` and `-O 3p` produce the same file as the default, and a release build (`-r`) felt no faster on wrist raise, so `make build` is still a debug build.

## Open items / ideas

- On the watch, confirm v6: no rings, the red, the glow's brightness near the rim (it fades a bit faster than v5's circles), and wake speed with the image resource. If an old `TEMPO.SET` with orange is on the watch, it overrides the new red default.
- Delete the test faces from the watch if they're still there: `TempoTim.prg`, `TempoRel.prg`, `TempoMin.prg` and `TempoCac.prg` in `GARMIN/APPS/`, plus any matching `.SET` files in `GARMIN/APPS/SETTINGS/`.
- On the watch, confirm that VO2 max reads correctly (it shows `--` until the watch has a value), that the gradient has no rings, and that the sizes read well at a glance.
- Optional: private beta on the Connect IQ Store (steps above), for phone settings and crash reports.
- Optional: shrink the `.prg` (about 518 KB, mostly 8 glow images): store a quarter of each image and draw it 4 times mirrored, or ship fewer colors.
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
- **v6:**
  - Accent default changed to Racing Red (chosen over three other reds).
  - Gradient made into pre-dithered images per accent (Bayer, chosen over noise) to remove the rings still seen on the watch.
