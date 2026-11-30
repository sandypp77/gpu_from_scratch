`default_nettype none

module decoder(
    input   logic [15:0]    instruction,
    output  logic [3:0]     rs_addr,
    output  logic [3:0]     rt_addr,
    output  logic [3:0]     rd_addr,
    output  logic [7:0]     imm,
    output  logic [1:0]     alu_op,
    output  logic           out_sel,
    output  logic [1:0]     w_sel,
    output  logic           reg_we,
    output  logic           is_branch,
    output  logic [2:0]     br_nzp,
    output  logic           mem_read,
    output  logic           mem_write,
    output  logic           nzp_we,
    output  logic           ret
);
    logic [3:0] opcode;
    assign opcode = instruction[15:12];

    always_comb begin
        rs_addr = 4'b00;
        rt_addr = 4'b00;
        rd_addr = 4'b00;
        imm = 8'b00;
        alu_op = 2'b00;
        out_sel = 1'b0;
        w_sel = 2'b00;
        reg_we = 1'b0;
        is_branch = 1'b0;
        br_nzp = 3'b00;
        mem_read= 1'b0;
        mem_write = 1'b0;
        nzp_we = 1'b0;
        ret = 1'b0;

        case (opcode)
            4'b0000: ;
            4'b0001: begin
                is_branch = 1'b1;
                br_nzp = instruction[11:9];
                imm = instruction[7:0];
            end
            4'b0010: begin
                out_sel = 1'b1;
                nzp_we = 1'b1;
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
            end
            4'b0011: begin
                alu_op = 2'b00;
                rd_addr = instruction[11:8];
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
                w_sel = 2'b00;
                reg_we = 1'b1;
            end
            4'b0100: begin
                alu_op = 2'b01;
                rd_addr = instruction[11:8];
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
                w_sel = 2'b00;
                reg_we = 1'b1;
            end
            4'b0101: begin
                alu_op = 2'b10;
                rd_addr = instruction[11:8];
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
                w_sel = 2'b00;
                reg_we = 1'b1;
            end
            4'b0110: begin
                alu_op = 2'b11;
                rd_addr = instruction[11:8];
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
                w_sel = 2'b00;
                reg_we = 1'b1;
            end
            4'b0111: begin
                mem_read = 1'b1;
                reg_we = 1'b1;
                w_sel = 2'b01;
                rd_addr = instruction[11:8];
                rs_addr = instruction[7:4];             
            end
            4'b1000: begin
                mem_write = 1'b1;
                rs_addr = instruction[7:4];
                rt_addr = instruction[3:0];
            end
            4'b1001: begin
                reg_we = 1'b1;
                rd_addr = instruction[11:8];
                imm = instruction[7:0];
                w_sel = 2'b10;
            end
            4'b1111: ret = 1'b1;
            default: ;
        endcase
    end

endmodule
