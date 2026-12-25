
`timescale 1ns/1ps

module riscv(
    input clk,
    input reset,
    output reg halted,
    output reg illegal_instr,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_instr
);

    reg [31:0] pc;
    reg [31:0] imem [0:255];
    reg [7:0] dmem [0:1023];
    reg [31:0] regs [0:31];

    integer i;

    // Combinational instruction fetch
    wire [31:0] instr = imem[pc[9:2]];

    assign debug_pc = pc;
    assign debug_instr = instr;

    // Instruction fields
    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];
    wire [6:0] funct7 = instr[31:25];

    reg [31:0] imm;
    reg [31:0] a, b, result;
    reg [31:0] address;
    reg [31:0] next_pc;
    reg branch_taken;
    reg valid_instruction;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            imem[i] = 32'h00000013;

        for (i = 0; i < 1024; i = i + 1)
            dmem[i] = 8'b0;
    end

    always @(posedge clk) begin
        if (reset) begin
            pc <= 32'b0;
            halted <= 1'b0;
            illegal_instr <= 1'b0;

            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end

        else if (!halted && !illegal_instr) begin

            if (pc[1:0] != 2'b00 || pc[31:10] != 0) begin
                illegal_instr <= 1'b1;
            end

            else begin
                a = (rs1 == 0) ? 32'b0 : regs[rs1];
                b = (rs2 == 0) ? 32'b0 : regs[rs2];

                result = 32'b0;
                imm = 32'b0;
                address = 32'b0;
                next_pc = pc + 4;
                branch_taken = 1'b0;
                valid_instruction = 1'b1;

                case (opcode)

                    // R-type
                    7'b0110011: begin
                        case (funct3)
                            3'b000: begin
                                if (funct7 == 7'b0000000)
                                    result = a + b;
                                else if (funct7 == 7'b0100000)
                                    result = a - b;
                                else
                                    valid_instruction = 0;
                            end

                            3'b001: begin
                                if (funct7 == 0)
                                    result = a << b[4:0];
                                else
                                    valid_instruction = 0;
                            end

                            3'b010: begin
                                if (funct7 == 0)
                                    result = ($signed(a) < $signed(b));
                                else
                                    valid_instruction = 0;
                            end

                            3'b011: begin
                                if (funct7 == 0)
                                    result = (a < b);
                                else
                                    valid_instruction = 0;
                            end

                            3'b100: begin
                                if (funct7 == 0)
                                    result = a ^ b;
                                else
                                    valid_instruction = 0;
                            end

                            3'b101: begin
                                if (funct7 == 0)
                                    result = a >> b[4:0];
                                else if (funct7 == 7'b0100000)
                                    result = $signed(a) >>> b[4:0];
                                else
                                    valid_instruction = 0;
                            end

                            3'b110: begin
                                if (funct7 == 0)
                                    result = a | b;
                                else
                                    valid_instruction = 0;
                            end

                            3'b111: begin
                                if (funct7 == 0)
                                    result = a & b;
                                else
                                    valid_instruction = 0;
                            end
                        endcase

                        if (valid_instruction && rd != 0)
                            regs[rd] <= result;
                    end

                    // I-type ALU
                    7'b0010011: begin
                        imm = {{20{instr[31]}}, instr[31:20]};

                        case (funct3)
                            3'b000: result = a + imm;
                            3'b010: result = ($signed(a) < $signed(imm));
                            3'b011: result = (a < imm);
                            3'b100: result = a ^ imm;
                            3'b110: result = a | imm;
                            3'b111: result = a & imm;

                            3'b001: begin
                                if (funct7 == 0)
                                    result = a << instr[24:20];
                                else
                                    valid_instruction = 0;
                            end

                            3'b101: begin
                                if (funct7 == 0)
                                    result = a >> instr[24:20];
                                else if (funct7 == 7'b0100000)
                                    result = $signed(a) >>> instr[24:20];
                                else
                                    valid_instruction = 0;
                            end
                        endcase

                        if (valid_instruction && rd != 0)
                            regs[rd] <= result;
                    end

                    // Load
                    7'b0000011: begin
                        imm = {{20{instr[31]}}, instr[31:20]};
                        address = a + imm;

                        if (address >= 1024)
                            valid_instruction = 0;
                        else begin
                            case (funct3)
                                3'b000: begin
                                    result = {{24{dmem[address][7]}},
                                              dmem[address]};
                                end

                                3'b001: begin
                                    if (address[0] || address + 1 >= 1024)
                                        valid_instruction = 0;
                                    else
                                        result = {{16{dmem[address+1][7]}},
                                                  dmem[address+1],
                                                  dmem[address]};
                                end

                                3'b010: begin
                                    if (address[1:0] != 0 ||
                                        address + 3 >= 1024)
                                        valid_instruction = 0;
                                    else
                                        result = {
                                            dmem[address+3],
                                            dmem[address+2],
                                            dmem[address+1],
                                            dmem[address]
                                        };
                                end

                                3'b100: result = {24'b0, dmem[address]};

                                3'b101: begin
                                    if (address[0] || address + 1 >= 1024)
                                        valid_instruction = 0;
                                    else
                                        result = {
                                            16'b0,
                                            dmem[address+1],
                                            dmem[address]
                                        };
                                end

                                default: valid_instruction = 0;
                            endcase

                            if (valid_instruction && rd != 0)
                                regs[rd] <= result;
                        end
                    end

                    // Store
                    7'b0100011: begin
                        imm = {{20{instr[31]}},
                               instr[31:25], instr[11:7]};
                        address = a + imm;

                        if (address >= 1024)
                            valid_instruction = 0;
                        else begin
                            case (funct3)
                                3'b000: begin
                                    dmem[address] <= b[7:0];
                                end

                                3'b001: begin
                                    if (address[0] || address + 1 >= 1024)
                                        valid_instruction = 0;
                                    else begin
                                        dmem[address] <= b[7:0];
                                        dmem[address+1] <= b[15:8];
                                    end
                                end

                                3'b010: begin
                                    if (address[1:0] != 0 ||
                                        address + 3 >= 1024)
                                        valid_instruction = 0;
                                    else begin
                                        dmem[address] <= b[7:0];
                                        dmem[address+1] <= b[15:8];
                                        dmem[address+2] <= b[23:16];
                                        dmem[address+3] <= b[31:24];
                                    end
                                end

                                default: valid_instruction = 0;
                            endcase
                        end
                    end

                    // Branch
                    7'b1100011: begin
                        imm = {{19{instr[31]}},
                               instr[31],
                               instr[7],
                               instr[30:25],
                               instr[11:8],
                               1'b0};

                        case (funct3)
                            3'b000: branch_taken = (a == b);
                            3'b001: branch_taken = (a != b);
                            3'b100: branch_taken = ($signed(a) < $signed(b));
                            3'b101: branch_taken = ($signed(a) >= $signed(b));
                            3'b110: branch_taken = (a < b);
                            3'b111: branch_taken = (a >= b);
                            default: valid_instruction = 0;
                        endcase

                        if (branch_taken)
                            next_pc = pc + imm;
                    end

                    // JAL
                    7'b1101111: begin
                        imm = {{11{instr[31]}},
                               instr[31],
                               instr[19:12],
                               instr[20],
                               instr[30:21],
                               1'b0};

                        result = pc + 4;

                        if (rd != 0)
                            regs[rd] <= result;

                        next_pc = pc + imm;
                    end

                    // JALR
                    7'b1100111: begin
                        if (funct3 != 3'b000)
                            valid_instruction = 0;
                        else begin
                            imm = {{20{instr[31]}}, instr[31:20]};
                            result = pc + 4;

                            if (rd != 0)
                                regs[rd] <= result;

                            next_pc = (a + imm) & 32'hFFFFFFFE;
                        end
                    end

                    // LUI
                    7'b0110111: begin
                        result = {instr[31:12], 12'b0};

                        if (rd != 0)
                            regs[rd] <= result;
                    end

                    // AUIPC
                    7'b0010111: begin
                        result = pc + {instr[31:12], 12'b0};

                        if (rd != 0)
                            regs[rd] <= result;
                    end

                    // FENCE
                    7'b0001111: begin
                        if (funct3 != 3'b000 &&
                            funct3 != 3'b001)
                            valid_instruction = 0;
                    end

                    // SYSTEM
                    7'b1110011: begin
                        if (instr == 32'h00000073 ||
                            instr == 32'h00100073)
                            halted <= 1'b1;
                        else
                            valid_instruction = 0;
                    end

                    default: valid_instruction = 0;

                endcase

                if (!valid_instruction)
                    illegal_instr <= 1'b1;
                else
                    pc <= next_pc;

                regs[0] <= 32'b0;
            end
        end
    end

endmodule
