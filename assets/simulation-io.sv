`timescale 1ns/1ps
`default_nettype none

// STABLE_CYCLES is the number of consecutive samples needed after synchronizing.
module exam_button #(
    parameter integer STABLE_CYCLES = 100_000
) (
    input  wire clk, rst, pin,
    output wire level, pressed
);
    localparam integer W = STABLE_CYCLES <= 1 ? 1 : $clog2(STABLE_CYCLES);
    (* ASYNC_REG = "TRUE" *) logic [1:0] sync_pipe = '0;
    logic [W-1:0] count = '0;
    logic stable_level = 1'b0, press_pulse = 1'b0;
    assign level = stable_level;
    assign pressed = press_pulse;

    always_ff @(posedge clk) begin
        sync_pipe <= {sync_pipe[0], pin};
        press_pulse <= 1'b0;
        if (rst) begin
            stable_level <= 1'b0;
            count <= '0;
        end else if (sync_pipe[1] == stable_level) begin
            count <= '0;
        end else if (count == W'(STABLE_CYCLES - 1)) begin
            stable_level <= sync_pipe[1];
            press_pulse <= sync_pipe[1];
            count <= '0;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule

// Rightmost character first. Hex E = dash, other non-BCD values = blank.
module exam_sevenseg #(
    parameter integer SCAN_CYCLES = 65_536
) (
    input  wire clk, rst,
    input  wire [15:0] chars,
    input  wire blank,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY
);
    localparam integer W = SCAN_CYCLES <= 1 ? 1 : $clog2(SCAN_CYCLES);
    logic [W-1:0] count = '0;
    logic [1:0] position = '0;
    logic [3:0] glyph;

    always_ff @(posedge clk) begin
        if (rst) begin
            count <= '0;
            position <= '0;
        end else if (count == W'(SCAN_CYCLES - 1)) begin
            count <= '0;
            position <= position + 1'b1;
        end else begin
            count <= count + 1'b1;
        end
    end

    always_comb begin
        glyph = chars[4 * position +: 4];
        DIGIT = blank ? 4'b1111 : ~(4'b0001 << position);
        case (glyph) // Active low, {g,f,e,d,c,b,a}.
            4'd0: DISPLAY = 7'b1000000;
            4'd1: DISPLAY = 7'b1111001;
            4'd2: DISPLAY = 7'b0100100;
            4'd3: DISPLAY = 7'b0110000;
            4'd4: DISPLAY = 7'b0011001;
            4'd5: DISPLAY = 7'b0010010;
            4'd6: DISPLAY = 7'b0000010;
            4'd7: DISPLAY = 7'b1111000;
            4'd8: DISPLAY = 7'b0000000;
            4'd9: DISPLAY = 7'b0010000;
            4'hE: DISPLAY = 7'b0111111;
            default: DISPLAY = 7'b1111111;
        endcase
        if (blank) DISPLAY = 7'b1111111;
    end
endmodule

module exam_bcd (
    input  wire [6:0] value,
    output logic [15:0] chars
);
    assign chars = {4'd0, 4'(value / 100), 4'((value / 10) % 10), 4'(value % 10)};
endmodule

`default_nettype wire
