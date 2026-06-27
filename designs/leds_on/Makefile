TOP = leds_on
PCF = ../iceblink40-hx1k.pcf
JSON = $(TOP).json
ASC = $(TOP).asc
BIN = $(TOP).bin

.PHONY: all prog clean

all: $(BIN)

prog: $(BIN)
	iCEburn -e -v -w $(BIN)

$(JSON): $(TOP).v
	yosys -p 'synth_ice40 -top $(TOP) -json $(JSON)' $(TOP).v

$(ASC): $(JSON) $(PCF)
	nextpnr-ice40 --hx1k --package vq100 --json $(JSON) --pcf $(PCF) --asc $(ASC)

$(BIN): $(ASC)
	icepack $(ASC) $(BIN)

clean:
	rm -f $(JSON) $(ASC) $(BIN)
