
`timescale 1ns/1ps

module riscv_x0_tb;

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
        begin
            enc_i = {imm[11:0], rs1[4:0], funct3[2:0],
                     rd[4:0], 7'b0010011};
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

        // Attempt to write 123 into x0
        uut.imem[0] = enc_i(123, 0, 0, 0);

        // x1 = x0 + 5
        uut.imem[1] = enc_i(5, 0, 0, 1);

        // EBREAK
        uut.imem[2] = 32'h00100073;

        repeat (2) @(negedge clk);
        reset = 0;

        repeat (15) @(posedge clk);
        #1;

        if (halted && !illegal_instr) begin
            $display("PASS: Processor halted normally");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Processor halt/illegal status incorrect");
            fail_count = fail_count + 1;
        end

        check_reg(0, 32'd0);
        check_reg(1, 32'd5);

        $display("--------------------------------");
        $display("X0 TESTS: %0d PASSED, %0d FAILED",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL X0 TESTS PASSED");
        else
            $display("X0 TESTS FAILED");

        $finish;
    end

endmodule

