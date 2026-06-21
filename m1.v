
module pc_reg (
    input clk,
    input rst_n,        // 低电平有效的异步复位
    input [31:0] next_pc,
    output reg [31:0] pc
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 32'h00000000;
        end else begin
            pc <= next_pc;
        end
    end
endmodule


module adder_32b (
    input  [31:0] a,
    input  [31:0] b,
    output [31:0] sum
);
    assign sum = a + b;
endmodule


module mux_2to1_32b (
    input  sel,
    input  [31:0] data0,
    input  [31:0] data1,
    output [31:0] out
);
    assign out = sel ? data1 : data0;
endmodule

module my_reg (
    input clk,
    input rst,            // 高电平有效复位 (按手册示例)
    input rf_we,          // 写使能
    input [4:0] rs1,      // 读地址 1
    input [4:0] rs2,      // 读地址 2
    input [4:0] rd,       // 写地址
    input [31:0] wd,      // 写回数据
    output [31:0] rd1,    // 读出数据 1
    output [31:0] rd2     // 读出数据 2
);

    reg [31:0] REG [0:31]; 
    integer i;

    assign rd1 = (rs1 == 5'b0) ? 32'b0 : REG[rs1];
    assign rd2 = (rs2 == 5'b0) ? 32'b0 : REG[rs2];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                REG[i] <= 32'b0;
            end
        end else if (rf_we && rd != 5'b0) begin 
            REG[rd] <= wd;
        end
    end
endmodule

module my_mem #(parameter MEM_DEPTH = 64) (
    input clk,
    input rst,
    input we,             // 写使
    input [31:0] addr,    // 内存地址
    input [31:0] data_in, // 写入数据
    output [31:0] data_out// 读出数据
);
    
    reg [31:0] RAM [0:MEM_DEPTH-1];

    wire [29:0] word_addr = addr[31:2];

    assign data_out = RAM[word_addr];

    always @(posedge clk) begin
        if (we) begin
            RAM[word_addr] <= data_in;
        end
    end
endmodule