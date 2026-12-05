`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 0;
    wire [3:0] DIGIT;
    wire [6:0] DISPLAY;
    logic [3:0] seen = '0;
    logic [6:0] expected;
    always #5 clk = ~clk;
    exam2_A dut (.*);

    initial begin
        #1 rst = 1;
        repeat (3) @(negedge clk);
        rst = 0;
        repeat (65536) @(negedge clk);
        repeat (4 * 65536 + 1) begin
            @(negedge clk);
            case (DIGIT)
                4'b1110: begin expected = 7'b0000010; seen[0] = 1; end // 6
                4'b1101: begin expected = 7'b0010010; seen[1] = 1; end // 5
                4'b1011: begin expected = 7'b1000000; seen[2] = 1; end // 0
                4'b0111: begin expected = 7'b1000000; seen[3] = 1; end // 0
                default: expected = 'x;
            endcase
            if (expected !== 7'bxxxxxxx && DISPLAY !== expected)
                $fatal(1, "[Full optimization result 0056] DIGIT=%b DISPLAY=%b, expected %b",
                       DIGIT, DISPLAY, expected);
            if (&seen) begin
                $display("PASS 11210-A");
                $finish;
            end
        end
        $fatal(1, "[Seven-segment scan] observed digit mask=%b, expected 1111", seen);
    end
endmodule
