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
        if ({chars, done, small_chars, small_done} !== '0)
            $fatal(1, "[Initial reset] full/small BCD = %h/%h, done = %b/%b, expected all zero",
                   chars, small_chars, done, small_done);
        @(negedge clk); rst = 0;
        for (int visited = 1; visited <= 65536; visited++) begin
            @(posedge clk); #1;
            if (small_done !== (visited >= 16) || done !== (visited == 65536))
                $fatal(1, "[Finish after the last candidate] candidate %0d, full/small done = %b/%b, expected %b/%b",
                       visited, done, small_done, visited == 65536, visited >= 16);
            if (visited >= 16 && small_chars !== 16'h0002)
                $fatal(1, "[Simplified maximum] BCD = %h, expected 0002", small_chars);
            if (visited == 1 && chars !== 16'h0000)
                $fatal(1, "[First candidate] BCD = %h, expected 0000", chars);
        end
        if (chars !== 16'h0056)
            $fatal(1, "[Full maximum] BCD = %h, expected 0056", chars);
        repeat (3) begin
            @(posedge clk); #1;
            if (done !== 1'b1 || chars !== 16'h0056)
                $fatal(1, "[Hold the finished result] done/BCD = %b/%h, expected 1/0056", done, chars);
        end
        @(negedge clk); rst = 1; #1;
        if (done !== 1'b1)
            $fatal(1, "[Synchronous reset before rising edge] done = %b, expected 1", done);
        @(posedge clk); #1;
        if (done !== 1'b0 || chars !== 16'h0000)
            $fatal(1, "[Restart search after reset] done/BCD = %b/%h, expected 0/0000", done, chars);
        $display("PASS 11210-A");
        $finish;
    end
endmodule
