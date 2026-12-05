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
