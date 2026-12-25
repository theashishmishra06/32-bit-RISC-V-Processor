
`timescale 1ns/1ps

module riscv_store_tb;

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

    function [31:0] enc_s;
        input integer imm;
        input integer rs2;
        input integer rs1;
        input integer funct3;
        begin
            enc_s = {imm[11:5], rs2[4:0], rs1[4:0],
                     funct3[2:0], imm[4:0], 7'b0100011};
        end
    endfunction

    task check_byte;
        input integer address;
        input [7:0] expected;
        begin
            tests = tests + 1;
            if (dut.dmem[address] === expected)
                $display("PASS: MEM[%0d] = %h",
                         address, dut.dmem[address]);
            else begin
                failures = failures + 1;
                $display("FAIL: MEM[%0d] expected %h, got %h",
                         address, expected, dut.dmem[address]);
            end
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk);

        for (integer i = 0; i < 256; i = i + 1)
            dut.imem[i] = 32'h00000013;

        // Base address = 100
        dut.imem[0] = enc_i(100, 0, 3'b000, 1, 7'b0010011);

        // Data values
        dut.imem[1] = enc_i(127, 0, 3'b000, 2, 7'b0010011);
        dut.imem[2] = enc_i(291, 0, 3'b000, 3, 7'b0010011);
        dut.imem[3] = enc_i(16'h678, 0, 3'b000, 4, 7'b0010011);

        // Store byte, halfword and word
        dut.imem[4] = enc_s(0, 2, 1, 3'b000); // SB x2,0(x1)
        dut.imem[5] = enc_s(2, 3, 1, 3'b001); // SH x3,2(x1)
        dut.imem[6] = enc_s(4, 4, 1, 3'b010); // SW x4,4(x1)

        dut.imem[7] = 32'h00100073; // EBREAK

        reset = 0;

        while (!halted && !illegal_instr && cycles < 100) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        #1;

        check_byte(100, 8'h7f);
        check_byte(101, 8'h00);
        check_byte(102, 8'h23);
        check_byte(103, 8'h01);
        check_byte(104, 8'h78);
        check_byte(105, 8'h06);
        check_byte(106, 8'h00);
        check_byte(107, 8'h00);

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
            $display("ALL STORE TESTS PASSED");
        else
            $display("STORE TESTS FAILED");

        $finish;
    end

endmodule
