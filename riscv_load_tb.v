
`timescale 1ns/1ps

module riscv_load_tb;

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
        // Keep processor in reset while preparing memory
        repeat (2) @(posedge clk);
        @(negedge clk);

        // Initialize instruction memory
        for (integer i = 0; i < 256; i = i + 1)
            dut.imem[i] = 32'h00000013;

        // Prepare data memory at address 100
        dut.dmem[100] = 8'h80;
        dut.dmem[101] = 8'h00;
        dut.dmem[102] = 8'h34;
        dut.dmem[103] = 8'h80;
        dut.dmem[104] = 8'h78;
        dut.dmem[105] = 8'h56;
        dut.dmem[106] = 8'h34;
        dut.dmem[107] = 8'h12;

        // Load test program
        dut.imem[0] = enc_i(100, 0, 3'b000, 1, 7'b0010011); // ADDI x1,x0,100
        dut.imem[1] = enc_i(0, 1, 3'b000, 2, 7'b0000011);   // LB x2,0(x1)
        dut.imem[2] = enc_i(2, 1, 3'b001, 3, 7'b0000011);   // LH x3,2(x1)
        dut.imem[3] = enc_i(4, 1, 3'b010, 4, 7'b0000011);   // LW x4,4(x1)
        dut.imem[4] = enc_i(0, 1, 3'b100, 5, 7'b0000011);   // LBU x5,0(x1)
        dut.imem[5] = enc_i(2, 1, 3'b101, 6, 7'b0000011);   // LHU x6,2(x1)
        dut.imem[6] = 32'h00100073;                         // EBREAK

        reset = 0;

        while (!halted && !illegal_instr && cycles < 100) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        #1;

        check_reg(0, 32'h00000000);
        check_reg(1, 32'h00000064);
        check_reg(2, 32'hffffff80);
        check_reg(3, 32'hffff8034);
        check_reg(4, 32'h12345678);
        check_reg(5, 32'h00000080);
        check_reg(6, 32'h00008034);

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
            $display("ALL LOAD TESTS PASSED");
        else
            $display("LOAD TESTS FAILED");

        $finish;
    end

endmodule
