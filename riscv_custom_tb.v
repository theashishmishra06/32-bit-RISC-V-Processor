
`timescale 1ns/1ps

module riscv_custom_tb;

    reg clk = 0;
    reg reset = 1;

    wire halted;
    wire illegal_instr;
    wire [31:0] debug_pc;
    wire [31:0] debug_instr;

    integer i;

    riscv dut (
        .clk(clk),
        .reset(reset),
        .halted(halted),
        .illegal_instr(illegal_instr),
        .debug_pc(debug_pc),
        .debug_instr(debug_instr)
    );

    always #5 clk = ~clk;

    initial begin
        $display("================================");
        $display(" CUSTOM RISC-V PROGRAM");
        $display("================================");

        // Load user-provided machine code
        $readmemh("program.hex", dut.imem);

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        wait (halted || illegal_instr);
        #1;

        $display("");
        $display("========== RESULTS ==========");
        $display("PC            = %h", debug_pc);
        $display("HALTED        = %b", halted);
        $display("ILLEGAL       = %b", illegal_instr);

        $display("");
        $display("REGISTER VALUES:");

        for (i = 0; i < 32; i = i + 1)
            $display("x%0d = %h", i, dut.regs[i]);

        $display("=============================");
        $finish;
    end

    initial begin
        #100000;
        $display("ERROR: SIMULATION TIMEOUT");
        $finish;
    end

endmodule
