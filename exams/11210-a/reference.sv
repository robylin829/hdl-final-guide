// <Student_ID> <Name>
`timescale 1ns/1ps

module exam2_A(
    input logic clk,
    input logic rst,
    output logic [3:0] DIGIT,
    output logic [6:0] DISPLAY
);
    logic [6:0] maximum;
    logic [15:0] bcd_digits;

    max_core core (.clk(clk), .rst(rst), .maximum(maximum), .done());
    assign bcd_digits = {4'd0, 4'd0, 4'(maximum / 10), 4'(maximum % 10)};

    SevenSegment display_driver (
        .display(DISPLAY), .digit(DIGIT), .nums(bcd_digits), .rst(rst), .clk(clk)
    );

endmodule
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

endmodule`timescale 1ns/1ps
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
