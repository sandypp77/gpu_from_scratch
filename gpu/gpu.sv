`default_nettype none

module gpu #(
    parameter int NUM_THREADS = 4,
    parameter int NUM_CORES = 2,
    parameter int NUM_WARPS = 4,
    parameter int PROG_CHANNELS = 1,
    parameter int DATA_CHANNELS = 8,
    parameter int NUM_PARAMS = 4,
    parameter int DATA_BITS = 32,
    parameter int ADDR_BITS = 16,
    parameter int DCR_ADDR_BITS = 8
) (
    input   logic   clk,
    input   logic   reset,

    input   logic   dcr_we,
    input   logic   [DATA_BITS-1:0]   dcr_data,
    input   logic   start,

    input   logic   [DCR_ADDR_BITS-1:0]   dcr_addr,

    input   logic   [PROG_CHANNELS-1:0]  prog_mem_ready,
    input   logic   [PROG_CHANNELS-1:0][15:0]  prog_mem_rdata,
    input   logic   [DATA_CHANNELS-1:0]  data_mem_ready,
    input   logic   [DATA_CHANNELS-1:0][DATA_BITS-1:0]  data_mem_rdata,

    output  logic   gpu_done,
    output  logic   [PROG_CHANNELS-1:0] prog_mem_read_valid,
    output  logic   [PROG_CHANNELS-1:0][ADDR_BITS-1:0] prog_mem_addr,
    output  logic   [DATA_CHANNELS-1:0] data_mem_read_valid,
    output  logic   [DATA_CHANNELS-1:0] data_mem_write_valid,
    output  logic   [DATA_CHANNELS-1:0][ADDR_BITS-1:0] data_mem_addr,
    output  logic   [DATA_CHANNELS-1:0][DATA_BITS-1:0] data_mem_wdata
);
    logic [15:0] thread_count;
    logic [NUM_PARAMS-1:0][31:0] params;
    logic [NUM_CORES-1:0] core_start, core_done, core_reset;
    logic [NUM_CORES-1:0][15:0] core_block_id;
    
    logic [NUM_CORES-1:0] fetch_read_valid, mem_ready_for_fetch;
    logic [NUM_CORES-1:0][15:0] mem_rdata_for_fetch;
    logic [NUM_CORES-1:0][ADDR_BITS-1:0] fetch_addr;

    logic [NUM_CORES-1:0][NUM_WARPS-1:0][NUM_THREADS-1:0] lsu_read_valid, lsu_write_valid, mem_ready_for_lsu;
    logic [NUM_CORES-1:0][NUM_WARPS-1:0][NUM_THREADS-1:0][DATA_BITS-1:0] mem_rdata_for_lsu, lsu_wdata;
    logic [NUM_CORES-1:0][NUM_WARPS-1:0][NUM_THREADS-1:0][ADDR_BITS-1:0] lsu_addr;

    logic [NUM_CORES-1:0] icache_ready, icache_read_valid;
    logic [NUM_CORES-1:0][ADDR_BITS-1:0] icache_addr;
    logic [NUM_CORES-1:0][15:0] icache_instruction;

    dcr #(.NUM_PARAMS(NUM_PARAMS), .DATA_BITS(DATA_BITS), .DCR_ADDR_BITS(DCR_ADDR_BITS)) u_dcr (
        .clk    (clk),
        .reset  (reset),
        .dcr_we (dcr_we),
        .dcr_addr   (dcr_addr),
        .dcr_data   (dcr_data),
        .thread_count   (thread_count),
        .params         (params)
    );

    dispatcher #(.NUM_THREADS(NUM_THREADS * NUM_WARPS), .NUM_CORES(NUM_CORES)) u_dispatcher (
        .clk    (clk),
        .reset  (reset),
        .start  (start),
        .core_done  (core_done),
        .thread_count   (thread_count),
        .gpu_done   (gpu_done),
        .core_start (core_start),
        .core_block_id  (core_block_id),
        .core_reset (core_reset)
    );

    controller #(.NUM_CONSUMERS(NUM_CORES), .NUM_CHANNELS(PROG_CHANNELS), .DATA_BITS(16), .ADDR_BITS(ADDR_BITS), .WRITE_ENABLE(0)) u_program_controller(
        .clk    (clk),
        .reset  (reset),
        .c_read_valid   (icache_read_valid),
        .c_write_valid  ('0),
        .c_addr     (icache_addr),
        .c_wdata    ('0),
        .m_ready    (prog_mem_ready),
        .m_rdata    (prog_mem_rdata),
        .m_read_valid   (prog_mem_read_valid),
        .m_write_valid  (),
        .m_addr     (prog_mem_addr),
        .m_wdata    (),
        .c_ready    (mem_ready_for_fetch),
        .c_rdata    (mem_rdata_for_fetch)
    );

    controller #(.NUM_CONSUMERS(NUM_CORES * NUM_WARPS * NUM_THREADS), .NUM_CHANNELS(DATA_CHANNELS), .DATA_BITS(DATA_BITS), .ADDR_BITS(ADDR_BITS), .WRITE_ENABLE(1)) u_data_controller(
        .clk    (clk),
        .reset  (reset),
        .c_read_valid   (lsu_read_valid),
        .c_write_valid  (lsu_write_valid),
        .c_addr     (lsu_addr),
        .c_wdata    (lsu_wdata),
        .m_ready    (data_mem_ready),
        .m_rdata    (data_mem_rdata),
        .m_read_valid   (data_mem_read_valid),
        .m_write_valid  (data_mem_write_valid),
        .m_addr     (data_mem_addr),
        .m_wdata    (data_mem_wdata),
        .c_ready    (mem_ready_for_lsu),
        .c_rdata    (mem_rdata_for_lsu)
    );

    genvar c;
    generate
        for (c = 0; c < NUM_CORES; c++) begin
            icache #(.LINES(32), .ADDR_BITS(ADDR_BITS)) u_icache(
                .clk    (clk),
                .reset  (reset),
                .icache_valid (fetch_read_valid[c]),
                .fetch_addr (fetch_addr[c]),
                .icache_ready   (icache_ready[c]),
                .instructions   (icache_instruction[c]),
                .mem_ready_for_fetch (mem_ready_for_fetch[c]),
                .mem_rdata_for_fetch    (mem_rdata_for_fetch[c]),
                .icache_addr    (icache_addr[c]),
                .icache_read_valid  (icache_read_valid[c])
            );  

            core #(.NUM_THREADS(NUM_THREADS), .NUM_WARPS(NUM_WARPS), .NUM_PARAMS(NUM_PARAMS), .DATA_BITS(DATA_BITS), .ADDR_BITS(ADDR_BITS)) u_core(
                .clk    (clk),
                .reset  (reset | core_reset[c]),
                .block_id   (core_block_id[c]),
                .core_start (core_start[c]),
                .params     (params),
                .prog_mem_ready (icache_ready[c]),
                .prog_mem_rdata (icache_instruction[c]),
                .data_mem_ready (mem_ready_for_lsu[c]),
                .data_mem_rdata (mem_rdata_for_lsu[c]),
                .core_done  (core_done[c]),
                .prog_mem_read_valid    (fetch_read_valid[c]),
                .prog_mem_addr  (fetch_addr[c]),
                .data_mem_read_valid    (lsu_read_valid[c]),
                .data_mem_write_valid   (lsu_write_valid[c]),
                .data_mem_addr  (lsu_addr[c]),
                .data_mem_wdata (lsu_wdata[c])
            );
        end 
    endgenerate

endmodule
