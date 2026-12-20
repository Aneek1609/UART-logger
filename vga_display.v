// ============================================================
// Module: vga_sync
// Description: 640x480 @ 60Hz VGA sync generator
//              25MHz pixel clock from 100MHz via clock divider
// ============================================================
module vga_sync (
    input  wire clk_100,        // 100MHz system clock
    input  wire rst,
    output reg  hsync,
    output reg  vsync,
    output reg  [9:0] pixel_x,
    output reg  [9:0] pixel_y,
    output wire display_active  // 1 when in visible area
);

    // VGA 640x480 @ 60Hz timing constants
    localparam H_VISIBLE   = 640;
    localparam H_FRONT     = 16;
    localparam H_SYNC      = 96;
    localparam H_BACK      = 48;
    localparam H_TOTAL     = 800;

    localparam V_VISIBLE   = 480;
    localparam V_FRONT     = 10;
    localparam V_SYNC      = 2;
    localparam V_BACK      = 33;
    localparam V_TOTAL     = 525;

    // 25MHz pixel clock divider
    reg clk_25 = 0;
    always @(posedge clk_100) clk_25 <= ~clk_25;

    reg [9:0] h_count = 0;
    reg [9:0] v_count = 0;

    // Horizontal counter
    always @(posedge clk_25 or posedge rst) begin
        if (rst)
            h_count <= 0;
        else if (h_count == H_TOTAL - 1)
            h_count <= 0;
        else
            h_count <= h_count + 1;
    end

    // Vertical counter
    always @(posedge clk_25 or posedge rst) begin
        if (rst)
            v_count <= 0;
        else if (h_count == H_TOTAL - 1) begin
            if (v_count == V_TOTAL - 1)
                v_count <= 0;
            else
                v_count <= v_count + 1;
        end
    end

    // Sync signals (active low)
    always @(posedge clk_25) begin
        hsync <= ~(h_count >= (H_VISIBLE + H_FRONT) &&
                   h_count <  (H_VISIBLE + H_FRONT + H_SYNC));
        vsync <= ~(v_count >= (V_VISIBLE + V_FRONT) &&
                   v_count <  (V_VISIBLE + V_FRONT + V_SYNC));
    end

    // Pixel coordinates
    always @(posedge clk_25) begin
        pixel_x <= h_count;
        pixel_y <= v_count;
    end

    assign display_active = (h_count < H_VISIBLE) && (v_count < V_VISIBLE);

endmodule


