// ============================================================
// Module: top
// Description: Top-level integration for UART Secure Data Logger
//              Target: Basys3 (Artix-7, 100MHz clock)
// ============================================================
module top (
    // System
    input  wire        clk,          // 100MHz system clock (W5)
    input  wire        btnC,         // Center button = RESET (U18)

    // UART
    input  wire        uart_rxd_out, // USB-UART RX pin (B18)

    // VGA
    output wire        vga_hs,       // VGA Hsync (P19)
    output wire        vga_vs,       // VGA Vsync (R19)
    output wire [3:0]  vga_r,        // VGA Red   (N19,J20,H20,G20)
    output wire [3:0]  vga_g,        // VGA Green (J22,K21,L21,L20)
    output wire [3:0]  vga_b,        // VGA Blue  (R20,S20,T20,R15)

    // 7-Segment
    output wire [6:0]  seg,          // Segments a-g
    output wire [3:0]  an,           // Digit anodes

    // LEDs
    output wire [15:0] led,

    // Switches (optional - sw[0] manual reset)
    input  wire [15:0] sw
);

    // ---- Reset ----
    wire rst;
    wire btnC_db;

    debouncer u_debounce_rst (
        .clk     (clk),
        .rst     (1'b0),
        .btn_in  (btnC),
        .btn_out (btnC_db)
    );
    assign rst = btnC_db | sw[0];

    // ---- UART RX ----
    wire [7:0] rx_data;
    wire       rx_done;

    uart_rx u_uart (
        .clk     (clk),
        .rst     (rst),
        .rx      (uart_rxd_out),
        .rx_data (rx_data),
        .rx_done (rx_done)
    );

    // ---- Password FSM ----
    wire        unlocked;
    wire        pw_error;
    wire [2:0]  fsm_state;

    password_fsm u_fsm (
        .clk        (clk),
        .rst        (rst),
        .data_valid (rx_done),
        .data_in    (rx_data),
        .unlocked   (unlocked),
        .error      (pw_error),
        .fsm_state  (fsm_state)
    );

    // ---- Data Logger (BRAM) ----
    wire [7:0] data_count;
    wire [7:0] wr_addr;
    wire       mem_full;
    wire [7:0] rd_data;
    reg  [7:0] rd_addr = 0;

    // Only log data when unlocked
    wire write_en = unlocked & rx_done;

    data_logger u_logger (
        .clk        (clk),
        .rst        (rst),
        .write_en   (write_en),
        .data_in    (rx_data),
        .data_count (data_count),
        .wr_addr    (wr_addr),
        .mem_full   (mem_full),
        .rd_addr    (rd_addr),
        .rd_data    (rd_data)
    );

    // Increment read address periodically (for VGA scan-through display)
    reg [24:0] rd_scan_cnt = 0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rd_scan_cnt <= 0;
            rd_addr     <= 0;
        end else begin
            rd_scan_cnt <= rd_scan_cnt + 1;
            if (rd_scan_cnt == 0) // ~0.33 seconds
                rd_addr <= rd_addr + 1;
        end
    end

    // Latch last received character for display
    reg [7:0] last_char = 8'h20; // space
    always @(posedge clk or posedge rst) begin
        if (rst)
            last_char <= 8'h20;
        else if (rx_done)
            last_char <= rx_data;
    end

    // ---- VGA Display ----
    vga_display u_vga (
        .clk_100    (clk),
        .rst        (rst),
        .unlocked   (unlocked),
        .error      (pw_error),
        .fsm_state  (fsm_state),
        .data_count (data_count),
        .last_char  (last_char),
        .mem_full   (mem_full),
        .hsync      (vga_hs),
        .vsync      (vga_vs),
        .vga_r      (vga_r),
        .vga_g      (vga_g),
        .vga_b      (vga_b)
    );

    // ---- 7-Segment Display ----
    seven_seg_ctrl u_seg (
        .clk       (clk),
        .rst       (rst),
        .fsm_state (fsm_state),
        .mem_addr  (wr_addr),
        .seg       (seg),
        .an        (an)
    );

    // ---- LEDs ----
    led_controller u_leds (
        .clk       (clk),
        .rst       (rst),
        .rx_done   (rx_done),
        .unlocked  (unlocked),
        .mem_full  (mem_full),
        .error     (pw_error),
        .last_char (last_char),
        .leds      (led)
    );

endmodule
