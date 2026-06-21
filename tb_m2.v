`timescale 1ns / 1ps
`include "rv_sc_core.v"

module tb_m2;
    reg clk;
    reg rst_n;
    integer cycle;

    // 实例化顶层处理器核心
    rv_sc dut (
        .clk(clk),
        .rst_n(rst_n)
    );

    // 生成时钟
    initial clk = 1'b0;
    always #5 clk = ~clk; // 10ns 时钟周期

    initial begin
        $dumpfile("m2_wave.vcd");
        $dumpvars(0, tb_m2);

        // 加载指令内存 (注意路径可能需要根据你实际的文件名修改)
        $readmemh("program.hex", dut.IMEM.RAM);

        rst_n = 1'b0;
        cycle = 0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        // 运行足够长的周期让 5 条指令执行完毕
        repeat (10) begin
            @(posedge clk);
            cycle = cycle + 1;
            // 打印核心信号，便于不看波形直接 Debug
            $display("Cycle=%0d | PC=%h | Instr=%h | x1=%0d, x2=%0d, x3=%0d, x4=%0d", 
                     cycle, dut.PC.pc, dut.instr, 
                     dut.REGFILE.REG[1], dut.REGFILE.REG[2], dut.REGFILE.REG[3], dut.REGFILE.REG[4]);
        end

        // 最终结果验证
        $display("--------------------------------");
        if (dut.REGFILE.REG[1] == 8 &&          // jal 的返回地址应该是 8
            dut.REGFILE.REG[2] == 10 &&         
            dut.REGFILE.REG[3] == 10 &&
            dut.REGFILE.REG[4] == 15) begin     // beq 成功跳过 nop，为 x4 赋值了 15
            $display(">> M4 SUCCESS: JAL, LUI, and BEQ are working perfectly! <<");
        end else begin
            $display(">> M4 FAILED: Check the execution path. <<");
        end

        $finish;
    end
endmodule