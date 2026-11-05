# Whichever SDK is selected as current in SDK Manager.
SDK    ?= $(shell cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")
DEVICE ?= fr965
KEY    ?= developer_key.der
OUT     = bin/Tempo.prg

.PHONY: build run package clean glow

build:
	@mkdir -p bin
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f monkey.jungle -o $(OUT) -y $(KEY) -l 2 -w

# Starts the simulator (if needed) and loads the face into it.
run: build
	@pgrep -qf ConnectIQ.app || (open "$(SDK)/bin/ConnectIQ.app" && sleep 4)
	"$(SDK)/bin/monkeydo" $(OUT) $(DEVICE)

# Background glow images, one per accent (resources/drawables/glow_*.png).
# Re-run after changing Theme.ACCENT_GLOW or the accent list in settings.xml.
GLOWS = orange:FF7A00 racingred:E10600 amber:FFB300 volt:CCFF00 \
        electricblue:0091FF coyotetan:C8A165 gunmetal:7D8A96 white:FFFFFF
glow:
	@for g in $(GLOWS); do \
	  swift tools/gradient.swift resources/drawables/glow_$${g%%:*}.png 0x$${g##*:} 24 bayer || exit 1; \
	done

# Store-ready package (.iq) for uploading to the Connect IQ Store.
package:
	@mkdir -p bin
	"$(SDK)/bin/monkeyc" -e -r -f monkey.jungle -o bin/Tempo.iq -y $(KEY)

clean:
	rm -rf bin
