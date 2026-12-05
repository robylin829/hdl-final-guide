`timescale 1ns/1ps

module tb;
    logic [15:0] sw, led, chars;
    logic invert, all_on, rotate_right;
    led_core dut (.*);

    task automatic check(input string test_case, input logic [15:0] want_led, want_chars);
        #1;
        if ({led, chars} !== {want_led, want_chars})
            $fatal(1, "[%s] led/chars = %h/%h, expected %h/%h",
                   test_case, led, chars, want_led, want_chars);
    endtask

    initial begin
        {invert, all_on, rotate_right} = '0;
        sw = 16'h0000; check("All switches off", 16'h0000, 16'h0000);
        sw = 16'h001F; check("Switch pass-through and five lit LEDs", 16'h001F, 16'h0005);
        invert = 1; check("Invert held", 16'hFFE0, 16'h0011);
        invert = 0; check("Invert released", 16'h001F, 16'h0005);
        all_on = 1; check("All-on held", 16'hFFFF, 16'h0016);
        all_on = 0; check("All-on released", 16'h001F, 16'h0005);
        sw = 16'h0003;
        rotate_right = 1; check("Rotate right with wraparound", 16'h8001, 16'h0002);
        check("Held rotate button keeps one rotation", 16'h8001, 16'h0002);
        rotate_right = 0; check("Rotate released", 16'h0003, 16'h0002);
        $display("PASS 11110-A");
        $finish;
    end
endmodule
