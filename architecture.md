# RISC-V 32-bit Processor Architecture

## 1. Overview
This project implements a 32-bit RISC-V processor using Verilog HDL. It supports a subset of the RV32I instruction set.

## 2. Main Components

- **Program Counter (PC):** Stores the address of the current instruction.
- **Instruction Memory:** Stores instructions for execution.
- **Register File:** Contains 32 general-purpose 32-bit registers.
- **Data Memory:** Stores data for load and store operations.
- **Control Unit:** Decodes instructions and controls processor operations.
- **ALU:** Performs arithmetic, logical, and comparison operations.

## 3. Processor Working Flow

1. Fetch the instruction from instruction memory using the PC.
2. Decode the instruction opcode and fields.
3. Read required operands from the register file.
4. Perform the required operation using the ALU.
5. Access data memory if required.
6. Write the result back to the destination register.
7. Update the PC to the next instruction address.

## 4. Supported Instruction Types

- **R-Type:** Register-based arithmetic and logical operations.
- **I-Type:** Immediate arithmetic and logical operations.
- **Load:** Loads data from memory into registers.
- **Store:** Stores register data into memory.
- **Branch:** Conditional control-flow instructions.
- **Jump:** JAL and JALR instructions.
- **Upper Immediate:** LUI and AUIPC instructions.

## 5. Memory Organization

- Instruction memory is organized as 256 words of 32 bits.
- Data memory is organized as 1024 words of 32 bits.
- Register file contains 32 registers, each 32 bits wide.
- Register x0 always holds zero.

## 6. Reset and Halt

- The processor uses a synchronous active-high reset.
- Reset initializes the PC, registers, and status flags.
- ECALL and EBREAK instructions halt execution in this implementation.
- Illegal instructions set the illegal instruction flag.

## 7. Verification

The processor is verified using separate Verilog testbenches for:
- Basic instruction execution
- R-Type and I-Type instructions
- Load and Store operations
- Branch and Jump instructions
- Upper immediate instructions
- Illegal instruction handling
- Register x0 behavior
- Reset functionality

The testbenches are used to verify processor functionality through simulation.

<img width="886" height="1724" alt="image" src="https://github.com/user-attachments/assets/6678c315-7104-4ba7-aecf-c134d10d1183" />

