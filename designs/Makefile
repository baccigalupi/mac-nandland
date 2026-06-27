DESIGN ?= $(error set DESIGN to the design directory name under designs/)
TOP ?= $(error set TOP to the Verilog module name)

VERILOG = $(DESIGN)/$(TOP).v
PCF = ../go-board.pcf
JSON = $(DESIGN)/$(TOP).json
ASC = $(DESIGN)/$(TOP).asc
BIN = $(DESIGN)/$(TOP).bin

.PHONY: all synth place pack prog clean

synth: $(JSON)

place: $(ASC)

pack: $(BIN)

all: pack

prog: $(BIN)
	iceprog -d i:0x0403:0x6010 $(BIN)

$(JSON): $(VERILOG)
	yosys -p 'synth_ice40 -top $(TOP) -json $(JSON)' $(VERILOG)

$(ASC): $(JSON) $(PCF)
	nextpnr-ice40 --hx1k --package vq100 --json $(JSON) --pcf $(PCF) --asc $(ASC)

$(BIN): $(ASC)
	icepack $(ASC) $(BIN)

clean:
	rm -f $(JSON) $(ASC) $(BIN)
