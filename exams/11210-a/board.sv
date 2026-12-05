`timescale 1ns/1ps
`default_nettype none

module exam2_A (
    input  wire clk, rst,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY
);
    logic [6:0] maximum;
    logic [15:0] chars;

    max_core core (.clk(clk), .rst(rst), .maximum(maximum), .done());
    exam_bcd decimal_display (.value(maximum), .chars(chars));
    exam_sevenseg scan (.clk(clk), .rst(rst), .chars(chars), .blank(1'b0),
                        .DIGIT(DIGIT), .DISPLAY(DISPLAY));
endmodule

`default_nettype wire
