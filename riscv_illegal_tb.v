
`timescale 1ns/1ps

module riscv_illegal_tb;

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

    initial begin
        for (i = 0; i < 256; i = i + 1)
            uut.imem[i] = 32'h00000013;

        // Unsupported opcode
        uut.imem[0] = 32'hFFFFFFFF;

        repeat (2) @(negedge clk);
        reset = 0;

        repeat (5) @(posedge clk);
        #1;

        if (illegal_instr) begin
            $display("PASS: Illegal instruction detected");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Illegal instruction not detected");
            fail_count = fail_count + 1;
        end

        if (!halted) begin
            $display("PASS: Processor did not halt");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Processor halted unexpectedly");
            fail_count = fail_count + 1;
        end

        if (debug_pc == 32'd0) begin
            $display("PASS: PC remains at 0");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: PC changed to %h", debug_pc);
            fail_count = fail_count + 1;
        end

        $display("--------------------------------");
        $display("ILLEGAL TESTS: %0d PASSED, %0d FAILED",
                 pass_count, fail_count);

        if (fail_count == 0)
            $display("ALL ILLEGAL TESTS PASSED");
        else
            $display("ILLEGAL TESTS FAILED");

        $finish;
    end

endmodule
