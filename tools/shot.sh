#!/bin/bash
# Captures the simulator's watch screen to a 460x460 PNG.
#   tools/shot.sh out.png
# Needs Screen Recording permission for the terminal (System Settings →
# Privacy & Security). Works for both retina and 1x displays.
set -e
TOOLS="$(cd "$(dirname "$0")" && pwd)"
PID=$(pgrep -f 'ConnectIQ.app/Contents/MacOS/simulator')
WID=$(swift -e "import CoreGraphics; let l = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as! [[String:Any]]; for w in l where (w[\"kCGWindowOwnerPID\"] as? Int) == $PID && ((w[\"kCGWindowName\"] as? String) ?? \"\").hasPrefix(\"CIQ Simulator\") { print(w[\"kCGWindowNumber\"]!); break }" 2>/dev/null)
RAW="${TMPDIR:-/tmp/}tempo-window.png"
screencapture -x -o -l"$WID" "$RAW"
swift "$TOOLS/crop.swift" "$RAW" "$1"
