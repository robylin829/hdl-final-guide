`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 1;
    logic [6:0] maximum, small_max;
    logic done, small_done;
    logic [15:0] chars, small_chars;
    always #5 clk = ~clk;
    max_core full_size (.clk(clk), .rst(rst), .maximum(maximum), .done(done));
    max_core #(.N(4), .SPLIT(2)) small_size (
        .clk(clk), .rst(rst), .maximum(small_max), .done(small_done)
    );
    exam_bcd decimal_display (.value(maximum), .chars(chars));
    exam_bcd small_display (.value(small_max), .chars(small_chars));

    initial begin
        @(posedge clk); #1;
        if ({chars, done, small_chars, small_done} !== '0) $fatal(1, "Reset");
        @(negedge clk); rst = 0;
        for (int visited = 1; visited <= 65536; visited++) begin
            @(posedge clk); #1;
            if (small_done !== (visited >= 16) || done !== (visited == 65536))
                $fatal(1, "done at candidate %0d", visited);
            if (visited >= 16 && small_chars !== 16'h0002)
                $fatal(1, "Simplified BCD = %h, expected 0002", small_chars);
            if (visited == 1 && chars !== 16'h0000)
                $fatal(1, "Mask zero must score zero");
        end
        if (chars !== 16'h0056) $fatal(1, "Full BCD = %h, expected 0056", chars);
        repeat (3) begin
            @(posedge clk); #1;
            if (!done || chars !== 16'h0056) $fatal(1, "Result must hold");
        end
        @(negedge clk); rst = 1; #1;
        if (!done) $fatal(1, "Reset changed state before posedge");
        @(posedge clk); #1;
        if (done || chars !== 16'h0000) $fatal(1, "Reset must restart search");
        $display("PASS 11210-A");
        $finish;
    end
endmodule
