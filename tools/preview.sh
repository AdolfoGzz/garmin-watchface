#!/bin/bash
# Renders the face in the simulator with faked inputs and saves a screenshot.
#
#   tools/preview.sh NAME            -> bin/shots/NAME.png
#
# Inputs (environment variables, all optional):
#   OFFSET=-3600     shift the clock by this many seconds (default 0)
#   H24=true         24-hour time (default false)
#   STATUTE=true     °F (default false, °C)
#   BATTERY=12       battery percent (default: simulator's value)
#   VO2=52           VO2 max; -2 means "no value" (default: simulator's value)
#   NO_WEATHER=true  pretend there's no weather data (default false)
#   ACCENT=0x0091FF  accent color (default racing red)
#   LOWPOWER=1       start in low power mode (should be black)
#
# It copies the project to a temp folder, swaps the real inputs for a
# generated Preview module, builds, runs it in the simulator and captures the
# screen. The project itself is never modified. The simulator must be open
# (tools/restart-sim.sh); it stops loading apps after ~5 launches in a row,
# so restart it every 4 or so.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${TMPDIR:-/tmp/}tempo-preview"
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
NAME="${1:?usage: tools/preview.sh NAME}"

rm -rf "$WORK"; mkdir -p "$WORK" "$ROOT/bin/shots"
cp -R "$ROOT/source" "$ROOT/resources" "$ROOT/manifest.xml" "$ROOT/monkey.jungle" "$WORK/"
cd "$WORK"

# Route inputs through Preview.
sed -i '' 's/Time\.now()/Preview.now()/g; s/System\.getClockTime()/Preview.clock()/g; s/System\.getSystemStats()\.battery/Preview.battery()/g; s/System\.getDeviceSettings()\.is24Hour/Preview.H24/g' source/TempoView.mc
sed -i '' 's/Time\.now()/Preview.now()/g; s/System\.getClockTime()/Preview.clock()/g; s/Weather\.getCurrentConditions()/Preview.conditions()/; s/System\.getDeviceSettings()\.temperatureUnits == System\.UNIT_STATUTE/Preview.STATUTE/' source/WeatherBadge.mc
sed -i '' 's/System\.getDeviceSettings()\.is24Hour/Preview.H24/g' source/Theme.mc
sed -i '' 's/vo2max = (profile has :vo2maxRunning) ? profile.vo2maxRunning : null;/&\
        if (Preview.VO2 != -1) { vo2max = Preview.VO2 < 0 ? null : Preview.VO2; }/' source/Training.mc
if [ -n "$LOWPOWER" ]; then
  sed -i '' 's/var _lowPower as Boolean = false;/var _lowPower as Boolean = true;/; s/_lowPower = false;/_lowPower = true;/' source/TempoView.mc
fi

cat > resources/properties.xml <<X
<properties>
    <property id="AccentColor" type="number">$(( ${ACCENT:-0xE10600} ))</property>
</properties>
X

cat > source/Preview.mc <<X
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
module Preview {
    const OFFSET = ${OFFSET:-0};
    const H24 = ${H24:-false};
    const STATUTE = ${STATUTE:-false};
    const BATTERY = ${BATTERY:--1};
    const VO2 = ${VO2:--1};
    const NO_WEATHER = ${NO_WEATHER:-false};
    function now() as Time.Moment { return Time.now().add(new Time.Duration(OFFSET)); }
    function clock() as System.ClockTime {
        var c = System.getClockTime();
        var i = Gregorian.info(now(), Time.FORMAT_SHORT);
        c.hour = i.hour; c.min = i.min; c.sec = i.sec;
        return c;
    }
    function battery() as Float { return BATTERY >= 0 ? BATTERY.toFloat() : System.getSystemStats().battery; }
    function conditions() { return NO_WEATHER ? null : Weather.getCurrentConditions(); }
}
X

"${SDK}bin/monkeyc" -d fr965 -f monkey.jungle -o bin/Tempo.prg -y "$ROOT/developer_key.der" > build.log 2>&1 || { cat build.log; exit 1; }

# Fresh settings so the properties above are used.
pkill -f monkeydo || true
rm -f "${TMPDIR:-/tmp/}com.garmin.connectiq/GARMIN/APPS/SETTINGS/TEMPO.SET"
"${SDK}bin/monkeydo" bin/Tempo.prg fr965 > run.log 2>&1 &
sleep 8
"$ROOT/tools/shot.sh" "$ROOT/bin/shots/$NAME.png"
echo "bin/shots/$NAME.png"
