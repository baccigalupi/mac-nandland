# Nandland Go Board macOS Workflow

Build FPGA bitstreams in Docker and flash the **Nandland Go Board** from the macOS host using **`iceprog`**.

## Board

Target: **[Nandland Go Board](https://nandland.com/the-go-board/)** — iCE40HX1K, VQ100, 25 MHz clock, FTDI USB.

Pin constraints: [`../go-board.pcf`](../go-board.pcf) — based on [Nandland's official PCF](https://github.com/nandland/getting-started-with-fpgas/blob/main/Go_Board_Pin_Constraints.pcf).

```mermaid
flowchart LR
  subgraph docker [Docker container]
    Yosys[Yosys]
    Nextpnr[nextpnr-ice40 vq100]
    Icepack[icepack]
  end
  subgraph macHost [macOS host]
    Iceprog[iceprog]
    USB[Go Board USB FTDI]
  end
  Verilog[designs/*.v] --> docker
  docker --> Bin[designs/*.bin]
  Bin --> Iceprog --> USB
```

## Architecture split (macOS)

| Step | Where | Tool |
|------|-------|------|
| Synthesis + P&R + bitstream | Docker | yosys, nextpnr-ice40, icepack |
| USB programming | macOS host | iceprog |

**Constraint:** Docker Desktop on macOS cannot forward USB to containers. Use `dev/flash` on the host. On Linux, `make prog` inside the container works with USB passthrough.

## One-time setup

### 1. Docker image (synthesis toolchain)

```bash
cd ice-bot
docker compose build
```

Image contents ([`../Dockerfile`](../Dockerfile)): Ubuntu 24.04 apt packages — `yosys`, `nextpnr-ice40`, `fpga-icestorm`, chip databases.

### 2. Host programmer

```bash
brew install icestorm
which iceprog
```

No Python venv required for the Go Board.

## Day-to-day workflow

### Build bitstream (Docker)

```bash
dev/compile leds_on   # all 4 LEDs on
dev/compile blink     # binary counter ~1s/step
dev/compile switches  # buttons → LEDs
```

Add a design: create `designs/<name>/` with a `.v` file — no Makefile needed.

### Flash board (host — board plugged in)

```bash
dev/flash leds_on
```

Then test `blink` and `switches`.

### Optional: interactive container shell

```bash
docker compose run --rm ice40 bash
```

## Example designs

| Design | Purpose |
|--------|---------|
| [`../designs/leds_on/`](../designs/leds_on/) | All 4 LEDs high — verifies pinout + programming |
| [`../designs/blink/`](../designs/blink/) | 4-bit counter on LED1–LED4 |
| [`../designs/switches/`](../designs/switches/) | SWITCH1–4 drive LED1–4 |

All designs use [`../go-board.pcf`](../go-board.pcf) and `--hx1k --package vq100`.

## Verification checklist

1. `docker compose build` — exit 0
2. `docker compose run --rm ice40 bash -lc 'yosys -V && nextpnr-ice40 --version && iceprog --help'` — tools present
3. `dev/compile leds_on` — produces `designs/leds_on/leds_on.bin`
4. `which iceprog` — resolves on host
5. `dev/flash leds_on` — all 4 LEDs light up
6. `dev/compile blink` + `dev/flash blink` — LEDs count

## Troubleshooting

- **`iceprog: command not found`** — `brew install icestorm`
- **USB errors in Docker on Mac** — expected; use `dev/flash` on the host
- **LEDs off after flash** — rebuild with `dev/compile` (old bitstream may have wrong pinout)
- **Compile failed at step 2** — check Verilog port names match `go-board.pcf`; see `logs/<design>/`
- **Flash failed** — see `logs/<design>/*-flash-error.log`

## Key files

- [`../go-board.pcf`](../go-board.pcf) — pin constraints
- [`../Dockerfile`](../Dockerfile) — synthesis toolchain
- [`../docker-compose.yml`](../docker-compose.yml) — mounts repo, USB for Linux
- [`../README.md`](../README.md) — quick reference
