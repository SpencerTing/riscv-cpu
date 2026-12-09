# RISC-V CPU from Scratch

A single-cycle **RV32I** processor written in Verilog from scratch, verified with self-checking testbenches in Icarus Verilog.

The goal of this project is to understand processor design end to end: from the instruction set, through RTL design and verification, to (planned) synthesis and timing analysis on an open-source process.

## Status

- ✅ Single-cycle CPU complete — runs loops, branches, loads/stores and function-call jumps
- ✅ 31 of 40 RV32I instructions supported
- ✅ Memory-mapped I/O — the CPU prints to the console and ends its own simulation
- ⬜ Synthesis + static timing analysis (Yosys / OpenROAD, SKY130)
- ⬜ 5-stage pipeline with forwarding and hazard handling
- ⬜ Running compiled C programs and the official riscv-tests

## Architecture

```text
                                  +------------------------- write-back: rd_data ------------------------------+
            +----------+          |                                                                            |
            | decoder  |          |                                                                            |
            +----------+          |                                                                            |
                 ^                v                                                                            |
                 |          +----------+  rs1   +-----------+ a     +-------+                                  |
                 |          |          |------->| alu_src_a |------>|       |                                  |
                 |          |          |        +-----------+       |       |                   +------------+ |
+------+    +----------+    |          |                            |       |  alu_result       | result_src | |
|  PC  |--->|   imem   |--->| reg file |                            |  ALU  |------------------>|    mux     |-+
+------+    +----------+    |          |                            |       |                   |            |
   ^              |         |          |  rs2   +-----------+ b     |       |                   +------------+
   |              |         |          |------->| alu_src_b |------>|       |                       ^    ^
   |              |         +----------+        +-----------+       +-------+                       |    |
   |              |                                   ^                 |                           |    |
   |              |                                   |                 | addr                      |    |
   |              |                                   |                 v                           |    |
   |              |         +----------+    imm       |           +--------------------+ mem_data   |    |
   |              +-------->|  immgen  |--------------+           |        dmem        |------------+    |
   |                        +----------+                          +--------------------+                 |
   |                                                                                            +------------+
   |                                                                                            |   PC + 4   |
   |                                                                                            +------------+
   |                                                                                                   |
   +-------------------------- pc_next = PC+4  (PC+imm on taken branch / jal, ALU result on jalr) -----+
```

The decoder reads the instruction's opcode, funct3 and funct7 and drives every mux (`alu_src_a`, `alu_src_b`, `result_src`), the ALU operation and the register/memory write enables. `alu_src_a` can also select the PC (for `auipc`) or zero (for `lui`); `dmem` stores `rs2_data` on `sw`. Every instruction uses this same datapath — only the decoder's control signals change.

| Module | File | Description |
|---|---|---|
| ALU | `rtl/alu.v` | 10 operations: ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| Register file | `rtl/regfile.v` | 32 × 32-bit, 2 combinational read ports, 1 clocked write port, x0 hardwired to 0 |
| Immediate generator | `rtl/immgen.v` | Rebuilds sign-extended 32-bit immediates for I/S/SB/U/UJ formats |
| Control decoder | `rtl/decoder.v` | Decodes opcode/funct3/funct7 into all datapath control signals |
| Core | `rtl/core.v` | PC, next-PC logic, branch condition, datapath muxes; talks to memory through an instruction port and a data bus |
| Instruction memory | `rtl/imem.v` | 4 KB, read-only, loaded from a hex file with `$readmemh` |
| Data memory | `rtl/dmem.v` | 4 KB, byte-addressed, word-aligned, combinational read / clocked write |
| Console | `rtl/console.v` | Simulation-only I/O device: prints characters and ends the simulation |
| Top level | `rtl/cpu.v` | Connects the core to the memories and console, with the bus address decode |

The core contains all of the processor's logic and no memory, so it can be synthesized on its own; memories and devices sit outside it, as SRAM blocks and peripherals would on a real chip.

### Memory map

| Address | Device | Access |
|---|---|---|
| `0x0000_0000` – `0x0000_0FFF` | Data memory (4 KB) | load / store |
| `0x1000_0000` | Console | store a byte → printed as a character |
| `0x1000_0004` | Simulation exit | any store ends the simulation |

