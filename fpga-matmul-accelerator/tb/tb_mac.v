`timescale 1ns/1ps
// Testbench for the MAC unit: computes dot products and checks against a reference.
module tb_mac;
    reg clk = 0, rst = 1, clear = 0, en = 0;
    reg  signed [7:0]  a, b;
    wire signed [19:0] acc;
    integer errors = 0;

    mac dut (.clk(clk), .rst(rst), .clear(clear), .en(en), .a(a), .b(b), .acc(acc));

    always #5 clk = ~clk;                       // 100 MHz clock (10 ns period)

    // Reference model: ordinary arithmetic, no hardware tricks
    integer expected, k;
    reg signed [7:0] va [0:3];
    reg signed [7:0] vb [0:3];

    task run_dot4;                              // feed 4 pairs, one per clock
        begin
            @(negedge clk); clear = 1; en = 0;
            @(negedge clk); clear = 0;
            expected = 0;
            for (k = 0; k < 4; k = k + 1) begin
                a = va[k]; b = vb[k]; en = 1;
                expected = expected + va[k] * vb[k];
                @(negedge clk);
            end
            en = 0;
            @(negedge clk);
            if (acc !== expected) begin
                errors = errors + 1;
                $display("FAIL: got %0d, expected %0d", acc, expected);
            end else
                $display("PASS: dot product = %0d", acc);
        end
    endtask

    integer t;
    initial begin
        $dumpfile("mac.vcd"); $dumpvars(0, tb_mac);
        repeat (2) @(negedge clk); rst = 0;

        // Test 1: simple positive numbers: 1*5 + 2*6 + 3*7 + 4*8 = 70
        va[0]=1; va[1]=2; va[2]=3; va[3]=4;  vb[0]=5; vb[1]=6; vb[2]=7; vb[3]=8;
        run_dot4;

        // Test 2: negative and extreme values (-128 and 127)
        va[0]=-128; va[1]=127; va[2]=-1; va[3]=50;
        vb[0]=127;  vb[1]=-128; vb[2]=100; vb[3]=-2;
        run_dot4;

        // Test 3: worst case, all -128 * -128 (largest positive sum)
        for (t = 0; t < 4; t = t + 1) begin va[t] = -128; vb[t] = -128; end
        run_dot4;

        // Test 4: 200 random dot products
        for (t = 0; t < 200; t = t + 1) begin
            for (k = 0; k < 4; k = k + 1) begin
                va[k] = $random; vb[k] = $random;
            end
            run_dot4;
        end

        if (errors == 0) $display("\nALL TESTS PASSED");
        else             $display("\n%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
