`timescale 1ns/1ps
`default_nettype none

module exam2_A (
    input  wire clk, rst,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY
);
    logic [6:0] maximum;
    logic [15:0] chars;

    max_core core (.clk(clk), .rst(rst), .maximum(maximum), .done());
    exam_bcd decimal_display (.value(maximum), .chars(chars));
    exam_sevenseg scan (.clk(clk), .rst(rst), .chars(chars), .blank(1'b0),
                        .DIGIT(DIGIT), .DISPLAY(DISPLAY));
endmodule

`default_nettype wire
`timescale 1ns/1ps
`default_nettype none

// N=4, SPLIT=2 is the simplified exam. N=16, SPLIT=8 is the full exam.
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
        low_sum = 16'sd0;
        high_sum = 16'sd0;
        for (int i = 0; i < N; i++) begin
            if (mask[i]) begin
                if (i < SPLIT) low_sum = low_sum + 16'(i);
                else           high_sum = high_sum + 16'(i);
            end
        end
        delta = low_sum - high_sum;
        score = low_sum + high_sum - delta * delta;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            mask <= '0;
            maximum <= '0;
            done <= 1'b0;
        end else if (!done) begin
            if (score > $signed({9'b0, maximum}))
                maximum <= score[6:0];
            if (&mask) done <= 1'b1;
            else       mask <= mask + 1'b1;
        end
    end
endmodule

`default_nettype wire
