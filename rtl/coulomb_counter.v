`timescale 1ns/1ps
// Native-time trapezoid integrator. State is signed Q40 in 48 bits.
module coulomb_counter (
    input wire clk, rst,
    input wire config_valid,
    output wire config_ready,
    input wire signed [17:0] initial_soc,
    input wire [1:0] capacity_select,
    input wire sample_valid,
    output wire sample_ready,
    input wire signed [15:0] current,
    input wire [23:0] delta_us,
    output wire out_valid,
    output wire [16:0] soc_cc,
    output reg overflow,
    output reg signed [47:0] state_q40
);
    `include "cc_reciprocals.vh"
    localparam signed [48:0] STATE_MAX = 49'sd140737488355327;
    localparam signed [48:0] STATE_MIN = -49'sd140737488355328;
    reg configured, have_previous;
    reg signed [15:0] previous;
    reg signed [21:0] reciprocal;
    reg [4:0] valid;
    reg signed [16:0] current_sum;
    reg signed [24:0] elapsed;
    reg signed [40:0] area;
    reg signed [62:0] scaled;
    reg signed [37:0] delta_q40;

    wire signed [48:0] next_soc = state_q40 + delta_q40;
    // Round the reported Q40 state to Q16 with ties to even.
    wire [16:0] integer_soc = state_q40[40:24];
    wire round_up = state_q40[23] && ((|state_q40[22:0]) || integer_soc[0]);
    assign config_ready = !rst && !(|valid);
    assign sample_ready = !rst && configured && !config_valid;
    assign out_valid = !rst && valid[4];
    assign soc_cc = state_q40[47] ? 17'd0 :
                    state_q40 >= 48'sd1099511627776 ? 17'd65536 :
                    integer_soc + {16'b0, round_up};

    always @(posedge clk) begin
        if (rst) begin
            configured <= 0;
            have_previous <= 0;
            valid <= 0;
            state_q40 <= 0;
            overflow <= 0;
        end else if (config_valid && config_ready) begin
            configured <= 1;
            have_previous <= 0;
            state_q40 <= $signed({{6{initial_soc[17]}}, initial_soc, 24'b0});
            overflow <= 0;
            case (capacity_select)
                2'd1: reciprocal <= RECIP_1;
                2'd2: reciprocal <= RECIP_2;
                default: reciprocal <= RECIP_0;
            endcase
        end else begin
            valid <= {valid[3:0], (sample_valid && sample_ready)};
            if (sample_valid && sample_ready) begin
                // The first sample has no previous interval to integrate.
                current_sum <= have_previous ? $signed(previous) + $signed(current) : 17'sd0;
                elapsed <= $signed({1'b0, delta_us});
                previous <= current;
                have_previous <= 1;
            end
            // Apply the precomputed Q65 reciprocal, then round the increment to Q40.
            if (valid[0]) area <= -current_sum * elapsed;
            if (valid[1]) scaled <= area * reciprocal;
            if (valid[2]) delta_q40 <= (scaled + 63'sd16777216) >>> 25;
            if (valid[3]) begin
                if (next_soc > STATE_MAX) begin
                    state_q40 <= STATE_MAX[47:0];
                    overflow <= 1;
                end else if (next_soc < STATE_MIN) begin
                    state_q40 <= STATE_MIN[47:0];
                    overflow <= 1;
                end else begin
                    state_q40 <= next_soc[47:0];
                end
            end
        end
    end
endmodule
