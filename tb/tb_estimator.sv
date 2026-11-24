`timescale 1ns/1ps
module tb_estimator_arch #(parameter SERIAL = 0)(output reg finished = 0);
    localparam INFER_LATENCY = SERIAL ? 125 : 12;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, config_valid = 0, sample_valid = 0, checking = 0;
    reg signed [17:0] initial_soc;
    reg [1:0] capacity_select;
    reg [15:0] voltage;
    reg signed [15:0] current;
    reg signed [14:0] temperature;
    reg [23:0] delta_us;
    reg infer;
    wire config_ready, sample_ready, output_valid, output_inferred, overflow;
    wire [16:0] baseline_soc, output_soc;
    wire signed [31:0] residual;
    bms_estimator #(.SERIAL(SERIAL)) dut(
        clk, rst, config_valid, config_ready, initial_soc, capacity_select,
        sample_valid, sample_ready, voltage, current, temperature, delta_us, infer,
        output_valid, output_inferred, baseline_soc, output_soc, residual, overflow
    );

    integer cycle = 0, written = 0, checked = 0, cc_checked = 0, stalled = 0;
    integer baseline_ref [0:16383], final_ref [0:16383], residual_ref [0:16383];
    integer accepted_at [0:16383];
    reg signed [47:0] state_ref [0:16383];
    reg infer_ref [0:16383], overflow_ref [0:16383];
    integer expected_cc, expected_final, expected_residual, expected_overflow;
    longint signed expected_state;
    integer last_infer = -1000000, min_infer_ii = 1000000, min_bypass_ii = 1000000;
    integer generated_count, generated_ml, native_count, native_ml, config_count = 0;
    integer bypass_interval, infer_interval;
    reg expect_output, expect_cc;

    always @(posedge clk) begin
        cycle = cycle + 1;
        if (checking && sample_valid && !sample_ready) stalled = stalled + 1;
        if (checking && dut.launch && dut.unused_ml_ready !== 1'b1)
            $fatal(1, "inference launched into a busy core");
        if (checking && sample_valid && sample_ready) begin
            if (voltage > 55000 || current < -32000 || current > 32000 ||
                temperature < -4000 || temperature > 10000) $fatal(1, "illegal sample");
            accepted_at[written] = cycle;
            baseline_ref[written] = expected_cc;
            final_ref[written] = expected_final;
            residual_ref[written] = expected_residual;
            state_ref[written] = expected_state[47:0];
            overflow_ref[written] = expected_overflow;
            infer_ref[written] = infer;
            if (infer) begin
                infer_interval = cycle - last_infer;
                if (infer_interval < min_infer_ii) min_infer_ii = infer_interval;
                last_infer = cycle;
            end
            if (written != 0 && !infer && !infer_ref[written-1]) begin
                bypass_interval = cycle - accepted_at[written-1];
                if (bypass_interval < min_bypass_ii) min_bypass_ii = bypass_interval;
            end
            written = written + 1;
        end
        if (checking && config_valid && config_ready) config_count = config_count + 1;
        #1;
        if (!checking && output_valid !== 1'b0)
            $fatal(1, "arch %0d reset issued a ghost output", SERIAL);
        if (checking) begin
            expect_cc = cc_checked < written && cycle == accepted_at[cc_checked] + 4;
            if (dut.cc_valid !== expect_cc) $fatal(1, "CC valid timing arch %0d row %0d", SERIAL, cc_checked);
            if (expect_cc) begin
                if (dut.cc.state_q40 !== state_ref[cc_checked] || overflow !== overflow_ref[cc_checked]
                    || baseline_soc !== baseline_ref[cc_checked])
                    $fatal(1, "CC arch %0d row %0d state %0d expected %0d SOC %0d expected %0d overflow %b",
                           SERIAL, cc_checked, dut.cc.state_q40, state_ref[cc_checked], baseline_soc,
                           baseline_ref[cc_checked], overflow);
                cc_checked = cc_checked + 1;
            end
            expect_output = checked < written && cycle == accepted_at[checked] +
                            (infer_ref[checked] ? INFER_LATENCY : 4);
            if (output_valid !== expect_output)
                $fatal(1, "hybrid valid arch %0d cycle %0d row %0d", SERIAL, cycle, checked);
            if (expect_output) begin
                if ((^{baseline_soc, output_soc, residual, output_inferred, overflow}) === 1'bx
                    || output_inferred !== infer_ref[checked] || baseline_soc !== baseline_ref[checked]
                    || output_soc !== final_ref[checked] || $signed(residual) !== residual_ref[checked]
                    || overflow !== overflow_ref[checked])
                    $fatal(1, "hybrid arch %0d row %0d CC/result/residue %0d/%0d/%0d expected %0d/%0d/%0d",
                           SERIAL, checked, baseline_soc, output_soc, residual,
                           baseline_ref[checked], final_ref[checked], residual_ref[checked]);
                checked = checked + 1;
            end
        end
    end

    task automatic configure(input integer init, cap);
        begin
            config_valid = 1;
            initial_soc = init; capacity_select = cap;
            do @(posedge clk); while (!config_ready);
            @(negedge clk);
            config_valid = 0;
        end
    endtask

    reg [189:0] vectors [0:16383];
    task automatic drive_file(input string name, input integer rows, output integer count, n_ml);
        integer index;
        reg op, en, oflow;
        reg signed [17:0] v;
        reg signed [15:0] i;
        reg signed [14:0] t;
        reg [23:0] dt;
        reg [16:0] cc, y;
        reg signed [31:0] r;
        reg signed [47:0] st;
        string directory;
        begin
            if (!$value$plusargs("BMS_DATA_DIR=%s", directory)) directory = "data";
            count = 0; n_ml = 0;
            for (index = 0; index < rows; index = index + 1) vectors[index] = 'x;
            $readmemh({directory, "/", name}, vectors, 0, rows - 1);
            for (index = 0; index < rows; index = index + 1) begin
                if ((^vectors[index]) === 1'bx) $fatal(1, "missing %s row %0d", name, index);
                {op, v, i, t, dt, en, cc, r, y, st, oflow} = vectors[index];
                if (op == 0) begin
                    configure(v, i);
                end else begin
                    voltage = v; current = i; temperature = t; delta_us = dt; infer = en;
                    expected_cc = cc; expected_residual = r; expected_final = y;
                    expected_state = st; expected_overflow = oflow;
                    sample_valid = 1;
                    do @(posedge clk); while (!sample_ready);
                    @(negedge clk);
                    sample_valid = 0;
                    count = count + 1; n_ml = n_ml + en;
                    // Vary idle gaps while leaving the pending transaction stable on stalls.
                    if ((count % 13) == 0) begin
                        voltage = 16'd123;
                        current = -16'sd32000;
                        temperature = 15'sd10000;
                        repeat (3) @(negedge clk);
                    end
                end
            end
            while (checked != written) @(negedge clk);
        end
    endtask

    task automatic cancel_sample(input integer wait_cycles);
        begin
            configure(65536, 0);
            voltage = 38000; current = 1500; temperature = 2500; delta_us = 14; infer = 1;
            sample_valid = 1;
            @(negedge clk);
            sample_valid = 0;
            repeat (wait_cycles) @(negedge clk);
            if (sample_ready !== 1'b0 || config_ready !== 1'b0)
                $fatal(1, "inference barrier failed before reset");
            rst = 1;
            repeat (2) @(negedge clk);
            rst = 0;
            repeat (INFER_LATENCY + 2) @(negedge clk);
            if (sample_ready !== 1'b0 || config_ready !== 1'b1)
                $fatal(1, "reset failed to invalidate configuration");
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        cancel_sample(1); // reset in CC pipeline
        cancel_sample(6); // reset in ML pipeline/FSM
        checking = 1;
        drive_file("estimator_cases.mem", 10084, generated_count, generated_ml);
        drive_file("estimator_native.mem", 2049, native_count, native_ml);
        repeat (INFER_LATENCY + 2) @(negedge clk);
        if (generated_count < 10000 || native_count != 2048 || !generated_ml ||
            !native_ml || min_bypass_ii != 1 || min_infer_ii != INFER_LATENCY + 1 ||
            !stalled || config_count != 12)
            $fatal(1, "hybrid coverage unexpectedly changed");
        $display("HYBRID arch=%0d generated=%0d generated_ml=%0d native=%0d native_ml=%0d configs=%0d mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=%0d infer_latency=%0d infer_ii=%0d stalled=%0d cycles=%0d",
                 SERIAL, generated_count, generated_ml, native_count, native_ml, config_count,
                 min_bypass_ii, INFER_LATENCY, min_infer_ii, stalled, cycle);
        finished = 1;
    end
endmodule

module tb_estimator;
    wire parallel_done, serial_done;
    tb_estimator_arch #(.SERIAL(0)) parallel_test(parallel_done);
    tb_estimator_arch #(.SERIAL(1)) serial_test(serial_done);
    initial begin
        wait (parallel_done && serial_done);
        $display("PASS tb_estimator");
        $finish;
    end
    initial begin
        #3000000;
        $fatal(1, "hybrid watchdog");
    end
endmodule
