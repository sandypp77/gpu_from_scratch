`default_nettype none

module warp #(
    parameter int NUM_THREADS = 4
) (
    input   logic   clk,
    input   logic   reset,

    input   logic   [NUM_THREADS-1:0]  lsu_done,
    input   logic   ret,
    input   logic   mem_read,
    input   logic   mem_write,
    input   logic   start_warp,
    
    output  logic   [2:0]   warp_state,
    output  logic   warp_ready,
    output  logic   warp_done
);
    localparam [2:0] IDLE = 3'd0, WAIT = 3'd4, EXECUTE = 3'd5, UPDATE = 3'd6, DONE = 3'd7;
    logic is_mem;

    assign warp_ready = (warp_state == IDLE);
    assign warp_done = (warp_state == DONE);
    assign is_mem = (mem_read || mem_write);

    always_ff @(posedge clk) begin
        if (reset) begin
            warp_state <= IDLE; 
        end else begin
            case (warp_state)
                IDLE: if (start_warp) warp_state <= WAIT;
                WAIT: if (&lsu_done | !is_mem) warp_state <= EXECUTE;
                EXECUTE: warp_state <= UPDATE;
                UPDATE: warp_state <= (ret) ? DONE : IDLE;
                DONE: ;
                default: warp_state <= IDLE;
            endcase
        end
    end

endmodule
