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

Build FPGA bitstreams for the **[Nandland Go Board](https://nandland.com/the-go-board/)** (iCE40HX1K VQ100) using open-source tools, with a Docker/host split on macOS.

Full workflow: [`docs/go-board-macos-workflow.md`](docs/go-board-macos-workflow.md)

## Board (critical)

Target: **Nandland Go Board** — iCE40HX1K, VQ100, FTDI USB.

| | Go Board |
|---|---|
| User LEDs | `LED1`–`LED4`, pins 56/57/59/60 |
| Switches | `SWITCH1`–`SWITCH4`, pins 53/51/54/52 |
| Clock | **25 MHz**, pin 15 (`CLK`) |
| USB programmer | FTDI → **`iceprog`** (VID `0x0403`, PID `0x6010`) |

Pin constraints: [`go-board.pcf`](go-board.pcf) at repo root.

If `iceprog` fails, verify the Go Board is plugged in and `which iceprog` resolves. Do not add USB-scan scripts — ask the user to confirm the board model.

## Architecture

| Step | Where | Tool |
|------|-------|------|
| Synthesis + P&R + bitstream | Docker | yosys, nextpnr-ice40, icepack |
| USB programming (macOS) | Host | `iceprog` |
| USB programming (Linux) | Docker container | `iceprog` via `make prog` |

Docker Desktop on macOS **cannot** pass USB into containers. Flash from the host with `dev/flash` on Mac.

## Approved commands (use these, not wrappers)

Build image:

```bash
docker compose build
```

Build a design:

```bash
dev/compile leds_on
dev/compile blink
dev/compile switches
```

Flash on macOS (board plugged in):

```bash
dev/flash leds_on
```

Uses host `iceprog` — no venv required.

Flash on Linux (from container):

```bash
docker compose run --rm ice40 make DESIGN=leds_on TOP=leds_on prog
```

Host programmer setup (one-time):

```bash
brew install icestorm
which iceprog
```

## What to change vs. leave alone

**OK to add or edit:**

- Verilog under `designs/<name>/` (one or more `.v` files; `dev/compile` discovers the top module)
- Shared [`designs/Makefile`](designs/Makefile) (parameterized by `DESIGN` and `TOP` — do not add per-design Makefiles)
- [`go-board.pcf`](go-board.pcf) (only with user approval — affects all designs)
- `Dockerfile`, `docker-compose.yml`
- Documentation in `docs/` or `README.md`

**Do not add without explicit request:**

- Shell or Python scripts of any kind
- Lattice iCEcube2 / proprietary toolchain integration
- Container USB workarounds on macOS

## Design conventions

Each design lives in `designs/<name>/` with at least one `.v` file. No per-design Makefile.

- `dev/compile <name>` finds the top module from the `.v` filename (single file, or `<name>.v` when several exist)
- Shared [`designs/Makefile`](designs/Makefile) runs `yosys` → `nextpnr-ice40 --hx1k --package vq100` → `icepack` using [`go-board.pcf`](../go-board.pcf)
- The `module` name in the `.v` file must match the filename used as `TOP`
- Port names must match [`go-board.pcf`](go-board.pcf) (`LED1`–`LED4`, `SWITCH1`–`SWITCH4`, `CLK`, etc.)

Build artifacts (`*.json`, `*.asc`, `*.bin`) are gitignored. Failed logs go to `logs/<design>/` (gitignored).

## Key files

| File | Role |
|------|------|
| [`Dockerfile`](Dockerfile) | Ubuntu 24.04 synthesis toolchain (yosys, nextpnr, icepack, iceprog) |
| [`docker-compose.yml`](docker-compose.yml) | Mounts repo root, USB passthrough for Linux |
| [`go-board.pcf`](go-board.pcf) | Go Board pin constraints |
| [`designs/Makefile`](designs/Makefile) | Shared build rules (`DESIGN`, `TOP`) |
| [`docs/go-board-macos-workflow.md`](docs/go-board-macos-workflow.md) | Detailed workflow and verification checklist |

## Scope discipline

- Minimize diffs; match existing Makefile and doc style.
- Do not commit `.venv/` or build artifacts.
- Do not commit unless the user asks.
- When debugging hardware issues, explain and suggest manual checks — do not generate exploratory scripts.
