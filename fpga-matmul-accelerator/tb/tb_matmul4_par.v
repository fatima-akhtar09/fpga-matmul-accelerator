`timescale 1ns/1ps
// Testbench: checks matmul4 against the Python results, then against 50 random matrices.
module tb_matmul4_par;
    reg clk = 0, rst = 1, start = 0;
    reg  [8*16-1:0]  A_flat, B_flat;
    wire [20*16-1:0] C_flat;
    wire done;
    wire [15:0] cycles;
    integer errors = 0, r, c, k2, t;

    matmul4_par dut (.clk(clk), .rst(rst), .start(start), .A_flat(A_flat),
                 .B_flat(B_flat), .C_flat(C_flat), .done(done), .cycles(cycles));
    always #5 clk = ~clk;                       // 100 MHz

    reg signed [7:0]  A [0:3][0:3];
    reg signed [7:0]  B [0:3][0:3];
    integer           Cref [0:3][0:3];          // reference answer

    task pack;                                  // matrices -> flat vectors
        begin
            for (r = 0; r < 4; r = r + 1)
                for (c = 0; c < 4; c = c + 1) begin
                    A_flat[(r*4+c)*8 +: 8] = A[r][c];
                    B_flat[(r*4+c)*8 +: 8] = B[r][c];
                end
        end
    endtask

    task reference;                             // plain triple loop, no tricks
        begin
            for (r = 0; r < 4; r = r + 1)
                for (c = 0; c < 4; c = c + 1) begin
                    Cref[r][c] = 0;
                    for (k2 = 0; k2 < 4; k2 = k2 + 1)
                        Cref[r][c] = Cref[r][c] + A[r][k2] * B[k2][c];
                end
        end
    endtask

    task run_and_check;
        reg signed [19:0] got;
        begin
            pack;
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            wait (done == 1);
            @(negedge clk);
            for (r = 0; r < 4; r = r + 1)
                for (c = 0; c < 4; c = c + 1) begin
                    got = C_flat[(r*4+c)*20 +: 20];
                    if (got !== Cref[r][c]) begin
                        errors = errors + 1;
                        $display("  MISMATCH C[%0d][%0d]: got %0d, expected %0d", r, c, got, Cref[r][c]);
                    end
                end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd"); $dumpvars(0, tb_matmul4_par);
        repeat (3) @(negedge clk); rst = 0; repeat (2) @(negedge clk);

        // ---- Test 1: the exact matrices from baseline.py (seed 42) ----
        A[0][0]=-106; A[0][1]=70;   A[0][2]=39;   A[0][3]=-16;
        A[1][0]=-18;  A[1][1]=91;   A[1][2]=-106; A[1][3]=50;
        A[2][0]=-77;  A[2][1]=-104; A[2][2]=6;    A[2][3]=121;
        A[3][0]=60;   A[3][1]=66;   A[3][2]=55;   A[3][3]=73;
        B[0][0]=3;  B[0][1]=-96; B[0][2]=86;  B[0][3]=-13;
        B[1][0]=0;  B[1][1]=-34; B[1][2]=-82; B[1][3]=109;
        B[2][0]=72; B[2][1]=36;  B[2][2]=-25; B[2][3]=82;
        B[3][0]=11; B[3][1]=-15; B[3][2]=-13; B[3][3]=-70;
        reference;
        // Python's answer (from baseline.py), checked against the reference loop too
        if (Cref[0][0] !== 2314 || Cref[0][2] !== -15623 || Cref[3][3] !== 5814 || Cref[2][3] !== -18313) begin
            errors = errors + 1; $display("Reference loop disagrees with Python!");
        end
        run_and_check;
        $display("Test 1 (Python matrices): %s   cycles = %0d", errors == 0 ? "PASS" : "FAIL", cycles);

        $dumpoff;   // stop recording the waveform: Test 1 is the one to screenshot

        // ---- Test 2: 50 random matrix pairs ----
        for (t = 0; t < 50; t = t + 1) begin
            for (r = 0; r < 4; r = r + 1)
                for (c = 0; c < 4; c = c + 1) begin A[r][c] = $random; B[r][c] = $random; end
            reference;
            run_and_check;
        end
        $display("Test 2 (50 random matrices): %s", errors == 0 ? "PASS" : "FAIL");

        if (errors == 0) $display("\nALL TESTS PASSED  |  4 parallel MAC units, %0d clock cycles per 4x4 multiplication", cycles);
        else             $display("\n%0d ERROR(S)", errors);
        $finish;
    end
endmodule
