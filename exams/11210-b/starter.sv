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
    logic [1:0] life1, life2;
    logic [31:0] path1, path2;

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
            // TODO 1: Start countdown and advance through six half-periods.
            // TODO 2: On BATTLE entry initialize both lives and clear the paths.
            // TODO 3: Insert press events, move both paths and apply hits.
            // TODO 4: Return to IDLE when either player's next life count is 0.
        end
    end

    always_comb begin
        led = 16'hFFFF;
        chars = 16'h0000;
        // TODO 5: Render countdown or battle based on the state.
    end
endmodule

`default_nettype wire
