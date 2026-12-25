
`timescale 1ns/1ps

module riscv_tb;

    reg clk;
    reg reset;

    wire halted;
    wire illegal_instr;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;

    integer failures;
    integer tests;

    // =================================
    // DEVICE UNDER TEST
    // =================================

    riscv dut (
        .clk(clk),
        .reset(reset),
        .halted(halted),
        .illegal_instr(illegal_instr),
        .debug_pc(debug_pc),
        .debug_instr(debug_instr)
    );

    // =================================
    // CLOCK GENERATION
    // =================================

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // =================================
    // R-TYPE INSTRUCTION ENCODER
    // =================================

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

    // =================================
    // I-TYPE INSTRUCTION ENCODER
    // =================================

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

    // =================================
    // S-TYPE INSTRUCTION ENCODER
    // =================================

    function [31:0] enc_s;
        input integer imm;
        input integer rs2;
        input integer rs1;
        input integer f3;

        begin
            enc_s = {
                imm[11:5],
                rs2[4:0],
                rs1[4:0],
                f3[2:0],
                imm[4:0],
                7'b0100011
            };
        end
    endfunction

    // =================================
    // B-TYPE INSTRUCTION ENCODER
    // =================================

    function [31:0] enc_b;
        input integer imm;
        input integer rs2;
        input integer rs1;
        input integer f3;

        begin
            enc_b = {
                imm[12],
                imm[10:5],
                rs2[4:0],
                rs1[4:0],
                f3[2:0],
                imm[4:1],
                imm[11],
                7'b1100011
            };
        end
    endfunction

    // =================================
    // J-TYPE INSTRUCTION ENCODER
    // =================================

    function [31:0] enc_j;
        input integer imm;
        input integer rd;

        begin
            enc_j = {
                imm[20],
                imm[10:1],
                imm[11],
                imm[19:12],
                rd[4:0],
                7'b1101111
            };
        end
    endfunction

    // =================================
    // REGISTER VERIFICATION TASK
    // =================================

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

    // =================================
    // MAIN TEST PROGRAM
    // =================================

    initial begin

        failures = 0;
        tests = 0;

        // WAVEFORM
        $dumpfile("riscv.vcd");
        $dumpvars(0, riscv_tb);

        // RESET
        reset = 1;

        repeat (2) @(posedge clk);

        @(negedge clk);
        reset = 0;

        // =================================
        // INSTRUCTION MEMORY PROGRAM
        // =================================

        // ADDI
        dut.imem[0] = enc_i(10, 0, 0, 1, 19);
        dut.imem[1] = enc_i(20, 0, 0, 2, 19);

        // ADD
        dut.imem[2] = enc_r(0, 2, 1, 0, 3, 51);

        // SUB
        dut.imem[3] = enc_r(32, 1, 2, 0, 4, 51);

        // AND
        dut.imem[4] = enc_r(0, 2, 1, 7, 5, 51);

        // OR
        dut.imem[5] = enc_r(0, 2, 1, 6, 6, 51);

        // XOR
        dut.imem[6] = enc_r(0, 2, 1, 4, 7, 51);

        // SLLI
        dut.imem[7] = enc_i(2, 1, 1, 8, 19);

        // SRLI
        dut.imem[8] = enc_i(1, 8, 5, 9, 19);

        // SLT
        dut.imem[9] = enc_r(0, 2, 1, 2, 10, 51);

        // SW
        dut.imem[10] = enc_s(0, 3, 0, 2);

        // LW
        dut.imem[11] = enc_i(0, 0, 2, 11, 3);

        // SB
        dut.imem[12] = enc_s(4, 1, 0, 0);

        // LBU
        dut.imem[13] = enc_i(4, 0, 4, 12, 3);

        // BEQ - SKIP NEXT INSTRUCTION
        dut.imem[14] = enc_b(8, 11, 3, 0);

        // SHOULD BE SKIPPED
        dut.imem[15] = enc_i(99, 0, 0, 13, 19);

        // ADDI
        dut.imem[16] = enc_i(5, 0, 0, 13, 19);

        // JAL
        dut.imem[17] = enc_j(8, 14);

        // SHOULD BE SKIPPED
        dut.imem[18] = enc_i(99, 0, 0, 15, 19);

        // ADDI
        dut.imem[19] = enc_i(8, 0, 0, 15, 19);

        // EBREAK
        dut.imem[20] = 32'h00100073;

        // =================================
        // WAIT FOR PROCESSOR
        // =================================

        wait (halted || illegal_instr);

        #2;

        // =================================
        // DISPLAY RESULTS
        // =================================

        $display("");
        $display("====================================");
        $display("       RISC-V PROCESSOR RESULTS");
        $display("====================================");

        // REGISTER TESTS

        check_reg(0,  32'd0);
        check_reg(1,  32'd10);
        check_reg(2,  32'd20);
        check_reg(3,  32'd30);
        check_reg(4,  32'd10);
        check_reg(5,  32'd0);
        check_reg(6,  32'd30);
        check_reg(7,  32'd30);
        check_reg(8,  32'd40);
        check_reg(9,  32'd20);
        check_reg(10, 32'd1);
        check_reg(11, 32'd30);
        check_reg(12, 32'd10);
        check_reg(13, 32'd5);
        check_reg(14, 32'd72);
        check_reg(15, 32'd8);

        // =================================
        // MEMORY TEST
        // =================================

        tests = tests + 1;

        if ({
            dut.dmem[3],
            dut.dmem[2],
            dut.dmem[1],
            dut.dmem[0]
        } !== 32'd30) begin

            $display("FAIL: Data Memory");

            failures = failures + 1;

        end
        else begin

            $display("PASS: Data Memory = 30");

        end

        // =================================
        // HALT TEST
        // =================================

        tests = tests + 1;

        if (halted && !illegal_instr) begin

            $display("PASS: Processor Halted Correctly");

        end
        else begin

            $display("FAIL: Processor Status");

            failures = failures + 1;

        end

        // =================================
        // FINAL REPORT
        // =================================

        $display("------------------------------------");

        $display("TOTAL TESTS    = %0d", tests);
        $display("TOTAL FAILURES = %0d", failures);

        if (failures == 0) begin

            $display("");
            $display("ALL TESTS PASSED");

        end
        else begin

            $display("");
            $display("SOME TESTS FAILED");

        end

        $display("====================================");

        $finish;

    end

    // =================================
    // TIMEOUT PROTECTION
    // =================================

    initial begin

        #10000;

        $display("ERROR: SIMULATION TIMEOUT");

        $finish;

    end

endmodule
