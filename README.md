# mac-nandland-go-learning

A Mac-usable, Docker-driven repo for working through the exercises in [Getting Started with FPGAs](https://nandland.com/book-getting-started-with-fpga/) on the [Nandland Go Board](https://nandland.com/the-go-board/). You write Verilog, build the design inside Docker to produce a bitstream file, then load that file onto the board over USB from your Mac using `iceprog`.

## Install (one-time setup)

1. **Docker Desktop** — install manually from [docker.com](https://www.docker.com/products/docker-desktop/), then build the toolchain image:

   ```bash
   docker compose build
   ```

   On Apple Silicon, `platform: linux/amd64` is already set in [`docker-compose.yml`](docker-compose.yml).

2. **`iceprog`** — install on the Mac host:

   ```bash
   brew install icestorm
   which iceprog
   ```

## Pins and constraints

Every design shares one pin constraint file at the repo root: [`go-board.pcf`](go-board.pcf). It maps logical signal names to physical FPGA pin numbers on the Go Board. When you compile, the build uses this file to wire each signal name in your Verilog to the correct pin on the board.

### What PCF is

Maps logical names (`LED1`, `CLK`) to physical FPGA pin numbers.

### Why it matters

Shared by every design; the compiler uses it to assign pins.

### How to read the .pcf file

For each line in the file, an input or output is mapped to a port name
and a pin. For example: `set_io LED1 56` means signal `LED1` is wired to pin 56 on the FPGA.

### Writing designs that work with the .pcf file

Port names in your `.v` file **must match** PCF names exactly (`LED1`, not `led1`).

### Clock

Certain designs require a clock. On this go board that constant is set to `CLK` and configured with the frequency of 25 MHz. 

### What's in the file

LEDs, switches, 7-seg displays, UART, VGA, PMOD — from Nandland's official pinout.

Do not edit `go-board.pcf` unless you know what you're doing — it affects all designs.

## Workflows

### Writing a new design

Create a folder under `designs/` with a Verilog file, then compile and flash:

```bash
mkdir designs/my_design
# create designs/my_design/my_design.v
dev/compile my_design
dev/flash my_design
```

#### How it works

- One folder per design under `designs/`
- The module name must match the `.v` filename used as top (single file → filename is top; multiple files → name one `<design>.v`)
- Port names must match [`go-board.pcf`](go-board.pcf)
- A shared Makefile [`designs/Makefile`](designs/Makefile) handles the build
- Example: [`designs/switches/switches.v`](designs/switches/switches.v)

### Compiling

To compile for your project use the handy script:

```bash
dev/compile switches          # or any design name
```

The compile is in three stages:

1. **Verilog compile** — turns your `.v` file into a netlist
2. **Pin routing** — assigns each signal to a Go Board pin using `go-board.pcf`
3. **Compile to binary** — produces the `.bin` file you flash

If an error occurs, more details will be written to `logs/<design>/<datetime>.log`

#### How it works

- [`dev/compile`](dev/compile) runs `yosys` (synthesis) → `nextpnr-ice40` (place/route with PCF) → `icepack` (bitstream) inside Docker
- Output: `designs/<name>/<top>.bin`
- Failures are logged to `logs/<name>/`

### Flashing

The Go board has to be plugged in via USB for flashing the board to work.

```bash
dev/flash switches
```

#### How it works

- [`dev/flash`](dev/flash) runs the Mac host `iceprog`. In is not Docker, because macOS cannot pass USB to containers
- Writes the `.bin` to the iCE40 SRAM via the board's FTDI chip (`0403:6010`)
- You must compile first and `dev/flash` will fail if the `.bin` is missing.

## Project layout

```
mac-nandland-go-learning/
├── go-board.pcf
├── dev/compile, dev/flash
├── designs/<name>/<name>.v
├── Dockerfile, docker-compose.yml
└── README.md
```
