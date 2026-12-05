// <Student_ID> <Name>
`timescale 1ns/1ps

module exam2_B(
    input logic clk,
    input logic rst,
    input logic en,
    inout wire PS2_DATA,
    inout wire PS2_CLK,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY,
    output logic [15:0] led
);
`ifdef __ICARUS__
    // Icarus 的網頁模擬使用相同索引與鍵碼的 wire 陣列。
    wire [8:0] KEY_CODES [0:1];
    assign KEY_CODES[0] = 9'h014; // Left Ctrl
    assign KEY_CODES[1] = 9'h114; // Right Ctrl
`else
    parameter [8:0] KEY_CODES [0:1] = '{
        9'b0_0001_0100, //left Ctrl
        9'b1_0001_0100 // right Ctrl
    };
`endif

    logic sample_clk, en_level, en_pulse;
    logic [1:0] en_sync;
    logic [511:0] key_down;
    logic [8:0] last_change;
    logic key_valid;
    logic [1:0] ctrl_down, ctrl_previous;
    logic left_press, right_press;
    logic [15:0] nums;

    clock_divider #(.n(16)) button_clock (.clk(clk), .clk_div(sample_clk));
    debounce button_level (.pb(en), .clk(sample_clk), .pb_debounced(en_level));
    always_ff @(posedge clk) begin
        if (rst) en_sync <= '0;
        else     en_sync <= {en_sync[0], en_level};
    end
    one_pulse button_event (.pb_debounced(en_sync[1]), .clk(clk), .pb_one_pulse(en_pulse));

    KeyboardDecoder keyboard (
        .clk(clk), .rst(rst), .PS2_DATA(PS2_DATA), .PS2_CLK(PS2_CLK),
        .key_down(key_down), .last_change(last_change), .key_valid(key_valid)
    );
    assign ctrl_down = {key_down[KEY_CODES[1]], key_down[KEY_CODES[0]]};
    always_ff @(posedge clk) begin
        if (rst) ctrl_previous <= '0;
        else     ctrl_previous <= ctrl_down;
    end
    assign left_press = key_valid && last_change == KEY_CODES[0]
                        && ctrl_down[0] && !ctrl_previous[0];
    assign right_press = key_valid && last_change == KEY_CODES[1]
                         && ctrl_down[1] && !ctrl_previous[1];

    battle_core core (
        .clk(clk), .rst(rst), .en_pulse(en_pulse),
        .left_press(left_press), .right_press(right_press), .led(led), .chars(nums)
    );
    SevenSegment display_driver (
        .display(DISPLAY), .digit(DIGIT), .nums(nums), .rst(rst), .clk(clk)
    );

endmodule


// provided modules
module clock_divider #(parameter n=25) (clk, clk_div);
    input logic clk;
    output logic clk_div;

    logic [n-1:0] num = 0;
    wire [n-1:0] next_num;

    always_ff @(posedge clk) begin
        num <= next_num;
    end

    assign next_num = num + 1;
    assign clk_div = num[n-1];
endmodule


