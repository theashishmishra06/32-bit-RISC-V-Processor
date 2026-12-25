
`timescale 1ns/1ps

module riscv_upper_tb;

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

    function [31:0] enc_u;
        input integer imm;
        input integer rd;
        input integer opcode;
        begin
            enc_u = {imm[19:0], rd[4:0], opcode[6:0]};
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

        // LUI x1, 0x12345
        uut.imem[0] = enc_u(20'h12345, 1, 7'b0110111);

        // AUIPC x2, 0x00012 (PC = 4)
        uut.imem[1] = enc_u(20'h00012, 2, 7'b0010111);

        // LUI x3, 0xFFFFF
        uut.imem[2] = enc_u(20'hFFFFF, 3, 7'b0110111);

        // AUIPC x4, 0xFFFFF (PC = 12)
        uut.imem[3] = enc_u(20'hFFFFF, 4, 7'b0010111);

        // EBREAK
        uut.imem[4] = 32'h00100073;

        repeat (2) @(negedge clk);
        reset = 0;

        repeat (20) @(posedge clk);
        #1;

        if (halted && !illegal_instr) begin
            $display("PASS: Processor halted normally");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Processor did not halt normally");
            fail_count = fail_count + 1;
        end

        check_reg(0, 32'h00000000);
        check_reg(1, 32'h12345000);
        check_reg(2, 32'h00012004);
        check_reg(3, 32'hFFFFF000);
        check_reg(4, 32'hFFFFF00C);

        $display("--------------------------------");
        $display("UPPER TESTS: %0d PASSED, %0d FAILED",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL UPPER TESTS PASSED");
        else
            $display("UPPER TESTS FAILED");

        $finish;
    end

endmodule
