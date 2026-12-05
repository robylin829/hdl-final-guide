`timescale 1ns/1ps
`default_nettype none

// Receive-only adapter for the Basys 3 USB HID-to-PS/2 bridge.
module exam_ps2 #(
    parameter integer TIMEOUT_CYCLES = 200_000
) (
    input  wire clk, rst, ps2_clk, ps2_data,
    output logic key_valid, key_break,
    output logic [8:0] key_code
);
    localparam integer W = TIMEOUT_CYCLES <= 1 ? 1 : $clog2(TIMEOUT_CYCLES);
    (* ASYNC_REG = "TRUE" *) logic [1:0] clk_sync = '1, data_sync = '1;
    logic previous_clk;
    logic [3:0] bits_received;
    logic [8:0] payload; // {odd parity, data[7:0]}
    logic prefix_extended, prefix_break;
    logic [W-1:0] timeout_count;

    always_ff @(posedge clk) begin
        clk_sync  <= {clk_sync[0], ps2_clk};
        data_sync <= {data_sync[0], ps2_data};
        previous_clk <= clk_sync[1];
        key_valid <= 1'b0;

        if (rst) begin
            bits_received <= '0;
            timeout_count <= '0;
            prefix_extended <= 1'b0;
            prefix_break <= 1'b0;
            key_code <= '0;
            key_break <= 1'b0;
            payload <= '0;
        end else if (previous_clk && !clk_sync[1]) begin
            timeout_count <= '0;
            case (bits_received)
                4'd0: if (!data_sync[1]) bits_received <= 4'd1;
                4'd10: begin
                    bits_received <= '0;
                    if (data_sync[1] && (^payload)) begin
                        case (payload[7:0])
                            8'hE0: prefix_extended <= 1'b1;
                            8'hF0: prefix_break <= 1'b1;
                            default: begin
                                key_valid <= 1'b1;
                                key_code <= {prefix_extended, payload[7:0]};
                                key_break <= prefix_break;
                                prefix_extended <= 1'b0;
                                prefix_break <= 1'b0;
                            end
                        endcase
                    end else begin
                        prefix_extended <= 1'b0;
                        prefix_break <= 1'b0;
                    end
                end
                default: begin
                    payload <= {data_sync[1], payload[8:1]};
                    bits_received <= bits_received + 1'b1;
                end
            endcase
        end else if (bits_received != 0 || prefix_extended || prefix_break) begin
            if (timeout_count == W'(TIMEOUT_CYCLES - 1)) begin
                bits_received <= '0;
                prefix_extended <= 1'b0;
                prefix_break <= 1'b0;
                timeout_count <= '0;
            end else begin
                timeout_count <= timeout_count + 1'b1;
            end
        end
    end
endmodule

module exam_number_keys (
    input  wire clk, rst, key_valid, key_break,
    input  wire [8:0] key_code,
    output logic number_valid,
    output logic [3:0] number
);
    logic [9:0] held_top, held_pad;
    logic [3:0] decoded;
    logic keypad;

    always_comb begin
        keypad = 1'b0;
        case (key_code)
            9'h045: decoded = 4'd0;
            9'h016: decoded = 4'd1;
            9'h01E: decoded = 4'd2;
            9'h026: decoded = 4'd3;
            9'h025: decoded = 4'd4;
            9'h02E: decoded = 4'd5;
            9'h036: decoded = 4'd6;
            9'h03D: decoded = 4'd7;
            9'h03E: decoded = 4'd8;
            9'h046: decoded = 4'd9;
            9'h070: begin decoded = 4'd0; keypad = 1'b1; end
            9'h069: begin decoded = 4'd1; keypad = 1'b1; end
            9'h072: begin decoded = 4'd2; keypad = 1'b1; end
            9'h07A: begin decoded = 4'd3; keypad = 1'b1; end
            9'h06B: begin decoded = 4'd4; keypad = 1'b1; end
            9'h073: begin decoded = 4'd5; keypad = 1'b1; end
            9'h074: begin decoded = 4'd6; keypad = 1'b1; end
            9'h06C: begin decoded = 4'd7; keypad = 1'b1; end
            9'h075: begin decoded = 4'd8; keypad = 1'b1; end
            9'h07D: begin decoded = 4'd9; keypad = 1'b1; end
            default: decoded = 4'hF;
        endcase
    end

    assign number = decoded;
    assign number_valid = key_valid && !key_break && decoded <= 4'd9
                          && !(keypad ? held_pad[decoded] : held_top[decoded]);
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            held_top <= '0;
            held_pad <= '0;
        end else if (key_valid && decoded <= 4'd9) begin
            if (keypad) held_pad[decoded] <= !key_break;
            else        held_top[decoded] <= !key_break;
        end
    end
endmodule

module exam_ctrl_keys (
    input  wire clk, rst, key_valid, key_break,
    input  wire [8:0] key_code,
    output logic left_press, right_press
);
    logic left_held, right_held;

    assign left_press  = key_valid && key_code == 9'h014 && !key_break && !left_held;
    assign right_press = key_valid && key_code == 9'h114 && !key_break && !right_held;
    always_ff @(posedge clk) begin
        if (rst) begin
            left_held <= 1'b0;
            right_held <= 1'b0;
        end else if (key_valid) begin
            case (key_code)
                9'h014: left_held <= !key_break;
                9'h114: right_held <= !key_break;
                default: begin end
            endcase
        end
    end
endmodule

`default_nettype wire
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
`timescale 1ns/1ps
`default_nettype none

module battle_core #(
    parameter integer HALF_COUNT_CYCLES = 1 << 26,
    parameter integer MOVE_CYCLES = 1 << 24
) (
    input  wire clk, rst, en_pulse, left_press, right_press,
    output logic [15:0] led, chars
);
    localparam integer CW = HALF_COUNT_CYCLES <= 1 ? 1 : $clog2(HALF_COUNT_CYCLES);
    localparam integer MW = MOVE_CYCLES <= 1 ? 1 : $clog2(MOVE_CYCLES);
    typedef enum logic [1:0] {IDLE, COUNTDOWN, BATTLE} state_t;
    state_t state;
    logic [CW-1:0] count_clock;
    logic [MW-1:0] move_clock;
    logic [2:0] count_phase;
    logic [1:0] life1, life2, life1_next, life2_next;
    // Two bits per LED, storing 0, 1 or 2+ projectiles from each player.
    logic [31:0] path1, path2, path1_next, path2_next;
    logic move_tick;

    assign move_tick = move_clock == MW'(MOVE_CYCLES - 1);
    always_comb begin
        path1_next = path1;
        path2_next = path2;
        life1_next = life1;
        life2_next = life2;
        if (move_tick) begin
            // The target is hit on the tick that would move onto its end LED.
            life1_next = life1 > path2[29:28] ? life1 - path2[29:28] : 2'd0;
            life2_next = life2 > path1[3:2] ? life2 - path1[3:2] : 2'd0;
            path1_next = {2'b00, path1[31:4], 2'b00};
            path2_next = {2'b00, path2[27:0], 2'b00};
        end
        if (left_press && path1_next[31:30] < 2'd2)
            path1_next[31:30] = path1_next[31:30] + 1'b1;
        if (right_press && path2_next[1:0] < 2'd2)
            path2_next[1:0] = path2_next[1:0] + 1'b1;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            count_clock <= '0;
            move_clock <= '0;
            count_phase <= '0;
            life1 <= '0;
            life2 <= '0;
            path1 <= '0;
            path2 <= '0;
        end else begin
            case (state)
                IDLE: if (en_pulse) begin
                    count_clock <= '0;
                    count_phase <= '0;
                    state <= COUNTDOWN;
                end
                COUNTDOWN: begin
                    if (count_clock == CW'(HALF_COUNT_CYCLES - 1)) begin
                        count_clock <= '0;
                        if (count_phase == 3'd5) begin
                            move_clock <= '0;
                            life1 <= 2'd2;
                            life2 <= 2'd2;
                            path1 <= '0;
                            path2 <= '0;
                            state <= BATTLE;
                        end else begin
                            count_phase <= count_phase + 1'b1;
                        end
                    end else begin
                        count_clock <= count_clock + 1'b1;
                    end
                end
                BATTLE: begin
                    move_clock <= move_tick ? '0 : move_clock + 1'b1;
                    path1 <= path1_next;
                    path2 <= path2_next;
                    life1 <= life1_next;
                    life2 <= life2_next;
                    if (life1_next == 0 || life2_next == 0) state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end

    always_comb begin
        led = 16'hFFFF;
        chars = 16'h0000;
        case (state)
            COUNTDOWN: begin
                led = {16{count_phase[0]}};
                chars = {12'b0, (4'd3 - {2'b00, count_phase[2:1]})};
            end
            BATTLE: begin
                chars = {6'b0, life1, 6'b0, life2};
                for (int i = 0; i < 16; i++)
                    led[i] = (|path1[2*i +: 2]) || (|path2[2*i +: 2]);
            end
            default: begin end
        endcase
    end
endmodule

`default_nettype wire