module debounce (pb, clk, pb_debounced);
    input logic pb;
    input logic clk;
    output logic pb_debounced;

    logic [3:0] shift_reg;

    always_ff @(posedge clk) begin
        shift_reg[3:1] <= shift_reg[2:0];
        shift_reg[0] <= pb;
    end

    assign pb_debounced = ((shift_reg == 4'b1111) ? 1'b1 : 1'b0);
endmodule


module one_pulse (pb_debounced, clk, pb_one_pulse);
    input logic pb_debounced;
    input logic clk;
    output logic pb_one_pulse;

    logic pb_debounced_delay;

    always_ff @(posedge clk) begin
        if(pb_debounced == 1'b1 && pb_debounced_delay == 1'b0) begin
            pb_one_pulse <= 1'b1;
        end else begin
            pb_one_pulse <= 1'b0;
        end
        pb_debounced_delay <= pb_debounced;
    end
endmodule


module SevenSegment(
    output logic [6:0] display,
    output logic [3:0] digit,
    input wire [15:0] nums, // four 4-bits BCD number
    input wire rst,
    input wire clk  // input logic 100Mhz clock
);

    logic [15:0] clk_divider;
    logic [3:0] display_num;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            clk_divider <= '0;
        end else begin
            clk_divider <= clk_divider + 1'b1;
        end
    end

    always_ff @(posedge clk_divider[15], posedge rst) begin
        if (rst) begin
            display_num <= 4'b0000;
            digit <= 4'b1111;
        end else begin
            case (digit)
                4'b1110 : begin
                        display_num <= nums[7:4];
                        digit <= 4'b1101;
                    end
                4'b1101 : begin
                        display_num <= nums[11:8];
                        digit <= 4'b1011;
                    end
                4'b1011 : begin
                        display_num <= nums[15:12];
                        digit <= 4'b0111;
                    end
                4'b0111 : begin
                        display_num <= nums[3:0];
                        digit <= 4'b1110;
                    end
                default : begin
                        display_num <= nums[3:0];
                        digit <= 4'b1110;
                    end
            endcase
        end
    end

    always_comb begin
        case (display_num)
            0 : display = 7'b1000000;    //0000
            1 : display = 7'b1111001;   //0001
            2 : display = 7'b0100100;   //0010
            3 : display = 7'b0110000;   //0011
            4 : display = 7'b0011001;   //0100
            5 : display = 7'b0010010;   //0101
            6 : display = 7'b0000010;   //0110
            7 : display = 7'b1111000;   //0111
            8 : display = 7'b0000000;   //1000
            9 : display = 7'b0010000;    //1001
            default : display = 7'b1111111;
        endcase
    end

endmodule


module KeyboardDecoder(
    input wire rst,
    input wire clk,
    inout wire PS2_DATA,
    inout wire PS2_CLK,
    output logic [511:0] key_down,
    output wire [8:0] last_change,
    output logic key_valid
);

    parameter [1:0] INIT            = 2'b00;
    parameter [1:0] WAIT_FOR_SIGNAL = 2'b01;
    parameter [1:0] GET_SIGNAL_DOWN = 2'b10;
    parameter [1:0] WAIT_RELEASE    = 2'b11;

    parameter [7:0] IS_INIT            = 8'hAA;
    parameter [7:0] IS_EXTEND        = 8'hE0;
    parameter [7:0] IS_BREAK        = 8'hF0;

    logic [9:0] key;        // key = {been_extend, been_break, key_in}
    logic [1:0] state;
    logic been_ready, been_extend, been_break;

    wire [7:0] key_in;
    wire is_extend;
    wire is_break;
    wire valid;
    wire err;
    wire pulse_been_ready;

    wire [511:0] key_decode = 512'b1 << last_change;
    assign last_change = {key[9], key[7:0]};

    KeyboardCtrl inst (
        .key_in(key_in),
        .is_extend(is_extend),
        .is_break(is_break),
        .valid(valid),
        .err(err),
        .PS2_DATA(PS2_DATA),
        .PS2_CLK(PS2_CLK),
        .rst(rst),
        .clk(clk)
    );

    one_pulse op (
        .pb_one_pulse(pulse_been_ready),
        .pb_debounced(been_ready),
        .clk(clk)
    );

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            state <= INIT;
            been_ready  <= 1'b0;
            been_extend <= 1'b0;
            been_break  <= 1'b0;
            key <= 10'b0_0_0000_0000;
        end else begin
            state <= state;
            been_ready  <= been_ready;
            been_extend <= (is_extend) ? 1'b1 : been_extend;
            been_break  <= (is_break ) ? 1'b1 : been_break;
            key <= key;
            case (state)
                INIT : begin
                        if (key_in == IS_INIT) begin
                            state <= WAIT_FOR_SIGNAL;
                            been_ready  <= 1'b0;
                            been_extend <= 1'b0;
                            been_break  <= 1'b0;
                            key <= 10'b0_0_0000_0000;
                        end else begin
                            state <= INIT;
                        end
                    end
                WAIT_FOR_SIGNAL : begin
                        if (valid == 0) begin
                            state <= WAIT_FOR_SIGNAL;
                            been_ready <= 1'b0;
                        end else begin
                            state <= GET_SIGNAL_DOWN;
                        end
                    end
                GET_SIGNAL_DOWN : begin
                        state <= WAIT_RELEASE;
                        key <= {been_extend, been_break, key_in};
                        been_ready  <= 1'b1;
                    end
                WAIT_RELEASE : begin
                        if (valid == 1) begin
                            state <= WAIT_RELEASE;
                        end else begin
                            state <= WAIT_FOR_SIGNAL;
                            been_extend <= 1'b0;
                            been_break  <= 1'b0;
                        end
                    end
                default : begin
                        state <= INIT;
                        been_ready  <= 1'b0;
                        been_extend <= 1'b0;
                        been_break  <= 1'b0;
                        key <= 10'b0_0_0000_0000;
                    end
            endcase
        end
    end

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            key_valid <= 1'b0;
            key_down <= '0;
        end else if (key_decode[last_change] && pulse_been_ready) begin
            key_valid <= 1'b1;
            if (key[8] == 0) begin
                key_down <= key_down | key_decode;
            end else begin
                key_down <= key_down & (~key_decode);
            end
        end else begin
            key_valid <= 1'b0;
            key_down <= key_down;
        end
    end

endmodule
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
