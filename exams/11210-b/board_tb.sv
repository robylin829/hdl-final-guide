`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 0, en = 0;
    tri1 PS2_DATA, PS2_CLK;
    wire [3:0] DIGIT;
    wire [6:0] DISPLAY;
    wire [15:0] led;
    logic [3:0] seen = '0;
    logic saw_three = 0;
    always #5 clk = ~clk;
    exam2_B dut (.*);

    initial begin
        #1 rst = 1;
        @(negedge clk);
        if (led !== 16'hffff)
            $fatal(1, "[Reset to IDLE] led=%h, expected ffff", led);
        rst = 0;
        for (int tick = 0; tick <= 4 * 65536 && !(&seen); tick++) begin
            @(negedge clk);
            if (led !== 16'hffff)
                $fatal(1, "[Stay in IDLE without en] led=%h, expected ffff", led);
            case (DIGIT)
                4'b1110: seen[0] = 1;
                4'b1101: seen[1] = 1;
                4'b1011: seen[2] = 1;
                4'b0111: seen[3] = 1;
                default: ;
            endcase
            if ((DIGIT === 4'b1110 || DIGIT === 4'b1101 ||
                 DIGIT === 4'b1011 || DIGIT === 4'b0111) && DISPLAY !== 7'b1000000)
                $fatal(1, "[IDLE displays 0000] DIGIT=%b DISPLAY=%b, expected 1000000", DIGIT, DISPLAY);
        end
        if (!(&seen))
            $fatal(1, "[IDLE seven-segment scan] observed digit mask=%b, expected 1111", seen);

        // Allow slower button debouncers while staying below the first
        // half-second COUNTDOWN interval of the 100 MHz board clock.
        en = 1;
        for (int tick = 0; tick < (1 << 22) && led !== 16'h0000; tick++)
            @(negedge clk);
        if (led !== 16'h0000)
            $fatal(1, "[en starts COUNTDOWN] led=%h, expected 0000 within 4194304 clocks", led);
        en = 0;
        for (int tick = 0; tick <= 4 * 65536 && !saw_three; tick++) begin
            @(negedge clk);
            saw_three = DIGIT === 4'b1110 && DISPLAY === 7'b0110000;
        end
        if (!saw_three)
            $fatal(1, "[COUNTDOWN displays 3] ones digit did not scan code 0110000");

        rst = 1;
        @(negedge clk);
        if (led !== 16'hffff)
            $fatal(1, "[Reset during COUNTDOWN returns to IDLE] led=%h, expected ffff", led);
        $display("PASS 11210-B");
        $finish;
    end
endmodule
