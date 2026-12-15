`default_nettype none

module registers #(
    parameter logic [7:0] BLOCK_DIM = 8'd4,
    parameter logic [7:0] THREAD_ID = 8'd0
) (
    input   logic           clk,
    input   logic           reset,
    input   logic [7:0]     block_id,

    input   logic [3:0]     rs_addr,
    input   logic [3:0]     rt_addr,
    input   logic [3:0]     rd_addr,
    input   logic [7:0]     rd_val,
    input   logic           reg_we,

    output  logic [7:0]     rs_val,
    output  logic [7:0]     rt_val
);
    logic [7:0] regs[12:0];

    always_ff @(posedge clk) begin
        if(reset) begin
            for(int i = 0; i < 13; i++) begin
                regs[i] <= 8'd0;
            end
        end else if (reg_we && rd_addr <= 4'd12) begin
            regs[rd_addr] <= rd_val;
        end
    end

    always_comb begin
        case (rs_addr) 
            4'd13: rs_val = block_id;
            4'd14: rs_val = BLOCK_DIM;
            4'd15: rs_val = THREAD_ID;
            default: rs_val = regs[rs_addr];
        endcase
    end 

    always_comb begin
        case (rt_addr)
            4'd13: rt_val = block_id;
            4'd14: rt_val = BLOCK_DIM;
            4'd15: rt_val = THREAD_ID;
            default: rt_val = regs[rt_addr];
        endcase
    end

endmodule
