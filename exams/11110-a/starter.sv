`timescale 1ns/1ps
`default_nettype none

module led_core (
    input  wire [15:0] sw,
    input  wire invert, all_on, rotate_right,
    output logic [15:0] led,
    output logic [15:0] chars
);
    logic [4:0] lit;
    always_comb begin
        led = sw;
        lit = '0;
        // TODO 1: Select the LED pattern from the three button levels.
        // TODO 2: Count the set bits of the selected pattern.
    end

    exam_bcd decimal_display (.value({2'b0, lit}), .chars(chars));
endmodule

`default_nettype wire
