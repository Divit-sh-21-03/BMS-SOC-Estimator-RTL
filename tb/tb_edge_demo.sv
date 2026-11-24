`timescale 1ns/1ps
module tb_edge_demo;
    reg clk = 0, reset_button = 0;
    always #10 clk = ~clk;
    wire [3:0] led;
    integer outputs = 0;
    edge_bms_demo dut(clk, reset_button, led);
    always @(posedge clk) if (dut.valid && !dut.rst) outputs = outputs + 1;
    initial begin
        wait (led[3] === 1);
        if (led !== 4'b1001 || outputs != 8) $fatal(1, "board ROM first pass failed");
        @(negedge clk); reset_button = 1;
        repeat (7) @(negedge clk);
        if (led !== 0) $fatal(1, "board reset behavior");
        reset_button = 0;
        wait (led[3] === 1);
        if (led !== 4'b1001 || outputs != 16) $fatal(1, "board ROM repeat failed");
        $display("BOARD expected_outputs=%0d rom_passes=2", outputs);
        $display("PASS tb_edge_demo");
        $finish;
    end
    initial begin
        #100000;
        $fatal(1, "board demo watchdog led=%b outputs=%0d", led, outputs);
    end
endmodule
