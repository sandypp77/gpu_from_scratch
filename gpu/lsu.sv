`default_nettype none

module lsu #(
    parameter int DATA_BITS = 32,
    parameter int ADDR_BITS = 16
)(
    input   logic   clk,
    input   logic   reset,

    input   logic   [DATA_BITS-1:0]   rs_val,
    input   logic   [DATA_BITS-1:0]   rt_val,
    input   logic   [2:0]   core_state,
    input   logic   mem_write,
    input   logic   mem_read,

    input   logic   data_mem_ready,
    input   logic   [DATA_BITS-1:0]   data_mem_rdata,

    output  logic   data_mem_read_valid,
    output  logic   data_mem_write_valid,
    output  logic   [ADDR_BITS-1:0]   data_mem_addr,
    output  logic   [DATA_BITS-1:0]   data_mem_wdata,

    output  logic   [DATA_BITS-1:0]   lsu_out,
    output  logic   lsu_done
);
    localparam IDLE = 2'd0, RUNNING = 2'd1, DONE = 2'd2;
    logic [1:0] state;

    assign data_mem_read_valid = (mem_read && state == RUNNING);
    assign data_mem_write_valid = (mem_write && state == RUNNING);
    assign data_mem_addr = rs_val[ADDR_BITS-1:0];
    assign data_mem_wdata = rt_val;
    assign lsu_done = (state == DONE);
    

    always_ff @(posedge clk) begin
        if (reset) begin
            lsu_out <= '0;
            state <= IDLE;
        end else begin
            case (state)
                IDLE: if (core_state == 3'd3 && (mem_read || mem_write)) state <= RUNNING;
                RUNNING: begin
                    if (data_mem_ready) begin
                        lsu_out <= data_mem_rdata;
                        state <= DONE;
                    end
                end
                DONE: if (core_state == 3'd5) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end










endmodule
