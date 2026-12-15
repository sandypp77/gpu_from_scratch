`default_nettype none

module scheduler #(
    parameter int NUM_THREADS = 4
) (
    input   logic   clk,
    input   logic   reset,

    input   logic   [NUM_THREADS-1:0]  lsu_done,
    input   logic   fetcher_done,
    input   logic   start,
    input   logic   ret,
    input   logic   mem_read,
    input   logic   mem_write,

    output  logic   done,
    output  logic   [2:0]   core_state
);  
    localparam IDLE = 3'd0, FETCH = 3'd1, DECODE = 3'd2, REQUEST = 3'd3, WAIT = 3'd4, EXECUTE = 3'd5, UPDATE = 3'd6, DONE = 3'd7;
    logic is_mem;

    assign done = (core_state == DONE);
    assign is_mem = (mem_read || mem_write);

    always_ff @(posedge clk) begin
        if (reset) begin
            core_state <= IDLE;
        end else begin
            case (core_state) 
                IDLE: if (start) core_state <= FETCH;
                FETCH: if (fetcher_done) core_state <= DECODE;
                DECODE: core_state <= REQUEST;
                REQUEST: core_state <= WAIT;
                WAIT: if (!is_mem || &lsu_done) core_state <= EXECUTE;
                EXECUTE: core_state <= UPDATE;
                UPDATE: core_state <= (ret) ? DONE : FETCH;
                DONE: ;
                default: core_state <= IDLE;
            endcase
        end 
    end

endmodule
