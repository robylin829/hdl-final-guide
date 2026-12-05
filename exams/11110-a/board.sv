`timescale 1ns/1ps
`default_nettype none

module exam2_A (
    input  wire clk, btnC, btnU, btnR,
    input  wire [15:0] sw,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY,
    output logic [15:0] led
);
    (* ASYNC_REG = "TRUE" *) logic [15:0] sw_meta = '0, sw_sync = '0;
    logic invert, all_on, rotate_right;
    logic [15:0] chars;

    always_ff @(posedge clk) begin
        sw_meta <= sw;
        sw_sync <= sw_meta;
    end

    exam_button center (.clk(clk), .rst(1'b0), .pin(btnC), .level(invert), .pressed());
    exam_button up     (.clk(clk), .rst(1'b0), .pin(btnU), .level(all_on), .pressed());
    exam_button right  (.clk(clk), .rst(1'b0), .pin(btnR), .level(rotate_right), .pressed());
    led_core core (.sw(sw_sync), .invert(invert), .all_on(all_on),
                   .rotate_right(rotate_right), .led(led), .chars(chars));
    exam_sevenseg scan (.clk(clk), .rst(1'b0), .chars(chars), .blank(1'b0),
                        .DIGIT(DIGIT), .DISPLAY(DISPLAY));
endmodule

`default_nettype wire
