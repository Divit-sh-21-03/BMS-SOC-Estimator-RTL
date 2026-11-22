`timescale 1ns/1ps
// TinyMLP inference with identical numerical behavior in both architectures.
module mlp_core #(
    parameter SERIAL = 1
) (
    input wire clk, rst,
    input wire in_valid,
    output wire in_ready,
    input wire [15:0] voltage,
    input wire signed [15:0] current,
    input wire signed [14:0] temperature,
    input wire [16:0] soc_cc,
    output wire out_valid,
    output wire signed [31:0] residual,
    output wire [16:0] soc
);
    generate
        if (SERIAL) begin : shared
            mlp_serial datapath (clk, rst, in_valid, in_ready, voltage, current,
                                 temperature, soc_cc, out_valid, residual, soc);
        end else begin : unrolled
            mlp_parallel datapath (clk, rst, in_valid, in_ready, voltage, current,
                                   temperature, soc_cc, out_valid, residual, soc);
        end
    endgenerate
endmodule

module mlp_parallel (
    input wire clk, rst, in_valid,
    output wire in_ready,
    input wire [15:0] voltage,
    input wire signed [15:0] current,
    input wire signed [14:0] temperature,
    input wire [16:0] soc_cc,
    output wire out_valid,
    output reg signed [31:0] residual,
    output wire [16:0] soc
);
    `include "model_weights.vh"
    reg [7:0] valid;
    reg signed [17:0] x [0:3];
    reg [16:0] cc_pipe [1:7];
    reg signed [50:0] out_pair [0:3];
    reg signed [50:0] out_group [0:1];
    wire signed [50:0] products [0:7];

    assign in_ready = !rst;
    assign out_valid = valid[7] && !rst;
    soc_fuse fuse (cc_pipe[7], residual, soc);

    integer stage;
    always @(posedge clk) begin
        if (rst) begin
            valid <= 0;
        end else begin
            valid <= {valid[6:0], in_valid};
            if (in_valid) begin
                x[0] <= $signed({2'b00, voltage});
                x[1] <= {{2{current[15]}}, current};
                x[2] <= {{3{temperature[14]}}, temperature};
                x[3] <= $signed({1'b0, soc_cc});
            end
            // Delay the baseline alongside the inference it belongs to.
            if (valid[0]) cc_pipe[1] <= x[3][16:0];
            for (stage = 2; stage <= 7; stage = stage + 1)
                if (valid[stage-1]) cc_pipe[stage] <= cc_pipe[stage-1];
            // Reduce Q48 products in stages before flooring the residual to Q24.
            if (valid[4]) begin
                out_pair[0] <= products[0] + products[1];
                out_pair[1] <= products[2] + products[3];
                out_pair[2] <= products[4] + products[5];
                out_pair[3] <= products[6] + products[7];
            end
            if (valid[5]) begin
                out_group[0] <= out_pair[0] + out_pair[1];
                out_group[1] <= out_pair[2] + out_pair[3] + BIAS1_Q48;
            end
            if (valid[6]) residual <= (out_group[0] + out_group[1]) >>> 24;
        end
    end

    genvar n, f;
    generate for (n = 0; n < 8; n = n + 1) begin : neuron
        reg signed [30:0] p [0:3];
        reg signed [31:0] pair01, pair23;
        reg signed [30:0] activation;
        reg signed [50:0] output_product;
        localparam signed [31:0] B = bias0(n);
        localparam signed [19:0] W = weight1(n);
        // Input-code products already carry the Q24 scale for the hidden sum.
        wire signed [31:0] affine = pair01 + pair23;
        for (f = 0; f < 4; f = f + 1) begin : feature
            localparam signed [15:0] W0 = weight0(n*4+f);
            always @(posedge clk)
                if (!rst && valid[0]) p[f] <= x[f] * W0;
        end
        always @(posedge clk) if (!rst) begin
            if (valid[1]) begin
                pair01 <= p[0] + p[1] + B;
                pair23 <= p[2] + p[3];
            end
            if (valid[2]) activation <= affine[31] ? 31'sd0 : affine[30:0];
            if (valid[3]) output_product <= activation * W;
        end
        assign products[n] = output_product;
    end
    endgenerate
endmodule

module mlp_serial (
    input wire clk, rst, in_valid,
    output wire in_ready,
    input wire [15:0] voltage,
    input wire signed [15:0] current,
    input wire signed [14:0] temperature,
    input wire [16:0] soc_cc,
    output wire out_valid,
    output reg signed [31:0] residual,
    output wire [16:0] soc
);
    `include "model_weights.vh"
    localparam IDLE = 2'd0, LOAD = 2'd1, MULTIPLY = 2'd2, ACCUMULATE = 2'd3;
    reg [1:0] state;
    reg done, output_layer;
    reg [4:0] term;
    reg signed [17:0] features [0:3];
    reg signed [30:0] activation [0:7];
    reg signed [30:0] operand;
    reg signed [19:0] coefficient;
    reg signed [50:0] product;
    reg signed [31:0] hidden_acc;
    reg signed [50:0] output_acc;
    wire [2:0] neuron = term[4:2];
    wire [2:0] next_neuron = neuron + 3'd1;
    wire [2:0] output_index = term[2:0];
    wire signed [15:0] selected_w0 = weight0(term);
    // Legal input bounds guarantee that first-layer products fit in 31 signed bits.
    wire signed [31:0] hidden_sum = hidden_acc + $signed(product[30:0]);
    wire signed [50:0] output_sum = output_acc + product;

    assign in_ready = (state == IDLE) && !rst;
    assign out_valid = done && !rst;
    soc_fuse fuse (features[3][16:0], residual, soc);

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            done <= 0;
        end else begin
            done <= 0;
            case (state)
                IDLE: if (in_valid) begin
                    features[0] <= $signed({2'b00, voltage});
                    features[1] <= {{2{current[15]}}, current};
                    features[2] <= {{3{temperature[14]}}, temperature};
                    features[3] <= $signed({1'b0, soc_cc});
                    term <= 0;
                    output_layer <= 0;
                    hidden_acc <= bias0(3'd0);
                    output_acc <= BIAS1_Q48;
                    state <= LOAD;
                end
                // Reuse the registered multiplier for both layers.
                LOAD: begin
                    if (output_layer) begin
                        operand <= activation[output_index];
                        coefficient <= weight1(output_index);
                    end else begin
                        operand <= features[term[1:0]];
                        coefficient <= selected_w0;
                    end
                    state <= MULTIPLY;
                end
                MULTIPLY: begin
                    product <= operand * coefficient;
                    state <= ACCUMULATE;
                end
                ACCUMULATE: begin
                    term <= term + 5'd1;
                    state <= LOAD;
                    if (output_layer) begin
                        output_acc <= output_sum;
                        if (output_index == 3'd7) begin
                            residual <= output_sum >>> 24;
                            done <= 1;
                            state <= IDLE;
                        end
                    end else if (term[1:0] == 2'd3) begin
                        activation[neuron] <= hidden_sum[31] ? 31'sd0 : hidden_sum[30:0];
                        hidden_acc <= bias0(next_neuron);
                        // The term index wraps to zero for the eight output products.
                        if (term == 5'd31) output_layer <= 1;
                    end else begin
                        hidden_acc <= hidden_sum;
                    end
                end
            endcase
        end
    end
endmodule

module soc_fuse (
    input wire [16:0] soc_cc,
    input wire signed [31:0] residual,
    output wire [16:0] soc
);
    // Add in Q24, then floor and clip to the reported Q16 range.
    wire signed [31:0] sum_q24 = $signed({7'b0, soc_cc, 8'b0}) + residual;
    assign soc = sum_q24[31] ? 17'd0 :
                 sum_q24 >= 32'sd16777216 ? 17'd65536 : sum_q24[24:8];
endmodule
