`timescale 1ns/1ps
// In-order hybrid stream. An inference forms a barrier behind its CC snapshot.
module bms_estimator #(
    parameter SERIAL = 1
) (
    input wire clk, rst,
    input wire config_valid,
    output wire config_ready,
    input wire signed [17:0] initial_soc,
    input wire [1:0] capacity_select,
    input wire sample_valid,
    output wire sample_ready,
    input wire [15:0] voltage,
    input wire signed [15:0] current,
    input wire signed [14:0] temperature,
    input wire [23:0] delta_us,
    input wire infer,
    output wire output_valid,
    output wire output_inferred,
    output wire [16:0] baseline_soc,
    output wire [16:0] output_soc,
    output wire signed [31:0] residual,
    output wire cc_overflow
);
    reg barrier;
    reg [4:0] infer_pipe;
    reg [15:0] snapshot_voltage;
    reg signed [15:0] snapshot_current;
    reg signed [14:0] snapshot_temperature;
    wire request = sample_valid && sample_ready;
    wire cc_valid, cc_sample_ready, cc_config_ready;
    wire [16:0] cc_soc, ml_soc;
    wire ml_valid;
    wire signed [31:0] ml_residual;
    // The aligned inference tag selects the CC result for the saved feature snapshot.
    wire launch = cc_valid && infer_pipe[4];
    wire can_sample = !barrier || ml_valid;
    wire unused_ml_ready;

    assign config_ready = cc_config_ready && !barrier;
    assign sample_ready = cc_sample_ready && can_sample && !config_valid;
    // The barrier prevents a later bypass from overtaking an inference.
    assign output_valid = ml_valid || (cc_valid && !infer_pipe[4]);
    assign output_inferred = ml_valid;
    assign baseline_soc = cc_soc;
    assign output_soc = ml_valid ? ml_soc : cc_soc;
    assign residual = ml_valid ? ml_residual : 32'sd0;

    coulomb_counter cc (
        .clk(clk), .rst(rst), .config_valid(config_valid && !barrier),
        .config_ready(cc_config_ready), .initial_soc(initial_soc),
        .capacity_select(capacity_select), .sample_valid(request),
        .sample_ready(cc_sample_ready), .current(current), .delta_us(delta_us),
        .out_valid(cc_valid), .soc_cc(cc_soc), .overflow(cc_overflow), .state_q40()
    );
    mlp_core #(.SERIAL(SERIAL)) ml (
        .clk(clk), .rst(rst), .in_valid(launch), .in_ready(unused_ml_ready),
        .voltage(snapshot_voltage), .current(snapshot_current),
        .temperature(snapshot_temperature), .soc_cc(cc_soc),
        .out_valid(ml_valid), .residual(ml_residual), .soc(ml_soc)
    );
    always @(posedge clk) begin
        if (rst) begin
            barrier <= 0;
            infer_pipe <= 0;
        end else begin
            infer_pipe <= {infer_pipe[3:0], request && infer};
            if (ml_valid) barrier <= 0;
            if (request && infer) begin
                barrier <= 1;
                snapshot_voltage <= voltage;
                snapshot_current <= current;
                snapshot_temperature <= temperature;
            end
        end
    end
endmodule
