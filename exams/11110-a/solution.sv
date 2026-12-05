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
        if      (all_on)       led = 16'hFFFF;
        else if (invert)       led = ~sw;
        else if (rotate_right) led = {sw[0], sw[15:1]};
        else                   led = sw;

        lit = '0;
        for (int i = 0; i < 16; i++)
            lit = lit + {4'b0, led[i]};
    end

    exam_bcd decimal_display (.value({2'b0, lit}), .chars(chars));
endmodule

`default_nettype wire
