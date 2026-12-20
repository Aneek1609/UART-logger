// ============================================================
// Module: data_logger
// Description: Circular BRAM buffer storing last 256 bytes
//              Write enabled only when system is unlocked
// ============================================================
module data_logger (
    input  wire       clk,
    input  wire       rst,
    input  wire       write_en,     // unlocked && data_valid
    input  wire [7:0] data_in,
    output reg  [7:0] data_count,   // number of bytes stored (0-255)
    output reg  [7:0] wr_addr,      // current write pointer
    output reg        mem_full,     // asserted when 256 bytes stored
    // Read port (for VGA)
    input  wire [7:0] rd_addr,
    output wire [7:0] rd_data
);

    // Simple dual-port BRAM (256 x 8)
    reg [7:0] bram [0:255];

    // Write port
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_addr    <= 0;
            data_count <= 0;
            mem_full   <= 0;
        end else begin
            if (write_en) begin
                bram[wr_addr] <= data_in;
                wr_addr       <= wr_addr + 1; // wraps at 255 (circular)
                if (data_count < 255)
                    data_count <= data_count + 1;
                else begin
                    data_count <= 255;
                    mem_full   <= 1;
                end
            end
        end
    end

    // Read port (async read for simplicity; Vivado infers BRAM)
    assign rd_data = bram[rd_addr];

endmodule
