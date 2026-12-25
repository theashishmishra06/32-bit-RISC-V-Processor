
`timescale 1ns/1ps

module riscv_branch_tb;

    reg clk = 0;
    reg reset = 1;

    wire halted;
    wire illegal_instr;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;

    integer tests = 0;
    integer failures = 0;
    integer cycles = 0;

    riscv dut (
        .clk(clk),
        .reset(reset),
        .halted(halted),
        .illegal_instr(illegal_instr),
        .debug_pc(debug_pc),
        .debug_instr(debug_instr)
    );

    always #5 clk = ~clk;

    function [31:0] enc_i;
        input integer imm;
        input integer rs1;
        input integer funct3;
        input integer rd;
        input integer opcode;
        begin
            enc_i = {imm[11:0], rs1[4:0], funct3[2:0],
                     rd[4:0], opcode[6:0]};
        end
    endfunction

    function [31:0] enc_b;
        input integer imm;
        input integer rs2;
        input integer rs1;
        input integer funct3;
        begin
            enc_b = {imm[12], imm[10:5], rs2[4:0],
                     rs1[4:0], funct3[2:0],
                     imm[4:1], imm[11], 7'b1100011};
        end
    endfunction

    task check_reg;
        input integer reg_num;
        input [31:0] expected;
        begin
            tests = tests + 1;
            if (dut.regs[reg_num] === expected)
                $display("PASS: x%0d = %h", reg_num, dut.regs[reg_num]);
            else begin
                failures = failures + 1;
                $display("FAIL: x%0d expected %h, got %h",
                         reg_num, expected, dut.regs[reg_num]);
            end
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk);

        for (integer i = 0; i < 256; i = i + 1)
            dut.imem[i] = 32'h00000013;

        // Initialize registers
        dut.imem[0] = enc_i(5, 0, 3'b000, 1, 7'b0010011);
        dut.imem[1] = enc_i(5, 0, 3'b000, 2, 7'b0010011);
        dut.imem[2] = enc_i(-1, 0, 3'b000, 3, 7'b0010011);
        dut.imem[3] = enc_i(1, 0, 3'b000, 4, 7'b0010011);

        // BEQ: taken, skip instruction 5
        dut.imem[4] = enc_b(8, 2, 1, 3'b000);
        dut.imem[5] = enc_i(99, 0, 3'b000, 10, 7'b0010011);

        // BEQ: not taken
        dut.imem[6] = enc_b(8, 4, 1, 3'b000);
        dut.imem[7] = enc_i(11, 0, 3'b000, 11, 7'b0010011);

        // BNE: taken
        dut.imem[8] = enc_b(8, 4, 1, 3'b001);
        dut.imem[9] = enc_i(99, 0, 3'b000, 12, 7'b0010011);

        // BLT: signed -1 < 1, taken
        dut.imem[10] = enc_b(8, 4, 3, 3'b100);
        dut.imem[11] = enc_i(99, 0, 3'b000, 13, 7'b0010011);

        // BGE: 5 >= 1, taken
        dut.imem[12] = enc_b(8, 4, 1, 3'b101);
        dut.imem[13] = enc_i(99, 0, 3'b000, 14, 7'b0010011);

        // BLTU: unsigned 1 < 0xFFFFFFFF, taken
        dut.imem[14] = enc_b(8, 3, 4, 3'b110);
        dut.imem[15] = enc_i(99, 0, 3'b000, 15, 7'b0010011);

        // BGEU: unsigned 0xFFFFFFFF >= 1, taken
        dut.imem[16] = enc_b(8, 4, 3, 3'b111);
        dut.imem[17] = enc_i(99, 0, 3'b000, 16, 7'b0010011);

        dut.imem[18] = 32'h00100073; // EBREAK

        reset = 0;

        while (!halted && !illegal_instr && cycles < 100) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        #1;

        check_reg(0,  32'h00000000);
        check_reg(1,  32'h00000005);
        check_reg(2,  32'h00000005);
        check_reg(3,  32'hffffffff);
        check_reg(4,  32'h00000001);
        check_reg(10, 32'h00000000);
        check_reg(11, 32'h0000000b);
        check_reg(12, 32'h00000000);
        check_reg(13, 32'h00000000);
        check_reg(14, 32'h00000000);
        check_reg(15, 32'h00000000);
        check_reg(16, 32'h00000000);

        tests = tests + 1;
        if (halted && !illegal_instr)
            $display("PASS: Processor halted correctly");
        else begin
            failures = failures + 1;
            $display("FAIL: Processor did not halt correctly");
            $display("halted=%b illegal_instr=%b PC=%h",
                     halted, illegal_instr, debug_pc);
        end

        $display("--------------------------------");
        $display("TOTAL TESTS    = %0d", tests);
        $display("TOTAL FAILURES = %0d", failures);

        if (failures == 0)
            $display("ALL BRANCH TESTS PASSED");
        else
            $display("BRANCH TESTS FAILED");

        $finish;
    end

endmodule
