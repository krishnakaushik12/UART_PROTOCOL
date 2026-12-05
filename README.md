# UART Transmitter and Receiver in Verilog (Basys 3)

A fully synchronous UART (Universal Asynchronous Receiver/Transmitter) written in Verilog, with a self-checking testbench and a ready-to-run top level for the Digilent **Basys 3** (Xilinx Artix-7) FPGA board.

- **Frame format:** 8 data bits, no parity, 1 stop bit (8N1), LSB first
- **Default baud rate:** 115200 (configurable)
- **Default clock:** 100 MHz (Basys 3 on-board oscillator)
- **Receiver:** 16x oversampling with mid-bit sampling, input synchronizer, and framing-error detection

**Authors:**
- Krishna Kaushik D (25EC01016)
- G V N Huday Chowdary (25EC01006)

**Course:** Digital Electronics Circuit

---

## Features

- Parameterized baud generator (`CLK_FREQ`, `BAUD`)
- FSM-based transmitter with a `busy` flag
- FSM-based receiver with a two-flop synchronizer to avoid metastability on the asynchronous `rx` input
- Start-bit validation at mid-bit (rejects glitches on the line)
- Framing-error flag when the stop bit is not high
- Self-checking testbench using internal loopback, with fixed and random test bytes
- Board-level wrapper with a button debouncer, switches for input data, and LEDs for output

## Repository Structure

| File | Description |
|---|---|
| `baud_gen.v` | Generates a tick at 16x the baud rate |
| `uart_tx.v` | UART transmitter (FSM) |
| `uart_rx.v` | UART receiver (FSM with 16x oversampling) |
| `uart_top.v` | Top-level UART core that connects the baud generator, TX and RX |
| `uart_tb.v` | Self-checking loopback testbench |
| `basys3_top.v` | Board wrapper: debounced button, switches, LEDs, USB-UART pins |
| `basys3_uart.xdc` | Basys 3 pin and timing constraints |

## Architecture

```
                         uart_top
        +--------------------------------------------+
        |                                            |
 clk -->|--> baud_gen --- tick (16x baud) ---+       |
reset ->|                                    |       |
        |                              +-----+-----+ |
 start->|----------------------------> | uart_tx   |-|--> tx
 data_in|----------------------------> |           |-|--> busy
        |                              +-----------+ |
        |                              +-----------+ |
   rx ->|----------------------------> | uart_rx   |-|--> data_out[7:0]
        |                  tick ------> |           |-|--> done
        |                              +-----------+-|--> framing_error
        +--------------------------------------------+
```

The baud generator produces a one-clock-cycle `tick` pulse at 16 times the baud rate. Both the transmitter and the receiver count 16 ticks per bit, so one frame (start + 8 data + stop = 10 bits) takes 160 ticks.

## Module Descriptions

### `baud_gen`

| Parameter | Default | Meaning |
|---|---|---|
| `CLK_FREQ` | 100000000 | Input clock frequency in Hz |
| `BAUD` | 115200 | Target baud rate |

The divider is `CLK_FREQ / (BAUD * 16)`, which is 54 for the defaults (integer division). The actual baud rate is therefore about 115,741, an error of roughly 0.47%, which is well within the tolerance of standard UARTs.

### `uart_tx`

| Port | Dir | Description |
|---|---|---|
| `clk` | in | System clock |
| `reset` | in | Synchronous, active-high reset |
| `tick` | in | 16x baud tick from `baud_gen` |
| `start` | in | Pulse high for one clock while idle to begin sending `data_in` |
| `data_in[7:0]` | in | Byte to transmit (latched when `start` is accepted) |
| `tx` | out | Serial output (idles high) |
| `busy` | out | High while a frame is being sent |

States: `IDLE` -> `START` -> `DATA` (8 bits, LSB first) -> `STOP` -> `IDLE`. Each bit lasts 16 ticks.

### `uart_rx`

| Port | Dir | Description |
|---|---|---|
| `clk` | in | System clock |
| `reset` | in | Synchronous, active-high reset |
| `tick` | in | 16x baud tick from `baud_gen` |
| `rx` | in | Serial input (asynchronous) |
| `data_out[7:0]` | out | Last received byte |
| `done` | out | One-clock pulse when a byte has been received |
| `framing_error` | out | Set when the stop bit sampled low (updated at each `done`) |

