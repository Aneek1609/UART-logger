// ============================================================
// Testbench: tb_top
// Description: Full system simulation
//              Simulates UART byte transmission and FSM
// ============================================================
`timescale 1ns / 1ps

module tb_top;

    // ---- Clock & Reset ----
    reg clk   = 0;
    reg btnC  = 0;
    reg [15:0] sw = 16'h0;

    always #5 clk = ~clk; // 100MHz

    // ---- UART stimulus ----
    reg uart_rx = 1; // idle high

    // ---- DUT outputs ----
    wire        vga_hs, vga_vs;
    wire [3:0]  vga_r, vga_g, vga_b;
    wire [6:0]  seg;
    wire [3:0]  an;
    wire [15:0] led;

    // ---- DUT ----
    top uut (
        .clk          (clk),
        .btnC         (btnC),
        .uart_rxd_out (uart_rx),
        .vga_hs       (vga_hs),
        .vga_vs       (vga_vs),
        .vga_r        (vga_r),
        .vga_g        (vga_g),
        .vga_b        (vga_b),
        .seg          (seg),
        .an           (an),
        .led          (led),
        .sw           (sw)
    );

    // ---- UART byte sender task ----
    // 9600 baud = 104166ns per bit
    localparam BIT_PERIOD = 104166;

    task send_byte;
        input [7:0] byte_val;
        integer i;
        begin
            // Start bit
            uart_rx = 0;
            #BIT_PERIOD;
            // Data bits (LSB first)
            for (i = 0; i < 8; i = i + 1) begin
                uart_rx = byte_val[i];
                #BIT_PERIOD;
            end
            // Stop bit
            uart_rx = 1;
            #BIT_PERIOD;
            // Inter-byte gap
            #(BIT_PERIOD * 2);
        end
    endtask

    integer test_pass = 0;
    integer test_fail = 0;

    // ---- Main stimulus ----
    initial begin
        $display("==============================================");
        $display("  UART Secure Data Logger - Simulation Start  ");
        $display("==============================================");

        // Reset
        btnC = 1;
        #200;
        btnC = 0;
        #1000;

        $display("[%0t] Reset released. System in IDLE state.", $time);

        // ---- Test 1: Wrong password ----
        $display("[%0t] TEST 1: Sending wrong password 'WXYZ'", $time);
        send_byte(8'h57); // 'W'
        send_byte(8'h58); // 'X'
        send_byte(8'h59); // 'Y'
        send_byte(8'h5A); // 'Z'

        #(BIT_PERIOD * 3);
        if (uut.u_fsm.unlocked == 0 && uut.u_fsm.error == 1) begin
            $display("[%0t] PASS: Wrong password → ERROR state. LED[3]=%b", $time, led[3]);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: Expected error state.", $time);
            test_fail = test_fail + 1;
        end

        // Clear error with any char
        send_byte(8'h20); // space
        #(BIT_PERIOD * 3);
        $display("[%0t] Error cleared, back to IDLE.", $time);

        // ---- Test 2: Correct password "ABCD" ----
        $display("[%0t] TEST 2: Sending correct password 'ABCD'", $time);
        send_byte(8'h41); // 'A'
        #(BIT_PERIOD);
        send_byte(8'h42); // 'B'
        #(BIT_PERIOD);
        send_byte(8'h43); // 'C'
        #(BIT_PERIOD);
        send_byte(8'h44); // 'D'
        #(BIT_PERIOD * 5);

        if (uut.u_fsm.unlocked == 1) begin
            $display("[%0t] PASS: Password correct → UNLOCKED. LED[1]=%b", $time, led[1]);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: Expected UNLOCKED state. FSM=%0d", $time, uut.u_fsm.state);
            test_fail = test_fail + 1;
        end

        // ---- Test 3: Send data when unlocked ----
        $display("[%0t] TEST 3: Sending data 'Hello' while unlocked", $time);
        send_byte(8'h48); // 'H'
        send_byte(8'h65); // 'e'
        send_byte(8'h6C); // 'l'
        send_byte(8'h6C); // 'l'
        send_byte(8'h6F); // 'o'
        #(BIT_PERIOD * 5);

        if (uut.u_logger.data_count == 5) begin
            $display("[%0t] PASS: 5 bytes stored in BRAM. Count=%0d", $time, uut.u_logger.data_count);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: Expected 5 bytes. Got=%0d", $time, uut.u_logger.data_count);
            test_fail = test_fail + 1;
        end

        // ---- Test 4: Verify BRAM contents ----
        $display("[%0t] TEST 4: Checking BRAM contents...", $time);
        // Note: unlocked chars logged starting at addr 0
        // After "ABCD" + "Hello" - only "Hello" should be in BRAM (ABCD goes to FSM, logged only when unlocked)
        #100;
        $display("[%0t] BRAM[0]=%h (expect 48='H')", $time, uut.u_logger.bram[0]);
        $display("[%0t] BRAM[1]=%h (expect 65='e')", $time, uut.u_logger.bram[1]);
        $display("[%0t] BRAM[2]=%h (expect 6C='l')", $time, uut.u_logger.bram[2]);

        if (uut.u_logger.bram[0] == 8'h48) begin
            $display("[%0t] PASS: BRAM[0] = 'H' correct", $time);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: BRAM[0] = %h", $time, uut.u_logger.bram[0]);
            test_fail = test_fail + 1;
        end

        // ---- Test 5: Re-lock with 'R' ----
        $display("[%0t] TEST 5: Sending 'R' to re-lock", $time);
        send_byte(8'h52); // 'R'
        #(BIT_PERIOD * 5);

        if (uut.u_fsm.unlocked == 0) begin
            $display("[%0t] PASS: System re-locked.", $time);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: System still unlocked.", $time);
            test_fail = test_fail + 1;
        end

        // ---- Test 6: Check 7-seg shows IDLE state ----
        #1000;
        $display("[%0t] TEST 6: FSM state = %0d (expect 0=IDLE)", $time, uut.u_fsm.fsm_state);
        if (uut.u_fsm.fsm_state == 0) begin
            $display("[%0t] PASS: FSM back to IDLE after relock.", $time);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: FSM state = %0d", $time, uut.u_fsm.fsm_state);
            test_fail = test_fail + 1;
        end

        // ---- Test 7: Partial password (A, B, wrong) ----
        $display("[%0t] TEST 7: Partial correct then wrong 'ABX'", $time);
        send_byte(8'h41); // 'A'
        send_byte(8'h42); // 'B'
        send_byte(8'h58); // 'X' (wrong)
        #(BIT_PERIOD * 5);

        if (uut.u_fsm.error == 1) begin
            $display("[%0t] PASS: Partial wrong password → ERROR.", $time);
            test_pass = test_pass + 1;
        end else begin
            $display("[%0t] FAIL: Expected error. State=%0d", $time, uut.u_fsm.fsm_state);
            test_fail = test_fail + 1;
        end

        // ---- Summary ----
        #10000;
        $display("");
        $display("==============================================");
        $display("  SIMULATION COMPLETE");
        $display("  PASS: %0d   FAIL: %0d", test_pass, test_fail);
        $display("==============================================");

        $finish;
    end

    // ---- Waveform dump ----
    initial begin
        $dumpfile("tb_top.vcd");
        $dumpvars(0, tb_top);
    end

    // ---- Timeout watchdog ----
    initial begin
        #500_000_000; // 500ms simulation limit
        $display("TIMEOUT: Simulation exceeded time limit.");
        $finish;
    end

endmodule
