`default_nettype none

module register #(
    parameter int BLOCK_DIM = 4,
    parameter int THREAD_ID = 1,
    parameter int DATA_BITS = 32
) (
    input   logic   clk,
    input   logic   reset,

    input   logic   reg_we,
    input   logic   [15:0]   block_id,
    input   logic   [DATA_BITS-1:0]   rd_val,
    input   logic   [3:0]   rs_addr,
    input   logic   [3:0]   rt_addr,
    input   logic   [3:0]   rd_addr,

    output  logic   [DATA_BITS-1:0]   rs_val,
    output  logic   [DATA_BITS-1:0]   rt_val
);  
    logic [DATA_BITS-1:0] regs[12:0]; 
    
    always_ff @(posedge clk) begin
        if (reset) begin
            for(int i = 0; i < 13; i++) begin
                regs[i] <= '0;
            end
        end else if (reg_we && rd_addr <= 4'd12) begin
            regs[rd_addr] <= rd_val;
        end
    end

    always_comb begin
        case (rs_addr)
            4'd13: rs_val = DATA_BITS'(block_id);
            4'd14: rs_val = BLOCK_DIM;
            4'd15: rs_val = THREAD_ID;
            default: rs_val = regs[rs_addr];
        endcase
    end

    always_comb begin
        case (rt_addr)
            4'd13: rt_val = DATA_BITS'(block_id);
            4'd14: rt_val = BLOCK_DIM;
            4'd15: rt_val = THREAD_ID;
            default: rt_val = regs[rt_addr];
        endcase
    end

endmodule
