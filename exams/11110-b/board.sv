`timescale 1ns/1ps
`default_nettype none

module exam2_B (
    input  wire clk, rst, en,
    inout  wire PS2_DATA, PS2_CLK,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY,
    output logic [15:0] led
);
    logic en_pulse, key_valid, key_break, number_valid, blank;
    logic [8:0] key_code;
    logic [3:0] number;
    logic [15:0] chars;

    assign PS2_DATA = 1'bz;
    assign PS2_CLK = 1'bz;

    exam_button advance (.clk(clk), .rst(rst), .pin(en), .level(), .pressed(en_pulse));
    exam_ps2 keyboard (.clk(clk), .rst(rst), .ps2_clk(PS2_CLK), .ps2_data(PS2_DATA),
                       .key_valid(key_valid), .key_break(key_break), .key_code(key_code));
    exam_number_keys numbers (.clk(clk), .rst(rst), .key_valid(key_valid), .key_break(key_break),
                               .key_code(key_code), .number_valid(number_valid), .number(number));
    lock_core core (.clk(clk), .rst(rst), .en_pulse(en_pulse), .number_valid(number_valid),
                    .number(number), .led(led), .chars(chars), .blank(blank));
    exam_sevenseg scan (.clk(clk), .rst(rst), .chars(chars), .blank(blank),
                        .DIGIT(DIGIT), .DISPLAY(DISPLAY));
endmodule

`default_nettype wire
