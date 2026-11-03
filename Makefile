# Whichever SDK is selected as current in SDK Manager.
SDK    ?= $(shell cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")
DEVICE ?= fr965
KEY    ?= developer_key.der
OUT     = bin/Tempo.prg

.PHONY: build run package clean

build:
	@mkdir -p bin
	"$(SDK)/bin/monkeyc" -d $(DEVICE) -f monkey.jungle -o $(OUT) -y $(KEY) -l 2 -w

# Starts the simulator (if needed) and loads the face into it.
run: build
	@pgrep -qf ConnectIQ.app || (open "$(SDK)/bin/ConnectIQ.app" && sleep 4)
	"$(SDK)/bin/monkeydo" $(OUT) $(DEVICE)

# Store-ready package (.iq) for uploading to the Connect IQ Store.
package:
	@mkdir -p bin
	"$(SDK)/bin/monkeyc" -e -r -f monkey.jungle -o bin/Tempo.iq -y $(KEY)

clean:
	rm -rf bin
