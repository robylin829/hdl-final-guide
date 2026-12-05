`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 1, en_pulse = 0, left_press = 0, right_press = 0;
    logic [15:0] led, chars;
    string test_case;
    always #5 clk = ~clk;
    battle_core #(.HALF_COUNT_CYCLES(2), .MOVE_CYCLES(4)) dut (.*);

    task automatic step(input logic en = 0, left = 0, right = 0);
        @(negedge clk);
        {en_pulse, left_press, right_press} = {en, left, right};
        @(posedge clk); #1;
    endtask

    task automatic check(input logic [15:0] want_led, want_chars);
        if ({led, chars} !== {want_led, want_chars})
            $fatal(1, "[%s] led/chars = %h/%h, expected %h/%h",
                   test_case, led, chars, want_led, want_chars);
    endtask

    task automatic start_round;
        step(1);
        for (int half = 0; half < 6; half++) begin
            test_case = $sformatf("Countdown half-period %0d", half + 1);
            repeat (2) begin
                check(half[0] ? 16'hFFFF : 16'h0000, 16'(3 - half/2));
                step();
            end
        end
        test_case = "Enter BATTLE with two lives on each side";
        check(16'h0000, 16'h0202);
    endtask

    initial begin
        test_case = "Reset enters IDLE";
        @(posedge clk); #1; check(16'hFFFF, 16'h0000);
        @(negedge clk); rst = 0;
        start_round();
        test_case = "Fire from both ends";
        step(0, 1, 1); check(16'h8001, 16'h0202);
        repeat (3) step();
        test_case = "Both lights move one step";
        check(16'h4002, 16'h0202);
        for (int position = 2; position <= 14; position++) begin
            test_case = $sformatf("Both lights move, step %0d", position);
            repeat (4) step();
            check((16'h8000 >> position) | (16'h0001 << position), 16'h0202);
        end
        repeat (3) step();
        test_case = "Simultaneous hit on each side and a new launch";
        step(0, 1, 0); check(16'h8000, 16'h0101); // New launch on the hit tick.
        repeat (60) step();
        test_case = "Return to IDLE when a player loses both lives";
        check(16'hFFFF, 16'h0000);

        start_round();
        test_case = "Two shots from one side occupy the same LED";
        step(0, 0, 1);
        step();
        step(0, 0, 1); check(16'h0001, 16'h0202);
        repeat (56) step();
        check(16'h4000, 16'h0202);
        step();
        test_case = "Two shots on one LED both count on arrival";
        check(16'hFFFF, 16'h0000); // Both shots at one LED count.
        $display("PASS 11210-B");
        $finish;
    end
endmodule
