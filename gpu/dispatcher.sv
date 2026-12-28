`default_nettype none

module dispatcher #(
    parameter int NUM_THREADS = 4,
    parameter int NUM_CORES = 2
) (
    input   logic   clk,
    input   logic   reset,
    
    input   logic   start,
    input   logic   [15:0]   thread_count,
    input   logic   [NUM_CORES-1:0] core_done,
    
    output  logic   gpu_done,
    output  logic   [NUM_CORES-1:0] core_start,
    output  logic   [NUM_CORES-1:0][15:0] core_block_id,
    output  logic   [NUM_CORES-1:0] core_reset
);
    localparam IDLE = 2'd0, RUNNING = 2'd1, DONE = 2'd2;
    logic [1:0] state;
    logic [15:0] total_blocks, blocks_done, blocks_dispatched;
    logic [15:0] blocks_finished, blocks_next;

    assign gpu_done = (state == DONE);
    assign total_blocks = 16'((32'(thread_count) + NUM_THREADS - 1) / NUM_THREADS);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            core_block_id <= '0;
            core_start <= '0;
            core_reset <= '1;
            blocks_dispatched <= '0;
            blocks_done <= '0;
        end else begin
            case (state) 
                IDLE: if (start) state <= RUNNING;
                RUNNING: begin
                    blocks_finished = blocks_done;
                    blocks_next = blocks_dispatched;

                    for (int c = 0; c < NUM_CORES; c++) begin
                        if (core_reset[c]) begin
                            core_reset[c] <= 1'b0;
                            if (blocks_next < total_blocks) begin
                                core_start[c] <= 1'b1;
                                core_block_id[c] <= blocks_next;
                                blocks_next = blocks_next + 16'd1;
                            end 
                        end else if (core_done[c] && core_start[c]) begin
                            core_reset[c] <= 1'b1;
                            core_start[c] <= 1'b0;
                            blocks_finished = blocks_finished + 16'd1;
                        end
                    end

                    blocks_dispatched <= blocks_next;
                    blocks_done <= blocks_finished;
                    if (blocks_finished == total_blocks) state <= DONE;
                end 
                DONE: ;
                default: state <= IDLE;
            endcase
        end
    end

endmodule
