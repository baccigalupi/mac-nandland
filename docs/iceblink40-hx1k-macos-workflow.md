# iCEblink40-HX1K macOS Workflow

Build FPGA bitstreams in an isolated Docker container and flash the **Lattice iCEblink40-HX1K** from the macOS host using a project-local Python `.venv` — without installing synthesis tools or the programmer on system Python.

## Board (critical)

Target board: **[iCEblink40-HX1K Evaluation Kit](https://www.latticesemi.com/iCEblink40HX1KEvaluationKit)** (Lattice **EB73**), **not** the iCEstick.

| Property | iCEblink40-HX1K | iCEstick (wrong board) |
|---|---|---|
| FPGA | iCE40HX1K, **VQ100** | iCE40HX1K, TQ144 |
| User LEDs | **4** (LD2–LD5), pins 59/56/53/51 | 5, pins 95–99 |
| Status LEDs | LD1 power-good, LD6 config-done (not FPGA) | — |
| Clock | **3.33 MHz**, pin 13 | 12 MHz, pin 21 |
| USB | On-board MCU | FTDI |

Pin constraints: [`../designs/iceblink40-hx1k.pcf`](../designs/iceblink40-hx1k.pcf) — sourced from [icestorm `iceblink` example](https://github.com/YosysHQ/icestorm/tree/master/examples/iceblink).

```mermaid
flowchart LR
  subgraph docker [Docker container]
    Yosys[Yosys]
    Nextpnr[nextpnr-ice40 vq100]
    Icepack[icepack]
  end
  subgraph macHost [macOS host]
    Venv[".venv / iCEburn"]
    USB[iCEblink40 USB]
  end
  Verilog[designs/*.v] --> docker
  docker --> Bin[designs/*.bin]
  Bin --> Venv --> USB
```

## Why not `iceprog`

[`iceprog`](https://prjicestorm.readthedocs.io/en/latest/overview.html) (from `brew install icestorm`) is an **FTDI-only** driver for the iCEstick and HX8K breakout. The iCEblink40 uses an **on-board USB microcontroller** with a different protocol. Lattice's own tool is `iceutil.exe`; the open-source equivalent is **[iceBurn](https://github.com/davidcarne/iceBurn)** (`iCEburn` command).

`iceprog` may exit without error but cannot program this board.

## Architecture split (macOS)

| Step | Where | Tool |
|------|-------|------|
| Synthesis + P&R + bitstream | Docker | yosys, nextpnr-ice40, icepack (Ubuntu apt) |
| USB programming | macOS host `.venv` | iCEburn + pyusb + libusb |

**Constraint:** Docker Desktop on macOS cannot forward USB to containers. Container programming (`make prog`) only works on **Linux** hosts with `/dev/bus/usb` passthrough ([`../docker-compose.yml`](../docker-compose.yml)).

## One-time setup

### 1. Docker image (synthesis toolchain)

```bash
cd ice-bot
docker compose build
```

Image contents ([`../Dockerfile`](../Dockerfile)):

- Ubuntu 24.04 apt: `yosys`, `nextpnr-ice40`, `fpga-icestorm`, chip databases
- `/opt/venv` with `iCEburn` (used on Linux; present but USB-inaccessible on Mac)

### 2. Host programmer (isolated `.venv`)

```bash
brew install libusb
cd ice-bot
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-programming.txt
which iCEburn   # must resolve to ice-bot/.venv/bin/iCEburn
```

[`../requirements-programming.txt`](../requirements-programming.txt):

```
pyusb>=1.0
iCEburn @ git+https://github.com/davidcarne/iceBurn.git
```

`.venv/` is gitignored ([`../.gitignore`](../.gitignore)). No system Python pollution. No wrapper shell scripts.

## Day-to-day workflow

### Build bitstream (Docker — venv not needed)

```bash
dev/compile leds_on   # diagnostic: all 4 LEDs on
dev/compile blink     # binary counter ~1s/step
```

Add a design by creating `designs/<name>/` with at least one `.v` file — no Makefile needed. Outputs: `designs/leds_on/leds_on.bin`, `designs/blink/blinky.bin`

### Flash board (host — board plugged in)

```bash
dev/flash leds_on
```

Then repeat for `blink` after testing `leds_on`.

### Optional: interactive container shell

```bash
docker compose run --rm ice40 bash
```

## Example designs

| Design | Purpose | Source |
|--------|---------|--------|
| [`../designs/leds_on/`](../designs/leds_on/) | All 4 user LEDs high — verifies pinout + programming | New |
| [`../designs/blink/`](../designs/blink/) | 4-bit counter on LD2–LD5 | [icestorm `example.v`](https://github.com/YosysHQ/icestorm/blob/master/examples/iceblink/example.v) |

All designs share [`../designs/Makefile`](../designs/Makefile) (`--hx1k --package vq100`) and [`../designs/iceblink40-hx1k.pcf`](../designs/iceblink40-hx1k.pcf).

## Verification checklist

Run these before claiming the setup works:

1. `docker compose build` — exit 0
2. `docker compose run --rm ice40 bash -lc 'yosys -V && nextpnr-ice40 --version && iCEburn --help'` — tools present in image
3. `dev/compile leds_on` — produces `designs/leds_on/leds_on.bin`
4. `source .venv/bin/activate && which iCEburn` — resolves to `.venv/bin/`
5. `dev/flash leds_on` — board plugged in; all 4 green LEDs (LD2–LD5) light up
6. `dev/compile blink` + `dev/flash blink` — LEDs count

## Troubleshooting

- **`iCEburn: command not found`** — `source .venv/bin/activate` first
- **`iceprog` does nothing** — wrong tool for this board; use `iCEburn`
- **USB errors in Docker on Mac** — expected; flash from host `.venv`
- **`No backend available`** — `brew install libusb`; ensure venv is active
- **Power LED on, user LEDs off** — LD1 is not programmable; try `leds_on` first
- **Root-owned artifacts in `designs/`** — `dev/compile` already passes `--user "$(id -u):$(id -g)"` to Docker

## What is intentionally excluded

- No wrapper shell scripts
- `iceprog` / iCEstick pinout — wrong board
- Container USB programming on macOS — not possible with Docker Desktop
- Proprietary Lattice iCEcube2 — out of scope

## Key files

- [`../Dockerfile`](../Dockerfile) — synthesis + iCEburn in image
- [`../docker-compose.yml`](../docker-compose.yml) — mounts `./designs`, USB for Linux
- [`../requirements-programming.txt`](../requirements-programming.txt) — shared pip deps for image and host `.venv`
- [`../README.md`](../README.md) — quick reference
