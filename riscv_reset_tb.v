
`timescale 1ns/1ps

module riscv_reset_tb;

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

    task check_value;
        input [255:0] label_text;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("PASS: %0s", label_text);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: %0s Expected=%h Got=%h",
                         label_text, expected, actual);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin

        for (i = 0; i < 256; i = i + 1)
            uut.imem[i] = 32'h00000013;

        uut.imem[0] = enc_i(10, 0, 0, 1);
        uut.imem[1] = enc_i(20, 0, 0, 2);
        uut.imem[2] = 32'h00100073;

        // Initial reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Execute instructions
        repeat (5) @(posedge clk);
        #1;

        $display("Before reset: PC=%h x1=%h x2=%h halted=%b",
                 debug_pc, uut.regs[1], uut.regs[2], halted);

        check_value("x1 before reset", uut.regs[1], 32'd10);
        check_value("x2 before reset", uut.regs[2], 32'd20);

        // Keep reset HIGH for two complete clock cycles
        @(negedge clk);
        reset = 1;

        repeat (2) @(posedge clk);
        #1;

        $display("After reset: PC=%h x1=%h x2=%h halted=%b illegal=%b reset=%b",
                 debug_pc, uut.regs[1], uut.regs[2],
                 halted, illegal_instr, reset);

        check_value("PC reset to zero", debug_pc, 32'd0);
        check_value("x1 cleared by reset", uut.regs[1], 32'd0);
        check_value("x2 cleared by reset", uut.regs[2], 32'd0);
        check_value("halted flag cleared", {31'b0, halted}, 32'd0);
        check_value("illegal flag cleared", {31'b0, illegal_instr}, 32'd0);

        $display("--------------------------------");
        $display("RESET TESTS: %0d PASSED, %0d FAILED",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL RESET TESTS PASSED");
        else
            $display("RESET TESTS FAILED");

        $finish;
    end

endmodule
