`default_nettype none

module icache #(
    parameter int LINES = 32,
    parameter int ADDR_BITS = 8
) (
    input   logic   clk,
    input   logic   reset,
    
    input   logic   mem_ready_for_fetch,
    input   logic   [15:0]  mem_rdata_for_fetch,
    input   logic   [ADDR_BITS-1:0] fetch_addr,
    input   logic   icache_valid,

    output  logic  [15:0]  instructions,
    output  logic  icache_ready,
    output  logic  [ADDR_BITS-1:0] icache_addr,
    output  logic  icache_read_valid
);
    localparam [1:0] IDLE = 2'd0, WAIT = 2'd1, DONE = 2'd2;
    localparam INDEX_BITS = $clog2(LINES);
    localparam TAG_BITS = ADDR_BITS - INDEX_BITS;

    logic [1:0] state;
    logic [15:0] cache [LINES-1:0];
    logic [TAG_BITS-1:0] tags [LINES-1:0];
    logic [LINES-1:0] valid;
    logic [INDEX_BITS-1:0] index;
    logic hit;

    assign index = fetch_addr[INDEX_BITS-1:0];
    assign hit = valid[index] && (tags[index] == fetch_addr[ADDR_BITS-1:INDEX_BITS]); 

    always_ff @(posedge clk) begin
        if (reset) begin
            instructions <= '0;
            icache_ready <= '0;
            icache_addr <= '0;
            icache_read_valid <= '0;
            state <= IDLE;
            valid <= '0;
        end else begin
            case (state)
                IDLE: if (icache_valid) begin
                    if (hit) begin
                        instructions <= cache[index];
                        icache_ready <= 1'b1;
                        state <= DONE;
                    end else begin
                        icache_addr <= fetch_addr;
                        icache_read_valid <= 1'b1;
                        state <= WAIT;
                    end
                end
                WAIT: begin
                    if (mem_ready_for_fetch) begin
                        icache_ready <= 1'b1;
                        instructions <= mem_rdata_for_fetch;
                        cache[index] <= mem_rdata_for_fetch;
                        tags[index] <= fetch_addr[ADDR_BITS-1:INDEX_BITS];
                        valid[index] <= 1'b1;
                        icache_read_valid <= 1'b0;
                        state <= DONE;
                    end
                end
                DONE: begin
                    icache_ready <= 1'b0;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end 

endmodule