// ============================================================
// Module: char_rom
// Description: 8x8 font ROM for ASCII characters (32-127)
// ============================================================
module char_rom (
    input  wire [6:0] char_code,  // ASCII - 32
    input  wire [2:0] row,
    output reg  [7:0] row_data
);
    // Minimal 8x8 font for 0-9, A-Z, space, colon, slash
    // Each character = 8 bytes (rows)
    reg [7:0] font [0:1023]; // 128 chars × 8 rows

    initial begin
        // Initialize entire font to 0
        integer i;
        for (i = 0; i < 1024; i = i + 1)
            font[i] = 8'h00;

        // Space (ASCII 32, index 0)
        // All zeros already

        // '0' ASCII 48, index 16
        font[16*8+0]=8'b00111100; font[16*8+1]=8'b01100110;
        font[16*8+2]=8'b01101110; font[16*8+3]=8'b01110110;
        font[16*8+4]=8'b01100110; font[16*8+5]=8'b01100110;
        font[16*8+6]=8'b00111100; font[16*8+7]=8'b00000000;

        // '1' ASCII 49, index 17
        font[17*8+0]=8'b00011000; font[17*8+1]=8'b00111000;
        font[17*8+2]=8'b00011000; font[17*8+3]=8'b00011000;
        font[17*8+4]=8'b00011000; font[17*8+5]=8'b00011000;
        font[17*8+6]=8'b01111110; font[17*8+7]=8'b00000000;

        // '2' ASCII 50, index 18
        font[18*8+0]=8'b00111100; font[18*8+1]=8'b01100110;
        font[18*8+2]=8'b00000110; font[18*8+3]=8'b00001100;
        font[18*8+4]=8'b00011000; font[18*8+5]=8'b00110000;
        font[18*8+6]=8'b01111110; font[18*8+7]=8'b00000000;

        // '3'
        font[19*8+0]=8'b00111100; font[19*8+1]=8'b01100110;
        font[19*8+2]=8'b00000110; font[19*8+3]=8'b00011100;
        font[19*8+4]=8'b00000110; font[19*8+5]=8'b01100110;
        font[19*8+6]=8'b00111100; font[19*8+7]=8'b00000000;

        // '4'
        font[20*8+0]=8'b00001100; font[20*8+1]=8'b00011100;
        font[20*8+2]=8'b00101100; font[20*8+3]=8'b01001100;
        font[20*8+4]=8'b01111110; font[20*8+5]=8'b00001100;
        font[20*8+6]=8'b00001100; font[20*8+7]=8'b00000000;

        // '5'
        font[21*8+0]=8'b01111110; font[21*8+1]=8'b01100000;
        font[21*8+2]=8'b01111100; font[21*8+3]=8'b00000110;
        font[21*8+4]=8'b00000110; font[21*8+5]=8'b01100110;
        font[21*8+6]=8'b00111100; font[21*8+7]=8'b00000000;

        // '6'
        font[22*8+0]=8'b00111100; font[22*8+1]=8'b01100000;
        font[22*8+2]=8'b01111100; font[22*8+3]=8'b01100110;
        font[22*8+4]=8'b01100110; font[22*8+5]=8'b01100110;
        font[22*8+6]=8'b00111100; font[22*8+7]=8'b00000000;

        // '7'
        font[23*8+0]=8'b01111110; font[23*8+1]=8'b00000110;
        font[23*8+2]=8'b00001100; font[23*8+3]=8'b00011000;
        font[23*8+4]=8'b00011000; font[23*8+5]=8'b00011000;
        font[23*8+6]=8'b00011000; font[23*8+7]=8'b00000000;

        // '8'
        font[24*8+0]=8'b00111100; font[24*8+1]=8'b01100110;
        font[24*8+2]=8'b01100110; font[24*8+3]=8'b00111100;
        font[24*8+4]=8'b01100110; font[24*8+5]=8'b01100110;
        font[24*8+6]=8'b00111100; font[24*8+7]=8'b00000000;

        // '9'
        font[25*8+0]=8'b00111100; font[25*8+1]=8'b01100110;
        font[25*8+2]=8'b01100110; font[25*8+3]=8'b00111110;
        font[25*8+4]=8'b00000110; font[25*8+5]=8'b00000110;
        font[25*8+6]=8'b00111100; font[25*8+7]=8'b00000000;

        // ':' ASCII 58, index 26
        font[26*8+0]=8'b00000000; font[26*8+1]=8'b00011000;
        font[26*8+2]=8'b00011000; font[26*8+3]=8'b00000000;
        font[26*8+4]=8'b00011000; font[26*8+5]=8'b00011000;
        font[26*8+6]=8'b00000000; font[26*8+7]=8'b00000000;

        // 'A' ASCII 65, index 33
        font[33*8+0]=8'b00011000; font[33*8+1]=8'b00111100;
        font[33*8+2]=8'b01100110; font[33*8+3]=8'b01111110;
        font[33*8+4]=8'b01100110; font[33*8+5]=8'b01100110;
        font[33*8+6]=8'b01100110; font[33*8+7]=8'b00000000;

        // 'B' ASCII 66, index 34
        font[34*8+0]=8'b01111100; font[34*8+1]=8'b01100110;
        font[34*8+2]=8'b01100110; font[34*8+3]=8'b01111100;
        font[34*8+4]=8'b01100110; font[34*8+5]=8'b01100110;
        font[34*8+6]=8'b01111100; font[34*8+7]=8'b00000000;

        // 'C' ASCII 67, index 35
        font[35*8+0]=8'b00111100; font[35*8+1]=8'b01100110;
        font[35*8+2]=8'b01100000; font[35*8+3]=8'b01100000;
        font[35*8+4]=8'b01100000; font[35*8+5]=8'b01100110;
        font[35*8+6]=8'b00111100; font[35*8+7]=8'b00000000;

        // 'D' ASCII 68, index 36
        font[36*8+0]=8'b01111000; font[36*8+1]=8'b01101100;
        font[36*8+2]=8'b01100110; font[36*8+3]=8'b01100110;
        font[36*8+4]=8'b01100110; font[36*8+5]=8'b01101100;
        font[36*8+6]=8'b01111000; font[36*8+7]=8'b00000000;

        // 'E' ASCII 69, index 37
        font[37*8+0]=8'b01111110; font[37*8+1]=8'b01100000;
        font[37*8+2]=8'b01100000; font[37*8+3]=8'b01111100;
        font[37*8+4]=8'b01100000; font[37*8+5]=8'b01100000;
        font[37*8+6]=8'b01111110; font[37*8+7]=8'b00000000;

        // 'K' ASCII 75, index 43
        font[43*8+0]=8'b01100110; font[43*8+1]=8'b01101100;
        font[43*8+2]=8'b01111000; font[43*8+3]=8'b01110000;
        font[43*8+4]=8'b01111000; font[43*8+5]=8'b01101100;
        font[43*8+6]=8'b01100110; font[43*8+7]=8'b00000000;

        // 'L' ASCII 76, index 44
        font[44*8+0]=8'b01100000; font[44*8+1]=8'b01100000;
        font[44*8+2]=8'b01100000; font[44*8+3]=8'b01100000;
        font[44*8+4]=8'b01100000; font[44*8+5]=8'b01100000;
        font[44*8+6]=8'b01111110; font[44*8+7]=8'b00000000;

        // 'N' ASCII 78, index 46
        font[46*8+0]=8'b01100110; font[46*8+1]=8'b01110110;
        font[46*8+2]=8'b01111110; font[46*8+3]=8'b01101110;
        font[46*8+4]=8'b01100110; font[46*8+5]=8'b01100110;
        font[46*8+6]=8'b01100110; font[46*8+7]=8'b00000000;

        // 'O' ASCII 79, index 47
        font[47*8+0]=8'b00111100; font[47*8+1]=8'b01100110;
        font[47*8+2]=8'b01100110; font[47*8+3]=8'b01100110;
        font[47*8+4]=8'b01100110; font[47*8+5]=8'b01100110;
        font[47*8+6]=8'b00111100; font[47*8+7]=8'b00000000;

        // 'R' ASCII 82, index 50
        font[50*8+0]=8'b01111100; font[50*8+1]=8'b01100110;
        font[50*8+2]=8'b01100110; font[50*8+3]=8'b01111100;
        font[50*8+4]=8'b01111000; font[50*8+5]=8'b01101100;
        font[50*8+6]=8'b01100110; font[50*8+7]=8'b00000000;

        // 'T' ASCII 84, index 52
        font[52*8+0]=8'b01111110; font[52*8+1]=8'b00011000;
        font[52*8+2]=8'b00011000; font[52*8+3]=8'b00011000;
        font[52*8+4]=8'b00011000; font[52*8+5]=8'b00011000;
        font[52*8+6]=8'b00011000; font[52*8+7]=8'b00000000;

        // 'U' ASCII 85, index 53
        font[53*8+0]=8'b01100110; font[53*8+1]=8'b01100110;
        font[53*8+2]=8'b01100110; font[53*8+3]=8'b01100110;
        font[53*8+4]=8'b01100110; font[53*8+5]=8'b01100110;
        font[53*8+6]=8'b00111110; font[53*8+7]=8'b00000000;

        // 'X' ASCII 88, index 56
        font[56*8+0]=8'b01100110; font[56*8+1]=8'b01100110;
        font[56*8+2]=8'b00111100; font[56*8+3]=8'b00011000;
        font[56*8+4]=8'b00111100; font[56*8+5]=8'b01100110;
        font[56*8+6]=8'b01100110; font[56*8+7]=8'b00000000;

        // 'a' ASCII 97, index 65
        font[65*8+0]=8'b00000000; font[65*8+1]=8'b00000000;
        font[65*8+2]=8'b00111100; font[65*8+3]=8'b00000110;
        font[65*8+4]=8'b00111110; font[65*8+5]=8'b01100110;
        font[65*8+6]=8'b00111110; font[65*8+7]=8'b00000000;

        // 't' ASCII 116, index 84
        font[84*8+0]=8'b00110000; font[84*8+1]=8'b00110000;
        font[84*8+2]=8'b01111100; font[84*8+3]=8'b00110000;
        font[84*8+4]=8'b00110000; font[84*8+5]=8'b00110110;
        font[84*8+6]=8'b00011100; font[84*8+7]=8'b00000000;

        // 'e' ASCII 101, index 69
        font[69*8+0]=8'b00000000; font[69*8+1]=8'b00000000;
        font[69*8+2]=8'b00111100; font[69*8+3]=8'b01100110;
        font[69*8+4]=8'b01111110; font[69*8+5]=8'b01100000;
        font[69*8+6]=8'b00111100; font[69*8+7]=8'b00000000;

        // 'd' ASCII 100, index 68
        font[68*8+0]=8'b00000110; font[68*8+1]=8'b00000110;
        font[68*8+2]=8'b00111110; font[68*8+3]=8'b01100110;
        font[68*8+4]=8'b01100110; font[68*8+5]=8'b01100110;
        font[68*8+6]=8'b00111110; font[68*8+7]=8'b00000000;

        // 'c' ASCII 99, index 67
        font[67*8+0]=8'b00000000; font[67*8+1]=8'b00000000;
        font[67*8+2]=8'b00111100; font[67*8+3]=8'b01100110;
        font[67*8+4]=8'b01100000; font[67*8+5]=8'b01100110;
        font[67*8+6]=8'b00111100; font[67*8+7]=8'b00000000;

        // 'n' ASCII 110, index 78
        font[78*8+0]=8'b00000000; font[78*8+1]=8'b00000000;
        font[78*8+2]=8'b01111100; font[78*8+3]=8'b01100110;
        font[78*8+4]=8'b01100110; font[78*8+5]=8'b01100110;
        font[78*8+6]=8'b01100110; font[78*8+7]=8'b00000000;

        // 'o' ASCII 111, index 79
        font[79*8+0]=8'b00000000; font[79*8+1]=8'b00000000;
        font[79*8+2]=8'b00111100; font[79*8+3]=8'b01100110;
        font[79*8+4]=8'b01100110; font[79*8+5]=8'b01100110;
        font[79*8+6]=8'b00111100; font[79*8+7]=8'b00000000;

        // 'u' ASCII 117, index 85
        font[85*8+0]=8'b00000000; font[85*8+1]=8'b00000000;
        font[85*8+2]=8'b01100110; font[85*8+3]=8'b01100110;
        font[85*8+4]=8'b01100110; font[85*8+5]=8'b01100110;
        font[85*8+6]=8'b00111110; font[85*8+7]=8'b00000000;

        // 'k' ASCII 107, index 75
        font[75*8+0]=8'b01100000; font[75*8+1]=8'b01100000;
        font[75*8+2]=8'b01100110; font[75*8+3]=8'b01101100;
        font[75*8+4]=8'b01111000; font[75*8+5]=8'b01101100;
        font[75*8+6]=8'b01100110; font[75*8+7]=8'b00000000;

        // 'l' ASCII 108, index 76
        font[76*8+0]=8'b00011000; font[76*8+1]=8'b00011000;
        font[76*8+2]=8'b00011000; font[76*8+3]=8'b00011000;
        font[76*8+4]=8'b00011000; font[76*8+5]=8'b00011000;
        font[76*8+6]=8'b00011000; font[76*8+7]=8'b00000000;

        // 'i' ASCII 105, index 73
        font[73*8+0]=8'b00011000; font[73*8+1]=8'b00000000;
        font[73*8+2]=8'b00111000; font[73*8+3]=8'b00011000;
        font[73*8+4]=8'b00011000; font[73*8+5]=8'b00011000;
        font[73*8+6]=8'b00111100; font[73*8+7]=8'b00000000;

        // 'r' ASCII 114, index 82
        font[82*8+0]=8'b00000000; font[82*8+1]=8'b00000000;
        font[82*8+2]=8'b01101100; font[82*8+3]=8'b01110110;
        font[82*8+4]=8'b01100000; font[82*8+5]=8'b01100000;
        font[82*8+6]=8'b01100000; font[82*8+7]=8'b00000000;

        // 's' ASCII 115, index 83
        font[83*8+0]=8'b00000000; font[83*8+1]=8'b00000000;
        font[83*8+2]=8'b00111110; font[83*8+3]=8'b01100000;
        font[83*8+4]=8'b00111100; font[83*8+5]=8'b00000110;
        font[83*8+6]=8'b01111100; font[83*8+7]=8'b00000000;

        // 'g' ASCII 103, index 71
        font[71*8+0]=8'b00000000; font[71*8+1]=8'b00000000;
        font[71*8+2]=8'b00111110; font[71*8+3]=8'b01100110;
        font[71*8+4]=8'b01100110; font[71*8+5]=8'b00111110;
        font[71*8+6]=8'b00000110; font[71*8+7]=8'b00111100;

        // 'h' ASCII 104, index 72
        font[72*8+0]=8'b01100000; font[72*8+1]=8'b01100000;
        font[72*8+2]=8'b01111100; font[72*8+3]=8'b01100110;
        font[72*8+4]=8'b01100110; font[72*8+5]=8'b01100110;
        font[72*8+6]=8'b01100110; font[72*8+7]=8'b00000000;

        // 'x' ASCII 120, index 88
        font[88*8+0]=8'b00000000; font[88*8+1]=8'b00000000;
        font[88*8+2]=8'b01100110; font[88*8+3]=8'b00111100;
        font[88*8+4]=8'b00011000; font[88*8+5]=8'b00111100;
        font[88*8+6]=8'b01100110; font[88*8+7]=8'b00000000;

        // '-' ASCII 45, index 13
        font[13*8+0]=8'b00000000; font[13*8+1]=8'b00000000;
        font[13*8+2]=8'b00000000; font[13*8+3]=8'b01111110;
        font[13*8+4]=8'b00000000; font[13*8+5]=8'b00000000;
        font[13*8+6]=8'b00000000; font[13*8+7]=8'b00000000;

    end

    always @(*) begin
        row_data = font[char_code * 8 + row];
    end

