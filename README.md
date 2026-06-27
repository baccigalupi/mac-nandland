# ice-bot — Nandland Go Board Docker Toolchain

Open-source toolchain for the **Nandland Go Board** (Lattice iCE40 HX1K): Yosys → nextpnr-ice40 → icepack in Docker; **`iceprog`** on the host to flash.

Full workflow: [`docs/go-board-macos-workflow.md`](docs/go-board-macos-workflow.md). Agent instructions: [`AGENTS.md`](AGENTS.md).

## Hardware

**Board:** [Nandland Go Board](https://nandland.com/the-go-board/) — iCE40HX1K, VQ100 package

| | Go Board (this repo) |
|---|---|
| FPGA | iCE40 HX1K, **VQ100** |
| User LEDs | 4 — `LED1`–`LED4` |
| Switches | 4 — `SWITCH1`–`SWITCH4` |
| Clock | 25 MHz, pin 15 (`CLK`) |
| USB | FTDI → **`iceprog`** (`0403:6010`) |

Pin constraints: [`go-board.pcf`](go-board.pcf) at repo root.

## Prerequisites

- Docker and Docker Compose
- On Apple Silicon, `platform: linux/amd64` is set in `docker-compose.yml`
- Go Board plugged in via USB
- **`iceprog`** on the host (macOS: `brew install icestorm`)

Verify:

```bash
which iceprog
```

## Usage

Build the Docker image:

```bash
docker compose build
```

Build a design:

```bash
dev/compile leds_on
dev/compile blink
dev/compile switches
```

Flash the board (host — board plugged in):

```bash
dev/flash leds_on
```

**Linux** — can flash from the container (USB passthrough):

```bash
docker compose run --rm ice40 make DESIGN=leds_on TOP=leds_on prog
```

Interactive shell:

```bash
docker compose run --rm ice40 bash
```

## Project layout

```
ice-bot/
├── go-board.pcf                   # board pin constraints
├── dev/
│   ├── compile                    # build bitstream (Docker)
│   └── flash                      # host iceprog
├── docs/
│   └── go-board-macos-workflow.md
├── Dockerfile
├── docker-compose.yml
└── designs/
    ├── Makefile
    ├── leds_on/
    ├── blink/
    └── switches/
```

## Troubleshooting

**`dev/flash: iceprog not found`** — `brew install icestorm`

**USB errors in container on macOS** — expected. Use host `dev/flash` instead.

**User LEDs off after flash** — run `dev/compile leds_on` first (old bitstreams used wrong PCF). Check `logs/` for compile or flash errors.

**`dev/compile` pin routing failed** — Verilog port names must match [`go-board.pcf`](go-board.pcf).

### Root-owned build artifacts

`dev/compile` passes `--user "$(id -u):$(id -g)"` to Docker automatically.
