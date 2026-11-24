`timescale 1ns/1ps
// EDGE XC7S15 self-test. An eight-sample ROM exercises the shared hybrid core.
module edge_bms_demo (
    input wire clk,
    input wire reset_button,
    output wire [3:0] led
);
    // Synchronize the button and hold reset for the initial eight clocks.
    (* ASYNC_REG = "TRUE" *) reg reset_meta = 0, reset_sync = 0;
    reg [3:0] boot = 0;
    always @(posedge clk) begin
        reset_meta <= reset_button;
        reset_sync <= reset_meta;
        if (!boot[3]) boot <= boot + 1'b1;
    end
    wire rst = !boot[3] || reset_sync;

    localparam CONFIGURE = 3'd0, SEND = 3'd1, WAIT_OUTPUT = 3'd2,
               PASS = 3'd3, FAIL = 3'd4;
    reg [2:0] state = CONFIGURE;
    reg [2:0] address = 0;
    reg heartbeat = 0;
    function [137:0] rom_at;
        input [2:0] address;
        reg [137:0] rom;
        begin
            `include "demo_vectors.vh"
            rom_at = rom;
        end
    endfunction
    wire [15:0] voltage;
    wire signed [15:0] current;
    wire signed [14:0] temperature;
    wire [23:0] delta_us;
    wire infer;
    wire [16:0] cc_expected, soc_expected;
    wire signed [31:0] residual_expected;
    assign {voltage, current, temperature, delta_us, infer, cc_expected,
            residual_expected, soc_expected} = rom_at(address);
    wire config_ready, sample_ready, valid, inferred, overflow;
    wire [16:0] cc_soc, soc;
    wire signed [31:0] residual;
    bms_estimator #(.SERIAL(1)) estimator (
        .clk(clk), .rst(rst), .config_valid(state == CONFIGURE), .config_ready(config_ready),
        .initial_soc(18'sd64000), .capacity_select(2'd0),
        .sample_valid(state == SEND), .sample_ready(sample_ready),
        .voltage(voltage), .current(current), .temperature(temperature), .delta_us(delta_us),
        .infer(infer), .output_valid(valid), .output_inferred(inferred),
        .baseline_soc(cc_soc), .output_soc(soc), .residual(residual), .cc_overflow(overflow)
    );

    assign led = {state == PASS, state == FAIL, heartbeat, !rst};
    always @(posedge clk) begin
        if (rst) begin
            state <= CONFIGURE;
            address <= 0;
            heartbeat <= 0;
        end else begin
            case (state)
                CONFIGURE: if (config_ready) state <= SEND;
                SEND: if (sample_ready) state <= WAIT_OUTPUT;
                // Retire a sample only after comparing its ROM expectations.
                WAIT_OUTPUT: if (valid) begin
                    heartbeat <= !heartbeat;
                    if (cc_soc != cc_expected || soc != soc_expected ||
                        residual != residual_expected || inferred != infer || overflow)
                        state <= FAIL;
                    else if (address == 3'd7)
                        state <= PASS;
                    else begin
                        address <= address + 1'b1;
                        state <= SEND;
                    end
                end
                default: state <= state;
            endcase
        end
    end
endmodule
