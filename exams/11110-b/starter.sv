`timescale 1ns/1ps
`default_nettype none

module lock_core #(
    parameter integer HALF_FLASH_CYCLES = 1 << 24
) (
    input  wire clk, rst, en_pulse, number_valid,
    input  wire [3:0] number,
    output logic [15:0] led, chars,
    output logic blank
);
    localparam integer W = HALF_FLASH_CYCLES <= 1 ? 1 : $clog2(HALF_FLASH_CYCLES);
    typedef enum logic [1:0] {INIT, SET, GUESS, CHECK} state_t;
    state_t state;
    logic [15:0] password, guess;
    logic [W-1:0] flash_count;
    logic [2:0] phase;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= INIT;
            password <= '0;
            guess <= '0;
            flash_count <= '0;
            phase <= '0;
        end else begin
            // TODO 1: Use en_pulse for INIT -> SET -> GUESS -> CHECK.
            // TODO 2: Shift the appropriate password when a number arrives.
            // TODO 3: After five CHECK half-periods, branch on the comparison.
        end
    end

    always_comb begin
        led = 16'hF000;
        chars = 16'hEEEE;
        blank = 1'b0;
        // TODO 4: Decode state and phase to LEDs, characters and blanking.
    end
endmodule

`default_nettype wire
