// ============================================================
// Module: debouncer
// Description: Button debounce using synchronizer + counter
//              Stable for ~20ms @ 100MHz
// ============================================================
module debouncer (
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output reg  btn_out
);
    // 20ms @ 100MHz = 2,000,000 cycles
    localparam DEBOUNCE_MAX = 2_000_000;

    reg btn_sync0 = 0, btn_sync1 = 0;
    reg [20:0] count = 0;
    reg btn_state = 0;

    always @(posedge clk) begin
        btn_sync0 <= btn_in;
        btn_sync1 <= btn_sync0;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count     <= 0;
            btn_state <= 0;
            btn_out   <= 0;
        end else begin
            if (btn_sync1 == btn_state) begin
                count <= 0;
            end else begin
                count <= count + 1;
                if (count == DEBOUNCE_MAX - 1) begin
                    btn_state <= btn_sync1;
                    btn_out   <= btn_sync1;
                    count     <= 0;
                end
            end
        end
    end
endmodule


// ============================================================
// Module: led_controller
// Description: Drive Basys3 LEDs with system status
//   LD0 = UART Activity (pulse on rx_done)
//   LD1 = Password Correct (unlocked)
//   LD2 = Memory Full
//   LD3 = Error state
//   LD4-LD15 = Shift register of last 12 received chars (bit 0)
// ============================================================
module led_controller (
    input  wire        clk,
    input  wire        rst,
    input  wire        rx_done,
    input  wire        unlocked,
    input  wire        mem_full,
    input  wire        error,
    input  wire [7:0]  last_char,
    output reg  [15:0] leds
);

    // LD0: UART activity pulse stretcher (visible ~100ms)
    reg [23:0] uart_stretch = 0;
    reg        uart_led     = 0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            uart_stretch <= 0;
            uart_led     <= 0;
        end else begin
            if (rx_done) begin
                uart_stretch <= 10_000_000; // ~100ms
                uart_led     <= 1;
            end else if (uart_stretch > 0) begin
                uart_stretch <= uart_stretch - 1;
            end else begin
                uart_led <= 0;
            end
        end
    end

    // Shift register of received LSBs (LD4..LD15)
    reg [11:0] char_shift = 0;
    always @(posedge clk or posedge rst) begin
        if (rst)
            char_shift <= 0;
        else if (rx_done)
            char_shift <= {char_shift[10:0], last_char[0]};
    end

    always @(*) begin
        leds[0]     = uart_led;
        leds[1]     = unlocked;
        leds[2]     = mem_full;
        leds[3]     = error;
        leds[15:4]  = char_shift;
    end

endmodule
