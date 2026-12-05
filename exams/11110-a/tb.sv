`timescale 1ns/1ps

module tb;
    logic [15:0] sw, led, chars;
    logic invert, all_on, rotate_right;
    led_core dut (.*);

    task automatic check(input logic [15:0] want_led, want_chars);
        #1;
        if ({led, chars} !== {want_led, want_chars})
            $fatal(1, "led/chars = %h/%h, expected %h/%h", led, chars, want_led, want_chars);
    endtask

    initial begin
        {invert, all_on, rotate_right} = '0;
        sw = 16'h0000; check(16'h0000, 16'h0000);
        sw = 16'h001F; check(16'h001F, 16'h0005);
        invert = 1; check(16'hFFE0, 16'h0011);
        invert = 0; check(16'h001F, 16'h0005);
        all_on = 1; check(16'hFFFF, 16'h0016);
        all_on = 0; check(16'h001F, 16'h0005);
        sw = 16'h0003;
        rotate_right = 1; check(16'h8001, 16'h0002);
        check(16'h8001, 16'h0002); // A held button does not rotate repeatedly.
        rotate_right = 0; check(16'h0003, 16'h0002);
        $display("PASS 11110-A");
        $finish;
    end
endmodule
