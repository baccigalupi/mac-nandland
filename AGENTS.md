# Agent instructions — ice-bot

Guidance for AI agents working in this repository.

## Hard rule: no random scripts

**Do not add shell scripts, Python helper scripts, Makefile wrappers, or other one-off automation files unless the user explicitly asks for them.**

Approved host tooling lives under [`dev/`](dev/) only:

- [`dev/compile`](dev/compile) — build a design bitstream via Docker
- [`dev/flash`](dev/flash) — flash a built design on the host

Do not add other scripts elsewhere.

This includes:

- `scripts/` directories
- `flash.sh`, `build.sh`, `setup.sh`, or similar convenience wrappers at repo root
- Diagnostic or USB-probing scripts
- “Helper” Python modules outside the existing toolchain

**Random scripts will not be approved.**

## Project purpose

Build FPGA bitstreams for the **Lattice iCEblink40-HX1K Evaluation Kit** (document **EB73**) using open-source tools, with a Docker/host split on macOS.

Full workflow: [`docs/iceblink40-hx1k-macos-workflow.md`](docs/iceblink40-hx1k-macos-workflow.md)

## Board (critical)

Target: **iCEblink40-HX1K** — **not** the iCEstick.

| | iCEblink40-HX1K | iCEstick (wrong) |
|---|---|---|
| FPGA | iCE40HX1K, **VQ100** | iCE40HX1K, TQ144 |
| User LEDs | 4 (LD2–LD5), pins 59/56/53/51 | 5, pins 95–99 |
| Clock | **3.33 MHz**, pin 13 | 12 MHz, pin 21 |
| USB programmer | On-board MCU → **iCEburn** (VID `0x1443`, PID `0x0007`) | FTDI → `iceprog` |

Pin constraints: [`designs/iceblink40-hx1k.pcf`](designs/iceblink40-hx1k.pcf)

If `iCEburn` reports `Device not found`, verify the board is an iCEblink40 (not an FTDI iCEstick) and is plugged in. Do not add USB-scan scripts — tell the user to check `system_profiler SPUSBDataType` or ask them to confirm the board model.

## Architecture

| Step | Where | Tool |
|------|-------|------|
| Synthesis + P&R + bitstream | Docker | yosys, nextpnr-ice40, icepack |
| USB programming (macOS) | Host `.venv` | iCEburn + pyusb + libusb |
| USB programming (Linux) | Docker container | iCEburn via `make prog` |

Docker Desktop on macOS **cannot** pass USB into containers. Flash from the host `.venv` on Mac.

## Approved commands (use these, not wrappers)

Build image:

```bash
docker compose build
```

Build a design:

```bash
dev/compile leds_on
dev/compile blink
```

Flash on macOS (board plugged in):

```bash
dev/flash leds_on
dev/flash blink
```

Uses `.venv/bin/iCEburn` — no manual venv activation needed.

Flash on Linux (from container):

```bash
docker compose run --rm ice40 make DESIGN=leds_on TOP=leds_on prog
```

Host programmer setup (one-time):

```bash
brew install libusb
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-programming.txt
```

## What to change vs. leave alone

**OK to add or edit:**

- Verilog under `designs/<name>/` (one or more `.v` files; `dev/compile` discovers the top module)
- Shared [`designs/Makefile`](designs/Makefile) (parameterized by `DESIGN` and `TOP` — do not add per-design Makefiles)
- Shared `designs/iceblink40-hx1k.pcf` (only with user approval — affects all designs)
- `Dockerfile`, `docker-compose.yml`, `requirements-programming.txt`
- Documentation in `docs/` or `README.md`

**Do not add without explicit request:**

- Shell or Python scripts of any kind
- iCEstick pin constraints or `iceprog` workflow
- Lattice iCEcube2 / proprietary toolchain integration
- Container USB workarounds on macOS

## Design conventions

Each design lives in `designs/<name>/` with at least one `.v` file. No per-design Makefile.

- `dev/compile <name>` finds the top module from the `.v` filename (single file, or `<name>.v` when several exist)
- Shared [`designs/Makefile`](designs/Makefile) runs `yosys` → `nextpnr-ice40 --hx1k --package vq100` → `icepack` using [`designs/iceblink40-hx1k.pcf`](designs/iceblink40-hx1k.pcf)
- The `module` name in the `.v` file must match the filename used as `TOP`

Build artifacts (`*.json`, `*.asc`, `*.bin`) are gitignored. Failed compile logs go to `logs/<design>/` (gitignored).

## Key files

| File | Role |
|------|------|
| [`Dockerfile`](Dockerfile) | Ubuntu 24.04 synthesis toolchain + `/opt/venv` with iCEburn |
| [`docker-compose.yml`](docker-compose.yml) | Mounts `./designs`, USB passthrough for Linux |
| [`requirements-programming.txt`](requirements-programming.txt) | pyusb + iCEburn (image and host `.venv`) |
| [`designs/Makefile`](designs/Makefile) | Shared build rules (`DESIGN`, `TOP`) |
| [`designs/iceblink40-hx1k.pcf`](designs/iceblink40-hx1k.pcf) | Board pin constraints |
| [`docs/iceblink40-hx1k-macos-workflow.md`](docs/iceblink40-hx1k-macos-workflow.md) | Detailed workflow and verification checklist |

## Scope discipline

- Minimize diffs; match existing Makefile and doc style.
- Do not commit `.venv/` or build artifacts.
- Do not commit unless the user asks.
- When debugging hardware issues, explain and suggest manual checks — do not generate exploratory scripts.