endmodule


// ============================================================
// Module: vga_display
// Description: Renders dashboard on VGA with text overlay
// ============================================================
module vga_display (
    input  wire        clk_100,
    input  wire        rst,
    input  wire        unlocked,
    input  wire        error,
    input  wire [2:0]  fsm_state,
    input  wire [7:0]  data_count,
    input  wire [7:0]  last_char,
    input  wire        mem_full,
    output wire        hsync,
    output wire        vsync,
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b
);

    wire [9:0] pixel_x, pixel_y;
    wire       display_active;

    vga_sync u_sync (
        .clk_100       (clk_100),
        .rst           (rst),
        .hsync         (hsync),
        .vsync         (vsync),
        .pixel_x       (pixel_x),
        .pixel_y       (pixel_y),
        .display_active(display_active)
    );

    // ---- Text rendering helpers ----
    // Draw 8x8 characters scaled 2x (16x16 per char)
    // We define fixed text regions

    // Helper function: get pixel for a character at position
    // Text line 1: "SECURE DATA LOGGER" at row 40
    // Text line 2: "STATUS: LOCKED / UNLOCKED" at row 90
    // Text line 3: "BYTES: XXX" at row 160
    // Text line 4: "LAST CHAR: X" at row 230
    // Text line 5: "MEM: OK / FULL" at row 300
    // Divider line at row 370

    // Background colors
    wire [3:0] bg_r, bg_g, bg_b;
    assign bg_r = unlocked ? 4'h0 : (error ? 4'h8 : 4'h0);
    assign bg_g = unlocked ? 4'h2 : (error ? 4'h0 : 4'h0);
    assign bg_b = unlocked ? 4'h0 : (error ? 4'h0 : 4'h3);

    // ---- Character ROM instance ----
    reg  [6:0] char_code_q;
    reg  [2:0] char_row_q;
    wire [7:0] char_pixels;

    char_rom u_font (
        .char_code (char_code_q),
        .row       (char_row_q),
        .row_data  (char_pixels)
    );

    // ---- Text pixel determination ----
    // Scale: 2 pixels per font pixel => char width=16, height=16

    // Convert data_count to 3 decimal digits
    wire [3:0] dig2, dig1, dig0;
    assign dig2 = data_count / 100;
    assign dig1 = (data_count % 100) / 10;
    assign dig0 = data_count % 10;

    // last_char display (printable ASCII range check)
    wire [7:0] disp_char;
    assign disp_char = (last_char >= 8'h20 && last_char <= 8'h7E) ? last_char : 8'h2D; // '-' if not printable

    // ---- Pixel rendering ----
    // We'll do a simple text renderer for fixed strings

    // Text string definitions (columns in chars, row in pixels /16)
    // Line positions (top pixel of line)
    localparam L1_Y = 40;   // Title
    localparam L2_Y = 100;  // Status
    localparam L3_Y = 170;  // Bytes
    localparam L4_Y = 240;  // Last char
    localparam L5_Y = 310;  // Memory

    localparam CHAR_H = 16;
    localparam CHAR_W = 16;

    // Determine if current pixel is part of text
    function [0:0] in_text_row;
        input [9:0] py;
        input integer line_y;
        begin
            in_text_row = (py >= line_y && py < line_y + CHAR_H);
        end
    endfunction

    // Character within line
    wire [9:0] char_col_x;
    assign char_col_x = pixel_x / CHAR_W; // which character column

    wire [3:0] sub_x;
    assign sub_x = pixel_x[3:0]; // pixel within char (0-15), scaled 2x means bit[0] ignored for 8px font
    // For 8px wide font scaled to 16: font_col = sub_x / 2
    wire [2:0] font_col;
    assign font_col = sub_x[3:1]; // divide by 2

    wire [3:0] sub_y_l1, sub_y_l2, sub_y_l3, sub_y_l4, sub_y_l5;
    assign sub_y_l1 = pixel_y - L1_Y;
    assign sub_y_l2 = pixel_y - L2_Y;
    assign sub_y_l3 = pixel_y - L3_Y;
    assign sub_y_l4 = pixel_y - L4_Y;
    assign sub_y_l5 = pixel_y - L5_Y;

    wire [2:0] font_row_l1, font_row_l2, font_row_l3, font_row_l4, font_row_l5;
    assign font_row_l1 = sub_y_l1[3:1]; // divide by 2
    assign font_row_l2 = sub_y_l2[3:1];
    assign font_row_l3 = sub_y_l3[3:1];
    assign font_row_l4 = sub_y_l4[3:1];
    assign font_row_l5 = sub_y_l5[3:1];

    // Title: "SECURE DATA LOGGER" = 18 chars starting at col 10
    // STATUS: LOCKED / UNLOCKED   at col 8
    // BYTES: 000                  at col 8
    // LAST CHAR: X                at col 8
    // MEMORY: OK / FULL           at col 8

    // For simplicity, directly compute pixel_on based on fixed string patterns

    reg pixel_on;
    reg [3:0] fg_r, fg_g, fg_b;

    // We'll use an always block to look up characters
    // Title string lookup
    function [6:0] title_char;
        input [4:0] col;
        begin
            case (col)
                0:  title_char = 7'd51;  // 'S' (83-32)
                1:  title_char = 7'd37;  // 'E'
                2:  title_char = 7'd35;  // 'C'
                3:  title_char = 7'd53;  // 'U'
                4:  title_char = 7'd50;  // 'R'
                5:  title_char = 7'd37;  // 'E'
                6:  title_char = 7'd0;   // ' '
                7:  title_char = 7'd36;  // 'D'
                8:  title_char = 7'd33;  // 'A'
                9:  title_char = 7'd52;  // 'T'
                10: title_char = 7'd33;  // 'A'
                11: title_char = 7'd0;   // ' '
                12: title_char = 7'd44;  // 'L'
                13: title_char = 7'd47;  // 'O'
                14: title_char = 7'd35;  // 'G'
                15: title_char = 7'd37;  // 'E'
                16: title_char = 7'd50;  // 'R'
                default: title_char = 7'd0;
            endcase
        end
    endfunction

    // STATUS chars (always show "STATUS: ")
    function [6:0] status_label_char;
        input [3:0] col;
        begin
            case (col)
                0: status_label_char = 7'd51; // S
                1: status_label_char = 7'd52; // T
                2: status_label_char = 7'd33; // A
                3: status_label_char = 7'd52; // T
                4: status_label_char = 7'd53; // U
                5: status_label_char = 7'd51; // S
                6: status_label_char = 7'd26; // ':'
                7: status_label_char = 7'd0;  // ' '
                default: status_label_char = 7'd0;
            endcase
        end
    endfunction

    // "LOCKED" chars
    function [6:0] locked_char;
        input [2:0] col;
        begin
            case (col)
                0: locked_char = 7'd44; // L
                1: locked_char = 7'd47; // O
                2: locked_char = 7'd35; // C
                3: locked_char = 7'd43; // K
                4: locked_char = 7'd37; // E
                5: locked_char = 7'd36; // D
                default: locked_char = 7'd0;
            endcase
        end
    endfunction

    // "UNLOCKED" chars
    function [6:0] unlocked_char;
        input [3:0] col;
        begin
            case (col)
                0: unlocked_char = 7'd53; // U
                1: unlocked_char = 7'd46; // N
                2: unlocked_char = 7'd44; // L
                3: unlocked_char = 7'd47; // O
                4: unlocked_char = 7'd35; // C
                5: unlocked_char = 7'd43; // K
                6: unlocked_char = 7'd37; // E
                7: unlocked_char = 7'd36; // D
                default: unlocked_char = 7'd0;
            endcase
        end
    endfunction

    // "ERROR" chars
    function [6:0] error_char_fn;
        input [2:0] col;
        begin
            case (col)
                0: error_char_fn = 7'd37; // E
                1: error_char_fn = 7'd50; // R
                2: error_char_fn = 7'd50; // R
                3: error_char_fn = 7'd47; // O
                4: error_char_fn = 7'd50; // R
                default: error_char_fn = 7'd0;
            endcase
        end
    endfunction

    // "BYTES: " label
    function [6:0] bytes_label_char;
        input [3:0] col;
        begin
            case (col)
                0: bytes_label_char = 7'd34; // B
                1: bytes_label_char = 7'd57; // Y (89-32=57)
                2: bytes_label_char = 7'd52; // T
                3: bytes_label_char = 7'd37; // E
                4: bytes_label_char = 7'd51; // S
                5: bytes_label_char = 7'd26; // :
                6: bytes_label_char = 7'd0;  // space
                default: bytes_label_char = 7'd0;
            endcase
        end
    endfunction

    // "LAST CHAR: " label (11 chars)
    function [6:0] lastchar_label;
        input [3:0] col;
        begin
            case (col)
                0:  lastchar_label = 7'd44; // L
                1:  lastchar_label = 7'd33; // A
                2:  lastchar_label = 7'd51; // S
                3:  lastchar_label = 7'd52; // T
                4:  lastchar_label = 7'd0;  // ' '
                5:  lastchar_label = 7'd35; // C
                6:  lastchar_label = 7'd40; // H (72-32=40)
                7:  lastchar_label = 7'd33; // A
                8:  lastchar_label = 7'd50; // R
                9:  lastchar_label = 7'd26; // :
                10: lastchar_label = 7'd0;  // ' '
                default: lastchar_label = 7'd0;
            endcase
        end
    endfunction

    // "MEMORY: " label
    function [6:0] mem_label_char;
        input [3:0] col;
        begin
            case (col)
                0: mem_label_char = 7'd45; // M (77-32=45)
                1: mem_label_char = 7'd37; // E
                2: mem_label_char = 7'd46; // N
                3: mem_label_char = 7'd47; // O
                4: mem_label_char = 7'd50; // R
                5: mem_label_char = 7'd57; // Y (89-32)
                6: mem_label_char = 7'd26; // :
                7: mem_label_char = 7'd0;  // ' '
                default: mem_label_char = 7'd0;
            endcase
        end
    endfunction

    // Main pixel rendering
    always @(*) begin
        pixel_on = 0;
        fg_r = 4'hF;
        fg_g = 4'hF;
        fg_b = 4'hF;
        char_code_q = 7'd0;
        char_row_q  = 3'd0;

        if (display_active) begin

            // ---- Divider lines ----
            if (pixel_y == 70 || pixel_y == 71 ||
                pixel_y == 380 || pixel_y == 381) begin
                pixel_on = 1;
                fg_r = 4'h8; fg_g = 4'h8; fg_b = 4'h8;
            end

            // ---- Line 1: Title (col 4 .. 20) ----
            else if (pixel_y >= L1_Y && pixel_y < L1_Y + CHAR_H) begin
                if (char_col_x >= 4 && char_col_x < 21) begin
                    char_code_q = title_char(char_col_x - 4);
                    char_row_q  = font_row_l1;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hF; fg_g = 4'hF; fg_b = 4'h0; // Yellow title
                end
            end

            // ---- Line 2: Status ----
            else if (pixel_y >= L2_Y && pixel_y < L2_Y + CHAR_H) begin
                if (char_col_x >= 4 && char_col_x < 12) begin
                    // "STATUS: "
                    char_code_q = status_label_char(char_col_x - 4);
                    char_row_q  = font_row_l2;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hA; fg_g = 4'hA; fg_b = 4'hA;
                end else if (char_col_x >= 12) begin
                    if (error) begin
                        // "ERROR" in red
                        if (char_col_x < 17) begin
                            char_code_q = error_char_fn(char_col_x - 12);
                            char_row_q  = font_row_l2;
                            pixel_on    = char_pixels[7 - font_col];
                            fg_r = 4'hF; fg_g = 4'h2; fg_b = 4'h2;
                        end
                    end else if (unlocked) begin
                        // "UNLOCKED" in green
                        if (char_col_x < 20) begin
                            char_code_q = unlocked_char(char_col_x - 12);
                            char_row_q  = font_row_l2;
                            pixel_on    = char_pixels[7 - font_col];
                            fg_r = 4'h0; fg_g = 4'hF; fg_b = 4'h4;
                        end
                    end else begin
                        // "LOCKED" in red-orange
                        if (char_col_x < 18) begin
                            char_code_q = locked_char(char_col_x - 12);
                            char_row_q  = font_row_l2;
                            pixel_on    = char_pixels[7 - font_col];
                            fg_r = 4'hF; fg_g = 4'h6; fg_b = 4'h0;
                        end
                    end
                end
            end

            // ---- Line 3: BYTES ----
            else if (pixel_y >= L3_Y && pixel_y < L3_Y + CHAR_H) begin
                if (char_col_x >= 4 && char_col_x < 11) begin
                    char_code_q = bytes_label_char(char_col_x - 4);
                    char_row_q  = font_row_l3;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hA; fg_g = 4'hA; fg_b = 4'hA;
                end else if (char_col_x == 11) begin
                    char_code_q = {3'b0, dig2} + 7'd16; // '0'=48, index=16
                    char_row_q  = font_row_l3;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'h0; fg_g = 4'hE; fg_b = 4'hF;
                end else if (char_col_x == 12) begin
                    char_code_q = {3'b0, dig1} + 7'd16;
                    char_row_q  = font_row_l3;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'h0; fg_g = 4'hE; fg_b = 4'hF;
                end else if (char_col_x == 13) begin
                    char_code_q = {3'b0, dig0} + 7'd16;
                    char_row_q  = font_row_l3;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'h0; fg_g = 4'hE; fg_b = 4'hF;
                end
            end

            // ---- Line 4: LAST CHAR ----
            else if (pixel_y >= L4_Y && pixel_y < L4_Y + CHAR_H) begin
                if (char_col_x >= 4 && char_col_x < 15) begin
                    char_code_q = lastchar_label(char_col_x - 4);
                    char_row_q  = font_row_l4;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hA; fg_g = 4'hA; fg_b = 4'hA;
                end else if (char_col_x == 15) begin
                    char_code_q = disp_char[6:0] - 7'd32;
                    char_row_q  = font_row_l4;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hF; fg_g = 4'hF; fg_b = 4'h0;
                end
            end

            // ---- Line 5: MEMORY ----
            else if (pixel_y >= L5_Y && pixel_y < L5_Y + CHAR_H) begin
                if (char_col_x >= 4 && char_col_x < 12) begin
                    char_code_q = mem_label_char(char_col_x - 4);
                    char_row_q  = font_row_l5;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = 4'hA; fg_g = 4'hA; fg_b = 4'hA;
                end else if (char_col_x == 12) begin
                    // 'O' or 'F'
                    char_code_q = mem_full ? 7'd14 : 7'd47; // 'F'=70-32=38 or 'O'
                    char_row_q  = font_row_l5;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = mem_full ? 4'hF : 4'h0;
                    fg_g = mem_full ? 4'h2 : 4'hF;
                    fg_b = 4'h0;
                end else if (char_col_x == 13) begin
                    char_code_q = mem_full ? 7'd53 : 7'd43; // 'U' or 'K'
                    char_row_q  = font_row_l5;
                    pixel_on    = char_pixels[7 - font_col];
                    fg_r = mem_full ? 4'hF : 4'h0;
                    fg_g = mem_full ? 4'h2 : 4'hF;
                    fg_b = 4'h0;
                end
            end

        end // display_active
    end

    // Output pixel
    always @(posedge clk_100) begin
        if (!display_active) begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;
        end else if (pixel_on) begin
            vga_r <= fg_r;
            vga_g <= fg_g;
            vga_b <= fg_b;
        end else begin
            vga_r <= bg_r;
            vga_g <= bg_g;
            vga_b <= bg_b;
        end
    end

endmodule
