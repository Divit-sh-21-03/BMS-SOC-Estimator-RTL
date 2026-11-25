`timescale 1ns/1ps
module tb_edge_netlist;
    reg clk = 0, reset_button = 0;
    always #10 clk = ~clk;
    wire [3:0] led;
    integer result_toggles = 0;
    edge_bms_demo dut(.clk(clk), .reset_button(reset_button), .led(led));
    always @(led[1]) if (led[0] === 1'b1 && !reset_button) result_toggles = result_toggles + 1;
    always @(led[2]) if (led[2] === 1'b1) $fatal(1, "routed board latched failure");
    initial begin
        wait (led[3] === 1'b1);
        @(negedge clk);
        if (led !== 4'b1001 || result_toggles != 8)
            $fatal(1, "routed board LED/result count %b/%0d after cold boot", led, result_toggles);
        reset_button = 1;
        repeat (7) @(negedge clk);
        if (led !== 0) $fatal(1, "routed board reset did not clear status");
        reset_button = 0;
        wait (led[3] === 1'b1);
        @(negedge clk);
        if (led !== 4'b1001 || result_toggles != 16)
            $fatal(1, "routed board LED/result count %b/%0d after reset", led, result_toggles);
        $display("BOARD post_route_functional expected_outputs=%0d rom_passes=2", result_toggles);
        $display("PASS tb_edge_netlist");
        $finish;
    end
    initial begin
        #100000;
        $fatal(1, "routed board watchdog led=%b results=%0d", led, result_toggles);
    end
endmodule
