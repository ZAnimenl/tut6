# U与I-型测试
lui x1, 0x10         # x1 = 0x00010000 (U-type 测试)
addi x2, x0, 10      # x2 = 10 (I-type 测试)
addi x3, x0, 20      # x3 = 20

#R-型测试 
add x4, x2, x3       # x4 = 10 + 20 = 30 
sub x5, x3, x2       # x5 = 20 - 10 = 10
slli x6, x5, 2       # x6 = 10 << 2 = 40 (逻辑左移)
slt x7, x2, x3       # x7 = 1 (因为 10 < 20 为真)
xor x8, x2, x3       # x8 = 10 ^ 20 = 30

# S与I-型
sw x4, 0(x0)         # 将 x4(30) 存入内存地址 0 
lw x9, 0(x0)         # 从内存地址 0 读取到 x9，期望 x9 = 30

#B-型
beq x4, x9, branch_target  # 如果 x4 == x9 (30 == 30), 跳转到 branch_target
addi x10, x0, 99     # 【陷阱1】如果 BEQ 失败，会执行这条，x10 变成 99

branch_target:
# j-型
jal x11, jump_target # 跳转到 jump_target，并将下一条指令的地址(PC+4)存入 x11
addi x10, x0, 88     # 【陷阱2】如果 JAL 失败，会执行这条，x10 变成 88

jump_target:
addi x12, x0, 100    # x12 = 100，程序成功执行到最后！