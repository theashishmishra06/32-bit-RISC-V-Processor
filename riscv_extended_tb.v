
`timescale 1ns/1ps

module riscv_extended_tb;

    reg clk;
    reg reset;

    wire halted;
    wire illegal_instr;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;

    integer tests;
    integer failures;
    integer i;

    // Device Under Test
    riscv dut (
        .clk(clk),
        .reset(reset),
        .halted(halted),
        .illegal_instr(illegal_instr),
        .debug_pc(debug_pc),
        .debug_instr(debug_instr)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // R-type instruction encoder
    function [31:0] enc_r;
        input integer f7;
        input integer rs2;
        input integer rs1;
        input integer f3;
        input integer rd;
        input integer opc;
        begin
            enc_r = {
                f7[6:0],
                rs2[4:0],
                rs1[4:0],
                f3[2:0],
                rd[4:0],
                opc[6:0]
            };
        end
    endfunction

    // I-type instruction encoder
    function [31:0] enc_i;
        input integer imm;
        input integer rs1;
        input integer f3;
        input integer rd;
        input integer opc;
        begin
            enc_i = {
                imm[11:0],
                rs1[4:0],
                f3[2:0],
                rd[4:0],
                opc[6:0]
            };
        end
    endfunction

    // Register checking task
    task check_reg;
        input integer index;
        input [31:0] expected;
        begin
            tests = tests + 1;

            if (dut.regs[index] !== expected) begin
                $display(
                    "FAIL: x%0d Expected=%h Actual=%h",
                    index,
                    expected,
                    dut.regs[index]
                );
                failures = failures + 1;
            end
            else begin
                $display(
                    "PASS: x%0d = %h",
                    index,
                    dut.regs[index]
                );
            end
        end
    endtask

    // Main test
    initial begin

        tests = 0;
        failures = 0;
        reset = 1;

        $dumpfile("riscv_extended.vcd");
        $dumpvars(0, riscv_extended_tb);

        // Keep processor in reset
        repeat (2) @(posedge clk);
        @(negedge clk);

        // Initialize instruction memory AFTER processor initialization
        for (i = 0; i < 256; i = i + 1)
            dut.imem[i] = 32'h00000013;

        // =================================
        // R-TYPE TEST PROGRAM
        // =================================

        // x1 = -8
        dut.imem[0] = enc_i(-8, 0, 0, 1, 19);

        // x2 = 1
        dut.imem[1] = enc_i(1, 0, 0, 2, 19);

        // SLL: x3 = x2 << x2 = 2
        dut.imem[2] = enc_r(0, 2, 2, 1, 3, 51);

        // SRL: x4 = logical right shift x1 by 1
        dut.imem[3] = enc_r(0, 2, 1, 5, 4, 51);

        // SRA: x5 = arithmetic right shift x1 by 1
        dut.imem[4] = enc_r(32, 2, 1, 5, 5, 51);

        // SLTU: unsigned comparison (-8 as unsigned) < 1
        dut.imem[5] = enc_r(0, 2, 1, 3, 6, 51);

        // SLT: signed comparison (-8 < 1)
        dut.imem[6] = enc_r(0, 2, 1, 2, 7, 51);

        // EBREAK: stop processor
        dut.imem[7] = 32'h00100073;

        // Release reset after program is loaded
        reset = 0;

        // Wait for processor to finish
        wait (halted || illegal_instr);

        #2;

        // =================================
        // RESULTS
        // =================================

        $display("");
        $display("====================================");
        $display("       R-TYPE EXTENDED TEST");
        $display("====================================");

        check_reg(0, 32'd0);
        check_reg(1, 32'hFFFFFFF8);
        check_reg(2, 32'd1);
        check_reg(3, 32'd2);
        check_reg(4, 32'h7FFFFFFC);
        check_reg(5, 32'hFFFFFFFC);
        check_reg(6, 32'd0);
        check_reg(7, 32'd1);

        // Halt verification
        tests = tests + 1;

        if (halted && !illegal_instr) begin
            $display("PASS: Processor halted correctly");
        end
        else begin
            $display("FAIL: Processor status");
            failures = failures + 1;
        end

        // Final report
        $display("------------------------------------");
        $display("TOTAL TESTS    = %0d", tests);
        $display("TOTAL FAILURES = %0d", failures);

        if (failures == 0)
            $display("ALL EXTENDED R-TYPE TESTS PASSED");
        else
            $display("EXTENDED R-TYPE TESTS FAILED");

        $display("====================================");

        $finish;
    end

    // Timeout protection
    initial begin
        #5000;
        $display("ERROR: SIMULATION TIMEOUT");
        $finish;
    end

endmodule
