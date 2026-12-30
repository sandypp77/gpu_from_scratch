`default_nettype none

module fetcher (
    input   logic   clk,
    input   logic   reset,

    input   logic   [2:0]   core_state,
    input   logic   [7:0]   pc,
    input   logic   prog_mem_ready,
    input   logic   [15:0]  prog_mem_rdata,

    output  logic   fetcher_done,
    output  logic   [15:0]  instruction,
    output  logic   prog_mem_read_valid,
    output  logic   [7:0]   prog_mem_addr
); 

    assign prog_mem_addr = pc;
    assign prog_mem_read_valid = (core_state == 3'd1);
    assign fetcher_done = prog_mem_ready && prog_mem_read_valid;
    assign instruction = prog_mem_rdata;

    // localparam IDLE = 2'd0, RUNNING = 2'd1, DONE = 2'd2;
    // // logic [1:0] state;

    // assign fetcher_done = (state == DONE);
    // assign prog_mem_addr = pc;
    // assign prog_mem_read_valid = (state == RUNNING);

    // always_ff @(posedge clk) begin
    //     if (reset) begin
    //         instruction <= '0;
    //         state <= IDLE;
    //     end else begin
    //         case (state)
    //             IDLE: if (core_state == 3'd1) state <= RUNNING;
    //             RUNNING: if (prog_mem_ready) begin
    //                 instruction <= prog_mem_rdata;
    //                 state <= DONE;
    //             end
    //             DONE: state <= IDLE;
    //             default: state <= IDLE;
    //         endcase
    //     end
    // end

endmodule