The top level decodes `bus_addr[31:28]`: `0x1` selects the I/O devices, anything else selects data memory. Writes to I/O addresses are blocked from reaching data memory, which only decodes address bits `[11:2]` and would otherwise alias them onto its first words.

## Supported instructions

| Class | Instructions |
|---|---|
| R-type | `add sub sll slt sltu xor srl sra or and` |
| I-type ALU | `addi slti sltiu xori ori andi slli srli srai` |
| Load / store | `lw sw` |
| Branch | `beq bne blt bge bltu bgeu` |
| Jump | `jal jalr` |
| Upper immediate | `lui auipc` |

Not yet supported: byte/halfword loads and stores (`lb lh lbu lhu sb sh`) and system instructions (`fence ecall ebreak`).

## Design notes

**ALU operation encoding.** `alu_op` is defined as `{instr[30], funct3}`, so for R-type instructions the decoder wires instruction bits straight to the ALU with no lookup logic:

| alu_op | Operation | | alu_op | Operation |
|---|---|---|---|---|
| `0000` | ADD | | `0101` | SRL |
| `1000` | SUB | | `1101` | SRA |
| `0001` | SLL | | `0110` | OR |
| `0010` | SLT | | `0111` | AND |
| `0011` | SLTU | | `0100` | XOR |

For I-type instructions, bit 30 belongs to the immediate, so it is only used when `funct3 = 101` (`srli` / `srai`) and forced to 0 otherwise — otherwise `addi x1, x0, -1` would decode as SUB.

**Branch condition in one line.** Branches reuse the ALU (SUB for `beq/bne`, SLT for `blt/bge`, SLTU for `bltu/bgeu`). Within each pair, the condition is simply inverted, which reduces the whole branch decision to:

```verilog
branch_taken = alu_zero ^ (funct3[2] ^ funct3[0]);
```

**Separate branch-target adder.** The ALU is busy comparing during a branch, so `PC + imm` has its own adder.

**Writes blocked during reset.** Register and memory write enables are gated with `~reset`, so the instruction at address 0 can't modify state before the program starts.

**Known limitations.** Memory accesses must be word-aligned (address a multiple of 4). Only address bits `[11:0]` are decoded, so addresses above 4 KB alias onto lower ones.

## Running the tests

Requires [Icarus Verilog](https://github.com/steveicarus/iverilog) (`brew install icarus-verilog` on macOS). Run from the repository root.

```bash
./run_tests.sh
```

```
PASS  alu
PASS  regfile
PASS  immgen
PASS  decoder
PASS  mem
PASS  cpu
PASS  hello

ALL TESTBENCHES PASSED
```

The script compiles and runs every testbench: unit tests for each module, then two system tests where the full CPU runs a program. To run a single test by hand:

```bash
iverilog -o alu.vvp rtl/alu.v tb/alu_tb.v && vvp alu.vvp      # one module
iverilog -o cpu.vvp rtl/*.v tb/cpu_tb.v && vvp cpu.vvp        # full CPU
```

Every testbench is self-checking and prints `ALL TESTS PASSED` or a list of failures.

The CPU test runs `tb/prog_c.hex`, which sums 5 + 4 + 3 + 2 + 1 in a loop, then tests `jal` and `jalr` by jumping over instructions that must never execute:

```
pc=00000008 instr=002080b3 x1=00000000 x2=00000005    ← loop start
pc=0000000c instr=fff10113 x1=00000005 x2=00000005
pc=00000010 instr=fe011ce3 x1=00000005 x2=00000004    ← bne back to 0x08
...
pc=00000010 instr=fe011ce3 x1=0000000f x2=00000000    ← loop exits, sum = 15
pc=00000014 instr=008001ef                            ← jal  → 0x1C
pc=0000001c instr=024002e7                            ← jalr → 0x24
pc=00000028 instr=0000006f                            ← halt
ALL TESTS PASSED
```

The hello test (`tb/prog_hello.hex`) exercises memory-mapped I/O: it stores `'H'`, `'i'` and `'\n'` to the console address, then stores to the exit address, so the program prints `Hi` and ends the simulation itself.

## Repository layout

```
rtl/           design files (all synthesizable except console.v, a simulation model)
tb/            testbenches and test programs (.hex)
run_tests.sh   regression script: runs every testbench
```