States: `IDLE` -> `START` -> `DATA` -> `STOP` -> `IDLE`.

1. `rx` passes through a two-flop synchronizer.
2. On a falling edge, the receiver waits 8 ticks (half a bit) and re-checks that the line is still low. If not, it was a glitch and the receiver returns to `IDLE`.
3. After that, each data bit is sampled every 16 ticks, so sampling happens near the centre of each bit.
4. At the stop bit, `data_out` is updated, `done` pulses, and `framing_error` is set if the stop bit was not high.

### `uart_top`

Instantiates `baud_gen`, `uart_tx` and `uart_rx` with shared `tick`, `clk` and `reset`. The `CLK_FREQ` and `BAUD` parameters are passed down to the baud generator.

### `basys3_top`

Board wrapper around `uart_top`:

- `btnU` is synchronized and debounced (about 10 ms), then converted into a single-cycle `start` pulse
- `btnC` is the reset
- `sw[7:0]` is the byte to transmit
- `sw[15]` selects the receiver input (see below)
- `RsTx` is the USB-UART transmit line to the PC
- LEDs show the received byte and status flags

## Simulation

The testbench (`uart_tb.v`) connects `tx` directly to `rx` (loopback) and checks that every transmitted byte is received intact with no framing error.

It tests:

- Fixed patterns: `0x55`, `0xAA`, `0x00`, `0xFF`, `0x3C`
- Five random bytes using `$random`

For each byte it prints `PASS` or `FAIL`, then prints `ALL TESTS PASSED` (or the number of failures) at the end. A 5 ms timeout stops the simulation if something hangs, and a waveform is written to `uart.vcd`.

### Icarus Verilog + GTKWave

```bash
iverilog -o uart_sim uart_tb.v uart_top.v baud_gen.v uart_tx.v uart_rx.v
vvp uart_sim
gtkwave uart.vcd
```

### Vivado

1. Create a new RTL project and add `baud_gen.v`, `uart_tx.v`, `uart_rx.v`, `uart_top.v` as design sources.
2. Add `uart_tb.v` as a simulation source and set `uart_tb` as the simulation top.
3. Run **Simulation > Run Behavioral Simulation** and check the Tcl console for `ALL TESTS PASSED`.

## Pin Mapping

Defined in `basys3_uart.xdc` (all LVCMOS33).

| Signal | Pin | Board resource |
|---|---|---|
| `clk` | W5 | 100 MHz oscillator |
| `btnC` | U18 | Centre button (reset) |
| `btnU` | T18 | Up button (send) |
| `sw[15:0]` | V17, V16, W16, W17, W15, V15, W14, W13, V2, T3, T2, R3, W2, U1, T1, R2 | Slide switches SW0 to SW15 |
| `led[15:0]` | U16, E19, U19, V19, W18, U15, U14, V14, V13, V3, W3, U3, P3, N3, P1, L1 | LEDs LD0 to LD15 |
| `RsRx` | B18 | USB-UART RX (PC to FPGA) |
| `RsTx` | A18 | USB-UART TX (FPGA to PC) |


## Design Notes and Limitations

- Fixed 8N1 format; parity and other data widths are not supported.
- No FIFO or buffering: if a new frame arrives, `data_out` is overwritten. `done` pulses for one clock cycle, so downstream logic must capture the data in that cycle (or read `data_out` before the next frame completes).
- The baud divider uses integer division, so the baud rate is slightly off the ideal value for some `CLK_FREQ`/`BAUD` combinations. Check the error before changing parameters.
- The transmitter ignores `start` while `busy` is high.
- `framing_error` is updated at the end of every received frame, so it reflects the most recent frame only.
- Reset is synchronous and active-high on all modules.

## Tools Used

- Verilog HDL
- Xilinx Vivado (synthesis, implementation, simulation)
- Icarus Verilog and GTKWave (optional simulation and waveform viewing)
- Digilent Basys 3 board (Artix-7 XC7A35T)
