`timescale 1ns/1ps

module tb;
    logic clk = 0, rst = 0, en_pulse = 0, number_valid = 0;
    logic [3:0] number = '0;
    logic [15:0] led, chars;
    logic blank;
    string test_case;
    always #5 clk = ~clk;
    lock_core #(.HALF_FLASH_CYCLES(2)) dut (.*);

    task automatic step(input logic en = 0, valid = 0, input logic [3:0] num = 0);
        @(negedge clk);
        {en_pulse, number_valid, number} = {en, valid, num};
        @(posedge clk); #1;
    endtask

    task automatic check(input logic [15:0] want_led, want_chars, input logic want_blank = 0);
        if ({led, chars, blank} !== {want_led, want_chars, want_blank})
            $fatal(1, "[%s] led/chars/blank = %h/%h/%b, expected %h/%h/%b",
                   test_case, led, chars, blank, want_led, want_chars, want_blank);
    endtask

    task automatic check_flash(input logic [15:0] result_chars);
        for (int phase = 0; phase < 5; phase++) begin
            repeat (2) begin
                check(16'h000F, result_chars, !phase[0]);
                step();
            end
        end
    endtask

    initial begin
        test_case = "Asynchronous reset before the first rising edge";
        #2; rst = 1;
        #1; check(16'hF000, 16'hEEEE); // Before the first posedge.
        @(negedge clk); rst = 0;
        test_case = "Enter SET and keep the latest four digits";
        step(1);       check(16'h0F00, 16'h0000);
        step(0, 1, 9);
        step(0, 1, 8);
        step(0, 1, 7);
        step(0, 1, 1); check(16'h0F00, 16'h9871);
        step(0, 1, 5); check(16'h0F00, 16'h8715);
        test_case = "Enter GUESS with a cleared guess and accept a digit";
        step(1);       check(16'h00F0, 16'h0000);
        step(0, 1, 8); check(16'h00F0, 16'h0008);
        test_case = "Wrong guess flashes zero";
        step(1);
        check_flash(16'h0000);
        test_case = "Return to GUESS and retain entered digits";
        check(16'h00F0, 16'h0008);
        step(0, 1, 7);
        step(0, 1, 1);
        step(0, 1, 5); check(16'h00F0, 16'h8715);
        test_case = "Correct guess flashes one";
        step(1);
        check_flash(16'h1111);
        test_case = "Return to INIT after success and clear the password";
        check(16'hF000, 16'hEEEE);
        step(1); check(16'h0F00, 16'h0000);
        test_case = "Asynchronous reset while in SET";
        #1; rst = 1;
        #1; check(16'hF000, 16'hEEEE);
        $display("PASS 11110-B");
        $finish;
    end
endmodule
