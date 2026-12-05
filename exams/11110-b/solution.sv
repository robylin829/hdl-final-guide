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
    logic match;
    assign match = password == guess;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= INIT;
            password <= '0;
            guess <= '0;
            flash_count <= '0;
            phase <= '0;
        end else begin
            case (state)
                INIT: if (en_pulse) state <= SET;
                SET: begin
                    if (number_valid && number <= 4'd9)
                        password <= {password[11:0], number};
                    if (en_pulse) begin
                        guess <= '0;
                        state <= GUESS;
                    end
                end
                GUESS: begin
                    if (number_valid && number <= 4'd9)
                        guess <= {guess[11:0], number};
                    if (en_pulse) begin
                        state <= CHECK;
                        flash_count <= '0;
                        phase <= '0;
                    end
                end
                CHECK: begin
                    if (flash_count == W'(HALF_FLASH_CYCLES - 1)) begin
                        flash_count <= '0;
                        if (phase == 3'd4) begin
                            if (match) begin
                                password <= '0;
                                guess <= '0;
                                state <= INIT;
                            end else begin
                                state <= GUESS;
                            end
                        end else begin
                            phase <= phase + 1'b1;
                        end
                    end else begin
                        flash_count <= flash_count + 1'b1;
                    end
                end
                default: state <= INIT;
            endcase
        end
    end

    always_comb begin
        blank = 1'b0;
        case (state)
            SET:   begin led = 16'h0F00; chars = password; end
            GUESS: begin led = 16'h00F0; chars = guess; end
            CHECK: begin
                led = 16'h000F;
                chars = match ? 16'h1111 : 16'h0000;
                blank = !phase[0];
            end
            default: begin led = 16'hF000; chars = 16'hEEEE; end
        endcase
    end
endmodule

`default_nettype wire
