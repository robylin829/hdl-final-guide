`timescale 1ns/1ps
`default_nettype none

module exam2_B (
    input  wire clk, rst, en,
    inout  wire PS2_CLK, PS2_DATA,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY,
    output logic [15:0] led
);
    logic en_pulse, key_valid, key_break, left_press, right_press;
    logic [8:0] key_code;
    logic [15:0] chars;

    assign PS2_DATA = 1'bz;
    assign PS2_CLK = 1'bz;

    exam_button start (.clk(clk), .rst(rst), .pin(en), .level(), .pressed(en_pulse));
    exam_ps2 keyboard (.clk(clk), .rst(rst), .ps2_clk(PS2_CLK), .ps2_data(PS2_DATA),
                       .key_valid(key_valid), .key_break(key_break), .key_code(key_code));
    exam_ctrl_keys controls (.clk(clk), .rst(rst), .key_valid(key_valid), .key_break(key_break),
                             .key_code(key_code), .left_press(left_press), .right_press(right_press));
    battle_core core (.clk(clk), .rst(rst), .en_pulse(en_pulse), .left_press(left_press),
                      .right_press(right_press), .led(led), .chars(chars));
    exam_sevenseg scan (.clk(clk), .rst(rst), .chars(chars), .blank(1'b0),
                        .DIGIT(DIGIT), .DISPLAY(DISPLAY));
endmodule

`default_nettype wire
