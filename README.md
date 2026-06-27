# ice-bot — Lattice iCE40 HX1K Docker Toolchain

Open-source toolchain for the **Lattice iCE40 HX1K** FPGA: Yosys → nextpnr-ice40 → icepack → program over USB.

**FPGA:** Lattice **iCE40 HX1K** (1k LUT). That is the chip this repo builds for.

The HX1K appears on several eval boards. **Pinout, package, clock, and USB programmer depend on which board you have** — not on the chip name alone. This repo is currently wired for one specific board layout (see below).

Full workflow plan: [`docs/iceblink40-hx1k-macos-workflow.md`](docs/iceblink40-hx1k-macos-workflow.md). Agent instructions: [`AGENTS.md`](AGENTS.md).

## Hardware

**Chip:** Lattice iCE40 HX1K

**Board layout in this repo:** [iCEblink40-HX1K](https://www.latticesemi.com/iCEblink40HX1KEvaluationKit) (Lattice **EB73**)

If your HX1K is on a different board, the Verilog is the same but the **PCF pin constraints** and **programmer tool** must match your board:

| | iCEblink40-HX1K (this repo) | iCEstick (common HX1K board) |
|---|---|---|
| FPGA | iCE40 HX1K, **VQ100** | iCE40 HX1K, **TQ144** |
| User LEDs | 4 (LD2–LD5) | 5 |
| Clock | 3.33 MHz, pin 13 | 12 MHz, pin 21 |
| USB | On-board MCU → **iCEburn** (`1443:0007`) | FTDI → **`iceprog`** (`0403:6010`) |

Pin constraints for the iCEblink40 layout: [`designs/iceblink40-hx1k.pcf`](designs/iceblink40-hx1k.pcf).

`dev/flash` checks USB and reports if it sees an iCEstick instead of an iCEblink40.

## Prerequisites

- Docker and Docker Compose
- On Apple Silicon, `platform: linux/amd64` is set in `docker-compose.yml`
- iCE40 HX1K board plugged in via USB

### macOS: build in Docker, program on the host

Docker Desktop on macOS **cannot pass USB devices into containers**, so programming must happen on the host. Synthesis still runs in Docker.

**`dev/flash` uses iCEburn** — for the iCEblink40-HX1K USB interface. An iCEstick (FTDI) needs `iceprog` instead; `dev/flash` will tell you if it detects the wrong interface.

One-time host setup using a project-local `.venv`:

```bash
brew install libusb
cd ice-bot
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-programming.txt
```

Verify:

```bash
which iCEburn    # should point inside .venv/bin/
```

You do not need to keep the venv activated for Docker builds — only when flashing.

## Usage

Build the image (includes iCEburn):

```bash
docker compose build
```

Build a design:

```bash
dev/compile leds_on
dev/compile blink
```

Program the board (HX1K plugged in via USB):

**macOS** — flash via `dev/flash` (board plugged in):

```bash
dev/flash leds_on
dev/flash blink
```

No venv activation needed — `dev/flash` calls `.venv/bin/iCEburn` directly.

**Linux** — can flash from the container (USB passthrough):

```bash
docker compose run --rm ice40 make DESIGN=leds_on TOP=leds_on prog
```

Use `dev/compile` to discover `TOP` when the `.v` filename differs from the design directory (e.g. `blink` → `blinky`).

Interactive shell:

```bash
docker compose run --rm ice40 bash
```

## Project layout

```
ice-bot/
├── dev/
│   ├── compile                    # build bitstream (Docker)
│   └── flash                      # host programmer (macOS)
├── docs/
│   └── iceblink40-hx1k-macos-workflow.md
├── Dockerfile
├── docker-compose.yml
├── requirements-programming.txt   # iCEburn pip deps (image + host .venv)
├── .venv/                         # host programmer env (gitignored)
└── designs/
    ├── Makefile                 # shared build rules
    ├── iceblink40-hx1k.pcf
    ├── leds_on/
    └── blink/
```

## Troubleshooting

**`dev/flash: found iCEstick`** — your HX1K is on an iCEstick (FTDI). This repo's PCF and programmer target the iCEblink40 layout. Retarget the project for iCEstick, or use an iCEblink40 board.

**`iceprog` does nothing on iCEblink40** — wrong tool for that board's USB interface; use `dev/flash` / iCEburn.

**USB errors in container on macOS** — expected. Use the host `.venv` and `iCEburn` instead (see above).

**`iCEburn: command not found`** — run `source .venv/bin/activate` first, or reinstall: `pip install -r requirements-programming.txt` inside the venv.

**`No backend available` / libusb errors on Linux** — ensure `/dev/bus/usb` is accessible. You may need to run with elevated permissions or add your user to the `plugdev` group on the host.

**Power LED on, user LEDs off** — LD1 is power-good, not an FPGA pin. Test with `leds_on` first.

### Root-owned build artifacts

```bash
dev/compile blink
```
