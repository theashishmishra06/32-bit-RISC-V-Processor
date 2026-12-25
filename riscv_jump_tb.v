
`timescale 1ns/1ps

module riscv_jump_tb;

    reg clk = 0;
    reg reset = 1;
    wire halted;
    wire illegal_instr;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;

    integer pass_count = 0;
    integer fail_count = 0;
    integer i;

    riscv uut (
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

    function [31:0] enc_j;
        input integer imm;
        input integer rd;
        begin
            enc_j = {imm[20], imm[10:1], imm[11],
                     imm[19:12], rd[4:0], 7'b1101111};
        end
    endfunction

    task check_reg;
        input integer reg_num;
        input [31:0] expected;
        begin
            if (uut.regs[reg_num] === expected) begin
                $display("PASS: x%0d = %h", reg_num, expected);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: x%0d Expected=%h Got=%h",
                         reg_num, expected, uut.regs[reg_num]);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        for (i = 0; i < 256; i = i + 1)
            uut.imem[i] = 32'h00000013;

        // JAL: PC 0 se PC 8 par jump
        uut.imem[0] = enc_j(8, 1);
        uut.imem[1] = enc_i(99, 0, 0, 10, 7'b0010011);
        uut.imem[2] = enc_i(7, 0, 0, 2, 7'b0010011);

        // JALR target address = 29, bit 0 should become 0
        uut.imem[3] = enc_i(29, 0, 0, 4, 7'b0010011);
        uut.imem[4] = enc_i(0, 4, 0, 5, 7'b1100111);

        // These instructions should be skipped
        uut.imem[5] = enc_i(99, 0, 0, 11, 7'b0010011);
        uut.imem[6] = enc_i(88, 0, 0, 12, 7'b0010011);

        // JALR target: address 28, instruction index 7
        uut.imem[7] = enc_i(9, 0, 0, 6, 7'b0010011);
        uut.imem[8] = 32'h00100073; // EBREAK

        repeat (2) @(negedge clk);
        reset = 0;

        repeat (40) @(posedge clk);
        #1;

        if (halted && !illegal_instr)
            $display("PASS: Processor halted normally");
        else begin
            $display("FAIL: Processor did not halt normally");
            fail_count = fail_count + 1;
        end

        check_reg(1, 32'd4);
        check_reg(2, 32'd7);
        check_reg(4, 32'd29);
        check_reg(5, 32'd20);
        check_reg(6, 32'd9);
        check_reg(10, 32'd0);
        check_reg(11, 32'd0);
        check_reg(12, 32'd0);

        $display("--------------------------------");
        $display("JUMP TESTS: %0d PASSED, %0d FAILED",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL JUMP TESTS PASSED");
        else
            $display("JUMP TESTS FAILED");

        $finish;
    end

endmodule
