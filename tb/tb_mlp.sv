`timescale 1ns/1ps
module tb_mlp_arch #(parameter SERIAL = 0)(output reg finished = 0);
    localparam LATENCY = SERIAL ? 120 : 7;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, in_valid = 0, checking = 0;
    reg [15:0] voltage;
    reg signed [15:0] current;
    reg signed [14:0] temperature;
    reg [16:0] soc_cc;
    wire in_ready, out_valid;
    wire signed [31:0] residual;
    wire [16:0] soc;
    mlp_core #(.SERIAL(SERIAL)) dut (clk, rst, in_valid, in_ready, voltage, current,
                                    temperature, soc_cc, out_valid, residual, soc);
    integer cycle = 0, sent = 0, received = 0, stalled = 0;
    integer expected_residual [0:2047], expected_soc [0:2047], accepted_at [0:2047];
    integer earliest_spacing = 1000000, real_count, generated_count;
    integer next_residual, next_soc;
    always @(posedge clk) begin
        cycle = cycle + 1;
        if (checking && in_valid && !in_ready) stalled = stalled + 1;
        if (checking && in_valid && in_ready) begin
            expected_residual[sent] = next_residual;
            expected_soc[sent] = next_soc;
            accepted_at[sent] = cycle;
            if (sent > 0 && cycle - accepted_at[sent-1] < earliest_spacing)
                earliest_spacing = cycle - accepted_at[sent-1];
            sent = sent + 1;
        end
        #1;
        if ((out_valid !== 1'b0) && (rst || !checking))
            $fatal(1, "ML arch %0d spurious valid after reset or before verification", SERIAL);
        if (checking) begin
            if (out_valid !== (received < sent && cycle == accepted_at[received] + LATENCY))
                $fatal(1, "ML arch %0d timing/protocol cycle %0d row %0d valid %b",
                       SERIAL, cycle, received, out_valid);
            if (out_valid) begin
                if ((^{residual, soc}) === 1'bx || $signed(residual) !== expected_residual[received]
                    || soc !== expected_soc[received])
                    $fatal(1, "ML arch %0d row %0d wanted %0d/%0d got %0d/%0d",
                           SERIAL, received, expected_residual[received],
                           expected_soc[received], residual, soc);
                received = received + 1;
            end
        end
    end

    reg [112:0] vectors [0:1023];
    task automatic drive_file(input string name, input integer rows);
        integer count;
        reg [15:0] v;
        reg signed [15:0] i;
        reg signed [14:0] t;
        reg [16:0] s, y;
        reg signed [31:0] r;
        string directory;
        begin
            if (!$value$plusargs("BMS_DATA_DIR=%s", directory)) directory = "data";
            for (count = 0; count < rows; count = count + 1) vectors[count] = 'x;
            $readmemh({directory, "/", name}, vectors, 0, rows - 1);
            for (count = 0; count < rows; count = count + 1) begin
                if ((^vectors[count]) === 1'bx) $fatal(1, "missing %s row %0d", name, count);
                {v, i, t, s, r, y} = vectors[count];
                voltage = v; current = i; temperature = t; soc_cc = s;
                if (v > 55000 || i < -32000 || i > 32000 ||
                    t < -4000 || t > 10000 || s > 65536)
                    $fatal(1, "ML illegal fixture");
                next_residual = r; next_soc = y;
                in_valid = 1;
                do @(posedge clk); while (!in_ready);
                @(negedge clk);
                in_valid = 0;
                if ((count+1) % 19 == 0) repeat (3) @(negedge clk);
            end
            while (received != sent) @(negedge clk);
            if (name == "ml_real.mem") real_count = count;
            else generated_count = count;
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        checking = 1;
        in_valid = 1;
        voltage = 38000; current = -2; temperature = 100; soc_cc = 45000;
        @(negedge clk);
        in_valid = 0;
        rst = 1;
        checking = 0;
        sent = 0;
        repeat (2) @(negedge clk);
        rst = 0;
        repeat (LATENCY + 2) @(negedge clk);
        checking = 1;
        drive_file("ml_real.mem", 512);
        drive_file("ml_cases.mem", 554);
        repeat (LATENCY + 2) @(negedge clk);
        if (real_count != 512 || generated_count < 540 ||
            earliest_spacing != LATENCY * SERIAL + 1 || (SERIAL && !stalled))
            $fatal(1, "ML counts/II unexpectedly changed");
        $display("ML arch=%0d real=%0d generated=%0d mismatch=0 max_residual_difference=0 max_soc_difference=0 latency=%0d ii=%0d stalled=%0d cycles=%0d",
                 SERIAL, real_count, generated_count, LATENCY, earliest_spacing, stalled, cycle);
        finished = 1;
    end
endmodule

module tb_mlp;
    wire parallel_done, serial_done;
    tb_mlp_arch #(.SERIAL(0)) parallel_test(parallel_done);
    tb_mlp_arch #(.SERIAL(1)) serial_test(serial_done);
    initial begin
        wait (parallel_done && serial_done);
        $display("PASS tb_mlp");
        $finish;
    end
    initial begin
        #3000000;
        $fatal(1, "ML watchdog");
    end
endmodule
