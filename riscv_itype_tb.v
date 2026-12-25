
`timescale 1ns/1ps

module riscv_itype_tb;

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
        // Keep processor in reset while loading instructions
        repeat (2) @(posedge clk);
        @(negedge clk);

        // Initialize instruction memory with NOPs
        for (integer i = 0; i < 256; i = i + 1)
            dut.imem[i] = 32'h00000013;

        // I-type test program
        dut.imem[0]  = enc_i(-8, 0, 3'b000, 1, 7'b0010011); // ADDI x1,x0,-8
        dut.imem[1]  = enc_i( 3, 0, 3'b000, 2, 7'b0010011); // ADDI x2,x0,3
        dut.imem[2]  = enc_i( 1, 1, 3'b010, 3, 7'b0010011); // SLTI x3,x1,1
        dut.imem[3]  = enc_i( 1, 1, 3'b011, 4, 7'b0010011); // SLTIU x4,x1,1
        dut.imem[4]  = enc_i( 5, 2, 3'b100, 5, 7'b0010011); // XORI x5,x2,5
        dut.imem[5]  = enc_i( 8, 2, 3'b110, 6, 7'b0010011); // ORI x6,x2,8
        dut.imem[6]  = enc_i( 1, 2, 3'b111, 7, 7'b0010011); // ANDI x7,x2,1
        dut.imem[7]  = enc_i( 2, 2, 3'b001, 8, 7'b0010011); // SLLI x8,x2,2
        dut.imem[8]  = enc_i( 2, 1, 3'b101, 9, 7'b0010011); // SRLI x9,x1,2
        dut.imem[9]  = enc_i(12'h402, 1, 3'b101, 10, 7'b0010011); // SRAI
        dut.imem[10] = 32'h00100073; // EBREAK

        reset = 0;

        // Wait for processor to halt or report an illegal instruction
        while (!halted && !illegal_instr && cycles < 100) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        #1;

        check_reg(0,  32'h00000000);
        check_reg(1,  32'hfffffff8);
        check_reg(2,  32'h00000003);
        check_reg(3,  32'h00000001);
        check_reg(4,  32'h00000000);
        check_reg(5,  32'h00000006);
        check_reg(6,  32'h0000000b);
        check_reg(7,  32'h00000001);
        check_reg(8,  32'h0000000c);
        check_reg(9,  32'h3ffffffe);
        check_reg(10, 32'hfffffffe);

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
            $display("ALL I-TYPE TESTS PASSED");
        else
            $display("I-TYPE TESTS FAILED");

        $finish;
    end

endmodule
