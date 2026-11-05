# Tempo: Garmin watch face for the Forerunner 965

A digital face for round AMOLED screens. It shows only a few things, drawn large so they can be read at a glance:

- **Weather** (top): a drawn icon and the temperature synced from your phone, in °C or °F per the watch's units.
- **Date**, between two thin lines.
- **Time:** large hours in the accent color and minutes in white. Under it, AM/PM (12-hour only, in the accent color) and the seconds in italic, also between thin lines.
- **Running VO2 max** and **battery %**, which turns red below 20%.
- **Background:** a dark radial gradient. The screen can only show a handful of these dark colors, so the gradient is a pre-made image per accent (`make glow`), dithered pixel by pixel to avoid visible rings. Drawing it is one image copy, which keeps waking fast.
- **No always-on view:** in low power mode the screen stays black.

Fonts: Kosugi for the time, Roboto Condensed for everything else (both built into the watch).

### Settings
- **Accent color:** racing red (default), orange, amber, volt, electric blue, coyote tan, gunmetal or white.

When the face is sideloaded, Garmin Connect doesn't show its settings. Set them in the simulator
(File → Edit Persistent Storage) and copy the generated `TEMPO.SET` to `GARMIN/APPS/SETTINGS/`.

### Permissions
- **User profile:** reads your running VO2 max.

## Setup (one time)

1. `brew install --cask connectiq-sdk-manager`, open **SDK Manager** and sign in with
   your Garmin account.
2. **SDK** tab: download the latest SDK and set it as current. The Makefile reads its
   location from `current-sdk.cfg`.
3. **Devices** tab: download **Forerunner 965** (only this one is needed).
4. Signing key: `developer_key.der` is generated locally and gitignored. Keep it, because
   store updates must be signed with the same key.

## Build and run

    make run        # compile and open in the simulator
    make build      # compile to bin/Tempo.prg

Preview tools (faked inputs, screenshots, edge check) are in `tools/`. See
[`docs/NOTES.md`](docs/NOTES.md) for how to use them, the current state of the
face, and notes for picking the project back up.

In the simulator, weather comes from Settings → Set Weather. Settings changes are under
Settings → Trigger App Settings. The simulator keeps settings between runs; delete its
`TEMPO.SET` (in the simulator's temp folder under `GARMIN/APPS/SETTINGS/`) to get the defaults back.

## Put it on your watch

Connect the watch by USB, then copy `bin/Tempo.prg` to `GARMIN/APPS/` on the watch
(on macOS, use OpenMTP; quit Garmin Express first). Unplug the watch,
then choose **Tempo** from its watch face list.
