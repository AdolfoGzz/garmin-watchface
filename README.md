# Tempo

**A large-type watch face for the Garmin Forerunner 965**, written in Monkey C for the Connect IQ platform.

<p align="center">
  <img src="docs/images/hero.png" width="340" alt="Tempo watch face showing 3:05 PM, weather, date, VO2 max and battery">
</p>

Tempo shows the few things a runner checks at a glance (time, date, weather, VO2 max and battery), drawn as large as the round 1.4" AMOLED screen allows. The first version had more on it: a daylight arc, a heart rate graph and a race countdown. Testing on the watch showed it was too dense to read mid-run, so each later version cut it down.

<p align="center">
  <img src="docs/images/accents.png" alt="Four accent colors: racing red, orange, electric blue (24-hour), and volt with a low-battery warning">
</p>

## Features

- **Large time:** hours in the accent color and minutes in white. Seconds and AM/PM sit underneath, and 12h/24h follows the watch setting.
- **Weather:** a drawn condition icon and the temperature, in °C or °F per the watch's units.
- **Running VO2 max** from the user profile, and **battery %**, which turns red below 20%.
- **8 accent colors**, each with its own radial glow background: racing red, orange, amber, volt, electric blue, coyote tan, gunmetal and white.
- **No always-on view.** The screen goes fully black in low power mode to save battery.

## Engineering highlights

**Removing color banding on a 16-bit screen.** The fr965 screen uses RGB565, so a dark gradient gets only 4–7 colors and shows clear rings (pure red is the worst). Drawing the gradient as dithered 1 px circles only dithered outward, so the rings remained. The fix was a small Swift tool ([`tools/gradient.swift`](tools/gradient.swift)) that renders each accent's background ahead of time with a per-pixel **8×8 Bayer ordered dither**, already quantized to the screen's colors. The bitmaps are marked `dithering="none"` so the resource compiler keeps those pixels.

**Making wrist-raise fast.** Measurements on the watch showed that drawing the gradient (about 227 circles) took **about 588 ms**, about 91% of the first frame after waking. Rendering it once to an offscreen image and copying that each frame brought the first frame from **about 644 ms to about 24 ms**. The current version goes further and ships the backgrounds as pre-built bitmap resources that load once per accent change. Simulator timings turned out to be misleading (190 ms vs 588 ms), so all speed decisions used timers drawn on the real watch.

**Fitting text inside a circle.** Large text on a round screen gets clipped at the edges. The bottom row measures its items and steps down a font size when they don't fit the chord at that height. [`tools/edge.swift`](tools/edge.swift) checks screenshots for the closest pixel to the round edge (target ≥ 4 px) for the widest strings, such as `10:58 PM`, `20:07` and `100%`.

**A preview harness for faked inputs.** [`tools/preview.sh`](tools/preview.sh) copies the project to a temp folder and swaps the real inputs (clock, battery, weather, VO2 max, 12/24h, units, low power) for a generated `Preview` module. It then builds, runs the copy in the simulator and saves a screenshot. Every state can be reproduced and compared side by side without changing the real code. The images above were made this way.

## Project layout

```
source/
  TempoApp.mc       app entry point and settings changes
  TempoView.mc      layout and drawing for every row, fit-to-screen logic
  Theme.mc          accent colors, fonts, glow background loading, 12/24h formatting
  WeatherBadge.mc   weather conditions mapped to drawn icons, plus temperature
  Training.mc       VO2 max from UserProfile, cached for 5 minutes
resources/          strings, settings, properties, and the pre-dithered glow bitmaps
tools/              Swift and shell tooling: gradient generator, preview harness,
                    screenshot capture, edge-clearance check, contact sheets
docs/DEVELOPMENT.md design notes, hardware findings, version history
```

**Stack:** Monkey C · Connect IQ SDK 9 (API 4.2+) · Swift (CoreGraphics) for asset and test tooling · Make

## Building

Requires macOS, the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) and a developer signing key.

1. `brew install --cask connectiq-sdk-manager`, open **SDK Manager** and sign in with a Garmin account.
2. In the **SDK** tab, download the latest SDK and set it as current. The Makefile finds it through `current-sdk.cfg`.
3. In the **Devices** tab, download **Forerunner 965**.
4. Generate a signing key as `developer_key.der` in the project root ([Garmin's guide](https://developer.garmin.com/connect-iq/connect-iq-basics/getting-started/)). It is gitignored.

```sh
make build     # compile to bin/Tempo.prg (no warnings allowed)
make run       # build and open in the simulator
make glow      # regenerate the glow backgrounds after changing colors
make package   # store-ready bin/Tempo.iq
```

In the simulator, set weather under Settings → Set Weather and change the accent under File → Edit Persistent Storage.

## Installing on a watch

Plug the watch in over USB, quit Garmin Express, and copy `bin/Tempo.prg` to `GARMIN/APPS/` (on macOS, with [OpenMTP](https://openmtp.ganeshrvel.com/)). Unplug the watch and pick **Tempo** from the watch face list.

Garmin Connect doesn't show settings for sideloaded faces. To change the accent, set it in the simulator and copy the `TEMPO.SET` file it writes to `GARMIN/APPS/SETTINGS/` on the watch. [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md) has the details.

## License

[MIT](LICENSE)
