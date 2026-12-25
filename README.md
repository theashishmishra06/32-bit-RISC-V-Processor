
# 32-Bit RISC-V Processor

A 32-bit RISC-V processor implemented using Verilog HDL and verified through simulation using Icarus Verilog.

## Project Overview

This project implements a basic 32-bit RISC-V processor supporting a subset of the RV32I instruction set architecture.

The processor includes:
- Program Counter (PC)
- 32 general-purpose registers
- Instruction Memory
- Data Memory
- Instruction Decode and Execution
- Arithmetic Logic Unit (ALU)
- Branch and Jump Control
- Load and Store Operations
- Halt and Illegal Instruction Detection

## Supported Instructions

### R-Type
- ADD, SUB
- SLL, SRL, SRA
- SLT, SLTU
- XOR, OR, AND

### I-Type
- ADDI, SLTI, SLTIU
- XORI, ORI, ANDI
- SLLI, SRLI, SRAI

### Load Instructions
- LB, LH, LW
- LBU, LHU

### Store Instructions
- SB, SH, SW

### Branch Instructions
- BEQ, BNE
- BLT, BGE
- BLTU, BGEU

### Jump Instructions
- JAL
- JALR

### Upper Immediate Instructions
- LUI
- AUIPC

### Other
- FENCE
- FENCE.I
- ECALL
- EBREAK

## Project Structure

| File | Description |
|---|---|
| riscv.v | Main processor implementation |
| riscv_tb.v | Basic processor testbench |
| riscv_tb_backup.v | Backup testbench |
| riscv_extended_tb.v | Extended R-type tests |
| riscv_itype_tb.v | I-type tests |
| riscv_load_tb.v | Load instruction tests |
| riscv_store_tb.v | Store instruction tests |
| riscv_branch_tb.v | Branch instruction tests |
| riscv_jump_tb.v | JAL and JALR tests |
| riscv_upper_tb.v | LUI and AUIPC tests |
| riscv_illegal_tb.v | Illegal instruction tests |
| riscv_x0_tb.v | x0 register tests |
| riscv_reset_tb.v | Reset behavior tests |

## Tools Used

- Verilog HDL
- Icarus Verilog
- GTKWave (optional waveform viewer)
- Visual Studio Code

## How to Run

Compile the main testbench:

```bash
iverilog -g2012 -Wall -o riscv_sim riscv.v riscv_tb.v
```

Run the simulation:

```bash
vvp riscv_sim
```

Run other testbenches by replacing `riscv_tb` with the required testbench filename.

## Verification

The project includes 11 testbenches covering:

- Basic processor operations
- R-Type and I-Type instructions
- Load and Store operations
- Branch and Jump instructions
- LUI and AUIPC
- Illegal instruction detection
- x0 register behavior
- Reset behavior

Final regression testing completed with:

**11 testbenches, 0 failed testbenches.**

## Architecture
See [architecture.md](architecture.md) for the processor architecture and block diagram.

## Results

The 32-bit RISC-V processor was verified using 11 Verilog testbenches.

### Test Results

| Testbench | Status |
|---|---|
| Basic Instruction Test | PASS |
| R-Type Instruction Test | PASS |
| I-Type Instruction Test | PASS |
| Load Instruction Test | PASS |
| Store Instruction Test | PASS |
| Branch Instruction Test | PASS |
| Jump Instruction Test | PASS |
| Upper Immediate Test | PASS |
| Illegal Instruction Test | PASS |
| Register x0 Test | PASS |
| Reset Test | PASS |

### Final Regression Summary

- Total Testbenches: 11
- Passed Testbenches: 11
- Failed Testbenches: 0
- Overall Status: PASS

All 11 testbenches passed during the final regression simulation.

### Simulation Tools
- Verilog HDL
- Icarus Verilog
- GTKWave (for waveform analysis, if used)

## Simulation Waveform

The following GTKWave waveform shows the execution
of instructions and changes in processor signals.

![RISC-V Simulation Waveform](screenshots/waveform_basic.png)
## Author

Ashish Mishra

## Note

This is an educational processor implementation and supports a subset of RV32I functionality. It is not claimed to be a fully compliant RISC-V implementation.
