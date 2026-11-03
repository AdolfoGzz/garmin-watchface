#!/bin/bash
# (Re)starts the Connect IQ simulator. Needed every ~4 preview runs, when it
# stops loading apps and shows a blue triangle instead of the face.
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
pkill -f monkeydo; pkill -f 'ConnectIQ.app/Contents/MacOS/simulator'; pkill -f 'ConnectIQ.*bin/shell'
sleep 2
open "${SDK}bin/ConnectIQ.app"
sleep 10
