    `default_nettype none

    module scheduler #(
        parameter int NUM_THREADS = 4,
        parameter int NUM_WARPS = 4
    ) (
        input   logic   clk,
        input   logic   reset,

        input   logic   fetcher_done,
        input   logic   start,
        input   logic   [NUM_WARPS-1:0] warp_ready,
        input   logic   [NUM_WARPS-1:0] warp_done,

        output  logic   done,
        output  logic   [2:0]   core_state,
        output  logic   [NUM_WARPS-1:0]          start_warp,
        output  logic   [$clog2(NUM_WARPS)-1:0]  active_warp
    );  
        localparam IDLE = 3'd0, FETCH = 3'd1, DECODE = 3'd2, REQUEST = 3'd3, WAIT = 3'd4, EXECUTE = 3'd5, UPDATE = 3'd6, DONE = 3'd7;
        logic picked;
        logic [$clog2(NUM_WARPS)-1:0] warp_next;

        assign done = (core_state == DONE);

        // acts like the eye to watch which warp is ready. 
        // Lets call this as the eye
        always_comb begin
            picked = 1'b0;
            warp_next = '0; 
            
            for (int i = 0; i < NUM_WARPS; i++) begin
                if (warp_ready[i] && !picked) begin
                    picked = 1'b1;
                    warp_next = i[$clog2(NUM_WARPS)-1:0]; 
                end 
            end
        end

        // Start the picked warp
        always_comb begin
            start_warp = '0;
            if (core_state == REQUEST) start_warp[active_warp] = 1'b1;
        end

        always_ff @(posedge clk) begin
            if (reset) begin
                core_state <= IDLE;
                active_warp <= '0; 
            end else begin
                case (core_state) 
                    IDLE: if (start) core_state <= FETCH;
                    FETCH: if (fetcher_done) core_state <= DECODE;
                    DECODE: begin
                        core_state <= REQUEST;

                        // ---
                        // Use this if not using the combinational Start picked warp
                        // ---
                        // start_warp[active_warp] <= 1'b1;
                        // core_state <= REQUEST;
                    end
                    REQUEST: core_state <= WAIT;
                    WAIT: begin
                        if (&warp_done) core_state <= DONE;
                        else if (picked) begin
                            active_warp <= warp_next;
                            core_state <= FETCH;
                        end

                        // ------------------
                        // Can use this to replace the else if (picked) and the eye. 
                        // Same purposes and way.
                        // ------------------ 
                        // else begin
                        //     picked = 1'b0;

                        //     for(int i = 0; i < NUM_WARPS; i++) begin
                        //         active_warp <= i;
                        //         core_state <= FETCH;'
                        //         picked = 1'b1;
                        //     end
                        // end
                    end
                    DONE: ;
                    default: core_state <= IDLE;
                endcase
            end 
        end

    endmodule
