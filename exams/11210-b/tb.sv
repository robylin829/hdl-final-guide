`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 1, en_pulse = 0, left_press = 0, right_press = 0;
    logic [15:0] led, chars;
    always #5 clk = ~clk;
    battle_core #(.HALF_COUNT_CYCLES(2), .MOVE_CYCLES(4)) dut (.*);

    task automatic step(input logic en = 0, left = 0, right = 0);
        @(negedge clk);
        {en_pulse, left_press, right_press} = {en, left, right};
        @(posedge clk); #1;
    endtask

    task automatic check(input logic [15:0] want_led, want_chars);
        if ({led, chars} !== {want_led, want_chars})
            $fatal(1, "led/chars = %h/%h, expected %h/%h", led, chars, want_led, want_chars);
    endtask

    task automatic start_round;
        step(1);
        for (int half = 0; half < 6; half++) begin
            repeat (2) begin
                check(half[0] ? 16'hFFFF : 16'h0000, 16'(3 - half/2));
                step();
            end
        end
        check(16'h0000, 16'h0202);
    endtask

    initial begin
        @(posedge clk); #1; check(16'hFFFF, 16'h0000);
        @(negedge clk); rst = 0;
        start_round();
        step(0, 1, 1); check(16'h8001, 16'h0202);
        repeat (3) step();
        check(16'h4002, 16'h0202);
        for (int position = 2; position <= 14; position++) begin
            repeat (4) step();
            check((16'h8000 >> position) | (16'h0001 << position), 16'h0202);
        end
        repeat (3) step();
        step(0, 1, 0); check(16'h8000, 16'h0101); // New launch on the hit tick.
        repeat (60) step();
        check(16'hFFFF, 16'h0000);

        start_round();
        step(0, 0, 1);
        step();
        step(0, 0, 1); check(16'h0001, 16'h0202);
        repeat (56) step();
        check(16'h4000, 16'h0202);
        step();
        check(16'hFFFF, 16'h0000); // Both shots at one LED count.
        $display("PASS 11210-B");
        $finish;
    end
endmodule
