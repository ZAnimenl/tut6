`include "rv_sc_core.v" 
`timescale 1ns / 1ps

module tb_riscv_core;
    reg clk;
    reg rst_n;
    integer cycle;

    rv_sc dut (
        .clk(clk),
        .rst_n(rst_n)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("rv_sc_wave.vcd");
        $dumpvars(0, tb_riscv_core);

        $readmemh("program.hex", dut.IMEM.RAM);

        rst_n = 1'b0;
        cycle = 0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1; 

        repeat (20) begin
            @(posedge clk);
            cycle = cycle + 1;
            $display("Cycle=%0d | PC=%h | Instr=%h", cycle, dut.PC.pc, dut.instr);
        end

        $display("\n--- FINAL VERIFICATION RESULTS ---");
        
        // 检查普通运算结果
        if (dut.REGFILE.REG[4] == 30)  $display("[PASS] ADD  (x4 = 30)"); else $display("[FAIL] ADD  (x4 = %0d)", dut.REGFILE.REG[4]);
        if (dut.REGFILE.REG[5] == 10)  $display("[PASS] SUB  (x5 = 10)"); else $display("[FAIL] SUB  (x5 = %0d)", dut.REGFILE.REG[5]);
        if (dut.REGFILE.REG[6] == 40)  $display("[PASS] SLLI (x6 = 40)"); else $display("[FAIL] SLLI (x6 = %0d)", dut.REGFILE.REG[6]);
        if (dut.REGFILE.REG[7] == 1)   $display("[PASS] SLT  (x7 = 1)");  else $display("[FAIL] SLT  (x7 = %0d)", dut.REGFILE.REG[7]);
        
        if (dut.REGFILE.REG[9] == 30)  $display("[PASS] MEM  (x9 = 30, LW/SW works)"); else $display("[FAIL] MEM  (x9 = %0d)", dut.REGFILE.REG[9]);
        
        if (dut.REGFILE.REG[10] == 0)  $display("[PASS] CTRL (Traps avoided, BEQ/JAL successful)"); else $display("[FAIL] CTRL (x10 hit a trap: %0d)", dut.REGFILE.REG[10]);
        if (dut.REGFILE.REG[12] == 100)$display("[PASS] EXEC (Reached end, x12 = 100)"); else $display("[FAIL] EXEC (Did not reach the end)");

        $display("----------------------------------\n");
        $finish;
    end
endmodule