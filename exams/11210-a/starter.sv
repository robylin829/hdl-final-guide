`timescale 1ns/1ps
`default_nettype none

module max_core #(
    parameter integer N = 16,
    parameter integer SPLIT = 8
) (
    input  wire clk, rst,
    output logic [6:0] maximum,
    output logic done
);
    logic [N-1:0] mask;
    logic signed [15:0] low_sum, high_sum, delta, score;

    always_comb begin
        low_sum = '0;
        high_sum = '0;
        delta = '0;
        score = '0;
        // TODO 1: Sum the selected weights of the two groups.
        // TODO 2: Compute the signed objective using the group sums.
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            mask <= '0;
            maximum <= '0;
            done <= 1'b0;
        end else if (!done) begin
            // TODO 3: Compare this score to maximum before advancing mask.
            // TODO 4: Set done after evaluating the final mask.
        end
    end
endmodule

`default_nettype wire
