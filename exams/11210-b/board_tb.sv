`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 0, en = 0;
    tri1 PS2_DATA, PS2_CLK;
    wire [3:0] DIGIT;
    wire [6:0] DISPLAY;
    wire [15:0] led;
    logic [3:0] seen = '0;
    always #5 clk = ~clk;
    exam2_B dut (.*);

    initial begin
        #1 rst = 1;
        @(negedge clk);
        if (led !== 16'hffff)
            $fatal(1, "[Reset to IDLE] led=%h, expected ffff", led);
        rst = 0;
        repeat (4 * 65536 + 1) begin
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
            if (&seen) begin
                $display("PASS 11210-B");
                $finish;
            end
        end
        $fatal(1, "[IDLE seven-segment scan] observed digit mask=%b, expected 1111", seen);
    end
endmodule
