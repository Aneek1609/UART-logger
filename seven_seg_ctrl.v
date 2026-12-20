// ============================================================
// Module: seven_seg_ctrl
// Description: Drives Basys3 4-digit 7-segment display
//              Digit 3: FSM state  (0-5)
//              Digit 2: '-'  (separator)
//              Digits 1-0: Memory address (hex)
// ============================================================
module seven_seg_ctrl (
    input  wire       clk,
    input  wire       rst,
    input  wire [2:0] fsm_state,
    input  wire [7:0] mem_addr,
    output reg  [6:0] seg,    // segments a-g (active LOW)
    output reg  [3:0] an      // anodes (active LOW)
);

    // Refresh counter ~1ms per digit @ 100MHz
    // 100MHz / 1000Hz / 4 digits = 25000 counts
    reg [16:0] refresh_count = 0;
    reg [1:0]  digit_sel     = 0;

    always @(posedge clk or posedge rst) begin
        if (rst)
            refresh_count <= 0;
        else if (refresh_count == 25000) begin
            refresh_count <= 0;
            digit_sel     <= digit_sel + 1;
        end else
            refresh_count <= refresh_count + 1;
    end

    // 7-segment decoder (active LOW segments, common anode)
    function [6:0] hex_to_seg;
        input [3:0] nibble;
        begin
            case (nibble)
                4'h0: hex_to_seg = 7'b1000000; // 0
                4'h1: hex_to_seg = 7'b1111001; // 1
                4'h2: hex_to_seg = 7'b0100100; // 2
                4'h3: hex_to_seg = 7'b0110000; // 3
                4'h4: hex_to_seg = 7'b0011001; // 4
                4'h5: hex_to_seg = 7'b0010010; // 5
                4'h6: hex_to_seg = 7'b0000010; // 6
                4'h7: hex_to_seg = 7'b1111000; // 7
                4'h8: hex_to_seg = 7'b0000000; // 8
                4'h9: hex_to_seg = 7'b0010000; // 9
                4'hA: hex_to_seg = 7'b0001000; // A
                4'hB: hex_to_seg = 7'b0000011; // b
                4'hC: hex_to_seg = 7'b1000110; // C
                4'hD: hex_to_seg = 7'b0100001; // d
                4'hE: hex_to_seg = 7'b0000110; // E
                4'hF: hex_to_seg = 7'b0001110; // F
                default: hex_to_seg = 7'b1111111;
            endcase
        end
    endfunction

    // Dash: -
    localparam SEG_DASH  = 7'b0111111;
    // Letters for states
    localparam SEG_I = 7'b1111001; // I (like 1) for IDLE
    localparam SEG_C = 7'b1000110; // C for CHECK
    localparam SEG_U = 7'b1000001; // U for UNLOCKED
    localparam SEG_E = 7'b0000110; // E for ERROR

    reg [6:0] digit3_seg;
    always @(*) begin
        case (fsm_state)
            3'd0: digit3_seg = SEG_I;    // IDLE
            3'd1: digit3_seg = 7'b0110000; // '1' = CHECK_1
            3'd2: digit3_seg = 7'b0100100; // '2' = CHECK_2
            3'd3: digit3_seg = 7'b0110000; // '3' = CHECK_3
            3'd4: digit3_seg = SEG_U;    // UNLOCKED
            3'd5: digit3_seg = SEG_E;    // ERROR
            default: digit3_seg = 7'b1111111;
        endcase
    end

    always @(*) begin
        case (digit_sel)
            2'b11: begin // Digit 3 (leftmost) = FSM state
                an  = 4'b0111;
                seg = digit3_seg;
            end
            2'b10: begin // Digit 2 = '-'
                an  = 4'b1011;
                seg = SEG_DASH;
            end
            2'b01: begin // Digit 1 = mem_addr[7:4]
                an  = 4'b1101;
                seg = hex_to_seg(mem_addr[7:4]);
            end
            2'b00: begin // Digit 0 (rightmost) = mem_addr[3:0]
                an  = 4'b1110;
                seg = hex_to_seg(mem_addr[3:0]);
            end
            default: begin
                an  = 4'b1111;
                seg = 7'b1111111;
            end
        endcase
    end

endmodule
