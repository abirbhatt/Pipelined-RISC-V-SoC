# Pipelined RISC-V SoC

This project is an SoC that contains a 5-stage pipelined RISC-V CPU, AXI4-Lite memory, and a UART peripheral. Everything is implemented in Verlog. I decided to make this project to prepare for my summer internship at Arm's SoC Engineering Group. 

```
┌──────────────────────────────────────────────────────────┐
│                        soc_top                           │
│                                                          │
│  ┌─────────────────────────────────────────────────┐     │
│  │                    cpu_top                      │     │
│  │                                                 │     │
│  │  IF → ID → EX → MEM → WB                        │     │
│  │   ↑              │                              │     │
│  │   └── branch ────┘  hazard_unit                 │     │
│  └────────────────────────┬────────────────────────┘     │
│                           │ AXI4-Lite                    │
│                  ┌────────▼────────┐                     │
│                  │ axi_interconnect│                     │
│                  └──────┬──────┬──┘                      │
│                         │      │                         │
│                  ┌──────▼─┐  ┌─▼───────┐                 │
│                  │bram_axi│  │uart_axi │──► uart_tx      │
│                  │  4 KB  │  │ 115200  │                 │
│                  └────────┘  └─────────┘                 │
└──────────────────────────────────────────────────────────┘
```

## SoC Components

**CPU pipeline**
- 5-stage pipeline: IF / ID / EX / MEM / WB
- Full RV32I ISA: all integer instructions including shifts, comparisons, and upper-immediate ops (LUI, AUIPC)
- Handles data hazards via full forwarding (EX→EX and MEM→EX paths)
- Handles load-use hazards with by stalling the pipeline for one cycle
- Flushes the pipeline on taken branches

**Memory subsystem**
- AXI4-Lite master in the MEM stage (pipeline stalls automatically while a transaction is in flight)
- 4 KB block RAM (bram_axi) with one-cycle read latency
- Single-master two-slave AXI interconnect with address-based routing

**UART peripheral**
- AXI4-Lite slave with TX data register (0x00) and status register (0x04)
- Configurable baud rate via parameter; default 115200 at 50 MHz
- 8N1 framing with baud-rate generator and 10-bit shift register

## How to Simulate

You need [Icarus Verilog](https://github.com/steveicarus/iverilog) installed. Run these from the project root.

**CPU pipeline test** — checks that forwarding and hazard detection work correctly across 3 programs:

```bash
iverilog -o cpu_test tb/tb_cpu.v rtl/core/*.v rtl/memory/bram_axi.v
vvp cpu_test
```

```
=== Program 1: Basic ALU ===
  PASS: x1 = 0x0000000a (addi x1=10)
  PASS: x2 = 0x00000005 (addi x2=5)
  PASS: x3 = 0x0000000f (add  x3=15)
  PASS: x4 = 0x00000005 (sub  x4=5)
  PASS: x5 = 0x00000000 (and  x5=0)
  PASS: x6 = 0x0000000f (or   x6=15)

=== Program 2: Forwarding ===
  PASS: x1 = 0x00000007 (x1 = 7)
  PASS: x2 = 0x0000000a (x2 = 10)
  PASS: x3 = 0x00000011 (x3 = 17)

=== Program 3: Load-Use Hazard ===
  PASS: x3 = 0x0000002a (x3 = 42 (load))
  PASS: x4 = 0x0000002b (x4 = 43 (stall))
```

**Full SoC test** — loads `hello.hex` into instruction memory and runs the whole system:

```bash
iverilog -o soc_test tb/tb_soc.v rtl/core/*.v rtl/memory/*.v \
         rtl/bus/*.v rtl/peripheral/*.v rtl/soc_top.v
vvp soc_test
```

```
Hello, World!
=== SoC simulation complete ===
```

Both tests also dump a `.vcd` waveform file you can open in GTKWave.

## Files

```
rtl/
  core/         if_stage, id_stage, ex_stage, mem_stage, wb_stage
                alu, regfile, hazard_unit, cpu_top
  memory/       bram_axi
  bus/          axi_interconnect
  peripheral/   uart_axi
  soc_top.v
tb/
  tb_cpu.v      pipeline tests (11 checks across 3 programs)
  tb_soc.v      full SoC integration test
programs/
  hello.hex     hand-assembled RV32I machine code
```

## Address Map

| Range | Device |
|---|---|
| `0x0000_0000 – 0x0000_0FFF` | BRAM (4 KB) |
| `0x1000_0000 – 0x1FFF_FFFF` | UART (`+0x00` TX data, `+0x04` status) |

## Tools Used

- Icarus Verilog (simulation)
- GTKWave (waveform viewer)
- Verilog-2001
