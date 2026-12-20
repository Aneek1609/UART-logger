// ============================================================
// Module: uart_rx
// Description: UART Receiver at 9600 baud, 100MHz clock
// Basys3 Board - 100MHz system clock
// ============================================================
module uart_rx (
    input  wire clk,
    input  wire rst,
    input  wire rx,
    output reg  [7:0] rx_data,
    output reg  rx_done
);

    // 100MHz / 9600 = 10416 clocks per bit
    parameter CLKS_PER_BIT = 10416;

    // FSM States
    localparam IDLE    = 3'd0;
    localparam START   = 3'd1;
    localparam DATA    = 3'd2;
    localparam STOP    = 3'd3;
    localparam CLEANUP = 3'd4;

    reg [2:0]  state     = IDLE;
    reg [13:0] clk_count = 0;
    reg [2:0]  bit_index = 0;
    reg [7:0]  rx_byte   = 0;
    reg        rx_sync1  = 1;
    reg        rx_sync2  = 1;

    // Double-flop synchronizer for metastability
    always @(posedge clk) begin
        rx_sync1 <= rx;
        rx_sync2 <= rx_sync1;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            clk_count <= 0;
            bit_index <= 0;
            rx_byte   <= 0;
            rx_data   <= 0;
            rx_done   <= 0;
        end else begin
            rx_done <= 0; // default

            case (state)
                IDLE: begin
                    clk_count <= 0;
                    bit_index <= 0;
                    if (rx_sync2 == 0) // Start bit detected
                        state <= START;
                end

                START: begin
                    if (clk_count == (CLKS_PER_BIT - 1) / 2) begin
                        if (rx_sync2 == 0) begin
                            clk_count <= 0;
                            state     <= DATA;
                        end else begin
                            state <= IDLE; // false start
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                DATA: begin
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        clk_count            <= 0;
                        rx_byte[bit_index]   <= rx_sync2;
                        if (bit_index < 7) begin
                            bit_index <= bit_index + 1;
                        end else begin
                            bit_index <= 0;
                            state     <= STOP;
                        end
                    end
                end

                STOP: begin
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 1;
                    end else begin
                        rx_done   <= 1;
                        rx_data   <= rx_byte;
                        clk_count <= 0;
                        state     <= CLEANUP;
                    end
                end

                CLEANUP: begin
                    rx_done <= 0;
                    state   <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
