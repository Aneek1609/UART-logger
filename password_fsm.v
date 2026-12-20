// ============================================================
// Module: password_fsm
// Description: Password lock FSM - password = "ABCD"
// ============================================================
module password_fsm (
    input  wire       clk,
    input  wire       rst,
    input  wire       data_valid,    // pulse when new byte received
    input  wire [7:0] data_in,       // received ASCII byte
    output reg        unlocked,      // 1 = system unlocked
    output reg        error,         // 1 = wrong password
    output reg  [2:0] fsm_state      // for 7-seg display
);

    // Password characters (ASCII)
    localparam P0 = 8'h41; // 'A'
    localparam P1 = 8'h42; // 'B'
    localparam P2 = 8'h43; // 'C'
    localparam P3 = 8'h44; // 'D'

    // States
    localparam IDLE      = 3'd0;
    localparam CHECK_1   = 3'd1;
    localparam CHECK_2   = 3'd2;
    localparam CHECK_3   = 3'd3;
    localparam UNLOCKED  = 3'd4;
    localparam ERROR_ST  = 3'd5;

    reg [2:0] state = IDLE;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            unlocked  <= 0;
            error     <= 0;
            fsm_state <= IDLE;
        end else begin
            fsm_state <= state;
            case (state)

                IDLE: begin
                    unlocked <= 0;
                    error    <= 0;
                    if (data_valid) begin
                        if (data_in == P0)
                            state <= CHECK_1;
                        else
                            state <= ERROR_ST;
                    end
                end

                CHECK_1: begin
                    if (data_valid) begin
                        if (data_in == P1)
                            state <= CHECK_2;
                        else
                            state <= ERROR_ST;
                    end
                end

                CHECK_2: begin
                    if (data_valid) begin
                        if (data_in == P2)
                            state <= CHECK_3;
                        else
                            state <= ERROR_ST;
                    end
                end

                CHECK_3: begin
                    if (data_valid) begin
                        if (data_in == P3) begin
                            state    <= UNLOCKED;
                            unlocked <= 1;
                        end else begin
                            state <= ERROR_ST;
                        end
                    end
                end

                UNLOCKED: begin
                    unlocked <= 1;
                    error    <= 0;
                    // Stay unlocked; send 'R' (0x52) to reset/relock
                    if (data_valid && data_in == 8'h52) begin
                        state    <= IDLE;
                        unlocked <= 0;
                    end
                end

                ERROR_ST: begin
                    error    <= 1;
                    unlocked <= 0;
                    // Auto-reset after receiving any char in error state
                    if (data_valid)
                        state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
